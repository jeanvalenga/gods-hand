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
	conferir(r.sem_teto == 1 and r.casa_para_nascer() == null, "Painel conta o sem casa e ninguém nasce")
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
	conferir(r.sem_casa().size() == 4 and r.casa_para_nascer() == null, "Seis moradores e duas vagas: 4 sem casa e sem nascimento")

	# Casa feita pelo jogador: desfaz o alinhamento e devolve 3 madeiras.
	var alinhamento: int = v.milagres.alinhamento
	antes = pilhas(v, "madeira")
	var a_nova := apontar(v, nova.modelo)
	conferir(a_nova.obra == nova and d.recuperavel(a_nova) == {madeira=3, pedra=0}, "Casa do jogador sob o martelo")
	d.demolir(a_nova)
	conferir(nova not in c.historico and v.milagres.alinhamento == alinhamento - 3 and pilhas(v, "madeira") == antes + 3, "Casa do jogador sai do histórico e desfaz o alinhamento")

	# Santuário pronto: 50% de 8 madeiras e 4 pedras, alinhamento desfeito.
	var santuario := obra(v, "Santuário", true)
	alinhamento = v.milagres.alinhamento
	antes = pilhas(v, "pedra")
	var madeira_antes := pilhas(v, "madeira")
	d.demolir(apontar(v, santuario.modelo))
	conferir(v.milagres.alinhamento == alinhamento - 14 and pilhas(v, "pedra") == antes + 2 and pilhas(v, "madeira") == madeira_antes + 4, "Santuário devolve 4 e 2 e desfaz +14")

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
		var a_trecho: Dictionary = d.alvo_em(meio)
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
	d.abrir_painel()
	d.confirmar()
	conferir(casa not in c.prontos and c.tipo == "Demolir" and not d.painel.visible, "Confirmar demole e o martelo continua")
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
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)

func DemolicaoTempo() -> float:
	return preload("res://demolicao.gd").DURACAO + 0.4

# Rua de 15 m pronta saindo da rua principal para o lado livre.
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
