extends Node3D

const CASA_A = preload("res://modelos/casa.glb")
const CASA_B = preload("res://modelos/casa_b.glb")
@onready var camera: Camera3D = $Camera
const ALDEAO = preload("res://modelos/aldeao.glb")
var caixas: Dictionary[Node3D, AABB] = {}
var segurado: Node3D
var origem: Vector3
var clique: Vector2
var ancora: Variant
var cursor := Vector2.ZERO
var eventos: Array[InputEventMouse] = []
var altura_vista: float
var alvo: Vector3
var distancia: float
var giro: float
var inclinacao: float

func _ready() -> void:
	$Sol.look_at(Vector3(0.9, -0.78, -0.48))
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color("93cbed")
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("cedeff")
	ambiente.ambient_light_energy = 0.5
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.tonemap_exposure = 0.76
	ambiente.fog_enabled = true
	ambiente.fog_density = 0.0012
	ambiente.fog_light_color = Color("9fbedb")
	camera.environment = ambiente
	var legenda := Label.new()
	legenda.text = "  ÁVORA    •    1 Vila     2 Casa     3 Tutu     4 Templo     V Trocar casa     |     Aldeão Quaternius (CC0)"
	legenda.add_theme_constant_override("outline_size", 6)
	legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(legenda)
	preparar_ilha()
	cursor = get_viewport().get_mouse_position()
	get_window().focus_exited.connect(cancelar)
	vista(1)

func vista(numero: int) -> void:
	cancelar()
	var delta: Vector3
	match numero:
		1:
			alvo = Vector3(5, 15.36, 22)
			delta = Vector3(35, 30, 21)
		2:
			alvo = $Casa1.position + Vector3.UP * 1.75
			delta = Vector3(7, 3.8, 4)
		3:
			alvo = $Tutu.position + Vector3(1, 3, 0)
			delta = Vector3(5, 2, 9)
		4:
			alvo = $Templo.position + Vector3.UP * 4.3
			delta = Vector3(9, 11, 20)
	altura_vista = alvo.y - 14.4643
	distancia = delta.length()
	giro = atan2(delta.x, delta.z)
	inclinacao = asin(delta.y / distancia)
	atualizar_camera()

func mover_camera(deslocamento: Vector3) -> void:
	if deslocamento.is_zero_approx():
		return
	alvo += deslocamento
	alvo.x = clampf(alvo.x, -150, 150)
	alvo.z = clampf(alvo.z, -150, 150)
	# Manter o enquadramento da vista ao atravessar desníveis.
	var raio := PhysicsRayQueryParameters3D.create(
		Vector3(alvo.x, 60, alvo.z), Vector3(alvo.x, -10, alvo.z), 2)
	var hit := get_world_3d().direct_space_state.intersect_ray(raio)
	alvo.y = maxf(0, hit.get("position", Vector3.ZERO).y) + altura_vista

func atualizar_camera() -> void:
	var direcao := Vector3(0, sin(inclinacao), cos(inclinacao))
	camera.position = alvo + direcao.rotated(Vector3.UP, giro) * distancia
	camera.look_at(alvo)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_4:
			vista(event.keycode - KEY_0)
		elif event.keycode == KEY_V:
			vista(2)
			$Casa1/Visual.trocar(CASA_B if $Casa1/Visual.modelo == CASA_A else CASA_A)
	elif event is InputEventMouse:
		eventos.append(event)

func preparar_ilha() -> void:
	# A ilha inclui uma segunda malha para o mar.
	for malha: MeshInstance3D in $Ilha.find_children("*", "MeshInstance3D"):
		if malha.get_aabb().size.y < 1:
			continue
		var corpo := StaticBody3D.new()
		corpo.collision_layer = 2
		add_child(corpo)
		corpo.global_transform = malha.global_transform
		var forma := CollisionShape3D.new()
		forma.shape = malha.mesh.create_trimesh_shape()
		corpo.add_child(forma)
	for objeto: Node in get_children():
		if objeto is Node3D and objeto.scene_file_path.get_file().get_basename() in ["arvore", "arvore_b", "pinheiro", "frutifera", "pedra"]:
			var caixa := AABB()
			for parte: MeshInstance3D in objeto.find_children("*", "MeshInstance3D"):
				var local: Transform3D = objeto.global_transform.affine_inverse() * parte.global_transform
				caixa = caixa.merge(local * parte.get_aabb())
			caixas[objeto as Node3D] = caixa
	for ponto in [Vector3(6, 14.46, 24), Vector3(9, 14.46, 22), Vector3(3, 14.46, 26)]:
		var pessoa := ALDEAO.instantiate() as Node3D
		add_child(pessoa)
		pessoa.position = ponto
		pessoa.scale = Vector3.ONE * 0.332
		pessoa.get_node("AnimationPlayer").play("Man_Idle")
		caixas[pessoa] = AABB(Vector3(-1.3, 0, -1.3), Vector3(2.6, 5.5, 2.6))

func cancelar() -> void:
	eventos.clear()
	ancora = null
	if segurado:
		segurado.position = origem
		segurado = null

func terreno() -> Variant:
	var inicio := camera.global_position
	var fim := inicio + camera.project_ray_normal(cursor) * 600
	var raio := PhysicsRayQueryParameters3D.create(inicio, fim, 2)
	var hit := get_world_3d().direct_space_state.intersect_ray(raio)
	return hit.get("position")

func escolher(chao: Vector3) -> Node3D:
	var inicio := camera.global_position
	var perto := inicio.distance_squared_to(chao)
	var escolhido: Node3D
	for objeto in caixas:
		var local := objeto.global_transform.affine_inverse()
		var ponto = caixas[objeto].intersects_segment(local * inicio, local * chao)
		if ponto != null:
			var d := inicio.distance_squared_to(objeto.to_global(ponto))
			if d < perto:
				perto = d
				escolhido = objeto
	return escolhido

func mouse(event: InputEventMouse) -> void:
	cursor = event.position
	if event is InputEventMouseMotion:
		if ancora != null:
			var plano := Plane(Vector3.UP, ancora.y)
			var ponto = plano.intersects_ray(camera.position, camera.project_ray_normal(cursor))
			if ponto != null:
				mover_camera(ancora - ponto)
		elif event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			giro -= event.relative.x * 0.008
			inclinacao = clampf(inclinacao + event.relative.y * 0.005, 0.12, 1.4)
	elif event.button_index == MOUSE_BUTTON_LEFT:
		var chao = terreno()
		if event.pressed and chao != null:
			segurado = escolher(chao)
			if segurado:
				origem = segurado.position
				clique = cursor
			else:
				ancora = chao
		elif not event.pressed:
			if segurado:
				segurado.position = destino(chao)
				segurado = null
			ancora = null
	elif event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distancia = maxf(5, distancia * exp(-0.12))
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distancia = minf(175, distancia * exp(0.12))
	atualizar_camera()

func destino(chao: Variant) -> Vector3:
	# Clicar na copa sem arrastar deve manter a base da árvore onde estava.
	if chao == null or chao.y <= 0 or cursor.distance_to(clique) < 3:
		return origem
	return chao

func eixo(positivo: Key, negativo: Key, seta_pos: Key, seta_neg: Key) -> int:
	var frente := Input.is_key_pressed(positivo) or Input.is_key_pressed(seta_pos)
	var tras := Input.is_key_pressed(negativo) or Input.is_key_pressed(seta_neg)
	return int(frente) - int(tras)

func _physics_process(dt: float) -> void:
	for evento in eventos:
		mouse(evento)
	eventos.clear()
	if ancora == null:
		giro += (int(Input.is_key_pressed(KEY_Q)) - int(Input.is_key_pressed(KEY_E))) * dt * 1.6
		var movimento := Vector3(
			eixo(KEY_D, KEY_A, KEY_RIGHT, KEY_LEFT), 0,
			eixo(KEY_S, KEY_W, KEY_DOWN, KEY_UP))
		mover_camera(movimento.rotated(Vector3.UP, giro) * distancia * dt * 0.9)
		atualizar_camera()
	var chao = terreno()
	$Mao.visible = chao != null
	if chao == null:
		return
	var altura := minf(1.7, distancia * 0.08)
	if segurado:
		chao = destino(chao)
		segurado.position = chao + Vector3.UP * 1.2
		altura = 1.2 + caixas[segurado].end.y * segurado.scale.y
	$Mao.scale = Vector3.ONE * minf(1.0, distancia / 20.0)
	$Mao.rotation = Vector3(-0.9, giro, -0.26)
	$Mao.position = chao + Vector3.UP * altura - $Mao.basis * Vector3(0, 0, -2.2)
