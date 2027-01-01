extends "res://tests/essencia_test.gd"

# A lenha das casas (Jean e GPTÉCO, 28 dez; ideia 31): o gasto do entardecer, a reserva da obra, o rodízio, o sono no frio,
# a janela, as dicas, o mural, o save; e o que veio junto: o lenhador replanta e quem não é mineiro busca pouca pedra.
# Rodar: godot --headless --path godot --script res://tests/lareira_test.gd [-- nome do caso]
const Lareira = preload("res://lareira.gd")
const Ciclo = preload("res://ciclo.gd")
const Mata = preload("res://mata.gd")

func testar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["visitas", "gasto", "comeco", "falta", "dois_armazens", "sem_armazem", "sono", "janela", "telas", "salvar", "automatico", "replantio", "noite_no_plantio", "livres", "custos"]:
		if pedidos.is_empty() or caso in pedidos:
			await call(caso)
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)

func madeira(v, quanta: int) -> void:
	var s = Pronta.estoque(v)
	s.madeira = quanta

func entardecer(v, dia := -1) -> void:
	v.ciclo.dias = v.ciclo.dias + 1 if dia < 0 else dia
	v.ciclo.hora = Ciclo.FIM_DIA + 1
	v.lareira.atualizar()

# Todo mundo espalhado por todas as casas menos a última: devolve as casas com gente.
func espalhar(v) -> Array:
	var casas: Array = v.construcao.casas_em_ordem()
	for i in v.rotinas.moradores.size():
		v.rotinas.dar_casa(v.rotinas.moradores[i], casas[i % (casas.size() - 1)])
	return v.lareira.ocupadas()

func visitar(v, indice: int) -> void:
	var m = v.rotinas.moradores[indice]
	m.cama = v.construcao.ponto_de_uso(v.construcao.casas_em_ordem().back(), "entrada")
	m.corpo.position = m.cama.global_position
	v.rotinas.atravessar_porta(m, true)
	v.rotinas.andar(m, 0.1)
	conferir(m.estado == "em_casa", "Visita entrou")

func visitas() -> void:
	for quente in [true, false]:
		var v = await ilha(16)
		var casas := espalhar(v)
		madeira(v, Lareira.RESERVA + Lareira.CONSUMO * (casas.size() + int(quente)))
		entardecer(v, 1)
		v.ciclo.hora = Ciclo.FIM_ENTARDECER + 30
		v.rotinas.noite = true
		visitar(v, 0)
		conferir(v.armazens.total("madeira") == Lareira.RESERVA and v.lareira.no_frio() == int(not quente), "Primeira visita respeita a reserva")
		madeira(v, 40)
		visitar(v, 1)
		conferir(v.armazens.total("madeira") == 40 and is_equal_approx(v.sono.piso(v.rotinas.moradores[1], 100.0), 0.0 if quente else 35.0), "Segunda visita recebe o mesmo calor")
		var d := gravar_e_ler(Arquivo.capturar(v))
		await fim(v)
		v = await ilha(0)
		conferir(Pronta.restaurar(v, d), "Abre com a visita")
		visitar(v, 2)
		conferir(v.armazens.total("madeira") == 40 and v.lareira.fria(v.construcao.casas_em_ordem().back()) != quente, "Nem reabrir cobra outra vez")
		await fim(v)

func gasto() -> void:
	var v = await ilha(24)
	var casas := espalhar(v)
	madeira(v, 60)
	conferir(casas.size() >= 3, "Casas com gente: %d" % casas.size())
	entardecer(v, 1)
	conferir(v.armazens.total("madeira") == 60 - casas.size() * 2 and v.lareira.frias.is_empty(), "No entardecer, 2 madeiras por casa com gente")
	v.ciclo.hora += 60
	v.lareira.atualizar()
	v.ciclo.hora = Ciclo.FIM_ENTARDECER + 10
	v.lareira.atualizar()
	conferir(v.armazens.total("madeira") == 60 - casas.size() * 2, "Uma vez por dia só")
	entardecer(v)
	conferir(v.armazens.total("madeira") == 60 - casas.size() * 4, "No outro dia, de novo")
	conferir(v.construcao.casas_em_ordem().size() == casas.size() + 1, "Casa vazia não gasta")
	await fim(v)

func comeco() -> void:
	var v = await ilha(24)
	espalhar(v)
	entardecer(v, 0)
	conferir(v.armazens.total("madeira") == 60 and not v.lareira.comecou and v.lareira.por_noite() == 0, "No primeiro dia ninguém cobra lenha")
	conferir(v.lareira.dica_do_armazem() == "", "E a dica do armazém não fala dela")
	v.ciclo.dias = 1
	v.ciclo.hora = Ciclo.FIM_AMANHECER + 10
	v.lareira.atualizar()
	conferir(v.armazens.total("madeira") == 60 and v.lareira.por_noite() > 0, "No segundo, só ao entardecer, e a conta já aparece de dia")
	await fim(v)

func falta() -> void:
	var v = await ilha(28)
	var casas := espalhar(v)
	var n := casas.size()
	madeira(v, Lareira.RESERVA + 2 * 2 + 1)
	entardecer(v, 1)
	var primeira: Dictionary = v.lareira.frias.duplicate()
	conferir(primeira.size() == n - 2 and v.armazens.total("madeira") == Lareira.RESERVA + 1, "Só o que passa das 12: 2 de %d casas" % n)
	madeira(v, Lareira.RESERVA + 2 * 2)
	entardecer(v)
	var quentes: Array = casas.filter(func(c): return not v.lareira.fria(c))
	conferir(quentes.size() == 2 and quentes.all(func(c): return primeira.has(c)), "Na noite seguinte a vez é de outras")
	conferir(v.lareira.voltaram.size() == 2, "Essas contam como as que voltaram a ter lenha")
	var soma := {}
	for i in n:
		madeira(v, Lareira.RESERVA + 2)
		entardecer(v)
		for c in casas:
			if not v.lareira.fria(c):
				soma[c] = soma.get(c, 0) + 1
	conferir(soma.size() == n and soma.values().all(func(k): return k == 1), "Com lenha pra uma casa, em %d noites cada uma teve a sua" % n)
	madeira(v, 60)
	v.suprimentos.guardado = {madeira = 58}
	entardecer(v)
	conferir(v.armazens.total("madeira") == 58, "A madeira guardada pra obra da bandeira não vira lenha")
	v.suprimentos.guardado = {}
	madeira(v, 60)
	entardecer(v)
	conferir(v.lareira.frias.is_empty() and v.lareira.no_frio() == 0, "Voltou a madeira, ninguém no frio")
	await fim(v)

func dois_armazens() -> void:
	var v = await ilha(28)
	var casas := espalhar(v)
	var o := obra(v, "Armazém")
	conferir(not o.is_empty(), "Segundo armazém de pé")
	madeira(v, 20)
	v.armazens.saldo(o.modelo, "madeira").quantidade = 6
	v.armazens.saldo(o.modelo, "madeira").reservado = 2
	entardecer(v, 1)
	# 20 + 4 livres − 12 = 12 pra queimar.
	var recebem := mini(6, casas.size())
	conferir(casas.size() - v.lareira.frias.size() == recebem and v.armazens.total("madeira") == 26 - recebem * 2, "Os armazéns somam, sem tocar no que uma obra já reservou")
	conferir(v.armazens.saldo(o.modelo, "madeira").quantidade >= 2, "O reservado do pequeno continua lá")
	await fim(v)

func sem_armazem() -> void:
	var v = await ilha(24)
	var casas := espalhar(v)
	entardecer(v, 1)
	var p: Node3D = Pronta.armazem(v)
	v.construcao.demolicao.demolir({predio = p, obra = v.construcao.obra_do(p) if v.construcao.has_method("obra_do") else v.construcao.historico.filter(func(o): return o.modelo == p)[0]})
	entardecer(v)
	conferir(v.armazens.locais.is_empty() and v.lareira.frias.size() == casas.size(), "Demolir o armazém não livra da lenha: todas no frio")
	await fim(v)

func sono() -> void:
	var v = await ilha(24)
	var casas := espalhar(v)
	madeira(v, Lareira.RESERVA + (casas.size() - 1) * 2)
	entardecer(v, 1)
	var fria: Node3D = casas.filter(v.lareira.fria)[0]
	var gelado = v.rotinas.moradores_da_casa(fria)[0]
	var quente = v.rotinas.moradores_da_casa(casas.filter(func(c): return c != fria)[0])[0]
	v.ciclo.hora = Ciclo.FIM_ENTARDECER + 1
	v.rotinas.noite = true
	for m in [gelado, quente]:
		m.sono.acordar(m)
		m.cansaco = 1000.0
		m.estado = "em_casa"
		m.sono.deitar(m)
	v.ciclo.simulado += 300.0
	conferir(is_equal_approx(v.sono.cansaco(quente), 0.0) and is_equal_approx(v.sono.cansaco(gelado), 350.0), "Uma noite no frio devolve 65%% do cansaço (sobram %.0f de 1000)" % v.sono.cansaco(gelado))
	v.rotinas.noite = false
	for m in [gelado]:
		m.sono.acordar(m)
		m.cansaco = 1000.0
		m.sono.deitar(m)
	v.ciclo.simulado += 300.0
	conferir(is_equal_approx(v.sono.cansaco(gelado), 0.0), "De dia, o frio da noite não conta")
	await fim(v)

func janela() -> void:
	var v = await ilha(24)
	var casas := espalhar(v)
	madeira(v, Lareira.RESERVA + (casas.size() - 1) * 2)
	entardecer(v, 1)
	var fria: Node3D = casas.filter(v.lareira.fria)[0]
	v.ciclo.hora = Ciclo.FIM_ENTARDECER + 20
	andar(v, 60)
	var outra = casas.filter(func(c): return c != fria and v.ceu.acesas.get(c, 0.0) > 0.9)
	conferir(not outra.is_empty() and v.ceu.acesas.get(fria, 0.0) == 0.0, "De noite, casa com lenha acesa e a sem lenha no escuro, com gente dentro")
	madeira(v, 60)
	entardecer(v)
	conferir(v.lareira.voltaram.has(fria) and not v.lareira.fria(fria), "A lenha voltou")
	v.ciclo.hora = Ciclo.FIM_ENTARDECER + 1
	v.ceu.acesas.clear()
	var subindo := [0.0, 0.0]
	for i in 40:
		for m in v.rotinas.moradores:
			m.estado = "em_casa"
		v.ceu.atualizar_janelas(0.1)
		if v.ceu.acesas.get(fria, 0.0) > 0.0 and subindo[0] == 0.0:
			subindo[0] = 0.1 * i
	conferir(v.ceu.acesas.get(fria, 0.0) > 0.3 and v.ceu.acesas.get(fria, 0.0) < 0.7, "Em 4 s a janela dela ainda está pela metade (%.2f)" % v.ceu.acesas.get(fria, 0.0))
	conferir(v.ceu.acesas.get(outra[0], 0.0) == 1.0, "A das outras já acendeu")
	await fim(v)

func telas() -> void:
	var v = await ilha(24)
	var casas := espalhar(v)
	var p: Node3D = Pronta.armazem(v)
	v.ciclo.dias = 1
	v.ciclo.hora = Ciclo.FIM_AMANHECER + 10
	var linha: String = tr("SALDO_LENHA") % (casas.size() * 2)
	conferir(v.armazens.dica(p, Vector2.ZERO, 1.0).ends_with("\n" + linha), "Armazém: " + linha)
	var o := obra(v, "Templo", false)
	madeira(v, 5)
	var texto: String = v.armazens.dica(p, Vector2.ZERO, 1.0)
	conferir(texto.count("\n") == 2 and tr("SALDO_FALTAM").left(12) in texto.split("\n")[1] and texto.split("\n")[2] == linha, "Com obra pedindo, são duas linhas: o que falta e a lenha")
	conferir(not o.is_empty(), "Obra de teste")
	madeira(v, Lareira.RESERVA)
	entardecer(v, 1)
	conferir(v.armazens.dica(p, Vector2.ZERO, 1.0).ends_with(tr("SALDO_LENHA_PROXIMA") % (casas.size() * 2)), "Depois do entardecer, a conta é da próxima noite")
	conferir(v.rotinas.texto_ocupacao(casas[0]).contains(tr("CASA_SEM_LENHA")), "Casa no frio: " + v.rotinas.texto_ocupacao(casas[0]))
	var vazia = v.construcao.casas_em_ordem().filter(func(c): return c not in casas)
	conferir(vazia.size() == 1 and not v.rotinas.texto_ocupacao(vazia[0]).contains(tr("CASA_SEM_LENHA")), "Casa vazia não fala de lenha")
	var g = v.oficios.painel
	g.abrir()
	g.conferir_vila(0)
	conferir(g.dados.sem_lenha.get_parent().visible and g.dados.sem_lenha.text == str(casas.size()), "Mural conta as casas no frio (%s)" % g.dados.sem_lenha.text)
	conferir(tr("MURAL_DICA_SEM_LENHA") != "MURAL_DICA_SEM_LENHA", "E explica com a mão parada em cima")
	madeira(v, 60)
	entardecer(v)
	g.conferir_vila(0)
	conferir(not g.dados.sem_lenha.get_parent().visible, "Sem ninguém no frio, a linha some")
	g.fechar()
	await fim(v)

func salvar() -> void:
	var v = await ilha(24)
	var casas := espalhar(v)
	conferir(not Arquivo.capturar(v).cidades[0].has("lareira"), "Antes da primeira lenha, o save não leva nada dela")
	madeira(v, Lareira.RESERVA + 4)
	entardecer(v, 1)
	v.ciclo.hora = Ciclo.FIM_ENTARDECER + 30
	var d := gravar_e_ler(Arquivo.capturar(v))
	conferir(not d.is_empty() and d.cidades[0].lareira.frias.size() == casas.size() - 2, "Save no meio da noite guarda as casas no frio")
	var frias: Array = v.construcao.casas_em_ordem().map(v.lareira.fria)
	var vez: int = v.lareira.vez
	await fim(v)
	var w = await ilha(0)
	Pronta.restaurar(w, d)
	conferir(w.construcao.casas_em_ordem().map(w.lareira.fria) == frias and w.lareira.vez == vez and w.lareira.comecou, "Abre com as mesmas casas no frio e a vez no lugar")
	var antes: int = w.armazens.total("madeira")
	w.ciclo.hora = Ciclo.FIM_DIA + 5
	w.lareira.atualizar()
	conferir(w.armazens.total("madeira") == antes, "E não cobra a mesma noite outra vez")
	await fim(w)
	for estrago in [{paga = "1"}, {vez = -1}, {frias = [-2]}, {frias = 3}]:
		var ruim: Dictionary = d.duplicate(true)
		ruim.cidades[0].lareira.merge(estrago, true)
		conferir(gravar_e_ler(ruim).is_empty(), "Save estragado (%s) não abre" % str(estrago))

func automatico() -> void:
	var v = await ilha(60)
	espalhar(v)
	var a = v.oficios.automatico
	madeira(v, 40)
	var sem: int = a.lenhadores().quer
	v.ciclo.dias = 1
	var com: int = a.lenhadores().quer
	conferir(com >= sem and com > 0 and v.lareira.por_noite() > 0, "O automático soma a lenha da noite na conta dos lenhadores (%d → %d)" % [sem, com])
	await fim(v)

# Um lenhador na última madeira de uma árvore adulta.
func na_ultima(v, m, n: Node3D) -> void:
	v.rotinas.reservas[n] = 1
	m.esperar()
	m.tipo = "madeira"
	m.carga = 0
	m.meta_corte = 10
	m.fonte = n
	m.alvo = n.position
	m.estado = "trabalhar"
	m.tempo = 0.01

func comum(v) -> Node3D:
	return v.mata.arvores().filter(func(n): return n not in v.mata.mudas and Mata.tipo(n) == "pinheiro")[0]

func replantio() -> void:
	var v = await ilha(6)
	v.tutu.espera = 9999.0
	var m = v.rotinas.moradores.filter(func(x): return not x.crianca)[0]
	todos(v, Oficios.LIVRE)
	v.oficios.dar(m, Oficios.LENHADOR)
	var n := comum(v)
	var onde: Vector3 = n.position
	var mudas: int = v.mata.mudas.size()
	na_ultima(v, m, n)
	m.corpo.position = v.solo_em(onde + Vector3(0.6, 0, 0)) # encostado no tronco, como na vila
	v.rotinas.atualizar_morador(m, 0.1, 0.0)
	conferir(m.estado == "plantar" and v.mata.mudas.size() == mudas + 1, "Derrubou a adulta, planta outra")
	var nova = v.mata.mudas.keys().filter(func(x): return x.position.distance_to(onde) < 0.3 and Mata.tipo(x) == "pinheiro") if v.mata.mudas is Dictionary else v.mata.mudas.filter(func(x): return x.position.distance_to(onde) < 0.3 and Mata.tipo(x) == "pinheiro")
	conferir(nova.size() == 1 and v.rotinas.reservas[nova[0]] < 5, "Do mesmo tipo, ali onde caiu, começando do zero")
	conferir(preload("res://gestos.gd").servico(m) == "muda", "E se abaixa pra plantar")
	conferir(m.carga == 1, "Sem largar a madeira que tem")
	for i in 40:
		v.rotinas.atualizar_morador(m, 0.1, 0.0)
	conferir(m.estado != "plantar" and m.carga == 1, "Terminou de plantar, leva a carga (%s)" % m.estado)
	conferir(nova[0] not in v.mata.pra_cortar(v.rotinas.fontes_livres(false)), "Muda ninguém corta")
	# Quem não é lenhador derruba e não planta.
	var livre = v.rotinas.moradores.filter(func(x): return x != m and not x.crianca)[0]
	mudas = v.mata.mudas.size()
	na_ultima(v, livre, comum(v))
	v.rotinas.atualizar_morador(livre, 0.1, 0.0)
	conferir(v.mata.mudas.size() == mudas and livre.estado != "plantar", "Livre não planta")
	# Uma pedra não vira árvore.
	var pedra: Node3D = v.rotinas.reservas.keys().filter(func(x): return x.scene_file_path.ends_with("/pedra.glb"))[0]
	na_ultima(v, m, pedra)
	m.tipo = "pedra"
	v.rotinas.atualizar_morador(m, 0.1, 0.0)
	conferir(v.mata.mudas.size() == mudas, "Pedra que acaba não vira muda")
	await fim(v)

func noite_no_plantio() -> void:
	var v = await ilha(6)
	var m = v.rotinas.moradores.filter(func(x): return not x.crianca)[0]
	v.oficios.dar(m, Oficios.LENHADOR)
	var mudas: int = v.mata.mudas.size()
	na_ultima(v, m, comum(v))
	v.rotinas.atualizar_morador(m, 0.1, 0.0)
	conferir(m.estado == "plantar", "Plantando")
	var d := gravar_e_ler(Arquivo.capturar(v))
	conferir(not d.is_empty(), "Salva no meio do plantio")
	v.ciclo.hora = Ciclo.FIM_ENTARDECER + 1
	andar(v, 90)
	conferir(m.carga == 0 and m.estado in ["em_casa", "praca", "entrar", "voltar"], "Anoiteceu plantando: entrega e vai dormir (%s)" % m.estado)
	conferir(v.mata.mudas.size() == mudas + 1, "E a muda ficou")
	await fim(v)
	var w = await ilha(0)
	Pronta.restaurar(w, d)
	conferir(w.mata.mudas.size() == mudas + 1 and w.rotinas.moradores.any(func(x): return x.carga == 1), "Abre com a muda e a carga dele")
	andar(w, 5)
	conferir(not w.rotinas.moradores.any(func(x): return x.estado == "plantar"), "E ele segue a vida")
	await fim(w)

func livres() -> void:
	var v = await ilha(30)
	todos(v, Oficios.LIVRE)
	Pronta.estoque(v).pedra = 0
	madeira(v, 60)
	var o := obra(v, "Templo", false)
	conferir(not o.is_empty() and v.rotinas.falta_pedreiro(), "Obra pedindo pedra, nenhum mineiro")
	var saidas := []
	var na_pedra := {}
	var juntos := 0
	for i in 2400:
		v._physics_process(DT)
		var agora: Array = v.rotinas.moradores.filter(func(m): return m.oficio == "" and m.tipo == "pedra" and m.fonte in v.rotinas.reservas)
		juntos = maxi(juntos, agora.size())
		for m in agora:
			if not na_pedra.has(m):
				saidas.append(i * DT)
		na_pedra = {}
		for m in agora:
			na_pedra[m] = true
	conferir(juntos == 1 and saidas.size() >= 2, "Livres vão à pedra um por vez (%d idas em 4 min)" % saidas.size())
	var folgas := []
	for i in range(1, saidas.size()):
		folgas.append(saidas[i] - saidas[i - 1])
	conferir(folgas.all(func(f): return f >= 89.0), "Com 90 s entre uma ida e outra")
	# O mineiro não tem essa espera, e levar pra obra a pedra do armazém também não.
	for m in v.rotinas.moradores.filter(func(x): return not x.crianca).slice(0, 4):
		v.oficios.dar(m, Oficios.PEDREIRO)
	var mineiros := 0
	for i in 300:
		v._physics_process(DT)
		mineiros = maxi(mineiros, v.rotinas.moradores.filter(func(m): return m.oficio == Oficios.PEDREIRO and m.tipo == "pedra" and m.fonte in v.rotinas.reservas).size())
	conferir(mineiros >= 3, "Os mineiros vão todos juntos (%d)" % mineiros)
	Pronta.estoque(v).pedra = 40
	v.rotinas.proxima_pedra_rara = v.rotinas.relogio + 9999.0
	var tinha: int = o.entregue.pedra
	andar(v, 90)
	conferir(o.entregue.pedra >= tinha + 4, "Pedra do armazém pra obra não espera (%d → %d)" % [tinha, o.entregue.pedra])
	await fim(v)

func custos() -> void:
	var f := Catalogo.predios()
	conferir(f["Templo"].custo == Vector2i(20, 18) and f[CASA].custo == Vector2i(14, 12) and f["Creche"].custo == Vector2i(12, 6), "Templo 18, Casa de Ofícios 12 e creche 6 de pedra")
	conferir(preload("res://construcao.gd").MELHORIAS.confortavel.custo.y == 6, "Confortável, 6 de pedra")
