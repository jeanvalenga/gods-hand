extends RefCounted

# Milagre da Cura (Jean, 2 jan 2027): uma névoa parada no lugar, com a arte do GPTÉCO em ui/cura. Quem é do povo e está
# dentro recupera vida por `vida.curar`; duas névoas no mesmo lugar curam como uma. O botão e a fé ficam em milagres.gd.
const RAIO := 8.0
const DURA := 10.0
# Parte da vida máxima por segundo.
const POR_SEGUNDO := 0.05
# A primeira e a última parte, em segundos: a névoa brota e some. Só no desenho: a cura vale desde o começo, na área toda.
const FASE := 1.0
# Névoa e fios de luz em cada alinhamento.
const CORES := {
	equilibrio = [Color("26ca98"), Color("eeffbb")],
	aurora = [Color("76da79"), Color("fff3a0")],
	eclipse = [Color("9360da"), Color("81ffe0")],
}
const SINAL := Color("fffed0")
const BORDA := Color("16483a")
# As três camadas da malha, em metros acima do chão: abaixo da cintura do aldeão.
const CAMADAS := [0.10, 0.24, 0.40]
const AROS := 14
const GOMOS := 40
const DE_NOITE := 0.65
# Onde o broto de luz flutua, no espaço da mão: por baixo, na ponta dos dedos, porque no meio da palma a própria mão o tapava
# na câmera do jogo. E a altura e o tamanho com que ele pousa.
const NA_MAO := Vector3(0.1, -0.55, -3.9)
const NO_CHAO := 0.35
const POUSADO := 0.7

var v: Node3D
# {centro, tempo (o que falta), util, no, material, broto, de}
var nevoas: Array[Dictionary] = []
# Quem ganhou vida no último passo: é em cima deles que o sinal aparece (ui/barras_de_vida.gd).
var curando := {}
# O broto de luz na mão, enquanto o milagre está escolhido.
var na_mao: Node3D

func _init(vila: Node3D) -> void:
	v = vila
	na_mao = broto()
	na_mao.hide()
	v.add_child(na_mao)

# `tempo` e `util` só vêm do save. `de`: de onde o broto desce.
func abrir(centro: Vector3, tempo := DURA, util := false, de := Vector3.UP * 1.6) -> void:
	var no := MeshInstance3D.new()
	no.name = "NevoaDaCura"
	no.mesh = malha(centro)
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tinta := material()
	no.material_override = tinta
	no.position = centro
	var luz := broto()
	no.add_child(luz)
	v.add_child(no, true)
	nevoas.append({centro = centro, tempo = tempo, util = util, no = no, material = tinta, broto = luz, de = de})
	pintar(nevoas.back())

# Percorre os feridos, e não a vila. A névoa mais antiga que cobre a pessoa é a que cura.
func atualizar(dt: float) -> void:
	if nevoas.is_empty() or dt <= 0.0:
		return
	curando.clear()
	for quem in v.vida.feridos.keys():
		if not is_instance_valid(quem.corpo) or not v.vida.aliado(quem):
			continue
		var n := em(v.rotinas.plano(quem.corpo.position))
		if n.is_empty() or not v.vida.curar(quem, POR_SEGUNDO * minf(dt, n.tempo)):
			continue
		# Em chamas a queimadura tira o que a névoa dá: cura, mas não está melhorando.
		if quem.vital.queima <= 0.0:
			curando[quem] = true
		if not n.util:
			n.util = true
			v.deus.agir("cura")
	for i in range(nevoas.size() - 1, -1, -1):
		var n := nevoas[i]
		n.tempo -= dt
		if n.tempo <= 0.0:
			n.no.queue_free()
			nevoas.remove_at(i)
		else:
			pintar(n)
	if nevoas.is_empty():
		curando.clear()

func em(p: Vector2) -> Dictionary:
	for n in nevoas:
		if p.distance_to(v.rotinas.plano(n.centro)) < RAIO:
			return n
	return {}

static func validas(lista: Variant) -> bool:
	return lista is Array and lista.all(func(n): return n is Dictionary and n.get("centro") is Vector3 and n.centro.is_finite() \
		and n.get("tempo") is float and n.tempo > 0.0 and n.tempo <= DURA and n.get("util") is bool)

# --- O desenho ---------------------------------------------------------------------------------------

# A mesma passagem da borda da área (alcance.gd): do equilíbrio pra Aurora no bem e pro Eclipse no mal.
func cores() -> Array:
	var a: float = v.deus.fracao()
	var fim: Array = CORES.aurora if a > 0.0 else CORES.eclipse
	var k := sqrt(absf(a))
	return [CORES.equilibrio[0].lerp(fim[0], k), CORES.equilibrio[1].lerp(fim[1], k)]

static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://cura.gdshader")
	m.set_shader_parameter("nevoa", arte("cura/Nevoa.png"))
	return m

func pintar(n: Dictionary) -> void:
	var idade: float = DURA - n.tempo
	var c := cores()
	n.material.set_shader_parameter("idade", idade)
	n.material.set_shader_parameter("cor_nevoa", c[0])
	n.material.set_shader_parameter("cor_fio", c[1])
	n.material.set_shader_parameter("brilho", lerpf(1.0, DE_NOITE, v.ceu.escuro))
	var pousa := smoothstep(0.0, FASE, idade)
	n.broto.position = n.de.lerp(Vector3.UP * NO_CHAO, pousa)
	n.broto.scale = Vector3.ONE * lerpf(1.0, POUSADO, pousa)
	clarear(n.broto, c[0], 1.0 - smoothstep(DURA - FASE, DURA, idade))

# Um leque em três alturas, com a altura do chão medida uma vez só, quando nasce.
func malha(centro: Vector3) -> ArrayMesh:
	var pontos := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var indices := PackedInt32Array()
	var chao := PackedVector3Array()
	for i in AROS + 1:
		for g in GOMOS:
			var p := Vector2.from_angle(TAU * g / GOMOS) * (float(i) / AROS)
			var q := Vector2(centro.x, centro.z) + p * RAIO
			chao.append(Vector3(p.x, maxf(0.0, v.relevo.altura_em(q.x, q.y)) - centro.y, p.y))
	for camada in CAMADAS.size():
		var base := pontos.size()
		for p in chao:
			pontos.append(Vector3(p.x * RAIO, p.y + CAMADAS[camada], p.z * RAIO))
			uv.append(Vector2(p.x, p.z))
			uv2.append(Vector2(camada, 0))
		for i in AROS:
			for g in GOMOS:
				var a := base + i * GOMOS + g
				var b := base + i * GOMOS + (g + 1) % GOMOS
				indices.append_array([a, b, a + GOMOS, b, b + GOMOS, a + GOMOS])
	var partes := []
	partes.resize(Mesh.ARRAY_MAX)
	partes[Mesh.ARRAY_VERTEX] = pontos
	partes[Mesh.ARRAY_TEX_UV] = uv
	partes[Mesh.ARRAY_TEX_UV2] = uv2
	partes[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes)
	return m

# A estrela entre as duas folhas, com um clarão suave atrás: na mão e no centro da névoa.
func broto() -> Node3D:
	var n := Node3D.new()
	for caso in [[v.milagres.efeitos.textura_suave(false), 2.0], [arte("cura/Sinal.svg"), 0.75]]:
		var quadro := QuadMesh.new()
		quadro.size = Vector2.ONE * caso[1]
		var tinta: StandardMaterial3D = v.milagres.efeitos.tinta_efeito("ffffff")
		tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tinta.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		tinta.billboard_keep_scale = true
		tinta.albedo_texture = caso[0]
		# O clarão nunca por cima do desenho.
		tinta.render_priority = n.get_child_count() + 1
		quadro.material = tinta
		var parte := MeshInstance3D.new()
		parte.mesh = quadro
		parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(parte)
	return n

func clarear(luz: Node3D, cor: Color, forca: float) -> void:
	luz.get_child(0).mesh.material.albedo_color = Color(cor, 0.55 * forca)
	luz.get_child(1).mesh.material.albedo_color = Color(SINAL, forca)

# Depois da mão se mover no quadro (milagres.seguir_mao).
func seguir_mao(mostrar: bool) -> void:
	na_mao.visible = mostrar and v.mao.mao.visible and v.mao.ponto.is_finite()
	if not na_mao.visible:
		return
	na_mao.position = v.mao.mao.global_transform * (NA_MAO + Vector3.UP * 0.05 * sin(v.tempo * 2.4))
	na_mao.scale = Vector3.ONE * v.mao.mao.scale.x
	clarear(na_mao, cores()[0], 1.0)

static var artes := {}
# No projeto, direto do arquivo: o jogo abre logo depois do pull, sem importar. No executável, da importação.
# `nome` vem com a pasta de ui/.
static func arte(nome: String) -> Texture2D:
	if not artes.has(nome):
		var caminho := "res://ui/" + nome
		var dados := FileAccess.get_file_as_bytes(caminho) if FileAccess.file_exists(caminho) else PackedByteArray()
		if dados.is_empty():
			artes[nome] = load(caminho)
		else:
			var imagem := Image.new()
			if nome.ends_with(".svg"):
				imagem.load_svg_from_buffer(dados, 4.0)
			else:
				imagem.load_png_from_buffer(dados)
			imagem.generate_mipmaps()
			artes[nome] = ImageTexture.create_from_image(imagem)
	return artes[nome]
