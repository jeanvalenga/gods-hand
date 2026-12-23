extends RefCounted

# Modelo do marco da praça (oficios.gd): um mural de avisos da vila, com papéis pregados dos dois lados. Não tem
# nada de ofício nele (Jean, 23 dez): ofício novo entra só no painel, sem mexer no modelo.
# Usa os materiais do próprio poço (pedra em fiadas, madeira com veio, telha, reboco): assim os dois nunca destoam, e
# não entra textura nova no projeto. As medidas já são as do mundo. A frente é o +Z.
const ALTURA := 2.45
# Superfícies do poco.glb.
enum { LISO, TELHA, REBOCO, MADEIRA, PEDRA }
const VIGA := Color(0.43, 0.27, 0.167)
const TABUA := Color(0.66, 0.46, 0.29)
const PEDRA_COR := Color(0.796, 0.718, 0.612)
const REBOCO_COR := Color(0.961, 0.808, 0.569)
const BORDA := Color(0.88, 0.79, 0.64)
const CUMEEIRA := Color(0.80, 0.36, 0.19)
const PAPEL := Color(0.88, 0.79, 0.62)
const TINTA := Color(0.36, 0.26, 0.20)
const FERRO := Color(0.17, 0.13, 0.12)
const LACRE := Color(0.62, 0.14, 0.12)
# Meia largura entre os postes e meia espessura da base.
const POSTE := 0.47
const BASE := Vector3(0.56, 0.5, 0.24)
# Papéis de um lado: centro, tamanho, giro, linhas escritas e se tem lacre.
const PAPEIS := [
	[Vector2(-0.24, 1.53), Vector2(0.25, 0.30), 0.04, 5, true],
	[Vector2(0.04, 1.57), Vector2(0.21, 0.20), -0.06, 3, false],
	[Vector2(0.28, 1.50), Vector2(0.20, 0.29), 0.03, 5, false],
	[Vector2(-0.27, 1.16), Vector2(0.20, 0.25), -0.07, 4, false],
	[Vector2(0.01, 1.22), Vector2(0.24, 0.32), 0.02, 6, false],
	[Vector2(0.28, 1.13), Vector2(0.23, 0.21), -0.05, 3, true],
]

static var pronta: ArrayMesh
var partes := {}
var sorte := RandomNumberGenerator.new()
var forma := Transform3D.IDENTITY

static func malha() -> ArrayMesh:
	if pronta == null:
		pronta = new().montar()
	return pronta

func montar() -> ArrayMesh:
	sorte.seed = 11
	for s in [LISO, TELHA, REBOCO, MADEIRA, PEDRA]:
		partes[s] = SurfaceTool.new()
		partes[s].begin(Mesh.PRIMITIVE_TRIANGLES)
	base()
	quadro()
	for lado in 2:
		forma = Transform3D(Basis(Vector3.UP, lado * PI), Vector3.ZERO)
		for k in PAPEIS.size():
			# No verso, a mesma turma de papéis em outra ordem de altura: não parece cópia.
			var p: Array = PAPEIS[k].duplicate()
			if lado == 1:
				p[0] = Vector2(p[0].x, 2.70 - p[0].y)
				p[2] = -p[2]
			papel(p[0], p[1], p[2], p[3], p[4])
		agua()
	forma = Transform3D.IDENTITY
	cumeeira()
	var m := ArrayMesh.new()
	var poco: Node = preload("res://modelos/poco.glb").instantiate()
	var origem: Mesh = poco.find_children("*", "MeshInstance3D", true, false)[0].mesh
	for s in partes:
		partes[s].index()
		partes[s].commit(m)
		m.surface_set_material(m.get_surface_count() - 1, origem.surface_get_material(s))
	poco.free()
	return m

# --- Partes ------------------------------------------------------------------------------------------

# Mureta baixa de pedra em fiadas, com cantos redondos e a mesma borda clara do poço.
func base() -> void:
	var meia := Vector2(BASE.x, BASE.z)
	var pe := contorno(meia, 0.14)
	var altura := BASE.y - 0.06
	var u := 0.0
	for i in pe.size():
		var a: Vector2 = pe[i]
		var b: Vector2 = pe[(i + 1) % pe.size()]
		var u2 := u + a.distance_to(b) / 1.35
		var na := normal_do_contorno(pe, i)
		var nb := normal_do_contorno(pe, (i + 1) % pe.size())
		quad(PEDRA, [em(a, 0), em(b, 0), em(b, altura), em(a, altura)], PEDRA_COR, [Vector2(u, 0.375), Vector2(u2, 0.375), Vector2(u2, 0), Vector2(u, 0)], [na, nb, nb, na])
		u = u2
	aba(meia, 0.14, [Vector2(0.0, altura - 0.005), Vector2(0.045, altura + 0.005), Vector2(0.055, altura + 0.035), Vector2(0.03, altura + 0.06), Vector2(-0.035, altura + 0.06), Vector2(-0.05, altura + 0.035)], BORDA, true)
	# Rodapé na praça.
	aba(meia, 0.14, [Vector2(0.05, 0.0), Vector2(0.05, 0.035), Vector2(0.03, 0.05), Vector2(-0.01, 0.05)], PEDRA_COR.darkened(0.12))

# Postes, travessas, tábuas do mural e mãos-francesas do telhado.
func quadro() -> void:
	var deitada := Basis(Vector3(0, 0, 1), PI / 2)
	for x in [-POSTE, POSTE]:
		barra(Transform3D(Basis.IDENTITY, Vector3(x, 1.2, 0)), Vector3(0.12, 1.7, 0.12), 0.016, varia(VIGA, 0.05))
		barra(Transform3D(Basis.IDENTITY, Vector3(x, 0.52, 0)), Vector3(0.17, 0.13, 0.17), 0.02, VIGA.darkened(0.15))
		# Travessa que segura as águas do telhado e as duas escoras dela.
		barra(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x, 2.0, 0)), Vector3(0.09, 0.62, 0.09), 0.012, VIGA)
		for s in [-1.0, 1.0]:
			barra(Transform3D(Basis(Vector3.RIGHT, s * 0.72), Vector3(x, 1.86, s * 0.135)), Vector3(0.06, 0.3, 0.06), 0.01, VIGA.lightened(0.05))
	for y in [0.89, 1.80]:
		barra(Transform3D(deitada, Vector3(0, y, 0)), Vector3(0.09, 0.98, 0.1), 0.014, varia(VIGA, 0.04))
	for k in 6:
		barra(Transform3D(deitada, Vector3(0, 1.005 + k * 0.137, 0)), Vector3(0.132, 0.9, 0.05), 0.01, varia(TABUA, 0.09), false)

# Papel pregado: folha com a ponta de baixo levantada, linhas de escrita, prego e, em alguns, lacre.
func papel(c: Vector2, t: Vector2, giro: float, linhas: int, lacre: bool) -> void:
	var antes := forma
	forma = forma * Transform3D(Basis(Vector3(0, 0, 1), giro), Vector3(c.x, c.y, 0.031))
	var h := t * 0.5
	var tom := varia(PAPEL, 0.06)
	var sobe := 0.022
	var q := [Vector3(-h.x, h.y, 0), Vector3(h.x, h.y, 0), Vector3(-h.x, -h.y * 0.45, 0.002), Vector3(h.x, -h.y * 0.45, 0.002), Vector3(-h.x * 0.97, -h.y, sobe * 0.6), Vector3(h.x * 0.97, -h.y * 0.97, sobe)]
	quad(LISO, [q[2], q[3], q[1], q[0]], tom)
	quad(LISO, [q[4], q[5], q[3], q[2]], tom.lightened(0.12))
	# Costas da ponta levantada.
	quad(LISO, [q[2], q[3], q[5], q[4]], tom.darkened(0.45))
	var topo := h.y - 0.055
	var passo := (topo + h.y * 0.35) / maxi(1, linhas - 1)
	for i in linhas:
		var y := topo - i * passo
		var largo := h.x * 2 - 0.05
		var fim := largo * (sorte.randf_range(0.55, 0.95) if i > 0 else 0.6)
		var x0 := -largo * 0.5 if i > 0 else -fim * 0.5
		var e := 0.006 if i > 0 else 0.01
		quad(LISO, [Vector3(x0, y - e, 0.004), Vector3(x0 + fim, y - e, 0.004), Vector3(x0 + fim, y + e, 0.004), Vector3(x0, y + e, 0.004)], TINTA.lightened(0.0 if i == 0 else 0.18))
	chapa(circulo(0.013, 6), Vector2(0, h.y - 0.02), 0.014, FERRO)
	if lacre:
		chapa(circulo(0.026, 9), Vector2(h.x * 0.55, -h.y * 0.62), 0.024, LACRE)
	forma = antes

const AGUA_X := 0.68
const BEIRAL := Vector2(0.40, 1.98)
const CUME := 2.36
# Uma das duas águas (a do +Z): telha do poço, testeira, forro e os remates da ponta.
func agua() -> void:
	var a := Vector3(-AGUA_X, BEIRAL.y, BEIRAL.x)
	var b := Vector3(AGUA_X, BEIRAL.y, BEIRAL.x)
	var c := Vector3(AGUA_X, CUME, 0)
	var d := Vector3(-AGUA_X, CUME, 0)
	var sobe := a.distance_to(d) / 1.49
	quad(TELHA, [a, b, c, d], CUMEEIRA.lightened(0.08), [Vector2(0, 0), Vector2(2 * AGUA_X / 1.09, 0), Vector2(2 * AGUA_X / 1.09, sobe), Vector2(0, sobe)])
	var baixa := Vector3(0, -0.055, 0)
	quad(LISO, [a + baixa, b + baixa, b, a], VIGA.darkened(0.05))
	quad(LISO, [d + baixa, c + baixa, b + baixa, a + baixa], VIGA.darkened(0.4))
	for p in [[b, c, 1.0], [d, a, -1.0]]:
		quad(LISO, [p[0] + baixa, p[1] + baixa, p[1], p[0]], VIGA)
	# Telhas do beiral aparecendo na ponta, como no poço.
	var n := 9
	for k in n:
		var x := lerpf(-AGUA_X, AGUA_X, (k + 0.5) / n)
		var desce := (a - d).normalized()
		capa(Vector3(x, a.y, a.z) - desce * 0.09, Vector3(x, a.y, a.z) + desce * 0.025, 0.05, 0.058, varia(CUMEEIRA.darkened(0.12), 0.1))
	# Empena de reboco, um triângulo em cada ponta.
	for s in [-1.0, 1.0]:
		var x: float = s * (POSTE + 0.05)
		var t := [Vector3(x, 2.02, 0), Vector3(x, 2.02, 0.32), Vector3(x, CUME - 0.05, 0)]
		if s > 0:
			t.reverse()
		tri(REBOCO, t, REBOCO_COR, t.map(func(q): return Vector2(q.z, q.y)))

func cumeeira() -> void:
	var n := 6
	for k in n:
		var x := lerpf(-AGUA_X - 0.02, AGUA_X + 0.02, float(k) / n)
		var x2 := lerpf(-AGUA_X - 0.02, AGUA_X + 0.02, (k + 1.12) / n)
		capa(Vector3(x, CUME - 0.012, 0), Vector3(minf(x2, AGUA_X + 0.02), CUME - 0.004, 0), 0.06, 0.07, varia(CUMEEIRA, 0.1))

# --- Traços ------------------------------------------------------------------------------------------

func varia(tom: Color, quanto: float) -> Color:
	var k := sorte.randf_range(-quanto, quanto)
	return tom.lightened(k) if k > 0 else tom.darkened(-k)

func ponto(s: int, p: Vector3, n: Vector3, cor: Color, uv: Vector2) -> void:
	partes[s].set_color(cor)
	partes[s].set_normal((forma.basis * n).normalized())
	partes[s].set_uv(uv)
	partes[s].add_vertex(forma * p)

# Cantos no sentido anti-horário de quem olha de fora. No Godot a frente é o horário: a ordem inverte aqui.
func tri(s: int, p: Array, cor: Color, uv := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], normais := []) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	if n.length_squared() < 1e-12:
		return
	for i in [0, 2, 1]:
		ponto(s, p[i], normais[i] if normais else n, cor, uv[i])

func quad(s: int, p: Array, cor: Color, uv := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], normais := []) -> void:
	for t in [[0, 1, 2], [0, 2, 3]]:
		tri(s, t.map(func(i): return p[i]), cor, t.map(func(i): return uv[i]), t.map(func(i): return normais[i]) if normais else [])

# Peça de madeira com as quinas quebradas. O comprimento é o Y do modelo; o veio corre nele.
func barra(t: Transform3D, tam: Vector3, quina: float, cor: Color, pontas := true) -> void:
	var antes := forma
	forma = forma * t
	var h := tam * 0.5
	var c := quina
	var s := [Vector2(h.x, h.z - c), Vector2(h.x - c, h.z), Vector2(-h.x + c, h.z), Vector2(-h.x, h.z - c), Vector2(-h.x, -h.z + c), Vector2(-h.x + c, -h.z), Vector2(h.x - c, -h.z), Vector2(h.x, -h.z + c)]
	var u := sorte.randf()
	var fio := sorte.randi_range(0, 7) / 8.0 + 0.012
	for i in 8:
		var a: Vector2 = s[(i + 1) % 8]
		var b: Vector2 = s[i]
		var largo := minf(a.distance_to(b), 0.13) / 0.13 * 0.1
		var uv := [Vector2(u, fio), Vector2(u, fio + largo), Vector2(u + tam.y * 0.9, fio + largo), Vector2(u + tam.y * 0.9, fio)]
		var tom := cor.lightened(0.14) if i % 2 == 0 else cor
		quad(MADEIRA, [Vector3(a.x, -h.y, a.y), Vector3(b.x, -h.y, b.y), Vector3(b.x, h.y, b.y), Vector3(a.x, h.y, a.y)], tom, uv)
	for lado in [-1.0, 1.0] if pontas else []:
		for i in range(1, 7):
			var p := [s[0], s[i + 1], s[i]] if lado > 0 else [s[0], s[i], s[i + 1]]
			tri(LISO, p.map(func(q): return Vector3(q.x, h.y * lado, q.y)), cor.darkened(0.3))
	forma = antes

# Meia-cana entre dois pontos, mais larga na ponta de baixo.
func capa(de: Vector3, ate: Vector3, r1: float, r2: float, cor: Color) -> void:
	var eixo := (ate - de).normalized()
	var lado := eixo.cross(Vector3.UP).normalized()
	var cima := lado.cross(eixo)
	for i in 5:
		var a := PI * i / 5
		var b := PI * (i + 1) / 5
		var na := lado * cos(a) + cima * sin(a)
		var nb := lado * cos(b) + cima * sin(b)
		quad(LISO, [ate + na * r2, ate + nb * r2, de + nb * r1, de + na * r1], cor, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [na, nb, nb, na])
		tri(LISO, [ate, ate + nb * r2, ate + na * r2], cor.darkened(0.45))

# --- Contornos no plano (x, z ou x, y) ---------------------------------------------------------------

static func circulo(r: float, n: int) -> Array:
	return range(n).map(func(i): return Vector2.from_angle(TAU * i / n) * r)

static func em(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)

# Retângulo de cantos redondos, no sentido anti-horário visto de cima.
static func contorno(meia: Vector2, raio: float) -> Array:
	var saida := []
	for canto in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]:
		var centro: Vector2 = canto * (meia - Vector2.ONE * raio)
		var inicio: float = canto.angle() + PI / 4
		for i in 5:
			saida.append(centro + Vector2.from_angle(inicio - PI / 2 * i / 4) * raio)
	return saida

static func normal_do_contorno(p: Array, i: int) -> Vector3:
	var t: Vector2 = p[(i + 1) % p.size()] - p[i - 1]
	return Vector3(-t.y, 0, t.x).normalized()

# Friso em volta da base: o perfil é (quanto sai do contorno, altura). Com `fecha`, o miolo é calçado de pedra.
func aba(meia: Vector2, raio: float, perfil: Array, cor: Color, fecha := false) -> void:
	var voltas := perfil.map(func(q): return contorno(meia + Vector2.ONE * q.x, raio + q.x))
	for k in perfil.size() - 1:
		var inclina := Vector2(perfil[k + 1].y - perfil[k].y, perfil[k].x - perfil[k + 1].x).normalized()
		var de: Array = voltas[k]
		var ate: Array = voltas[k + 1]
		for i in de.size():
			var j := (i + 1) % de.size()
			var na := normal_do_contorno(de, i) * inclina.x + Vector3.UP * inclina.y
			var nb := normal_do_contorno(de, j) * inclina.x + Vector3.UP * inclina.y
			quad(LISO, [em(de[i], perfil[k].y), em(de[j], perfil[k].y), em(ate[j], perfil[k + 1].y), em(ate[i], perfil[k + 1].y)], cor, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [na, nb, nb, na])
	if fecha:
		var topo: Array = voltas.back()
		for i in topo.size():
			var p := [Vector2.ZERO, topo[i], topo[(i + 1) % topo.size()]]
			tri(PEDRA, p.map(func(q): return em(q, perfil.back().y)), PEDRA_COR.darkened(0.1), p.map(func(q): return q / 1.35 + Vector2(0.1, 0.06)))

# Chapinha com o contorno dado, da folha até z.
func chapa(p: Array, centro: Vector2, z: float, cor: Color) -> void:
	for i in p.size():
		var a: Vector2 = p[i] + centro
		var b: Vector2 = p[(i + 1) % p.size()] + centro
		quad(LISO, [Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3(b.x, b.y, z), Vector3(a.x, a.y, z)], cor.darkened(0.2))
		tri(LISO, [Vector3(centro.x, centro.y, z), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z)], cor)
