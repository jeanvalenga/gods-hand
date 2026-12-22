extends RefCounted

const Escala = preload("res://escala.gd")
const HUD = preload("res://hud.gd")

const NUVEM = preload("res://nuvem.gd")
const CUSTO = 40
const ARVORE = preload("res://modelos/arvore.glb")
var vila: Node3D
var escolha := ""
var pressionou := false
var bola: Node3D
# T1: o alinhamento é do deus.
var alinhamento: int:
	get:
		return vila.deus.alinhamento
	set(valor):
		vila.deus.alinhamento = valor
var chuvas: Array[Dictionary] = []
var incendios := {}
var brotos: Dictionary[Node3D, float] = {}
# U2: os milagres têm barra própria, embaixo à direita, junto dos controles da câmera.
var barra := HBoxContainer.new()
var mira := MeshInstance3D.new()
# M6: chama acesa na mão enquanto o milagre do fogo está escolhido e ainda não virou bola.
var efeitos := preload("res://particulas.gd").new()
var plasma := ShaderMaterial.new()
var chama_na_mao := Node3D.new()

func _init(cena: Node3D) -> void:
	vila = cena
	barra.name = "Milagres"
	barra.add_theme_constant_override("separation", 8)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for nome in ["Chuva", "Fogo"]:
		var b := Button.new()
		b.toggle_mode = true
		b.name = nome
		b.text = tr(nome) + "\n" + tr("CUSTO_FE") % CUSTO
		b.theme_type_variation = "BotaoFrio"
		b.custom_minimum_size = Vector2(126, 66)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.focus_mode = Control.FOCUS_NONE
		barra.add_child(b)
	var anel := TorusMesh.new()
	anel.outer_radius = 10
	anel.inner_radius = 9.75
	mira.mesh = anel
	mira.material_override = tinta("69ccff")
	mira.hide()
	vila.add_child(mira)
	var nucleo := MeshInstance3D.new()
	var esfera_chama := SphereMesh.new()
	esfera_chama.radius = 0.57
	esfera_chama.height = 1.14
	nucleo.mesh = esfera_chama
	plasma.shader = preload("res://nucleo_fogo.gdshader")
	nucleo.material_override = plasma
	nucleo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chama_na_mao.add_child(nucleo)
	var labaredas := efeitos.particulas("ff6418", 0.38, 3.1)
	labaredas.amount = 20
	labaredas.lifetime = 0.4
	(labaredas.mesh as QuadMesh).size = Vector2(0.84,1.23)
	chama_na_mao.add_child(labaredas)
	chama_na_mao.hide()
	vila.add_child(chama_na_mao)

func tinta(cor: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(cor)
	return mat

func cancelar() -> void:
	escolha = ""
	pressionou = false
	mira.hide()
	vila.construcao.aviso.text = ""
	if bola:
		bola.queue_free()
		vila.segurado = null
		bola = null

func mirar(p: Variant) -> void:
	mira.visible = escolha == "Chuva" and p != null
	if mira.visible:
		mira.position = p + Vector3.UP * 0.3
	chama_na_mao.visible = escolha == "Fogo" and bola == null and p != null
	for nome in ["Chuva", "Fogo"]:
		var b: Button = barra.get_node(nome)
		# Sem fé o botão fica desativado de verdade (U1); o clique ainda explica o motivo.
		b.disabled = vila.rotinas.fe < CUSTO
		b.button_pressed = escolha == nome
	avisar_falta_de_fe()

# Os botões de milagre ignoram o mouse (o clique é tratado em mouse()), então a dica de falta
# de fé aparece no lugar das mensagens, enquanto o cursor está sobre um botão desativado.
var avisando_fe := false

func avisar_falta_de_fe() -> void:
	var c = vila.construcao
	var sobre := false
	for nome in ["Chuva", "Fogo"]:
		var b: Button = barra.get_node(nome)
		sobre = sobre or (b.disabled and b.get_global_rect().has_point(vila.cursor))
	if sobre and c.tipo == "" and escolha == "":
		c.aviso.text = tr("DICA_FALTA_FE") % ceili(CUSTO - vila.rotinas.fe)
		avisando_fe = true
	elif avisando_fe:
		avisando_fe = false
		if c.tipo == "" and escolha == "":
			c.aviso.text = ""

# Chamado depois da mão se mover no quadro, para a chama não ficar um quadro atrás.
func seguir_mao() -> void:
	var ponta: Vector3 = vila.mao.ponto
	if not ponta.is_finite():
		chama_na_mao.hide()
	elif chama_na_mao.visible:
		chama_na_mao.position = ponta
		chama_na_mao.scale = Vector3.ONE * (0.96 + 0.05 * sin(vila.tempo * 19.0) + 0.035 * sin(vila.tempo * 31.0))

func mouse(e: InputEventMouseButton, p: Variant) -> bool:
	if e.button_index != MOUSE_BUTTON_LEFT:
		return false
	var c = vila.construcao
	if e.pressed:
		for nome in ["Chuva", "Fogo"]:
			if barra.get_node(nome).get_global_rect().has_point(e.position):
				var repetir: bool = escolha == nome
				c.cancelar()
				cancelar()
				if vila.rotinas.fe < CUSTO:
					c.aviso.text = tr("FALTA_FE_TEMPLO")
				elif not repetir:
					escolha = nome
					c.aviso.text = tr("AVISO_CHUVA" if nome == "Chuva" else "AVISO_FOGO") + "   •   " + tr("ESC_CANCELA")
				return true
		if c.barra.get_global_rect().has_point(e.position):
			return false
		if barra.get_global_rect().has_point(e.position):
			return true
	if escolha == "":
		return false
	var valido: bool = p != null and not c.barra.get_global_rect().has_point(e.position) and not barra.get_global_rect().has_point(e.position)
	if e.pressed:
		pressionou = valido
	var criar_bola := escolha == "Fogo" and e.pressed
	var iniciar_chuva := escolha == "Chuva" and not e.pressed
	if pressionou and valido and (criar_bola or iniciar_chuva):
		cancelar()
		if vila.rotinas.fe < CUSTO:
			return true
		if criar_bola:
			bola = bola_de_fogo(p)
			vila.segurado = bola
			vila.origem = p
			vila.clique = e.position
			vila.vista_no_clique = vila.camera.global_transform
			vila.historico.clear()
			vila.amostrar(p)
		else:
			vila.rotinas.fe -= CUSTO
			chover(p)
			vila.som.tocar("chuva")
	if not e.pressed:
		pressionou = false
	return true

# Lançamento: clarão na mão e um rastro de fogo e fumaça que fica para trás no ar.
func lancar(fogo: Node3D) -> void:
	# Cobrar apenas ao lançar.
	vila.rotinas.fe -= CUSTO
	var rastro := efeitos.particulas("ff7a1c", 0.12, 0.6)
	rastro.name = "Rastro"
	rastro.local_coords = false
	rastro.amount = 40
	rastro.lifetime = 0.5
	rastro.direction = Vector3.UP
	rastro.spread = 180
	rastro.scale_amount_min = 0.5
	rastro.scale_amount_max = 1.0
	(rastro.mesh as QuadMesh).size = Vector2(0.46,0.46)
	fogo.add_child(rastro)
	clarao(fogo.position, 0.9, "ffd27a", 0.25)

func clarao(p: Vector3, tamanho: float, cor: String, duracao: float) -> void:
	var luz := esfera(p, Vector3.ONE * tamanho * 0.3, cor)
	var mat := luz.material_override as StandardMaterial3D
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var giro := luz.create_tween().set_parallel()
	giro.tween_property(luz, "scale", Vector3.ONE * tamanho * 2, duracao)
	giro.tween_property(mat, "albedo_color:a", 0.0, duracao)
	giro.chain().tween_callback(luz.queue_free)

func bola_de_fogo(p: Vector3) -> Node3D:
	var fogo := esfera(p,Vector3.ONE * 0.57,"ffe185")
	fogo.material_override = plasma
	fogo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fogo.add_child(efeitos.particulas("ff6418",0.3,3))
	return fogo

func esfera(p: Vector3, tamanho: Vector3, cor: String) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = SphereMesh.new()
	n.scale = tamanho * 2
	n.position = p
	n.material_override = tinta(cor)
	vila.add_child(n)
	return n

func chover(p: Vector3) -> void:
	alinhamento = mini(100, alinhamento + 4)
	vila.missao("Chuva")
	var nuvem := Node3D.new()
	vila.add_child(nuvem)
	nuvem.position = p + Vector3.UP * 24
	var vapor := NUVEM.new()
	nuvem.add_child(vapor)
	var gotas := efeitos.particulas("85d5ff",8,-30)
	nuvem.add_child(gotas)
	gotas.emitting = false
	# Amostrar o relevo uma única vez por chuva. Um emissor para todos os respingos.
	var pontos := PackedVector3Array()
	for i in range(0, gotas.amount, 5):
		var solo = vila.solo_em(p + gotas.emission_points[i])
		if solo != null:
			pontos.append(solo - nuvem.position + Vector3.UP * 0.04)
	var respingos := efeitos.particulas("bcdeff", 0.1, 1.9)
	respingos.emitting = false
	respingos.amount = 24
	respingos.lifetime = 0.26
	respingos.spread = 45
	respingos.gravity = Vector3.DOWN * 14
	respingos.scale_amount_min = 0.12
	respingos.scale_amount_max = 0.25
	if not pontos.is_empty():
		respingos.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		respingos.emission_points = pontos
	nuvem.add_child(respingos)
	chuvas.append({centro=p, nuvem=nuvem, vapor=vapor, gotas=gotas, respingos=respingos, tempo=NUVEM.DURACAO, espera=0.6, total=0, limite=randi_range(4,5), espera_flor=0.3, total_flores=0})

func brotar(centro: Vector3) -> bool:
	for tentativa in 8:
		var p := centro + Vector3.RIGHT.rotated(Vector3.UP,randf()*TAU)*randf_range(1,9)
		var q := Vector2(p.x,p.z)
		if not vila.chao_de_arvore(p):
			continue
		if q.distance_to(vila.rotinas.plano(vila.get_node("Templo").position)) < 9:
			continue
		var arvore := ARVORE.instantiate() as Node3D
		vila.add_child(arvore)
		arvore.position = vila.solo_em(p)
		vila.registrar(arvore)
		arvore.scale = Vector3.ONE * 0.01
		brotos[arvore] = 0.0
		return true
	return false

func explodir(p: Vector3) -> void:
	vila.som.tocar("fogo")
	var mar := p.y <= 0
	var efeito := efeitos.particulas("eeeeee" if mar else "ff7b24",2,9)
	efeito.one_shot = true
	efeito.explosiveness = 1
	efeito.spread = 90
	efeito.position = p
	vila.add_child(efeito)
	efeito.finished.connect(efeito.queue_free)
	# M6: clarão e fumaça subindo deixam a explosão mais bonita.
	clarao(p + Vector3.UP * 0.6, 3.2, "eef6ff" if mar else "ffcf6a", 0.35)
	var fumaca := efeitos.particulas("bdbdbd" if mar else "5d5753", 1.6, 2.2)
	fumaca.one_shot = true
	fumaca.explosiveness = 0.7
	fumaca.amount = 18
	fumaca.lifetime = 1.6
	(fumaca.mesh as QuadMesh).size = Vector2(1.6,1.6)
	fumaca.position = p + Vector3.UP * 0.5
	vila.add_child(fumaca)
	fumaca.finished.connect(fumaca.queue_free)
	if mar:
		vila.missao("Fogo")
		return
	alinhamento = maxi(-100, alinhamento - 8)
	var r = vila.rotinas
	var centro := Vector2(p.x,p.z)
	vila.missao("Fogo")
	if centro.distance_to(r.plano(vila.tutu.corpo.position)) < 9:
		vila.tutu.reagir(false)
	r.assustar(centro)
	for n: Node3D in r.reservas.keys() + brotos.keys():
		if n == vila.tutu.carga or n == vila.segurado or n in vila.voos or n in incendios or n.scene_file_path.ends_with("/pedra.glb"):
			continue
		if centro.distance_to(r.plano(n.position)) < 7:
			for m in r.moradores:
				if m.fonte == n:
					m.esperar()
			incendiar(n,randf_range(3,4.5))

func incendiar(n: Node3D, tempo: float) -> void:
	var chamas := efeitos.particulas("ff6718",0.9,6)
	n.add_child(chamas)
	incendios[n] = {tempo=tempo, chamas=chamas}

# Chamas e fumaça pequenas no corpo do aldeão. O suporte desfaz a escala do modelo e aplica a da
# escala B: chamas e altura (0,9 m antes, no meio do corpo) encolhem junto com o aldeão.
func chamas_de_pessoa(corpo: Node3D) -> Node3D:
	var suporte := Node3D.new()
	suporte.scale = Vector3.ONE * Escala.ALDEAO / corpo.scale.x
	suporte.position = Vector3.UP * 0.9 * Escala.ALDEAO / corpo.scale.x
	# As partículas ficam no mundo (deixam rastro quando ele corre), então a escala do suporte não muda o
	# tamanho delas: chama, fumaça e velocidade de subida encolhem aqui.
	var fogo := efeitos.particulas("ff6718", 0.25, 2.5 * Escala.ALDEAO)
	fogo.amount = 16
	fogo.lifetime = 0.45
	(fogo.mesh as QuadMesh).size = Vector2(0.54,0.89) * Escala.ALDEAO
	suporte.add_child(fogo)
	var fumaca := efeitos.particulas("6f6a66", 0.2, 1.6 * Escala.ALDEAO)
	fumaca.amount = 8
	fumaca.lifetime = 1.1
	fumaca.position = Vector3.UP * 0.5
	(fumaca.mesh as QuadMesh).size = Vector2(0.66,0.66) * Escala.ALDEAO
	suporte.add_child(fumaca)
	corpo.add_child(suporte)
	return suporte

# Fogo apagado: sobra só uma fumacinha que some sozinha.
func fumacinha(corpo: Node3D) -> void:
	var fumaca := efeitos.particulas("8a8580", 0.2 * Escala.ALDEAO, 1.2 * Escala.ALDEAO)
	fumaca.amount = 8
	fumaca.lifetime = 1.4
	fumaca.one_shot = true
	fumaca.explosiveness = 0.3
	(fumaca.mesh as QuadMesh).size = Vector2(0.66,0.66) * Escala.ALDEAO
	fumaca.position = corpo.position + Vector3.UP * 1.2 * Escala.ALDEAO
	vila.add_child(fumaca)
	fumaca.finished.connect(fumaca.queue_free)

func apagar(n: Node3D) -> void:
	if n in incendios:
		incendios[n].chamas.queue_free()
		incendios.erase(n)

func atualizar(dt: float) -> void:
	for n in brotos.keys():
		brotos[n] = minf(1, brotos[n] + dt * 0.35)
		n.scale = Vector3.ONE * maxf(0.01, 1 - pow(1 - brotos[n],3)) * Escala.ARVORE
		if brotos[n] >= 1:
			brotos.erase(n)
			vila.rotinas.reservas[n] = 12
	for i in range(chuvas.size()-1,-1,-1):
		var r := chuvas[i]
		r.tempo -= dt
		if r.tempo <= 0:
			r.nuvem.queue_free()
			chuvas.remove_at(i)
			continue
		r.vapor.atualizar(r.tempo)
		r.gotas.emitting = r.tempo < 8.5 and r.tempo > 0.8
		r.respingos.emitting = r.tempo < 7.8 and r.tempo > 0.2 and not r.respingos.emission_points.is_empty()
		if not r.gotas.emitting:
			continue
		r.espera -= dt
		if r.espera <= 0 and r.total < r.limite:
			r.espera = 1.35
			if brotar(r.centro):
				r.total += 1
		# 3C: a chuva adianta um estágio dos campos de trigo em volta (uma vez por safra).
		vila.campos.chover(r.centro)
		# M7: flores e mato brotam aos poucos na grama livre em volta.
		r.espera_flor -= dt
		if r.espera_flor <= 0:
			r.espera_flor = 0.35
			brotar_flores(r)
		for n in incendios.keys():
			if vila.rotinas.plano(n.position).distance_to(vila.rotinas.plano(r.centro)) < 10:
				apagar(n)
		for m in vila.rotinas.moradores:
			if m.estado == "em_chamas" and vila.rotinas.plano(m.corpo.position).distance_to(vila.rotinas.plano(r.centro)) < 10:
				vila.rotinas.apagar_fogo(m)
	for n in incendios.keys():
		incendios[n].tempo -= dt
		if incendios[n].tempo <= 0:
			vila.remover_arvore(n)

# M7 · A chuva faz brotar flores e tufos de mato na grama livre. Os tufos ficam em canteiros por
# região de 24 m dentro do nó Mato, então as estradas limpam as flores como limpam o mato.
# Nenhum tufo nasce a menos de 0,5 m de outro, e cada região tem um teto, então chover muito no
# mesmo lugar não multiplica malhas nem incha o save.
const MAX_FLORES_POR_CHUVA := 40
const MAX_FLORES_POR_REGIAO := 260
const REGIAO := 24.0
const ESPACO_FLOR := 0.5
const CORES_FLOR := ["ffd54a", "f4f1e8", "f48fb1", "b39ddb", "e57373"]
const VERDES_FLOR := ["6aa84f", "8bc34a"]
var canteiros := {}
# Onde já há tufo, em células de 0,5 m, valendo para todos os canteiros (a vizinhança cruza regiões).
var ocupado_flores := {}

func brotar_flores(r: Dictionary) -> void:
	if r.total_flores >= MAX_FLORES_POR_CHUVA:
		return
	var mudou := {}
	var novos := 0
	for tentativa in 8:
		if novos >= 3 or r.total_flores >= MAX_FLORES_POR_CHUVA:
			break
		var p: Vector3 = r.centro + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.5, 9)
		if not lugar_de_flor(p):
			continue
		var solo: Vector3 = vila.solo_em(p)
		var canteiro := canteiro_de(solo)
		var tufos: Array = canteiro.get_meta("tufos")
		if tufos.size() >= MAX_FLORES_POR_REGIAO or tem_tufo_perto(canteiro, solo):
			continue
		var tufo := {p=solo, flor=randf() < 0.4, cor=randi() % CORES_FLOR.size(), altura=randf_range(0.8, 1.25), giro=randf() * TAU}
		tufos.append(tufo)
		marcar_tufo(canteiro, tufo)
		mudou[canteiro] = true
		novos += 1
		r.total_flores += 1
	for canteiro in mudou:
		desenhar_canteiro(canteiro)

func lugar_de_flor(p: Vector3) -> bool:
	var solo = vila.solo_em(p)
	return solo != null and solo.y > 1.9 and vila.construcao.lugar_de_arvore(Vector2(p.x, p.z))

func chave_da_regiao(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / REGIAO), floori(p.z / REGIAO))

func canteiro_de(p: Vector3) -> MeshInstance3D:
	var chave := chave_da_regiao(p)
	if chave in canteiros and is_instance_valid(canteiros[chave]):
		return canteiros[chave]
	var canteiro := MeshInstance3D.new()
	canteiro.name = "FloresDaChuva"
	canteiro.set_meta("tufos", [])
	canteiro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vila.get_node("Mato").add_child(canteiro, true)
	canteiros[chave] = canteiro
	return canteiro

func celula_de_flor(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / ESPACO_FLOR), floori(p.z / ESPACO_FLOR))

func marcar_tufo(_canteiro: MeshInstance3D, tufo: Dictionary) -> void:
	var celula := celula_de_flor(tufo.p)
	if celula in ocupado_flores:
		ocupado_flores[celula].append(tufo.p)
	else:
		ocupado_flores[celula] = [tufo.p]

func tem_tufo_perto(_canteiro: MeshInstance3D, p: Vector3) -> bool:
	var ocupado := ocupado_flores
	var celula := celula_de_flor(p)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for q: Vector3 in ocupado.get(celula + Vector2i(dx, dz), []):
				if Vector2(q.x - p.x, q.z - p.z).length() < ESPACO_FLOR:
					return true
	return false

# Os tufos que ficaram sob estrada ou construção saem da lista ao redesenhar e ao salvar.
func podar(canteiro: MeshInstance3D) -> void:
	var tufos: Array = canteiro.get_meta("tufos")
	var vivos := tufos.filter(func(t): return vila.construcao.lugar_de_arvore(Vector2(t.p.x, t.p.z)))
	if vivos.size() == tufos.size():
		return
	canteiro.set_meta("tufos", vivos)
	remarcar_flores()

# Refaz a vizinhança a partir dos canteiros que existem (depois de podar ou de apagar canteiros).
func remarcar_flores() -> void:
	ocupado_flores = {}
	for chave in canteiros:
		if is_instance_valid(canteiros[chave]) and not canteiros[chave].is_queued_for_deletion():
			for t in canteiros[chave].get_meta("tufos"):
				marcar_tufo(canteiros[chave], t)

func desenhar_canteiro(canteiro: MeshInstance3D) -> void:
	podar(canteiro)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in canteiro.get_meta("tufos"):
		var base: Vector3 = canteiro.to_local(t.p)
		var verde := Color(VERDES_FLOR[0]).lerp(Color(VERDES_FLOR[1]), fposmod(t.giro, 1.0))
		# Folhas: três lâminas finas em volta do centro.
		for i in 3:
			var lado := Vector3.RIGHT.rotated(Vector3.UP, t.giro + i * TAU / 3) * 0.07
			var topo: Vector3 = base + Vector3.UP * 0.42 * t.altura + lado.rotated(Vector3.UP, PI / 2) * 1.6
			lamina(st, base - lado, base + lado, topo, verde.darkened(0.25), verde)
		if t.flor:
			var cor := Color(CORES_FLOR[t.cor])
			var centro: Vector3 = base + Vector3.UP * 0.5 * t.altura
			lamina(st, base + Vector3(0.02, 0, 0), base - Vector3(0.02, 0, 0), centro, verde.darkened(0.2), verde)
			for i in 2:
				var eixo := Vector3.RIGHT.rotated(Vector3.UP, t.giro + i * PI / 2) * 0.1
				for v in [centro - eixo, centro + Vector3.UP * 0.1, centro + eixo, centro + eixo, centro - Vector3.UP * 0.06, centro - eixo]:
					st.set_color(cor)
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
	if canteiro.get_meta("tufos").is_empty():
		canteiro.mesh = null
		return
	st.index()
	var malha := st.commit()
	var tinta_flor := StandardMaterial3D.new()
	tinta_flor.vertex_color_use_as_albedo = true
	tinta_flor.cull_mode = BaseMaterial3D.CULL_DISABLED
	tinta_flor.roughness = 1.0
	malha.surface_set_material(0, tinta_flor)
	canteiro.mesh = malha

func lamina(st: SurfaceTool, a: Vector3, b: Vector3, topo: Vector3, embaixo: Color, em_cima: Color) -> void:
	for par in [[a, embaixo], [b, embaixo], [topo, em_cima]]:
		st.set_color(par[1])
		st.set_normal(Vector3.UP)
		st.add_vertex(par[0])

# Save enxuto: 7 números por tufo (x, y, z, flor, cor, altura, giro).
func flores_salvas() -> PackedFloat32Array:
	var lista := PackedFloat32Array()
	for canteiro in vila.get_node("Mato").get_children():
		if not canteiro.has_meta("tufos"):
			continue
		podar(canteiro)
		for t in canteiro.get_meta("tufos"):
			lista.append_array([t.p.x, t.p.y, t.p.z, 1.0 if t.flor else 0.0, t.cor, t.altura, t.giro])
	return lista

# Aceita o formato enxuto e a lista de dicionários dos saves da primeira versão da M7.
func restaurar_flores(dados: Variant) -> void:
	var lista := []
	if dados is PackedFloat32Array:
		for i in range(0, dados.size() - 6, 7):
			lista.append({p=Vector3(dados[i], dados[i+1], dados[i+2]), flor=dados[i+3] > 0.5, cor=int(dados[i+4]), altura=dados[i+5], giro=dados[i+6]})
	elif dados is Array:
		lista = dados.duplicate(true)
	remarcar_flores()
	var mudou := {}
	for t in lista:
		var canteiro := canteiro_de(t.p)
		var tufos: Array = canteiro.get_meta("tufos")
		if tufos.size() >= MAX_FLORES_POR_REGIAO or tem_tufo_perto(canteiro, t.p):
			continue
		tufos.append(t)
		marcar_tufo(canteiro, t)
		mudou[canteiro] = true
	for canteiro in mudou:
		desenhar_canteiro(canteiro)
