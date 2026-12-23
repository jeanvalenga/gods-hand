extends SceneTree

# Jean, 22 dez (save da casa parada): casas giradas em volta fechavam um pedaço de chão sem saída. A obra com
# o posto ali nunca era construída e quem morava com a porta ali dormia em pé na rua. Agora a obra anda, todo
# mundo entra em casa de noite, e demolir reabre o caminho.
# Rodar: godot --headless --fixed-fps 60 --path godot --script res://tests/bolsao_test.gd

var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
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
	v.mapa = 2
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	var c = v.construcao
	var r = v.rotinas
	r.preparar_mapa()
	v.realocar_fontes()
	v.cidade.estoque.madeira = 100
	v.cidade.estoque.pedra = 50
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
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
