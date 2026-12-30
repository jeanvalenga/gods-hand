extends Node

# Rodada 3C.1 · Miniaturas do menu de construções, tiradas do próprio modelo 3D de cada construção,
# como a versão web fazia. Cada uma é feita uma vez só (num SubViewport com mundo próprio, câmera em
# perspectiva, sol e fundo transparente), guardada em `cache` e reaproveitada em toda abertura do
# menu e em toda partida da sessão. Sem tela (testes headless) não há o que desenhar: o cartão fica
# sem foto e nada é pedido de novo.

const Catalogo = preload("res://catalogo.gd")
const Campos = preload("res://campos.gd")
const Modelos = preload("res://construcoes_modelo.gd")
const Brinquedo = preload("res://brinquedo.gd")
const TAMANHO = Vector2i(296, 220)
const ESTRADA = "Estrada"
const ESTRADA_DE_LADRILHO = "Estrada de ladrilho"

static var cache: Dictionary[String, Texture2D] = {}
# Quantas vezes cada miniatura foi pedida ao desenho (os testes conferem que é uma só).
static var feitas: Dictionary[String, int] = {}

# Miniatura de modelo florestal -> o lado (construcoes_modelo.gd) em que foi tirada. A cidade mudou mais que isto: tira de novo.
static var tirada_em: Dictionary[String, float] = {}
const MUDOU := 0.2

static func de(nome: String) -> Texture2D:
	return cache.get(nome)

# Pede as miniaturas que ainda faltam. As que já existem (de outra partida) não são refeitas.
static func preparar(vila: Node, nomes: Array[String]) -> void:
	var faltam: Array[String] = []
	for nome in nomes:
		if (not cache.has(nome) and not feitas.has(nome)) or (cache.has(nome) and tirada_em.has(nome) and absf(tirada_em[nome] - Modelos.lado) > MUDOU):
			faltam.append(nome)
	if faltam.is_empty():
		return
	for nome in faltam:
		feitas[nome] = feitas.get(nome, 0) + 1
	if DisplayServer.get_name() == "headless":
		return
	var no = load("res://miniaturas.gd").new()
	no.name = "Miniaturas"
	vila.add_child(no)
	no.tirar.call_deferred(vila, faltam)

func tirar(vila: Node, nomes: Array[String]) -> void:
	var fichas := Catalogo.predios()
	var telas := {}
	for nome in nomes:
		var modelo: Node3D
		if nome == ESTRADA:
			modelo = estrada(vila.construcao.material_do_piso("terra"))
		elif nome == ESTRADA_DE_LADRILHO:
			modelo = estrada(vila.construcao.material_do_piso("ladrilho"))
		elif nome in fichas:
			modelo = fichas[nome].criar_modelo.call()
			if nome == "Campo":
				trigo(modelo)
		elif nome in Brinquedo.TODOS:
			modelo = Brinquedo.Modelo.criar_brinquedo(nome)
		elif nome in Modelos.MELHORADOS:
			modelo = Modelos.criar(nome)
		elif vila.construcao.fichas.has(nome):
			modelo = vila.construcao.fichas[nome].criar_modelo.call()
		if modelo == null:
			continue
		telas[nome] = palco(modelo)
		if modelo.find_children("*", "MeshInstance3D", true, false).any(func(p): return p.mesh and p.get_active_material(0) == Modelos.tinta("florestal")):
			tirada_em[nome] = Modelos.lado
	# Um quadro desenhado basta para todos os palcos (UPDATE_ONCE).
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	for nome in telas:
		var tela: SubViewport = telas[nome]
		var imagem := tela.get_texture().get_image()
		if imagem != null and not imagem.is_empty():
			imagem.generate_mipmaps()
			cache[nome] = ImageTexture.create_from_image(imagem)
		tela.queue_free()
	queue_free()

func palco(modelo: Node3D) -> SubViewport:
	var tela := SubViewport.new()
	tela.size = TAMANHO
	tela.own_world_3d = true
	tela.transparent_bg = true
	tela.msaa_3d = Viewport.MSAA_4X
	tela.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(tela)
	var mundo := WorldEnvironment.new()
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_CLEAR_COLOR
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("cedeff")
	ambiente.ambient_light_energy = 0.75
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.tonemap_exposure = 0.85
	mundo.environment = ambiente
	tela.add_child(mundo)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color("fff1d6")
	sol.light_energy = 1.25
	sol.rotation = Vector3(deg_to_rad(-50), deg_to_rad(35), 0)
	tela.add_child(sol)
	tela.add_child(modelo)
	if modelo.has_node("Lote"):
		modelo.get_node("Lote").disabled = true
	# Enquadramento pela caixa de todas as malhas, de três quartos e um pouco de cima.
	var caixa := AABB()
	var primeira := true
	for parte in [modelo] + modelo.find_children("*", "GeometryInstance3D", true, false):
		if not parte is GeometryInstance3D:
			continue
		var limites: AABB = parte.global_transform * parte.get_aabb()
		caixa = limites if primeira else caixa.merge(limites)
		primeira = false
	var centro := caixa.get_center()
	var raio := maxf(caixa.size.length() * 0.5, 0.5)
	var camera := Camera3D.new()
	camera.fov = 30
	var direcao := Vector3(1.0, 0.75, 1.25).normalized()
	camera.position = centro + direcao * raio / sin(deg_to_rad(camera.fov * 0.5)) * 0.78
	tela.add_child(camera)
	camera.look_at(centro)
	camera.current = true
	return tela

# O campo da miniatura aparece dourado, com o trigo pronto para colher.
func trigo(campo: Node3D) -> void:
	var meia := Catalogo.CAMPO_RAIO
	var pontos: Array[Vector3] = []
	var z := -meia + 0.25
	while z < meia - 0.1:
		var x := -meia + 0.3
		while x < meia - 0.2:
			pontos.append(Vector3(x, 0.04, z))
			x += 0.45
		z += 0.5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Campos.malha(Campos.DOURADO)
	mm.instance_count = pontos.size()
	for i in pontos.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4), pontos[i]))
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	campo.add_child(no)

# A estrada não tem modelo: um trecho curvo, com o piso dela, sobre um quadrado de grama.
func estrada(piso: Material) -> Node3D:
	var n := Node3D.new()
	piso = piso.duplicate()
	# O ladrilho já segue a coordenada do mundo.
	if piso is StandardMaterial3D:
		piso.uv1_triplanar = true
		piso.uv1_world_triplanar = true
		piso.uv1_scale = Vector3.ONE * 0.3
		piso.vertex_color_use_as_albedo = false
	var grama := MeshInstance3D.new()
	var chao := BoxMesh.new()
	chao.size = Vector3(6, 0.2, 6)
	grama.mesh = chao
	grama.material_override = Catalogo.tinta("5f9a45")
	grama.position.y = -0.1
	n.add_child(grama)
	for k in 7:
		var pedaco := MeshInstance3D.new()
		var faixa := BoxMesh.new()
		faixa.size = Vector3(1.9, 0.06, 1.1)
		pedaco.mesh = faixa
		pedaco.material_override = piso
		var t := (k - 3) / 3.0
		pedaco.position = Vector3(sin(t * 1.1) * 1.4, 0.03, t * 2.6)
		pedaco.rotation.y = cos(t * 1.1) * 0.5 - 0.5 + t * 0.4
		n.add_child(pedaco)
	return n
