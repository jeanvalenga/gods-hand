extends SceneTree

# 2.8 · Demolição e realojamento: materiais que voltam, moradores, armazém, trecho de estrada,
# save no meio da animação, recusa do templo, do depósito inicial e do poço, e o martelo com confirmação.
const Arquivo = preload("res://arquivo.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	testar.call_deferred()

func ilha():
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.cidade.estoque.madeira = 100
	v.cidade.estoque.pedra = 50
	return v

func carregar(d: Dictionary):
	var caminho := "user://teste-demolicao-%d.save" % Time.get_ticks_usec()
	conferir(Arquivo.gravar(caminho, d), "Gravação")
	var lido := Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	conferir(not lido.is_empty(), "Save aceito")
	var v = await ilha()
	Arquivo.restaurar(v, lido)
	return v

func pilhas(v, tipo: String) -> int:
	var soma := 0
	for n in v.lenha.pilhas:
		if v.lenha.pilhas[n].tipo == tipo:
			soma += v.lenha.pilhas[n].quantidade
	return soma

# Obra nova no primeiro lugar válido longe do centro. Pronta=true termina na hora.
func obra(v, tipo: String, pronta := false) -> Dictionary:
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
				var o: Dictionary = c.obras.back()
				if pronta:
					o.entregue = o.custo.duplicate()
					c.trabalhar(o, o.total)
				return o
	c.cancelar()
	return {}

func apontar(v, n: Node3D) -> Dictionary:
	v.camera.position = n.position + Vector3(0, 15, 1)
	return v.construcao.demolicao.alvo_em(n.position + Vector3.UP * 0.5)

func encher(v, casa: Node3D, quantos: int) -> void:
	var r = v.rotinas
	while r.ocupacao(casa) < quantos:
		r.nascer(casa)

func testar() -> void:
	seed(2808)
	# As opções do teste não mexem nas de quem joga.
	var opcoes_do_teste := "user://teste-opcoes-demolicao-%d.cfg" % Time.get_ticks_usec()
	preload("res://opcoes.gd").caminho = opcoes_do_teste
	preload("res://opcoes.gd").valores = {}
	var v = await ilha()
	var c = v.construcao
	var r = v.rotinas
	var d = c.demolicao
	var casas: Array = c.casas_em_ordem()

	# Recusa: depósito inicial, templo e poço.
	conferir(apontar(v, v.armazens.inicial).has("recusa") and apontar(v, v.get_node("Templo")).has("recusa") \
		and apontar(v, v.get_node("Poco")).has("recusa"), "Templo, depósito inicial e poço recusam")

	# Casa com 3 moradores e só 2 vagas livres nas outras.
	var alvo: Node3D = casas[1]
	for casa in casas:
		encher(v, casa, 3)
	for m in r.moradores_da_casa(casas[2]).slice(0, 2):
		r.tirar_de_casa(m)
		r.moradores.erase(m)
		m.corpo.queue_free()
	var a := apontar(v, alvo)
	conferir(a.get("predio") == alvo and a.obra.is_empty(), "Casa da ilha sob o martelo")
	conferir(d.realojamento(alvo) == Vector2i(2, 1) and d.recuperavel(a) == {madeira=3, pedra=0}, "Prévia: 2 realojados, 1 sem casa, volta 3")
	var antes := pilhas(v, "madeira")
	var total: int = r.moradores.size()
	var volta: Dictionary = d.demolir(a)
	conferir(volta.madeira == 3 and pilhas(v, "madeira") == antes + 3, "Casa pronta devolve 50% em pilhas")
	conferir(alvo not in c.prontos and alvo not in c.casas_em_ordem() and r.moradores.size() == total and r.sem_casa().size() == 1, "Um sem casa, ninguém some")
	conferir(v.cidade.demolidos == [String(alvo.name)], "Casa da ilha anotada para o save")
	r.atualizar(0.1)
	r.atualizar_painel()
	conferir(r.sem_teto == 1 and v.familias.camas_livres() == -1, "Painel conta o sem casa e não há cama pra bebê nenhum")
	conferir(d.afundando.has(alvo) and alvo.get_node("Lote").disabled, "Prédio afundando sem colisão")

	# Save no meio da animação.
	var salvo := Arquivo.capturar(v)
	var madeira_salva := pilhas(v, "madeira")
	await create_timer(DemolicaoTempo()).timeout
	conferir(not is_instance_valid(alvo), "Animação termina e o prédio sai da cena")
	var nome_alvo: String = salvo.cidades[0].demolidos[0]
	v.queue_free()
	v = await carregar(salvo)
	c = v.construcao
	r = v.rotinas
	d = c.demolicao
	var volta_ao_save: Node3D = v.get_node_or_null(nome_alvo)
	conferir((volta_ao_save == null or volta_ao_save not in c.prontos) and c.casas_em_ordem().size() == 6, "Casa demolida não volta ao carregar")
	conferir(pilhas(v, "madeira") == madeira_salva and r.sem_casa().size() == 1, "Pilhas e sem casa iguais após carregar")

	# Casa nova dá vaga ao sem casa.
	var nova := obra(v, "Casa", true)
	conferir(not nova.is_empty() and r.sem_casa().size() == 0, "Sem casa ganha a vaga da casa nova")

	# 4B.1: o que cada prédio deu ao alinhamento volta no save; save antigo usa o valor da época, na escala nova.
	salvo = Arquivo.capturar(v)
	var w = await carregar(salvo)
	conferir(w.construcao.historico.back().alinhou == nova.alinhou and w.deus.alinhamento == v.deus.alinhamento, "Alinhamento e o que a casa deu voltam iguais")
	w.queue_free()
	salvo.cidades[0].obras.back().erase("alinhou")
	salvo.deus.erase("alinhamento_fino")
	salvo.deus.erase("repetidos")
	salvo.deus.alinhamento = 24
	w = await carregar(salvo)
	var velha: Dictionary = w.construcao.historico.back()
	conferir(w.deus.texto_alinhamento() == "+24%" and velha.alinhou == 300, "Save antigo: mesmo valor na tela, e a casa desfaz os 3% que deu")
	w.construcao.demolicao.demolir(apontar(w, velha.modelo))
	conferir(w.deus.alinhamento == 2100, "Demolida, sobra +21%")
	w.queue_free()

	# Duas casas com 6 moradores e só 2 vagas: 2 realojados, 4 sem casa.
	casas = c.casas_em_ordem()
	for casa in casas:
		encher(v, casa, 3)
	for m in r.moradores_da_casa(casas[0]).slice(0, 2):
		r.tirar_de_casa(m)
		r.moradores.erase(m)
		m.corpo.queue_free()
	d.demolir(apontar(v, casas[1]))
	d.demolir(apontar(v, casas[2]))
	r.atualizar(0.1)
	conferir(r.sem_casa().size() == 4 and v.familias.camas_livres() == -4, "Seis moradores e duas vagas: 4 sem casa e nenhuma cama")

	# Casa feita pelo jogador: desfaz o alinhamento e devolve 3 madeiras.
	var alinhamento: int = v.deus.alinhamento
	antes = pilhas(v, "madeira")
	var a_nova := apontar(v, nova.modelo)
	conferir(nova.alinhou > 0 and a_nova.obra == nova and d.recuperavel(a_nova) == {madeira=3, pedra=0}, "Casa do jogador sob o martelo")
	d.demolir(a_nova)
	conferir(nova not in c.historico and v.deus.alinhamento == alinhamento - nova.alinhou and pilhas(v, "madeira") == antes + 3, "Casa do jogador sai do histórico e desfaz o alinhamento")

	# Santuário pronto: 50% de 8 madeiras e 4 pedras, alinhamento desfeito.
	var santuario := obra(v, "Santuário", true)
	alinhamento = v.deus.alinhamento
	antes = pilhas(v, "pedra")
	var madeira_antes := pilhas(v, "madeira")
	d.demolir(apontar(v, santuario.modelo))
	conferir(v.deus.alinhamento == alinhamento - santuario.alinhou and pilhas(v, "pedra") == antes + 2 and pilhas(v, "madeira") == madeira_antes + 4, "Santuário devolve 4 e 2 e desfaz o alinhamento dele")

	# Obra pela metade: o que sobrou entregue + 75% do consumido.
	var parcial := obra(v, "Casa")
	parcial.entregue = parcial.custo.duplicate()
	c.trabalhar(parcial, parcial.total * 0.5)
	antes = pilhas(v, "madeira")
	var a_parcial := apontar(v, parcial.modelo)
	conferir(a_parcial.obra == parcial and d.recuperavel(a_parcial).madeira == 5, "Obra pela metade: 3 sobrando + 75% de 3")
	d.demolir(a_parcial)
	conferir(parcial not in c.obras and parcial not in c.historico and pilhas(v, "madeira") == antes + 5 and not v.fixos.has(parcial.lote), "Obra parcial sai do mapa com 5 madeiras")

	# Obra sem entrega: nenhuma pilha e a reserva no armazém desfeita.
	var vazia := obra(v, "Casa")
	var m = r.moradores[0]
	m.esperar()
	m.obra = vazia
	var saldo_inicial = v.armazens.saldo(v.armazens.inicial, "madeira")
	v.suprimentos.reservar(m, {n=v.armazens.inicial, saldo=saldo_inicial, tipo="madeira", qtd=4, destino=vazia.alvo, retirado=false})
	var reservado: int = v.armazens.saldo(v.armazens.inicial, "madeira").reservado
	var quantas: int = v.lenha.pilhas.size()
	d.demolir(apontar(v, vazia.modelo))
	conferir(reservado > 0 and v.armazens.saldo(v.armazens.inicial, "madeira").reservado == 0 and m.frete.is_empty() and m.obra.is_empty() \
		and v.lenha.pilhas.size() == quantas, "Obra sem início: reserva desfeita e nada vira pilha")

	# Armazém com estoque: 37 + 5 madeiras e 12 + 2 pedras no chão, reservas e entregas soltas.
	var armazem := obra(v, "Armazém", true)
	var predio: Node3D = armazem.modelo
	var locais = v.armazens
	locais.saldo(predio, "madeira").quantidade = 37
	locais.saldo(predio, "pedra").quantidade = 12
	locais.saldo(predio, "madeira").reservar(9999, 3)
	var carregador = r.moradores[1]
	carregador.esperar()
	carregador.carga = 2
	carregador.tipo = "madeira"
	carregador.entrega = locais.saldo(predio, "madeira")
	carregador.entrega.reservar_entrada(carregador.get_instance_id(), 2)
	var total_madeira: int = locais.total("madeira") + pilhas(v, "madeira")
	var total_pedra: int = locais.total("pedra") + pilhas(v, "pedra")
	var a_armazem := apontar(v, predio)
	conferir(d.recuperavel(a_armazem) == {madeira=42, pedra=14} and d.resumo(a_armazem).size() >= 2, "Prévia do armazém com estoque")
	d.demolir(a_armazem)
	conferir(predio not in locais.locais and locais.locais.size() == 1, "Armazém sai da logística")
	conferir(locais.total("madeira") + pilhas(v, "madeira") == total_madeira + 5 and locais.total("pedra") + pilhas(v, "pedra") == total_pedra + 2, "Estoque vai pro chão sem duplicar")
	conferir(carregador.entrega == null or carregador.entrega == locais.saldo(locais.inicial, "madeira"), "Entrega segue para outro armazém")

	# Trecho de estrada no meio de uma rua de 3 trechos.
	var rua := estrada(v)
	conferir(not rua.is_empty() and rua.trechos == 3, "Rua de três trechos pronta")
	if not rua.is_empty():
		var meio: Vector3 = c.alvo_do_trecho(rua, 1)
		# Item 17: com Shift, só o trecho de 5 m embaixo do martelo.
		d.so_pedaco_forcado = true
		var a_trecho: Dictionary = d.alvo_em(meio)
		d.so_pedaco_forcado = null
		conferir(a_trecho.get("obra") == rua and a_trecho.get("trecho") == 1, "Trecho sob o martelo")
		conferir(d.recuperavel(a_trecho).madeira == 0 and tr("DEMOLIR_DIVIDE_RUA") in d.resumo(a_trecho), "Trecho pronto não devolve e avisa a divisão")
		var estradas: int = c.historico.filter(func(o): return o.tipo == "Estrada").size()
		d.demolir(a_trecho)
		var pedacos: Array = c.historico.filter(func(o): return o.tipo == "Estrada")
		conferir(rua not in c.historico and pedacos.size() == estradas + 1 and pedacos.slice(-2).all(func(o): return o.trechos == 1 and o not in c.obras), "Sobram duas ruas prontas de um trecho")
		conferir(not c.ligado(Vector2(meio.x, meio.z)), "O vão fica sem rua")
		conferir(c.caminhos.values().all(func(cam): return cam.ligada in c.vias), "Caminhos das portas só em ruas que existem")
		salvo = Arquivo.capturar(v)
		var ruas: int = c.historico.filter(func(o): return o.tipo == "Estrada").size()
		v.queue_free()
		v = await carregar(salvo)
		c = v.construcao
		conferir(c.historico.filter(func(o): return o.tipo == "Estrada").size() == ruas and not c.ligado(Vector2(meio.x, meio.z)), "Ruas divididas voltam do save")
		d = c.demolicao
		r = v.rotinas
	for i in 200:
		r.atualizar(0.1)

	await testar_rua_inteira(v)

	# Martelo: aponta, destaca, abre a confirmação e continua na mão depois de demolir.
	casas = c.casas_em_ordem()
	var casa: Node3D = casas[0]
	v.camera.position = casa.position + Vector3(0, 15, 1)
	c.selecionar("Demolir")
	c.atualizar(casa.position + Vector3.UP * 0.5)
	conferir(c.tipo == "Demolir" and d.alvo.get("predio") == casa and not d.marcados.is_empty() and c.aviso.text.contains(tr("CLIQUE_DEMOLIR")), "Martelo destaca e explica")
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_LEFT
	clique.pressed = true
	clique.position = Vector2(700, 400)
	c.mouse(clique, casa.position)
	clique = clique.duplicate()
	clique.pressed = false
	c.mouse(clique, casa.position)
	conferir(d.confirmando and d.painel.visible and casa in c.prontos, "Clique pede confirmação")
	c.cancelar()
	conferir(not d.painel.visible and d.marcados.is_empty() and casa in c.prontos and c.tipo == "", "Esc cancela sem demolir")
	c.selecionar("Demolir")
	c.atualizar(casa.position + Vector3.UP * 0.5)
	# Item 6: martelinho na mão no modo demolir, martelada antes de afundar.
	var solo_casa = v.solo_em(casa.position)
	v.mao.atualizar(v, solo_casa, 0.1)
	conferir(v.mao.martelo != null and v.mao.martelo.visible and v.mao.aponta < 0.5, "Martelo na mão fechada")
	d.abrir_painel()
	var altura_antes: float = casa.position.y
	d.confirmar()
	conferir(casa not in c.prontos and c.tipo == "Demolir" and not d.painel.visible, "Confirmar demole e o martelo continua")
	conferir(v.mao.golpe > 0 and casa in d.afundando and is_equal_approx(casa.position.y, altura_antes), "Martelada antes de afundar")
	var t0 := 0.0
	while t0 < 0.5:
		v.mao.atualizar(v, solo_casa, 0.05)
		t0 += 0.05
	conferir(v.mao.golpe == 0.0, "Martelada termina")
	c.cancelar()
	v.mao.atualizar(v, solo_casa, 0.1)
	conferir(not v.mao.martelo.visible, "Fora do modo o martelo some")
	# Item 7: "não perguntar de novo" desliga a confirmação nas Opções; o clique seguinte demole direto.
	var outra: Node3D = c.casas_em_ordem()[0]
	v.camera.position = outra.position + Vector3(0, 15, 1)
	c.selecionar("Demolir")
	c.atualizar(outra.position + Vector3.UP * 0.5)
	var dica_com_resumo: bool = c.aviso.text.contains(tr("CLIQUE_DEMOLIR"))
	d.abrir_painel()
	conferir(d.sem_perguntar.visible and not d.sem_perguntar.button_pressed, "Janela tem 'não perguntar de novo'")
	d.sem_perguntar.button_pressed = true
	d.confirmar()
	var Opcoes = preload("res://opcoes.gd")
	conferir(Opcoes.valor("confirmar_demolicao") == false and outra not in c.prontos, "Marcado: demole e desliga a confirmação")
	var terceira: Node3D = c.casas_em_ordem()[0]
	v.camera.position = terceira.position + Vector3(0, 15, 1)
	c.atualizar(terceira.position + Vector3.UP * 0.5)
	var dica_sem_janela: bool = c.aviso.text.contains(tr("CLIQUE_DEMOLIR")) and c.aviso.text.contains(tr("DEMOLIR_VOLTA").get_slice("%", 0).strip_edges())
	var clique2 := InputEventMouseButton.new()
	clique2.button_index = MOUSE_BUTTON_LEFT
	clique2.pressed = true
	clique2.position = Vector2(700, 400)
	c.mouse(clique2, terceira.position)
	clique2 = clique2.duplicate()
	clique2.pressed = false
	c.mouse(clique2, terceira.position)
	conferir(dica_com_resumo and dica_sem_janela and terceira not in c.prontos and not d.painel.visible and c.tipo == "Demolir", "Sem confirmação: clique demole direto e a dica continua")
	Opcoes.definir("confirmar_demolicao", true)
	c.cancelar()
	c.cancelar()
	for i in 200:
		r.atualizar(0.1)
	# A obra termina e acolhe moradores enquanto a confirmação permanece aberta.
	var fim := obra(v, "Casa")
	fim.entregue = fim.custo.duplicate()
	c.trabalhar(fim, fim.total - 0.1)
	c.selecionar("Demolir")
	d.marcar(apontar(v, fim.modelo))
	d.abrir_painel()
	var previa: String = d.detalhes.text
	c.trabalhar(fim, 0.2)
	d.confirmar()
	conferir(d.confirmando and d.mudanca.visible and fim.modelo in c.prontos and d.detalhes.text != previa \
		and d.detalhes.text == "\n".join(d.resumo(d.alvo)), "Conclusão com painel aberto exige nova confirmação")
	for pessoa in r.moradores_da_casa(fim.modelo).slice(1):
		r.tirar_de_casa(pessoa)
	d.confirmar()
	conferir(d.confirmando and fim.modelo in c.prontos and d.detalhes.text.contains(tr("DEMOLIR_SEM_CASA_UM")), "Nova mudança de ocupação avisa no singular")
	antes = pilhas(v, "madeira")
	d.confirmar()
	conferir(not d.confirmando and fim.modelo not in c.prontos and pilhas(v, "madeira") == antes + 3, "Confirmação atualizada devolve três madeiras uma vez")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(preload("res://opcoes.gd").caminho))
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)

func DemolicaoTempo() -> float:
	return preload("res://demolicao.gd").DURACAO + 0.4

# Rua de 15 m pronta saindo da rua principal para o lado livre.
# Item 17: rua de cruzamento a cruzamento, cadeia pela ponta, toco que some e ponta redonda.
func faixa_livre(v, u: float, de: float, ate: float, largura := 0.0) -> bool:
	var c = v.construcao
	for i in 16:
		for w in [-largura, 0.0, largura]:
			var q: Vector2 = c.cidade(u + w, lerpf(de, ate, i / 15.0))
			var solo = v.solo_em(Vector3(q.x, 0, q.y))
			if solo == null or solo.y < 1.5 or v.fixos.any(func(f): return f.grow(1.5).has_point(q)) or c.ligado(q):
				return false
	return true

func nova_estrada(c, a: Vector2, b: Vector2) -> Dictionary:
	var n := ceili(a.distance_to(b) / c.TRECHO - 0.001)
	var feitos := []
	var pagos := []
	for k in n:
		feitos.append(c.TRABALHO_TRECHO)
		pagos.append(true)
	c.restaurar({tipo="Estrada", transform=Transform3D(), lote=Rect2(), feito=n * c.TRABALHO_TRECHO, feitos=feitos,
		pagos=pagos, pontos=PackedVector2Array([a, b])})
	return c.historico.back()

func testar_rua_inteira(v) -> void:
	var c = v.construcao
	var d = c.demolicao
	d.so_pedaco_forcado = false
	var lugar = null
	for u in [-40.0, 40.0, -30.0, 30.0, -24.0, 24.0, 16.0, -16.0]:
		for lado in [1.0, -1.0]:
			if faixa_livre(v, u, lado * 4.0, lado * 19.0, 10.0):
				lugar = [u, lado]
				break
		if lugar != null:
			break
	conferir(lugar != null, "Lugar pra rua com cruzamento")
	if lugar == null:
		return
	var u: float = lugar[0]
	var lado: float = lugar[1]
	# T: rua principal de 15 m e uma saída na metade dela.
	var principal := nova_estrada(c, c.cidade(u, lado * 4.0), c.cidade(u, lado * 19.0))
	var saida := nova_estrada(c, c.cidade(u, lado * 11.5), c.cidade(u + 9.0, lado * 11.5))
	var perto: Vector2 = c.cidade(u, lado * 6.0)
	var alvo: Dictionary = d.alvo_em(Vector3(perto.x, v.solo_em(Vector3(perto.x, 0, perto.y)).y, perto.y))
	var ped: Array = alvo.get("pedacos", [])
	conferir(ped.size() == 1 and ped[0].obra == principal and ped[0].de < 0.01 and absf(ped[0].ate - 7.5) < 0.3, "Martelo pega a rua até o cruzamento")
	conferir(tr("RUA_ATE_CRUZAMENTO") == d.nome(alvo), "Dica diz rua até o cruzamento")
	# Revisão do GPTÉCO: martelo no lado de baixo, depois devagar pro de cima no mesmo trecho de 5 m (o T fica
	# no meio dele): o destaque muda de lado, e demolir tira o lado que está marcado.
	c.selecionar("Demolir")
	var baixo: Vector2 = c.cidade(u, lado * 10.0)
	var cima: Vector2 = c.cidade(u, lado * 13.0)
	var alvo_baixo: Dictionary = d.alvo_em(Vector3(baixo.x, v.solo_em(Vector3(baixo.x, 0, baixo.y)).y, baixo.y))
	var alvo_cima: Dictionary = d.alvo_em(Vector3(cima.x, v.solo_em(Vector3(cima.x, 0, cima.y)).y, cima.y))
	d.marcar(alvo_baixo)
	d.marcar(alvo_cima)
	var mudou: bool = alvo_cima.get("trecho", -1) == alvo_baixo.get("trecho", -2) and d.alvo.get("pedacos", [{de=0.0}])[0].de > 7.0
	d.marcar(alvo_baixo)
	mudou = mudou and d.alvo.get("pedacos", [{de=9.0}])[0].de < 0.01
	conferir(mudou, "Destaque troca de lado no cruzamento dentro do mesmo trecho")
	c.cancelar()
	d.demolir(alvo)
	var ruas: Array = c.historico.filter(func(o): return o.tipo == "Estrada")
	var cobre_tirado := ruas.any(func(o): return c.distancia_da_trilha(perto, o.trilha) < c.MEIA_LARGURA)
	var resto := ruas.filter(func(o): return c.distancia_da_trilha(c.cidade(u, lado * 16.0), o.trilha) < 0.1)
	conferir(not cobre_tirado and resto.size() == 1 and absf(c.comprimento_da_trilha(resto[0].trilha) - 7.5) < 0.3, "Sai só até o cruzamento, o resto fica")
	conferir(ruas.any(func(o): return c.distancia_da_trilha(c.cidade(u + 8.0, lado * 11.5), o.trilha) < 0.1), "A saída continua (refeita)")
	# Ponta livre redonda: a ponta de cima da rua que sobrou tem faixa além do fim.
	var ponta_redonda := false
	if resto.size() == 1:
		var t: PackedVector2Array = resto[0].trilha
		var fim: Vector2 = t[t.size() - 1]
		var alem: Vector2 = fim + t[t.size() - 2].direction_to(fim) * c.MEIA_LARGURA * 0.8
		var malha: Mesh = resto[0].modelo.get_child(0).mesh
		for k in malha.get_surface_count():
			for q in malha.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
				ponta_redonda = ponta_redonda or Vector2(q.x, q.z).distance_to(alem) < c.MEIA_LARGURA * 0.35
	conferir(ponta_redonda, "Ponta livre com acabamento redondo")
	# Sobra curta some junto: outra saída a 1,5 m da ponta; tirar a rua entre as duas saídas não deixa toco.
	nova_estrada(c, c.cidade(u, lado * 17.5), c.cidade(u - 9.0, lado * 17.5))
	var q14: Vector2 = c.cidade(u, lado * 14.5)
	var alvo3: Dictionary = d.alvo_em(Vector3(q14.x, v.solo_em(Vector3(q14.x, 0, q14.y)).y, q14.y))
	d.demolir(alvo3)
	var toco: Vector2 = c.cidade(u, lado * 18.6)
	conferir(not alvo3.is_empty() and not c.historico.any(func(o): return o.tipo == "Estrada" and c.distancia_da_trilha(toco, o.trilha) < c.MEIA_LARGURA), "Toco que sobra some junto")
	# Cadeia: duas estradas emendadas pela ponta, sem mais ninguém ali, saem juntas.
	var lugar2 = null
	for u2 in [-36.0, 36.0, -20.0, 20.0, 44.0, -44.0, 12.0, -12.0]:
		for lado2 in [1.0, -1.0]:
			if absf(u2 - u) > 6.0 and faixa_livre(v, u2, lado2 * 4.0, lado2 * 19.0):
				lugar2 = [u2, lado2]
				break
		if lugar2 != null:
			break
	conferir(lugar2 != null, "Lugar pra rua emendada")
	if lugar2 != null:
		var a1 := nova_estrada(c, c.cidade(lugar2[0], lugar2[1] * 4.0), c.cidade(lugar2[0], lugar2[1] * 11.0))
		var a2 := nova_estrada(c, c.cidade(lugar2[0], lugar2[1] * 11.0), c.cidade(lugar2[0], lugar2[1] * 19.0))
		var q1: Vector2 = c.cidade(lugar2[0], lugar2[1] * 6.0)
		var alvo2: Dictionary = d.alvo_em(Vector3(q1.x, v.solo_em(Vector3(q1.x, 0, q1.y)).y, q1.y))
		conferir(alvo2.get("pedacos", []).size() == 2, "Rua emendada pela ponta vale como uma")
		d.demolir(alvo2)
		conferir(a1 not in c.historico and a2 not in c.historico and not c.historico.any(func(o): return o.tipo == "Estrada" and c.distancia_da_trilha(c.cidade(lugar2[0], lugar2[1] * 15.0), o.trilha) < 1.0), "As duas saem")
	d.so_pedaco_forcado = null

func estrada(v) -> Dictionary:
	var c = v.construcao
	for u in [36, -36, 20, -20, 12, -12]:
		for lado in [-1, 1]:
			var a: Vector2 = c.cidade(u, lado * 3.0)
			var b: Vector2 = c.cidade(u, lado * 18.0)
			var livre := true
			for i in 16:
				var q := a.lerp(b, i / 15.0)
				var solo = v.solo_em(Vector3(q.x, 0, q.y))
				if solo == null or solo.y < 1.5 or v.fixos.any(func(f): return f.grow(1.5).has_point(q)):
					livre = false
					break
			if not livre:
				continue
			c.restaurar({tipo="Estrada", transform=Transform3D(), lote=Rect2(), feito=4.5, feitos=[1.5, 1.5, 1.5],
				pagos=[true, true, true], pontos=PackedVector2Array([a, b])})
			c.atualizar_caminhos()
			return c.historico.back()
	return {}
