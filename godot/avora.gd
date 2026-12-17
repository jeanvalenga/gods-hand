extends Node3D

const CASA_A = preload("res://modelos/casa.glb")
const CASA_B = preload("res://modelos/casa_b.glb")
@onready var camera: Camera3D = $Camera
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
	add_child(legenda)
	vista(1)

func vista(numero: int) -> void:
	$Mao.visible = numero == 3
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
	distancia = delta.length()
	giro = atan2(delta.x, delta.z)
	inclinacao = asin(delta.y / distancia)
	atualizar_camera()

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
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		giro -= event.relative.x * 0.006
		inclinacao = clampf(inclinacao + event.relative.y * 0.006, 0.12, 1.5)
		atualizar_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distancia = maxf(5, distancia * 0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distancia = minf(90, distancia / 0.9)
		atualizar_camera()
