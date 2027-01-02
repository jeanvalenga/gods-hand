extends "res://tests/pedreira_test.gd"

# Pedreira nível 2 (Jean e GPTÉCO, 28 dez; ideia 31): oito vagas e três blocos por viagem, armazém com lugar pra um só, a noite
# e o save no meio do segundo bloco, e a melhoria com gente lá dentro.
# Rodar: godot --headless --path godot --script res://tests/pedreira_2_test.gd [-- nome do caso]
const SABER := "pedreira_2"

func testar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["melhoria", "oito", "patio", "luz", "lugar_pra_um", "anoitecer", "dia", "guardado", "martelo", "conta_do_automatico"]:
		if pedidos.is_empty() or caso in pedidos:
			await call(caso)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func melhorada(v) -> Node3D:
	var n: Node3D = pedreira(v).modelo
	v.deus.conhecimentos.append(SABER)
	melhorar(v, n)
	return n

func melhorar(v, n: Node3D) -> void:
	v.construcao.reformar(n, SABER)
	var o: Dictionary = v.construcao.reforma_de(n)
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)

func mineiros(v, quantos: int) -> Array:
	var gente: Array = v.rotinas.moradores.slice(0, quantos)
	for m in gente:
		v.oficios.dar(m, Oficios.PEDREIRO)
	parados(v)
	return gente

func cortando(v, n: Node3D) -> Array:
	return v.pedreiras.equipe(n).filter(func(m): return m.estado == "trabalhar")

func melhoria() -> void:
	var v = await ilha()
	var c = v.construcao
	var n: Node3D = pedreira(v).modelo
	sem_soltas(v)
	mineiros(v, 4)
	conferir(c.melhorias_de(n).is_empty(), "Sem aprender no Livro, não tem o que melhorar")
	v.deus.essencia = 15
	conferir(v.essencia.aprender(SABER) and v.deus.essencia == 0 and c.melhorias_de(n).size() == 1 and SABER in c.melhorias_de(n), "15 de Essência ensina")
	conferir(v.pedreiras.vagas(n) == 4 and v.pedreiras.blocos(n) == 1, "Antes: quatro vagas e um bloco")
	c.reformar(n, SABER)
	var o: Dictionary = c.reforma_de(n)
	conferir(o.custo == {madeira = 30, pedra = 12}, "Custa 30 de madeira e 12 de pedra (%s)" % str(o.custo))
	conferir(andar(v, 90.0, func(): return cortando(v, n).size() == 4), "Durante a obra, os quatro seguem trabalhando")
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total)
	conferir(v.pedreiras.vagas(n) == 8 and v.pedreiras.blocos(n) == 3 and v.pedreiras.todas_as_vagas() == 8, "Depois: oito vagas e três blocos")
	conferir(v.pedreiras.equipe(n).is_empty() and andar(v, 60.0, func(): return cortando(v, n).size() == 4), "Quem estava lá sai e volta pro lugar novo")
	v.pedreiras.dica(n, Vector2.ZERO, 9.0)
	conferir(v.pedreiras.dica(n, Vector2.ZERO, 9.0) == tr("PEDREIRA_DICA") % [tr("MELHORIA_NOME_PEDREIRA_2"), 4, 8], v.pedreiras.dica(n, Vector2.ZERO, 9.0))
	conferir(c.melhorias_de(n).is_empty(), "Uma vez só")
	await fim(v)

func oito() -> void:
	var v = await ilha(12)
	var n := melhorada(v)
	sem_soltas(v)
	mineiros(v, 10)
	conferir(andar(v, 120.0, func(): return cortando(v, n).size() == 8), "Oito trabalham ao mesmo tempo")
	var postos: Array = v.pedreiras.equipe(n).map(func(m): return m.posto)
	postos.sort()
	conferir(postos == range(8), "Um em cada lugar, e os outros dois ficam de fora")
	conferir(cortando(v, n).all(func(m): return v.rotinas.plano(m.corpo.position).distance_to(v.pedreiras.posto(n, m.posto)) < 0.05), "Cada um no posto do desenho")
	var viagens := {}
	for i in 4200:
		v._physics_process(DT)
		for m in v.rotinas.moradores:
			if m.oficio == Oficios.PEDREIRO and m.estado == "entregar" and m.tipo == "pedra":
				viagens[m] = maxi(viagens.get(m, 0), m.carga)
	conferir(viagens.size() >= 6 and viagens.values().all(func(k): return k == 3), "Toda viagem leva três blocos (%s)" % str(viagens.values()))
	conferir(Pronta.estoque(v).pedra >= 12, "E chegam no armazém (%d)" % Pronta.estoque(v).pedra)
	await fim(v)

# Oito entrando e saindo pela mesma boca, em qualquer giro: ninguém passa por dentro da rocha, das pilhas nem de outro, ninguém trava
# e cada um olha pro corte dele.
func patio() -> void:
	for giro in [0.0, 0.7, 2.4, -1.9]:
		var v = await ilha(8)
		sem_soltas(v)
		var n: Node3D = pedreira(v, true, giro).modelo
		v.deus.conhecimentos.append(SABER)
		melhorar(v, n)
		mineiros(v, 8)
		var batidas := {}
		var juntos := {perto = INF, passos = 0}
		var torto := {}
		var saidas := {}
		var saiu := func(): return saidas.size() == 8 and saidas.values().min() >= 2
		var antes := {}
		var deu := andar(v, 400.0, func():
			var la := []
			for m in v.rotinas.moradores:
				var dentro: bool = v.pedreiras.dentro(m.corpo.position) == n
				if antes.get(m, false) and not dentro and m.carga > 0:
					saidas[m] = saidas.get(m, 0) + 1
				antes[m] = dentro
				if not dentro:
					continue
				var l := v.pedreiras.no_patio(n, m.corpo.position) as Vector2
				if Modelo.solido(n, l, 0.08):
					batidas[m] = l
				la.append(l)
				if m.estado == "trabalhar" and m.fonte == n:
					if m.tempo > v.pedreiras.segundos(n) - 1.5 and m.tempo < v.pedreiras.segundos(n) - 1.0:
						var olha: Vector2 = Modelo.nivel(n).postos[m.posto].olha
						var frente: Vector3 = n.global_transform.basis * Vector3(olha.x, 0, olha.y)
						if absf(angle_difference(m.direcao_final, atan2(frente.x, frente.z))) > 0.05:
							torto[m.posto] = true
						m.tempo = 2.0
			for i in la.size():
				for j in i:
					var d: float = la[i].distance_to(la[j])
					juntos.perto = minf(juntos.perto, d)
					juntos.passos += int(d < 0.3)
			return saiu.call())
		conferir(deu and batidas.is_empty(), "Giro %.1f: os oito entram e saem com os blocos duas vezes sem atravessar pedra %s %s" % [giro, saidas.values(), batidas.values()])
		conferir(torto.is_empty(), "Cada um de frente pro corte dele")
		print("   mais perto %.2f m, %.1f s com dois a menos de 0,3 m" % [juntos.perto, juntos.passos * DT])
		await fim(v)

func luz() -> void:
	var v = await ilha()
	var n := melhorada(v)
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 20
	andar(v, 5.0)
	var malha: Mesh = v.ceu.modelo_da_casa(n).mesh
	conferir(v.ceu.acesas.get(n, 0.0) > 0.9 and v.ceu.janelas.has(malha) and v.ceu.janelas[malha] != null and v.ceu.janelas[malha].no.multimesh.visible_instance_count == 1, "De noite os lampiões acendem")
	v.ciclo.hora = v.ciclo.FIM_AMANHECER + 60
	andar(v, 5.0)
	conferir(v.ceu.acesas.get(n, 0.0) < 0.01, "De dia, apagados")
	await fim(v)

func lugar_pra_um() -> void:
	var v = await ilha()
	var n := melhorada(v)
	sem_soltas(v)
	Pronta.estoque(v).pedra = 49
	var gente := mineiros(v, 3)
	andar(v, 60.0)
	conferir(v.pedreiras.equipe(n).size() == 1 and v.pedreiras.equipe(n)[0].blocos == 1, "Com lugar pra um bloco, vai um mineiro buscar um")
	andar(v, 200.0)
	conferir(Pronta.estoque(v).pedra == 50 and gente.all(func(m): return m.carga == 0) and v.lenha.pilhas.is_empty(), "Enche certinho, sem sobra no chão (%d)" % Pronta.estoque(v).pedra)
	# Quatro lugares: um vai buscar três, outro um.
	Pronta.estoque(v).pedra = 46
	parados(v)
	andar(v, 60.0)
	var quer: Array = v.pedreiras.equipe(n).map(func(m): return m.blocos)
	quer.sort()
	conferir(quer == [1, 3], "Com quatro lugares, saem um de três e um de um %s" % str(quer))
	var tres = v.pedreiras.equipe(n).filter(func(m): return m.blocos == 3)[0]
	conferir(andar(v, 200.0, func(): return tres.carga == 1), "Primeiro bloco pronto, segue pro segundo")
	conferir(tres.fonte == n and tres.estado == "trabalhar", "Sem sair do lugar")
	# O armazém quase enche com ele cortando: sai com dois, que é o que cabe, e nada sobra no chão.
	for m in gente:
		if m != tres:
			m.carga = 0
			m.esperar()
	Pronta.estoque(v).pedra = 48
	conferir(andar(v, 200.0, func(): return tres.fonte == null) and tres.carga == 2, "Com lugar pra dois, sai com dois (%d)" % tres.carga)
	andar(v, 90.0)
	conferir(Pronta.estoque(v).pedra == 50 and gente.all(func(m): return m.carga == 0 or m.tipo != "pedra") and v.lenha.pilhas.is_empty(), "E enche certinho outra vez (%d)" % Pronta.estoque(v).pedra)
	await fim(v)

func anoitecer() -> void:
	var v = await ilha()
	var n := melhorada(v)
	sem_soltas(v)
	var m = mineiros(v, 1)[0]
	conferir(andar(v, 250.0, func(): return m.carga == 1), "Um bloco nas costas, cortando o segundo")
	andar(v, 30.0)
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 1
	andar(v, 90.0)
	conferir(m.fonte == null and m.carga == 0 and Pronta.estoque(v).pedra == 1, "Anoiteceu: entrega o que tem (%d) e vai dormir (%s)" % [Pronta.estoque(v).pedra, m.estado])
	await fim(v)

# O alvo do Jean (1 jan): uns 70 por dia, cheia. Com a vila vivendo, quem mede é pedreira_sim.
func dia() -> void:
	var v = await ilha(9)
	var n := melhorada(v)
	sem_soltas(v)
	mineiros(v, 9)
	v.ciclo.hora = 0.0
	var tirou := 0
	for i in 12:
		andar(v, 100.0)
		tirou += Pronta.estoque(v).pedra
		Pronta.estoque(v).pedra = 0
	conferir(tirou >= 60 and tirou <= 80, "Num dia, com oito: %d pedras" % tirou)
	await fim(v)

func guardado() -> void:
	var v = await ilha()
	var n := melhorada(v)
	sem_soltas(v)
	mineiros(v, 6)
	conferir(andar(v, 250.0, func(): return v.pedreiras.equipe(n).size() == 6 and v.pedreiras.equipe(n).all(func(m): return m.carga == 1)), "Seis no segundo bloco")
	andar(v, 20.0)
	var d := gravar_e_ler(Arquivo.capturar(v))
	conferir(not d.is_empty(), "Grava no meio do segundo bloco")
	var w = await ilha(3)
	conferir(Pronta.restaurar(w, d) and w.pedreiras.locais.size() == 1, "Volta")
	var dela: Node3D = w.pedreiras.locais.keys()[0]
	conferir(w.pedreiras.vagas(dela) == 8 and w.construcao.nome_do_predio(dela) == tr("MELHORIA_NOME_PEDREIRA_2"), "Continua no nível 2")
	conferir(range(6).all(func(i):
		var a = v.rotinas.moradores[i]
		var b = w.rotinas.moradores[i]
		return b.estado == "trabalhar" and b.fonte == dela and b.posto == a.posto and b.carga == 1 and b.blocos == 3 and is_equal_approx(b.tempo, a.tempo)), "Cada um no posto, com um bloco nas costas e o segundo pela metade")
	conferir(andar(w, 350.0, func(): return Pronta.estoque(w).pedra >= 18), "E entregam os dezoito (%d)" % Pronta.estoque(w).pedra)
	await fim(w)
	# Posto que o nível 1 não tem: abre, e a pessoa procura serviço.
	var e := d.duplicate(true)
	for o in Arquivo.cidade_do_jogador(e).obras:
		o.erase("nivel")
	e = gravar_e_ler(e)
	w = await ilha(3)
	conferir(not e.is_empty() and Pronta.restaurar(w, e) and w.pedreiras.equipe(w.pedreiras.locais.keys()[0]).size() == 4, "Sem o nível no save, só os quatro primeiros ficam")
	await fim(w)
	e = d.duplicate(true)
	for o in Arquivo.cidade_do_jogador(e).obras:
		if o.has("nivel"):
			o.direto = true
	conferir(gravar_e_ler(e).is_empty(), "Recusa Pedreira que já nasceu melhorada")
	for ruim in [{blocos = 0}, {blocos = "a"}, {blocos = 50}]:
		e = d.duplicate(true)
		Arquivo.cidade_do_jogador(e).pessoas[0].bloco.merge(ruim, true)
		conferir(gravar_e_ler(e).is_empty(), "Recusa bloco %s" % [ruim])
	await fim(v)

func martelo() -> void:
	for pronta in [false, true]:
		var v = await ilha()
		var o := pedreira(v)
		var n: Node3D = o.modelo
		v.deus.conhecimentos.append(SABER)
		sem_soltas(v)
		mineiros(v, 8)
		v.construcao.reformar(n, SABER)
		var r: Dictionary = v.construcao.reforma_de(n)
		r.entregue = r.custo.duplicate()
		v.construcao.trabalhar(r, r.total * (1.0 if pronta else 0.5))
		andar(v, 60.0)
		conferir(not cortando(v, n).is_empty(), "Gente cortando")
		var volta: Dictionary = v.construcao.demolicao.demolir({predio = n, obra = o})
		print("   devolve ", volta)
		conferir(volta.madeira >= 25 and volta.pedra >= 6, "Demolir %s devolve pelo menos metade da Pedreira e da melhoria" % ("pronta" if pronta else "no meio"))
		andar(v, 5.0)
		conferir(v.pedreiras.locais.is_empty() and v.rotinas.moradores.all(func(m): return m.fonte != n and m.pedreira == null), "E solta todo mundo")
		await fim(v)

func conta_do_automatico() -> void:
	var v = await ilha()
	var n := melhorada(v)
	sem_soltas(v)
	Pronta.estoque(v).pedra = 0
	conferir(v.oficios.automatico.mineiros().vagas == 9, "O automático conta as oito vagas, e mais um de fora (%d)" % v.oficios.automatico.mineiros().vagas)
	conferir(is_instance_valid(n), "De pé")
	await fim(v)
