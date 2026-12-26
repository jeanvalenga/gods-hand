extends "res://recanto_modelo.gd"

# Modelo da Casa de Ofícios: galpão alto de duas águas com a frente no +Z e um alpendre baixo de cada lado, a marcenaria à
# esquerda e a forja à direita. Pedra, reboco, madeira e telha são os do poço, como no mural e no recanto; o disco do
# frontão segue o do celeiro, com o martelo e o machado no lugar da espiga. As medidas já são as do mundo.
const MEIA := 1.25
const FUNDO := -2.05
const FRENTE := 1.45
const PE := 0.62
const BEIRA_Y := 2.42
const CUME_Y := 3.86
# Alpendres: da parede do galpão até os postes de fora.
const FORA_X := 2.3
const ALPENDRE_ALTO := 2.18
const ALPENDRE_BAIXO := 1.62
const DISCO := Color(0.50, 0.17, 0.10)
const BRASA_COR := Color(1.0, 0.42, 0.10)
const PORTA_COR := Color(0.55, 0.34, 0.19)

static var pronto: ArrayMesh

static func criar() -> Node3D:
	if pronto == null:
		pronto = load("res://oficina_modelo.gd").new().predio()
	var n := Node3D.new()
	peca(n, "Predio", pronto, Vector3.ZERO)
	return n

func predio() -> ArrayMesh:
	comecar(17)
	galpao()
	telhado()
	frontao()
	porta()
	for lado in [-1.0, 1.0]:
		alpendre(lado)
	marcenaria()
	forja()
	return fechar()

# --- Peças ------------------------------------------------------------------------------------------

# Parede em pé entre dois pontos do chão, vista de fora com `a` à esquerda.
func parede(s: int, a: Vector2, b: Vector2, y0: float, y1: float, cor: Color) -> void:
	var largo := a.distance_to(b)
	var uv := [Vector2(0, y1 - y0) / 1.17, Vector2(largo / 1.35, (y1 - y0) / 1.17), Vector2(largo / 1.35, 0), Vector2.ZERO]
	if s == REBOCO:
		uv = [Vector2(0, y0), Vector2(largo, y0), Vector2(largo, y1), Vector2(0, y1)]
	quad(s, [em(a, y0), em(b, y0), em(b, y1), em(a, y1)], cor, uv)

func volta(meia: Vector2, centro: Vector2) -> Array:
	return [centro + Vector2(-meia.x, meia.y), centro + meia, centro + Vector2(meia.x, -meia.y), centro - meia]

# Caixa de pedra em fiadas com o topo de laje.
func pedra(meia: Vector2, centro: Vector2, y0: float, y1: float, laje_ := 0.07) -> void:
	var p := volta(meia, centro)
	for i in 4:
		parede(PEDRA, p[i], p[(i + 1) % 4], y0, y1, PEDRA_COR)
	var antes := forma
	forma = forma * Transform3D(Basis.IDENTITY, em(centro, y1 - 0.01))
	bloco(Vector3(meia.x * 2 + 0.08, laje_, meia.y * 2 + 0.08), varia(REMATE, 0.05))
	forma = antes

# Viga de seção larga × alta entre dois pontos.
func viga(a: Vector3, b: Vector3, grossura: Vector2, cor: Color, pontas := true) -> void:
	var y := (b - a).normalized()
	var x: Vector3 = y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP).normalized()
	barra(Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5), Vector3(grossura.x, a.distance_to(b), grossura.y), minf(grossura.x, grossura.y) * 0.12, cor, pontas)

# Água de telhado: beiral de `a` a `b` (esquerda e direita de quem olha de fora), cume de `d` a `c`.
func cobrir(a: Vector3, b: Vector3, c: Vector3, d: Vector3, capas: int) -> void:
	var largo := a.distance_to(b) / 1.09
	var sobe := a.distance_to(d) / 1.49
	quad(TELHA, [a, b, c, d], CUMEEIRA.lightened(0.08), [Vector2.ZERO, Vector2(largo, 0), Vector2(largo, sobe), Vector2(0, sobe)])
	var baixa := Vector3(0, -0.085, 0)
	quad(LISO, [a + baixa, b + baixa, b, a], VIGA.darkened(0.05))
	quad(LISO, [d + baixa, c + baixa, b + baixa, a + baixa], VIGA.darkened(0.35))
	quad(LISO, [b + baixa, c + baixa, c, b], VIGA)
	quad(LISO, [d + baixa, a + baixa, a, d], VIGA)
	var desce := (a - d).normalized()
	for k in capas:
		var p := a.lerp(b, (k + 0.5) / capas)
		capa(p - desce * 0.13, p + desce * 0.035, 0.066, 0.076, varia(CUMEEIRA.darkened(0.12), 0.1))

func espigao(a: Vector3, b: Vector3, n: int, r: float) -> void:
	for k in n:
		capa(a.lerp(b, float(k) / n), a.lerp(b, minf((k + 1.1) / n, 1.0)) + Vector3.UP * 0.008, r, r * 1.14, varia(CUMEEIRA, 0.1))

# --- Galpão -----------------------------------------------------------------------------------------

func galpao() -> void:
	var meio := Vector2(0, (FRENTE + FUNDO) * 0.5)
	var meia := Vector2(MEIA, (FRENTE - FUNDO) * 0.5)
	var pe := volta(meia + Vector2(0.06, 0.06), meio)
	var corpo := volta(meia, meio)
	for i in 4:
		var j := (i + 1) % 4
		parede(PEDRA, pe[i], pe[j], 0.0, PE, PEDRA_COR)
		quad(LISO, [em(pe[i], PE), em(pe[j], PE), em(corpo[j], PE + 0.05), em(corpo[i], PE + 0.05)], BORDA.darkened(0.08))
		parede(REBOCO, corpo[i], corpo[j], PE, BEIRA_Y, REBOCO_COR)
	for z in [FRENTE, FUNDO]:
		var s := 1.0 if z > 0 else -1.0
		var t := [Vector3(-MEIA * s, BEIRA_Y, z), Vector3(MEIA * s, BEIRA_Y, z), Vector3(0, CUME_Y - 0.06, z)]
		tri(REBOCO, t, REBOCO_COR.lightened(0.04), t.map(func(q): return Vector2(q.x, q.y)))
		# Esqueleto de madeira: cantos, frechal, pendural, travessa e mãos-francesas.
		for x in [-MEIA + 0.06, MEIA - 0.06]:
			viga(Vector3(x, PE, z), Vector3(x, BEIRA_Y, z), Vector2(0.17, 0.13), varia(VIGA, 0.05), false)
		viga(Vector3(-MEIA - 0.05, BEIRA_Y, z), Vector3(MEIA + 0.05, BEIRA_Y, z), Vector2(0.17, 0.17), VIGA)
		viga(Vector3(-0.72, 3.02, z), Vector3(0.72, 3.02, z), Vector2(0.12, 0.11), VIGA.lightened(0.04), false)
		viga(Vector3(0, 3.0, z), Vector3(0, CUME_Y - 0.1, z), Vector2(0.13, 0.11), VIGA, false)
		for lado in [-1.0, 1.0]:
			viga(Vector3(lado * (MEIA - 0.14), 1.72, z + 0.01 * s), Vector3(lado * 0.80, BEIRA_Y - 0.06, z + 0.01 * s), Vector2(0.10, 0.10), VIGA.lightened(0.06), false)
	# Fundo: duas folhas de janela fechadas.
	for lado in [-1.0, 1.0]:
		folha_de_janela(Transform3D(Basis(Vector3.UP, PI), Vector3(lado * 0.52, 1.55, FUNDO - 0.02)))
	for x in [-MEIA, MEIA]:
		for k in 4:
			var z: float = lerpf(FUNDO + 0.06, FRENTE - 0.06, k / 3.0)
			viga(Vector3(x, PE, z), Vector3(x, BEIRA_Y, z), Vector2(0.13, 0.15), varia(VIGA, 0.05), false)

func folha_de_janela(t: Transform3D) -> void:
	var antes := forma
	forma = forma * t
	for k in 4:
		barra(Transform3D(Basis.IDENTITY, Vector3(-0.225 + k * 0.15, 0, 0)), Vector3(0.14, 0.62, 0.05), 0.012, varia(TURQUESA.lerp(VIGA, 0.25), 0.08))
	for y in [-0.2, 0.2]:
		barra(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, y, 0.035)), Vector3(0.07, 0.62, 0.03), 0.008, VIGA)
	barra(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, -0.37, 0.05)), Vector3(0.08, 0.76, 0.16), 0.012, VIGA.lightened(0.05))
	forma = antes

func telhado() -> void:
	var f := FRENTE + 0.34
	var t := FUNDO - 0.30
	var aba := 0.30
	var cai := (CUME_Y - BEIRA_Y) / MEIA
	var bx := MEIA + aba
	var by := BEIRA_Y - aba * cai + 0.10
	var cy := CUME_Y + 0.10
	cobrir(Vector3(bx, by, f), Vector3(bx, by, t), Vector3(0, cy, t), Vector3(0, cy, f), 22)
	cobrir(Vector3(-bx, by, t), Vector3(-bx, by, f), Vector3(0, cy, f), Vector3(0, cy, t), 22)
	espigao(Vector3(0, cy, f + 0.02), Vector3(0, cy, t - 0.02), 13, 0.10)
	# Tábua de beiral nas duas pontas e as terças aparecendo.
	for z in [f - 0.03, t + 0.03]:
		for lado in [-1.0, 1.0]:
			viga(Vector3(lado * bx, by - 0.09, z), Vector3(0, cy - 0.09, z), Vector2(0.16, 0.07), VIGA.darkened(0.05))
			for k in [0.12, 0.55]:
				var q := Vector3(lado * bx, by - 0.25, z).lerp(Vector3(0, cy - 0.25, z), k)
				viga(q, q + Vector3(0, 0, -0.5 * signf(z)), Vector2(0.10, 0.10), VIGA.lightened(0.05))

# Disco do ofício no frontão: aro dourado, fundo telha, martelo e machado cruzados.
func frontao() -> void:
	var antes := forma
	forma = Transform3D(Basis.IDENTITY, Vector3(0, 2.86, FRENTE + 0.05))
	for camada in [[0.50, 0.10, OURO.darkened(0.12)], [0.455, 0.13, OURO.lightened(0.1)], [0.40, 0.135, DISCO]]:
		chapa(circulo(camada[0], 28), Vector2.ZERO, camada[1], camada[2])
	for g in [-0.72, 0.72]:
		forma = Transform3D(Basis(Vector3.BACK, g), Vector3(0, 2.86, FRENTE + (0.06 if g < 0 else 0.085)))
		chapa([Vector2(-0.032, -0.30), Vector2(0.032, -0.30), Vector2(0.032, 0.20), Vector2(-0.032, 0.20)], Vector2.ZERO, 0.135, TABUA.lightened(0.22))
		if g > 0:
			chapa([Vector2(-0.135, -0.062), Vector2(0.135, -0.062), Vector2(0.135, 0.062), Vector2(-0.135, 0.062)], Vector2(0, 0.215), 0.16, OURO.lightened(0.28))
		else:
			chapa([Vector2(-0.06, -0.075), Vector2(0.10, -0.135), Vector2(0.155, 0.0), Vector2(0.10, 0.135), Vector2(-0.06, 0.075)], Vector2(0.045, 0.19), 0.16, OURO.lightened(0.28))
	forma = antes

func porta() -> void:
	var z := FRENTE + 0.02
	quad(LISO, [Vector3(-0.68, 0.1, z), Vector3(0.68, 0.1, z), Vector3(0.68, 2.02, z), Vector3(-0.68, 2.02, z)], VIGA.darkened(0.55))
	for lado in [-1.0, 1.0]:
		for k in 4:
			barra(Transform3D(Basis.IDENTITY, Vector3(lado * (0.095 + k * 0.158), 1.06, z + 0.03)), Vector3(0.15, 1.84, 0.06), 0.014, varia(PORTA_COR, 0.10))
		for y in [0.52, 1.62]:
			barra(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(lado * 0.36, y, z + 0.075)), Vector3(0.085, 0.60, 0.03), 0.01, FERRO)
			chapa_redonda(Vector3(lado * 0.60, y, z + 0.085), 0.045, FERRO.lightened(0.1))
		viga(Vector3(lado * 0.76, 0.0, z + 0.03), Vector3(lado * 0.76, 2.12, z + 0.03), Vector2(0.17, 0.19), VIGA, false)
		argola_em_pe(Vector3(lado * 0.10, 1.08, z + 0.09), 0.055, 0.014, FERRO.lightened(0.15))
	viga(Vector3(-0.94, 2.14, z + 0.04), Vector3(0.94, 2.14, z + 0.04), Vector2(0.20, 0.22), VIGA)
	# Soleira e degrau de pedra.
	for d in [[1.72, 0.16, 0.46, 0.30], [2.05, 0.08, 0.34, 0.62]]:
		var antes := forma
		forma = Transform3D(Basis.IDENTITY, Vector3(0, 0, FRENTE + d[3]))
		bloco(Vector3(d[0], d[1], d[2]), varia(REMATE, 0.05))
		forma = antes

func chapa_redonda(c: Vector3, r: float, cor: Color) -> void:
	var antes := forma
	forma = forma * Transform3D(Basis.IDENTITY, c)
	chapa(circulo(r, 8), Vector2.ZERO, 0.02, cor)
	forma = antes

func argola_em_pe(c: Vector3, r: float, grossura: float, cor: Color) -> void:
	fio(range(13).map(func(i): return c + Vector3(sin(TAU * i / 12) * r, cos(TAU * i / 12) * r, 0)), grossura, cor)

# --- Alpendres --------------------------------------------------------------------------------------

func alpendre(lado: float) -> void:
	var f := FRENTE - 0.02
	var t := FUNDO + 0.10
	var dentro := lado * (MEIA - 0.02)
	var fora_ := lado * (FORA_X + 0.20)
	var y0 := ALPENDRE_BAIXO - 0.02
	var y1 := ALPENDRE_ALTO + 0.08
	var p := [Vector3(fora_, y0, f + 0.18), Vector3(fora_, y0, t - 0.18), Vector3(dentro, y1, t - 0.18), Vector3(dentro, y1, f + 0.18)]
	if lado < 0:
		p = [p[1], p[0], p[3], p[2]]
	cobrir(p[0], p[1], p[2], p[3], 20)
	for z in [t, (f + t) * 0.5, f]:
		var c := Vector2(lado * FORA_X, z)
		pedra(Vector2(0.13, 0.13), c, 0.0, 0.26, 0.05)
		viga(em(c, 0.28), em(c, ALPENDRE_BAIXO - 0.06), Vector2(0.13, 0.13), varia(VIGA, 0.05))
		viga(em(c, ALPENDRE_BAIXO - 0.10), Vector3(lado * MEIA, ALPENDRE_ALTO - 0.10, z), Vector2(0.10, 0.10), VIGA.lightened(0.04), false)
		for s in ([1.0] if z == t else ([-1.0] if z == f else [-1.0, 1.0])):
			viga(em(c, ALPENDRE_BAIXO - 0.46), Vector3(c.x, ALPENDRE_BAIXO - 0.12, z + s * 0.32), Vector2(0.07, 0.07), VIGA.lightened(0.06), false)
	viga(Vector3(lado * FORA_X, ALPENDRE_BAIXO - 0.08, t - 0.14), Vector3(lado * FORA_X, ALPENDRE_BAIXO - 0.08, f + 0.14), Vector2(0.13, 0.13), VIGA)
	# Chão de lajes e mureta no fundo.
	var z0 := t - 0.05
	while z0 < f - 0.05:
		var fim := minf(z0 + sorte.randf_range(0.42, 0.62), f + 0.10)
		var x0 := MEIA + 0.07
		while x0 < FORA_X + 0.16:
			var x1 := minf(x0 + sorte.randf_range(0.36, 0.60), FORA_X + 0.18)
			var g := 0.012
			var q := [Vector3(x0 + g, 0, fim - g), Vector3(x1 - g, 0, fim - g), Vector3(x1 - g, 0, z0 + g), Vector3(x0 + g, 0, z0 + g)]
			if lado < 0:
				q = [q[1], q[0], q[3], q[2]].map(func(r): return Vector3(-r.x, 0, r.z))
			laje(q, 0.07 + sorte.randf() * 0.012, varia(CALCAMENTO, 0.13))
			x0 = x1
		z0 = fim
	pedra(Vector2((FORA_X - MEIA) * 0.5 - 0.10, 0.10), Vector2(lado * (FORA_X + MEIA) * 0.5, t), 0.0, 0.78, 0.09)

# Esquerda: bancada com peças, serra e martelos na parede, tábuas encostadas, cavalete com tora.
func marcenaria() -> void:
	var x := -1.52
	for z in [-1.35, -0.25]:
		for dx in [-0.17, 0.17]:
			viga(Vector3(x + dx, 0.07, z), Vector3(x + dx, 0.72, z), Vector2(0.09, 0.09), varia(VIGA, 0.06))
	for k in 3:
		viga(Vector3(x - 0.16 + k * 0.165, 0.76, -1.55), Vector3(x - 0.16 + k * 0.165, 0.76, -0.05), Vector2(0.155, 0.08), varia(TABUA, 0.08))
	viga(Vector3(x, 0.28, -1.35), Vector3(x, 0.28, -0.25), Vector2(0.08, 0.08), VIGA)
	# Plaina, caixote e pedaços de tábua em cima.
	viga(Vector3(x - 0.05, 0.85, -0.55), Vector3(x + 0.02, 0.85, -0.25), Vector2(0.10, 0.09), TABUA.lightened(0.18))
	viga(Vector3(x - 0.12, 0.82, -1.35), Vector3(x + 0.12, 0.82, -0.85), Vector2(0.12, 0.035), TABUA.lightened(0.24))
	viga(Vector3(x + 0.12, 0.85, -1.38), Vector3(x - 0.06, 0.85, -0.95), Vector2(0.12, 0.035), TABUA.lightened(0.12))
	# Ferramentas na parede do galpão.
	var parede_x: float = -MEIA - 0.045
	viga(Vector3(parede_x, 1.66, -1.45), Vector3(parede_x, 1.66, -0.1), Vector2(0.05, 0.09), VIGA.lightened(0.08))
	for f in [[-1.30, "martelo"], [-1.02, "machado"], [-0.62, "serra"], [-0.24, "martelo"]]:
		ferramenta(Vector3(parede_x - 0.05, 1.62, f[0]), f[1])
	# Cavalete com a tora sendo aparada.
	for z in [0.42, 1.0]:
		for s in [-1.0, 1.0]:
			viga(Vector3(-1.78 + s * 0.24, 0.07, z), Vector3(-1.78 - s * 0.10, 0.62, z), Vector2(0.065, 0.065), varia(VIGA, 0.05))
	deitada(Vector3(-1.78, 0.60, 0.16), Vector3(-1.78, 0.60, 1.26), 0.115, TABUA.darkened(0.12))
	# Tábuas encostadas no poste da frente.
	for k in 3:
		viga(Vector3(-2.02 + k * 0.05, 0.08, FUNDO + 0.38 + k * 0.17), Vector3(-1.34, 1.52 - k * 0.12, FUNDO + 0.30 + k * 0.05), Vector2(0.14, 0.04), varia(TABUA, 0.12))
	for i in 26:
		var q := Vector2(sorte.randf_range(-2.15, -1.45), sorte.randf_range(-0.1, 1.35))
		var g := sorte.randf() * TAU
		var d := Vector3(sin(g), 0, cos(g)) * 0.05
		var l := Vector3(d.z, 0, -d.x) * 0.4
		var c := em(q, 0.092)
		quad(LISO, [c - d - l, c + d - l, c + d + l, c - d + l], varia(TABUA.lightened(0.35), 0.1), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])

# Tora deitada, com as pontas claras.
func deitada(a: Vector3, b: Vector3, r: float, cor: Color) -> void:
	var antes := forma
	var y := (b - a).normalized()
	var x: Vector3 = y.cross(Vector3.UP).normalized()
	forma = forma * Transform3D(Basis(x, y, x.cross(y)), a)
	tora(Vector2.ZERO, r, 0.0, a.distance_to(b), cor)
	var n := 12
	for i in n:
		var da := Vector3(sin(TAU * i / n), 0, cos(TAU * i / n)) * r * 1.06
		var db := Vector3(sin(TAU * (i + 1) / n), 0, cos(TAU * (i + 1) / n)) * r * 1.06
		tri(LISO, [Vector3.ZERO, db, da], TABUA.lightened(0.15))
	forma = antes

# Pendurada pela ponta de cima, no plano da parede (x fixo).
func ferramenta(p: Vector3, qual: String) -> void:
	var ferro := FERRO.lightened(0.22)
	if qual == "serra":
		for lado in [0, 1]:
			var x: float = p.x - 0.012 * lado
			var t := [Vector3(x, p.y, p.z - 0.05), Vector3(x, p.y, p.z + 0.05), Vector3(x, p.y - 0.52, p.z + 0.10), Vector3(x, p.y - 0.52, p.z - 0.05)]
			if lado == 1:
				t.reverse()
			quad(LISO, t, ferro.lightened(0.25))
		viga(Vector3(p.x, p.y + 0.02, p.z - 0.07), Vector3(p.x, p.y + 0.02, p.z + 0.08), Vector2(0.05, 0.13), TABUA)
		return
	viga(Vector3(p.x, p.y - 0.46, p.z), Vector3(p.x, p.y + 0.02, p.z), Vector2(0.035, 0.035), TABUA.lightened(0.08))
	if qual == "martelo":
		viga(Vector3(p.x, p.y, p.z - 0.10), Vector3(p.x, p.y, p.z + 0.10), Vector2(0.075, 0.085), ferro)
	else:
		viga(Vector3(p.x, p.y, p.z - 0.03), Vector3(p.x, p.y - 0.01, p.z + 0.13), Vector2(0.035, 0.17), ferro.lightened(0.12))

# Direita: fornalha de pedra com a chaminé furando o telhado, bigorna no cepo, balde e barras de ferro.
func forja() -> void:
	var c := Vector2(1.72, -1.22)
	pedra(Vector2(0.36, 0.46), c, 0.0, 0.72, 0.08)
	# Brasas na cuba.
	for i in 16:
		var q := c + Vector2(sorte.randf_range(-0.20, 0.20), sorte.randf_range(0.0, 0.34))
		esfera(em(q, 0.80), sorte.randf_range(0.045, 0.075), BRASA_COR.lerp(FERRO, sorte.randf() * 0.65), 5, 3, Vector3(1, 0.7, 1))
	# Coifa e chaminé.
	var h := volta(Vector2(0.34, 0.30), c + Vector2(0, -0.14))
	var g := volta(Vector2(0.20, 0.20), c + Vector2(0, -0.20))
	for i in 4:
		var j := (i + 1) % 4
		quad(LISO, [em(h[i], 1.32), em(h[j], 1.32), em(g[j], 1.72), em(g[i], 1.72)], FERRO.lightened(0.10 if i % 2 == 0 else 0.04))
		quad(LISO, [em(h[i], 1.25), em(h[j], 1.25), em(h[j], 1.32), em(h[i], 1.32)], FERRO.lightened(0.18))
		parede(PEDRA, g[i], g[j], 1.70, 3.10, PEDRA_COR)
	for s in [-1.0, 1.0]:
		viga(Vector3(c.x + s * 0.30, 0.78, c.y - 0.38), Vector3(c.x + s * 0.30, 1.28, c.y - 0.38), Vector2(0.06, 0.06), FERRO.lightened(0.08))
	var antes := forma
	forma = Transform3D(Basis.IDENTITY, em(c + Vector2(0, -0.20), 3.09))
	bloco(Vector3(0.52, 0.10, 0.52), REMATE)
	forma = Transform3D(Basis.IDENTITY, em(c + Vector2(0, -0.20), 3.19))
	bloco(Vector3(0.30, 0.14, 0.30), PEDRA_COR.darkened(0.45))
	forma = antes
	# Bigorna.
	var b := Vector2(1.80, 0.02)
	tora(b, 0.20, 0.07, 0.42, VIGA.lightened(0.10))
	var ferro := FERRO.lightened(0.20)
	viga(em(b, 0.48), em(b, 0.60), Vector2(0.16, 0.15), ferro)
	viga(em(b + Vector2(0, -0.17), 0.65), em(b + Vector2(0, 0.17), 0.65), Vector2(0.15, 0.11), ferro.lightened(0.08))
	viga(em(b + Vector2(0, 0.16), 0.66), em(b + Vector2(0, 0.33), 0.67), Vector2(0.075, 0.06), ferro.lightened(0.04))
	viga(em(b + Vector2(0.10, -0.14), 0.73), em(b + Vector2(-0.16, 0.10), 0.74), Vector2(0.03, 0.03), TABUA)
	viga(em(b + Vector2(0.15, -0.09), 0.74), em(b + Vector2(0.05, -0.19), 0.74), Vector2(0.07, 0.07), ferro)
	# Barril d'água.
	barril(Vector2(2.02, 0.92))
	# Barras e ferramentas na parede.
	var x := MEIA + 0.045
	viga(Vector3(x, 1.66, -0.55), Vector3(x, 1.66, 0.75), Vector2(0.05, 0.09), VIGA.lightened(0.08))
	for f in [[-0.38, "machado"], [-0.05, "martelo"], [0.28, "machado"], [0.60, "martelo"]]:
		ferramenta(Vector3(x + 0.05, 1.62, f[0]), f[1])
	for k in 3:
		viga(Vector3(1.42 + k * 0.05, 0.08, 0.92 + k * 0.10), Vector3(1.33, 1.25 - k * 0.14, 0.86 + k * 0.10), Vector2(0.03, 0.03), ferro)

func barril(p: Vector2) -> void:
	var n := 12
	var perfil := [Vector2(0.17, 0.07), Vector2(0.215, 0.28), Vector2(0.215, 0.40), Vector2(0.175, 0.62)]
	for i in n:
		var a := Vector3(sin(TAU * i / n), 0, cos(TAU * i / n))
		var b := Vector3(sin(TAU * (i + 1) / n), 0, cos(TAU * (i + 1) / n))
		var tom := varia(TABUA.darkened(0.12), 0.09)
		var u := float(i % 8) / 8.0 + 0.012
		for k in 3:
			var q: Vector2 = perfil[k]
			var r: Vector2 = perfil[k + 1]
			quad(MADEIRA, [em(p, q.y) + a * q.x, em(p, q.y) + b * q.x, em(p, r.y) + b * r.x, em(p, r.y) + a * r.x], tom, [Vector2(q.y, u), Vector2(q.y, u + 0.08), Vector2(r.y, u + 0.08), Vector2(r.y, u)], [a, b, b, a])
		tri(LISO, [em(p, 0.57), em(p, 0.57) + a * 0.17, em(p, 0.57) + b * 0.17], Color(0.16, 0.34, 0.40))
		quad(LISO, [em(p, 0.62) + a * 0.175, em(p, 0.62) + b * 0.175, em(p, 0.62) + b * 0.145, em(p, 0.62) + a * 0.145], tom.lightened(0.15))
	for y in [0.16, 0.52]:
		argola(em(p, y), 0.196, 0.022, FERRO.lightened(0.1), n)
