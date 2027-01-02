extends Node

# Jean, 27 dez: no mundo só a mão aparece. Em menu, painel e onde a mão não chega, um cursor do jogo (uma mãozinha
# dourada, desenhada aqui) no lugar da setinha. Em Opções dá pra ter a setinha do sistema de volta, sempre na tela: a mão
# anda no ritmo dos quadros, e num PC lento o ponteiro do sistema responde melhor.
# O cursor só some com a mão à vista e em cima do mouse. Passando por árvore e prédio ela vem na direção da câmera e não sai
# de cima dele (Jean, 30 dez): continua só ela. Quem decide é o que se vê da mão, conferido em 12 pontos dela. Em cima do
# ícone de um desejo é a mão que se recolhe (avora.lendo_desejo), e fica só o cursor.

const Opcoes = preload("res://opcoes.gd")
const HUD = preload("res://hud.gd")
const LADO := 40
const PONTA := Vector2(6, 4)
# De onde a mão toca (mao.toca) até o mouse, em fração da altura da tela. Mais que isso, ela está em outro lugar: segurando
# algo por cima de uma casa com a câmera deitada, parada na borda da área ou no último ponto antes de um painel. O cursor
# então mostra onde o clique vale. A folga entre os dois não deixa piscar.
const PERTO := 0.10
const PERTO_AINDA := 0.13
# No carinho e no tapa ela está no Tutu, à vista.
const NO_TUTU := 0.2
const CONFERIR := 0.1
# Quantos dos 12 pontos da mão precisam estar à vista pro cursor sumir, e abaixo de quantos ele volta. A folga entre os
# dois não deixa piscar na beira de um telhado.
const PRA_SUMIR := 4
const PRA_VOLTAR := 2
# Tapada, o cursor aparece na hora; pra ele sumir de novo, a mão precisa ficar à vista por este tempo.
const FIRME := 0.3

var partida: Node
var escondido := false
var com_foco := true
var na_janela := true
var espera := 0.0
var coberta := false
var desde := INF
static var imagem: ImageTexture

func _init(jogo: Node) -> void:
	partida = jogo
	name = "Ponteiro"
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Depois da ilha: a mão já está no lugar deste quadro.
	process_priority = 100

func _ready() -> void:
	trocar_desenho()

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			com_foco = false
			mostrar()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			com_foco = true
		NOTIFICATION_WM_MOUSE_EXIT:
			na_janela = false
			mostrar()
		NOTIFICATION_WM_MOUSE_ENTER:
			na_janela = true

func _process(dt: float) -> void:
	espera -= dt
	if espera <= 0.0:
		espera = CONFERIR
		trocar_desenho()
		conferir_mao()
	var esconder: bool = com_foco and na_janela and not Opcoes.valor("setinha") and not coberta and mao_na_tela()
	if esconder != escondido:
		escondido = esconder
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if esconder else Input.MOUSE_MODE_VISIBLE

func conferir_mao() -> void:
	desde += CONFERIR
	if not mao_na_tela():
		coberta = false
	elif pontos_a_vista() < (PRA_VOLTAR if escondido else PRA_SUMIR):
		coberta = true
		desde = 0.0
	elif desde >= FIRME - 0.01:
		coberta = false

func mostrar() -> void:
	escondido = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

# A mão está andando no mundo, à vista e embaixo do mouse?
func mao_na_tela() -> bool:
	var v = partida.vila
	if not partida.iniciado or partida.falhou or get_tree().paused or partida.tela.visible or partida.menu.visible or not v.is_physics_processing():
		return false
	var mao: Node3D = v.get_node_or_null("Mao")
	if mao == null or not mao.is_visible_in_tree() or v.lendo_livro() or v.mouse_na_interface() or no_painel():
		return false
	var ponto: Vector3 = v.mao.toca
	if not ponto.is_finite() or v.camera.is_position_behind(ponto):
		return false
	var perto := NO_TUTU if v.mao.gesto > 0 else (PERTO_AINDA if escondido else PERTO)
	return v.camera.unproject_position(ponto).distance_to(v.cursor) < v.get_viewport().get_visible_rect().size.y * perto

# O mouse em cima de botão, caixa ou texto do HUD: a mão segue o chão por trás deles e não dá pra ver onde clica.
# `mouse_na_interface` não serve sozinha: ela só conta o que segura o clique, e a barra principal deixa passar.
var conferido_em := Vector2.INF
var em_cima := false
func no_painel() -> bool:
	var v = partida.vila
	if conferido_em != v.cursor or espera == CONFERIR:
		conferido_em = v.cursor
		var tela: Vector2 = v.get_viewport().get_visible_rect().size
		em_cima = raizes_do_hud().any(func(n): return cobre(n, v.cursor, tela))
	return em_cima

# Filtrado pelo motor: a ilha tem mais de mil filhos com a cidade cheia, e só uma dúzia é HUD.
func raizes_do_hud() -> Array:
	var raizes: Array = partida.vila.find_children("*", "Control", false, false)
	for camada in partida.find_children("*", "CanvasLayer", false, false):
		raizes += camada.find_children("*", "Control", false, false)
	return raizes

static func cobre(n: Node, p: Vector2, tela: Vector2) -> bool:
	if not n is Control or not n.visible or n.modulate.a <= 0.05:
		return false
	return (desenha(n, tela) and n.get_global_rect().has_point(p)) or n.get_children().any(func(k): return cobre(k, p, tela))

# Quem só arruma os outros não desenha nada; o que ocupa a tela toda também não conta.
static func desenha(n: Control, tela: Vector2) -> bool:
	var so_arruma: bool = (n is Container and not n is PanelContainer) or n.size.x * n.size.y > tela.x * tela.y * 0.5
	return not so_arruma and not (n is Label and n.text.is_empty())

static func juntar_caixas(n: Node, tela: Vector2, caixas: Array[Rect2]) -> void:
	if not n is Control or not n.visible or n.modulate.a <= 0.05:
		return
	if desenha(n, tela):
		caixas.append(n.get_global_rect())
	for k in n.get_children():
		juntar_caixas(k, tela, caixas)

# Quantos pontos da mão aparecem na tela, fora das caixas do HUD e sem prédio, obra, árvore, pedra ou o Tutu na frente.
func pontos_a_vista() -> int:
	var v = partida.vila
	var tela: Vector2 = v.get_viewport().get_visible_rect().size
	var area := Rect2(Vector2.ZERO, tela)
	var hud: Array[Rect2] = []
	for n in raizes_do_hud():
		juntar_caixas(n, tela, hud)
	var pontos: Array[Vector3] = []
	for p: Vector3 in v.mao.pontos_da_mao():
		if v.camera.is_position_behind(p):
			continue
		var q: Vector2 = v.camera.unproject_position(p)
		if area.has_point(q) and not hud.any(func(r): return r.has_point(q)):
			pontos.append(p)
	if pontos.is_empty():
		return 0
	var olho: Vector3 = v.camera.global_position
	var meio: Vector3 = v.mao.mao.global_position
	# No carinho e no tapa a mão está nele, à vista.
	if v.mao.gesto <= 0 and na_linha(v.tutu.corpo.global_position, olho, meio):
		pontos = sem_tampa(v.tutu.corpo, olho, pontos)
	return sem_tampas(v, olho, meio, pontos).size()

# Dos pontos em volta de `meio`, os que a câmera vê sem prédio, obra, árvore ou pedra na frente. `menos`: o que não tapa.
# O que está na mão não esconde a própria mão, mas esconde o resto (`na_mao_tapa`).
static func sem_tampas(v, olho: Vector3, meio: Vector3, pontos: Array[Vector3], menos: Node3D = null, na_mao_tapa := false) -> Array[Vector3]:
	if v.desejos.colocada:
		pontos = sem_tampa(v.desejos.no, olho, pontos)
	for predio: Node3D in v.construcao.prontos:
		if is_instance_valid(predio) and na_linha(predio.global_position, olho, meio):
			pontos = sem_tampa(predio, olho, pontos)
	for obra in v.construcao.obras:
		if obra.tipo != "Estrada" and na_linha(obra.modelo.global_position, olho, meio):
			pontos = sem_tampa(obra.modelo, olho, pontos)
	for n: Node3D in v.rotinas.reservas:
		if (na_mao_tapa or n != v.segurado) and n != menos and is_instance_valid(n) and na_linha(n.global_position, olho, meio):
			pontos = sem_tampa(n, olho, pontos)
	return pontos

# Dos pontos, os que a câmera vê sem o desenho de `n` na frente. Vale o triângulo desenhado, não a caixa: entre dois
# galhos ou por cima do telhado a mão está à vista. O Godot guarda a busca de cada malha, então só a primeira custa.
static func sem_tampa(n: Node3D, olho: Vector3, pontos: Array[Vector3]) -> Array[Vector3]:
	if pontos.is_empty():
		return pontos
	var restam := pontos
	for parte: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		if parte.mesh == null or not parte.is_visible_in_tree() or parte.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var local := parte.global_transform.affine_inverse()
		var caixa := parte.get_aabb()
		var de := local * olho
		# Na obra, o que passa do corte ainda não aparece (canteiro.gd).
		var corte = parte.get_instance_shader_parameter("corte")
		restam = restam.filter(func(p): return caixa.intersects_segment(de, local * p) == null or not tapa(parte, de, local * p, corte))
	return restam

static func preparar(n: Node) -> void:
	for parte: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if parte.mesh != null and parte.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			parte.mesh.generate_triangle_mesh()

static func tapa(parte: MeshInstance3D, de: Vector3, ate: Vector3, corte: Variant) -> bool:
	var malha := parte.mesh.generate_triangle_mesh()
	if malha == null:
		return false
	for i in 6:
		var bate := malha.intersect_segment(de, ate)
		if bate.is_empty():
			return false
		if corte == null or (parte.global_transform * bate.position).y <= corte:
			return true
		de = bate.position + (ate - de).normalized() * 0.02
	return false

static func na_linha(centro: Vector3, olho: Vector3, ponto: Vector3) -> bool:
	return centro.distance_to(Geometry3D.get_closest_point_to_segment(centro, olho, ponto)) < 16.0

var com_setinha: Variant = null
func trocar_desenho() -> void:
	if com_setinha == Opcoes.valor("setinha"):
		return
	com_setinha = Opcoes.valor("setinha")
	if DisplayServer.get_name() == "headless":
		return
	for forma in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND]:
		Input.set_custom_mouse_cursor(null if com_setinha else desenho(), forma, Vector2.ZERO if com_setinha else PONTA)

# --- O desenho -------------------------------------------------------------------------------------

# Traços arredondados [de, até, raio]: o indicador, três dedos dobrados, a palma, o polegar e o punho.
const TRACOS := [
	[Vector2(7.5, 5.5), Vector2(15.5, 20.0), 2.7],
	[Vector2(18.0, 14.5), Vector2(20.0, 19.0), 2.7],
	[Vector2(22.7, 15.0), Vector2(24.3, 19.0), 2.6],
	[Vector2(27.0, 17.0), Vector2(27.8, 20.0), 2.3],
	[Vector2(18.5, 23.0), Vector2(24.5, 23.5), 5.8],
	[Vector2(9.5, 20.5), Vector2(17.5, 26.5), 2.6],
]
const PUNHO := [Vector2(19.5, 32.0), Vector2(28.5, 29.5), 2.5]

static func ate_o_traco(p: Vector2, traco: Array) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, traco[0], traco[1])) - traco[2]

static func desenho() -> ImageTexture:
	if imagem == null:
		imagem = ImageTexture.create_from_image(pintar())
	return imagem

static func pintar() -> Image:
	var folha := Image.create(LADO, LADO, false, Image.FORMAT_RGBA8)
	var contorno := HUD.cor("Sepia")
	var claro := HUD.cor("OuroClaro")
	var ouro := HUD.cor("OuroForte")
	var escuro := HUD.cor("Bronze")
	for y in LADO:
		for x in LADO:
			var p := Vector2(x + 0.5, y + 0.5)
			var distancias := TRACOS.map(func(t): return ate_o_traco(p, t))
			var mao: float = distancias.min()
			var punho := ate_o_traco(p, PUNHO)
			var fora := minf(mao, punho)
			var opaco := clampf(1.4 - fora, 0.0, 1.0)
			if opaco <= 0.0:
				continue
			# A luz vem do alto à esquerda.
			var luz := clampf((p.x + p.y - 14.0) / 38.0, 0.0, 1.0)
			var cor := claro.lerp(ouro, smoothstep(0.0, 0.45, luz)).lerp(escuro, smoothstep(0.55, 1.0, luz) * 0.7)
			# Um risco entre os dedos dobrados e na borda do punho.
			var dedos := distancias.slice(0, 4)
			dedos.sort()
			if punho < mao:
				cor = HUD.cor("BrasaEscura").lerp(contorno, 0.15 + 0.35 * luz)
			elif dedos[0] < 0.0 and distancias[4] > -2.0:
				cor = cor.lerp(contorno, 0.55 * clampf(1.6 - (dedos[1] - dedos[0]), 0.0, 1.0))
			cor = cor.lerp(contorno, clampf(fora + 0.9, 0.0, 1.0))
			cor.a = opaco
			folha.set_pixel(x, y, cor)
	return folha
