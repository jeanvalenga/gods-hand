extends Node3D

# Protótipo da varredura de 22 dez · chão, grama e mar.
# O chão da ilha é desenhado em blocos: o que está atrás da câmera ou debaixo do mar não custa nada, nem na
# tela nem na sombra. A grama é um canteiro só, repetido em volta da câmera; altura, cor e lugares proibidos
# vêm de três imagens, então aplainar ou construir só repinta um pedaço da imagem.
const BLOCO := 20
const SETOR := 16.0
const ALCANCE := 80.0
const PERTO := 28.0
const LADO_MASCARA := 1024
const FLORES := ["f4f0e2", "f2c84b", "e58fb0", "a98fe0", "e06a4a"]
var vila
var relevo
var alturas: Image
var textura_alturas: ImageTexture
var mascara: Image
var textura_mascara: ImageTexture
var mascara_mudou := false
var blocos := {}
var material_chao: ShaderMaterial
var setores := {}
var livres := []
var canteiros := {}
var ultimo := Vector2i(99999, 0)

func _init(v) -> void:
	vila = v
	relevo = v.relevo
	name = "Paisagem"

func montar() -> void:
	var detalhe: Texture2D = preload("res://modelos/chao_detalhe.png")
	var lado: int = relevo.lado
	alturas = Image.create_empty(lado, lado, false, Image.FORMAT_RF)
	var pintura := Image.create_empty(lado, lado, false, Image.FORMAT_RGB8)
	var cores: PackedColorArray = relevo.dados[Mesh.ARRAY_COLOR]
	for c in lado * lado:
		var i: int = relevo.grade[c]
		alturas.set_pixel(c % lado, c / lado, Color(relevo.vertices[i].y, 0, 0))
		pintura.set_pixel(c % lado, c / lado, cores[i])
	textura_alturas = ImageTexture.create_from_image(alturas)
	material_chao = ShaderMaterial.new()
	material_chao.shader = preload("res://chao.gdshader")
	material_chao.set_shader_parameter("detalhe", detalhe)
	relevo.malha.hide()
	for z in (lado - 1) / BLOCO:
		for x in (lado - 1) / BLOCO:
			montar_bloco(Vector2i(x, z))
	mascara = Image.create_empty(LADO_MASCARA, LADO_MASCARA, false, Image.FORMAT_L8)
	mascara.fill(Color.WHITE)
	textura_mascara = ImageTexture.create_from_image(mascara)
	# Meio texel: a imagem de alturas tem um valor por vértice, não por célula.
	var passo: float = relevo.passo
	var mapa := {alturas = textura_alturas, detalhe = detalhe, inicio_do_mapa = Vector2.ONE * (relevo.inicio - passo * 0.5), tamanho_do_mapa = passo * lado}
	var mar: MeshInstance3D = vila.get_node("Ilha").find_children("*", "MeshInstance3D")[1]
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * 1400
	mar.mesh = plano
	mar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mar.set_surface_override_material(0, material("res://mar.gdshader", mapa))
	mapa.pintura_da_ilha = ImageTexture.create_from_image(pintura)
	mapa.mascara = textura_mascara
	mapa.some_em = ALCANCE
	var mato := material("res://grama.gdshader", mapa)
	mapa.flor = 1.0
	mapa.some_em = ALCANCE * 0.75
	var flor := material("res://grama.gdshader", mapa)
	for k in 3:
		canteiros["perto%d" % k] = canteiro(tufo(7, 0.03, 2), 640, k, mato)
		canteiros["longe%d" % k] = canteiro(tufo(4, 0.055, 1), 640, k, mato)
		canteiros["flor%d" % k] = canteiro(flores(k), 60, 10 + k, flor)

static func material(caminho: String, valores: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(caminho)
	for nome in valores:
		m.set_shader_parameter(nome, valores[nome])
	return m

# --- Chão ---

func montar_bloco(b: Vector2i) -> void:
	var n := BLOCO + 1
	var lado: int = relevo.lado
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var cor := PackedColorArray()
	var cores: PackedColorArray = relevo.dados[Mesh.ARRAY_COLOR]
	var alto := -INF
	for z in n:
		for x in n:
			var i: int = relevo.grade[(b.y * BLOCO + z) * lado + b.x * BLOCO + x]
			v.append(relevo.vertices[i])
			nm.append(relevo.normais[i])
			cor.append(cores[i])
			alto = maxf(alto, relevo.vertices[i].y)
	# O fundo do mar, que ninguém vê, não vira malha.
	if alto < -1.0:
		return
	var idx := PackedInt32Array()
	for z in BLOCO:
		for x in BLOCO:
			var a := z * n + x
			# Mesma diagonal da colisão, para ninguém afundar na encosta.
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nm
	arrays[Mesh.ARRAY_COLOR] = cor
	arrays[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	malha.surface_set_material(0, material_chao)
	var no: MeshInstance3D = blocos.get(b)
	if no == null:
		no = MeshInstance3D.new()
		add_child(no)
		blocos[b] = no
	no.mesh = malha

# O relevo avisa os vértices mexidos ao aplainar.
func chao_mudou(mexidos: Dictionary) -> void:
	var tocados := {}
	var lado: int = relevo.lado
	for i in mexidos:
		var p: Vector3 = relevo.vertices[i]
		var c := roundi((p.x - relevo.inicio) / relevo.passo)
		var l := roundi((p.z - relevo.inicio) / relevo.passo)
		alturas.set_pixel(c, l, Color(p.y, 0, 0))
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var b := Vector2i((c + dx) / BLOCO, (l + dz) / BLOCO)
				if b.x >= 0 and b.y >= 0 and b.x < (lado - 1) / BLOCO and b.y < (lado - 1) / BLOCO:
					tocados[b] = true
	for b in tocados:
		montar_bloco(b)
	textura_alturas.update(alturas)

# --- Onde não nasce grama ---

func pixel(p: Vector2) -> Vector2:
	return (p - Vector2.ONE * (relevo.inicio - relevo.passo * 0.5)) / (relevo.passo * relevo.lado) * LADO_MASCARA

# Triângulos no plano (x, z) do mundo.
func proibir(pontos: PackedVector2Array) -> void:
	for t in range(0, pontos.size() - 2, 3):
		var a := pixel(pontos[t])
		var b := pixel(pontos[t + 1])
		var c := pixel(pontos[t + 2])
		var r := Rect2(a, Vector2.ZERO).expand(b).expand(c).grow(0.75)
		for y in range(maxi(0, floori(r.position.y)), mini(LADO_MASCARA, ceili(r.end.y))):
			for x in range(maxi(0, floori(r.position.x)), mini(LADO_MASCARA, ceili(r.end.x))):
				var q := Vector2(x + 0.5, y + 0.5)
				if Geometry2D.point_is_inside_triangle(q, a, b, c) or perto_da_borda(q, a, b, c):
					mascara.set_pixel(x, y, Color.BLACK)
	mascara_mudou = true

static func perto_da_borda(q: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	for par in [[a, b], [b, c], [c, a]]:
		if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q, par[0], par[1])) < 0.5:
			return true
	return false

func proibir_caixa(t: Transform3D, caixa: AABB) -> void:
	var q := []
	for k in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var p := t * (caixa.position + Vector3(caixa.size.x * k.x, 0, caixa.size.z * k.y))
		q.append(Vector2(p.x, p.z))
	proibir(PackedVector2Array([q[0], q[1], q[2], q[0], q[2], q[3]]))

func proibir_piso(piso: MeshInstance3D, superficies: Array) -> void:
	for k in superficies:
		if k < 0:
			continue
		if piso.mesh is BoxMesh:
			proibir_caixa(piso.global_transform, piso.mesh.get_aabb())
			continue
		var arrays: Array = piso.mesh.surface_get_arrays(k)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var pontos := PackedVector2Array()
		var idx = arrays[Mesh.ARRAY_INDEX]
		for i in (idx if idx != null and not idx.is_empty() else range(v.size())):
			var p := piso.global_transform * v[i]
			pontos.append(Vector2(p.x, p.z))
		proibir(pontos)

# O que já está de pé no começo da partida.
func proibir_vila() -> void:
	for via: MeshInstance3D in vila.get_node("Vias").find_children("*", "MeshInstance3D", true, false):
		if via.visible:
			proibir_piso(via, range(via.mesh.get_surface_count()))
	for no in vila.get_children():
		if not no is Node3D or no == self:
			continue
		if no.has_meta("tipo_predio") or String(no.name) in ["Deposito", "Poco", "Templo", "Celeiro"]:
			for parte: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
				if parte.mesh:
					proibir_caixa(parte.global_transform, parte.get_aabb())
	for faixa in [vila.construcao.get("faixas"), vila.construcao.get("caminhos")]:
		if faixa is Array:
			for m in faixa:
				if m is MeshInstance3D and m.mesh:
					proibir_piso(m, range(m.mesh.get_surface_count()))

# --- Grama ---

static func lamina(st: SurfaceTool, pe: Vector3, giro: float, alto: float, largo: float, cai: float, partes: int) -> void:
	var lado := Vector3(cos(giro), 0, sin(giro)) * largo
	var frente := Vector3(-sin(giro), 0, cos(giro)) * cai
	var antes := pe
	for k in partes:
		var a := float(k) / partes
		var b := float(k + 1) / partes
		var pa := pe + Vector3.UP * alto * a * (1.0 - 0.18 * a) + frente * a * a
		var pb := pe + Vector3.UP * alto * b * (1.0 - 0.18 * b) + frente * b * b
		var la := lado * (1.0 - a * 0.75)
		var lb := lado * (1.0 - b * 0.75)
		if k == partes - 1:
			for q in [[pa - la, a], [pa + la, a], [pb, b]]:
				st.set_uv(Vector2(0, q[1]))
				st.add_vertex(q[0])
		else:
			for q in [[pa - la, a], [pa + la, a], [pb + lb, b], [pa - la, a], [pb + lb, b], [pb - lb, b]]:
				st.set_uv(Vector2(0, q[1]))
				st.add_vertex(q[0])

static func tufo(folhas: int, largo: float, partes: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 7
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color.WHITE)
	st.set_normal(Vector3.UP)
	for k in folhas:
		var giro := TAU * k / folhas + sorte.randf() * 0.7
		var pe := Vector3(cos(giro), 0, sin(giro)) * sorte.randf_range(0.02, 0.12)
		lamina(st, pe, giro + PI * 0.5, sorte.randf_range(0.28, 0.52), largo, sorte.randf_range(-0.30, -0.08), partes)
	st.index()
	return st.commit()

# Um pé de flores: hastes finas e, em cima, pétalas em volta de um miolo.
static func flores(tipo: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 40 + tipo
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for k in 5:
		var giro := TAU * k / 5 + sorte.randf()
		var pe := Vector3(cos(giro), 0, sin(giro)) * sorte.randf_range(0.05, 0.22)
		var alto := sorte.randf_range(0.30, 0.52)
		st.set_color(Color.WHITE)
		lamina(st, pe, giro, alto / 0.82, 0.018, 0.0, 1)
		lamina(st, pe, giro + 1.2, alto * 0.6, 0.045, 0.16, 1)
		var topo := pe + Vector3.UP * alto
		var cor := Color(FLORES[(tipo * 2 + (1 if k > 2 else 0)) % FLORES.size()])
		var tomba := Basis(Vector3(cos(giro * 3), 0, sin(giro * 3)), 0.45)
		var r := sorte.randf_range(0.085, 0.12)
		for p in 5:
			var a := TAU * p / 5
			for q in [Vector3.ZERO, Vector3(cos(a - 0.52), 0.12, sin(a - 0.52)) * r, Vector3(cos(a + 0.52), 0.12, sin(a + 0.52)) * r]:
				st.set_color(cor.darkened(0.12) if q == Vector3.ZERO else cor)
				st.set_uv(Vector2(1, 1))
				st.add_vertex(topo + tomba * q)
		st.set_color(Color("f0b52e") if tipo != 1 else Color("6a4420"))
		for p in 4:
			var a := TAU * p / 4
			for q in [Vector3(0, 0.045, 0), Vector3(cos(a), 0.3, sin(a)) * r * 0.36, Vector3(cos(a + PI / 2), 0.3, sin(a + PI / 2)) * r * 0.36]:
				st.set_uv(Vector2(1, 1))
				st.add_vertex(topo + tomba * q)
	st.index()
	return st.commit()

func canteiro(malha: ArrayMesh, total: int, semente: int, mat: ShaderMaterial) -> MultiMesh:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = semente
	malha.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = malha
	mm.instance_count = total
	var colunas := ceili(sqrt(total))
	for i in total:
		var p := (Vector2(i % colunas, i / colunas) + Vector2(sorte.randf(), sorte.randf())) / colunas * SETOR
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, sorte.randf() * TAU).scaled(Vector3.ONE * sorte.randf_range(0.8, 1.25)), Vector3(p.x, 0, p.y)))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(sorte.randf(), sorte.randf(), 0, 0))
	# A altura vem no shader: a caixa cobre o setor inteiro.
	mm.custom_aabb = AABB(Vector3(-1, -3, -1), Vector3(SETOR + 2, 40, SETOR + 2))
	return mm

func _process(_dt: float) -> void:
	if mascara_mudou:
		mascara_mudou = false
		textura_mascara.update(mascara)
	var camera: Camera3D = vila.camera
	if camera == null or canteiros.is_empty():
		return
	var olho := camera.global_position
	var aqui := Vector2i(floori(olho.x / 4), floori(olho.z / 4)) + Vector2i(0, roundi(olho.y / 4) * 10000)
	if aqui == ultimo:
		return
	ultimo = aqui
	var usados := {}
	var alcance := ceili(ALCANCE / SETOR)
	var centro := Vector2i(floori(olho.x / SETOR), floori(olho.z / SETOR))
	for z in range(-alcance, alcance + 1):
		for x in range(-alcance, alcance + 1):
			var s := centro + Vector2i(x, z)
			var meio := (Vector2(s) + Vector2.ONE * 0.5) * SETOR
			var chao := altura_em(meio)
			if chao < 0.5:
				continue
			var d := Vector2(meio.x - olho.x, meio.y - olho.z).length() - SETOR * 0.7
			d = Vector2(maxf(d, 0), olho.y - chao).length()
			if d > ALCANCE:
				continue
			var k := posmod(s.x * 7 + s.y * 13, 3)
			usados[s] = true
			var par: Array = setores.get(s, [])
			if par.is_empty():
				par = livres.pop_back() if not livres.is_empty() else [novo_setor(), novo_setor()]
				for n in par:
					n.position = Vector3(s.x * SETOR, chao - 12, s.y * SETOR)
				par[1].multimesh = canteiros["flor%d" % k]
				par[1].show()
				setores[s] = par
			par[0].multimesh = canteiros[("perto%d" if d < PERTO else "longe%d") % k]
			par[0].show()
	for s in setores.keys():
		if not usados.has(s):
			for n in setores[s]:
				n.hide()
			livres.append(setores[s])
			setores.erase(s)

func novo_setor() -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func altura_em(p: Vector2) -> float:
	var c := roundi((p.x - relevo.inicio) / relevo.passo)
	var l := roundi((p.y - relevo.inicio) / relevo.passo)
	if c < 0 or l < 0 or c >= relevo.lado or l >= relevo.lado:
		return -100.0
	return relevo.vertices[relevo.grade[l * relevo.lado + c]].y
