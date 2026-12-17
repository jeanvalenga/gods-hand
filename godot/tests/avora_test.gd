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
		ok = ok and vila.camera.transform.is_finite() and vila.get_node("Mao").visible == (i == 3)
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
	if ok:
		print("TUDO OK")
	else:
		push_error("Falha nas vistas ou na troca do modelo da casa")
	quit(0 if ok else 1)
