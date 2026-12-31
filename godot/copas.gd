extends RefCounted

# As quatro árvores do visual florestal (modelos do GPTÉCO, trazidos por ferramentas/construcoes/mata.py): junta a versão de longe na
# mesma malha, marca o que é folha e veste com o material que balança. A malha é trocada no próprio recurso, uma vez, então vale para
# as árvores soltas, para os lotes do cenário e para as miniaturas.
const ESPECIES := ["arvore", "arvore_b", "frutifera", "pinheiro"]
# Na textura, a folha fica em cima e a casca embaixo, com um vão transparente no meio.
const CASCA := 0.77
# A placa troca sozinha pra versão de longe. É o tamanho, em metros, do que some nela; a troca vem quando isso dá menos de um ponto
# de tela, uns 100 m em 1080p. O lote de 32 m (cenario_lotes.gd) troca junto, pela árvore mais perto da câmera.
const LONGE := 0.08
static var feitas := {}
# Os tufos de cada copa [centro, meio tamanho], do maior pro menor, pra pendurar as frutas (mata.gd).
static var tufos := {}
static var texturas := {}

static func malha_de(nome: String) -> ArrayMesh:
	var cena: Node = load("res://modelos/%s.glb" % nome).instantiate()
	var malha: ArrayMesh = cena.find_children("*", "MeshInstance3D", true, false)[0].mesh
	cena.free()
	return malha

# As árvores novas chegaram no pull em cima de uma cópia já importada: o Godot segue abrindo as velhas, que não têm a versão de longe.
# A partida importa e reabre (partida.gd).
static func falta() -> bool:
	return ESPECIES.any(func(nome): return load("res://modelos/%s.glb" % nome) == null or not (feitas.has(nome) or malha_de(nome).has_meta("longe")))

static func refazer_todas() -> void:
	for nome in ESPECIES:
		if not feitas.has(nome):
			var malha := malha_de(nome)
			feitas[nome] = malha
			vestir(malha, nome)

static func vestir(malha: ArrayMesh, nome: String) -> void:
	var foto: Texture2D = (malha.surface_get_material(0) as BaseMaterial3D).albedo_texture
	var perto := malha.surface_get_arrays(0)
	var longe: Array = (malha.get_meta("longe") as Mesh).surface_get_arrays(0)
	tufos[nome] = achar_tufos(longe)
	# Os pontos da versão de longe vão no fim da mesma superfície, e o nível só aponta pra eles.
	var antes: int = perto[Mesh.ARRAY_VERTEX].size()
	perto[Mesh.ARRAY_TANGENT] = null
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		perto[k].append_array(longe[k])
	var nivel := PackedInt32Array()
	for i in longe[Mesh.ARRAY_INDEX]:
		nivel.append(antes + i)
	# Alfa 0 é tronco, 1 é folha: só a folha balança.
	for i in perto[Mesh.ARRAY_COLOR].size():
		perto[Mesh.ARRAY_COLOR][i].a = 0.0 if perto[Mesh.ARRAY_TEX_UV][i].y > CASCA else 1.0
	var material := ShaderMaterial.new()
	material.shader = preload("res://folhagem.gdshader")
	material.set_shader_parameter("textura", textura(foto))
	malha.clear_surfaces()
	malha.shadow_mesh = null
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, perto, [], {LONGE: nivel})
	malha.surface_set_material(0, material)

# As três folhosas trazem a mesma folha: uma cópia só na placa. Mipmaps para ela não cintilar de longe. `sangrar`: a folha traz preto no
# vazio em volta, que de longe escureceria a beirada.
static func textura(foto: Texture2D, sangrar := false) -> ImageTexture:
	var imagem := foto.get_image()
	if sangrar:
		imagem.fix_alpha_edges()
	var chave := hash(imagem.get_data())
	if not texturas.has(chave):
		imagem.generate_mipmaps()
		texturas[chave] = ImageTexture.create_from_image(imagem)
	return texturas[chave]

# Na versão de longe cada tufo da copa é uma peça solta.
static func achar_tufos(dados: Array) -> Array:
	var v: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = dados[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
	var dono := range(v.size())
	var mudou := true
	while mudou:
		mudou = false
		for t in range(0, idx.size(), 3):
			var menor: int = mini(dono[idx[t]], mini(dono[idx[t + 1]], dono[idx[t + 2]]))
			for k in 3:
				if dono[idx[t + k]] != menor:
					dono[idx[t + k]] = menor
					mudou = true
	var caixas := {}
	for i in idx:
		if uv[i].y < CASCA:
			caixas[dono[i]] = (caixas[dono[i]] as AABB).expand(v[i]) if caixas.has(dono[i]) else AABB(v[i], Vector3.ZERO)
	var lista: Array = caixas.values().map(func(c): return [c.get_center(), c.size * 0.5])
	lista.sort_custom(func(a, b): return a[1].length() > b[1].length())
	return lista
