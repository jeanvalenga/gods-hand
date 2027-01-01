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
	v.ciclo.hora = 900
	passar(v, 25)
	print("Obra ", o.feito, " / ", o.total, " equipe ", t.equipe, " medo ", v.animo.medo)
	conferir(t.lampiao != null and t.equipe.size() <= 4 and o.feito > 0 and v.deus.alinhamento < a and v.animo.medo > 0, "Turno na obra e medo pelo trabalho")
	conferir(Arquivo.gravar(CAMINHO, Arquivo.capturar(v)), "Grava turno")
	var lido := Arquivo.ler(CAMINHO)
	var w = await ilha(0)
	conferir(not lido.is_empty() and Pronta.restaurar(w, lido) and w.rotinas.turno.equipe == t.equipe and not w.rotinas.turno.obra.is_empty(), "Retoma equipe e obra")
	b.mostrar(o)
	b.lua.pressed.emit()
	var parou: float = o.feito
	passar(v, 20)
	conferir(t.obra.is_empty() and t.lampiao == null and o.feito == parou, "Cancelar apaga a lanterna e para a obra")
	passar(w, 180)
	conferir(w.rotinas.turno.obra.is_empty() and w.rotinas.moradores.any(func(x): return x.dormindo), "Terminou antes do amanhecer")
	await soltar([w,v])
	await medir(900, 4, true)
	if "medir" in OS.get_cmdline_user_args():
		await medir(900, 4, false)
		await medir(1160, 4, true)
		await medir(900, 1, false)
		await medir(900, 1, true)
	quit(0 if sucesso else 1)

func medir(inicio: int, n: int, ligar: bool) -> void:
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
	var sono := 0.0
	var lento := 0.0
	var maior := 0.0
	var obra_dia := 0.0
	for i in 900:
		passar(v, 1)
		for m in equipe:
			if m.estado == "construir":
				obra_dia += r.folego_na_obra(m) * r.ritmo_da_equipe(m.obra)
			# Câmera próxima para exercitar a animação mesmo em headless.
			if i < 120:
				m.postura.atualizar(v, m, 0.1, r.relogio, 4.0)
				maior = maxf(maior, m.postura.bocejo)
			if m.dormindo or m.repouso_turno:
				sono += 1
			else:
				lento += 1.0 - m.vigor
	print("Turno ", inicio, " equipe ", equipe.size(), " ganho ", ganho, " sono e retorno ", sono, " lentidão ", lento, " bocejo ", maior, " trabalho diurno ", obra_dia)
	if ligar and n == 4 and inicio == 900:
		conferir(maior > 0.0, "Construtor boceja de manhã perto da câmera")
	conferir((ganho > 0) == ligar and r.turno.obra.is_empty() and not equipe.any(func(m): return m.repouso_turno), "Sem segunda noite e sem prender a equipe")
	await soltar([v])
