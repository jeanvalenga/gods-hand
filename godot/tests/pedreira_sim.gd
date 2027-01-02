extends "res://tests/pedreira_2_test.gd"
# Quanto a Pedreira cheia rende por dia de jogo, com a vila vivendo de verdade: come, dorme, anda da pedreira ao armazém.
# GENTE pessoas, quatro mineiros a mais que as vagas (se um morre, ela segue cheia), nenhuma pedra solta, e o que chega no armazém sai na hora, que nunca enche.
# O primeiro dia é de aquecimento e não conta.
# NIVEL=1|2 SEMENTE=17 DIAS=3 LONGE=25 GENTE=30 SEGUNDOS=120 godot --headless --path godot --script res://tests/pedreira_sim.gd

func numero(nome: String, padrao: float) -> float:
	return float(OS.get_environment(nome)) if OS.has_environment(nome) else padrao

func testar() -> void:
	var nivel := int(numero("NIVEL", 1))
	var v = await ilha(int(numero("GENTE", 30)))
	seed(int(numero("SEMENTE", 17)))
	v.celeiros.consumindo = true
	sem_soltas(v)
	var n := longe_do_armazem(v, numero("LONGE", 25))
	if nivel == 2:
		v.deus.conhecimentos.append(SABER)
		melhorar(v, n)
	if OS.has_environment("SEGUNDOS"):
		v.pedreiras.SEGUNDOS[n.get_meta("nivel", "")] = numero("SEGUNDOS", 120)
	mineiros(v, v.pedreiras.vagas(n) + 4)
	v.ciclo.hora = 0.0
	var dias := []
	for dia in int(numero("DIAS", 3)) + 1:
		var tirou := 0
		for i in int(v.ciclo.DURACAO / 10.0):
			andar(v, 10.0)
			tirou += Pronta.estoque(v).pedra
			Pronta.estoque(v).pedra = 0
			for local in v.celeiros.locais.values():
				local.quantidade = maxi(local.quantidade, 60)
		if dia > 0:
			dias.append(tirou)
	print("PEDREIRA ", JSON.stringify({nivel = nivel, segundos = v.pedreiras.segundos(n), semente = numero("SEMENTE", 17), longe = snappedf(n.position.distance_to(Pronta.armazem(v).position), 0.1),
		dias = dias, media = snappedf(dias.reduce(func(a, b): return a + b, 0) / float(dias.size()), 0.1), donos = v.pedreiras.fixos(n).size(), mineiros = v.rotinas.moradores.filter(func(m): return m.oficio == Oficios.PEDREIRO).size(), idosos = v.rotinas.moradores.filter(func(m): return m.idoso).size(), gente = v.rotinas.moradores.size()}))
	quit()

func longe_do_armazem(v, metros: float) -> Node3D:
	v.deus.conhecimentos.append("pedreira")
	var c = v.construcao
	c.selecionar(TIPO)
	for raio in range(int(metros), 110, 2):
		for i in 24:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.local_livre:
				c.confirmar()
				c.cancelar()
				var o: Dictionary = c.obras.back()
				o.entregue = o.custo.duplicate()
				c.trabalhar(o, o.total)
				return o.modelo
	return null
