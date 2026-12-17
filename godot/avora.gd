extends Node3D

const CASA_A = preload("res://modelos/casa.glb")
const CASA_B = preload("res://modelos/casa_b.glb")
@onready var camera: Camera3D = $Camera
const ALDEAO = preload("res://modelos/aldeao.glb")
var caixas: Dictionary[Node3D, AABB] = {}
var segurado: Node3D
var voos: Dictionary[Node3D, Vector3] = {}
var fixos: Array[Rect2] = []
var historico: Array[Vector3] = [] # X e Z do cursor no terreno, tempo em Y
var construcao: RefCounted
var rotinas: RefCounted
var tutu: RefCounted
var indice_tutu: int
var limites_tutu: AABB
var milagres: RefCounted
var tempo := 0.0
var dedos: Array[Node3D] = []
var polegar: Node3D
var base_polegar: Basis
var fechamento := 0.0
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
	legenda.text = "  ÁVORA    •    1 Vila     2 Casa     3 Tutu     4 Templo     V Trocar casa"
	legenda.add_theme_constant_override("outline_size", 6)
	legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(legenda)
	preparar_ilha()
	rotinas = preload("res://rotinas.gd").new(self)
	construcao = preload("res://construcao.gd").new(self)
	milagres = preload("res://milagres.gd").new(self)
	tutu = preload("res://tutu.gd").new(self)
	preparar_mao()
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
	var solo = solo_em(alvo)
	alvo.y = (solo.y if solo != null else 0.0) + altura_vista

func atualizar_camera() -> void:
	var direcao := Vector3(0, sin(inclinacao), cos(inclinacao))
	camera.position = alvo + direcao.rotated(Vector3.UP, giro) * distancia
	camera.look_at(alvo)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			cancelar()
		elif event.keycode in [KEY_Q, KEY_E] and construcao.tipo not in ["", "Estrada"]:
			construcao.girar(1 if event.keycode == KEY_Q else -1)
		elif event.keycode >= KEY_1 and event.keycode <= KEY_4:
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
	for objeto in [$Deposito, $Poco, $Templo, $Tutu]:
		var limites := AABB(objeto.position, Vector3.ZERO)
		for parte: MeshInstance3D in objeto.find_children("*", "MeshInstance3D"):
			limites = limites.merge(parte.global_transform * parte.get_aabb())
		if objeto == $Tutu:
			indice_tutu = fixos.size()
			limites_tutu = caixa_local(objeto)
		fixos.append(projecao(limites))
	for objeto: Node in get_children():
		if objeto.has_node("Lote"):
			var lote := objeto.get_node("Lote") as CollisionShape3D
			var tamanho := (lote.shape as BoxShape3D).size
			fixos.append(projecao(lote.global_transform * AABB(-tamanho / 2, tamanho)))
		if objeto is Node3D and objeto.scene_file_path.get_file().get_basename() in ["arvore", "arvore_b", "pinheiro", "frutifera", "pedra"]:
			registrar(objeto)
	for ponto in [Vector3(6, 14.46, 24), Vector3(9, 14.46, 22), Vector3(3, 14.46, 26)]:
		criar_aldeao(ponto)

func criar_aldeao(ponto: Vector3) -> Node3D:
	var pessoa := ALDEAO.instantiate() as Node3D
	add_child(pessoa)
	pessoa.position = ponto
	pessoa.scale = Vector3.ONE * 0.332
	pessoa.get_node("AnimationPlayer").play("Man_Idle")
	caixas[pessoa] = AABB(Vector3(-1.3, 0, -1.3), Vector3(2.6, 5.5, 2.6))
	return pessoa

func registrar(objeto: Node3D) -> void:
	caixas[objeto] = caixa_local(objeto)

func caixa_local(objeto: Node3D) -> AABB:
	var caixa := AABB()
	for parte: MeshInstance3D in objeto.find_children("*", "MeshInstance3D"):
		var local: Transform3D = objeto.global_transform.affine_inverse() * parte.global_transform
		caixa = caixa.merge(local * parte.get_aabb())
	return caixa

func remover_arvore(arvore: Node3D) -> void:
	if tutu.arvore == arvore:
		tutu.arvore = null
		tutu.parar()
	for m in rotinas.moradores:
		if m.fonte == arvore:
			m.esperar()
	milagres.apagar(arvore)
	milagres.brotos.erase(arvore)
	rotinas.reservas.erase(arvore)
	caixas.erase(arvore)
	arvore.queue_free()

func cancelar() -> void:
	tutu.menu.hide()
	milagres.cancelar()
	construcao.cancelar()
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
		if objeto == tutu.carga or objeto in voos or objeto in milagres.incendios or objeto in milagres.brotos:
			continue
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
	if event is InputEventMouseButton and not segurado and ancora == null:
		var solo = terreno()
		if event.pressed:
			tutu.menu.hide()
		if milagres.mouse(event, solo) or construcao.mouse(event, solo):
			return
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
			if tutu.clicar(chao, segurado):
				segurado = null
				return
			if segurado:
				origem = segurado.position
				clique = cursor
				historico.clear()
				amostrar(chao)
			else:
				ancora = chao
		elif not event.pressed:
			if segurado:
				soltar(chao)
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
	tempo += dt
	atualizar_voos(dt)
	for evento in eventos:
		mouse(evento)
	eventos.clear()
	milagres.atualizar(dt)
	rotinas.atualizar(dt)
	if ancora == null:
		if construcao.tipo in ["", "Estrada"]:
			giro += (int(Input.is_key_pressed(KEY_Q)) - int(Input.is_key_pressed(KEY_E))) * dt * 1.6
		var movimento := Vector3(
			eixo(KEY_D, KEY_A, KEY_RIGHT, KEY_LEFT), 0,
			eixo(KEY_S, KEY_W, KEY_DOWN, KEY_UP))
		mover_camera(movimento.rotated(Vector3.UP, giro) * distancia * dt * 0.9)
		atualizar_camera()
	var chao = terreno()
	tutu.atualizar(dt, chao)
	construcao.atualizar(chao)
	milagres.mirar(chao)
	animar_mao(dt)
	$Mao.visible = chao != null
	if chao == null:
		return
	var altura := minf(1.7, distancia * 0.08)
	if segurado:
		amostrar(chao)
		chao = destino(chao)
		segurado.position = chao + Vector3.UP * 1.2
		altura = 1.9 if segurado == milagres.bola else 1.2 + caixas[segurado].end.y * segurado.scale.y
	$Mao.scale = Vector3.ONE * minf(1.0, distancia / 20.0)
	$Mao.rotation = Vector3(-0.9, giro, -0.26)
	$Mao.position = chao + Vector3.UP * altura - $Mao.basis * Vector3(0, 0, -2.2)

func preparar_mao() -> void:
	# O GLB provisório tem uma malha por dedo, sem esqueleto.
	var partes := $Mao.find_children("*", "MeshInstance3D")
	if partes.size() < 7:
		return
	polegar = partes[5].get_parent()
	base_polegar = polegar.basis
	for i in range(1, 5):
		var dedo := Node3D.new()
		partes[i].get_parent().add_child(dedo)
		dedo.position.z = -0.82
		partes[i].reparent(dedo)
		dedos.append(dedo)

func animar_mao(dt: float) -> void:
	fechamento = move_toward(fechamento, 1.0 if segurado else 0.0, dt * 6)
	var curva := smoothstep(0, 1, fechamento)
	for dedo in dedos:
		dedo.rotation.x = -1.35 * curva
	if polegar:
		polegar.basis = Basis(Vector3.UP, -1.15 * curva) * Basis(Vector3.RIGHT, -0.7 * curva) * base_polegar

func amostrar(ponto: Vector3) -> void:
	while not historico.is_empty() and tempo - historico[0].y > 0.12:
		historico.pop_front()
	historico.append(Vector3(ponto.x, tempo, ponto.z))

func soltar(chao: Variant) -> void:
	var ponto := destino(chao)
	if segurado == milagres.bola:
		amostrar(ponto)
		segurado.position = ponto + Vector3.UP * 1.2
		voos[segurado] = impulso_do_arrasto()
		segurado.create_tween().tween_property(segurado, "scale", Vector3.ONE * 2.2, 0.2)
		milagres.bola = null
		return
	if ponto == origem:
		segurado.position = origem
		return
	amostrar(ponto)
	var impulso := impulso_do_arrasto()
	if impulso.is_zero_approx():
		acomodar(segurado, ponto)
	else:
		segurado.position = ponto + Vector3.UP * 1.2
		voos[segurado] = impulso

func impulso_do_arrasto() -> Vector3:
	var delta := historico[-1] - historico[0]
	var velocidade := Vector3(delta.x, 0, delta.z) / maxf(0.016, delta.y)
	if velocidade.length() <= 13:
		return Vector3.ZERO
	velocidade = velocidade.limit_length(75)
	return velocidade * 1.1 + Vector3.UP * (7 + velocidade.length() * 0.22)

func solo_em(ponto: Vector3) -> Variant:
	var topo := Vector3(ponto.x, 60, ponto.z)
	var raio := PhysicsRayQueryParameters3D.create(topo, Vector3(ponto.x, 0, ponto.z), 2)
	return get_world_3d().direct_space_state.intersect_ray(raio).get("position")

func atualizar_voos(dt: float) -> void:
	for objeto: Node3D in voos.keys():
		voos[objeto].y -= 30 * dt
		var proximo := objeto.position + voos[objeto] * dt
		var solo = solo_em(proximo)
		if objeto not in caixas:
			if proximo.y > (solo.y if solo != null else 0.0):
				objeto.position = proximo
				continue
			voos.erase(objeto)
			objeto.queue_free()
			milagres.explodir(solo if solo != null else Vector3(proximo.x,0,proximo.z))
			continue
		if solo == null:
			solo = solo_em(objeto.position)
		elif proximo.y > solo.y:
			objeto.position = proximo
			continue
		voos.erase(objeto)
		acomodar(objeto, solo)

func projecao(caixa: AABB) -> Rect2:
	return Rect2(caixa.position.x, caixa.position.z, caixa.size.x, caixa.size.z)

func area(objeto: Node3D, ponto: Vector3) -> Rect2:
	return projecao(Transform3D(objeto.basis, ponto) * caixas[objeto])

func acomodar(objeto: Node3D, ponto: Vector3) -> void:
	var ocupados := fixos.duplicate()
	for outro in caixas:
		if outro != objeto and outro not in voos:
			ocupados.append(area(outro, origem if outro == segurado else outro.position))
	# Procurar primeiro perto do impacto, projetando cada alternativa no relevo.
	for anel in range(81):
		var passos := maxi(1, anel * 6)
		for i in passos:
			var candidato := ponto + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / passos) * anel * 0.75
			var limite := area(objeto, candidato).grow(0.05)
			if ocupados.any(func(r: Rect2): return r.intersects(limite)):
				continue
			var solo = solo_em(candidato)
			if solo != null:
				objeto.position = solo
				return
