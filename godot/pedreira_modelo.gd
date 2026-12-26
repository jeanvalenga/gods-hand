extends "res://oficina_modelo.gd"

# Modelo da Pedreira (pedreiras.gd): um afloramento de rocha em ferradura com o miolo cortado em degraus, um tripé com um bloco
# içado e blocos prontos na frente. A rocha é a mesma das pedras soltas da ilha (pedra.glb) e o resto usa os materiais do poço,
# como a Casa de Ofícios. A frente é o +Z. Os quatro lugares de trabalho (pedreiras.posto) ficam colados na rocha: dois na
# frente e um de cada lado.
const TERRA_CLARA := Color(0.56, 0.48, 0.37)
const CORTADA := Color(0.60, 0.55, 0.48)
const BLOCO := Color(0.80, 0.72, 0.62)
# Onde fica o meio de cada rocha, o tamanho nos três eixos e o giro. Grandes, compridas e tombadas umas nas outras, pra parecer
# um paredão só e não pedras em roda.
const ROCHAS := [
	[Vector3(-0.95, 0.75, -1.62), Vector3(1.25, 1.30, 0.80), Vector3(0.10, 0.25, 0.30)],
	[Vector3(0.85, 0.95, -1.62), Vector3(1.20, 1.62, 0.82), Vector3(-0.12, 2.95, 0.22)],
	[Vector3(-1.78, 0.32, -0.55), Vector3(1.20, 0.98, 0.62), Vector3(0.05, 1.35, -0.30)],
	[Vector3(1.98, 0.42, -0.35), Vector3(1.35, 1.10, 0.62), Vector3(0.0, 1.85, 0.34)],
	[Vector3(-1.72, 0.12, 1.02), Vector3(0.92, 0.72, 0.68), Vector3(0.2, 0.75, 0.15)],
	[Vector3(1.78, 0.14, 1.20), Vector3(1.05, 0.78, 0.70), Vector3(-0.1, 2.30, -0.2)],
	[Vector3(-1.28, -0.02, 1.98), Vector3(0.62, 0.50, 0.52), Vector3(0.1, 2.0, 0.0)],
	[Vector3(1.10, -0.02, 2.05), Vector3(0.58, 0.52, 0.50), Vector3(0.0, 4.4, 0.2)],
]

static var pronta_: ArrayMesh
var cortados := []

static func criar() -> Node3D:
	if pronta_ == null:
		pronta_ = load("res://pedreira_modelo.gd").new().predio()
	var n := Node3D.new()
	peca(n, "Predio", pronta_, Vector3.ZERO)
	return n

func predio() -> ArrayMesh:
	comecar(41)
	chao_de_pedra()
	degraus()
	tripe()
	blocos_prontos()
	escada()
	ferramentas()
	lascas()
	var m := fechar()
	rochas(m)
	return m

# Terra clara de pó de pedra, com a beira torta acabando na grama.
func chao_de_pedra() -> void:
	var lados := 36
	var beira := []
	for i in lados:
		var a := TAU * i / lados
		# Quadrado de cantos bem redondos, dentro do lote.
		var d := Vector2(sin(a), cos(a))
		var r := 2.58 / pow(pow(absf(d.x), 5.0) + pow(absf(d.y), 5.0), 0.2)
		beira.append(d * r * sorte.randf_range(0.93, 1.0))
	for i in lados:
		var a: Vector2 = beira[i]
		var b: Vector2 = beira[(i + 1) % lados]
		var tom := varia(TERRA_CLARA, 0.05)
		tri(LISO, [Vector3(0, 0.07, 0), em(a * 0.8, 0.07), em(b * 0.8, 0.07)], tom)
		quad(LISO, [em(a, 0.0), em(b, 0.0), em(b * 0.8, 0.07), em(a * 0.8, 0.07)], tom.lerp(TERRA, 0.45))
	for i in 46:
		var q: Vector2 = beira[sorte.randi_range(0, lados - 1)] * sorte.randf_range(0.93, 1.0)
		capim(q, sorte.randf_range(0.12, 0.26), varia(VERDE.lightened(0.10), 0.18))

# Tudo que é rocha numa superfície só, com o material da pedra solta: o paredão e os blocos cortados dele.
func rochas(m: ArrayMesh) -> void:
	var modelo: Node = preload("res://modelos/pedra.glb").instantiate()
	var pedra_: Mesh = modelo.find_children("*", "MeshInstance3D", true, false)[0].mesh
	var meio := pedra_.get_aabb().get_center()
	var juntas := SurfaceTool.new()
	for r in ROCHAS:
		var b := Basis.from_euler(r[2]).scaled_local(r[1])
		juntas.append_from(pedra_, 0, Transform3D(b, r[0] - b * meio))
	for c in cortados:
		juntas.append_from(c[0], 0, c[1])
	juntas.commit(m)
	m.surface_set_material(m.get_surface_count() - 1, pedra_.surface_get_material(0))
	modelo.free()

# O corte: três fiadas de blocos subindo até a rocha do fundo.
func degraus() -> void:
	for k in 3:
		var z := -0.30 - k * 0.42
		var alto := 0.42 + k * 0.40
		var x := -1.12
		while x < 1.05:
			var largo := minf(sorte.randf_range(0.46, 0.74), 1.12 - x)
			if largo < 0.2:
				break
			pedra_cortada(Vector3(x + largo * 0.5, 0.0, z), Vector3(largo - 0.02, alto + sorte.randf_range(-0.03, 0.03), 0.44), 0.0)
			x += largo

# Bloco com as quinas quebradas, pra juntar às rochas no fim.
func pedra_cortada(onde: Vector3, tam: Vector3, giro: float) -> void:
	var h := tam * 0.5
	var c := 0.035
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := Vector2(sorte.randf(), sorte.randf())
	var face := func(p: Array) -> void:
		var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
		for i in [0, 2, 1, 0, 3, 2]:
			var q: Vector3 = p[i]
			var uv := Vector2(q.x, q.z) if absf(n.y) > 0.7 else Vector2(q.x + q.z, q.y)
			st.set_normal(n)
			st.set_color(BLOCO)
			st.set_uv(u + uv * 0.35)
			st.add_vertex(q)
	var volta := func(a: float, y: float) -> Array: return [Vector3(-h.x + a, y, h.z - a), Vector3(h.x - a, y, h.z - a), Vector3(h.x - a, y, -h.z + a), Vector3(-h.x + a, y, -h.z + a)]
	var baixo: Array = volta.call(0.0, 0.0)
	var alto: Array = volta.call(0.0, tam.y - c)
	var topo: Array = volta.call(c, tam.y)
	for i in 4:
		var j := (i + 1) % 4
		face.call([baixo[i], baixo[j], alto[j], alto[i]])
		face.call([alto[i], alto[j], topo[j], topo[i]])
	face.call(topo)
	st.index()
	cortados.append([st.commit(), forma * Transform3D(Basis(Vector3.UP, giro), onde)])

# Três pernas amarradas em cima e um bloco pendurado na corda.
func tripe() -> void:
	var topo := Vector3(0, 3.05, 0.45)
	for p in [Vector3(-0.95, 0.03, 1.02), Vector3(0.95, 0.03, 1.02), Vector3(0.0, 1.10, -1.30)]:
		viga(p, topo + (topo - p).normalized() * 0.24, Vector2(0.13, 0.13), varia(VIGA, 0.06))
	viga(Vector3(-0.66, 0.90, 0.86), Vector3(0.66, 0.90, 0.86), Vector2(0.10, 0.10), VIGA.lightened(0.06))
	for y in [-0.06, 0.0, 0.06]:
		argola(topo + Vector3(0, y, 0), 0.115, 0.024, CORDA, 10)
	# Roldana, corda e o bloco cingido.
	chapa_no_ar(topo + Vector3(0, -0.24, 0.0), 0.11)
	fio([topo, topo + Vector3(0, -1.28, 0)], 0.022, CORDA)
	fio([topo + Vector3(0.10, -0.24, 0), Vector3(0.50, 0.92, 0.88)], 0.018, CORDA)
	argola(Vector3(0.50, 0.90, 0.86), 0.075, 0.03, CORDA.darkened(0.1), 8)
	var b := topo + Vector3(0, -1.98, 0)
	pedra_cortada(b, Vector3(0.62, 0.44, 0.44), 0.35)
	for g in [0.35, 0.35 + PI]:
		var lado := Vector3(0.33, 0, 0).rotated(Vector3.UP, g)
		fio([topo + Vector3(0, -1.28, 0), b + lado + Vector3(0, 0.44, 0), b + lado + Vector3(0, -0.01, 0), b + Vector3(0, -0.02, 0)], 0.022, CORDA)

func chapa_no_ar(c: Vector3, r: float) -> void:
	var antes := forma
	forma = forma * Transform3D(Basis.IDENTITY, c + Vector3(0, 0, -0.04))
	chapa(circulo(r, 12), Vector2.ZERO, 0.08, VIGA.lightened(0.12))
	forma = antes

# Prontos pra levar, na boca da pedreira.
func blocos_prontos() -> void:
	for p in [[-0.36, 1.86, 0.0, 0.10], [0.34, 1.92, 0.0, -0.08], [-0.02, 1.88, 0.34, 0.22]]:
		pedra_cortada(Vector3(p[0], 0.06 + p[2], p[1]), Vector3(0.60, 0.34, 0.42), p[3])

func escada() -> void:
	var pe := Vector3(-0.78, 0.06, 0.34)
	var topo := Vector3(-0.78, 1.62, -0.72)
	for dx in [-0.17, 0.17]:
		viga(pe + Vector3(dx, 0, 0), topo + Vector3(dx, 0, 0), Vector2(0.06, 0.06), varia(TABUA, 0.06))
	for k in 6:
		var q := pe.lerp(topo, (k + 0.6) / 6.4)
		viga(q - Vector3(0.21, 0, 0), q + Vector3(0.21, 0, 0), Vector2(0.045, 0.045), TABUA.lightened(0.10))

# Picareta encostada na rocha e marreta no chão.
func ferramentas() -> void:
	var ferro := FERRO.lightened(0.24)
	var a := Vector3(0.82, 0.07, 1.42)
	var b := Vector3(1.02, 0.86, 1.10)
	viga(a, b, Vector2(0.045, 0.045), TABUA.lightened(0.12))
	viga(b + Vector3(-0.24, -0.09, 0.02), b, Vector2(0.05, 0.06), ferro)
	viga(b, b + Vector3(0.23, -0.11, -0.02), Vector2(0.06, 0.05), ferro.lightened(0.08))
	viga(Vector3(-0.62, 0.11, 1.42), Vector3(-1.02, 0.11, 1.12), Vector2(0.045, 0.045), TABUA.lightened(0.06))
	viga(Vector3(-0.70, 0.13, 1.56), Vector3(-0.53, 0.13, 1.30), Vector2(0.10, 0.10), ferro)

func lascas() -> void:
	for i in 44:
		var q := Vector2(sorte.randf_range(-1.1, 1.1), sorte.randf_range(0.2, 2.3)) if i < 30 else Vector2(sorte.randf_range(-2.4, 2.4), sorte.randf_range(1.9, 2.4))
		esfera(em(q, 0.075), sorte.randf_range(0.03, 0.085), varia(CORTADA.darkened(0.08), 0.14), 5, 3, Vector3(1.0, 0.6, 0.8))
