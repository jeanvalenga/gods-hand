extends SceneTree

# Rodada 3C.1 · Menu de construções. Barra principal só com Construir, Demolir, Chuva, Fogo e Chamar
# Tutu; girar e cancelar só construindo. B abre e fecha, Esc fecha sem pausar, escolher fecha e põe o
# molde na mão, clicar no mundo fecha. Seis abas por função com os cartões certos;
# faltar material não bloqueia, só pinta o número de vermelho. Construção sem o conhecimento some
# com a aba. Miniaturas pedidas uma vez só, também numa segunda partida.
const Pronta = preload("res://vila_pronta.gd")
const Miniaturas = preload("res://miniaturas.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func ilha():
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	return v

func tecla(v, codigo: Key) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = codigo
	v._unhandled_input(e)

func clicar(v, ponto: Vector2, botao := MOUSE_BUTTON_LEFT) -> void:
	for apertado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = botao
		e.pressed = apertado
		e.position = ponto
		v.mouse(e)

func nomes(caixa: Node) -> Array:
	return caixa.get_children().map(func(n): return str(n.name))

func testar() -> void:
	var v = await ilha()
	var c = v.construcao
	var m = c.catalogo
	var principal: Control = v.get_node("BarraPrincipal")
	await process_frame
	# Barra principal.
	var na_barra := []
	for filho in principal.get_children():
		if filho == c.barra or filho == v.milagres.barra:
			na_barra.append_array(nomes(filho))
		elif filho is Button:
			na_barra.append(str(filho.name))
	conferir(na_barra == ["Construir", "Demolir", "Melhorias", "Chuva", "Fogo", "Cura", "Gravidade", "ChamarTutu"], "Barra principal %s" % [na_barra])
	var controles: Control = v.get_node("AcoesDoDeus/Controles")
	v._physics_process(1.0 / 60)
	conferir(not controles.visible and v.tutu.cartao.visible and not v.tutu.menu.visible, "Girar e cancelar escondidos sem construção, cartão do Tutu à vista e fechado")
	# B abre e fecha.
	tecla(v, KEY_B)
	conferir(m.aberto() and c.barra.get_node("Construir").button_pressed and c.tipo == "", "B abre o menu")
	conferir(m.abas_visiveis() == ["Moradia", "Produção", "Armazenamento", "Comunidade", "Fé"], "Cinco abas na ordem")
	var por_aba := {}
	for a in m.abas_visiveis():
		m.trocar_aba(a)
		por_aba[a] = m.botoes.keys()
	conferir(por_aba == {"Moradia": ["Casa"], "Produção": ["Campo"], "Armazenamento": ["Armazém", "Celeiro"], "Comunidade": ["Poço", "Mural", "Recanto do Tutu"], "Fé": ["Templo", "Santuário", "Totem"]}, "Cartões por aba %s" % [por_aba])
	m.trocar_aba("Armazenamento")
	tecla(v, KEY_B)
	conferir(not m.aberto() and not c.barra.get_node("Construir").button_pressed, "B fecha o menu")
	tecla(v, KEY_B)
	conferir(m.aba == "Armazenamento" and m.botoes.keys() == ["Armazém", "Celeiro"], "Reabre na última aba usada")
	# Com tudo aprendido: cada cartão na aba dele, e as cinco abas e a descrição cabem na largura.
	var sabia: Array = v.deus.conhecimentos.duplicate()
	v.deus.conhecimentos.append_array(["casa_de_oficios", "pedreira", "creche", "popular", "confortavel", "armazem_2", "pedreira_2"])
	# A menor tela que o jogo promete. O desenho é sempre de 1440 x 810, encolhido.
	root.size = Vector2i(1280, 720)
	await process_frame
	m.posicionar()
	por_aba.clear()
	var apertadas := []
	for a in m.abas_visiveis():
		m.trocar_aba(a)
		por_aba[a] = m.botoes.keys()
		for nome in m.botoes:
			m.mostrar_descricao(nome)
			await process_frame
			await process_frame
			var b: Button = m.botoes[nome]
			var titulo: Label = b.find_child("Nome", true, false)
			var fora: bool = not m.painel.get_global_rect().encloses(b.get_global_rect()) or titulo.get_minimum_size().x > b.size.x - 16 or b.get_child(0).get_combined_minimum_size().y > b.size.y - 16
			if fora or not v.get_viewport().get_visible_rect().encloses(m.painel.get_global_rect()) or m.descricao.get_line_count() > 2 or m.painel.get_combined_minimum_size().x > m.painel.size.x or m.abas.size.y > 36:
				apertadas.append(nome)
	conferir(por_aba == {"Moradia": ["Casa", "popular", "confortavel", "Creche"], "Produção": ["Campo", "Pedreira"], "Armazenamento": ["Armazém", "armazem_2", "Celeiro"], "Comunidade": ["Poço", "Mural", "Casa de Ofícios", "Recanto do Tutu"], "Fé": ["Templo", "Santuário", "Totem"]}, "Cartões com tudo aprendido %s" % [por_aba])
	conferir(apertadas.is_empty(), "Cartões, abas e descrição cabem em 1280 x 720 %s" % [apertadas])
	root.size = Vector2i(1440, 810)
	await process_frame
	m.posicionar()
	m.fechar()
	m.abrir()
	# O cartão do melhorado: nome, preço, miniatura dele e o que muda. Os números do texto são os do jogo.
	m.trocar_aba("Moradia")
	conferir(m.botoes.popular.find_child("Nome", true, false).text == tr("MELHORIA_NOME_POPULAR") and m.custos.popular.keys() == ["madeira"] and m.custos.popular.madeira.text == "17" and m.custos.confortavel.pedra.text == "7", "Nome e preço da popular e da confortável")
	conferir(["popular", "confortavel", "armazem_2"].all(func(nivel): return Miniaturas.feitas.get(nivel, 0) == 1), "Miniatura do modelo melhorado, pedida uma vez")
	var difere := []
	for nivel in ["popular", "confortavel", "armazem_2"]:
		m.mostrar_descricao(nivel)
		var dados: Dictionary = c.MELHORIAS[nivel]
		var numeros: Array = [dados.vagas] if dados.has("vagas") else [dados.limite.x, dados.limite.y]
		if not m.descricao.text.begins_with(c.nome_da_melhoria(nivel)) or not numeros.all(func(n): return str(n) in m.descricao.text) or tr("DESC_" + nivel.to_upper()) == "DESC_" + nivel.to_upper():
			difere.append(nivel)
	conferir(difere.is_empty(), "A descrição diz no que difere %s" % [difere])
	v.deus.conhecimentos.assign(sabia)
	tecla(v, KEY_B)
	# Esc fecha sem abrir a pausa.
	var pausas := [0]
	v.pedir_menu.connect(func(): pausas[0] += 1)
	tecla(v, KEY_B)
	tecla(v, KEY_ESCAPE)
	conferir(not m.aberto() and pausas[0] == 0, "Esc fecha o menu sem pausar")
	tecla(v, KEY_ESCAPE)
	conferir(pausas[0] == 1, "Esc com o menu fechado e a mão vazia continua abrindo a pausa")
	# Sem material: cartão vermelho, mas a escolha funciona.
	Pronta.estoque(v).madeira = 0
	Pronta.estoque(v).pedra = 0
	m.aba = "Armazenamento"
	m.abrir()
	var numero: Label = m.custos["Celeiro"].madeira
	conferir(numero.theme_type_variation == "CustoFalta" and m.custos["Celeiro"].pedra.theme_type_variation == "CustoFalta" and m.falta("Celeiro") == Vector2i(12, 4), "Sem material o custo fica vermelho")
	conferir(not m.botoes["Celeiro"].disabled, "Faltar material não desativa o cartão")
	m.botoes["Celeiro"].pressed.emit()
	conferir(not m.aberto() and c.tipo == "Celeiro" and c.molde != null and c.barra.get_node("Construir").button_pressed, "Escolher fecha o menu e põe o molde na mão")
	v._physics_process(1.0 / 60)
	conferir(controles.visible, "Construindo, girar e cancelar aparecem")
	# Jean, 22 dez: vermelho é só "não dá para construir aqui". Sem recurso o molde fica verde, em todos os tipos.
	var verdes := []
	var vermelhos := []
	var ocupado = v.solo_em(v.desejos.no.position)
	# O poço e o mural já estão de pé, e são um só.
	var tipos: Array = c.fichas.keys().filter(func(t): return t != "Estrada" and not (c.fichas[t].unico and c.ja_tem(t)))
	for tipo in tipos:
		c.selecionar(tipo)
		c.atualizar(ocupado)
		if c.tinta.albedo_color.r > c.tinta.albedo_color.g:
			vermelhos.append(tipo)
		for k in 400:
			c.atualizar(v.solo_em(v.desejos.no.position + Vector3.RIGHT.rotated(Vector3.UP, k * 2.4) * (18 + k * 0.1)))
			if c.local_livre:
				break
		if c.local_livre and not c.valido and c.tinta.albedo_color.g > c.tinta.albedo_color.r:
			verdes.append(tipo)
	conferir(verdes == tipos and vermelhos == verdes, "Sem recurso o molde fica verde onde dá para construir e vermelho onde não dá %s" % [verdes])
	var obras_antes: int = c.obras.size()
	c.confirmar()
	conferir(c.obras.size() == obras_antes + 1 and c.obras.back().entregue.madeira == 0, "Confirmar sem recurso deixa a obra esperando material")
	var copiou: bool = c.copiar(c.obras.back().modelo.position)
	c.pendente = false
	for k in 400:
		c.atualizar(v.solo_em(v.desejos.no.position + Vector3.RIGHT.rotated(Vector3.UP, k * 2.4) * (18 + k * 0.1)))
		if c.local_livre:
			break
	conferir(copiou and c.local_livre and c.tinta.albedo_color.g > c.tinta.albedo_color.r, "Cópia sem recurso também fica verde")
	# Estrada: puxando sem madeira continua verde.
	Pronta.rua(v)
	c.selecionar("Estrada")
	var saida: Vector2 = c.cidade(28, 0)
	c.inicio = saida
	c.trilha = PackedVector2Array([saida])
	for k in 12:
		var q: Vector2 = c.cidade(28, k * 0.7)
		c.atualizar(v.solo_em(Vector3(q.x, 0, q.y)))
	conferir(c.local_livre and not c.valido and c.tinta.albedo_color.g > c.tinta.albedo_color.r, "Estrada sem madeira fica verde")
	c.cancelar()
	c.selecionar("Celeiro")
	# Com material, o número volta ao normal enquanto o menu está aberto.
	c.cancelar()
	Pronta.estoque(v).madeira = 50
	Pronta.estoque(v).pedra = 50
	m.abrir()
	v.tempo += 1.0
	m.atualizar()
	conferir(m.custos["Celeiro"].madeira.theme_type_variation == "CustoObra", "Com material o número volta ao normal")
	m.mostrar_descricao("Celeiro")
	conferir(m.descricao.text.begins_with(tr("Celeiro")) and m.descricao.text.contains(tr("DESC_CELEIRO")), "Descrição do cartão no topo do painel")
	m.fechar()
	# Revisão do GPTÉCO: mão sobre o armazém com o menu aberto não mostra o estoque por cima dos cartões.
	v.set_physics_process(true)
	var deposito: Node3D = v.get_node("Deposito")
	var alvo: Vector2 = v.camera.unproject_position(deposito.global_position + Vector3.UP * 1.5)
	var mexer := InputEventMouseMotion.new()
	mexer.position = alvo
	v.mouse(mexer)
	v.cursor = alvo
	for i in 60:
		v._physics_process(1.0 / 60)
	var com_dica: bool = c.aviso.visible and not c.aviso.text.is_empty()
	m.abrir()
	for i in 60:
		v._physics_process(1.0 / 60)
	conferir(com_dica and not c.aviso.visible and v.iluminado == null, "Menu aberto esconde a dica do armazém sob a mão")
	m.fechar()
	v.set_physics_process(false)
	# Construir com uma construção na mão abre o menu e solta o molde.
	m.fechar()
	c.selecionar("Casa")
	clicar(v, c.barra.get_node("Construir").get_global_rect().get_center())
	conferir(m.aberto() and c.tipo == "" and c.molde == null, "Construir com molde na mão troca pelo menu")
	clicar(v, c.barra.get_node("Construir").get_global_rect().get_center())
	conferir(not m.aberto(), "Construir de novo fecha")
	# Demolir pela barra, e o menu fecha.
	m.abrir()
	clicar(v, c.barra.get_node("Demolir").get_global_rect().get_center())
	conferir(not m.aberto() and c.tipo == c.MARTELO and c.barra.get_node("Demolir").button_pressed and not c.barra.get_node("Construir").button_pressed, "Demolir pela barra fecha o menu")
	c.cancelar()
	# Clique no mundo com o menu aberto fecha o menu.
	m.abrir()
	clicar(v, Vector2(720, 200))
	conferir(not m.aberto(), "Clique no mundo fecha o menu")
	# B com algo na mão (não obra) não abre.
	var pedra: Node3D
	for n in v.get_children():
		if n is Node3D and n.scene_file_path.ends_with("/pedra.glb"):
			pedra = n
			break
	v.segurado = pedra
	tecla(v, KEY_B)
	conferir(not m.aberto(), "B não abre com algo na mão")
	v.segurado = null
	# Progressão: construção sem o conhecimento não aparece e a aba some.
	for nome in ["Templo", "Santuário", "Totem"]:
		c.fichas[nome].conhecimento = "Fé antiga"
	conferir(not "Fé" in m.abas_visiveis() and not "Santuário" in m.itens(), "Sem o conhecimento, Fé some do menu")
	v.deus.conhecimentos.append("Fé antiga")
	conferir("Fé" in m.abas_visiveis(), "Com o conhecimento a aba volta")
	# Miniaturas: uma vez só, também numa partida nova.
	var vezes := Miniaturas.feitas.duplicate()
	v.free()
	var outra = await ilha()
	outra.construcao.catalogo.abrir()
	conferir(Miniaturas.feitas == vezes and vezes.get("Casa", 0) == 1, "Miniaturas pedidas uma vez só %s" % [vezes])
	outra.free()
	# Varredura, rodada 3: santuário, totem e celeiro são uma malha só (e o fogo), dividida por todos,
	# leve e apoiada no lote. Em obra o fogo não aparece.
	var Catalogo = preload("res://catalogo.gd")
	var florestal: bool = preload("res://construcoes_modelo.gd").florestal
	for caso in [["Santuário", 3 if florestal else 2, 4000], ["Totem", 3 if florestal else 2, 2600], ["Celeiro", 4 if florestal else 1, 12000]]:
		var ficha = Catalogo.predios()[caso[0]]
		var um: Node3D = ficha.criar_modelo.call()
		var dois: Node3D = ficha.criar_modelo.call()
		var malha: ArrayMesh = um.find_child("Predio", true, false).mesh
		var triangulos := 0
		for i in malha.get_surface_count():
			triangulos += malha.surface_get_array_index_len(i) / 3
		var caixa := malha.get_aabb()
		var raio: float = ficha.raio_mundo() if florestal else ficha.raio
		conferir(malha == dois.find_child("Predio", true, false).mesh and malha.get_surface_count() == caso[1] and triangulos < caso[2], "%s: uma malha dividida, %d triângulos" % [caso[0], triangulos])
		conferir(caixa.position.y > -0.3 and caixa.position.y <= 0.0 and maxf(absf(caixa.position.x), caixa.end.x) < raio + 0.35 and caixa.position.z > -raio - 0.35 and caixa.end.z < raio + 0.35, "%s apoiado e dentro do lote %s" % [caso[0], caixa])
		um.free()
		dois.free()
	if sucesso:
		print("TUDO OK")
	else:
		push_error("Falha na suíte do menu de construções.")
	quit(0 if sucesso else 1)
