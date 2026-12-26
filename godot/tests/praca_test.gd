extends SceneTree

# Ideia 25, rodada 1: a praça é uma peça só (praca.gd), com a forma quadrada dos mapas 1, 2 e 3 e a redonda, que
# ainda não aparece no jogo. Aqui: as contas das duas formas, a redonda numa ilha de verdade (estradas em 36
# rumos, assentos, caminhos) e nada fora da peça fazendo conta de quadrado.
# Rodar: godot --headless --path godot --script res://tests/praca_test.gd [-- nome do caso]

const Praca = preload("res://praca.gd")
const Rotinas = preload("res://rotinas.gd")
const PASSO := 1.6
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	testar.call_deferred()

func testar() -> void:
	seed(25)
	var casos := OS.get_cmdline_user_args()
	for caso in ["quadrada", "redonda", "contas_iguais", "ilha_dos_mapas", "ilha_redonda", "diagonais", "so_na_peca"]:
		if casos.is_empty() or caso in casos:
			await call(caso)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

# --- A forma quadrada --------------------------------------------------------------------------------

func quadrada() -> void:
	var um = Praca.do_mapa(1)
	conferir(um.antiga() and um.centro == Vector2(6, 24) and um.area == Rect2(-15, -18, 30, 30) and um.rua == 2.5, "Mapa 1: praça de 30 m no lugar de sempre")
	for mapa in [2, 3]:
		var p = Praca.do_mapa(mapa)
		conferir(not p.antiga() and p.centro == Vector2(6, 24) and p.area.is_equal_approx(Rect2(-10.5, -12.6, 21, 21)) and is_equal_approx(p.rua, 1.75), "Mapa %d: a 70%%" % mapa)
	var p = Praca.do_mapa(3)
	var lado: Vector2 = p.mundo(Vector2(12.5, 0))
	conferir(is_equal_approx(p.margem(lado), 2.0) and is_equal_approx(p.distancia(lado), 2.0) and not p.dentro(lado) and p.dentro(lado, -2.01), "Dois metros fora do lado")
	conferir(p.encosto(lado, 0.5).is_equal_approx(p.mundo(Vector2(10, 0))) and p.frente(lado).is_equal_approx(Vector2.LEFT.rotated(-0.55)), "Encosta no lado, e a porta vira pra ele")
	var perto_do_canto: Vector2 = p.mundo(p.area.end - Vector2(1, 3))
	conferir(is_equal_approx(p.margem(perto_do_canto), -1.0) and p.distancia(perto_do_canto) == 0.0, "Dentro, a margem é até o lado mais perto")
	var assentos: Array = p.assentos(PASSO)
	conferir(assentos.size() == 108 and is_equal_approx(assentos[0].y, p.area.end.y - 1.5) and assentos[12].y < -10.0 and separados(assentos, 1.59) \
		and assentos.all(func(uv): return absf(uv.y) > p.rua + 0.5 and p.dentro(p.mundo(uv), 1.49)), "%d assentos no mapa novo, fora da rua, alternando a frente e o fundo" % assentos.size())
	conferir(um.assentos(PASSO).size() == 80 and um.assentos(PASSO)[0].is_equal_approx(Vector2(-12.6, 8)), "80 assentos no mapa 1, a 2,8 m")
	var volta := Array(p.volta(2.6, PASSO))
	conferir(separados(volta, 1.5) and volta.all(func(q): return p.margem(q) > 2.599 and p.margem(q) < 2.6 * sqrt(2.0) + 0.001), "A volta fica na grama")
	conferir(p.contorno().size() == 4 and is_equal_approx(p.beira(lado).a.distance_to(p.beira(lado).b), 21.0), "Quatro lados de 21 m")

# --- A forma redonda ---------------------------------------------------------------------------------

func redonda() -> void:
	for dados in [[Vector2(6, 24), 9.0, 0.55], [Vector2(-31.37, 12.81), 8.5, -1.2], [Vector2(0.99, -0.99), 9.0, 0.0]]:
		var p = Praca.redonda(dados[0], dados[1], dados[2])
		var raio: float = dados[1]
		var ok: bool = not p.antiga() and p.rua == 0.0
		for i in 400:
			var fora := Vector2.from_angle(randf() * TAU)
			var r := randf_range(0.01, 30.0)
			var q: Vector2 = p.centro + fora * r
			ok = ok and p.dentro(q) == (q.distance_to(p.centro) <= raio) and absf(p.margem(q) - (r - raio)) < 0.0001
			ok = ok and is_equal_approx(p.distancia(q), maxf(p.margem(q), 0.0)) and p.plano(p.mundo(fora)).is_equal_approx(fora)
			ok = ok and p.dentro(q, 1.0) == (q.distance_to(p.centro) <= raio - 1.0) and p.dentro(q, -2.0) == (q.distance_to(p.centro) <= raio + 2.0)
			var e: Vector2 = p.encosto(q, 0.5)
			ok = ok and absf(e.distance_to(p.centro) - (raio - 0.5)) < 0.0001 and absf(e.direction_to(p.centro).dot(fora) + 1.0) < 0.0001
			ok = ok and p.frente(q).is_equal_approx(-fora) and absf(p.eixo(q).cross(fora)) < 0.001
			ok = ok and is_equal_approx(p.mira(q, -fora * 3.0), 1.0) and absf(p.mira(q, fora.orthogonal())) < 0.001
			var b: Dictionary = p.beira(q)
			var ali := Geometry2D.get_closest_point_to_segment(q, b.a, b.b)
			ok = ok and b.praca and absf(ali.distance_to(p.centro) - raio) < 0.0001 and absf(b.a.direction_to(b.b).dot(fora)) < 0.001
			ok = ok and p.dentro(p.sorteio(3.0), 2.999)
		conferir(ok, "Círculo de %.1f m em %s: dentro, margem, encosto, porta, eixo, tangente e sorteio" % [raio, dados[0]])
		var no_miolo := 0
		for i in 2000:
			no_miolo += int(p.sorteio(0.0).distance_to(p.centro) < raio * 0.5)
		conferir(absf(no_miolo / 2000.0 - 0.25) < 0.05, "Sorteio espalhado por igual: %d%% na metade de dentro" % (no_miolo / 20))
		conferir(p.roda(0) < p.roda(1) and p.roda(1) < raio and p.meio().is_equal_approx(p.centro), "Os figurantes andam dentro da praça")
		var c: PackedVector2Array = p.contorno()
		conferir(c.size() == 48 and range(48).all(func(k): return absf(c[k].distance_to(p.centro) - raio) < 0.001 and p.margem((c[k] + c[(k + 1) % 48]) / 2) > -0.03), "O contorno passa por dentro da beira, a menos de 3 cm")
		var celulas := {}
		for x in range(-60, 61):
			for z in range(-60, 61):
				if Vector2(x, z).distance_to(p.centro) <= raio:
					celulas[Vector2i(x, z)] = true
		conferir(p.celulas().size() == celulas.size() and p.celulas().all(func(q): return celulas.has(q)), "Todas as células, com o centro fora da grade")
		var assentos: Array = p.assentos(PASSO)
		conferir(assentos.size() >= 70 and separados(assentos, 1.5) and assentos.all(func(uv): return p.dentro(p.mundo(uv), 1.499)) and assentos[0].length() > assentos[-1].length(), "%d assentos, os de fora primeiro" % assentos.size())
		var volta := Array(p.volta(1.0, PASSO))
		conferir(separados(volta, 1.5) and volta.all(func(q): return absf(p.margem(q) - 1.0) < 0.001), "%d lugares na grama em volta" % volta.size())

func separados(pontos: Array, folga: float) -> bool:
	for i in pontos.size():
		for j in i:
			if pontos[i].distance_to(pontos[j]) < folga:
				return false
	return true

# As perguntas têm de concordar entre si nas duas formas.
func contas_iguais() -> void:
	for p in [Praca.do_mapa(1), Praca.do_mapa(3), Praca.redonda(Vector2(-12.3, 40.7), 9.0)]:
		var ok := true
		for i in 3000:
			var q: Vector2 = p.meio() + Vector2(randf_range(-28, 28), randf_range(-28, 28))
			var m: float = p.margem(q)
			if absf(m) < 0.001:
				continue
			ok = ok and p.dentro(q) == (m < 0.0) and absf(p.distancia(q) - maxf(m, 0.0)) < 0.001
			if m < 0.0:
				continue
			var b: Dictionary = p.beira(q)
			ok = ok and absf(q.distance_to(Geometry2D.get_closest_point_to_segment(q, b.a, b.b)) - m) < 0.001
			ok = ok and p.dentro(p.encosto(q, 0.5)) and absf(p.encosto(q, 0.5).distance_to(q) - m - 0.5) < 0.001
			ok = ok and is_equal_approx(p.mira(q, q.direction_to(p.encosto(q, 0.5))), 1.0) and p.frente(q).dot(q.direction_to(p.meio())) > 0.0
		conferir(ok, "Raio %.1f: dentro, margem, distância, beira, encosto, mira e porta concordam" % p.raio)

# --- Na ilha -----------------------------------------------------------------------------------------

func ilha(mapa: int):
	var v = preload("res://avora.tscn").instantiate()
	v.mapa = mapa
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	return v

func ilha_dos_mapas() -> void:
	for mapa in [1, 2, 3]:
		var v = await ilha(mapa)
		var p = v.cidade.praca
		var c = v.construcao
		conferir(is_same(c.praca, p) and p.raio == 0.0 and p.antiga() == (mapa == 1), "Mapa %d: a construção usa a praça da cidade" % mapa)
		conferir(c.vias[0].raio == p.rua and c.vias[0].pedra, "Mapa %d: a rua que os assentos evitam é a de pedra" % mapa)
		conferir(not preload("res://arquivo.gd").capturar(v).cidades[0].has("praca"), "Mapa %d: a praça não vai no save" % mapa)
		v.free()

# Um descampado: chão quase plano, sem lote, rua, árvore nem pedra em 26 m.
func descampado(v) -> Vector2:
	var melhor := Vector2.INF
	var menor := INF
	for x in range(-110, 111, 5):
		for z in range(-110, 111, 5):
			var q := Vector2(x + 0.37, z - 0.21)
			if v.fixos.any(func(f: Rect2): return f.grow(26.0).has_point(q)):
				continue
			if v.construcao.vias.any(func(r): return q.distance_to(Geometry2D.get_closest_point_to_segment(q, r.a, r.b)) < 30.0):
				continue
			var baixo := INF
			var alto := -INF
			for k in 65:
				var s = v.solo_em(Vector3(q.x, 0, q.y) + Vector3(sqrt(k / 65.0) * 26.0, 0, 0).rotated(Vector3.UP, k * 2.4))
				baixo = minf(baixo, s.y if s != null else -INF)
				alto = maxf(alto, s.y if s != null else INF)
			if baixo > 1.5 and alto - baixo < menor:
				menor = alto - baixo
				melhor = q
	return melhor

func ilha_redonda() -> void:
	var v = await ilha(3)
	var c = v.construcao
	var r = v.rotinas
	for n in r.reservas.keys():
		v.remover_arvore(n)
	var p = Praca.redonda(descampado(v), 9.0)
	print("Praça redonda em ", p.centro)
	v.cidade.praca = p
	c.praca = p
	r.assentos.clear()
	r.preparar_mapa()
	# Estradas em 36 rumos: puxadas de dentro da beira e chegando de fora, retas.
	for chegando in [false, true]:
		var boas := 0
		var ligadas := 0
		var pior_vao := 0.0
		var pior_canto := 0.0
		var juncoes := 0
		for k in 36:
			var rumo := Vector2.from_angle(TAU * k / 36 + 0.03)
			c.selecionar("Estrada")
			c.modo_forcado = "livre"
			var beira: Vector2 = p.centro + rumo * 8.4
			var longe: Vector2 = p.centro + rumo * 24.0
			c.inicio = longe if chegando else beira
			c.direcao_inicial = Vector2.ZERO
			c.normal_inicial = Vector2.ZERO
			c.trilha = PackedVector2Array([c.inicio])
			for passo in 30:
				c.seguir_mouse(c.inicio.lerp(beira if chegando else longe, (passo + 1) / 30.0))
			c.fim = c.trilha[-1]
			boas += int(c.desenhar_faixa())
			c.encostar_na_praca()
			c.desenhar_faixa()
			ligadas += int(c.ligado(c.trilha[-1] if chegando else c.trilha[0]))
			juncoes += int(c.juncoes.size() == 1)
			var vao := vaos(p, c.molde.get_child(0).mesh, rumo, c.MEIA_LARGURA)
			pior_vao = maxf(pior_vao, vao[0])
			pior_canto = maxf(pior_canto, vao[1])
			c.cancelar()
		var como := "chegando" if chegando else "saindo"
		conferir(boas == 36 and ligadas == 36, "Estradas %s em 36 rumos: %d boas, %d ligadas" % [como, boas, ligadas])
		conferir(juncoes == 36, "%s: todas com a peça dos cantos (%d)" % [como.capitalize(), juncoes])
		conferir(pior_vao < 0.03, "%s: sem vão entre a estrada e a beira (%.3f m)" % [como.capitalize(), pior_vao])
		conferir(pior_canto < 0.05, "%s: os cantos arredondados terminam na beira (%.3f m)" % [como.capitalize(), pior_canto])
	c.modo_forcado = ""
	# Porta virada pra praça e assistência de 90° saindo dela.
	var porta: Vector2 = c.frente_para_rua(p.centro + Vector2(12, 5), 2.3)
	conferir(porta.is_equal_approx(Vector2(-12, -5).normalized()), "Casa ao lado vira a porta pro meio da praça")
	c.inicio = p.centro + Vector2(6, 6)
	conferir(c.eixo_da_origem().is_equal_approx(Vector2(1, 1).normalized()), "Os encaixes de 45° e 90° saem do raio")
	# Gente: 100 sem casa, cada um no seu lugar, e a rede de caminhos saindo da praça.
	var de_verdade: Array = r.moradores.duplicate()
	var lugares := []
	var na_praca := 0
	var alcanca := true
	for i in 100:
		var falso = Rotinas.Morador.new()
		falso.corpo = de_verdade[0].corpo
		r.moradores.append(falso)
		var q: Vector3 = r.lugar_na_praca(falso)
		lugares.append(Vector2(q.x, q.z))
		na_praca += int(p.dentro(lugares[-1]))
	r.moradores.assign(de_verdade)
	r.lugares_na_praca.clear()
	conferir(separados(lugares, 1.49) and na_praca >= 70, "100 sem casa: %d na praça e o resto na grama em volta" % na_praca)
	r.atualizar_rede()
	conferir(r.celulas_praca.size() > 240 and r.celulas_praca.all(func(q): return r.conectados.has(q) and r.mapa.get_point_weight_scale(q) == 1.0), "A praça inteira é caminho (%d células)" % r.celulas_praca.size())
	for i in 40:
		var q = r.ponto_de_passeio("praca", p.centro, 25.0)
		alcanca = alcanca and q != null and p.dentro(q, 2.999) and r.pisa_na_rede(q)
	conferir(alcanca, "Passeio dentro da praça")
	v.free()

# Achado do GPTÉCO (26 dez): estrada que sai em diagonal deixava vão nos cantos. O buraco é medido na malha: todo
# ponto de fora da praça, na faixa ou entre ela e os dois cantos arredondados, tem de estar calçado.
func diagonais() -> void:
	var v = await ilha(3)
	var c = v.construcao
	for n in v.rotinas.reservas.keys():
		v.remover_arvore(n)
	for raio: float in [9.0, 8.5]:
		var p = Praca.redonda(descampado(v), raio)
		v.cidade.praca = p
		c.praca = p
		for graus in [0, 15, 30, 45, 60, 70, 80]:
			var pior := 0.0
			var boas := 0
			for k in 12:
				var rumo := Vector2.from_angle(TAU * k / 12 + 0.11)
				var u := rumo.rotated(deg_to_rad(graus) * (1 if k % 2 else -1))
				c.selecionar("Estrada")
				# O eixo cruza a beira bem em `rumo`, no ângulo pedido.
				var cruza: Vector2 = p.centro + rumo * raio
				var de := cruza
				while p.margem(de) > -0.5 and de.distance_to(cruza) < 1.4:
					de -= u * 0.02
				var traco := PackedVector2Array([de, cruza + u * 14.0])
				if k % 4 >= 2:
					traco.reverse()
				c.trilha = traco
				c.inicio = traco[0]
				c.fim = traco[1]
				boas += int(c.desenhar_faixa() and c.juncoes.size() == 1)
				pior = maxf(pior, buraco(p, c.molde.get_child(0).mesh, cruza, u, c.MEIA_LARGURA, c.RAIO_CANTO))
				c.cancelar()
			conferir(boas == 12 and pior < 0.02, "Raio %.1f, saindo a %d°: buraco de %.3f m (%d de 12 boas)" % [raio, graus, pior, boas])
	v.free()

# O maior buraco (raio do maior disco descoberto) entre a beira, a faixa e os cantos.
func buraco(p, malha: Mesh, cruza: Vector2, u: Vector2, meia: float, canto: float) -> float:
	var tris := triangulos(p, malha)
	var m := u.orthogonal()
	var pior := 0.0
	var eixo: Vector2 = cruza - p.centro
	for i in range(-60, 61):
		for j in range(-60, 121):
			var q: Vector2 = cruza + m * i * 0.05 + u * j * 0.05
			if p.margem(q) < 0.005 or not esperado(q - p.centro, u, m, eixo.dot(m), p.raio, meia, canto):
				continue
			if not tris.any(func(t): return Geometry2D.point_is_inside_triangle(q, t[0], t[1], t[2])):
				var folga := INF
				for t in tris:
					for k in 3:
						folga = minf(folga, q.distance_to(Geometry2D.get_closest_point_to_segment(q, t[k], t[(k + 1) % 3])))
				pior = maxf(pior, folga)
	return pior

# `q` a partir do centro. Dentro da faixa, dali pra fora; ou entre a beira, a faixa e o arco do canto.
func esperado(q: Vector2, u: Vector2, m: Vector2, eixo: float, raio: float, meia: float, canto: float) -> bool:
	var de_lado := q.dot(m) - eixo
	var ao_longo := q.dot(u)
	if absf(de_lado) <= meia - 0.002:
		return ao_longo > sqrt(maxf(raio * raio - eixo * eixo, 0.0))
	var s := signf(de_lado)
	var beira := (eixo + s * meia) * s
	if absf(eixo + s * meia) >= raio:
		return false
	var fora := eixo + s * (meia + canto)
	var centro := m * fora + u * sqrt((raio + canto) * (raio + canto) - fora * fora)
	var na_praca := centro.normalized() * raio
	var na_rua := centro - m * s * canto
	var quina := m * s * beira + u * sqrt(raio * raio - beira * beira)
	return Geometry2D.point_is_inside_triangle(q, na_praca, na_rua, quina) and q.distance_to(centro) > canto + 0.005

# [maior vão entre a faixa e a beira na largura da estrada, maior distância da beira às pontas dos cantos].
func vaos(p, malha: Mesh, rumo: Vector2, meia: float) -> Array:
	var tris := triangulos(p, malha)
	var vao := 0.0
	for k in range(-9, 10):
		var lado: float = meia * k / 10.0
		var base: Vector2 = p.centro + rumo.orthogonal() * lado
		var d := sqrt(p.raio * p.raio - lado * lado)
		var falta := 0.0
		while falta < 1.0 and not tris.any(func(t): return Geometry2D.point_is_inside_triangle(base + rumo * (d + falta), t[0], t[1], t[2])):
			falta += 0.005
		vao = maxf(vao, falta)
	# A ponta de cada canto é o ponto mais de lado da peça, já na beira.
	var canto := 0.0
	for s in [-1.0, 1.0]:
		var ponta := Vector2.ZERO
		var longe := 0.0
		for t in tris:
			for q: Vector2 in t:
				var de_lado: float = (q - p.centro).dot(rumo.orthogonal()) * s
				if p.margem(q) < 1.0 and de_lado > longe:
					longe = de_lado
					ponta = q
		canto = maxf(canto, absf(p.margem(ponta)) if longe > meia + 0.2 else 1.0)
	return [vao, canto]

# Os triângulos da estrada perto da beira, vistos de cima.
func triangulos(p, malha: Mesh) -> Array:
	var tris := []
	for s in malha.get_surface_count():
		var dados := malha.surface_get_arrays(s)
		var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
		var indices = dados[Mesh.ARRAY_INDEX]
		var ordem: Array = Array(indices) if indices != null and not indices.is_empty() else range(pontos.size())
		for i in range(0, ordem.size() - 2, 3):
			var t := [pontos[ordem[i]], pontos[ordem[i + 1]], pontos[ordem[i + 2]]].map(func(q): return Vector2(q.x, q.z))
			if p.margem(t[0]) < 13.0:
				tris.append(t)
	return tris

# --- Ninguém mais faz conta de quadrado ----------------------------------------------------------------

const SO_PRAS_SUITES := ["const CENTRO = Praca.CENTRO_DO_MAPA", "const PRACA_ANTIGA = Praca.ANTIGA", "var PRACA: Rect2:"]

func so_na_peca() -> void:
	var achados := []
	var busca := RegEx.create_from_string("\\bCENTRO\\b|\\bPRACA\\b|\\bPRACA_ANTIGA\\b|rotated\\(-?0\\.55\\)|Vector2\\(6, ?24\\)")
	var nomes := Array(DirAccess.get_files_at("res://"))
	nomes.append_array(Array(DirAccess.get_files_at("res://ui")).map(func(n): return "ui/" + n))
	for nome: String in nomes:
		if not nome.ends_with(".gd") or nome in ["praca.gd", "escala.gd"]:
			continue
		var linhas := FileAccess.get_file_as_string("res://" + nome).split("\n")
		for i in linhas.size():
			var linha := linhas[i].get_slice("#", 0).replace("Escala.PRACA", "")
			if busca.search(linha) and not (nome == "construcao.gd" and linha in SO_PRAS_SUITES):
				achados.append("%s:%d" % [nome, i + 1])
	conferir(achados.is_empty(), "Só praca.gd sabe onde é a praça e que forma ela tem %s" % [achados])
