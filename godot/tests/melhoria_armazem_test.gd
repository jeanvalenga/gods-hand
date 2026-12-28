extends SceneTree

# godot --headless --fixed-fps 60 --path . --script res://tests/melhoria_armazem_test.gd [-- nome do caso]
# Armazém nível 2: o Livro, a obra com ele funcionando, os saldos quando o limite muda, demolir e o save.
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Construcao = preload("res://construcao.gd")
const SABER := "armazem_2"
const CAMINHO := "user://melhoria_armazem.save"
var falhas := 0

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	executar.call_deferred()

func conferir(ok: bool, nome: String) -> void:
	print(nome, " ", ok)
	falhas += int(not ok)

func executar() -> void:
	seed(31)
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["livro", "modelo", "saldos", "mao", "gente", "derrubar", "salvar", "estragado"]:
		if pedidos.is_empty() or caso in pedidos:
			await call(caso)
	if falhas == 0:
		print("TUDO OK")
	quit(mini(falhas, 1))

func ilha(dados := {}):
	var v = load("res://avora.tscn").instantiate()
	if not dados.is_empty():
		v.praca_salva = Arquivo.praca_de(dados)
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.tutu.espera = 9999.0
	if dados.is_empty():
		Pronta.povoar(v)
		v.deus.conhecimentos.append(SABER)
	else:
		conferir(Arquivo.restaurar(v, dados), "A ilha volta")
	v.mata.frutas.clear()
	v.celeiros.consumindo = false
	return v

func reabrir(v):
	conferir(Arquivo.gravar(CAMINHO, Arquivo.capturar(v)), "Grava")
	await fim(v)
	var dados := Arquivo.ler(CAMINHO)
	conferir(not dados.is_empty(), "E o save abre")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	return await ilha(dados)

func fim(v) -> void:
	v.queue_free()
	await process_frame

func predio(v) -> Node3D:
	return Pronta.armazem(v)

func melhorar(v) -> Dictionary:
	v.construcao.reformar(predio(v), SABER)
	return v.construcao.reforma_de(predio(v))

func limites(v) -> Array:
	return [v.armazens.saldo(predio(v), "madeira").limite, v.armazens.saldo(predio(v), "pedra").limite]

func terminar(v, o: Dictionary) -> void:
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)

func demolir(v) -> Dictionary:
	return v.construcao.demolicao.demolir({predio = predio(v), obra = v.construcao.demolicao.obra_de(predio(v))})

# Madeira e pedra: guardadas, em pilha, nas costas e já entregues na melhoria.
func material(v) -> Array:
	var soma := [v.armazens.total("madeira"), v.armazens.total("pedra")]
	for m in v.rotinas.moradores:
		if m.frete.get("retirado", false):
			soma[int(m.frete.tipo == "pedra")] += m.frete.qtd
		if m.carga > 0:
			soma[int(m.tipo == "pedra")] += m.carga
		soma[int(m.material == "pedra")] += m.madeira
	for o in v.construcao.obras:
		if o.has("reforma"):
			soma[0] += o.entregue.madeira
			soma[1] += o.entregue.pedra
	return soma

# Sem árvore nem pedra pra buscar, a conta do material fica exata.
func sem_fontes(v) -> void:
	for n in v.rotinas.reservas:
		v.rotinas.reservas[n] = 0

func fretes(v, retirado: bool) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.obra.has("reforma") and not m.frete.is_empty() and m.frete.retirado == retirado) \
		.map(func(m): return [m.frete.tipo, m.frete.qtd])

func dar_a_todos(v, oficio: String) -> void:
	for m in v.rotinas.moradores:
		v.oficios.dar(m, oficio)

func andar_ate(v, pronto: Callable, segundos := 400.0) -> bool:
	for i in roundi(segundos * 10):
		if pronto.call():
			return true
		v._physics_process(0.1)
	return pronto.call()

# --- Casos ---------------------------------------------------------------------------------------------

func livro() -> void:
	var v = await ilha()
	var n := predio(v)
	var p = v.melhoria
	var l = v.livro
	v.deus.conhecimentos.clear()
	v.alvo = n.position
	v.atualizar_camera()
	p.abrir_da(n)
	p.apontar(n, true, 0.1)
	p.apontar(n, true, 0.5)
	conferir(not p.aberto() and not p.no_alto.visible, "Sem aprender, o armazém não oferece Melhorar")
	v.deus.essencia = 15
	l.abrir()
	var cartao: Dictionary = l.cartoes[SABER]
	conferir("20 madeiras e 8 pedras" in cartao.estado.text and not cartao.botao.disabled, "O cartão do Livro: %s" % cartao.estado.text)
	cartao.botao.pressed.emit()
	conferir(v.essencia.sabe(SABER) and v.deus.essencia == 0 and "Melhorar" in cartao.estado.text, "15 de Essência ensina: %s" % cartao.estado.text)
	l.fechar()
	p.apontar(n, true, 0.1)
	p.apontar(n, true, 0.5)
	conferir(p.no_alto.visible, "Aprendido, o botão aparece em cima do armazém")
	p.no_alto.pressed.emit()
	var vistas: Array = p.caixa.find_children("Opcao_*", "HBoxContainer", true, false).filter(func(x): return x.visible)
	var textos: Array = vistas[0].get_child(0).get_children().map(func(x): return x.text)
	conferir(p.aberto() and vistas.size() == 1 and p.cabeca.text == "Melhorar o armazém" and textos == ["Armazém nível 2", "Guarda 250 madeiras e 150 pedras", "Custa 20 madeiras e 8 pedras"], "O painel mostra só ele: %s" % [textos])
	conferir("recebendo" in p.recado.text, "E diz que ele segue funcionando")
	p.escolher("popular")
	conferir(v.construcao.obras.is_empty(), "Caminho de casa não serve em armazém")
	p.abrir_da(n)
	p.escolher(SABER)
	var o: Dictionary = v.construcao.reforma_de(n)
	conferir(not o.is_empty() and o.tipo == "Armazém" and limites(v) == [100, 50] and is_instance_valid(o.andaime), "Escolher começa a obra, com andaime e os limites de antes")
	terminar(v, o)
	conferir(limites(v) == [250, 150] and v.construcao.obras.is_empty(), "Pronto: 250 e 150")
	v.armazens.dica(n, Vector2(600, 300), 0.1)
	var dica: String = v.armazens.dica(n, Vector2(600, 300), 1.0)
	conferir(dica.begins_with("Armazém nível 2") and "/250" in dica and "/150" in dica, dica)
	p.abrir_da(n)
	conferir(not p.aberto(), "Um nível só")
	conferir(v.construcao.vagas_de(n) == 0 and v.construcao.conforto_de(n) == 0.0 and n not in v.construcao.casas_em_ordem(), "E não vira casa")
	await fim(v)

func saldos() -> void:
	var v = await ilha()
	var a = v.armazens
	var n := predio(v)
	dar_a_todos(v, "construtor")
	Pronta.guardar(v, 95, 48)
	var s = a.saldo(n, "madeira")
	var m = v.rotinas.moradores[0]
	m.esperar()
	m.tipo = "madeira"
	m.carga = 4
	v.rotinas.decidir(m)
	s.reservar(77, 6)
	conferir(m.estado == "entregar" and s.a_caminho == 4 and s.vagas() == 1, "Uma viagem a caminho e material separado")
	var o := melhorar(v)
	conferir(a.receber(n, "madeira", 1) == 0 and s.quantidade == 96 and s.a_caminho == 4 and s.reservado == 6, "Em obra, segue recebendo com o limite de antes")
	conferir(s.reservar(78, 3) == 3 and s.retirar(78) == 3, "E entregando")
	terminar(v, o)
	conferir(is_same(s, a.saldo(n, "madeira")) and [s.quantidade, s.a_caminho, s.reservado, s.vagas()] == [93, 4, 6, 153], "O limite muda e nada se perde: estoque, viagem e reserva")
	conferir(is_same(m.entrega, s) and andar_ate(v, func(): return m.carga == 0) and s.a_caminho == 0, "Quem vinha a caminho entrega")
	conferir(a.receber(n, "madeira", 200) > 0 and s.quantidade + s.a_caminho == 250 and a.receber(n, "pedra", 200) > 0 and a.saldo(n, "pedra").quantidade == 150, "Enche até 250 e 150")
	conferir(n.get_node("madeira").visible and n.get_node("pedra").visible, "Com as pilhas à mostra")
	await fim(v)

# O que a mão solta no armazém em obra entra no estoque, mesmo com a melhoria já servida.
func mao() -> void:
	var v = await ilha()
	var n := predio(v)
	Pronta.guardar(v, 30, 10)
	for servida in [false, true]:
		var o: Dictionary = melhorar(v) if not servida else v.construcao.reforma_de(n)
		if servida:
			o.entregue = o.custo.duplicate()
		var pilha = v.lenha.criar(v.solo_em(n.position + Vector3(9, 0, 0)), 8, false, "pedra")
		var antes: int = v.armazens.saldo(n, "pedra").quantidade
		v.segurado = pilha
		v.pose_original = pilha.transform
		v.origem = pilha.position
		var na_obra: bool = v.suprimentos.entregar_da_mao(n.position)
		if not na_obra:
			v.segurado = null
			v.lenha.soltar(pilha, n.position)
		conferir(not na_obra and v.armazens.saldo(n, "pedra").quantidade == antes + 8, "Soltar pilha no armazém em obra%s guarda nele" % (" já servida" if servida else ""))
	await fim(v)

# Do começo ao fim com os construtores, tirando o material do próprio armazém.
func gente() -> void:
	var v = await ilha()
	dar_a_todos(v, "construtor")
	Pronta.guardar(v, 60, 40)
	sem_fontes(v)
	var havia := material(v)
	melhorar(v)
	conferir(andar_ate(v, func(): return not fretes(v, true).is_empty()), "O construtor tira do próprio armazém")
	var comeco: float = v.ciclo.simulado
	conferir(andar_ate(v, func(): return v.construcao.obras.is_empty(), 900.0), "E a equipe termina (%d s)" % (v.ciclo.simulado - comeco))
	conferir(limites(v) == [250, 150] and material(v) == [havia[0] - 20, havia[1] - 8], "Gastou 20 e 8, e mais nada %s %s" % [havia, material(v)])
	conferir(v.armazens.saldo(predio(v), "madeira").reservado == 0 and v.armazens.saldo(predio(v), "pedra").reservado == 0, "Sem reserva esquecida")
	await fim(v)

func demolir_no_meio(v, nome: String) -> void:
	var havia := material(v)
	var n := predio(v)
	var volta := demolir(v)
	conferir(v.construcao.obras.is_empty() and n not in v.armazens.locais and v.rotinas.moradores.all(func(m): return m.obra.is_empty()), "%s: a obra vai junto e a equipe larga" % nome)
	var ha := material(v)
	conferir(ha[0] >= havia[0] and ha[1] >= havia[1] and ha[0] <= havia[0] + 5 and ha[1] <= havia[1] + 2, "%s: o estoque e o material da obra ficam no chão, com a metade do armazém %s %s %s" % [nome, havia, ha, volta])

# O desenho: pilhas nos lugares do GPTÉCO, camadas pelo estoque, uma malha só, andaime sem contar o estoque e a luz da noite.
func modelo() -> void:
	var v = await ilha()
	var n := predio(v)
	Pronta.guardar(v, 100, 50)
	var o := melhorar(v)
	var sem: Vector3 = o.andaime.find_children("*", "MeshInstance3D", true, false).map(func(p): return p.position).reduce(func(a, b): return a if a.z > b.z else b)
	conferir(sem.z < 2.2, "O andaime fica nas paredes, não nas pilhas (%.2f)" % sem.z)
	var teto := func() -> float: return v.mao.predios_sem_caixa(v).filter(func(x): return x[0].has_point(Vector2(n.position.x, n.position.z)))[0][1]
	var antes: float = teto.call()
	terminar(v, o)
	conferir(teto.call() > antes + 0.8, "A mão passa por cima do telhado novo (%.2f, era %.2f)" % [teto.call(), antes])
	var camadas := func(tipo: String) -> Array:
		return [tipo, tipo + "_2"].map(func(nome):
			var p: MeshInstance3D = n.get_node(nome)
			if not p.visible:
				return 0
			return range(1, 7).filter(func(k): return p.mesh == (v.lenha.modelo(k, 2) if tipo == "madeira" else v.lenha.modelo_pedra(k, 2)))[0])
	conferir(camadas.call("madeira") == [5, 0] and camadas.call("pedra") == [4, 0], "100 de 250 e 50 de 150: %s e %s camadas" % [camadas.call("madeira"), camadas.call("pedra")])
	var ok := true
	for caso in [[0, 0, [0, 0], [0, 0]], [1, 1, [1, 0], [1, 0]], [126, 76, [6, 1], [6, 1]], [250, 150, [6, 6], [6, 6]]]:
		Pronta.guardar(v, caso[0], caso[1])
		v.armazens.exibir(n)
		ok = ok and camadas.call("madeira") == caso[2] and camadas.call("pedra") == caso[3]
	conferir(ok, "Vazio, uma unidade, metade e cheio mostram as camadas certas")
	var cheia: AABB = v.lenha.modelo(6, 2).get_aabb()
	var comum: AABB = v.lenha.modelo(4).get_aabb()
	conferir(is_equal_approx(cheia.size.x, comum.size.x) and is_equal_approx(cheia.size.z, comum.size.z) and cheia.size.y > comum.size.y + 0.6, "A pilha cresce pra cima, sem alargar: %s, era %s" % [cheia.size, comum.size])
	var onde: Vector3 = v.global_transform.affine_inverse() * n.get_node("madeira_2").global_position
	conferir(onde.distance_to(n.transform.orthonormalized() * Vector3(-1.65, 0.015, 2.16)) < 0.01 and absf(n.get_node("pedra").global_basis.get_scale().x - 0.535) < 0.001, "No lugar e no tamanho do desenho, em metros")
	conferir(v.ceu.modelo_da_casa(n) == n.get_node("Visual/Predio") and n.find_children("*", "MeshInstance3D", true, false).size() == 5, "Só o desenho novo e as quatro pilhas")
	v.ciclo.hora = 905.0
	for i in 10:
		v.ceu.atualizar(0.3)
	conferir(v.ceu.janelas.has(n.get_node("Visual/Predio").mesh) and v.ceu.janelas[n.get_node("Visual/Predio").mesh].no.multimesh.visible_instance_count == 1, "De noite as janelas dele acendem")
	await fim(v)

func demolir_em_obra(retirado: bool) -> void:
	var v = await ilha()
	dar_a_todos(v, "construtor")
	Pronta.guardar(v, 60, 40)
	sem_fontes(v)
	melhorar(v)
	andar_ate(v, func(): return not fretes(v, retirado).is_empty())
	conferir(not fretes(v, retirado).is_empty(), "Material %s" % ("nas costas" if retirado else "separado"))
	demolir_no_meio(v, "Demolir com material %s" % ("nas costas" if retirado else "separado"))
	await fim(v)

func derrubar() -> void:
	await demolir_em_obra(false)
	await demolir_em_obra(true)
	await demolir_pronto()

func demolir_pronto() -> void:
	var v = await ilha()
	terminar(v, melhorar(v))
	Pronta.guardar(v, 200, 120)
	var volta: Dictionary = v.construcao.demolicao.recuperavel({predio = predio(v), obra = v.construcao.demolicao.obra_de(predio(v))})
	conferir(volta == {madeira = 215, pedra = 126}, "Demolir pronto devolve o estoque e metade do armazém e da melhoria %s" % volta)
	v.armazens.exibir(predio(v))
	var pilhas: Array = predio(v).get_children().filter(func(p): return p.has_meta("estoque"))
	var cheias: bool = pilhas.size() == 4 and pilhas.all(func(p): return p.visible)
	demolir(v)
	conferir(cheias and pilhas.all(func(p): return not p.visible), "As quatro pilhas da frente somem na hora")
	conferir(material(v) == [215, 126], "E tudo cabe no chão %s" % [material(v)])
	await fim(v)

func salvar() -> void:
	# Pronto, com mais do que cabia antes, material separado e gente a caminho.
	var v = await ilha()
	dar_a_todos(v, "construtor")
	terminar(v, melhorar(v))
	Pronta.guardar(v, 230, 140)
	var m = v.rotinas.moradores[0]
	m.esperar()
	m.tipo = "madeira"
	m.carga = 4
	v.rotinas.decidir(m)
	v = await reabrir(v)
	var s = v.armazens.saldo(predio(v), "madeira")
	conferir(limites(v) == [250, 150] and s.quantidade == 230 and v.armazens.saldo(predio(v), "pedra").quantidade == 140 and s.a_caminho == 4, "Pronto: volta com 250 e 150, o estoque e a viagem")
	conferir(v.construcao.nome_do_predio(predio(v)) == "Armazém nível 2" and v.construcao.obras.is_empty(), "E sem obra nenhuma")
	m = v.rotinas.moradores[0]
	conferir(andar_ate(v, func(): return m.carga == 0) and v.armazens.total("madeira") >= 234, "Quem vinha entrega")
	await fim(v)
	# No meio: com o material só separado, com ele nas costas e com metade do trabalho.
	v = await ilha()
	dar_a_todos(v, "construtor")
	Pronta.guardar(v, 60, 40)
	sem_fontes(v)
	melhorar(v)
	for etapa in ["separado", "nas costas", "pela metade"]:
		conferir(andar_ate(v, func():
			var o: Dictionary = v.construcao.reforma_de(predio(v))
			return o.feito > 30.0 if etapa == "pela metade" else not fretes(v, etapa == "nas costas").is_empty(), 900.0), "Obra com material %s" % etapa)
		var antes := retrato(v)
		v = await reabrir(v)
		sem_fontes(v)
		conferir(retrato(v) == antes, "Salvar assim volta igual %s %s" % [antes, retrato(v)])
	conferir(andar_ate(v, func(): return v.construcao.obras.is_empty(), 900.0) and limites(v) == [250, 150] and material(v) == [40, 32], "E a equipe termina depois de abrir %s" % [material(v)])
	await fim(v)

func retrato(v) -> Array:
	var o: Dictionary = v.construcao.reforma_de(predio(v))
	var a = v.armazens
	return [o.reforma, snappedf(o.feito, 0.01), o.entregue, limites(v), fretes(v, false), fretes(v, true), material(v), a.saldo(predio(v), "madeira").reservado, a.saldo(predio(v), "pedra").reservado]

func estragado() -> void:
	var boa := {tipo = "Armazém", feito = 9.0, total = 9.0, reforma = {nivel = SABER, feito = 3.0, entregue = {madeira = 20, pedra = 8}}}
	var trocada := boa.duplicate(true)
	trocada.reforma.nivel = "popular"
	var demais := boa.duplicate(true)
	demais.reforma.entregue.pedra = 16
	conferir(Construcao.nivel_valido(boa) and not Construcao.nivel_valido(trocada) and not Construcao.nivel_valido(demais) \
		and Construcao.nivel_valido({tipo = "Armazém", feito = 9.0, total = 9.0, nivel = SABER}) \
		and not Construcao.nivel_valido({tipo = "Casa", feito = 9.0, total = 9.0, nivel = SABER}) \
		and not Construcao.nivel_valido({tipo = "Armazém", feito = 9.0, total = 9.0, nivel = "popular"}), "Melhoria de outro prédio ou com material demais no save é recusada")
