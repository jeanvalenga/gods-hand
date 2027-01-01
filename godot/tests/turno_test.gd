extends "res://tests/sono_test.gd"

func testar() -> void:
	var v = await ilha()
	var r = v.rotinas
	for pessoa in r.moradores.slice(0, 4):
		v.oficios.dar(pessoa, Oficios.CONSTRUTOR)
	var t = r.turno
	var o := erguer(v, "Templo")
	conferir(not o.is_empty(), "Obra na ilha")
	if o.is_empty():
		quit(1)
		return
	o.entregue = o.custo.duplicate()
	var m = r.moradores.filter(func(a): return r.construtor(a))[0]
	conferir(t.apto(m), "Construtor adulto")
	for chave in ["crianca", "idoso", "gravida_ate"]:
		var antes = m.get(chave)
		m.set(chave, 15.0 if chave == "gravida_ate" else true)
		conferir(not t.apto(m), "Nunca convoca " + chave)
		m.set(chave, antes)
	var a: int = v.deus.alinhamento
	var b = v.botoes_da_obra
	b.mostrar(o)
	b.lua.pressed.emit()
	conferir(t.nesta(o) and v.deus.alinhamento == a and v.animo.medo == 0, "Clicar não assusta nem pesa")
	t.encerrar()
	conferir(not t.usada(), "Cancelar antes do trabalho devolve a ordem")
	t.marcar(o)
	v.ciclo.hora = 900
	passar(v, 25)
	print("Obra ", o.feito, " / ", o.total, " equipe ", t.equipe, " medo ", v.animo.medo)
	conferir(t.lampiao != null and t.equipe.size() <= 4 and o.feito > 0 and v.deus.alinhamento < a and v.animo.medo > 0, "Turno na obra e medo pelo trabalho")
	conferir(Arquivo.gravar(CAMINHO, Arquivo.capturar(v)), "Grava turno")
	var lido := Arquivo.ler(CAMINHO)
	var w = await ilha(0)
	conferir(not lido.is_empty() and Pronta.restaurar(w, lido) and w.rotinas.turno.equipe == t.equipe and not w.rotinas.turno.obra.is_empty(), "Retoma equipe e obra")
	var deve := false
	for i in r.moradores.size():
		var pessoa = r.moradores[i]
		deve = deve or pessoa.divida_turno > 0
		conferir(pessoa.divida_turno == w.rotinas.moradores[i].divida_turno, "Dívida individual restaurada")
	conferir(deve, "O turno registra tempo de repouso")
	b.mostrar(o)
	b.lua.pressed.emit()
	b.mostrar(o)
	t.marcar(o)
	conferir(t.usada() and b.lua.disabled and t.obra.is_empty(), "Cancelar depois de trabalhar não devolve a lua")
	conferir(w.rotinas.turno.usada(), "Save no meio mantém a ordem consumida")
	conferir(Arquivo.gravar(CAMINHO, Arquivo.capturar(v)), "Grava após cancelar")
	var x = await ilha(0)
	conferir(Pronta.restaurar(x, Arquivo.ler(CAMINHO)) and x.rotinas.turno.usada() and x.rotinas.turno.obra.is_empty(), "Sem obra marcada, a trava ainda volta do save")
	await soltar([x])
	var parou: float = o.feito
	passar(v, 20)
	conferir(t.obra.is_empty() and t.lampiao == null and o.feito == parou, "Cancelar apaga a lanterna e para a obra")
	passar(w, 180)
	conferir(w.rotinas.turno.obra.is_empty() and w.rotinas.moradores.any(func(x): return x.dormindo), "Terminou antes do amanhecer")
	conferir(w.rotinas.turno.usada(), "Acabou a obra, a noite continua usada")
	w.ciclo.hora = 1199.0
	passar(w, 2)
	conferir(not w.rotinas.turno.usada(), "Amanheceu, outra ordem disponível")
	# O descanso normal e o do turno correm em paralelo.
	r.noite = false
	m.esperar()
	r.descansar_na_praca(m)
	acordado(m, 900.0)
	v.sono.deitar(m)
	m.exausto = true
	m.divida_turno = 30.0
	v.ciclo.simulado += 30.0
	v.sono.pagar_turno(m, 30.0)
	conferir(not m.repouso_turno and m.exausto and m.dormindo, "Exaustão maior continua sem somar os dois prazos")
	v.ciclo.simulado += 30.0
	v.sono.conferir(m)
	conferir(not m.recolhido and not m.dormindo, "Levanta ao cumprir o maior prazo")
	# Um minuto efetivo por pessoa. Sem avançar o ciclo, não há decaimento do medo.
	var antes_mal: int = v.deus.alinhamento
	var antes_medo: float = v.animo.medo
	t.registrar(m, 60.0)
	conferir(v.deus.alinhamento == antes_mal - 30 and is_equal_approx(v.animo.medo, antes_medo + 3.0), "Um minuto de trabalho dá 0,30 ponto de maldade e 3 de medo")
	await soltar([w,v])
	if "medir" in OS.get_cmdline_user_args():
		for n in [4, 1]:
			var base := await medir(900, n, false)
			for inicio in [900, 1160]:
				var com := await medir(inicio, n, true)
				var perda: float = com.perda - base.perda
				var percentual: float = 100.0 * perda / com.ganho
				conferir(percentual >= 40 and percentual <= 60, "Equipe %d, início %d, ganho %.2f, perda %.2f (%.1f%%)" % [n, inicio, com.ganho, perda, percentual])
	else:
		await medir(900, 4, true)
	quit(0 if sucesso else 1)

func medir(inicio: int, n: int, ligar: bool) -> Dictionary:
	var v = await ilha()
	var r = v.rotinas
	for pessoa in r.moradores.slice(0, n):
		v.oficios.dar(pessoa, Oficios.CONSTRUTOR)
	var o := erguer(v, "Templo")
	o.entregue = o.custo.duplicate()
	v.ciclo.hora = 900
	var equipe: Array = r.moradores.filter(func(m): return r.construtor(m))
	for m in equipe:
		acordado(m, 900)
	passar(v, inicio - 900)
	if ligar:
		r.turno.marcar(o)
	passar(v, 1200 - inicio)
	var ganho: float = o.feito
	var divida := 0.0
	for pessoa in equipe:
		divida += pessoa.divida_turno
	var sono := 0.0
	var lento := 0.0
	var maior := 0.0
	var obra_dia := 0.0
	for i in 9000:
		passar(v, 0.1)
		for m in equipe:
			if m.estado == "construir":
				obra_dia += 0.1 * r.folego_na_obra(m) * r.ritmo_da_equipe(m.obra)
			# Câmera próxima para exercitar a animação mesmo em headless.
			if i < 1200:
				m.postura.atualizar(v, m, 0.1, r.relogio, 4.0)
				maior = maxf(maior, m.postura.bocejo)
			if m.dormindo or m.repouso_turno:
				sono += 0.1
			else:
				lento += 0.1 * (1.0 - m.vigor)
	print("Turno ", inicio, " equipe ", equipe.size(), " ganho ", ganho, " dívida ", divida, " sono e retorno ", sono, " lentidão ", lento, " bocejo ", maior, " trabalho diurno ", obra_dia)
	if ligar and n == 4 and inicio == 900:
		conferir(maior > 0.0, "Construtor boceja de manhã perto da câmera")
	conferir((ganho > 0) == ligar and r.turno.obra.is_empty() and not equipe.any(func(m): return m.repouso_turno), "Sem segunda noite e sem prender a equipe")
	await soltar([v])
	return {ganho=ganho, perda=sono + lento}
