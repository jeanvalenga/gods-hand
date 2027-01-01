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
	ponteiro.desde = INF
	ponteiro._process(DT)
	return ponteiro.escondido

func na_tela(q: Vector3) -> Vector2:
	return v.camera.unproject_position(q)

# --- A mão em cima das coisas (Jean, 28 dez: o cursor aparecia junto com a mão por cima da árvore da praça) ---

# Quanto da mão se vê de verdade, de 0 a 1: muitos pontos ao longo dos dedos e da palma contra todos os triângulos
# desenhados em volta, sem os atalhos do jogo.
func a_vista(tampas: Array) -> float:
	var ossos: Skeleton3D = v.mao.ossos
	var pontos := []
	for i in 5:
		for k in 5:
			pontos.append(ossos.get_bone_global_pose(3 * i).origin.lerp(ossos.get_bone_global_pose(3 * i + 2).origin, k / 4.0))
			pontos.append(Vector3(-0.8 + 0.4 * k, 0, -0.8 + 0.7 * i))
	var olho: Vector3 = v.camera.global_position
	var tela := Rect2(Vector2.ZERO, Vector2(root.size))
	# Atrás das caixas do alto ela também não se vê.
	var hud: Array[Rect2] = []
	for no in v.get_children():
		Ponteiro.juntar_caixas(no, tela.size, hud)
	var vistos := 0
	for p in pontos:
		var q: Vector3 = ossos.global_transform * p
		if v.camera.is_position_behind(q) or not tela.has_point(na_tela(q)) or hud.any(func(r): return r.has_point(na_tela(q))):
			continue
		vistos += int(not tampas.any(func(t): return bate(t, olho, q)))
	return vistos / float(pontos.size())

func bate(parte: MeshInstance3D, olho: Vector3, q: Vector3) -> bool:
	var local := parte.global_transform.affine_inverse()
	return parte.get_aabb().intersects_segment(local * olho, local * q) != null and not parte.mesh.generate_triangle_mesh().intersect_segment(local * olho, local * q).is_empty()

func desenhos(nos: Array) -> Array:
	var partes := []
	for n in nos:
		partes += n.find_children("*", "MeshInstance3D", true, false).filter(func(p): return p.mesh != null and p.is_visible_in_tree() and p.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	return partes

# A mão chega no lugar do mouse com o resto do mundo parado.
func levar(p: Vector2, passos := 40) -> void:
	v.cursor = p
	v.congelado_ate_mexer = false
	v.lendo = v.lendo_desejo()
	for i in passos:
		v.mao.atualizar(v, v.terreno(), DT)

func em_cima_das_coisas() -> void:
	v.tutu.acordar(0.0)
	v.tutu.passeio = 9999.0
	v.tutu.espera = 9999.0
	v.tutu.ajuda.desistir()
	v.deus.tutu.passado = "madeira" # quem acabou de ajudar não atende chamado
	v.tutu.animacao.posar("", true)
	v.tutu.por_em(v.cidade.praca.lugar(3.2, 14.0), 0.0)
	var reservas: Array = v.rotinas.reservas.keys()
	var praca: Vector3 = v.centro_da_praca()
	var perto := func(nome: String) -> Node3D:
		var iguais := reservas.filter(func(n): return nome in n.scene_file_path)
		iguais.sort_custom(func(a, b): return a.position.distance_squared_to(praca) < b.position.distance_squared_to(praca))
		return iguais[0]
	var alvos := {
		"árvore da praça": [v.desejos.no, 6.0, 9.0], "árvore": [perto.call("arvore.glb"), 1.5, 4.0],
		"pinheiro": [perto.call("pinheiro.glb"), 1.2, 4.0], "pedra": [perto.call("pedra.glb"), 0.6, 0.6],
		"casa": [v.construcao.casas_em_ordem()[0], 2.0, 3.0], "armazém": [v.armazens.locais.keys()[0], 2.5, 3.0], "Tutu": [v.tutu.corpo, 1.0, 3.0],
	}
	var tudo := desenhos(v.construcao.prontos.keys() + reservas + [v.desejos.no, v.tutu.corpo])
	# Uma obra no começo: o que passa do corte ainda não aparece, então não tapa a mão.
	var c = v.construcao
	c.selecionar("Casa")
	for k in 900:
		var q: Vector2 = v.cidade.praca.centro + Vector2.from_angle(k * 2.4) * (16.0 + k * 0.05)
		c.atualizar(v.solo_em(Vector3(q.x, 0, q.y)))
		if c.local_livre:
			c.confirmar()
			break
	c.cancelar()
	var obra: Dictionary = c.obras.back()
	obra.canteiro.avancar(c.fichas.Casa, 0.05)
	alvos["obra no começo"] = [obra.modelo, 1.5, 1.5]
	tudo += desenhos([obra.modelo]).filter(func(p): return p.get_instance_shader_parameter("corte") == null)
	for nome in alvos:
		var n: Node3D = alvos[nome][0]
		var conta := {vistas = 0, juntos = 0, tapadas = 0, sem_nada = 0}
		for longe in [70.0, 40.0, 20.0]:
			for altura in [1.25, 0.8, 0.45, 0.2]:
				for giro in 4:
					v.alvo = n.global_position
					v.distancia = longe
					v.inclinacao = altura
					v.giro = TAU * giro / 4 + 0.3
					v.atualizar_camera()
					for lado in [Vector3.ZERO, Vector3(alvos[nome][1], 0, 0), Vector3(0, 0, alvos[nome][1]), Vector3(-alvos[nome][1], 0, 0) * 1.4]:
						for alto in [0.0, alvos[nome][2]]:
							var p := na_tela(n.global_position + lado + Vector3.UP * alto)
							if not Rect2(Vector2.ZERO, Vector2(root.size)).has_point(p):
								continue
							levar(p)
							ponteiro.espera = 0.0
							ponteiro.desde = INF
							ponteiro._process(DT)
							if not v.get_node("Mao").visible or ponteiro.no_painel():
								conta.sem_nada += int(ponteiro.escondido)
								continue
							var parte := a_vista(tudo)
							if parte >= 0.6:
								conta.vistas += 1
								conta.juntos += int(not ponteiro.escondido)
							elif parte <= 0.04:
								conta.tapadas += 1
								conta.sem_nada += int(ponteiro.escondido)
		conferir(conta.vistas > 40 and conta.juntos == 0, "Mão à vista em cima de %s: só ela (%d de %d com o cursor junto)" % [nome, conta.juntos, conta.vistas])
		conferir(conta.sem_nada == 0, "Mão tapada por %s: cursor (%d de %d sem nada)" % [nome, conta.sem_nada, conta.tapadas])
	# O mouse passando pela beira, com a câmera girando de lugar em lugar: troca pouco, e nunca duas vezes seguidas.
	var trocas := []
	var ligeiras := 0
	for nome in alvos:
		var n: Node3D = alvos[nome][0]
		for altura in [1.25, 0.6, 0.3]:
			v.alvo = n.global_position
			v.distancia = 40.0
			v.inclinacao = altura
			v.atualizar_camera()
			var meio := na_tela(n.global_position + Vector3.UP * alvos[nome][2] * 0.5)
			levar(meio - Vector2(250, 0))
			ponteiro.espera = 0.0
			ponteiro._process(DT)
			var antes: bool = ponteiro.escondido
			var ultima := -100
			var quantas := 0
			for i in 250:
				levar(meio + Vector2(-250 + 2 * i, 0), 1)
				ponteiro._process(DT)
				if ponteiro.escondido != antes:
					antes = ponteiro.escondido
					quantas += 1
					ligeiras += int(i - ultima < 15 and ponteiro.escondido)
					ultima = i
			trocas.append(quantas)
	conferir(trocas.max() <= 4 and ligeiras == 0, "Passando pela beira não pisca (trocas por passada %s, rápidas %d)" % [trocas, ligeiras])

# Jean, 28 dez: em cima do ícone de um desejo a mão se recolhe e fica só o cursor.
func nos_desejos() -> void:
	var d = v.desejos
	var fora := 0
	var junto := 0
	var sem := 0
	var lidos := 0
	for nome in d.TODOS:
		for outro in d.TODOS:
			d.lista[outro].tamanho = float(outro == nome)
		for longe in [70.0, 40.0, 20.0]:
			for altura in [1.25, 0.8, 0.45, 0.25]:
				for giro in 6:
					v.alvo = v.centro_da_praca()
					v.distancia = longe
					v.inclinacao = altura
					v.giro = TAU * giro / 6
					v.atualizar_camera()
					d.Modelo.icones(d.no, [nome] if altura > d.DE_CIMA or longe > d.DE_LONGE else [])
					var a: Array = d.alvos_de(nome).back()
					var meio := na_tela(a[0])
					var raio := meio.distance_to(na_tela(a[0] + v.camera.global_basis.x * a[1]))
					for lado in [Vector2.ZERO, Vector2(0.9, 0), Vector2(-0.6, 0.6), Vector2(0, 2.2), Vector2(-2.2, 0)]:
						var p: Vector2 = meio + lado * raio
						if not Rect2(Vector2.ZERO, Vector2(root.size)).has_point(p):
							continue
						levar(p)
						ponteiro.espera = 0.0
						ponteiro.desde = INF
						ponteiro._process(DT)
						if lado.length() < 1.0:
							sem += int(ponteiro.escondido)
							junto += 1
							lidos += int(v.lendo == nome and not v.get_node("Mao").visible)
						elif v.lendo == null and not ponteiro.escondido and ponteiro.mao_na_tela() and not ponteiro.coberta:
							fora += 1
	conferir(junto > 300 and sem == 0 and lidos == junto, "Mouse em cima do ícone de um desejo: só o cursor (%d sem, de %d; a mão recolhida e o desejo certo em %d)" % [sem, junto, lidos])
	conferir(fora == 0, "Ao lado do ícone, só a mão")
	d.Modelo.icones(d.no, [])
	for nome in d.TODOS:
		d.lista[nome].tamanho = 0.0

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
	# Câmera baixa e o mouse na parede: a mão livre fica na frente da casa (Jean, 30 dez). Posta à força
	# atrás dela, o cursor aparece.
	var casa: Node3D = v.construcao.casas_em_ordem()[0]
	v.alvo = casa.position
	v.distancia = 18.0
	v.inclinacao = 0.2
	var da_casa := desenhos([casa])
	var atras := 0
	var junto := 0
	var tapadas := 0
	var cegos := 0
	for k in 8:
		v.giro = TAU * k / 8
		v.atualizar_camera()
		for alto in [0.4, 0.9, 1.4]:
			quadro(na_tela(casa.position + Vector3.UP * alto))
			for i in 30:
				v._physics_process(DT)
			junto += int(not quadro())
			atras += int(a_vista(da_casa) <= 0.6)
			var fundo: Vector3 = (casa.position - v.camera.position) * Vector3(1, 0, 1)
			v.mao.mao.position = casa.position + fundo.normalized() * 6.0
			if a_vista(da_casa) <= 0.04:
				tapadas += 1
				ponteiro.espera = 0.0
				ponteiro._process(DT)
				cegos += int(ponteiro.escondido)
	conferir(atras == 0 and junto == 0, "Mão livre na parede: na frente da casa, e só ela (%d atrás, %d com o cursor)" % [atras, junto])
	conferir(tapadas > 0 and cegos == 0, "Com a mão atrás da casa o cursor aparece (%d de %d sem)" % [cegos, tapadas])
	# Segurando algo ela sobe por cima da casa (o que solta cai reto): longe do mouse na tela, o cursor mostra o lugar da queda.
	var pedra: Node3D = v.rotinas.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb") and not v.pesada_demais(n))[0]
	var da_pedra: Vector3 = pedra.position
	v.segurado = pedra
	# levar() só atualiza a mão. Como no passo do jogo com carga, limpar o alvo
	# anterior, senão folga_embaixo considera só o chão e ignora a casa.
	v.destacar(null)
	v.origem = da_pedra
	v.clique = Vector2.ZERO
	v.distancia = 26.0
	var separados := 0
	var enganam := 0
	for altura in [0.2, 0.5]:
		v.inclinacao = altura
		for k in 8:
			v.giro = TAU * k / 8
			v.atualizar_camera()
			var alvo := na_tela(v.solo_em(casa.position))
			levar(alvo, 60)
			ponteiro.espera = 0.0
			ponteiro.desde = INF
			ponteiro._process(DT)
			if v.get_node("Mao").visible and na_tela(v.mao.toca).distance_to(alvo) > 0.14 * root.size.y:
				separados += 1
				enganam += int(ponteiro.escondido)
	conferir(separados >= 8 and enganam == 0, "Segurando algo por cima da casa, com a câmera deitada, o cursor mostra onde cai (%d sem, de %d)" % [enganam, separados])
	v.segurado = null
	pedra.position = da_pedra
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
	v.tutu.abrir()
	v.cursor = v.tutu.cartao.get_global_rect().get_center()
	ponteiro._process(DT)
	conferir(not ponteiro.escondido, "Mouse num painel: cursor")
	v.tutu.fechar()
	# Tudo que o HUD desenha: a mão passa por trás, então quem mostra o clique é o cursor (revisão separada).
	jogo.atualizar_hud()
	await process_frame
	await process_frame
	var no_escuro := []
	var pontos := 0
	for vista in [1, 2]:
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
	conferir(pontos >= 70 and no_escuro.is_empty(), "Em cima dos botões e das caixas do alto sempre tem cursor (%d pontos) %s" % [pontos, no_escuro])
	v.vista(1)
	v.distancia = 60.0
	v.inclinacao = 1.1
	v.alvo = v.centro_da_praca()
	v.giro = 0.0
	v.atualizar_camera()
	conferir(quadro(livre), "E fora deles, só a mão")
	# Câmera baixa, mouse no Tutu: a mão fica na frente dele.
	v.tutu.acordar(0.0)
	v.tutu.passeio = 9999.0
	v.tutu.espera = 9999.0
	v.tutu.ajuda.desistir()
	v.deus.tutu.passado = "madeira" # quem acabou de ajudar não atende chamado
	v.tutu.animacao.posar("", true)
	v.tutu.por_em(v.cidade.praca.lugar(3.2, 14.0), 0.0)
	v.alvo = v.tutu.corpo.position
	v.distancia = 18.0
	v.inclinacao = 0.3
	v.atualizar_camera()
	quadro(na_tela(v.tutu.corpo.position + Vector3.UP * 1.5))
	conferir(ponteiro.escondido, "Mouse no Tutu: a mão na frente dele, sem cursor")
	v.distancia = 60.0
	v.inclinacao = 1.1
	v.alvo = v.centro_da_praca()
	v.atualizar_camera()
	em_cima_das_coisas()
	nos_desejos()
	v.distancia = 60.0
	v.inclinacao = 1.1
	v.alvo = v.centro_da_praca()
	v.giro = 0.0
	v.atualizar_camera()
	levar(livre)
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
