extends SceneTree

# godot --headless --path . --script res://tests/tutu_cartao_test.gd -- [casos]
# O cartão fixo do Tutu (Jean e GPTÉCO, 29 dez): abrir e fechar, câmera, Tutu solto com ele aberto, teclas C e T, o contorno
# dourado na hora de ensinar, a olhadinha e o que passa por cima dele.
const Pronta = preload("res://vila_pronta.gd")
const DT := 1.0 / 20
const CASOS := ["abre_e_fecha", "camera", "nao_congela", "teclas", "mao_ocupada", "brilho", "maldade", "olhadinha", "passa_por_cima", "aviso"]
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
	root.size = Vector2i(1440, 810)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	v.com_foco = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.celeiros.consumindo = false
	v.ciclo.hora = 200.0
	v.vista(2)
	passar(v, 0.2)
	await quadros()
	return v

func fim(v) -> void:
	v.free()
	await process_frame

func quadros() -> void:
	await process_frame
	await process_frame

func passar(v, segundos: float) -> void:
	for i in roundi(segundos / DT):
		v._physics_process(DT)

func so_tutu(v, segundos: float) -> void:
	for i in roundi(segundos / DT):
		v.tutu.atualizar(DT, null)

func tecla(v, qual: Key, eco := false) -> void:
	var e := InputEventKey.new()
	e.keycode = qual
	e.pressed = true
	e.echo = eco
	v._unhandled_input(e)

func botao(ponto: Vector2, apertado: bool, qual := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = qual
	e.pressed = apertado
	e.position = ponto
	e.global_position = ponto
	root.push_input(e, true)

func mexer(ponto: Vector2, mascara := 0) -> void:
	var e := InputEventMouseMotion.new()
	e.position = ponto
	e.global_position = ponto
	e.button_mask = mascara
	root.push_input(e, true)

func clicar(ponto: Vector2) -> void:
	mexer(ponto)
	botao(ponto, true)
	botao(ponto, false)

func no_tutu(v) -> Vector2:
	return v.camera.unproject_position(v.tutu.corpo.to_global(v.tutu.limites().get_center()))

# Acabou de fazer algo que dá pra ensinar.
func acabou(v, ato := "madeira") -> void:
	v.deus.tutu.comecou(ato)
	v.tutu.terminou(ato)

func abre_e_fecha() -> void:
	var v = await ilha()
	var t = v.tutu
	conferir(t.cartao.visible and not t.menu.visible and t.estado.text == "Tutu • Livre", "Fechado e à vista, até sem nada pra dizer")
	var fechado: Rect2 = t.cartao.get_global_rect()
	conferir(fechado.size.x >= 100 and fechado.size.y >= 40, "Dá pra clicar %s" % fechado)
	clicar(fechado.get_center())
	await quadros()
	var aberto: Rect2 = t.cartao.get_global_rect()
	conferir(t.menu.visible and root.get_visible_rect().encloses(aberto) and aberto.end == fechado.end, "Clicar no cartão abre, no mesmo canto %s" % aberto)
	conferir(t.botoes.keys() == ["TUTU_CARINHO", "TUTU_TAPA", "TUTU_SEGUIR", "TUTU_SO_AJUDAR", "TUTU_LIVRINHO"], "Os cinco botões")
	conferir(t.botoes.TUTU_CARINHO.size.y > t.botoes.TUTU_SEGUIR.size.y and t.botoes.TUTU_CARINHO.get_node("Tecla").text == "[C]" and t.botoes.TUTU_TAPA.get_node("Tecla").text == "[T]", "Carinho e Tapa maiores, com a tecla")
	conferir(t.botoes.values().all(func(b): return b.focus_mode == Control.FOCUS_NONE), "Nenhum botão prende o teclado")
	clicar(t.botoes.TUTU_CARINHO.get_global_rect().end + Vector2(9, -10))
	conferir(t.menu.visible, "Errar o botão por pouco não fecha")
	clicar(t.linha.get_global_rect().get_center())
	conferir(not t.menu.visible, "Clicar de novo na linha fecha")
	await quadros()
	conferir(t.cartao.get_global_rect() == fechado, "E volta ao tamanho")
	t.abrir()
	await quadros()
	clicar(t.x.get_global_rect().get_center())
	conferir(not t.menu.visible, "O X fecha")
	clicar(no_tutu(v))
	passar(v, DT)
	conferir(t.menu.visible, "Clicar no Tutu abre")
	clicar(no_tutu(v))
	passar(v, DT)
	conferir(not t.menu.visible, "De novo, fecha")
	t.abrir()
	tecla(v, KEY_ESCAPE)
	conferir(not t.menu.visible, "Esc fecha")
	t.abrir()
	await quadros()
	clicar(t.modo.get_global_rect().get_center())
	conferir(v.deus.tutu.ajudando and t.menu.visible and t.modo.text == "Dar folga" and t.estado.text.contains("Trabalhando"), "Pôr pra trabalhar vale na hora e o cartão fica (%s)" % t.estado.text)
	clicar(t.botoes.TUTU_SEGUIR.get_global_rect().get_center())
	conferir(t.seguir > 0 and t.menu.visible, "Seguir também não fecha")
	# O texto mais comprido cabe: os botões não andam.
	var antes: Rect2 = t.cartao.get_global_rect()
	t.estado.text = tr("TUTU_ESTADO") % (tr("TUTU_SO_AJUDANDO") + " • " + tr("TUTU_CONSTRUINDO"))
	await quadros()
	conferir(t.cartao.get_global_rect() == antes, "O maior texto cabe aberto")
	await fim(v)

func camera() -> void:
	var v = await ilha()
	var t = v.tutu
	t.abrir()
	await quadros()
	var onde: Rect2 = t.cartao.get_global_rect()
	v.vista(2)
	v.vista(1)
	v.giro += 1.0
	v.distancia = 60.0
	v.atualizar_camera()
	passar(v, 0.5)
	conferir(t.menu.visible, "Vistas, giro e zoom não fecham")
	clicar(Vector2(500, 400))
	passar(v, 0.2)
	v.cancelar()
	await quadros()
	conferir(t.menu.visible and t.cartao.get_global_rect() == onde, "Clicar no mapa também não, e ele não sai do canto")
	v.construcao.catalogo.abrir()
	passar(v, 0.2)
	conferir(not t.cartao.visible, "O menu de construções esconde")
	v.construcao.catalogo.fechar()
	conferir(t.cartao.visible and t.menu.visible, "E devolve como estava")
	await fim(v)

func nao_congela() -> void:
	var v = await ilha()
	var t = v.tutu
	t.abrir()
	conferir(t.ir(v.cidade.praca.lugar(2.0, 10.0)) and not t.caminho.is_empty(), "Tem pra onde ir")
	var antes: Vector3 = t.corpo.position
	so_tutu(v, 2.0)
	conferir(t.corpo.position.distance_to(antes) > 2.0, "Com o cartão aberto ele anda")
	t.recente = 10.0
	so_tutu(v, 1.0)
	conferir(t.recente < 9.5, "E o tempo da lição corre")
	await fim(v)

func teclas() -> void:
	var v = await ilha()
	var t = v.tutu
	var h = v.deus.tutu
	for aberto in [false, true]:
		if aberto:
			t.abrir()
		h.alegria = 50.0
		tecla(v, KEY_C)
		conferir(h.alegria > 50.0 and v.mao.carinho and v.mao.gesto > 0, "C faz carinho, cartão aberto: %s" % aberto)
		var alegria: float = h.alegria
		tecla(v, KEY_C, true)
		conferir(h.alegria == alegria, "Segurar não repete")
		tecla(v, KEY_T)
		conferir(h.alegria < alegria and not v.mao.carinho, "T dá tapa")
		conferir(t.menu.visible == aberto, "E o cartão fica como estava")
	acabou(v)
	tecla(v, KEY_T)
	conferir(h.acoes.madeira.rumo == -1 and h.ensinado, "A tecla ensina o que ele acabou de fazer")
	# Onde não vale.
	var parado := func(nome: String, abre: Callable, fecha: Callable) -> void:
		abre.call()
		var antes: float = h.alegria
		tecla(v, KEY_C)
		tecla(v, KEY_T)
		conferir(h.alegria == antes, "Não vale com " + nome)
		fecha.call()
	parado.call("o jogo parado", func(): v.definir_ritmo(0), func(): v.definir_ritmo(1))
	parado.call("o Livro", v.livro.abrir, v.livro.fechar)
	parado.call("o livrinho", v.livrinho.abrir, v.livrinho.fechar)
	parado.call("o menu de construções", v.construcao.catalogo.abrir, v.construcao.catalogo.fechar)
	parado.call("o mural", func(): v.oficios.painel.caixa.show(), func(): v.oficios.painel.caixa.hide())
	parado.call("a pergunta do martelo", func(): v.construcao.demolicao.painel.show(), func(): v.construcao.demolicao.painel.hide())
	parado.call("a semente na mão", func(): v.esperando = true, func(): v.esperando = false)
	# Fora da tela: não ensina, e diz como achar ele.
	acabou(v)
	v.alvo = t.corpo.position + Vector3(0, 0, -300).rotated(Vector3.UP, v.giro)
	v.distancia = 20.0
	v.atualizar_camera()
	conferir(not t.na_tela(), "Tutu fora da tela")
	var antes: float = h.alegria
	tecla(v, KEY_C)
	conferir(h.alegria == antes and not h.ensinado, "Fora da tela a tecla não ensina")
	passar(v, 0.2)
	conferir(v.construcao.aviso.visible and v.construcao.aviso.text == tr("TUTU_FORA_DA_TELA"), "E avisa (%s)" % v.construcao.aviso.text)
	passar(v, t.RECADO_POR + 0.2)
	conferir(v.construcao.aviso.text != tr("TUTU_FORA_DA_TELA"), "O aviso some sozinho")
	tecla(v, KEY_C)
	tecla(v, KEY_3)
	tecla(v, KEY_4)
	passar(v, 0.2)
	conferir(not t.na_tela(), "3 e 4 não fazem mais nada")
	tecla(v, KEY_2)
	passar(v, 0.2)
	conferir(t.na_tela() and v.construcao.aviso.text != tr("TUTU_FORA_DA_TELA"), "A tecla 2 leva até ele e o aviso some na hora")
	# No quadro, mas escondido atrás da Árvore dos Desejos ou do cartão.
	var arvore: Vector3 = v.desejos.no.position
	t.corpo.position = v.solo_em(arvore + Vector3(0, 0, -7).rotated(Vector3.UP, v.giro))
	v.alvo = arvore + Vector3.UP * 3
	v.distancia = 30.0
	v.inclinacao = 0.12
	v.atualizar_camera()
	conferir(v.camera.is_position_in_frustum(t.corpo.position + Vector3.UP) and not t.na_tela(), "Atrás da árvore grande não conta como à vista")
	t.corpo.position = v.solo_em(arvore + Vector3(0, 0, 12).rotated(Vector3.UP, v.giro))
	conferir(t.na_tela(), "Na frente dela, conta")
	t.abrir()
	await quadros()
	t.corpo.position = v.solo_em(v.camera.project_position(t.cartao.get_global_rect().get_center(), 12.0))
	v.distancia = 60.0
	v.alvo = t.corpo.position
	v.inclinacao = 1.0
	v.atualizar_camera()
	v.alvo += v.camera.project_position(Vector2(720, 405), 60.0) - v.camera.project_position(t.cartao.get_global_rect().get_center(), 60.0)
	v.atualizar_camera()
	conferir(v.camera.is_position_in_frustum(t.corpo.to_global(t.limites().get_center())) and not t.na_tela(), "Debaixo do cartão também não")
	await fim(v)

func mao_ocupada() -> void:
	var v = await ilha()
	var t = v.tutu
	var h = v.deus.tutu
	acabou(v)
	v.segurado = v.rotinas.reservas.keys()[0]
	v.na_mao = true
	v.mao.gesto = 0.0
	tecla(v, KEY_C)
	conferir(h.ensinado and h.acoes.madeira.rumo == 1, "Com uma árvore na mão a lição vale")
	conferir(v.mao.gesto == 0.0 and v.segurado != null, "E a mão não vai até ele nem larga a árvore")
	v.segurado = null
	v.na_mao = false
	tecla(v, KEY_C)
	conferir(v.mao.gesto > 0.0, "De mão vazia ela vai")
	await fim(v)

func brilho() -> void:
	var v = await ilha()
	var t = v.tutu
	var h = v.deus.tutu
	t.atualizar_painel()
	conferir(t.brilho == 0.0, "Nada a ensinar: apagado")
	acabou(v)
	so_tutu(v, DT)
	var cheio: float = t.brilho
	so_tutu(v, 7.0)
	var meio: float = t.brilho
	conferir(cheio > 0.95 and absf(meio - 0.5) < 0.05, "Acende e vai apagando (%.2f, %.2f)" % [cheio, meio])
	so_tutu(v, 7.5)
	conferir(t.brilho == 0.0, "Em 14 s apagou")
	for carinho in [true, false]:
		acabou(v)
		so_tutu(v, 1.0)
		var aceso: float = t.brilho
		t.botoes["TUTU_CARINHO" if carinho else "TUTU_TAPA"].pressed.emit()
		conferir(aceso > 0.8 and t.brilho == 0.0, "Deu a lição: apaga na hora, sem esperar o passo")
		so_tutu(v, 1.0)
		conferir(t.brilho == 0.0, "E continua apagado")
	acabou(v)
	so_tutu(v, 1.0)
	h.ajudando = true
	so_tutu(v, DT)
	conferir(t.brilho == 0.0, "Posto pra trabalhar, não há o que ensinar")
	await fim(v)

# Regra do Jean: nada avisa antes nem durante uma maldade.
func maldade() -> void:
	var v = await ilha()
	var t = v.tutu
	acabou(v)
	so_tutu(v, 1.0)
	conferir(t.brilho > 0.0, "Sobrou tempo da lição de antes")
	var m = v.rotinas.moradores[0]
	v.deus.tutu.comecou("jogar_gente")
	t.carga = m.corpo
	t.segurar = 2.0
	t.atualizar_painel()
	conferir(t.brilho == 0.0 and t.ato_aberto() == "jogar_gente", "Com alguém nas patas fica apagado, e o tapa já vale")
	var acendeu := false
	for i in 200:
		so_tutu(v, DT)
		if t.carga != null and t.brilho > 0.0:
			acendeu = true
		if t.carga == null:
			break
	conferir(not acendeu and t.brilho > 0.9, "Só acende depois de jogar")
	await fim(v)

func olhadinha() -> void:
	var v = await ilha()
	var t = v.tutu
	t.vida.largar()
	t.parar()
	v.mao.ponto = t.corpo.to_global(Vector3(20, 0, 30))
	conferir(t.pode_olhar() and t.alvo_do_olhar() != v.mao.ponto, "À toa e com a mão longe ele não olha")
	t.abrir()
	conferir(t.alvo_do_olhar() == v.mao.ponto, "Abriu o cartão: olha pra mão")
	t.passeio = 99.0
	t.espera = 99.0
	so_tutu(v, t.OLHADINHA + 0.1)
	conferir(t.olhadinha == 0.0, "Rapidinho")
	t.fechar()
	var caso := func(nome: String, poe: Callable, tira: Callable) -> void:
		poe.call()
		var antes := [t.carga, t.vida.fazendo, t.seguir, t.arvore, t.caminho.duplicate()]
		t.abrir()
		conferir(t.olhadinha == 0.0 and antes == [t.carga, t.vida.fazendo, t.seguir, t.arvore, t.caminho], "Não interrompe: " + nome)
		t.fechar()
		tira.call()
	caso.call("carga", func(): t.carga = v.rotinas.reservas.keys()[0], func(): t.carga = null)
	caso.call("indo buscar árvore", func(): t.arvore = v.rotinas.reservas.keys()[0], func(): t.arvore = null)
	caso.call("seguindo", func(): t.seguir = 5.0, func(): t.seguir = 0.0)
	caso.call("sono no chão", func(): t.vida.comecar("deitar"), t.vida.largar)
	caso.call("lambendo", func(): t.vida.comecar("lamber"), t.vida.largar)
	# Pegou serviço no meio da olhadinha: ela acaba.
	t.abrir()
	t.arvore = v.rotinas.reservas.keys()[0]
	so_tutu(v, DT)
	conferir(t.olhadinha == 0.0, "Começou um serviço, a olhadinha acaba")
	await fim(v)

func passa_por_cima() -> void:
	var v = await ilha()
	var t = v.tutu
	t.abrir()
	await quadros()
	var alvo: Vector2 = t.linha.get_global_rect().get_center()
	mexer(alvo)
	conferir(v.mouse_na_interface(), "Em cima do cartão a mão para no último ponto do chão")
	# Girando a câmera com o botão direito, o arrasto passa por cima.
	mexer(Vector2(600, 400))
	botao(Vector2(600, 400), true, MOUSE_BUTTON_RIGHT)
	v.eventos.clear()
	mexer(alvo, MOUSE_BUTTON_MASK_RIGHT)
	conferir(v.eventos.size() == 1 and not v.mouse_na_interface(), "Gesto que começou no mundo passa por cima")
	botao(alvo, false, MOUSE_BUTTON_RIGHT)
	conferir(t.menu.visible, "E soltar ali não clica no cartão")
	mexer(alvo + Vector2(1, 0))
	conferir(v.mouse_na_interface(), "Soltou, o cartão volta a valer")
	# Um botão que ficou apertado (a janela perdeu o foco) não deixa o cartão surdo.
	botao(Vector2(600, 400), true)
	clicar(alvo)
	conferir(not t.menu.visible, "O próximo clique nele vale")
	await fim(v)

func aviso() -> void:
	var v = await ilha()
	var t = v.tutu
	var a: Label = v.construcao.aviso
	t.abrir()
	await quadros()
	for texto in ["Curto", "Um aviso comprido, desses que juntam o nome do prédio, quanto tem guardado, quanto vem a caminho e o que falta"]:
		a.text = texto
		a.show()
		v.desviar_aviso()
		await quadros()
		var caixa := a.get_global_rect()
		conferir(not caixa.intersects(t.cartao.get_global_rect()) and root.get_visible_rect().encloses(caixa), "Aviso fora do cartão %s" % caixa)
		if texto == "Curto":
			conferir(absf(caixa.get_center().x - 720) < 1.5, "O curto fica no meio")
	for outro in [v.get_node("BarraPrincipal"), v.get_node("Topo"), v.rotinas.painel, v.rotinas.deus]:
		conferir(not outro.get_global_rect().intersects(t.cartao.get_global_rect()), "Não cobre %s" % outro.name)
	v.construcao.selecionar("Casa")
	passar(v, 0.1)
	await quadros()
	conferir(not v.get_node("AcoesDoDeus/Controles").get_global_rect().intersects(t.cartao.get_global_rect()), "Nem girar e cancelar")
	await fim(v)
