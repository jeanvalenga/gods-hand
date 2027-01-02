extends RefCounted

# O desenho do milagre da Gravidade, com a arte do GPTÉCO (referencias/milagre-gravidade, no ramo arte/milagre-gravidade). Só olha o
# que gravidade.gd diz (carga, tempo que falta, quem sobe, tronco) e nunca muda nada da regra. Todas as peças nascem uma vez, com a vila:
# por quadro só mudam números. O relógio é o da esfera (`passo`), que em pausa não anda.
#
# Núcleo, ramo e beira em cada alinhamento.
const CORES := {
	equilibrio = [Color("170e24"), Color("b79aff"), Color("fff0db")],
	aurora = [Color("122334"), Color("98d8ff"), Color("fff3b5")],
	eclipse = [Color("1c0c23"), Color("cd83f2"), Color("ffd1bc")],
}
# No fim do tempo, a luz do ramo e a roda se apagam juntas.
const APAGA := 0.3
# Quanto do aro o ramo cresce por segundo, e o tamanho da esfera antes de apertar o botão.
const CRESCE := 1.1
const GUARDADA := 0.6
const HALO_DE_NOITE := 0.6
# A roda: quatro arcos de COLUNAS passos, com uma sobra de cada lado pro traço não cortar, e as distâncias em que o chão é medido.
const ARCOS := 4
const COLUNAS := 15
const MEIO_ARCO := deg_to_rad(36.5)
const LINHAS: Array[float] = [0.72, 0.82, 0.92, 1.03]
const FIOS := 2
# A curva do fio, a distância e a altura dos dois que abraçam o tronco.
const CURVA := 0.28
const ABRACA := 0.95
const ALTO_NO_TRONCO := 1.7
# Passam na frente dos galhos baixos.
const NA_FRENTE := 2.2

var g
var v: Node3D
var esfera: Node3D
var roda := MeshInstance3D.new()
var fios: Array[MeshInstance3D] = []
# De noite, uma luz curta atrás do pé do que gira. Uma malha só pra todos.
var pes := MultiMeshInstance3D.new()
var tinta := ShaderMaterial.new()
var tinta_da_roda := ShaderMaterial.new()
var tinta_dos_pes: StandardMaterial3D
var cheio := 0.0
var tamanho := GUARDADA
var relogio := 0.0
var alturas := PackedVector4Array()
var medida_em := Vector3.INF

func _init(gravidade) -> void:
	g = gravidade
	v = g.v
	esfera = g.esfera
	esfera.name = "Gravidade"
	var quadro := QuadMesh.new()
	quadro.size = Vector2.ONE * 2.0
	tinta.shader = preload("res://gravidade.gdshader")
	# Por cima da roda e dos fios.
	tinta.render_priority = 2
	esfera.add_child(peca(MeshInstance3D.new(), quadro, tinta, 2.5))
	esfera.hide()
	v.add_child(esfera)
	tinta_da_roda.shader = preload("res://gravidade_roda.gdshader")
	roda.name = "RodaDaGravidade"
	v.add_child(peca(roda, malha_da_roda(), tinta_da_roda, 60.0))
	roda.hide()
	alturas.resize(ARCOS * COLUNAS)
	var fita := malha_do_fio()
	for k in FIOS:
		var cor := ShaderMaterial.new()
		cor.shader = preload("res://gravidade_fio.gdshader")
		cor.render_priority = 1
		var fio: MeshInstance3D = peca(MeshInstance3D.new(), fita, cor, 1000.0)
		fio.name = "FioDaGravidade%d" % k
		fio.hide()
		fios.append(fio)
		v.add_child(fio)
	var luz := QuadMesh.new()
	luz.size = Vector2.ONE * 1.9
	tinta_dos_pes = v.milagres.efeitos.tinta_efeito("ffffff")
	tinta_dos_pes.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tinta_dos_pes.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	tinta_dos_pes.albedo_texture = v.milagres.efeitos.textura_suave(false)
	luz.material = tinta_dos_pes
	pes.multimesh = MultiMesh.new()
	pes.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	pes.multimesh.mesh = luz
	pes.multimesh.instance_count = g.CABEM
	pes.multimesh.visible_instance_count = 0
	pes.custom_aabb = AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0)
	pes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.add_child(pes)

# O shader muda o lugar dos pontos, então a caixa vem daqui.
func peca(no: MeshInstance3D, malha: Mesh, cor: Material, caixa: float) -> MeshInstance3D:
	no.mesh = malha
	no.material_override = cor
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.custom_aabb = AABB(Vector3.ONE * -caixa, Vector3.ONE * caixa * 2.0)
	return no

func materiais() -> Array:
	return [tinta, tinta_da_roda, fios[0].material_override, tinta_dos_pes]

# A mesma passagem da névoa da Cura e da borda da área.
func cores() -> Array:
	var a: float = v.deus.fracao()
	var fim: Array = CORES.aurora if a > 0.0 else CORES.eclipse
	return range(3).map(func(k): return CORES.equilibrio[k].lerp(fim[k], sqrt(absf(a))))

func pintar(cor: ShaderMaterial, c: Array) -> void:
	cor.set_shader_parameter("cor_nucleo", c[0])
	cor.set_shader_parameter("cor_ramo", c[1])
	cor.set_shader_parameter("cor_beira", c[2])

# Quanto do aro a carga acende: 18° por unidade, 90° por pessoa.
func alvo() -> float:
	return minf(1.0, float(g.carga()) / g.CABEM) if g.aberta else 0.0

func abertura() -> float:
	return clampf(1.0 - g.resta / g.SOME, 0.0, 1.0) if g.aberta else 0.0

func luz_que_resta() -> float:
	return clampf(g.resta / APAGA, 0.0, 1.0) if g.aberta else 1.0

# `real`: segundos de verdade, nenhum em pausa.
func passo(real: float) -> void:
	relogio += real
	cheio = move_toward(cheio, alvo(), CRESCE * real)
	tamanho = move_toward(tamanho, 1.0 if g.aberta else GUARDADA, 3.0 * real)

# Fechou: some tudo no mesmo instante. Se ela continuar escolhida, a esfera e a roda voltam no próximo quadro.
func limpar() -> void:
	cheio = 0.0
	esfera.hide()
	roda.hide()
	for fio in fios:
		fio.hide()
	pes.multimesh.visible_instance_count = 0

# Depois de a mão e o que gira se moverem no quadro. `onde`: o chão apontado; nulo esconde a roda.
func desenhar(mostrar: bool, onde: Variant) -> void:
	esfera.visible = mostrar and v.mao.mao.visible and v.mao.ponto.is_finite()
	roda.visible = mostrar and onde != null
	var c := cores() if mostrar else []
	if esfera.visible:
		esfera.position = g.centro
		esfera.scale = Vector3.ONE * tamanho
		pintar(tinta, c)
		tinta.set_shader_parameter("cheio", cheio)
		tinta.set_shader_parameter("abre", abertura())
		tinta.set_shader_parameter("luz", luz_que_resta())
		tinta.set_shader_parameter("halo", lerpf(1.0, HALO_DE_NOITE, v.ceu.escuro))
		tinta.set_shader_parameter("balanco", 0.05 * sin(relogio * 0.9))
	if roda.visible:
		assentar(onde)
		pintar(tinta_da_roda, c)
		tinta_da_roda.set_shader_parameter("luz", luz_que_resta())
	desenhar_fios(c)
	desenhar_pes(c)

# --- A roda ------------------------------------------------------------------------------------------

func angulo(arco: int, coluna: int) -> float:
	return TAU * arco / ARCOS + lerpf(-MEIO_ARCO, MEIO_ARCO, float(coluna) / (COLUNAS - 1))

func malha_da_roda() -> ArrayMesh:
	var pontos := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var indices := PackedInt32Array()
	var n := LINHAS.size()
	for arco in ARCOS:
		for coluna in COLUNAS:
			var a := angulo(arco, coluna)
			for linha in n:
				pontos.append(Vector3(cos(a), 0, sin(a)) * LINHAS[linha] * g.ALCANCE)
				uv.append(Vector2(a - TAU * arco / ARCOS, LINHAS[linha]))
				uv2.append(Vector2(arco * COLUNAS + coluna, linha))
				if coluna > 0 and linha > 0:
					var k := pontos.size() - 1
					indices.append_array([k, k - 1, k - n, k - 1, k - n - 1, k - n])
	return malha(pontos, uv, uv2, indices)

# A roda acompanha o chão: as alturas só são medidas de novo quando ela sai do lugar.
func assentar(onde: Vector3) -> void:
	if onde.is_equal_approx(medida_em):
		return
	medida_em = onde
	roda.position = onde
	for arco in ARCOS:
		for coluna in COLUNAS:
			var a := angulo(arco, coluna)
			var rumo := Vector2(cos(a), sin(a)) * float(g.ALCANCE)
			var h := Vector4()
			for linha in 4:
				var p := Vector2(onde.x, onde.z) + rumo * LINHAS[linha]
				h[linha] = maxf(0.0, v.relevo.com_a_terra(p, v.relevo.altura_em(p.x, p.y))) - onde.y
			alturas[arco * COLUNAS + coluna] = h
	tinta_da_roda.set_shader_parameter("alturas", alturas)

# --- Os fios -----------------------------------------------------------------------------------------

func malha_do_fio() -> ArrayMesh:
	var pontos := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var indices := PackedInt32Array()
	for canto in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		uv.append(canto)
		uv2.append(Vector2.RIGHT)
	indices.append_array([0, 1, 2, 1, 3, 2])
	for k in 25:
		for lado in [-1, 1]:
			uv.append(Vector2(k / 24.0, lado))
			uv2.append(Vector2.ZERO)
		if k > 0:
			var i := uv.size() - 4
			indices.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
	pontos.resize(uv.size())
	return malha(pontos, uv, uv2, indices)

func malha(pontos: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, indices: PackedInt32Array) -> ArrayMesh:
	var partes := []
	partes.resize(Mesh.ARRAY_MAX)
	partes[Mesh.ARRAY_VERTEX] = pontos
	partes[Mesh.ARRAY_TEX_UV] = uv
	partes[Mesh.ARRAY_TEX_UV2] = uv2
	partes[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes)
	return m

# Os dois que entraram por último e ainda sobem ou, puxando um tronco, os dois em volta da base dele.
func desenhar_fios(c: Array) -> void:
	for fio in fios:
		fio.hide()
	if c.is_empty() or not g.aberta or not esfera.visible:
		return
	var lado: Vector3 = v.camera.global_basis.x
	if is_instance_valid(g.tronco) and g.puxando_tronco > 0.0:
		var sobe := smoothstep(0.0, 1.0, g.puxando_tronco / g.ARRANCA)
		for k in FIOS:
			var para := lado * (1.0 if k == 0 else -1.0)
			var chao: Vector3 = g.tronco.position + para * ABRACA
			chao.y = v.relevo.altura_em(chao.x, chao.z)
			var pe: Vector3 = g.tronco.position + para * 0.3 + Vector3.UP * lerpf(0.5, ALTO_NO_TRONCO, sobe)
			ligar(fios[k], c, chao, pe, para * CURVA, 1.0, 0.0, smoothstep(0.0, 0.3, g.puxando_tronco))
		return
	var usados := 0
	for k in range(g.itens.size() - 1, -1, -1):
		var i: Dictionary = g.itens[k]
		if i.sobe >= 1.0 or usados == FIOS or not g.valido(i):
			continue
		ligar(fios[usados], c, i.de, i.no.position, lado * CURVA * (1.0 if k % 2 else -1.0), 0.0,
			smoothstep(0.65, 1.0, i.sobe), smoothstep(0.0, 0.12, i.sobe) * (1.0 - smoothstep(0.8, 1.0, i.sobe)))
		usados += 1

func ligar(fio: MeshInstance3D, c: Array, de: Vector3, ate: Vector3, curva: Vector3, abraca: float, solta: float, forca: float) -> void:
	var cor: ShaderMaterial = fio.material_override
	cor.set_shader_parameter("cor_ramo", c[1])
	cor.set_shader_parameter("cor_beira", c[2])
	cor.set_shader_parameter("de", de)
	cor.set_shader_parameter("ate", ate)
	cor.set_shader_parameter("curva", curva)
	cor.set_shader_parameter("abraca", abraca)
	cor.set_shader_parameter("frente", lerpf(0.25, NA_FRENTE, abraca))
	cor.set_shader_parameter("solta", solta)
	cor.set_shader_parameter("forca", forca * luz_que_resta())
	fio.show()

# --- O pé do que gira, de noite ----------------------------------------------------------------------

func desenhar_pes(c: Array) -> void:
	var quantos := 0
	var forca: float = 0.5 * smoothstep(0.35, 0.9, v.ceu.escuro) * luz_que_resta()
	if not c.is_empty() and esfera.visible and forca > 0.0:
		tinta_dos_pes.albedo_color = Color(c[1].r * c[1].r, c[1].g * c[1].g, c[1].b * c[1].b, forca)
		for i in g.itens:
			if quantos < g.CABEM and g.valido(i):
				# Atrás dele, pra não pôr luz por cima da silhueta.
				var p: Vector3 = i.no.position + Vector3.UP * 0.25
				pes.multimesh.set_instance_transform(quantos, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * i.sobe), p + v.camera.global_position.direction_to(p) * 0.7))
				quantos += 1
	pes.multimesh.visible_instance_count = quantos
