extends SceneTree

# Fase 3 · Rodada 3B: celeiro e comida. Celeiro inicial pronto com 60, sacos na frente conforme a
# comida, obra do celeiro (12 madeiras e 4 pedras, guarda 500), painel com a comida somada e a
# população, nascimento só com comida, demolição levando a comida pros outros celeiros, save novo e
# save de antes da 3B (ganha o celeiro com 60, no lugar livre mais perto se o dele estiver ocupado).
const Arquivo = preload("res://arquivo.gd")
const Celeiros = preload("res://celeiros.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").mapa_de_partida = 4 # a vila que nasce pronta; começar do zero é da comeco_test
	testar.call_deferred()

func ilha(mapa := 2):
	var v = preload("res://avora.tscn").instantiate()
	v.mapa = mapa
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.cidade.estoque.madeira = 100
	v.cidade.estoque.pedra = 50
	for i in range(v.rotinas.moradores.size(), 16):
		var casa = v.rotinas.casa_com_vaga()
		if casa == null:
			break
		var m = v.rotinas.nascer(casa)
		v.acomodar(m.corpo, m.corpo.position)
	return v

func passos(v, segundos: float, dt := 0.1) -> void:
	for i in roundi(segundos / dt):
		v._physics_process(dt)

func obra(v, tipo: String) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(14, 60, 4):
		for i in 24:
			var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.valido:
				c.confirmar()
				return c.obras.back()
	c.cancelar()
	return {}

func visiveis(n: Node3D) -> int:
	var k := 0
	for i in 10:
		if n.get_node("Sacos%d" % i).visible:
			k += 1
	return k

func testar() -> void:
	testar_sacos()
	await testar_inicial(2)
	await testar_inicial(1)
	await testar_obra_save_e_demolicao()
	await testar_save_antigo()
	await testar_nascimento_e_painel()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func testar_sacos() -> void:
	var esperado := {0: 0, 1: 1, 50: 1, 51: 2, 60: 2, 250: 5, 451: 10, 500: 10}
	var ok := true
	for q in esperado:
		ok = ok and Celeiros.grupos(q) == esperado[q]
	conferir(ok, "Um grupo de sacos a cada 50, arredondando pra cima (60 = 2, 250 = 5, 500 = 10)")

func testar_inicial(mapa: int) -> void:
	var v = await ilha(mapa)
	var n: Node3D = v.celeiros.inicial
	conferir(n != null and v.construcao.prontos.get(n) == "Celeiro", "Mapa %d: celeiro inicial pronto" % mapa)
	conferir(v.celeiros.total() == 60 and v.celeiros.capacidade() == 500, "Mapa %d: começa com 60 de 500" % mapa)
	conferir(visiveis(n) == 2, "Mapa %d: dois grupos de sacos com 60" % mapa)
	conferir(v.celeiros.lugar_ok(n.position, n.rotation.y, v.celeiros.lote_de(n)), "Mapa %d: lugar livre, plano, fora da praça e das ruas" % mapa)
	var para_praca: Vector2 = v.construcao.CENTRO - Vector2(n.position.x, n.position.z)
	var porta: Vector3 = n.global_basis.z.normalized()
	conferir(Vector2(porta.x, porta.z).dot(para_praca.normalized()) > 0.7, "Mapa %d: porta virada pra praça" % mapa)
	# Tamanho do galpão em relação à casa (ideia 20): 1,5× a largura e 1,15× a altura.
	var caixa := AABB()
	var primeira := true
	for parte: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (n.global_transform.affine_inverse() * parte.global_transform) * parte.get_aabb()
		caixa = b if primeira else caixa.merge(b)
		primeira = false
	conferir(absf(caixa.size.x - 5.7 * 1.0) < 0.6 and absf(caixa.end.y - 4.96) < 0.3, "Mapa %d: galpão 1,5× a casa na largura e 1,15× na altura (%.2f × %.2f)" % [mapa, caixa.size.x, caixa.end.y])
	conferir(v.construcao.demolicao.alvo_em(n.position).get("recusa") == "NAO_DEMOLIVEL", "Mapa %d: o martelo não derruba o celeiro inicial" % mapa)
	v.queue_free()
	await process_frame

func testar_obra_save_e_demolicao() -> void:
	var v = await ilha()
	var c = v.construcao
	conferir(c.preco_base("Celeiro") == Vector2i(12, 4) and "Celeiro" in c.catalogo.itens() and c.catalogo.aba_de("Celeiro") == "Vila", "Celeiro custa 12 madeiras e 4 pedras e fica no menu, aba Vila")
	var o := obra(v, "Celeiro")
	conferir(not o.is_empty(), "Obra do celeiro posta")
	if o.is_empty():
		v.queue_free()
		await process_frame
		return
	conferir(o.custo == {madeira=12, pedra=4}, "A obra cobra 12 madeiras e 4 pedras")
	# Material na obra e o trabalho todo, como fazem os construtores.
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total)
	var novo: Node3D = o.modelo
	conferir(o not in c.obras and c.prontos.get(novo) == "Celeiro" and novo in v.celeiros.locais, "Obra pronta vira celeiro")
	conferir(v.celeiros.saldo(novo).quantidade == 0 and visiveis(novo) == 0, "Celeiro novo começa vazio, sem sacos")
	v.celeiros.saldo(novo).receber(50)
	v.celeiros.exibir(novo)
	conferir(v.celeiros.total() == 110 and v.celeiros.capacidade() == 1000 and visiveis(novo) == 1, "Dois celeiros somam 110 de 1000")
	v.rotinas.atualizar_painel()
	conferir("Comida  110" in v.rotinas.painel.text, "Painel mostra a comida somada")
	conferir(v.celeiros.saldo(novo).receber(500) == 50 and v.celeiros.saldo(novo).quantidade == 500, "Celeiro guarda no máximo 500")
	v.celeiros.saldo(novo).quantidade = 50
	v.celeiros.exibir(novo)
	# Save: gravar, ler e abrir numa ilha nova, sem duplicar celeiro nem comida.
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 75
	var caminho := "user://teste-celeiro-%d.save" % Time.get_ticks_usec()
	conferir(Arquivo.gravar(caminho, Arquivo.capturar(v)), "Gravação")
	var lido := Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	conferir(not lido.is_empty(), "Save com celeiros abre")
	var w = await ilha()
	Arquivo.restaurar(w, lido)
	var celeiros_prontos: int = w.construcao.prontos.values().count("Celeiro")
	conferir(w.celeiros.locais.size() == 2 and celeiros_prontos == 2, "Volta com os dois celeiros, sem duplicar (%d)" % w.celeiros.locais.size())
	conferir(w.celeiros.total() == 125 and w.celeiros.saldo(w.celeiros.inicial).quantidade == 75, "Volta com a comida de cada um (75 + 50)")
	conferir(w.celeiros.inicial.transform.is_equal_approx(v.celeiros.inicial.transform), "Celeiro inicial no mesmo lugar")
	var outro: Node3D = w.celeiros.locais.keys().filter(func(n): return n != w.celeiros.inicial)[0]
	conferir(visiveis(outro) == 1 and visiveis(w.celeiros.inicial) == 2, "Sacos certos depois de carregar")
	# Saves estragados não abrem.
	var ruim := lido.duplicate(true)
	Arquivo.cidade_do_jogador(ruim).celeiro_inicial.comida = 999
	var caminho_ruim := "user://teste-celeiro-ruim-%d.save" % Time.get_ticks_usec()
	Arquivo.gravar(caminho_ruim, ruim)
	conferir(Arquivo.ler(caminho_ruim).is_empty(), "Comida acima de 500 no save não abre")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_ruim))
	# Martelo: a comida vai pro celeiro inicial (75 + 50 cabe) e o celeiro sai da lista.
	var alvo: Dictionary = w.construcao.demolicao.alvo_em(outro.position)
	conferir(alvo.get("predio") == outro, "O martelo pega o celeiro construído")
	w.construcao.demolicao.demolir(alvo)
	conferir(outro not in w.celeiros.locais and w.celeiros.total() == 125 and w.celeiros.saldo(w.celeiros.inicial).quantidade == 125, "Demolir leva a comida pro outro celeiro (125)")
	for n in [v, w]:
		n.queue_free()
	await process_frame

func testar_save_antigo() -> void:
	var v = await ilha()
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 10
	var d := Arquivo.capturar(v)
	var antigo := d.duplicate(true)
	Arquivo.cidade_do_jogador(antigo).erase("celeiro_inicial")
	var w = await ilha()
	w.celeiros.saldo(w.celeiros.inicial).quantidade = 0
	Arquivo.restaurar(w, antigo)
	conferir(w.celeiros.total() == 60 and w.celeiros.locais.size() == 1, "Save de antes da 3B ganha o celeiro com 60")
	conferir(w.celeiros.inicial.position.is_equal_approx(v.celeiros.inicial.position), "Lugar livre: fica no lugar de sempre")
	# Save antigo com uma casa construída bem onde o celeiro fica: ele vai pro lugar livre mais perto.
	var x = await ilha()
	var c = x.construcao
	var lugar: Vector3 = x.celeiros.inicial.position
	c.selecionar("Casa")
	var casa_no_lugar := {}
	for tentativa in 12:
		var p = x.solo_em(lugar + Vector3.RIGHT.rotated(Vector3.UP, TAU * tentativa / 12) * 0.8)
		# Tira o celeiro do caminho da validação só pra pôr a casa ali, como num save antigo.
		var i: int = x.fixos.find(x.celeiros.lote_de(x.celeiros.inicial))
		var guardado: Rect2 = x.fixos[i]
		x.fixos[i] = Rect2(-999, -999, 0.1, 0.1)
		c.atualizar(p)
		var ok: bool = c.valido
		x.fixos[i] = guardado
		if ok:
			c.confirmar()
			casa_no_lugar = c.obras.back()
			break
	c.cancelar()
	conferir(not casa_no_lugar.is_empty(), "Montou um save antigo com casa no lugar do celeiro")
	var com_casa := Arquivo.capturar(x)
	Arquivo.cidade_do_jogador(com_casa).erase("celeiro_inicial")
	var y = await ilha()
	Arquivo.restaurar(y, com_casa)
	var n: Node3D = y.celeiros.inicial
	var lote: Rect2 = y.celeiros.lote_de(n)
	var colide := false
	for o in y.construcao.historico:
		if o.tipo != "Estrada" and o.lote.intersects(lote):
			colide = true
	conferir(not casa_no_lugar.is_empty() and not colide and n.position.distance_to(lugar) > 1.0 and n.position.distance_to(lugar) < 25.0, "Lugar ocupado: o celeiro vai pro lugar livre mais perto (%.1f m)" % n.position.distance_to(lugar))
	conferir(lote in y.fixos and y.celeiros.total() == 60, "Lote novo nos fixos e 60 de comida")
	# E o lugar novo fica gravado.
	var de_novo := Arquivo.capturar(y)
	var z = await ilha()
	Arquivo.restaurar(z, de_novo)
	conferir(z.celeiros.inicial.position.is_equal_approx(n.position) and y.celeiros.lote_de(n) in z.fixos, "Lugar novo volta igual no save seguinte")
	# Save antigo com pilha de madeira no lugar (pátio do depósito): também procura outro lugar.
	var p = await ilha()
	p.lenha.criar(p.celeiros.inicial.position, 6, true, "madeira")
	var com_pilha := Arquivo.capturar(p)
	Arquivo.cidade_do_jogador(com_pilha).erase("celeiro_inicial")
	var q = await ilha()
	Arquivo.restaurar(q, com_pilha)
	var lote_q: Rect2 = q.celeiros.lote_de(q.celeiros.inicial)
	conferir(q.lenha.pilhas.keys().all(func(m): return not lote_q.has_point(Vector2(m.position.x, m.position.z))), "Pilha do save antigo no lugar: o celeiro vai pra outro lugar")
	for k in [v, w, x, y, z, p, q]:
		k.queue_free()
	await process_frame

func testar_nascimento_e_painel() -> void:
	var v = await ilha()
	var r = v.rotinas
	# 4C: um casal com reprodutor morando junto e o minuto de formar já passado.
	var ela = r.moradores.filter(func(m): return m.mulher)[0]
	var ele = r.moradores.filter(func(m): return not m.mulher)[0]
	v.oficios.dar(ele, "reprodutor")
	v.familias.formar(ele, ela)
	v.familias.juntar(ela)
	v.familias.mudar_alguem()
	v.ciclo.simulado += 61.0
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 0
	v.celeiros.exibir(v.celeiros.inicial)
	v.familias.engravidar()
	conferir(v.familias.juntos(ela) and ela.gravida_ate < 0.0 and visiveis(v.celeiros.inicial) == 0, "Sem comida ninguém engravida e os sacos somem")
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 1
	v.familias.engravidar()
	conferir(ela.gravida_ate > 0.0, "Com comida, sim")
	ela.gravida_ate = -1.0
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 0
	r.atualizar_painel()
	conferir(not r.aviso.visible and "Comida  0" in r.painel.text, "Sem comida: só o contador do painel")
	# Casa nova sem comida: ninguém chega com ela.
	var casa: Node3D = v.construcao.casas_em_ordem()[0]
	for m in r.moradores_da_casa(casa):
		r.moradores.erase(m)
		m.corpo.queue_free()
	var sem: int = r.moradores.size()
	r.ocupar_casa(casa)
	conferir(r.moradores.size() == sem, "Casa nova sem comida não traz morador")
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 60
	r.ocupar_casa(casa)
	conferir(r.moradores.size() == sem, "4B: com comida também não; a casa fica vazia até alguém se mudar")
	r.atualizar_painel()
	conferir(not r.aviso.visible and "Comida  60" in r.painel.text, "Com comida o aviso some")
	var detalhe: String = r.texto_populacao()
	var livres: int = v.construcao.capacidade() - r.moradores.filter(func(m): return m.casa != null).size()
	conferir(detalhe == tr("PAINEL_POPULACAO") % [r.moradores.size(), 0, livres], "Detalhe: adultos, crianças e vagas livres (%s)" % detalhe)
	r.mostrar_detalhe(r.painel.get_global_rect().get_center())
	conferir(r.detalhe.visible, "Mouse em cima do painel mostra o detalhe")
	r.mostrar_detalhe(Vector2(900, 500))
	conferir(not r.detalhe.visible, "Mouse fora esconde")
	v.queue_free()
	await process_frame
