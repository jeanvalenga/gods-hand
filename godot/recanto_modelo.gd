extends "res://marco.gd"

# Modelo do Recanto do Tutu (recanto.gd): cercado aberto, sem telhado, feito com a mesma pedra, madeira e corda do
# mural e do poço (materiais do poco.glb). As medidas já são as do mundo e a frente é o +Z.
# Três superfícies no prédio (cor lisa, madeira, pedra); bolinha, novelo e peixe são peças soltas, porque o Tutu
# mexe nelas, e a luz da noite é uma peça só, sem luz de verdade.
const TERRA := Color(0.45, 0.34, 0.23)
const CORDA := Color(0.80, 0.63, 0.40)
const PALHA := Color(0.84, 0.66, 0.32)
const VERDE := Color(0.27, 0.45, 0.17)
const VERMELHO := Color(0.80, 0.13, 0.11)
const TURQUESA := Color(0.10, 0.45, 0.43)
const OURO := Color(0.90, 0.66, 0.24)
const CALCAMENTO := Color(0.63, 0.57, 0.47)
const REMATE := Color(0.68, 0.60, 0.49)
const LA := Color(0.75, 0.10, 0.12)

# O muro acompanha uma elipse aberta na frente: ângulo 0 no fundo, positivo pra direita (+X).
const MEIO_DO_MURO := Vector2(0, 0.25)
const RAIOS_DO_MURO := Vector2(3.72, 3.72)
const FIM_DO_MURO := deg_to_rad(104.0)
const MEIA_ESPESSURA := 0.21
const ALTURA_DO_MURO := 1.12
const POSTES_DE_TRAS := deg_to_rad(25.0)
const POSTES_DA_FRENTE := deg_to_rad(101.0)
const RAIO_DO_POSTE := 0.27
const ALTO_DE_TRAS := 2.45
const ALTO_DA_FRENTE := 2.0
# Lugares de dentro (x, z): cama de feno, arranhador, novelo e peixe.
const CAMA := Vector2(-1.15, -0.55)
const MEIA_CAMA := Vector2(1.95, 1.75)
const ARRANHADOR := Vector2(2.15, -1.05)
const RAIO_DO_ARRANHADOR := 0.36
const ALTO_DO_ARRANHADOR := 2.25
const NOVELO := Vector2(1.35, 0.75)
const RAIO_DO_NOVELO := 0.42
const PEIXE := Vector2(2.2, 1.95)
# Onde a bolinha do arranhador pendura (local do prédio) e quanto a corda dela desce.
const PONTA_DO_BRACO := Vector3(2.80, 2.08, -0.72)
const CORDA_DA_BOLINHA := 0.90

static var prontas := {}

static func criar() -> Node3D:
	if prontas.is_empty():
		var m = load("res://recanto_modelo.gd").new()
		prontas = {predio = m.predio(), bolinha = m.bolinha(), novelo = m.novelo(), peixe = m.peixe(), luzes = m.luzes()}
	var n := Node3D.new()
	peca(n, "Predio", prontas.predio, Vector3.ZERO)
	peca(n, "Bolinha", prontas.bolinha, PONTA_DO_BRACO)
	peca(n, "Novelo", prontas.novelo, Vector3(NOVELO.x, RAIO_DO_NOVELO + 0.06, NOVELO.y))
	peca(n, "Peixe", prontas.peixe, Vector3(PEIXE.x, 0.22, PEIXE.y))
	return n

static func peca(pai: Node3D, nome: String, malha: Mesh, onde: Vector3) -> void:
	var parte := MeshInstance3D.new()
	parte.name = nome
	parte.mesh = malha
	parte.position = onde
	pai.add_child(parte)

# Ponto do eixo do muro nesse ângulo e a direção que sai dele pra fora.
static func no_muro(a: float, afasta := 0.0) -> Vector2:
	var p := MEIO_DO_MURO + Vector2(sin(a) * RAIOS_DO_MURO.x, -cos(a) * RAIOS_DO_MURO.y)
	return p + fora(a) * afasta

static func fora(a: float) -> Vector2:
	return Vector2(sin(a) * RAIOS_DO_MURO.y, -cos(a) * RAIOS_DO_MURO.x).normalized()

func comecar(semente: int) -> void:
	sorte.seed = semente
	partes = {}
	forma = Transform3D.IDENTITY
	for s in [LISO, TELHA, REBOCO, MADEIRA, PEDRA]:
		partes[s] = SurfaceTool.new()
		partes[s].begin(Mesh.PRIMITIVE_TRIANGLES)

func fechar() -> ArrayMesh:
	var m := ArrayMesh.new()
	var poco: Node = preload("res://modelos/poco.glb").instantiate()
	var origem: Mesh = poco.find_children("*", "MeshInstance3D", true, false)[0].mesh
	for s in partes:
		partes[s].index()
		var antes := m.get_surface_count()
		partes[s].commit(m)
		if m.get_surface_count() > antes:
			m.surface_set_material(antes, origem.surface_get_material(s))
	poco.free()
	return m

func predio() -> ArrayMesh:
	comecar(29)
	terra()
	lajes()
	muro()
	for lado in [-1.0, 1.0]:
		poste(lado * POSTES_DE_TRAS, ALTO_DE_TRAS)
		poste(lado * POSTES_DA_FRENTE, ALTO_DA_FRENTE)
		varal(lado)
		lampiao(lado)
		ponta_do_muro(lado)
	placa()
	feno()
	arranhador()
	trepadeira()
	jardim()
	return fechar()

# --- Chão ------------------------------------------------------------------------------------------

# Terra batida: discos em volta do meio, mais clara onde se pisa, com a beira da frente torta.
func terra() -> void:
	var lados := 44
	var aneis := 9
	var mancha := FastNoiseLite.new()
	mancha.seed = 4
	mancha.frequency = 0.55
	var pontos := []
	for i in lados:
		var a := TAU * i / lados
		var alcance := 1.0
		var d := Vector2(sin(a), cos(a))
		var beira := MEIO_DO_MURO + Vector2(d.x * RAIOS_DO_MURO.x, d.y * RAIOS_DO_MURO.y) * (0.97 if d.y < 0.25 else 0.90 + sorte.randf_range(-0.03, 0.03))
		var linha := []
		for k in range(1, aneis + 1):
			var t := float(k) / aneis * alcance
			var q: Vector2 = MEIO_DO_MURO.lerp(beira, t)
			var claro := mancha.get_noise_2d(q.x, q.y) * 0.30 + 0.06 * (1.0 - t)
			var tom := TERRA.lightened(claro) if claro > 0 else TERRA.darkened(-claro)
			linha.append([Vector3(q.x, 0.075 - (0.05 if k == aneis else 0.0), q.y), varia(tom, 0.03)])
		pontos.append(linha)
	for i in lados:
		var j := (i + 1) % lados
		var centro := [Vector3(MEIO_DO_MURO.x, 0.08, MEIO_DO_MURO.y), TERRA.lightened(0.08)]
		tri_cores([centro, pontos[i][0], pontos[j][0]])
		for k in aneis - 1:
			tri_cores([pontos[i][k], pontos[i][k + 1], pontos[j][k + 1]])
			tri_cores([pontos[i][k], pontos[j][k + 1], pontos[j][k]])

	for i in 26:
		var q := no_muro(sorte.randf_range(-1.0, 1.0) * FIM_DO_MURO, -sorte.randf_range(0.35, 1.0)) if i < 15 else MEIO_DO_MURO + Vector2(sorte.randf_range(-2.8, 3.0), sorte.randf_range(1.6, 2.9))
		var r := sorte.randf_range(0.035, 0.085)
		esfera(em(q, 0.08), r, varia(PEDRA_COR.darkened(0.18), 0.15), 5, 3, Vector3(1.0, 0.55, 0.8))
	for i in 34:
		var q := no_muro(sorte.randf_range(-1.0, 1.0) * FIM_DO_MURO, -sorte.randf_range(0.22, 0.42))
		capim(q, sorte.randf_range(0.14, 0.30), varia(VERDE.lightened(0.08), 0.18))

func tri_cores(p: Array) -> void:
	for i in [0, 2, 1]:
		ponto(LISO, p[i][0], Vector3.UP, p[i][1], Vector2.ZERO)

# Passagem de lajes na frente, em duas fiadas que ondulam de leve, como o calçamento da vila.
func lajes() -> void:
	for f in 2:
		var x := -4.05 + (0.0 if f == 0 else 0.0)
		while x < 4.0:
			var largo := minf(sorte.randf_range(0.62, 0.95), 4.08 - x)
			if largo < 0.3:
				break
			var z := 3.30 + f * 0.47
			var onda := func(u: float) -> float: return 0.10 * sin(u * 1.1 + 0.4) - 0.05
			var g := 0.015
			var a := Vector3(x + g, 0, z + onda.call(x) + g)
			var b := Vector3(x + largo - g, 0, z + onda.call(x + largo) + g)
			var c := b + Vector3(sorte.randf_range(-0.04, 0.02), 0, 0.41)
			var d := a + Vector3(sorte.randf_range(-0.02, 0.04), 0, 0.41)
			laje([d, c, b, a], 0.085 + sorte.randf() * 0.015, varia(CALCAMENTO, 0.16))
			x += largo

# Pedra baixa de quatro cantos com a quina quebrada (cantos no sentido anti-horário visto de cima).
func laje(p: Array, alto: float, cor: Color) -> void:
	var meio: Vector3 = (p[0] + p[1] + p[2] + p[3]) / 4.0
	var topo := p.map(func(q): return q.lerp(meio, 0.09) + Vector3.UP * alto)
	var lado := p.map(func(q): return q + Vector3.UP * (alto - 0.03))
	quad(LISO, topo, cor)
	for i in 4:
		var j := (i + 1) % 4
		quad(LISO, [lado[i], lado[j], topo[j], topo[i]], cor.lightened(0.10))
		quad(LISO, [p[i], p[j], lado[j], lado[i]], cor.darkened(0.25))

# --- Muro ------------------------------------------------------------------------------------------

func muro() -> void:
	var passos := 44
	var u := 0.0
	for i in passos:
		var a := lerpf(-FIM_DO_MURO, FIM_DO_MURO, float(i) / passos)
		var b := lerpf(-FIM_DO_MURO, FIM_DO_MURO, float(i + 1) / passos)
		var u2 := u + no_muro(a).distance_to(no_muro(b)) / 1.35
		var na := em(fora(a), 0)
		var nb := em(fora(b), 0)
		var v := ALTURA_DO_MURO / 1.17
		var h := ALTURA_DO_MURO
		quad(PEDRA, [em(no_muro(b, MEIA_ESPESSURA), 0), em(no_muro(a, MEIA_ESPESSURA), 0), em(no_muro(a, MEIA_ESPESSURA), h), em(no_muro(b, MEIA_ESPESSURA), h)], PEDRA_COR, [Vector2(u2, v), Vector2(u, v), Vector2(u, 0), Vector2(u2, 0)], [nb, na, na, nb])
		quad(PEDRA, [em(no_muro(a, -MEIA_ESPESSURA), 0), em(no_muro(b, -MEIA_ESPESSURA), 0), em(no_muro(b, -MEIA_ESPESSURA), h), em(no_muro(a, -MEIA_ESPESSURA), h)], PEDRA_COR, [Vector2(u, v), Vector2(u2, v), Vector2(u2, 0), Vector2(u, 0)], [-na, -nb, -nb, -na])
		# Topo escuro: é o que aparece na fresta entre as pedras de remate.
		quad(LISO, [em(no_muro(a, -MEIA_ESPESSURA), h), em(no_muro(b, -MEIA_ESPESSURA), h), em(no_muro(b, MEIA_ESPESSURA), h), em(no_muro(a, MEIA_ESPESSURA), h)], PEDRA_COR.darkened(0.6))
		u = u2
	for lado in [-1.0, 1.0]:
		var p := [no_muro(lado * FIM_DO_MURO, MEIA_ESPESSURA), no_muro(lado * FIM_DO_MURO, -MEIA_ESPESSURA)]
		if lado > 0:
			p.reverse()
		quad(PEDRA, [em(p[1], 0), em(p[0], 0), em(p[0], ALTURA_DO_MURO), em(p[1], ALTURA_DO_MURO)], PEDRA_COR, [Vector2(0, 0.95), Vector2(0.31, 0.95), Vector2(0.31, 0), Vector2.ZERO])
	# Pedras de remate, uma a uma, um pouco mais largas que o muro.
	var n := 25
	for i in n:
		var a := lerpf(-FIM_DO_MURO, FIM_DO_MURO, (i + 0.04) / n)
		var b := lerpf(-FIM_DO_MURO, FIM_DO_MURO, (i + 0.96) / n)
		remate(a, b, ALTURA_DO_MURO + 0.004, 0.13 + sorte.randf() * 0.05, MEIA_ESPESSURA + 0.05 + sorte.randf() * 0.03, varia(REMATE, 0.09))

# Pedra curva deitada no muro entre dois ângulos, com o topo arredondado.
func remate(a: float, b: float, y: float, alto: float, meia: float, cor: Color) -> void:
	var perfil := [Vector2(meia, 0), Vector2(meia, alto * 0.6), Vector2(meia * 0.75, alto), Vector2(-meia * 0.75, alto), Vector2(-meia, alto * 0.6), Vector2(-meia, 0)]
	var fatias := [a, (a + b) * 0.5, b]
	for k in 2:
		for i in perfil.size() - 1:
			var p: Vector2 = perfil[i]
			var q: Vector2 = perfil[i + 1]
			var tom := cor if i == 2 else (cor.lightened(0.07) if i in [1, 3] else cor.darkened(0.12))
			quad(LISO, [em(no_muro(fatias[k + 1], p.x), y + p.y), em(no_muro(fatias[k], p.x), y + p.y), em(no_muro(fatias[k], q.x), y + q.y), em(no_muro(fatias[k + 1], q.x), y + q.y)], tom)
	for ponta in [[a, true], [b, false]]:
		for i in range(1, perfil.size() - 1):
			var t := [perfil[0], perfil[i], perfil[i + 1]].map(func(q): return em(no_muro(ponta[0], q.x), y + q.y))
			if not ponta[1]:
				t.reverse()
			tri(LISO, t, cor.darkened(0.22))

# O muro termina em degraus de blocos grandes, um de cada lado da entrada.
static func degrau(lado: float, longe: float) -> Vector2:
	return no_muro(lado * FIM_DO_MURO) + rumo_da_ponta(lado) * longe

static func rumo_da_ponta(lado: float) -> Vector2:
	var fim := lado * FIM_DO_MURO
	return Vector2(cos(fim) * RAIOS_DO_MURO.x, sin(fim) * RAIOS_DO_MURO.y).normalized() * lado

func ponta_do_muro(lado: float) -> void:
	var segue := rumo_da_ponta(lado)
	var gira := atan2(segue.x, segue.y)
	for k in [[0.20, 0.0, 0.40], [0.18, 0.40, 0.34], [0.62, 0.0, 0.36]]:
		var onde := degrau(lado, k[0])
		var antes := forma
		forma = Transform3D(Basis(Vector3.UP, gira + sorte.randf_range(-0.06, 0.06)), em(onde, k[1]))
		bloco(Vector3(0.50, k[2], 0.42), varia(REMATE, 0.07))
		forma = antes

func bloco(t: Vector3, cor: Color) -> void:
	var h := t * 0.5
	var c := 0.045
	var volta := func(m: Vector2) -> Array: return [Vector2(-m.x, m.y), Vector2(m.x, m.y), Vector2(m.x, -m.y), Vector2(-m.x, -m.y)]
	var baixo: Array = volta.call(Vector2(h.x, h.z))
	var cima: Array = volta.call(Vector2(h.x - c, h.z - c))
	for i in 4:
		var j := (i + 1) % 4
		quad(LISO, [em(baixo[i], 0), em(baixo[j], 0), em(baixo[j], t.y - c), em(baixo[i], t.y - c)], cor.darkened(0.14))
		quad(LISO, [em(baixo[i], t.y - c), em(baixo[j], t.y - c), em(cima[j], t.y), em(cima[i], t.y)], cor.lightened(0.10))
	quad(LISO, cima.map(func(q): return em(q, t.y)), cor)

# --- Madeira e corda -------------------------------------------------------------------------------

# Tora em pé com o veio do poço, topo serrado mais claro com os anéis.
func tora(p: Vector2, r: float, y: float, alto: float, cor: Color) -> void:
	var n := 12
	var u := sorte.randf()
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var na := Vector3(sin(a), 0, cos(a))
		var nb := Vector3(sin(b), 0, cos(b))
		var base := em(p, y)
		var topo := em(p, y + alto - 0.04)
		var fio := float(i % 8) / 8.0 + 0.012
		var tom := varia(cor, 0.05)
		quad(MADEIRA, [base + na * r * 1.06, base + nb * r * 1.06, topo + nb * r, topo + na * r], tom, [Vector2(u, fio), Vector2(u, fio + 0.1), Vector2(u + alto * 0.9, fio + 0.1), Vector2(u + alto * 0.9, fio)], [na, nb, nb, na])
		var ponta := em(p, y + alto)
		quad(LISO, [topo + na * r, topo + nb * r, ponta + nb * r * 0.88, ponta + na * r * 0.88], cor.lightened(0.18))
		var aneis := [[0.88, 0.62, 0.42], [0.62, 0.55, 0.22], [0.55, 0.28, 0.40], [0.28, 0.0, 0.30]]
		for k in aneis:
			quad(LISO, [ponta + na * r * k[0], ponta + nb * r * k[0], ponta + nb * r * k[1], ponta + na * r * k[1]], cor.lerp(TABUA.lightened(0.15), 0.75).darkened(0.42 - k[2]), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])

func poste(a: float, alto: float) -> void:
	var p := no_muro(a)
	tora(p, RAIO_DO_POSTE, 0.0, alto, varia(VIGA, 0.06))
	for k in 3:
		argola(em(p, alto - 0.42 + k * 0.062), RAIO_DO_POSTE + 0.012, 0.036, varia(CORDA, 0.08), 12)

# Volta de corda deitada em volta de um poste.
func argola(c: Vector3, r: float, grossura: float, cor: Color, n := 12) -> void:
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var da := Vector3(sin(a), 0, cos(a))
		var db := Vector3(sin(b), 0, cos(b))
		var perfil := [Vector2(-0.2, -1), Vector2(0.75, -0.7), Vector2(1, 0), Vector2(0.75, 0.7), Vector2(-0.2, 1)]
		for k in 4:
			var p: Vector2 = perfil[k] * grossura
			var q: Vector2 = perfil[k + 1] * grossura
			quad(LISO, [c + da * (r + p.x) + Vector3.UP * p.y, c + db * (r + p.x) + Vector3.UP * p.y, c + db * (r + q.x) + Vector3.UP * q.y, c + da * (r + q.x) + Vector3.UP * q.y], cor.darkened([0.28, 0.12, 0.0, 0.0][k]))

# Corda entre dois pontos, com barriga; devolve os pontos pra pendurar coisas.
func corda(a: Vector3, b: Vector3, barriga: float, grossura: float, cor: Color, n := 8) -> Array:
	var pontos := []
	for i in n + 1:
		var t := float(i) / n
		pontos.append(a.lerp(b, t) + Vector3.DOWN * barriga * 4.0 * t * (1.0 - t))
	fio(pontos, grossura, cor)
	return pontos

func fio(pontos: Array, grossura: float, cor: Color) -> void:
	for i in pontos.size() - 1:
		var eixo: Vector3 = (pontos[i + 1] - pontos[i]).normalized()
		var lado := eixo.cross(Vector3.UP if absf(eixo.y) < 0.95 else Vector3.RIGHT).normalized() * grossura
		var cima := lado.cross(eixo).normalized() * grossura
		var volta := [lado, cima, -lado, -cima]
		for k in 4:
			quad(LISO, [pontos[i] + volta[k], pontos[i] + volta[(k + 1) % 4], pontos[i + 1] + volta[(k + 1) % 4], pontos[i + 1] + volta[k]], cor.darkened(0.0 if k in [0, 1] else 0.2))

# Corda com bandeirolas do poste da frente ao de trás.
func varal(lado: float) -> void:
	var a := em(no_muro(lado * POSTES_DE_TRAS), ALTO_DE_TRAS - 0.40)
	var b := em(no_muro(lado * POSTES_DA_FRENTE), ALTO_DA_FRENTE - 0.38)
	# Acompanha a curva do muro por um ponto no meio, preso num remate.
	var meio := no_muro(lado * deg_to_rad(63.0))
	var m := em(meio, ALTURA_DO_MURO + 0.72)
	estaca(meio, lado)
	for trecho in [[a, m], [m, b]]:
		var p := corda(trecho[0], trecho[1], 0.20, 0.022, CORDA)
		for k in [2, 4, 6]:
			var eixo: Vector3 = (p[k + 1] - p[k - 1]).normalized()
			var q: Vector3 = p[k]
			var cor := varia(TURQUESA if k != 4 else OURO.lerp(BORDA, 0.35), 0.06)
			var t := [q - eixo * 0.15, q + Vector3.DOWN * 0.36, q + eixo * 0.15]
			tri(LISO, t, cor)
			t.reverse()
			tri(LISO, t, cor.darkened(0.12))

func estaca(p: Vector2, _lado: float) -> void:
	tora(p, 0.075, ALTURA_DO_MURO - 0.1, 0.92, VIGA)

# Lampião preso por dentro do poste da frente: gancho, tampa, vidro âmbar e fundo.
static func lugar_do_lampiao(lado: float) -> Vector3:
	var a := lado * POSTES_DA_FRENTE
	var p := no_muro(a, -(RAIO_DO_POSTE + 0.24))
	return Vector3(p.x, 1.05, p.y)

func lampiao(lado: float) -> void:
	var c := lugar_do_lampiao(lado)
	var a := lado * POSTES_DA_FRENTE
	var topo := em(no_muro(a, -RAIO_DO_POSTE * 0.8), 1.62)
	fio([topo, Vector3(c.x, 1.64, c.z), c + Vector3.UP * 0.40], 0.018, FERRO)
	var n := 6
	var perfil := [[Vector2(0.03, 0.42), Vector2(0.09, 0.36), FERRO], [Vector2(0.09, 0.36), Vector2(0.155, 0.27), FERRO.lightened(0.08)], [Vector2(0.155, 0.27), Vector2(0.12, 0.25), FERRO],
		[Vector2(0.115, 0.25), Vector2(0.10, 0.03), Color(1.0, 0.72, 0.28)], [Vector2(0.10, 0.03), Vector2(0.14, 0.0), FERRO.lightened(0.05)], [Vector2(0.14, 0.0), Vector2(0.10, -0.05), FERRO], [Vector2(0.10, -0.05), Vector2(0.0, -0.05), FERRO]]
	for i in n:
		var da := Vector3(sin(TAU * i / n), 0, cos(TAU * i / n))
		var db := Vector3(sin(TAU * (i + 1) / n), 0, cos(TAU * (i + 1) / n))
		for f in perfil:
			var p: Vector2 = f[0]
			var q: Vector2 = f[1]
			quad(LISO, [c + da * q.x + Vector3.UP * q.y, c + db * q.x + Vector3.UP * q.y, c + db * p.x + Vector3.UP * p.y, c + da * p.x + Vector3.UP * p.y], f[2])
		# Armação nos cantos do vidro.
		fio([c + da * 0.118 + Vector3.UP * 0.26, c + da * 0.104 + Vector3.UP * 0.02], 0.010, FERRO)

# Placa de madeira entre os postes de trás, com o topo em arco e a pata dourada dos dois lados.
func placa() -> void:
	var a := no_muro(-POSTES_DE_TRAS)
	var b := no_muro(POSTES_DE_TRAS)
	var meia := (b.x - a.x) * 0.5 - RAIO_DO_POSTE * 0.6
	var z := (a.y + b.y) * 0.5
	var n := 11
	var antes := forma
	forma = Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
	var arco := func(x: float) -> float: return 1.98 + 0.30 * (1.0 - (x / meia) * (x / meia))
	var tabuas := 3
	for k in tabuas:
		for lado in [1.0, -1.0]:
			for i in n:
				var x0 := lerpf(-meia, meia, float(i) / n)
				var x1 := lerpf(-meia, meia, float(i + 1) / n)
				var cor := varia(VIGA.lerp(TABUA, 0.35), 0.03).darkened(0.05 * (k % 2))
				var y := func(x: float, t: float) -> float: return lerpf(1.30, arco.call(x), t)
				var t0 := float(k) / tabuas + (0.012 if k > 0 else 0.0)
				var t1 := float(k + 1) / tabuas - 0.012
				var p := [Vector3(x0, y.call(x0, t0), 0.055 * lado), Vector3(x1, y.call(x1, t0), 0.055 * lado), Vector3(x1, y.call(x1, t1), 0.055 * lado), Vector3(x0, y.call(x0, t1), 0.055 * lado)]
				var fio_uv := k * 0.25 + 0.012
				var uv := [Vector2(x0 * 0.9, fio_uv + 0.2), Vector2(x1 * 0.9, fio_uv + 0.2), Vector2(x1 * 0.9, fio_uv), Vector2(x0 * 0.9, fio_uv)]
				if lado < 0:
					p.reverse()
					uv.reverse()
				quad(MADEIRA, p, cor, uv)
	# Miolo escuro entre as tábuas e a moldura em arco.
	for i in n:
		var x0 := lerpf(-meia, meia, float(i) / n)
		var x1 := lerpf(-meia, meia, float(i + 1) / n)
		for lado in [1.0, -1.0]:
			var p := [Vector3(x0, 1.30, 0.045 * lado), Vector3(x1, 1.30, 0.045 * lado), Vector3(x1, arco.call(x1), 0.045 * lado), Vector3(x0, arco.call(x0), 0.045 * lado)]
			if lado < 0:
				p.reverse()
			quad(LISO, p, VIGA.darkened(0.55))
		var m0 := Vector3(x0, arco.call(x0) + 0.03, 0)
		var m1 := Vector3(x1, arco.call(x1) + 0.03, 0)
		var eixo := (m1 - m0).normalized()
		barra(Transform3D(Basis(Vector3(0, 0, 1), -PI / 2 + atan2(eixo.y, eixo.x)), (m0 + m1) * 0.5), Vector3(0.11, m0.distance_to(m1) + 0.03, 0.17), 0.015, VIGA.darkened(0.08), i in [0, n - 1])
	barra(Transform3D(Basis(Vector3(0, 0, 1), PI / 2), Vector3(0, 1.28, 0)), Vector3(0.10, meia * 2, 0.17), 0.015, VIGA.darkened(0.08))
	for lado in 2:
		forma = Transform3D(Basis(Vector3.UP, lado * PI), Vector3(0, 0, z))
		var c := Vector2(0, 1.76)
		medalha(c)
	forma = antes

func medalha(c: Vector2) -> void:
	for camada in [[0.285, 0.085, OURO.darkened(0.15)], [0.245, 0.10, OURO.lightened(0.12)], [0.215, 0.104, VIGA.darkened(0.25)]]:
		chapa(circulo(camada[0], 24), c, camada[1], camada[2])
	# Pata: a almofada grande e quatro dedos.
	var almofada := range(14).map(func(i):
		var d := Vector2.from_angle(TAU * i / 14)
		return Vector2(d.x * 0.095, d.y * 0.072 - 0.018 * absf(d.x) * (1.0 if d.y < 0 else 0.0)))
	chapa(almofada, c + Vector2(0, -0.062), 0.128, OURO.lightened(0.10))
	for d in [[-0.112, 0.022, 0.033], [-0.045, 0.092, 0.038], [0.045, 0.092, 0.038], [0.112, 0.022, 0.033]]:
		chapa(range(10).map(func(i): return Vector2.from_angle(TAU * i / 10) * Vector2(d[2], d[2] * 1.3)), c + Vector2(d[0], d[1]), 0.128, OURO.lightened(0.10))

# --- Feno e brinquedos -----------------------------------------------------------------------------

func feno() -> void:
	var lados := 22
	var perfil := [Vector2(1.0, 0.05), Vector2(0.93, 0.20), Vector2(0.78, 0.29), Vector2(0.55, 0.22), Vector2(0.25, 0.17), Vector2(0.0, 0.16)]
	var volta := []
	for i in lados:
		var a := TAU * i / lados
		var k := sorte.randf_range(0.93, 1.05)
		volta.append(perfil.map(func(q): return Vector3(CAMA.x + sin(a) * MEIA_CAMA.x * q.x * k, q.y * sorte.randf_range(0.9, 1.1), CAMA.y + cos(a) * MEIA_CAMA.y * q.x * k)))
	for i in lados:
		var j := (i + 1) % lados
		for k in perfil.size() - 1:
			var cor := varia(PALHA.darkened(0.30 if k == 0 else 0.16), 0.08)
			quad(LISO, [volta[i][k], volta[j][k], volta[j][k + 1], volta[i][k + 1]], cor)
	# Palhas soltas por cima, em todas as direções, mais compridas na beira.
	for i in 330:
		var a := sorte.randf() * TAU
		var r := sqrt(sorte.randf_range(0.02, 1.12))
		var q := CAMA + Vector2(sin(a) * MEIA_CAMA.x, cos(a) * MEIA_CAMA.y) * r
		var alto := 0.24 if r > 0.6 and r < 0.92 else (0.19 if r <= 0.6 else 0.085)
		var giro := sorte.randf() * TAU
		var d := Vector3(sin(giro), sorte.randf_range(-0.08, 0.20), cos(giro)) * sorte.randf_range(0.22, 0.42)
		var lado := Vector3(d.z, 0, -d.x).normalized() * 0.017
		var c := em(q, alto + sorte.randf() * 0.07)
		var tom := varia(PALHA, 0.20)
		var p := [c - d + lado, c - d - lado, c + d - lado * 0.4, c + d + lado * 0.4]
		quad(LISO, p, tom, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])

func arranhador() -> void:
	var p := ARRANHADOR
	tora(p, RAIO_DO_ARRANHADOR + 0.13, 0.02, 0.20, VIGA)
	tora(p, RAIO_DO_ARRANHADOR - 0.05, 0.2, 0.12, VIGA.darkened(0.2))
	# Corda enrolada: voltas grossas, uma em cima da outra.
	var voltas := 19
	var y0 := 0.28
	var passo := (ALTO_DO_ARRANHADOR - 0.24 - y0) / voltas
	for k in voltas:
		argola(em(p, y0 + (k + 0.5) * passo), RAIO_DO_ARRANHADOR - 0.05, passo * 0.56, varia(CORDA, 0.07), 14)
	tora(p, RAIO_DO_ARRANHADOR + 0.05, ALTO_DO_ARRANHADOR - 0.24, 0.24, VIGA.lightened(0.05))
	var ponta := PONTA_DO_BRACO
	var de := em(p, ponta.y)
	var meio := (de + ponta) * 0.5
	var eixo := (ponta - de).normalized()
	var lado := eixo.cross(Vector3.UP).normalized()
	barra(Transform3D(Basis(lado.cross(eixo), eixo, lado), meio + eixo * 0.05), Vector3(0.10, de.distance_to(ponta) + 0.1, 0.10), 0.02, VIGA.lightened(0.1))
	argola(ponta, 0.05, 0.03, CORDA, 8)
	# Fio solto do novelo, no chão.
	var novelo_ := em(NOVELO, 0.10)
	var solto := Curve3D.new()
	for q in [[0.10, 0.30, 0.1, 0.1], [-0.25, 0.62, -0.22, 0.0], [-0.62, 0.92, 0.0, 0.18], [-0.30, 1.16, 0.2, 0.0], [0.05, 1.02, 0.1, -0.1]]:
		var d := Vector3(q[2], 0, q[3])
		solto.add_point(novelo_ + Vector3(q[0], 0, q[1]), -d, d)
	var pontos := []
	for i in 19:
		pontos.append(solto.sample_baked(solto.get_baked_length() * i / 18.0))
	fio(pontos, 0.026, LA)

# Bola de corda com a cordinha; a origem é onde ela pendura no braço.
func bolinha() -> ArrayMesh:
	comecar(3)
	fio([Vector3.ZERO, Vector3.DOWN * (CORDA_DA_BOLINHA - 0.1)], 0.022, CORDA)
	esfera(Vector3.DOWN * CORDA_DA_BOLINHA, 0.17, CORDA.lightened(0.05), 8, 6)
	forma = Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3.DOWN * CORDA_DA_BOLINHA)
	for k in 3:
		argola(Vector3.UP * (k - 1) * 0.055, 0.155 - 0.012 * absf(k - 1), 0.026, CORDA.darkened(0.10 * (k % 2)), 10)
	return fechar()

func esfera(c: Vector3, r: float, cor: Color, lados := 10, aneis := 7, achata := Vector3.ONE) -> void:
	for j in aneis:
		var t0 := PI * j / aneis
		var t1 := PI * (j + 1) / aneis
		for i in lados:
			var ponto_em := func(t: float, k: int) -> Vector3: return Vector3(sin(t) * sin(TAU * k / lados), -cos(t), sin(t) * cos(TAU * k / lados))
			var n := [ponto_em.call(t0, i), ponto_em.call(t0, i + 1), ponto_em.call(t1, i + 1), ponto_em.call(t1, i)]
			var p := n.map(func(q): return c + q * r * achata)
			quad(LISO, p, cor.darkened(0.16 * (1.0 - float(j) / aneis)), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], n)

func novelo() -> ArrayMesh:
	comecar(7)
	esfera(Vector3.ZERO, RAIO_DO_NOVELO * 0.93, LA.darkened(0.35), 12, 8)
	# Voltas de lã em feixes cruzados.
	for feixe in 6:
		var eixo := Basis(Vector3(sorte.randf() - 0.5, sorte.randf() - 0.5, sorte.randf() - 0.5).normalized(), sorte.randf_range(0.6, 2.6))
		forma = Transform3D(eixo, Vector3.ZERO)
		for k in 6:
			var h := (k - 2.5) * 0.062
			argola(Vector3.UP * h, sqrt(RAIO_DO_NOVELO * RAIO_DO_NOVELO - h * h) - 0.03 + feixe * 0.002, 0.034, varia(LA, 0.10), 16)
	return fechar()

# Peixe de madeira pintada, deitado no chão de lado, com o nariz pro -X.
func peixe() -> ArrayMesh:
	comecar(5)
	var corpo := [Vector2(-0.52, 0.02), Vector2(-0.44, 0.10), Vector2(-0.26, 0.19), Vector2(0.0, 0.215), Vector2(0.24, 0.14), Vector2(0.40, 0.065)]
	var n := 10
	for k in corpo.size() - 1:
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			var em_volta := func(q: Vector2, g: float) -> Vector3: return Vector3(q.x, sin(g) * q.y, cos(g) * q.y * 0.62)
			var meio := sin((a + b) * 0.5)
			var cor := OURO.darkened(0.08) if meio < -0.25 or k == 0 else TURQUESA.lightened(0.16 if (k + i) % 2 == 0 else 0.02)
			quad(LISO, [em_volta.call(corpo[k], a), em_volta.call(corpo[k], b), em_volta.call(corpo[k + 1], b), em_volta.call(corpo[k + 1], a)], cor)
	for p in [[[Vector2(0.36, 0.05), Vector2(0.70, 0.22), Vector2(0.58, 0.0)], TURQUESA], [[Vector2(0.36, -0.05), Vector2(0.58, 0.0), Vector2(0.70, -0.22)], TURQUESA],
			[[Vector2(-0.18, 0.18), Vector2(0.02, 0.34), Vector2(0.20, 0.14)], OURO], [[Vector2(-0.08, -0.17), Vector2(0.12, -0.12), Vector2(0.10, -0.30)], TURQUESA]]:
		var q: Array = p[0].map(func(v): return Vector3(v.x, v.y, 0))
		for z in [0.025, -0.025]:
			var t: Array = q.map(func(v): return v + Vector3(0, 0, z))
			tri(LISO, t, p[1])
			t.reverse()
			tri(LISO, t, p[1].darkened(0.1))
	for z in [1.0, -1.0]:
		esfera(Vector3(-0.33, 0.055, 0.085 * z), 0.036, FERRO, 6, 4)
	return fechar()

# --- Plantas ---------------------------------------------------------------------------------------

func folha(c: Vector3, n: Vector3, tamanho: float, cor: Color) -> void:
	var cima := Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT
	var lado := n.cross(cima).normalized().rotated(n, sorte.randf_range(-1.2, 1.2))
	var ponta := lado.cross(n).normalized()
	var p := [c - ponta * tamanho * 0.6, c + lado * tamanho * 0.42 + n * 0.015, c + ponta * tamanho * 0.6 + n * tamanho * 0.25, c - lado * tamanho * 0.42 + n * 0.015]
	quad(LISO, p, cor, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [n, n, n, n])
	p.reverse()
	quad(LISO, p, cor.darkened(0.15), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [n, n, n, n])

func flor(c: Vector3, n: Vector3, r: float, cor: Color, miolo: Color, petalas := 5) -> void:
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u)
	var gira := sorte.randf() * TAU
	for i in petalas:
		var a := gira + TAU * i / petalas
		var d := u * cos(a) + v * sin(a)
		var l := (u * -sin(a) + v * cos(a)) * r * 0.42
		var p := [c, c + d * r * 0.6 + l + n * r * 0.18, c + d * r + n * r * 0.22, c + d * r * 0.6 - l + n * r * 0.18]
		var tom := varia(cor, 0.10)
		quad(LISO, p, tom, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [n, n, n, n])
		p.reverse()
		quad(LISO, p, tom, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [n, n, n, n])
	folha(c + n * r * 0.12, n, r * 0.42, miolo)

# Moitas que escorrem dos dois lados do muro, cheias no alto e ralas embaixo, com flores vermelhas.
func trepadeira() -> void:
	for lado in [-1.0, 1.0]:
		for moita in [[36.0, 13.0, 130], [54.0, 13.0, 120], [82.0, 11.0, 75]]:
			var centro: float = moita[0]
			for i in moita[2]:
				var a: float = deg_to_rad(lado * (centro + sorte.randfn(0.0, moita[1] * 0.5)))
				var f := em(fora(a), 0)
				var face: float = 1.0 if sorte.randf() < 0.45 else -1.0
				var desce := pow(sorte.randf(), 1.7)
				var y := lerpf(ALTURA_DO_MURO + 0.26, 0.28, desce)
				var afasta := face * (MEIA_ESPESSURA + 0.05 + sorte.randf() * 0.10) if y < ALTURA_DO_MURO + 0.08 else sorte.randf_range(-0.30, 0.30)
				var n := (f * face + Vector3.UP * (0.35 if y < ALTURA_DO_MURO else 1.4)).normalized()
				folha(em(no_muro(a, afasta), y), n, sorte.randf_range(0.20, 0.32), varia(VERDE, 0.24))
			for i in (7 if centro < 60 else 4):
				var a: float = deg_to_rad(lado * (centro + sorte.randf_range(-0.6, 0.6) * moita[1]))
				var face: float = -1.0 if i % 3 != 0 else 1.0
				var n := (em(fora(a), 0) * face + Vector3.UP * 0.9).normalized()
				flor(em(no_muro(a, face * 0.20), ALTURA_DO_MURO + 0.20 + sorte.randf() * 0.16), n, sorte.randf_range(0.17, 0.22), VERMELHO, OURO)
	# Ramos subindo nos postes de trás, até a placa.
	for lado in [-1.0, 1.0]:
		var p := no_muro(lado * POSTES_DE_TRAS)
		for i in 26:
			var t := float(i) / 26
			var g := t * 9.0
			var d := Vector3(sin(g), 0, cos(g))
			folha(em(p, 0.9 + t * 1.05) + d * (RAIO_DO_POSTE + 0.03), (d + Vector3.UP * 0.3).normalized(), 0.18, varia(VERDE, 0.2))

# Margaridas, lavanda e tufos de capim nas pontas de fora, longe da passagem.
func jardim() -> void:
	for lado in [-1.0, 1.0]:
		for moita in [Vector2(3.95, 2.75), Vector2(3.80, 3.0), Vector2(3.95, -2.5), Vector2(2.9, -3.75)]:
			var c := Vector2(moita.x * lado, moita.y)
			for i in 11:
				var a := sorte.randf() * TAU
				var q := c + Vector2(sin(a), cos(a)) * sorte.randf() * 0.22
				q = q.clamp(Vector2(-4.1, -4.1), Vector2(4.1, 4.1))
				capim(q, sorte.randf_range(0.18, 0.34), varia(VERDE.lightened(0.10), 0.18))
			for i in 4:
				var a := sorte.randf() * TAU
				var q := c + Vector2(sin(a), cos(a)) * sorte.randf() * 0.20
				q = q.clamp(Vector2(-4.05, -4.05), Vector2(4.05, 4.05))
				if moita.y > 2.9 or moita.y < -3.0:
					lavanda(q)
				else:
					flor(em(q, 0.24 + sorte.randf() * 0.08), Vector3(sin(a) * 0.3, 1, cos(a) * 0.3).normalized(), 0.085, Color(0.95, 0.93, 0.86), OURO, 6)

func capim(q: Vector2, alto: float, cor: Color) -> void:
	var g := sorte.randf() * TAU
	var l := Vector3(sin(g), 0, cos(g)) * 0.025
	var topo := em(q, alto) + Vector3(cos(g), 0, -sin(g)) * alto * 0.35
	var t := [em(q, 0) - l, em(q, 0) + l, topo]
	tri(LISO, t, cor, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [Vector3.UP, Vector3.UP, Vector3.UP])
	t.reverse()
	tri(LISO, t, cor, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [Vector3.UP, Vector3.UP, Vector3.UP])

func lavanda(q: Vector2) -> void:
	var alto := sorte.randf_range(0.34, 0.48)
	fio([em(q, 0), em(q, alto * 0.6)], 0.012, VERDE)
	esfera(em(q, alto * 0.78), 0.10, varia(Color(0.47, 0.36, 0.66), 0.12), 5, 4, Vector3(0.42, 1.2, 0.42))

# --- Luz da noite ----------------------------------------------------------------------------------

# Vidro aceso, clarão em volta e mancha no chão de cada lampião, numa malha só que soma luz (recanto.gd). `UV` vai
# do meio à beira e a cor do vértice dá a força.
func luzes() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var placa_ := func(c: Vector3, u: Vector3, v: Vector3, forca: float) -> void:
		for q in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
			st.set_color(Color(forca, forca, forca))
			st.set_uv(Vector2(q[0], q[1]) * 0.5 + Vector2(0.5, 0.5))
			st.add_vertex(c + u * q[0] + v * q[1])
	for lado in [-1.0, 1.0]:
		var c := lugar_do_lampiao(lado) + Vector3.UP * 0.14
		for k in 3:
			var d := Vector3(sin(PI * k / 3), 0, cos(PI * k / 3))
			placa_.call(c, d * 0.62, Vector3.UP * 0.62, 0.85)
			placa_.call(c, d * 0.17, Vector3.UP * 0.21, 2.2)
		placa_.call(Vector3(c.x - lado * 0.75, 0.16, c.z + 0.1), Vector3(2.7, 0, 0), Vector3(0, 0, 2.7), 0.85)
	return st.commit()
