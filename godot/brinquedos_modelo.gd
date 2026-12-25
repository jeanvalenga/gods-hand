extends "res://recanto_modelo.gd"

# Modelos dos brinquedos do Tutu (brinquedo.gd), nos mesmos materiais do recanto. Cada um é montado em volta da origem,
# com o chão no 0; o que o Tutu mexe é peça à parte (`Bolinha`, `Bola`, `Corpo`), com o lugar de descanso em DESCANSO.
const LA := Color(0.75, 0.10, 0.12)
const RAIO_DO_ARRANHADOR := 0.36
const ALTO_DO_ARRANHADOR := 2.25
# Onde a bolinha do arranhador pendura e quanto a corda dela desce.
const PONTA_DO_BRACO := Vector3(0.65, 2.08, 0.33)
const CORDA_DA_BOLINHA := 0.90
const RAIO_DO_NOVELO := 0.42
const DESCANSO := {Bolinha = PONTA_DO_BRACO, Bola = Vector3(0, RAIO_DO_NOVELO + 0.06, 0), Corpo = Vector3(0, 0.22, 0)}

static var feitos := {}

static func criar_brinquedo(id: String) -> Node3D:
	if not feitos.has(id):
		var m = load("res://brinquedos_modelo.gd").new()
		match id:
			"arranhador":
				feitos[id] = {Poste = m.arranhador(), Bolinha = m.bolinha()}
			"novelo":
				feitos[id] = {Fio = m.fio_solto(), Bola = m.novelo()}
			"peixe":
				feitos[id] = {Corpo = m.peixe()}
	var n := Node3D.new()
	n.name = id.capitalize()
	for nome in feitos[id]:
		peca(n, nome, feitos[id][nome], DESCANSO.get(nome, Vector3.ZERO))
	return n

func arranhador() -> ArrayMesh:
	comecar(29)
	var p := Vector2.ZERO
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
	return fechar()

# Bola de corda com a cordinha; a origem é onde ela pendura no braço.
func bolinha() -> ArrayMesh:
	comecar(3)
	fio([Vector3.ZERO, Vector3.DOWN * (CORDA_DA_BOLINHA - 0.1)], 0.022, CORDA)
	esfera(Vector3.DOWN * CORDA_DA_BOLINHA, 0.17, CORDA.lightened(0.05), 8, 6)
	forma = Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3.DOWN * CORDA_DA_BOLINHA)
	for k in 3:
		argola(Vector3.UP * (k - 1) * 0.055, 0.155 - 0.012 * absf(k - 1), 0.026, CORDA.darkened(0.10 * (k % 2)), 10)
	return fechar()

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

# Fio solto do novelo, parado no chão.
func fio_solto() -> ArrayMesh:
	comecar(7)
	var novelo_ := em(Vector2.ZERO, 0.10)
	var solto := Curve3D.new()
	for q in [[0.10, 0.30, 0.1, 0.1], [-0.25, 0.62, -0.22, 0.0], [-0.62, 0.92, 0.0, 0.18], [-0.30, 1.16, 0.2, 0.0], [0.05, 1.02, 0.1, -0.1]]:
		var d := Vector3(q[2], 0, q[3])
		solto.add_point(novelo_ + Vector3(q[0], 0, q[1]), -d, d)
	var pontos := []
	for i in 19:
		pontos.append(solto.sample_baked(solto.get_baked_length() * i / 18.0))
	fio(pontos, 0.026, LA)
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
