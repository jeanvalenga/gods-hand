extends "res://tests/oficios_test.gd"

# Rodada de limpeza (27 dez): um caso por bug raro que dava pra notar jogando. A estrada atrás da copa fica na semente_test.
# Rodar: godot --headless --path godot --script res://tests/limpeza_test.gd

func testar() -> void:
	var lista := {tutu = tutu_na_estrada, celula = celula_do_tutu, quina = ima_na_quina, kit = kit_nao_e_colheita, corte = corte_de_estrada,
		crianca = crianca_sem_casa, cheia = realojar_na_casa_cheia, alinhados = gente_alinhada, lote = lote_no_caminho, caido = caido_no_aplainado,
		detalhe = detalhe_do_painel, trigo = trigo_de_quem_morre, queda = queda_no_menu}
	var pedidos := OS.get_cmdline_user_args()
	for nome in lista:
		if pedidos.is_empty() or nome in pedidos:
			await lista[nome].call()
	conferir(casos == (lista.size() if pedidos.is_empty() else pedidos.size()), "Todos os casos foram até o fim")
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func puxar(v, a: Vector2, b: Vector2) -> void:
	var c = v.construcao
	c.cancelar()
	c.selecionar("Estrada")
	var ponta = c.ponta_perto(a)
	c.inicio = ponta.ponto if ponta != null else a
	c.direcao_inicial = ponta.direcao if ponta != null else Vector2.ZERO
	c.trilha = PackedVector2Array([c.inicio])
	for k in range(1, ceili(a.distance_to(b)) + 1):
		c.atualizar(chao(v, a.move_toward(b, k)))

# --- Estradas e grade ------------------------------------------------------------------------------

func tutu_na_estrada() -> void:
	var v = await ilha()
	var c = v.construcao
	var pronta: Dictionary = Pronta.rua(v, 3.2, 14.0)
	var ponta: Vector2 = pronta.trilha[-1]
	var eixo: Vector2 = pronta.trilha[0].direction_to(ponta)
	puxar(v, ponta, ponta + eixo * 12.0)
	conferir(c.local_livre, "Sem ninguém no caminho, a estrada passa")
	v.tutu.por_em(ponta + eixo * 6.0, 0.0)
	puxar(v, ponta, ponta + eixo * 12.0)
	conferir(c.local_livre and c.trilha[-1].distance_to(ponta) > 10.0, "Com o Tutu parado no meio dela também (%s)" % c.motivo)
	c.confirmar()
	conferir(c.historico.back().tipo == "Estrada" and v.tutu.ir(plano(v.centro_da_praca())), "E ele sai andando dali")
	await fim(v)

func fechadas(v) -> Dictionary:
	var r = v.rotinas
	var lista := {}
	for x in range(-60, 100):
		for z in range(-60, 100):
			var id := Vector2i(x, z)
			lista[id] = [r.mapa.is_point_solid(id), r.emergencia.is_point_solid(id), r.rede.is_point_solid(id)]
	return lista

func celula_do_tutu() -> void:
	var v = await ilha()
	var c = v.construcao
	var r = v.rotinas
	# Um prédio girado, com a rua passando pela quina da caixa dele. As casas dali saem pra ele caber.
	for nome in ["Casa1", "Casa2", "Casa3"]:
		var casa: Node3D = v.get_node(nome)
		c.demolicao.demolir({predio = casa, obra = c.demolicao.obra_de(casa)})
	for n in v.lenha.pilhas.keys():
		v.lenha.pilhas[n].quantidade = 0
		v.lenha.atualizar(n)
	var pronta: Dictionary = Pronta.rua(v, 3.2, 14.0)
	var ponta: Vector2 = pronta.trilha[-1]
	var eixo: Vector2 = pronta.trilha[0].direction_to(ponta)
	c.selecionar("Templo")
	c.sem_ima = true
	c.giro_manual = true
	c.angulo = PI / 4
	var meio := Vector2.INF
	for longe in range(12, 28):
		for lado in [1.0, -1.0]:
			for recuo in [2.0, 5.0]:
				c.atualizar(chao(v, ponta - eixo * recuo + eixo.orthogonal() * longe * 0.5 * lado))
				if c.valido and not meio.is_finite():
					meio = plano(c.molde.position)
					c.confirmar()
	conferir(meio.is_finite(), "Templo girado ao lado da rua " + c.motivo + c.motivo_predio)
	c.cancelar()
	c.sem_ima = false
	var o: Dictionary = c.obras.back()
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total)
	# Células da rua dentro da caixa do templo: abertas com a rua, fechadas sem ela.
	var na_quina := []
	for x in range(-60, 100):
		for z in range(-60, 100):
			var id := Vector2i(x, z)
			if o.lote.grow(r.FOLGA_LOTE).has_point(Vector2(id)) and r.rua_pronta(id) and not r.mapa.is_point_solid(id):
				na_quina.append(id)
	conferir(not na_quina.is_empty(), "A rua passa pela quina da caixa (%d células)" % na_quina.size())
	var solto: Vector2 = plano(v.tutu.corpo.position)
	for sem_o_templo in [false, true]:
		if sem_o_templo:
			pronta = Pronta.rua(v, 3.2, 14.0)
		v.tutu.por_em(Vector2(na_quina[0]), 0.0)
		c.demolicao.tirar_estrada(pronta)
		if sem_o_templo:
			# Com ele ainda ali, sai o templo também: não pode sobrar parede (revisão separada).
			c.demolicao.demolir({predio = o.modelo, obra = o})
		v.tutu.por_em(solto, 0.0)
		var agora := fechadas(v)
		for g in [r.mapa, r.emergencia, r.rede, v.tutu.mapa]:
			g.region = Rect2i(0, 0, 1, 1)
			g.update()
		r.temporarios.clear()
		r.preparar_mapa()
		var do_zero := fechadas(v)
		var diferentes: Array = agora.keys().filter(func(id): return agora[id] != do_zero[id])
		conferir(diferentes.is_empty(), "%s com o Tutu em cima e ele saiu: a grade é a mesma do zero %s" % ["Demoliu a rua e o templo" if sem_o_templo else "Demoliu a rua", diferentes])
	await fim(v)

func ima_na_quina() -> void:
	var v = await ilha()
	var c = v.construcao
	var hm: float = c.fichas["Casa"].raio_mundo()
	var ruins := []
	for graus in [60, 90, 110, 120]:
		# Rua em V longe de tudo: só a conta, sem chão.
		var ali := Vector2(400 + graus * 3, 400)
		var a := Vector2.RIGHT
		var b := Vector2.LEFT.rotated(deg_to_rad(graus - 180.0) * -1.0)
		var vias := []
		var trilha := PackedVector2Array([ali - a * 14.0, ali])
		b = a.rotated(deg_to_rad(graus))
		trilha.append(ali + b * 14.0)
		for i in 2:
			var via := {a = trilha[i], b = trilha[i + 1], raio = c.MEIA_LARGURA, pronta = true, piso = "ladrilho", nivel = 0, primeira = i == 0, ultima = i == 1}
			vias.append(via)
			c.registrar_via(via)
		c.historico.append({tipo = "Estrada", trilha = trilha, vias = [vias], trechos = 1})
		var dentro := (b - a).normalized()
		for longe in [0.3, 0.6, 1.0, 1.6, 2.4, 3.2]:
			c.fileira.esquecer()
			var mouse: Vector2 = ali + dentro * longe
			var lugar = c.ima_da_rua(mouse, hm, true)
			if lugar != null and lugar[0].distance_to(mouse) > c.ALCANCE_DO_IMA + 0.05:
				ruins.append([graus, longe, snappedf(lugar[0].distance_to(mouse), 0.01)])
		c.historico.pop_back()
		for via in vias:
			c.vias.erase(via)
			c.indexar_via(via, true)
	conferir(ruins.is_empty(), "Por dentro da quina o molde não pula mais que o alcance do ímã %s" % [ruins])
	await fim(v)

# --- Kit e cortes ----------------------------------------------------------------------------------

func kit_nao_e_colheita() -> void:
	var v = await ilha()
	v.celeiros.consumindo = false
	var essencia: int = v.deus.essencia
	conferir("colheita" not in v.essencia.cumpridos() and v.celeiros.total() == 60, "Só a comida do começo, guardada no celeiro")
	var n: Node3D = Pronta.celeiro(v)
	v.construcao.demolicao.demolir({predio = n, obra = v.construcao.demolicao.obra_de(n)})
	conferir(v.celeiros.locais.is_empty() and v.celeiros.no_chao() == 60, "Demolido o último celeiro, ela volta pro chão")
	obra(v, "Celeiro", true)
	for m in v.rotinas.moradores.slice(0, 4):
		v.oficios.dar(m, Oficios.AGRICULTOR)
	await andar(v, 240.0, func(): return v.celeiros.saldo(v.celeiros.locais.keys()[0]).quantidade == 60)
	conferir(v.celeiros.saldo(v.celeiros.locais.keys()[0]).quantidade > 0, "Os agricultores levam pro celeiro novo")
	conferir("colheita" not in v.essencia.cumpridos(), "E isso não vale como primeira colheita")
	await fim(v)

func pedras(v) -> int:
	var soma: int = v.armazens.total("pedra")
	for o in v.construcao.historico:
		if o.tipo == "Estrada" and o.piso == "ladrilho":
			# A pedra que ainda dá pra receber de volta: entregue, com o trecho por começar.
			for k in o.trechos:
				soma += int(o.pagos[k] and o.feitos[k] <= 0.0 and o.cobra[k])
	return soma

func corte_de_estrada() -> void:
	var ligada = preload("res://construcao.gd")
	for piso in ["ladrilho", "terra"]:
		ligada.TERRA_LIGADA = piso == "terra"
		for corte in [[6.0, 9.0], [2.0, 7.0], [11.0, 13.5], [0.0, 7.5], [8.2, 23.0], [12.4, 12.9]]:
			var v = await ilha(4)
			var c = v.construcao
			var p = v.cidade.praca
			var pontos := PackedVector2Array()
			for k in 24:
				pontos.append(p.lugar(3.2, p.raio - 0.5 + k))
			# Feito, pago sem começar, pela metade, feito e o último sem nada: um pouco de tudo.
			var feitos := [1.5, 0.0, 0.6, 1.5, 0.0]
			var pagos := [true, true, true, true, false]
			c.restaurar({tipo = "Estrada", piso = piso, transform = Transform3D(), lote = Rect2(), pontos = pontos, feitos = feitos, pagos = pagos, sobre_terra = piso == "ladrilho"})
			var o: Dictionary = c.historico.back()
			var comprimento: float = c.comprimento_da_trilha(o.trilha)
			var antes := pedras(v)
			# Quantos metros prontos ficam de cada lado do corte.
			var de: float = 0.0 if corte[0] < 3.0 else corte[0] # ponta curta sai junto (TOCO)
			var ate: float = comprimento if comprimento - corte[1] < 3.0 else corte[1]
			var esperado := 0.0
			for k in 5:
				if feitos[k] >= 1.5:
					for q in 500:
						var x := (k + (q + 0.5) / 500.0) * 5.0
						esperado += 0.01 if x < comprimento and (x < de or x > ate) else 0.0
			var alvo := {obra = o, trecho = 0, pedacos = [{obra = o, de = corte[0], ate = corte[1]}]}
			c.demolicao.demolir(alvo)
			var sobrou := 0.0
			for parte in c.historico:
				if parte.tipo != "Estrada":
					continue
				for k in parte.trechos:
					if parte.feitos[k] >= c.TRABALHO_TRECHO:
						for via in parte.vias[k]:
							sobrou += via.a.distance_to(via.b)
			conferir(absf(sobrou - esperado) < 0.6, "%s, corte de %.1f a %.1f m: o que estava pronto continua (%.1f de %.1f m)" % [piso, corte[0], corte[1], sobrou, esperado])
			if piso == "ladrilho":
				conferir(pedras(v) <= antes, "E não aparece pedra a mais (%d, eram %d)" % [pedras(v), antes])
			# O save guarda os trechos do mesmo jeito.
			var resumo := func(w): return w.construcao.historico.filter(func(x): return x.tipo == "Estrada").map(func(x): return [x.trechos, x.feitos, x.pagos, x.vias.map(func(g): return g.size())])
			var d = Arquivo.capturar(v)
			var igual: Array = resumo.call(v)
			v.free()
			var w = preload("res://avora.tscn").instantiate()
			root.add_child(w)
			w.set_physics_process(false)
			await physics_frame
			await physics_frame
			conferir(Pronta.restaurar(w, d), "O save do corte abre")
			await physics_frame
			conferir(resumo.call(w) == igual, "Com os trechos iguais")
			w.queue_free()
			await process_frame
	ligada.TERRA_LIGADA = false
	casos += 1

# --- Gente -----------------------------------------------------------------------------------------

func casas_com(v, quantas: int) -> Array:
	var casas: Array = v.construcao.casas_em_ordem()
	for casa in casas.slice(quantas):
		v.construcao.demolicao.demolir({predio = casa, obra = v.construcao.demolicao.obra_de(casa)})
	return casas.slice(0, quantas)

func por_na_casa(v, m, casa) -> void:
	m.casa = v.construcao.ponto_de_uso(casa, "entrada") if casa != null else null
	m.filho = false
	m.crianca = false
	m.par = null
	m.gravida_ate = -1.0
	m.esperar()
	m.corpo.show()

func crianca_nova(v, casa):
	var m = v.rotinas.registrar(v.criar_aldeao(v.centro_da_praca() + Vector3(5, 0, 5)), null)
	v.familias.definir(m, true, 0.0)
	m.crianca = true
	m.casa = v.construcao.ponto_de_uso(casa, "entrada") if casa != null else null
	return m

func crianca_sem_casa() -> void:
	for com_reprodutor in [false, true]:
		var v = await ilha(4)
		var f = v.familias
		var casas := casas_com(v, 3)
		var adultos: Array = v.rotinas.moradores.slice(0, 4)
		for i in 4:
			por_na_casa(v, adultos[i], casas[i / 2])
			f.definir(adultos[i], i % 2 == 1, f.INFANCIA + 900.0)
			adultos[i].crianca = false
			v.oficios.dar(adultos[i], Oficios.REPRODUTOR if com_reprodutor and i % 2 == 0 else Oficios.LIVRE)
		for i in 2:
			f.formar(adultos[2 * i], adultos[2 * i + 1])
			crianca_nova(v, casas[i])
			for m in [adultos[2 * i], adultos[2 * i + 1]]:
				m.pronto_em = INF
		var sozinha = crianca_nova(v, null)
		v.rotinas.realojar()
		conferir(sozinha.casa != null, "Dois casais com filho, casa vazia sobrando: a criança da praça ganha cama%s" % (" (reprodutores)" if com_reprodutor else ""))
		var trocas := 0
		var onde: Array = v.rotinas.moradores.map(func(m): return m.casa)
		for i in 60:
			f.conferir_moradia()
			v.rotinas.realojar()
			var la: Array = v.rotinas.moradores.map(func(m): return m.casa)
			trocas += int(la != onde)
			onde = la
		var lares: Dictionary = f.censo()
		conferir(lares.values().all(func(lar): return lar.criancas.is_empty() or not lar.adultos.is_empty()) and v.rotinas.moradores.all(func(m): return m.casa != null), "Todos com casa, e nenhuma criança sem adulto")
		conferir(trocas <= 1, "Ninguém fica se mudando de um lado pro outro (%d trocas)" % trocas)
		conferir(lares.keys().all(func(casa): return lares[casa].adultos.size() + lares[casa].criancas.size() <= v.rotinas.vagas_de(casa)), "Dentro das camas de cada casa")
		v.queue_free()
		await process_frame
	casos += 1

func realojar_na_casa_cheia() -> void:
	var v = await ilha(3)
	var f = v.familias
	var casas := casas_com(v, 2)
	var adultos: Array = v.rotinas.moradores.slice(0, 3)
	for i in 3:
		f.definir(adultos[i], i == 1, f.INFANCIA + 900.0)
		por_na_casa(v, adultos[i], casas[0])
	# Duas crianças sozinhas na outra casa e uma na rua.
	for i in 2:
		crianca_nova(v, casas[1])
	crianca_nova(v, null)
	v.rotinas.realojar()
	var pior := 0
	for i in 30:
		var lares: Dictionary = f.censo()
		for casa in lares:
			pior = maxi(pior, lares[casa].adultos.size() + lares[casa].criancas.size() - v.rotinas.vagas_de(casa))
		f.conferir_moradia()
		v.rotinas.realojar()
	conferir(pior <= 0, "Realojar não põe gente a mais na casa (%d além das camas)" % pior)
	conferir(f.censo().values().all(func(lar): return lar.criancas.is_empty() or not lar.adultos.is_empty()), "E as crianças sozinhas ganham um adulto")
	await fim(v)

func gente_alinhada() -> void:
	var v = await ilha(4)
	parados(v)
	v.alvo = v.centro_da_praca() + Vector3(12, 0, 0)
	v.inclinacao = 0.5
	v.distancia = 20.0
	v.atualizar_camera()
	var olho: Vector3 = v.camera.global_position
	var rumo: Vector2 = plano(v.alvo - olho).normalized()
	var a = v.rotinas.moradores[0]
	var b = v.rotinas.moradores[1]
	var certos := 0
	for dupla in [[a, b], [b, a]]:
		dupla[0].corpo.position = chao(v, plano(v.alvo))
		dupla[1].corpo.position = chao(v, plano(v.alvo) + rumo * 0.9)
		# O dedo no meio do corpo do da frente: a linha segue e atravessa o de trás.
		var meio: Vector3 = dupla[0].corpo.position + Vector3.UP * 0.75
		var t: float = (olho.y - dupla[0].corpo.position.y) / (olho.y - meio.y)
		var quem = v.oficios.pessoa_em(olho + (meio - olho) * t, null)
		certos += int(quem == dupla[0])
	conferir(certos == 2, "Dois na mesma linha da câmera: a mão pega o da frente, em qualquer ordem da lista")
	await fim(v)

func lote_no_caminho() -> void:
	var v = await ilha(6)
	var r = v.rotinas
	var c = v.construcao
	parados(v)
	var o := {}
	c.selecionar("Casa")
	c.sem_ima = true
	for raio in range(16, 40, 2):
		for i in 24:
			c.atualizar(chao(v, plano(v.centro_da_praca()) + Vector2.from_angle(TAU * i / 24) * raio))
			if c.valido:
				break
		if c.valido:
			break
	conferir(c.valido, "Lugar pra uma casa")
	var meio := plano(c.molde.position)
	var m = r.moradores[0]
	# Rota de dois pontos, um de cada lado do lote: nenhum dentro dele.
	var de := meio + Vector2(-7, 0.3)
	var ate := meio + Vector2(7, 0.3)
	m.corpo.position = chao(v, de)
	m.estado = "passear"
	m.alvo = chao(v, ate)
	m.caminho = PackedVector2Array([ate])
	c.confirmar()
	c.sem_ima = false
	r.dar_a_volta(r.desvios.size())
	conferir(m.estado == "passear" and m.caminho.size() > 1 and m.caminho[-1].distance_to(ate) < 1.0, "Quem ia cruzar o lote em linha reta dá a volta até o mesmo lugar")
	await fim(v)

func caido_no_aplainado() -> void:
	var v = await ilha(4)
	parados(v)
	var m = v.rotinas.moradores[0]
	var q: Vector2 = v.cidade.praca.lugar(3.2, 20.0)
	m.corpo.position = chao(v, q)
	v.rotinas.cair(m, 3.0)
	m.estado = "caido"
	m.chao_queda = m.corpo.position
	v.relevo.aplainar({centro = q, giro = 0.0, meio = 3.0, altura = m.corpo.position.y - 0.4, medio = false})
	await physics_frame
	await physics_frame
	conferir(absf(m.chao_queda.y - chao(v, q).y) < 0.03, "Chão aplainado embaixo de quem está caído: ele desce junto (%.2f m)" % (m.chao_queda.y - chao(v, q).y))
	await fim(v)

func detalhe_do_painel() -> void:
	var v = await ilha(4)
	v._physics_process(DT)
	await process_frame
	var r = v.rotinas
	r.mostrar_detalhe(r.painel.get_global_rect().get_center())
	var x: float = r.detalhe.get_global_rect().position.x
	conferir(r.detalhe.visible and x >= 0.0, "O detalhe do painel já nasce dentro da tela (x = %.0f)" % x)
	await process_frame
	await process_frame
	conferir(r.detalhe.get_global_rect().position.x == x, "E não pula de lugar")
	await fim(v)

func trigo_total(v) -> int:
	return v.celeiros.total() + v.rotinas.moradores.reduce(func(s, m): return s + m.trigo, 0)

func trigo_de_quem_morre() -> void:
	var v = await ilha(6)
	var r = v.rotinas
	var s = v.celeiros.saldo(Pronta.celeiro(v))
	s.quantidade = v.celeiros.CAPACIDADE
	var m = r.moradores[0]
	por_na_casa(v, m, v.construcao.casas_em_ordem()[0])
	m.trigo = 9
	v.velhice.virar_idoso(m)
	var chao_antes: int = v.lenha.pilhas.values().reduce(func(a, p): return a + (p.quantidade if p.tipo == "trigo" else 0), 0)
	v.velhice.morrer(m)
	var chao_agora: int = v.lenha.pilhas.values().reduce(func(a, p): return a + (p.quantidade if p.tipo == "trigo" else 0), 0)
	conferir(chao_agora - chao_antes == 9, "Celeiros cheios: o trigo de quem morre fica no chão (%d)" % (chao_agora - chao_antes))
	# Recolhido em casa com trigo: abriu lugar, ele leva.
	var k = r.moradores[1]
	por_na_casa(v, k, v.construcao.casas_em_ordem()[1])
	v.velhice.virar_idoso(k)
	k.partindo = true
	k.trigo = 6
	k.estado = "em_casa"
	k.corpo.hide()
	k.tempo = 0.0
	s.quantidade = 100
	v.oficios.dar(r.moradores[2], Oficios.LIVRE)
	await andar(v, 90.0, func(): return k.trigo == 0)
	conferir(k.trigo == 0 and s.quantidade >= 106, "Com lugar de novo, o idoso recolhido entrega o que levava (%d)" % s.quantidade)
	await fim(v)

func queda_no_menu() -> void:
	var v = await ilha(4)
	v.process_mode = Node.PROCESS_MODE_PAUSABLE
	var arvore: Node3D = v.rotinas.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/arvore.glb"))[0]
	v.esgotar(arvore)
	for i in 5:
		await process_frame
	paused = true
	var pose: Transform3D = arvore.transform
	for i in 20:
		await process_frame
	conferir(is_instance_valid(arvore) and arvore.transform.is_equal_approx(pose), "Com o menu aberto, a árvore esgotada para no meio da queda")
	paused = false
	await fim(v)
