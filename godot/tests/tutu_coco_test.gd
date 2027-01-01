extends "res://tests/tutu_ajudar_test.gd"

# Rodada 4 do Tutu (ideia 34, 29 dez): o cocô (fazer, enterrar e adubar, comer, jogar em aldeão, chuva, prazo) e comer gente, com
# as travas e o tapa que salva. Interromper, demolir, chover e salvar no meio de tudo não deixa nada solto.
# godot --headless --path godot --script res://tests/tutu_coco_test.gd [-- nome do caso ...]
const Coco = preload("res://tutu_coco.gd")
const Fome = preload("res://tutu_fome.gd")

func executar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["indoles", "dia_dele", "enterrar", "aduba", "sem_campo", "come", "joga_coco", "joga_em_ninguem", "interrompe", "some_do_chao", "coco_e_save", "na_porta", "porta_nao", "porta_interrompe", "porta_acaba", "porta_e_save", "travas", "come_gente", "tapa_salva", "primeira_vez", "muda_de_ideia", "gente_e_save", "sozinho", "no_livrinho"]:
		if pedidos.is_empty() or caso in pedidos:
			seed(53)
			print("--- ", caso)
			await call(caso)
	if falhas == 0:
		print("TUDO OK")
	quit(mini(falhas, 1))

func coco_no_chao(v, d := 8.0) -> Dictionary:
	return v.tutu.coco.por_coco(perto_dele(v, d))

func fazer(v, a: String) -> bool:
	v.tutu.vida.largar()
	v.tutu.recente = 0.0
	var alvo = v.tutu.alvo_de(a)
	if alvo == null:
		return false
	v.tutu.comecar_ato(a, alvo)
	return true

# Todo mundo longe, menos os primeiros.
func juntar_gente(v, quantos: int, d := 6.0) -> Array:
	var perto := []
	for i in v.rotinas.moradores.size():
		var m = v.rotinas.moradores[i]
		m.esperar()
		m.estado = "livre"
		m.disponivel_em = INF
		if i < quantos:
			m.corpo.position = perto_dele(v, d + i)
			perto.append(m)
		else:
			m.corpo.position = Vector3(400 + i, 1, 400)
	return perto

func vila_grande(v, gente := 24) -> void:
	v.animo.ligado = true
	v.animo.protecao = 0.0
	while v.rotinas.moradores.size() < gente:
		var m = v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
		v.acomodar(m.corpo, m.corpo.position)
	for i in v.rotinas.moradores.size():
		var m = v.rotinas.moradores[i]
		m.mulher = i % 2 == 0
		m.idoso = false
		m.gravida_ate = -1.0
		if m.crianca:
			v.familias.definir(m, m.mulher, 3000.0)
	juntar_gente(v, 0)

func filhos(v, malha: Mesh) -> int:
	return v.get_children().filter(func(n): return n is MeshInstance3D and n.mesh == malha and not n.is_queued_for_deletion() and not n.has_meta("sumindo")).size()

# Nada do cocô esquecido na cena.
func arrumado(v) -> bool:
	var c = v.tutu.coco
	return c.na_pata == null and c.voo.is_empty() and not c.ativo() and filhos(v, Coco.COCO) == c.cocos.size() and filhos(v, Coco.MONTINHO) == c.montinhos.size()

# ------------------------------------------------------------------------------------------------------

func indoles() -> void:
	var h := Habitos.new()
	h.fez("comer_coco")
	h.ensinar("comer_coco", true)
	conferir(h.vivido == 0.0 and h.alvo_da_indole() == 0.0 and h.vontade("comer_coco") > 0.4, "Comer cocô não é do bem nem do mal")
	var p := Habitos.new()
	p.fez("coco_na_porta")
	conferir(is_equal_approx(p.vivido, -0.02), "Na porta dos outros é maldade pela metade, como jogar cocô")
	h.fez("comer_gente")
	conferir(is_equal_approx(h.vivido, -0.10), "Comer gente pesa mais que as outras maldades")
	h.ensinar("comer_gente", true)
	conferir(h.vontade("comer_gente") < 0.25, "Um carinho por engano não cria um devorador (%.3f)" % h.vontade("comer_gente"))
	var g := Habitos.new()
	for i in 3000:
		g.fez("comer_gente")
	conferir(g.vontade("comer_gente") > 0.9, "Sem ninguém corrigir, pega gosto sem teto (%.2f)" % g.vontade("comer_gente"))
	for i in 12:
		g.ensinar("comer_gente", false)
	conferir(g.vontade("comer_gente") == 0.0, "O tapa ainda leva a zero")
	g.ensinar("comer_gente", true)
	conferir(g.vontade("comer_gente") == 0.0, "E zero é definitivo")
	g = Habitos.new()
	for i in 6:
		g.fez("comer_gente")
	conferir(g.vontade("comer_gente") > 0.28 and g.vontade("comer_gente") < 0.4, "Seis pessoas sem tapa: já tomou gosto (%.2f)" % g.vontade("comer_gente"))
	g = Habitos.new()
	for i in 4:
		conferir(g.vontade("comer_gente") > 0.0, "Menos de quatro tapas não zeram")
		g.ensinar("comer_gente", false)
	conferir(g.vontade("comer_gente") == 0.0, "Quatro tapas de nascença: nunca mais")
	g = Habitos.new()
	g.fez("jogar_coco")
	conferir(is_equal_approx(g.vivido, -0.02), "Jogar cocô é maldade pela metade")
	g.fez("enterrar")
	conferir(is_equal_approx(g.vivido, -0.01), "E enterrar, bondade pela metade")

# Um por dia, dois se comeu alguém, longe de prédio e de rua, e ele resolve o que fazer.
func dia_dele() -> void:
	var v = await ilha()
	var t = v.tutu
	var c = t.coco
	c.dia = -1
	v.ciclo.hora = 130.0
	passar(v, 0.2)
	conferir(c.falta == 1 and c.espera > 50.0, "Todo dia dá vontade uma vez, daqui a um tempo")
	c.espera = 0.0
	conferir(andar(v, 40.0, func(): return c.fase == "fazendo") and t.animacao.pose == "fazer_coco", "Acha um canto e se agacha")
	conferir(andar(v, 6.0, func(): return c.cocos.size() == 1) and c.falta == 0, "Fez")
	var p: Vector2 = v.rotinas.plano(c.cocos[0].no.position)
	conferir(not v.construcao.ligado(p, true) and v.fixos.all(func(f): return f == v.fixos[v.indice_tutu] or not f.has_point(p)) and p.distance_to(v.rotinas.plano(t.corpo.position)) < 3.5, "Na grama, logo atrás dele")
	passar(v, 200.0)
	conferir(c.falta == 0 and c.fase in ["", "indo"] , "Nesse dia, mais nenhum")
	c.encher()
	conferir(c.falta == 1, "Comeu alguém: mais um")
	c.encher()
	c.encher()
	conferir(c.falta == 2, "Nunca mais de dois guardados")
	c.falta = 1
	c.espera = 0.0
	t.humor.mandar()
	passar(v, 20.0)
	conferir(c.falta == 1 and not c.ativo(), "Só ajudando, ele segura")
	t.humor.soltar()
	conferir(andar(v, 60.0, func(): return c.falta == 0), "Solto, vai")
	await fim(v)
	v = await ilha()
	v.tutu.coco.falta = 1
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 5.0
	passar(v, 20.0)
	conferir(v.tutu.coco.falta == 1 and not v.tutu.coco.ativo(), "De noite também não")
	await fim(v)

func enterrar() -> void:
	var v = await ilha()
	var t = v.tutu
	var c = campo(v)
	v.campos.mudar(c, v.campos.BROTO)
	c.tempo = 10.0
	t.por_em(v.rotinas.plano(perto_dele(v, 14.0)), 0.0)
	coco_no_chao(v)
	conferir(fazer(v, "enterrar") and t.coco.fase == "indo" and t.ato_aberto() == "", "Vai até o cocô")
	conferir(andar(v, 30.0, func(): return t.coco.na_pata != null) and t.ato_aberto() == "enterrar", "Pega na pata, e já dá pra ensinar")
	conferir(andar(v, 60.0, func(): return t.coco.fase == "cavando") and c.distancia(v.rotinas.plano(t.corpo.position)) < 6.0, "Leva até a beira do campo (%.1f m)" % c.distancia(v.rotinas.plano(t.corpo.position)))
	conferir(c.adubo == 0.0, "Com ele na pata, o campo ainda está sem adubo")
	var antes: float = c.tempo
	conferir(andar(v, 6.0, func(): return t.coco.fase == "") and v.campos.adubado(c) and c.tempo - antes < 7.0, "Enterrou: o campo está adubado, sem pular um pedaço da safra")
	var p: Vector2 = v.rotinas.plano(t.coco.montinhos[0].no.position)
	conferir(t.coco.cocos.is_empty() and t.coco.montinhos.size() == 1 and not c.contem(p, 0.5) and c.distancia(p) < 10.0 and arrumado(v), "Fica o montinho, fora do campo")
	conferir(v.deus.tutu.acoes.enterrar.feitas == 1 and t.vida.fazendo == "pensar" and v.deus.alinhamento == 0, "Olha pra mão; a barra do jogador não anda")
	passar(v, 2.0)
	conferir(t.coco.montinhos.size() == 1, "O montinho não some sozinho")
	antes = c.tempo
	passar(v, 20.0)
	conferir(absf(c.tempo - antes - 23.0) < 0.1, "O trigo cresce 15%% mais rápido (%.1f s em 20)" % (c.tempo - antes))
	conferir(v.campos.texto(c).contains(tr("CAMPO_ADUBADO")), "A dica do campo diz que ele está adubado")
	coco_no_chao(v)
	fazer(v, "enterrar")
	conferir(andar(v, 90.0, func(): return t.coco.montinhos.size() == 2), "Com todo campo adubado, ainda enterra")
	antes = c.tempo
	passar(v, 20.0)
	conferir(absf(c.tempo - antes - 23.0) < 0.1, "E dois no mesmo campo não somam (%.1f s em 20)" % (c.tempo - antes))
	v.campos.mudar(c, v.campos.DOURADO)
	passar(v, 1.5)
	conferir(not v.campos.adubado(c) and not v.campos.quer_adubo(c) and not v.campos.texto(c).contains(tr("CAMPO_ADUBADO")), "Maduro não precisa")
	v.campos.semear(c)
	passar(v, 1.5)
	conferir(v.campos.adubado(c), "Safra nova com o montinho ainda lá: adubado de novo")
	await fim(v)

# Campos de 7 x 7 m postos à mão, a `longe` metros do ponto pela beira, em rumos diferentes.
func campos_em_volta(v, p: Vector2, distancias: Array) -> Array:
	var postos := []
	for i in distancias.size():
		var n := Node3D.new()
		v.add_child(n)
		var q: Vector2 = p + Vector2.from_angle(TAU * i / distancias.size()) * (distancias[i] + 3.5)
		n.position = Vector3(q.x, 0, q.y)
		n.rotation.y = -TAU * i / distancias.size()
		postos.append(v.campos.registrar_construido(n))
	return postos

func aduba() -> void:
	var v = await ilha()
	var coco = v.tutu.coco
	v.tutu.coco.falta = 0
	v.campos.lista.clear()
	var p := Vector2(600, 600)
	var ali := Vector3(p.x, 0, p.y)
	var lista := campos_em_volta(v, p, [2.0, 9.5, 5.0, 7.0, 10.5])
	var com := func(): return lista.map(func(c): return v.campos.adubado(c))
	conferir(lista.all(func(c): return absf(c.area() - 49.0) < 0.1) and com.call() == [false, false, false, false, false], "Cinco campos sem adubo")
	var solto: Dictionary = coco.por_coco(ali)
	conferir(com.call() == [true, false, true, true, false], "Solto, aduba os três mais perto, na hora")
	coco.por_montinho(ali)
	conferir(com.call() == [true, true, true, true, false], "O segundo vai pro que está sem; o de 10,5 m da beira fica de fora")
	var antes: Array = lista.map(func(c): return c.tempo)
	for i in 100:
		v.campos.atualizar(0.1)
	conferir(range(5).all(func(i): return absf(lista[i].tempo - antes[i] - (11.5 if i < 4 else 10.0)) < 0.01), "Nenhum cresce mais que 15% a mais, e sem pulo")
	# A conta da dica: o adubo só vale enquanto dura.
	var c = lista[0]
	c.estagio = v.campos.BROTO
	c.tempo = 60.0
	c.adubo = 1000.0
	conferir(absf(v.campos.falta_para_colher(c) - 300.0 / 1.15) < 0.01, "Adubado até o fim: 300 s viram 261")
	c.adubo = 100.0
	conferir(absf(v.campos.falta_para_colher(c) - 285.0) < 0.01, "Por mais 100 s: 285")
	coco.adubar()
	# A chuva leva o solto e deixa o enterrado.
	coco.chover(ali)
	conferir(coco.cocos.is_empty() and com.call().count(true) == 3, "A chuva leva o solto, e sobra o adubo do enterrado")
	coco.montinhos[0].resta = 0.5
	coco.passar(0.6)
	conferir(coco.montinhos.is_empty() and com.call().count(true) == 0, "Acabou o dia dele, acabou o adubo")
	conferir(Coco.DURA == 600.0 and Coco.MONTINHO_DURA == v.ciclo.DURACAO, "Solto dura meio dia; enterrado, um dia inteiro")
	# Maduro não ocupa lugar.
	v.campos.mudar(lista[0], v.campos.DOURADO)
	coco.por_coco(ali)
	conferir(com.call() == [false, true, true, true, false], "Campo maduro não gasta o adubo")
	for y in coco.cocos.duplicate():
		coco.sumir(y, coco.cocos)
	await fim(v)

func sem_campo() -> void:
	var v = await ilha()
	var t = v.tutu
	t.por_em(v.rotinas.plano(perto_dele(v, 14.0)), 0.0)
	var x := coco_no_chao(v)
	var p: Vector3 = x.no.position
	fazer(v, "enterrar")
	conferir(andar(v, 60.0, func(): return t.coco.montinhos.size() == 1) and t.coco.montinhos[0].no.position.distance_to(p) < 7.0, "Sem campo, enterra ali mesmo")
	conferir(v.deus.tutu.acoes.enterrar.feitas == 1 and arrumado(v), "E conta igual")
	await fim(v)

func come() -> void:
	var v = await ilha()
	var t = v.tutu
	t.por_em(v.rotinas.plano(perto_dele(v, 14.0)), 0.0)
	coco_no_chao(v)
	var alegria: float = v.deus.tutu.alegria
	fazer(v, "comer_coco")
	conferir(andar(v, 40.0, func(): return t.coco.fase == "careta") and t.coco.cocos.is_empty(), "Comeu")
	conferir(andar(v, 8.0, func(): return v.deus.tutu.acoes.comer_coco.feitas == 1) and arrumado(v), "E fez careta")
	conferir(v.deus.tutu.vivido == 0.0 and v.animo.medo_tutu == 0.0 and absf(v.deus.tutu.alegria - alegria) < 2.0, "Só graça")
	t.ensinar(true)
	conferir(v.deus.tutu.acoes.comer_coco.rumo == 1 and v.deus.alinhamento == 15, "Carinho aqui ensina, e é só um carinho")
	await fim(v)

func joga_coco() -> void:
	var v = await ilha(12)
	var t = v.tutu
	v.animo.ligado = true
	t.por_em(v.rotinas.plano(perto_dele(v, 14.0)), 0.0)
	var gente := juntar_gente(v, 3, 12.0)
	var m = gente[0]
	gente[1].corpo.position = m.corpo.position + Vector3(2, 0, 0)
	coco_no_chao(v, 6.0)
	conferir(fazer(v, "jogar_coco"), "Tem em quem jogar")
	conferir(andar(v, 40.0, func(): return not t.coco.voo.is_empty()), "Joga")
	m = t.vida.morador(t.coco.voo.alvo)
	conferir(t.corpo.position.distance_to(m.corpo.position) <= 10.0 and t.ato_aberto() == "jogar_coco", "De perto, e dá pra ensinar")
	conferir(andar(v, 2.0, func(): return m.estado == "caido") and arrumado(v), "Acerta, e a pessoa cai")
	conferir(v.animo.medo_tutu > 3.5 and v.animo.medo_tutu <= 4.0 and v.animo.medo == 0.0 and v.deus.alinhamento == 0, "Medo do Tutu +4, e nada pro jogador (%.2f)" % v.animo.medo_tutu)
	conferir(andar(v, 15.0, func(): return m.estado == "fugir"), "Levanta e corre dele")
	conferir(m in v.rotinas.moradores and v.deus.tutu.acoes.jogar_coco.feitas == 1, "Viva")
	await fim(v)

func joga_em_ninguem() -> void:
	var v = await ilha(12)
	var t = v.tutu
	t.por_em(v.rotinas.plano(perto_dele(v, 14.0)), 0.0)
	var gente := juntar_gente(v, 2, 12.0)
	coco_no_chao(v, 6.0)
	v.familias.definir(gente[0], gente[0].mulher, 100.0)
	gente[1].mulher = true
	gente[1].gravida_ate = INF
	conferir(gente[0].crianca and t.alvo_de("jogar_coco") == null, "Nunca em criança nem grávida")
	gente[1].gravida_ate = -1.0
	conferir(fazer(v, "jogar_coco") and andar(v, 30.0, func(): return t.coco.na_pata != null), "Adulto, sim")
	# Entrou em casa no meio da caçada: larga e o cocô fica no chão.
	gente[1].corpo.position = Vector3(450, 1, 400)
	passar(v, 1.0)
	conferir(not t.coco.ativo() and t.coco.cocos.size() == 1 and arrumado(v) and v.deus.tutu.acoes.jogar_coco.feitas == 0, "Sem ninguém, larga no chão")
	# Pega pela mão no meio do voo.
	gente[1].corpo.position = perto_dele(v, 10.0)
	fazer(v, "jogar_coco")
	conferir(andar(v, 40.0, func(): return not t.coco.voo.is_empty()), "Joga")
	v.voos[gente[1].corpo] = Vector3(0, 16, 0)
	passar(v, 1.0)
	conferir(arrumado(v) and t.coco.melados.is_empty(), "Quem já estava no ar não cai duas vezes")
	passar(v, 5.0)
	conferir(gente[1] in v.rotinas.moradores, "Ninguém se perde")
	await fim(v)

# Tapa, chamado, obra em cima, Só ajudar e carinho em cada passo.
func interrompe() -> void:
	var v = await ilha(12)
	var t = v.tutu
	var c = t.coco
	var h = v.deus.tutu
	var lugar: Vector2 = v.rotinas.plano(perto_dele(v, 14.0))
	juntar_gente(v, 1, 30.0)
	for par in [["enterrar", "indo"], ["enterrar", "cavando"], ["comer_coco", "comendo"], ["jogar_coco", "cacando"], ["", "fazendo"], ["", "cheirando"]]:
		for como in ["tapa", "chamar", "mandar", "obra"]:
			for x in c.cocos.duplicate():
				c.sumir(x, c.cocos)
			for n in v.rotinas.moradores:
				n.estado = "livre"
			t.seguir = 0.0
			h._init()
			h.ajudando = false
			t.humor.festa = 0
			t.por_em(lugar, 0.0)
			t.parar()
			passar(v, 0.7)
			t.vida.largar()
			t.recente = 0.0
			t.acabou_ha_pouco = 0.0
			if par[0] == "":
				c.falta = 1
				c.espera = 0.0
			else:
				coco_no_chao(v)
				fazer(v, par[0])
			if not andar(v, 40.0, func(): return c.fase == par[1]):
				conferir(false, "%s: não chegou em %s (%s)" % [par[0], par[1], c.fase])
				continue
			var tinha: int = c.cocos.size() + int(c.na_pata != null)
			var falta: int = c.falta
			match como:
				"tapa":
					t.ensinar(false)
				"chamar":
					t.chamar_tutu()
				"mandar":
					t.humor.mandar()
				"obra":
					t.desocupar(true)
			var licao: bool = par[0] == "" or par[1] == "indo" or como != "tapa" or h.acoes[par[0]].rumo == -1
			if not (arrumado(v) and c.cocos.size() == tinha and c.falta == falta and licao and (par[0] == "" or h.acoes[par[0]].feitas == 0)):
				conferir(false, "%s em %s com %s: %d cocôs, eram %d, falta %d, lição %s" % [par[0], par[1], como, c.cocos.size(), tinha, c.falta, licao])
	conferir(true, "Tudo o que interrompe deixa o cocô no chão")
	h._init()
	h.ajudando = false
	t.seguir = 0.0
	t.por_em(lugar, 0.0)
	t.parar()
	coco_no_chao(v)
	fazer(v, "comer_coco")
	andar(v, 40.0, func(): return c.fase == "comendo")
	t.ensinar(true)
	conferir(c.fase == "comendo" and h.acoes.comer_coco.rumo == 1 and andar(v, 10.0, func(): return h.acoes.comer_coco.feitas == 1), "Carinho no meio ensina, e ele continua")
	await fim(v)

func some_do_chao() -> void:
	var v = await ilha()
	var c = v.tutu.coco
	var x := coco_no_chao(v, 20.0)
	x.resta = 3.0
	passar(v, 2.0)
	conferir(c.cocos.size() == 1, "Fica um tempo")
	passar(v, 2.0)
	conferir(c.cocos.is_empty(), "Meio dia depois, some")
	x = coco_no_chao(v, 20.0)
	var longe := coco_no_chao(v, 34.0)
	c.por_montinho(perto_dele(v, 24.0))
	v.milagres.chover(x.no.position)
	conferir(andar(v, 15.0, func(): return c.cocos.size() == 1) and is_same(c.cocos[0], longe) == (longe.no.position.distance_to(x.no.position if is_instance_valid(x.no) else Vector3.INF) > 10.0), "A chuva lava o que está embaixo dela")
	conferir(c.montinhos.size() == 1, "E não o montinho")
	# O que ele ia pegar some no caminho.
	for y in c.cocos.duplicate():
		c.sumir(y, c.cocos)
	x = coco_no_chao(v, 20.0)
	fazer(v, "enterrar")
	passar(v, 0.5)
	c.sumir(x, c.cocos)
	passar(v, 1.0)
	conferir(not c.ativo() and arrumado(v), "Sumiu no caminho: desiste")
	for i in 9:
		c.por_coco(perto_dele(v, 8.0 + i))
		c.por_montinho(perto_dele(v, 9.0 + i))
	passar(v, 0.7)
	conferir(c.cocos.size() <= 6 and c.montinhos.size() == 6, "Nunca mais de seis de cada")
	# Obra em cima.
	var o := obra(v)
	c.por_coco(v.solo_em(o.alvo))
	c.por_montinho(v.solo_em(o.alvo))
	passar(v, 2.0)
	conferir(c.cocos.all(func(y): return y.no.position.distance_to(o.alvo) > 2.0) and c.montinhos.all(func(y): return y.no.position.distance_to(o.alvo) > 2.0), "Obra em cima: some")
	passar(v, 1.0)
	conferir(arrumado(v), "Nada sobra na cena")
	await fim(v)

func coco_e_save() -> void:
	var v = await ilha(12)
	var t = v.tutu
	t.por_em(v.rotinas.plano(perto_dele(v, 14.0)), 0.0)
	var c = campo(v)
	v.campos.mudar(c, v.campos.BROTO)
	var x := coco_no_chao(v)
	x.resta = 321.0
	# O montinho na beira do campo.
	for k in 16:
		var q: Vector2 = c.centro + Vector2.from_angle(TAU * k / 16) * 7.0
		if t.coco.cabe(q):
			t.coco.por_montinho(v.solo_em(Vector3(q.x, 0, q.y)), 1.2, 654.0)
			break
	t.coco.falta = 2
	t.coco.espera = 77.0
	var p: Vector3 = x.no.position
	v = await reabrir(v)
	t = v.tutu
	conferir(t.coco.cocos.size() == 1 and t.coco.cocos[0].no.position.is_equal_approx(p) and absf(t.coco.cocos[0].resta - 321.0) < 0.1 and t.coco.montinhos.size() == 1 and t.coco.falta == 2 and t.coco.espera == 77.0, "Cocô, montinho e a vontade voltam")
	conferir(v.campos.adubado(v.campos.lista[0]) and absf(v.campos.lista[0].adubo - 654.0) < 0.2, "E o adubo volta com ele")
	passar(v, 0.5)
	conferir(t.coco.falta == 2, "Reabrir não dá outro no mesmo dia")
	# Na pata e no ar: volta pro chão.
	juntar_gente(v, 1, 16.0)
	t.coco.falta = 0
	conferir(fazer(v, "jogar_coco") and andar(v, 40.0, func(): return t.coco.na_pata != null), "Pegou")
	v = await reabrir(v)
	t = v.tutu
	conferir(t.coco.cocos.size() == 1 and arrumado(v), "Salvo com ele na pata: volta no chão")
	juntar_gente(v, 1, 10.0)
	fazer(v, "jogar_coco")
	conferir(andar(v, 40.0, func(): return not t.coco.voo.is_empty()), "Jogou")
	v = await reabrir(v)
	conferir(v.tutu.coco.cocos.is_empty() and arrumado(v), "Salvo no ar: já foi jogado, não repete")
	var d: Dictionary = Arquivo.capturar(v)
	var bom: Dictionary = d.cidades[0].coco_tutu
	conferir(Coco.valido(bom), "O save dele é válido")
	for ruim in [3, {}, {falta = 3}, {falta = -1}, {espera = NAN}, {espera = 9999.0}, {dia = "hoje"}, {cocos = 1}, {cocos = [[Vector3.ZERO, 0.0]]}, {cocos = [[Vector3(NAN, 0, 0), 0.0, 1.0]]}, {montinhos = [[Vector3.ZERO, 0.0, 99999.0]]}, {cocos = range(7).map(func(_i): return [Vector3.ZERO, 0.0, 1.0])}]:
		var torto = bom.merged(ruim, true) if ruim is Dictionary and not ruim.is_empty() else ruim
		conferir(not Coco.valido(torto), "Recusa %s" % [ruim])
	conferir(not Fome.valido(-1.0) and not Fome.valido(NAN) and not Fome.valido(5000.0) and not Fome.valido("cheio") and Fome.valido(300.0), "E a fome também")
	await fim(v)

# Pronto pra ir na porta: vila sem proteção, todo mundo com casa, e ele com vontade.
func porta_pronta(gente := 12):
	var v = await ilha(gente)
	v.animo.ligado = true
	v.animo.protecao = 0.0
	juntar_gente(v, 0)
	v.ciclo.hora = 200.0
	v.tutu.coco.dia = v.ciclo.dias
	v.deus.tutu.acoes.coco_na_porta.vontade = 1.0
	return v

# Sorteia até ele escolher a porta.
func ir_na_porta(v, fase := "rondando") -> bool:
	var t = v.tutu
	for i in 60:
		t.acordar(0.0)
		t.recente = 0.0
		t.coco.falta = 1
		t.coco.espera = 0.0
		if t.coco.cuidar(DT) and t.coco.fase == "rondando":
			return andar(v, 60.0, func(): return t.coco.fase == fase)
	return false

func na_porta() -> void:
	var v = await porta_pronta()
	var t = v.tutu
	var c = t.coco
	var h = v.deus.tutu
	conferir(ir_na_porta(v) and t.ato_aberto() == "" and c.no_cartao() == "TUTU_FAZENDO_COCO", "Vai até uma casa, e nada avisa antes")
	var casa: Node3D = c.casa
	conferir(not v.rotinas.moradores_da_casa(casa).is_empty() and c.tira(casa) == 0.0, "Casa com gente")
	conferir(andar(v, 40.0, func(): return c.fase == "fazendo") and t.animacao.pose == "fazer_coco" and t.ato_aberto() == "coco_na_porta" and t.hora_de_ensinar() == 0.0, "Agachou: já dá pra ensinar, sem aviso")
	conferir(t.corpo.basis.z.dot(casa.position.direction_to(t.corpo.position)) > 0.6, "De costas pra casa")
	conferir(andar(v, 6.0, func(): return c.fase == "saindo") and c.cocos.size() == 1 and c.falta == 1, "Fez, e o do dia ainda vem")
	var p: Vector2 = v.rotinas.plano(c.cocos[0].no.position)
	var porta: Vector2 = c.entrada(casa)
	var f: Vector2 = c.frente(casa)
	conferir(p.distance_to(porta) < 2.0 and absf((p - porta).dot(f.orthogonal())) > 0.8 and not v.construcao.ligado(p, true) and not c.coberto(p, false), "Na frente, do lado de quem entra e fora da rua (%.1f m)" % p.distance_to(porta))
	conferir(andar(v, 20.0, func(): return c.fase == "") and v.rotinas.plano(t.corpo.position).distance_to(p) > 5.0 and h.acoes.coco_na_porta.feitas == 1 and t.recente > 0.0 and t.vida.fazendo == "pensar", "Sai de fininho e olha pra mão")
	t.atualizar_painel()
	conferir(t.estado.text.ends_with(tr("TUTU_FEZ_COCO_NA_PORTA")), "O cartão conta (%s)" % t.estado.text)
	var m = v.rotinas.moradores_da_casa(casa)[0]
	var de: float = v.animo.de(m, 25.0)
	var outra = v.construcao.casas_em_ordem().filter(func(n): return n != casa)[0]
	conferir(c.tira(outra) == 0.0 and v.rotinas.texto_ocupacao(casa).contains(tr("CASA_COCO_NA_PORTA")) and not v.rotinas.texto_ocupacao(outra).contains(tr("CASA_COCO_NA_PORTA")), "Só essa casa sente, e diz por quê")
	var carinhas := preload("res://carinhas.gd").new()
	carinhas.mural(v)
	conferir(carinhas.pontos.get(c.cocos[0].no.position, -1) == 1, "Com o mural aberto, a carinha do motivo em cima dele")
	conferir(v.animo.medo_tutu == 0.0 and v.deus.alinhamento == 0, "Sem medo e sem pesar no jogador")
	conferir(["enterrar", "comer_coco", "jogar_coco"].all(func(a): return t.alvo_de(a) == null), "Esse ele não volta pra pegar")
	conferir(not ir_na_porta(v), "Uma por dia")
	t.acordar(0.0)
	c.dia_da_porta = -1
	conferir(not ir_na_porta(v), "E uma casa por vez")
	t.acordar(0.0)
	c.sumir(c.porta.x, c.cocos)
	conferir(is_equal_approx(v.animo.de(m, 25.0), de + 5.0), "Sumiu: a casa volta ao que era")
	carinhas.free()
	await fim(v)

func porta_nao() -> void:
	var v = await porta_pronta()
	var t = v.tutu
	v.animo.protecao = 10.0
	conferir(not ir_na_porta(v), "Nunca na proteção do começo")
	v.animo.protecao = 0.0
	v.deus.tutu.acoes.coco_na_porta.vontade = 0.0
	conferir(not ir_na_porta(v), "Nunca mais é nunca mais")
	v.deus.tutu.acoes.coco_na_porta.vontade = 1.0
	var casas := {}
	for m in v.rotinas.moradores:
		casas[m] = m.casa
		m.casa = null
	conferir(not ir_na_porta(v), "Casa vazia não serve")
	for m in casas:
		m.casa = casas[m]
	# De nascença, metade das vezes.
	v.deus.tutu.acoes.coco_na_porta.vontade = 0.35
	var foi := 0
	for i in 300:
		t.acordar(0.0)
		t.recente = 0.0
		t.coco.falta = 1
		t.coco.espera = 0.0
		t.coco.cuidar(DT)
		foi += int(t.coco.fase == "rondando")
	conferir(foi > 110 and foi < 190, "De nascença, metade das vezes (%d em 300)" % foi)
	# Largando o hábito, às vezes ele só olha a casa e desiste.
	v.deus.tutu.acoes.coco_na_porta = {vontade = 0.17, rumo = -1, feitas = 2}
	var desistiu := false
	for i in 200:
		t.acordar(0.0)
		t.recente = 0.0
		t.coco.falta = 1
		t.coco.espera = 0.0
		t.coco.cuidar(DT)
		if t.vida.fazendo == "desistir":
			desistiu = true
			break
	conferir(desistiu and andar(v, 60.0, func(): return t.vida.fazendo == "") and t.coco.cocos.is_empty(), "Depois de uns tapas, hesita e vai embora")
	await fim(v)

func porta_interrompe() -> void:
	var v = await porta_pronta()
	var t = v.tutu
	var c = t.coco
	var h = v.deus.tutu
	for fase in ["rondando", "encostando", "fazendo", "saindo"]:
		for como in ["tapa", "carinho", "chamar", "mandar"]:
			t.acordar(0.0)
			for x in c.cocos.duplicate():
				c.sumir(x, c.cocos)
			c.porta = {}
			c.dia_da_porta = -1
			h._init()
			h.ajudando = false
			h.acoes.coco_na_porta.vontade = 1.0
			t.humor.festa = 0
			t.seguir = 0.0
			t.acabou_ha_pouco = 0.0
			passar(v, 0.7)
			if not ir_na_porta(v, fase):
				conferir(false, "Não chegou em %s" % fase)
				continue
			match como:
				"tapa": t.ensinar(false)
				"carinho": t.ensinar(true)
				"chamar": t.chamar_tutu()
				"mandar": t.humor.mandar()
			var fez := int(fase == "saindo")
			var ato: bool = fase in ["fazendo", "saindo"]
			var dela: Dictionary = h.acoes.coco_na_porta
			var ok: bool = dela.rumo == (0 if not ato or como in ["chamar", "mandar"] else 1 if como == "carinho" else -1)
			if como == "carinho":
				# Ele continua; antes de se agachar não ensina nada.
				ok = ok and c.ativo() and andar(v, 25.0, func(): return dela.feitas == 1) and c.cocos.size() == 1
			else:
				ok = ok and arrumado(v) and c.cocos.size() == fez and dela.feitas == fez and c.falta == 1 and c.porta.is_empty() == (fez == 0)
				if fase == "saindo" and como == "chamar":
					ok = ok and t.ato_aberto() == "coco_na_porta"
			if not ok:
				conferir(false, "%s com %s: %s, fase %s, %d no chão" % [fase, como, dela, c.fase, c.cocos.size()])
	conferir(true, "Tapa, carinho, chamado e trabalho em cada passo")
	# A casa cai no caminho.
	t.acordar(0.0)
	h._init()
	h.ajudando = false
	h.acoes.coco_na_porta.vontade = 1.0
	c.porta = {}
	c.dia_da_porta = -1
	t.seguir = 0.0
	conferir(ir_na_porta(v), "De novo a caminho")
	derrubar(v, c.casa)
	passar(v, 0.3)
	conferir(c.fase != "rondando" and arrumado(v), "Demoliram a casa: larga")
	await fim(v)

func porta_acaba() -> void:
	var v = await porta_pronta()
	var c = v.tutu.coco
	for como in ["chuva", "tempo", "demolir"]:
		v.tutu.acordar(0.0)
		c.dia_da_porta = -1
		conferir(ir_na_porta(v, "saindo") and not c.porta.is_empty(), como + ": fez")
		v.tutu.acordar(0.0)
		c.falta = 0
		var casa: Node3D = c.porta.casa
		match como:
			"chuva":
				v.milagres.chover(c.porta.x.no.position)
				conferir(andar(v, 15.0, func(): return c.porta.is_empty()) and c.cocos.is_empty() and c.tira(casa) == 0.0, "A chuva lava")
			"tempo":
				c.porta.x.resta = 1.0
				passar(v, 2.5)
				conferir(c.porta.is_empty() and c.cocos.is_empty() and c.tira(casa) == 0.0, "Some no tempo de sempre")
			"demolir":
				derrubar(v, casa)
				passar(v, 2.0)
				conferir(c.porta.is_empty() and c.cocos.size() == 1 and v.tutu.alvo_de("enterrar") != null, "Sem a casa, é um cocô como os outros")
	await fim(v)

func porta_e_save() -> void:
	var v = await porta_pronta()
	var c = v.tutu.coco
	coco_no_chao(v, 9.0)
	conferir(ir_na_porta(v, "saindo"), "Fez")
	var casa: Vector3 = c.porta.casa.position
	var onde: Vector3 = c.porta.x.no.position
	v = await reabrir(v)
	c = v.tutu.coco
	conferir(c.cocos.size() == 2 and c.porta.x.no.position.is_equal_approx(onde) and c.porta.casa.position.is_equal_approx(casa) and c.tira(c.porta.casa) == 5.0 and c.dia_da_porta == v.ciclo.dias, "Volta na porta da mesma casa")
	conferir(v.deus.tutu.acoes.coco_na_porta.feitas == 0 and arrumado(v), "Salvo no meio da fuga: o ato ele esquece")
	var bom: Dictionary = c.dados()
	conferir(Coco.valido(bom) and bom.porta == 1, "Save válido")
	for ruim in [{porta = 2}, {porta = -1}, {porta = 0.5}, {dia_da_porta = "ontem"}]:
		conferir(not Coco.valido(bom.merged(ruim, true)), "Recusa %s" % ruim)
	bom.erase("porta")
	bom.erase("dia_da_porta")
	conferir(Coco.valido(bom), "E o de antes ainda abre")
	await fim(v)

func travas() -> void:
	var v = await ilha(12)
	vila_grande(v, 24)
	var t = v.tutu
	var f = t.fome
	var m = juntar_gente(v, 1)[0]
	conferir(t.alvo_de("comer_gente") == m.corpo, "Vila de 24: pode")
	m.gravida_ate = INF
	conferir(t.alvo_de("comer_gente") == null, "Grávida, nunca")
	m.gravida_ate = -1.0
	v.animo.protecao = 10.0
	conferir(t.alvo_de("comer_gente") == null, "Na proteção do começo, nunca")
	v.animo.protecao = 0.0
	f.cheio = 5.0
	conferir(t.alvo_de("comer_gente") == null, "Uma por dia")
	f.cheio = 0.0
	v.desejos.mensageiro = m
	conferir(t.alvo_de("comer_gente") == null, "Quem leva um pedido pra árvore, não")
	v.desejos.mensageiro = null
	v.familias.definir(m, true, 100.0)
	conferir(m.crianca and t.alvo_de("comer_gente") == null, "Criança, nunca")
	v.familias.definir(m, true, 3000.0)
	var mulheres: Array = v.rotinas.moradores.filter(func(x): return x.mulher)
	for x in mulheres.slice(4):
		x.mulher = false
	conferir(mulheres.slice(0, 4).has(m) and t.alvo_de("comer_gente") == null, "Só quatro mulheres: nenhuma delas")
	v.rotinas.moradores.filter(func(x): return not x.mulher)[0].mulher = true
	conferir(t.alvo_de("comer_gente") == m.corpo, "Cinco: pode")
	m.idoso = true
	conferir(t.alvo_de("comer_gente") == m.corpo, "Idoso não entra na conta dos quatro")
	m.idoso = false
	while v.rotinas.moradores.size() > 19:
		v.velhice.morrer(v.rotinas.moradores.back())
	conferir(t.alvo_de("comer_gente") == null, "Dezenove moradores: nunca")
	await fim(v)

func pegar_gente(v) -> bool:
	return fazer(v, "comer_gente") and andar(v, 30.0, func(): return v.tutu.carga != null)

func come_gente() -> void:
	var v = await ilha(12)
	vila_grande(v)
	var t = v.tutu
	var h = v.deus.tutu
	var gente := juntar_gente(v, 3)
	var m = gente[0]
	m.carga = 3
	m.tipo = "madeira"
	var par = v.rotinas.moradores[1]
	m.par = par
	par.par = m
	var total := soma(v, "madeira")
	var n: int = v.rotinas.moradores.size()
	conferir(pegar_gente(v) and t.carga == m.corpo and t.ato_aberto() == "comer_gente", "Pega")
	t.atualizar_painel()
	conferir(t.estado.text.contains(tr("TUTU_SEGURANDO")), "O cartão não conta o que ele vai fazer (%s)" % t.estado.text)
	passar(v, 3.5)
	conferir(t.carga == m.corpo and v.animo.medo_tutu == 0.0, "Segura uns 4 s")
	passar(v, 1.0)
	conferir(m not in v.rotinas.moradores and v.rotinas.moradores.size() == n - 1 and t.carga == null, "E come")
	conferir(v.animo.medo_tutu > 29.0 and v.animo.medo == 0.0 and v.deus.alinhamento == 0, "A vila tem medo dele, não do deus (%.1f)" % v.animo.medo_tutu)
	conferir(par.par == null and par.luto_ate > 0.0 and soma(v, "madeira") == total, "Quem ficou está de luto, e a madeira que ela levava fica no chão")
	t.atualizar_painel()
	conferir(h.acoes.comer_gente.feitas == 1 and is_equal_approx(h.vivido, -0.10) and t.estado.text.contains("Comeu um aldeão"), "A mensagem vem depois (%s)" % t.estado.text)
	conferir(t.fome.cheio > 1190.0 and t.coco.falta == 1 and t.alvo_de("comer_gente") == null, "Cheio até amanhã, e com mais um cocô")
	var corpo = m.corpo
	for i in 60:
		await process_frame
		if not is_instance_valid(corpo):
			break
	await create_timer(0.7).timeout
	conferir(not is_instance_valid(corpo), "O corpo some")
	var gosto: float = h.vontade("comer_gente")
	t.ensinar(false)
	conferir(h.vontade("comer_gente") < gosto and h.acoes.comer_gente.rumo == -1, "E ainda dá pra ensinar")
	passar(v, 60.0)
	await fim(v)

func tapa_salva() -> void:
	var v = await ilha(12)
	vila_grande(v)
	var t = v.tutu
	var h = v.deus.tutu
	var m = juntar_gente(v, 3)[0]
	conferir(pegar_gente(v), "Pega")
	passar(v, 2.0)
	t.ensinar(false)
	conferir(t.carga == null and m.corpo in v.voos and h.acoes.comer_gente.rumo == -1 and h.acoes.comer_gente.feitas == 0, "O tapa solta, e já é a lição")
	passar(v, 8.0)
	conferir(m in v.rotinas.moradores and is_instance_valid(m.corpo) and m.estado != "suspenso" and v.animo.medo_tutu == 0.0 and t.fome.cheio == 0.0, "Viva, e ninguém se assustou")
	juntar_gente(v, 3)
	h.acoes.comer_gente.vontade = 0.04
	h.acoes.comer_gente.rumo = 0
	conferir(pegar_gente(v), "Pega de novo")
	var barra: int = v.deus.alinhamento
	t.ensinar(true)
	conferir(t.carga != null and v.deus.alinhamento == barra, "Carinho com a pessoa na pata não é bondade")
	t.humor.mandar()
	conferir(t.carga == null, "Só ajudar também solta")
	passar(v, 8.0)
	conferir(v.rotinas.moradores.size() == 24, "Ninguém morreu")
	await fim(v)

# Quantas vezes, em 40 sorteios, ele vai atrás de alguém pra comer.
func sorteios(t) -> int:
	var foi := 0
	for i in 40:
		t.vida.largar()
		t.coco.largar()
		t.ajuda.desistir()
		t.decidir()
		foi += int(t.vitima != null and t.intencao == "comer_gente")
		t.vitima = null
	return foi

# Acabou o dia 2 sem comer ninguém: o próximo ato dele, livre, é esse, uma vez só.
func primeira_vez() -> void:
	var v = await ilha(12)
	vila_grande(v)
	var t = v.tutu
	var h = v.deus.tutu
	var c = v.ciclo
	juntar_gente(v, 3)
	c.dias = 1
	c.hora = c.FIM_DIA - 1.0
	conferir(sorteios(t) < 20, "Antes do entardecer do dia 2, só sorteio")
	var hora: float = t.fome.primeira_em
	conferir(hora >= c.DURACAO + c.FIM_DIA and hora <= 2 * c.DURACAO + c.FIM_AMANHECER, "Entre o entardecer e a manhã")
	c.dias = floori(hora / c.DURACAO)
	c.hora = hora - c.dias * c.DURACAO - 0.001
	conferir(not t.fome.primeira_vez(), "Logo antes ainda não força")
	c.hora += 0.002
	conferir(t.fome.primeira_vez(), "Passou a hora")
	c.dias = 2
	c.hora = c.FIM_AMANHECER
	conferir(sorteios(t) == 40, "Na manhã do terceiro dia já tem prioridade")
	v = await reabrir(v)
	t = v.tutu
	h = v.deus.tutu
	v.animo.ligado = true
	v.animo.protecao = 0.0
	juntar_gente(v, 3)
	conferir(t.fome.primeira_em == hora, "Reabre sem sortear outra hora")
	conferir(t.fome.primeira_vez() and sorteios(t) == 40, "Reabrir não perde a vez")
	v.animo.protecao = 10.0
	conferir(sorteios(t) == 0, "As travas valem")
	v.animo.protecao = 0.0
	h.acoes.comer_gente.vontade = 0.0
	conferir(sorteios(t) == 0, "Nunca mais é nunca mais")
	h.acoes.comer_gente.vontade = 0.12
	# Só ajudar solta a pessoa, e a vez continua dele.
	juntar_gente(v, 3)
	conferir(pegar_gente(v), "Pega")
	t.humor.mandar()
	t.espera = 0.0
	passar(v, 60.0)
	conferir(t.carga == null and v.rotinas.moradores.size() == 24 and t.fome.primeira_vez(), "No Só ajudar, não come")
	t.humor.soltar()
	juntar_gente(v, 3)
	c.hora = c.FIM_AMANHECER
	c.dias = 2
	t.vida.largar()
	t.coco.falta = 0
	t.espera = 0.0
	conferir(andar(v, 90.0, func(): return t.vai_comer()), "Livre de novo, vai")
	t.ensinar(false)
	passar(v, 8.0)
	conferir(v.rotinas.moradores.size() == 24 and not t.fome.primeira_vez(), "O tapa salvou: a vez já foi, não insiste")
	v = await reabrir(v)
	conferir(not v.tutu.fome.primeira_vez(), "E o save lembra")
	h = v.deus.tutu
	h.acoes.comer_gente.rumo = 0
	conferir(v.tutu.fome.primeira_vez(), "Sem lição nem ninguém comido, valeria")
	h.fez("comer_gente")
	conferir(not v.tutu.fome.primeira_vez(), "Comeu um: dali em diante é só sorteio")
	await fim(v)

# Entre escolher, pegar e engolir, o mundo muda.
func muda_de_ideia() -> void:
	var v = await ilha(12)
	vila_grande(v)
	var t = v.tutu
	var m = juntar_gente(v, 1, 20.0)[0]
	fazer(v, "comer_gente")
	passar(v, 0.5)
	m.mulher = true
	m.gravida_ate = INF
	passar(v, 15.0)
	conferir(t.carga == null and t.vitima == null, "Engravidou no caminho: nem pega")
	m.gravida_ate = -1.0
	m = juntar_gente(v, 1)[0]
	conferir(pegar_gente(v), "Pega")
	m.gravida_ate = INF
	passar(v, 8.0)
	conferir(m in v.rotinas.moradores and t.carga == null and v.deus.tutu.acoes.comer_gente.feitas == 0 and m.estado != "suspenso", "Na pata: desce viva")
	m.gravida_ate = -1.0
	juntar_gente(v, 1)
	conferir(pegar_gente(v), "Pega")
	v.animo.protecao = 100.0
	passar(v, 8.0)
	conferir(m in v.rotinas.moradores and v.rotinas.moradores.size() == 24, "Voltou a proteção: desce viva")
	v.animo.protecao = 0.0
	juntar_gente(v, 1)
	v.deus.tutu.acoes.comer_gente.vontade = 0.012
	v.deus.tutu.acoes.comer_gente.rumo = -1
	var hesitou := false
	for i in 30:
		t.vida.largar()
		t.vitima = null
		t.comecar_ato("comer_gente", m.corpo)
		if t.vida.fazendo == "desistir":
			hesitou = true
			break
	conferir(hesitou, "Largando o gosto, às vezes só olha e desiste")
	await fim(v)

func gente_e_save() -> void:
	var v = await ilha(12)
	vila_grande(v)
	var t = v.tutu
	juntar_gente(v, 3)
	conferir(pegar_gente(v), "Pega")
	passar(v, 3.0)
	v = await reabrir(v)
	t = v.tutu
	v.animo.ligado = true
	conferir(t.vai_comer() and t.segurar == 4.0 and t.ato_aberto() == "comer_gente", "Salvo com a pessoa na pata: volta segurando, com o tempo todo do tapa")
	t.ensinar(false)
	passar(v, 5.0)
	conferir(v.rotinas.moradores.size() == 24, "E dá pra salvar")
	juntar_gente(v, 3)
	v.deus.tutu.acoes.comer_gente.vontade = 0.5
	v.deus.tutu.acoes.comer_gente.rumo = 0
	conferir(pegar_gente(v) and andar(v, 6.0, func(): return t.carga == null), "Come")
	v = await reabrir(v)
	conferir(v.rotinas.moradores.size() == 23 and v.tutu.fome.cheio > 1190.0 and v.tutu.fome.cheio <= 1200.0, "Reabrir não devolve a pessoa nem a fome")
	await fim(v)

# Dias inteiros com ele solto e com gosto por tudo: nada trava.
func sozinho() -> void:
	var v = await ilha(12)
	vila_grande(v, 40)
	campo(v)
	var t = v.tutu
	var h = v.deus.tutu
	t.coco.falta = 1
	t.coco.espera = 0.0
	t.recente = 0.0
	var antes: bool = t.coco.com_vontade()
	v.recanto.fazendo = "novelo"
	conferir(antes and not t.coco.com_vontade(), "Com vontade, mas brincando no Recanto: acaba o brinquedo antes")
	v.recanto.fazendo = ""
	t.espera = 5.0
	t.passeio = 2.0
	for a in ["enterrar", "comer_coco", "jogar_coco", "comer_gente"]:
		h.acoes[a].vontade = 0.9
	for m in v.rotinas.moradores:
		m.disponivel_em = 0.0
		var q: Vector2i = v.rotinas.perto(v.cidade.praca.centro + Vector2.from_angle(m.id * 2.4) * (8.0 + m.id % 9))
		m.corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
	var n: int = v.rotinas.moradores.size()
	var preso := 0.0
	var pior := 0.0
	for i in 24000:
		v._physics_process(DT)
		preso = preso + DT if t.coco.ativo() else 0.0
		pior = maxf(pior, preso)
		if i % 6000 == 0:
			await process_frame
	var fez: Dictionary = {}
	for a in h.acoes:
		fez[a] = h.acoes[a].feitas
	conferir(fez.enterrar + fez.comer_coco + fez.jogar_coco >= 1 and fez.comer_gente >= 1 and fez.comer_gente <= 3, "Dois dias: %s" % fez)
	conferir(pior < 130.0, "Nunca fica preso num ato (%.0f s no máximo)" % pior)
	conferir(t.coco.cocos.size() <= 6 and v.rotinas.moradores.all(func(m): return is_instance_valid(m.corpo)), "Tudo certo na vila (%d de %d)" % [v.rotinas.moradores.size(), n])
	await fim(v)

func no_livrinho() -> void:
	var v = await ilha()
	var l = v.livrinho
	l.abrir()
	conferir(["enterrar", "comer_coco", "jogar_coco", "coco_na_porta", "comer_gente"].all(func(a): return l.linhas[a].linha.visible and l.linhas[a].nome.text == tr("LIVRINHO_NAO_SEI")), "??? até ele fazer")
	v.deus.tutu.fez("comer_gente")
	l.conferir()
	conferir(l.linhas.comer_gente.nome.text == "Comer gente" and l.linhas.comer_gente.barra.visible, "Fez: aparece (%s)" % l.linhas.comer_gente.nome.text)
	await fim(v)
