extends "res://tests/oficios_test.gd"

# Rodada das árvores e da mão (27 dez): mudas, rebrota, chuva, tipos, frutas, e a mão e o Tutu entregando tudo.
# Rodar: godot --headless --path godot --script res://tests/mata_test.gd (aceita nomes de casos)

const Mata = preload("res://mata.gd")
# As frutas estão desligadas no jogo (`mata.da_fruta`): estes casos ligam, pra função seguir inteira até voltar.
const COM_FRUTAS := ["comeco", "crescer", "tutu", "lenhador", "frutas", "apanhar", "guardado", "mistura"]

func testar() -> void:
	var lista := {comeco = comeco, crescer = crescer, parada = so_cresce_plantada, chuva = chuva, juntas = chuvas_juntas, teto = teto,
		rebrota = rebrota, longe = longe_da_vila, mao = mao_entrega_tudo, sobra = sobra_vira_pilha, obra = obra_recebe_tudo, tutu = tutu_leva_tudo,
		lenhador = lenhador_deixa_por_ultimo, tronco = tronco_vira_pilha, frutas = frutas_na_mao, apanhar = aldeao_apanha, guardado = save, fogo = fogo,
		fisica = muda_arremessada, cercada = cercada_nao_trava, mistura = trigo_no_cesto, conta = conta_da_madeira,
		desligadas = frutas_desligadas}
	var pedidos := OS.get_cmdline_user_args()
	for nome in lista:
		if pedidos.is_empty() or nome in pedidos:
			Mata.da_fruta = nome in COM_FRUTAS
			await lista[nome].call()
	conferir(casos == (lista.size() if pedidos.is_empty() else pedidos.size()), "Todos os casos foram até o fim")
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func e_pedra(n: Node3D) -> bool:
	return n.scene_file_path.ends_with("/pedra.glb")

func arvores(v, modelo := "") -> Array:
	return v.mata.arvores().filter(func(n): return modelo == "" or Mata.tipo(n) == modelo)

func pedra(v) -> Node3D:
	return v.rotinas.reservas.keys().filter(func(n): return e_pedra(n) and not v.pesada_demais(n))[0]

func passar(v, segundos: float) -> void:
	for i in ceili(segundos):
		v.mata.atualizar(1.0)

func na_grama(v) -> Vector3:
	var alvo: Node3D = arvores(v, "pinheiro").filter(func(n): return v.mata.longe_da_vila(plano(n.position)))[0]
	return v.mata.lugar(alvo.position, Vector2(4, 9))

func em_pilhas(v, tipo: String) -> int:
	return v.lenha.pilhas.values().filter(func(s): return s.tipo == tipo).reduce(func(a, s): return a + s.quantidade, 0)

func pegar(v, n: Node3D) -> void:
	v.lenha.cancelar(n)
	v.segurado = n
	v.origem = n.position
	v.pose_original = n.transform
	v.pego_no_ar = false
	v.na_mao = true
	v.apertou_em = v.tempo
	v.clique = Vector2(-99, -99)
	v.historico.clear()

func soltar_em(v, p: Vector3) -> void:
	v.segurado.position = p + Vector3.UP * 2.0
	v.largar(p)
	for i in 300:
		if v.voos.is_empty():
			break
		v.atualizar_voos(1.0 / 60)
		await physics_frame

# --- Crescer e nascer --------------------------------------------------------------------------------

func comeco() -> void:
	var v = await ilha()
	var soma := 0
	for n in arvores(v):
		soma += v.rotinas.reservas[n]
	conferir([36, 12, 5, 7] == ["pinheiro", "arvore", "arvore_b", "frutifera"].map(func(t): return arvores(v, t).size()) and soma == 716, "A ilha começa com 60 árvores e 716 madeiras (%d)" % soma)
	conferir(v.mata.mudas.is_empty() and v.mata.frutas.size() == 7 and v.mata.maduras().size() == 7, "Todas adultas, e as 7 frutíferas carregadas")
	await fim(v)

func crescer() -> void:
	var v = await ilha()
	for modelo in Mata.MADEIRA:
		var n: Node3D = v.mata.criar(modelo, na_grama(v))
		conferir(v.rotinas.reservas[n] == 1 and n.scale.x < 0.1, "%s nasce pequena, valendo 1" % modelo)
		passar(v, 300)
		var meio: int = v.rotinas.reservas[n]
		# Cortaram duas no meio do caminho: ela não devolve.
		v.rotinas.reservas[n] -= 2
		passar(v, 299)
		conferir(meio == Mata.MADEIRA[modelo] / 2 and n in v.mata.mudas, "Com 5 min vale a metade (%d), com 9:59 ainda é muda" % meio)
		passar(v, 2)
		conferir(n not in v.mata.mudas and v.rotinas.reservas[n] == Mata.MADEIRA[modelo] - 2 and is_equal_approx(n.scale.x, n.get_meta("porte") * v.Escala.ARVORE), "Com 10 min é adulta, sem as 2 que já tinham saído")
		conferir((n in v.mata.frutas) == (modelo == "frutifera"), "Só a frutífera passa a dar fruta")
		v.remover_arvore(n)
	conferir(v.mata.mudas.is_empty(), "Árvore tirada sai da conta")
	await fim(v)

func so_cresce_plantada() -> void:
	var v = await ilha()
	var n: Node3D = v.mata.criar("pinheiro", na_grama(v), 60.0)
	v.segurado = n
	passar(v, 60)
	conferir(v.mata.mudas[n] == 60.0, "Na mão não cresce")
	v.segurado = null
	n.rotation.z = PI / 2
	passar(v, 60)
	conferir(v.mata.mudas[n] == 60.0, "Deitada também não")
	n.rotation.z = 0.0
	v.definir_ritmo(0)
	v._physics_process(0.0)
	conferir(v.mata.mudas[n] == 60.0, "Nem em pausa")
	v.definir_ritmo(1)
	passar(v, 60)
	conferir(v.mata.mudas[n] == 120.0, "Plantada, cresce")
	await fim(v)

func chover(v, p: Vector3) -> void:
	v.milagres.chover(p)
	for i in 100:
		v.milagres.atualizar(0.1)

# O tipo da adulta de pé mais perto desta muda.
func da_mata_em_volta(v, muda: Node3D) -> String:
	var adultas: Array = arvores(v).filter(func(n): return n not in v.mata.mudas and not v.arvore_deitada(n))
	adultas.sort_custom(func(a, b): return a.position.distance_to(muda.position) < b.position.distance_to(muda.position))
	return Mata.tipo(adultas[0])

func chuva() -> void:
	var v = await ilha()
	var p := na_grama(v)
	var n: Node3D = v.mata.criar("pinheiro", p, 100.0)
	var adulta_antes: int = arvores(v).size()
	chover(v, p)
	var novas: Array = v.mata.mudas.keys().filter(func(m): return m != n)
	conferir(novas.size() == 2 and arvores(v).size() == adulta_antes + 2, "Uma chuva: 2 mudas (%d)" % novas.size())
	conferir(absf(v.mata.mudas[n] - 280.0) < 4.0, "E a que já estava lá adianta 3 min (%.0f s)" % (v.mata.mudas[n] - 100.0))
	conferir(novas.all(func(m): return v.mata.mudas[m] < 185.0 and v.rotinas.reservas[m] < 6), "As novas nascem mudas")
	conferir(novas.all(func(m): return Mata.tipo(m) == da_mata_em_volta(v, m)), "Do tipo da mata em volta %s" % [novas.map(Mata.tipo)])
	# Uma em cada tipo de mata: nasce igual à adulta mais perto, e não sempre a mesma.
	var nasceram := {}
	for modelo in Mata.MADEIRA:
		for tentativa in 60:
			var adultas: Array = arvores(v, modelo).filter(func(a): return a not in v.mata.mudas)
			var havia: Array = v.mata.mudas.keys()
			if nasceram.has(modelo) or not v.mata.brotar_na_chuva(adultas[tentativa % adultas.size()].position):
				continue
			var nova: Node3D = v.mata.mudas.keys().filter(func(m): return m not in havia)[0]
			if Mata.tipo(nova) != da_mata_em_volta(v, nova):
				conferir(false, "%s nasceu perto de %s" % [Mata.tipo(nova), da_mata_em_volta(v, nova)])
			nasceram[Mata.tipo(nova)] = true
			v.remover_arvore(nova)
	conferir(nasceram.size() == Mata.MADEIRA.size(), "Em cada mata, a dela %s" % [nasceram.keys()])
	await fim(v)

func chuvas_juntas() -> void:
	var v = await ilha()
	var p := na_grama(v)
	var n: Node3D = v.mata.criar("pinheiro", p)
	for i in 13:
		v.milagres.chover(p)
	for i in 100:
		v.milagres.atualizar(0.1)
	conferir(v.mata.mudas.has(n) and v.mata.mudas[n] < 190.0, "13 chuvas ao mesmo tempo molham como uma (%.0f s)" % v.mata.mudas.get(n, 600.0))
	await fim(v)

func teto() -> void:
	var v = await ilha()
	var p := na_grama(v)
	var base: Array = arvores(v, "pinheiro")
	# Uma bem debaixo da chuva; as outras caem onde o sorteio mandar.
	var debaixo: Node3D = v.mata.criar("pinheiro", p, 300.0)
	while arvores(v).size() < Mata.TETO:
		v.mata.criar("pinheiro", base.pick_random().position + Vector3(randf(), 0, randf()), 300.0)
	chover(v, p)
	v.mata.semente = 0.99
	for i in 100:
		v.mata.semear(100.0)
	conferir(arvores(v).size() == Mata.TETO, "Com %d ninguém espalha e a chuva não cria" % Mata.TETO)
	conferir(absf(v.mata.mudas[debaixo] - 300.0 - Mata.CHUVA_ADIANTA) < 4.0, "Mas ela ainda adianta as que existem")
	v.remover_arvore(v.mata.mudas.keys()[0])
	v.mata.semente = 0.99
	for i in 40:
		v.mata.semear(10.0)
		if arvores(v).size() == Mata.TETO:
			break
	conferir(arvores(v).size() == Mata.TETO, "Saiu uma, volta a nascer")
	await fim(v)

func rebrota() -> void:
	var v = await ilha()
	# Uma hora e meia de mata sem ninguém cortar.
	passar(v, 5400)
	conferir(arvores(v).size() == Mata.TETO, "Em 90 min sem corte a mata enche (%d)" % arvores(v).size())
	var tipos := ["pinheiro", "arvore", "arvore_b", "frutifera"].map(func(t): return arvores(v, t).size())
	conferir(tipos[0] >= 44 and tipos[3] <= 11, "Na mesma mistura do começo %s" % str(tipos))
	conferir(v.mata.mudas.keys().all(func(n): return v.mata.longe_da_vila(plano(n.position))), "Sempre longe da vila")
	var todas := arvores(v)
	var perto := 0
	for n in v.mata.mudas:
		for outra in todas:
			perto += int(outra != n and plano(n.position).distance_to(plano(outra.position)) < Mata.ENTRE_TRONCOS)
	conferir(perto == 0, "E nunca em cima de outra")
	# Mata raspada: sem adulta não volta nada.
	for n in arvores(v):
		v.remover_arvore(n)
	passar(v, 3600)
	conferir(arvores(v).is_empty(), "Sem nenhuma adulta, não rebrota")
	conferir(v.mata.brotar_na_chuva(v.solo_em(v.centro_da_praca() + Vector3(45, 0, 0))) and Mata.tipo(arvores(v)[0]) == "arvore", "Só a chuva traz de volta, da comum")
	await fim(v)

func longe_da_vila() -> void:
	var v = await ilha()
	var casa: Node3D = v.construcao.casas_em_ordem()[0]
	conferir(not v.mata.longe_da_vila(plano(casa.position) + Vector2(6, 0)) and not v.mata.longe_da_vila(v.cidade.praca.centro), "Do lado de casa e da praça, não")
	var praca = v.cidade.praca
	var beira := func(longe): return range(24).filter(func(i): return v.construcao.na_praca(praca.centro + Vector2.from_angle(TAU * i / 24) * (praca.raio + longe), -Mata.LONGE_DO_LOTE)).size()
	conferir(beira.call(6.0) == 24 and beira.call(8.5) == 0, "A folga da praça vai pra fora da beira")
	# Só a praça: sem os prédios e as ruas, que também afastam a mata.
	var guardados := [v.fixos.duplicate(), v.construcao.vias.duplicate()]
	v.fixos.clear()
	v.construcao.vias.clear()
	conferir(range(24).all(func(i): return not v.mata.longe_da_vila(praca.centro + Vector2.from_angle(TAU * i / 24) * (praca.raio + 6.0))), "A 6 m da beira da praça, em volta toda, não nasce")
	v.fixos.assign(guardados[0])
	v.construcao.vias.assign(guardados[1])
	Pronta.rua(v, 3.2, 14.0)
	var via = v.construcao.vias.back()
	conferir(not v.mata.longe_da_vila((via.a + via.b) * 0.5 + (via.b - via.a).orthogonal().normalized() * 4.0), "Do lado da rua, não")
	var n: Node3D = v.mata.criar("pinheiro", v.solo_em(casa.position + Vector3(8, 0, 0)), 0.0)
	passar(v, 30)
	conferir(v.mata.mudas[n] == 30.0, "Plantada perto de casa, cresce do mesmo jeito")
	await fim(v)

# A única adulta do tipo que mais falta, cercada, não segura a mata (GPTÉCO, 27 dez).
func cercada_nao_trava() -> void:
	var v = await ilha()
	var raras: Array = arvores(v, "arvore_b")
	for n in raras.slice(1):
		v.remover_arvore(n)
	var unica: Node3D = raras[0]
	for n in arvores(v, "pinheiro"):
		v.remover_arvore(n)
	var recusas := 0
	# Até não sobrar fresta: com poucas recusas seguidas, às vezes uma semente ainda achava lugar.
	while recusas < 400:
		var onde = v.mata.lugar(unica.position, Mata.ALCANCE_DA_SEMENTE, true)
		recusas = recusas + 1 if onde == null else 0
		if onde != null:
			v.mata.criar("pinheiro", onde)
	var antes := arvores(v).size()
	for i in 12:
		v.mata.semente = 1.0
		v.mata.semear(0.0)
	conferir(arvores(v, "arvore_b").size() == 1 and arvores(v).size() >= antes + 9, "Cercada, a semente vai pra outro tipo (%d de 12)" % (arvores(v).size() - antes))
	await fim(v)

# --- Entregar tudo -----------------------------------------------------------------------------------

func mao_entrega_tudo() -> void:
	var v = await ilha()
	var a: Node3D = Pronta.armazem(v)
	Pronta.estoque(v).madeira = 0
	Pronta.estoque(v).pedra = 0
	var soma := 0
	for modelo in Mata.MADEIRA:
		var n: Node3D = arvores(v, modelo)[0]
		soma += v.rotinas.reservas[n]
		pegar(v, n)
		await soltar_em(v, a.position)
	conferir(soma == 54 and Pronta.estoque(v).madeira == 54 and em_pilhas(v, "madeira") == 0, "Uma de cada tipo no armazém: 10 + 16 + 16 + 12 (%d)" % Pronta.estoque(v).madeira)
	pegar(v, pedra(v))
	await soltar_em(v, a.position)
	conferir(Pronta.estoque(v).pedra == 20 and em_pilhas(v, "pedra") == 0, "Uma pedra inteira: 20 (%d)" % Pronta.estoque(v).pedra)
	var usada: Node3D = arvores(v, "pinheiro")[0]
	v.rotinas.reservas[usada] = 3
	pegar(v, usada)
	await soltar_em(v, a.position)
	conferir(Pronta.estoque(v).madeira == 57, "A que já tinham cortado entrega só o que resta")
	await fim(v)

func sobra_vira_pilha() -> void:
	var v = await ilha()
	var a: Node3D = Pronta.armazem(v)
	for tipo in ["madeira", "pedra"]:
		var s = v.armazens.saldo(a, tipo)
		s.quantidade = s.limite - 1
		var antes: int = v.armazens.total(tipo)
		var levou := 0
		# Enche o pátio e passa dele: nada se perde.
		for i in 4:
			var n: Node3D = pedra(v) if tipo == "pedra" else arvores(v, "arvore")[0]
			levou += v.rotinas.reservas[n]
			pegar(v, n)
			await soltar_em(v, a.position)
		conferir(s.quantidade == s.limite and v.armazens.total(tipo) == antes + levou, "%s: enche o armazém e o resto fica em pilhas (%d de %d)" % [tipo, v.armazens.total(tipo) - antes, levou])
		conferir(v.lenha.pilhas.keys().all(func(n): return v.lenha.pilhas[n].quantidade <= v.lenha.MAX_PILHA), "Nenhuma passa de 16")
	var ps: Array = v.lenha.pilhas.keys()
	var juntas := 0
	for i in ps.size():
		for k in range(i + 1, ps.size()):
			juntas += int(ps[i].position.distance_to(ps[k].position) < 1.0)
	conferir(juntas == 0, "E nenhuma nasce em cima da outra")
	await fim(v)

func obra_recebe_tudo() -> void:
	var v = await ilha()
	var o := obra(v, "Armazém")
	var n: Node3D = arvores(v, "arvore")[0]
	pegar(v, n)
	v.largar(o.alvo)
	conferir(o.entregue.madeira == mini(16, o.custo.madeira) and em_pilhas(v, "madeira") == 16 - o.entregue.madeira, "Árvore na obra: o que falta entra, o resto fica ao lado (%d e %d)" % [o.entregue.madeira, em_pilhas(v, "madeira")])
	pegar(v, pedra(v))
	v.largar(o.alvo)
	conferir(o.entregue.pedra == o.custo.pedra and em_pilhas(v, "pedra") == 20 - o.custo.pedra and v.mao_vazia(), "Pedra também (%d e %d)" % [o.entregue.pedra, em_pilhas(v, "pedra")])
	await fim(v)

func tutu_leva_tudo() -> void:
	var v = await ilha()
	var t = v.tutu
	var a: Node3D = Pronta.armazem(v)
	var s = v.armazens.saldo(a, "madeira")
	s.quantidade = 0
	var n: Node3D = arvores(v, "arvore")[0]
	t.arvore = n
	t.corpo.position = n.position + Vector3(0.5, 0, 0)
	t.atualizar(0.05, null)
	conferir(t.carga == n and s.a_caminho == 16, "Tutu reserva lugar pra árvore inteira (%d)" % s.a_caminho)
	for i in 4000:
		t.atualizar(0.05, null)
		if t.carga == null:
			break
	conferir(s.quantidade == 16 and n not in v.rotinas.reservas and em_pilhas(v, "madeira") == 0, "E entrega as 16")
	conferir(t.sem_buscar > 100.0, "Depois descansa")
	# Só busca a que cabe inteira, nunca muda, e frutífera por último.
	s.quantidade = 89
	t.corpo.position = arvores(v, "arvore")[0].position
	t.buscar()
	conferir(t.arvore != null and v.rotinas.reservas[t.arvore] <= 11, "Com 11 vagas, só um pinheiro serve")
	s.quantidade = 0
	for m in arvores(v):
		if Mata.tipo(m) != "frutifera":
			v.remover_arvore(m)
	var f: Node3D = arvores(v)[0]
	v.mata.criar("arvore", na_lateral(v, f), 599.0)
	t.corpo.position = f.position
	t.buscar()
	conferir(t.arvore == f, "Muda ele deixa crescer; sem comum, leva a frutífera")
	await fim(v)

func na_lateral(v, n: Node3D) -> Vector3:
	return v.mata.lugar(n.position, Vector2(4, 9))

func lenhador_deixa_por_ultimo() -> void:
	var v = await ilha(6)
	Pronta.estoque(v).madeira = 0
	var perto: Node3D = v.mata.criar("arvore", chao(v, plano(Pronta.armazem(v).position) + Vector2(9, 0)), 300.0)
	todos(v, Oficios.LENHADOR)
	parados(v)
	var erradas := 0
	for i in 600:
		v._physics_process(DT)
		for m in v.rotinas.moradores:
			erradas += int(m.fonte != null and (m.fonte in v.mata.mudas or m.fonte in v.mata.frutas))
	conferir(erradas == 0 and v.armazens.total("madeira") > 0, "Com comum adulta na ilha, ninguém toca em muda nem frutífera (a muda estava do lado do armazém)")
	for n in arvores(v):
		if n not in v.mata.mudas and n not in v.mata.frutas:
			v.remover_arvore(n)
	var nova: Node3D = v.mata.criar("arvore", chao(v, plano(Pronta.armazem(v).position) + Vector2(9, 5)), 10.0)
	parados(v)
	var visto := {}
	for i in 600:
		v._physics_process(DT)
		for m in v.rotinas.moradores:
			if m.fonte in v.rotinas.reservas:
				visto[m.fonte] = true
	conferir(visto.keys().any(func(n): return is_instance_valid(n) and n in v.mata.frutas), "Acabaram as comuns: aí vão as frutíferas")
	conferir(nova not in visto and perto not in visto, "Muda ninguém corta, nem a grande")
	await fim(v)

func tronco_vira_pilha() -> void:
	var v = await ilha(4)
	var n: Node3D = arvores(v, "arvore")[0]
	n.position = chao(v, plano(Pronta.armazem(v).position) + Vector2(12, 0))
	n.rotation.z = PI / 2
	v.lenha.marcar(n, true)
	Pronta.estoque(v).madeira = 40
	todos(v, Oficios.LENHADOR)
	parados(v)
	v.rotinas.moradores[0].fonte = n
	v.lenha.cortar(v.rotinas.moradores[0])
	conferir(em_pilhas(v, "madeira") == 16 and n not in v.rotinas.reservas, "Tronco caído vira pilha com as 16")
	await fim(v)

func conta_da_madeira() -> void:
	# Cinco minutos de vila com lenhador, pedreiro, Tutu e mão ao mesmo tempo: só muda de lugar, nunca some nem dobra.
	var v = await ilha(12)
	for i in 12:
		v.oficios.dar(v.rotinas.moradores[i], [Oficios.LENHADOR, Oficios.PEDREIRO, ""][i % 3])
	v.tutu.espera = 1.0
	v.deus.tutu.acoes.madeira.vontade = 1.0
	v.mata.semente = -1e9
	Pronta.estoque(v).madeira = 20
	Pronta.estoque(v).pedra = 0
	var soma := func() -> Array:
		var s := {"madeira": v.armazens.total("madeira"), "pedra": v.armazens.total("pedra")}
		for n in v.rotinas.reservas.keys().filter(func(x): return x not in v.mata.mudas): # a muda que o lenhador plantou não veio de lugar nenhum
			s["pedra" if e_pedra(n) else "madeira"] += v.rotinas.reservas[n]
		for m in v.rotinas.moradores:
			if m.carga > 0:
				s[m.tipo] += m.carga
		return s.values()
	var antes: Array = soma.call()
	var erros := []
	var levadas := 0
	for i in 3000:
		if i % 300 == 150 and v.mao_vazia():
			var n: Node3D = pedra(v) if i % 600 == 150 else arvores(v).filter(func(a): return a != v.tutu.carga and a not in v.voos)[0]
			v.lenha.cancelar(n)
			v.pousar(n, Pronta.armazem(v).position, Vector3.ZERO)
			levadas += 1
		v._physics_process(DT)
		if soma.call() != antes:
			erros.append([i, soma.call(), antes])
			antes = soma.call()
	conferir(erros.is_empty() and levadas >= 8, "Madeira e pedra sempre fecham (%d pela mão) %s" % [levadas, str(erros.slice(0, 4))])
	await fim(v)

# --- Frutas ------------------------------------------------------------------------------------------

func olhar(v, n: Node3D) -> Vector2:
	v.destino_da_camera = null
	v.alvo = n.position + Vector3.UP * 3.0
	v.distancia = 22.0
	v.inclinacao = 1.0
	v.atualizar_camera()
	return v.camera.unproject_position(v.alvo)

# O clique de verdade, pela fila de eventos.
func clicar(v, tela: Vector2) -> void:
	v.historico.clear()
	for apertado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = apertado
		e.position = tela
		v.eventos.append(e)
		v._physics_process(0.0166)

func frutas_na_mao() -> void:
	var v = await ilha()
	for m in v.rotinas.moradores:
		m.esperar()
		m.disponivel_em = INF
	var f: Array = arvores(v, "frutifera")
	clicar(v, olhar(v, f[0]))
	conferir(v.colheita.na_mao() == 2 and f[0].position.distance_to(v.segurado.position) < 20.0 and f[0] in v.rotinas.reservas, "O primeiro clique tira as frutas, e a árvore fica")
	conferir(plano(v.origem).distance_to(plano(f[0].position)) < 3.0, "Largada ali mesmo, fica ao pé da árvore")
	conferir(v.mata.frutas[f[0]] < 1.0 and not f[0].get_node("Frutas").visible, "Elas somem da copa")
	clicar(v, olhar(v, f[1]))
	conferir(v.colheita.na_mao() == 4 and v.segurado.get_meta("fruta", false), "Clicando em outra, junta na mão (%d)" % v.colheita.na_mao())
	var antes: int = v.celeiros.saldo(Pronta.celeiro(v)).quantidade
	v.historico.clear()
	v.largar(Pronta.celeiro(v).position)
	conferir(v.celeiros.saldo(Pronta.celeiro(v)).quantidade == antes + 4 and v.mao_vazia(), "No celeiro vale como comida")
	conferir("colheita" not in v.essencia.cumpridos(), "Sem contar como a primeira colheita de trigo")
	clicar(v, olhar(v, f[0]))
	conferir(v.segurado == f[0], "Sem fruta, o clique pega a árvore")
	v.segurado = null
	v.na_mao = false
	passar(v, 599)
	conferir(not v.mata.madura(f[0]), "9:59 depois ainda não")
	passar(v, 2)
	conferir(v.mata.madura(f[0]) and f[0].get_node("Frutas").visible, "Com 10 min, carregada de novo")
	await fim(v)

# Trigo e fruta na mesma pilha: vale como trigo, e guardar paga a primeira colheita (GPTÉCO, 27 dez).
func trigo_no_cesto() -> void:
	for caso in ["trigo no cesto", "cesto no trigo", "só fruta", "trigo das costas no cesto", "trigo na obra"]:
		var v = await ilha()
		for m in v.rotinas.moradores:
			m.esperar()
			m.disponivel_em = INF
		var casa: Node3D = v.construcao.casas_em_ordem().filter(func(n): return v.celeiros.proximo(plano(n.position)) == null)[0]
		var ao_lado = v.lugar_ao_lado(v.predio_embaixo(plano(casa.position), 0.7), plano(casa.position), 0.7, casa)
		var de_fruta: bool = caso != "cesto no trigo"
		var pilha: Node3D = v.lenha.criar(ao_lado, 2 if de_fruta else 12, false, "trigo", false, de_fruta)
		if caso == "trigo das costas no cesto":
			v.celeiros.por_no_chao(12, pilha.position)
		elif caso == "trigo na obra":
			# Solto no lote de uma obra, o trigo vai pro cesto que está do lado dela.
			var o := obra(v, "Casa")
			var de := plano(o.alvo)
			pilha.position = v.lugar_ao_lado_da_obra(o, de, 0.7)
			var solta: Node3D = v.lenha.criar(o.alvo, 12, false, "trigo")
			v.segurado = solta
			v.suprimentos.largar_ao_lado(o, solta, de)
		else:
			var solta: Node3D = v.lenha.criar(v.solo_em(casa.position), 12 if caso == "trigo no cesto" else 2, false, "trigo", false, caso != "trigo no cesto")
			v.lenha.soltar(solta, v.solo_em(casa.position))
		conferir(em_pilhas(v, "trigo") == (4 if caso == "só fruta" else 14) and v.lenha.pilhas[pilha].quantidade == em_pilhas(v, "trigo"), "%s: junta numa pilha só" % caso)
		conferir(pilha.get_meta("fruta", false) == (caso == "só fruta"), "%s: a marca de fruta %s" % [caso, "fica" if caso == "só fruta" else "não fica"])
		v.colheita.entregar(pilha, Pronta.celeiro(v))
		conferir(("colheita" in v.essencia.cumpridos()) == (caso != "só fruta"), "%s: a primeira colheita %s" % [caso, "não conta" if caso == "só fruta" else "conta"])
		v.queue_free()
		await process_frame
	casos += 1

func aldeao_apanha() -> void:
	var v = await ilha(8)
	parados(v)
	v.mata.semente = -1e9
	var celeiro = v.celeiros.saldo(Pronta.celeiro(v))
	var antes: int = celeiro.quantidade
	todos(v, Oficios.CONSTRUTOR)
	parados(v)
	andar(v, 60.0)
	conferir(celeiro.quantidade == antes and v.mata.maduras().size() == 7, "Quem tem ofício não apanha")
	todos(v, "")
	var dobrado := {n = 0}
	andar(v, 400.0, func():
		var fontes: Array = v.rotinas.moradores.filter(func(m): return m.fonte in v.mata.frutas).map(func(m): return m.fonte)
		for n in fontes:
			dobrado.n += int(fontes.count(n) > 1)
		return celeiro.quantidade >= antes + 14)
	conferir(celeiro.quantidade == antes + 14 and dobrado.n == 0, "Os livres trazem as 14, sem dois na mesma árvore (%d)" % (celeiro.quantidade - antes))
	# Quem apanhou fruta e virou agricultor recolhe a pilha de trigo (revisão: ficava parado nela pra sempre).
	todos(v, Oficios.AGRICULTOR)
	parados(v)
	var pilha: Node3D = v.lenha.criar(v.solo_em(Pronta.celeiro(v).position + Vector3(9, 0, 9)), 6, false, "trigo")
	antes = celeiro.quantidade
	andar(v, 90.0, func(): return celeiro.quantidade >= antes + 6)
	conferir(pilha not in v.lenha.pilhas and celeiro.quantidade == antes + 6, "Quem apanhava, de agricultor, guarda a pilha de trigo (%d)" % (celeiro.quantidade - antes))
	todos(v, "")
	parados(v)
	# Celeiro cheio: as frutas esperam no pé.
	for n in v.mata.frutas:
		v.mata.frutas[n] = Mata.FRUTIFICAR
	celeiro.quantidade = celeiro.limite
	andar(v, 60.0)
	conferir(v.mata.maduras().size() == 7, "Celeiro cheio: ninguém tira")
	await fim(v)

# A chave desligada, como está no jogo: a frutífera é árvore comum pra todo mundo (Jean, 29 dez).
func frutas_desligadas() -> void:
	# Um save do tempo das frutas, com cesto nas costas e no chão.
	Mata.da_fruta = true
	var velha = await ilha(6)
	velha.rotinas.moradores[0].trigo = 4
	velha.rotinas.moradores[0].fruta = true
	velha.lenha.criar(na_grama(velha), 6, false, "trigo", false, true)
	var caminho := "user://mata_test.save"
	var d: Dictionary = Arquivo.capturar(velha)
	conferir(d.fontes.filter(func(x): return x.has("fruta")).size() == 7 and Arquivo.gravar(caminho, d), "Save com 7 carregadas")
	velha.queue_free()
	await process_frame
	Mata.da_fruta = false
	var sem_fruta := func(v) -> bool:
		return v.mata.frutas.is_empty() and arvores(v, "frutifera").all(func(n): return n.get_node_or_null("Frutas") == null)
	var w = await abrir(Arquivo.ler(caminho))
	conferir(arvores(w, "frutifera").size() == 7 and sem_fruta.call(w), "Aberto, as 7 árvores ficam e as frutas não")
	conferir(w.rotinas.moradores[0].fruta and w.rotinas.moradores[0].trigo == 4 and em_pilhas(w, "trigo") == 6, "A comida já colhida continua lá")
	w.celeiros.consumindo = false
	todos(w, Oficios.AGRICULTOR)
	var celeiro = w.celeiros.saldo(Pronta.celeiro(w))
	var antes: int = celeiro.quantidade
	andar(w, 240.0, func(): return celeiro.quantidade >= antes + 10)
	conferir(celeiro.quantidade == antes + 10, "E vai pro celeiro (%d de 10)" % (celeiro.quantidade - antes))
	conferir(Arquivo.capturar(w).fontes.all(func(x): return not x.has("fruta")), "Salvando de novo, nenhuma fruta")
	# Religada um dia, a frutífera desse save volta a dar, do zero.
	Arquivo.gravar(caminho, Arquivo.capturar(w))
	w.queue_free()
	await process_frame
	Mata.da_fruta = true
	w = await abrir(Arquivo.ler(caminho))
	conferir(w.mata.frutas.size() == 7 and w.mata.maduras().is_empty(), "Religando, as 7 voltam a dar, do zero")
	w.queue_free()
	await process_frame
	Mata.da_fruta = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))

	var v = await ilha(6)
	todos(v, "")
	parados(v)
	var f: Node3D = arvores(v, "frutifera")[0]
	conferir(v.mata.pra_cortar(lista_de(arvores(v))).has(f), "Lenhador corta ela junto com as outras")
	for m in v.rotinas.moradores:
		m.esperar()
		m.disponivel_em = INF
	var tela := olhar(v, f)
	conferir(range(40).all(func(i): return v.mata.dica(f, tela, 0.1) == ""), "Parar a mão nela não mostra dica")
	clicar(v, tela)
	conferir(v.segurado == f and v.rotinas.reservas[f] == 12, "O primeiro clique já pega a árvore, com as 12 de madeira")
	v.segurado = null
	v.na_mao = false
	# Com uma comum mais longe, o Tutu vai na frutífera do lado dele.
	v.tutu.corpo.position = f.position
	v.tutu.buscar()
	conferir(v.tutu.arvore == f, "O Tutu também")
	v.tutu.arvore = null
	v.mata.semente = -1e9
	v.mata.criar("frutifera", na_grama(v), 590.0)
	passar(v, 1300)
	conferir(arvores(v, "frutifera").size() == 8 and sem_fruta.call(v), "Partida nova, muda que cresceu e 20 min depois: nenhuma dá fruta")
	await fim(v)

func lista_de(nos: Array) -> Array[Node3D]:
	var lista: Array[Node3D] = []
	lista.assign(nos)
	return lista

func abrir(d: Dictionary):
	var w = preload("res://avora.tscn").instantiate()
	w.praca_salva = Arquivo.praca_de(d)
	root.add_child(w)
	w.set_physics_process(false)
	await physics_frame
	await physics_frame
	w.rotinas.preparar_mapa()
	conferir(Arquivo.restaurar(w, d), "Abriu")
	return w

# --- Save, fogo e física -----------------------------------------------------------------------------

func save() -> void:
	var v = await ilha(6)
	var p: Node3D = v.mata.criar("pinheiro", na_grama(v), 250.0)
	var f: Array = arvores(v, "frutifera")
	v.mata.colher(f[0])
	v.mata.semente = -1.0
	passar(v, 100)
	v.mata.semente = 0.4
	var m = v.rotinas.moradores[0]
	m.trigo = 4
	m.fruta = true
	var cesto: Node3D = v.lenha.criar(na_grama(v), 6, false, "trigo", false, true)
	var onde := cesto.position
	var caminho := "user://mata_test.save"
	conferir(Arquivo.gravar(caminho, Arquivo.capturar(v)), "Gravou")
	var d := Arquivo.ler(caminho)
	conferir(not d.is_empty(), "O save é válido")
	var w = await abrir(d)
	var q: Array = w.mata.mudas.keys()
	conferir(q.size() == 1 and w.mata.mudas[q[0]] == 350.0 and w.rotinas.reservas[q[0]] == v.rotinas.reservas[p] and q[0].transform.is_equal_approx(p.transform), "A muda volta igual (%s)" % str(w.mata.mudas.values()))
	conferir(w.mata.frutas.values().count(100.0) == 1 and w.mata.maduras().size() == 6 and w.mata.semente == 0.4, "As frutas e a próxima semente também")
	conferir(w.rotinas.moradores[0].fruta and w.rotinas.moradores[0].trigo == 4, "O cesto nas costas")
	conferir(w.lenha.pilhas.keys().any(func(n): return n.get_meta("fruta", false) and n.position.is_equal_approx(onde)), "E o do chão")
	w.mata.atualizar(251.0)
	conferir(w.mata.mudas.is_empty(), "E ela termina de crescer")
	w.queue_free()
	for estrago in [["muda", 700.0], ["muda", -1.0], ["fruta", 1], ["porte", 9.0]]:
		var ruim: Dictionary = d.duplicate(true)
		for fonte in ruim.fontes:
			if fonte.has(estrago[0]):
				fonte[estrago[0]] = estrago[1]
		Arquivo.gravar(caminho, ruim)
		conferir(Arquivo.ler(caminho).is_empty(), "Save com %s = %s não abre" % estrago)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	await fim(v)

func fogo() -> void:
	var v = await ilha()
	var p := na_grama(v)
	var n: Node3D = v.mata.criar("pinheiro", p, 200.0)
	v.milagres.explodir(p)
	conferir(n in v.milagres.incendios, "Muda pega fogo")
	passar(v, 10)
	conferir(v.mata.mudas[n] == 200.0, "Queimando não cresce")
	for i in 60:
		v.milagres.atualizar(0.1)
	conferir(n not in v.mata.mudas and n not in v.rotinas.reservas, "E some das duas contas")
	await fim(v)

func muda_arremessada() -> void:
	var v = await ilha()
	for idade in [0.5, 60.0, 400.0]:
		var n: Node3D = v.mata.criar("pinheiro", na_grama(v), idade)
		var escala := n.scale
		v.segurado = n
		v.iniciar_queda(Vector3(12, 9, 4))
		for i in 900:
			v.atualizar_voos(1.0 / 60)
			await physics_frame
			if v.voos.is_empty():
				break
		conferir(v.voos.is_empty() and (n not in v.rotinas.reservas or (n.scale.is_equal_approx(escala) and v.mata.mudas[n] == idade)), "Muda de %.0f s arremessada para e mantém o tamanho" % idade)
		if n in v.rotinas.reservas:
			var solo = v.solo_em(n.position)
			conferir(solo != null and absf(n.position.y - solo.y) < 2.5, "No chão")
			v.remover_arvore(n)
	await fim(v)
