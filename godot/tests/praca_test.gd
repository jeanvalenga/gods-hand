extends SceneTree

# Ideia 25, rodadas 1 e 2: a praça é uma peça só (praca.gd), com a forma quadrada dos mapas 1, 2 e 3 e a redonda do 4.
# Aqui: as contas das duas formas, a redonda num descampado (estradas em 36 rumos, assentos, caminhos), a partida nova
# (árvore no meio sem a base, nada de rua, 36 rumos com as casas no lugar, save) e nada fora da peça fazendo conta de
# quadrado. O caso `dia` (160 moradores por um dia inteiro, uns 3 min) só roda se for pedido pelo nome.
# Rodar: godot --headless --path godot --script res://tests/praca_test.gd [-- nome do caso]

const Praca = preload("res://praca.gd")
const Rotinas = preload("res://rotinas.gd")
const PASSO := 1.6
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").mapa_de_partida = 4 # a vila que nasce pronta; começar do zero é da comeco_test
	testar.call_deferred()

func testar() -> void:
	seed(25)
	var casos := OS.get_cmdline_user_args()
	for caso in ["quadrada", "redonda", "contas_iguais", "ilha_dos_mapas", "ilha_redonda", "diagonais", "partida_nova", "calcamento_novo", "save_novo", "so_na_peca"]:
		if casos.is_empty() or caso in casos:
			await call(caso)
	if "dia" in casos:
		await dia()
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
		conferir(p.roda(0) < p.roda(1) and p.roda(0) > raio and p.meio().is_equal_approx(p.centro), "Os figurantes andam em volta da praça, por fora do Tutu e do mural")
		var c: PackedVector2Array = p.contorno()
		conferir(c.size() == 48 and range(48).all(func(k): return absf(c[k].distance_to(p.centro) - raio) < 0.001 and p.margem((c[k] + c[(k + 1) % 48]) / 2) > -0.03), "O contorno passa por dentro da beira, a menos de 3 cm")
		var celulas := {}
		for x in range(-60, 61):
			for z in range(-60, 61):
				if Vector2(x, z).distance_to(p.centro) <= raio:
					celulas[Vector2i(x, z)] = true
		conferir(p.celulas().size() == celulas.size() and p.celulas().all(func(q): return celulas.has(q)), "Todas as células, com o centro fora da grade")
		var assentos: Array = p.assentos(PASSO)
		conferir(assentos.size() >= 70 and separados(assentos, 1.5) and assentos.all(func(uv): return p.dentro(p.mundo(uv), 1.099)) and assentos[0].length() > assentos[-1].length(), "%d assentos, os de fora primeiro" % assentos.size())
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
	conferir(r.celulas_praca.size() > 240 and r.celulas_praca.all(func(q): return r.conectados.has(q) and is_equal_approx(r.mapa.get_point_weight_scale(q), r.PESO_DO_PISO.praca)), "A praça inteira é caminho (%d células)" % r.celulas_praca.size())
	for i in 40:
		var q = r.ponto_de_passeio("praca", p.centro, 25.0)
		alcanca = alcanca and q != null and p.dentro(q, 0.999) and r.pisa_na_rede(q)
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
		for graus in [0, 15, 30, 45, 60, 70, 80, 82, 84]:
			var pior := 0.0
			var cantos := 0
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
				cantos += int(c.ultimas_pecas.size() == 1)
				# Daí pra cima a beira de fora nem encosta na praça: vale só ter a peça dos dois lados.
				if graus <= 80:
					pior = maxf(pior, buraco(p, c.molde.get_child(0).mesh, cruza, u, c.MEIA_LARGURA, c.RAIO_CANTO))
				c.cancelar()
			conferir(boas == 12 and cantos == 12 and pior < 0.02, "Raio %.1f, a %d°: buraco de %.3f m, canto em %d de 12, saindo e chegando (%d boas)" % [raio, graus, pior, cantos, boas])
	# De novo dele: quase de raspão, a mesma estrada tinha canto saindo da praça e não tinha chegando.
	var iguais := 0
	var com_canto := 0
	for graus in [78, 80, 81, 82, 83, 84]:
		for k in 12:
			var rumo := Vector2.from_angle(TAU * k / 12 + 0.11)
			var u := rumo.rotated(deg_to_rad(graus) * (1 if k % 2 else -1))
			var cruza: Vector2 = c.praca.centro + rumo * c.praca.raio
			var pecas := []
			for chegando in [false, true]:
				c.selecionar("Estrada")
				c.trilha = PackedVector2Array([cruza - u * 1.1, cruza + u * (9.0 + 0.37 * k)])
				if chegando:
					c.trilha.reverse()
				c.inicio = c.trilha[0]
				c.fim = c.trilha[1]
				c.desenhar_faixa()
				pecas.append(c.ultimas_pecas.size())
				c.cancelar()
			iguais += int(pecas[0] == pecas[1])
			com_canto += int(pecas == [1, 1])
	conferir(iguais == 72 and com_canto == 72, "De 78 a 84°, saindo e chegando dão o mesmo canto (%d iguais, %d com canto, de 72)" % [iguais, com_canto])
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

# --- Mapa 4 (a partida nova de 26 dez) ----------------------------------------------------------------------------

func partida_nova() -> void:
	var v = await ilha(4)
	var p = v.cidade.praca
	var c = v.construcao
	var r = v.rotinas
	conferir(v.montada and p.raio == 9.0 and is_same(c.praca, p) and c.vias.is_empty(), "Mapa 4: praça redonda de 18 m, nenhuma rua")
	conferir(not v.has_node("Templo") and not v.get_node("Vias/Mesh").visible and not v.has_node("Vias/Mesh8") and v.calcada.visible, "Sai o calçamento antigo e entra o novo")
	var no: Node3D = v.desejos.no
	conferir(v.desejos.colocada and Vector2(no.position.x, no.position.z).distance_to(p.centro) < 0.001 and not no.has_node("Base"), "A árvore no meio, sem a base de pedra")
	var chao_reto := true
	for i in 200:
		var q: Vector2 = p.centro + Vector2.from_angle(i * 2.4) * sqrt(i / 200.0) * 10.5
		chao_reto = chao_reto and absf(v.solo_em(Vector3(q.x, 0, q.y)).y - v.calcada.position.y) < 0.02
	conferir(chao_reto, "O chão embaixo dela é reto")
	# O que nasce pronto: fora da praça, a mais de 4 m dela, sem um em cima do outro nem árvore dentro.
	v.realocar_fontes()
	v.espalhar_pedras()
	var livre := true
	for i in v.fixos.size():
		var f: Rect2 = v.fixos[i]
		for j in i:
			livre = livre and (not f.intersects(v.fixos[j]) or v.indice_tutu in [i, j])
		if i == v.indice_tutu or f == v.desejos.lote() or f == v.oficios.lote_do_marco(v.oficios.marco.position):
			continue
		var perto := Vector2(clampf(p.centro.x, f.position.x, f.end.x), clampf(p.centro.y, f.position.y, f.end.y))
		livre = livre and p.margem(perto) > 4.0
		for n: Node3D in r.reservas:
			livre = livre and not f.grow(1.0).has_point(Vector2(n.position.x, n.position.z))
	conferir(livre, "Construções do começo longe da beira, cada uma no seu lugar")
	conferir(c.casas_em_ordem().size() == 7 and c.casas_em_ordem().all(func(casa):
		var porta: Vector3 = c.ponto_de_uso(casa, "entrada").global_position
		return p.margem(Vector2(porta.x, porta.z)) < p.margem(Vector2(casa.position.x, casa.position.z)) - 1.0), "As sete portas olham pra praça")
	# Estrada curta em 36 rumos com tudo no lugar (menos o Tutu, que anda).
	var do_tutu: Rect2 = v.fixos[v.indice_tutu]
	v.fixos[v.indice_tutu] = Rect2(-90, -90, 1, 1)
	var boas := 0
	for k in 36:
		var rumo := Vector2.from_angle(TAU * k / 36)
		c.selecionar("Estrada")
		c.inicio = p.centro + rumo * 8.4
		c.trilha = PackedVector2Array([c.inicio, p.centro + rumo * 12.6])
		c.fim = c.trilha[-1]
		boas += int(c.desenhar_faixa())
		c.cancelar()
	v.fixos[v.indice_tutu] = do_tutu
	conferir(boas == 36, "Dá pra puxar estrada nos 36 rumos com as casas em volta (%d)" % boas)
	# O pé da árvore fecha as raízes e os seis braseiros, e só eles.
	var lote: Rect2 = v.desejos.lote()
	var fechadas := 0
	var certo := true
	for q in r.celulas_praca:
		var longe := Vector2(q).distance_to(p.centro)
		var fecha: bool = r.mapa.is_point_solid(q)
		if longe < 3.8:
			certo = certo and fecha
			fechadas += 1
		elif longe > 5.4 and not v.fixos.any(func(f: Rect2): return f != lote and f.grow(1.5).has_point(Vector2(q))):
			certo = certo and not fecha
	conferir(certo and fechadas > 40 and not v.tampa(lote, 0.0, p.centro + Vector2(4.8, 4.8)) and v.tampa(lote, 0.0, p.centro), "O lote da árvore é redondo")
	for k in 6:
		var b: Vector3 = no.to_global(v.desejos.Modelo.PONTOS["chama_%d" % (k + 1)])
		certo = certo and v.tampa(lote, 0.0, Vector2(b.x, b.z)) and absf(b.y - 0.34 - v.calcada.position.y) < 0.05
	conferir(certo, "Os seis braseiros ficam no chão, e ninguém passa por dentro deles")
	# Solto no canto do lote ou derrubado ali, ninguém pula; em cima da raiz ou do braseiro, sim.
	var corpo := func(q: Vector2, gente: bool) -> bool: return v.bate_no_lote(lote, Rect2(q - Vector2.ONE * 0.15, Vector2.ONE * 0.3), gente)
	var chama: Vector3 = no.to_global(v.desejos.Modelo.PONTOS["chama_3"])
	certo = corpo.call(Vector2(chama.x, chama.z), true) and corpo.call(p.centro + Vector2(0, 3.7), true)
	for q: Vector2 in [Vector2(4.4, 4.4), Vector2(-4.4, 4.4), Vector2(4.4, -4.4), Vector2(-4.4, -4.4)]:
		certo = certo and not corpo.call(p.centro + q, true) and corpo.call(p.centro + q, false)
	conferir(certo, "Nos cantos do lote da árvore cabe gente, mas não pedra nem pilha")
	# Sem rua nenhuma, o passeio não junta a vila num ponto só.
	r.atualizar_rede()
	var paradas := {}
	var achou := 0
	for i in 200:
		for lugar in ["arvore", "praca"]:
			var q = r.ponto_de_passeio(lugar, p.centro, 90.0)
			if q != null:
				achou += 1
				paradas[Vector2i(q.round())] = paradas.get(Vector2i(q.round()), 0) + 1
	conferir(achou > 240 and paradas.size() > 50 and paradas.values().max() < 20, "Passeio espalhado pela praça: %d de 400, em %d lugares, no máximo %d no mesmo" % [achou, paradas.size(), paradas.values().max()])
	# Tela inicial: a roda dos figurantes não atravessa nada.
	var solta := true
	for fileira in 2:
		for k in 180:
			var q: Vector2 = p.meio() + Vector2.from_angle(TAU * k / 180) * p.roda(fileira)
			solta = solta and not v.fixos.any(func(f: Rect2): return f.grow(0.5).has_point(q))
	conferir(solta, "Tela inicial: a roda dos figurantes passa longe do Tutu, do mural e das casas")
	conferir(c.demolicao.alvo_em(v.solo_em(no.position)).get("recusa", "") == "NAO_DEMOLIVEL", "O martelo recusa a árvore")
	v.vista(4)
	conferir(Vector2(v.alvo.x, v.alvo.z).distance_to(p.centro) < 0.1 and v.desejos.apontado(v.solo_em(no.position + Vector3(0, 0, 3).rotated(Vector3.UP, p.giro))) != null \
		and v.desejos.apontado(v.solo_em(Vector3(p.centro.x + 40, 0, p.centro.y))) == null, "A tecla 4 mostra a árvore, e a dica sai ao apontar pra ela")
	var praca: Vector2i = r.perto(p.centro)
	conferir(c.casas_em_ordem().all(func(casa):
		var porta: Vector3 = c.ponto_de_uso(casa, "entrada").global_position
		return r.mapa.get_id_path(r.perto(Vector2(porta.x, porta.z)), praca).size() > 3), "De toda casa dá pra chegar na praça")
	# Dá pra dar a volta: de um lado ao outro sem sair da praça.
	var volta := true
	for k in 8:
		var de: Vector2i = r.perto(p.lugar(TAU * k / 8, 7.0))
		var ate: Vector2i = r.perto(p.lugar(TAU * (k + 4) / 8, 7.0))
		var rota: PackedVector2Array = PackedVector2Array(Array(r.rede.get_id_path(de, ate)).map(func(q): return Vector2(q)))
		volta = volta and rota.size() > 10 and Array(rota).all(func(q): return p.dentro(q))
	conferir(volta, "Dá pra atravessar a praça em volta da árvore")
	var falsos := []
	for i in 50:
		var falso = Rotinas.Morador.new()
		falso.corpo = r.moradores[0].corpo
		r.moradores.append(falso)
		var q: Vector3 = r.lugar_na_praca(falso)
		falsos.append(Vector2(q.x, q.z))
	conferir(separados(falsos, 1.49) and falsos.all(func(q): return p.dentro(q) and not v.tampa(lote, 0.7, q)), "50 sem casa sentam na praça, fora das raízes e dos braseiros")
	v.free()

# As pedras fecham a praça inteira, viradas pra cima, sem invadir a vizinha.
func calcamento_novo() -> void:
	var no: Node3D = preload("res://praca_modelo.gd").criar(9.0)
	var piso: Mesh = no.get_node("Piso").mesh
	conferir(piso.get_surface_count() == 2 and no.get_child_count() == 2, "Um piso de duas superfícies e as pedras soltas")
	var total := 0
	var de_pe := true
	for malha: Mesh in [piso, no.get_node("Soltas").mesh]:
		for s in malha.get_surface_count():
			var dados := malha.surface_get_arrays(s)
			var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
			var normais: PackedVector3Array = dados[Mesh.ARRAY_NORMAL]
			var idx = dados[Mesh.ARRAY_INDEX]
			var ordem: Array = Array(idx) if idx != null and not idx.is_empty() else range(pontos.size())
			total += ordem.size() / 3
			for i in range(0, ordem.size(), 3):
				# No Godot a frente é a do sentido horário.
				var n := (pontos[ordem[i + 2]] - pontos[ordem[i]]).cross(pontos[ordem[i + 1]] - pontos[ordem[i]])
				de_pe = de_pe and n.y > -0.0001 and normais[ordem[i]].y > 0.0
	conferir(de_pe, "Tudo virado pra cima")
	conferir(total < 16000, "%d triângulos (a base da árvore e a praça antiga somavam 13 mil)" % total)
	# De cima: a argamassa cobre o círculo e as pedras cobrem a emenda das estradas.
	var tris := []
	for s in 2:
		tris.append(triangulos_da(piso, s))
	var coberto := true
	var beira := 0
	for k in 180:
		var rumo := Vector2.from_angle(TAU * k / 180 + 0.004)
		coberto = coberto and dentro_de(tris[0], rumo * 8.98) and dentro_de(tris[0], rumo * 5.0)
		beira += int(dentro_de(tris[1], rumo * 9.01))
	conferir(coberto and beira > 160, "Sem buraco até a beira, e a beira é de pedra (%d de 180)" % beira)
	no.free()

func triangulos_da(malha: Mesh, s: int) -> Array:
	var dados := malha.surface_get_arrays(s)
	var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var idx = dados[Mesh.ARRAY_INDEX]
	var ordem: Array = Array(idx) if idx != null and not idx.is_empty() else range(pontos.size())
	var lista := []
	for i in range(0, ordem.size(), 3):
		lista.append([0, 1, 2].map(func(k): return Vector2(pontos[ordem[i + k]].x, pontos[ordem[i + k]].z)))
	return lista

func dentro_de(tris: Array, q: Vector2) -> bool:
	return tris.any(func(t): return Geometry2D.point_is_inside_triangle(q, t[0], t[1], t[2]))

func save_novo() -> void:
	const Arquivo = preload("res://arquivo.gd")
	const Avora = preload("res://avora.gd")
	var caminho := "user://praca.save"
	var v = await ilha(4)
	v.realocar_fontes()
	while v.rotinas.moradores.size() < 12:
		v.rotinas.nascer(v.construcao.casas_em_ordem()[v.rotinas.moradores.size() % 7])
	var d := Arquivo.capturar(v)
	conferir(d.mapa == 4 and d.cidades[0].praca == {centro = Vector2(6, 24), giro = 0.55, raio = 9.0} and Praca.valida(d.cidades[0].praca), "O save leva centro, giro e raio")
	conferir(Arquivo.gravar(caminho, d) and not Arquivo.ler(caminho).is_empty(), "Grava e lê")
	v.free()
	# A praça do jogo aberto é a do save, não a do número do mapa.
	d.cidades[0].praca = {centro = Vector2(6, 24), giro = 0.9, raio = 8.5}
	Arquivo.gravar(caminho, d)
	var jogo = load("res://partida.tscn").instantiate()
	jogo.caminho = caminho
	root.add_child(jogo)
	for i in 300:
		await physics_frame
		if jogo.carregado:
			break
	var p = jogo.vila.cidade.praca
	conferir(jogo.carregado and jogo.vila.mapa == 4 and p.raio == 8.5 and is_equal_approx(p.giro, 0.9) and p.centro == Vector2(6, 24) and jogo.vila.rotinas.moradores.size() == 12, "Abre com a praça do save")
	conferir(Arquivo.capturar(jogo.vila).cidades[0].praca == d.cidades[0].praca, "E grava a mesma de novo")
	jogo.free()
	# Praça torta ou faltando num mapa 4 não abre. Nos mapas de antes, o campo não existe.
	var ruins := 0
	for ruim in [null, {}, {centro = Vector2(6, 24), giro = 0.5}, {centro = Vector2(INF, 0), giro = 0.5, raio = 9.0}, {centro = Vector2(6, 24), giro = 0.5, raio = 2.0}, {centro = Vector2(6, 24), giro = NAN, raio = 9.0}, {centro = Vector2(900, 24), giro = 0.5, raio = 9.0}, {centro = Vector2(149, 0), giro = 0.5, raio = 9.0}]:
		var errado: Dictionary = d.duplicate(true)
		if ruim == null:
			errado.cidades[0].erase("praca")
		else:
			errado.cidades[0].praca = ruim
		Arquivo.gravar(caminho, errado)
		ruins += int(Arquivo.ler(caminho).is_empty())
	conferir(ruins == 8, "Praça torta ou faltando: o save não abre (%d de 8)" % ruins)
	var antigo: Dictionary = d.duplicate(true)
	antigo.mapa = 3
	antigo.cidades[0].erase("praca")
	Arquivo.gravar(caminho, antigo)
	conferir(not Arquivo.ler(caminho).is_empty() and Arquivo.praca_de(Arquivo.ler(caminho)).is_empty() and Arquivo.mapa_de({}) == Avora.mapa_de_partida, "Save de antes abre sem o campo, no mapa dele")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))

# Vila de 160, a maior parte sem casa: um dia inteiro sem ninguém parado no meio do caminho nem dentro das raízes.
func dia() -> void:
	const Avora = preload("res://avora.gd")
	Avora.agrupar_passos = false
	var v = await ilha(4)
	v.realocar_fontes()
	var r = v.rotinas
	var casas: Array = v.construcao.casas_em_ordem()
	for i in range(r.moradores.size(), 160):
		var m = r.nascer(casas[i % casas.size()])
		var q: Vector2i = r.perto(v.cidade.praca.centro + Vector2.from_angle(i * 2.4) * (5.5 + sqrt(i) * 1.6))
		m.corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
	v.oficios.repartir()
	r.realojar()
	var lote: Rect2 = v.desejos.lote()
	var onde := {}
	var parado := {}
	var pior := 0.0
	var presos := {}
	var na_arvore := 0
	var pico := 0
	var tempo := 0
	# Um dia do jogo tem 20 min. Comida sempre à mão: aqui se mede a praça, não a lavoura.
	for passo in 72000:
		if passo % 120 == 0:
			await physics_frame
		if passo % 600 == 0:
			for s in v.celeiros.locais.values():
				s.quantidade = maxi(s.quantidade, 200)
		var t := Time.get_ticks_usec()
		v._physics_process(1 / 60.0)
		tempo += Time.get_ticks_usec() - t
		if passo % 60:
			continue
		var na_praca := 0
		for m in r.moradores:
			var q := Vector2(m.corpo.position.x, m.corpo.position.z)
			na_praca += int(v.cidade.praca.dentro(q))
			if m.corpo.visible and m.corpo not in v.voos and v.tampa(lote, -0.35, q):
				na_arvore += 1
			# Tem caminho pela frente e não sai do lugar.
			if m.caminho.is_empty() or q.distance_to(onde.get(m, Vector2.INF)) > 0.3:
				onde[m] = q
				parado[m] = 0
			else:
				parado[m] += 1
				pior = maxf(pior, parado[m])
				if parado[m] >= 20:
					presos[m] = [m.estado, q]
		pico = maxi(pico, na_praca)
	conferir(r.moradores.size() >= 150, "Um dia com %d moradores, pico de %d na praça, %.2f ms por passo" % [r.moradores.size(), pico, tempo / 72000.0 / 1000.0])
	conferir(presos.is_empty(), "Ninguém preso (a parada mais longa no meio do caminho: %d s) %s" % [pior, presos.values()])
	conferir(na_arvore == 0, "Ninguém dentro das raízes nem dos braseiros (%d)" % na_arvore)
	v.free()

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
