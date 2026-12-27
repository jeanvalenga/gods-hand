extends SceneTree
const Escala = preload("res://escala.gd")

func _initialize() -> void:
	testar.call_deferred()

func testar() -> void:
	# Os testes daqui chamam os passos à mão; o agrupamento por quadro tem teste próprio.
	preload("res://avora.gd").agrupar_passos = false
	# Esta suíte mede coisas nas ruas e nos lugares da praça quadrada: segue nela, que é a dos saves de antes. A redonda
	# tem a praca_test.
	preload("res://avora.gd").mapa_de_partida = 3
	# As opções do teste não podem mexer nas opções de quem joga.
	var opcoes_do_teste := "user://teste-opcoes-%d.cfg" % Time.get_ticks_usec()
	preload("res://opcoes.gd").caminho = opcoes_do_teste
	root.size = Vector2i(1440,810)
	seed(42)
	var vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
	var rig = vila.mao
	var malhas = rig.mao.find_children("*","MeshInstance3D",true,false)
	var articulada = rig.ossos.get_bone_count() == 15
	for i in range(1,6):
		var parte = malhas[i]
		var base := (i - 1) * 3
		articulada = articulada and rig.ossos.get_bone_parent(base + 1) == base
		articulada = articulada and rig.ossos.get_bone_parent(base + 2) == base + 1
		articulada = articulada and parte.get_node(parte.skeleton) == rig.ossos
		articulada = articulada and parte.skin.get_bind_count() == 15
		articulada = articulada and parte.mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS] != null
	rig.atualizar(vila,Vector3.ZERO,0.5)
	var nivel = rig.ossos.to_global(rig.PONTA)
	articulada = articulada and rig.curvas.x < rig.curvas.y and rig.curvas.y < rig.curvas.z and rig.curvas.z < rig.curvas.w
	vila.construcao.tipo = "Casa"
	rig.atualizar(vila,Vector3(3,6,0),0.5)
	rig.atualizar(vila,Vector3(3,6,0),0.5)
	vila.construcao.tipo = ""
	articulada = articulada and rig.curvas.x < 0.01 and rig.curvas.y > 1
	# Item 20: apontando, a ponta do indicador fica no ponto (um fio acima do chão).
	var indicador: Vector3 = rig.ossos.to_global(rig.ossos.get_bone_global_pose(rig.INDICADOR) * rig.PONTA_DO_INDICADOR)
	articulada = articulada and indicador.distance_to(Vector3(3, 6 + rig.ALTURA_APONTANDO, 0)) < 0.05
	print("Esqueleto, repouso, apontar e desnível ",articulada)
	var casa = vila.get_node("Casa1")
	var lote = casa.get_node("Lote")
	var entrada = casa.get_node("Entrada")
	var visual = casa.get_node("Visual")
	var posicao = entrada.global_position
	var forma = lote.shape
	var original = visual.modelo
	var tecla := InputEventKey.new()
	tecla.pressed = true
	tecla.keycode = KEY_V
	var ok = articulada and posicao.z > casa.position.z and posicao.x > casa.position.x
	print("Entrada ", posicao - casa.position)
	ok = ok and is_equal_approx(forma.size.x, 5.3 / sqrt(2.0))
	for i in range(1, 5):
		vila.vista(i)
		ok = ok and vila.camera.transform.is_finite()
	for modelo in [vila.CASA_B, original]:
		vila._unhandled_input(tecla)
		ok = ok and visual.modelo == modelo and visual.get_child_count() == 1
		ok = ok and visual.get_child(0).scene_file_path == modelo.resource_path
		ok = ok and casa.get_node("Lote") == lote and lote.shape == forma
		ok = ok and casa.get_node("Entrada").global_position == posicao
		ok = ok and vila.get_node("Casa2/Visual").modelo == original
	ok = ok and not visual.trocar(null) and visual.modelo == original
	await physics_frame
	await physics_frame
	var raio := PhysicsRayQueryParameters3D.create(casa.position + Vector3.UP * 6, casa.position)
	var hit := root.world_3d.direct_space_state.intersect_ray(raio)
	ok = ok and hit.get("collider") == casa
	vila.vista(1)
	await physics_frame
	var centro := root.get_visible_rect().size / 2
	ok = testar_arrasto_praca(vila) and ok
	var alvo = vila.alvo
	botao(vila, centro, MOUSE_BUTTON_LEFT, true)
	var fim := centro + Vector2(centro.x * 0.25, 0)
	mover(vila, fim)
	botao(vila, fim, MOUSE_BUTTON_LEFT, false)
	ok = ok and vila.alvo != alvo and vila.ancora == null
	var giro = vila.giro
	var distancia = vila.distancia
	mover(vila, centro, MOUSE_BUTTON_MASK_RIGHT)
	botao(vila, centro, MOUSE_BUTTON_WHEEL_UP, true)
	ok = ok and vila.giro < giro and vila.distancia < distancia
	botao(vila, centro, MOUSE_BUTTON_WHEEL_DOWN, true)
	ok = ok and is_equal_approx(vila.distancia, distancia)
	for tipo in ["arvore", "arvore_b", "pinheiro", "frutifera", "pedra", "aldeao"]:
		var passou := false
		for objeto in vila.caixas:
			if objeto.scene_file_path.get_file() != tipo + ".glb":
				continue
			vila.vista(1)
			var inicio = objeto.position
			vila.alvo = objeto.to_global(vila.caixas[objeto].get_center())
			vila.distancia = 15
			vila.atualizar_camera()
			botao(vila, centro, MOUSE_BUTTON_LEFT, true)
			if vila.segurado != objeto:
				vila.cancelar()
				continue
			# Mesmo um primeiro clique demorado mantém a pegada.
			vila.tempo += 0.6
			botao(vila, centro, MOUSE_BUTTON_LEFT, false)
			ok = ok and objeto.position == inicio and vila.na_mao and vila.segurado == objeto
			var mao = vila.get_node("Mao")
			var antes = mao.position
			mover(vila, fim, 0)
			for quadro in 12:
				vila._physics_process(1.0 / 60)
			var m = vila.mao
			var fechado = m.fechamento > 0 and m.fechamento < 1
			for quadro in 18:
				vila._physics_process(1.0 / 60)
			for i in 15:
				var minimo := 0.15 if i >= 12 else (0.30 if i % 3 == 2 else 0.55)
				fechado = fechado and m.ossos.get_bone_pose_rotation(i).get_angle() > minimo
			fechado = fechado and m.angulo.x < -0.25
			fechado = fechado and (absf(mao.rotation.z) > 1.5) == (tipo != "pedra")
			var centro_mao = m.ossos.to_global(m.contato)
			fechado = fechado and centro_mao.distance_to(objeto.position + Vector3.UP*m.altura) < 0.001
			var solo = vila.terreno()
			var suspenso = solo != null and objeto.position.y > solo.y
			suspenso = suspenso and vila.segurado == objeto
			botao(vila, fim, MOUSE_BUTTON_LEFT, true)
			var no_ar: Vector3 = objeto.position
			botao(vila, fim, MOUSE_BUTTON_LEFT, false)
			suspenso = suspenso and objeto in vila.voos and objeto.position == no_ar
			await assentar(vila, objeto)
			if tipo not in ["pedra","aldeao"]:
				suspenso = suspenso and tombada(objeto)
			passou = suspenso and mao.visible and mao.position != antes and vila.segurado == null
			# Depois de um voo, fica onde a física deixou: fora de lotes e de outras pedras (copas podem se cruzar).
			passou = passou and fora_da_fisica(vila, objeto) and objeto.position != inicio and objeto not in vila.voos
			if tipo == "aldeao":
				# As árvores arremessadas antes podem ter caído em qualquer canto da praça.
				var livre_no_chao: Vector3
				for k in 200:
					livre_no_chao = vila.solo_em(Vector3(10 - k % 20, 0, 27 + k / 20 * 2))
					var espaco: Rect2 = vila.area(objeto, livre_no_chao).grow(0.2)
					if not vila.caixas.keys().any(func(n): return n != objeto and espaco.intersects(vila.area(n, n.position))) and not vila.fixos.any(func(f): return f.intersects(espaco)):
						break
				vila.acomodar(objeto, livre_no_chao)
				passou = passou and objeto.position.is_equal_approx(livre_no_chao)
				vila.acomodar(objeto, Vector3(9, 14.46, 22))
				passou = passou and livre(vila, objeto)
			vila._physics_process(0.2)
			passou = passou and fechado and is_zero_approx(m.fechamento) and m.curvas.x < 0.8
			objeto.position = inicio
			objeto.rotation = Vector3.ZERO if tipo not in ["pedra", "aldeao"] else Vector3(objeto.rotation.x, objeto.rotation.y, 0)
			botao(vila, centro, MOUSE_BUTTON_LEFT, true)
			# O segundo gesto determina o arremesso.
			for quadro in 10:
				vila._physics_process(1.0/60)
			botao(vila, centro, MOUSE_BUTTON_LEFT, false)
			botao(vila, centro, MOUSE_BUTTON_LEFT, true)
			for quadro in 10:
				vila._physics_process(1.0/60)
			mover(vila, fim)
			botao(vila, fim, MOUSE_BUTTON_LEFT, false)
			var impulso: Vector3 = vila.voos.get(objeto, Vector3.ZERO)
			passou = passou and impulso.y > 7 and impulso.y <= 23.51
			var partida = objeto.position
			vila._physics_process(0.016)
			if tipo != "aldeao":
				for quadro in 3:
					await physics_frame
			passou = passou and objeto.position.y > partida.y
			await assentar(vila, objeto)
			passou = passou and objeto not in vila.voos and objeto.position != partida
			if objeto.is_queued_for_deletion():
				passou = passou and objeto not in vila.caixas and objeto not in vila.rotinas.reservas
				break
			var base = vila.solo_em(objeto.position)
			if tipo not in ["aldeao","pedra"]:
				# R14: tombada e com a base do tronco no chão, onde o corpo rígido parou.
				passou = passou and tombada(objeto) and absf(objeto.position.y - base.y) < 0.8
			if tipo == "pedra":
				# Varredura, rodada 5: ela para apoiada na forma dela, encostada no chão e sem entrar nele.
				var folga := folga_da_pedra(vila, objeto)
				passou = passou and folga > -0.1 and folga < 0.1
			elif tipo == "aldeao":
				passou = passou and objeto.position.is_equal_approx(base)
			passou = passou and fora_da_fisica(vila, objeto)
			vila.acomodar(objeto, casa.position)
			passou = passou and livre(vila, objeto)
			objeto.position = inicio
			break
		print(tipo, " pegou, soltou e arremessou: ", passou)
		ok = ok and passou
	# O histórico guarda o tempo num Vector3 (32 bits): com o relógio alto (R14: as quedas passam por
	# quadros de física de verdade), 0,1 s perderia precisão.
	vila.tempo = 0.0
	for par in [[1.2, Vector3.ZERO], [2.0, Vector3(22, 11.4, 0)], [10.0, Vector3(82.5, 23.5, 0)]]:
		vila.historico.clear()
		vila.amostrar(Vector3.ZERO)
		vila.tempo += 0.1
		vila.amostrar(Vector3(par[0], 5, 0))
		ok = ok and vila.impulso_do_arrasto().is_equal_approx(par[1])
	vila.free()
	seed(42)
	vila = preload("res://avora.tscn").instantiate()
	# A rotina inteira, com reza: o templo já de pé dos saves de antes da árvore.
	vila.mapa = 2
	root.add_child(vila)
	await physics_frame
	await physics_frame
	ok = testar_rotinas(vila) and ok
	ok = testar_obras(vila) and ok
	vila.construcao.sem_ima = false
	ok = testar_locais(vila) and ok
	ok = testar_arvore_na_via(vila) and ok
	vila.free()
	vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
	await physics_frame
	await physics_frame
	ok = testar_estradas_r15(vila) and ok
	ok = testar_caminho_da_porta(vila) and ok
	ok = testar_juncao_continua(vila) and ok
	ok = testar_tracado_assistido(vila) and ok
	ok = testar_canto_da_ponta(vila) and ok
	vila.free()
	vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
	await physics_frame
	await physics_frame
	ok = testar_estrada_proibida(vila) and ok
	ok = testar_inclinacao(vila) and ok
	ok = testar_arvores(vila) and ok
	ok = testar_frente_para_rua(vila) and ok
	ok = testar_tracado(vila) and ok
	ok = testar_estrada_120(vila) and ok
	vila.free()
	seed(42)
	vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
	await physics_frame
	await physics_frame
	ok = testar_cruzamentos(vila) and ok
	ok = testar_chacoalho(vila) and ok
	# Durante a queda, só avançar a física do objeto. Um coletor pode
	# consumir a árvore antes das verificações de Esc e chacoalhar.
	vila.set_physics_process(false)
	ok = (await testar_arvore_na_mao(vila)) and ok
	vila.set_physics_process(true)
	ok = (await testar_pedra_na_mao(vila)) and ok
	ok = (await testar_regarrar(vila)) and ok
	ok = testar_folga_da_tela(vila) and ok
	vila.free()
	vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
	await physics_frame
	await physics_frame
	ok = testar_milagres(vila) and ok
	vila.free()
	seed(42)
	vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
	await physics_frame
	await physics_frame
	ok = testar_queda(vila) and ok
	vila.free()
	seed(42)
	vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
	vila.set_physics_process(false)
	await physics_frame
	await physics_frame
	ok = (await testar_pouso(vila)) and ok
	ok = (await testar_arvore_rigida(vila)) and ok
	ok = (await testar_parede_das_casas(vila)) and ok
	ok = testar_nada_dentro_de_predio(vila) and ok
	ok = (await testar_impacto_de_pedra(vila)) and ok
	ok = testar_mao_por_cima(vila) and ok
	ok = testar_mao_no_menu(vila) and ok
	ok = (await testar_encosta(vila)) and ok
	ok = testar_ritmo_longe(vila) and ok
	ok = testar_curvas(vila) and ok
	ok = testar_preferencia_vias(vila) and ok
	vila.free()
	seed(42)
	vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
	await physics_frame
	await physics_frame
	ok = testar_fogo(vila) and ok
	ok = testar_flores(vila) and ok
	vila.free()
	vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
	await physics_frame
	await physics_frame
	ok = testar_tutu(vila) and ok
	vila.free()
	ok = (await testar_revisao()) and ok
	ok = (await testar_partida()) and ok
	ok = (await testar_mapa_inicial()) and ok
	ok = (await testar_porta()) and ok
	ok = (await testar_casa_afastada()) and ok
	ok = (await testar_tempo_livre()) and ok
	ok = (await testar_rotas_por_atividade()) and ok
	ok = (await testar_passos_agrupados()) and ok
	ok = (await testar_moradia()) and ok
	ok = (await testar_ritmo_nascimento()) and ok
	ok = (await testar_menu()) and ok
	ok = (await testar_cidade()) and ok
	DirAccess.remove_absolute(opcoes_do_teste)
	ok = testar_telhados() and ok
	ok = testar_tema() and ok
	seed(45)
	vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
	await physics_frame
	await physics_frame
	ok = testar_catalogo(vila) and ok
	ok = testar_fluidez(vila) and ok
	vila.free()
	# Cena limpa para o teste da pedra gigante. A pedrada de M5 termina sobre um aldeão.
	vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
	vila.set_physics_process(false)
	await physics_frame
	await physics_frame
	ok = testar_peso_e_repouso(vila) and ok
	vila.free()
	if ok:
		print("TUDO OK")
	else:
		push_error("Falha na suíte de Ávora. Confira os resultados acima.")
	quit(0 if ok else 1)

func testar_peso_e_repouso(vila) -> bool:
	vila.som.button_pressed = true  # A cena é liberada no mesmo quadro dos cliques.
	var mao = vila.mao
	var pos := Vector3(42, 0, 75)
	var resultados := {}
	vila.destacar(null)
	for i in 90:
		vila.tempo += 1.0 / 60
		mao.atualizar(vila, pos, 1.0 / 60)
	var dedos: Vector4 = mao.curvas
	var iniciais: Array[Quaternion] = []
	for i in 15:
		iniciais.append(mao.ossos.get_bone_pose_rotation(i))
	var variacao := PackedFloat32Array()
	var picos := {}
	var instantes := Vector4.ZERO
	var extremos := Vector4.ZERO
	var referencia := Vector4(0.20, 0.36, 0.51, 0.65)
	variacao.resize(15)
	var pulso: Vector3 = mao.mao.rotation
	var altura: float = mao.ponto.y
	var flutuou := false
	var girou := false
	for i in 390:
		vila.tempo += 1.0 / 60
		mao.atualizar(vila, pos, 1.0 / 60)
		for j in 15:
			var rot: Quaternion = mao.ossos.get_bone_pose_rotation(j)
			variacao[j] = maxf(variacao[j], iniciais[j].angle_to(rot))
		for j in 4:
			var mudanca: float = absf(mao.curvas[j] - referencia[j])
			if mudanca > extremos[j]:
				extremos[j] = mudanca
				instantes[j] = i
		flutuou = flutuou or absf(mao.ponto.y - altura) > 0.03
		girou = girou or pulso.distance_to(mao.mao.rotation) > 0.03
	resultados.flutua = flutuou and girou
	for i in 4:
		picos[floori(instantes[i] / 15.0)] = true
	resultados.dedos = picos.size() == 4 and extremos[extremos.min_axis_index()] > 0.18
	resultados.juntas = Array(variacao).all(func(a): return a > 0.03)
	var pedra: Node3D
	var normais := true
	for n in vila.caixas:
		if n.scene_file_path.ends_with("/pedra.glb"):
			normais = normais and not vila.pesada_demais(n)
			if not pedra:
				pedra = n
	if not pedra:
		return false
	resultados.normais = normais
	vila.destacar(pedra)
	mao.atualizar(vila, pos, 0.5)
	resultados.prepara = mao.curvas.y < dedos.y and mao.curvas.w < dedos.w
	vila.destacar(null)
	var inicio := pedra.position
	var escala := pedra.scale
	# Escala B: as pedras são 80% do tamanho de antes e pesam o mesmo que antes nesse tamanho.
	pedra.scale = Vector3.ONE * 2 * Escala.PEDRA
	var pegou := pegar_arvore(vila, pedra)
	resultados.bloqueio = not pegou and vila.segurado == null and not vila.na_mao and vila.ancora == null and pedra.position == inicio
	resultados.aviso = vila.construcao.aviso.visible and vila.construcao.aviso.text == tr("PEDRA_PESADA")
	var impulsos := []
	var pegadas := []
	for tamanho in [0.65, 1.0]:
		pedra.scale = Vector3.ONE * tamanho * Escala.PEDRA
		if not pegar_arvore(vila, pedra):
			return false
		mao.atualizar(vila, inicio, 0.2)
		pegadas.append(mao.fechamento)
		vila.historico.clear()
		vila.amostrar(inicio)
		vila.tempo += 0.1
		vila.amostrar(inicio + Vector3.RIGHT * 3)
		impulsos.append(vila.impulso_do_arrasto().length())
		vila.cancelar(true)
		mao.atualizar(vila, inicio, 0.3)
	pedra.scale = escala
	resultados.peso = pegadas[0] > pegadas[1] and impulsos[0] > impulsos[1] and impulsos[1] > 0
	resultados.limpo = vila.construcao.aviso.text.is_empty() and pedra.position == inicio
	print("Repouso e peso ", resultados)
	return resultados.values().all(func(x): return x)

func testar_fluidez(vila) -> bool:
	var dt := 1.0 / 60.0
	var resultado := {}
	var mao = vila.mao
	var alvo := Vector3(42, 0, 75)
	mao.ponto = Vector3.INF
	mao.atualizar(vila, alvo, dt)
	var cursor: Vector2 = vila.cursor
	alvo.x += 8
	mao.atualizar(vila, alvo, dt)
	var pulso: float = mao.inclinacao.length()
	resultado.mao = vila.cursor == cursor and pulso > 0 and pulso < 0.1 and absf(mao.ponto.x - alvo.x) <= 0.221
	for i in 30:
		mao.atualizar(vila, alvo, dt)
	resultado.repouso = mao.inclinacao.length() < pulso * 0.1

	var vista: Vector3 = vila.alvo
	vila.ancora = alvo
	for i in 15:
		mao.atualizar(vila, alvo, dt)
	var apoio: Vector3 = mao.mao.position
	var frente := Vector3.BACK.rotated(Vector3.UP,vila.giro)
	for i in 15:
		vila.alvo += frente
		mao.atualizar(vila, alvo, dt)
	var empurra: float = mao.mao.rotation.x
	for i in 20:
		vila.alvo -= frente
		mao.atualizar(vila, alvo, dt)
	resultado.terra = mao.apoio == 1 and mao.mao.rotation.x > empurra + 0.3 and mao.mao.position != apoio and vila.ancora == alvo
	vila.ancora = null
	vila.alvo = vista
	mao.atualizar(vila, alvo, 0.4)
	resultado.terra = resultado.terra and mao.apoio == 0
	var t = vila.tutu
	var a = t.animacao
	mao.ponto = a.tronco.to_global(a.cabeca.position + Vector3(4, -2, 3))
	a.olhar = Vector2.ZERO
	a.olhar_para(t.alvo_do_olhar(), dt)
	var inicio: float = a.olhar.y
	for i in 30:
		a.olhar_para(t.alvo_do_olhar(), dt)
	a.atualizar(dt, 0, false)
	resultado.olhar = inicio > 0 and inicio < a.olhar.y and a.olhar.y <= 0.65 and a.cabeca.rotation.y > 0.45 and a.olhar.x > 0
	mao.ponto = Vector3.INF
	for i in 60:
		a.olhar_para(t.alvo_do_olhar(), dt)
	resultado.relaxa = a.olhar.length() < 0.001

	var r = vila.rotinas
	var m = r.moradores[0]
	var outro = r.moradores[1]
	m.esperar()
	outro.esperar()
	m.corpo.position = vila.solo_em(Vector3(42, 0, 75))
	m.corpo.rotation.y = 0
	var rota := PackedVector2Array([Vector2(44, 75), Vector2(44, 77)])
	r.iniciar_rota(m, rota, Vector3(44, 0, 77), "buscar")
	outro.animar("Man_Walk")
	var player: AnimationPlayer = m.corpo.get_node("AnimationPlayer")
	resultado.fase = player.current_animation_position != outro.corpo.get_node("AnimationPlayer").current_animation_position
	var pico := 0.0
	var freou := false
	var curva := false
	var ritmo := true
	var giro := true
	# Escala B: o aldeão anda 60% da velocidade de antes, então leva mais quadros pra chegar.
	for i in 400:
		var p: Vector2 = r.plano(m.corpo.position)
		var antes: float = m.corpo.rotation.y
		r.andar(m, dt)
		var q: Vector2 = r.plano(m.corpo.position)
		giro = giro and absf(angle_difference(antes, m.corpo.rotation.y)) <= 8.01 * dt
		if i == 0:
			resultado.arranque = m.velocidade > 0 and m.velocidade < 0.3 and m.corpo.rotation.y > 0
		if m.caminho.is_empty():
			break
		curva = curva or (q.x < 43.99 and q.y > 75.01)
		pico = maxf(pico, m.velocidade)
		freou = freou or (q.y > 77.0 - 0.2 * Escala.ALDEAO and m.velocidade < pico * 0.7)
		ritmo = ritmo and is_equal_approx(player.speed_scale, p.distance_to(q) / dt / (1.7 * Escala.ALDEAO))
	resultado.curva = giro and curva
	resultado.passos = ritmo and is_equal_approx(pico, 1.9 * Escala.ALDEAO)
	resultado.velocidades = true
	# Escala B: as velocidades encolhem junto com o aldeão.
	for caso in [["buscar", 1.9, 2.28, 2.66], ["passear", 1.7, 2.04, 2.38], ["fugir", 5.0, 5.0, 5.0], ["em_chamas", 5.5, 5.5, 5.5], ["templo", 1.9, 2.28, 2.66]]:
		for k in 3:
			resultado.velocidades = resultado.velocidades and is_equal_approx(r.velocidade_alvo(caso[0], ["", "terra", "ladrilho"][k]), caso[k + 1] * Escala.ALDEAO)
	resultado.chegada = freou and m.velocidade == 0 and m.estado == "trabalhar" and player.current_animation == "Man_Clapping"
	# A cauda curva ao longo da malha, inclusive com o corpo parado.
	var ponta: Vector3 = a.ponta.position
	var inicio_orelha: Basis = a.auriculares[0].ossos.get_bone_global_pose(2).basis
	var inicial: Basis = a.auriculares[1].ossos.get_bone_global_pose(2).basis
	var ligado := true
	var flexivel := false
	var orelhas := false
	var peito: Vector3 = a.cabeca.position
	a.atualizar(0.12, 3.2, false)
	var membros := true
	for junta in a.cotovelos + a.joelhos:
		var ponto: Vector3 = junta.ossos.get_bone_global_pose(2).origin
		membros = membros and junta.pata.position.is_equal_approx(ponto)
		membros = membros and junta.ossos.get_parent().get_child(0).skin == junta.pele
		membros = membros and junta.ossos.get_parent().get_node("Pelagem").skin == junta.pele
		membros = membros and junta.pata.get_child(0).material_override.albedo_texture != null
	resultado.membros = membros and a.cotovelos.size() == 2 and a.joelhos.size() == 2
	a.tempo = 0
	a.impulso = 0
	a.atraso.fill(0)
	a.rumo = t.corpo.rotation.y
	t.corpo.rotation.y -= 0.9
	for i in 90:
		a.atualizar(dt, 0, false)
		if i == 0:
			ligado = a.impulso > 0.85
		var ponta_real: Vector3 = a.rabo.ossos.get_bone_global_pose(8).origin
		ligado = ligado and ponta_real.distance_to(a.ponta.position) < 0.15
		flexivel = flexivel or absf(a.atraso[0] - a.atraso[8]) > 0.35
		orelhas = orelhas or absf(inicio_orelha.x.distance_to(a.auriculares[0].ossos.get_bone_global_pose(2).basis.x) - inicial.x.distance_to(a.auriculares[1].ossos.get_bone_global_pose(2).basis.x)) > 0.06
	var esquerda := 0.0
	var direita := 0.0
	for i in 220:
		a.atualizar(dt, 0, false)
		esquerda = minf(esquerda, a.ponta.position.x)
		direita = maxf(direita, a.ponta.position.x)
	resultado.cauda = ligado and flexivel and ponta.distance_to(a.ponta.position) > 0.05
	resultado.balanco = esquerda < -1 and direita > 1 and absf(direita + esquerda) < 0.35
	resultado.orelhas = orelhas and a.auriculares.size() == 2
	for orelha in a.auriculares:
		resultado.orelhas = resultado.orelhas and orelha.ossos.get_bone_global_pose(0).is_equal_approx(Transform3D.IDENTITY)
		for parte in orelha.ossos.get_parent().get_children():
			if parte is MeshInstance3D:
				resultado.orelhas = resultado.orelhas and parte.skin == orelha.pele
	resultado.coluna = peito.distance_to(a.cabeca.position) > 0.001
	var postura = m.postura
	var posicao: Vector3 = m.corpo.position
	vila.camera.position = posicao + Vector3.UP * 10
	mao.mao.show()
	mao.ponto = m.corpo.to_global(Vector3(4,6,5))
	m.velocidade = 0.0
	postura.atualizar(vila, m, dt, 0)
	m.velocidade = 1.7
	m.corpo.rotation.y += 0.12
	postura.atualizar(vila, m, dt, 0.1)
	resultado.postura = postura.active and postura.inclinacao.x > 0 and postura.inclinacao.y < 0 and postura.olhar.y > 0
	var esqueleto: Skeleton3D = postura.ossos
	var pe: int = postura.pes[0]
	var antes_pe := esqueleto.get_bone_global_pose(pe)
	var antes_cabeca := esqueleto.get_bone_global_pose(postura.cabeca)
	postura.normal = Vector3(0.2,1,0).normalized()
	postura._process_modification_with_delta(dt)
	var depois_pe := esqueleto.get_bone_global_pose(pe)
	resultado.declive = not antes_pe.basis.is_equal_approx(depois_pe.basis) and antes_pe.origin.is_equal_approx(depois_pe.origin)
	resultado.cabeca = not antes_cabeca.basis.is_equal_approx(esqueleto.get_bone_global_pose(postura.cabeca).basis)
	vila.camera.position = posicao + Vector3.UP * 60
	postura.atualizar(vila, m, dt, 0.2)
	resultado.distancia = not postura.active and m.corpo.position == posicao
	print("Fluidez ", resultado)
	return resultado.values().all(func(x): return x)

func testar_aparencia(vila) -> bool:
	var cores := {}
	var alturas := {}
	var estilos := {}
	for variante in 32:
		var corpo: Node3D = vila.criar_aldeao(Vector3.ZERO, variante)
		var player: AnimationPlayer = corpo.get_node("AnimationPlayer")
		if player.current_animation != "Man_Idle" or not player.is_playing():
			return false
		if variante == 0:
			var esqueleto: Skeleton3D = corpo.find_children("*", "Skeleton3D")[0]
			for nome in ["Man_Walk", "Man_Run", "Man_Clapping", "Man_Jump"]:
				player.play(nome)
				player.advance(0)
				var poses := []
				for i in esqueleto.get_bone_count():
					poses.append(esqueleto.get_bone_pose(i))
				player.advance(0.17)
				var moveu := false
				for i in esqueleto.get_bone_count():
					if not esqueleto.get_bone_pose(i).is_equal_approx(poses[i]):
						moveu = true
				if not moveu:
					return false
		alturas[corpo.scale.x] = true
		# Escala B (revisão do GPT): o tamanho final é o da aparência vezes Escala.ALDEAO, e a caixa de
		# pegar tem no mundo a largura de antes e a altura do corpo novo.
		var referencia: Node3D = vila.ALDEAO.instantiate()
		# Na árvore da cena, como no jogo (fora dela o chapéu e o esqueleto dão erro no console).
		vila.add_child(referencia)
		vila.Aparencia.aplicar(referencia, variante)
		var tamanho_base: float = referencia.scale.x
		referencia.free()
		if not is_equal_approx(corpo.scale.x, tamanho_base * Escala.ALDEAO):
			print("Aldeão fora da escala B ", corpo.scale.x, " base ", tamanho_base)
			return false
		var caixa_mundo: Vector3 = corpo.global_basis * vila.CAIXA_ALDEAO.size
		if not is_equal_approx(caixa_mundo.x, 2.6 * tamanho_base) or not is_equal_approx(caixa_mundo.y, 5.5 * tamanho_base * Escala.ALDEAO):
			print("Caixa de pegar fora da escala B ", caixa_mundo, " base ", tamanho_base)
			return false
		# 4A: quem nasce vem sem chapéu; o ofício é que veste.
		if not corpo.find_children("*", "BoneAttachment3D", true, false).is_empty():
			return false
		vila.Aparencia.vestir(corpo, variante % 4)
		var anexos := corpo.find_children("*", "BoneAttachment3D", true, false)
		if anexos.is_empty():
			estilos["sem"] = true
		else:
			var anexo: BoneAttachment3D = anexos[0]
			if anexo.bone_name != "Head":
				return false
			var topo := anexo.get_child(0)
			estilos["palha" if topo.get_child_count() == 3 else topo.get_child(1).mesh.get_class()] = true
		# 4F: um material por pessoa; a cor de cada parte está na paletinha dele.
		var parte: MeshInstance3D = vila.Aparencia.corpo_de(corpo)
		if parte.mesh.get_surface_count() != 1:
			return false
		var paleta: Image = (parte.get_active_material(0) as StandardMaterial3D).albedo_texture.get_image()
		for i in vila.Aparencia.CORES.size():
			var nome: String = vila.Aparencia.CORES.keys()[i]
			var cor := paleta.get_pixel(i, 0).to_html(false)
			if cor not in vila.Aparencia.CORES[nome]:
				return false
			if not cores.has(nome):
				cores[nome] = {}
			cores[nome][cor] = true
		vila.caixas.erase(corpo)
		corpo.free()
	print("Aparência dos aldeões ", cores.keys(), " ", estilos.keys())
	return alturas.size() > 1 and estilos.size() == 4 and cores.size() == 4 and cores.values().all(func(c): return c.size() > 1)

func testar_rotinas(vila) -> bool:
	if not testar_aparencia(vila):
		return false
	var r = vila.rotinas
	# 4A: um de cada ofício, para a rotina ter lenhador.
	vila.oficios.repartir()
	var estados := {}
	var interrompeu := false
	var fonte_interrompida := false
	var total: int = r.estoque.madeira + r.estoque.pedra
	for n in r.reservas.values():
		total += n
	for passo in 1800:
		var retirado: Node3D
		var restante := 0
		if not fonte_interrompida:
			for coletor in r.moradores:
				if coletor.estado == "trabalhar" and coletor.carga == 0:
					retirado = coletor.fonte
					restante = r.reservas[retirado]
					vila.segurado = retirado
					break
		r.atualizar(0.1)
		if retirado:
			vila.segurado = null
			if r.reservas[retirado] != restante or r.moradores.any(func(m): return m.fonte == retirado):
				return false
			fonte_interrompida = true
		var saldo: int = r.estoque.madeira + r.estoque.pedra
		for n in r.reservas.values():
			saldo += n
		for m in r.moradores:
			var player: AnimationPlayer = m.corpo.get_node("AnimationPlayer")
			if m.estado in ["trabalhar", "rezar", "construir"] and player.current_animation != "Man_Clapping":
				return false
			if m.estado == "entregar" and player.current_animation != "Man_Walk":
				return false
			estados[m.estado] = true
			saldo += m.carga
			var p: Vector3 = m.corpo.position
			for lote in vila.fixos:
				if m.estado in ["entrar","em_casa","sair"] and lote.has_point(r.plano(m.casa.get_parent().position)):
					var local: Vector3 = m.casa.get_parent().to_local(p)
					if local.z < m.casa.position.z - 0.01:
						return false
					continue
				if lote.has_point(Vector2(p.x, p.z)):
					push_error("Dentro do lote %s em %s" % [lote, p])
					return false
			if m.carga > (3 if m.tipo == "pedra" else 4) or m.pacote.visible != (m.carga > 0):
				return false
			if not interrompeu and m.estado == "entregar":
				vila.segurado = m.corpo
				r.atualizar(0.1)
				vila.segurado = null
				if player.current_animation != "Man_Jump" or m.corpo.position != p or m.carga == 0 or not m.caminho.is_empty():
					return false
				interrompeu = true
		if saldo != total:
			return false
	print("180 s de rotina ", estados.keys(), " ", r.estoque, " fé ", r.fe)
	var pessoa = r.moradores[0]
	pessoa.esperar()
	pessoa.corpo.position = vila.solo_em(Vector3(-9, 0, 15))
	# Item 1: no mapa novo o Tutu começa perto de (9, 20); o destino fica livre do outro lado do poço.
	var destino := Vector2(9, 25) if vila.mapa >= 2 else Vector2(9, 20)
	if not r.ir(pessoa, Vector3(destino.x, 0, destino.y), "voltar"):
		return false
	for passo in 300:
		# Chegou ao fim da volta (longe da porta, ela vira passeio): para de conferir aqui.
		if pessoa.caminho.is_empty() or pessoa.estado != "voltar":
			break
		r.andar(pessoa, 0.1)
		var atual: Vector2 = r.plano(pessoa.corpo.position)
		for lote in vila.fixos:
			if lote.grow(0.3).has_point(atual):
				return false
	if r.plano(pessoa.corpo.position).distance_to(destino) > 0.1:
		return false
	return (interrompeu and fonte_interrompida and estados.has_all(["trabalhar", "rezar", "voltar"])
		and r.fe > 30 and r.estoque.madeira > 4 and r.estoque.pedra > 2)

func botao(vila, ponto: Vector2, indice: MouseButton, pressionado: bool) -> void:
	var evento := InputEventMouseButton.new()
	evento.position = ponto
	evento.button_index = indice
	evento.pressed = pressionado
	vila._unhandled_input(evento)
	vila._physics_process(0)

func mover(vila, ponto: Vector2, mascara := MOUSE_BUTTON_MASK_LEFT) -> void:
	var evento := InputEventMouseMotion.new()
	evento.position = ponto
	evento.relative = Vector2(10, 2)
	evento.button_mask = mascara
	vila._unhandled_input(evento)
	vila._physics_process(0)

func livre(vila, objeto) -> bool:
	var limite: Rect2 = vila.area(objeto, objeto.position)
	for outro in vila.caixas:
		if outro != objeto and limite.intersects(vila.area(outro, outro.position)):
			return false
	for fixo in vila.fixos:
		if limite.intersects(fixo):
			return false
	return true

func conferir_molde(c, verde: bool) -> bool:
	# Verde é "dá para construir aqui", com ou sem recurso (Jean, 22 dez).
	if not c.molde.is_visible_in_tree() or c.local_livre != verde:
		return false
	var partes = c.molde.find_children("*","MeshInstance3D",true,false)
	for parte in partes:
		if not parte.mesh or parte.material_override != c.tinta:
			return false
		var cor: Color = parte.material_override.albedo_color
		if c.tinta.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA or cor.a <= 0 or cor.a >= 1:
			return false
		if (cor.g <= cor.r if verde else cor.r <= cor.g):
			return false
	return not partes.is_empty()

# Preparação dos testes de moradia e interface que avançam a obra sem simulação.
func abastecer(c, o) -> void:
	for tipo in o.custo:
		c.vila.rotinas.estoque[tipo] -= o.custo[tipo]
	o.entregue = o.custo.duplicate()

# Isolar a malha da rua e o avanço por quadro dos testes de transporte.
func simular_trechos(c, obra, dt: float) -> void:
	while dt > 0.0001:
		var k: int = c.trecho_livre(obra,[])
		if k < 0:
			break
		if not obra.pagos[k]:
			if obra.cobra[k]:
				if c.vila.rotinas.estoque.madeira < 1:
					obra.parada = true
					break
				c.vila.rotinas.estoque.madeira -= 1
			c.pagar_trecho(obra,k)
		dt -= c.avancar_trecho(obra,k,dt,false)
	c.conferir(obra)

# Escala B (revisão do GPT): com um aldeão parado bem na frente da casa, clicar no telhado ainda copia
# a casa e clicar no corpo dele pega o aldeão. A caixa de pegar tem a largura de antes e a altura do corpo.
func testar_copiar_com_aldeao(vila) -> bool:
	var c = vila.construcao
	var r = vila.rotinas
	vila.cancelar()
	vila.vista(1)
	var casa: Node3D = vila.get_node("Casa1")
	var m = r.moradores[0]
	m.esperar()
	var frente: Vector3 = vila.camera.global_position - casa.position
	frente.y = 0
	frente = frente.normalized()
	m.corpo.position = vila.solo_em(casa.position + frente * 2.2 * Escala.CASA)
	# Outro aldeão passando ali na frente seria pego no lugar dele (aconteceu com o ímã das casas, que
	# muda onde ficam as casas dos testes anteriores): os outros saem de perto.
	for outro in r.moradores:
		if outro != m and outro.corpo.position.distance_to(m.corpo.position) < 4.0:
			outro.esperar()
			outro.corpo.position = vila.solo_em(m.corpo.position + frente * 8.0 + Vector3.RIGHT * 6.0)
	var telhado: Vector2 = vila.camera.unproject_position(casa.position + Vector3.UP * 2.4 * Escala.CASA)
	botao(vila, telhado, MOUSE_BUTTON_LEFT, true)
	vila.tempo += 0.31
	c.atualizar(vila.terreno())
	var copiou: bool = c.tipo == "Casa" and vila.segurado == null
	vila.cancelar()
	var corpo_na_tela: Vector2 = vila.camera.unproject_position(m.corpo.position + Vector3.UP * 0.5)
	botao(vila, corpo_na_tela, MOUSE_BUTTON_LEFT, true)
	var pegou: bool = vila.segurado == m.corpo
	vila.cancelar(true)
	m.corpo.position = vila.solo_em(m.corpo.position)
	m.esperar()
	print("Copiar casa com aldeão na frente ", {copiou=copiou, pegou=pegou})
	return copiou and pegou

func testar_obras(vila) -> bool:
	vila.vista(1)
	var c = vila.construcao
	# Este teste é dos controles do molde (girar, cancelar, câmera); o ímã da rua tem a suíte própria
	# (ima_test) e mudaria o lugar do molde em relação ao mouse.
	c.sem_ima = true
	var r = vila.rotinas
	var camera = vila.camera
	var casa = vila.get_node("Casa1")
	var alvo = camera.unproject_position(casa.position + Vector3.UP * Escala.CASA)
	var giro = vila.giro
	var angulo_inicial = vila.inclinacao
	botao(vila,alvo,MOUSE_BUTTON_MIDDLE,true)
	vila.tempo += 0.31
	mover(vila,alvo+Vector2(15,0),MOUSE_BUTTON_MASK_MIDDLE)
	if c.tipo != "" or vila.giro >= giro or vila.inclinacao <= angulo_inicial:
		return false
	botao(vila,alvo,MOUSE_BUTTON_MIDDLE,false)
	vila.giro = giro
	vila.inclinacao = angulo_inicial
	vila.atualizar_camera()
	botao(vila,alvo,MOUSE_BUTTON_LEFT,true)
	vila.tempo += 0.31
	c.atualizar(vila.terreno())
	if c.tipo != "Casa" or c.pendente:
		return false
	vila.cancelar()
	botao(vila,alvo,MOUSE_BUTTON_LEFT,true)
	if c.tipo != "Casa" or c.molde.visible or vila.giro != giro:
		return false
	botao(vila,alvo,MOUSE_BUTTON_LEFT,false)
	if c.tipo != "":
		return false
	var toque := InputEventMouseButton.new()
	toque.device = -1
	toque.position = alvo
	toque.button_index = MOUSE_BUTTON_LEFT
	toque.pressed = true
	vila.mouse(toque)
	vila.tempo += 0.31
	c.atualizar(vila.terreno())
	if c.tipo != "Casa" or not c.molde.visible:
		return false
	var inicial_toque = c.molde.rotation.y
	vila.controle(1)
	if not is_equal_approx(c.angulo-inicial_toque,PI/4):
		return false
	vila.cancelar()
	botao(vila,alvo,MOUSE_BUTTON_LEFT,true)
	if c.tipo != "Casa" or vila.giro != giro:
		return false
	var esc := InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	vila._unhandled_input(esc)
	botao(vila,alvo,MOUSE_BUTTON_LEFT,false)
	if c.tipo != "" or not c.obras.is_empty():
		return false
	r.estoque = {"madeira":0,"pedra":0}
	for nome in ["Casa","Santuário","Totem"]:
		# 3C.1: Construir abre o menu e o cartão põe o molde na mão, mesmo sem material.
		var menu = c.barra.get_node("Construir").get_global_rect().get_center()
		var feitas: int = c.obras.size()
		botao(vila,menu,MOUSE_BUTTON_LEFT,true)
		botao(vila,menu,MOUSE_BUTTON_LEFT,false)
		if not c.catalogo.aberto():
			return false
		c.catalogo.trocar_aba(c.catalogo.aba_de(nome))
		c.catalogo.botoes[nome].pressed.emit()
		# Escolher no menu deixa o molde na mão, sem construir ao soltar.
		if c.tipo != nome or c.obras.size() != feitas or c.catalogo.aberto():
			return false
		var ponto: Vector2
		var achou := false
		for u in range(17,28,3):
			for v in range(6,22,4):
				var q = c.cidade(u,v)
				ponto = camera.unproject_position(vila.solo_em(Vector3(q.x,0,q.y)))
				mover(vila,ponto)
				if c.molde.visible and c.validar_predio(vila.terreno()):
					achou = true
					break
			if achou:
				break
		if not achou:
			push_error("Sem lote para "+nome)
			return false
		if nome == "Casa":
			if not conferir_molde(c,true) or c.valido:
				return false
			botao(vila,ponto,MOUSE_BUTTON_LEFT,true)
			botao(vila,ponto,MOUSE_BUTTON_LEFT,false)
			if c.obras.size()!=1 or r.estoque.madeira != 0 or c.tipo != "":
				return false
			c.demolicao.demolir({predio=c.obras.back().modelo, obra=c.obras.back()})
			c.selecionar(nome)
			r.estoque = {"madeira":30,"pedra":10}
			mover(vila,alvo)
			if not conferir_molde(c,false):
				return false
			mover(vila,ponto)
		var distancia = vila.distancia
		var angulo = c.molde.rotation.y
		# Roda e R giram 45°. A roda não mexe no zoom com prédio na mão.
		botao(vila,ponto,MOUSE_BUTTON_WHEEL_UP,true)
		if not is_equal_approx(c.molde.rotation.y,wrapf(angulo+PI/4,-PI,PI)) or vila.distancia != distancia:
			return false
		var tecla_r := InputEventKey.new()
		tecla_r.pressed = true
		tecla_r.keycode = KEY_R
		vila._unhandled_input(tecla_r)
		vila._physics_process(0)
		if not is_equal_approx(c.molde.rotation.y,wrapf(angulo,-PI,PI)):
			return false
		botao(vila,ponto,MOUSE_BUTTON_WHEEL_UP,true)
		botao(vila,ponto,MOUSE_BUTTON_WHEEL_DOWN,true)
		if not conferir_molde(c,true) or c.obras.size() != feitas:
			return false
		botao(vila,ponto,MOUSE_BUTTON_LEFT,true)
		botao(vila,ponto,MOUSE_BUTTON_LEFT,false)
		for parte in c.obras.back().modelo.find_children("*","MeshInstance3D",true,false):
			if parte.material_override != null:
				return false
		print(nome," ",r.estoque)
		if not r.mapa.is_point_solid(Vector2i(c.lote.get_center().round())):
			return false
	if c.obras.size() != 3 or r.estoque != {"madeira":30,"pedra":10}:
		return false
	# Item 1: no mapa novo a estrada sai da rua de pedra, para o norte (os prédios acima ficam ao sul).
	var novo: bool = vila.mapa >= 2
	var rua = c.cidade(25,0) if novo else c.cidade(30,30)
	var ponta = camera.unproject_position(vila.solo_em(Vector3(rua.x,0,rua.y)))
	angulo_inicial = vila.inclinacao
	botao(vila,ponta,MOUSE_BUTTON_MIDDLE,true)
	vila.tempo += 0.31
	mover(vila,ponta+Vector2(15,0),MOUSE_BUTTON_MASK_MIDDLE)
	if c.tipo != "" or vila.giro >= giro or vila.inclinacao <= angulo_inicial:
		return false
	botao(vila,ponta,MOUSE_BUTTON_MIDDLE,false)
	vila.giro = giro
	vila.inclinacao = angulo_inicial
	vila.atualizar_camera()
	botao(vila,ponta,MOUSE_BUTTON_LEFT,true)
	vila.tempo += 0.31
	c.atualizar(vila.terreno())
	if c.tipo != "Estrada" or c.pendente:
		return false
	vila.cancelar()
	botao(vila,ponta,MOUSE_BUTTON_LEFT,true)
	if c.tipo != "Estrada":
		return false
	for u in [10,-10,14,-14]:
		var q = c.cidade(25+u*0.3, -10 - absf(u)*0.2) if novo else c.cidade(30+u,32)
		ponta = camera.unproject_position(vila.solo_em(Vector3(q.x,0,q.y)))
		mover(vila,ponta,MOUSE_BUTTON_MASK_LEFT)
		if c.valido:
			break
	if not conferir_molde(c,true):
		push_error("Trecho inválido")
		return false
	var custo = c.custo.x
	r.estoque.madeira = 0
	mover(vila,ponta,MOUSE_BUTTON_MASK_LEFT)
	if not conferir_molde(c,true) or c.valido:
		return false
	r.estoque.madeira = 30
	# Soltar o botão não constrói: o traçado continua na mão até outro clique.
	botao(vila,ponta,MOUSE_BUTTON_LEFT,false)
	if c.obras.size() != 3 or c.tipo != "Estrada" or c.inicio == null:
		return false
	botao(vila,ponta,MOUSE_BUTTON_LEFT,true)
	botao(vila,ponta,MOUSE_BUTTON_LEFT,false)
	# A estrada não cobra tudo na hora: cada trecho cobra quando os aldeões começam.
	if c.obras.size() != 4 or r.estoque.madeira != 30 or custo < 1 or c.vias.back().pronta or c.tipo != "":
		return false
	c.cancelar()
	var antes = c.prontos.size()
	var populacao = r.moradores.size()
	var equipe := 0
	var interrompeu := false
	# A vila de três pessoas agora precisa buscar também o material dos prédios.
	# 4A: com três, um só construtor levaria mais que o tempo deste caso; os três constroem.
	if populacao < 16:
		for m in r.moradores:
			vila.oficios.dar(m, "construtor")
	# 4B: a casa pronta não traz mais um quarto trabalhador, então as três pessoas levam mais tempo.
	for i in 7000:
		r.atualizar(0.1)
		for o in c.obras:
			# 4A: o limite é de construtores; quem só leva material não conta.
			var pessoas = r.moradores.filter(func(m): return m.obra == o and m.oficio == "construtor").size()
			if pessoas > 3:
				return false
			equipe = maxi(equipe,pessoas)
		if not interrompeu:
			for m in r.moradores:
				if m.estado == "construir" and m.obra.tipo != "Estrada":
					var obra = m.obra
					var feito = obra.feito
					var colegas = r.moradores.filter(func(outro): return outro != m and outro.obra == obra and outro.estado == "construir").size()
					vila.segurado = m.corpo
					r.atualizar(0.1)
					vila.segurado = null
					if not is_equal_approx(obra.feito,feito+0.1*colegas) or not m.obra.is_empty():
						return false
					interrompeu = true
					break
		if c.obras.is_empty():
			break
	print("Obras restantes ",c.obras.size()," • maior equipe ",equipe)
	if populacao >= 16 and equipe != 3:
		return false
	vila.tutu.atualizar_painel()
	# Casa +0,3%, santuário +2% e totem -3%.
	if vila.deus.alinhamento != -70 or not is_equal_approx(vila.tutu.barra.value, -0.7):
		return false
	if r.moradores.size() != populacao or not interrompeu or c.prontos.size() != antes+3 or not c.vias.back().pronta:
		return false
	# Rua pronta com a terra batida (o ladrilho é da piso_test).
	var rua_pronta: MeshInstance3D = c.historico.filter(func(o): return o.tipo == "Estrada").back().modelo.get_child(0)
	var piso: StandardMaterial3D = rua_pronta.get_surface_override_material(0)
	var uv = rua_pronta.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	if piso.albedo_texture != c.terra_batida().albedo_texture or piso.albedo_color != Color.WHITE or uv == null or uv.is_empty():
		print("Rua sem a terra batida")
		return false
	# Copiar uma casa pronta com o botão esquerdo mantém a câmera parada.
	r.estoque.madeira = 6
	botao(vila,alvo,MOUSE_BUTTON_LEFT,true)
	for u in range(-26,-15,3):
		for v in range(7,23,4):
			var q = c.cidade(u,v)
			var destino = camera.unproject_position(vila.solo_em(Vector3(q.x,0,q.y)))
			mover(vila,destino,MOUSE_BUTTON_MASK_LEFT)
			if c.valido:
				if not conferir_molde(c,true) or not c.obras.is_empty():
					return false
				# Soltar o botão deixa a cópia na mão. O botão direito gira a câmera e não cancela.
				botao(vila,destino,MOUSE_BUTTON_LEFT,false)
				if not c.obras.is_empty() or c.tipo != "Casa" or not conferir_molde(c,true):
					return false
				var rotacao = c.angulo
				botao(vila,destino,MOUSE_BUTTON_MIDDLE,true)
				mover(vila,destino,MOUSE_BUTTON_MASK_MIDDLE)
				botao(vila,destino,MOUSE_BUTTON_MIDDLE,false)
				if c.tipo != "Casa" or vila.giro == giro or c.angulo != rotacao or not c.obras.is_empty():
					return false
				giro = vila.giro
				botao(vila,destino,MOUSE_BUTTON_RIGHT,true)
				mover(vila,destino,MOUSE_BUTTON_MASK_RIGHT)
				botao(vila,destino,MOUSE_BUTTON_RIGHT,false)
				if c.tipo != "Casa" or vila.giro == giro:
					return false
				giro = vila.giro
				# A câmera girou, então o mesmo lugar do chão aparece em outro ponto da tela.
				destino = camera.unproject_position(vila.solo_em(Vector3(q.x,0,q.y)))
				mover(vila,destino,0)
				if not conferir_molde(c,true):
					return false
				botao(vila,destino,MOUSE_BUTTON_LEFT,true)
				botao(vila,destino,MOUSE_BUTTON_LEFT,false)
				return c.obras.size() == 1 and r.estoque.madeira == 6 and vila.giro == giro
	return false

func testar_arvore_na_via(vila) -> bool:
	var c = vila.construcao
	var r = vila.rotinas
	# A via concluída pelo jogador também impede replantio.
	var via = c.vias.back()
	var meio_via: Vector2 = via.a.lerp(via.b, 0.5)
	var arvore_via = r.reservas.keys().filter(func(n): return vila.tutu.disponivel(n))[0]
	vila.pousar(arvore_via, vila.solo_em(Vector3(meio_via.x,0,meio_via.y)), Vector3.ZERO)
	if not vila.tutu.disponivel(arvore_via) or absf(arvore_via.rotation.z) < 1:
		print("Falhou ao deitar árvore na via construída")
		return false
	print("Árvore deitada na via construída ", via.pronta)
	return via.pronta

func testar_locais(vila) -> bool:
	var r = vila.rotinas
	var m = r.moradores[0]
	var locais := 0
	for n in vila.construcao.prontos:
		if vila.construcao.prontos[n] not in ["Santuário","Totem"]:
			continue
		for pessoa in r.moradores:
			pessoa.esperar()
		m.corpo.position = n.position
		if not r.rezar_perto(m) or m.alvo != n.position:
			return false
		for i in 200:
			r.andar(m,0.1)
			if m.estado == "rezar":
				break
		if m.estado != "rezar" or not m.brilho.emitting:
			return false
		r.fe = 0
		r.atualizar(0.1)
		if not is_equal_approx(r.fe,0.1 * (r.FE_FORA_DO_TEMPLO + r.FE_PARADA * mini(r.moradores.size(), r.FE_PARADA_GENTE))):
			return false
		locais += 1
	return locais == 2

func clicar(vila, ponto: Vector2) -> void:
	botao(vila,ponto,MOUSE_BUTTON_LEFT,true)
	botao(vila,ponto,MOUSE_BUTTON_LEFT,false)

func testar_milagres(vila) -> bool:
	var r = vila.rotinas
	var magia = vila.milagres
	var barra = vila.milagres.barra
	var fogo = barra.get_node("Fogo").get_global_rect().get_center()
	var chuva = barra.get_node("Chuva").get_global_rect().get_center()
	var ok: bool = floori(r.fe) == 20
	clicar(vila,fogo)
	ok = ok and magia.escolha == "" and vila.construcao.aviso.text.contains("Falta")
	# U1: sem fé, o botão fica desativado e a dica aparece com o cursor em cima dele.
	vila.construcao.aviso.text = ""
	mover(vila, fogo, 0)
	var dica: bool = barra.get_node("Fogo").disabled and vila.construcao.aviso.text.contains("Falta fé: 20")
	mover(vila, Vector2(720, 405), 0)
	dica = dica and vila.construcao.aviso.text == ""
	print("Dica de falta de fé ", dica)
	ok = ok and dica
	var m = r.moradores[0]
	m.esperar()
	# Fora do templo: 0,24 da reza e a fé parada dos três.
	m.alvo = Vector3.ZERO
	m.estado = "rezar"
	m.tempo = 10
	r.fe = 0
	r.atualizar(1)
	ok = ok and is_equal_approx(r.fe,0.265)
	r.fe = 80
	clicar(vila,chuva)
	vila.cancelar()
	ok = ok and magia.escolha == "" and r.fe == 80
	var alvo := Vector2(720,405)
	mover(vila,alvo)
	var solo = vila.terreno()
	var arvore = vila.get_node("Arvore14")
	arvore.position = solo
	clicar(vila,fogo)
	# M6: com o fogo escolhido, a chama aparece na mão; vira bola ao apertar.
	for i in 30:
		vila._physics_process(1.0 / 60)
	r.fe = 80
	var chama: bool = magia.chama_na_mao.visible and magia.chama_na_mao.position.distance_to(vila.mao.ponto) < 0.5
	var emissor: CPUParticles3D = magia.chama_na_mao.get_child(1)
	chama = chama and emissor.mesh is QuadMesh and emissor.mesh.material.albedo_texture.get_image().get_pixel(0,0).a == 0
	chama = chama and vila.mao.mao.global_basis.y.normalized().y < -0.9 and vila.mao.curvas.w < 0.6
	botao(vila,alvo,MOUSE_BUTTON_LEFT,true)
	ok = ok and magia.bola != null and vila.segurado == magia.bola and r.fe == 80
	vila._physics_process(1.0 / 60)
	r.fe = 80
	chama = chama and not magia.chama_na_mao.visible
	var bola_lancada = magia.bola
	botao(vila,alvo,MOUSE_BUTTON_LEFT,false)
	chama = chama and r.fe == 40 and bola_lancada in vila.voos and bola_lancada.has_node("Rastro")
	var filhos: int = vila.get_child_count()
	for i in 25:
		vila.atualizar_voos(0.02)
	chama = chama and vila.get_child_count() >= filhos + 2
	print("Chama na mão, rastro e explosão ", chama)
	ok = ok and chama
	ok = ok and vila.voos.is_empty() and arvore in magia.incendios and vila.deus.alinhamento == -30
	ok = ok and m.estado in ["em_chamas","olhar"]
	clicar(vila,chuva)
	ok = ok and r.fe == 40 and magia.escolha == "Chuva"
	clicar(vila,alvo)
	ok = ok and r.fe == 0 and magia.chuvas.size() == 1 and vila.deus.alinhamento == -30
	for i in 10:
		magia.atualizar(0.1)
	# 4B.1: apagou o fogo, então a chuva ajudou, uma vez só.
	ok = ok and arvore not in magia.incendios and arvore in r.reservas and vila.deus.alinhamento == 0
	var campo = vila.solo_em(Vector3(40,0,75))
	magia.chover(campo)
	var chuva_campo: Dictionary = magia.chuvas.back()
	var vapor = chuva_campo.vapor
	var base: Sprite3D = vapor.flocos.front()
	var topo: Sprite3D = vapor.flocos.back()
	ok = ok and base.modulate.a == 0 and base.texture == magia.chuvas.front().vapor.flocos.front().texture
	var imagem := base.texture.get_image()
	ok = ok and imagem.get_pixel(0, 0).a == 0 and imagem.get_pixel(64, 64).a > 0.9
	var gotas: CPUParticles3D = chuva_campo.gotas
	ok = ok and gotas.mesh is QuadMesh and gotas.mesh.material.albedo_texture != null
	ok = ok and gotas.emission_points.size() == gotas.amount and not chuva_campo.respingos.emission_points.is_empty()
	for ponto in gotas.emission_points:
		ok = ok and ponto.length() <= 8.0
	var antes = r.reservas.size()
	var inicio := base.position
	for i in 120:
		magia.atualizar(0.1)
		if i == 2:
			ok = ok and base.modulate.a > 0 and base.modulate.a < 0.9 and not gotas.emitting
		if i == 19:
			ok = ok and base.modulate.a > 0.9 and base.position != inicio and gotas.emitting
			ok = ok and base.position.y < topo.position.y and base.modulate.v < topo.modulate.v
			ok = ok and gotas.get_parent() == chuva_campo.nuvem and chuva_campo.respingos.emitting
		if i == 86:
			ok = ok and base.modulate.a > 0 and base.modulate.a < 0.5 and not gotas.emitting
	ok = ok and chuva_campo.nuvem.is_queued_for_deletion()
	ok = ok and magia.chuvas.is_empty() and r.reservas.size() > antes and chuva_campo.limite in [4,5] and chuva_campo.total <= chuva_campo.limite
	magia.explodir(solo)
	for i in 50:
		magia.atualizar(0.1)
	ok = ok and arvore not in vila.caixas and arvore not in r.reservas
	var saldo = vila.deus.alinhamento
	magia.explodir(Vector3.ZERO)
	ok = ok and vila.deus.alinhamento == saldo
	r.fe = 40
	clicar(vila,fogo)
	botao(vila,alvo,MOUSE_BUTTON_LEFT,true)
	var bola = magia.bola
	vila.tempo += 0.08
	botao(vila,alvo + Vector2(100,0),MOUSE_BUTTON_LEFT,false)
	ok = ok and bola in vila.voos and vila.voos[bola].y > 7 and r.fe == 0
	for i in 240:
		vila.atualizar_voos(0.02)
	ok = ok and vila.voos.is_empty()
	print("Fé, templo, Chuva e Fogo ",ok)
	return ok

func fora_dos_lotes(vila) -> bool:
	var p = vila.rotinas.plano(vila.tutu.corpo.position)
	for i in vila.fixos.size():
		if i != vila.indice_tutu and vila.fixos[i].grow(1.0 * Escala.TUTU).has_point(p):
			push_error("Tutu entrou no lote %s em %s" % [vila.fixos[i], p])
			return false
	return true

func testar_tutu(vila) -> bool:
	var t = vila.tutu
	var r = vila.rotinas
	var a = t.animacao
	var cauda: Vector3 = a.ponta.position
	t.atualizar(0.1, null)
	var anima: bool = not a.ponta.position.is_equal_approx(cauda) and absf(a.bracos[0].rotation.z) < 0.4
	a.atualizar(0.2, 3.2, false)
	anima = anima and absf(a.pernas[0].rotation.x) > 0.3
	anima = anima and a.pernas[0].rotation.x * a.pernas[1].rotation.x < 0
	anima = anima and a.bracos[0].rotation.x * a.pernas[0].rotation.x < 0
	a.atualizar(0.2, 0, false)
	vila.vista(3)
	clicar(vila, vila.camera.unproject_position(t.corpo.position + Vector3.UP*2))
	var ok: bool = t.menu.visible and vila.segurado == null and vila.ancora == null
	var menu_inicial: Rect2 = t.menu.get_global_rect()
	var centro: Vector3 = t.corpo.to_global(vila.limites_tutu.get_center())
	var tela: Rect2 = t.menu.get_viewport_rect()
	var camera: Camera3D = vila.camera
	var ponto := camera.unproject_position(centro)
	ok = ok and absf(menu_inicial.get_center().x - ponto.x) <= 1 and menu_inicial.end.y < ponto.y
	var origem: Vector3 = t.corpo.position
	var seguir: float = t.seguir
	t.seguir = 8
	t.atualizar(0.4, origem + Vector3.RIGHT * 10)
	ok = ok and t.corpo.position == origem and t.seguir == 8
	t.seguir = seguir
	var anterior := camera.position
	var borda := Vector2(tela.end.x - 2, 2)
	camera.position += centro - camera.project_position(borda, -camera.to_local(centro).z)
	t.atualizar(0.01, null)
	ok = ok and t.menu.get_global_rect() == menu_inicial
	t.posicionar_menu()
	var canto: Rect2 = t.menu.get_global_rect()
	ok = ok and t.menu.visible and tela.encloses(canto) and canto.position.y > borda.y
	ok = ok and absf(canto.end.x - tela.end.x + 8) <= 1
	camera.position = anterior
	t.atualizar(0.01, null)
	t.menu.get_child(0).pressed.emit()
	a.atualizar(0.45, 0, false)
	anima = anima and a.tronco.position.y > 0.4 and a.boca.scale.y > 1
	ok = ok and not t.menu.visible and is_equal_approx(t.bondade,0.06) and is_equal_approx(t.barra.value,0.15)
	t.menu.get_child(1).pressed.emit()
	a.atualizar(0.45, 0, false)
	anima = anima and a.tronco.scale.y < 0.9 and a.cabeca.rotation.x > 0.2
	ok = ok and is_zero_approx(t.bondade) and is_equal_approx(t.barra.value,-0.05)
	print("Menu e ensino ",ok)
	t.corpo.position = vila.solo_em(Vector3(-9,0,15))
	t.menu.get_child(2).pressed.emit()
	t.atualizar_painel()
	ok = ok and t.estado.visible and t.estado.text.contains("Seguindo") and not t.estado.text.contains("%")
	var alvo = vila.solo_em(Vector3(9,0,20))
	var correu := false
	for i in 181:
		t.atualizar(0.1, alvo)
		correu = correu or absf(a.pernas[0].rotation.x) > 0.55
		if not fora_dos_lotes(vila):
			return false
	ok = ok and t.seguir == 0 and t.corpo.position.distance_to(alvo) < 4
	ok = ok and not t.estado.visible and not t.barra.show_percentage
	print("Seguir e desviar ",ok," ",t.corpo.position)
	t.buscar()
	if not t.arvore:
		return false
	var fonte = t.arvore
	var inicial = r.estoque.madeira
	# Soltura parada em rua de terra e no piso da praça, fora do depósito.
	var reserva = r.reservas[fonte]
	# Item 1: no mapa novo, a rua de pedra fora da praça e um ponto livre da praça menor.
	var lugares: Array = [vila.construcao.cidade(25,0), vila.construcao.cidade(8,-10)] if vila.mapa >= 2 else [vila.construcao.cidade(0,21), vila.construcao.cidade(9,6)]
	for q in lugares:
		vila.pousar(fonte, vila.solo_em(Vector3(q.x,0,q.y)), Vector3.ZERO)
		ok = ok and t.disponivel(fonte) and absf(fonte.rotation.z) > 1 and r.reservas[fonte] == reserva
	t.buscar()
	ok = ok and t.arvore == fonte and r.estoque.madeira == inicial
	print("Árvore deitada na rua e na praça, escolhida pelo Tutu ", ok)
	var ergueu := false
	var levou := false
	for i in 500:
		t.atualizar(0.1,null)
		if not fora_dos_lotes(vila):
			return false
		if t.carga:
			levou = true
			ergueu = ergueu or (a.bracos[0].rotation.x < -2 and a.bracos[1].rotation.x < -2)
			ok = ok and r.estoque.madeira == inicial and t.carga == fonte
		if t.recente > 0:
			break
	ok = ok and levou and t.recente == 14 and fonte not in vila.caixas and fonte not in r.reservas
	ok = ok and r.estoque.madeira == inicial + 4
	print("Entrega ",ok," ",t.corpo.position)
	t.ensinar(true)
	var mao = vila.mao
	mao.atualizar(vila,null,0.15)
	ok = ok and mao.carinho and mao.gesto > 0 and mao.mao.visible
	# 0,02 da entrega que ele fez sozinho e 0,3 do carinho logo depois.
	ok = ok and is_equal_approx(t.bondade,0.32) and is_equal_approx(t.chance(),0.692)
	t.ensinar(false)
	mao.atualizar(vila,null,0.5)
	ok = ok and not mao.carinho and mao.gesto == 0
	ok = ok and is_equal_approx(t.bondade,0.26)
	t.recente = 14
	t.ensinar(false)
	ok = ok and is_equal_approx(t.bondade,-0.04)
	t.recente = 1
	t.atualizar(1.1,null)
	t.ensinar(true)
	ok = ok and is_equal_approx(t.bondade,0.02)
	t.buscar()
	if not t.arvore:
		return false
	var segunda = t.arvore
	vila.segurado = segunda
	t.atualizar(0.1,null)
	ok = ok and t.arvore == null and t.carga == null
	vila.segurado = null
	t.arvore = segunda
	segunda.position = t.corpo.position
	t.atualizar(0.1,null)
	t.chamar_tutu()
	ok = ok and segunda in vila.voos and t.carga == null and r.estoque.madeira == inicial + 4
	vila.deus.mudar(10500)
	t.atualizar_painel()
	ok = ok and t.barra.value == 100 and vila.deus.alinhamento == 10000
	vila.deus.mudar(-20500)
	t.atualizar_painel()
	ok = ok and t.barra.value == -100 and vila.deus.alinhamento == -10000
	print("Aprendizado, interrupção e alinhamento ",ok)
	t.corpo.position = vila.solo_em(Vector3(-9,0,15))
	t.chamar_tutu()
	t.atualizar(0.05, alvo)
	# A rota é suavizada (R6): o obstáculo vai 5 m adiante nela, não no 6º ponto da grade.
	var obra := Rect2(r.ponto_adiante(t.caminho, r.plano(t.corpo.position), 5.0)-Vector2.ONE, Vector2(2,2))
	vila.fixos.append(obra)
	r.bloquear(obra)
	ok = ok and t.caminho.is_empty()
	for i in 180:
		t.atualizar(0.1, alvo + Vector3.RIGHT * sin(i*0.2)*2)
		if not fora_dos_lotes(vila):
			return false
	ok = ok and t.corpo.position.distance_to(alvo) < 5.5
	print("Obra nova e mão em movimento ",ok)
	var entregou := false
	for i in 1800:
		t.atualizar(0.1,null)
		r.atualizar(0.1)
		entregou = entregou or t.recente > 0
		vila.atualizar_voos(0.1)
		if not fora_dos_lotes(vila):
			return false
	ok = ok and entregou
	print("180 s de passeio e coleta com aldeões ",ok)
	t.chamar_tutu()
	t.corpo.position = vila.solo_em(Vector3(-9,0,15))
	for n in r.reservas:
		if t.disponivel(n):
			vila.pousar(n, t.corpo.position, Vector3.ZERO)
			break
	t.atualizar(0.35, null)
	anima = anima and correu and ergueu and a.gesto == "comer"
	anima = anima and a.tronco.position.y > 0.8 and a.boca.scale.y > 1.5
	t.atualizar(1.5, null)
	anima = anima and a.gesto == "" and is_zero_approx(a.pernas[0].rotation.x)
	print("Animações do Tutu ", anima)
	return ok and anima

func abrir_partida(caminho: String, teste_madeira := false):
	var jogo = preload("res://partida.tscn").instantiate()
	jogo.teste_madeira = teste_madeira
	jogo.caminho = caminho
	root.add_child(jogo)
	for i in 10:
		await physics_frame
		if jogo.carregado:
			break
	return jogo

func testar_revisao() -> bool:
	var caminho := "user://revisao-%d.save" % Time.get_ticks_usec()
	var jogo = await abrir_partida(caminho)
	jogo.comecar()
	var v = jogo.vila
	var r = v.rotinas
	r.preparar_mapa()
	v.som.button_pressed = true
	v.som.tocar("girar")
	var mudo: bool = v.som.sons.is_empty()
	v.som.button_pressed = false
	v.som.tocar("girar")
	var deposito = v.get_node("Deposito").position
	var arvores = r.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("pedra.glb"))
	var pedras = r.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("pedra.glb"))
	v.destacar(arvores[0])
	var parte = arvores[0].find_children("*","MeshInstance3D")[0]
	var aceso: bool = parte.material_overlay == v.brilho
	v.destacar(null)
	v.pousar(pedras[0],deposito,Vector3.ZERO)
	for i in 4:
		v.pousar(arvores[i],deposito,Vector3.ZERO)
	var ok: bool = mudo and v.som.sons.has("girar") and aceso and parte.material_overlay == null
	ok = ok and r.estoque == {"madeira":20,"pedra":5} and r.fe == 20 and v.objetivos().contains("4/5")
	v.pousar(arvores[4],deposito,Vector3.ZERO)
	ok = ok and r.fe == 30 and v.lume == 1 and v.deus.alinhamento == 160
	var terra = v.solo_em(Vector3(40,0,75))
	v.pousar(arvores[5],terra,Vector3(20,-16,0))
	ok = ok and absf(arvores[5].rotation.z) > 1
	v.pousar(arvores[5],terra,Vector3.ZERO)
	ok = ok and is_zero_approx(arvores[5].rotation.z)
	var pessoa = r.moradores[0].corpo
	pessoa.position = Vector3(800,1,800)
	v.voos[pessoa] = Vector3(20,-15,0)
	v.atualizar_voos(0.1)
	ok = ok and pessoa.get_node("AnimationPlayer").current_animation == "Man_Death"
	ok = ok and r.moradores.size() == 15 and v.brasa == 1 and r.fe == 40 and v.deus.alinhamento == 160 - 80 - 60
	v.tutu.ensinar(false)
	var m = r.moradores[0]
	# Item 27: a pedrada vem da colisão no voo; aqui, uma forte direto.
	v.impacto_de_pedra(m, Vector3(15,-20,0), 0.6)
	ok = ok and m.estado == "caido" and v.brasa == 3 and r.fe == 60
	m.corpo.position = v.tutu.corpo.position
	m.estado = "livre"
	v.tutu.escolher_vitima()
	ok = ok and v.tutu.vitima == m.corpo
	v.tutu.atualizar(0.1,null)
	ok = ok and v.tutu.carga == m.corpo
	v.tutu.atualizar(1.31,null)
	ok = ok and m.corpo in v.voos and v.tutu.arremessou
	v.tutu.ensinar(true)
	ok = ok and is_equal_approx(v.tutu.bondade,-0.38)
	var variante: int = m.corpo.get_meta("variante")
	v.oficios.dar(v.rotinas.moradores[0], "lenhador")
	jogo.salvar()
	jogo.free()
	jogo = await abrir_partida(caminho)
	v = jogo.vila
	ok = ok and v.rotinas.moradores[0].corpo.get_meta("variante") == variante
	ok = ok and v.rotinas.moradores.size() == 15 and v.rotinas.moradores[0].oficio == "lenhador"
	ok = ok and v.lume == 1 and v.brasa == 3 and v.rotinas.fe == 60
	for evento in ["Casa","Carinho","Chuva","Ajudar","Santuário","Vila","Fogo","Totem","Arremessar"]:
		v.missao(evento)
	v.missao("Vila")
	ok = ok and v.lume == 7 and v.brasa == 6 and v.rotinas.fe == 150
	var antigo = jogo.Arquivo.ler(caminho)
	antigo.erase("missoes")
	antigo.erase("arremessou")
	antigo.cidades[0].pessoas.resize(3)
	for morador in antigo.cidades[0].pessoas:
		morador.erase("tipo")
		morador.erase("oficio")
		morador.erase("segurando")
	ok = ok and jogo.Arquivo.gravar(caminho,antigo)
	jogo.free()
	jogo = await abrir_partida(caminho)
	ok = ok and jogo.vila.rotinas.moradores.size() == 3 and jogo.vila.lume == 0 and jogo.vila.brasa == 0
	jogo.free()
	DirAccess.remove_absolute(caminho)
	print("Depósito, mar, missões, impacto, arremesso do Tutu e recarga ",ok)
	return ok

func testar_hud(jogo) -> bool:
	var v = jogo.vila
	var c = v.construcao
	var original := root.size
	var ok: bool = jogo.meta.visible and not jogo.erro.visible
	c.selecionar("Casa")
	# U2: pior caso de cada caixa (números grandes, Tutu dizendo o que faz, aviso longo).
	v.rotinas.estoque = {"madeira": 999, "pedra": 999}
	v.rotinas.fe = 999
	v.deus.alinhamento = -9990
	v.rotinas.atualizar_painel()
	v.tutu.seguir = 18.0
	for tamanho in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(1280, 960)]:
		root.size = tamanho
		v.som.button_pressed = tamanho.x == 960
		await physics_frame
		await process_frame
		await process_frame
		var tela := root.get_visible_rect()
		var areas: Array[Rect2] = []
		for elemento in [v.rotinas.painel, v.rotinas.deus, v.get_node("Topo"), jogo.meta, jogo.atalhos,
				v.tutu.cartao, c.aviso, v.get_node("BarraPrincipal"), v.find_child("Controles", true, false)]:
			var area: Rect2 = elemento.get_global_rect()
			ok = ok and (elemento != v.tutu.cartao or v.tutu.estado.visible)
			ok = ok and elemento.is_visible_in_tree() and tela.encloses(area) and area.has_area()
			for outra in areas:
				ok = ok and not area.intersects(outra)
			areas.append(area)
		c.aviso.text = tr("AVISO_FOGO") + "   •   " + tr("ESC_CANCELA")
		print("HUD ", tamanho, " ", ok)
		for b in c.barra.get_children():
			ok = ok and b.text.contains("\n") and b.button_pressed == (b.name == "Construir")
			ok = ok and b.size.y >= 60 and b.mouse_filter == Control.MOUSE_FILTER_IGNORE
		# 3C.1: o menu aberto fica acima da barra principal, com ~30% da altura, dentro da tela.
		c.catalogo.abrir()
		await process_frame
		var painel: Rect2 = c.catalogo.painel.get_global_rect()
		var tela_painel := root.get_visible_rect()
		ok = ok and tela_painel.encloses(painel) and not painel.intersects(v.get_node("BarraPrincipal").get_global_rect())
		ok = ok and absf(painel.size.y / tela_painel.size.y - 0.3) < 0.02 and not v.tutu.cartao.visible
		print("Menu de construções na tela ", tamanho, " ", ok)
		c.catalogo.fechar()
		c.selecionar("Casa")
	c.cancelar()
	v.tutu.seguir = 0.0
	v.rotinas.estoque = {"madeira": 4, "pedra": 2}
	v.rotinas.fe = 20
	v.deus.alinhamento = 0
	root.size = original
	await physics_frame
	# O botão Menu abre o menu de pausa.
	v.get_node("Topo/Menu").pressed.emit()
	var menu_abriu: bool = jogo.menu.visible
	jogo.menu.fechar()
	return ok and menu_abriu and not c.barra.get_node("Construir").button_pressed

# Pedaços da ilha onde a grama pode crescer.
func area_de_grama(vila) -> int:
	return vila.paisagem.mascara.get_data().count(255)

func testar_porta() -> bool:
	var caminho := "user://porta-%d.save" % Time.get_ticks_usec()
	var jogo = await abrir_partida(caminho)
	jogo.comecar()
	var v = jogo.vila
	var r = v.rotinas
	var c = v.construcao
	r.preparar_mapa()
	r.estoque.madeira = 6
	c.selecionar("Casa")
	c.girar(1)
	for u in range(-42,43,7):
		for z in range(-28,30,7):
			var q = c.cidade(u,z)
			c.atualizar(v.solo_em(Vector3(q.x,0,q.y)))
			if c.valido:
				break
		if c.valido:
			break
	if not c.valido:
		jogo.free()
		return false
	c.confirmar()
	abastecer(c,c.obras.back())
	c.trabalhar(c.obras.back(),c.obras.back().total)
	# 4B: a casa nova não traz gente; põe um adulto nela, entrando pela porta.
	var m = r.nascer(c.historico.back().modelo)
	m.corpo.position = r.frente_da_casa(m)
	r.atravessar_porta(m, true)
	var ok: bool = m.estado == "entrar" and m.corpo.visible and m.casa.get_parent() == c.historico.back().modelo
	var porta: Vector2 = r.plano(m.casa.global_position)
	var distancia: float = r.plano(m.corpo.position).distance_to(porta)
	r.atualizar(0.1)
	ok = ok and r.plano(m.corpo.position).distance_to(porta) < distancia
	# Escala B: aldeão mais lento, mais passos de rotina.
	for i in 60:
		if not m.corpo.visible:
			break
		r.atualizar(0.1)
	ok = ok and m.estado == "em_casa" and not m.corpo.visible and r.plano(m.corpo.position).distance_to(porta) < 0.01
	var tempo: float = m.tempo
	jogo.salvar()
	jogo.free()
	jogo = await abrir_partida(caminho)
	jogo.comecar()
	v = jogo.vila
	r = v.rotinas
	m = r.moradores.back()
	ok = ok and r.moradores.size() == 17 and not m.corpo.visible and is_equal_approx(m.tempo,tempo)
	r.assustar(porta)
	ok = ok and m.estado == "em_casa"
	# R3: só sai com destino. Com carga para entregar, sai pela porta e vai ao depósito.
	m.carga = 1
	m.tempo = 0
	var saiu := false
	for i in 150:
		r.atualizar(0.1)
		if m.estado == "sair" and m.corpo.visible:
			saiu = true
	ok = ok and saiu and m.corpo.visible and m.estado not in ["sair","em_casa","entrar","espera"]
	m.esperar()
	ok = ok and r.ir(m,r.frente_da_casa(m),"voltar")
	for i in 500:
		r.atualizar(0.1)
		if not m.corpo.visible:
			break
	ok = ok and m.estado == "em_casa" and not m.corpo.visible
	jogo.free()
	DirAccess.remove_absolute(caminho)
	print("Entrada, save, saída e retorno pela porta de casa ", ok)
	return ok

func testar_partida() -> bool:
	var caminho := "user://teste-%d.save" % Time.get_ticks_usec()
	var teste = await abrir_partida(caminho,true)
	teste.jogar.pressed.emit()
	var isolado: bool = teste.caminho != caminho and teste.vila.rotinas.estoque == {"madeira":999,"pedra":2}
	teste.vila.rotinas.estoque.madeira -= 10
	teste.salvar()
	teste.free()
	teste = await abrir_partida(caminho,true)
	isolado = isolado and teste.jogar.text == "Continuar" and teste.vila.rotinas.estoque.madeira == 989
	DirAccess.remove_absolute(teste.caminho)
	teste.free()
	print("Madeira de teste e recarga separada ",isolado)
	var jogo = await abrir_partida(caminho)
	var v = jogo.vila
	var ok: bool = isolado and jogo.tela.visible and jogo.credito.text.contains("Quaternius (CC0)")
	await process_frame
	await process_frame
	# R12: menu inicial enxuto. Sem save: Novo jogo, Carregar (sem nada para carregar), Opções e Sair.
	ok = ok and jogo.titulo.text == "God’s Hand" and not jogo.resumo.visible
	ok = ok and jogo.jogar.text == "Novo jogo" and not jogo.zerar.visible
	ok = ok and [jogo.carregar_botao, jogo.opcoes_botao, jogo.sair_botao].all(func(b): return b.is_visible_in_tree())
	ok = ok and jogo.carregar_botao.disabled and jogo.sair_botao.text == "Sair"
	ok = ok and jogo.jogar.has_focus() and jogo.credito.is_visible_in_tree()
	ok = ok and jogo.titulo.get_theme_font_size("font_size") > jogo.credito.get_theme_font_size("font_size")
	ok = ok and jogo.jogar.get_global_rect().end.y < jogo.sair_botao.global_position.y
	ok = ok and jogo.painel_inicial.get_global_rect().end.y < jogo.credito.global_position.y
	ok = ok and jogo.credito.get_global_rect().end.y > jogo.tela.size.y - 40
	# Opções abre a página do menu de pausa; Voltar (ou Esc) traz de volta a tela inicial.
	jogo.opcoes_botao.pressed.emit()
	ok = ok and jogo.menu.visible and jogo.menu.pagina == "opcoes" and not jogo.painel_inicial.visible
	jogo.menu.voltar()
	ok = ok and not jogo.menu.visible and jogo.painel_inicial.visible and jogo.tela.visible and not jogo.iniciado
	jogo._physics_process(0.1)
	var camera_inicial: Transform3D = v.camera.transform
	var pedestre: Vector3 = jogo.passeio[0].position
	jogo._physics_process(0.5)
	ok = ok and jogo.tela.color.a < 0.5 and camera_inicial != v.camera.transform and pedestre != jogo.passeio[0].position
	print("Abertura, foco e crédito ", ok)
	jogo.salvar()
	ok = ok and not FileAccess.file_exists(caminho) and v.tempo == 0
	jogo.jogar.pressed.emit()
	ok = ok and jogo.passeio.is_empty()
	v.rotinas.preparar_mapa()
	ok = ok and v.rotinas.moradores.size() == 16 and v.rotinas.estoque == {"madeira":4,"pedra":2}
	print("Início com 16 aldeões e estoque web ",ok)
	ok = await testar_hud(jogo) and ok
	var grama_inicial := area_de_grama(v)
	ok = testar_obras(v) and ok
	ok = testar_copiar_com_aldeao(v) and ok
	var grama_final := area_de_grama(v)
	print("Grama antes e depois da estrada ", grama_inicial, " ", grama_final)
	ok = ok and grama_final < grama_inicial
	if v.construcao.obras.is_empty():
		return false
	abastecer(v.construcao,v.construcao.obras[0])
	v.construcao.trabalhar(v.construcao.obras[0], v.construcao.obras[0].total*0.5)
	v.rotinas.estoque.madeira = 42
	v.rotinas.moradores[0].carga = 2
	v.tutu.bondade = 0.35
	v.giro = 1.23
	v.rotinas.fe = 77.5
	var fonte = v.rotinas.reservas.keys()[0]
	var tronco = v.rotinas.reservas.keys().filter(func(n): return n != fonte and v.tutu.disponivel(n))[0]
	# Item 1: no mapa novo, a rua de pedra fora da praça.
	var rua = v.construcao.cidade(25,0) if v.mapa >= 2 else v.construcao.cidade(0,21)
	# A soltura é na rua. Se houver alguém ali, o tronco pode parar na grama.
	ok = ok and v.construcao.ligado(rua)
	v.pousar(tronco, v.solo_em(Vector3(rua.x,0,rua.y)), Vector3.ZERO)
	var queda: Vector3 = tronco.position
	ok = ok and v.arvore_deitada(tronco)
	fonte.position.x += 2
	var ponto = fonte.position
	v.rotinas.reservas[fonte] = 7
	v.milagres.chover(ponto)
	v.milagres.chuvas[0].tempo = 5.0
	v.milagres.chuvas[0].total_flores = 27
	v.milagres.chuvas[0].espera_flor = 0.15
	v.milagres.incendiar(fonte,2.5)
	nascer_um(v)
	jogo._physics_process(15)
	ok = ok and FileAccess.file_exists(caminho) and v.rotinas.moradores.size() == 17
	jogo.free()
	jogo = await abrir_partida(caminho)
	v = jogo.vila
	var r = v.rotinas
	var c = v.construcao
	ok = ok and jogo.jogar.text == "Continuar" and r.estoque.madeira == 42 and r.fe == 77.5
	# Com save: Continuar, Novo jogo e Carregar liberado, que mostra o automático.
	ok = ok and jogo.zerar.visible and jogo.zerar.text == "Novo jogo" and not jogo.carregar_botao.disabled
	jogo.carregar_botao.pressed.emit()
	ok = ok and jogo.menu.visible and jogo.menu.pagina == "carregar" and not jogo.menu.primeiro_botao.carregar.disabled
	jogo.menu.voltar()
	ok = ok and not jogo.menu.visible and jogo.painel_inicial.visible
	print("Menu inicial com save ", ok)
	ok = ok and v.giro == 1.23 and v.tutu.bondade == 0.35 and v.deus.alinhamento == -70
	ok = ok and v.milagres.chuvas.size() == 1 and v.milagres.incendios.size() == 1
	ok = ok and v.milagres.chuvas[0].vapor.flocos.front().modulate.a > 0.9
	ok = ok and v.milagres.chuvas[0].total_flores == 27 and is_equal_approx(v.milagres.chuvas[0].espera_flor, 0.15)
	ok = ok and r.moradores.size() == 17 and r.moradores[0].carga == 2 and r.painel.text.contains("17/24")
	ok = ok and r.reservas.keys().any(func(n): return n.position == ponto and r.reservas[n] == 7)
	var preservada: bool = r.reservas.keys().any(func(n): return n.position == queda and absf(n.rotation.z) > 1 and v.tutu.disponivel(n))
	print("Árvore deitada na mesma posição após recarga ", preservada)
	ok = ok and preservada
	ok = ok and c.obras.size() == 1 and c.obras[0].feito == c.obras[0].total*0.5 and c.vias.back().pronta
	# 3B: o celeiro inicial também é um prédio pronto.
	ok = ok and c.prontos.size() == 12 and c.historico.all(func(o): return o.modelo.is_visible_in_tree())
	ok = ok and area_de_grama(v) == grama_final
	var barra: ProgressBar = c.obras[0].placa
	ok = ok and not barra.show_percentage and is_equal_approx(barra.ratio, 0.5)
	ok = ok and barra.mouse_filter == Control.MOUSE_FILTER_IGNORE and barra.get_node("FaltaMadeira").text == tr("OBRA_PAREDES")
	print("Partida restaurada com a grama das obras fora e barra da casa ",ok)
	await process_frame
	await process_frame
	ok = ok and jogo.zerar.is_visible_in_tree() and jogo.jogar.size.y > jogo.zerar.size.y
	ok = ok and jogo.jogar.get_global_rect().end.y < jogo.zerar.global_position.y
	jogo.zerar.pressed.emit()
	ok = ok and jogo.zerar.text == "Confirmar e apagar partida"
	ok = ok and FileAccess.file_exists(caminho)
	jogo.jogar.pressed.emit()
	for i in 7:
		nascer_um(v)
		jogo._physics_process(0.1)
	ok = ok and r.moradores.size() == 24 and jogo.nivel == 0
	# 4B: a casa pronta só abre as vagas; quem faz a Vila é o bebê seguinte.
	c.trabalhar(c.obras[0],c.obras[0].total-c.obras[0].feito)
	jogo.atualizar_hud()
	ok = ok and jogo.nivel == 0 and r.moradores.size() == 24
	nascer_um(v)
	jogo._physics_process(0.1)
	ok = ok and jogo.nivel == 1 and r.fe == 107.5
	# Completar 14 casas por meio dos lotes válidos da ilha.
	r.estoque.madeira = 30
	for u in range(-42,43,7):
		for z in range(-28,30,7):
			if r.estoque.madeira == 0:
				break
			var q = c.cidade(u,z)
			var solo = v.solo_em(Vector3(q.x,0,q.y))
			c.selecionar("Casa")
			c.atualizar(solo)
			if c.valido:
				c.confirmar()
				abastecer(c,c.obras.back())
				c.trabalhar(c.obras.back(),c.obras.back().total)
			else:
				c.cancelar()
	ok = ok and r.estoque.madeira == 0 and r.moradores.size() == 25
	for i in 15:
		nascer_um(v)
		jogo._physics_process(0.1)
	# Na pausa o tempo não anda, mas o HUD continua mostrando o que o jogador faz.
	var fe_antes: float = r.fe
	r.fe = 777
	jogo.tela.hide()
	for i in 15:
		jogo._physics_process(0.0)
	ok = ok and r.fe_texto.text.contains("777")
	r.fe = fe_antes
	jogo.tela.show()
	ok = ok and r.painel.text.contains("40/42")
	ok = ok and jogo.nivel == 2 and jogo.tela.visible and jogo.titulo.text.contains("Cidade") and not (jogo.resumo.text.contains("%d") or jogo.resumo.text.contains("%s"))
	# U1: o título da vitória cabe numa linha no painel.
	await process_frame
	ok = ok and jogo.titulo.get_line_count() == 1 and jogo.titulo.get_minimum_size().x <= jogo.titulo.size.x + 0.5
	jogo.jogar.pressed.emit()
	jogo.atualizar_hud()
	ok = ok and not jogo.tela.visible and r.fe == 137.5 and jogo.erro.text == ""
	jogo.free()
	jogo = await abrir_partida(caminho)
	ok = ok and jogo.nivel == 2 and jogo.vila.rotinas.fe == 137.5 and jogo.vila.rotinas.painel.text.contains("40/42")
	ok = ok and jogo.jogar.text == "Continuar"
	jogo.free()
	var truncado := FileAccess.open(caminho, FileAccess.WRITE)
	truncado.store_string("incompleto")
	truncado.close()
	jogo = await abrir_partida(caminho)
	ok = ok and jogo.jogar.text == "Novo jogo" and not jogo.zerar.visible and jogo.resumo.visible
	jogo.free()
	DirAccess.remove_absolute(caminho)
	print("População, Vila, Cidade e bônus único ",ok)
	return ok


func triangulos(malha: Mesh, superficie: int) -> Array:
	var dados := malha.surface_get_arrays(superficie)
	var v: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
	var lista := []
	for t in range(0, indices.size(), 3):
		var a := v[indices[t]]
		var b := v[indices[t+1]]
		var c := v[indices[t+2]]
		var n := (c-a).cross(b-a)
		if n.length() > 1e-6:
			lista.append([a, b, c, n.normalized(), (a+b+c)/3])
	return lista

# Telhas (superfície 1) e madeira (3) no mesmo plano piscavam ao girar a câmera.
func testar_telhados() -> bool:
	var ok := true
	for nome in ["deposito", "casa", "casa_b", "poco"]:
		var cena: Node3D = load("res://modelos/%s.glb" % nome).instantiate()
		var malha: Mesh = (cena.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		var telhas := triangulos(malha, 1)
		var madeira := triangulos(malha, 3)
		var colados := 0
		for t in telhas:
			for m in madeira:
				if t[3].dot(m[3]) < 0.995 or t[4].distance_to(m[4]) > 3:
					continue
				var d: float = (m[4]-t[0]).dot(t[3])
				var p: Vector3 = m[4] - t[3]*d
				var u = Geometry3D.ray_intersects_triangle(p + t[3], -t[3], t[0], t[1], t[2])
				if absf(d) < 0.012 and u != null:
					colados += 1
		ok = ok and colados == 0
		cena.free()
	var vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
	var deposito: MeshInstance3D = vila.get_node("Deposito").find_children("*", "MeshInstance3D", true, false)[0]
	var material := deposito.mesh.surface_get_material(1) as BaseMaterial3D
	ok = ok and material.albedo_texture.get_image().has_mipmaps()
	ok = ok and material.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	vila.free()
	print("Telhados sem faces coladas e texturas com mipmaps ", ok)
	return ok

func trecho(c, a: Vector2, b: Vector2) -> bool:
	c.selecionar("Estrada")
	c.inicio = a
	c.atualizar(c.vila.solo_em(Vector3(b.x, 0, b.y)))
	var ok: bool = c.valido
	c.cancelar()
	return ok

# Estrada não entra na praça nem passa por cima de construções.
# Item 22 (Jean 21 dez): traçado de até 120 m. Passou do limite, a estrada não para em silêncio:
# o resto até a mão fica vermelho e o aviso diz o motivo; o trecho verde continua valendo.
# Mede também quanto custa cada atualização da prévia enquanto o traçado cresce.
func testar_estrada_120(vila) -> bool:
	var c = vila.construcao
	var melhor := []
	for i in 72:
		var rumo := Vector2.RIGHT.rotated(TAU * i / 72)
		for raio in [24.0, 34.0, 44.0]:
			var ini: Vector2 = c.CENTRO + rumo * raio
			if c.na_praca(ini, 2.0) or vila.solo_em(Vector3(ini.x, 0, ini.y)) == null:
				continue
			var livre := 0.0
			while livre < 140:
				var q := ini + rumo * (livre + 1)
				var solo = vila.solo_em(Vector3(q.x, 0, q.y))
				if solo == null or solo.y < 1.5 or c.na_praca(q, 2.0):
					break
				livre += 1
			if melhor.is_empty() or livre > melhor[2]:
				melhor = [ini, rumo, livre]
	if melhor.is_empty() or melhor[2] < 125:
		print("Estrada de 120 m: sem lugar com ", melhor[2] if melhor else 0, " m livres false")
		return false
	var ini: Vector2 = melhor[0]
	var rumo: Vector2 = melhor[1]
	var tempos := []
	var ate_60 := []
	c.selecionar("Estrada")
	c.inicio = ini
	c.trilha = PackedVector2Array([ini])
	for p in reta(ini, ini + rumo * 135):
		var t0 := Time.get_ticks_usec()
		c.atualizar(vila.solo_em(Vector3(p.x, 0, p.y)))
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		(tempos if c.comprimento_da_trilha(c.trilha) > 60 else ate_60).append(ms)
	var comprimento: float = c.comprimento_da_trilha(c.trilha)
	var limite: bool = comprimento <= c.MAX_ESTRADA + 0.01 and comprimento > c.MAX_ESTRADA - 1.5
	var vermelho: bool = c.trava != "" and c.cauda.mesh != null and c.aviso.text.contains(c.trava)
	# Voltar a mão para dentro do limite tira o trecho vermelho.
	# A mão volta por cima do próprio traçado até uns 100 m.
	var volta: PackedVector2Array = c.trilha.duplicate()
	for k in range(volta.size() - 1, 99, -1):
		c.atualizar(vila.solo_em(Vector3(volta[k].x, 0, volta[k].y)))
		var meio: Vector2 = volta[k].lerp(volta[k-1], 0.5)
		c.atualizar(vila.solo_em(Vector3(meio.x, 0, meio.y)))
	var recuou: bool = c.trava == "" and c.cauda.mesh == null
	# Ctrl (reta perfeita) também avisa.
	c.modo_forcado = "reta"
	c.atualizar(vila.solo_em(Vector3((ini + rumo * 132).x, 0, (ini + rumo * 132).y)))
	var reta_ok: bool = c.trava != "" and c.cauda.mesh != null and c.comprimento_da_trilha(c.trilha) <= c.MAX_ESTRADA + 0.01
	c.modo_forcado = ""
	c.cancelar()
	var limpo: bool = c.cauda.mesh == null and c.trava == ""
	for lista in [ate_60, tempos]:
		lista.sort()
		var media := 0.0
		for t in lista:
			media += t
		media /= maxf(lista.size(), 1)
		print("Estrada %s: prévia por atualização média %.2f ms, 95%% %.2f ms, pior %.2f ms (%d quadros)" % ["até 60 m" if lista == ate_60 else "de 60 a 120 m", media, lista[int(lista.size() * 0.95)], lista[-1], lista.size()])
	var pior: float = tempos[-1]
	print("Estrada de 120 m: comprimento %.1f, trava %s" % [comprimento, "ok" if vermelho else "faltou"])
	var ok := limite and vermelho and recuou and reta_ok and limpo and pior < 150
	print("Estrada de 120 m com trecho vermelho e motivo ", {limite=limite, vermelho=vermelho, recuou=recuou, reta=reta_ok, limpo=limpo}, " ", ok)
	return ok

func testar_estrada_proibida(vila) -> bool:
	var c = vila.construcao
	vila.rotinas.estoque.madeira = 20
	# Item 1: no mapa novo a rua sul de terra saiu; a estrada sai da rua de pedra, e os pontos em volta
	# da praça encolhem com ela (k).
	var novo: bool = vila.mapa >= 2
	var k: float = Escala.PRACA if novo else 1.0
	var rua: Vector2 = c.cidade(25, 0) if novo else c.cidade(0, 16)
	var fora := trecho(c, rua, c.cidade(25, 9) if novo else c.cidade(9, 16))
	c.selecionar("Estrada")
	c.inicio = c.cidade(-30 * k, -26 * k)
	var meio: Vector2 = c.cidade(-12 * k, -11 * k)
	c.atualizar(vila.solo_em(Vector3(meio.x, 0, meio.y)))
	# A ponta para na borda da praça e liga nela, sem entrar.
	var praca: bool = c.valido and not c.na_praca(c.fim, c.FOLGA_PRACA) and c.ligado(c.fim)
	c.cancelar()
	var borda := trecho(c, c.cidade(-30 * k, -26 * k), c.cidade(-14.5 * k, -12 * k))
	c.selecionar("Estrada")
	c.atualizar(vila.solo_em(Vector3(meio.x, 0, meio.y)))
	# Com o botão Estrada, apontar o meio da praça marca a beira mais perto, de onde a estrada sai (27 dez).
	praca = praca and c.tinta.albedo_color.g > c.tinta.albedo_color.r and c.na_praca(c.fim) and not c.na_praca(c.fim, c.FOLGA_PRACA)
	c.cancelar()
	var casas := 0
	for nome in ["Casa1", "Casa2", "Casa3"]:
		var casa: Node3D = vila.get_node(nome)
		var centro := Vector2(casa.position.x, casa.position.z)
		var a: Vector2 = c.encaixe(centro)
		for r in c.vias:
			var q := Geometry2D.get_closest_point_to_segment(centro, r.a, r.b)
			if centro.distance_to(q) < centro.distance_to(a):
				a = q
		if not trecho(c, a, a + a.direction_to(centro) * (a.distance_to(centro) + 5)):
			casas += 1
	var deposito: Node3D = vila.get_node("Deposito")
	var alvo := Vector2(deposito.position.x, deposito.position.z)
	# Item 22: o trecho verde até antes do armazém vale; o que não pode é chegar nele.
	c.selecionar("Estrada")
	c.inicio = c.cidade(0, 16 * k)
	var alem: Vector2 = alvo + (alvo - c.cidade(0,16 * k)).normalized() * 4
	c.atualizar(vila.solo_em(Vector3(alem.x, 0, alem.y)))
	var sobre_deposito: bool = c.valido and vila.fixos.any(func(f: Rect2): return f.has_point(c.fim) and f.has_point(alvo))
	c.cancelar()
	var ok: bool = fora and praca and borda and casas == 3 and not sobre_deposito
	print("Estrada fora, praça, borda, construções ", [fora, praca, borda, casas, sobre_deposito], " ", ok)
	return ok

# Árvores e pedras só na grama: fora da praça, das ruas e das construções.
func fontes_no_lugar(vila) -> int:
	var erradas := 0
	for objeto in vila.caixas.keys():
		if objeto.scene_file_path.get_file().get_basename() in vila.FONTES:
			if not vila.construcao.lugar_de_arvore(Vector2(objeto.position.x, objeto.position.z)):
				erradas += 1
	return erradas

func testar_arvores(vila) -> bool:
	var c = vila.construcao
	var na_cena := fontes_no_lugar(vila)
	# A ilha começa com 60 árvores (eram 40), todas na grama.
	var arvores: int = vila.caixas.keys().filter(func(o): return o.scene_file_path.get_file().get_basename() in ["arvore", "arvore_b", "pinheiro", "frutifera"]).size()
	var intrusa: Node3D = vila.get_node("Frutifera50")
	var original := intrusa.position
	intrusa.position = vila.solo_em(Vector3(c.CENTRO.x, 0, c.CENTRO.y))
	vila.realocar_fontes()
	var movida: bool = c.lugar_de_arvore(Vector2(intrusa.position.x, intrusa.position.z)) and intrusa.position.distance_to(original) > 0.1
	var brotos := 0
	var errados := 0
	for i in 30:
		var antes: int = vila.milagres.brotos.size()
		var centro: Vector3 = vila.solo_em(Vector3(c.CENTRO.x, 0, c.CENTRO.y)) if i % 2 == 0 else original
		if vila.milagres.brotar(centro):
			brotos += 1
			var nova: Node3D = vila.milagres.brotos.keys().back()
			if vila.milagres.brotos.size() == antes or not c.lugar_de_arvore(Vector2(nova.position.x, nova.position.z)):
				errados += 1
	var ok: bool = na_cena == 0 and movida and brotos > 0 and errados == 0 and arvores == 60
	print("Árvores fora da praça e das ruas ", [na_cena, movida, brotos, errados, arvores], " ", ok)
	return ok

# Perto da rua ou da praça a casa vira a porta para ela. Girar na mão desliga isso até o próximo molde.
func porta(c) -> Vector2:
	var z: Vector3 = c.molde.global_transform.basis.z.normalized()
	return Vector2(z.x, z.z)

func testar_frente_para_rua(vila) -> bool:
	var c = vila.construcao
	vila.rotinas.estoque = {"madeira": 30, "pedra": 10}
	var h: float = c.fichas["Casa"].raio
	var resultados := []
	# Rua: a porta fica de frente e no esquadro com a rua.
	var via: Dictionary = c.vias.filter(func(r): return r.a.distance_to(r.b) > 12)[0]
	var eixo: Vector2 = (via.b - via.a).normalized()
	var meio: Vector2 = (via.a + via.b) / 2
	var na_rua := false
	for lado in [eixo.orthogonal(), -eixo.orthogonal()]:
		var p: Vector2 = meio + lado * (h + via.raio + 1.5) + eixo * 1.3
		c.selecionar("Casa")
		c.atualizar(vila.solo_em(Vector3(p.x, 0, p.y)))
		na_rua = na_rua or porta(c).dot(-lado) > 0.999
		c.cancelar()
	resultados.append(na_rua)
	# Girar na mão vence e o giro automático fica desligado até pegar outro molde.
	var perto: Vector2 = meio + eixo.orthogonal() * (h + via.raio + 1.5)
	var solo = vila.solo_em(Vector3(perto.x, 0, perto.y))
	c.selecionar("Casa")
	c.atualizar(solo)
	var automatico := porta(c)
	c.girar(1)
	c.atualizar(solo)
	resultados.append(absf(porta(c).angle_to(automatico)) > PI/4 - 0.01)
	c.cancelar()
	c.selecionar("Casa")
	c.atualizar(solo)
	resultados.append(porta(c).dot(automatico) > 0.999)
	c.cancelar()
	# Praça: a porta fica virada para a borda mais perto, no esquadro da praça.
	var borda: Vector2 = c.cidade(c.PRACA.end.x + h + 2, 0)
	c.selecionar("Casa")
	c.atualizar(vila.solo_em(Vector3(borda.x, 0, borda.y)))
	resultados.append(porta(c).dot(Vector2(-1, 0).rotated(-0.55)) > 0.999)
	c.cancelar()
	# Longe de rua e praça, segue como antes: virada para o ponto de rua mais perto.
	var longe: Vector2 = c.cidade(60, 40)
	var segue := false
	if c.frente_para_rua(longe, h) == null:
		var rua: Vector2 = c.CENTRO
		var menor := INF
		for r in c.vias:
			var q: Vector2 = Geometry2D.get_closest_point_to_segment(longe, r.a, r.b)
			if longe.distance_to(q) < menor:
				menor = longe.distance_to(q)
				rua = q
		c.selecionar("Casa")
		c.atualizar(vila.solo_em(Vector3(longe.x, 0, longe.y)))
		segue = porta(c).dot((rua - longe).normalized()) > 0.999
		c.cancelar()
	resultados.append(segue)
	var ok: bool = resultados.all(func(x): return x)
	print("Casa de frente para a rua e giro na mão ", resultados, " ", ok)
	return ok

# Desenha o traçado passando o mouse pelos pontos, como o jogador faz depois do primeiro clique.
# Item 1: testes de traçado que precisam de ruas longe da praça usam, no mapa novo, as ruas de terra do
# mapa antigo só como dado (sem malha, sem rede dos aldeões) e as devolvem no fim. O que se testa é o
# traçado e o relevo naqueles lugares, não o mapa.
func emprestar_ruas_de_terra(c) -> Array:
	var lista := []
	if c.vila.mapa < 2:
		return lista
	for r in c.RUAS_DE_TERRA:
		var via := {a=c.cidade(r[0],r[1]), b=c.cidade(r[2],r[3]), raio=r[4]*0.5, pronta=true, terra=true, primeira=r[5], ultima=r[6]}
		c.registrar_via(via)
		lista.append(via)
	return lista

func devolver_ruas(c, lista: Array) -> void:
	for via in lista:
		c.vias.erase(via)
		c.indexar_via(via, true)

func testar_inclinacao(vila) -> bool:
	var c = vila.construcao
	var emprestadas := emprestar_ruas_de_terra(c)
	var limite := tan(deg_to_rad(25.0))
	var ok: bool = not c.inclinado(limite, 1.0) and not c.inclinado(-limite, 1.0)
	ok = ok and c.inclinado(limite + 0.001, 1.0) and c.inclinado(-limite - 0.001, 1.0)
	# A saída leste de Ávora tem um trecho suave antes da subida.
	var a: Vector2 = c.cidade(46, 0)
	var b := a + Vector2.UP * 24
	var obras = c.obras.size()
	var madeira = vila.rotinas.estoque.madeira
	for inicio in [a, b]:
		var destino: Vector2 = b if inicio == a else a
		# Use a mesma reta nos dois sentidos, sem o encaixe automático em outra rua.
		c.selecionar("Estrada")
		c.inicio = inicio
		c.trilha = PackedVector2Array([inicio, destino])
		c.atualizar(vila.solo_em(Vector3(destino.x, 0, destino.y)))
		c.confirmar()
		ok = ok and not c.valido and c.obras.size() == obras and vila.rotinas.estoque.madeira == madeira
		ok = ok and c.aviso.text.contains("Terreno muito inclinado") and c.ruim.mesh != null
		if c.ruim.mesh != null:
			var trecho: AABB = c.ruim.mesh.get_aabb()
			ok = ok and trecho.end.z < a.y - 10 and c.tinta.albedo_color.g > c.tinta.albedo_color.r
		c.cancelar()
	tracar(c, a, [a + Vector2.UP * 10])
	ok = ok and c.valido and c.ruim.mesh == null
	c.cancelar()
	# Na encosta, o eixo passa, mas as bordas têm mais de 2 m de desnível.
	var lateral := Vector2(42,-20)
	tracar(c, lateral, [lateral + Vector2.RIGHT * 7])
	ok = ok and not c.valido and c.motivo == "Terreno muito inclinado" and c.ruim.mesh != null
	c.cancelar()
	devolver_ruas(c, emprestadas)
	print("Limite de 25°, subida, descida, trecho suave e encosta lateral ", ok)
	return ok

func tracar(c, inicio: Vector2, pontos: Array) -> void:
	c.selecionar("Estrada")
	c.inicio = inicio
	c.trilha = PackedVector2Array([inicio])
	for p in pontos:
		c.atualizar(c.vila.solo_em(Vector3(p.x, 0, p.y)))

# A grama sob o molde se refaz no máximo 10 vezes por segundo: não espera a vez dela.
func assentar_grama(c) -> void:
	c.ultima_grama = -INF
	c.esconder_grama()

func tracar_mais(c, pontos: Array) -> void:
	for p in pontos:
		c.atualizar(c.vila.solo_em(Vector3(p.x, 0, p.y)))

func reta(a: Vector2, b: Vector2) -> Array:
	var lista := []
	for i in range(1, int(a.distance_to(b)/0.5) + 1):
		lista.append(a.move_toward(b, i*0.5))
	return lista

# Pirulito: sai da rua, anda reto e dá uma volta inteira, fechando no próprio traçado.
func pirulito(s: Vector2, n: Vector2, lado: float) -> Array:
	var p := s + n*12
	var centro := p + n.orthogonal()*7*lado
	var lista := reta(s, p)
	var a0 := (p - centro).angle()
	# Estradas 2: termina encostando no próprio traçado, sem atravessá-lo.
	for i in range(1, 84):
		lista.append(centro + Vector2.from_angle(a0 - lado*TAU*i/88.0) * 7)
	return lista

# Curvas de no máximo 15° por metro até o ponto em que o traçado gruda (lá a junção pode quebrar).
func giros_ok(trilha: PackedVector2Array, ate: int) -> bool:
	for i in range(2, ate):
		var a := trilha[i-2].direction_to(trilha[i-1])
		var b := trilha[i-1].direction_to(trilha[i])
		if trilha[i-1].distance_to(trilha[i]) > 0.2 and trilha[i-2].distance_to(trilha[i-1]) > 0.2 and absf(a.angle_to(b)) > PI/12 + 0.02:
			return false
	return true

# Sai da rua de terra em s, sobe 6 m, faz a curva e corre reto passando por n*10 (cruza a reta de s até n*14).
func caminho_cruz(s: Vector2, d: Vector2, n: Vector2) -> Array:
	var s2 := s + d*12
	var lista := reta(s2, s2 + n*6)
	var centro := s2 + n*6 - d*4
	for i in range(1, 13):
		lista.append(centro + (s2 + n*6 - centro).rotated(signf(d.cross(n)) * PI/2 * i/12.0))
	lista.append_array(reta(s2 + n*10 - d*4, s + n*10 - d*8))
	return lista

# Sai da ponta da reta (n*12), vai para o lado, faz a curva e desce até chegar perto da rua de terra.
func caminho_terra(s: Vector2, d: Vector2, n: Vector2, raio: float) -> Array:
	var s3 := s + n*12
	var lista := reta(s3, s3 + d*8)
	var giro := s3 + d*8 - n*4
	for i in range(1, 13):
		lista.append(giro + (s3 + d*8 - giro).rotated(-signf(d.cross(n)) * PI/2 * i/12.0))
	# O mouse chega quase na beira: a ponta para até 1 m antes dele e ainda assim fica no alcance do grude.
	lista.append_array(reta(s3 + d*12 - n*4, s + d*12 + n*(raio + 0.3)))
	return lista

func vertices(c) -> Array:
	var lista := []
	var malha: ArrayMesh = c.molde.get_child(0).mesh
	for k in malha.get_surface_count():
		for v in malha.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
			lista.append(Vector2(v.x, v.z))
	return lista

# Estrada nova: curva com limite, voltar apaga pela ponta, fecha círculo grudando, cruzamento recortado na beira,
# ponta cortada rente na rua de terra, obra por trechos e obra chegando a 100%.
# Grama em dois trechos distintos da faixa e na lateral do primeiro.
func grama_na_faixa(vila, origem: Vector2, frente: Vector2) -> Array:
	return [origem + frente*3.5, origem + frente*8, origem + frente*3.5 + frente.orthogonal()*3.0].map(func(p): return vila.paisagem.tem_grama(p))

func testar_tracado(vila) -> bool:
	var c = vila.construcao
	var r = vila.rotinas
	r.estoque.madeira = 50
	# Lugar livre ao lado de uma rua de fora da vila, longe da praça, onde cabem todos os traçados do teste.
	var achou := false
	var terra: Dictionary
	var s: Vector2
	var n: Vector2
	var d: Vector2
	var emprestadas := emprestar_ruas_de_terra(c)
	for via in (emprestadas.slice(2) if not emprestadas.is_empty() else c.vias.slice(3)):
		for t in [0.3, 0.5, 0.7]:
			for lado in [1.0, -1.0]:
				terra = via
				s = via.a.lerp(via.b, t)
				d = via.a.direction_to(via.b)
				n = d.orthogonal() * lado
				if pirulito(s, n, 1.0).any(func(q): return c.na_praca(q, -5.0)):
					continue
				var tudo := true
				tracar(c, s, pirulito(s, n, 1.0))
				tudo = tudo and c.valido
				tracar(c, s + d*12, caminho_cruz(s, d, n))
				tudo = tudo and c.valido
				var volta_terra := caminho_terra(s, d, n, via.raio)
				volta_terra.reverse()
				tracar(c, s + d*12, volta_terra)
				tudo = tudo and c.valido
				tracar(c, s + n*14, reta(s + n*14, s))
				tudo = tudo and c.valido
				c.cancelar()
				if tudo:
					achou = true
					break
			if achou:
				break
		if achou:
			break
	if not achou:
		devolver_ruas(c, emprestadas)
		print("Traçado: sem lugar livre")
		return false
	# Círculo fecha grudado no próprio traçado, com o encontro registrado e sem cobrar a parte repetida.
	tracar(c, s, pirulito(s, n, 1.0))
	var trilha: PackedVector2Array = c.trilha.duplicate()
	var colagem := trilha.size()
	for i in range(12, trilha.size()):
		for j in i - 6:
			if colagem == trilha.size() and trilha[i].distance_to(trilha[j]) < 2.6:
				colagem = i
	var volta: float = c.comprimento_da_trilha(trilha)
	var fechou_circulo: bool = c.juncoes.any(func(j): return j.c.distance_to(s + n*12) < 6.0)
	var circulo: bool = c.valido and fechou_circulo and giros_ok(trilha, colagem) and volta > 45 and c.custo.x <= ceili((volta - 1.0)/5.0)
	# Voltar o mouse por cima da ponta apaga até ali; cruzar a parte antiga não apaga.
	var antes := trilha.size()
	c.atualizar(vila.solo_em(Vector3(trilha[antes-5].x, 0, trilha[antes-5].y)))
	var voltou: bool = c.trilha.size() < antes - 2 and c.trilha.size() > antes - 8
	var tamanho: int = c.trilha.size()
	var meio: Vector2 = trilha[antes/2]
	c.atualizar(vila.solo_em(Vector3(meio.x, 0, meio.y)))
	var cresceu: bool = c.trilha.size() >= tamanho
	# Estradas 2: o círculo termina encostando no cabo; a ponta cresce para a frente, seguindo o mouse.
	var ponta: Vector2 = c.trilha[c.trilha.size() - 1]
	var adiante: Vector2 = ponta + c.trilha[c.trilha.size() - 2].direction_to(ponta).rotated(0.2) * 3
	c.atualizar(vila.solo_em(Vector3(adiante.x, 0, adiante.y)))
	cresceu = cresceu and c.trilha.size() > tamanho
	c.cancelar()
	# M2: a grama some sob o molde enquanto ele passa, volta quando o molde recua e volta toda ao cancelar.
	var antes_do_molde := grama_na_faixa(vila, s, n)
	tracar(c, s + n*14, reta(s + n*14, s + n*6))
	assentar_grama(c)
	var com_um := grama_na_faixa(vila, s, n)
	tracar_mais(c, reta(s + n*6, s))
	assentar_grama(c)
	var com_dois := grama_na_faixa(vila, s, n)
	# Voltar o mouse apaga a ponta do traçado e a grama dali reaparece.
	c.atualizar(vila.solo_em(Vector3((s + n*6).x, 0, (s + n*6).y)))
	assentar_grama(c)
	var recuou := grama_na_faixa(vila, s, n)
	c.cancelar()
	var cancelado := grama_na_faixa(vila, s, n)
	var grama_molde: bool = antes_do_molde == [true, true, true] and com_um == [true, false, true] and com_dois == [false, false, true] \
		and recuou == [true, false, true] and cancelado == [true, true, true]
	print("Grama sob o molde ", [com_um, com_dois, recuou, cancelado], " ", grama_molde)
	# Obra por trechos: começa pela ponta ligada, cobra 1 madeira por trecho quando começa, para sem madeira.
	r.estoque.madeira = 1
	tracar(c, s + n*14, reta(s + n*14, s))
	var por_trecho: bool = c.valido and c.custo.x == 3
	# Saindo da rua de terra, o ladrilho começa rente à beira dela, sem passar por cima.
	var rente: bool = vertices(c).all(func(v): return v.distance_to(Geometry2D.get_closest_point_to_segment(v, terra.a, terra.b)) > terra.raio - 0.05)
	c.confirmar()
	var obra = c.obras.back()
	# M2: ao confirmar, a grama sai da faixa inteira na hora; a da lateral fica.
	por_trecho = por_trecho and grama_na_faixa(vila, s, n) == [false, false, true]
	por_trecho = por_trecho and obra.tipo == "Estrada" and obra.trilha[0].distance_to(s) < 1.5 and r.estoque.madeira == 1
	simular_trechos(c,obra,1.0)
	por_trecho = por_trecho and grama_na_faixa(vila, s, n) == [false, false, true]
	por_trecho = por_trecho and r.estoque.madeira == 0 and not obra.vias[0][0].pronta
	simular_trechos(c,obra,1.0)
	por_trecho = por_trecho and obra.parada and is_equal_approx(obra.feito, 1.5) and obra.vias[0].all(func(v): return v.pronta)
	por_trecho = por_trecho and not obra.vias[1][0].pronta and obra.pisos[0].albedo_color == Color.WHITE and c.ligado(s + n*4)
	var barra: ProgressBar = obra.placa
	por_trecho = por_trecho and not barra.show_percentage and is_equal_approx(barra.ratio, obra.feito / obra.total)
	por_trecho = por_trecho and barra.get_node("FaltaMadeira").visible
	# Parada sem madeira, ninguém fica preso na obra.
	var aldeao = r.moradores[0]
	aldeao.esperar()
	aldeao.carga = 0
	r.decidir(aldeao)
	por_trecho = por_trecho and aldeao.obra != obra
	aldeao.esperar()
	# Com aldeões: cada um pega um trecho livre diferente, busca um lote de madeira no armazém
	# e o trecho só avança com o aldeão perto dele.
	r.estoque.madeira = 5
	var a1 = r.moradores[0]
	var a2 = r.moradores[1]
	for m in [a1, a2]:
		vila.oficios.dar(m, "construtor")
		m.esperar()
		m.carga = 0
		m.madeira = 0
	# Só uma unidade livre na primeira viagem. Repor antes de chamar o colega.
	r.estoque.madeira = 1
	var equipe: bool = r.pegar_trecho(a1, obra)
	r.estoque.madeira += 4
	equipe = equipe and r.pegar_trecho(a2, obra)
	equipe = equipe and a1.trecho == 1 and a2.trecho == 2 and a1.estado == "madeira_obra" and a2.estado == "madeira_obra"
	for m in [a1, a2]:
		m.caminho = PackedVector2Array([r.plano(m.corpo.position)])
		r.andar(m, 0.016)
	equipe = equipe and a1.madeira == 1 and a2.madeira == 1 and r.estoque.madeira == 3 and a1.estado == "canteiro" and a2.estado == "canteiro"
	var longe: Vector3 = vila.get_node("Deposito").position
	a1.corpo.position = vila.solo_em(longe + Vector3(6, 0, 0))
	a1.caminho.clear()
	a1.estado = "construir"
	r.construir_estrada(a1, 0.5)
	var so_perto: bool = obra.pagos[1] and a1.madeira == 0 and obra.feitos[1] == 0.0
	for m in [a1, a2]:
		m.corpo.position = vila.solo_em(c.alvo_do_trecho(obra, m.trecho))
		m.caminho.clear()
		m.estado = "construir"
	r.construir_estrada(a1, 0.5)
	so_perto = so_perto and is_equal_approx(obra.feitos[1], 0.5) and obra.feitos[2] == 0.0
	r.construir_estrada(a1, 2.0)
	so_perto = so_perto and obra.vias[1][0].pronta and not obra.vias[2][0].pronta and a1.obra.is_empty() and obra in c.obras
	r.construir_estrada(a2, 2.0)
	r.decidir(a1)
	equipe = equipe and obra not in c.obras and not obra.parada and a2.madeira == 0 and a1.madeira == 0
	# Estradas 2: a emenda interna também serve de saída (qualquer ponto da rua), mas sem a direção de ponta.
	var junta = c.saida_perto(obra.vias[0].back().b)
	por_trecho = por_trecho and junta != null and junta.direcao == Vector2.ZERO
	por_trecho = por_trecho and c.origem_do_arrasto(obra.vias.back().back().b) != null
	por_trecho = por_trecho and not barra.get_node("FaltaMadeira").visible
	print("Estrada com aldeões • equipe ", equipe, " • só perto ", so_perto)
	por_trecho = por_trecho and equipe and so_perto
	for m in [a1, a2]:
		m.esperar()
		m.madeira = 0
	# Estradas 2 (Jean 20 dez): atravessar a rua pronta no meio é recusado, com a prévia inteira vermelha.
	r.estoque.madeira = 20
	tracar(c, s + d*12, caminho_cruz(s, d, n))
	var cruzou: bool = not c.valido and c.motivo == "Passa por cima de outra estrada" and c.tinta.albedo_color.r > 0.9
	c.cancelar()
	# Chegando perto da rua de terra, a ponta gruda, liga e o ladrilho para rente à beira.
	tracar(c, s + n*12, caminho_terra(s, d, n, terra.raio))
	var ligou: bool = c.valido and c.ligado(c.fim) and c.juncoes.size() == 1
	var beira := INF
	for v in vertices(c):
		beira = minf(beira, v.distance_to(Geometry2D.get_closest_point_to_segment(v, terra.a, terra.b)))
	ligou = ligou and beira > terra.raio - 0.05 and beira < terra.raio + 0.1
	c.cancelar()
	# Perto da borda da praça, a ponta gruda um pouco para dentro (sem passar do limite).
	# Item 1: no mapa novo a praça é menor; o ponto fica 1,5 m fora da borda de baixo do mesmo jeito.
	var k_praca: float = c.PRACA.size.x / c.PRACA_ANTIGA.size.x
	c.trilha = PackedVector2Array([c.cidade(8 * k_praca, c.PRACA.end.y + 18)])
	var perto_praca: Vector2 = c.grudar(c.cidade(8 * k_praca, c.PRACA.end.y + 1.5), 10.0)
	ligou = ligou and c.ligado(perto_praca) and not c.na_praca(perto_praca, c.FOLGA_PRACA)
	c.cancelar()
	# Por cima de uma rua pronta inteira: nada novo para fazer.
	tracar(c, s, reta(s, s + n*12))
	var repetida: bool = not c.valido and c.custo.x == 0 and c.aviso.text.contains("Já tem estrada")
	c.cancelar()
	# Cancelar uma extensão parcialmente aberta preserva a rua antiga e o tronco na emenda.
	var juncao := Vector2i((s+n*12).round())
	var antes_rede: Dictionary = r.celulas_rede.duplicate()
	var antes_peso: float = r.mapa.get_point_weight_scale(juncao)
	vila.lenha.bloqueios[juncao] = 1
	r.abrir_rede(juncao)
	tracar(c, s + n*12, caminho_terra(s, d, n, terra.raio))
	if not c.valido:
		devolver_ruas(c, emprestadas)
		return false
	c.confirmar()
	var parcial = c.obras.back()
	var anteriores: Array = vila.lenha.pilhas.keys()
	simular_trechos(c,parcial,3.1)
	var abriu: bool = r.celulas_rede.size()>antes_rede.size()
	c.demolicao.demolir({obra=parcial, trecho=0, pedacos=[{obra=parcial, de=0.0, ate=INF}]})
	var cancelou: bool = abriu and r.celulas_rede==antes_rede and r.rede.get_point_weight_scale(juncao)==30 and is_equal_approx(antes_peso,r.mapa.get_point_weight_scale(juncao))
	for pilha in vila.lenha.pilhas.keys():
		if pilha not in anteriores:
			vila.lenha.pilhas[pilha].quantidade = 0
			vila.lenha.atualizar(pilha)
	vila.lenha.bloqueios.erase(juncao)
	r.abrir_rede(juncao)
	print("Cancelamento local da estrada e bloqueio na emenda ",cancelou)
	por_trecho = por_trecho and cancelou
	c.cancelar()
	# Com o passo pequeno do jogo (60 por segundo, dois aldeões) a obra chega a 100% e fecha.
	tracar(c, s + n*12, caminho_terra(s, d, n, terra.raio))
	var fechou: bool = c.valido
	c.confirmar()
	var longa = c.obras.back() if fechou else {}
	if fechou:
		for m in [a1,a2]:
			m.esperar()
		var cobrados: int = longa.cobra.count(true)
		var lote: bool = cobrados >= 5 and r.pegar_trecho(a1,longa) and a1.frete.qtd == 4
		if lote:
			vila.suprimentos.retirar(a1)
			lote = a1.madeira == 4 and r.pegar_trecho(a2,longa) and a2.frete.qtd == mini(4,cobrados-4)
			a2.esperar()
			r.estoque.madeira += a1.madeira
			a1.madeira = 0
			r.mostrar_pacote(a1)
			a1.esperar()
		print("Lotes da estrada longa ",cobrados," ",lote)
		por_trecho = por_trecho and lote
	for i in 4000:
		if not fechou or longa not in c.obras:
			break
		simular_trechos(c,longa,1.0/60)
		if longa in c.obras:
			simular_trechos(c,longa,1.0/60)
	fechou = fechou and longa not in c.obras and longa.feito == longa.total and longa.vias.all(func(t): return t.all(func(v): return v.pronta))
	fechou = fechou and longa.pisos.all(func(m): return m.albedo_color == Color.WHITE) and (not is_instance_valid(longa.placa) or longa.placa.is_queued_for_deletion())
	devolver_ruas(c, emprestadas)
	var indice := true
	for x in range(-80, 81, 3):
		for z in range(-60, 91, 3):
			var ponto := Vector2(x, z)
			for obras in [true, false]:
				var esperado: bool = c.na_praca(ponto)
				for via in c.vias:
					if (obras or via.pronta) and ponto.distance_to(Geometry2D.get_closest_point_to_segment(ponto,via.a,via.b)) <= via.raio:
						esperado = true
						break
				indice = indice and c.ligado(ponto, obras) == esperado
	print("Índice das vias confere com a busca completa ", indice)
	var ok := indice and circulo and voltou and cresceu and por_trecho and rente and cruzou and repetida and ligou and fechou and grama_molde
	print("Traçado da estrada ", [circulo, voltou, cresceu, por_trecho, rente, cruzou, repetida, ligou, fechou, grama_molde], " ", ok)
	return ok

# Segunda ficha só desta partida. Usa a cena da casa com uma porta diferente.
func modelo_de_teste() -> Node3D:
	var n := preload("res://casa.tscn").instantiate() as Node3D
	n.get_node("Entrada").name = "Porta"
	return n

func testar_catalogo(v) -> bool:
	# Esta cena é liberada no mesmo quadro da conclusão da obra.
	v.som.button_pressed = true
	var c = v.construcao
	var r = v.rotinas
	var ficha = preload("res://catalogo.gd").Ficha.new(Vector2i(2, 1), 2.0, 12, "", modelo_de_teste)
	ficha.vagas = 5
	ficha.pontos["entrada"] = ^"Porta"
	ficha.etapas = PackedVector2Array([Vector2(0, 0.08), Vector2(0.5, 0.35), Vector2(1, 1)])
	c.fichas["Teste"] = ficha
	c.adicionar_botao("Teste")
	r.preparar_mapa()
	r.estoque = {"madeira": 2, "pedra": 1}
	# 3C.1: a ficha nova aparece sozinha no menu (aba Vila), com o custo dela.
	c.catalogo.aba = "Vila"
	c.catalogo.abrir()
	var cartao = c.catalogo.botoes.get("Teste")
	var ok: bool = c.capacidade() == 21 and cartao != null and c.catalogo.custos["Teste"].madeira.text == "2" and c.catalogo.custos["Teste"].pedra.text == "1"
	c.catalogo.fechar()
	c.selecionar("Teste")
	c.girar(1)
	c.atualizar(v.get_node("Casa1").position)
	ok = ok and not c.valido
	for u in range(-42,43,7):
		for z in range(-28,30,7):
			var q = c.cidade(u,z)
			c.atualizar(v.solo_em(Vector3(q.x,0,q.y)))
			if c.valido:
				break
		if c.valido:
			break
	if not c.valido:
		return false
	var angulo: float = c.molde.rotation.y
	c.confirmar()
	var obra: Dictionary = c.obras.back()
	var n: Node3D = obra.modelo
	abastecer(c,obra)
	ok = ok and r.estoque == {"madeira": 0, "pedra": 0} and obra.total == 12
	c.trabalhar(obra, 6)
	var area = obra.canteiro
	var meia: float = n.global_position.y + area.base + (area.topo - area.base) * 0.35
	ok = ok and n.scale == Vector3.ONE and absf(area.corte - meia) < 0.01 and c.capacidade() == 21
	ok = ok and n.get_node("Lote").disabled
	c.trabalhar(obra, 6)
	ok = ok and not n.get_node("Lote").disabled and c.capacidade() == 26
	r.nascer(n)
	ok = ok and r.moradores.back().casa == n.get_node("Porta")
	var dados := preload("res://arquivo.gd").capturar(v)
	ok = ok and dados.cidades[0].obras.back().tipo == "Teste" and dados.cidades[0].pessoas.back().casa == 7
	ok = ok and c.copiar(n.global_position + Vector3.UP) and c.tipo == "Teste"
	ok = ok and is_equal_approx(c.angulo, angulo)
	c.cancelar()
	print("Segunda ficha, obra, entrada, vagas, save e cópia ", ok)
	return ok

func testar_arrasto_praca(vila) -> bool:
	var c = vila.construcao
	var anterior = vila.alvo
	var ok := true
	# A rua principal passa sob a praça. Arrastar sobre ela deve mover a câmera.
	var q = c.cidade(8, 0)
	var tela = vila.camera.unproject_position(vila.solo_em(Vector3(q.x, 0, q.y)))
	botao(vila, tela, MOUSE_BUTTON_LEFT, true)
	mover(vila, tela + Vector2(18, 0))
	ok = c.tipo == "" and vila.alvo != anterior
	botao(vila, tela + Vector2(18, 0), MOUSE_BUTTON_LEFT, false)
	vila.cancelar()
	vila.alvo = anterior
	vila.atualizar_camera()
	# O raio no armazém inicial (centro do prédio; desde a escala B ele é menor) permite copiá-lo.
	q = vila.rotinas.plano(vila.get_node("Deposito").position)
	ok = ok and c.copiar(vila.solo_em(Vector3(q.x,0,q.y))) and c.tipo == "Armazém"
	vila.cancelar()
	# Item 1: no mapa novo não há ruas de terra; a rua de pedra fora da praça e as pontas dela servem.
	var novo: bool = vila.mapa >= 2
	var borda_praca := Vector2(8 * 0.7, c.PRACA.end.y - 0.5) if novo else Vector2(8, 11.5)
	var sim: Array = [Vector2(25, 0), borda_praca] if novo else [Vector2(30,15), Vector2(8,11.5), Vector2(30,30)]
	for uv in [Vector2(0,0)] + sim:
		q = c.cidade(uv.x, uv.y)
		# Estradas 2: qualquer ponto de uma rua serve de saída (a rua de terra em (30, 15) também).
		var esperado = uv in sim
		var copiou = c.copiar(vila.solo_em(Vector3(q.x,0,q.y)))
		ok = ok and copiou == esperado and (not copiou or c.tipo == "Estrada")
		vila.cancelar()
	for curva in (pontas_da_rua_de_pedra(c) if novo else [Vector2(46,0), Vector2(-46,0), Vector2(0,31)]):
		ok = ok and c.origem_do_arrasto(c.cidade(curva.x, curva.y)) != null
	# Fora das ruas e da borda da praça, o arrasto continua sendo da câmera.
	for longe in ([Vector2(25, 6), Vector2(-25, -6)] if novo else [Vector2(30, 15) + Vector2(5, 0), Vector2(46, 0) + Vector2(0, 6)]):
		ok = ok and c.origem_do_arrasto(c.cidade(longe.x, longe.y)) == null
	for ponta in (pontas_da_rua_de_pedra(c) if novo else [Vector2(74,-14), Vector2(-76,10), Vector2(-4,62)]):
		ok = ok and c.origem_do_arrasto(c.cidade(ponta.x, ponta.y)) != null
	print("Arrasto na praça, borda e pontas de rua ", ok)
	return ok

# B5 · Arremessado cai, rola conforme a força, para, levanta e volta à rotina, sem girar no lugar.
func acompanhar_queda(vila, m, segundos: float) -> Dictionary:
	var r = vila.rotinas
	var player: AnimationPlayer = m.corpo.get_node("AnimationPlayer")
	var giro_y: float = m.corpo.rotation.y
	var visto := {inclinou=false, morte=false, levantou=false, girou=false, afundou=false, tempo=-1.0}
	var t := 0.0
	while t < segundos:
		var chao: Vector3 = m.chao_queda
		r.atualizar(0.05)
		t += 0.05
		if m.estado != "caido":
			visto.tempo = t
			break
		# Item 23: deitado, o corpo acompanha o declive; inclinar mais que isso seria a cambalhota antiga.
		visto.inclinou = visto.inclinou or m.corpo.basis.y.normalized().angle_to(Vector3.UP) > 0.6
		visto.morte = visto.morte or player.current_animation == "Man_Death"
		visto.levantou = visto.levantou or player.current_animation == "Man_Standing"
		visto.girou = visto.girou or not is_equal_approx(m.corpo.rotation.y, giro_y)
		visto.afundou = visto.afundou or m.corpo.position.y < m.chao_queda.y - 0.01
	return visto

func testar_queda(vila) -> bool:
	var r = vila.rotinas
	r.atualizar(0.01)
	var m = r.moradores[0]
	var campo = vila.solo_em(Vector3(40,0,75))
	m.corpo.position = campo
	# Arremesso forte pela mão: sem cambalhota, deslize curto na direção do arremesso.
	vila.pousar(m.corpo, campo, Vector3(20,-15,0))
	var inicio: Vector3 = m.chao_queda
	var ok: bool = m.estado == "caido" and m.etapa == "cair" and m.deslize.x > 0
	ok = ok and is_equal_approx(m.corpo.rotation.y, PI/2)
	# Salvar no meio da queda grava o aldeão em pé, sem inclinação.
	r.atualizar(0.1)
	var salvo = preload("res://arquivo.gd").capturar(vila).cidades[0].pessoas[0].corpo.pose
	# O save grava em pé mesmo se o corpo estiver deitado acompanhando o declive (item 23).
	ok = ok and salvo.basis.get_euler().x == 0 and salvo.origin == m.chao_queda
	var visto := acompanhar_queda(vila, m, 6)
	var andou: float = Vector2(m.corpo.position.x - inicio.x, m.corpo.position.z - inicio.z).length()
	ok = ok and not visto.inclinou and visto.morte and visto.levantou and not visto.girou and not visto.afundou
	ok = ok and visto.tempo > 1.5 and visto.tempo < 4.5 and m.corpo.rotation.x == 0 and andou > 0.3 and andou < 3
	ok = ok and m.estado != "atordoado" and m.corpo.visible
	print("Queda da mão ", visto, " deslize ", snappedf(andou, 0.01), " rot ", m.corpo.rotation, " estado ", m.estado, " ", ok)
	# Pousar com a mão parada não derruba.
	vila.pousar(m.corpo, campo, Vector3.ZERO)
	ok = ok and m.estado != "caido"
	# Queda de cima sem empurrão: cai no lugar, sem rolar.
	m.corpo.position = campo
	vila.pousar(m.corpo, campo, Vector3(0,-20,0))
	ok = ok and m.estado == "caido" and m.etapa == "cair" and m.deslize == Vector2.ZERO
	# Pegar com a mão no meio da queda solta o corpo reto.
	vila.segurado = m.corpo
	r.atualizar(0.05)
	ok = ok and m.estado == "suspenso" and m.corpo.rotation.x == 0
	vila.segurado = null
	r.atualizar(0.05)
	# Tapa do Tutu: arremesso pelo voo, do mesmo jeito que ele joga o aldeão.
	m.corpo.position = campo + Vector3.UP * 2
	vila.voos[m.corpo] = Vector3(4,9,13)
	for i in 100:
		if m.corpo not in vila.voos:
			break
		vila.atualizar_voos(0.02)
	ok = ok and m.corpo not in vila.voos and m.estado == "caido"
	visto = acompanhar_queda(vila, m, 6)
	# R2: uma queda só, pela mão, pelo Tutu e pela pedra. Do primeiro toque no chão até levantar,
	# o aldeão não volta a voar, não fica em pé suspenso e levanta uma vez.
	var unicas := {}
	for origem in ["mao", "tutu", "pedra"]:
		m.esperar()
		m.corpo.position = campo + Vector3.UP * (2.5 if origem != "pedra" else 0.0)
		m.corpo.rotation = Vector3.ZERO
		if origem == "pedra":
			vila.pedrada(m, Vector3(8, -4, 3))
		else:
			vila.voos[m.corpo] = Vector3(14, 6, 0) if origem == "mao" else Vector3(4, 9, 13)
		var tocou := false
		var levantadas := 0
		var etapa_antes := ""
		var limpo := true
		var subiu := false
		for i in 400:
			if m.corpo in vila.voos:
				limpo = limpo and not tocou
				vila.atualizar_voos(0.02)
				# Encostou no chão e continuou voando: era o repique em pé da queda dupla.
				var embaixo = vila.solo_em(m.corpo.position)
				if m.corpo in vila.voos and embaixo != null and m.corpo.position.y <= embaixo.y + 0.001:
					limpo = false
			r.atualizar(0.02)
			if m.estado == "caido":
				tocou = true
				limpo = limpo and m.corpo.basis.y.normalized().angle_to(Vector3.UP) < 0.6
				limpo = limpo and m.corpo.position.y >= m.chao_queda.y - 0.001
				subiu = subiu or m.altura_repique > 0.05
				if m.etapa == "levantar" and etapa_antes != "levantar":
					levantadas += 1
				etapa_antes = m.etapa
			elif tocou:
				limpo = limpo and m.estado != "suspenso"
				break
		unicas[origem] = tocou and limpo and levantadas == 1 and m.estado != "caido" and (subiu or origem == "pedra")
	print("Queda única ", unicas)
	ok = ok and unicas.values().all(func(x): return x)
	ok = ok and visto.tempo > 0 and not visto.girou and not visto.afundou and m.corpo.rotation.x == 0
	# O deslize para antes de entrar num lote.
	var lote: Rect2 = vila.fixos[0]
	var borda := Vector2(lote.position.x - 0.6, lote.get_center().y)
	var solo_borda = vila.solo_em(Vector3(borda.x, 0, borda.y))
	ok = ok and solo_borda != null
	if solo_borda != null:
		m.esperar()
		m.corpo.position = solo_borda
		r.derrubar(m, Vector3(60,-10,0))
		acompanhar_queda(vila, m, 6)
		ok = ok and not lote.has_point(Vector2(m.corpo.position.x, m.corpo.position.z))
	# Revisão do GPT (22 dez): a pedrada vira o corpo pro lado do tranco e a caixa girada podia entrar
	# no lote de uma casa colada. Aldeão encostado por fora de três casas, pedradas em quatro rumos:
	# ninguém fica dentro de lote, nem no giro nem no deslize.
	var giros_que_entrariam := 0
	var dentro_de_lote := 0
	# Cada pedrada puxa o alinhamento; os testes seguintes usam a mesma ilha.
	var alinhamento_antes: int = vila.deus.alinhamento
	for casa in vila.construcao.casas_em_ordem().slice(0, 3):
		var forma_lote := casa.get_node("Lote") as CollisionShape3D
		var tamanho_lote: Vector3 = (forma_lote.shape as BoxShape3D).size
		var area_casa: Rect2 = vila.projecao(forma_lote.global_transform * AABB(-tamanho_lote / 2, tamanho_lote))
		for i in 8:
			var rumo := Vector2.RIGHT.rotated(TAU * i / 8)
			for d in 4:
				m.esperar()
				m.corpo.rotation = Vector3(0, TAU * i / 8 + PI / 4, 0)
				var q: Vector2 = area_casa.get_center()
				while vila.area(m.corpo, Vector3(q.x, 0, q.y)).intersects(area_casa.grow(0.05)):
					q += rumo * 0.05
				var solo = vila.solo_em(Vector3(q.x, 0, q.y))
				if solo == null:
					continue
				m.corpo.position = solo
				if vila.sobreposto_na_fisica(m.corpo):
					continue
				var tranco := Vector3.RIGHT.rotated(Vector3.UP, TAU * d / 4 + 0.3) * 8 + Vector3.DOWN * 4
				var girado := Transform3D(Basis(Vector3.UP, atan2(tranco.x, tranco.z)).scaled(m.corpo.scale), m.corpo.position)
				if vila.fixos.any(func(f: Rect2): return f.intersects(vila.projecao(girado * vila.caixas[m.corpo]))):
					giros_que_entrariam += 1
				vila.pedrada(m, tranco)
				var entrou: bool = vila.sobreposto_na_fisica(m.corpo)
				for k in 200:
					r.atualizar(0.02)
					entrou = entrou or vila.sobreposto_na_fisica(m.corpo)
					if m.estado != "caido":
						break
				if entrou:
					dentro_de_lote += 1
	vila.deus.mudar(alinhamento_antes - vila.deus.alinhamento)
	print("Pedrada ao lado de casa: giros que entrariam no lote ", giros_que_entrariam, ", dentro ", dentro_de_lote)
	ok = ok and giros_que_entrariam > 0 and dentro_de_lote == 0
	print("Queda sem giro, Tutu, save e lote ", ok)
	return ok

# M1 · Várias ligações seguidas na mesma rua: T e X recortados rente à beira, sem peça redonda,
# sem ladrilho por cima da rua pronta e sem buraco entre as duas.
func triangulos_do_molde(c) -> Array:
	var lista := []
	var malha: ArrayMesh = c.molde.get_child(0).mesh
	for k in malha.get_surface_count():
		var v: PackedVector3Array = malha.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
		for i in range(0, v.size(), 3):
			lista.append([Vector2(v[i].x, v[i].z), Vector2(v[i+1].x, v[i+1].z), Vector2(v[i+2].x, v[i+2].z)])
	return lista

func faixa_limpa(c, base: Dictionary) -> Dictionary:
	var dentro := 0
	var fora_da_faixa := 0
	var na_beira := [0, 0]
	for tri in triangulos_do_molde(c):
		var meio: Vector2 = (tri[0] + tri[1] + tri[2]) / 3.0
		# Os cantos arredondados da junção contínua saem da faixa de propósito (contam só na beira).
		var canto: bool = c.ultimas_pecas.any(func(p): return Geometry2D.is_point_in_polygon(meio, p.forma))
		for r in ([] if canto else c.vias):
			# Dentro do retângulo da rua (a ponta solta de uma rua não é arredondada).
			var ao_longo: float = (meio - r.a).dot(r.a.direction_to(r.b))
			if ao_longo > 0 and ao_longo < r.a.distance_to(r.b) and meio.distance_to(Geometry2D.get_closest_point_to_segment(meio, r.a, r.b)) < r.raio - 0.05:
				dentro += 1
		for v in tri:
			if not canto and c.distancia_da_trilha(v, c.trilha) > 1.55:
				fora_da_faixa += 1
			var q := Geometry2D.get_closest_point_to_segment(v, base.a, base.b)
			if absf(v.distance_to(q) - base.raio) < 0.06:
				na_beira[0 if (base.b - base.a).cross(v - base.a) > 0 else 1] += 1
	return {dentro=dentro, fora=fora_da_faixa, beira=na_beira}

func concluir_estrada(c) -> bool:
	if not c.valido:
		return false
	c.confirmar()
	var obra = c.obras.back()
	for i in 400:
		if obra not in c.obras:
			break
		simular_trechos(c,obra,1.0)
	c.cancelar()
	return obra not in c.obras

func testar_cruzamentos(vila) -> bool:
	var c = vila.construcao
	var r = vila.rotinas
	r.estoque.madeira = 200
	var s: Vector2
	var n: Vector2
	var d: Vector2
	var achou := false
	var emprestadas := emprestar_ruas_de_terra(c)
	for via in (emprestadas.slice(2) if not emprestadas.is_empty() else c.vias.slice(3)):
		for t in [0.3, 0.5, 0.7]:
			for lado in [1.0, -1.0]:
				s = via.a.lerp(via.b, t)
				d = via.a.direction_to(via.b)
				n = d.orthogonal() * lado
				var tudo := true
				for caminho in [[s, reta(s, s + n*22)], [s - d*8, reta(s - d*8, s + d*8 + n*28)]]:
					tracar(c, caminho[0], caminho[1])
					tudo = tudo and c.valido
					c.cancelar()
				if tudo:
					achou = true
					break
			if achou:
				break
		if achou:
			break
	if not achou:
		devolver_ruas(c, emprestadas)
		print("Cruzamentos: sem lugar livre")
		return false
	c.selecionar("Estrada")
	c.inicio = s
	c.trilha = PackedVector2Array([s])
	tracar(c, s, reta(s, s + n*22))
	var ok: bool = concluir_estrada(c)
	var base := {a=s, b=s + n*22, raio=c.MEIA_LARGURA}
	var resultados := []
	# T: duas saídas da mesma rua, uma de cada lado. Estradas 2 (Jean 20 dez): o X atravessando a rua
	# no meio é recusado, com a prévia inteira vermelha.
	var tracados := [
		["T", s + n*7, reta(s + n*7, s + n*7 + d*10)],
		["X", s - d*8, reta(s - d*8, s + d*8 + n*28)],
		["T2", s + n*19, reta(s + n*19, s + n*19 - d*9)],
	]
	for item in tracados:
		tracar(c, item[1], item[2])
		var limpo := faixa_limpa(c, base)
		var certo: bool = c.valido and limpo.dentro == 0 and limpo.fora == 0
		if item[0] == "X":
			certo = not c.valido and c.motivo == "Passa por cima de outra estrada" and c.tinta.albedo_color.r > 0.9
		else:
			certo = certo and (limpo.beira[0] > 0 or limpo.beira[1] > 0)
		print("Ligação ", item[0], " ", limpo, " ", certo, " ", c.valido, " ", c.motivo, " ", c.trilha.size(), " ", (c.trilha[c.trilha.size()-1]-s).dot(n), " ", (c.trilha[c.trilha.size()-1]-s).dot(d))
		if item[0] == "X":
			c.cancelar()
			resultados.append(certo)
		else:
			resultados.append(certo and concluir_estrada(c))
	ok = ok and resultados.all(func(x): return x)
	devolver_ruas(c, emprestadas)
	print("Cruzamentos em T e X sem peça redonda nem sobreposição ", resultados, " ", ok)
	return ok

# B5.1 · Aldeão atingido pelo fogo corre em pânico com chamas e apaga sozinho, no poço, na água ou na chuva.
# Quem está perto para e olha. Ninguém morre e ninguém fica girando.
func suportes_de_fogo(corpo: Node3D) -> int:
	return corpo.get_children().filter(func(n): return n.get_child_count() == 2 and n.get_child(0) is CPUParticles3D and not n.is_queued_for_deletion()).size()

func acompanhar_fogo(r, m, segundos: float) -> Dictionary:
	var inicio: Vector3 = m.corpo.position
	var giros := {}
	var t := 0.0
	var longe := 0.0
	while t < segundos and m.estado == "em_chamas":
		r.atualizar(0.05)
		t += 0.05
		giros[snappedf(m.corpo.rotation.y, 0.1)] = true
		longe = maxf(longe, inicio.distance_to(m.corpo.position))
	return {tempo=t, rumos=giros.size(), longe=longe}

func testar_fogo(vila) -> bool:
	var r = vila.rotinas
	r.atualizar(0.01)
	var m = r.moradores[0]
	var o = r.moradores[1]
	for outro in r.moradores:
		outro.esperar()
	# Lugar sem poço nem água a 14 m.
	var seco = null
	for x in range(-60, 61, 10):
		for z in range(-60, 61, 10):
			var solo = vila.solo_em(Vector3(x, 0, z))
			var vizinho = vila.solo_em(Vector3(x + 5, 0, z))
			if seco == null and solo != null and vizinho != null and solo.y > 1 and r.agua_perto(solo) == null and not vila.construcao.ligado(Vector2(x, z)) and not vila.fixos.any(func(f): return f.grow(3).has_point(Vector2(x, z))):
				seco = solo
	if seco == null:
		print("Fogo: sem lugar seco")
		return false
	m.corpo.position = seco
	o.corpo.position = vila.solo_em(seco + Vector3(5, 0, 0))
	r.assustar(r.plano(seco))
	var frente: Vector2 = r.plano(m.corpo.position) - r.plano(o.corpo.position)
	var ok: bool = m.estado == "em_chamas" and not m.para_agua and suportes_de_fogo(m.corpo) == 1
	ok = ok and o.estado == "olhar" and absf(angle_difference(o.corpo.rotation.y, atan2(frente.x, frente.y))) < 0.05
	var visto := acompanhar_fogo(r, m, 8)
	ok = ok and visto.tempo >= 3.95 and visto.tempo <= 6.1 and visto.rumos > 4 and visto.longe > 4
	ok = ok and m.estado != "em_chamas" and suportes_de_fogo(m.corpo) == 0 and o.estado != "olhar"
	print("Fogo em pânico ", visto, " ", ok)
	# Perto do poço: corre para lá e apaga antes do fim.
	var poco: Vector3 = vila.get_node("Poco").position
	var perto_poco = null
	for i in 12:
		var q: Vector3 = poco + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12) * 8
		var solo = vila.solo_em(q)
		if perto_poco == null and solo != null and not vila.fixos.any(func(f): return f.grow(1).has_point(Vector2(q.x, q.z))):
			perto_poco = solo
	m.esperar()
	m.corpo.position = perto_poco
	r.pegar_fogo(m)
	var para_poco: bool = m.para_agua
	visto = acompanhar_fogo(r, m, 8)
	var no_poco: bool = para_poco and visto.tempo < 3.9 and m.estado != "em_chamas" and r.plano(m.corpo.position).distance_to(r.plano(poco)) < 4.5
	print("Fogo apagado no poço ", visto, " ", no_poco)
	ok = ok and no_poco
	# Chuva em cima apaga na hora.
	m.esperar()
	m.corpo.position = seco
	r.pegar_fogo(m)
	vila.milagres.chover(seco)
	for i in 12:
		vila.milagres.atualizar(0.1)
		r.atualizar(0.05)
	ok = ok and m.estado != "em_chamas" and suportes_de_fogo(m.corpo) == 0
	# Pegar com a mão apaga e não deixa chama solta; caído não leva susto.
	r.pegar_fogo(m)
	vila.segurado = m.corpo
	r.atualizar(0.05)
	ok = ok and m.estado == "suspenso" and suportes_de_fogo(m.corpo) == 0
	vila.segurado = null
	r.atualizar(0.05)
	m.corpo.position = seco
	r.derrubar(m, Vector3(0, -20, 0))
	r.assustar(r.plano(seco))
	ok = ok and m.estado == "caido"
	print("Fogo com chuva, mão e caído ", ok)
	return ok

# M3 · Chacoalhar a mão cancela qualquer molde; mover normal, devagar, pouco ou girando a câmera não cancela.
func agitar(vila, golpes: Array, duracao: float, mascara := 0) -> void:
	var centro := Vector2(720, 405)
	for dx in golpes:
		for parte in 4:
			var evento := InputEventMouseMotion.new()
			evento.position = centro
			evento.relative = Vector2(dx / 4.0, 1)
			evento.button_mask = mascara
			vila.tempo += duracao / 4.0
			vila.mouse(evento)

func testar_chacoalho(vila) -> bool:
	var c = vila.construcao
	var resultados := {}
	var vai_e_volta := [220, -220, 220, -220, 220]
	for tipo in ["Casa", "Estrada"]:
		c.selecionar(tipo)
		c.atualizar(vila.solo_em(Vector3(10,0,25)))
		agitar(vila, vai_e_volta, 0.12)
		resultados["sumiu_" + tipo] = c.molde == null or not c.molde.visible or c.molde.is_queued_for_deletion()
		resultados[tipo] = c.tipo == "" and vila.som.sons.has("cancelar")
	c.selecionar("Casa")
	agitar(vila, vai_e_volta, 0.5)
	resultados.devagar = c.tipo == "Casa"
	agitar(vila, [60, -60, 60, -60, 60, -60], 0.08)
	resultados.pouco = c.tipo == "Casa"
	agitar(vila, vai_e_volta, 0.12, MOUSE_BUTTON_MASK_RIGHT)
	resultados.camera = c.tipo == "Casa"
	agitar(vila, [300, 300, 300, 300], 0.1)
	resultados.reto = c.tipo == "Casa"
	# Tremida pequena no meio de um golpe não atrapalha o chacoalhão.
	agitar(vila, [110], 0.06)
	agitar(vila, [-5], 0.02)
	agitar(vila, [110, -220, 220, -220, 220], 0.12)
	resultados.tremida = c.tipo == ""
	c.cancelar()
	var ok: bool = resultados.values().all(func(x): return x)
	print("Chacoalhar cancela o molde ", resultados, " ", ok)
	return ok

# M4 · Árvore fica na mão: segurar o clique planta (na via fica deitada, B4); Esc e chacoalhar soltam deitada.
func assentar(vila, objeto) -> void:
	# R14: a árvore em movimento é um corpo rígido; só anda nos passos de física de verdade.
	# Escala B: a árvore menor arremessada longe ainda desliza devagar uns segundos a mais.
	for i in 1500:
		if not is_instance_valid(objeto) or objeto not in vila.voos:
			break
		if vila.arvores.usa_corpo(objeto):
			await physics_frame
			if not vila.is_physics_processing():
				vila.atualizar_voos(1.0/60)
		else:
			vila.atualizar_voos(1.0/60)

# Quanto o ponto mais baixo da pedra está acima do chão (negativo: enterrado).
func folga_da_pedra(vila, pedra: Node3D) -> float:
	var menor := INF
	for p: Vector3 in vila.arvores.cascos.values()[0]:
		var q := pedra.to_global(p)
		var chao = vila.solo_em(q)
		if chao != null:
			menor = minf(menor, q.y - chao.y)
	return menor

# Varredura, rodada 5: a pedra também é um corpo rígido. Um passo de física de verdade, só dela.
func passo_da_pedra(vila, pedra: Node3D) -> void:
	var fisica = vila.arvores
	if pedra not in fisica.corpos:
		fisica.ativar(pedra, vila.voos[pedra])
	await physics_frame
	if pedra in fisica.corpos and pedra in vila.voos:
		fisica.avancar(pedra, 1.0 / 60)

# R14: árvore tombada (o tronco deitou mais da metade) depois do corpo rígido.
func tombada(objeto: Node3D) -> bool:
	return objeto.basis.y.normalized().y < 0.8

func pegar_arvore(vila, arvore: Node3D) -> bool:
	vila.vista(1)
	vila.alvo = arvore.to_global(vila.caixas[arvore].get_center())
	vila.distancia = 15
	vila.atualizar_camera()
	var centro := Vector2(720, 405)
	botao(vila, centro, MOUSE_BUTTON_LEFT, true)
	botao(vila, centro, MOUSE_BUTTON_LEFT, false)
	return vila.segurado == arvore and vila.na_mao

func levar_a(vila, ponto: Vector3) -> Vector2:
	vila.alvo = ponto
	vila.atualizar_camera()
	var tela: Vector2 = vila.camera.unproject_position(ponto)
	mover(vila, tela, 0)
	for i in 30:
		vila._physics_process(1.0 / 60)
	return tela

func segurar_clique(vila, tela: Vector2, segundos: float) -> void:
	botao(vila, tela, MOUSE_BUTTON_LEFT, true)
	for i in roundi(segundos * 60):
		vila._physics_process(1.0 / 60)
	botao(vila, tela, MOUSE_BUTTON_LEFT, false)

func testar_arvore_na_mao(vila) -> bool:
	var r = vila.rotinas
	var c = vila.construcao
	var arvores = r.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb") and vila.tutu.disponivel(n))
	var arvore: Node3D = arvores[0]
	var resultados := {}
	# Grama livre perto: segurar o clique planta em pé.
	var grama = null
	for i in 16:
		var q: Vector3 = arvore.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16) * 6
		if grama == null and vila.chao_de_arvore(q):
			grama = vila.solo_em(q)
	resultados.pegou = pegar_arvore(vila, arvore)
	var tela := levar_a(vila, grama)
	resultados.na_mao = vila.segurado == arvore and arvore.position.y > grama.y
	segurar_clique(vila, tela, 0.4)
	resultados.plantou = vila.segurado == null and not vila.na_mao and is_zero_approx(arvore.rotation.z) and arvore.position.distance_to(grama) < 3.5 and arvore in r.reservas
	# Na via pronta, segurar o clique deixa deitada (B4).
	var via = c.vias.filter(func(v): return v.pronta and not v.get("terra", false)).front()
	var meio: Vector2 = via.a.lerp(via.b, 0.5)
	pegar_arvore(vila, arvore)
	tela = levar_a(vila, vila.solo_em(Vector3(meio.x, 0, meio.y)))
	segurar_clique(vila, tela, 0.4)
	resultados.via_queda = arvore in vila.voos
	await assentar(vila, arvore)
	resultados.via = vila.segurado == null and tombada(arvore) and vila.tutu.disponivel(arvore)
	# Esc solta deitada onde a mão está.
	arvore.rotation = Vector3.ZERO
	arvore.position = grama
	pegar_arvore(vila, arvore)
	levar_a(vila, grama + Vector3(2, 0, 0))
	vila.cancelar()
	var y_inicial: float = arvore.position.y
	# R14: cai em pé (corpo rígido), começa a tombar ao tocar o chão e termina deitada.
	var em_pe := true
	var tombou := false
	for i in 12:
		await physics_frame
		if not vila.is_physics_processing():
			vila.atualizar_voos(1.0 / 60)
		em_pe = em_pe and arvore.basis.y.normalized().y > 0.9
	resultados.queda = arvore in vila.voos and arvore.position.y < y_inicial
	resultados.vertical = em_pe
	for i in 240:
		if arvore not in vila.voos:
			break
		await physics_frame
		if not vila.is_physics_processing():
			vila.atualizar_voos(1.0 / 60)
		var y: float = arvore.basis.y.normalized().y
		tombou = tombou or (y < 0.95 and y > 0.2)
	resultados.tombando = tombou
	await assentar(vila, arvore)
	resultados.esc = vila.segurado == null and not vila.na_mao and tombada(arvore)
	# Alt+Tab preserva a pegada mesmo se o botão for solto fora da janela.
	arvore.rotation = Vector3.ZERO
	arvore.position = grama
	pegar_arvore(vila, arvore)
	levar_a(vila, grama + Vector3(3, 0, 0))
	vila.get_window().focus_exited.emit()
	vila.get_window().focus_entered.emit()
	var fora := InputEventMouseButton.new()
	fora.button_index = MOUSE_BUTTON_LEFT
	vila.mouse(fora)
	resultados.foco = vila.segurado == arvore and vila.na_mao
	vila.cancelar(true)
	# Chacoalhar sem clique solta deitada.
	arvore.rotation = Vector3.ZERO
	arvore.position = grama
	pegar_arvore(vila, arvore)
	agitar(vila, [220, -220, 220, -220, 220], 0.12)
	resultados.chacoalhar = arvore in vila.voos and vila.segurado == null and not vila.na_mao
	await assentar(vila, arvore)
	resultados.chacoalhar = resultados.chacoalhar and tombada(arvore)
	resultados.tronco = pegar_arvore(vila, arvore) and arvore.basis.y.normalized().y > 0.99
	vila.cancelar(true)
	var ok: bool = resultados.values().all(func(x): return x)
	print("Árvore na mão ", resultados, " ", ok)
	return ok

# M5 · Pedra fica na mão: o clique solta com a velocidade da mão, chacoalhar sem clique solta,
# e a pedrada num aldeão derruba (queda da B5) e conta a missão.
func testar_pedra_na_mao(vila) -> bool:
	var r = vila.rotinas
	var pedras: Array = r.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb") and n != vila.tutu.carga)
	if pedras.is_empty():
		print("Pedra na mão: sem pedra")
		return false
	# A primeira pedra que a mão alcança sem uma árvore deitada na frente (R14: elas param onde a física deixou).
	var pedra: Node3D = pedras[0]
	var resultados := {}
	resultados.pegou = false
	for candidata in pedras:
		if pegar_arvore(vila, candidata):
			pedra = candidata
			resultados.pegou = true
			break
		vila.cancelar(true)
	var inicio := pedra.position
	# Parada: o clique solta e ela cai ali, sem voo.
	var chao = vila.solo_em(inicio + Vector3(5, 0, 0))
	var tela := levar_a(vila, chao)
	botao(vila, tela, MOUSE_BUTTON_LEFT, true)
	for i in 25:
		vila._physics_process(1.0/60)
	resultados.nao_planta = vila.segurado == pedra
	botao(vila, tela, MOUSE_BUTTON_LEFT, false)
	resultados.parada = vila.segurado == null and not vila.na_mao and pedra in vila.voos
	await assentar(vila, pedra)
	resultados.parada = resultados.parada and pedra not in vila.voos
	# Chacoalhar sem clique solta a pedra.
	pegar_arvore(vila, pedra)
	agitar(vila, [220, -220, 220, -220, 220], 0.12)
	resultados.chacoalhar = vila.segurado == null and not vila.na_mao
	await assentar(vila, pedra)
	# Em movimento: arremessada, acerta o aldeão, que cai, e a missão conta.
	var m = r.moradores[0]
	m.esperar()
	var alvo = vila.solo_em(inicio + Vector3(0, 0, 8))
	m.corpo.position = alvo
	pedra.position = inicio
	# A missão de acertar um aldeão é a terceira da Brasa.
	vila.brasa = vila.BRASA.find("Pedra")
	var brasa: int = vila.brasa
	pegar_arvore(vila, pedra)
	vila.amostrar(alvo - Vector3(0, 0, 3))
	vila.tempo += 0.1
	vila.amostrar(alvo)
	var impulso: Vector3 = vila.impulso_do_arrasto()
	vila.segurado = null
	vila.na_mao = false
	pedra.position = alvo + Vector3(0, 0.6, -1.4)
	vila.voos[pedra] = impulso
	for i in 30:
		if pedra not in vila.voos or pedra.has_meta("batidas"):
			break
		await passo_da_pedra(vila, pedra)
	resultados.colisao = vila.voos.get(pedra, Vector3.ZERO).z < 0
	vila.voos.erase(pedra)
	vila.arvores.esquecer(pedra)
	# Item 27: cai se a força (peso × velocidade) passa do limite; senão cambaleia e a missão não conta.
	# A força conta só a velocidade em direção a ele (aqui, de frente, o z do arremesso).
	var forca: float = vila.mao.peso_da_pedra(pedra, vila.caixas[pedra]) * absf(impulso.z)
	if forca >= vila.FORCA_QUEDA:
		resultados.acertou = impulso.z > 13 and m.estado == "caido" and vila.brasa == brasa + 1 and absf(m.corpo.rotation.y) < 0.2
	else:
		resultados.acertou = impulso.z > 13 and m.cambaleio > 0 and m.estado != "caido" and vila.brasa == brasa
	m.esperar()
	var ok: bool = resultados.values().all(func(x): return x)
	print("Pedra na mão ", resultados, " ", ok)
	return ok

# M7 · A chuva brota flores e mato só na grama livre, com 0,5 m entre tufos e poucas malhas;
# estrada limpa como limpa o mato; o save guarda as flores enxuto e abre o formato antigo.
func tufos_de(magia) -> Array:
	var lista := []
	for canteiro in magia.vila.paisagem.get_children():
		if canteiro.has_meta("tufos"):
			lista.append_array(canteiro.get_meta("tufos"))
	return lista

func canteiros_de(vila) -> Array:
	return vila.paisagem.get_children().filter(func(n): return n.has_meta("tufos") and not n.is_queued_for_deletion())

func testar_flores(vila) -> bool:
	var magia = vila.milagres
	var c = vila.construcao
	var centro = null
	var melhor := 0
	for x in range(-60, 61, 12):
		for z in range(-60, 61, 12):
			var conta := 0
			for i in 12:
				if magia.lugar_de_flor(Vector3(x, 0, z) + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12) * 6):
					conta += 1
			if conta > melhor and conta < 12:
				melhor = conta
				centro = vila.solo_em(Vector3(x, 0, z))
	if centro == null:
		print("Flores: sem lugar")
		return false
	var perto := func(t): return Vector2(t.p.x - centro.x, t.p.z - centro.z).length() < 9.6
	# Termina as chuvas dos testes anteriores, para contar só a deste.
	for i in 100:
		magia.atualizar(0.1)
	var antes: int = tufos_de(magia).filter(perto).size()
	magia.chover(centro)
	for i in 95:
		magia.atualizar(0.1)
	var tufos: Array = tufos_de(magia)
	var resultados := {}
	var novos: int = tufos.filter(perto).size() - antes
	resultados.brotou = novos >= 10 and novos <= magia.MAX_FLORES_POR_CHUVA
	resultados.flor_e_mato = tufos.any(func(t): return t.flor) and tufos.any(func(t): return not t.flor)
	resultados.so_grama = tufos.all(func(t):
		var q := Vector2(t.p.x, t.p.z)
		return not c.na_praca(q) and not c.ligado(q, true) and c.livre(q, 0.0, false) and not vila.fixos.any(func(f): return f.has_point(q)))
	resultados.no_chao = tufos.all(func(t): return absf(t.p.y - vila.solo_em(t.p).y) < 0.01)
	# Chover 30 vezes no mesmo lugar: tufos espaçados, poucas malhas e save enxuto.
	for vez in 30:
		magia.chover(centro)
		for i in 95:
			magia.atualizar(0.1)
	tufos = tufos_de(magia)
	var espacados := true
	for a in tufos.size():
		for b in range(a + 1, tufos.size()):
			if Vector2(tufos[a].p.x - tufos[b].p.x, tufos[a].p.z - tufos[b].p.z).length() < magia.ESPACO_FLOR - 0.001:
				espacados = false
	resultados.espacados = espacados
	resultados.poucas_malhas = canteiros_de(vila).filter(func(n): return n.get_meta("tufos").any(perto)).size() <= 4
	var dados: Dictionary = preload("res://arquivo.gd").capturar(vila)
	resultados.save_enxuto = dados.flores is PackedFloat32Array and dados.flores.size() == tufos.size() * 7
	# Cada tufo da lista está desenhado, com a flor na cor dela.
	var canteiro: Node3D = canteiros_de(vila).front()
	var desenhados: int = canteiro.get_node("mato").multimesh.visible_instance_count + canteiro.get_node("flor").multimesh.visible_instance_count
	resultados.desenhados = desenhados == canteiro.get_meta("tufos").size()
	# Uma faixa por cima esconde as flores como esconde a grama (mesma máscara).
	var lugar: Vector3 = canteiro.get_meta("tufos")[0].p
	var q := Vector2(lugar.x, lugar.z)
	var antes_da_faixa: Image = vila.paisagem.mascara.duplicate()
	var tinha: bool = vila.paisagem.tem_grama(q)
	vila.paisagem.proibir(PackedVector2Array([q + Vector2(-4, -4), q + Vector2(4, -4), q + Vector2(0, 5)]))
	resultados.estrada_limpa = tinha and not vila.paisagem.tem_grama(q)
	vila.paisagem.mascara.copy_from(antes_da_faixa)
	vila.paisagem.com_molde.copy_from(antes_da_faixa)
	# O save guarda as flores e elas voltam; o formato antigo (lista de tufos) também abre.
	for n in canteiros_de(vila):
		n.free()
	magia.restaurar_flores(dados.flores)
	resultados.save = tufos_de(magia).size() == tufos.size()
	for n in canteiros_de(vila):
		n.free()
	magia.restaurar_flores(tufos.slice(0, 20))
	resultados.formato_antigo = tufos_de(magia).size() == 20
	var ok: bool = resultados.values().all(func(x): return x)
	print("Chuva brota flores e mato ", novos, " depois de 31 chuvas ", tufos.size(), " ", resultados, " ", ok)
	return ok

# U1 · Tema único: o projeto usa ui/tema.tres e nenhum script de interface escreve cor, fonte ou caixa.
# Nos scripts de interface não pode haver cor escrita (texto ou números). Em nenhum script ou cena
# pode haver troca de cor, fonte ou caixa por cima do tema.
const SCRIPTS_DE_INTERFACE = ["hud.gd", "partida.gd", "tutu.gd", "som.gd", "milagres.gd"]

func testar_tema() -> bool:
	var tema := ThemeDB.get_project_theme()
	var ok: bool = tema != null and tema.resource_path == "res://ui/tema.tres"
	if ok:
		for nome in ["BotaoPrincipal", "BotaoFrio", "BotaoPerigo", "CaixaHUD", "CaixaHUDOuro", "CaixaHUDBruma",
				"CaixaRecusa", "CaixaAviso", "Janela", "Pagina", "Titulo", "TituloGrande", "TextoPequeno", "TextoPagina", "BarraObra", "BarraAlinhamento"]:
			ok = ok and tema.get_type_variation_base(nome) != &""
		ok = ok and tema.default_font != null and tema.default_font.resource_path.ends_with("AlegreyaSans-Regular.ttf")
		ok = ok and tema.has_color("Brasa", "Paleta")
	var soltas := []
	var sobre_o_tema := RegEx.create_from_string("add_theme_(color|stylebox|font|font_size|icon)_override|theme_override|modulate\\s*=\\s*Color")
	var cor_escrita := RegEx.create_from_string("Color\\(\\s*(\"|[0-9.])|Color\\.[A-Z]")
	var arquivos := []
	# desempenho.gd é o testador de FPS, um programa à parte: a tabela dele não é tela do jogo.
	for pasta in ["res://", "res://ui/"]:
		for arquivo in DirAccess.get_files_at(pasta):
			if (arquivo.ends_with(".gd") and arquivo not in ["gerar_tema.gd", "desempenho.gd"]) or arquivo.ends_with(".tscn"):
				arquivos.append(pasta + arquivo)
	for caminho in arquivos:
		var nome: String = caminho.get_file()
		var interface: bool = nome in SCRIPTS_DE_INTERFACE or caminho.begins_with("res://ui/")
		var linhas := FileAccess.get_file_as_string(caminho).split("\n")
		for i in linhas.size():
			if sobre_o_tema.search(linhas[i]) or (interface and cor_escrita.search(linhas[i])):
				soltas.append("%s:%d" % [nome, i + 1])
	ok = ok and soltas.is_empty()
	print("Tema único sem cor solta ", soltas, " ", ok)
	return ok

# M8 · Menu de pausa: Esc com a mão vazia abre e fecha com o jogo pausado; com algo na mão só cancela;
# espaço salvo volta igual; opções valem na hora e ficam salvas; sair confirma; perder o foco mantém o jogo ativo;
# nenhum texto de interface escrito no código.
func tecla(no: Node, codigo: Key) -> void:
	var evento := InputEventKey.new()
	evento.pressed = true
	evento.keycode = codigo
	no._unhandled_input(evento)

func testar_menu() -> bool:
	var Opcoes = preload("res://opcoes.gd")
	var caminho := "user://menu-%d.save" % Time.get_ticks_usec()
	var jogo = await abrir_partida(caminho)
	jogo.comecar()
	var v = jogo.vila
	var r = v.rotinas
	var resultados := {}
	tecla(v, KEY_ESCAPE)
	resultados.abre = jogo.menu.visible and not v.is_physics_processing() and jogo.menu.pagina == "principal"
	var tempo: float = v.tempo
	for i in 5:
		await physics_frame
	resultados.pausado = v.tempo == tempo and paused and not v.can_process() and jogo.menu.can_process()
	tecla(jogo, KEY_ESCAPE)
	resultados.fecha = not jogo.menu.visible and v.is_physics_processing() and not paused
	v.construcao.selecionar("Casa")
	tecla(v, KEY_ESCAPE)
	resultados.so_cancela = not jogo.menu.visible and v.construcao.tipo == ""
	var pedra: Node3D = v.rotinas.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb"))[0]
	v.segurado = pedra
	v.na_mao = true
	tecla(v, KEY_ESCAPE)
	resultados.so_solta = not jogo.menu.visible and v.segurado == null and pedra in v.voos
	tecla(v, KEY_ESCAPE)
	resultados.segundo_esc = jogo.menu.visible and paused
	tecla(jogo, KEY_ESCAPE)
	await assentar(v, pedra)
	# Salvar num espaço, mudar a partida e carregar o espaço: volta igual.
	r.estoque.madeira = 37
	var gente: int = r.moradores.size()
	var ok_salvar: bool = jogo.salvar_espaco(1)
	resultados.sem_progresso = not jogo.progresso_sem_salvar()
	r.estoque.madeira = 999
	jogo.abrir_menu()
	jogo.menu.mostrar("carregar")
	jogo.menu.paginas.carregar.get_node("Espaco1").pressed.emit()
	for i in 20:
		await physics_frame
		if jogo.iniciado:
			break
	resultados.carregou = ok_salvar and not jogo.menu.visible and jogo.iniciado and jogo.vila != v and jogo.vila.rotinas.estoque.madeira == 37 and jogo.vila.rotinas.moradores.size() == gente
	v = jogo.vila
	# O menu lista os espaços e o salvamento automático.
	tecla(v, KEY_ESCAPE)
	jogo.menu.mostrar("carregar")
	var lista: VBoxContainer = jogo.menu.paginas.carregar
	resultados.lista = not lista.get_node("Espaco1").disabled and lista.get_node("Espaco2").disabled and lista.get_node("Espaco1").text.contains("aldeões")
	# O arquivo pode desaparecer enquanto a lista está aberta.
	jogo.salvar_espaco(2)
	jogo.menu.mostrar("carregar")
	var espaco := lista.get_node("Espaco2") as Button
	var disponivel := not espaco.disabled
	DirAccess.remove_absolute(jogo.caminho_do_espaco(2))
	espaco.pressed.emit()
	resultados.indisponivel = disponivel and paused and jogo.menu.visible and jogo.vila == v and lista.get_node("Espaco2").disabled and jogo.menu.aviso.text == tr("FALHA_CARREGAR")
	tecla(jogo, KEY_ESCAPE)
	tecla(jogo, KEY_ESCAPE)
	resultados.retomou = not paused and v.can_process() and not jogo.menu.visible
	jogo.abrir_menu()
	# Salvar num espaço ocupado pede confirmação; Cancelar não grava, Salvar por cima grava.
	jogo.menu.mostrar("salvar")
	v.rotinas.estoque.madeira = 55
	jogo.menu.paginas.salvar.get_node("Espaco1").pressed.emit()
	var pediu: bool = jogo.menu.pagina == "sobrescrever"
	jogo.menu.paginas.sobrescrever.find_child("CANCELAR", true, false).pressed.emit()
	var manteve: bool = jogo.menu.pagina == "salvar" and preload("res://arquivo.gd").ler(jogo.caminho_do_espaco(1)).cidades[0].estoque.madeira == 37
	jogo.menu.paginas.salvar.get_node("Espaco1").pressed.emit()
	jogo.menu.paginas.sobrescrever.find_child("SOBRESCREVER_CONFIRMA", true, false).pressed.emit()
	resultados.sobrescrever = pediu and manteve and preload("res://arquivo.gd").ler(jogo.caminho_do_espaco(1)).cidades[0].estoque.madeira == 55
	# Opções: valem na hora e ficam salvas.
	jogo.menu.mostrar("opcoes")
	var efeitos: HSlider = jogo.menu.find_child("som_efeitos", true, false)
	efeitos.value = 0.3
	var inverter: CheckBox = jogo.menu.find_child("inverter_camera", true, false)
	inverter.button_pressed = true
	var barramento := AudioServer.get_bus_index("Efeitos")
	resultados.volume = barramento >= 0 and is_equal_approx(AudioServer.get_bus_volume_db(barramento), linear_to_db(0.3))
	Opcoes.valores = {}
	Opcoes.carregar()
	resultados.guardou = is_equal_approx(Opcoes.valor("som_efeitos"), 0.3) and Opcoes.valor("inverter_camera")
	# Com a câmera invertida, arrastar com o direito gira para o outro lado.
	jogo.menu.fechar()
	var giro: float = v.giro
	var arrasto := InputEventMouseMotion.new()
	arrasto.relative = Vector2(20, 0)
	arrasto.button_mask = MOUSE_BUTTON_MASK_RIGHT
	v.mouse(arrasto)
	resultados.inverteu = v.giro > giro
	Opcoes.definir("inverter_camera", false)
	Opcoes.definir("som_efeitos", 1.0)
	# Sair com progresso pede confirmação, com o foco no Cancelar.
	v.tempo += 5
	tecla(v, KEY_ESCAPE)
	jogo.menu.pedir_saida()
	resultados.confirma_saida = jogo.menu.pagina == "sair" and jogo.progresso_sem_salvar()
	tecla(jogo, KEY_ESCAPE)
	tecla(jogo, KEY_ESCAPE)
	# Alt+Tab preserva a chama e não dispara o milagre.
	v.rotinas.fe = 100
	v.milagres.escolha = "Fogo"
	var clique := InputEventMouseButton.new()
	clique.pressed = true
	clique.button_index = MOUSE_BUTTON_LEFT
	clique.position = Vector2(720, 405)
	v.milagres.mouse(clique, v.solo_em(Vector3(42, 0, 75)))
	var segurava: bool = v.milagres.bola != null and v.segurado == v.milagres.bola
	jogo.get_window().focus_exited.emit()
	var tempo_antes: float = v.tempo
	v._physics_process(0.02)
	jogo.get_window().focus_entered.emit()
	clique.pressed = false
	v.mouse(clique)
	resultados.fogo_mantido = segurava and v.segurado == v.milagres.bola and v.segurado != null and v.rotinas.fe >= 100
	resultados.foco = not jogo.menu.visible and v.is_physics_processing() and v.tempo > tempo_antes
	v.cancelar()
	# Menu principal: pede confirmação, grava o automático e volta à tela inicial, com Continuar.
	v.rotinas.estoque.madeira = 77
	tecla(v, KEY_ESCAPE)
	jogo.menu.mostrar("menu_principal")
	var ir: Button = jogo.menu.paginas.menu_principal.find_child("MENU_PRINCIPAL_CONFIRMA", true, false)
	resultados.menu_principal = jogo.menu.visible and ir != null and jogo.menu.primeiro_botao.menu_principal.name == "CANCELAR"
	ir.pressed.emit()
	for i in 20:
		await physics_frame
		if jogo.carregado:
			break
	resultados.menu_principal = resultados.menu_principal and jogo.tela.visible and jogo.painel_inicial.visible and not jogo.iniciado
	resultados.menu_principal = resultados.menu_principal and jogo.jogar.text == "Continuar" and jogo.vila != v and jogo.vila.rotinas.estoque.madeira == 77
	resultados.menu_principal = resultados.menu_principal and not jogo.menu.visible and not paused and jogo.zerar.visible
	resultados.textos = textos_sem_traducao().is_empty()
	jogo.free()
	for arquivo in [caminho, jogo_espaco(caminho, 1)]:
		DirAccess.remove_absolute(arquivo)
	var ok: bool = resultados.values().all(func(x): return x)
	print("Menu de pausa ", resultados, " ", ok, " ", textos_sem_traducao())
	return ok

func jogo_espaco(caminho: String, espaco: int) -> String:
	return "%s-espaco-%d.save" % [caminho.trim_suffix(".save"), espaco]

# Texto de interface com palavras escrito direto no código, fora do arquivo de tradução,
# e chaves usadas que faltam no arquivo.
func textos_sem_traducao() -> Array:
	var faltando := []
	# Texto atribuído direto a um rótulo, dica ou aviso, com palavra em minúscula (chaves são em maiúsculas).
	var atribuicao := RegEx.create_from_string("(text|tooltip_text|motivo|dica|aviso)\\s*\\+?=\\s*(\"[^\"]*\")")
	var chave := RegEx.create_from_string("tr\\(\"([A-Z_]+)\"")
	var arquivos := []
	for pasta in ["res://", "res://ui/"]:
		for arquivo in DirAccess.get_files_at(pasta):
			if arquivo.ends_with(".gd") and arquivo != "gerar_tema.gd":
				arquivos.append(pasta + arquivo)
	for caminho in arquivos:
		var linhas := FileAccess.get_file_as_string(caminho).split("\n")
		for i in linhas.size():
			var linha: String = linhas[i]
			for achado in atribuicao.search_all(linha):
				var texto := achado.get_string(2)
				if RegEx.create_from_string("[a-zà-ú]{3,}").search(texto):
					faltando.append("%s:%d %s" % [caminho.get_file(), i + 1, texto])
			for achado in chave.search_all(linha):
				if TranslationServer.translate(achado.get_string(1)) == achado.get_string(1):
					faltando.append("%s:%d sem tradução %s" % [caminho.get_file(), i + 1, achado.get_string(1)])
	return faltando

# T1 · Estrutura de cidade: estoques, população, moradias e construções numa cidade com id e dono;
# fé, alinhamento e Tutu no deus. O jogo se comporta igual e saves da versão 1 abrem convertidos.
func testar_cidade() -> bool:
	var Arquivo = preload("res://arquivo.gd")
	var caminho := "user://cidade-%d.save" % Time.get_ticks_usec()
	var jogo = await abrir_partida(caminho)
	jogo.comecar()
	var v = jogo.vila
	var r = v.rotinas
	var c = v.construcao
	var resultados := {}
	resultados.cidade = v.cidades == [v.cidade] and v.cidade.id == "avora-1" and v.cidade.do_jogador()
	resultados.da_cidade = is_same(r.estoque, v.cidade.estoque) and is_same(r.moradores, v.cidade.moradores) \
		and is_same(c.prontos, v.cidade.prontos) and is_same(c.obras, v.cidade.obras) and is_same(c.vias, v.cidade.vias) \
		and r.moradores.size() == 16 and not c.prontos.is_empty() and c.capacidade() > 0
	r.fe = 61.5
	v.deus.alinhamento = -1234
	v.tutu.bondade = 0.4
	resultados.do_deus = v.deus.fe == 61.5 and v.deus.alinhamento == -1234 and v.deus.bondade_tutu == 0.4
	r.estoque = {"madeira": 33, "pedra": 7}
	jogo.nivel = 1
	jogo.nascimento = 5.5
	resultados.porte = v.cidade.nivel == 1 and v.cidade.nascimento == 5.5 and v.cidade.estoque.madeira == 33
	var gente: int = r.moradores.size()
	var feitas: int = c.historico.size()
	var d: Dictionary = jogo.dados_da_partida()
	resultados.formato = d.versao == Arquivo.VERSAO and d.deus.fe == 61.5 and d.deus.alinhamento == -12 and d.deus.alinhamento_fino == -1234 and d.cidades.size() == 1 and d.cidades[0].estoque.madeira == 33 \
		and d.cidades[0].pessoas.size() == gente and d.cidades[0].nivel == 1 and not d.has("estoque")
	# Escala B (versão 3): saves 1 e 2 têm tamanhos e posições da escala antiga e não abrem.
	# A tela inicial avisa; Continuar e Carregar não oferecem esses saves.
	var v1 := para_v1(d)
	var antigo := "user://cidade-v1-%d.save" % Time.get_ticks_usec()
	Arquivo.gravar(antigo, v1)
	var v2 := d.duplicate(true)
	v2.versao = 2
	var antigo2 := "user://cidade-v2-%d.save" % Time.get_ticks_usec()
	Arquivo.gravar(antigo2, v2)
	resultados.converte = Arquivo.ler(antigo).is_empty() and Arquivo.ler(antigo2).is_empty() \
		and Arquivo.antigo(antigo) and Arquivo.antigo(antigo2) and not Arquivo.antigo(caminho)
	jogo.free()
	for lugar in [antigo, "espaco"]:
		jogo = await abrir_partida(antigo if lugar == antigo else caminho)
		var aviso: bool
		if lugar == "espaco":
			Arquivo.gravar(jogo.caminho_do_espaco(2), v1)
			aviso = not jogo.carregar(jogo.caminho_do_espaco(2)) and jogo.tem_save_antigo()
		else:
			aviso = jogo.tem_save_antigo() and not jogo.tem_save_para_carregar()
			jogo.mostrar_botoes_iniciais(false)
			aviso = aviso and jogo.aviso_antigo.visible and jogo.aviso_antigo.text == tr("SAVE_ESCALA_ANTIGA")
			jogo.comecar()
			aviso = aviso and jogo.vila.rotinas.estoque.madeira != 33
		resultados[lugar.get_file() if lugar == "espaco" else "v1"] = aviso
		var espaco: String = jogo.caminho_do_espaco(2)
		jogo.free()
		DirAccess.remove_absolute(espaco)
	DirAccess.remove_absolute(antigo2)
	for arquivo in [caminho, antigo]:
		DirAccess.remove_absolute(arquivo)
	var ok: bool = resultados.values().all(func(x): return x)
	print("Cidade e deus ", resultados, " ", ok)
	return ok

func para_v1(d: Dictionary) -> Dictionary:
	var v1 := d.duplicate(true)
	var cidade: Dictionary = v1.cidades[0]
	for chave in ["estoque", "nivel", "nascimento", "pessoas", "obras"]:
		v1[chave] = cidade[chave]
	v1.fe = v1.deus.fe
	v1.alinhamento = v1.deus.alinhamento
	v1.tutu = [d.tutu[0], v1.deus.bondade_tutu, d.tutu[1], d.tutu[2], d.tutu[3]]
	for chave in ["deus", "cidades", "cidade_do_jogador"]:
		v1.erase(chave)
	v1.versao = 1
	return v1

# Pedra e árvore param onde a física deixou, sem pulinho no fim, e o som é um baque do material.
func soltar_em_voo(vila, objeto: Node3D, inicio: Vector3, velocidade: Vector3) -> Dictionary:
	objeto.position = inicio
	objeto.rotation = Vector3.ZERO
	vila.voos[objeto] = velocidade
	var antes := objeto.position
	var passos := 0
	for i in 900:
		if objeto not in vila.voos:
			break
		antes = objeto.position
		if vila.arvores.usa_corpo(objeto):
			await physics_frame
		vila.atualizar_voos(1.0 / 60)
		passos += 1
	return {antes=antes, depois=objeto.position, passos=passos, parou=objeto not in vila.voos}

func testar_pouso(vila) -> bool:
	vila.som.button_pressed = false
	var resultados := {}
	var pedra: Node3D
	var arvore: Node3D
	for n in vila.rotinas.reservas:
		if n.scene_file_path.ends_with("/pedra.glb"):
			pedra = n if pedra == null else pedra
		elif arvore == null:
			arvore = n
	var campo = vila.solo_em(Vector3(40, 0, 75))
	# Pedra jogada rola até parar e fica exatamente ali.
	var p: Dictionary = await soltar_em_voo(vila, pedra, campo + Vector3(0, 2.5, 0), Vector3(5, 3, 1))
	var salto := Vector2(p.depois.x - p.antes.x, p.depois.z - p.antes.z).length()
	resultados.pedra = p.parou and p.passos > 20 and salto < 0.01 and absf(p.depois.y - p.antes.y) < 0.01
	# Árvore arremessada tomba e fica deitada onde caiu.
	var a: Dictionary = await soltar_em_voo(vila, arvore, vila.solo_em(Vector3(40, 0, 82)) + Vector3(0, 2, 0), Vector3(4, 1, 0))
	salto = Vector2(a.depois.x - a.antes.x, a.depois.z - a.antes.z).length()
	# R14: o corpo rígido deixa a árvore tombada, com a copa apoiada no chão, sem corpo sobrando.
	resultados.arvore = a.parou and salto < 0.01 and tombada(arvore) and arvore not in vila.arvores.corpos
	resultados.inercia = arvore.position.x > 40 + 1.0
	var chao = vila.solo_em(arvore.position)
	resultados.deitada_no_chao = chao != null and absf(arvore.position.y - chao.y) < 0.8
	# Caindo em cima de outra coisa, ainda é acomodada fora dela.
	var outra: Dictionary = await soltar_em_voo(vila, pedra, arvore.position + Vector3(0, 3, 0), Vector3(0.3, 0, 0))
	# Encostada no tronco ou no chão ao lado dele, nunca dentro do tronco.
	var no_tronco: Vector3 = arvore.global_transform.affine_inverse() * pedra.to_global(vila.caixas[pedra].get_center())
	resultados.sem_sobrepor = outra.parou and Vector2(no_tronco.x, no_tronco.z).length() * arvore.scale.x > 0.4
	resultados.som = vila.som.sons.has("baque_pedra") and vila.som.sons.has("baque_madeira") and not vila.som.sons.has("soltar")
	# Sem impulso, o tronco ganha velocidade ao atravessar uma encosta real.
	var alto: Vector3 = vila.solo_em(Vector3(40, 0, 104))
	arvore.position = alto + Vector3.UP * 2
	arvore.rotation = Vector3.ZERO
	vila.voos[arvore] = Vector3.ZERO
	for i in 110:
		await physics_frame
		vila.atualizar_voos(1.0 / 60)
	resultados.rolou = arvore.position.z > alto.z + 0.15 and arvore.basis.y.normalized().y < 0.95
	# Save no meio da queda: volta com a mesma velocidade e o mesmo giro.
	var arquivo = preload("res://arquivo.gd")
	var salvo = arquivo.corpo(vila, arvore)
	vila.arvores.esquecer(arvore)
	vila.voos.erase(arvore)
	arquivo.posicionar(vila, arvore, salvo)
	vila.atualizar_voos(1.0 / 60)
	var corpo: RigidBody3D = vila.arvores.corpos[arvore].corpo if arvore in vila.arvores.corpos else null
	resultados.retomada = salvo.has("giro") and corpo != null and corpo.linear_velocity.is_equal_approx(salvo.voo) and corpo.angular_velocity.is_equal_approx(salvo.giro)
	await assentar(vila, arvore)
	resultados.parou = arvore not in vila.voos and arvore not in vila.arvores.corpos
	var ok: bool = resultados.values().all(func(x): return x)
	print("Pouso sem teleporte ", resultados, " ", ok)
	return ok

# R3 · Casa afastada: o aldeão só sai de casa com destino (tarefa, oração ou entrega), nunca para
# ficar livre e voltar. Com e sem árvores e pedras para buscar.
func testar_casa_afastada() -> bool:
	# Sorte fixa: em 1 de cada 8 o morador sai uma vez à toa (backlog, "Bugs raros").
	seed(100)
	var resultados := {}
	for caso in ["sem_fontes", "com_fontes"]:
		var caminho := "user://casa-afastada-%d.save" % Time.get_ticks_usec()
		var jogo = await abrir_partida(caminho)
		jogo.comecar()
		var v = jogo.vila
		var r = v.rotinas
		var c = v.construcao
		r.preparar_mapa()
		r.estoque.madeira = 6
		c.selecionar("Casa")
		var deposito: Vector2 = r.plano(v.get_node("Deposito").position)
		var melhor := Vector2.ZERO
		var distancia := 0.0
		for u in range(-60, 61, 6):
			for z in range(-50, 51, 6):
				var q = c.cidade(u, z)
				var solo = v.solo_em(Vector3(q.x, 0, q.y))
				if solo == null:
					continue
				c.atualizar(solo)
				if c.valido and q.distance_to(deposito) > distancia:
					distancia = q.distance_to(deposito)
					melhor = q
		c.atualizar(v.solo_em(Vector3(melhor.x, 0, melhor.y)))
		c.confirmar()
		abastecer(c,c.obras.back())
		c.trabalhar(c.obras.back(),c.obras.back().total)
		var m = r.moradores.back()
		if caso == "sem_fontes":
			for n in r.reservas:
				r.reservas[n] = 0
		var anterior: String = m.estado
		var saidas_validas := 0
		var a_toa := 0
		for i in 3000:
			r.atualizar(0.1)
			if m.estado != anterior:
				# Saindo de casa, o primeiro estado depois da porta tem de ser um destino de verdade.
				if anterior in ["em_casa", "sair"] and m.estado not in ["sair", "em_casa"]:
					if m.estado in ["templo", "buscar", "canteiro", "madeira_obra", "entregar", "fugir", "passear"] or (m.estado == "espera" and m.carga > 0):
						saidas_validas += 1
					else:
						a_toa += 1
				anterior = m.estado
		resultados[caso] = distancia > 60 and a_toa == 0 and saidas_validas > 0
		# Frente da casa tomada: procura de lado antes de cair na porta.
		if caso == "sem_fontes":
			var porta: Vector3 = m.casa.global_position
			var frente: Vector3 = (porta - m.casa.get_parent().global_position).slide(Vector3.UP).normalized()
			var bloqueio := Rect2(r.plano(porta + frente * 1.2) - Vector2.ONE, Vector2.ONE * 2)
			v.fixos.append(bloqueio)
			var saida: Vector3 = r.frente_da_casa(m)
			resultados.frente_de_lado = saida != porta and not bloqueio.has_point(r.plano(saida))
			v.fixos.pop_back()
		jogo.free()
		DirAccess.remove_absolute(caminho)
	var ok: bool = resultados.values().all(func(x): return x)
	print("Casa afastada ", resultados, " ", ok)
	return ok

# R4 · Tempo livre: sem tarefa, o aldeão sai para umas voltas em ruas e na praça perto de casa, com
# pausas, e volta. Uma árvore livre por perto o chama no meio do passeio.
func testar_tempo_livre() -> bool:
	var caminho := "user://tempo-livre-%d.save" % Time.get_ticks_usec()
	var jogo = await abrir_partida(caminho)
	jogo.comecar()
	var v = jogo.vila
	var r = v.rotinas
	r.preparar_mapa()
	var arvore: Node3D
	for n in r.reservas:
		if arvore == null and not n.scene_file_path.ends_with("/pedra.glb"):
			arvore = n
		r.reservas[n] = 0
	var resultados := {}
	# Nos laços do teste não há quadros desenhados; o tempo de quadro é fixado em um valor bom.
	r.quadro_forcado = 8.0
	var casas = v.construcao.casas_em_ordem()
	while r.moradores.size() <= r.MINIMO_PARA_ESPACAR + 10:
		r.nascer(casas[r.moradores.size() % casas.size()])
	# Todo mundo sem tarefa: em 5 minutos alguém passeia, pausa e volta, e ninguém fica "livre" à toa.
	var passearam := {}
	var pausaram := {}
	var voltaram := {}
	var longe := 0.0
	var na_rua := 0
	var em_casa := 0
	# Item 32a: destinos perto e longe, sempre em chão firme, fora de lotes e dentro dos arredores.
	var destinos_ok := true
	var nos_arredores := 0
	var c = v.construcao
	for i in 3000:
		r.atualizar(0.1)
		for m in r.moradores:
			if m.estado in ["passear", "passeio_pausa", "sair", "voltar", "entrar"]:
				na_rua += 1
			elif m.estado == "em_casa":
				em_casa += 1
			if m.estado == "passear":
				passearam[m] = true
				var alvo: Vector2 = r.plano(m.alvo)
				longe = maxf(longe, alvo.distance_to(r.plano(m.casa.global_position)))
				var solo = v.solo_em(m.alvo)
				var em_lote := false
				for k in v.fixos.size():
					em_lote = em_lote or (k != v.indice_tutu and v.fixos[k].has_point(alvo))
				destinos_ok = destinos_ok and solo != null and solo.y >= 0.8 and not em_lote
				# Na rua, até 90 m de onde saiu; na grama, dentro dos arredores (até 75 m do centro).
				if not c.ligado(alvo) and not r.pisa_na_rede(alvo):
					nos_arredores += 1
					destinos_ok = destinos_ok and alvo.distance_to(c.CENTRO) <= r.ARREDORES_MAXIMO + 1.0
			elif m.estado == "passeio_pausa":
				pausaram[m] = true
			elif m.estado == "em_casa" and passearam.has(m):
				voltaram[m] = true
	resultados.passeiam = passearam.size() >= 3 and pausaram.size() >= 3 and voltaram.size() >= 2
	# Antes ficavam a até 25 m (1,5 vez na praça). Agora alguns vão além disso e alguns vão à grama dos arredores.
	resultados.longe = longe > r.PASSEIO_RAIO * 1.5 + 3 and nos_arredores > 0
	resultados.destinos_validos = destinos_ok
	# Revisão do GPT (22 dez): os limites valem pra todo destino, praça e templo também (sem a folga de 50%),
	# e a parada (o ponto e a célula da grade onde a rota termina) fica a 1,8 m de árvores e pedras.
	var dentro_do_raio := true
	var parada_com_folga := true
	var sorteados := 0
	for k in 60:
		var origem: Vector2 = r.plano(r.moradores[k % r.moradores.size()].corpo.position) + Vector2(randf_range(-20, 20), randf_range(-20, 20))
		for raio in [r.PASSEIO_RAIO, r.PASSEIO_LONGE]:
			for q in r.pontos_de_passeio(origem, raio):
				dentro_do_raio = dentro_do_raio and q.distance_to(origem) <= raio + 0.01
		var fora = r.ponto_nos_arredores(origem)
		if fora != null:
			sorteados += 1
			var celula := Vector2(r.perto(fora))
			for n in r.reservas:
				parada_com_folga = parada_com_folga and r.plano(n.position).distance_to(celula) >= r.FOLGA_PARADA and r.plano(n.position).distance_to(fora) >= r.FOLGA_PARADA
	resultados.limites = dentro_do_raio
	resultados.folga_da_parada = parada_com_folga and sorteados > 20
	# Pedra caída no destino no meio da caminhada: ele não para em cima dela.
	var andante = r.moradores[1]
	var pedra: Node3D = r.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb")).front()
	var lugar_da_pedra: Vector3 = pedra.position
	var destino = r.ponto_nos_arredores(r.plano(andante.corpo.position))
	var nao_parou_na_pedra := destino != null
	if destino != null:
		andante.esperar()
		andante.passeio.clear()
		var alvo_pedra: Vector3 = v.solo_em(Vector3(destino.x, 0, destino.y))
		nao_parou_na_pedra = r.ir(andante, alvo_pedra, "passear") and r.parada_livre(destino)
		pedra.position = Vector3(r.perto(destino).x, alvo_pedra.y, r.perto(destino).y)
		nao_parou_na_pedra = nao_parou_na_pedra and not r.parada_livre(destino)
		var celula_pedra: Vector2 = r.plano(pedra.position)
		var chegou_perto := INF
		var pausou_na_pedra := false
		for i in 1200:
			r.atualizar(0.1)
			chegou_perto = minf(chegou_perto, r.plano(andante.corpo.position).distance_to(celula_pedra))
			if andante.estado == "passeio_pausa" and r.plano(andante.corpo.position).distance_to(celula_pedra) < r.FOLGA_PARADA:
				pausou_na_pedra = true
			if andante.estado != "passear":
				break
		# Chegou ao ponto (a rota termina na célula da pedra), não pausou e seguiu (de volta pra casa).
		nao_parou_na_pedra = nao_parou_na_pedra and chegou_perto < 0.5 and not pausou_na_pedra and andante.estado != "passeio_pausa"
		pedra.position = lugar_da_pedra
	resultados.nao_para_na_pedra = nao_parou_na_pedra
	# De dia, sem tarefa, passam mais tempo andando pela cidade do que dentro de casa (Jean 19 dez).
	resultados.mais_na_rua = na_rua > em_casa
	# Válvula de segurança: quadro pesado por alguns segundos manda parte dos passeantes para casa,
	# primeiro os mais longe da câmera; ninguém com tarefa é tocado; com o quadro bom, o limite volta.
	# Todos os ociosos saem para passear (fora de casa também), para a válvula ter o que cortar.
	for m in r.moradores:
		if m.estado in ["em_casa", "voltar", "entrar", "livre", "espera", "passeio_pausa"]:
			if m.estado == "em_casa":
				r.iniciar_passeio(m)
			else:
				m.esperar()
				r.iniciar_passeio(m)
	for i in 30:
		r.atualizar(0.1)
	var antes: int = r.passeando
	var ocupado = r.moradores[2]
	ocupado.esperar()
	ocupado.carga = 2
	# Longe do depósito, para ainda estar entregando quando a válvula agir.
	ocupado.corpo.position = v.solo_em(Vector3(40, 0, 75))
	r.ir(ocupado, v.get_node("Deposito").position, "entregar")
	r.quadro_forcado = 40.0
	for i in 45:
		r.atualizar(0.1)
	var limitado: int = r.limite_passeio
	resultados.valvula_cai = antes > r.VALVULA_MINIMO and limitado < antes and r.passeando <= limitado and ocupado.estado == "entregar"
	r.quadro_forcado = 8.0
	for i in 400:
		r.atualizar(0.1)
	resultados.valvula_volta = r.limite_passeio > limitado
	# FPS travado em 30 nas opções: 33,3 ms é o ritmo normal, não sobrecarga; só um quadro bem acima do piso derruba.
	var fps_antes := Engine.max_fps
	Engine.max_fps = 30
	var limite_30: int = r.limite_passeio
	r.quadro_forcado = 33.4
	for i in 45:
		r.atualizar(0.1)
	resultados.valvula_fps_travado = r.limite_passeio >= limite_30
	r.quadro_forcado = 45.0
	for i in 45:
		r.atualizar(0.1)
	resultados.valvula_fps_travado_pesado = r.limite_passeio < limite_30
	Engine.max_fps = fps_antes
	r.quadro_forcado = 8.0
	# Reproduzir o instante em que a noite começa durante a travessia da porta.
	var saindo = r.moradores[0]
	saindo.esperar()
	saindo.corpo.position = saindo.casa.global_position
	r.sair_para(saindo,PackedVector2Array([r.plano(v.desejos.no.position)]),v.desejos.no.position,"passear")
	r.passeando = r.moradores.filter(r.em_passeio).size()
	r.noite = true
	r.atualizar_valvula(1.1)
	resultados.noite_porta = saindo.estado == "entrar" and saindo.depois_de_sair.is_empty() and r.passeando == 0 and not r.moradores.any(r.em_passeio)
	for i in 20:
		r.atualizar(0.1)
	resultados.noite = r.passeando == 0 and not r.tempo_livre_permitido()
	r.noite = false
	# No meio do passeio, uma árvore livre ao lado chama o aldeão.
	var m = r.moradores[0]
	m.esperar()
	m.estado = "em_casa"
	m.corpo.hide()
	m.corpo.position = m.casa.global_position
	var saiu: bool = r.iniciar_passeio(m)
	for i in 200:
		r.atualizar(0.1)
		if m.estado == "passear":
			break
	resultados.saiu = saiu and m.estado == "passear" and m.corpo.visible
	var ponto = v.solo_em(m.corpo.position + Vector3(3, 0, 0))
	arvore.position = ponto
	r.reservas[arvore] = 12
	r.tentativas.clear()
	# 4A: quem atende árvore é o lenhador; o livre corta raramente.
	for x in r.moradores:
		v.oficios.dar(x, "lenhador")
	for i in 40:
		r.atualizar(0.25)
		if arvore in r.moradores.map(func(x): return x.fonte):
			break
	var chamado = r.moradores.filter(func(x): return x.fonte == arvore)
	resultados.interrompe = chamado.size() == 1 and chamado[0].passeio.is_empty() and chamado[0].estado in ["buscar", "trabalhar"]
	# Volta para casa que não chega à porta: passeia em vez de ficar parado na rua.
	var perdido = r.moradores[1]
	perdido.esperar()
	var rua = v.solo_em(Vector3(6, 0, 24))
	perdido.corpo.position = rua
	r.iniciar_rota(perdido, PackedVector2Array([r.plano(rua) + Vector2(0.3, 0)]), rua, "voltar")
	for i in 30:
		r.atualizar(0.1)
		if perdido.estado != "voltar":
			break
	resultados.volta_falhou_passeia = perdido.estado == "passear" and r.relogio - perdido.casa_falhou_em < 1
	jogo.free()
	DirAccess.remove_absolute(caminho)
	var ok: bool = resultados.values().all(func(x): return x)
	print("Tempo livre ", resultados, " longe ", snappedf(longe, 0.1), " rua ", na_rua, " casa ", em_casa, " ", ok)
	return ok

# Desempenho: numa cidade grande, quem está longe da câmera é simulado a cada 3 passos com o tempo
# acumulado. Anda o mesmo tanto no total; perto da câmera, todo passo.
func testar_ritmo_longe(vila) -> bool:
	var r = vila.rotinas
	var casas = vila.construcao.casas_em_ordem()
	while r.moradores.size() <= r.MINIMO_PARA_ESPACAR:
		r.nascer(casas[r.moradores.size() % casas.size()])
	var resultados := {}
	for caso in ["longe", "perto"]:
		var m = r.moradores[5 if caso == "longe" else 6]
		m.esperar()
		var inicio = vila.solo_em(Vector3(40, 0, 75))
		m.corpo.position = inicio
		vila.camera.position = inicio + (Vector3(0, 80, 80) if caso == "longe" else Vector3(0, 10, 10))
		# A câmera olha para ele (fora da tela, a IA também fica espaçada).
		vila.camera.look_at(inicio)
		var destino := Vector2(inicio.x + 20, inicio.z)
		r.iniciar_rota(m, PackedVector2Array([destino]), Vector3(destino.x, 0, destino.y), "buscar")
		var parados := 0
		for i in 60:
			var antes: Vector3 = m.corpo.position
			r.atualizar(1.0 / 60)
			if m.corpo.position == antes:
				parados += 1
		var andou: float = Vector2(m.corpo.position.x - inicio.x, m.corpo.position.z - inicio.z).length()
		var manual: bool = m.player.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		resultados[caso] = [parados, snappedf(andou, 0.01), manual]
	# Animação: longe avança em ritmo próprio, perto pelo Godot; escondido em casa, parada.
	var casa = r.moradores[7]
	casa.corpo.hide()
	r.atualizar(1.0 / 60)
	resultados.casa = not casa.player.active
	casa.corpo.show()
	r.atualizar(1.0 / 60)
	resultados.casa = resultados.casa and casa.player.active
	var ok: bool = resultados.longe[0] >= 38 and resultados.perto[0] == 0 and resultados.longe[2] and not resultados.perto[2] and resultados.casa
	ok = ok and absf(resultados.longe[1] - resultados.perto[1]) < 0.25 * resultados.perto[1]
	print("Ritmo dos aldeões longe da câmera ", resultados, " ", ok)
	return ok

# R6 · Movimento natural: rota da grade sem zigue-zague, curva em arco (o rumo muda aos poucos),
# freio antes da curva fechada, arranque progressivo e meia-volta com passinhos no lugar.
func testar_curvas(vila) -> bool:
	var r = vila.rotinas
	r.atualizar(0.01)
	var m = r.moradores[3]
	m.esperar()
	var inicio = vila.solo_em(Vector3(40, 0, 75))
	m.corpo.position = inicio
	m.corpo.rotation.y = 0.0
	var a := Vector2i(r.plano(inicio).round())
	var grade: PackedVector2Array = r.mapa.get_point_path(a, a + Vector2i(9, 4))
	var resultados := {}
	var suave: PackedVector2Array = r.suavizar(grade, r.plano(inicio))
	resultados.menos_pontos = suave.size() < grade.size() and suave[suave.size() - 1] == grade[grade.size() - 1]
	# O alvo rápido tem que coincidir com a caminhada completa ao longo da rota,
	# mesmo na junção de dois trechos e quando o olhar já alcança o fim.
	resultados.alvos = true
	for rota in [PackedVector2Array([Vector2(3, 0)]),
			PackedVector2Array([Vector2(3, 0), Vector2(3, 1), Vector2(5, 1)])]:
		m.caminho = rota
		for x in [0.0, 0.5, 1.5, 2.4, 2.9, 3.0]:
			var base := Vector2(x, 0)
			for alcance in [0.6, 1.5, 2.5]:
				var referencia: Vector2 = r.ponto_adiante(rota, base, alcance)
				resultados.alvos = resultados.alvos and referencia.is_equal_approx(r.alvo_na_rota(m, base, alcance))
	# Uma esquina de 90°: anda 6 m em +x e depois 6 m em +z.
	var p0: Vector2 = r.plano(inicio)
	var esquina := PackedVector2Array([p0 + Vector2(6, 0), p0 + Vector2(6, 6)])
	m.corpo.rotation.y = PI / 2
	r.iniciar_rota(m, esquina, Vector3(p0.x + 6, 0, p0.y + 6), "buscar")
	var maior_virada := 0.0
	var antes: Vector2 = p0
	var rumo := INF
	var mais_lento_na_curva := INF
	var velocidades: Array[float] = []
	for i in 900:
		r.andar(m, 1.0 / 60)
		var agora: Vector2 = r.plano(m.corpo.position)
		if agora.distance_to(antes) > 0.001:
			var novo := (agora - antes).angle()
			if is_finite(rumo):
				maior_virada = maxf(maior_virada, absf(angle_difference(rumo, novo)))
			rumo = novo
		velocidades.append(m.velocidade)
		if agora.distance_to(p0 + Vector2(6, 0)) < 1.2:
			mais_lento_na_curva = minf(mais_lento_na_curva, m.velocidade)
		antes = agora
		if m.caminho.is_empty():
			break
	resultados.chegou = m.caminho.is_empty() and r.plano(m.corpo.position).distance_to(p0 + Vector2(6, 6)) < 0.05
	resultados.arco = maior_virada < 0.2
	var cruzeiro: float = velocidades.max()
	resultados.freia_na_curva = mais_lento_na_curva < cruzeiro * 0.85
	resultados.arranque = velocidades.size() > 10 and velocidades[5] < cruzeiro * 0.4
	# Meia-volta: de costas para o destino, primeiro gira no lugar, depois anda.
	m.esperar()
	m.corpo.position = inicio
	m.corpo.rotation.y = PI / 2
	r.iniciar_rota(m, PackedVector2Array([p0 + Vector2(-5, 0)]), Vector3(p0.x - 5, 0, p0.y), "buscar")
	var girou_parado := true
	for i in 12:
		r.andar(m, 1.0 / 60)
		girou_parado = girou_parado and r.plano(m.corpo.position) == p0
	resultados.meia_volta = girou_parado and not is_equal_approx(m.corpo.rotation.y, PI / 2)
	for i in 120:
		r.andar(m, 1.0 / 60)
	resultados.depois_anda = r.plano(m.corpo.position).distance_to(p0) > 0.5
	m.esperar()
	m.corpo.position = inicio
	# A parada do passeio pede 1,8 m livres de árvores e pedras (GPT, 22 dez): o que os testes anteriores
	# deixaram em cima do ponto sai dali por um instante.
	var afastadas := {}
	for n in r.reservas:
		if r.plano(n.position).distance_to(p0) < r.FOLGA_PARADA + 0.5:
			afastadas[n] = n.position
			n.position += Vector3(0, 0, 8)
	var tinha_fonte := not afastadas.is_empty()
	r.iniciar_rota(m, PackedVector2Array([p0 + Vector2.RIGHT, p0]), inicio, "passear")
	for i in 240:
		if m.caminho.is_empty():
			break
		r.andar(m, 1.0 / 60)
	resultados.dobra = m.estado == "passeio_pausa"
	for n in afastadas:
		n.position = afastadas[n]
	if tinha_fonte:
		print("Curvas: fonte perto do ponto de parada afastada durante o teste")
	var alvo := p0 + Vector2(4, 0)
	r.iniciar_rota(m, PackedVector2Array([alvo]), inicio + Vector3.RIGHT * 4, "passear")
	for i in 18:
		r.expirou(m, 0.1)
	resultados.retomou = m.retomando and m.caminho[-1] == alvo
	for i in 360:
		if m.caminho.is_empty():
			break
		r.atualizar_morador(m, 1.0 / 60, 0.0)
	resultados.desencalhou = m.estado == "passeio_pausa" and r.plano(m.corpo.position).distance_to(alvo) < 0.05
	m.esperar()
	var ok: bool = resultados.values().all(func(x): return x)
	print("Curvas e meia-volta ", resultados, " virada ", snappedf(maior_virada, 0.001), " ", ok)
	return ok

func testar_preferencia_vias(vila) -> bool:
	var r = vila.rotinas
	var c = vila.construcao
	var resultados := {}
	# Uma rua em L compensa a distância extra mesmo com uma diagonal livre.
	var a := Vector3(40, 0, 75)
	var b := Vector3(51, 0, 86)
	var x := Vector2(40, 75)
	var esquina := Vector2(51, 75)
	var y := Vector2(51, 86)
	var antes: PackedVector2Array = r.calcular_rota(a, b, "entregar", 0)
	for via in [{a=x, b=esquina, raio=1.5, pronta=true}, {a=esquina, b=y, raio=1.5, pronta=true}]:
		c.registrar_via(via)
		r.marcar_via(via)
	var rota: PackedVector2Array = r.calcular_rota(a, b, "entregar", 0)
	resultados.preferiu = rota.size() > antes.size() and rota[-1] == y
	resultados.panico = r.calcular_rota(a, b, "em_chamas", 0) == antes
	var m = r.moradores[0]
	m.esperar()
	m.corpo.position = vila.solo_em(a)
	r.iniciar_rota(m, rota, b, "entregar")
	var fora := 0
	# Escala B: aldeão mais lento, mais quadros pra percorrer a rua.
	for i in 1500:
		if m.caminho.is_empty():
			break
		r.andar(m, 1.0 / 60)
		if not c.ligado(r.plano(m.corpo.position)):
			fora += 1
	resultados.seguiu = fora == 0 and r.plano(m.corpo.position).distance_to(y) < 0.05
	var final := Vector2(55, 86)
	var incompleta: PackedVector2Array = r.calcular_rota(a, Vector3(55, 0, 86), "canteiro", 0)
	resultados.saiu = incompleta[-1] == final and not c.ligado(final) and incompleta.size() > 12
	var curta: PackedVector2Array = r.calcular_rota(Vector3(42,0,84), Vector3(44,0,84), "buscar", 0)
	resultados.sem_volta = curta.size() == 3
	var ok: bool = resultados.values().all(func(x): return x)
	print("Preferência pelas vias ", resultados, " passos fora ", fora, " ", ok)
	return ok

func casas_no_limite(r, casas: Array) -> bool:
	return casas.all(func(c): return r.ocupacao(c) <= r.vagas_de(c))

# R13 · Moradia: casa fixa e no limite, nascimento só com vaga, só o morador entra, casa perdida vira
# sem-teto na praça (com aviso), vaga nova realoja, ocupação ao apontar, save novo e save antigo lotado.
func testar_moradia() -> bool:
	var Arquivo = preload("res://arquivo.gd")
	var resultados := {}
	var caminho := "user://moradia-%d.save" % Time.get_ticks_usec()
	var jogo = await abrir_partida(caminho)
	jogo.comecar()
	var v = jogo.vila
	var r = v.rotinas
	var c = v.construcao
	r.preparar_mapa()
	var casas: Array = c.casas_em_ordem()
	resultados.inicio = r.moradores.all(func(m): return m.casa != null) and casas_no_limite(r, casas)
	for i in 40:
		nascer_um(v)
		jogo._physics_process(0.1)
	resultados.nascimento = r.moradores.size() == c.capacidade() and casas_no_limite(r, casas) and r.casa_com_vaga() == null
	# Só o próprio morador entra: quem está em casa está na porta da sua casa.
	var entradas := 0
	var alheias := 0
	for i in 1500:
		r.atualizar(0.1)
		if i % 10 == 0:
			for m in r.moradores:
				if m.estado == "em_casa":
					entradas += 1
					if r.plano(m.corpo.position).distance_to(r.plano(m.casa.global_position)) > 1.5:
						alheias += 1
	resultados.so_moradores = entradas > 0 and alheias == 0
	# Ocupação ao apontar a casa.
	var casa: Node3D = casas[1]
	var pequenos: int = r.moradores_da_casa(casa).filter(func(m): return m.crianca).size()
	# Depois disso pode vir o casal ou o bebê que mora nela, conforme o sorteio.
	resultados.apontar = r.texto_ocupacao(casa).begins_with("Casa  •  3/3 moradores" + ["", "  •  1 criança", "  •  2 crianças"][pequenos])
	# Casa perdida: os três ficam sem casa, saem para a praça e o painel avisa. Ninguém nasce.
	var antigos: Array = r.moradores_da_casa(casa)
	var dentro = antigos.filter(func(m): return m.estado == "em_casa")
	if dentro.is_empty():
		antigos[0].esperar()
		antigos[0].estado = "em_casa"
		antigos[0].corpo.hide()
		dentro = [antigos[0]]
	c.prontos.erase(casa)
	r.perder_casa(casa)
	var total: int = r.moradores.size()
	resultados.saiu_de_casa = dentro.all(func(m): return m.corpo.visible and m.estado != "em_casa")
	# Sem fontes para colher, os ociosos descansam e passeiam: dá para ver os três sentarem na praça.
	var guardadas: Dictionary = r.reservas.duplicate()
	for n in r.reservas:
		r.reservas[n] = 0
	var sentaram := {}
	var fora_da_praca := 0
	# Escala B: andando a 60%, quem estava rezando (9 a 16 s) pode chegar depois de 90 s. Espera
	# até os três sentarem, com limite de 180 s.
	for i in 1800:
		if sentaram.size() == 3 and i >= 900:
			break
		r.atualizar(0.1)
		for m in antigos:
			if m.estado == "praca":
				if m.corpo.visible and c.na_praca(r.plano(m.corpo.position), -2.0):
					sentaram[m] = true
				else:
					fora_da_praca += 1
		if i % 50 == 0:
			jogo._physics_process(0.1)
	var na_praca = antigos.filter(func(m): return m.casa == null and (m.estado == "praca" or em_passeio_ou_tarefa(m)))
	resultados.sem_casa = na_praca.size() == 3 and r.sem_teto == 3 and r.moradores.size() == total and r.painel.text.contains("Sem casa  3")
	r.reservas.merge(guardadas, true)
	resultados.praca = sentaram.size() == 3 and fora_da_praca == 0
	# Save novo: guarda a residência (-1 sem casa) e o descanso na praça.
	jogo.salvar()
	var d := Arquivo.ler(caminho)
	var pessoas: Array = Arquivo.cidade_do_jogador(d).pessoas
	resultados.save_novo = pessoas.filter(func(p): return p.casa == -1).size() == 3 and pessoas.filter(func(p): return p.casa >= 0).size() == total - 3
	# Vaga nova: ganham casa sozinhos e voltam para ela.
	c.prontos[casa] = "Casa"
	for i in 600:
		r.atualizar(0.1)
	# Um dos três pode já ter ido morar com o par em outra casa.
	resultados.realojados = r.sem_teto == 0 and antigos.all(func(m): return m.casa and m.estado != "praca") and r.ocupacao(casa) > 0 and casas_no_limite(r, casas)
	# Ganhou casa ainda a caminho da praça: troca o destino na hora, sem ir à praça primeiro.
	var andando = antigos[0]
	var casa_dele: Node3D = andando.casa.get_parent()
	andando.esperar()
	andando.casa = null
	var foi: bool = r.ir(andando, r.frente_da_casa(andando), "voltar")
	r.dar_casa(andando, casa_dele)
	resultados.realojado_a_caminho = foi and andando.estado == "voltar" and andando.alvo.is_equal_approx(r.frente_da_casa(andando))
	jogo.free()
	# Save antigo: todos numa casa só e mais gente que vagas. Redistribui e o excesso fica sem casa.
	var cidade: Dictionary = Arquivo.cidade_do_jogador(d)
	var extra := 4
	for i in extra:
		cidade.pessoas.append(cidade.pessoas[i].duplicate(true))
	for p in cidade.pessoas:
		# De antes da 4C, ninguém tinha número.
		for chave in ["id", "pais", "par", "gravidez", "pronto", "luto"]:
			p.erase(chave)
		p.casa = 0
		p.visita = {estado="em_casa", sem_tarefa=true, tempo=3.0, caminho=PackedVector2Array(), alvo=p.corpo.pose.origin}
	Arquivo.gravar(caminho, d)
	jogo = await abrir_partida(caminho)
	jogo.comecar()
	v = jogo.vila
	r = v.rotinas
	casas = v.construcao.casas_em_ordem()
	var fora = r.moradores.filter(func(m): return m.casa == null)
	var por_casa := casas.map(func(k): return r.ocupacao(k))
	resultados.migracao = casas_no_limite(r, casas) and fora.size() == extra and por_casa.all(func(n): return n == 3) and fora.all(func(m): return m.corpo.visible and m.estado != "em_casa")
	jogo.free()
	DirAccess.remove_absolute(caminho)
	var ok: bool = resultados.values().all(func(x): return x)
	print("Moradia ", resultados, " ", ok)
	return ok

func em_passeio_ou_tarefa(m) -> bool:
	return m.estado in ["passear", "passeio_pausa", "buscar", "trabalhar", "entregar", "templo", "rezar", "canteiro", "construir", "madeira_obra", "voltar", "espera", "livre"]

# Diferença entre a faixa e o chão embaixo dela, no meio e nos lados de cada triângulo.
func desvio_do_chao(vila, malha: Mesh) -> Vector2:
	var faixa := Vector2(INF, -INF)
	if malha == null:
		return faixa
	for k in malha.get_surface_count():
		var vs: PackedVector3Array = malha.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
		for i in range(0, vs.size() - 2, 3):
			for w in [Vector3(1, 1, 1) / 3, Vector3(0.5, 0.5, 0), Vector3(0, 0.5, 0.5), Vector3(0.5, 0, 0.5)]:
				var p: Vector3 = vs[i] * w.x + vs[i + 1] * w.y + vs[i + 2] * w.z
				var solo = vila.solo_em(p)
				if solo == null or solo.y < 0.8:
					continue
				faixa.x = minf(faixa.x, p.y - solo.y)
				faixa.y = maxf(faixa.y, p.y - solo.y)
	return faixa

func arrastar_da_ponta(c, ponto: Vector2) -> bool:
	# Câmera logo acima, para o clique não pegar uma construção na frente.
	var camera: Camera3D = c.vila.camera
	var antes := camera.global_transform
	var solo = c.vila.solo_em(Vector3(ponto.x, 0, ponto.y))
	camera.global_position = solo + Vector3(0.01, 60, 0)
	var pegou: bool = c.copiar(solo)
	camera.global_transform = antes
	if not pegou or c.tipo != "Estrada":
		c.cancelar()
		return false
	c.pendente = false
	c.copiando = false
	return true

# R15 · Estradas: prévia rente ao relevo (também a vermelha), ponta com folga e anel, continuar a
# estrada em obra e emenda sem quina na ponta.
func testar_estradas_r15(vila) -> bool:
	var c = vila.construcao
	var r = vila.rotinas
	r.estoque.madeira = 300
	var resultados := {}
	seed(7)
	var baixo := 0.0
	var alto := 0.0
	var vermelhas := 0
	for k in 30:
		var t := PackedVector2Array([c.cidade(randf_range(-70, 70), randf_range(-60, 60))])
		var d := Vector2.from_angle(randf() * TAU)
		var curva := randf_range(-0.12, 0.12)
		for i in 40:
			d = d.rotated(curva)
			t.append(t[-1] + d)
		c.selecionar("Estrada")
		c.inicio = t[0]
		c.trilha = t
		c.desenhar_faixa()
		for malha in [c.molde.get_child(0).mesh, c.ruim.mesh]:
			var desvio := desvio_do_chao(vila, malha)
			if is_finite(desvio.x):
				baixo = minf(baixo, desvio.x)
				alto = maxf(alto, desvio.y)
		if c.ruim.mesh != null:
			vermelhas += 1
		c.cancelar()
	resultados.relevo = baixo >= -0.12 and alto <= 0.35 and vermelhas > 0
	print("Prévia e relevo: entra %.2f m, sobe %.2f m, %d vermelhas" % [baixo, alto, vermelhas])
	# Ponta livre de uma rua de terra pronta, longe da praça.
	var achada = null
	# Item 1: no mapa novo, as pontas da rua de pedra.
	for perto in [Vector2(74,-14), Vector2(-76,10), Vector2(-4,62)] + pontas_da_rua_de_pedra(c):
		var candidata = c.ponta_perto(c.cidade(perto.x, perto.y))
		if candidata != null and candidata.direcao != Vector2.ZERO:
			achada = candidata
			break
	resultados.rua = achada != null
	if achada == null:
		print("R15 ", resultados)
		return false
	var ponta: Vector2 = achada.ponto
	var saida: Vector2 = achada.direcao
	var lado := saida.orthogonal()
	# Folga: 2,5 m ao lado da ponta ainda pega; 4 m já é arrastar a câmera.
	resultados.folga = c.origem_do_arrasto(ponta + lado * 2.5) == ponta and c.origem_do_arrasto(ponta + lado * 4.5) == null
	var solo_perto = vila.solo_em(Vector3(ponta.x + lado.x * 2, 0, ponta.y + lado.y * 2))
	# Item 28: no modo estrada, um anel fino rente ao chão na ponta.
	c.selecionar("Estrada")
	c.atualizar(solo_perto)
	var visual: MeshInstance3D = c.molde.get_child(0)
	var caixa: AABB = visual.mesh.get_aabb() if visual.mesh != null else AABB()
	var centro_anel := Vector2(caixa.get_center().x, caixa.get_center().z)
	var anel: bool = visual.visible and visual.mesh is ArrayMesh and centro_anel.distance_to(ponta) < 0.3 and caixa.size.x < 1.5 and caixa.size.y < 0.5
	anel = anel and absf(caixa.get_center().y - vila.solo_em(Vector3(ponta.x, 0, ponta.y)).y) < 0.3
	vila.tutu.menu.show()
	c.atualizar(solo_perto)
	anel = anel and not visual.visible
	vila.tutu.menu.hide()
	c.cancelar()
	resultados.anel = anel
	# Emenda sem quina: puxando de lado fora dos 45°/90° (65°), a estrada nova sai na direção da rua e
	# faz a curva (revisão do GPTÉCO, 22 dez: perto de 45°/90° ela sai em canto, ver testar_canto_da_ponta).
	var de_lado_65 := saida.rotated(deg_to_rad(65))
	resultados.emenda = arrastar_da_ponta(c, ponta + de_lado_65 * 1.5) and c.direcao_inicial.is_equal_approx(saida)
	c.modo_forcado = "assistido"
	tracar_mais(c, reta(ponta, ponta + de_lado_65 * 12))
	var primeiro: Vector2 = c.trilha[0].direction_to(c.trilha[1]) if c.trilha.size() > 1 else Vector2.ZERO
	resultados.emenda = resultados.emenda and c.trilha.size() > 3 and absf(primeiro.angle_to(saida)) <= c.GIRO_MAX + 0.01
	c.cancelar()
	# Continuar a estrada recém-projetada: a obra (ainda não pronta) já tem ponta para arrastar.
	var obra_ok := false
	for desvio in [0.0, 0.35, -0.35, 0.7, -0.7]:
		var rumo := saida.rotated(desvio)
		if not arrastar_da_ponta(c, ponta):
			break
		tracar_mais(c, reta(ponta, ponta + rumo * 12))
		if c.valido:
			c.confirmar()
			obra_ok = true
			break
		c.cancelar()
	c.cancelar()
	resultados.obra = obra_ok and not c.obras.is_empty() and not c.vias.back().pronta
	if resultados.obra:
		var fim_obra: Vector2 = c.vias.back().b
		var rumo2: Vector2 = c.vias.back().a.direction_to(fim_obra)
		resultados.continuar = arrastar_da_ponta(c, fim_obra + rumo2 * 1.0)
		tracar_mais(c, reta(fim_obra, fim_obra + rumo2 * 8))
		resultados.continuar = resultados.continuar and c.valido and c.direcao_inicial != Vector2.ZERO
		c.cancelar()
	# Estradas 2 (Jean 20 dez): sair do meio de uma rua, de través, com faixa estreita, e recusar a
	# estrada que corre por cima de outra.
	var terra: Dictionary = c.vias[1]
	var meio: Vector2
	var normal: Vector2
	var lado_livre := 0.0
	resultados.meio = false
	for via in c.vias.filter(func(v): return v.get("terra", false)):
		# Item 1: a rua de pedra do mapa novo só fica longe da praça perto das pontas.
		for t in [0.3, 0.45, 0.6, 0.75, 0.1, 0.9]:
			terra = via
			meio = via.a.lerp(via.b, t)
			normal = via.a.direction_to(via.b).orthogonal()
			if c.na_praca(meio, -14.0):
				continue
			var do_meio = c.saida_perto(meio + normal * 0.8)
			if do_meio == null or do_meio.ponto.distance_to(meio) > 0.05 or do_meio.direcao != Vector2.ZERO:
				continue
			resultados.meio = true
			for sinal in [1.0, -1.0]:
				if not arrastar_da_ponta(c, meio + normal * sinal * 0.8):
					continue
				tracar_mais(c, reta(meio, meio + (normal * sinal).rotated(0.6) * 12))
				var primeiro2: Vector2 = c.trilha[0].direction_to(c.trilha[1]) if c.trilha.size() > 1 else Vector2.ZERO
				if c.valido and absf(primeiro2.angle_to(normal * sinal)) <= c.GIRO_MAX + 0.01:
					lado_livre = sinal
					break
				c.cancelar()
			if lado_livre != 0.0:
				break
		if lado_livre != 0.0:
			break
	resultados.de_traves = lado_livre != 0.0
	var largura_ok := c.molde != null
	for tri in (triangulos_do_molde(c) if c.molde != null else []):
		# Item 3: os cantos arredondados da junção (agora também na rua de pedra) ficam fora da conta.
		var centro_tri: Vector2 = (tri[0] + tri[1] + tri[2]) / 3.0
		if c.ultimas_pecas.any(func(p): return Geometry2D.is_point_in_polygon(centro_tri, p.forma)):
			continue
		for v in tri:
			largura_ok = largura_ok and c.distancia_da_trilha(v, c.trilha) <= c.MEIA_LARGURA + 0.05
	resultados.estreita = largura_ok and c.MEIA_LARGURA < 1.0
	if c.valido:
		c.confirmar()
		resultados.estreita = resultados.estreita and c.vias.back().raio == c.MEIA_LARGURA
	c.cancelar()
	# Chegando numa rua de lado, correndo 4 m por cima dela e saindo do mesmo lado: a prévia inteira fica vermelha.
	resultados.por_cima = false
	for via in c.vias.filter(func(v): return v.get("terra", false)):
		for t in [0.4, 0.6, 0.8, 0.1, 0.9]:
			var centro_rua: Vector2 = via.a.lerp(via.b, t)
			var rumo_rua: Vector2 = via.a.direction_to(via.b)
			for sinal in [1.0, -1.0]:
				var de_lado: Vector2 = rumo_rua.orthogonal() * sinal
				var de_fora: Vector2 = centro_rua + de_lado * 6
				var volta: Vector2 = centro_rua + rumo_rua * 4
				if c.na_praca(centro_rua, -12.0) or c.ligado(de_fora, true) or c.ligado(volta + de_lado * 6, true):
					continue
				var por_cima := reta(de_fora, centro_rua)
				por_cima.append_array(reta(centro_rua, volta))
				por_cima.append_array(reta(volta, volta + de_lado * 6))
				tracar(c, de_fora, por_cima)
				var recusada: bool = not c.valido and c.motivo == "Passa por cima de outra estrada" and c.tinta.albedo_color.r > 0.9
				var andou: bool = c.comprimento_da_trilha(c.trilha) > 12
				c.cancelar()
				if andou:
					resultados.por_cima = recusada
					break
			if resultados.por_cima:
				break
		if resultados.por_cima:
			break
	var ok: bool = resultados.values().all(func(x): return x)
	print("R15 estradas ", resultados, " ", ok)
	return ok

# Item 23 (21 dez): aldeão arremessado forte morro acima não entra no terreno. No voo, o contato é
# procurado ao longo do trecho; deitado, o corpo segue o declive; ao levantar, fica em pé sobre o chão.
# Árvore e pedra jogadas na mesma encosta também param por cima.
func encosta_ingreme(vila) -> Array:
	for x in range(-150, 151, 3):
		for z in range(-150, 151, 3):
			var p = vila.solo_em(Vector3(x, 0, z))
			if p == null or p.y < 3 or vila.fixos.any(func(f: Rect2): return f.grow(6).has_point(Vector2(x, z))):
				continue
			for i in 8:
				var rumo := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8)
				var acima = vila.solo_em(p + rumo * 3)
				var abaixo = vila.solo_em(p - rumo * 4)
				if acima != null and abaixo != null and acima.y - p.y > 1.6 and p.y - abaixo.y > 1.2 and abaixo.y > 2.5:
					return [p, rumo]
	return []

func testar_encosta(vila) -> bool:
	var r = vila.rotinas
	var achada := encosta_ingreme(vila)
	if achada.is_empty():
		print("Encosta íngreme não encontrada false")
		return false
	var p: Vector3 = achada[0]
	var rumo: Vector3 = achada[1]
	var m = r.moradores[0]
	m.esperar()
	var partida = vila.solo_em(p - rumo * 4)
	m.corpo.position = partida + Vector3.UP * 1.2
	m.corpo.rotation = Vector3.ZERO
	vila.voos[m.corpo] = rumo * 22 + Vector3.UP * 4
	var resultado := {dentro_no_voo=false, cabeca=0.0, meio=0.0, raiz=0.0, inclinou=false, levantou=false}
	var caido_ha := 0.0
	for i in 400:
		if m.corpo in vila.voos:
			vila.atualizar_voos(0.02)
			var solo = vila.solo_em(m.corpo.position)
			if m.corpo in vila.voos and solo != null and m.corpo.position.y < solo.y - 0.05:
				resultado.dentro_no_voo = true
		r.atualizar(0.02)
		# A animação leva uns 0,45 s para deitar o corpo; medir só deitado.
		caido_ha = caido_ha + 0.02 if m.estado == "caido" else 0.0
		if m.estado == "caido" and m.etapa == "cair" and caido_ha > 0.5:
			var t: Transform3D = m.corpo.global_transform
			for parte in [["cabeca", Vector3(0, 0.22, 4.24)], ["meio", Vector3(0, 0.25, 2.1)], ["raiz", Vector3.ZERO]]:
				var ponto: Vector3 = t * parte[1]
				var chao = vila.solo_em(ponto)
				if chao != null:
					resultado[parte[0]] = maxf(resultado[parte[0]], chao.y - ponto.y)
			resultado.inclinou = resultado.inclinou or absf(m.corpo.rotation.x) > 0.1
		elif m.estado != "caido" and m.corpo not in vila.voos:
			resultado.levantou = m.estado != "suspenso"
			break
	var em_pe = vila.solo_em(m.corpo.position)
	var ok: bool = not resultado.dentro_no_voo and resultado.levantou and resultado.inclinou
	ok = ok and resultado.cabeca < 0.15 and resultado.meio < 0.15 and resultado.raiz < 0.01
	ok = ok and em_pe != null and m.corpo.position.y >= em_pe.y - 0.01 and m.corpo.rotation.x == 0 and m.corpo.rotation.z == 0
	print("Aldeão na encosta ", resultado, " ", ok)
	# Pedra e árvore na mesma encosta: em nenhum quadro entram no chão (podem rolar morro abaixo).
	var pedra: Node3D = r.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb") and n not in vila.voos)[0]
	var arvore: Node3D = r.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb") and n not in vila.voos and n != vila.tutu.carga)[0]
	var enterrou := {pedra=0.0, arvore=0.0}
	for item in [["pedra", pedra], ["arvore", arvore]]:
		var objeto: Node3D = item[1]
		objeto.position = partida + Vector3.UP * 1.2
		objeto.rotation = Vector3.ZERO
		vila.voos[objeto] = rumo * 16 + Vector3.UP * 3
		await andar_fisica(vila, 900, objeto, func():
			if is_instance_valid(objeto):
				var chao = vila.solo_em(objeto.position)
				if chao != null and chao.y > 1:
					enterrou[item[0]] = maxf(enterrou[item[0]], chao.y - objeto.position.y))
	var pedra_ok: bool = enterrou.pedra < 0.3
	var arvore_ok: bool = enterrou.arvore < 0.3
	print("Pedra e árvore na encosta ", enterrou, " ", pedra_ok and arvore_ok)
	return ok and pedra_ok and arvore_ok

func andar_fisica(vila, quadros: int, objeto: Node3D, cada := Callable()) -> void:
	for i in quadros:
		if not is_instance_valid(objeto) or objeto not in vila.voos:
			return
		await physics_frame
		if not vila.is_physics_processing():
			vila.atualizar_voos(1.0 / 60)
			vila.arvores.atualizar(1.0 / 60)
		if cada.is_valid():
			cada.call()

# Item 19 (Jean 21 dez): sem parede invisível em volta das casas. A física bate na casa de verdade
# (girada, até o telhado): pedra por cima do telhado passa, pedra baixa bate e volta, e o canto do
# retângulo do lote (fora das paredes da casa girada) não bloqueia.
func testar_parede_das_casas(vila) -> bool:
	var r = vila.rotinas
	var resultados := {}
	var casa: Node3D = vila.construcao.casas_em_ordem()[0]
	var lote: Rect2
	for f: Rect2 in vila.fixos:
		if f.has_point(r.plano(casa.global_position)):
			lote = f
	var solidos: Dictionary = vila.solidos_dos_lotes()
	resultados.casa_solida = solidos.has(lote)
	if not resultados.casa_solida:
		print("Parede das casas ", resultados, " false")
		return false
	var s: Dictionary = solidos[lote]
	var topo: float = s.centro.y + s.meia.y
	resultados.altura_da_casa = s.meia.y * 2 > 2.0 and s.meia.y * 2 < 4.5 and s.giro.is_equal_approx(casa.global_transform.basis.orthonormalized())
	# Canto do retângulo do lote, fora das paredes da casa girada: livre.
	var canto: Vector2 = lote.position + Vector2(0.12, 0.12)
	resultados.canto_livre = not vila.bate_no_lote(lote, Rect2(canto - Vector2.ONE * 0.05, Vector2.ONE * 0.1))
	var pedra: Node3D = r.reservas.keys().filter(func(n): return is_instance_valid(n) and n in vila.caixas and n.scene_file_path.ends_with("/pedra.glb") and n not in vila.voos).front()
	var guardada: Vector3 = pedra.position
	var centro := Vector2(s.centro.x, s.centro.z)
	# Por cima do telhado (abaixo dos 8 m que antes bloqueavam): passa pro outro lado.
	var lado := Vector2(s.giro.x.x, s.giro.x.z).normalized()
	var passou := false
	var bateu_baixo := true
	# O que os testes anteriores deixaram em volta da casa (a árvore arremessada nela, aldeões) sai do
	# caminho por um instante: aqui vale só a casa.
	var em_volta := {}
	for n: Node3D in vila.caixas:
		if n != pedra and Vector2(n.position.x, n.position.z).distance_to(centro) < 12:
			em_volta[n] = n.position
			n.position.y += 100
	for caso in ["alto", "baixo"]:
		var de: Vector2 = centro + lado * 7
		var solo_de = vila.solo_em(Vector3(de.x, 0, de.y))
		# Alto: uns 2,5 m acima do telhado e rápido (antes, até 8 m do chão batia no retângulo do lote).
		pedra.position = Vector3(de.x, (topo + 2.5) if caso == "alto" else (solo_de.y + 0.6), de.y)
		vila.voos[pedra] = Vector3(-lado.x * 20, 4.0, -lado.y * 20) if caso == "alto" else Vector3(-lado.x * 13, 0.5, -lado.y * 13)
		var cruzou := false
		for i in 400:
			if pedra not in vila.voos:
				break
			# Só esta pedra (testes anteriores podem deixar outros objetos nos voos).
			await passo_da_pedra(vila, pedra)
			var aqui := Vector2(pedra.position.x, pedra.position.z)
			if (aqui - centro).dot(lado) < -s.meia.x:
				cruzou = true
				break
		vila.voos.erase(pedra)
		vila.arvores.esquecer(pedra)
		if caso == "alto":
			passou = cruzou
		else:
			bateu_baixo = not cruzou
	# Caindo em cima do telhado: não afunda na casa, escorrega pra fora e para no chão.
	var afundou := false
	pedra.position = s.centro + Vector3.UP * (s.meia.y + 3.0)
	vila.voos[pedra] = Vector3(0.2, 0, 0.1)
	for i in 600:
		if pedra not in vila.voos:
			break
		await passo_da_pedra(vila, pedra)
		var meio: Vector3 = pedra.to_global(vila.caixas[pedra].get_center())
		afundou = afundou or dentro_da_casa(vila, lote, meio, 0.1)
	resultados.telhado = not afundou and pedra not in vila.voos and not dentro_da_casa(vila, lote, pedra.position + Vector3.UP * 0.2, 0.0)
	vila.voos.erase(pedra)
	vila.arvores.esquecer(pedra)
	# Parada encostada na parede, no canto do retângulo do lote (fora da casa girada): não é empurrada.
	resultados.sem_teleporte = not vila.bate_no_lote(lote, Rect2(lote.position + Vector2(0.05, 0.05), Vector2(0.3, 0.3))) and vila.bate_no_lote(lote, Rect2(centro - Vector2(0.2, 0.2), Vector2(0.4, 0.4)))
	pedra.position = guardada
	for n in em_volta:
		n.position = em_volta[n]
	resultados.passa_por_cima = passou
	resultados.bate_embaixo = bateu_baixo
	var ok: bool = resultados.values().all(func(x): return x)
	print("Parede das casas ", resultados, " ", ok)
	return ok

# Item 8 (Jean 21 dez): pilha, árvore ou pedra solta em cima de prédio pronto fica no chão ao lado dele,
# encostada, do lado de onde veio a mão. A árvore parada pela física em cima do telhado também desce.
func testar_nada_dentro_de_predio(vila) -> bool:
	var r = vila.rotinas
	var resultados := {}
	# A casa mais longe do Tutu (perto dele, ele come a árvore solta) e dos armazéns (lá é entrega).
	var casas: Array = vila.construcao.casas_em_ordem()
	casas.sort_custom(func(a, b): return a.global_position.distance_to(vila.tutu.corpo.position) > b.global_position.distance_to(vila.tutu.corpo.position))
	casas = casas.filter(func(c): return vila.armazens.proximo(r.plano(c.global_position)) == null)
	var casa: Node3D = casas[0]
	var lote: Rect2
	for f: Rect2 in vila.fixos:
		if f.has_point(r.plano(casa.global_position)) and (lote == Rect2() or f.get_area() < lote.get_area()):
			lote = f
	var s: Dictionary = vila.solidos_dos_lotes()[lote]
	var centro := Vector2(s.centro.x, s.centro.z)
	var chao_meio = vila.solo_em(Vector3(centro.x, 0, centro.y))
	var lado_mao: Vector2 = centro + Vector2(s.giro.z.x, s.giro.z.z).normalized() * 0.6
	var chao_mao = vila.solo_em(Vector3(lado_mao.x, 0, lado_mao.y))
	var encostado := func(p: Vector3) -> bool:
		var d := Vector2(p.x, p.z).distance_to(centro)
		return not dentro_da_casa(vila, lote, p + Vector3.UP * 0.1, 0.0) and d < s.meia.x * 1.5 + 2.5 and absf(p.y - vila.solo_em(p).y) < 1.0
	# Pilha de madeira e de pedra.
	for tipo in ["madeira", "pedra"]:
		var pilha: MeshInstance3D = vila.lenha.criar(chao_meio, 3, false, tipo)
		vila.lenha.soltar(pilha, chao_mao)
		resultados["pilha_" + tipo] = encostado.call(pilha.position) and vila.lenha.pilhas[pilha].quantidade == 3
		# Do lado de onde veio a mão.
		resultados["pilha_" + tipo] = resultados["pilha_" + tipo] and (Vector2(pilha.position.x, pilha.position.z) - centro).dot(lado_mao - centro) > 0
		vila.lenha.pilhas[pilha].quantidade = 0
		vila.lenha.atualizar(pilha)
	# Revisão do GPT (22 dez): soltas no mesmo ponto do telhado, duas pilhas de madeira se juntam (cabe);
	# cheias, a segunda vai pra outro lugar; a de pedra não fica em cima da de madeira.
	var limite: int = vila.lenha.MAX_PILHA
	var madeira_a: MeshInstance3D = vila.lenha.criar(chao_meio, 3, false, "madeira")
	vila.lenha.soltar(madeira_a, chao_mao)
	var madeira_b: MeshInstance3D = vila.lenha.criar(chao_meio, 3, false, "madeira")
	vila.lenha.soltar(madeira_b, chao_mao)
	resultados.junta_mesma = madeira_a in vila.lenha.pilhas and vila.lenha.pilhas[madeira_a].quantidade == 6 and madeira_b not in vila.lenha.pilhas
	var pedras_p: MeshInstance3D = vila.lenha.criar(chao_meio, 3, false, "pedra")
	vila.lenha.soltar(pedras_p, chao_mao)
	var cheia: MeshInstance3D = vila.lenha.criar(chao_meio, limite, false, "madeira")
	vila.lenha.soltar(cheia, chao_mao)
	var sobra_cheia: int = vila.lenha.pilhas[cheia].quantidade if cheia in vila.lenha.pilhas else 0
	resultados.completa_e_sobra = vila.lenha.pilhas[madeira_a].quantidade == limite and sobra_cheia == 6
	var sobrepostas := false
	var postas: Array = [madeira_a, pedras_p] + ([cheia] if cheia in vila.lenha.pilhas else [])
	for i in postas.size():
		resultados["encostada_%d" % i] = encostado.call(postas[i].position)
		for k in range(i + 1, postas.size()):
			sobrepostas = sobrepostas or vila.area(postas[i], postas[i].position).intersects(vila.area(postas[k], postas[k].position))
	resultados.sem_sobrepor = not sobrepostas
	for pilha in postas:
		vila.lenha.pilhas[pilha].quantidade = 0
		vila.lenha.atualizar(pilha)
	# Pedra e árvore soltas paradas em cima da casa.
	var pedra: Node3D = r.reservas.keys().filter(func(n): return is_instance_valid(n) and n in vila.caixas and n.scene_file_path.ends_with("/pedra.glb") and n not in vila.voos).back()
	var arvore: Node3D = r.reservas.keys().filter(func(n): return is_instance_valid(n) and n in vila.caixas and not n.scene_file_path.ends_with("/pedra.glb") and n not in vila.voos and r.reservas[n] > 0).back()
	for objeto in [pedra, arvore]:
		var antes: Vector3 = objeto.position
		var giro_antes: Vector3 = objeto.rotation
		objeto.position = chao_mao
		vila.pousar(objeto, chao_mao, Vector3.ZERO)
		resultados["solta_" + ("pedra" if objeto == pedra else "arvore")] = objeto in vila.caixas and encostado.call(objeto.position) and not vila.sobreposto_na_fisica(objeto)
		if not resultados["solta_" + ("pedra" if objeto == pedra else "arvore")]:
			print("Solta ", objeto.name, " em ", objeto.position, " centro ", s.centro, " caixas ", objeto in vila.caixas, " dentro ", dentro_da_casa(vila, lote, objeto.position + Vector3.UP * 0.1, 0.0), " sobreposto ", vila.sobreposto_na_fisica(objeto), " tutu ", vila.tutu.corpo.position)
		vila.lenha.liberar(objeto)
		objeto.position = antes
		objeto.rotation = giro_antes
	# Árvore parada pela física deitada em cima do telhado: desce pro chão ao lado, deitada, fora da casa.
	var antes_arvore: Vector3 = arvore.position
	var giro_arvore: Vector3 = arvore.rotation
	# Inclinada (a física a deixou meio de pé, apoiada na beira do telhado): desce deitada.
	arvore.rotation = Vector3(0, 0.4, PI / 4)
	arvore.position = s.centro + Vector3.UP * (s.meia.y + 0.3) - arvore.basis.y * vila.caixas[arvore].end.y * arvore.scale.y * 0.5
	vila.pousar(arvore, arvore.position, Vector3.ZERO, false, true, true)
	var meio_arvore: Vector3 = arvore.to_global(vila.caixas[arvore].get_center())
	resultados.desce_do_telhado = vila.arvore_deitada(arvore) and not dentro_da_casa(vila, lote, meio_arvore - Vector3.UP * 0.5, 0.0) and arvore.position.y < vila.solo_em(arvore.position).y + 1.5 and not vila.sobreposto_na_fisica(arvore)
	vila.lenha.liberar(arvore)
	arvore.position = antes_arvore
	arvore.rotation = giro_arvore
	var ok: bool = resultados.values().all(func(x): return x)
	print("Nada dentro de prédio pronto ", resultados, " ", ok)
	return ok

# Item 27 (Jean 21 dez): força = peso × velocidade. Fraca: cambaleia no lugar, sem mexer o alinhamento,
# e volta ao que fazia. Forte: cai como antes e o alinhamento cai. Colisão de verdade: pedra caindo em
# cima da cabeça acerta e quica pro lado; pedra que pousa a 2 m dele não faz nada.
func testar_impacto_de_pedra(vila) -> bool:
	var r = vila.rotinas
	var resultados := {}
	var m = r.moradores[2]
	var campo = vila.solo_em(Vector3(40, 0, 75))
	var alinhamento: int = vila.deus.alinhamento
	# Fraca, andando: para, balança, não sai do lugar, e volta a andar.
	m.esperar()
	m.corpo.position = campo
	# Rota reta à mão, como em testar_curvas (a grade desta ilha já passou por muitos testes).
	var p0: Vector2 = r.plano(campo)
	r.iniciar_rota(m, PackedVector2Array([p0 + Vector2(6, 0)]), campo + Vector3(6, 0, 0), "passear")
	r.atualizar_morador(m, 0.1, 0.0)
	var efeito: String = vila.impacto_de_pedra(m, Vector3(0, -2, 6), 0.3)
	var parado_em: Vector3 = m.corpo.position
	var balancou := false
	var mexeu := false
	for i in 6:
		r.atualizar_morador(m, 0.1, 0.0)
		balancou = balancou or absf(m.corpo.rotation.x) > 0.05 or absf(m.corpo.rotation.z) > 0.05
		mexeu = mexeu or m.corpo.position.distance_to(parado_em) > 0.001
	for i in 6:
		r.atualizar_morador(m, 0.1, 0.0)
	resultados.cambaleia = efeito == "cambaleio" and balancou and not mexeu and m.cambaleio == 0.0 and m.estado == "passear"
	resultados.volta_em_pe = is_zero_approx(m.corpo.rotation.x) and is_zero_approx(m.corpo.rotation.z)
	resultados.segue = m.corpo.position.distance_to(parado_em) > 0.05
	resultados.cambaleio_sem_alinhamento = vila.deus.alinhamento == alinhamento
	# Muito fraca: nada.
	m.esperar()
	resultados.leve_nada = vila.impacto_de_pedra(m, Vector3(0, -1, 1), 0.2) == "" and m.cambaleio == 0.0
	# Forte: cai e o alinhamento cai.
	m.esperar()
	resultados.forte_cai = vila.impacto_de_pedra(m, Vector3(0, -12, 8), 0.6) == "queda" and m.estado == "caido" and vila.deus.alinhamento < alinhamento
	acompanhar_queda(vila, m, 6)
	vila.deus.mudar(alinhamento - vila.deus.alinhamento)
	# Colisão de verdade: pesada caindo de 4 m em cima dele acerta e quica pro lado.
	var pedra: Node3D = r.reservas.keys().filter(func(n): return is_instance_valid(n) and n in vila.caixas and n.scene_file_path.ends_with("/pedra.glb") and n not in vila.voos and vila.mao.peso_da_pedra(n, vila.caixas[n]) > 0.4).front()
	var guardada: Vector3 = pedra.position
	# Uma batida por aldeão a cada 0,4 s: o relógio anda entre os casos.
	vila.tempo += 1.0
	m.esperar()
	m.corpo.position = campo
	pedra.position = campo + Vector3.UP * 4.5
	vila.voos[pedra] = Vector3.ZERO
	for i in 600:
		if pedra not in vila.voos:
			break
		await passo_da_pedra(vila, pedra)
	resultados.cai_de_cima = m.estado == "caido" or m.cambaleio > 0
	var longe_dele := Vector2(pedra.position.x - m.corpo.position.x, pedra.position.z - m.corpo.position.z).length()
	resultados.quica_pro_lado = pedra not in vila.voos and longe_dele > 0.45 * Escala.ALDEAO + 0.3
	vila.voos.erase(pedra)
	vila.arvores.esquecer(pedra)
	acompanhar_queda(vila, m, 6)
	vila.deus.mudar(alinhamento - vila.deus.alinhamento)
	# Revisão do GPT (22 dez): arremesso começando quase encostado no aldeão (0,1 a 1,5 m) não atravessa.
	var de_perto := {}
	var batidas_seguidas := 0
	for distancia in [0.1, 0.2, 0.4, 1.5]:
		vila.tempo += 1.0
		m.esperar()
		m.corpo.position = campo
		var rumo := Vector3(1, 0, 0)
		pedra.position = campo - rumo * distancia + Vector3.UP * 0.6
		vila.voos[pedra] = rumo * 14
		for i in 120:
			if pedra not in vila.voos or m.estado == "caido":
				break
			await passo_da_pedra(vila, pedra)
		de_perto[distancia] = m.estado == "caido"
		# Depois de quicar nele, a pedra (ainda encostada) não bate de novo e vai embora.
		var bateu_de_novo := false
		for i in 30:
			if pedra not in vila.voos:
				break
			var estado_antes: String = m.estado
			m.esperar()
			await passo_da_pedra(vila, pedra)
			bateu_de_novo = bateu_de_novo or m.estado == "caido" or m.cambaleio > 0
		if bateu_de_novo:
			batidas_seguidas += 1
		vila.voos.erase(pedra)
		vila.arvores.esquecer(pedra)
		acompanhar_queda(vila, m, 6)
		vila.deus.mudar(alinhamento - vila.deus.alinhamento)
	print("Pedra arremessada de perto: ", de_perto)
	# Revisão do GPT (22 dez): quicando entre dois aldeões, a pedra acerta cada um no máximo uma vez a cada
	# 0,4 s (antes guardava só o último e voltava a acertar o primeiro).
	var outro = r.moradores[0] if r.moradores[0] != m else r.moradores[1]
	m.esperar()
	outro.esperar()
	m.corpo.position = campo
	outro.corpo.position = vila.solo_em(campo + Vector3(1.1, 0, 0))
	vila.tempo += 1.0
	pedra.position = campo + Vector3(0.55, 0.6, 0)
	vila.voos[pedra] = Vector3(-14, 0, 0)
	var contatos := {m.corpo.get_instance_id(): 0, outro.corpo.get_instance_id(): 0}
	var vistos := {}
	for i in 24:
		if pedra not in vila.voos:
			break
		vila.tempo += 1.0 / 60
		await passo_da_pedra(vila, pedra)
		var batidas: Dictionary = pedra.get_meta("batidas", {})
		for id in contatos:
			if batidas.has(id) and batidas[id] != vistos.get(id, -1.0):
				vistos[id] = batidas[id]
				contatos[id] += 1
	vila.voos.erase(pedra)
	vila.arvores.esquecer(pedra)
	print("Pedra entre dois aldeões, contatos em 0,4 s: ", contatos.values())
	resultados.entre_dois = contatos.values().all(func(n): return n <= 1) and contatos.values().any(func(n): return n == 1)
	acompanhar_queda(vila, m, 6)
	acompanhar_queda(vila, outro, 6)
	vila.deus.mudar(alinhamento - vila.deus.alinhamento)
	resultados.de_perto_nao_atravessa = de_perto.values().all(func(x): return x) and batidas_seguidas == 0
	# Arremessada pousando a 2 m dele, sem tocar: nada (antes derrubava a até 2,6 m).
	m.esperar()
	m.corpo.position = campo
	pedra.position = campo + Vector3(-2.0, 0.3, 0)
	vila.pousar(pedra, vila.solo_em(pedra.position), Vector3(0, -15, 3), false, true)
	resultados.perto_sem_tocar = m.estado != "caido" and m.cambaleio == 0.0
	pedra.position = guardada
	vila.deus.mudar(alinhamento - vila.deus.alinhamento)
	var ok: bool = resultados.values().all(func(x): return x)
	print("Impacto de pedra ", resultados, " ", ok)
	return ok

# Item 2 (Jean 21 dez): a mão inteira (da ponta ao punho) passa por cima de telhados, copas, pedras e
# da encosta, sobe e desce suave, e desce até o que vai pegar.
func parte_de_baixo_da_mao(rig) -> float:
	var menor := INF
	for desvio in rig.embaixo_da_mao:
		menor = minf(menor, rig.ponto.y + desvio.y)
	return menor

func pairar(vila, rig, chao: Vector3, quadros: int) -> float:
	var maior_pulo := 0.0
	for i in quadros:
		var antes: float = rig.ponto.y if is_finite(rig.ponto.y) else 0.0
		vila.tempo += 1.0 / 60
		rig.atualizar(vila, chao, 1.0 / 60)
		if i > 0 or is_finite(antes):
			maior_pulo = maxf(maior_pulo, absf(rig.ponto.y - antes))
	return maior_pulo

func testar_mao_por_cima(vila) -> bool:
	var r = vila.rotinas
	var rig = vila.mao
	var resultados := {}
	vila.destacar(null)
	var segurado_antes = vila.segurado
	vila.segurado = null
	# Começa na grama, longe de tudo.
	var grama = vila.solo_em(Vector3(40, 0, 75))
	pairar(vila, rig, grama, 90)
	# Telhado de uma casa: a parte de baixo da mão fica acima dele, sem pulo de um quadro pro outro.
	var casa: Node3D = vila.construcao.casas_em_ordem()[0]
	var lote: Rect2
	for f: Rect2 in vila.fixos:
		if f.has_point(r.plano(casa.global_position)) and (lote == Rect2() or f.get_area() < lote.get_area()):
			lote = f
	var s: Dictionary = vila.solidos_dos_lotes()[lote]
	var topo: float = s.centro.y + s.meia.y
	var chao_casa = vila.solo_em(s.centro)
	pairar(vila, rig, chao_casa - Vector3(3, 0, 0), 60)
	var pulo := pairar(vila, rig, chao_casa, 90)
	# Cada ponto de baixo da mão que fica em cima da casa está acima do telhado (o punho pode passar do lado).
	var por_cima := true
	var em_cima_da_casa := 0
	for desvio in rig.embaixo_da_mao:
		var q: Vector3 = rig.ponto + desvio
		var l: Vector3 = s.inversa * (q - s.centro)
		if absf(l.x) < s.meia.x and absf(l.z) < s.meia.z:
			em_cima_da_casa += 1
			por_cima = por_cima and q.y > topo + 0.1
	resultados.telhado = por_cima and em_cima_da_casa > 0
	resultados.suave = pulo < 0.6
	# Árvore em pé: a mão sobe por cima da copa. Acesa (a mão vai pegar), ela desce até a árvore.
	var em_pe: Array = r.reservas.keys().filter(func(n): return is_instance_valid(n) and n in vila.caixas and not n.scene_file_path.ends_with("/pedra.glb") and n not in vila.voos and not vila.arvore_deitada(n) and Vector2(n.position.x, n.position.z).distance_to(Vector2(s.centro.x, s.centro.z)) > 12)
	if em_pe.is_empty():
		print("Mão por cima: sem árvore em pé")
		return false
	var arvore: Node3D = em_pe.front()
	var copa: float = (arvore.global_transform * vila.caixas[arvore]).end.y
	pairar(vila, rig, vila.solo_em(arvore.position), 120)
	# Cada ponto de baixo da mão que fica em cima da árvore está acima da copa (o punho pode passar do lado).
	var caixa_arvore: AABB = arvore.global_transform * vila.caixas[arvore]
	var sobre_a_copa := 0
	var acima_da_copa := true
	for desvio in rig.embaixo_da_mao:
		var q: Vector3 = rig.ponto + desvio
		if Rect2(caixa_arvore.position.x, caixa_arvore.position.z, caixa_arvore.size.x, caixa_arvore.size.z).has_point(Vector2(q.x, q.z)):
			sobre_a_copa += 1
			acima_da_copa = acima_da_copa and q.y > copa + 0.1
	resultados.copa = acima_da_copa and sobre_a_copa > 0
	vila.iluminado = arvore
	pairar(vila, rig, vila.solo_em(arvore.position), 120)
	resultados.desce_pra_pegar = rig.ponto.y < copa
	vila.iluminado = null
	# Segurando uma pedra por cima da casa: a pedra (pendurada embaixo da mão) também passa por cima.
	var pedra: Node3D = r.reservas.keys().filter(func(n): return is_instance_valid(n) and n in vila.caixas and n.scene_file_path.ends_with("/pedra.glb") and n not in vila.voos).front()
	var lugar_da_pedra: Vector3 = pedra.position
	vila.segurado = pedra
	vila.origem = pedra.position
	pairar(vila, rig, chao_casa - Vector3(4, 0, 0), 60)
	pairar(vila, rig, chao_casa, 120)
	resultados.segurando_por_cima = (pedra.global_transform * vila.caixas[pedra]).position.y > topo + 0.05
	vila.segurado = null
	pairar(vila, rig, grama, 30)
	pedra.position = lugar_da_pedra
	# Encosta: nenhum ponto de baixo da mão (até o punho) entra no morro.
	var encosta := Vector3.INF
	var maior := 0.0
	for x in range(-150, 150, 6):
		for z in range(-150, 150, 6):
			var a = vila.solo_em(Vector3(x, 0, z))
			var b = vila.solo_em(Vector3(x + 3, 0, z))
			if a != null and b != null and a.y > 2 and absf(b.y - a.y) > maior and not vila.fixos.any(func(f: Rect2): return f.grow(8).has_point(Vector2(x, z))):
				maior = absf(b.y - a.y)
				encosta = a
	pairar(vila, rig, encosta, 120)
	var dentro_do_morro := false
	for desvio in rig.embaixo_da_mao:
		var q: Vector3 = rig.ponto + desvio
		var chao = vila.solo_em(q)
		dentro_do_morro = dentro_do_morro or (chao != null and q.y < chao.y + 0.05)
	resultados.encosta = encosta != Vector3.INF and not dentro_do_morro
	# Revisão do GPTÉCO (22 dez): puxando o mapa com a mão em cima da casa, a mão apoia no telhado; em cima
	# do templo, na cúpula; na grama, agarra a terra (sem subir). A âncora do arrasto não muda.
	vila.ancora = chao_casa
	pairar(vila, rig, chao_casa, 120)
	var telhado_puxando := true
	var sobre_casa := 0
	for desvio in rig.embaixo_da_mao:
		var q: Vector3 = rig.ponto + desvio
		var l: Vector3 = s.inversa * (q - s.centro)
		if absf(l.x) < s.meia.x and absf(l.z) < s.meia.z:
			sobre_casa += 1
			telhado_puxando = telhado_puxando and q.y > topo + 0.1
	resultados.puxando_no_telhado = telhado_puxando and sobre_casa > 0 and vila.ancora == chao_casa
	# A árvore da praça, no lugar do templo.
	var templo: Node3D = vila.desejos.no
	var chao_templo = vila.solo_em(templo.position)
	vila.ancora = chao_templo
	pairar(vila, rig, chao_templo, 150)
	var cupula: float = vila.desejos.volume()[1]
	resultados.puxando_na_cupula = rig.ponto.y > cupula - 0.3
	print("Puxando na árvore da praça: mão ", snappedf(rig.ponto.y - chao_templo.y, 0.01), " m acima do chão, cúpula a ", snappedf(cupula - chao_templo.y, 0.01))
	# Terra limpa: nada (árvore, pedra, pilha, prédio) a menos de 9 m.
	var terra = null
	for x in range(-120, 120, 7):
		for z in range(-120, 120, 7):
			var q = vila.solo_em(Vector3(x, 0, z))
			if q == null or q.y < 2 or vila.fixos.any(func(f: Rect2): return f.grow(9).has_point(Vector2(x, z))):
				continue
			if vila.caixas.keys().any(func(n): return is_instance_valid(n) and Vector2(n.position.x - x, n.position.z - z).length() < 9):
				continue
			terra = q
			break
		if terra != null:
			break
	vila.ancora = terra
	pairar(vila, rig, terra, 150)
	resultados.puxando_na_terra = terra != null and rig.acima < 0.05
	vila.ancora = null
	pairar(vila, rig, grama, 30)
	# Apontando (obra), a ponta fica no ponto, mesmo sobre o telhado (a obra não vai em cima de casa).
	vila.construcao.tipo = "Casa"
	pairar(vila, rig, chao_casa, 60)
	resultados.apontar_no_ponto = absf(rig.acima) < 0.01
	# Item 20: na estrada, na grama, a ponta do indicador fica no ponto do mouse e o punho no alto.
	vila.construcao.tipo = "Estrada"
	pairar(vila, rig, grama, 60)
	var dedo: Vector3 = rig.ossos.to_global(rig.ossos.get_bone_global_pose(rig.INDICADOR) * rig.PONTA_DO_INDICADOR)
	var punho: Vector3 = rig.ossos.to_global(Vector3(0, 0, 0.8))
	resultados.dedo_no_ponto = dedo.distance_to(grama + Vector3.UP * rig.ALTURA_APONTANDO) < 0.05 and punho.y > dedo.y + 0.5
	print("Dedo ", dedo - grama, " punho ", punho - grama)
	vila.construcao.tipo = ""
	pairar(vila, rig, grama, 90)
	vila.segurado = segurado_antes
	var ok: bool = resultados.values().all(func(x): return x)
	print("Mão por cima ", resultados, " encosta ", snappedf(maior, 0.1), " ", ok)
	return ok

# Item 29 (Jean 21 dez): com o mouse sobre o menu do Tutu (ou na beirada dele), a mão fica no último
# ponto de verdade do mundo; o Tutu seguindo não corre atrás do fundo da ilha.
func testar_mao_no_menu(vila) -> bool:
	var t = vila.tutu
	var resultados := {}
	var cursor_antes: Vector2 = vila.cursor
	var perto_do_tutu: Vector3 = t.corpo.position + Vector3(3, 0, 0)
	vila.cursor = vila.camera.unproject_position(perto_do_tutu)
	var real = vila.terreno()
	resultados.real = real != null and Vector2(real.x - perto_do_tutu.x, real.z - perto_do_tutu.z).length() < 1.5
	t.menu.show()
	t.menu.reset_size()
	t.posicionar_menu()
	var caixa: Rect2 = t.menu.get_global_rect()
	resultados.menu_aberto = t.menu.visible and caixa.has_area()
	var dentro := []
	for ponto in [caixa.get_center(), caixa.position + Vector2(2, 2), caixa.end + Vector2(10, 10)]:
		vila.cursor = ponto
		dentro.append(vila.terreno())
	resultados.congela = dentro.all(func(q): return q == real)
	# O Tutu seguindo vai pro ponto congelado, não pro fundo.
	var seguir_antes: float = t.seguir
	t.seguir = 5.0
	t.replanejar = 0.0
	t.atualizar(0.1, vila.terreno())
	t.seguir = seguir_antes
	resultados.seguir_perto = t.caminho.is_empty() or Vector2(t.caminho[-1].x, t.caminho[-1].y).distance_to(Vector2(real.x, real.z)) < 4.0
	t.parar()
	# Revisão do GPT (22 dez): clicar em Seguir fecha o menu com o cursor guardado ainda na beirada dele.
	# O ponto continua congelado e o Tutu seguindo não sai pro fundo até o mouse mexer sobre o mundo.
	vila.cursor = caixa.end + Vector2(10, 10)
	vila.terreno()
	t.menu.hide()
	var depois_de_fechar = vila.terreno()
	t.seguir = 5.0
	t.replanejar = 0.0
	t.atualizar(0.1, vila.terreno())
	t.seguir = seguir_antes
	resultados.fechou_e_continua = depois_de_fechar == real and (t.caminho.is_empty() or Vector2(t.caminho[-1].x, t.caminho[-1].y).distance_to(Vector2(real.x, real.z)) < 4.0)
	t.parar()
	# Revisão do GPT (22 dez): o movimento na beirada do menu ainda na fila (antes do passo de física) e o
	# clique em Seguir no mesmo intervalo. O movimento pendente da interface é descartado ao fechar.
	t.menu.show()
	t.menu.reset_size()
	t.posicionar_menu()
	vila.cursor = caixa.get_center()
	vila.terreno()
	var na_fila := InputEventMouseMotion.new()
	na_fila.position = t.menu.get_global_rect().end + Vector2(8, 8)
	vila.eventos.append(na_fila)
	t.chamar_tutu()
	vila._physics_process(1.0 / 60)
	var depois_da_fila = vila.terreno()
	t.atualizar(0.1, depois_da_fila)
	resultados.fila_descartada = depois_da_fila == real and (t.caminho.is_empty() or Vector2(t.caminho[-1].x, t.caminho[-1].y).distance_to(Vector2(real.x, real.z)) < 4.0)
	t.seguir = seguir_antes
	t.parar()
	# Mexendo a câmera (teclado), o ponto também volta a valer.
	var alvo_antes: Vector3 = vila.alvo
	vila.cursor = caixa.end + Vector2(10, 10)
	vila.terreno()
	vila.congelado_ate_mexer = true
	vila.camera_ao_congelar = vila.camera.global_transform
	vila.alvo += Vector3(6, 0, 0)
	vila.atualizar_camera()
	resultados.camera_solta = not vila.congelado_ate_mexer or vila.terreno() != real
	vila.alvo = alvo_antes
	vila.atualizar_camera()
	vila.congelado_ate_mexer = true
	# Mexendo o mouse sobre o mundo, volta a valer o ponto de verdade.
	var movimento := InputEventMouseMotion.new()
	movimento.position = caixa.get_center()
	vila.mouse(movimento)
	var sem_menu = vila.terreno()
	resultados.sem_menu_volta = sem_menu != null and sem_menu != real
	vila.cursor = cursor_antes
	var ok: bool = resultados.values().all(func(x): return x)
	print("Mão no menu do Tutu ", resultados, " ", ok)
	return ok

func dentro_da_casa(vila, lote: Rect2, ponto: Vector3, folga: float) -> bool:
	var s: Dictionary = vila.solidos_dos_lotes().get(lote, {})
	if s.is_empty():
		return lote.grow(-folga).has_point(Vector2(ponto.x, ponto.z))
	var l: Vector3 = s.giro.inverse() * (ponto - s.centro)
	return absf(l.x) < s.meia.x - folga and absf(l.z) < s.meia.z - folga and ponto.y < s.centro.y + s.meia.y

# R14 · Árvore com corpo rígido: bate na casa sem entrar no lote, entrega no depósito, fica para a
# coleta onde parou e não deixa corpo físico nem caixas provisórias para trás.
func testar_arvore_rigida(vila) -> bool:
	var r = vila.rotinas
	var resultados := {}
	var arvores: Array = r.reservas.keys().filter(func(n): return vila.arvores.usa_corpo(n) and n not in vila.voos and n != vila.tutu.carga)
	var casa: Node3D = vila.get_node("Casa1")
	var lote: Rect2
	for f: Rect2 in vila.fixos:
		if f.has_point(r.plano(casa.position)):
			lote = f
	var a: Node3D = arvores[0]
	var achou := false
	for i in 12:
		var rumo := Vector2.RIGHT.rotated(TAU * i / 12)
		var q: Vector2 = lote.get_center() + rumo * 11
		var solo = vila.solo_em(Vector3(q.x, 0, q.y))
		if solo == null or vila.fixos.any(func(f: Rect2): return f.grow(2).has_point(q)):
			continue
		a.position = solo + Vector3.UP * 0.5
		a.rotation = Vector3.ZERO
		vila.voos[a] = Vector3(-rumo.x * 16, 3, -rumo.y * 16)
		achou = true
		break
	var dentro := [false]
	# Item 19: vale a casa de verdade (girada), não o retângulo do lote alinhado ao mundo.
	await andar_fisica(vila, 900, a, func(): dentro[0] = dentro[0] or dentro_da_casa(vila, lote, a.position, 0.3))
	resultados.casa = achou and not dentro[0] and a not in vila.voos and not dentro_da_casa(vila, lote, a.position, 0.3)
	# Parada, continua sendo fonte para a coleta e para o Tutu, sem corpo nem obstáculos sobrando.
	resultados.coleta = a in r.reservas and r.reservas[a] > 0 and vila.tutu.disponivel(a)
	var corpos_vivos: int = vila.find_children("CorpoDaArvore*", "RigidBody3D", false, false).filter(func(n): return not n.is_queued_for_deletion()).size()
	resultados.limpo = a not in vila.arvores.corpos and corpos_vivos == vila.arvores.corpos.size() and vila.arvores.corpos.keys().all(func(n): return n in vila.voos)
	resultados.limpo = resultados.limpo and (vila.arvores.obstaculos == null) == vila.arvores.corpos.is_empty()
	# Solta em cima do depósito: entrega 4 de madeira.
	var b: Node3D = arvores[1]
	var madeira: int = r.estoque.madeira
	b.position = vila.get_node("Deposito").position + Vector3(1.5, 4, 0)
	b.rotation = Vector3.ZERO
	vila.voos[b] = Vector3.ZERO
	await andar_fisica(vila, 600, b)
	resultados.deposito = r.estoque.madeira == madeira + 4 and b not in r.reservas
	# Parada apoiada 4,5 m acima do chão (base para fora de um barranco): sai da física e fica ali.
	var apoiada: Node3D = r.reservas.keys().filter(func(n): return vila.arvores.usa_corpo(n) and n not in vila.voos and n != a and n != b).front()
	var chao_dela: Vector3 = apoiada.position
	apoiada.position = chao_dela + Vector3.UP * 4.5
	apoiada.rotation = Vector3(0, 0, PI / 2)
	vila.voos[apoiada] = Vector3.ZERO
	vila.atualizar_voos(1.0 / 60)
	vila.arvores.corpos[apoiada].corpo.freeze = true
	await andar_fisica(vila, 240, apoiada)
	resultados.apoiada = apoiada not in vila.voos and apoiada not in vila.arvores.corpos and apoiada.position.y > chao_dela.y + 4.0
	var ok: bool = resultados.values().all(func(x): return x)
	print("Árvore com corpo rígido ", resultados, " ", ok)
	return ok

# Fora de lotes e de outras pedras depois do voo. A árvore do corpo rígido (R14) tem a copa
# redonda: a caixa deitada é bem maior que ela, então vale a base do tronco e o centro da copa.
func fora_da_fisica(vila, objeto: Node3D) -> bool:
	if not vila.arvores.usa_corpo(objeto) or vila.arvores.e_pedra(objeto):
		return not vila.sobreposto_na_fisica(objeto)
	var caixa: AABB = vila.caixas[objeto]
	for ponto in [objeto.position, objeto.to_global(Vector3(0, caixa.end.y * 0.65, 0))]:
		if vila.fixos.any(func(f: Rect2): return f.has_point(Vector2(ponto.x, ponto.z))):
			return false
	return true

# R17 · Caminho da porta: rua pronta a 1,5 m da porta gera o caminho de terra até ela, rente ao chão,
# preferido pelos aldeões. A 5,5 m não gera. Some com a casa.
func testar_caminho_da_porta(vila) -> bool:
	var c = vila.construcao
	var r = vila.rotinas
	r.preparar_mapa()
	var resultados := {}
	print("Casas do mapa com caminho da porta: ", c.caminhos.size())
	var casas: Array = c.casas_em_ordem()
	var casa: Node3D = casas[0]
	c.remover_caminho(casa)
	var entrada: Node3D = c.ponto_de_uso(casa, "entrada")
	var porta := Vector2(entrada.global_position.x, entrada.global_position.z)
	var frente: Vector2 = Vector2(casa.global_position.x, casa.global_position.z).direction_to(porta)
	var eixo: Vector2 = porta + frente * (1.5 + c.MEIA_LARGURA)
	var rua := {a=eixo - frente.orthogonal() * 6, b=eixo + frente.orthogonal() * 6, raio=c.MEIA_LARGURA, pronta=true, primeira=false, ultima=false}
	c.registrar_via(rua)
	resultados.criou = c.criar_caminho(casa) and casa in c.caminhos
	if resultados.criou:
		var dados: Dictionary = c.caminhos[casa]
		var vs: PackedVector3Array = dados.malha.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var rente := vs.size() > 0
		for v in vs:
			var solo = vila.solo_em(v)
			rente = rente and solo != null and absf(v.y - solo.y - 0.07) < 0.02
		resultados.rente = rente
		var fim: Vector2 = dados.via.b
		resultados.ate_a_rua = fim.distance_to(Geometry2D.get_closest_point_to_segment(fim, rua.a, rua.b)) < rua.raio and dados.via.a.distance_to(porta) < 0.01
		var meio := Vector2i(porta.lerp(fim, 0.5).round())
		resultados.preferido = r.mapa.get_point_weight_scale(meio) < r.CUSTO_GRAMA * 0.94
		resultados.estreito = c.LARGURA_CAMINHO < c.MEIA_LARGURA * 2
	# Rua longe da porta (5,5 m da beira): nada de caminho.
	var outra: Node3D = casas[1]
	c.remover_caminho(outra)
	var entrada2: Node3D = c.ponto_de_uso(outra, "entrada")
	var porta2 := Vector2(entrada2.global_position.x, entrada2.global_position.z)
	var frente2: Vector2 = Vector2(outra.global_position.x, outra.global_position.z).direction_to(porta2)
	var longe: Vector2 = porta2 + frente2 * (5.5 + c.MEIA_LARGURA)
	# As ruas do mapa já passam perto dela: só a rua longe vale, por um instante.
	var prontas: Array = c.vias.filter(func(v): return v.pronta)
	for v in prontas:
		v.pronta = false
	c.registrar_via({a=longe - frente2.orthogonal() * 6, b=longe + frente2.orthogonal() * 6, raio=c.MEIA_LARGURA, pronta=true, primeira=false, ultima=false})
	resultados.longe = not c.criar_caminho(outra) and outra not in c.caminhos
	for v in prontas:
		v.pronta = true
	resultados.longe = resultados.longe and c.criar_caminho(outra)
	# Some com a casa.
	c.remover_caminho(casa)
	resultados.some = casa not in c.caminhos
	var ok: bool = resultados.values().all(func(x): return x)
	print("Caminho da porta ", resultados, " ", ok)
	return ok

# Regarrar (Jean 20 dez): árvore rolando, pedra voando e aldeão no ar podem ser pegos de novo no meio
# do movimento. A velocidade some, o corpo rígido da árvore é desligado e soltar segue a regra normal.
func testar_regarrar(vila) -> bool:
	var r = vila.rotinas
	var resultados := {}
	var Arquivo = preload("res://arquivo.gd")
	var arvores: Array = r.reservas.keys().filter(func(n): return vila.arvores.usa_corpo(n) and n not in vila.voos and n != vila.tutu.carga)
	var arvore: Node3D = arvores[0]
	arvore.position = vila.solo_em(arvore.position) + Vector3.UP * 4
	arvore.rotation = Vector3.ZERO
	vila.voos[arvore] = Vector3(6, 2, 0)
	for i in 8:
		await physics_frame
		if not vila.is_physics_processing():
			vila.atualizar_voos(1.0 / 60)
	var rolando: bool = arvore in vila.voos and arvore in vila.arvores.corpos
	resultados.arvore = rolando and pegar_arvore(vila, arvore) and arvore not in vila.voos and arvore not in vila.arvores.corpos
	resultados.arvore = resultados.arvore and vila.pego_no_ar and arvore.basis.y.normalized().y > 0.99
	# Salvo com ela na mão: volta a cair de onde foi pega.
	resultados.save = Arquivo.corpo(vila, arvore).voo == Vector3.ZERO
	# Soltar parada: cai sem velocidade (nada de arremesso sozinho) e para onde a física deixar.
	vila.cancelar()
	resultados.sem_impulso = arvore in vila.voos and vila.voos[arvore] == Vector3.ZERO
	await assentar(vila, arvore)
	resultados.sem_impulso = resultados.sem_impulso and arvore not in vila.voos
	# Pedra voando.
	var pedra: Node3D = r.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb") and n != vila.tutu.carga)[0]
	pedra.position = vila.solo_em(pedra.position) + Vector3.UP * 5
	vila.voos[pedra] = Vector3(3, 4, 0)
	for i in 3:
		vila.atualizar_voos(1.0 / 60)
	resultados.pedra = pedra in vila.voos and pegar_arvore(vila, pedra) and pedra not in vila.voos and vila.segurado == pedra
	# Focar fora (Esc do menu): pega no ar volta a cair em vez de ficar parada no ar.
	vila.cancelar(true)
	resultados.restaura = pedra in vila.voos and vila.voos[pedra] == Vector3.ZERO and vila.segurado == null
	await assentar(vila, pedra)
	# Aldeão no ar.
	var m = r.moradores.filter(func(x): return x.corpo.visible and x.corpo not in vila.voos and x.estado != "caido")[0]
	m.corpo.position += Vector3.UP * 4
	vila.voos[m.corpo] = Vector3(2, 6, 0)
	for i in 3:
		vila.atualizar_voos(1.0 / 60)
	resultados.aldeao = m.corpo in vila.voos and pegar_arvore(vila, m.corpo) and m.corpo not in vila.voos and vila.segurado == m.corpo
	vila.cancelar()
	await assentar(vila, m.corpo)
	var ok: bool = resultados.values().all(func(x): return x)
	print("Regarrar no meio do movimento ", resultados, " ", ok)
	return ok

# Rotas por atividade (Jean 20 dez): todo aldeão no campo precisa de motivo. Mede, por atividade,
# a parte dos passos fora da rua (estrada pronta, praça ou caminho da porta, com 0,3 m de folga).
func grupo_da_rota(estado: String) -> String:
	match estado:
		"passear":
			return "passear"
		"voltar":
			return "voltar"
		"buscar":
			return "coletar"
		"entregar", "madeira_obra", "canteiro", "templo":
			return "trabalhar"
		"fugir", "em_chamas":
			return "fugir"
	return ""

func na_rua_do_teste(v, p: Vector2) -> bool:
	var c = v.construcao
	if c.na_praca(p, -0.3):
		return true
	var faixas: Array = c.vias.filter(func(x): return x.pronta)
	faixas.append_array(c.caminhos.values().map(func(x): return x.via))
	for via in faixas:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, via.a, via.b)) <= via.raio + 0.3:
			return true
	return false

# Revisão do GPT (22 dez): conta a distância da casa do próprio aldeão, não de qualquer casa no caminho.
func perto_de_casa(m, p: Vector2) -> bool:
	return m.casa != null and is_instance_valid(m.casa) and p.distance_to(Vector2(m.casa.global_position.x, m.casa.global_position.z)) < 10.0

func testar_rotas_por_atividade() -> bool:
	var caminho := "user://rotas-%d.save" % Time.get_ticks_usec()
	var jogo = await abrir_partida(caminho)
	jogo.comecar()
	var v = jogo.vila
	var r = v.rotinas
	var c = v.construcao
	r.preparar_mapa()
	r.quadro_forcado = 8.0
	var resultados := {}
	var casas = c.casas_em_ordem()
	while r.moradores.size() < 30:
		r.nascer(casas[r.moradores.size() % casas.size()])
	# Passos andando (rota não vazia, corpo à vista), por atividade: [total, fora da rua].
	var passos := {}
	var fora_perto_de_casa := 0
	var voltas_perto_de_casa := 0
	# Item 32a: trecho de passeio que sai da rua e vai a um ponto da rua fica na rua ([passos, fora]).
	var trecho := {}
	var rua_a_rua := [0, 0]
	# 150 s com árvores para coletar, depois 300 s sem tarefa (tempo livre, passeio).
	for i in 4500:
		if i == 1500:
			for n in r.reservas:
				r.reservas[n] = 0
		r.atualizar(0.1)
		for m in r.moradores:
			var grupo := grupo_da_rota(m.estado)
			if grupo == "" or m.caminho.is_empty() or not m.corpo.visible:
				continue
			var conta: Array = passos.get_or_add(grupo, [0, 0])
			conta[0] += 1
			var aqui: Vector2 = r.plano(m.corpo.position)
			if grupo == "passear":
				var alvo: Vector2 = r.plano(m.alvo)
				if not trecho.has(m) or trecho[m].alvo != alvo:
					trecho[m] = {alvo = alvo, rua = na_rua_do_teste(v, aqui) and (c.ligado(alvo) or r.pisa_na_rede(alvo))}
				if trecho[m].rua:
					rua_a_rua[0] += 1
					if not na_rua_do_teste(v, aqui):
						rua_a_rua[1] += 1
			if not na_rua_do_teste(v, aqui):
				conta[1] += 1
				# Item 1: no mapa novo só há a rua de pedra; quem volta do campo atravessa a grama. O que
				# conta é não sair da rua já perto de casa (até 10 m da casa dele).
				if grupo == "voltar" and perto_de_casa(m, r.plano(m.corpo.position)):
					fora_perto_de_casa += 1
			if grupo == "voltar" and perto_de_casa(m, r.plano(m.corpo.position)):
				voltas_perto_de_casa += 1
	var fora := {}
	for grupo in passos:
		fora[grupo] = snappedf(100.0 * passos[grupo][1] / maxi(1, passos[grupo][0]), 0.1)
	print("Passos fora da rua por atividade (%): ", fora, " passos: ", passos)
	# Item 32a: o passeio pode ir à grama dos arredores, mas de rua a rua ele não sai da rua.
	print("Passeio de rua a rua: ", rua_a_rua[0], " passos, ", rua_a_rua[1], " fora da rua")
	resultados.passeio_na_rua = passos.has("passear") and rua_a_rua[0] > 100 and 100.0 * rua_a_rua[1] / rua_a_rua[0] <= 3.0
	if v.mapa >= 2:
		# Perto da própria casa (até 10 m) a volta é pela rua (GPT mediu 0 a 0,43%); no total, a grama do campo
		# até a vila (antes 3%, com as ruas de terra; no mapa novo uns 8 a 10%) fica abaixo de 15%.
		resultados.volta_na_rua = passos.has("voltar") and voltas_perto_de_casa > 100 and 100.0 * fora_perto_de_casa / voltas_perto_de_casa <= 1.0 and fora.voltar <= 15.0
		print("Volta fora da rua perto de casa: ", fora_perto_de_casa, " de ", voltas_perto_de_casa)
	else:
		resultados.volta_na_rua = passos.has("voltar") and fora.voltar <= 3.0
	# Destinos de passeio na rede: perto até 25 m, longe até 90 m, sempre ligados à praça; estrada isolada nunca entra.
	resultados.raio = is_equal_approx(r.PASSEIO_RAIO, 25.0) and is_equal_approx(r.PASSEIO_LONGE, 90.0)
	# Pontos dos arredores: chão firme longe da água, fora de lotes, ruas e obras, perto da vila.
	var arredores_ok := true
	var achados := 0
	for k in 150:
		var q = r.ponto_nos_arredores(c.CENTRO)
		if q == null:
			continue
		achados += 1
		var celula := Vector2i(q.round())
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				arredores_ok = arredores_ok and not r.mapa.is_point_solid(celula + Vector2i(dx, dz))
		arredores_ok = arredores_ok and not c.ligado(q, true) and not v.fixos.any(func(f): return f.has_point(q)) and q.distance_to(c.CENTRO) <= r.ARREDORES_MAXIMO
	resultados.arredores = achados > 100 and arredores_ok
	# Preferir a rua: de um ponto da praça até a grama além da ponta da rua de pedra, a maior parte do
	# caminho vai pela rua, e o fim chega perto do destino.
	var ponta := Vector2.INF
	for via in c.vias:
		if via.pronta:
			for q in [via.a, via.b]:
				if ponta == Vector2.INF or q.distance_to(c.CENTRO) > ponta.distance_to(c.CENTRO):
					ponta = q
	var na_grama := Vector2.INF
	if ponta != Vector2.INF:
		var rumo: Vector2 = c.CENTRO.direction_to(ponta)
		for d in [8.0, 10.0, 12.0, 6.0, 14.0]:
			for lado in [6.0, -6.0, 9.0, -9.0, 4.0, -4.0]:
				var q: Vector2 = ponta + rumo * d + rumo.orthogonal() * lado
				if na_grama == Vector2.INF and r.livre_para_passeio(q):
					na_grama = q
	var prefere_rua := false
	if na_grama != Vector2.INF:
		var de := Vector2i(r.perto(c.CENTRO))
		var rota: PackedVector2Array = r.rota_de_passeio(de, r.perto(na_grama))
		var na_via := 0.0
		var total := 0.0
		var anterior := Vector2(de)
		for q in rota:
			var trecho_len := anterior.distance_to(q)
			total += trecho_len
			if na_rua_do_teste(v, anterior.lerp(q, 0.5)):
				na_via += trecho_len
			anterior = q
		prefere_rua = not rota.is_empty() and rota[-1].distance_to(na_grama) < 2.0 and na_via >= total * 0.6
		print("Passeio até a grama além da rua: ", snappedf(na_via, 0.1), " m na rua de ", snappedf(total, 0.1))
	resultados.prefere_rua = prefere_rua
	# A borda custa mais na rua e na grade geral. Na fuga só conta a distância.
	var bordas := 0
	var pesos_ok := true
	for p in r.vias_da_celula:
		var peso: float = r.mapa.get_point_weight_scale(p)
		if peso > 1.0 and peso < r.CUSTO_GRAMA and not r.rede.is_point_solid(p):
			bordas += 1
			pesos_ok = pesos_ok and is_equal_approx(r.rede.get_point_weight_scale(p), peso) and is_equal_approx(r.emergencia.get_point_weight_scale(p), 1.0)
	resultados.centro_da_rua = bordas > 0 and pesos_ok
	var isolada := {}
	for x in range(-60, 61, 6):
		for z in range(-60, 61, 6):
			var q := Vector2(x, z)
			var a := q + Vector2(-5, 0)
			var b := q + Vector2(5, 0)
			if not isolada.is_empty() or c.na_praca(q, -15):
				continue
			var longe: bool = c.vias.all(func(x): return q.distance_to(Geometry2D.get_closest_point_to_segment(q, x.a, x.b)) > 12) \
					and c.caminhos.values().all(func(x): return q.distance_to(x.via.a) > 12)
			var chao: bool = [a, q, b].all(func(p): var s = v.solo_em(Vector3(p.x, 0, p.y)); return s != null and s.y >= 0.8)
			if longe and chao and q.distance_to(c.CENTRO) < 45:
				isolada = {a=a, b=b, raio=c.MEIA_LARGURA, pronta=true, primeira=false, ultima=false}
	resultados.achou_isolada = not isolada.is_empty()
	if not isolada.is_empty():
		c.registrar_via(isolada)
		r.marcar_via(isolada)
		var meio: Vector2 = isolada.a.lerp(isolada.b, 0.5)
		var nunca := true
		var ligados := true
		for k in 60:
			for q in r.pontos_de_passeio(meio):
				nunca = nunca and q.distance_to(Geometry2D.get_closest_point_to_segment(q, isolada.a, isolada.b)) > isolada.raio + 0.5
				ligados = ligados and r.ligado_a_praca(q) and q.distance_to(meio) <= r.PASSEIO_RAIO * 1.5
		resultados.isolada_fora = nunca and ligados
		# Do meio da estrada isolada não há passeio pela rede até a praça... só se houver ligação.
		resultados.sem_rota_isolada = r.rota_pela_rede(Vector2i(meio.round()), Vector2i(c.CENTRO.round()), true).is_empty()
	# Coletar continua direto: a rota até uma árvore no campo não dá a volta pela rua.
	var m = r.moradores[0]
	m.esperar()
	for n in r.reservas:
		r.reservas[n] = 12
	var arvore: Node3D = r.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("pedra.glb"))[0]
	var origem: Vector3 = m.corpo.position
	var direta: PackedVector2Array = r.mapa.get_point_path(r.perto(r.plano(origem)), r.perto(r.plano(arvore.position), 1.0))
	var coleta: PackedVector2Array = r.calcular_rota(origem, arvore.position, "buscar", 1.0)
	resultados.coleta_direta = coleta == direta
	var ok: bool = resultados.values().all(func(x): return x)
	print("Rotas por atividade ", resultados, " ", ok)
	jogo.free()
	DirAccess.remove_absolute(caminho)
	return ok

# Ladrilho da malha de uma estrada no ponto p (interpolado no triângulo que o contém), ou null.
func uv_na_malha(malha: Mesh, p: Vector2) -> Variant:
	for k in malha.get_surface_count():
		var dados := malha.surface_get_arrays(k)
		var vs: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = dados[Mesh.ARRAY_TEX_UV]
		for i in range(0, vs.size() - 2, 3):
			var a := Vector2(vs[i].x, vs[i].z)
			var b := Vector2(vs[i+1].x, vs[i+1].z)
			var c := Vector2(vs[i+2].x, vs[i+2].z)
			var area := (b - a).cross(c - a)
			if absf(area) < 1e-6:
				continue
			var w1 := (p - a).cross(c - a) / (b - a).cross(c - a)
			var w2 := (b - a).cross(p - a) / area
			var w0 := 1.0 - w1 - w2
			if w0 >= -0.001 and w1 >= -0.001 and w2 >= -0.001:
				return uvs[i] * w0 + uvs[i+1] * w1 + uvs[i+2] * w2
	return null

# Junção em T contínua (Jean 20 dez): saindo do meio de uma estrada construída, os cantos arredondados
# continuam o ladrilho dela, a faixa nova não fica por cima deles, e cancelar devolve a antiga inteira.
# O save refaz os cantos.
# Item 1: pontas da rua de pedra no plano da cidade (no mapa antigo as trilhas continuam a rua).
func pontas_da_rua_de_pedra(c) -> Array:
	if c.vila.mapa < 2:
		return []
	var meia: float = c.RUA_DE_PEDRA[1] * Escala.PRACA
	return [Vector2(meia, 0), Vector2(-meia, 0)]

func testar_juncao_continua(vila) -> bool:
	var c = vila.construcao
	var r = vila.rotinas
	r.estoque.madeira = 100
	var resultados := {}
	# Uma estrada reta pronta, longe da praça, saindo de uma rua de terra.
	var antiga := {}
	for via in c.vias.filter(func(v): return v.get("terra", false)):
		# Item 1: a rua de pedra do mapa novo só fica longe da praça perto das pontas.
		for t in [0.3, 0.5, 0.7, 0.15, 0.85]:
			var s: Vector2 = via.a.lerp(via.b, t)
			if c.na_praca(s, -10.0):
				continue
			var n: Vector2 = via.a.direction_to(via.b).orthogonal()
			for lado in [1.0, -1.0]:
				tracar(c, s, reta(s, s + n * lado * 16))
				if concluir_estrada(c):
					antiga = c.historico.back()
					break
				c.cancelar()
			if not antiga.is_empty():
				break
		if not antiga.is_empty():
			break
	resultados.antiga = not antiga.is_empty() and antiga.trechos > 1 and antiga.modelo.get_child(0).mesh.get_surface_count() == 1
	if antiga.is_empty():
		print("Junção contínua ", resultados)
		return false
	var trilha: PackedVector2Array = antiga.trilha
	var rumo: Vector2 = trilha[0].direction_to(trilha[trilha.size() - 1])
	var meio: Vector2 = trilha[0] + rumo * 10
	var malha_antiga: Mesh = antiga.modelo.get_child(0).mesh
	var vertices_antes: int = 0
	for k in malha_antiga.get_surface_count():
		vertices_antes += malha_antiga.surface_get_array_len(k)
	resultados.cantos = false
	for lado in [1.0, -1.0]:
		var sai: Vector2 = rumo.orthogonal() * lado
		tracar(c, meio, reta(meio, meio + sai * 10))
		if c.valido and not c.ultimas_pecas.is_empty():
			resultados.cantos = true
			break
		c.cancelar()
	if not resultados.cantos:
		print("Junção contínua ", resultados)
		return false
	var peca: Dictionary = c.ultimas_pecas[0]
	# Na beira da antiga, o ladrilho do canto é o mesmo da antiga.
	var continua := 0
	var diferente := 0
	for i in peca.forma.size():
		var q: Vector2 = peca.forma[i]
		var no_eixo := Geometry2D.get_closest_point_to_segment(q, trilha[0], trilha[trilha.size() - 1])
		if absf(q.distance_to(no_eixo) - c.MEIA_LARGURA) > 0.02:
			continue
		var dentro: Vector2 = q + (no_eixo - q).normalized() * 0.01
		var uv = uv_na_malha(malha_antiga, dentro)
		if uv == null:
			continue
		if (uv as Vector2).distance_to(peca.uvs[i]) < 0.02:
			continua += 1
		else:
			diferente += 1
	resultados.ladrilho = continua >= 2 and diferente == 0
	# A faixa nova não fica por cima dos cantos.
	var por_cima := 0.0
	for tri in triangulos_do_molde(c):
		var centro: Vector2 = (tri[0] + tri[1] + tri[2]) / 3.0
		if Geometry2D.is_point_in_polygon(centro, peca.forma):
			por_cima += absf((tri[1] - tri[0]).cross(tri[2] - tri[0])) / 2.0
	var do_canto := 0.0
	for i in peca.forma.size():
		do_canto += peca.forma[i].cross(peca.forma[(i + 1) % peca.forma.size()]) / 2.0
	# Só os triângulos do próprio canto ficam dentro dele: a área deles é a do canto, uma vez.
	resultados.sem_sobrepor = absf(por_cima - absf(do_canto)) < 0.01
	# Cancelar: a antiga fica como era.
	c.cancelar()
	var vertices_depois: int = 0
	for k in malha_antiga.get_surface_count():
		vertices_depois += malha_antiga.surface_get_array_len(k)
	resultados.restaura = vertices_depois == vertices_antes
	# Item 3: canto na altura da rua antiga (um fio acima), e a peça segue a rua curva.
	for lado in [1.0, -1.0]:
		tracar(c, meio, reta(meio, meio + rumo.orthogonal() * lado * 10))
		if c.valido and not c.ultimas_pecas.is_empty():
			break
		c.cancelar()
	var altura_ok: bool = not c.ultimas_pecas.is_empty()
	for p in c.ultimas_pecas:
		for i in p.forma.size():
			var y = altura_na_malha(malha_antiga, p.forma[i] + (meio - p.forma[i]).normalized() * 0.02)
			if y != null:
				altura_ok = altura_ok and absf(p.pontos[i].y - y - 0.006) < 0.03
	resultados.altura_do_canto = altura_ok
	c.cancelar()
	resultados.curva = false
	var fim: Vector2 = trilha[trilha.size() - 1]
	for lado in [1.0, -1.0]:
		var centro: Vector2 = fim + rumo.orthogonal() * lado * 9.0
		var arco := reta(fim, fim + rumo * 0.5)
		for i in range(1, 25):
			arco.append(centro + (fim - centro).rotated(-lado * PI / 2 * i / 24.0))
		tracar(c, fim, arco)
		if not concluir_estrada(c):
			c.cancelar()
			continue
		var curva: Dictionary = c.historico.back()
		var t2: PackedVector2Array = curva.trilha
		var no_meio: Vector2 = t2[t2.size() / 2]
		var para_fora: Vector2 = centro.direction_to(no_meio)
		tracar(c, no_meio, reta(no_meio, no_meio + para_fora * 9))
		if c.valido and not c.ultimas_pecas.is_empty():
			var na_beira := true
			for p in c.ultimas_pecas:
				for q in [p.forma[0], p.forma[p.forma.size() - 1]]:
					var menor := INF
					for k in range(1, t2.size()):
						menor = minf(menor, q.distance_to(Geometry2D.get_closest_point_to_segment(q, t2[k - 1], t2[k])))
					na_beira = na_beira and absf(menor - c.MEIA_LARGURA) < 0.12
			resultados.curva = na_beira
		c.cancelar()
		break
	# Item 3: saindo do meio da rua de pedra do mapa novo (fora da praça), também com cantos.
	if vila.mapa >= 2:
		resultados.rua_de_pedra = false
		for x in [22.0, -25.0, 18.0, 27.0, -28.0]:
			for lado in [10.0, -10.0]:
				var na_rua: Vector2 = c.cidade(x, 0)
				tracar(c, na_rua, reta(na_rua, c.cidade(x, lado)))
				resultados.rua_de_pedra = resultados.rua_de_pedra or (c.valido and not c.ultimas_pecas.is_empty())
				c.cancelar()
	var ok: bool = resultados.values().all(func(x): return x)
	print("Junção contínua ", resultados, " ", ok)
	return ok

func altura_na_malha(malha: Mesh, p: Vector2) -> Variant:
	for k in malha.get_surface_count():
		var dados := malha.surface_get_arrays(k)
		var vs: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
		for i in range(0, vs.size() - 2, 3):
			var a := Vector2(vs[i].x, vs[i].z)
			var b := Vector2(vs[i+1].x, vs[i+1].z)
			var cc := Vector2(vs[i+2].x, vs[i+2].z)
			var area := (b - a).cross(cc - a)
			if absf(area) < 1e-6:
				continue
			var w1 := (p - a).cross(cc - a) / area
			var w2 := (b - a).cross(p - a) / area
			var w0 := 1.0 - w1 - w2
			if w0 >= -0.001 and w1 >= -0.001 and w2 >= -0.001:
				return vs[i].y * w0 + vs[i+1].y * w1 + vs[i+2].y * w2
	return null

# Assistência de traçado (Jean 20 dez): tremida não entorta, desvio grande vira curva, encaixe em 90°,
# Shift livre, Ctrl reta perfeita, paralela a rua vizinha e guia pontilhada dourada.
func direcoes_da_trilha(c) -> Array:
	var lista := []
	for i in range(1, c.trilha.size()):
		lista.append(c.trilha[i-1].direction_to(c.trilha[i]))
	return lista

# Revisão do GPTÉCO (22 dez): da ponta de uma rua, mirando perto de 90° ou 45° (até 12° fora), a estrada
# nova sai em canto; fora disso (65°), curva. Recuo da prévia: voltando contra o sentido do traçado apaga
# além dos últimos 6 m; cruzando o traçado de lado, não apaga.
func testar_canto_da_ponta(vila) -> bool:
	var c = vila.construcao
	vila.rotinas.estoque.madeira = 300
	var resultados := {}
	var achada = null
	for perto in pontas_da_rua_de_pedra(c):
		var candidata = c.ponta_perto(c.cidade(perto.x, perto.y))
		if candidata != null and candidata.direcao != Vector2.ZERO:
			achada = candidata
			break
	if achada == null:
		print("Canto da ponta: sem ponta de rua")
		return false
	var ponta: Vector2 = achada.ponto
	var saida: Vector2 = achada.direcao
	for caso in [[90.0, 98.0, 90.0], [-90.0, -96.0, -90.0], [45.0, 50.0, 45.0]]:
		var mira := saida.rotated(deg_to_rad(caso[1]))
		if not arrastar_da_ponta(c, ponta):
			resultados["canto_%d" % caso[0]] = false
			continue
		c.modo_forcado = "assistido"
		tracar_mais(c, reta(ponta, ponta + mira * 10))
		var primeiro: Vector2 = c.trilha[0].direction_to(c.trilha[1]) if c.trilha.size() > 1 else Vector2.ZERO
		resultados["canto_%d" % caso[0]] = c.trilha.size() >= 8 and absf(rad_to_deg(saida.angle_to(primeiro)) - caso[2]) < 0.5 and c.trava == ""
		# Revisão do GPTÉCO (save do Jean): nenhum canto da junção passa além da ponta da rua antiga
		# pra fora da lateral da nova (era um bico de 0,8 m).
		var bico := 0.0
		for peca in c.ultimas_pecas:
			for q: Vector2 in peca.forma:
				for via in c.vias:
					if via.a.distance_to(ponta) > 0.6 and via.b.distance_to(ponta) > 0.6:
						continue
					var ab: Vector2 = via.b - via.a
					var t: float = (q - via.a).dot(ab) / ab.length_squared()
					var alem: bool = (t > 1.0 and via.b.distance_to(ponta) <= 0.6) or (t < 0.0 and via.a.distance_to(ponta) <= 0.6)
					if alem:
						bico = maxf(bico, c.distancia_da_trilha(q, c.trilha) - c.MEIA_LARGURA)
		resultados["sem_bico_%d" % caso[0]] = bico < 0.05
		if bico >= 0.05:
			print("Bico do canto %d: %.2f m" % [caso[0], bico])
		c.cancelar()
	# Revisão do GPTÉCO (save do Jean): ponta parada 0,34 m antes da praça, vindo na direção dela, entra
	# 0,5 m na praça ao confirmar (sem o vão nos lados). Ponta que passa de lado, longe da beira, fica.
	var beira: Vector2 = c.cidade(c.PRACA.position.x, c.PRACA.get_center().y)
	var fora_da_praca: Vector2 = c.cidade(-1.0, 0.0) - c.cidade(0.0, 0.0)
	c.trilha = PackedVector2Array([beira + fora_da_praca * 12.0, beira + fora_da_praca * 0.34])
	var encostou: bool = c.encostar_na_praca() and c.na_praca(c.trilha[1]) and not c.na_praca(c.trilha[1], 0.6) and c.trilha[0].distance_to(beira) > 11.0
	var de_lado: Vector2 = c.cidade(c.PRACA.position.x - 3.0, c.PRACA.get_center().y)
	c.trilha = PackedVector2Array([de_lado, de_lado + (c.cidade(0.0, 1.0) - c.cidade(0.0, 0.0)) * 10.0])
	resultados.encosta_na_praca = encostou and not c.encostar_na_praca()
	c.trilha = PackedVector2Array()
	# 65°: fora dos encaixes, curva saindo na direção da rua.
	if arrastar_da_ponta(c, ponta):
		c.modo_forcado = "assistido"
		tracar_mais(c, reta(ponta, ponta + saida.rotated(deg_to_rad(65)) * 12))
		var primeiro: Vector2 = c.trilha[0].direction_to(c.trilha[1]) if c.trilha.size() > 1 else Vector2.ZERO
		resultados.curva_65 = c.trilha.size() > 3 and absf(primeiro.angle_to(saida)) <= c.GIRO_MAX + 0.01
		c.cancelar()
	# Ctrl continua dando a reta exata em 90°.
	if arrastar_da_ponta(c, ponta):
		c.modo_forcado = "reta"
		tracar_mais(c, reta(ponta, ponta + saida.rotated(deg_to_rad(90)) * 10))
		var primeiro: Vector2 = c.trilha[0].direction_to(c.trilha[1]) if c.trilha.size() > 1 else Vector2.ZERO
		resultados.ctrl_90 = absf(rad_to_deg(saida.angle_to(primeiro)) - 90.0) < 0.5
		c.cancelar()
	# Recuo: 20 m reto e o mouse voltando rápido (de 3 em 3 m) até 7 m do começo: a prévia encolhe, sem aviso.
	if arrastar_da_ponta(c, ponta):
		c.modo_forcado = "assistido"
		tracar_mais(c, reta(ponta, ponta + saida * 20))
		var antes: float = c.comprimento_da_trilha(c.trilha)
		tracar_mais(c, [ponta + saida * 17, ponta + saida * 14, ponta + saida * 11, ponta + saida * 8, ponta + saida * 7])
		var depois: float = c.comprimento_da_trilha(c.trilha)
		resultados.recuo = antes > 19 and depois < 8.5 and c.trava == ""
		print("Recuo da prévia: ", snappedf(antes, 0.1), " -> ", snappedf(depois, 0.1), " m")
		c.cancelar()
	# Cruzando o próprio traçado de lado, a 12 m do fim: não apaga.
	if arrastar_da_ponta(c, ponta):
		c.modo_forcado = "assistido"
		tracar_mais(c, reta(ponta, ponta + saida * 20))
		var lado := saida.orthogonal()
		tracar_mais(c, [ponta + saida * 8 + lado * 3, ponta + saida * 8 + lado * 1.5, ponta + saida * 8, ponta + saida * 8 - lado * 1.5])
		resultados.cruzar_nao_apaga = c.comprimento_da_trilha(c.trilha) >= 19.5
		c.cancelar()
	var ok: bool = resultados.values().all(func(x): return x)
	print("Canto da ponta ", resultados, " ", ok)
	return ok

func testar_tracado_assistido(vila) -> bool:
	var c = vila.construcao
	vila.rotinas.estoque.madeira = 300
	var resultados := {}
	var achada = null
	# Item 1: no mapa novo, as pontas da rua de pedra.
	for perto in [Vector2(74,-14), Vector2(-76,10), Vector2(-4,62)] + pontas_da_rua_de_pedra(c):
		var candidata = c.ponta_perto(c.cidade(perto.x, perto.y))
		if candidata != null and candidata.direcao != Vector2.ZERO:
			achada = candidata
			break
	if achada == null:
		print("Traçado assistido sem ponta de rua")
		return false
	var ponta: Vector2 = achada.ponto
	var saida: Vector2 = achada.direcao
	var lado := saida.orthogonal()
	seed(11)
	# Tremida de até 0,3 m para os lados, puxando reto por 20 m: a estrada sai reta.
	var tremida := []
	for p in reta(ponta, ponta + saida * 20):
		tremida.append(p + lado * randf_range(-0.3, 0.3))
	var maior := 0.0
	if arrastar_da_ponta(c, ponta):
		c.modo_forcado = "assistido"
		tracar_mais(c, tremida)
		for d in direcoes_da_trilha(c):
			maior = maxf(maior, absf(d.angle_to(saida)))
		resultados.prolongar_sem_guia = (c.guia == null or not c.guia.visible) and c.paralela_perto(c.trilha[-1], saida) == Vector2.ZERO
		resultados.tremida = c.trilha.size() >= 15 and maior < deg_to_rad(0.5)
		c.cancelar()
	# Mouse a 3° da rua: assistido segue reto; livre (Shift) entorta.
	var torto := reta(ponta, ponta + saida.rotated(deg_to_rad(3)) * 20)
	for modo in ["assistido", "livre"]:
		if arrastar_da_ponta(c, ponta):
			c.modo_forcado = modo
			tracar_mais(c, torto)
			var ultima: Vector2 = direcoes_da_trilha(c)[-1] if c.trilha.size() > 1 else Vector2.ZERO
			resultados[modo + "_3graus"] = absf(ultima.angle_to(saida)) < deg_to_rad(0.5) if modo == "assistido" else absf(ultima.angle_to(saida)) > deg_to_rad(1.5)
			c.cancelar()
	# Item 21: o encaixe vai pela distância do mouse à reta, não pelo ângulo. Um movimento só, 18 m à frente:
	# a 0,7 m de lado gruda (reta), a 3 m vira curva. Numa rua curta (3,5 m) com 0,45 m de lado (7°) também gruda.
	for caso in [[18.0, 0.7, true], [18.0, 3.0, false], [3.5, 0.45, true]]:
		if arrastar_da_ponta(c, ponta):
			c.modo_forcado = "assistido"
			tracar_mais(c, [ponta + saida * caso[0] + lado * caso[1]])
			var segmentos := direcoes_da_trilha(c)
			var reto := not segmentos.is_empty() and segmentos.all(func(d): return absf(d.angle_to(saida)) < deg_to_rad(0.2))
			resultados["dist_%s_%s" % [caso[0], caso[1]]] = reto == caso[2]
			c.cancelar()
	# Histerese: grudada a 0,6 m, segue reta com o mouse a 1,4 m; direto a 1,4 m (sem grudar antes), não gruda.
	if arrastar_da_ponta(c, ponta):
		c.modo_forcado = "assistido"
		tracar_mais(c, reta(ponta, ponta + saida * 10 + lado * 0.6) + reta(ponta + saida * 10 + lado * 0.6, ponta + saida * 20 + lado * 1.4))
		var segmentos := direcoes_da_trilha(c)
		resultados.histerese = segmentos.size() >= 15 and segmentos.all(func(d): return absf(d.angle_to(saida)) < deg_to_rad(0.2))
		c.cancelar()
	if arrastar_da_ponta(c, ponta):
		c.modo_forcado = "assistido"
		tracar_mais(c, [ponta + saida * 20 + lado * 1.4])
		var segmentos := direcoes_da_trilha(c)
		resultados.sem_histerese = not segmentos.is_empty() and absf(segmentos[-1].angle_to(saida)) > deg_to_rad(1.0)
		c.cancelar()
	# Mouse a 30°: é curva de verdade.
	if arrastar_da_ponta(c, ponta):
		c.modo_forcado = "assistido"
		tracar_mais(c, reta(ponta, ponta + saida.rotated(deg_to_rad(30)) * 22))
		var ultima: Vector2 = direcoes_da_trilha(c)[-1] if c.trilha.size() > 1 else Vector2.ZERO
		resultados.curva = absf(ultima.angle_to(saida)) > deg_to_rad(18)
		# Curva fora de encaixe: sem guia dourada.
		resultados.curva = resultados.curva and (c.guia == null or not c.guia.visible)
		c.cancelar()
	if arrastar_da_ponta(c, ponta):
		c.modo_forcado = "assistido"
		tracar_mais(c, [ponta + saida.rotated(deg_to_rad(44)) * 20])
		var segmentos := direcoes_da_trilha(c)
		resultados.encaixe_45 = not segmentos.is_empty() and absf(saida.angle_to(segmentos[-1]) - PI / 4) < deg_to_rad(0.2) and c.guia != null and c.guia.visible
		c.cancelar()
	# Depois da curva, o mouse segue a 88,5° da rua: a estrada encaixa e fica exatamente a 90°.
	if arrastar_da_ponta(c, ponta):
		c.modo_forcado = "assistido"
		# Item 21: grudada na continuação, a estrada só solta com o mouse a mais de 1,6 m dela; aqui ele sai de lado de uma vez.
		var virada := ponta + saida * 10 + saida.rotated(PI / 2) * 6
		tracar_mais(c, reta(ponta, ponta + saida * 6) + [virada] + reta(virada, virada + saida.rotated(deg_to_rad(88.5)) * 20))
		var ultima: Vector2 = direcoes_da_trilha(c)[-1] if c.trilha.size() > 1 else Vector2.ZERO
		resultados.encaixe_90 = c.guia != null and c.guia.visible and absf(absf(ultima.angle_to(saida)) - PI / 2) < deg_to_rad(0.2)
		c.cancelar()
	# Ctrl: reta perfeita do começo ao mouse, mesmo com o mouse a 30°.
	if arrastar_da_ponta(c, ponta):
		c.modo_forcado = "reta"
		var mouse := ponta + saida.rotated(deg_to_rad(30)) * 15
		tracar_mais(c, reta(ponta, mouse))
		var direcoes := direcoes_da_trilha(c)
		var reto: bool = c.trilha.size() >= 12
		for d in direcoes:
			reto = reto and absf(d.angle_to(direcoes[0])) < deg_to_rad(0.2)
		resultados.reta = reto and absf(direcoes[0].angle_to(ponta.direction_to(mouse))) < deg_to_rad(0.5)
		c.cancelar()
	# Paralelismo: com uma rua a 20° da de origem, a uns 6 m, a estrada que vira para ~23° encaixa
	# exatamente paralela a ela e a guia pontilhada dourada aparece à frente da ponta.
	var dv := saida.rotated(deg_to_rad(20))
	var vizinha := {a=ponta + saida * 4 + dv.orthogonal() * 7, b=ponta + saida * 4 + dv.orthogonal() * 7 + dv * 40, raio=c.MEIA_LARGURA, pronta=true, primeira=false, ultima=false}
	c.registrar_via(vizinha)
	if arrastar_da_ponta(c, ponta):
		c.modo_forcado = "assistido"
		var virada := ponta + saida * 6 + saida.rotated(deg_to_rad(23)) * 3 + saida.rotated(PI / 2) * 2.5
		tracar_mais(c, reta(ponta, ponta + saida * 6) + [virada] + reta(virada, virada + saida.rotated(deg_to_rad(23)) * 20))
		var ultima: Vector2 = direcoes_da_trilha(c)[-1] if c.trilha.size() > 1 else Vector2.ZERO
		resultados.paralela = absf(ultima.angle_to(dv)) < deg_to_rad(0.2)
		var guia_pontos: int = c.guia.mesh.get_faces().size() if c.guia != null and c.guia.mesh != null else 0
		resultados.guia = c.guia != null and c.guia.visible and guia_pontos >= 6 * 10
		c.modo_forcado = "livre"
		c.atualizar_guia()
		resultados.shift = c.guia != null and not c.guia.visible
		c.modo_forcado = "assistido"
		c.atualizar_guia()
		c.cancelar()
		resultados.guia_some = not c.guia.visible
	c.vias.erase(vizinha)
	for setor in c.setores_vias:
		c.setores_vias[setor].erase(vizinha)
	c.modo_forcado = ""
	var ok: bool = resultados.size() == 17 and resultados.values().all(func(x): return x)
	print("Traçado assistido ", resultados, " tremida ", snappedf(rad_to_deg(maior), 0.01), "° ", ok)
	return ok

# Desempenho (20 dez): com o jogo abaixo de 60 FPS, o Godot faz vários passos de física por quadro.
# A simulação dos aldeões roda uma vez por quadro com o tempo somado, sem perder tempo de jogo.
# Fora da tela, a IA roda espaçada; quem está quase entrando nela (até 8 m da borda) já volta ao
# ritmo normal, para não aparecer dando um salto quando a câmera gira.
func testar_folga_da_tela(vila) -> bool:
	var r = vila.rotinas
	var tela: Array = vila.camera.get_frustum()
	var dentro: Vector3 = vila.camera.global_position - vila.camera.global_basis.z * 20.0
	var lado: Plane = tela[2]
	var quase: Vector3 = dentro + lado.normal * (lado.distance_to(dentro) * -1.0 + 4.0)
	var longe: Vector3 = dentro + lado.normal * (lado.distance_to(dentro) * -1.0 + 20.0)
	var ok: bool = r.perto_da_tela(tela, dentro) and r.perto_da_tela(tela, quase) and not vila.camera.is_position_in_frustum(quase) and not r.perto_da_tela(tela, longe)
	print("Folga em volta da tela ", ok)
	return ok

func testar_passos_agrupados() -> bool:
	var avora := preload("res://avora.gd")
	avora.agrupar_passos = true
	var vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
	for i in 5:
		await physics_frame
	var r = vila.rotinas
	var tps := Engine.physics_ticks_per_second
	var fps := Engine.max_fps
	Engine.physics_ticks_per_second = 150
	Engine.max_fps = 50
	await process_frame
	var passos_antes: int = r.passo
	var relogio_antes: float = r.relogio
	var tempo_antes: float = vila.tempo
	var fisica_antes := Engine.get_physics_frames()
	var quadros_antes := Engine.get_process_frames()
	for i in 40:
		await process_frame
	var simulados: int = r.passo - passos_antes
	var fisicos := Engine.get_physics_frames() - fisica_antes
	var quadros := Engine.get_process_frames() - quadros_antes
	var tempo_jogo: float = vila.tempo - tempo_antes
	var tempo_aldeoes: float = r.relogio - relogio_antes
	Engine.physics_ticks_per_second = tps
	Engine.max_fps = fps
	avora.agrupar_passos = false
	vila.free()
	# Uma simulação por quadro (no máximo), menos que os passos de física, e o mesmo tempo de jogo
	# (fica de fora no máximo o que sobrou do último quadro).
	var ok := fisicos > quadros and simulados <= quadros + 1 and simulados < fisicos
	ok = ok and absf(tempo_jogo - tempo_aldeoes) <= 3.0 / 150 + 0.001
	print("Passos agrupados: física %d, quadros %d, simulação %d, tempo %.3f / %.3f %s" % [fisicos, quadros, simulados, tempo_jogo, tempo_aldeoes, ok])
	return ok

# Um bebê, já, numa casa com cama e adulto. Quem decide quando nasce é familias.gd (casais_test).
func nascer_um(v) -> void:
	var casa: Node3D = v.familias.vaga_de_crianca(v.armazens.inicial.position, v.familias.censo())
	if casa != null:
		v.familias.nascer(casa)

# 4B: casa nova não faz aparecer ninguém. O ritmo até 40 é medido no equilibrio_test.
func testar_ritmo_nascimento() -> bool:
	var caminho := "user://nascimento-%d.save" % Time.get_ticks_usec()
	var jogo = await abrir_partida(caminho, true)
	jogo.comecar()
	var v = jogo.vila
	var r = v.rotinas
	var c = v.construcao
	r.preparar_mapa()
	var ok: bool = r.moradores.size() == 16
	var feitas := 0
	for u in range(-42,43,7):
		for z in range(-28,30,7):
			if feitas >= 7:
				break
			var q = c.cidade(u,z)
			var solo = v.solo_em(Vector3(q.x,0,q.y))
			c.selecionar("Casa")
			c.atualizar(solo)
			if c.valido:
				c.confirmar()
				abastecer(c,c.obras.back())
				c.trabalhar(c.obras.back(),c.obras.back().total)
				feitas += 1
			else:
				c.cancelar()
	for i in 120:
		jogo._physics_process(0.5)
	ok = ok and feitas == 7 and r.moradores.size() == 16
	jogo.free()
	DirAccess.remove_absolute(caminho)
	print("Casa nova não traz gente ", ok)
	return ok

# Item 1 (Jean 21 dez): mapa novo só com a praça e a rua de pedra a 70%, casas iniciais encostadas na
# rua com caminho até a porta e o chão sem a terra das ruas antigas. Save de antes fica no mapa antigo.
func testar_mapa_inicial() -> bool:
	var Arquivo = preload("res://arquivo.gd")
	var resultados := {}
	var novo = preload("res://avora.tscn").instantiate()
	root.add_child(novo)
	await physics_frame
	var c = novo.construcao
	var malhas: Array = novo.get_node("Vias").get_children().map(func(n): return String(n.name))
	resultados.sem_terra = novo.mapa == 3 and malhas == ["Mesh", "Mesh8", "Mesh9"] and c.vias.size() == 1
	var rua: Dictionary = c.vias[0]
	resultados.rua_70 = is_equal_approx(rua.raio, 1.75) and is_equal_approx(rua.a.distance_to(rua.b), 92 * 0.7) and rua.primeira and rua.ultima
	resultados.praca_70 = c.PRACA.is_equal_approx(Rect2(-10.5, -12.6, 21, 21)) and is_equal_approx(c.MEIA_LARGURA, 0.63)
	resultados.ladrilho = is_equal_approx(c.LADRILHO, 0.25 / 0.7) and is_equal_approx(novo.get_node("Vias").scale.x, 0.7)
	# Casas fora da praça e da rua, sem encostar uma na outra, com a porta para a rua e o caminho até ela.
	c.atualizar_caminhos()
	var casas: Array = c.casas_em_ordem()
	var lotes := []
	var casas_ok: bool = casas.size() == 7 and c.caminhos.size() == 7
	for casa in casas:
		var lote := casa.get_node("Lote") as CollisionShape3D
		var tamanho: Vector3 = (lote.shape as BoxShape3D).size
		var area: Rect2 = novo.projecao(lote.global_transform * AABB(-tamanho / 2, tamanho))
		casas_ok = casas_ok and not lotes.any(func(outro: Rect2): return outro.intersects(area))
		lotes.append(area)
		var centro := Vector2(casa.position.x, casa.position.z)
		var uv: Vector2 = (centro - c.CENTRO).rotated(0.55)
		casas_ok = casas_ok and not c.na_praca(centro) and absf(uv.y) - c.fichas["Casa"].raio_mundo() > rua.raio
		var porta: Vector3 = c.ponto_de_uso(casa, "entrada").global_position
		var na_rua := Geometry2D.get_closest_point_to_segment(Vector2(porta.x, porta.z), rua.a, rua.b)
		casas_ok = casas_ok and Vector2(porta.x, porta.z).distance_to(na_rua) - rua.raio < c.DISTANCIA_PORTA
	resultados.casas = casas_ok
	var dentro := true
	for n: Node3D in [novo.desejos.no, novo.get_node("Deposito"), novo.get_node("Poco")]:
		dentro = dentro and c.na_praca(Vector2(n.position.x, n.position.z), 2.0)
	resultados.praca_com_arvore = dentro
	# Assentos dos sem-teto na praça nova: fora das construções e da rua (no mapa antigo eram 46; o templo
	# ocupa mais da praça de 70%, sobram uns 32).
	var livres: Array = novo.rotinas.assentos_da_praca().filter(func(uv: Vector2):
		var q: Vector2 = c.cidade(uv.x, uv.y)
		return c.na_praca(q) and absf(uv.y) > rua.raio and not novo.fixos.any(func(f: Rect2): return f.grow(1.2 * Escala.ALDEAO).has_point(q)))
	resultados.assentos = livres.size() >= 30
	print("Assentos livres na praça nova: ", livres.size())
	# Ninguém nasce dentro de um lote e as árvores e pedras vão para a grama livre.
	resultados.aldeoes = fora_dos_lotes(novo)
	novo.realocar_fontes()
	resultados.fontes = fontes_no_lugar(novo) == 0
	# Chão: onde passava a rua de terra (-30, 15) a cor ficou de grama (verde acima do vermelho).
	var chao: MeshInstance3D = novo.get_node("Ilha").find_children("*", "MeshInstance3D")[0]
	var dados: Array = chao.mesh.surface_get_arrays(0)
	var antigo: Vector2 = c.cidade(-30, 15)
	var mais_perto := -1
	var menor := INF
	for i in dados[Mesh.ARRAY_VERTEX].size():
		var p: Vector3 = dados[Mesh.ARRAY_VERTEX][i]
		var d := Vector2(p.x, p.z).distance_squared_to(antigo)
		if d < menor:
			menor = d
			mais_perto = i
	var cor: Color = dados[Mesh.ARRAY_COLOR][mais_perto]
	resultados.chao = cor.g > cor.r
	# Mapa antigo, como nos saves de antes: tudo como era.
	var antiga = preload("res://avora.tscn").instantiate()
	antiga.mapa = 1
	root.add_child(antiga)
	await physics_frame
	var ca = antiga.construcao
	resultados.mapa_antigo = antiga.get_node("Vias").get_child_count() == 9 and ca.vias.size() == 7 and ca.PRACA == ca.PRACA_ANTIGA
	resultados.mapa_antigo = resultados.mapa_antigo and is_equal_approx(ca.MEIA_LARGURA, 0.9) and antiga.get_node("Casa1").position.is_equal_approx(Vector3(-12.91594, 14.4643, 29.49793))
	# Save: o novo grava o mapa; o de antes (sem o campo) abre no mapa antigo pela partida.
	var dados_novo: Dictionary = Arquivo.capturar(novo)
	var dados_antigo: Dictionary = Arquivo.capturar(antiga)
	dados_antigo.erase("mapa")
	resultados.campo = dados_novo.get("mapa") == 3 and Arquivo.mapa_de({}) == 3 and Arquivo.mapa_de(dados_antigo) == 1
	# Revisão do GPT (22 dez): 45 sem casa. Os que passam dos assentos sentam em volta da praça, cada um
	# num lugar próprio (1,5 m dos outros), em chão firme, fora de lotes, ruas e árvores.
	var rn = novo.rotinas
	var de_verdade: Array = rn.moradores.duplicate()
	var sem_casa := []
	for i in 45:
		var falso = preload("res://rotinas.gd").Morador.new()
		falso.corpo = de_verdade[0].corpo
		sem_casa.append(falso)
		rn.moradores.append(falso)
	var lugares: Array[Vector2] = []
	var lugares_ok := true
	var fora_da_praca := 0
	for falso in sem_casa:
		var lugar: Vector3 = rn.lugar_na_praca(falso)
		var q := Vector2(lugar.x, lugar.z)
		lugares_ok = lugares_ok and lugar.y >= 0.8 and not lugares.any(func(u: Vector2): return u.distance_to(q) < 1.49)
		lugares_ok = lugares_ok and not novo.fixos.any(func(f: Rect2): return f.has_point(q))
		if not c.na_praca(q):
			fora_da_praca += 1
			lugares_ok = lugares_ok and not c.ligado(q, true) and rn.reservas.keys().all(func(n: Node3D): return Vector2(n.position.x, n.position.z).distance_to(q) >= 1.49)
		lugares.append(q)
	rn.moradores.assign(de_verdade)
	rn.lugares_na_praca.clear()
	print("Sem casa além dos assentos: ", fora_da_praca, " em volta da praça")
	resultados.sem_casa_espalhados = lugares_ok and fora_da_praca >= 10
	novo.free()
	antiga.free()
	var caminho := "user://mapa-%d.save" % Time.get_ticks_usec()
	var abriu := true
	for par in [[dados_antigo, 1, 7], [dados_novo, 3, 1]]:
		Arquivo.gravar(caminho, par[0])
		var jogo = await abrir_partida(caminho)
		abriu = abriu and jogo.carregado and jogo.vila.mapa == par[1] and jogo.vila.construcao.vias.size() >= par[2]
		abriu = abriu and jogo.vila.rotinas.moradores.size() == par[0].cidades[0].pessoas.size()
		jogo.free()
	DirAccess.remove_absolute(caminho)
	resultados.abre_no_mapa_do_save = abriu
	var ok: bool = resultados.values().all(func(x): return x)
	print("Mapa inicial novo e antigo ", resultados, " ", ok)
	return ok
