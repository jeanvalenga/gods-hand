extends RefCounted

# Só a representação visual muda. O corpo original conserva seleção, carga e simulação.
const Rotinas = preload("res://rotinas.gd")
const Aparencia = preload("res://aparencia.gd")
const Gestos = preload("res://gestos.gd")
static var CLIPES: Array = ["Man_Idle", "Man_Walk", "Man_Run", "Man_Clapping", "Man_Sitting"] + Gestos.nomes()
const TAXA = 16
const DISTANCIA = 40.0
const SETOR = 20.0
var clipes := {}
# De cada clipe, a ordem dele em CLIPES.
var numero := {}
var malhas := {}
var lotes := {}
var material := ShaderMaterial.new()
var paleta := Image.create_empty(8, 14, false, Image.FORMAT_RGBA8)
var pronto := false
var osso_chapeu: int
# As ferramentas de quem trabalha longe: um lote por ferramenta (com o apoio dela) pra ilha toda, na mesma pose do corpo.
# Gestos com a mesma ferramenta e o mesmo apoio dividem o lote.
var ferramentas := {}
var lotes_de_ferramenta: Array[Lote] = []

func preparar(vila) -> void:
	# Amostrar uma única cópia, sem alterar o relógio de nenhum aldeão.
	var modelo: Node3D = vila.ALDEAO.instantiate()
	modelo.hide()
	vila.add_child(modelo)
	var player: AnimationPlayer = modelo.get_node("AnimationPlayer")
	var rig: Skeleton3D = modelo.find_children("*", "Skeleton3D")[0]
	var parte: MeshInstance3D = rig.get_node("BaseHuman")
	var skin := parte.skin
	var ossos := PackedInt32Array()
	for i in skin.get_bind_count():
		ossos.append(rig.find_bone(skin.get_bind_name(i)))
	osso_chapeu = ossos.size()
	var cabeca := rig.find_bone("Head")
	var local := modelo.global_transform.affine_inverse() * rig.global_transform
	var ajuste := Transform3D((local.basis * rig.get_bone_global_rest(cabeca).basis).inverse(), Vector3.ZERO)
	var linhas := 0
	for nome in CLIPES:
		var n := ceili(player.get_animation(nome).length * TAXA)
		clipes[nome] = Vector2i(linhas, n)
		numero[nome] = numero.size()
		linhas += n + 1 # Repetir a primeira pose no fim para interpolar sem misturar clipes.
	var poses := Image.create_empty(3 * (osso_chapeu + 3), linhas, false, Image.FORMAT_RGBAF)
	for nome in CLIPES:
		player.play(nome)
		var trecho: Vector2i = clipes[nome]
		for k in trecho.y:
			player.seek(player.current_animation_length * k / trecho.y, true)
			for i in ossos.size():
				gravar(poses, trecho.x+k, i, local * rig.get_bone_global_pose(ossos[i]) * skin.get_bind_pose(i))
			gravar(poses, trecho.x+k, osso_chapeu, local * rig.get_bone_global_pose(cabeca) * ajuste)
			# A ferramenta (na mão) e o apoio (no chão, parado).
			if Gestos.GESTOS.get(nome, {}).has("ferramenta"):
				var mao := local * rig.get_bone_global_pose(Gestos.empunhar(rig, nome))
				gravar(poses, trecho.x+k, osso_chapeu + 1, mao.scaled_local(Vector3.ONE / Gestos.ESCALA))
			gravar(poses, trecho.x+k, osso_chapeu + 2, Transform3D.IDENTITY)
		poses.blit_rect(poses, Rect2i(0, trecho.x, poses.get_width(), 1), Vector2i(0, trecho.x + trecho.y))
	material.shader = preload("res://multidao.gdshader")
	material.set_shader_parameter("poses", ImageTexture.create_from_image(poses))
	var inicio := PackedInt32Array()
	for nome in CLIPES:
		inicio.append(clipes[nome].x)
	inicio.resize(MAX_CLIPES)
	material.set_shader_parameter("inicio", inicio)
	montar_ferramentas(vila)
	pronto = true
	var partes := Aparencia.CORES.keys()
	for linha in partes.size():
		var cores: Array = Aparencia.CORES[partes[linha]]
		for k in cores.size():
			paleta.set_pixel(k, linha, Color(cores[k]))
	paleta.set_pixel(Aparencia.COR_GRISALHA, partes.find("Hair"), Color(Aparencia.GRISALHO))
	paleta.set_pixel(0, Aparencia.Corpos.FIXO, Color.WHITE)
	modelo.free()

static func gravar(img: Image, y: int, i: int, t: Transform3D) -> void:
	for j in 3:
		img.set_pixel(3*i+j, y, Color(t.basis.x[j], t.basis.y[j], t.basis.z[j], t.origin[j]))

const MAX_CLIPES := 64

func montar_ferramentas(vila) -> void:
	var iguais := {}
	for nome in Gestos.GESTOS:
		if not Gestos.GESTOS[nome].has("ferramenta"):
			continue
		var chave := [Gestos.GESTOS[nome].ferramenta, Gestos.GESTOS[nome].get("apoio", "")]
		if not iguais.has(chave):
			iguais[chave] = Lote.new()
			var mm: MultiMesh = iguais[chave].mm
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = malha_da_ferramenta(chave)
			var no := MultiMeshInstance3D.new()
			no.multimesh = mm
			# A sombra de um martelo a mais de 40 m não aparece e dobrava a conta.
			no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			vila.add_child(no)
			lotes_de_ferramenta.append(iguais[chave])
		ferramentas[nome] = iguais[chave]

func malha_da_ferramenta(chave: Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array()
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
	for t in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2]:
		a[t] = PackedFloat32Array()
	for k in 2:
		if chave[k] == "":
			continue
		var m: Gestos.Molde = Gestos.molde(chave[k])
		a[Mesh.ARRAY_VERTEX].append_array(m.pontos)
		a[Mesh.ARRAY_NORMAL].append_array(m.normais)
		for cor in m.cores:
			a[Mesh.ARRAY_TEX_UV].append(Vector2(Aparencia.Corpos.FIXO, DE_TODOS))
			a[Mesh.ARRAY_CUSTOM0].append_array(PackedFloat32Array([osso_chapeu + 1 + k, 0, 0, 0]))
			a[Mesh.ARRAY_CUSTOM1].append_array(PackedFloat32Array([1, 0, 0, 0]))
			a[Mesh.ARRAY_CUSTOM2].append_array(PackedFloat32Array([cor.r * TRAMA_MEDIA, cor.g * TRAMA_MEDIA, cor.b * TRAMA_MEDIA]))
	return fechar(a)

func fechar(a: Array) -> ArrayMesh:
	var malha := ArrayMesh.new()
	var formato := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, formato)
	malha.custom_aabb = AABB(Vector3(-3,-1,-3),Vector3(6,8,6))
	malha.surface_set_material(0, material)
	return malha

# O corpo mais simples de cada tipo (corpos.gd) e o chapéu numa malha só: um lote desenha a vila misturada. UV.y diz
# de quem é a peça e o desenho recolhe as dos outros (INSTANCE_CUSTOM.w). A criança é a mesma peça do adulto, menor.
# O índice do osso e seu peso vão em CUSTOM0 e CUSTOM1; a cor do vértice em CUSTOM2, porque no lote o COLOR é da
# instância (vazio aqui, sairia preto).
const CORPOS_DE_LONGE = ["homem", "mulher"]
const DE_TODOS := 9.0
const TRAMA_MEDIA := 0.9

func montar(estilo: int, rig: Skeleton3D) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedFloat32Array()
	var uv := PackedVector2Array()
	var ids := PackedFloat32Array()
	var pesos := PackedFloat32Array()
	var indices := PackedInt32Array()
	var nomes := Aparencia.ossos_de((rig.get_node("BaseHuman") as MeshInstance3D).skin)
	for quem in CORPOS_DE_LONGE.size():
		var a := Aparencia.Corpos.de_longe(nomes, CORPOS_DE_LONGE[quem])
		var inicio := vertices.size()
		for j in a[Mesh.ARRAY_INDEX]:
			indices.append(inicio + j)
		vertices.append_array(a[Mesh.ARRAY_VERTEX])
		normais.append_array(a[Mesh.ARRAY_NORMAL])
		for j in a[Mesh.ARRAY_COLOR].size():
			var c: Color = a[Mesh.ARRAY_COLOR][j]
			# De perto o pano tem o grão da trama, que escurece um pouco; aqui vai a média dele.
			var pano := 1.0 if int(a[Mesh.ARRAY_TEX_UV][j].x * Aparencia.Corpos.PONTOS_DA_PALETA) == Aparencia.Corpos.PELE else TRAMA_MEDIA
			cores.append_array(PackedFloat32Array([c.r * pano, c.g * pano, c.b * pano]))
		ids.append_array(a[Mesh.ARRAY_BONES])
		pesos.append_array(a[Mesh.ARRAY_WEIGHTS])
		for p in a[Mesh.ARRAY_TEX_UV]:
			uv.append(Vector2(floori(p.x * Aparencia.Corpos.PONTOS_DA_PALETA), quem))
	var chapeu := []
	if estilo != 0:
		# Pelo nome: a ferramenta também fica presa no esqueleto, e vem antes do chapéu em quem trocou de ofício depois de trabalhar.
		chapeu = rig.get_node("Chapeu").find_children("*", "MeshInstance3D", true, false)
	for k in chapeu.size():
		var item: MeshInstance3D = chapeu[k]
		var malha: Mesh = item.mesh
		var mat: StandardMaterial3D = malha.surface_get_material(0)
		var linha := 6 + (estilo - 1) * 2 + mini(k, 1)
		if estilo == 1:
			linha = 6 if k < 2 else 7
		paleta.set_pixel(0, linha, mat.albedo_color)
		# As primitivas padrão têm milhares de triângulos mesmo num boné de poucos pixels.
		if malha is SphereMesh:
			malha = malha.duplicate()
			malha.radial_segments = 12
			malha.rings = 5
		elif malha is CylinderMesh:
			malha = malha.duplicate()
			malha.radial_segments = 12
			malha.rings = 0
		var a := malha.surface_get_arrays(0)
		var inicio := vertices.size()
		for j in a[Mesh.ARRAY_INDEX]:
			indices.append(inicio + j)
		vertices.append_array(item.transform * a[Mesh.ARRAY_VERTEX])
		var normal := item.basis.inverse().transposed()
		for n in a[Mesh.ARRAY_NORMAL]:
			normais.append((normal * n).normalized())
			cores.append_array(PackedFloat32Array([TRAMA_MEDIA, TRAMA_MEDIA, TRAMA_MEDIA]))
			ids.append_array(PackedFloat32Array([osso_chapeu,0,0,0]))
			pesos.append_array(PackedFloat32Array([1,0,0,0]))
			uv.append(Vector2(linha, DE_TODOS))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vertices
	arr[Mesh.ARRAY_NORMAL] = normais
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_CUSTOM0] = ids
	arr[Mesh.ARRAY_CUSTOM1] = pesos
	arr[Mesh.ARRAY_CUSTOM2] = cores
	arr[Mesh.ARRAY_INDEX] = indices
	material.set_shader_parameter("paleta", ImageTexture.create_from_image(paleta))
	return fechar(arr)

class Lote:
	var mm := MultiMesh.new()
	var fila := PackedColorArray()
	var posicoes: Array[Transform3D] = []

	func enviar() -> void:
		var n := posicoes.size()
		if n > mm.instance_count:
			mm.instance_count = maxi(8, nearest_po2(n))
		if mm.visible_instance_count != n:
			mm.visible_instance_count = n
		for i in n:
			mm.set_instance_transform(i, posicoes[i])
			mm.set_instance_custom_data(i, fila[i])
		fila.clear()
		posicoes.clear()

# No Compatibility o INSTANCE_CUSTOM chega à GPU em meia precisão (16 bits): inteiros só são
# exatos até 2048. As cores vão em dois canais de 6 bits; com um só, quem tinha a calça 4 e a
# camisa ímpar mudava de camisa ao entrar no lote. O quadro é contado dentro do clipe, abaixo de 140, com sobra de fração;
# qual é o clipe vai em 6 bits (MAX_CLIPES): cinco junto das cores e o último junto do corpo.
static func dados(quadro: float, cores: int, mulher := false, clipe := 0) -> Color:
	return Color(quadro, (cores & 63) | ((clipe & 31) << 6), cores >> 6, (1 if mulher else 0) | (clipe >> 5) << 1)

# A IA distante avança a cada três ou seis passos. Percorrer só o trecho já validado
# pela simulação, inclusive a rotação, sem extrapolar a rota ou arrastar teleportes.
static func interpolar(m: Rotinas.Morador, destino: Transform3D, dt: float) -> Transform3D:
	if destino == m.destino_visual:
		if m.restante_visual <= 0.0:
			return destino
	else:
		m.destino_visual = destino
		m.restante_visual = m.intervalo_visual
		if m.pose_visual.origin.distance_squared_to(destino.origin) > 1.44:
			m.restante_visual = 0.0
	if m.restante_visual <= dt:
		m.restante_visual = 0.0
		m.pose_visual = destino
	else:
		var peso := dt / m.restante_visual
		if m.pose_visual.basis == destino.basis:
			m.pose_visual.origin = m.pose_visual.origin.lerp(destino.origin, peso)
		else:
			m.pose_visual = m.pose_visual.interpolate_with(destino, peso)
		m.restante_visual -= dt
	return m.pose_visual

func atualizar(vila, dt: float) -> void:
	var grande: bool = vila.rotinas.moradores.size() > vila.rotinas.MINIMO_PARA_ESPACAR
	if not grande and lotes.is_empty():
		return
	if grande and not pronto:
		preparar(vila)
	var olho: Vector3 = vila.camera.global_position
	# O que o mouse acendia pode ter acabado de sumir: aqui ainda é o quadro antes de a mira trocar.
	var iluminado: Node3D = vila.iluminado if is_instance_valid(vila.iluminado) else null
	var segurado: Node3D = vila.segurado
	var carga: Node3D = vila.tutu.carga
	var voos: Dictionary = vila.voos
	for m: Rotinas.Morador in vila.rotinas.moradores:
		var corpo: Node3D = m.corpo
		var player: AnimationPlayer = m.player
		var pos := corpo.global_position
		var limite := DISTANCIA - (2.0 if m.em_lote else 0.0)
		var longe: bool = grande and corpo.visible and pos.distance_squared_to(olho) > limite * limite \
			and corpo != iluminado and corpo != segurado and corpo != carga \
			and corpo not in voos and m.estado not in ["suspenso","caido","em_chamas"] and clipes.has(player.current_animation)
		if longe != m.em_lote:
			m.em_lote = longe
			m.pose_visual = corpo.transform
			m.destino_visual = m.pose_visual
			m.restante_visual = 0.0
			if not longe:
				m.pacote.transform = Transform3D.IDENTITY
			m.postura.ossos.visible = not longe
			m.postura.ossos.process_mode = Node.PROCESS_MODE_DISABLED if longe else Node.PROCESS_MODE_INHERIT
			m.anim_pendente = 0.0
			if not longe and corpo.visible and player.is_playing():
				player.seek(player.current_animation_position, true)
		if not longe:
			continue
		if player.callback_mode_process != AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL:
			player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		# Regra de segurança (item 25): no lote o tempo da animação tem que andar. Player desligado
		# faz o seek() abaixo ficar parado no quadro zero, então quem está no lote sempre fica ligado.
		if not player.active:
			player.active = true
		var duracao := player.current_animation_length
		var t := fposmod(player.current_animation_position + dt * player.speed_scale, duracao)
		player.seek(t, false)
		var trecho: Vector2i = clipes[player.current_animation]
		var quadro := t / duracao * trecho.y
		var chave := Vector3i(floori(pos.x / SETOR), m.estilo, floori(pos.z / SETOR))
		var lote: Lote = lotes.get(chave)
		if lote == null:
			if not malhas.has(m.estilo):
				malhas[m.estilo] = montar(m.estilo, m.postura.ossos)
			lote = Lote.new()
			lotes[chave] = lote
			lote.mm.transform_format = MultiMesh.TRANSFORM_3D
			lote.mm.use_custom_data = true
			lote.mm.mesh = malhas[m.estilo]
			var no := MultiMeshInstance3D.new()
			no.multimesh = lote.mm
			vila.add_child(no)
		var desenho := interpolar(m, corpo.transform, dt)
		if m.carregando:
			m.pacote.transform = corpo.transform.affine_inverse() * desenho if m.restante_visual > 0.0 else Transform3D.IDENTITY
		if m.fora_do_lugar:
			desenho = desenho * m.desvio
		lote.posicoes.append(desenho)
		var clipe: int = numero[player.current_animation]
		lote.fila.append(dados(quadro, m.cores, m.mulher, clipe))
		var ferramenta: Lote = ferramentas.get(player.current_animation)
		if ferramenta:
			ferramenta.posicoes.append(desenho)
			ferramenta.fila.append(dados(quadro, 0, false, clipe))
	for lote in lotes.values():
		lote.enviar()
	for lote in lotes_de_ferramenta:
		lote.enviar()
