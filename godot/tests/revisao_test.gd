extends "res://tests/gravidade_test.gd"

# Revisão da Vida, da Cura, da Gravidade e dos bugs pequenos (2 jan 2027), por quem não escreveu o código. Cada caso é um erro que
# existia: falhava antes do conserto e passa depois.
# godot --headless --path godot --script res://tests/revisao_test.gd [-- rever_caso]
const DA_REVISAO := ["rever_pedra_na_obra", "rever_save_descendo_no_predio", "rever_conversa_com_morto", "rever_aceso_que_sumiu", "rever_rua_ao_abrir", "rever_comer_da_carga_do_tutu"]
const Gestos = preload("res://gestos.gd")

func casa_em_obra(v) -> Dictionary:
	var c = v.construcao
	Pronta.estoque(v).madeira = 60
	c.selecionar("Casa")
	for raio in range(14, 110, 3):
		for i in 24:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p != null and c.obras.is_empty():
				c.atualizar(p)
				if c.valido:
					c.confirmar()
	c.cancelar()
	return c.obras[0]

# A pedra que a obra não quer cai do lado com a pose dela, e não com a da última coisa que a mão pegou.
func rever_pedra_na_obra() -> void:
	var v = await limpo()
	var o := casa_em_obra(v)
	for t in o.custo:
		o.entregue[t] = o.custo[t]
	var n := pedra_em(v, em(v, 1), 0.45)
	# A última coisa que a mão pegou foi uma pessoa virada.
	v.pose_original = Transform3D(Basis(Vector3.UP, 1.0).scaled(Vector3.ONE * 0.1), Vector3.ZERO)
	var antes: Basis = n.basis
	abrir(v, em(v))
	segurar(v, 1.5)
	segurar(v, 0.5, o.alvo)
	largar(v, o.alvo)
	segurar(v, 6.0)
	conferir(is_instance_valid(n) and n not in v.voos and n.scale.is_equal_approx(antes.get_scale()), "Do tamanho dela: %s e %s" % [antes.get_scale(), n.scale])
	conferir(v.predio_embaixo(v.rotinas.plano(n.position), 0.0) == null and not v.construcao.no_lote(o.lote, v.rotinas.plano(n.position)), "E fora do lote")
	await fim(v)

# Salvo com a pilha descendo em cima de uma casa: aberto, ela não fica presa lá dentro.
func rever_save_descendo_no_predio() -> void:
	var v = await limpo()
	var casa: Node3D = v.construcao.casas_em_ordem()[0]
	v.lenha.criar(em(v, 1), 9)
	var pedra := pedra_em(v, em(v, 2), 0.3)
	v.rotinas.reservas[pedra] = 5
	abrir(v, em(v))
	segurar(v, 1.5)
	var q := casa.global_position
	segurar(v, 0.5, v.solo_em(q))
	largar(v, v.solo_em(q))
	segurar(v, 0.3)
	conferir(g(v).descendo.size() == 2, "Descendo em cima da casa")
	var w = await abrir_outra(v)
	for i in 40:
		w._physics_process(PASSO)
	for n in w.lenha.pilhas:
		conferir(w.predio_embaixo(w.rotinas.plano(n.position), 0.0) == null, "Pilha de %d %s fora de prédio" % [w.lenha.pilhas[n].quantidade, n.position])
	for n in w.rotinas.reservas:
		if n.scene_file_path.ends_with("/pedra.glb"):
			if w.predio_embaixo(w.rotinas.plano(n.position), 0.0) != null:
				conferir(false, "Pedra dentro de prédio %s" % n.position)
	w.queue_free()
	await fim(v)

# Dois conversam, e um morre longe da câmera, onde o corpo sai na hora: o outro para de falar sozinho e segue a vida.
func rever_conversa_com_morto() -> void:
	var v = await limpo()
	var p := pessoas(v, 2, AQUI)
	for m in p:
		m.estado = "passeio_pausa"
		m.tempo = 5.0
		m.armado = true
	Gestos.comecar_folga(p[0], "Conversar", p[1])
	Gestos.comecar_folga(p[1], "Conversar", p[0])
	p[1].em_lote = true
	v.vida.ferir(p[1], 500.0, "pedra")
	await process_frame
	await process_frame
	conferir(not is_instance_valid(p[1].corpo), "O corpo já saiu")
	v.rotinas.atualizar(PASSO)
	conferir(p[0].player.current_animation != "Conversar" and p[0].conversa_com == null, "Não fala sozinho (%s)" % p[0].player.current_animation)
	await fim(v)

# O que estava aceso debaixo do mouse some: no quadro seguinte os de longe continuam se mexendo, sem erro.
func rever_aceso_que_sumiu() -> void:
	var v = await limpo()
	while v.rotinas.moradores.size() <= v.rotinas.MINIMO_PARA_ESPACAR:
		v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
	var longe = pessoas(v, 1, AQUI)[0]
	longe.animar("Man_Idle")
	v.camera.position = em(v) + Vector3(0, 40, 400)
	v.destacar(v.lenha.criar(em(v, 3), 2))
	v.iluminado.queue_free()
	v.lenha.pilhas.erase(v.iluminado)
	await process_frame
	await process_frame
	longe.em_lote = false
	v.multidao.atualizar(v, PASSO)
	conferir(longe.em_lote, "Quem está longe continua desenhado")
	v.iluminado = null
	await fim(v)

func malhas_das_ruas(v) -> Array:
	return v.construcao.historico.filter(func(o): return o.tipo == "Estrada").map(func(o):
		var malha: Mesh = o.modelo.get_child(0).mesh
		return range(malha.get_surface_count()).reduce(func(s, k): return s + malha.surface_get_arrays(k)[Mesh.ARRAY_VERTEX].size(), 0))

# Demolir o começo de uma rua com duas transversais: as que ficaram já têm o desenho de quando o jogo abrir.
func rever_rua_ao_abrir() -> void:
	for cruza in [0.0, 7.0]:
		var v = await limpo()
		var c = v.construcao
		var obras := []
		for r in [[0.0, 0.0, 0.0, 18.0], [-cruza, 12.0, 8.0, 12.0], [0.0, 17.0, 8.0, 17.0]]:
			var a: Vector2 = c.cidade(-40.0 + r[0], 4.0 + r[1])
			var b: Vector2 = c.cidade(-40.0 + r[2], 4.0 + r[3])
			var n := ceili(a.distance_to(b) / c.TRECHO - 0.001)
			var pagos := []
			var feitos := []
			for k in n:
				pagos.append(true)
				feitos.append(c.TRABALHO_TRECHO)
			c.restaurar({tipo = "Estrada", piso = "ladrilho", transform = Transform3D(), lote = Rect2(), feito = n * c.TRABALHO_TRECHO, feitos = feitos, pagos = pagos, pontos = PackedVector2Array([a, b])})
			obras.append(c.historico.back())
		c.demolicao.demolir_pedacos([{obra = obras[0], de = 0.0, ate = 12.0}], {"pedra": 0, "madeira": 0})
		var antes := malhas_das_ruas(v)
		var w = await abrir_outra(v)
		conferir(malhas_das_ruas(w) == antes, "Mesmo desenho: %s e %s" % [antes, malhas_das_ruas(w)])
		w.queue_free()
		await fim(v)

# A vila come do chão com o Tutu levando comida pro celeiro: a reserva dele acompanha o que sobrou, e o jogo salva e abre.
func rever_comer_da_carga_do_tutu() -> void:
	var v = await limpo()
	for n in v.lenha.pilhas.keys():
		if v.lenha.pilhas[n].tipo == "trigo":
			v.lenha.pilhas[n].quantidade = 0
			v.lenha.atualizar(n)
	var celeiro: Node3D = v.celeiros.locais.keys()[0]
	v.celeiros.saldo(celeiro).quantidade = 0
	var a = v.tutu.ajuda
	a.tarefa = {acao = "comida", fase = "indo", tipo = "trigo", qtd = 12, fonte = null, obra = {}, local = celeiro, resta = 60.0}
	a.saldo_de(celeiro).reservar_entrada(a.eu(), 12)
	a.segurar(v.lenha.criar(v.tutu.corpo.position, 12, false, "trigo", true))
	var carga: Node3D = v.tutu.carga
	v.celeiros.gastar(5)
	var s = v.lenha.pilhas[carga]
	conferir(s.quantidade == 7 and s.reservado <= 7, "Comeram 5 dos 12: tem %d e reservou %d" % [s.quantidade, s.reservado])
	var w = await abrir_outra(v)
	conferir(no_chao(w, "trigo") == 7 or w.tutu.carga != null, "Aberto com os 7")
	w.queue_free()
	v.celeiros.gastar(20)
	await process_frame
	for i in 40:
		v.tutu.atualizar(PASSO, null)
	conferir(v.tutu.carga == null and a.tarefa.is_empty(), "Comeram tudo: ele desiste da entrega")
	await fim(v)

func executar() -> void:
	var pedido := OS.get_cmdline_user_args()
	for caso in DA_REVISAO:
		if pedido.is_empty() or caso in pedido:
			print("--- ", caso)
			await call(caso)
	conferir(casos >= DA_REVISAO.size() or not pedido.is_empty(), "Todos os casos foram até o fim (%d)" % casos)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
