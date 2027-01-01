extends RefCounted

# Construções desenhadas pelo GPTÉCO (Jean, 28 dez: o design das construções é dele, o jogo só segue). A geometria vem dos GLB de
# modelos/construcoes, feitos por ferramentas/construcoes/trazer.py; pedra, madeira, telha e reboco são os materiais do poço, sem
# textura nova. Trocar um modelo é trocar o GLB. As medidas já são as do mundo, com a frente no +Z.
const PASTA := "res://modelos/construcoes/%s.glb"
# Também do GPTÉCO, e conferido junto em `falta`: a ferramenta do modo Melhorias (mao.gd).
const CINZEL := "res://modelos/cinzel.glb"
const SUPERFICIES := ["liso", "telha", "reboco", "madeira", "pedra"]
const VENTO := preload("res://vento.gdshader")
# Visual florestal (Jean, 30 dez): o jogo inteiro muda, uma construção por vez, conforme o modelo do GPTÉCO chega. O nome entra em
# FLORESTAIS e o GLB vem por ferramentas/construcoes/florestal.py. `-- --visual-antigo` mostra os de antes, só pra comparar o FPS.
const PASTA_FLORESTAL := "res://modelos/florestal/%s.glb"
const FLORESTAIS := ["casa", "popular", "confortavel", "templo", "armazem", "armazem_2", "celeiro", "santuario", "totem", "poco", "mural", "casa_de_oficios", "pedreira",
	"pedreira_2", "recanto", "creche"]
const PALETAS := ["res://modelos/florestal/paleta.png", "res://modelos/florestal/paleta_brilho.png"]
const FLORESTAL := preload("res://florestal.gdshader")
const Escala = preload("res://escala.gd")
# Os dois caminhos da casa e o modelo de cada um ("" = a casa inicial).
const CASAS := {popular = "popular", confortavel = "confortavel"}
# As melhorias com modelo próprio (construcao.MELHORIAS). O arquivo tem o nome da chave.
const MELHORADOS := ["popular", "confortavel", "armazem_2", "pedreira_2"]

# De perto cada construção tem de 2 a 8 mil triângulos; longe da câmera a placa troca sozinha pra versão de uns 1.600 da arte. A que
# distância, em metros, com a tela em 1080p (em tela menor vem antes, na mesma proporção do tamanho com que ela aparece). Jean, 30
# dez: a 41 m a casa mudava de cara à vista.
const LONGE := 100.0
# O tamanho de um ponto da tela a 1 m da câmera, em 1080p: a placa troca quando o que some fica menor que um ponto.
const PONTO := 2.0 * 0.36397 / 1080.0

# Nome -> {nó: ArrayMesh}; e malha da casa -> o que acende nela de noite (ceu.gd).
static var prontos := {}
static var vidros := {}
static var tintas := {}
static var florestal := "--visual-antigo" not in OS.get_cmdline_user_args()

static func e_florestal(nome: String) -> bool:
	return florestal and nome in FLORESTAIS

# A paleta e o brilho que estão valendo: uma coluna, misturada das três da arte. Todo modelo florestal lê estas duas texturas (o
# pronto, a obra pelo canteiro.gd e a prévia do cinzel), então mudar a cidade inteira é escrever uma centena de pontos, e
# construção nova entra sozinha.
static var valendo: Array[ImageTexture] = []
static var artes: Array[Image] = []
# De -1 (Eclipse) a 1 (Aurora), passando pelo Equilíbrio no 0. Quem manda é desejos.escurecer, no passo da Árvore.
static var lado := 0.0
# Menos que isto não muda nem um tom em 255.
const PASSO_DA_COR := 0.004

static func virar(novo: float) -> void:
	novo = clampf(novo, -1.0, 1.0)
	if novo == lado or (absf(novo - lado) < PASSO_DA_COR and novo not in [-1.0, 0.0, 1.0]):
		return
	lado = novo
	if not valendo.is_empty():
		for k in 2:
			valendo[k].update(mistura(k))

static func mistura(qual: int) -> Image:
	if artes.is_empty():
		artes.assign(PALETAS.map(func(foto): return load(foto).get_image()))
	var arte := artes[qual]
	var foto := Image.create_empty(1, arte.get_height(), false, Image.FORMAT_RGB8)
	for y in arte.get_height():
		foto.set_pixel(0, y, arte.get_pixel(1, y).lerp(arte.get_pixel(0 if lado < 0.0 else 2, y), absf(lado)))
	return foto

# Modelo que chegou no pull e ainda não foi importado: a partida importa e reabre (partida.gd), senão a construção ficaria sem desenho.
static func falta() -> bool:
	if preload("res://copas.gd").falta() or load("res://modelos/plantas.glb") == null:
		return true
	if florestal and (FLORESTAIS.any(func(nome): return load(PASTA_FLORESTAL % nome) == null) or PALETAS.any(func(foto): return load(foto) == null)):
		return true
	return (MELHORADOS + ["casa_de_oficios", "pedreira", "creche"]).any(func(nome): return load(PASTA % nome) == null) or load(CINZEL) == null

static func malhas(nome: String) -> Dictionary:
	if not prontos.has(nome):
		var partes := partes_da_arte(nome)
		var feitas := {}
		for no in partes:
			if no != "Vidro" and no != "Longe":
				feitas[no] = vestida(partes[no], partes.get("Longe") if no == "Predio" else null, e_florestal(nome))
		if partes.has("Vidro"):
			vidros[feitas.Predio] = partes.Vidro
		prontos[nome] = feitas
	return prontos[nome]

static func partes_da_arte(nome: String) -> Dictionary:
	var cena: Node = load((PASTA_FLORESTAL if e_florestal(nome) else PASTA) % nome).instantiate()
	var partes := {}
	for parte: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		partes[String(parte.name)] = parte.mesh
	cena.free()
	return partes

# Muda a distância da troca com a cidade em pé, na mesma malha que os prédios já usam. Só o testador de FPS chama (desempenho.gd).
static func trocar_em(casas: float, grandes: float) -> void:
	for nome in prontos:
		var partes := partes_da_arte(nome)
		if partes.has("Longe"):
			prontos[nome].Predio.clear_surfaces()
			vestida(partes.Predio, partes.Longe, e_florestal(nome), casas if nome in CASAS else grandes, prontos[nome].Predio)

static func vestida(origem: Mesh, longe: Mesh, da_floresta := false, metros := LONGE, m := ArrayMesh.new()) -> ArrayMesh:
	if da_floresta and longe == null:
		# Sem versão de longe da arte: ficam os níveis que a importação faz, como na casa e no templo de sempre.
		var pronta: ArrayMesh = origem.duplicate()
		for s in pronta.get_surface_count():
			var nome: String = origem.surface_get_material(s).resource_name
			pronta.surface_set_material(s, tinta("florestal" if nome == "liso" else nome))
		return pronta
	var simples := {}
	for s in (longe.get_surface_count() if longe else 0):
		simples[longe.surface_get_material(s).resource_name] = longe.surface_get_arrays(s)
	for s in origem.get_surface_count():
		var dados := origem.surface_get_arrays(s)
		dados[Mesh.ARRAY_TANGENT] = null
		var qual: String = origem.surface_get_material(s).resource_name
		var niveis := {}
		# A superfície que já vem igual nas duas (o reboco dos armazéns) não ganha nível.
		if simples.has(qual) and simples[qual][Mesh.ARRAY_INDEX].size() < dados[Mesh.ARRAY_INDEX].size():
			# Os pontos da versão simples vão no fim da mesma superfície, e o nível só aponta pra eles.
			var outra: Array = simples[qual]
			var antes: int = dados[Mesh.ARRAY_VERTEX].size()
			for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
				dados[k].append_array(outra[k])
			var indices := PackedInt32Array()
			for i in outra[Mesh.ARRAY_INDEX]:
				indices.append(antes + i)
			niveis[metros * PONTO] = indices
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados, [], niveis)
		if qual == "liso" and da_floresta:
			qual = "florestal"
		elif qual == "liso" and tem_vento(dados[Mesh.ARRAY_TEX_UV]):
			qual = "vento"
		m.surface_set_material(s, tinta(qual))
	return m

static func tem_vento(uv: PackedVector2Array) -> bool:
	for q in uv:
		if q.x > 0.0:
			return true
	return false

# Os do poço, sem cópia. "vento" é o liso que balança (pano e flor): na obra vale o liso parado (canteiro.gd).
static func tinta(qual: String) -> Material:
	if tintas.is_empty():
		var poco: Node = preload("res://modelos/poco.glb").instantiate()
		var malha: Mesh = poco.find_children("*", "MeshInstance3D", true, false)[0].mesh
		for k in SUPERFICIES.size():
			tintas[SUPERFICIES[k]] = malha.surface_get_material(k)
		poco.free()
		var vento := ShaderMaterial.new()
		vento.shader = VENTO
		vento.set_shader_parameter("aspereza", tintas.liso.roughness)
		vento.set_shader_parameter("especular", tintas.liso.metallic_specular)
		vento.set_meta("parado", tintas.liso)
		tintas.vento = vento
		var folha := ShaderMaterial.new()
		folha.shader = FLORESTAL
		folha.set_shader_parameter("especular", tintas.liso.metallic_specular)
		folha.set_shader_parameter("aspereza", tintas.liso.roughness)
		valendo = [ImageTexture.create_from_image(mistura(0)), ImageTexture.create_from_image(mistura(1))]
		folha.set_shader_parameter("paleta", valendo[0])
		folha.set_shader_parameter("brilho", valendo[1])
		var parado: StandardMaterial3D = tintas.liso.duplicate()
		parado.albedo_texture = valendo[0]
		folha.set_meta("parado", parado)
		tintas.florestal = folha
		# A chama do santuário e do totem, a brasa da forja e a água do poço: cor no vértice e o brilho da arte, sem luz de verdade.
		for par in [["brasa", Color(1.0, 0.16, 0.008)], ["agua", Color(0.0, 0.086, 0.098)]]:
			var m: StandardMaterial3D = tintas.liso.duplicate()
			m.emission_enabled = true
			m.emission = par[1].linear_to_srgb()
			tintas[par[0]] = m
	return tintas[qual]

# O prédio do catálogo com `escala` própria: o desenho florestal já vem em metros, e as peças que o jogo pendura nele seguem na dele.
static func criar_em(nome: String, escala: float) -> Node3D:
	var n := Node3D.new()
	var visual := criar(nome)
	visual.name = "Visual"
	visual.scale = Vector3.ONE / escala
	n.add_child(visual)
	n.scale = Vector3.ONE * escala
	return n

static func criar(nome: String) -> Node3D:
	var n := Node3D.new()
	var partes := malhas(nome)
	for no in partes:
		var parte := MeshInstance3D.new()
		parte.name = no
		parte.mesh = partes[no]
		n.add_child(parte)
	return n

# A casa muda de modelo no lugar, com a porta, o lote e quem mora nela. Quem chama zera `vila._solidos_chave`, pra pedra e
# árvore baterem na forma nova.
static func vestir_casa(casa: Node3D, nivel: String) -> void:
	var visual: Node3D = casa.get_node("Visual")
	casa.remove_meta("caixa_do_modelo")
	if not CASAS.has(nivel):
		visual.trocar(preload("res://modelos/casa.glb"))
		return
	for antes in visual.get_children():
		antes.free()
	var n := criar(CASAS[nivel])
	# A cena da casa tem a escala dela; o desenho novo já veio em metros.
	n.scale = Vector3.ONE / Escala.CASA
	visual.add_child(n)

# O armazém, inicial florestal ou melhorado: sai o desenho antigo, fica o nó dele com as pilhas (armazens.gd).
static func vestir_armazem(n: Node3D, nivel: String) -> void:
	n.remove_meta("caixa_do_modelo")
	for antes in n.get_children():
		if not antes.has_meta("estoque"):
			antes.free()
	var novo := criar(nivel)
	novo.name = "Visual"
	novo.scale = Vector3.ONE / Escala.ARMAZEM
	n.add_child(novo)

# A Pedreira melhorada: as peças novas têm os nomes das antigas (Roda, Corda e Carga), e a grua que estava subindo termina nelas.
static func vestir_pedreira(n: Node3D, nivel: String) -> void:
	n.remove_meta("caixa_do_modelo")
	for antes in n.get_children():
		antes.free()
	var novo := criar(nivel)
	for parte in novo.get_children():
		parte.reparent(n, false)
	novo.free()
