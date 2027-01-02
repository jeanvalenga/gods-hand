extends "res://tests/cura_test.gd"

# Milagre da Gravidade (Jean, 2 jan 2027): fé, limites, recurso e gente sem misturar, 8 s, depósito, arremesso, arrancar árvore,
# reservas, obra e armazém, save no meio e peso.
# godot --headless --path godot --script res://tests/gravidade_test.gd [-- erguer_caso]
const Gravidade = preload("res://gravidade.gd")
const Mata = preload("res://mata.gd")
const DA_GRAVIDADE := ["erguer_custo", "erguer_limite", "erguer_quem", "erguer_sem_misturar", "erguer_sem_trigo", "erguer_tempo", "erguer_deposito", "erguer_reservas",
	"erguer_arremesso", "erguer_gente_arremessada", "erguer_arrancar", "erguer_arrancar_cheia", "erguer_veda", "erguer_armazem", "erguer_obra", "erguer_oficio",
	"erguer_largar", "erguer_mao", "erguer_alcance", "erguer_borda_tronco", "erguer_borda_solta", "erguer_borda_arremesso", "erguer_borda_save", "erguer_save", "erguer_save_estragado", "erguer_jogando", "erguer_trezentos",
	"erguer_ramo", "erguer_casca", "erguer_roda", "erguer_fios", "erguer_some", "erguer_cores", "erguer_pausa", "erguer_botoes"]
const AQUI := Vector2(54, 75)

# Só o chão em volta do ponto, com a vila parada.
func limpo(gente := 16) -> Node3D:
	preload("res://alcance.gd").livre = true
	var v = await ilha(gente)
	for m in v.rotinas.moradores:
		m.corpo.position = lugar(v, 20, 20)
		m.esperar()
	esvaziar(v)
	v.rotinas.fe = 500.0
	return v

func esvaziar(v) -> void:
	for n in v.rotinas.reservas.keys():
		if v.rotinas.plano(n.position).distance_to(AQUI) < 30.0:
			v.remover_arvore(n)
	for n in v.lenha.pilhas.keys():
		if v.rotinas.plano(n.position).distance_to(AQUI) < 30.0:
			v.lenha.pilhas[n].quantidade = 0
			v.lenha.atualizar(n)

func em(v, dx := 0.0, dz := 0.0) -> Vector3:
	return v.solo_em(Vector3(AQUI.x + dx, 0, AQUI.y + dz))

func g(v):
	return v.milagres.gravidade

func abrir(v, onde: Vector3) -> void:
	v.chao_do_quadro = onde
	escolher(v, "Gravidade")
	clique(v, Vector2(720, 300), true, onde)

func largar(v, onde: Vector3) -> void:
	clique(v, Vector2(720, 300), false, onde)

# A mão, o milagre e os voos, sem o resto da vila.
func segurar(v, segundos: float, onde = null) -> void:
	if onde != null:
		v.chao_do_quadro = onde
	for i in roundi(segundos / PASSO):
		v.tempo += PASSO
		v.atualizar_voos(PASSO)
		v.milagres.atualizar(PASSO)
		v.mao.atualizar(v, v.alcance.da_mao(v.chao_do_quadro), PASSO)
		v.milagres.seguir_mao()

func da_esfera(v, nome: String) -> Variant:
	return g(v).visual.tinta.get_shader_parameter(nome)

# Mão rápida: `velocidade` em m/s no chão.
func arremessar(v, onde: Vector3, velocidade: float) -> void:
	v.historico.clear()
	v.amostrar(onde - Vector3(velocidade * 0.1, 0, 0))
	v.tempo += 0.1
	largar(v, onde)

func material(v, tipo: String) -> int:
	var n := no_chao(v, tipo)
	for a in v.rotinas.reservas:
		if a.scene_file_path.ends_with("/pedra.glb") == (tipo == "pedra") and tipo != "trigo":
			n += v.rotinas.reservas[a]
	return n

func tudo(v) -> Array:
	return ["madeira", "pedra", "trigo"].map(func(t): return material(v, t))

func pedra_em(v, p: Vector3, tamanho := 0.5) -> Node3D:
	var n: Node3D = load("res://modelos/pedra.glb").instantiate()
	v.add_child(n)
	n.scale = Vector3.ONE * tamanho
	n.position = p
	v.registrar(n)
	v.rotinas.reservas[n] = 20
	return n

func pessoas(v, quantas: int, onde: Vector2) -> Array:
	var lista: Array = v.rotinas.moradores.filter(func(m): return not m.crianca and not m.idoso and m.gravida_ate < 0.0).slice(0, quantas)
	for k in lista.size():
		por_em(v, lista[k], onde + Vector2.from_angle(TAU * k / quantas) * 1.5)
	return lista

func erguer_custo() -> void:
	var v = await limpo()
	var m = v.milagres
	v.rotinas.fe = 99.0
	m.mirar(null)
	conferir(m.barra.get_node("Gravidade").disabled and not m.barra.get_node("Cura").disabled, "Com 99 de fé a Gravidade fica apagada")
	abrir(v, em(v))
	conferir(not g(v).aberta and m.escolha == "", "E não abre")
	v.rotinas.fe = 120.0
	abrir(v, em(v))
	m.mirar(em(v))
	m.seguir_mao()
	conferir(g(v).aberta and g(v).visual.roda.visible and not m.mira.visible, "Com 100 abre, e a roda dela aparece")
	segurar(v, 12.0)
	conferir(g(v).aberta and v.rotinas.fe == 120.0, "Sem nada em volta, o tempo não corre e a fé não sai")
	largar(v, em(v))
	conferir(not g(v).aberta and m.escolha == "Gravidade" and v.rotinas.fe == 120.0, "Soltar vazia não custa e ela continua escolhida")
	v.lenha.criar(em(v, 2), 4)
	clique(v, Vector2(720, 300), true, em(v))
	segurar(v, 1.0)
	conferir(v.rotinas.fe == 20.0 and g(v).carga() == 4, "Entrou o primeiro: 100 de fé, uma vez")
	largar(v, em(v))
	segurar(v, 4.0)
	conferir(m.escolha == "" and v.rotinas.fe == 20.0 and "Gravidade" in v.deus.lancados, "Soltou com carga: sai da mão")
	conferir(not v.essencia.CONHECIMENTOS.values().any(func(c): return c.get("milagre", "") == "Gravidade"), "O Tutu não aprende")
	await fim(v)

func erguer_limite() -> void:
	var v = await limpo()
	v.lenha.criar(em(v, 1), 9)
	v.lenha.criar(em(v, 0, 4), 7, false, "pedra")
	var ultima: Node3D = v.lenha.criar(em(v, -6), 8)
	var fora: Node3D = v.lenha.criar(em(v, 0, -9.3), 5)
	var antes := tudo(v)
	abrir(v, em(v))
	segurar(v, 2.0)
	conferir(g(v).carga() == 20 and g(v).itens.size() == 3, "Cabem 20 de material (%d em %d)" % [g(v).carga(), g(v).itens.size()])
	conferir(v.lenha.pilhas[ultima].quantidade == 4 and not g(v).tem(ultima), "A pilha mais longe divide: 4 sobem e 4 ficam")
	conferir(not g(v).tem(fora), "A 9,3 m, nada")
	conferir(tudo(v) == antes, "Nada se perde na conta %s" % [tudo(v)])
	conferir(perto(da_esfera(v, "cheio"), 1.0), "O ramo fecha")
	var c: Vector3 = g(v).centro
	conferir(g(v).itens.all(func(i): return i.no.position.y > em(v).y + 1.0 and i.no.position.distance_to(c) < 3.5), "Sobem e ficam em volta da esfera")
	var onde: Vector3 = g(v).itens[0].no.position
	segurar(v, 0.5)
	conferir(onde.distance_to(g(v).itens[0].no.position) > 0.5, "E giram")
	largar(v, em(v))
	segurar(v, 5.0)
	# A pedra solta é inteira: 20 enche tudo, e com qualquer coisa dentro não cabe mais.
	esvaziar(v)
	var pedra := pedra_em(v, em(v, 3))
	abrir(v, em(v))
	segurar(v, 1.0)
	conferir(g(v).tem(pedra) and g(v).carga() == 20, "Pedra solta inteira")
	largar(v, em(v))
	segurar(v, 5.0)
	conferir(pedra not in v.voos and pedra.position.distance_to(em(v)) < 3.0 and v.rotinas.reservas[pedra] == 20, "E pousa inteira")
	v.lenha.criar(em(v, 0.5), 2)
	abrir(v, em(v, 1))
	segurar(v, 1.0)
	conferir(g(v).carga() == 2 and not g(v).tem(pedra), "Com 2 dentro, a pedra de 20 não cabe e não divide")
	largar(v, em(v))
	await fim(v)

func erguer_quem() -> void:
	var v = await limpo()
	var quatro := pessoas(v, 6, AQUI)
	abrir(v, em(v))
	segurar(v, 2.0)
	v.rotinas.atualizar(PASSO)
	conferir(g(v).itens.size() == 4 and g(v).carga() == 20, "No máximo 4 pessoas, 5 cada")
	conferir(quatro.filter(func(m): return m.estado == "suspenso").size() == 4, "No ar, ninguém trabalha")
	var ferido = g(v).itens[0].m
	deixar_com(v, ferido, 0.4)
	v.milagres.cura.abrir(em(v))
	segurar(v, 1.0)
	conferir(perto(v.vida.parte(ferido), 0.45, 0.004), "A névoa da Cura vale pra quem gira em cima dela")
	deixar_com(v, ferido, 1.0)
	largar(v, em(v))
	segurar(v, 5.0)
	v.rotinas.atualizar(PASSO)
	conferir(quatro.all(func(m): return m.corpo not in v.voos and m.estado != "suspenso" and m.estado != "caido" and v.vida.inteiro(m)), "Pousadas de pé, sem um arranhão")
	for m in v.rotinas.moradores:
		por_em(v, m, Vector2(20, 20))
	var t := tres_idades(v)
	por_em(v, t.crianca, AQUI)
	por_em(v, t.adulto, AQUI + Vector2(1, 0))
	t.adulto.gravida_ate = v.familias.agora() + 300.0
	v.tutu.corpo.position = em(v, 3)
	abrir(v, em(v))
	segurar(v, 1.0)
	conferir(g(v).itens.is_empty() and not g(v).pagou, "Nunca criança, grávida nem Tutu")
	por_em(v, t.idoso, AQUI + Vector2(5, 0))
	segurar(v, 1.0)
	conferir(g(v).itens.size() == 1 and g(v).itens[0].m == t.idoso, "Idoso sobe")
	largar(v, em(v))
	segurar(v, 4.0)
	v = await troca(v)
	var casa: Node3D = v.construcao.historico.filter(func(o): return o.tipo == "Casa")[0].modelo
	var onde := casa.position
	for m in v.rotinas.moradores:
		m.corpo.hide()
	for n in v.lenha.pilhas.keys() + v.rotinas.reservas.keys():
		if n.position.distance_to(onde) < 14:
			if n in v.lenha.pilhas:
				v.lenha.pilhas[n].quantidade = 0
				v.lenha.atualizar(n)
			else:
				v.remover_arvore(n)
	abrir(v, onde)
	segurar(v, 1.0)
	conferir(g(v).aberta and g(v).itens.is_empty() and casa.position == onde, "Nunca prédio, nem quem está dentro de casa")
	largar(v, onde)
	await fim(v)

func erguer_sem_misturar() -> void:
	# Pilha e gente juntas, no mesmo lugar: o mais perto do centro decide.
	for recurso in [true, false]:
		var v = await limpo()
		var p := pessoas(v, 3, AQUI)
		v.lenha.criar(em(v, 0.2 if recurso else 2.5), 3)
		v.lenha.criar(em(v, 0, 3), 3, false, "pedra")
		por_em(v, p[0], AQUI + Vector2(1.0 if recurso else 0.3, 0))
		abrir(v, em(v))
		segurar(v, 3.0)
		conferir(g(v).itens.size() == (2 if recurso else 3) and g(v).itens.all(func(i): return (i.m == null) == recurso), "Mais perto era %s: só isso sobe, mesmo sobrando lugar" % ("a pilha" if recurso else "a pessoa"))
		# Passear com a mão por cima do outro tipo não muda.
		v.lenha.criar(em(v, 12), 3)
		por_em(v, v.rotinas.moradores.filter(func(m): return m not in p and not m.crianca)[0], AQUI + Vector2(12, 1))
		segurar(v, 1.0, em(v, 12))
		conferir(g(v).itens.all(func(i): return (i.m == null) == recurso), "Andando com ela, continua")
		largar(v, em(v, 12))
		segurar(v, 5.0)
		v.queue_free()
		await process_frame
	# No mesmo ponto exato, vale o recurso. Esvaziou, o mais perto decide de novo.
	var v = await limpo()
	var m = pessoas(v, 1, AQUI)[0]
	por_em(v, m, AQUI)
	var tora: Node3D = v.lenha.criar(em(v), 2)
	abrir(v, em(v))
	segurar(v, 1.0)
	conferir(g(v).itens.size() == 1 and g(v).itens[0].no == tora, "Empate no mesmo ponto: recurso")
	v.lenha.pilhas[tora].quantidade = 0
	v.voos.erase(tora)
	v.lenha.atualizar(tora)
	segurar(v, 0.5)
	conferir(g(v).itens.size() == 1 and g(v).itens[0].m == m and v.rotinas.fe == 400.0, "Esvaziou: agora pode gente, no mesmo lançamento")
	largar(v, em(v))
	# Árvore conta como recurso.
	v = await troca(v)
	m = pessoas(v, 1, AQUI)[0]
	por_em(v, m, AQUI + Vector2(2, 0))
	v.mata.criar("pinheiro", em(v, 0.3), Mata.CRESCER)
	abrir(v, em(v))
	segurar(v, 2.8)
	conferir(g(v).itens.is_empty() and not g(v).pagou, "Em cima do tronco, a gente do lado não sobe")
	segurar(v, 1.5)
	conferir(g(v).itens.size() == 1 and g(v).itens[0].m == null and g(v).carga() == 10, "Arrancada, só recurso")
	largar(v, em(v))
	await fim(v)

func troca(v) -> Node3D:
	v.queue_free()
	await process_frame
	return await limpo()

# Jean, 2 jan: trigo e comida não sobem, não decidem o tipo e não atrapalham o resto.
func erguer_sem_trigo() -> void:
	var v = await limpo()
	var trigos := [v.lenha.criar(em(v), 10, false, "trigo"), v.lenha.criar(em(v, 2), 10, false, "trigo", true), v.lenha.criar(em(v, 0, 2), 10, false, "trigo", false, true)]
	var antes := tudo(v)
	abrir(v, em(v))
	segurar(v, 2.0)
	conferir(g(v).itens.is_empty() and v.rotinas.fe == 500.0, "Só trigo em volta: nada sobe e não custa")
	largar(v, em(v))
	v.cancelar()
	var m = pessoas(v, 1, AQUI)[0]
	m.corpo.position = em(v, 4)
	var tora: Node3D = v.lenha.criar(em(v, 7), 6)
	abrir(v, em(v))
	segurar(v, 1.5)
	conferir(g(v).itens.size() == 1 and g(v).itens[0].m == m, "Com trigo no centro, a pessoa mais perto decide, e não o recurso")
	largar(v, em(v, 0, -6))
	segurar(v, 5.0)
	m.corpo.position = lugar(v, 20, 20)
	v.mata.criar("pinheiro", em(v, 0.4), Mata.CRESCER)
	abrir(v, em(v))
	segurar(v, 5.0)
	conferir(g(v).tem(tora) and g(v).carga() == 16, "Árvore debaixo do trigo arranca, e a madeira em volta sobe (%d)" % g(v).carga())
	conferir(trigos.all(func(n): return n not in v.voos and v.lenha.pilhas[n].quantidade == 10) and tudo(v)[2] == antes[2], "O trigo fica onde estava, inteiro")
	largar(v, em(v))
	conferir(tr("AVISO_GRAVIDADE").contains("madeira, pedra, árvore ou gente"), "E o texto diz o que ela puxa")
	# O aviso inteiro cabe na tela, com o Esc no fim.
	escolher(v, "Gravidade")
	var aviso: Label = v.construcao.aviso
	conferir(aviso.text.begins_with(tr("AVISO_GRAVIDADE")) and aviso.get_combined_minimum_size().x < 1000.0, "O aviso cabe (%.0f de 1440)" % aviso.get_combined_minimum_size().x)
	await fim(v)

func erguer_tempo() -> void:
	var v = await limpo()
	abrir(v, em(v))
	segurar(v, 3.0)
	var pilha: Node3D = v.lenha.criar(em(v, 2), 6)
	segurar(v, 0.2)
	conferir(g(v).tem(pilha) and g(v).resta > 7.8, "Os 8 s contam do primeiro que entra")
	segurar(v, 5.5)
	conferir(da_esfera(v, "abre") == 0.0, "Inteira até faltar 2 s")
	segurar(v, 1.5)
	conferir(g(v).aberta and da_esfera(v, "abre") > 0.4, "Nos últimos 2 s se desfaz")
	segurar(v, 1.1)
	conferir(not g(v).aberta and v.milagres.escolha == "" and not g(v).esfera.visible, "Acabou com o botão apertado")
	var alto: float = pilha.position.y - em(v).y
	var maior := 0.0
	while pilha in v.voos:
		var y := pilha.position.y
		segurar(v, PASSO)
		maior = maxf(maior, (y - pilha.position.y) / PASSO)
	conferir(alto > 1.0 and maior < 5.0 and pilha.position.distance_to(em(v)) < 2.0 and v.lenha.pilhas[pilha].quantidade == 6, "Deposita devagar (no máximo %.1f m/s), embaixo dela, sem arremessar" % maior)
	largar(v, em(v))
	conferir(v.segurado == null and v.milagres.escolha == "", "Soltar o botão depois não faz nada")
	# Velocidade do jogo: a esfera é da mão.
	v.lenha.criar(em(v, 1), 2)
	abrir(v, em(v))
	segurar(v, 0.1)
	Engine.time_scale = 3.0
	for i in 20:
		v.milagres.atualizar(PASSO * 3.0)
	Engine.time_scale = 1.0
	conferir(perto(g(v).resta, 7.0, 0.15), "A 3x ela não fica três vezes mais curta (%.1f)" % g(v).resta)
	var faltava: float = g(v).resta
	for i in 20:
		v.milagres.atualizar(0.0)
	conferir(g(v).resta == faltava, "Em pausa, para")
	largar(v, em(v))
	await fim(v)

func erguer_deposito() -> void:
	var v = await limpo()
	for k in 7:
		v.lenha.criar(em(v, 3.0 * cos(k), 3.0 * sin(k)), 2 + k % 3, false, ["madeira", "pedra"][k % 2])
	var antes := tudo(v)
	var barra: int = v.deus.alinhamento
	abrir(v, em(v))
	segurar(v, 2.0)
	var nos: Array = g(v).itens.map(func(i): return i.no)
	segurar(v, 1.0, em(v, 14, 2))
	largar(v, em(v, 14, 2))
	conferir(not g(v).aberta and g(v).descendo.size() == nos.size(), "Mão parada: começam a descer")
	segurar(v, 6.0)
	conferir(nos.all(func(n): return n not in v.voos and n.position.distance_to(em(v, 14, 2)) < 7.0) and g(v).descendo.is_empty(), "Todos no chão, onde a mão estava")
	var separadas := true
	for a in nos:
		for b in nos:
			separadas = separadas and (a == b or a.position.distance_to(b.position) > 1.2)
	conferir(separadas and tudo(v) == antes, "Cada um no seu canto, e a conta fecha %s" % [tudo(v)])
	conferir(v.deus.alinhamento == barra, "Juntar e depositar não mexe na barra")
	# Em cima da praça e no mar, também não some nada.
	for onde in [v.centro_da_praca(), Vector3(AQUI.x, -1, AQUI.y)]:
		esvaziar(v)
		v.lenha.criar(em(v, 1), 9)
		v.lenha.criar(em(v, 2), 9, false, "pedra")
		var conta := tudo(v)
		abrir(v, em(v))
		segurar(v, 1.5)
		segurar(v, 0.5, onde)
		largar(v, onde)
		segurar(v, 8.0)
		conferir(tudo(v) == conta and g(v).descendo.is_empty(), "Solto em %s, a conta fecha" % [onde.round()])
	await fim(v)

func erguer_reservas() -> void:
	var v = await limpo()
	var m = pessoas(v, 2, AQUI + Vector2(15, 0))
	var pilha: Node3D = v.lenha.criar(em(v, 1), 16)
	v.lenha.criar(em(v, 0.2), 8)
	v.lenha.atribuir(m[0], pilha, 4)
	conferir(v.lenha.pilhas[pilha].reservado == 4, "Tem reserva")
	abrir(v, em(v))
	segurar(v, 1.0)
	conferir(g(v).carga() == 20 and v.lenha.pilhas[pilha].quantidade == 4 and v.lenha.pilhas[pilha].reservado == 4 and m[0].fonte == pilha, "Sobrou o que ele tinha reservado: continua dele")
	largar(v, em(v, 12))
	segurar(v, 5.0)
	esvaziar(v)
	pilha = v.lenha.criar(em(v, 1), 15)
	v.lenha.criar(em(v, 0.2), 8)
	v.lenha.atribuir(m[0], pilha, 4)
	abrir(v, em(v))
	segurar(v, 1.0)
	conferir(v.lenha.pilhas[pilha].quantidade == 3 and v.lenha.pilhas[pilha].reservado == 0 and m[0].fonte == null, "Não sobrou: a mão passa na frente e ele procura outra")
	largar(v, em(v, 12))
	segurar(v, 5.0)
	conferir(v.lenha.pilhas.values().all(func(s): return s.reservado == 0 and s.quantidade > 0 and s.quantidade <= s.limite), "Nenhuma reserva presa")
	await fim(v)

func erguer_arremesso() -> void:
	var v = await limpo()
	var longe_de_tudo := 0.0
	for velocidade in [20.0, 200.0]:
		esvaziar(v)
		v.lenha.criar(em(v, 1), 5)
		v.lenha.criar(em(v, -1), 5, false, "pedra")
		var antes := tudo(v)
		abrir(v, em(v))
		segurar(v, 1.5)
		var nos: Array = g(v).itens.map(func(i): return i.no)
		arremessar(v, em(v), velocidade)
		conferir(not g(v).aberta and g(v).descendo.is_empty() and nos.all(func(n): return n in v.voos and not g(v).tem(n)), "Mão a %d m/s: voam" % velocidade)
		segurar(v, 4.0)
		longe_de_tudo = nos.map(func(n): return v.rotinas.plano(n.position).distance_to(AQUI)).max()
		conferir(tudo(v) == antes and longe_de_tudo > 12.0 and longe_de_tudo < 32.0, "Caem a %.0f m" % longe_de_tudo)
	conferir(longe_de_tudo > 24.0, "Com força, perto dos 28 m")
	# A pedra solta rola pela física de sempre.
	esvaziar(v)
	var pedra := pedra_em(v, em(v, 1))
	abrir(v, em(v))
	segurar(v, 1.5)
	arremessar(v, em(v), 60.0)
	for i in 400:
		v.atualizar_voos(1.0 / 60)
		v.arvores.atualizar(1.0 / 60)
		await physics_frame
		if pedra not in v.voos:
			break
	conferir(pedra not in v.voos and v.rotinas.reservas[pedra] == 20 and v.rotinas.plano(pedra.position).distance_to(AQUI) > 10.0, "A pedra cai e para (%.0f m)" % v.rotinas.plano(pedra.position).distance_to(AQUI))
	await fim(v)

func erguer_gente_arremessada() -> void:
	var v = await limpo()
	var p := pessoas(v, 3, AQUI)
	var barra: int = v.deus.alinhamento
	abrir(v, em(v))
	segurar(v, 1.5)
	conferir(v.deus.alinhamento == barra, "Erguer gente não mexe na barra")
	arremessar(v, em(v), 60.0)
	segurar(v, 3.0)
	conferir(p.all(func(m): return m.corpo not in v.voos and m.estado == "caido" and v.vida.parte(m) < 0.96 and v.vida.parte(m) >= 0.6), "Caem e se machucam como no arremesso de sempre")
	conferir(v.deus.alinhamento < barra - 80, "E pesa pro mal como sempre, um por um (%d)" % (v.deus.alinhamento - barra))
	await fim(v)

func erguer_arrancar() -> void:
	var v = await limpo()
	var a: Node3D = v.mata.criar("arvore", em(v, 0.5), Mata.CRESCER)
	v.mata.mudas.erase(a)
	v.lenha.criar(em(v, 5), 3)
	var barra: int = v.deus.alinhamento
	var antes := tudo(v)
	abrir(v, em(v))
	segurar(v, 2.5)
	conferir(a in v.rotinas.reservas and g(v).itens.is_empty() and g(v).tronco == a, "Com 2,5 s em cima do tronco, ainda de pé, e o resto espera")
	segurar(v, 0.3, em(v, 4))
	conferir(g(v).tronco == null and g(v).puxando_tronco == 0.0 and g(v).carga() == 3, "Saiu de cima: a conta zera e ela puxa o que está em volta")
	segurar(v, 2.9, em(v))
	conferir(a in v.rotinas.reservas, "Voltou: conta do começo")
	segurar(v, 0.3)
	conferir(a not in v.rotinas.reservas and a not in v.caixas and g(v).carga() == 19, "Com 3 s, arranca: as 16 madeiras vão pra esfera na hora")
	conferir(tudo(v) == antes and v.deus.alinhamento == barra - 5, "Nem a mais nem a menos, e 5 centésimos pro mal")
	conferir(v.mata.mudas.is_empty() or v.mata.mudas.keys().all(func(n): return v.rotinas.plano(n.position).distance_to(AQUI) > 3.0), "Não deixa muda")
	largar(v, em(v))
	segurar(v, 5.0)
	conferir(tudo(v) == antes and v.deus.alinhamento == barra - 5, "Depositar não muda a barra")
	# Com quem estava cortando.
	esvaziar(v)
	a = v.mata.criar("arvore", em(v, 0.5), Mata.CRESCER)
	var m = pessoas(v, 1, AQUI + Vector2(12, 0))[0]
	m.fonte = a
	m.estado = "trabalhar"
	abrir(v, em(v))
	segurar(v, 3.2)
	conferir(m.fonte == null and m.estado == "espera", "O lenhador dela procura outra")
	largar(v, em(v))
	await fim(v)

func erguer_arrancar_cheia() -> void:
	var v = await limpo()
	var a: Node3D = v.mata.criar("arvore", em(v, 0.3), Mata.CRESCER)
	v.lenha.criar(em(v, 6), 6)
	abrir(v, em(v, 5))
	segurar(v, 1.0)
	segurar(v, 4.0, em(v))
	conferir(a in v.rotinas.reservas and g(v).tronco == null and g(v).carga() == 6, "Com 6 dentro não cabem as 16: a árvore não divide e fica")
	largar(v, em(v))
	segurar(v, 5.0)
	# Dois pinheiros de 10 cabem, um depois do outro.
	v = await troca(v)
	v.mata.criar("pinheiro", em(v), Mata.CRESCER)
	v.mata.criar("pinheiro", em(v, 6), Mata.CRESCER)
	var deitada: Node3D = v.mata.criar("pinheiro", em(v, -6), Mata.CRESCER)
	deitada.rotation.z = PI / 2
	abrir(v, em(v, -6))
	segurar(v, 4.0)
	conferir(g(v).itens.is_empty() and deitada in v.rotinas.reservas, "Tronco caído não se arranca")
	segurar(v, 3.1, em(v))
	segurar(v, 3.1, em(v, 6))
	conferir(g(v).carga() == 20 and g(v).itens.size() == 2, "Dois pinheiros numa esfera")
	largar(v, em(v))
	await fim(v)

func erguer_veda() -> void:
	var v = await limpo()
	v.mata.criar("arvore", em(v), Mata.CRESCER)
	abrir(v, em(v))
	segurar(v, 3.2)
	largar(v, em(v, 14))
	segurar(v, 7.0)
	var mata = v.mata
	conferir(mata.vedados.size() == 1, "O lugar fica marcado")
	var q := AQUI
	var nasceu := false
	for i in 60:
		var p = mata.lugar(em(v), Vector2(0, 4))
		nasceu = nasceu or (p != null and v.rotinas.plano(p).distance_to(q) < Mata.VEDA)
	conferir(not nasceu, "Nem semente nem chuva criam muda ali")
	mata.replantar("arvore", em(v))
	conferir(mata.mudas.keys().all(func(n): return v.rotinas.plano(n.position).distance_to(q) >= Mata.VEDA), "Nem o lenhador replanta ali")
	for n in mata.mudas.keys():
		v.remover_arvore(n)
	mata.atualizar(1199.0 - 10.2)
	conferir(mata.vedado(q), "Por quase um dia")
	mata.atualizar(20.0)
	conferir(not mata.vedado(q) and mata.replantar("arvore", em(v)), "Passou um dia, volta a nascer")
	await fim(v)

func erguer_armazem() -> void:
	var v = await limpo()
	var local: Node3D = Pronta.armazem(v)
	Pronta.estoque(v).madeira = 0
	Pronta.estoque(v).pedra = 0
	v.lenha.criar(em(v, 1), 12)
	v.lenha.criar(em(v, 2), 6, false, "pedra")
	var barra: int = v.deus.alinhamento
	abrir(v, em(v))
	segurar(v, 1.5)
	segurar(v, 1.0, local.position)
	largar(v, local.position)
	segurar(v, 6.0)
	conferir(v.armazens.saldo(local, "madeira").quantidade == 12 and v.armazens.saldo(local, "pedra").quantidade == 6, "Em cima do armazém, entra no estoque")
	conferir(v.deus.alinhamento == barra, "Sem mexer na barra")
	# Armazém cheio: a sobra fica em pilhas separadas.
	esvaziar(v)
	var s = v.armazens.saldo(local, "madeira")
	s.quantidade = s.limite
	for k in 4:
		v.lenha.criar(v.lenha.lugar_no_patio(local.position, 6), 16, true)
	v.lenha.criar(em(v, 1), 9)
	v.lenha.criar(em(v, 3), 9)
	var antes := no_chao(v, "madeira")
	abrir(v, em(v))
	segurar(v, 1.5)
	segurar(v, 1.0, local.position)
	largar(v, local.position)
	segurar(v, 6.0)
	conferir(no_chao(v, "madeira") == antes and s.quantidade == s.limite, "Armazém cheio: nada some")
	await fim(v)

func erguer_obra() -> void:
	var v = await limpo()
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
	var o: Dictionary = c.obras[0]
	v.lenha.criar(em(v, 1), 16)
	v.lenha.criar(em(v, 2), 4)
	var antes := no_chao(v, "madeira")
	# Com outra coisa na mão quando pousa: ela não se perde.
	abrir(v, em(v))
	segurar(v, 1.5)
	segurar(v, 0.5, o.alvo)
	largar(v, o.alvo)
	var outra: Node3D = v.lenha.criar(em(v, 20), 2)
	v.segurado = outra
	v.na_mao = true
	segurar(v, 6.0)
	conferir(o.entregue.madeira == mini(20, o.custo.madeira) and v.segurado == outra and v.na_mao, "Em cima da obra, entrega (%d de %d), e a mão segue com o que tinha" % [o.entregue.madeira, o.custo.madeira])
	conferir(no_chao(v, "madeira") - 2 + o.entregue.madeira == antes, "E a sobra fica do lado")
	v.segurado = null
	await fim(v)

func erguer_oficio() -> void:
	var v = await limpo()
	var p := pessoas(v, 3, AQUI)
	for m in p:
		v.oficios.dar(m, "")
	v.mata.criar("arvore", em(v, 14), Mata.CRESCER)
	abrir(v, em(v))
	segurar(v, 1.0)
	segurar(v, 1.0, em(v, 14))
	largar(v, em(v, 14))
	segurar(v, 5.0)
	conferir(p.all(func(m): return m.oficio == Oficios.LENHADOR), "Soltos parados numa árvore: todos lenhadores, como na mão")
	for m in p:
		v.oficios.dar(m, "")
		por_em(v, m, AQUI + Vector2(p.find(m), 0))
	var outro = v.rotinas.moradores.filter(func(m): return m not in p and not m.crianca)[0]
	por_em(v, outro, AQUI + Vector2(-14, 0))
	abrir(v, em(v))
	segurar(v, 1.0)
	largar(v, em(v, -14))
	segurar(v, 5.0)
	conferir(p.all(func(m): return m.oficio == ""), "Em cima de alguém, ninguém vira reprodutor")
	await fim(v)

func erguer_largar() -> void:
	# Esc, chacoalhão, foco perdido, outro botão e menu: sempre deposita, nunca arremessa.
	var jeitos := {
		"Esc": func(v): v.cancelar(),
		"o menu de pausa": func(v): v.cancelar(true),
		"perder o foco": func(v): v.foco(false),
		"trocar de milagre": func(v): escolher(v, "Chuva"),
		"abrir Construir": func(v): v.construcao.selecionar("Casa"),
	}
	for jeito in jeitos:
		var v = await limpo()
		v.lenha.criar(em(v, 1), 7)
		var antes := tudo(v)
		abrir(v, em(v))
		segurar(v, 1.5)
		v.historico.clear()
		v.amostrar(em(v) - Vector3(5, 0, 0))
		v.tempo += 0.1
		v.amostrar(em(v))
		jeitos[jeito].call(v)
		conferir(not g(v).aberta and g(v).descendo.size() == 1 and v.milagres.escolha != "Gravidade", "Com %s, desce" % jeito)
		segurar(v, 5.0)
		conferir(tudo(v) == antes and g(v).descendo.is_empty(), "E a conta fecha")
		await fim(v)
	casos -= jeitos.size() - 1

func erguer_mao() -> void:
	var v = await limpo()
	var pilha: Node3D = v.lenha.criar(em(v, 1), 7)
	abrir(v, em(v))
	segurar(v, 1.5)
	largar(v, em(v))
	segurar(v, 0.4)
	# A mão pega o que ainda desce.
	conferir(pilha in v.voos and g(v).tem(pilha), "Descendo")
	v.segurado = pilha
	v.tirar_do_voo(pilha)
	segurar(v, 1.0)
	conferir(not g(v).tem(pilha) and v.segurado == pilha and v.lenha.pilhas[pilha].quantidade == 7, "Pego no caminho, é da mão")
	v.segurado = null
	await fim(v)

# A borda da área: o centro no fim da folga, o rumo pra fora e um ponto bem mais longe, onde fica o mouse.
func na_borda(v) -> Dictionary:
	preload("res://alcance.gd").livre = false
	var longe := em(v)
	for x in range(42, 110, 4):
		var p = v.solo_em(Vector3(x, 0, 75))
		if p != null and p.y > 1.0:
			longe = p
	var centro: Vector3 = v.alcance.prender(longe)
	var rumo := Vector3(longe.x - centro.x, 0, longe.z - centro.z).normalized()
	for n in v.rotinas.reservas.keys() + v.lenha.pilhas.keys():
		if n.position.distance_to(centro) < 16.0:
			n.position = lugar(v, 20, 20)
	for m in v.rotinas.moradores:
		m.corpo.position = lugar(v, 20, 20)
	return {centro = centro, longe = longe, fora = func(d: float) -> Vector3: return v.solo_em(centro + rumo * d)}

func ao_alcance(v, n: Node3D) -> bool:
	return v.alcance.tem_o(n)

# Jean, 2 jan: o centro para no fim da folga, e a roda inteira puxa, também do lado de fora.
func erguer_alcance() -> void:
	var v = await limpo()
	var b := na_borda(v)
	conferir(b.centro.distance_to(b.longe) > 3.0, "O mouse fica bem mais longe que a folga")
	var antes := tudo(v)
	var pilha: Node3D = v.lenha.criar(b.fora.call(2.5), 3)
	var trigo: Node3D = v.lenha.criar(b.fora.call(3.5) + Vector3(0, 0, 2), 2, false, "trigo")
	var pedra := pedra_em(v, b.fora.call(5.0), 0.3)
	v.rotinas.reservas[pedra] = 5
	var longe_demais: Node3D = v.lenha.criar(b.fora.call(9.5), 3)
	conferir([pilha, trigo, pedra, longe_demais].all(func(n): return not ao_alcance(v, n)), "Tudo além da folga: a mão vazia não pega")
	abrir(v, b.longe)
	segurar(v, 2.0)
	conferir(g(v).chao.distance_to(b.centro) < 0.01, "O centro para no fim da folga")
	conferir(g(v).visual.roda.visible and g(v).visual.roda.position.distance_to(g(v).chao) < 0.01, "E a roda desenhada fica ali")
	conferir(g(v).tem(pilha), "Pilha a 2,5 m pro lado de fora sobe")
	conferir(not g(v).tem(trigo), "Trigo não")
	conferir(g(v).tem(pedra), "Pedra a 5 m sobe")
	conferir(not g(v).tem(longe_demais), "A 9,5 m, não")
	largar(v, b.longe)
	segurar(v, 6.0)
	conferir([pilha, pedra].all(func(n): return n not in v.voos and ao_alcance(v, n)), "Soltos parados, pousam onde a mão alcança")
	conferir(material(v, "madeira") == antes[0] + 6 and material(v, "trigo") == antes[2] + 2, "Nada some nem se duplica")
	# Gente, a 8 m.
	var m = pessoas(v, 1, v.rotinas.plano(b.fora.call(8.0)))[0]
	m.corpo.position = b.fora.call(8.0)
	for n in [pilha, trigo, pedra]:
		n.position = lugar(v, 20, 20)
	v.rotinas.fe = 500.0
	abrir(v, b.longe)
	segurar(v, 1.5)
	conferir(g(v).tem(m.corpo), "Pessoa a 8 m sobe")
	largar(v, b.longe)
	segurar(v, 6.0)
	conferir(m.corpo not in v.voos and ao_alcance(v, m.corpo), "E desce onde a mão alcança")
	await fim(v)

func erguer_borda_tronco() -> void:
	var v = await limpo()
	var b := na_borda(v)
	var a: Node3D = v.mata.criar("pinheiro", b.fora.call(0.6), Mata.CRESCER)
	conferir(not ao_alcance(v, a), "O tronco está do lado de fora da folga")
	abrir(v, b.longe)
	segurar(v, 2.8)
	conferir(is_instance_valid(a) and a in v.rotinas.reservas and g(v).itens.is_empty(), "Antes de 3 s, não")
	segurar(v, 0.4)
	conferir(g(v).carga() == 10 and g(v).itens.size() > 0, "Com 3 s, arranca (%d)" % g(v).carga())
	await fim(v)

func erguer_borda_solta() -> void:
	var jeitos := {
		"Esc": func(v, _onde): v.cancelar(),
		"o fim dos 8 s": func(v, _onde): segurar(v, 8.5),
		"a mão parada": func(v, onde): largar(v, onde),
	}
	for jeito in jeitos:
		var v = await limpo()
		var b := na_borda(v)
		var coisas := []
		for d in [2.5, 5.0, 7.5]:
			coisas.append(v.lenha.criar(b.fora.call(d), 5))
		var antes := tudo(v)
		abrir(v, b.longe)
		segurar(v, 1.5)
		conferir(g(v).carga() == 15, "As três sobem")
		jeitos[jeito].call(v, b.longe)
		segurar(v, 6.0)
		conferir(coisas.all(func(n): return is_instance_valid(n) and n not in v.voos and ao_alcance(v, n)), "Com %s, pousam onde a mão alcança" % jeito)
		conferir(tudo(v) == antes, "E a conta fecha")
		await fim(v)
	casos -= jeitos.size() - 1

func erguer_borda_arremesso() -> void:
	var v = await limpo()
	var b := na_borda(v)
	var pilha: Node3D = v.lenha.criar(b.fora.call(2.5), 5)
	abrir(v, b.longe)
	segurar(v, 1.5)
	var rumo: Vector3 = (b.fora.call(5.0) - b.centro) * Vector3(1, 0, 1)
	v.historico.clear()
	v.amostrar(b.longe - rumo.normalized() * 6.0)
	v.tempo += 0.1
	largar(v, b.longe)
	conferir(pilha in v.voos and not g(v).tem(pilha) and v.voos[pilha].dot(rumo) > 0.0, "Jogada pra fora, voa")
	segurar(v, 6.0)
	conferir(is_instance_valid(pilha) and pilha not in v.voos and not ao_alcance(v, pilha) and v.lenha.pilhas[pilha].quantidade == 5, "E cai lá fora, inteira")
	await fim(v)

func erguer_borda_save() -> void:
	var v = await limpo()
	var b := na_borda(v)
	var onde: Vector3 = b.fora.call(6.0)
	v.lenha.criar(onde, 7)
	var antes := tudo(v)
	abrir(v, b.longe)
	segurar(v, 1.5)
	conferir(g(v).carga() == 7, "Na esfera")
	var w = await abrir_outra(v)
	conferir(tudo(w) == antes, "Aberto, a conta fecha")
	conferir(w.lenha.pilhas.keys().any(func(n): return w.lenha.pilhas[n].quantidade == 7 and n.position.distance_to(onde) < 0.5), "No chão de onde saiu")
	w.queue_free()
	await fim(v)

func erguer_save() -> void:
	# No meio, com recurso dividido e árvore arrancada; depois descendo; depois com gente.
	var v = await limpo()
	conferir(not Arquivo.capturar(v).has("vedados"), "Sem arrancar, nada a mais no save")
	v.mata.criar("pinheiro", em(v), Mata.CRESCER)
	v.lenha.criar(em(v, 6), 16, false, "pedra")
	v.lenha.criar(em(v, -5), 3)
	var antes := tudo(v)
	abrir(v, em(v))
	segurar(v, 5.0)
	conferir(g(v).carga() == 20 and g(v).itens.size() == 3, "Madeira arrancada, a pilha e um pedaço da pedra")
	for fase in ["girando", "descendo"]:
		if fase == "descendo":
			largar(v, em(v, 3))
			segurar(v, 0.3)
			conferir(g(v).descendo.size() == 3, "Descendo")
		var w = await abrir_outra(v)
		conferir(tudo(w) == antes, "Aberto com tudo %s: nem a mais nem a menos %s" % [fase, tudo(w)])
		conferir(w.voos.is_empty() and not g(w).aberta and w.lenha.pilhas.keys().all(func(n): return absf(n.position.y - w.solo_em(n.position).y) < 0.3), "E no chão")
		conferir(w.mata.vedados.size() == 1 and w.mata.vedado(AQUI) and perto(w.mata.vedados[0].falta, v.mata.vedados[0].falta), "O lugar da árvore continua vedado")
		w.queue_free()
		await process_frame
	segurar(v, 6.0)
	conferir(tudo(v) == antes, "E o jogo de antes segue com a conta certa")
	esvaziar(v)
	var p := pessoas(v, 4, AQUI)
	abrir(v, em(v))
	segurar(v, 1.5)
	v.rotinas.atualizar(PASSO)
	for fase in ["girando", "descendo"]:
		if fase == "descendo":
			largar(v, em(v, 3))
			segurar(v, 0.3)
		var w = await abrir_outra(v)
		var la: Array = w.rotinas.moradores.filter(func(m): return p.any(func(q): return q.id == m.id))
		conferir(w.rotinas.moradores.size() == v.rotinas.moradores.size() and la.size() == 4 and w.voos.is_empty(), "Gente %s: todos voltam" % fase)
		for i in 20:
			w._physics_process(PASSO)
		conferir(la.all(func(m): return m.estado not in ["suspenso", "caido"] and w.vida.inteiro(m) and absf(m.corpo.rotation.x) < 0.1), "De pé e sem se machucar")
		w.queue_free()
		await process_frame
	await fim(v)

func erguer_save_estragado() -> void:
	var v = await ilha()
	var d := Arquivo.capturar(v)
	var caminho := "user://gravidade-ruim-%d.save" % Time.get_ticks_usec()
	var bom := {p = Vector2(1, 2), falta = 5.0}
	d.vedados = [bom]
	Arquivo.gravar(caminho, d)
	conferir(not Arquivo.ler(caminho).is_empty(), "Aceita o certo")
	for ruim in [3, [4], [{}], [bom.merged({falta = 1201.0}, true)], [bom.merged({falta = 0.0}, true)], [bom.merged({falta = NAN}, true)], [bom.merged({p = Vector2(NAN, 0)}, true)], [bom.merged({p = 3}, true)]]:
		var copia := d.duplicate(true)
		copia.vedados = ruim
		Arquivo.gravar(caminho, copia)
		conferir(Arquivo.ler(caminho).is_empty(), "Recusa %s" % [ruim])
	await fim(v)

# O jogo de verdade, com o mouse: câmera, cursor e o passo inteiro.
func evento(v, chao: Vector3, botao := -1) -> void:
	var e: InputEventMouse = InputEventMouseMotion.new() if botao < 0 else InputEventMouseButton.new()
	e.position = v.camera.unproject_position(chao)
	if botao >= 0:
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = botao == 1
	v.eventos.append(e)

func erguer_jogando() -> void:
	var v = await limpo()
	v.levar_camera(em(v))
	v.lenha.criar(em(v, 1), 8)
	v.lenha.criar(em(v, -2, 1), 8, false, "pedra")
	for i in 60:
		v._physics_process(1.0 / 60)
		await physics_frame
	var antes := tudo(v)
	v.rotinas.fe = 150.0
	escolher(v, "Gravidade")
	evento(v, em(v))
	v._physics_process(1.0 / 60)
	conferir(v.construcao.aviso.text.contains("Segure"), "Explica o gesto")
	evento(v, em(v), 1)
	for i in 90:
		v._physics_process(1.0 / 60)
	conferir(g(v).aberta and g(v).carga() == 16 and g(v).esfera.visible and g(v).esfera.position.distance_to(v.mao.ponto) < 0.1 and v.mao.ponto.y > em(v).y + 2.0, "Segurando, a esfera fica na mão, erguida")
	conferir(v.segurado == null and not v.mao_vazia() and v.ancora == null, "A mão está ocupada, e o mapa não anda")
	# Um puxão rápido de mouse.
	for k in 6:
		evento(v, em(v, 1.0 * k))
		v._physics_process(1.0 / 60)
	evento(v, em(v, 6.0), 0)
	v._physics_process(1.0 / 60)
	conferir(not g(v).aberta and g(v).descendo.is_empty() and v.voos.size() == 2, "Solto no meio do gesto: arremessa")
	for i in 240:
		v._physics_process(1.0 / 60)
	conferir(v.voos.is_empty() and tudo(v)[1] == antes[1] and v.rotinas.fe < 60.0, "Cai, e custou 100")
	# Árvore acesa enquanto arranca.
	v = await troca(v)
	v.levar_camera(em(v))
	var a: Node3D = v.mata.criar("pinheiro", em(v), Mata.CRESCER)
	for i in 60:
		v._physics_process(1.0 / 60)
		await physics_frame
	escolher(v, "Gravidade")
	evento(v, em(v))
	evento(v, em(v), 1)
	for i in 120:
		v._physics_process(1.0 / 60)
	conferir(v.iluminado == a, "A árvore acende enquanto é puxada")
	for i in 70:
		v._physics_process(1.0 / 60)
	conferir(not is_instance_valid(v.iluminado) and g(v).carga() == 10, "E vira madeira")
	evento(v, em(v), 0)
	for i in 300:
		v._physics_process(1.0 / 60)
	conferir(g(v).descendo.is_empty() and not g(v).aberta, "Soltou parado: deposita")
	await fim(v)

func erguer_trezentos() -> void:
	var v = await limpo()
	while v.rotinas.moradores.size() < 300:
		v.rotinas.registrar(v.criar_aldeao(em(v)), null)
	for m in v.rotinas.moradores:
		por_em(v, m, AQUI + Vector2.from_angle(randf() * TAU) * (9.5 + randf() * 12.0))
	for k in 60:
		v.lenha.criar(em(v, 10 + k * 0.1, 3), 4)
	v.lenha.criar(em(v, 1), 3)
	abrir(v, em(v))
	segurar(v, 0.5)
	var antes := Time.get_ticks_usec()
	for i in 100:
		g(v).atualizar(PASSO * 0.1)
		g(v).seguir_mao(true, em(v, i * 0.02))
	var passo := (Time.get_ticks_usec() - antes) / 100000.0
	print("Esfera com vaga entre 300 pessoas: %.3f ms por passo" % passo)
	conferir(passo < 1.5, "Não pesa")
	antes = Time.get_ticks_usec()
	for i in 100:
		g(v).visual.assentar(em(v, i * 0.05))
	passo = (Time.get_ticks_usec() - antes) / 100000.0
	print("Roda seguindo o chão com a mão andando: %.3f ms por quadro" % passo)
	conferir(passo < 1.5, "Nem a roda andando")
	largar(v, em(v))
	await fim(v)

# --- O desenho (gravidade_visual.gd) ------------------------------------------------------------------

# 18° por unidade e 90° por pessoa, do total de 360°.
func erguer_ramo() -> void:
	var v = await limpo()
	abrir(v, em(v))
	segurar(v, 1.0)
	conferir(da_esfera(v, "cheio") == 0.0 and g(v).esfera.visible, "Vazia: nada do ramo")
	v.lenha.criar(em(v, 1), 10)
	segurar(v, 1.5)
	conferir(perto(da_esfera(v, "cheio") * 360.0, 180.0, 0.1), "10 de material: meio aro")
	v.lenha.criar(em(v, 2), 10)
	segurar(v, 1.5)
	conferir(perto(da_esfera(v, "cheio") * 360.0, 360.0, 0.1), "20: fecha no alto")
	largar(v, em(v))
	for quantas in [1, 4]:
		v = await troca(v)
		pessoas(v, quantas, AQUI)
		abrir(v, em(v))
		segurar(v, 2.0)
		conferir(g(v).carga() == 5 * quantas and perto(da_esfera(v, "cheio") * 360.0, 90.0 * quantas, 0.1), "%d pessoa(s): %d°" % [quantas, 90 * quantas])
		largar(v, em(v))
	# A árvore só pesa no aro quando entra na carga.
	v = await troca(v)
	v.mata.criar("pinheiro", em(v), Mata.CRESCER)
	abrir(v, em(v))
	segurar(v, 2.8)
	conferir(da_esfera(v, "cheio") == 0.0 and g(v).tronco != null, "Puxando o tronco, o aro segue vazio")
	segurar(v, 1.2)
	conferir(perto(da_esfera(v, "cheio"), g(v).carga() / 20.0) and g(v).carga() > 0, "Arrancou: pesa")
	await fim(v)

func erguer_casca() -> void:
	var v = await limpo()
	v.lenha.criar(em(v, 1), 10)
	abrir(v, em(v))
	segurar(v, 5.9)
	conferir(da_esfera(v, "abre") == 0.0 and da_esfera(v, "luz") == 1.0, "Até 6 s a casca está inteira")
	var antes := 0.0
	var sobe := true
	for i in 32:
		segurar(v, PASSO)
		sobe = sobe and da_esfera(v, "abre") >= antes and perto(da_esfera(v, "cheio"), 0.5)
		antes = da_esfera(v, "abre")
	conferir(sobe and antes > 0.7 and antes < 0.9 and da_esfera(v, "luz") == 1.0, "Abre sem voltar, e o ramo fica do mesmo tamanho (%.2f)" % antes)
	while g(v).resta > 0.16:
		segurar(v, PASSO)
	conferir(da_esfera(v, "luz") < 0.6 and da_esfera(v, "luz") == g(v).visual.tinta_da_roda.get_shader_parameter("luz"), "Nos últimos 0,3 s a luz dele e a roda se apagam juntas")
	await fim(v)

func erguer_roda() -> void:
	var v = await limpo()
	var r: MeshInstance3D = g(v).visual.roda
	escolher(v, "Gravidade")
	# O ponto mais inclinado por perto, a praça e o terreiro de sempre.
	var ladeira := em(v)
	for x in range(-60, 61, 4):
		for z in range(-60, 61, 4):
			if v.relevo.altura_em(x, z) > 2.0 and v.relevo.rampa_em(x, z) < 0.6 and v.relevo.rampa_em(x, z) > v.relevo.rampa_em(ladeira.x, ladeira.z):
				ladeira = Vector3(x, v.relevo.altura_em(x, z), z)
	conferir(v.relevo.rampa_em(ladeira.x, ladeira.z) > 0.3, "Há uma ladeira (%.2f)" % v.relevo.rampa_em(ladeira.x, ladeira.z))
	var meio: Vector2 = v.construcao.praca.centro
	for onde: Vector3 in [em(v), ladeira, v.solo_em(Vector3(meio.x - 4, 0, meio.y))]:
		v.mao.atualizar(v, onde, PASSO)
		v.milagres.mirar(onde)
		v.milagres.seguir_mao()
		var pontos: PackedVector3Array = r.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var uv2: PackedVector2Array = r.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		var alturas: PackedVector4Array = g(v).visual.tinta_da_roda.get_shader_parameter("alturas")
		var pior := 0.0
		for k in pontos.size():
			var p := onde + pontos[k]
			pior = maxf(pior, absf(onde.y + alturas[int(uv2[k].x)][int(uv2[k].y)] - maxf(0.0, v.relevo.com_a_terra(Vector2(p.x, p.z), v.relevo.altura_em(p.x, p.z)))))
		conferir(r.visible and r.position.is_equal_approx(onde) and pior < 0.01, "Acompanha o chão em %s (%.3f)" % [onde.round(), pior])
	conferir(g(v).ALCANCE == 9.0 and perto(g(v).visual.LINHAS[3] * 9.0, 9.27), "Traço a 9 m")
	v.milagres.mirar(null)
	v.milagres.seguir_mao()
	conferir(not r.visible, "Fora da ilha não aparece")
	await fim(v)

func fios_de(v) -> Array:
	return g(v).visual.fios.filter(func(f): return f.visible)

func erguer_fios() -> void:
	var v = await limpo()
	abrir(v, em(v))
	segurar(v, 0.5)
	conferir(fios_de(v).is_empty(), "Vazia, sem fio")
	for k in 5:
		v.lenha.criar(em(v, 1 + k), 2)
	var mais := 0
	var certo := true
	for i in 12:
		segurar(v, PASSO)
		mais = maxi(mais, fios_de(v).size())
		if not fios_de(v).is_empty():
			var ultimo: Dictionary = g(v).itens.back()
			certo = certo and fios_de(v)[0].material_override.get_shader_parameter("de").is_equal_approx(ultimo.de)
	conferir(g(v).itens.size() == 5 and mais == 2 and certo, "No máximo dois, e o primeiro é do que entrou por último")
	segurar(v, 1.0)
	conferir(fios_de(v).is_empty(), "Em órbita, o fio já sumiu")
	largar(v, em(v))
	v = await troca(v)
	var a: Node3D = v.mata.criar("pinheiro", em(v), Mata.CRESCER)
	abrir(v, em(v))
	segurar(v, 1.5)
	var dois := fios_de(v)
	conferir(dois.size() == 2 and dois.all(func(f): return f.material_override.get_shader_parameter("abraca") == 1.0 and f.material_override.get_shader_parameter("de").distance_to(a.position) < 1.5), "Sobre o tronco, dois abraçam a base")
	segurar(v, 0.3, em(v, 5))
	conferir(fios_de(v).is_empty(), "Saiu do tronco: somem")
	await fim(v)

func nada_a_vista(v) -> bool:
	var d = g(v).visual
	return not d.esfera.visible and not d.roda.visible and fios_de(v).is_empty() and d.pes.multimesh.visible_instance_count == 0 and d.cheio == 0.0

func erguer_some() -> void:
	var v = await limpo()
	v.ceu.escuro = 1.0
	var jeitos := {
		"soltar": func(): largar(v, em(v)),
		"Esc": func(): v.milagres.cancelar(),
		"o fim do tempo": func(): segurar(v, 8.0),
	}
	var nos: int = v.get_child_count()
	for jeito in jeitos:
		esvaziar(v)
		v.rotinas.fe = 200.0
		v.lenha.criar(em(v, 1), 4)
		nos = v.get_child_count()
		v.milagres.mirar(em(v))
		abrir(v, em(v))
		segurar(v, 0.4)
		v.milagres.mirar(em(v))
		v.milagres.seguir_mao()
		var d = g(v).visual
		conferir(d.esfera.visible and d.roda.visible and fios_de(v).size() == 1 and d.pes.multimesh.visible_instance_count == 1, "Aberta: esfera, roda, fio e a luz do pé")
		jeitos[jeito].call()
		conferir(nada_a_vista(v), "Com %s, tudo some na hora" % jeito)
		v.milagres.mirar(em(v))
		v.milagres.seguir_mao()
		conferir(nada_a_vista(v) and v.get_child_count() <= nos, "E não volta, nem sobra peça")
		segurar(v, 5.0)
	await fim(v)

func erguer_cores() -> void:
	var v = await limpo()
	var d = g(v).visual
	v.lenha.criar(em(v, 1), 4)
	abrir(v, em(v))
	for caso in [[0, "equilibrio", "170e24", "b79aff", "fff0db"], [10000, "aurora", "122334", "98d8ff", "fff3b5"], [-10000, "eclipse", "1c0c23", "cd83f2", "ffd1bc"]]:
		v.deus.alinhamento = caso[0]
		v.milagres.mirar(em(v))
		segurar(v, 0.2)
		var certo := true
		for peca: ShaderMaterial in [d.tinta, d.tinta_da_roda]:
			for k in 3:
				certo = certo and peca.get_shader_parameter(["cor_nucleo", "cor_ramo", "cor_beira"][k]).is_equal_approx(Color(caso[2 + k]))
		conferir(certo and fios_de(v)[0].material_override.get_shader_parameter("cor_ramo").is_equal_approx(Color(caso[3])), "Cores: %s" % caso[1])
	# A conta que desfaz a curva de filme usa a exposição do jogo.
	var ambiente: Environment = v.camera.environment
	conferir(FileAccess.get_file_as_string("res://tinta_exata.gdshaderinc").contains("EXPOSICAO = %s;" % String.num(ambiente.tonemap_exposure, 2)) and ambiente.tonemap_mode == Environment.TONE_MAPPER_FILMIC, "Mesma exposição do ambiente")
	await fim(v)

func erguer_pausa() -> void:
	var v = await limpo()
	v.lenha.criar(em(v, 1), 10)
	abrir(v, em(v))
	segurar(v, 6.9)
	var d = g(v).visual
	var antes := [da_esfera(v, "abre"), da_esfera(v, "cheio"), da_esfera(v, "balanco"), d.tamanho, g(v).giro]
	for i in 40:
		v.tempo += PASSO
		v.milagres.atualizar(0.0)
		v.milagres.seguir_mao()
	conferir(antes == [da_esfera(v, "abre"), da_esfera(v, "cheio"), da_esfera(v, "balanco"), d.tamanho, g(v).giro] and antes[0] > 0.0, "Em pausa nada anda")
	await fim(v)

func erguer_botoes() -> void:
	var antes := root.size
	root.size = Vector2i(1280, 720)
	var v = await limpo()
	await process_frame
	await process_frame
	var tela: Rect2 = v.get_viewport().get_visible_rect()
	var fim_do_outro := 0.0
	for nome in v.milagres.CUSTO:
		var b: Button = v.milagres.barra.get_node(nome)
		var r := b.get_global_rect()
		var fonte := b.get_theme_font("font")
		var texto := 0.0
		for linha in b.text.split("\n"):
			texto = maxf(texto, fonte.get_string_size(linha, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x)
		var sobra := r.size.x - 28.0 - b.get_theme_constant("h_separation") - b.get_theme_stylebox("normal").get_minimum_size().x
		conferir(b.icon != null and b.get_theme_constant("icon_max_width") == 28 and texto <= sobra + 0.5, "%s: ícone, nome e custo cabem (%.0f em %.0f)" % [nome, texto, sobra])
		conferir(tela.encloses(r) and r.position.x >= fim_do_outro, "%s dentro da tela, sem encostar no vizinho" % nome)
		fim_do_outro = r.end.x
	conferir(tela.encloses(v.tutu.chamar.get_global_rect()) and tela.encloses(v.construcao.barra.get_global_rect()), "E o resto da barra também cabe")
	root.size = antes
	await fim(v)

func executar() -> void:
	var pedido := OS.get_cmdline_user_args()
	for caso in DA_GRAVIDADE:
		if pedido.is_empty() or caso in pedido:
			await call(caso)
	conferir(casos == DA_GRAVIDADE.size() or not pedido.is_empty(), "Todos os casos foram até o fim (%d)" % casos)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
