extends SceneTree

# Jean, 22 dez (save da casa parada): casas giradas em volta fechavam um pedaço de chão sem saída. A obra com
# o posto ali nunca era construída e quem morava com a porta ali dormia em pé na rua. Agora a obra anda, todo
# mundo entra em casa de noite, e demolir reabre o caminho.
# Rodar: godot --headless --fixed-fps 60 --path godot --script res://tests/bolsao_test.gd

const Pronta = preload("res://vila_pronta.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://alcance.gd").livre = true # Aqui se constrói e se pega em qualquer canto da ilha.
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func casa(v, q: Vector2, giro: float) -> Dictionary:
	var c = v.construcao
	c.selecionar("Casa")
	c.giro_manual = true
	c.angulo = giro
	c.atualizar(v.solo_em(Vector3(q.x, 0, q.y)))
	var o := {}
	if c.local_livre:
		c.confirmar()
		o = c.obras.back()
	c.cancelar()
	return o

func testar() -> void:
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	var c = v.construcao
	var r = v.rotinas
	r.preparar_mapa()
	v.realocar_fontes()
	Pronta.estoque(v).madeira = 100
	Pronta.estoque(v).pedra = 50
	# Um quarteirão de casas quase coladas, 5 × 5. As de fora prontas, as do meio em obra.
	var centro := Vector2.ZERO
	c.selecionar("Casa")
	c.giro_manual = true
	c.angulo = 0.0
	for k in 300:
		centro = Vector2(5, 22) + Vector2.from_angle(k * 2.4) * (24 + k * 0.12)
		var cabe := true
		for i in 25:
			var solo = v.solo_em(Vector3(centro.x + (i % 5 - 2) * 3.25, 0, centro.y + (i / 5 - 2) * 3.25))
			cabe = cabe and solo != null
			if cabe:
				c.atualizar(solo)
				cabe = c.local_livre
			if not cabe:
				break
		if cabe:
			break
	c.cancelar()
	var prontas := []
	var obras := []
	for i in range(-2, 3):
		for j in range(-2, 3):
			var o := casa(v, centro + Vector2(i, j) * 3.25, 0.0)
			if o.is_empty():
				continue
			if maxi(absi(i), absi(j)) == 2:
				o.entregue = o.custo.duplicate()
				c.trabalhar(o, o.total)
				prontas.append(o)
			else:
				obras.append(o)
	conferir(prontas.size() >= 12 and obras.size() >= 6, "Quarteirão fechado montado (%d prontas, %d em obra)" % [prontas.size(), obras.size()])
	conferir(obras.all(func(o): return range(3).all(func(k): return r.celula_acessivel(r.perto(r.plano(r.posto_de_obra(o, k)))))), "Todo posto de obra cai numa célula com caminho até a praça")
	var casas: Array = c.casas_em_ordem()
	for i in range(r.moradores.size(), 40):
		var m = r.nascer(casas[(casas.size() - 1 - i) % casas.size()])
		var q: Vector2i = r.perto(Vector2(5, 22) + Vector2.from_angle(i * 2.4) * sqrt(i) * 2.1)
		m.corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
		m.tempo = randf() * 3
	v.set_physics_process(true)
	var comeco: float = v.ciclo.simulado
	while v.ciclo.simulado - comeco < 280 and obras.any(func(o): return o in c.obras) and not v.ciclo.noite():
		await physics_frame
	conferir(not obras.any(func(o): return o in c.obras), "As casas do meio ficam prontas no mesmo dia (%d s)" % (v.ciclo.simulado - comeco))
	# Noite: todos em casa.
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 5.0
	comeco = v.ciclo.simulado
	while v.ciclo.simulado - comeco < 170 and r.moradores.any(func(m): return m.estado != "em_casa"):
		await physics_frame
	var fora: Array = r.moradores.filter(func(m): return m.estado != "em_casa")
	conferir(fora.is_empty(), "De noite todo mundo com casa entra (%d fora depois de %d s)" % [fora.size(), v.ciclo.simulado - comeco])
	# Demolir o quarteirão devolve o chão: nenhum bolsão sobra ocupado.
	for o in prontas + obras:
		c.demolicao.demolir({predio = o.modelo, obra = o})
	var presas := 0
	for x in range(-8, 9):
		for z in range(-8, 9):
			var q := Vector2i((centro + Vector2(x, z)).round())
			presas += int(r.mapa.is_point_solid(q) and not v.fixos.any(func(f): return f.grow(1.0).has_point(q)))
	conferir(presas == 0, "Demolir reabre o chão (%d células presas)" % presas)
	v.queue_free()
	await process_frame
	await testar_armazem_e_celeiro_cercados()
	await testar_vila_do_jean()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func ilha():
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.realocar_fontes()
	return v

func pronta(v, tipo: String, q: Vector2, giro: float, feita := true) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	c.giro_manual = true
	c.angulo = giro
	c.atualizar(v.solo_em(Vector3(q.x, 0, q.y)))
	var o := {}
	if c.local_livre:
		c.confirmar()
		o = c.obras.back()
		if feita:
			o.entregue = o.custo.duplicate()
			c.trabalhar(o, o.total)
	c.cancelar()
	return o

# Armazém e celeiro girados, no meio de casas que fecham tudo em volta: a obra anda e a entrega chega.
func testar_armazem_e_celeiro_cercados() -> void:
	var v = await ilha()
	var c = v.construcao
	var r = v.rotinas
	Pronta.estoque(v).madeira = 100
	Pronta.estoque(v).pedra = 50
	for tipo in ["Armazém", "Celeiro", "Santuário", "Totem"]:
		var o := {}
		var centro := Vector2.ZERO
		var em_volta := []
		for k in range(0, 160):
			centro = Vector2(5, 22) + Vector2.from_angle(k * 2.4) * (26 + k * 0.12)
			if v.solo_em(Vector3(centro.x, 0, centro.y)) == null:
				continue
			o = pronta(v, tipo, centro, 0.55, false)
			if o.is_empty():
				continue
			em_volta = []
			# Quatro lados de casas giradas como ele, a meio metro, e a segunda fileira tapando os vãos.
			var meia: float = c.fichas[tipo].raio_mundo()
			for fileira in 2:
				var longe := meia * (absf(cos(0.55)) + absf(sin(0.55))) + 2.4 + fileira * 3.7
				for lado in 4:
					for i in range(-3 - fileira, 4 + fileira):
						var onde := centro + Vector2(longe, i * 2.35 + fileira * 1.2).rotated(TAU * lado / 4)
						var casinha := pronta(v, "Casa", onde, 0.0)
						if not casinha.is_empty():
							em_volta.append(casinha)
			if range(3).any(func(i): return Vector2(r.perto(r.plano(r.posto_de_obra(o, i)))).distance_to(r.plano(r.posto_de_obra(o, i))) > 2.0):
				break
			for casinha in em_volta:
				c.demolicao.demolir({predio = casinha.modelo, obra = casinha})
			c.demolicao.demolir({predio = o.modelo, obra = o})
			o = {}
		if o.is_empty():
			conferir(false, "%s: montar o cerco" % tipo)
			continue
		var todos: bool = range(c.fichas[tipo].construtores).all(func(i):
			var posto: Vector3 = r.posto_de_obra(o, i)
			return r.celula_acessivel(r.perto(r.plano(posto))) and not v.suprimentos.fonte(posto, "madeira", 1).is_empty())
		conferir(todos, "%s girado e cercado: todo posto da obra tem caminho e material" % tipo)
		o.entregue = o.custo.duplicate()
		c.trabalhar(o, o.total)
		var ao_lado: Vector2 = v.cidade.praca.lugar(0.0, 6.0) # do lado da árvore
		var da_praca: Vector3 = v.solo_em(Vector3(ao_lado.x, 0, ao_lado.y))
		if tipo == "Armazém":
			var caminho: PackedVector2Array = r.calcular_rota(da_praca, o.modelo.position, "entregar", 0)
			conferir(not caminho.is_empty() and caminho[-1].distance_to(centro) <= 10.0, "Armazém cercado recebe entrega")
		elif tipo == "Celeiro":
			conferir(v.celeiros.acesso(o.modelo) != v.celeiros.SEM_ACESSO, "Celeiro cercado recebe entrega")
		for casinha in em_volta:
			c.demolicao.demolir({predio = casinha.modelo, obra = casinha})
	v.queue_free()
	await process_frame

# A vila do Jean de 22 dez, na ordem em que ele construiu: ruas com casas dos dois lados pelo ímã. A casa 22
# (a única em obra) ficou o dia inteiro parada, com aldeões presos do lado dela.
const VILA := [[24.66, 17.13, -2.592], [25.27, 7.61, 0.55], [29.35, 14.26, -2.592], [34.04, 11.39, -2.592], [29.96, 4.73, 0.55],
	[8.68, 3.69, 0.55], [13.37, 0.82, 0.55], [18.06, -2.06, 0.55], [22.75, -4.93, 0.55], [27.44, -7.81, 0.55], [32.13, -10.68, 0.55],
	[36.93, -13.36, 0.504], [43.5, -13.18, -0.684], [46.86, -8.76, -1.06], [49.1, -3.56, -1.413], [47.38, 1.6, -2.256],
	[42.82, 4.69, -2.592], [36.68, 1.93, 0.55], [11.89, 8.25, -2.592], [16.58, 5.38, -2.592], [21.27, 2.5, -2.592],
	[25.96, -0.37, -2.592], [30.65, -3.25, -2.592], [35.34, -6.12, -2.592], [40.78, -8.22, 2.457], [41.36, -0.95, 0.55]]
const PARADA := 21

func testar_vila_do_jean() -> void:
	seed(3)
	var v = await ilha()
	var c = v.construcao
	var r = v.rotinas
	Pronta.estoque(v).madeira = 100
	var parada := {}
	var feitas := 0
	for i in VILA.size():
		var ponto := Vector2(VILA[i][0], VILA[i][1])
		# Direto no lugar, sem o ímã e sem conferir ruas: só importa o desenho dos lotes.
		c.restaurar({tipo = "Casa", transform = Transform3D(Basis(Vector3.UP, VILA[i][2]).scaled(Vector3.ONE * preload("res://escala.gd").CASA), v.solo_em(Vector3(ponto.x, 0, ponto.y))),
			lote = Rect2(ponto - Vector2.ONE * 1.805, Vector2.ONE * 3.61), feito = 0.0, total = c.fichas.Casa.trabalho, entregue = {madeira = 0, pedra = 0}})
		var o: Dictionary = c.historico.back()
		if i == PARADA:
			parada = o
		else:
			o.entregue = o.custo.duplicate()
			c.trabalhar(o, o.total)
			feitas += 1
	var casas: Array = c.casas_em_ordem()
	for i in range(r.moradores.size(), 60):
		var m = r.nascer(casas[(casas.size() - 1 - i % casas.size())])
		var q: Vector2i = r.perto(Vector2(5, 22) + Vector2.from_angle(i * 2.4) * sqrt(i) * 2.1)
		m.corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
		m.tempo = randf() * 3
	v.set_physics_process(true)
	var comeco: float = v.ciclo.simulado
	while v.ciclo.simulado - comeco < 250 and parada in c.obras and not v.ciclo.noite():
		await physics_frame
	conferir(feitas == VILA.size() - 1 and parada not in c.obras, "Vila do Jean: a casa parada fica pronta (%d s)" % (v.ciclo.simulado - comeco))
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 5.0
	comeco = v.ciclo.simulado
	while v.ciclo.simulado - comeco < 170 and r.moradores.any(func(m): return m.estado != "em_casa"):
		await physics_frame
	var fora: Array = r.moradores.filter(func(m): return m.estado != "em_casa")
	conferir(fora.is_empty(), "Vila do Jean: todo mundo dorme em casa (%d fora depois de %d s)" % [fora.size(), v.ciclo.simulado - comeco])
	v.queue_free()
	await process_frame
