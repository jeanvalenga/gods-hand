extends RefCounted

# Construções desenhadas pelo GPTÉCO (Jean, 28 dez: o design das construções é dele, o jogo só segue). A geometria vem dos GLB de
# modelos/construcoes, feitos por ferramentas/construcoes/trazer.py; pedra, madeira, telha e reboco são os materiais do poço, sem
# textura nova. Trocar um modelo é trocar o GLB. As medidas já são as do mundo, com a frente no +Z.
const PASTA := "res://modelos/construcoes/%s.glb"
const SUPERFICIES := ["liso", "telha", "reboco", "madeira", "pedra"]
const VENTO := preload("res://vento.gdshader")
const Escala = preload("res://escala.gd")
# Os dois caminhos da casa e o modelo de cada um ("" = a casa inicial).
const CASAS := {popular = "popular", confortavel = "confortavel"}
# As melhorias com modelo próprio (construcao.MELHORIAS). O arquivo tem o nome da chave.
const MELHORADOS := ["popular", "confortavel", "armazem_2"]

# As casas são muitas: longe da câmera a placa troca sozinha pra versão de uns 1.900 triângulos (a de perto tem 7.900 e a inicial, 4.500).
# É o tamanho, em metros, do que some nela; a troca vem quando isso dá menos de um ponto de tela, uns 38 m em 1080p.
const LONGE := 0.028

# Nome -> {nó: ArrayMesh}; e malha da casa -> o que acende nela de noite (ceu.gd).
static var prontos := {}
static var vidros := {}
static var tintas := {}

# Modelo que chegou no pull e ainda não foi importado: a partida importa e reabre (partida.gd), senão a construção ficaria sem desenho.
static func falta() -> bool:
	return (MELHORADOS + ["casa_de_oficios", "pedreira", "creche"]).any(func(nome): return load(PASTA % nome) == null)

static func malhas(nome: String) -> Dictionary:
	if not prontos.has(nome):
		var cena: Node = load(PASTA % nome).instantiate()
		var partes := {}
		for parte: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
			partes[String(parte.name)] = parte.mesh
		cena.free()
		var feitas := {}
		for no in partes:
			if no != "Vidro" and no != "Longe":
				feitas[no] = vestida(partes[no], partes.get("Longe") if no == "Predio" else null)
		if partes.has("Vidro"):
			vidros[feitas.Predio] = partes.Vidro
		prontos[nome] = feitas
	return prontos[nome]

static func vestida(origem: Mesh, longe: Mesh) -> ArrayMesh:
	var m := ArrayMesh.new()
	var simples := {}
	for s in (longe.get_surface_count() if longe else 0):
		simples[longe.surface_get_material(s).resource_name] = longe.surface_get_arrays(s)
	for s in origem.get_surface_count():
		var dados := origem.surface_get_arrays(s)
		dados[Mesh.ARRAY_TANGENT] = null
		var qual: String = origem.surface_get_material(s).resource_name
		var niveis := {}
		if simples.has(qual):
			# Os pontos da versão simples vão no fim da mesma superfície, e o nível só aponta pra eles.
			var outra: Array = simples[qual]
			var antes: int = dados[Mesh.ARRAY_VERTEX].size()
			for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
				dados[k].append_array(outra[k])
			var indices := PackedInt32Array()
			for i in outra[Mesh.ARRAY_INDEX]:
				indices.append(antes + i)
			niveis[LONGE] = indices
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados, [], niveis)
		if qual == "liso" and tem_vento(dados[Mesh.ARRAY_TEX_UV]):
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
	return tintas[qual]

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

# O armazém melhorado: sai o desenho antigo, fica o nó dele com as pilhas (armazens.gd).
static func vestir_armazem(n: Node3D, nivel: String) -> void:
	n.remove_meta("caixa_do_modelo")
	for antes in n.get_children():
		if not antes.has_meta("estoque"):
			antes.free()
	var novo := criar(nivel)
	novo.name = "Visual"
	novo.scale = Vector3.ONE / Escala.ARMAZEM
	n.add_child(novo)

# A Pedreira melhorada troca de desenho quando o do GPTÉCO chegar (modelos/construcoes/pedreira_2.glb, com Roda, Corda e Carga no
# lugar delas); até lá segue com o de hoje. Os postos dele vão em pedreira_modelo.NIVEIS, e o nome em MELHORADOS.
static func vestir_pedreira(n: Node3D, nivel: String) -> void:
	if not ResourceLoader.exists(PASTA % nivel):
		return
	n.remove_meta("caixa_do_modelo")
	n.remove_meta("icando")
	for antes in n.find_children("*", "MeshInstance3D", false, false):
		antes.free()
	var novo := criar(nivel)
	for parte in novo.get_children():
		parte.reparent(n, false)
	novo.free()
