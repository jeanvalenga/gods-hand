extends SceneTree

# godot --headless --path . --script res://tests/roda_no_menu_test.gd -- [casos]
# Com o mouse em cima de um menu, a roda nunca mexe na câmera, nem no fim da lista (Jean, 29 dez).
const Pronta = preload("res://vila_pronta.gd")
const DT := 1.0 / 20
const CASOS := ["lista_do_construir", "paineis", "no_mundo", "com_o_molde"]
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	testar.call_deferred()

func testar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in CASOS:
		if pedidos.is_empty() or caso in pedidos:
			print("--- ", caso)
			await call(caso)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func ilha():
	seed(7)
	root.size = Vector2i(1024, 720)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	v.com_foco = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.deus.conhecimentos.append_array(v.essencia.CONHECIMENTOS.keys())
	v.ciclo.hora = 200.0
	v.distancia = 40.0
	v.atualizar_camera()
	passar(v)
	await quadros()
	return v

func fim(v) -> void:
	v.free()
	await process_frame

func quadros() -> void:
	for i in 4:
		await process_frame

func passar(v) -> void:
	for i in 2:
		v._physics_process(DT)

func mexer(ponto: Vector2, mascara := 0) -> void:
	var e := InputEventMouseMotion.new()
	e.position = ponto
	e.global_position = ponto
	e.button_mask = mascara
	root.push_input(e, true)

func botao(ponto: Vector2, apertado: bool, qual: int) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = qual
	e.pressed = apertado
	e.position = ponto
	e.global_position = ponto
	root.push_input(e, true)

# A roda de verdade, pela janela. Devolve quanto o zoom mudou.
func rolar(v, ponto: Vector2, qual: int, vezes := 1) -> float:
	var antes: float = v.distancia
	for i in vezes:
		botao(ponto, true, qual)
		botao(ponto, false, qual)
	passar(v)
	return absf(v.distancia - antes)

func lista_do_construir() -> void:
	var v = await ilha()
	var m = v.construcao.catalogo
	m.abrir()
	# Com seis abas nenhuma enche a tela hoje: a lista comprida é de mentira.
	m.cartoes.custom_minimum_size.x = 2500
	await quadros()
	var lista: ScrollContainer = m.cartoes.get_parent()
	var barra := lista.get_h_scroll_bar()
	var fundo := roundi(barra.max_value - barra.page)
	conferir(fundo > 0, "A lista não cabe inteira (%d)" % fundo)
	var meio := lista.get_global_rect().get_center()
	mexer(meio)
	conferir(rolar(v, meio, MOUSE_BUTTON_WHEEL_DOWN, 60) == 0.0 and lista.scroll_horizontal == fundo, "Rola até o fim e a câmera fica parada")
	conferir(rolar(v, meio, MOUSE_BUTTON_WHEEL_UP, 60) == 0.0 and lista.scroll_horizontal == 0, "Volta até o começo, também")
	conferir(rolar(v, meio, MOUSE_BUTTON_WHEEL_RIGHT, 60) == 0.0 and lista.scroll_horizontal == fundo, "Roda de lado e touchpad")
	conferir(rolar(v, meio, MOUSE_BUTTON_WHEEL_LEFT, 60) == 0.0 and lista.scroll_horizontal == 0, "E de volta")
	conferir(m.aberto(), "O menu continua aberto")
	await fim(v)

# Cada ponto de uma grade em cima do painel, nos vãos e nas listas também.
func travado(v, painel: Control, nome: String) -> void:
	await quadros()
	var caixa := painel.get_global_rect().intersection(root.get_visible_rect()).grow(-3)
	var mexeu := 0
	for x in 13:
		for y in 9:
			var p := caixa.position + caixa.size * Vector2(x / 12.0, y / 8.0)
			mexer(p)
			mexeu += int(rolar(v, p, MOUSE_BUTTON_WHEEL_UP if (x + y) % 2 else MOUSE_BUTTON_WHEEL_DOWN, 3) > 0.0)
			v.distancia = 40.0
	conferir(painel.is_visible_in_tree() and caixa.has_area() and mexeu == 0, "%s: %d de 117 pontos mexem na câmera" % [nome, mexeu])

func paineis() -> void:
	var v = await ilha()
	await travado(v, v.get_node("BarraPrincipal"), "Barra de baixo")
	await travado(v, v.tutu.cartao, "Cartão do Tutu")
	v.tutu.abrir()
	await travado(v, v.tutu.cartao, "Cartão do Tutu aberto")
	v.construcao.catalogo.abrir()
	await travado(v, v.construcao.catalogo.painel, "Construir")
	v.construcao.catalogo.fechar()
	for o in [v.oficios.painel, v.oficios.gestao]:
		o.abrir()
		await travado(v, o.caixa, "Mural" if o == v.oficios.painel else "Casa de Ofícios")
		if o == v.oficios.painel:
			for aba in o.abas:
				o.mostrar(aba)
				await travado(v, o.caixa, "Mural, aba %s" % aba)
		o.fechar()
	v.deus.conhecimentos.append_array(["popular", "confortavel"])
	v.construcao.alternar_ferramenta(v.construcao.CINZEL)
	await travado(v, v.construcao.cinzel.faixa.caixa, "Faixa dos caminhos")
	v.construcao.cancelar()
	var d = v.construcao.demolicao
	v.construcao.selecionar(v.construcao.MARTELO)
	d.alvo = d.alvo_em(v.construcao.prontos.keys()[0].position + Vector3.UP * 0.5)
	d.abrir_painel()
	await travado(v, d.painel, "Demolir")
	v.construcao.cancelar()
	for l in [v.livro, v.livrinho]:
		l.camada.show()
		await travado(v, l.capa, "Livro da Criação" if l == v.livro else "Livrinho do Tutu")
		l.camada.hide()
	await fim(v)

func no_mundo() -> void:
	var v = await ilha()
	var livre := Vector2(400, 330)
	mexer(livre)
	conferir(rolar(v, livre, MOUSE_BUTTON_WHEEL_UP) > 0.0 and rolar(v, livre, MOUSE_BUTTON_WHEEL_DOWN) > 0.0, "No mapa a roda dá zoom")
	v.construcao.catalogo.abrir()
	await quadros()
	conferir(rolar(v, livre, MOUSE_BUTTON_WHEEL_UP) > 0.0, "Com o Construir aberto e o mouse no mapa, também")
	# O painel abre (tecla B) e fecha com o mouse parado no mesmo lugar.
	var dentro: Vector2 = v.construcao.catalogo.painel.get_global_rect().get_center()
	v.construcao.catalogo.fechar()
	mexer(dentro)
	v.construcao.catalogo.abrir()
	await quadros()
	conferir(rolar(v, dentro, MOUSE_BUTTON_WHEEL_UP) == 0.0, "Abriu embaixo do mouse parado, trava")
	v.construcao.catalogo.fechar()
	await quadros()
	conferir(rolar(v, dentro, MOUSE_BUTTON_WHEEL_UP) > 0.0, "Fechou, volta a dar zoom ali mesmo")
	# Girando a câmera com o botão direito, o gesto atravessa o cartão do Tutu.
	v.tutu.abrir()
	await quadros()
	var no_cartao: Vector2 = v.tutu.cartao.get_global_rect().get_center()
	mexer(livre)
	botao(livre, true, MOUSE_BUTTON_RIGHT)
	mexer(no_cartao, MOUSE_BUTTON_MASK_RIGHT)
	conferir(rolar(v, no_cartao, MOUSE_BUTTON_WHEEL_UP) > 0.0, "O gesto que começou no mapa atravessa o cartão")
	botao(no_cartao, false, MOUSE_BUTTON_RIGHT)
	mexer(no_cartao + Vector2.ONE)
	conferir(rolar(v, no_cartao, MOUSE_BUTTON_WHEEL_UP) == 0.0, "Soltou, o cartão segura a roda")
	await fim(v)

func com_o_molde() -> void:
	var v = await ilha()
	var c = v.construcao
	c.selecionar("Casa")
	passar(v)
	for lugar in [Vector2(400, 330), v.get_node("BarraPrincipal").get_global_rect().get_center()]:
		mexer(lugar)
		passar(v)
		c.angulo = 0.0
		c.giro_manual = true
		var zoom := rolar(v, lugar, MOUSE_BUTTON_WHEEL_UP)
		conferir(zoom == 0.0 and c.angulo > 0.05, "Molde na mão: a roda gira o prédio, sem zoom")
	await fim(v)
