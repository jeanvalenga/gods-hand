extends SceneTree

# Cursor do mouse (Jean, 27 dez): no mundo só a mão; em menu, painel, fora da ilha e sempre que ela não está à vista, a
# mãozinha dourada. O cursor nunca some sem a mão na tela.
# Rodar: godot --headless --path godot --script res://tests/ponteiro_test.gd
const Avora = preload("res://avora.gd")
const Opcoes = preload("res://opcoes.gd")
const Ponteiro = preload("res://ponteiro.gd")
const DT := 1.0 / 60
var sucesso := true
var jogo
var v
var ponteiro

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	Avora.pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func quadro(p = null) -> bool:
	if p != null:
		var e := InputEventMouseMotion.new()
		e.position = p
		e.relative = Vector2.ONE
		v.mouse(e)
	for i in 3:
		v._physics_process(DT)
	ponteiro.espera = 0.0
	ponteiro._process(DT)
	return ponteiro.escondido

func na_tela(q: Vector3) -> Vector2:
	return v.camera.unproject_position(q)

func testar() -> void:
	root.size = Vector2i(1440, 810)
	Opcoes.caminho = "user://teste-ponteiro-%d.cfg" % Time.get_ticks_usec()
	Opcoes.valores = {}
	jogo = preload("res://partida.tscn").instantiate()
	jogo.caminho = "user://ponteiro-%d.save" % Time.get_ticks_usec()
	root.add_child(jogo)
	jogo.set_physics_process(false)
	await physics_frame
	await physics_frame
	v = jogo.vila
	ponteiro = jogo.get_node("Ponteiro")
	ponteiro.set_process(false)
	ponteiro.com_foco = true
	jogo.abrir()
	ponteiro._process(DT)
	conferir(jogo.tela.visible and not ponteiro.escondido, "Na tela de título o cursor aparece")
	jogo.comecar()
	v.set_physics_process(true)
	v.som.button_pressed = true
	v.rotinas.preparar_mapa()
	v.distancia = 60.0
	v.inclinacao = 1.1
	v.alvo = v.centro_da_praca()
	v.atualizar_camera()
	var livre: Vector2 = na_tela(v.solo_em(v.centro_da_praca() + Vector3(6, 0, 6)))
	conferir(quadro(livre), "No mundo, com a mão no chão, só a mão")
	# Arrastar o mapa.
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = livre
	v.mouse(e)
	v.ancora = v.terreno() if v.ancora == null else v.ancora
	conferir(quadro(livre + Vector2(40, 20)) and v.get_node("Mao").visible, "Arrastando o mapa a mão segue à vista, sem cursor")
	v.ancora = null
	v.cancelar()
	# Fora da ilha: céu e mar longe.
	v.inclinacao = 0.2
	v.atualizar_camera()
	var no_ceu := quadro(Vector2(720, 4))
	conferir(not no_ceu and not v.get_node("Mao").visible, "Fora da ilha a mão some e o cursor aparece")
	v.inclinacao = 1.1
	v.atualizar_camera()
	conferir(quadro(livre), "Voltou pra ilha, volta a mão")
	# Ela parada longe do mouse: o ponto do chão fica congelado depois de um painel.
	v.congelado_ate_mexer = true
	v.camera_ao_congelar = v.camera.global_transform
	v.cursor = Vector2(1300, 700)
	conferir(not quadro(), "Mão parada longe do mouse: o cursor aparece")
	v.congelado_ate_mexer = false
	# Mão atrás de uma casa.
	var casa: Node3D = v.construcao.casas_em_ordem()[0]
	v.alvo = casa.position
	v.distancia = 18.0
	v.inclinacao = 0.2
	var atras := 0
	var cegos := 0
	for k in 8:
		v.giro = TAU * k / 8
		v.atualizar_camera()
		for alto in [0.4, 0.9, 1.4]:
			quadro(na_tela(casa.position + Vector3.UP * alto))
			for i in 30:
				v._physics_process(DT)
			if v.construcao.cobre_a_vista(casa, v.get_node("Mao").global_position):
				atras += 1
				cegos += int(quadro())
	conferir(cegos == 0, "Com a mão atrás da casa o cursor aparece (%d de %d sem)" % [cegos, atras])
	conferir(atras > 0, "A câmera baixa põe mesmo a mão atrás da casa")
	v.distancia = 60.0
	v.inclinacao = 1.1
	v.alvo = v.centro_da_praca()
	v.giro = 0.0
	v.atualizar_camera()
	livre = na_tela(v.solo_em(v.centro_da_praca() + Vector3(6, 0, 6)))
	quadro(livre)
	conferir(ponteiro.escondido, "De novo no mundo")
	# Trocar de janela e sair dela.
	for par in [[Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_FOCUS_IN], [Node.NOTIFICATION_WM_MOUSE_EXIT, Node.NOTIFICATION_WM_MOUSE_ENTER]]:
		ponteiro.notification(par[0])
		var saiu: bool = not ponteiro.escondido and not quadro(livre)
		ponteiro.notification(par[1])
		conferir(saiu and quadro(livre), "Janela sem foco ou mouse fora dela: cursor; voltou: mão")
	# Menu, Livro e menu de construções.
	jogo.abrir_menu()
	ponteiro._process(DT)
	conferir(not ponteiro.escondido, "Menu de pausa: cursor")
	jogo.menu.hide()
	jogo.fechar_menu()
	conferir(quadro(livre), "Fechou o menu: mão")
	v.livro.abrir()
	ponteiro._process(DT)
	conferir(not ponteiro.escondido, "Livro da Criação aberto: cursor")
	v.livro.fechar()
	conferir(quadro(livre), "Fechou o Livro: mão")
	v.tutu.menu.show()
	v.tutu.menu.position = livre - v.tutu.menu.size / 2
	v.cursor = livre
	ponteiro._process(DT)
	conferir(not ponteiro.escondido, "Mouse num painel: cursor")
	v.tutu.menu.hide()
	# Tudo que o HUD desenha: a mão passa por trás, então quem mostra o clique é o cursor (revisão separada).
	jogo.atualizar_hud()
	await process_frame
	await process_frame
	var no_escuro := []
	var pontos := 0
	for vista in [1, 2, 3]:
		v.vista(vista)
		for i in 60:
			v._physics_process(DT)
		var caixas: Array = v.find_child("BarraPrincipal", true, false).find_children("*", "Button", true, false) + [v.rotinas.painel, jogo.meta, jogo.atalhos]
		for caixa in caixas:
			if not caixa.is_visible_in_tree():
				continue
			var area: Rect2 = caixa.get_global_rect()
			for x in [0.1, 0.5, 0.9]:
				for y in [0.2, 0.8]:
					pontos += 1
					if quadro(area.position + area.size * Vector2(x, y)):
						no_escuro.append([vista, str(caixa.name)])
	conferir(pontos >= 100 and no_escuro.is_empty(), "Em cima dos botões e das caixas do alto sempre tem cursor (%d pontos) %s" % [pontos, no_escuro])
	v.vista(1)
	v.distancia = 60.0
	v.inclinacao = 1.1
	v.alvo = v.centro_da_praca()
	v.giro = 0.0
	v.atualizar_camera()
	conferir(quadro(livre), "E fora deles, só a mão")
	# Câmera baixa, mouse no Tutu: a mão aponta o chão atrás dele.
	v.tutu.por_em(v.cidade.praca.lugar(3.2, 14.0), 0.0)
	v.alvo = v.tutu.corpo.position
	v.distancia = 18.0
	v.inclinacao = 0.3
	v.atualizar_camera()
	quadro(na_tela(v.tutu.corpo.position + Vector3.UP * 1.5))
	conferir(not ponteiro.escondido, "Com a mão atrás do Tutu, cursor")
	v.distancia = 60.0
	v.inclinacao = 1.1
	v.alvo = v.centro_da_praca()
	v.atualizar_camera()
	# A opção.
	Opcoes.definir("setinha", true)
	conferir(not quadro(livre), "Com a setinha ligada em Opções, ela fica sempre na tela")
	conferir(jogo.menu.find_child("setinha", true, false) != null, "A opção está no menu")
	Opcoes.definir("setinha", false)
	conferir(quadro(livre), "Desligou, volta só a mão")
	# O desenho: ponta no lugar do clique, borda vazia.
	var desenho: Image = Ponteiro.pintar()
	conferir(desenho.get_pixelv(Ponteiro.PONTA).a > 0.9 and desenho.get_pixel(0, 0).a == 0.0 and desenho.get_pixel(39, 39).a == 0.0, "A ponta do dedo é o ponto do clique")
	v.set_physics_process(false)
	jogo.voltar_ao_menu()
	ponteiro._process(DT)
	conferir(not ponteiro.escondido, "Voltou pro menu principal: cursor")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Opcoes.caminho))
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
