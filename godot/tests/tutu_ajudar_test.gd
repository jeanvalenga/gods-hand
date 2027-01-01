extends "res://tests/ajuda_tutu_test.gd"

# Rodada 3 do Tutu (ideia 34, 29 dez): Só ajudar com alegria, cansaço e birra, brinquedos no Livro e o que ele faz com eles, e o
# Coletor avançado. Trocar de modo, demolir, encher, chamar e salvar no meio de tudo não perde nem cria nada.
# godot --headless --path godot --script res://tests/tutu_ajudar_test.gd [-- nome do caso ...]
const Coletor = preload("res://tutu_coletor.gd")
const Recanto = preload("res://recanto.gd")
const Brinquedo = preload("res://brinquedo.gd")

func executar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["numeros", "modo", "troca", "larga", "larga_arvore", "obra_pronta", "termina_a_viagem", "cansado_descansa", "solto_no_meio", "irritado_entrega", "birra", "birra_e_save", "festa", "cartao", "joga", "joga_madeira", "joga_e_some", "joga_e_save", "brinquedos_no_livro", "jeitos", "ensina_brinquedo", "brinquedo_fechado", "soneca", "sonecas_do_dia", "longe", "partida"]:
		if pedidos.is_empty() or caso in pedidos:
			seed(47)
			print("--- ", caso)
			await call(caso)
	if falhas == 0:
		print("TUDO OK")
	quit(mini(falhas, 1))

# As fontes voltam do save como estavam, e a mata não cresce sozinha: a conta fica exata.
func sem_fontes(v) -> void:
	if reabrindo:
		# Muda plantada pelo lenhador não entrava na conta.
		for n in v.mata.mudas:
			v.rotinas.reservas[n] = 0
	v.mata.mudas.clear()
	v.mata.espera = INF
	if v.tutu.coletor.no_ar.is_empty() and not reabrindo:
		super(v)

var reabrindo := false
func reabrir(v):
	reabrindo = true
	v = await super(v)
	reabrindo = false
	return v

func arvore(v, qtd := 8, d := 14.0) -> Node3D:
	var n: Node3D = v.rotinas.reservas.keys().filter(func(x): return v.arvores.usa_corpo(x) and not x.scene_file_path.ends_with("/pedra.glb") and x not in v.mata.mudas)[0]
	n.position = perto_dele(v, d)
	n.rotation = Vector3.ZERO
	v.rotinas.reservas[n] = qtd
	return n

# Tudo: o que está nas árvores e nas pedras também, porque ele leva a árvore inteira.
func tudo(v) -> Array:
	var no_mato := [0, 0]
	for n in v.rotinas.reservas:
		# Muda nova, plantada pelo lenhador, nasce com madeira do nada.
		if n in v.mata.mudas:
			continue
		no_mato[int(n.scene_file_path.ends_with("/pedra.glb"))] += v.rotinas.reservas[n]
	return [soma(v, "madeira") + no_mato[0], soma(v, "pedra") + no_mato[1], trigo(v)]

func esquecer(v) -> void:
	v.tutu.recente = 0.0
	v.tutu.sem_buscar = 0.0
	v.tutu.humor.pausa = 0.0
	for k in v.tutu.ajuda.desde:
		v.tutu.ajuda.desde[k] = -INF

func leva(v) -> bool:
	return v.tutu.carga != null and (v.tutu.ajuda.levando() or v.tutu.carga in v.rotinas.reservas)

func recanto(v) -> Dictionary:
	var o := obra(v, Recanto.TIPO, 20)
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	return o

func derrubar(v, n: Node3D) -> void:
	v.construcao.demolicao.demolir({predio = n, obra = v.construcao.demolicao.obra_de(n)})

# ------------------------------------------------------------------------------------------------------

func numeros() -> void:
	var ajuda := Ajuda.new(Node3D.new())
	ajuda.tarefa = {acao = "construir"}
	conferir(ajuda.velocidade() == 5.5, "Ida para erguer")
	ajuda.tarefa = {acao = "obra"}
	conferir(ajuda.velocidade() == 4.0, "Transporte")
	ajuda.vila.free()
	var h := Habitos.new()
	conferir(h.alegria == 70.0 and h.fase() == 0, "Nasce alegre")
	h.alegria = 59.9
	conferir(h.fase() == 1, "Abaixo de 60, cansado")
	h.alegria = 29.9
	conferir(h.fase() == 2, "Abaixo de 30, irritado")
	for i in 30:
		h.afagado()
	conferir(h.alegria < 29.9 + 13.4, "Trinta carinhos seguidos não seguram a alegria (%.1f)" % h.alegria)
	h.atualizar(Habitos.AFAGO_VOLTA)
	var de := h.alegria
	h.afagado()
	conferir(is_equal_approx(h.alegria - de, 4.0), "Passado um tempo, o carinho volta a valer")
	h.alegrar(500.0)
	conferir(h.alegria == 100.0, "Nunca passa de cem")
	h.ajudando = true
	var antes := h.vontade("madeira")
	h.fez("madeira")
	conferir(h.vontade("madeira") == antes and h.vivido == 0.0 and h.acoes.madeira.feitas == 1, "Mandado: conta no livrinho, mas ele não toma gosto nem muda de lado")
	h.acoes.comida.vontade = 0.0
	h.acoes.obra.vontade = 0.02
	h.birrou()
	conferir(not h.ajudando and h.birra and h.emburrado and is_equal_approx(h.vontade("madeira"), antes * 0.95) and h.vontade("comida") == 0.0 and h.vontade("obra") == 0.02 and h.vontade("brincar") == 0.5, "A birra tira 5% das ajudas, e só delas; não zera nem ressuscita")
	for i in 200:
		h.birrou()
	conferir(is_equal_approx(h.vontade("madeira"), Habitos.FAMILIA_ATE), "Duzentas birras: ainda não chega a zero")
	var g := Habitos.new()
	g.carregar(h.dados())
	conferir(Habitos.valido(h.dados()) and g.dados() == h.dados(), "Vai e volta do save")
	var velho := h.dados()
	for c in ["alegria", "ajudando", "birra", "emburrado", "afagos", "afagos_resta"]:
		velho.erase(c)
	g.carregar(velho)
	conferir(Habitos.valido(velho) and g.alegria == 70.0 and not g.birra, "Save sem isso abre com ele alegre e livre")
	for ruim in [{alegria = 101.0}, {alegria = NAN}, {alegria = "muita"}, {ajudando = 1}, {birra = "sim"}, {afagos = -1}, {afagos_resta = 9999.0}]:
		var d := h.dados()
		d.merge(ruim, true)
		conferir(not Habitos.valido(d), "Recusa %s" % ruim)

func modo() -> void:
	var v = await ilha()
	var t = v.tutu
	var h = v.deus.tutu
	Pronta.guardar(v, 30, 10)
	var o := obra(v)
	for i in 3:
		pilha(v, "pedra", 6, 12.0 + 4 * i)
	pilha(v, "trigo", 20)
	arvore(v)
	var total := tudo(v)
	passar(v, 23.0)
	h.passado = ""
	t.espera = 0.0
	t.humor.mandar()
	var vontades := {}
	for a in h.acoes:
		vontades[a] = h.vontade(a)
	conferir(h.ajudando and t.modo != null, "Mandado")
	var fez := {}
	var certo := true
	for i in 3000:
		v._physics_process(DT)
		certo = certo and tudo(v) == total
		if t.vida.fazendo in ["brincar", "desistir", "pensar"] or v.recanto.fazendo != "":
			certo = false
	for a in h.acoes:
		if h.acoes[a].feitas > 0:
			fez[a] = h.acoes[a].feitas
	conferir(certo, "Cinco minutos: nada some, e ele não brinca, não apronta nem espera lição")
	conferir(fez.keys().all(func(a): return Habitos.ajuda(a)) and fez.size() >= 3 and fez.values().reduce(func(a, b): return a + b, 0) >= 5, "Emenda um serviço no outro, de vários tipos %s" % fez)
	conferir(o.entregue.madeira > 0, "A obra vem primeiro")
	conferir(h.acoes.keys().all(func(a): return h.vontade(a) == vontades[a]) and h.vivido == 0.0, "E não aprendeu nada")
	conferir(h.alegria < 70.0 and h.alegria > 40.0, "A alegria caiu (%.1f)" % h.alegria)
	# Carinho e tapa não ensinam; o tapa larga o que ele leva.
	esquecer(v)
	pilha(v, "pedra", 6, 12.0)
	passar(v, 23.0)
	conferir(andar(v, 120.0, func(): return leva(v)), "Leva outra coisa")
	var de: float = h.alegria
	t.ensinar(true)
	conferir(leva(v) and h.alegria > de and h.acoes.keys().all(func(a): return h.acoes[a].rumo == 0), "Carinho alegra, sem lição")
	t.ensinar(false)
	conferir(t.carga == null and h.acoes.keys().all(func(a): return h.acoes[a].rumo == 0) and h.ajudando, "Tapa larga a carga, sem lição, e ele continua mandado")
	# Sem serviço nenhum cai devagar.
	for m in v.lenha.pilhas.keys():
		v.lenha.pilhas[m].quantidade = 0
		v.lenha.atualizar(m)
	sem_fontes(v)
	derrubar(v, o.modelo) if o.modelo in v.construcao.prontos else v.construcao.demolicao.demolir({obra = o})
	for m in v.lenha.pilhas.keys():
		v.lenha.pilhas[m].quantidade = 0
		v.lenha.atualizar(m)
	andar(v, 60.0, func(): return not t.humor.em_servico())
	h.alegria = 50.0
	passar(v, 60.0)
	conferir(is_equal_approx(snappedf(h.alegria, 0.1), 48.0), "Sem serviço, cai dois por minuto (%.2f)" % h.alegria)
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 10.0
	passar(v, 1.0)
	h.alegria = 50.0
	passar(v, 30.0)
	conferir(h.alegria == 50.0, "De noite não cai")
	await fim(v)

# Ligar e desligar no meio de cada serviço.
func troca() -> void:
	for qual in ["pedra", "madeira", "obra", "comida", "ceifa", "construir", "gente", "brincar"]:
		var v = await ilha()
		aprender(v)
		var t = v.tutu
		var h = v.deus.tutu
		Pronta.guardar(v, 30, 20)
		match qual:
			"pedra": pilha(v, "pedra", 6)
			"comida": pilha(v, "trigo", 12)
			"madeira": arvore(v)
			"ceifa": campo(v)
			"obra", "construir":
				var o := obra(v)
				if qual == "construir":
					o.entregue = o.custo.duplicate()
		t.ajuda.olhada = 0.0
		h.passado = "madeira"
		passar(v, 23.0)
		var total := tudo(v)
		if qual == "gente":
			var m = v.rotinas.moradores[0]
			t.carga = m.corpo
			t.segurar = 99.0
			h.comecou("jogar_gente")
			t.humor.mandar()
			passar(v, 4.0)
			conferir(t.carga == null and m in v.rotinas.moradores and is_instance_valid(m.corpo) and h.acoes.jogar_gente.feitas == 0, "Com gente nas patas: põe no chão, viva, e não conta como arremesso")
			await fim(v)
			continue
		if qual == "brincar":
			var m = v.rotinas.moradores[0]
			m.estado = "passeio_pausa"
			m.tempo = 99.0
			m.disponivel_em = 0.0
			m.corpo.position = t.corpo.position + Vector3(3, 0, 0)
			t.vida.alvo = m.corpo
			t.vida.fazendo = "brincar"
			t.vida.chamar_pra_roda()
			conferir(t.vida.brincando(), "Brincando")
			t.humor.mandar()
			conferir(not t.vida.brincando() and t.animacao.pose == "", "Mandado no meio da brincadeira: para")
			await fim(v)
			continue
		var acao: String = "comida" if qual == "ceifa" else qual
		conferir(mandar(v, acao) or is_instance_valid(t.arvore), qual + ": saiu")
		conferir(andar(v, 90.0, func(): return t.ajuda.ceifando() if qual == "ceifa" else t.ajuda.erguendo() if qual == "construir" else leva(v)), "No meio")
		if qual == "ceifa":
			passar(v, 3.0)
		t.humor.mandar()
		passar(v, 0.3)
		conferir(h.ajudando and (t.ajuda.ocupado() or leva(v)), "Mandado no meio: continua o que fazia")
		t.humor.soltar()
		passar(v, 0.3)
		conferir(not h.ajudando and (t.ajuda.ocupado() or leva(v)), "Solto no meio: termina antes de comemorar")
		conferir(andar(v, 120.0, func(): return t.vida.fazendo == "espreguicar"), "Terminou e se espreguiçou")
		passar(v, 3.0)
		conferir(h.acoes[Ajuda.habito(acao)].feitas == 1 and limpo(v) and (qual == "construir" or tudo(v) == total), "O serviço valeu, nada sumiu")
		await fim(v)

# Irritado, conclui a viagem; cansado, para e respira.
func larga() -> void:
	var v = await ilha()
	var t = v.tutu
	var h = v.deus.tutu
	Pronta.guardar(v, 0, 0)
	h.alegria = 45.0
	var n := pilha(v, "pedra", 6, 18.0)
	var total := tudo(v)
	passar(v, 23.0)
	t.humor.mandar()
	esquecer(v)
	conferir(andar(v, 60.0, func(): return leva(v)), "Cansado, leva")
	passar(v, 0.1)
	t.humor.folego_em = 1.0 # Senão a viagem curta pode acabar antes da primeira parada.
	conferir(andar(v, 30.0, func(): return t.humor.folego > 0.0), "E para pra respirar")
	var aqui: Vector3 = t.corpo.position
	passar(v, 1.0)
	conferir(t.corpo.position.is_equal_approx(aqui) and leva(v), "Parado, com a carga")
	conferir(andar(v, 120.0, func(): return not leva(v)) and v.armazens.total("pedra") == 6 and t.vida.fazendo == "bocejar", "Entrega e boceja")
	h.alegria = 29.0
	var largou := 0
	var vezes := 0
	# Viagem longa do outro lado da praça.
	var c: Vector2 = v.cidade.praca.centro
	var longe: Vector2 = c + (c - v.rotinas.plano(Pronta.armazem(v).position)).normalized() * 25.0
	for i in 30:
		h.alegria = 29.0
		Pronta.guardar(v, 0, 0)
		for p in v.lenha.pilhas.keys():
			v.lenha.pilhas[p].quantidade = 0
			v.lenha.atualizar(p)
		t.por_em(longe, 0.0)
		n = pilha(v, "pedra", 6, 18.0)
		var todas := tudo(v)
		passar(v, 2.5)
		esquecer(v)
		t.vida.largar()
		if not mandar(v, "pedra") or not andar(v, 60.0, func(): return leva(v)):
			continue
		vezes += 1
		andar(v, 60.0, func(): return not leva(v))
		if v.armazens.saldo(Pronta.armazem(v), "pedra").quantidade == 0:
			largou += 1
		passar(v, 2.0)
		if tudo(v) != todas or not limpo(v):
			conferir(false, "Vez %d: sumiu pedra ou ficou reserva %s %s" % [i, tudo(v), limpo(v)])
	conferir(vezes > 20 and largou == 0, "Irritado, termina a viagem (%d de %d), e nada some" % [largou, vezes])
	await fim(v)

# Com a física de verdade: a árvore cai ao lado dele, e ele não come a madeira da vila.
func larga_arvore() -> void:
	for coletor in [false, true]:
		var v = await ilha()
		var t = v.tutu
		if coletor:
			v.deus.conhecimentos.append(Coletor.SABER)
		Pronta.guardar(v, 0, 0)
		v.deus.tutu.alegria = 29.0
		v.deus.tutu.ajudando = true
		arvore(v, 9, 20.0)
		var total := tudo(v)
		conferir(mandar(v, "madeira") or is_instance_valid(t.arvore), "Vai atrás da árvore")
		conferir(andar(v, 60.0, func(): return leva(v)), "Leva")
		var n: Node3D = t.carga
		t.ensinar(false)
		for i in 600:
			await physics_frame
			v._physics_process(1.0 / 60)
			if n not in v.voos:
				break
		conferir(is_instance_valid(n) and n not in v.voos and tudo(v) == total and v.rotinas.plano(n.position).distance_to(v.rotinas.plano(t.corpo.position)) < 8.0, "Largou do lado dele, e a madeira continua lá %s, era %s" % [tudo(v), total])
		await fim(v)

# A cena do Jean (29 dez): um armazém, várias casas e uma pedreira em obra. Entregou a última pedra do armazém, ergue o armazém,
# e não vai buscar madeira pras casas.
func obra_pronta() -> void:
	var v = await ilha()
	aprender(v)
	v.deus.conhecimentos.append("pedreira")
	var t = v.tutu
	Pronta.guardar(v, 90, 20)
	var o := obra(v, "Armazém")
	var outras := [obra(v), obra(v), obra(v), obra(v, "Pedreira", 24)]
	conferir(not o.is_empty() and outras.all(func(x): return not x.is_empty()), "Armazém, três casas e a pedreira em obra")
	o.entregue.madeira = o.custo.madeira
	passar(v, 23.0)
	t.humor.mandar()
	var entregou := func() -> bool: return o.entregue == o.custo
	conferir(andar(v, 120.0, entregou) and o in v.construcao.obras, "Leva a última pedra do armazém")
	conferir(outras.all(func(x): return x.entregue.madeira == 0), "As outras ainda sem nada")
	var foi_buscar := [false]
	var comecou := func() -> bool:
		foi_buscar[0] = foi_buscar[0] or t.ajuda.tarefa.get("acao", "construir") != "construir" or is_instance_valid(t.arvore)
		return t.ajuda.erguendo()
	var de: float = v.rotinas.relogio
	conferir(andar(v, 20.0, comecou) and not foi_buscar[0] and is_same(t.ajuda.tarefa.obra, o), "E já ergue ele, sem ir buscar madeira (%.1f s)" % (v.rotinas.relogio - de))
	conferir(v.rotinas.relogio - de >= 3.0, "Descansou até com obra pronta")
	conferir(andar(v, 60.0, func(): return o.modelo in v.construcao.prontos), "Armazém de pé")
	conferir(andar(v, 60.0, func(): return t.ajuda.tarefa.get("acao", "") == "obra"), "Aí volta a buscar material pras outras")
	await fim(v)

# Uma obra pronta espera o fim da viagem, mesmo antes de pegar a carga.
func termina_a_viagem() -> void:
	for quando in ["indo", "levando", "arvore", "pausa"]:
		var v = await ilha()
		aprender(v)
		var t = v.tutu
		Pronta.guardar(v, 0, 0)
		var o := obra(v, "Celeiro")
		if quando == "arvore":
			arvore(v, 8, 24.0)
		else:
			pilha(v, "trigo", 12, 24.0)
		passar(v, 23.0)
		t.humor.mandar()
		esquecer(v)
		var no_ponto := func(): return is_instance_valid(t.arvore) if quando == "arvore" else leva(v) if quando == "levando" else t.humor.pausa > 0.0 if quando == "pausa" else t.ajuda.tarefa.get("fase", "") == "indo"
		conferir(andar(v, 90.0, no_ponto), quando)
		var total := tudo(v)
		o.entregue = o.custo.duplicate()
		if quando != "pausa":
			var h = v.deus.tutu.acoes["madeira" if quando == "arvore" else "comida"]
			var antes: int = h.feitas
			conferir(andar(v, 90.0, func(): return h.feitas == antes + 1), "Termina a viagem antes da obra")
			conferir(t.humor.pausa >= 3.0 and t.humor.pausa <= 5.0 and t.vida.fazendo != "", "Respiro com gesto")
		conferir(andar(v, 5.2, func(): return t.ajuda.tarefa.get("acao", "") == "construir"), "A próxima é a obra")
		var certo: Array = [total[0] + o.custo.madeira, total[1] + o.custo.pedra, total[2]]
		conferir(tudo(v) == certo and not is_instance_valid(t.arvore) and v.lenha.pilhas.values().all(func(s): return not s.reservas.has(t.get_instance_id())), "Sem reserva esquecida, e a conta fecha %s %s" % [tudo(v), certo])
		conferir(andar(v, 60.0, func(): return o.modelo in v.construcao.prontos) and limpo(v), "De pé")
		await fim(v)

# Cansado ou irritado, a pausa entre dois serviços continua.
func cansado_descansa() -> void:
	for alegria in [45.0, 20.0]:
		var v = await ilha()
		aprender(v)
		var t = v.tutu
		Pronta.guardar(v, 0, 0)
		var o := obra(v, "Celeiro")
		passar(v, 6.0)
		t.humor.mandar()
		v.deus.tutu.alegria = alegria
		t.humor.acabou_servico()
		o.entregue = o.custo.duplicate()
		var pausa: float = t.humor.pausa
		conferir(pausa >= 3.0 and pausa <= 5.0 and not andar(v, pausa - 0.5, func(): return t.ajuda.ocupado()), "Descansa os %.1f s inteiros" % pausa)
		conferir(andar(v, 3.0, func(): return t.ajuda.tarefa.get("acao", "") == "construir"), "E só então vai")
		await fim(v)

# GPTÉCO, 29 dez: soltar no meio de um serviço por ordem não faz dele um gosto.
func solto_no_meio() -> void:
	for quando in ["indo", "levando", "erguendo"]:
		var v = await ilha()
		var t = v.tutu
		var h = v.deus.tutu
		Pronta.guardar(v, 40, 0)
		if quando == "erguendo":
			v.deus.conhecimentos.append(SABER)
			var o := obra(v)
			o.entregue = o.custo.duplicate()
		else:
			pilha(v, "pedra", 6, 18.0)
		passar(v, 23.0)
		t.humor.mandar()
		esquecer(v)
		var no_ponto := func(): return t.ajuda.erguendo() if quando == "erguendo" else leva(v) if quando == "levando" else t.ajuda.ocupado()
		conferir(andar(v, 90.0, no_ponto), "%s: por ordem" % quando)
		var qual: String = Ajuda.habito(t.ajuda.tarefa.acao)
		var antes: Dictionary = h.dados()
		t.humor.soltar()
		if quando == "levando":
			v = await reabrir(v)
			t = v.tutu
			h = v.deus.tutu
			conferir(h.mandado and not h.ajudando, "O save lembra que foi por ordem")
		var quis: bool = t.ato_aberto() == ""
		conferir(andar(v, 120.0, func(): return h.acoes[qual].feitas == 1), "Solto, ele termina")
		conferir(quis and t.ato_aberto() == "" and t.recente == 0.0 and h.vontade(qual) == antes.acoes[qual].vontade and h.vivido == antes.vivido, "E não vira gosto, índole nem lição")
		h.mandado = false
		h.fez(qual)
		conferir(h.vontade(qual) > antes.acoes[qual].vontade, "Por conta própria, vira")
		await fim(v)

# Com o Coletor avançado, a irritação continua valendo (GPTÉCO, 29 dez): entrega até o fim.
func irritado_entrega() -> void:
	var v = await ilha()
	var t = v.tutu
	v.deus.conhecimentos.append(Coletor.SABER)
	var a: Node3D = Pronta.armazem(v)
	var c: Vector2 = v.cidade.praca.centro
	var longe: Vector2 = c + (c - v.rotinas.plano(a.position)).normalized() * 25.0
	var largou := 0
	var vezes := 0
	for i in 40:
		v.deus.tutu.alegria = 29.0
		v.deus.tutu.ajudando = true
		t.humor.pausa = INF
		Pronta.guardar(v, 0, 0)
		for p in v.lenha.pilhas.keys():
			v.lenha.pilhas[p].quantidade = 0
			v.lenha.atualizar(p)
		t.por_em(longe, 0.0)
		pilha(v, "pedra", 6, 14.0)
		passar(v, 2.5)
		for k in t.ajuda.desde:
			t.ajuda.desde[k] = -INF
		t.vida.largar()
		if not mandar(v, "pedra") or not andar(v, 60.0, func(): return leva(v)):
			continue
		vezes += 1
		andar(v, 30.0, func(): return t.carga == null and not voando(v))
		largou += int(v.armazens.saldo(a, "pedra").quantidade == 0)
	conferir(vezes > 25 and largou == 0, "Irritado, também entrega com o coletor (%d de %d)" % [largou, vezes])
	await fim(v)

func birra() -> void:
	for qual in ["nada", "pedra", "madeira", "ceifa", "construir", "mirando"]:
		var v = await ilha()
		aprender(v)
		var t = v.tutu
		var h = v.deus.tutu
		Pronta.guardar(v, 30, 20)
		match qual:
			"pedra", "mirando": pilha(v, "pedra", 6)
			"madeira": arvore(v)
			"ceifa": campo(v)
			"construir":
				var o := obra(v)
				o.entregue = o.custo.duplicate()
		if qual == "mirando":
			v.deus.conhecimentos.append(Coletor.SABER)
		# Mato pra fugir.
		var matos := 0
		for n in v.rotinas.reservas:
			if v.arvores.usa_corpo(n) and n.position.distance_to(t.corpo.position) > 30.0 and n.position.distance_to(t.corpo.position) < 75.0 and not n.scene_file_path.ends_with("/pedra.glb"):
				v.rotinas.reservas[n] = 1
				matos += 1
		passar(v, 6.0)
		t.ajuda.vigiar(3.0)
		esquecer(v)
		h.ajudando = true
		h.alegria = 50.0
		var total := tudo(v)
		if qual != "nada":
			var acao: String = {ceifa = "comida", mirando = "pedra"}.get(qual, qual)
			conferir(mandar(v, acao) or is_instance_valid(t.arvore), qual + ": saiu")
			conferir(andar(v, 90.0, func(): return t.ajuda.ceifando() if qual == "ceifa" else t.ajuda.erguendo() if qual == "construir" else t.coletor.armando > 0.0 if qual == "mirando" else leva(v)), "No meio")
			if qual == "ceifa":
				passar(v, 3.0)
		var vontade: float = h.vontade("madeira")
		h.alegria = 0.001
		if qual != "nada":
			passar(v, 0.2)
			conferir(not h.birra, "Não interrompe o serviço nem no zero")
		conferir(andar(v, 120.0, func(): return h.birra), "Birra depois de terminar")
		conferir(h.birra and not h.ajudando and t.carga == null and not t.ajuda.ocupado() and is_equal_approx(h.vontade("madeira"), vontade * 0.95), "Termina sem deixar reservas")
		t.conferir_modo()
		conferir(t.modo.disabled, "O botão trava")
		t.humor.mandar()
		conferir(not h.ajudando, "E mandar não adianta")
		var praca: Vector2 = v.cidade.praca.centro
		var de: float = v.rotinas.plano(t.corpo.position).distance_to(praca)
		t.chamar_tutu()
		conferir(t.seguir == 0.0, "Nem chamar")
		var chegou := andar(v, 60.0, func(): return t.vida.fazendo in ["emburrar", "deitar"])
		conferir(chegou and v.rotinas.plano(t.corpo.position).distance_to(praca) > de + 8.0, "Correu pro mato (%.0f m da praça, %d árvores)" % [v.rotinas.plano(t.corpo.position).distance_to(praca), matos])
		var aqui: Vector3 = t.corpo.position
		passar(v, 60.0)
		conferir(t.corpo.position.distance_to(aqui) < 1.0 and h.birra and not t.ajuda.ocupado(), "E fica lá")
		conferir((qual == "ceifa" or tudo(v) == total) and limpo(v), "Nada ficou no nome dele")
		v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 5.0
		passar(v, 2.0)
		conferir(h.birra, "De noite continua lá")
		v.ciclo.hora = 1.0
		h.alegria = 30.0
		passar(v, 1.0)
		conferir(not h.birra and h.emburrado, "Amanheceu: volta, ainda de mal")
		h.alegria = 50.0
		passar(v, 0.2)
		t.conferir_modo()
		conferir(not h.emburrado and not t.modo.disabled, "Mais alegre, obedece de novo")
		await fim(v)

func birra_e_save() -> void:
	var v = await ilha()
	var h = v.deus.tutu
	for n in v.rotinas.reservas:
		if v.arvores.usa_corpo(n) and not n.scene_file_path.ends_with("/pedra.glb"):
			v.rotinas.reservas[n] = 1
	h.ajudando = true
	h.alegria = 0.001
	passar(v, 0.2)
	andar(v, 60.0, func(): return v.tutu.vida.fazendo != "")
	var aqui: Vector3 = v.tutu.corpo.position
	v = await reabrir(v)
	h = v.deus.tutu
	for n in v.rotinas.reservas:
		if v.arvores.usa_corpo(n) and not n.scene_file_path.ends_with("/pedra.glb"):
			v.rotinas.reservas[n] = 1
	conferir(h.birra and h.emburrado and not h.ajudando, "Abre de birra")
	passar(v, 5.0)
	conferir(v.tutu.corpo.position.distance_to(aqui) < 2.0, "E continua no mesmo mato (%.1f m)" % v.tutu.corpo.position.distance_to(aqui))
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 5.0
	passar(v, 2.0)
	v = await reabrir(v)
	v.ciclo.hora = 1.0
	passar(v, 0.5)
	conferir(v.deus.tutu.birra, "Salvo de noite e aberto já de dia por fora: espera a noite dele")
	await fim(v)
	# Só ajudando.
	v = await ilha()
	v.tutu.humor.mandar()
	v.deus.tutu.alegria = 44.0
	v = await reabrir(v)
	conferir(v.deus.tutu.ajudando and absf(v.deus.tutu.alegria - 44.0) < 0.1 and v.deus.tutu.fase() == 1, "Só ajudando também volta, com a mesma alegria")
	await fim(v)

func festa() -> void:
	var v = await ilha()
	var t = v.tutu
	t.humor.mandar()
	passar(v, 5.0)
	t.humor.soltar()
	passar(v, 0.3)
	conferir(t.vida.fazendo == "espreguicar", "Solto, se espreguiça")
	conferir(andar(v, 10.0, func(): return t.humor.festa == 0 and not t.caminho.is_empty() and t.vida.velocidade == t.humor.CORRENDO), "E sai correndo")
	var aqui: Vector3 = t.corpo.position
	passar(v, 3.0)
	conferir(t.corpo.position.distance_to(aqui) > 8.0, "De verdade (%.0f m em 3 s)" % t.corpo.position.distance_to(aqui))
	await fim(v)

func cartao() -> void:
	var v = await ilha()
	var t = v.tutu
	var h = v.deus.tutu
	passar(v, 0.3)
	conferir(t.cartao.visible and t.estado.text == "Tutu • Livre", "Livre e à toa, o cartão diz o modo (%s)" % t.estado.text)
	t.humor.mandar()
	passar(v, 0.2)
	conferir(t.cartao.visible and t.estado.text == "Tutu • Trabalhando pra vila", "Mandado (%s)" % t.estado.text)
	var caras := []
	for a in [90.0, 75.0, 65.0, 40.0, 10.0]:
		h.alegria = a
		passar(v, 0.2)
		caras.append(int(t.rosto.texture.region.position.x / 128))
		var numero := RegEx.create_from_string("[0-9]").search(t.estado.text)
		conferir(numero == null, "Sem número (%s)" % t.estado.text)
	conferir(caras == [4, 3, 2, 1, 0], "A carinha acompanha a alegria %s" % [caras])
	conferir(t.botoes.TUTU_SO_AJUDAR == t.modo, "O botão está no cartão dele")
	t.conferir_modo()
	conferir(t.modo.text == "Dar folga", "E troca de nome")
	t.modo.pressed.emit()
	conferir(not h.ajudando, "Clicar solta")
	await fim(v)

# --- Coletor avançado -------------------------------------------------------------------------------------

func voando(v) -> bool:
	return not v.tutu.coletor.no_ar.is_empty()

func joga() -> void:
	for tipo in ["pedra", "trigo"]:
		var v = await ilha()
		var t = v.tutu
		v.deus.conhecimentos.append(Coletor.SABER)
		Pronta.guardar(v, 0, 10)
		var local: Node3D = Pronta.armazem(v) if tipo == "pedra" else v.celeiros.locais.keys()[0]
		var s = t.coletor.saldo_em(local, tipo)
		var tinha: int = s.quantidade
		pilha(v, tipo, 12 if tipo == "trigo" else 6, 20.0)
		var total := tudo(v)
		passar(v, 23.0)
		# Uma pessoa parada bem no meio do caminho.
		var m = v.rotinas.moradores[0]
		conferir(mandar(v, "pedra" if tipo == "pedra" else "comida") and andar(v, 60.0, func(): return leva(v)), tipo + ": pegou")
		var aqui: Vector3 = t.corpo.position
		m.corpo.position = v.solo_em((aqui + local.position) / 2)
		var gente: Vector3 = m.corpo.position
		var estado: String = m.estado
		conferir(andar(v, 3.0, func(): return voando(v)) and t.corpo.position.distance_to(aqui) < 0.5 and t.carga == null, "Joga dali mesmo, a %.0f m" % aqui.distance_to(local.position))
		conferir(s.quantidade == tinha and s.a_caminho > 0 and tudo(v) == total and t.vida.fazendo == "pensar", "No ar: a vaga está guardada, e ele já olha pra mão")
		var alto := 0.0
		var certo := true
		var no: Node3D = t.coletor.no_ar.values()[0].no
		for i in 60:
			if not voando(v):
				break
			alto = maxf(alto, no.position.y - aqui.y)
			v._physics_process(DT)
			certo = certo and tudo(v) == total
		conferir(not voando(v) and certo and s.quantidade == tinha + (12 if tipo == "trigo" else 6) and s.a_caminho == 0 and limpo(v) and v.voos.is_empty(), "Cai certinho no lugar (subiu %.1f m)" % alto)
		conferir(m.corpo.position.is_equal_approx(gente) and m.estado == estado, "Quem estava embaixo nem percebeu")
		await fim(v)
	# Longe demais: chega perto antes. E material de obra vai a pé.
	var v = await ilha()
	var t = v.tutu
	v.deus.conhecimentos.append(Coletor.SABER)
	Pronta.guardar(v, 30, 20)
	var a := Pronta.armazem(v)
	var p := Vector3.INF
	for i in 48:
		var q = v.solo_em(a.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 48) * 78.0)
		if q != null and v.rotinas.posto_acessivel(v.rotinas.plano(q)) and v.construcao.lugar_de_arvore(v.rotinas.plano(q)):
			p = q
			break
	conferir(p.is_finite(), "Tem um canto longe")
	t.por_em(v.rotinas.plano(p) + Vector2(4, 0), 0.0)
	t.parar()
	v.lenha.criar(p, 6, false, "pedra")
	passar(v, 23.0)
	conferir(mandar(v, "pedra") and andar(v, 60.0, func(): return leva(v)), "Pegou longe")
	var de: float = t.corpo.position.distance_to(a.position)
	conferir(de > 60.0 and andar(v, 60.0, func(): return voando(v)), "Anda e joga")
	var foi: float = t.corpo.position.distance_to(a.position)
	conferir(foi <= 28.0 and foi > 27.0, "Saiu de %.0f m e jogou a %.0f m" % [de, foi])
	passar(v, 5.0)
	conferir(v.armazens.total("pedra") == 26 and limpo(v), "Chegou")
	var o := obra(v)
	passar(v, 26.0)
	esquecer(v)
	t.vida.largar()
	conferir(mandar(v, "obra"), "Obra: saiu")
	var jogou := false
	for i in 1200:
		v._physics_process(DT)
		jogou = jogou or voando(v)
		if not t.ajuda.ocupado():
			break
	conferir(not jogou and (o.entregue.madeira > 0 or o.entregue.pedra > 0), "Material de obra vai a pé")
	await fim(v)

func joga_madeira() -> void:
	var v = await ilha()
	var t = v.tutu
	v.deus.conhecimentos.append(Coletor.SABER)
	Pronta.guardar(v, 50, 0)
	var n := arvore(v, 9, 22.0)
	var total := tudo(v)
	conferir(mandar(v, "madeira") or t.arvore == n, "Vai na árvore")
	conferir(andar(v, 60.0, func(): return voando(v)) and t.carga == null and v.armazens.saldo(Pronta.armazem(v), "madeira").a_caminho == 9, "Arranca e joga inteira")
	v.camera.position = n.position + Vector3(0, 12, 12)
	conferir(tudo(v) == total and not t.disponivel(n) and n in v.voos and v.escolher(n.position - Vector3.UP * 20) != n, "No ar, nem ele nem a mão pegam ela")
	passar(v, 5.0)
	conferir(v.armazens.total("madeira") == 59 and tudo(v) == total and not (n in v.rotinas.reservas) and limpo(v), "Virou nove de madeira")
	conferir(v.deus.tutu.acoes.madeira.feitas == 1 and t.sem_buscar > 60.0, "Conta como ato")
	# Só cabe parte: não joga, leva a pé como sempre.
	Pronta.guardar(v, 95, 0)
	t.sem_buscar = 0.0
	n = arvore(v, 9, 22.0)
	conferir(t.alvo_de("madeira") == null, "Sem vaga pra ela toda, nem sai")
	await fim(v)

# Some, enche ou some a comida com a carga no ar.
func joga_e_some() -> void:
	for qual in ["pedra", "trigo", "madeira", "encheu", "comida_comida", "outra", "duas"]:
		var v = await ilha()
		var t = v.tutu
		v.deus.conhecimentos.append(Coletor.SABER)
		Pronta.guardar(v, 20, 20)
		var acao: String = {trigo = "comida", comida_comida = "comida", madeira = "madeira"}.get(qual, "pedra")
		var n: Node3D
		if acao == "madeira":
			n = arvore(v, 9, 20.0)
		else:
			n = pilha(v, "trigo" if acao == "comida" else "pedra", 12 if acao == "comida" else 6 if qual != "duas" else 16, 22.0)
			if qual == "comida_comida":
				# A do kit é a que a vila come do chão tendo celeiro.
				n.set_meta("kit", true)
			passar(v, 23.0)
		var total := tudo(v)
		conferir(mandar(v, acao) or t.arvore == n, qual + ": saiu")
		conferir(andar(v, 60.0, func(): return voando(v)), "No ar")
		var d: Dictionary = t.coletor.no_ar.values()[0]
		var local: Node3D = d.local
		match qual:
			"pedra", "trigo", "madeira":
				derrubar(v, local)
				var logo := tudo(v)
				passar(v, 8.0)
				conferir(tudo(v) == logo and not voando(v) and limpo(v) and (v.voos.is_empty() or qual == "madeira"), "Demolido com ela no ar: cai ali, e nada some %s, era %s" % [tudo(v), logo])
				if qual != "trigo":
					conferir(logo[int(qual == "pedra")] <= total[int(qual == "pedra")], "Nem dobra")
			"encheu":
				v.armazens.saldo(local, "pedra").quantidade = 50
				total[1] = tudo(v)[1]
				passar(v, 8.0)
				conferir(tudo(v)[1] == total[1] and not voando(v) and limpo(v), "Cheio na chegada: fica no pátio")
			"comida_comida":
				v.celeiros.locais[local].quantidade = 0
				v.celeiros.comer_do_chao(5)
				passar(v, 8.0)
				conferir(not voando(v) and limpo(v) and v.celeiros.saldo(local).quantidade == 7, "A vila comeu cinco no ar: chegam sete")
			"outra":
				var s = v.armazens.saldo(local, "pedra")
				conferir(s.vagas() == s.limite - s.quantidade - 6, "A vaga dela não é de mais ninguém")
				passar(v, 8.0)
				conferir(tudo(v) == total and s.quantidade == 26, "Chega")
			"duas":
				# Sem esperar a primeira cair, pega a segunda.
				d.dura = 20.0
				t.vida.largar()
				esquecer(v)
				conferir(mandar(v, "pedra") and andar(v, 15.0, func(): return t.coletor.no_ar.size() == 2), "Duas no ar ao mesmo tempo")
				conferir(v.armazens.saldo(local, "pedra").a_caminho == 12 and tudo(v) == total, "Cada uma com a vaga dela")
				passar(v, 21.0)
				conferir(v.armazens.saldo(local, "pedra").quantidade == 32 and tudo(v) == total and limpo(v), "E as duas chegam")
		await fim(v)

func joga_e_save() -> void:
	for qual in ["pedra", "trigo", "madeira", "sem_lugar", "mirando"]:
		var v = await ilha()
		var t = v.tutu
		v.deus.conhecimentos.append(Coletor.SABER)
		Pronta.guardar(v, 20, 20)
		var acao: String = {trigo = "comida", madeira = "madeira"}.get(qual, "pedra")
		if acao == "madeira":
			arvore(v, 9, 20.0)
		else:
			pilha(v, "trigo" if acao == "comida" else "pedra", 12 if acao == "comida" else 6, 22.0)
			passar(v, 23.0)
		var total := tudo(v)
		var fim_dela := Vector3.ZERO
		mandar(v, acao)
		conferir(andar(v, 60.0, func(): return t.coletor.armando > 0.2 if qual == "mirando" else voando(v)), qual + ": no meio")
		if qual == "sem_lugar":
			fim_dela = t.coletor.no_ar.values()[0].para
			derrubar(v, t.coletor.no_ar.values()[0].local)
			total = tudo(v)
		elif qual != "mirando":
			passar(v, 0.3)
		v = await reabrir(v)
		conferir(tudo(v) == total and voando(v) == (qual not in ["sem_lugar", "mirando"]), "Abre com a conta certa, e ela no ar %s %s" % [tudo(v), total])
		if voando(v):
			var d: Dictionary = v.tutu.coletor.no_ar.values()[0]
			conferir(v.tutu.coletor.saldo_em(d.local, v.tutu.coletor.tipo_de(d.no)).a_caminho == v.tutu.coletor.quanto(d.no), "Com a vaga guardada")
		if qual == "sem_lugar":
			conferir(v.voos.size() == 1 and v.voos.keys()[0].position.is_equal_approx(fim_dela), "Sem destino, cai onde ia chegar")
		if qual == "mirando":
			conferir(andar(v, 20.0, func(): return voando(v)), "Mira de novo e joga")
		passar(v, 8.0)
		conferir(tudo(v) == total and not voando(v) and limpo(v) and v.voos.is_empty(), "E chega")
		if qual not in ["sem_lugar"]:
			conferir(v.deus.tutu.acoes[Ajuda.habito(acao)].feitas == 1, "Um ato só")
		await fim(v)
	var bom := {local = Vector3.ZERO, de = Vector3.ZERO, para = Vector3.ONE, t = 0.5, dura = 2.0}
	conferir(Coletor.valido(bom), "Aceita o certo")
	for ruim in [{local = 3}, {de = Vector3(NAN, 0, 0)}, {t = 3.0}, {dura = 0.0}, {t = -1.0}, {dura = INF}, {t = 1}]:
		var d := bom.duplicate()
		d.merge(ruim, true)
		conferir(not Coletor.valido(d), "Recusa %s" % ruim)
	conferir(not Coletor.valido([]), "E lista")

# --- Brinquedos -------------------------------------------------------------------------------------------

func brinquedos_no_livro() -> void:
	var v = await ilha()
	var e = v.essencia
	var rec = v.recanto
	v.deus.essencia = 12
	v.livro.abrir()
	var c: Dictionary = v.livro.cartoes.tutu_novelo
	conferir(c.botao.disabled and c.estado.text == tr("LIVRO_PEDE_RECANTO") and not e.aprender("tutu_novelo") and v.deus.essencia == 12, "Sem Recanto, o cartão pede ele")
	v.livro.fechar()
	var o := recanto(v)
	v.livro.abrir()
	conferir(not c.botao.disabled, "Com ele de pé, dá")
	c.botao.pressed.emit()
	conferir(e.sabe("tutu_novelo") and v.deus.essencia == 7 and rec.postos.size() == 1 and rec.tem == ["novelo"] and c.estado.text == tr("LIVRO_NO_RECANTO"), "Cinco de Essência, e já aparece lá")
	conferir(not e.aprender("tutu_novelo") and v.deus.essencia == 7, "Não cobra duas vezes")
	v.livro.fechar()
	# Demolido: não vende, mas o que ele tem é dele.
	derrubar(v, o.modelo)
	v.livro.abrir()
	conferir(v.livro.cartoes.tutu_peixe.botao.disabled and not e.aprender("tutu_peixe") and rec.tem == ["novelo"], "Recanto demolido: não vende outro, e o novelo continua dele")
	v.livro.fechar()
	v = await reabrir(v)
	rec = v.recanto
	conferir(rec.tem == ["novelo"] and rec.postos.is_empty(), "No save também")
	parar_todos(v)
	recanto(v)
	conferir(rec.postos.size() == 1, "Volta no próximo Recanto")
	# O arranhador é sólido: espera sair quem está no lugar.
	var m = v.rotinas.moradores[0]
	var q: Vector2 = rec.no_mundo(Brinquedo.TODOS.arranhador.onde)
	var volta: Vector3 = m.corpo.position
	m.corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
	v.deus.essencia = 5
	conferir(v.essencia.aprender("tutu_arranhador") and rec.tem.size() == 2 and rec.postos.size() == 1, "Tem gente no lugar: aprende, e o poste espera")
	passar(v, 2.0)
	conferir(rec.postos.size() == 1, "Enquanto ela estiver ali")
	m.corpo.position = volta
	passar(v, 2.0)
	conferir(rec.postos.size() == 2 and v.rotinas.mapa.is_point_solid(Vector2i(q.round())), "Saiu: ele aparece, e fecha a passagem")
	var w = await reabrir(v)
	conferir(w.recanto.postos.size() == 2 and w.recanto.tem == ["novelo", "arranhador"], "E abre com os dois")
	await fim(w)

func brincar_de(v, id: String, jeito: String) -> bool:
	var rec = v.recanto
	v.tutu.recente = 0.0
	rec.largar()
	rec.desperto = 0.0
	if not rec.comecar(Brinquedo.TODOS[id].faz):
		return false
	rec.jeito = jeito
	conferir(not v.tutu.a_toa(), "A caminho do brinquedo já não aceita chamados")
	return andar(v, 60.0, func(): return rec.fase == "nele")

func jeitos() -> void:
	var v = await ilha()
	var t = v.tutu
	var rec = v.recanto
	recanto(v)
	for id in Brinquedo.TODOS:
		rec.ganhar(id)
	var conta := {}
	for i in 60:
		rec.largar()
		for faz in ["novelo", "peixe", "arranhar"]:
			rec.comecar(faz)
			var k: String = faz + " " + rec.jeito
			conta[k] = conta.get(k, 0) + 1
	conferir(conta.get("arranhar ", 0) == 60 and conta.size() == 7, "Arranhador só arranha; os outros têm os três jeitos %s" % conta)
	for id in ["novelo", "peixe"]:
		var b = rec.postos[rec.postos.find_custom(func(x): return x.id == id)]
		var casa: Transform3D = b.no.transform
		v.deus.tutu.alegria = 80.0
		conferir(brincar_de(v, id, "carinho") and andar(v, 3.0, func(): return t.animacao.mostrada == "afagar"), id + ": faz carinho")
		conferir(andar(v, 30.0, func(): return rec.fazendo == "") and v.deus.tutu.alegria == 86.0 and b.no.transform == casa, "E fica mais alegre")
		v.deus.tutu.alegria = 80.0
		conferir(brincar_de(v, id, "jogar") and andar(v, 10.0, func(): return t.brincadeira.ativa()), id + ": joga longe")
		conferir(rec.fazendo == "" and b.no.get_parent() == v, "O brinquedo voa")
		var fases := {}
		var longe := 0.0
		for i in 1000:
			v._physics_process(DT)
			if not t.brincadeira.ativa():
				break
			fases[t.brincadeira.fase] = true
			longe = maxf(longe, b.no.global_position.distance_to(rec.predio.position))
		conferir(not t.brincadeira.ativa() and b.no.get_parent() == rec.predio and b.no.transform == casa and v.deus.tutu.alegria == 86.0, "Acaba com ele de volta no lugar, a até %.0f m, passando por %s" % [longe, fases.keys()])
		passar(v, 3.0)
		conferir(t.animacao.peso == 0.0 or t.vida.fazendo != "", "E o Tutu de pé")
	await fim(v)

# Os três jeitos se ensinam, valem pros dois brinquedos e não mexem na índole; zerados, ele larga os brinquedos soltos.
func ensina_brinquedo() -> void:
	var v = await ilha()
	var t = v.tutu
	var h = v.deus.tutu
	var rec = v.recanto
	recanto(v)
	var l = v.livrinho
	l.abrir()
	conferir(not l.abas.brinquedos.botao.visible and l.abas.vila.lista.visible and l.linhas.values().any(func(x): return x.linha.is_visible_in_tree()), "Sem brinquedo, só a aba Na vila")
	l.fechar()
	rec.ganhar("arranhador")
	l.abrir()
	conferir(not l.abas.brinquedos.botao.visible, "O arranhador não ensina nada")
	l.fechar()
	rec.ganhar("peixe")
	l.abrir()
	l.abas.brinquedos.botao.pressed.emit()
	conferir(l.abas.brinquedos.lista.visible and not l.abas.vila.lista.visible and l.abas.brinquedos.acoes.size() == 3 and l.linhas.brinquedo_bater.nome.text == "???", "Com o peixe, a aba Brinquedos com três ???")
	conferir(l.abas.vila.acoes.size() + 3 == h.ACOES.size(), "Toda ação está em uma aba")
	l.fechar()
	rec.ganhar("novelo")
	for par in [["carinho", "novelo", true], ["bater", "peixe", false], ["jogar", "novelo", true]]:
		var a: String = "brinquedo_" + par[0]
		var antes: float = h.vontade(a)
		conferir(brincar_de(v, par[1], par[0]) and t.ato_aberto() == a and t.hora_de_ensinar() == 0.0, "%s: começou, já dá pra ensinar" % a)
		conferir(not t.a_toa(), "Chamado não corta a brincadeira ensinável")
		t.ensinar(par[2])
		conferir(h.acoes[a].rumo == (1 if par[2] else -1) and (h.vontade(a) > antes) == par[2] and rec.brincando() == par[2], "Carinho ensina e ele continua; tapa ensina e ele para")
		if par[2]:
			conferir(andar(v, 120.0, func(): return h.acoes[a].feitas == 1) and t.recente == 0.0, "Conta no fim, uma lição só")
			passar(v, 8.0)
	conferir(h.indole == 0.0 and h.alvo_da_indole() == 0.0 and h.vivido == 0.0, "Nem bom nem mau")
	t.acordar(0.0)
	conferir(brincar_de(v, "peixe", "bater") and andar(v, 40.0, func(): return rec.fazendo == "") and h.acoes.brinquedo_bater.feitas == 1 and t.recente > 10.0 and t.vida.fazendo == "pensar", "Acabou: olha pra mão, e ainda dá pra ensinar")
	t.atualizar_painel()
	conferir(t.estado.text.ends_with(tr("TUTU_FEZ_BRINQUEDO_BATER")), "O cartão diz (%s)" % t.estado.text)
	# Tapa correndo atrás do que jogou.
	conferir(brincar_de(v, "novelo", "jogar") and andar(v, 10.0, func(): return t.brincadeira.fase == "atras"), "Jogou de novo")
	t.ensinar(false)
	conferir(h.acoes.brinquedo_jogar.rumo == -1 and h.acoes.brinquedo_jogar.feitas == 1 and not t.brincadeira.ativa() and rec.postos.all(func(b): return b.no.get_parent() == rec.predio), "O tapa ensina, e o novelo volta")
	# O sorteio segue a vontade.
	var conta := func(n := 2000) -> Dictionary:
		var c := {}
		for i in n:
			var j: String = rec.sortear_jeito()
			c[j] = c.get(j, 0) + 1
		return c
	h._init()
	var c: Dictionary = conta.call()
	conferir(absf(c.carinho - 600) < 90 and absf(c.bater - 800) < 90 and absf(c.jogar - 600) < 90, "De nascença, 3, 4 e 3 em 10 %s" % c)
	for i in 5:
		h.ensinar("brinquedo_jogar", false)
	c = conta.call()
	conferir(h.vontade("brinquedo_jogar") == 0.0 and not c.has("jogar"), "Zerou jogar: nunca mais joga")
	conferir(rec.quer().size() == 3, "E ainda procura os três")
	for a in ["brinquedo_carinho", "brinquedo_bater"]:
		h.acoes[a].vontade = 0.0
	conferir(rec.quer().map(func(b): return b.id) == ["arranhador"], "Zerou tudo: só o arranhador")
	var foi := {}
	for i in 60:
		rec.largar()
		t.vida.largar()
		rec.proxima = 0.0
		rec.desperto = 0.0
		t.recente = 0.0
		t.arvore = null
		rec.cuidar(DT)
		foi[rec.fazendo] = true
	conferir(not foi.has("novelo") and not foi.has("peixe") and foi.has("arranhar"), "Nem chega perto dos soltos %s" % [foi.keys()])
	h._init()
	conferir(brincar_de(v, "novelo", "bater"), "Brincando de novo")
	v = await reabrir(v)
	conferir(v.recanto.brincando() and v.tutu.ato_aberto() == "brinquedo_bater", "Reabrir no meio: continua, e ainda dá pra ensinar")
	await fim(v)

func com_sono(v) -> void:
	var t = v.tutu
	t.acordar(0.0)
	v.recanto.desperto = 0.0
	t.parar()
	t.espera = 999.0
	t.recente = 0.0
	t.seguir = 0.0
	t.soneca.dia = v.ciclo.dias
	t.soneca.falta = 1
	t.soneca.espera = 0.0
	t.soneca.dormiu = 0.0

# A caminho do brinquedo, uma obra zera a rota e a entrada fecha: ele desiste e volta a atender chamado, cochilar e ajudar.
func brinquedo_fechado() -> void:
	var v = await ilha()
	var t = v.tutu
	var rec = v.recanto
	recanto(v)
	rec.ganhar("novelo")
	t.recente = 0.0
	t.por_em(rec.no_mundo(Vector2(0, 14)), 0.0)
	conferir(rec.comecar("novelo") and rec.jeito != "" and not t.a_toa(), "A caminho do novelo")
	var meio: Vector2i = Vector2i(v.rotinas.plano(rec.predio.position).round())
	for x in range(-9, 10):
		for z in range(-9, 10):
			t.mapa.set_point_solid(meio + Vector2i(x, z))
	t.parar()
	conferir(not rec.cuidar(DT) and rec.fazendo == "" and rec.jeito == "" and t.a_toa(), "Entrada fechada: desiste e fica livre")
	await fim(v)

func soneca() -> void:
	var v = await ilha()
	var t = v.tutu
	var s = t.soneca
	var h = v.deus.tutu
	v.ciclo.hora = 200.0
	com_sono(v)
	v.milagres.chover(t.corpo.position + Vector3.RIGHT * 40.0)
	s.deitar()
	conferir(t.vida.depois == "soneca", "Chuva longe deixa ir deitar")
	t.parar()
	conferir(t.vida.chegou() and t.vida.dormindo(), "Chuva longe deixa pegar no sono")
	v.milagres.chuvas.clear()
	conferir(andar(v, 40.0, func(): return t.vida.dormindo()) and s.falta == 0, "Sem Recanto, dorme na grama")
	passar(v, 3.0)
	conferir(t.dormindo() and t.animacao.deitado() and t.animacao.mostrada == "deitar" and not t.a_toa() and t.alvo_do_olhar() == Vector3.INF, "Enrolado, de olho fechado, e não olha pra mão")
	conferir(t.estado.text.ends_with(tr("TUTU_SONECA")) and t.ato_de_agora() == "", "O cartão diz, e não há o que ensinar")
	var antes: float = t.espera
	var foi := 0.0
	while t.dormindo() and foi < 200.0:
		passar(v, DT)
		foi += DT
	conferir(foi > 60.0 and foi <= 150.0 and absf(t.espera - antes) < 1.5 and t.vida.fazendo == "espreguicar", "Dorme de verdade (%.0f s) e acorda se espreguiçando" % foi)
	andar(v, 8.0, func(): return t.vida.fazendo == "")
	antes = t.espera
	passar(v, 10.0)
	conferir(antes - t.espera > 14.0, "Acorda disposto: o próximo ato vem antes (%.1f)" % (antes - t.espera))
	for como in ["chamar", "carinho", "tapa", "mandar", "chuva"]:
		h._init()
		h.ajudando = false
		v.milagres.chuvas.clear()
		com_sono(v)
		if not andar(v, 40.0, func(): return t.vida.dormindo()):
			conferir(false, como + ": não dormiu")
			continue
		match como:
			"chamar": t.chamar_tutu()
			"carinho": t.ensinar(true)
			"tapa": t.ensinar(false)
			"mandar": t.humor.mandar()
			"chuva": v.milagres.chover(t.corpo.position)
		conferir(andar(v, 3.0, func(): return not t.dormindo()) and h.acoes.values().all(func(a): return a.rumo == 0), como + " acorda, e não ensina nada")
	h.ajudando = false
	passar(v, 14.0)
	com_sono(v)
	conferir(not andar(v, 20.0, func(): return t.dormindo()) or v.milagres.chuvas.is_empty(), "Chovendo, na grama não")
	h.ajudando = true
	v.milagres.chuvas.clear()
	com_sono(v)
	passar(v, 5.0)
	conferir(not t.dormindo() and not s.com_sono(), "Trabalhando, nunca")
	h.ajudando = false
	com_sono(v)
	s.dormiu = s.NO_MAXIMO - 20.0
	conferir(not s.com_sono(), "Já dormiu a parte do dia")
	s.falta = 0
	s.espera = 300.0
	s.encher()
	conferir(s.falta == 1 and s.espera <= 70.0, "Barriga cheia dá sono")
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 5.0
	passar(v, 0.2)
	s.espera = 0.0
	conferir(not s.com_sono(), "De noite é o sono de sempre")
	var bom: Dictionary = s.dados()
	var S = s.get_script()
	conferir(S.valido(bom) and [3, {}, bom.merged({falta = 3}, true), bom.merged({espera = NAN}, true), bom.merged({dormiu = -1.0}, true), bom.merged({dia = 0.5}, true)].all(func(x): return not S.valido(x)), "Save conferido")
	await fim(v)

# Com o Recanto, um dia inteiro de cada vez, à toa.
func sonecas_do_dia() -> void:
	var v = await ilha()
	var t = v.tutu
	var s = t.soneca
	recanto(v)
	var no_feno := 0
	var vezes := []
	var tempos := []
	for d in 6:
		v.ciclo.dias += 1
		v.ciclo.hora = 0.0
		v.rotinas.noite = false
		var quantas := 0
		var tempo := 0.0
		var antes := false
		for i in roundi(v.ciclo.FIM_ENTARDECER / DT):
			t.atualizar(DT, null)
			var dorme: bool = t.dormindo()
			tempo += DT * float(dorme)
			quantas += int(dorme and not antes)
			no_feno += int(dorme and not antes and v.recanto.dormindo())
			antes = dorme
		vezes.append(quantas)
		tempos.append(roundi(tempo))
	conferir(vezes.all(func(n): return n >= 1 and n <= 3) and tempos.all(func(x): return x >= 60 and x <= 0.25 * v.ciclo.FIM_ENTARDECER), "Uma ou duas por dia, até um quarto do dia claro: %s, %s s" % [vezes, tempos])
	conferir(no_feno > 0, "No feno do Recanto quando ele está perto (%d)" % no_feno)
	await fim(v)

func jogar_longe(v, para) -> bool:
	var b = v.tutu.brincadeira
	if not brincar_de(v, "novelo", "jogar") or not andar(v, 10.0, func(): return b.ativa()):
		return false
	if para != null:
		b.para = para
	return true

# O brinquedo cai onde ele não chega, ou alguém interrompe em cada fase.
func longe() -> void:
	var v = await ilha()
	var t = v.tutu
	var rec = v.recanto
	var o := recanto(v)
	rec.ganhar("novelo")
	var b = rec.postos[0]
	var casa: Transform3D = b.no.transform
	var mar := Vector3.INF
	for r in range(40, 400, 5):
		if v.solo_em(Vector3(r, 0, 0)) == null:
			mar = Vector3(r, -0.8, 0)
			break
	var telhado: Vector3 = Pronta.armazem(v).position
	for caso in [["mar", mar], ["telhado", telhado]]:
		conferir(jogar_longe(v, caso[1]), caso[0] + ": jogou")
		conferir(andar(v, 15.0, func(): return not t.brincadeira.ativa()) and b.no.get_parent() == rec.predio and b.no.transform == casa, "Reaparece no recanto")
	# Ilhado no meio de células fechadas.
	conferir(jogar_longe(v, null), "Sem caminho: jogou")
	var q := Vector2i(v.rotinas.plano(t.brincadeira.para).round())
	var fechei := []
	for x in range(-7, 8):
		for z in range(-7, 8):
			var c := q + Vector2i(x, z)
			if maxi(absi(x), absi(z)) >= 1 and t.mapa.is_in_boundsv(c) and not t.mapa.is_point_solid(c):
				t.mapa.set_point_solid(c)
				fechei.append(c)
	andar(v, 20.0, func(): return not t.brincadeira.ativa())
	conferir(b.no.transform == casa and b.no.get_parent() == rec.predio, "Volta pra casa")
	for c in fechei:
		t.mapa.set_point_solid(c, false)
	for motivo in ["chamar", "tapa", "mandar", "obra", "noite", "save", "demolir"]:
		for fase in ["voando", "atras", "brincando", "trazendo"]:
			v.ciclo.hora = 200.0
			t.seguir = 0.0
			passar(v, 0.2)
			var ok := false
			for vez in 6:
				if jogar_longe(v, null) and andar(v, 45.0, func(): return t.brincadeira.fase == fase or not t.brincadeira.ativa()) and t.brincadeira.fase == fase:
					ok = true
					break
			if not ok:
				conferir(false, "%s %s: não chegou" % [motivo, fase])
				continue
			var antes: int = v.get_child_count()
			match motivo:
				"chamar": t.chamar_tutu()
				"tapa": t.ensinar(false)
				"mandar": t.humor.mandar()
				"obra": t.desocupar(false)
				"noite":
					v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 5.0
					ok = andar(v, 60.0, func(): return not t.brincadeira.ativa())
				"save":
					v = await reabrir(v)
					t = v.tutu
					rec = v.recanto
					b = rec.postos[0]
					parar_todos(v)
				"demolir":
					derrubar(v, rec.predio)
					passar(v, 1.0)
					ok = not t.brincadeira.ativa() and rec.postos.is_empty() and v.find_children("Novelo*", "", true, false).filter(func(n): return n.get_parent() == v).is_empty()
					recanto(v)
					passar(v, 2.0)
					b = rec.postos[0]
			if motivo == "mandar":
				t.humor.soltar()
				t.humor.festa = 0
			ok = ok and not t.brincadeira.ativa() and b.no.get_parent() == rec.predio and b.no.transform.is_equal_approx(casa) and v.lenha.pilhas.size() >= 0 and antes >= 0
			if not ok or fase == "trazendo":
				conferir(ok, "%s, até %s: o brinquedo está em casa e ele livre" % [motivo, fase])
	conferir(not o.is_empty(), "Fim")
	await fim(v)

# --- Tudo junto --------------------------------------------------------------------------------------------

func partida() -> void:
	for semente in 3:
		seed(900 + semente)
		var v = await ilha(8)
		aprender(v)
		v.deus.conhecimentos.append(Coletor.SABER)
		Pronta.guardar(v, 60, 30)
		oficios(v, 3)
		recanto(v)
		for id in Brinquedo.TODOS:
			v.recanto.ganhar(id)
		obra(v)
		obra(v, "Casa", 24)
		pilha(v, "pedra", 14)
		pilha(v, "trigo", 30, 20)
		campo(v)
		for i in 5:
			arvore(v, 8, 14.0 + 3 * i)
		var antes := tudo(v)
		var certo := true
		var voou := 0
		var birras := 0
		var estava := false
		for i in 3000:
			v._physics_process(DT)
			var t = v.tutu
			var h = v.deus.tutu
			voou = maxi(voou, t.coletor.no_ar.size())
			birras += int(h.birra and not estava)
			estava = h.birra
			if i % 40 == 0 and not t.ajuda.ocupado():
				t.sem_buscar = 0.0
				for k in t.ajuda.desde:
					t.ajuda.desde[k] = -INF
			if randf() < 0.01:
				t.humor.alternar()
			if randf() < 0.004:
				h.alegria = [0.0, 20.0, 45.0, 80.0].pick_random()
			if randf() < 0.003:
				t.ensinar(randf() < 0.5)
			if randf() < 0.001:
				t.chamar_tutu()
			if h.birra and randf() < 0.01:
				h.birra = false
				h.emburrado = false
			for a in h.acoes:
				h.acoes[a].vontade = 0.0 if a == "jogar_gente" else 0.5
			if i % 700 == 699:
				v = await reabrir(v)
				for m in v.rotinas.moradores:
					m.disponivel_em = 0.0
			for c in v.campos.lista:
				if c.estagio < v.campos.DOURADO:
					v.campos.mudar(c, v.campos.DOURADO)
					antes[2] += v.campos.comida_da_safra(c.area())
			var agora := tudo(v)
			if agora != antes and certo:
				certo = false
				print("  passo %d: %s, era %s, ele %s %s, no ar %d" % [i, agora, antes, t.ajuda.tarefa.get("acao", ""), t.vida.fazendo, t.coletor.no_ar.size()])
		conferir(certo and voou > 0, "Partida %d: madeira, pedra e comida fecham em todos os passos (até %d no ar, %d birras)" % [semente, voou, birras])
		v.tutu.humor.soltar()
		v.tutu.humor.largar_tudo()
		passar(v, 5.0)
		conferir(limpo(v), "E nada fica preso no nome dele")
		await fim(v)
