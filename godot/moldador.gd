extends RefCounted

# Varredura de 22 dez, rodada 3 · junta blocos, colunas e telhas numa malha só, com a cor em cada vértice.
# Um prédio inteiro vira um desenho e um material (o celeiro tinha 48). O que é fogo (`acesa`) vai numa
# segunda superfície, que brilha de noite.
var parada := SurfaceTool.new()
var acesa := SurfaceTool.new()
var st := parada
var tem_fogo := false
var sorte := RandomNumberGenerator.new()
var forma := Transform3D.IDENTITY
static var material: StandardMaterial3D
static var material_fogo: StandardMaterial3D

func _init(semente := 1) -> void:
	sorte.seed = semente
	parada.begin(Mesh.PRIMITIVE_TRIANGLES)
	acesa.begin(Mesh.PRIMITIVE_TRIANGLES)

# Chama ou brasa: o mesmo torno, na superfície que brilha.
func fogo(perfil: Array, centro: Vector3, tom: Color, lados := 7) -> void:
	st = acesa
	tem_fogo = true
	torno(perfil, centro, tom, lados, false)
	st = parada

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tom: Color, tom_alto := Color(0, 0, 0, 0)) -> void:
	var n := (forma.basis * (b - a).cross(c - a)).normalized()
	var alto := tom if tom_alto.a == 0 else tom_alto
	# No Godot a frente é no sentido horário.
	for q in [[a, tom], [c, alto], [b, tom], [a, tom], [d, alto], [c, alto]]:
		st.set_color(q[1])
		st.set_normal(n)
		st.add_vertex(forma * q[0])

func varia(tom: Color, quanto := 0.06) -> Color:
	var k := sorte.randf_range(-quanto, quanto)
	return tom.lightened(k) if k > 0 else tom.darkened(-k)

# Bloco com o topo chanfrado e o pé um pouco mais escuro.
func bloco(tamanho: Vector3, centro: Vector3, tom: Color, giro := Vector3.ZERO, chanfro := 0.04) -> void:
	var antes := forma
	forma = forma * Transform3D(Basis.from_euler(giro), centro)
	var h := tamanho * 0.5
	var c := minf(chanfro, minf(h.x, h.z) * 0.5)
	c = minf(c, h.y * 0.5)
	var pe := tom.darkened(0.16)
	var base := [Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, -h.y, -h.z), Vector3(-h.x, -h.y, -h.z)]
	for k in 4:
		var a: Vector3 = base[k]
		var b: Vector3 = base[(k + 1) % 4]
		var a2 := Vector3(a.x, h.y - c, a.z)
		var b2 := Vector3(b.x, h.y - c, b.z)
		var a3 := Vector3(a.x - signf(a.x) * c, h.y, a.z - signf(a.z) * c)
		var b3 := Vector3(b.x - signf(b.x) * c, h.y, b.z - signf(b.z) * c)
		quad(a, b, b2, a2, pe, tom)
		quad(a2, b2, b3, a3, tom.lightened(0.12))
	quad(Vector3(-h.x + c, h.y, h.z - c), Vector3(h.x - c, h.y, h.z - c), Vector3(h.x - c, h.y, -h.z + c), Vector3(-h.x + c, h.y, -h.z + c), tom.lightened(0.05))
	quad(Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, h.z), pe)
	forma = antes

# Perfil torneado: pares (raio, altura) de baixo para cima.
func torno(perfil: Array, centro: Vector3, tom: Color, lados := 12, liso := true) -> void:
	for k in perfil.size() - 1:
		var p: Vector2 = perfil[k]
		var q: Vector2 = perfil[k + 1]
		var inclina := Vector2(q.y - p.y, p.x - q.x).normalized()
		var tp := tom.darkened(0.14 * (1.0 - float(k) / perfil.size()))
		for i in lados:
			var g := [TAU * i / lados, TAU * (i + 1) / lados]
			var pontos := []
			for c in [[p, 0], [p, 1], [q, 1], [q, 0]]:
				var a: float = g[c[1]]
				var meio: float = a if liso else (g[0] + g[1]) * 0.5
				pontos.append([centro + Vector3(sin(a) * c[0].x, c[0].y, cos(a) * c[0].x), Vector3(sin(meio) * inclina.x, inclina.y, cos(meio) * inclina.x)])
			for i2 in [0, 2, 1, 0, 3, 2]:
				st.set_color(tp)
				st.set_normal((forma.basis * pontos[i2][1]).normalized())
				st.add_vertex(forma * pontos[i2][0])

# Muro de pedras aparentes entre dois cantos, em fiadas desencontradas.
func pedras(tamanho: Vector3, centro: Vector3, tom: Color, fiadas: int, largura := 0.55) -> void:
	bloco(tamanho - Vector3(0.06, 0.02, 0.06), centro, tom.darkened(0.42), Vector3.ZERO, 0.0)
	var alto := tamanho.y / fiadas
	for lado in 4:
		var comprido := tamanho.x if lado % 2 == 0 else tamanho.z
		var fundo := tamanho.z if lado % 2 == 0 else tamanho.x
		var n := maxi(2, roundi(comprido / largura))
		var gira := Basis(Vector3.UP, lado * PI / 2)
		for f in fiadas:
			var x := -comprido * 0.5 - (0.5 if f % 2 == 1 else 0.0) * comprido / n
			for k in n + (f % 2):
				var w := comprido / n
				var a := maxf(x, -comprido * 0.5)
				var b := minf(x + w, comprido * 0.5)
				x += w
				if b - a < 0.08:
					continue
				var p := gira * Vector3((a + b) * 0.5, -tamanho.y * 0.5 + (f + 0.5) * alto, fundo * 0.5 - 0.03)
				bloco(Vector3(b - a - 0.03, alto - 0.03, 0.1), centro + p, varia(tom, 0.13), Vector3(0, lado * PI / 2, 0), 0.02)

# Água de telhado com fiadas de telhas. Vai do beiral à cumeeira no plano local xy (x cresce para a cumeeira).
func telhas(comprido: float, subida: float, desce: Transform3D, tom: Color, fiadas: int, colunas: int) -> void:
	var antes := forma
	forma = forma * desce
	var passo := subida / fiadas
	var larg := comprido / colunas
	bloco(Vector3(subida, 0.06, comprido), Vector3(subida * 0.5, -0.02, 0), tom.darkened(0.45), Vector3.ZERO, 0.0)
	for f in fiadas:
		for c in colunas:
			var t := varia(tom, 0.16)
			var x := f * passo
			var z := -comprido * 0.5 + (c + 0.5) * larg
			var e := larg * 0.5 - 0.012
			var alto := 0.075 + sorte.randf() * 0.02
			# Telha: ponta de baixo levantada, topo enfiado na fiada de cima, costas curvas em três faces.
			var b := [Vector3(x - 0.05, 0.02, z + e), Vector3(x - 0.05, alto, z + e * 0.45), Vector3(x - 0.05, alto, z - e * 0.45), Vector3(x - 0.05, 0.02, z - e)]
			var s := []
			for q in b:
				s.append(Vector3(x + passo * 1.05, q.y * 0.45, q.z))
			for k in 3:
				quad(b[k + 1], b[k], s[k], s[k + 1], t.darkened(0.1 if k == 1 else 0.2), t.lightened(0.04))
			quad(b[0], b[1], b[2], b[3], t.darkened(0.35))
	forma = antes

static func tinta() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.88
	m.metallic_specular = 0.12
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func malha() -> ArrayMesh:
	if material == null:
		material = tinta()
		material_fogo = tinta()
		material_fogo.emission_enabled = true
		material_fogo.emission = Color("ff8a2a")
		material_fogo.emission_energy_multiplier = 0.55
	parada.index()
	var m := parada.commit()
	m.surface_set_material(0, material)
	if tem_fogo:
		acesa.index()
		acesa.commit(m)
		m.surface_set_material(1, material_fogo)
	return m
