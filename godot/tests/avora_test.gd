extends SceneTree

func _initialize() -> void:
	testar.call_deferred()

func testar() -> void:
	var vila = preload("res://avora.tscn").instantiate()
	root.add_child(vila)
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
	var ok = posicao.z > casa.position.z and posicao.x > casa.position.x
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
			botao(vila, centro, MOUSE_BUTTON_LEFT, false)
			ok = ok and objeto.position == inicio
			botao(vila, centro, MOUSE_BUTTON_LEFT, true)
			var mao = vila.get_node("Mao")
			var antes = mao.position
			mover(vila, fim)
			var solo = vila.terreno()
			var suspenso = solo != null and objeto.position.y > solo.y
			botao(vila, fim, MOUSE_BUTTON_LEFT, false)
			passou = suspenso and mao.visible and mao.position != antes and vila.segurado == null
			passou = passou and objeto.position.is_equal_approx(solo) and objeto.position != inicio
			objeto.position = inicio
			break
		print(tipo, " pegou e soltou: ", passou)
		ok = ok and passou
	if ok:
		print("TUDO OK")
	else:
		push_error("Falha na câmera, na mão ou na troca de casa")
	quit(0 if ok else 1)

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
