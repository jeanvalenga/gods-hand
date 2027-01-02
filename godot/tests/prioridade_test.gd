extends "res://tests/construtores_test.gd"

# A obra que o jogador põe na frente (Jean e GPTÉCO, 28 dez): clique curto, material e gente primeiro, uma por vez.
# godot --headless --path godot --script res://tests/prioridade_test.gd [-- nome do caso ...]

func executar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	Pronta.com_ruas = true
	for caso in ["clique", "clique_na_estrada", "primeiro", "carregadores", "entrega", "reforma_na_frente", "estrada", "predio_antes_da_rua", "carga_que_saiu", "predio_sem_caminho", "rua_sozinha", "acaba", "sem_caminho", "guardar_no_save", "armazem"]:
		if pedidos.is_empty() or caso in pedidos:
			seed(31)
			await call(caso)
	if falhas == 0:
		print("TUDO OK")
	quit(mini(falhas, 1))

func botao(v, p: Vector2, desce: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = desce
	e.position = p
	v.eventos.append(e)
	v._physics_process(1.0 / 60)

func mirar(v, onde: Vector3) -> Vector2:
	v.alvo = onde
	v.distancia = 24.0
	v.inclinacao = 0.9
	v.atualizar_camera()
	for m in v.rotinas.moradores:
		m.esperar()
		m.corpo.position = v.solo_em(v.centro_da_praca()) 
		m.corpo.hide()
	return v.camera.unproject_position(onde)

func por(v, tipo: String) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(10, 90, 3):
		for i in 24:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.local_livre:
				c.confirmar()
				c.cancelar()
				return c.obras.back()
	return {}

func por_estrada(v) -> Dictionary:
	var p = v.cidade.praca
	var pontos := PackedVector2Array()
	for k in 26:
		pontos.append(p.lugar(0.8, p.raio - 0.5 + k))
	v.construcao.restaurar({tipo = "Estrada", piso = "ladrilho", transform = Transform3D(), lote = Rect2(), pontos = pontos, feitos = [0.0, 0.0, 0.0, 0.0, 0.0], pagos = [false, false, false, false, false]})
	return v.construcao.historico.back()

func deixar(v, madeira: int, pedra: int) -> void:
	Pronta.estoque(v).madeira = madeira
	Pronta.estoque(v).pedra = pedra

func clique() -> void:
	var v = await ilha(4)
	var c = v.construcao
	var a := por(v, "Casa")
	var b := por(v, "Casa")
	var p := mirar(v, a.alvo)
	botao(v, p, true)
	botao(v, p, false)
	conferir(is_same(v.botoes_da_obra.obra, a) and v.botoes_da_obra.prioridade.text == tr("PRIORIDADE_POR"), "Clique curto na obra oferece priorizar")
	conferir(c.da_vez().is_empty(), "Sozinho, nada fica na frente")
	v.botoes_da_obra.prioridade.pressed.emit()
	conferir(is_same(c.da_vez(), a) and is_instance_valid(c.bandeira) and v.botoes_da_obra.obra.is_empty(), "O botão põe a bandeira e some")
	conferir(c.bandeira.has_node("Mastro") and c.bandeira.get_node("Pano").material_override.get_shader_parameter("pano") != null, "O tecido recebe a textura do GLB")
	p = mirar(v, b.alvo)
	botao(v, p, true)
	botao(v, p, false)
	v.botoes_da_obra.prioridade.pressed.emit()
	await process_frame
	conferir(is_same(c.da_vez(), b) and v.find_children("Bandeira*", "Node3D", false, false).size() == 1, "Priorizar outra tira a anterior")
	botao(v, p, true)
	botao(v, p, false)
	conferir(v.botoes_da_obra.prioridade.text == tr("PRIORIDADE_TIRAR"), "Nela, o botão tira")
	v.botoes_da_obra.prioridade.pressed.emit()
	conferir(c.da_vez().is_empty() and c.bandeira == null, "E tira")
	botao(v, p, true)
	for i in 30:
		v._physics_process(1.0 / 60)
	conferir(c.tipo == "Casa" and v.botoes_da_obra.obra.is_empty(), "Segurar continua copiando a obra")
	botao(v, p, false)
	c.cancelar()
	botao(v, p, true)
	var e := InputEventMouseMotion.new()
	e.position = p + Vector2(30, 0)
	e.relative = Vector2(30, 0)
	v.eventos.append(e)
	v._physics_process(1.0 / 60)
	conferir(v.ancora != null and v.botoes_da_obra.obra.is_empty(), "Arrastar continua movendo o mapa")
	botao(v, p + Vector2(30, 0), false)
	await fim(v)

func clique_na_estrada() -> void:
	var v = await ilha(4)
	var c = v.construcao
	var o := por_estrada(v)
	if o not in c.obras:
		conferir(false, "A rua ficou em obra")
		return
	var meio: Vector2 = c.ponto_da_trilha(o.trilha, 0.5)[0]
	var p := mirar(v, v.solo_em(Vector3(meio.x, 0, meio.y)))
	botao(v, p, true)
	botao(v, p, false)
	conferir(is_same(v.botoes_da_obra.obra, o) and c.tipo == "", "Clique curto na estrada em obra oferece priorizar")
	v.botoes_da_obra.prioridade.pressed.emit()
	conferir(is_same(c.da_vez(), o), "E põe")
	botao(v, p, true)
	var e := InputEventMouseMotion.new()
	e.position = p + Vector2(60, 0)
	e.relative = Vector2(60, 0)
	v.eventos.append(e)
	v._physics_process(1.0 / 60)
	botao(v, p + Vector2(60, 0), false)
	conferir(c.tipo == "Estrada" and c.inicio != null and v.botoes_da_obra.obra.is_empty(), "Puxar dela continua fazendo outra rua")
	await fim(v)

# Material pra uma casa só: vai todo pra da bandeira, mesmo pedida por último.
func primeiro() -> void:
	for com in [false, true]:
		var v = await ilha(8)
		for m in v.rotinas.moradores:
			v.oficios.dar(m, "construtor")
		var a := por(v, "Casa")
		var b := por(v, "Casa")
		deixar(v, a.custo.madeira, 0)
		if com:
			v.construcao.priorizar(b)
		andar(v, 100.0)
		var frente := b if com else a
		var outra := a if com else b
		conferir(frente.entregue.madeira == frente.custo.madeira and outra.entregue.madeira == 0, "%s: a %s recebe tudo (%d e %d)" % ["Com bandeira" if com else "Sem", "segunda" if com else "primeira", a.entregue.madeira, b.entregue.madeira])
		await fim(v)

# Vale também pra quem só carrega: sem construtor nenhum, agricultor e mineiro levam primeiro pra da bandeira.
func carregadores() -> void:
	for oficio in ["agricultor", "pedreiro"]:
		var v = await ilha(8)
		for m in v.rotinas.moradores:
			v.oficios.dar(m, oficio)
		var a := por(v, "Casa")
		var b := por(v, "Casa")
		deixar(v, a.custo.madeira, 0)
		v.construcao.priorizar(b)
		andar(v, 100.0)
		conferir(b.entregue.madeira == b.custo.madeira and a.entregue.madeira == 0, "%s levando: a segunda recebe tudo (%d e %d)" % [oficio, a.entregue.madeira, b.entregue.madeira])
		await fim(v)

# Quem já leva material pra outra obra entrega lá.
func entrega() -> void:
	var v = await ilha(6)
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor")
	var a := por(v, "Casa")
	deixar(v, 40, 0)
	var levando := []
	for i in 600:
		v._physics_process(DT)
		levando = v.rotinas.moradores.filter(func(m): return m.frete.get("retirado", false))
		if not levando.is_empty():
			break
	var b := por(v, "Casa")
	v.construcao.priorizar(b)
	var em_a: int = a.entregue.madeira + levando.reduce(func(s, m): return s + m.frete.qtd, 0)
	conferir(not levando.is_empty() and levando.all(func(m): return is_same(m.obra, a)), "Quem está com carga continua na obra dele")
	andar(v, 30.0)
	conferir(a.entregue.madeira >= em_a, "E entrega lá")
	await fim(v)

func reforma_na_frente() -> void:
	var v = await ilha(8)
	var c = v.construcao
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor")
	var casas: Array = c.casas_em_ordem()
	c.reformar(casas[0], "confortavel")
	c.reformar(casas[1], "confortavel")
	var a: Dictionary = c.reforma_de(casas[0])
	var b: Dictionary = c.reforma_de(casas[1])
	v.botoes_da_obra.mostrar_do_predio(casas[1])
	conferir(is_same(v.botoes_da_obra.obra, b), "Clique na casa em reforma oferece priorizar a reforma")
	v.botoes_da_obra.prioridade.pressed.emit()
	deixar(v, 40, 6)
	andar(v, 100.0)
	conferir(b.entregue.pedra == 6 and a.entregue.pedra == 0, "A pedra vai toda pra ela (%d e %d)" % [a.entregue.pedra, b.entregue.pedra])
	await fim(v)

func estrada() -> void:
	var v = await ilha(8)
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor")
	# O Santuário disputa a pedra com a rua e veio antes dela.
	var a := por(v, "Santuário")
	var rua := por_estrada(v)
	var pede: int = rua.trechos
	deixar(v, 40, pede)
	v.construcao.priorizar(rua)
	andar(v, 60.0)
	conferir(a.entregue.pedra == 0 and rua.pagos.count(true) + v.rotinas.moradores.reduce(func(s, m): return s + m.madeira, 0) >= pede - 1, "A pedra vai pra estrada (%d de %d trechos)" % [rua.pagos.count(true), pede])
	await fim(v)

# --- Prédio pega pedra antes da rua (Jean, 1 jan) -------------------------------------------------------

func pagos(rua: Dictionary) -> int:
	return rua.pagos.count(true)

# A pedra que saiu do estoque pra rua, já posta ou nas costas de alguém.
func foi_pra_rua(v, rua: Dictionary) -> int:
	return pagos(rua) + v.rotinas.moradores.filter(func(m): return is_same(m.obra, rua)).reduce(func(s, m): return s + m.madeira + m.frete.get("qtd", 0), 0)

func predio_antes_da_rua() -> void:
	for caso in ["obra", "reforma", "sobra", "bandeira"]:
		var v = await ilha(8)
		for m in v.rotinas.moradores:
			v.oficios.dar(m, "construtor")
		deixar(v, 60, 0)
		var rua := por_estrada(v)
		var outra: Dictionary
		if caso == "reforma":
			var casa: Node3D = v.construcao.casas_em_ordem()[0]
			v.construcao.reformar(casa, "confortavel")
			outra = v.construcao.reforma_de(casa)
		else:
			outra = por(v, "Santuário")
		var pede: int = outra.custo.pedra
		# Espera quem estiver no lote sair: dali em diante os dois disputam.
		andar(v, 15.0)
		if caso == "bandeira":
			v.construcao.priorizar(rua)
		deixar(v, 60, pede + (3 if caso == "sobra" else 0))
		andar(v, 100.0)
		if caso == "bandeira":
			conferir(pagos(rua) == pede and outra.entregue.pedra == 0, "Rua com a bandeira passa na frente (as %d pedras, e %d pro prédio)" % [pagos(rua), outra.entregue.pedra])
		else:
			conferir(outra.entregue.pedra == pede and foi_pra_rua(v, rua) == (3 if caso == "sobra" else 0), "%s pedida depois da rua recebe primeiro (%d de %d), e a rua fica com o que sobra (%d)" % [caso, outra.entregue.pedra, pede, foi_pra_rua(v, rua)])
		await fim(v)

# A carga que já saiu pra rua segue viagem, e a rua não pega mais nenhuma.
func carga_que_saiu() -> void:
	var v = await ilha(6)
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor")
	var rua := por_estrada(v)
	deixar(v, 60, 3)
	var levando := []
	for i in 1200:
		v._physics_process(DT)
		levando = v.rotinas.moradores.filter(func(m): return m.frete.get("retirado", false) or m.madeira > 0)
		if not levando.is_empty():
			break
	conferir(not levando.is_empty() and levando.all(func(m): return is_same(m.obra, rua)), "Alguém já leva pedra pra rua")
	var b := por(v, "Santuário")
	var saiu := foi_pra_rua(v, rua)
	deixar(v, 60, 1)
	andar(v, 60.0)
	conferir(b.entregue.pedra == 1 and pagos(rua) == saiu and saiu == 3, "Ela chega na rua (%d de %d) e a pedra nova vai pro prédio (%d)" % [pagos(rua), saiu, b.entregue.pedra])
	await fim(v)

# Prédio cercado não segura a pedra da rua.
func predio_sem_caminho() -> void:
	var v = await ilha(8)
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor")
	deixar(v, 60, 0)
	var rua := por_estrada(v)
	var b := por(v, "Santuário")
	while v.construcao.distancia_da_trilha(v.rotinas.plano(b.alvo), rua.trilha) < 15.0:
		b = por(v, "Santuário")
	for o in v.construcao.obras.filter(func(x): return x.tipo == "Santuário" and not is_same(x, b)):
		v.construcao.demolicao.demolir({obra = o})
	for x in range(-9, 10):
		for z in range(-9, 10):
			var id := Vector2i(roundi(b.alvo.x) + x, roundi(b.alvo.z) + z)
			if maxi(absi(x), absi(z)) >= 6 and v.rotinas.mapa.is_in_boundsv(id):
				v.rotinas.mapa.set_point_solid(id)
	var r = v.rotinas
	conferir(not r.posto_acessivel(r.plano(r.posto_de_obra(b, 0))), "O prédio ficou sem caminho")
	deixar(v, 60, rua.trechos)
	andar(v, 120.0)
	conferir(pagos(rua) == rua.trechos and b.entregue.pedra == 0, "E a rua anda (%d de %d)" % [pagos(rua), rua.trechos])
	await fim(v)

# Sem prédio esperando pedra, a rua anda normal: a casa, que só pede madeira, não segura nada.
func rua_sozinha() -> void:
	var v = await ilha(8)
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor")
	var casa := por(v, "Casa")
	var rua := por_estrada(v)
	deixar(v, 0, rua.trechos)
	andar(v, 100.0)
	conferir(pagos(rua) == rua.trechos and casa.entregue.madeira == 0, "A rua anda com a casa esperando madeira (%d de %d)" % [pagos(rua), rua.trechos])
	await fim(v)

# Pronta ou demolida, some a bandeira e as outras seguem.
func acaba() -> void:
	var v = await ilha(8)
	var c = v.construcao
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor")
	var a := por(v, "Casa")
	var b := por(v, "Casa")
	deixar(v, 60, 0)
	c.priorizar(b)
	andar(v, 240.0)
	await process_frame
	conferir(b not in c.obras and c.na_frente.is_empty() and v.find_children("Bandeira*", "Node3D", false, false).is_empty(), "Pronta, a bandeira some")
	andar(v, 120.0)
	conferir(a not in c.obras, "E a outra também termina")
	var d := por(v, "Casa")
	c.priorizar(d)
	c.demolicao.demolir({predio = d.modelo, obra = d})
	andar(v, 3.0)
	conferir(c.na_frente.is_empty(), "Demolida, também")
	await fim(v)

# Se ninguém chega na obra da bandeira, o material não fica preso.
func sem_caminho() -> void:
	var v = await ilha(8)
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor")
	var a := por(v, "Casa")
	# Longe da primeira, pra o cerco não pegar as duas.
	var b := por(v, "Casa")
	while b.alvo.distance_to(a.alvo) < 25.0:
		b = por(v, "Casa")
	deixar(v, a.custo.madeira, 0)
	v.construcao.priorizar(b)
	for x in range(-9, 10):
		for z in range(-9, 10):
			var id := Vector2i(roundi(b.alvo.x) + x, roundi(b.alvo.z) + z)
			if maxi(absi(x), absi(z)) >= 6 and v.rotinas.mapa.is_in_boundsv(id):
				v.rotinas.mapa.set_point_solid(id)
	var r = v.rotinas
	conferir(r.posto_acessivel(r.plano(r.posto_de_obra(a, 0))) and not r.posto_acessivel(r.plano(r.posto_de_obra(b, 0))), "Só a da bandeira ficou sem caminho (%.0f m entre elas)" % a.alvo.distance_to(b.alvo))
	andar(v, 120.0)
	conferir(a not in v.construcao.obras and b.entregue.madeira == 0, "A outra recebe e fica pronta")
	await fim(v)

func guardar_no_save() -> void:
	for qual in ["obra", "reforma", "estrada", "nenhuma"]:
		var v = await ilha(4)
		var c = v.construcao
		por(v, "Casa")
		var o := {}
		match qual:
			"obra":
				o = por(v, "Casa")
			"reforma":
				c.reformar(c.casas_em_ordem()[1], "confortavel")
				o = c.obras.back()
			"estrada":
				o = por_estrada(v)
		c.priorizar(o)
		var onde: Vector3 = o.alvo if not o.is_empty() else Vector3.ZERO
		v = await reabrir(v)
		var volta: Dictionary = v.construcao.da_vez()
		conferir(volta.is_empty() if qual == "nenhuma" else not volta.is_empty() and volta.alvo.distance_to(onde) < 0.1 and volta.has("reforma") == (qual == "reforma") and is_instance_valid(v.construcao.bandeira), "Volta do save: " + qual)
		await fim(v)

# O armazém diz numa linha o que as obras ainda esperam.
func armazem() -> void:
	var v = await ilha(4)
	var n: Node3D = Pronta.armazem(v)
	deixar(v, 100, 50)
	var texto := func() -> String:
		v.armazens.espera = preload("res://espera_de_dica.gd").new()
		v.armazens.dica(n, Vector2.ZERO, 0.0)
		return v.armazens.dica(n, Vector2.ZERO, 5.0)
	var antes: String = texto.call()
	por(v, "Casa")
	conferir(antes != "" and "\n" not in antes and texto.call() == antes, "Com material de sobra, nada muda")
	deixar(v, 3, 50)
	conferir(texto.call().ends_with(tr("SALDO_FALTAM") % [7, 0]), "Faltando: %s" % texto.call())
	await fim(v)
