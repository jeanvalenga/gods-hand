extends RefCounted

# Refaz as copas das quatro árvores em cima dos mesmos troncos (varredura, rodada 2).
# Folhosas: seis tufos arredondados de folhas em vez de cartões cruzados. Pinheiro: mesmos galhos, com luz
# arredondada e pontas mais claras. A malha é trocada no próprio recurso, uma vez, então vale para as árvores
# soltas, para os lotes do cenário e para as miniaturas. Troncos, física e tamanho continuam os do modelo.
const ESPECIES := {
	"arvore": {tons = ["4f7f2c", "86b444"], raio = 1.0},
	"arvore_b": {tons = ["b5642a", "e8a84a"], raio = 1.0},
	"frutifera": {tons = ["46792e", "7cb040"], raio = 0.95},
	"pinheiro": {tons = ["2f5c38", "62944c"], raio = 0.0},
}
static var feitas := {}
# Os tufos de cada copa [centro, raio], pra pendurar as frutas (mata.gd).
static var tufos := {}
static var textura: ImageTexture

static func refazer_todas() -> void:
	for nome in ESPECIES:
		if feitas.has(nome):
			continue
		var cena: Node = load("res://modelos/%s.glb" % nome).instantiate()
		var malha: ArrayMesh = cena.find_children("*", "MeshInstance3D", true, false)[0].mesh
		cena.free()
		feitas[nome] = malha
		refazer(malha, ESPECIES[nome], nome)

static func refazer(malha: ArrayMesh, e: Dictionary, nome: String) -> void:
	var a := malha.surface_get_arrays(0)
	var antigo := malha.surface_get_material(0) as BaseMaterial3D
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var cor: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var tronco := func(i: int) -> bool: return uv[i].y > 0.836 and cor[i].r > 0.4 and (absf(uv[i].y - 0.838987) > 0.0005)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var folhas := AABB()
	var primeira := true
	var recorte := Rect2()
	var escuro := Color(e.tons[0])
	var claro := Color(e.tons[1])
	for i in v.size():
		if not tronco.call(i):
			folhas = AABB(v[i], Vector3.ZERO) if primeira else folhas.expand(v[i])
			recorte = Rect2(uv[i], Vector2.ZERO) if primeira else recorte.expand(uv[i])
			primeira = false
	for t in range(0, idx.size(), 3):
		# O modelo da frutífera vem com frutas vermelhas e laranja fixas: quem mostra fruta é a mata.gd, só quando há.
		if cor[idx[t]].r > 0.7 and uv[idx[t]].x > 0.94:
			continue
		var de_tronco: bool = tronco.call(idx[t])
		if not de_tronco and e.raio > 0:
			continue
		for k in 3:
			var i := idx[t + k]
			st.set_uv(uv[i])
			if de_tronco:
				var c := cor[i]
				# Raiz mais escura que o alto do tronco.
				c = c.darkened(0.28 * clampf(1.0 - v[i].y / 1.2, 0, 1)) if c.r < 0.6 or c.g > 0.5 else c
				c.a = 0.0
				st.set_color(c)
				st.set_normal(n[i])
			else:
				var centro := Vector3(0, v[i].y - 0.9, 0)
				var fora := Vector2(v[i].x, v[i].z).length() / maxf(0.35, folhas.size.x * 0.5 * (1.0 - (v[i].y - folhas.position.y) / folhas.size.y))
				var c := escuro.lerp(claro, clampf(fora * 0.9 - 0.15 + (cor[i].v - 0.35) * 0.5, 0, 1))
				c.a = 1.0
				st.set_color(c)
				st.set_normal((v[i] - centro).normalized())
			st.add_vertex(v[i])
	if e.raio > 0:
		tufos[nome] = copa(st, folhas, recorte, escuro, claro)
	st.index()
	var pronta := st.commit_to_arrays()
	var material := ShaderMaterial.new()
	material.shader = preload("res://folhagem.gdshader")
	# As quatro usam a mesma folha. Mipmaps para ela não cintilar de longe.
	if textura == null:
		var imagem := antigo.albedo_texture.get_image()
		imagem.generate_mipmaps()
		textura = ImageTexture.create_from_image(imagem)
	material.set_shader_parameter("textura", textura)
	malha.clear_surfaces()
	malha.shadow_mesh = null
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pronta)
	malha.surface_set_material(0, material)

static func copa(st: SurfaceTool, caixa: AABB, recorte: Rect2, escuro: Color, claro: Color) -> Array:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 11
	var meio := caixa.get_center()
	var partes := [[meio + Vector3(0, 0.45, 0), 1.25]]
	for k in 5:
		var g := TAU * k / 5 + 0.4
		partes.append([meio + Vector3(cos(g) * 1.12, -0.28 + 0.34 * (k % 2), sin(g) * 1.12), 0.88 + 0.12 * (k % 3)])
	for t in partes:
		var cartoes := 34 if t[1] > 1.1 else 24
		for i in cartoes:
			# Espiral de Fibonacci: folhas espalhadas por igual na casca do tufo.
			var y := 1.0 - 2.0 * (i + 0.5) / cartoes
			if y < -0.72:
				continue
			var g := i * 2.39996 + sorte.randf() * 0.4
			var fora := Vector3(cos(g) * sqrt(1 - y * y), y, sin(g) * sqrt(1 - y * y))
			var p: Vector3 = t[0] + fora * t[1] * 0.80
			# O cartão deita na casca, com a ponta caindo para fora.
			var desce := (Vector3.DOWN - fora * Vector3.DOWN.dot(fora)).normalized() if absf(fora.y) < 0.97 else Vector3(cos(g * 3), 0, sin(g * 3))
			desce = desce.rotated(fora, sorte.randf_range(-0.7, 0.7))
			var lado := desce.cross(fora).normalized()
			desce = (desce + fora * 0.38).normalized()
			var alto: float = sorte.randf_range(0.62, 0.78) * t[1]
			var largo: float = alto * 0.62
			for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
				var ponto: Vector3 = p + lado * largo * q[0] + desce * alto * q[1]
				# Não passa da caixa da copa antiga: a física da árvore mede por ela.
				ponto = ponto.clamp(caixa.position, caixa.end)
				var de_fora := (ponto - (meio - Vector3(0, 0.7, 0))).normalized()
				# Escuro por dentro e embaixo, claro em cima e nas pontas.
				var luz := clampf(0.42 + 0.42 * fora.y + 0.22 * q[1] + 0.30 * (ponto.y - meio.y) / caixa.size.y + sorte.randf_range(-0.07, 0.07), 0, 1)
				var c := escuro.darkened(0.35).lerp(escuro, clampf(luz * 2.2, 0, 1)).lerp(claro, clampf(luz * 1.7 - 0.7, 0, 1))
				c.a = 1.0
				st.set_color(c)
				st.set_uv(Vector2(lerpf(recorte.position.x, recorte.end.x, (q[0] + 1) * 0.5), lerpf(recorte.position.y, recorte.end.y, (q[1] + 1) * 0.5)))
				st.set_normal((de_fora * 0.75 + fora * 0.55).normalized())
				st.add_vertex(ponto)
	return partes
