extends Node3D

const HUD = preload("res://hud.gd")
const Opcoes = preload("res://opcoes.gd")
const Escala = preload("res://escala.gd")
const Praca = preload("res://praca.gd")
# M8: Esc com a mão vazia pede o menu de pausa (a partida decide se abre).
signal pedir_menu

const CASA_A = preload("res://modelos/casa.glb")
const CASA_B = preload("res://modelos/casa_b.glb")
@onready var camera: Camera3D = $Camera
const ALDEAO = preload("res://modelos/aldeao.glb")
var caixas: Dictionary[Node3D, AABB] = {}
var segurado: Node3D
var voos: Dictionary[Node3D, Vector3] = {}
var fixos: Array[Rect2] = []
var dica_casa := ""
var historico: Array[Vector3] = [] # X e Z do cursor no terreno, tempo em Y
# T1: o deus do jogador e as cidades da ilha (por enquanto só a do jogador, sem adversário).
var deus: RefCounted = preload("res://deus.gd").new()
var cidade: RefCounted = preload("res://cidade.gd").new()
var cidades: Array = [cidade]
var construcao: RefCounted
var script_rotinas: Script = preload("res://rotinas.gd")
var rotinas: RefCounted
var tutu: RefCounted
var indice_tutu: int
var limites_tutu: AABB
var milagres: RefCounted
# Relógio real da interação (gestos, histórico do arrasto, cliques). Não acelera com 2× e 3× e
# continua com o jogo em pausa pela velocidade (3A). O tempo da simulação é o `dt` de cada passo.
var tempo := 0.0
# Fase 3 · 3A: dia de 20 min (ciclo.gd) e o céu que acompanha (ceu.gd).
var ciclo = preload("res://ciclo.gd").new()
var ceu: Node3D
# Velocidade da simulação (3A): 0 pausa, 1, 2 ou 3. Câmera, mão e interface seguem em tempo real.
# Em 2× e 3× o passo de física continua de 1/60 s de simulação: mais passos por segundo, mesma conta.
const RITMOS := [0, 1, 2, 3]
const PASSOS_POR_SEGUNDO := 60
const PASSOS_POR_QUADRO := 3
var ritmo := 1
signal ritmo_mudou(novo: int)
var real_acumulado := 0.0
var quadro_interativo := -1
var chao_do_quadro: Variant = null
var dt_ceu := 0.0
var relogio: Control
# Item 1 (Jean 21 dez): mapa inicial. 1 = o antigo, com as ruas de terra (saves feitos antes ficam nele).
# 2 = só a praça e a rua de pedra, a 70%, com as casas iniciais encostadas na rua. 3 = o 2 com a Árvore dos
# Desejos no lugar do templo, que virou construção (Jean, 25 dez). A partida decide antes de pôr a ilha na
# árvore, pelo save que vai abrir; partida nova usa o atual. 4 = praça redonda com a árvore no meio, sem a base de
# pedra e sem rua de começo (ideia 25, rodada 2): a praça vem do save, em `praca_salva`. 5 = o 4 sem nada construído
# (rodada 3): o jogador ergue tudo com as pilhas do kit. Pergunta por `do_zero()`, nunca pelo número.
const MAPA_ATUAL := 5
const MAPA_DO_ZERO := 5
const MAPA_DA_ARVORE := 3
# O mapa da partida nova. Só as suítes trocam (static: vale para toda vila criada), pra seguir testando as praças de antes.
static var mapa_de_partida := MAPA_ATUAL
# Ideia 25, rodada 4: partida nova começa com a semente na mão (semente.gd) e o mundo parado até ela ser plantada. Quem
# liga é a partida, antes de pôr a ilha na árvore. As suítes que não testam isso dizem onde plantar, já ao abrir.
var esperando := false
# Plantou: o começo da ilha está sendo mostrado (nascer.gd) e o mundo ainda não anda. A vila já é a de verdade.
var nascendo := false
static var plantar_em: Variant = null
signal plantou
var mapa := mapa_de_partida
var praca_salva := {}
# Desempenho (20 dez): abaixo de 60 FPS o Godot faz até 3 passos de física por quadro desenhado.
# A simulação dos aldeões roda uma vez por quadro, com o tempo dos passos somado, em vez de três.
# Mão, voos, árvores e pedras continuam em todo passo de física.
# Os testes que chamam passos à mão desligam o agrupamento (static: vale para toda vila criada).
static var agrupar_passos := true
var dt_aldeoes := 0.0
var quadro_aldeoes := -1
var passo_aldeoes := -1
var mao: RefCounted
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

# O que o Lume pede. Começando do zero, a casa, o armazém e o celeiro vêm antes de tudo (lista_do_lume).
const LUME = ["Madeira","Casa","Carinho","Chuva","Ajudar","Santuário","Vila"]
const LUME_DO_ZERO = ["Casa","Armazém","Celeiro","Madeira","Carinho","Chuva","Ajudar","Santuário","Vila"]
const BRASA = ["Mar","Tapa","Pedra","Fogo","Totem","Arremessar"]
const OBJETIVOS = {
	"Madeira":"OBJ_MADEIRA", "Casa":"OBJ_CASA", "Carinho":"OBJ_CARINHO",
	"Chuva":"OBJ_CHUVA", "Ajudar":"OBJ_AJUDAR",
	"Santuário":"OBJ_SANTUARIO", "Vila":"OBJ_VILA",
	"Mar":"OBJ_MAR", "Tapa":"OBJ_TAPA", "Pedra":"OBJ_PEDRA",
	"Fogo":"OBJ_FOGO", "Totem":"OBJ_TOTEM",
	"Arremessar":"OBJ_ARREMESSAR", "Armazém":"OBJ_ARMAZEM", "Celeiro":"OBJ_CELEIRO"
}
var som := preload("res://som.gd").new()
var chacoalho := preload("res://chacoalho.gd").new()
# M4: a árvore arrancada fica na mão sem segurar o botão. Segurar o clique de novo planta,
# um clique curto solta com a velocidade da mão, Esc ou chacoalhar soltam deitada.
const SEGURAR_PARA_PLANTAR := 0.3
var na_mao := false
var pos_pressao := Vector2.ZERO
var pose_original: Transform3D
# R14: árvores em movimento usam RigidBody3D; paradas, voltam a ser nós comuns.
var suprimentos = preload("res://suprimentos.gd").new(self)
var armazens = preload("res://armazens.gd").new(self)
# 3B: celeiros e a comida da cidade.
var celeiros = preload("res://celeiros.gd").new(self)
# 3C: campos de trigo (os três do mapa e os construídos).
var campos = preload("res://campos.gd").new(self)
var lenha = preload("res://madeira.gd").new(self)
# Colher o trigo segurando o clique no campo dourado.
var colheita = preload("res://colheita_mao.gd").new(self)
# 4A: ofícios, o marco da praça e a cor de cada um no chão.
var oficios = preload("res://oficios.gd").new(self)
# 4B: idade, sexo e quem mora onde.
var recanto = preload("res://recanto.gd").new(self)
var familias = preload("res://familias.gd").new(self)
# 4E: cansaço e sono.
var sono = preload("res://sono.gd").new(self)
# 4F: velhice, morte em casa e refugiados.
var velhice = preload("res://velhice.gd").new(self)
# Árvore dos Desejos: os pedidos da vila, na praça.
var desejos = preload("res://desejos.gd").new(self)
var semente = preload("res://semente.gd").new(self)
# Essência: os marcos da ilha e o que o Livro da Criação ensina.
var essencia = preload("res://essencia.gd").new(self)
var livro: RefCounted
# O templo de pé: o do save antigo ou o que o jogador construiu. Nulo enquanto não houver.
var templo: Node3D
var auras: MultiMeshInstance3D
var arvores = preload("res://arvore_fisica.gd").new(self)
# Item 13: chão aplainado sob prédios em desnível.
var relevo = preload("res://chao.gd").new(self)
var paisagem: Node3D
# Só fica verdadeiro no fim do _ready: se algo quebrar no meio, a partida avisa em vez de seguir (partida.gd).
var montada := false
var vista_no_clique := Transform3D()
var apertou_em := -1.0
var iluminado: Node3D
var brilho := StandardMaterial3D.new()
var lume := 0
var brasa := 0
var entregas := 0

func objetivos() -> String:
	if esperando:
		return tr("OBJ_LUME") % tr("OBJ_PLANTAR")
	var lista := lista_do_lume()
	var bom: String = tr(OBJETIVOS[lista[lume]] if lume < lista.size() else "OBJ_CONCLUIDO")
	if lume < lista.size() and lista[lume] == "Madeira":
		bom += "  %d/5" % entregas
	var mau: String = tr(OBJETIVOS[BRASA[brasa]] if brasa < BRASA.size() else "OBJ_CONCLUIDO")
	return tr("OBJ_LUME") % bom + "\n" + tr("OBJ_BRASA") % mau

func do_zero() -> bool:
	return mapa >= MAPA_DO_ZERO

func lista_do_lume() -> Array:
	return LUME_DO_ZERO if do_zero() else LUME

func missao(acao: String) -> void:
	var lista := lista_do_lume()
	if lume < lista.size() and lista[lume] == acao:
		if acao == "Madeira":
			entregas += 1
			if entregas < 5:
				return
		lume += 1
		# Armazém e celeiro são o começo da vila, não um gesto de bondade: pagam a fé, sem mexer no alinhamento.
		if acao not in ["Armazém", "Celeiro"]:
			deus.agir("missao_lume")
	elif brasa < BRASA.size() and BRASA[brasa] == acao:
		brasa += 1
		deus.agir("missao_brasa")
	else:
		return
	rotinas.fe += 10
	som.tocar("vitoria")
	# Começando do zero, quem já ergueu o próximo pedido fora de ordem não precisa erguer outro.
	if do_zero() and lume < lista.size() and lista[lume] in ["Casa", "Armazém", "Celeiro"] and lista[lume] in construcao.prontos.values():
		missao(lista[lume])

func _ready() -> void:
	preload("res://copas.gd").refazer_todas()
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
	# U2: no alto à direita, o som e o botão do menu.
	var topo := HBoxContainer.new()
	topo.name = "Topo"
	topo.add_theme_constant_override("separation", 8)
	add_child(topo)
	HUD.canto(topo, Control.PRESET_TOP_RIGHT, Vector2(-18, 16))
	topo.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	# 3A: hora do dia (sol ou lua), o dia da partida e a velocidade, à esquerda do som.
	relogio = preload("res://ui/relogio.gd").new(self)
	topo.add_child(relogio)
	topo.add_child(som)
	var abrir_menu := Button.new()
	abrir_menu.name = "Menu"
	abrir_menu.text = tr("BOTAO_MENU")
	abrir_menu.tooltip_text = tr("DICA_MENU")
	abrir_menu.theme_type_variation = "BotaoFrio"
	abrir_menu.focus_mode = Control.FOCUS_NONE
	abrir_menu.pressed.connect(func(): if pedir_menu.get_connections().size() > 0: pedir_menu.emit())
	topo.add_child(abrir_menu)
	brilho.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brilho.albedo_color = Color(1,0.9,0.45,0.34)
	nitidez(self)
	get_tree().node_added.connect(nitidez)
	preparar_ilha()
	construcao = preload("res://construcao.gd").new(self)
	for casa in construcao.casas_em_ordem():
		cenario.registrar(casa)
	paisagem = preload("res://paisagem.gd").new(self)
	add_child(paisagem)
	paisagem.montar()
	add_to_group("graficos")
	aplicar_graficos(Opcoes.graficos())
	paisagem.proibir_vila()
	rotinas = script_rotinas.new(self)
	ceu = preload("res://ceu.gd").new(self, ciclo)
	add_child(ceu)
	# Item 25: só no build de diagnóstico (ou com --diagnostico-deslize).
	var diagnostico_deslize := preload("res://diagnostico_deslize.gd")
	if diagnostico_deslize.ligado():
		add_child(diagnostico_deslize.new())
	milagres =preload("res://milagres.gd").new(self)
	tutu = preload("res://tutu.gd").new(self)
	mao = preload("res://mao.gd").new($Mao)
	oficios.painel = preload("res://ui/painel_oficios.gd").new(self)
	oficios.gestao = preload("res://ui/painel_casa.gd").new(self)
	oficios.mostrar_marco()
	livro = preload("res://ui/livro.gd").new(self)
	auras = preload("res://auras.gd").new()
	add_child(auras)
	# 3C.1 (Jean e GPTÉCO, 22 dez): barra principal embaixo no centro, sempre visível, só com
	# [Construir] [Demolir] — [Chuva] [Fogo] — [Chamar Tutu].
	var principal := HBoxContainer.new()
	principal.name = "BarraPrincipal"
	principal.add_theme_constant_override("separation", 10)
	principal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(principal)
	HUD.canto(principal, Control.PRESET_CENTER_BOTTOM, Vector2(0, -18))
	principal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	principal.grow_vertical = Control.GROW_DIRECTION_BEGIN
	construcao.barra.reparent(principal, false)
	principal.add_child(divisoria())
	principal.add_child(milagres.barra)
	principal.add_child(divisoria())
	tutu.chamar.custom_minimum_size = Vector2(140, 66)
	tutu.chamar.reparent(principal, false)
	# Girar e cancelar só aparecem com uma construção, estrada ou martelo na mão (3C.1).
	var acoes := HBoxContainer.new()
	acoes.name = "AcoesDoDeus"
	acoes.add_theme_constant_override("separation", 18)
	acoes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(acoes)
	HUD.canto(acoes, Control.PRESET_BOTTOM_RIGHT, Vector2(-18, -18))
	acoes.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	acoes.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var controles := HBoxContainer.new()
	acoes.add_child(controles)
	controles.name = "Controles"
	controles.hide()
	controles.add_theme_constant_override("separation", 8)
	for sentido in [-1,0,1]:
		var b := Button.new()
		b.text = ["↶",tr("CONTROLE_CANCELAR"),"↷"][sentido+1]
		b.theme_type_variation = "BotaoFrio"
		b.tooltip_text = tr(["DICA_GIRAR_ESQUERDA", "DICA_CANCELAR", "DICA_GIRAR_DIREITA"][sentido+1])
		b.custom_minimum_size = Vector2(58, 66)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(controle.bind(sentido))
		controles.add_child(b)
	cursor = get_viewport().get_mouse_position()
	get_window().focus_exited.connect(foco.bind(false))
	get_window().focus_entered.connect(foco.bind(true))
	get_window().mouse_exited.connect(interromper_gesto)
	vista(1)
	montada = relevo.pronto and (["Tutu", "Vias", "Mao"] + ([] if do_zero() else ["Deposito", "Poco"])).all(func(nome): return has_node(nome)) and desejos.no != null

# Traço fino entre os grupos da barra principal.
func divisoria() -> Control:
	var d := Control.new()
	d.custom_minimum_size = Vector2(10, 66)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.draw.connect(func(): d.draw_line(Vector2(5, 14), Vector2(5, d.size.y - 14), HUD.cor("Mare"), 2))
	return d

# As texturas embutidas nos .glb vêm sem mipmaps. Sem eles, telhados e
# calçadas tremem e formam faixas (moiré) quando a câmera gira ou se afasta.
var texturas_nitidas := {}

func nitidez(no: Node) -> void:
	for parte in [no] + no.find_children("*", "MeshInstance3D", true, false):
		if not parte is MeshInstance3D or parte.mesh == null:
			continue
		for i in parte.mesh.get_surface_count():
			var material := parte.mesh.surface_get_material(i) as BaseMaterial3D
			if material == null or material.albedo_texture == null:
				continue
			var textura: Texture2D = material.albedo_texture
			if not texturas_nitidas.has(textura):
				var imagem := textura.get_image()
				if imagem == null or imagem.has_mipmaps() or imagem.is_compressed():
					texturas_nitidas[textura] = textura
				else:
					imagem.generate_mipmaps()
					var nova := ImageTexture.create_from_image(imagem)
					texturas_nitidas[textura] = nova
					texturas_nitidas[nova] = nova
			material.albedo_texture = texturas_nitidas[textura]
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

func controle(sentido: int) -> void:
	if sentido == 0:
		cancelar()
	elif construcao.tipo in ["","Estrada",construcao.MARTELO]:
		giro += sentido * PI/4
		atualizar_camera()
	else:
		construcao.girar(sentido)

func vista(numero: int) -> void:
	cancelar()
	destino_da_camera = null
	var delta: Vector3
	match numero:
		1:
			alvo = centro_da_praca() + Vector3(-1.0, 0.9, -2.0)
			delta = Vector3(35, 30, 21) * Escala.CAMERA
		2:
			# A casa 1 pode ter sido demolida (2.8): a vista vai para a primeira casa que sobrou.
			var casas: Array[Node3D] = construcao.casas_em_ordem()
			var casa: Vector3 = $Casa1.position if has_node("Casa1") and $Casa1 in construcao.prontos else (casas[0].position if not casas.is_empty() else centro_do_estoque())
			alvo = casa + Vector3.UP * 1.75 * Escala.CASA
			delta = Vector3(7, 3.8, 4) * Escala.CASA
		3:
			alvo = $Tutu.position + Vector3(1, 3, 0) * Escala.TUTU
			delta = Vector3(5, 2, 9) * Escala.TUTU
		4:
			# De frente pra árvore, na altura dos desejos.
			alvo = (desejos.no.position if desejos.colocada else centro_da_praca()) + Vector3.UP * 4.4
			delta = Vector3(3.5, 7.5, 21).rotated(Vector3.UP, desejos.no.rotation.y)
	altura_vista = alvo.y - altura_da_vila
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

# 4D: a câmera desliza até um lugar da ilha (clique num aviso), no relógio real. Mexer nela cancela.
var destino_da_camera: Variant = null
func levar_camera(p: Vector3) -> void:
	# Os mesmos limites de mover_camera, senão o deslize nunca chegaria.
	destino_da_camera = Vector2(clampf(p.x, -150, 150), clampf(p.z, -150, 150))

func deslizar_camera(real: float) -> void:
	if destino_da_camera == null:
		return
	if ancora != null:
		destino_da_camera = null
		return
	var falta: Vector2 = destino_da_camera - Vector2(alvo.x, alvo.z)
	if falta.length() < 0.2:
		destino_da_camera = null
		return
	falta *= 1.0 - exp(-7.0 * real)
	mover_camera(Vector3(falta.x, 0, falta.y))
	atualizar_camera()

func atualizar_camera() -> void:
	var direcao := Vector3(0, sin(inclinacao), cos(inclinacao))
	camera.position = alvo + direcao.rotated(Vector3.UP, giro) * distancia
	camera.look_at(alvo)

var com_foco := true
var aguardar_pressao := false

func foco(ativo: bool) -> void:
	com_foco = ativo
	if not ativo:
		interromper_gesto()

# A simulação e a pegada continuam. Descartar apenas o gesto incompleto.
func interromper_gesto() -> void:
	eventos.clear()
	historico.clear()
	chacoalho.zerar()
	if esperando:
		semente.soltar_clique()
		return
	if segurado and segurado != milagres.bola:
		na_mao = true
	ancora = null
	apertou_em = -1
	aguardar_pressao = true
	construcao.botao = 0
	construcao.pendente = false
	construcao.copiando = false
	milagres.pressionou = false
	colheita.parar()

func _input(event: InputEvent) -> void:
	if is_processing_unhandled_input() and event is InputEventMouse and not get_viewport().get_visible_rect().has_point(event.position):
		interromper_gesto()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and tutu and tutu.menu.visible:
		# Inclui cliques no HUD que não chegam a _unhandled_input.
		if not tutu.menu.get_global_rect().has_point(event.position):
			tutu.menu.hide()

func _unhandled_input(event: InputEvent) -> void:
	if not com_foco:
		return
	if esperando or nascendo:
		# Com a semente na mão: a câmera, plantar e o menu. O resto do jogo ainda não começou.
		if event is InputEventMouse:
			eventos.append(event)
		elif event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_1:
				vista(1)
			elif event.keycode == KEY_ESCAPE and pedir_menu.get_connections().size() > 0:
				get_viewport().set_input_as_handled()
				pedir_menu.emit()
		return
	if livro.aberto():
		# Com o Livro da Criação aberto, o teclado e o mouse são dele.
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_L]:
			get_viewport().set_input_as_handled()
			livro.fechar()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and construcao.catalogo.aberto():
			# 3C.1: Esc fecha o menu de construções sem abrir a pausa junto.
			get_viewport().set_input_as_handled()
			construcao.catalogo.fechar()
		elif event.keycode == KEY_ESCAPE and (oficios.painel.aberto() or oficios.gestao.aberto()) and mao_vazia():
			get_viewport().set_input_as_handled()
			oficios.painel.fechar()
			oficios.gestao.fechar()
		elif event.keycode == KEY_B and (mao_vazia() or construcao.tipo != "" or construcao.catalogo.aberto()):
			construcao.alternar_catalogo()
		elif event.keycode == KEY_L:
			livro.abrir()
		elif event.keycode == KEY_ESCAPE:
			if mao_vazia() and pedir_menu.get_connections().size() > 0:
				get_viewport().set_input_as_handled()
				pedir_menu.emit()
			else:
				cancelar()
		elif event.keycode == KEY_M and (mao_vazia() or construcao.tipo == construcao.MARTELO):
			if construcao.tipo == construcao.MARTELO:
				cancelar()
			else:
				construcao.selecionar(construcao.MARTELO)
		elif event.keycode in [KEY_Q, KEY_E, KEY_R] and construcao.tipo not in ["", "Estrada", construcao.MARTELO]:
			construcao.girar(1 if event.keycode == KEY_Q else -1)
		elif event.keycode >= KEY_1 and event.keycode <= KEY_4:
			vista(event.keycode - KEY_0)
		elif event.keycode == KEY_SPACE:
			alternar_pausa()
		elif event.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
			definir_ritmo(ritmo + 1)
		elif event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
			definir_ritmo(ritmo - 1)
		elif event.keycode == KEY_V and has_node("Casa1") and $Casa1 in construcao.prontos:
			vista(2)
			$Casa1/Visual.trocar(CASA_B if $Casa1/Visual.modelo == CASA_A else CASA_A)
			$Casa1.remove_meta("caixa_do_modelo")
			_solidos_chave = 0
	elif event is InputEventMouse:
		eventos.append(event)

func preparar_ilha() -> void:
	altura_da_vila = $Deposito.position.y
	cidade.praca = Praca.do_mapa(mapa) if praca_salva.is_empty() else Praca.de_dados(praca_salva)
	if do_zero():
		altura_da_vila = cidade.praca.nivel()
	else:
		esperando = false
	if mapa >= 2:
		montar_mapa_novo()
	escalar_ilha()
	# A ilha inclui uma segunda malha para o mar.
	var malhas := $Ilha.find_children("*", "MeshInstance3D")
	for malha: MeshInstance3D in malhas:
		if malha.get_aabb().size.y < 1:
			continue
		var corpo := StaticBody3D.new()
		corpo.collision_layer = 2
		add_child(corpo)
		corpo.global_transform = malha.global_transform
		# Item 13: o chão da ilha vai em blocos, para aplainar refazer só o pedaço mexido.
		if malha == malhas[0]:
			relevo.registrar(malha, MALHA_DO_CHAO)
			if relevo.montar_colisao(corpo):
				continue
		var forma := CollisionShape3D.new()
		forma.shape = malha.mesh.create_trimesh_shape()
		corpo.add_child(forma)
	templo = get_node_or_null("Templo")
	poco = get_node_or_null("Poco")
	for objeto in ([] if do_zero() else [$Deposito, poco]) + ([templo] if templo else []) + [$Tutu]:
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
	desejos.criar(lugar_da_arvore)
	# 3B: o celeiro inicial, pronto, na frente da praça (o lote entra nos fixos).
	# Começando do zero não há celeiro nem mural: quem põe é o jogador.
	if not do_zero():
		celeiros.criar_inicial()
		oficios.criar_marco()
	for ponto: Vector2 in cidade.praca.primeiros():
		criar_aldeao(Vector3(ponto.x, altura_da_vila, ponto.y))

const Aparencia = preload("res://aparencia.gd")

# Item 1 · O chão da ilha vem pintado de terra (cor por vértice) embaixo das ruas antigas e da praça
# grande. No mapa novo esses vértices (fora da praça e da rua de pedra novas) recebem a cor da grama
# em volta: cada um vazio pega a média dos vizinhos já pintados, de fora para dentro.
const MALHA_DO_CHAO := {inicio = -230.0, passo = 460.0 / 280.0, lado = 281}

func repintar_chao_de_terra(c: Script) -> void:
	var malha := $Ilha.find_children("*", "MeshInstance3D")[0] as MeshInstance3D
	var original := malha.mesh as ArrayMesh
	var dados := original.surface_get_arrays(0)
	var vertices: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var cores: PackedColorArray = dados[Mesh.ARRAY_COLOR]
	var lado: int = MALHA_DO_CHAO.lado
	if cores.is_empty() or vertices.size() != lado * lado:
		push_warning("Mapa novo: o chão da ilha mudou e a terra das ruas antigas não foi repintada.")
		return
	# Os vértices não vêm em ordem de grade: cada um vai para a célula (coluna, linha) da grade.
	var grade := PackedInt32Array()
	grade.resize(lado * lado)
	grade.fill(-1)
	for i in vertices.size():
		var coluna := roundi((vertices[i].x - MALHA_DO_CHAO.inicio) / MALHA_DO_CHAO.passo)
		var linha := roundi((vertices[i].z - MALHA_DO_CHAO.inicio) / MALHA_DO_CHAO.passo)
		if coluna < 0 or linha < 0 or coluna >= lado or linha >= lado:
			push_warning("Mapa novo: o chão da ilha mudou e a terra das ruas antigas não foi repintada.")
			return
		grade[linha * lado + coluna] = i
	# Células da grade a repintar. As que ficam embaixo da praça e da rua novas nem pintam nem servem de cor.
	var vazios := {}
	var cobertos := {}
	# Só a vizinhança da vila (as ruas antigas iam até uns 80 m do centro).
	var raio := Vector2.ONE * 115.0
	var primeira := Vector2i(((Praca.CENTRO_DO_MAPA - raio - Vector2.ONE * MALHA_DO_CHAO.inicio) / MALHA_DO_CHAO.passo).floor()).maxi(0)
	var ultima := Vector2i(((Praca.CENTRO_DO_MAPA + raio - Vector2.ONE * MALHA_DO_CHAO.inicio) / MALHA_DO_CHAO.passo).ceil()).mini(lado - 1)
	for linha in range(primeira.y, ultima.y + 1):
		for coluna in range(primeira.x, ultima.x + 1):
			var celula := linha * lado + coluna
			if grade[celula] >= 0:
				marcar_celula(c, celula, Vector2(vertices[grade[celula]].x, vertices[grade[celula]].z), vazios, cobertos)
	while not vazios.is_empty():
		var prontos := {}
		for celula: int in vazios:
			var soma := Color(0, 0, 0, 0)
			var n := 0
			var coluna := celula % lado
			for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
				var outra: int = celula + d.y * lado + d.x
				if coluna + d.x < 0 or coluna + d.x >= lado or outra < 0 or outra >= grade.size():
					continue
				if vazios.has(outra) or cobertos.has(outra) or grade[outra] < 0:
					continue
				soma += cores[grade[outra]]
				n += 1
			if n >= 2:
				prontos[celula] = soma / n
		if prontos.is_empty():
			break
		for celula: int in prontos:
			cores[grade[celula]] = prontos[celula]
			vazios.erase(celula)
	dados[Mesh.ARRAY_COLOR] = cores
	var nova := ArrayMesh.new()
	nova.add_surface_from_arrays(original.surface_get_primitive_type(0), dados, [], {}, original.surface_get_format(0) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	nova.surface_set_material(0, original.surface_get_material(0))
	# A sombra usa a malha simplificada da importação (a forma do chão não muda).
	nova.shadow_mesh = original.shadow_mesh
	malha.mesh = nova

# Terra embaixo de uma rua antiga ou da praça grande (até 3,5 m além da beira, onde a cor ainda puxa
# para terra) vira vazio; embaixo da praça e da rua novas fica coberto.
# A terra pintada na malha é a da vila antiga, então a conta é sempre no plano dela, onde quer que a praça esteja.
func marcar_celula(c: Script, celula: int, p: Vector2, vazios: Dictionary, cobertos: Dictionary) -> void:
	var uv := (p - Praca.CENTRO_DO_MAPA).rotated(Praca.GIRO_DO_MAPA)
	var rua: Array = Praca.RUA_DE_PEDRA
	if (not esperando and cidade.praca.dentro(p, -0.5 if cidade.praca.raio == 0.0 else 1.8)) or (cidade.praca.raio == 0.0 and absf(uv.y) < rua[2] * 0.5 * Escala.PRACA + 0.5 and absf(uv.x) < rua[1] * Escala.PRACA):
		cobertos[celula] = true
		return
	if Praca.ANTIGA.grow(3.5).has_point(uv) or (absf(uv.y) < rua[2] * 0.5 + 3.5 and absf(uv.x) < rua[1] + 3.0):
		vazios[celula] = true
		return
	for f in c.RUAS_DE_TERRA:
		var q := Geometry2D.get_closest_point_to_segment(uv, Vector2(f[0], f[1]), Vector2(f[2], f[3]))
		if uv.distance_to(q) < f[4] * 0.5 + 3.5:
			vazios[celula] = true
			return

# Item 1 · Mapa novo. Malhas de terra do vias.glb: as quatro ruas compridas (Mesh2 a Mesh4, a do meio
# cruza a rua de pedra) e as trilhas das pontas (Mesh5 a Mesh7). Ficam a rua de pedra (Mesh), a praça
# (Mesh8) e a borda dela (Mesh9).
const MALHAS_DE_TERRA := ["Mesh2", "Mesh3", "Mesh4", "Mesh5", "Mesh6", "Mesh7"]
# Casas iniciais no mapa novo, no plano da cidade (u ao longo da rua de pedra, v de través), com a
# porta virada para a rua. A frente fica a 0,6 m da beira, o caminho de terra da porta liga sozinho.
const CASAS_DO_MAPA_NOVO := [
	Vector3(-14.0, -3.9, 1), Vector3(14.0, -3.9, 1), Vector3(-14.0, 3.9, -1), Vector3(14.0, 3.9, -1),
	Vector3(-19.5, -3.9, 1), Vector3(19.5, -3.9, 1), Vector3(-19.5, 3.9, -1),
]

# Fora do alcance no save de antes da árvore: lá o templo continua e ela procura outro lugar (desejos.acomodar).
var lugar_da_arvore := Vector3.INF

# Altura do chão da vila: a do depósito da cena ou, na praça redonda, a do chão onde ela fica (praca.nivel).
var altura_da_vila := 0.0
# O poço de pé: o da cena nos mapas de antes, ou o que o jogador pôs. Nulo enquanto não houver.
var poco: Node3D

func centro_da_praca() -> Vector3:
	return Vector3(cidade.praca.centro.x, altura_da_vila, cidade.praca.centro.y)

# --- Começar do zero (ideia 25, rodada 3) ---------------------------------------------------------------

# As pilhas de graça (Jean e GPTÉCO, 26 dez): 60 madeiras, 16 pedras e 100 de comida. Ficam até serem gastas.
const KIT := [["madeira", 16], ["madeira", 16], ["madeira", 16], ["madeira", 12], ["pedra", 16], ["trigo", 35], ["trigo", 35], ["trigo", 30]]
# De frente pra câmera do começo, na grama colada na praça: duas fileiras de quatro.
const RUMO_DO_KIT := 1.3
const VAO_DO_KIT := 2.2
const ADULTOS_NO_COMECO := 16

# Onde fica o monte da vila sem armazém: ao lado do kit, um pouco mais pra fora.
func patio_da_vila() -> Vector3:
	var p: Vector2 = cidade.praca.lugar(RUMO_DO_KIT, cidade.praca.raio + 6.0)
	return Vector3(p.x, altura_da_vila, p.y)

# De onde se mede o que está perto do estoque: o depósito da cena ou, sem ele, o monte da vila.
func centro_do_estoque() -> Vector3:
	return $Deposito.position if has_node("Deposito") else patio_da_vila()

# Árvore e pedra saem de onde caem as pilhas, com folga pra andar em volta. Só na partida nova: depois o lugar é de todos.
var abrindo := false
func no_kit(q: Vector2) -> bool:
	return abrindo and q.distance_to(cidade.praca.lugar(RUMO_DO_KIT, cidade.praca.raio + 1.9 + VAO_DO_KIT * 0.5)) < VAO_DO_KIT * 2.5

func dar_kit() -> void:
	var praca: Praca = cidade.praca
	for i in KIT.size():
		var longe := praca.raio + 1.9 + VAO_DO_KIT * (i / 4)
		var p := praca.lugar(RUMO_DO_KIT + (i % 4 - 1.5) * VAO_DO_KIT / longe, longe)
		var lugar = solo_em(Vector3(p.x, 0, p.y))
		if lugar == null or ocupado_lenha(lugar):
			lugar = lenha.lugar_no_patio(patio_da_vila(), 2)
		lenha.criar(lugar, KIT[i][1], false, KIT[i][0], KIT[i][0] == "trigo")

# Todos adultos e sem casa, cada um no seu lugar da praça.
func povoar_do_zero() -> void:
	while rotinas.moradores.size() < ADULTOS_NO_COMECO:
		rotinas.registrar(criar_aldeao(centro_da_praca()), null)
	for m in rotinas.moradores:
		m.corpo.position = rotinas.lugar_na_praca(m)

func montar_mapa_novo() -> void:
	var c := preload("res://construcao.gd")
	var vias := $Vias as Node3D
	for nome in MALHAS_DE_TERRA:
		if vias.has_node(nome):
			vias.get_node(nome).free()
	# Praça e rua de pedra a 70% em volta do cruzamento (o centro da cidade fica no lugar).
	var praca: Praca = cidade.praca
	var centro := Vector3(praca.centro.x, 0, praca.centro.y)
	vias.transform = Transform3D(Basis.from_scale(Vector3(Escala.PRACA, 1, Escala.PRACA)), centro * (1 - Escala.PRACA))
	if praca.raio > 0.0:
		return montar_praca_redonda(vias, c)
	# Templo, depósito, poço, Tutu e mão chegam para o centro na mesma proporção.
	for nome in ["Templo", "Deposito", "Poco", "Tutu", "Mao"]:
		var objeto := get_node(nome) as Node3D
		var plano := Vector3(objeto.position.x, 0, objeto.position.z)
		var novo := centro + (plano - centro) * Escala.PRACA
		objeto.position = Vector3(novo.x, objeto.position.y, novo.z)
	# O templo vai um pouco mais para o fundo da praça (v -8 em vez de -7): a caixa dele no mapa dos
	# aldeões é alinhada ao mundo e, em -7, cobria o ponto onde nascem os primeiros aldeões. A quina dessa
	# caixa ainda passa do meio da rua, sem fechar a passagem (a praça em volta é caminho). A base redonda
	# (11,9 m) não cabe inteira entre a rua e o fundo da praça de 70%: fica a rua livre e a borda de trás
	# dos degraus passa um pouco da praça. A praça inteira vai ser refeita depois (Jean, 21 dez).
	var fundo: Vector2 = praca.mundo(Vector2(0, -8))
	$Templo.position = Vector3(fundo.x, $Templo.position.y, fundo.y)
	if mapa >= MAPA_DA_ARVORE:
		# A base da árvore tem o tamanho da do templo e fica no mesmo lugar.
		lugar_da_arvore = $Templo.position
		$Templo.free()
	repintar_chao_de_terra(c)
	for i in CASAS_DO_MAPA_NOVO.size():
		var casa := get_node("Casa%d" % (i + 1)) as Node3D
		var dados: Vector3 = CASAS_DO_MAPA_NOVO[i]
		var p: Vector2 = praca.mundo(Vector2(dados.x, dados.y))
		# A porta (Entrada) fica no +Z do modelo. dados.z: 1 = porta para +v, -1 = para -v.
		var porta: Vector2 = Vector2(0, dados.z).rotated(-praca.giro)
		casa.transform = Transform3D(Basis(Vector3.UP, atan2(porta.x, porta.y)), Vector3(p.x, casa.position.y, p.y))

# Mapa 4 · O que já nasce pronto, em volta da praça redonda: rumo (praca.lugar), distância da beira e um desvio da
# porta, que olha pra praça. Nada chega a menos de uns 4 m da beira: dá pra puxar estrada em qualquer direção.
# No mapa 5 nada disso existe: saem todos daqui.
const EM_VOLTA_DA_PRACA := {
	Casa1 = [2.72, 6.8, 0.10], Casa2 = [3.22, 7.6, -0.12], Casa3 = [3.70, 6.4, 0.06],
	Casa4 = [5.62, 6.6, -0.10], Casa5 = [6.10, 7.4, 0.08], Casa6 = [0.32, 6.4, -0.05], Casa7 = [5.10, 7.8, 0.12],
	Deposito = [1.95, 7.6, 0.0], Poco = [2.40, 5.4, 0.0],
}
var calcada: Node3D

func montar_praca_redonda(vias: Node3D, c: Script) -> void:
	var praca: Praca = cidade.praca
	# A rua de pedra fica escondida: o ladrilho das estradas novas sai da malha dela.
	for nome in ["Mesh8", "Mesh9"]:
		vias.get_node(nome).free()
	vias.get_node("Mesh").hide()
	if not esperando:
		calcar()
		lugar_da_arvore = centro_da_praca()
	$Templo.free()
	repintar_chao_de_terra(c)
	if do_zero():
		cidade.estoque = {"madeira": 0, "pedra": 0}
	for nome: String in EM_VOLTA_DA_PRACA:
		var dados: Array = EM_VOLTA_DA_PRACA[nome]
		var no := get_node(nome) as Node3D
		if do_zero():
			no.free()
			continue
		var p := praca.lugar(dados[0], praca.raio + dados[1])
		no.transform = Transform3D(Basis(Vector3.UP, praca.virado(p) + dados[2]), Vector3(p.x, no.position.y, p.y))
	if esperando:
		return semente.acomodar_tutu()
	for nome in ["Tutu", "Mao"]:
		var no := get_node(nome) as Node3D
		var p := praca.lugar(0.42, praca.raio - 1.9 if nome == "Tutu" else praca.raio + 1.0)
		no.position = Vector3(p.x, no.position.y, p.y)
	$Tutu.rotation.y = 0.45

# O calçamento da praça redonda e a árvore ficam na altura do chão da vila.
func calcar() -> void:
	calcada = preload("res://praca_modelo.gd").criar(cidade.praca.raio)
	add_child(calcada)
	calcada.position = centro_da_praca()
	calcada.rotation.y = cidade.praca.giro

# Plantou (semente.gd): a praça nasce aqui, na ilha que já está montada. Nada da simulação rodou antes, e a grade de
# caminhos só é feita no primeiro passo dela; por isso o resultado é o mesmo de abrir um save com a praça neste lugar.
func fundar(onde: Vector2) -> void:
	esperando = false
	cidade.praca = Praca.redonda(onde, Praca.RAIO_DA_NOVA)
	construcao.praca = cidade.praca
	altura_da_vila = cidade.praca.nivel()
	relevo.aplainar_praca(cidade.praca, altura_da_vila)
	calcar()
	desejos.por_na_praca(centro_da_praca())
	paisagem.proibir_praca()
	rotinas.assentos.clear()
	rotinas.lugares_na_praca.clear()

# Lote que não fecha inteiro (o recanto do Tutu e o pé da árvore na praça redonda): quem marca caminho, assento ou
# parada pergunta por aqui, com a folga de quem anda.
func lote_aberto(area: Rect2) -> bool:
	return recanto.aberto(area) or desejos.lote_aberto(area)

func tampa(area: Rect2, folga: float, p: Vector2) -> bool:
	return desejos.tampa(area, folga, p) if desejos.lote_aberto(area) else recanto.tampa(area, folga, p)

# Escala B: prédios, Tutu, árvores e pedras que já vêm na cena da ilha. Cada um encolhe em volta da
# própria origem (no chão); a posição não muda. Os criados depois já nascem na escala.
func escalar_ilha() -> void:
	for objeto: Node in get_children():
		if not objeto is Node3D:
			continue
		var fator := 1.0
		var nome := objeto.scene_file_path.get_file().get_basename()
		if objeto.has_meta("tipo_predio") or objeto.name == "Poco":
			fator = Escala.CASA
		elif objeto.name == "Deposito":
			fator = Escala.ARMAZEM
		elif objeto.name == "Templo":
			fator = Escala.TEMPLO
		elif objeto.name == "Tutu":
			fator = Escala.TUTU
		elif nome in ["arvore", "arvore_b", "pinheiro", "frutifera"]:
			fator = Escala.ARVORE
		elif nome == "pedra":
			fator = Escala.PEDRA
			arvores.preparar_cascos(objeto)
		if fator != 1.0:
			objeto.basis = objeto.basis * fator

# Escala B: a caixa de pegar fica com a largura de antes no mundo (local / Escala.ALDEAO), pra o
# aldeão menor continuar fácil de pegar com a mão. A altura acompanha o corpo, pra um clique bem
# acima da cabeça (arrastar a câmera, copiar a casa atrás) não pegar o aldeão.
const CAIXA_ALDEAO := AABB(Vector3(-1.3 / Escala.ALDEAO, 0, -1.3 / Escala.ALDEAO), Vector3(2.6 / Escala.ALDEAO, 5.5, 2.6 / Escala.ALDEAO))
# 4B: a criança é bem menor; a caixa mais larga deixa ela quase tão fácil de pegar quanto um adulto.
const CAIXA_CRIANCA := AABB(CAIXA_ALDEAO.position * 1.6, Vector3(CAIXA_ALDEAO.size.x * 1.6, 5.5, CAIXA_ALDEAO.size.z * 1.6))

func e_aldeao(objeto: Node3D) -> bool:
	var caixa = caixas.get(objeto)
	return caixa == CAIXA_ALDEAO or caixa == CAIXA_CRIANCA

func criar_aldeao(ponto: Vector3, variante: int = randi()) -> Node3D:
	var pessoa := ALDEAO.instantiate() as Node3D
	add_child(pessoa)
	pessoa.position = ponto
	# 4A: sem chapéu até ganhar um ofício.
	Aparencia.aplicar(pessoa, variante, 0)
	# Escala B: depois da aparência, que define o tamanho base (com a variação de cada um).
	pessoa.scale *= Escala.ALDEAO
	pessoa.set_meta("adulto", pessoa.scale)
	caixas[pessoa] = CAIXA_ALDEAO
	return pessoa

# Chão bom para árvore ou pedra: grama plana, fora da praça, das ruas e das construções.
func chao_de_arvore(ponto: Vector3, ignorar: Node3D = null) -> bool:
	var q := Vector2(ponto.x, ponto.z)
	var solo = solo_em(ponto)
	if solo == null or solo.y <= 1.9 or solo.y >= 21 or not construcao.lugar_de_arvore(q):
		return false
	for lado in [Vector3.RIGHT, Vector3.FORWARD]:
		var vizinho = solo_em(ponto + lado)
		if vizinho == null or absf(vizinho.y - solo.y) >= 1.1:
			return false
	for n in caixas:
		if n != ignorar and area(n, n.position).grow(1).has_point(q):
			return false
	return true

const FONTES = ["arvore", "arvore_b", "pinheiro", "frutifera", "pedra"]

# Pedras a mais da partida nova (Jean, 26 dez): o dobro das seis da cena. São da ilha, com caminho a pé, e a mais de 38 m do
# centro, fora da região de plantar da praça nova (ideia 25). Save antigo traz as dele. x, z e tamanho.
const PEDRAS_A_MAIS := [Vector3(34.4, 49.6, 0.66), Vector3(18.7, -14.3, 0.58), Vector3(-30.2, 38.8, 0.74), Vector3(44.6, 26.5, 0.62), Vector3(-14.3, -32.4, 0.78), Vector3(16.3, 61.8, 0.54)]

func espalhar_pedras() -> void:
	for i in PEDRAS_A_MAIS.size():
		var p: Vector3 = PEDRAS_A_MAIS[i]
		var pedra: Node3D = preload("res://modelos/pedra.glb").instantiate()
		pedra.name = "PedraNova%d" % (i + 1)
		add_child(pedra)
		pedra.basis = Basis.from_euler(Vector3(0.5 * i, 1.7 * i, 0.3 * i)).scaled(Vector3.ONE * p.z)
		pedra.position = solo_em(Vector3(p.x, 0, p.y))
		registrar(pedra)
		apoiar_pedra(pedra)
		rotinas.reservas[pedra] = 20

# Árvores e pedras que começam na praça, numa rua ou colada numa construção
# vão para a grama livre mais próxima.
func realocar_fontes() -> void:
	for objeto: Node3D in caixas.keys():
		if objeto.scene_file_path.get_file().get_basename() not in FONTES or objeto == tutu.carga:
			continue
		var q := Vector2(objeto.position.x, objeto.position.z)
		# Ao continuar a partida, preservar o tronco solto que aguarda o Tutu.
		if arvore_deitada(objeto) or (construcao.lugar_de_arvore(q) and not no_kit(q)):
			continue
		var achou := false
		for anel in range(1, 40):
			for i in anel * 6:
				var candidato := objeto.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / (anel * 6)) * anel
				if chao_de_arvore(candidato, objeto) and not no_kit(Vector2(candidato.x, candidato.z)):
					objeto.position = solo_em(candidato)
					achou = true
					break
			if achou:
				break

func registrar(objeto: Node3D) -> void:
	caixas[objeto] = caixa_local(objeto)
	cenario.registrar(objeto)

# Varredura, rodada 4: com a mão parada o molde só é conferido de novo quatro vezes por segundo (alguém pode
# ter deixado algo ali). Mexeu, girou, trocou ou a vila ganhou obra, prédio ou rua: na hora.
const RECONFERIR_MOLDE := 0.25
var molde_conferido := []
var molde_conferido_em := 0.0
var texto_do_molde := ""

func molde_mudou(chao: Variant) -> bool:
	var c = construcao
	var agora := Time.get_ticks_msec() * 0.001
	var estado := [c.tipo, chao, cursor, c.angulo, c.giro_manual, c.inicio, c.trilha.size(), c.pendente, c.obras.size(), c.vias.size(), fixos.size(), Input.is_key_pressed(KEY_SHIFT), Input.is_key_pressed(KEY_CTRL)]
	if estado == molde_conferido and c.aviso.text == texto_do_molde and not c.pendente and c.tipo != c.MARTELO and agora - molde_conferido_em < RECONFERIR_MOLDE:
		return false
	molde_conferido = estado
	molde_conferido_em = agora
	return true

func aplicar_graficos(g: Dictionary) -> void:
	$Sol.directional_shadow_mode = g.faixas
	paisagem.aplicar_graficos(g)

func caixa_local(objeto: Node3D) -> AABB:
	var caixa := AABB()
	for parte: MeshInstance3D in objeto.find_children("*", "MeshInstance3D"):
		var local: Transform3D = objeto.global_transform.affine_inverse() * parte.global_transform
		caixa = caixa.merge(local * parte.get_aabb())
	return caixa

func ocupado_lenha(p: Vector3) -> bool:
	for n in caixas:
		if n != segurado and n not in voos and n.position.distance_squared_to(p) < 4:
			return true
	return false

func remover_arvore(arvore: Node3D) -> void:
	tirar_das_fontes(arvore)
	arvore.queue_free()

# Jean, 26 dez: saiu a última madeira, a árvore cai e some; saiu a última pedra, a rocha afunda. Antes ficavam de pé
# com cara de inteiras e sem render nada na mão. Pro jogo elas somem na hora: aqui só sobra o desenho.
const QUEDA_DA_ESGOTADA := 0.9
func esgotar(fonte: Node3D) -> void:
	var em_pe := not fonte.scene_file_path.ends_with("/pedra.glb") and not arvore_deitada(fonte)
	var fundo: float = caixas[fonte].size.y * fonte.scale.y if fonte.scene_file_path.ends_with("/pedra.glb") else 2.5
	tirar_das_fontes(fonte)
	cenario.esquecer(fonte)
	var fim := fonte.create_tween()
	if em_pe:
		var deitada := Basis(Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU), PI * 0.47) * fonte.basis.orthonormalized()
		fim.tween_property(fonte, "quaternion", deitada.get_rotation_quaternion(), QUEDA_DA_ESGOTADA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fim.tween_interval(0.6)
	fim.tween_property(fonte, "position:y", fonte.position.y - fundo, 1.2)
	fim.tween_callback(fonte.queue_free)

func tirar_das_fontes(arvore: Node3D) -> void:
	lenha.liberar(arvore)
	if tutu.arvore == arvore:
		tutu.arvore = null
		tutu.parar()
	for m in rotinas.moradores:
		if m.fonte == arvore:
			m.esperar()
	milagres.apagar(arvore)
	arvores.esquecer(arvore)
	voos.erase(arvore)
	milagres.brotos.erase(arvore)
	rotinas.reservas.erase(arvore)
	caixas.erase(arvore)

# O menu do Tutu não ocupa a mão. A pausa fecha o painel de interação.
func mao_vazia() -> bool:
	return segurado == null and construcao.tipo == "" and milagres.escolha == "" and ancora == null and not colheita.ativa

func cancelar(restaurar := false) -> void:
	# A semente não sai da mão sem ser plantada. O clique que ainda não foi lido também morre aqui (GPTÉCO, 27 dez):
	# senão ele plantava, ou puxava a câmera sem botão, ao fechar o menu.
	if esperando:
		eventos.clear()
		semente.soltar_clique()
		return
	tutu.menu.hide()
	colheita.parar()
	milagres.cancelar()
	construcao.cancelar()
	eventos.clear()
	ancora = null
	if segurado and not restaurar:
		largar_deitada()
	elif segurado:
		segurado.transform = pose_original
		# Pego no ar: volta a cair de onde estava, sem velocidade, em vez de ficar parado no ar.
		if pego_no_ar:
			voos[segurado] = Vector3.ZERO
		elif segurado in rotinas.reservas:
			# Voltou pro mesmo lugar: mantém o tempo de chão que já tinha (item 24).
			lenha.marcar(segurado, true)
		segurado = null
	na_mao = false
	apertou_em = -1

# Item 29 (Jean 21 dez): com o mouse sobre um menu ou botão, a mão fica no último ponto de verdade do
# mundo. Sem isso, o raio passava pelo botão e caía lá no fundo, e o Tutu seguindo corria atrás.
var ultimo_terreno: Variant = null
# Revisão do GPT (22 dez): depois de fechar o menu (clicar em Seguir, por exemplo), o cursor guardado ainda
# é o da beirada do menu. O ponto fica congelado até o mouse mexer de novo sobre o mundo.
var congelado_ate_mexer := false
# A câmera de quando o ponto congelou: se ela se mexer (teclado, roda), o ponto volta a valer.
var camera_ao_congelar := Transform3D()
func mouse_na_interface() -> bool:
	if tutu and tutu.menu.visible and tutu.menu.get_global_rect().grow(MARGEM_DO_MENU).has_point(cursor):
		return true
	var sob_o_mouse := get_viewport().gui_get_hovered_control()
	return sob_o_mouse != null and sob_o_mouse.is_visible_in_tree() and sob_o_mouse.mouse_filter == Control.MOUSE_FILTER_STOP
# A beirada em volta do menu do Tutu também conta: o menu fica em cima dele e o raio ali já vai longe.
const MARGEM_DO_MENU := 24.0

func descartar_movimentos_em(area: Rect2) -> void:
	eventos.assign(eventos.filter(func(e: InputEventMouse): return not (e is InputEventMouseMotion and area.has_point(e.position))))
	congelado_ate_mexer = true
	camera_ao_congelar = camera.global_transform

func terreno() -> Variant:
	if mouse_na_interface():
		congelado_ate_mexer = true
		camera_ao_congelar = camera.global_transform
		return ultimo_terreno
	if congelado_ate_mexer and camera.global_transform.is_equal_approx(camera_ao_congelar):
		return ultimo_terreno
	congelado_ate_mexer = false
	ultimo_terreno = terreno_sob_o_cursor()
	return ultimo_terreno

func terreno_sob_o_cursor() -> Variant:
	var inicio := camera.global_position
	var fim := inicio + camera.project_ray_normal(cursor) * 600
	var raio := PhysicsRayQueryParameters3D.create(inicio, fim, 2)
	var hit := get_world_3d().direct_space_state.intersect_ray(raio)
	return hit.get("position")

# Pego no meio do movimento: a velocidade some (não sai arremessado sozinho) e o corpo rígido da
# árvore é desligado. Na mão, a árvore fica em pé como qualquer outra.
var pego_no_ar := false
func tirar_do_voo(objeto: Node3D) -> void:
	voos.erase(objeto)
	arvores.esquecer(objeto)
	if objeto in rotinas.reservas and not objeto.scene_file_path.ends_with("/pedra.glb"):
		objeto.rotation = Vector3.ZERO

func escolher(chao: Vector3) -> Node3D:
	var inicio := camera.global_position
	var perto := inicio.distance_squared_to(chao)
	var raio := inicio.direction_to(chao)
	var escolhido: Node3D
	for objeto in caixas:
		# Regarrar (Jean 20 dez): árvore, pedra ou aldeão ainda caindo ou rolando também podem ser pegos.
		# Só inverte o transform dos aldeões próximos ao raio. A esfera contém a caixa
		# mesmo em queda, girando e com a escala individual de cada modelo.
		if caixas[objeto] == CAIXA_ALDEAO or caixas[objeto] == CAIXA_CRIANCA:
			var d2 := (objeto.global_position - inicio).cross(raio).length_squared()
			if d2 > (objeto.global_basis * caixas[objeto].end).length_squared():
				continue
		if not objeto.visible or objeto == tutu.carga or objeto in milagres.incendios or objeto in milagres.brotos:
			continue
		var local := objeto.global_transform.affine_inverse()
		var ponto = caixas[objeto].intersects_segment(local * inicio, local * chao)
		if ponto != null:
			var d := inicio.distance_squared_to(objeto.to_global(ponto))
			if d < perto:
				perto = d
				escolhido = objeto
	return escolhido

func pesada_demais(objeto: Node3D) -> bool:
	return is_instance_valid(objeto) and mao.peso_da_pedra(objeto, caixas[objeto]) > 1.0

func destacar(novo: Node3D) -> void:
	if is_instance_valid(iluminado):
		if iluminado == novo:
			return
		if iluminado is MeshInstance3D:
			iluminado.material_overlay = null
		for parte in iluminado.find_children("*","MeshInstance3D"):
			if parte.material_overlay == brilho:
				parte.material_overlay = null
	iluminado = novo
	if novo:
		if novo is MeshInstance3D:
			novo.material_overlay = brilho
		for parte in novo.find_children("*","MeshInstance3D"):
			if not parte.material_overlay:
				parte.material_overlay = brilho

func mouse(event: InputEventMouse) -> void:
	if not com_foco:
		return
	if aguardar_pressao and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			return
		aguardar_pressao = false
		historico.clear()
	cursor = event.position
	# Qualquer evento do mouse no mundo (mexer ou clicar) traz a posição de verdade.
	congelado_ate_mexer = false
	if colheita.ativa and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		colheita.parar()
		if not event.pressed:
			return
	if not aguardar_pressao and event is InputEventMouseMotion and chacoalhou(event):
		return
	if event is InputEventMouseButton and not segurado and ancora == null:
		var solo = terreno()
		if event.pressed and event.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			tutu.menu.hide()
		if milagres.mouse(event, solo) or construcao.mouse(event, solo):
			return
	if event is InputEventMouseMotion:
		camera_pelo_mouse(event)
	elif event.button_index == MOUSE_BUTTON_LEFT and segurado:
		if segurado == milagres.bola:
			if not event.pressed and terreno() != null:
				soltar(terreno())
				segurado = null
		elif event.pressed:
			apertou_em = tempo
			pos_pressao = cursor
			historico.clear()
			var solo = terreno()
			if solo != null:
				amostrar(solo)
		elif apertou_em >= 0 or not na_mao:
			apertou_em = -1
			if not na_mao or terreno() == null:
				na_mao = true
				chacoalho.zerar()
			else:
				largar(terreno())
	elif event.button_index == MOUSE_BUTTON_LEFT:
		var chao = terreno()
		if event.pressed and chao != null:
			segurado = escolher(chao)
			if tutu.clicar(chao, segurado):
				segurado = null
				return
			if pesada_demais(segurado):
				segurado = null
				som.tocar("cancelar")
				return
			if segurado:
				som.tocar("pegar")
				lenha.cancelar(segurado)
				pego_no_ar = segurado in voos
				if pego_no_ar:
					tirar_do_voo(segurado)
				origem = segurado.position
				pose_original = segurado.transform
				na_mao = false
				apertou_em = -1
				if arvore_deitada(segurado):
					segurado.rotation = Vector3.ZERO
				clique = cursor
				vista_no_clique = camera.global_transform
				historico.clear()
				amostrar(chao)
			elif not oficios.clicar(chao):
				if construcao.copiar(chao):
					colheita.armar(chao)
				else:
					ancora = chao
		elif not event.pressed:
			ancora = null
	else:
		camera_pelo_mouse(event)
	atualizar_camera()

# Arrastar puxa o mapa, o botão direito ou o do meio gira, e a roda aproxima.
func camera_pelo_mouse(event: InputEventMouse) -> void:
	if event is InputEventMouseMotion:
		if ancora != null:
			var plano := Plane(Vector3.UP, ancora.y)
			var ponto = plano.intersects_ray(camera.position, camera.project_ray_normal(cursor))
			if ponto != null:
				mover_camera(ancora - ponto)
		elif event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			var ajuste: float = Opcoes.valor("velocidade_camera") * (-1.0 if Opcoes.valor("inverter_camera") else 1.0)
			giro -= event.relative.x * 0.008 * ajuste
			inclinacao = clampf(inclinacao + event.relative.y * 0.005 * ajuste, 0.12, 1.4)
	elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		distancia = maxf(3.5, distancia * exp(-0.12))
	elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		distancia = minf(175, distancia * exp(0.12))

# M3: chacoalhar a mão com um molde na mão cancela, sem precisar do Esc.
# M4: com a árvore na mão e sem clique, chacoalhar solta a árvore deitada.
# Girar a câmera (direito ou central) e arrastar o mapa não contam.
func chacoalhou(event: InputEventMouseMotion) -> bool:
	var arvore: bool = na_mao and apertou_em < 0 and not colheita.ativa
	if (construcao.tipo == "" and not arvore) or ancora != null or event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
		chacoalho.zerar()
		return false
	if not chacoalho.registrar(event.relative.x, get_viewport().get_visible_rect().size.x, tempo):
		return false
	som.tocar("cancelar")
	if arvore:
		largar_deitada()
	else:
		soltar_molde()
		construcao.cancelar()
	return true

# Só poeira no ponto de cancelamento.
func soltar_molde() -> void:
	var modelo: Node3D = construcao.molde
	if not modelo or not modelo.visible:
		return
	var poeira := preload("res://particulas.gd").new().particulas("ccab81", 0.7, 1.6)
	poeira.amount = 12
	poeira.one_shot = true
	poeira.explosiveness = 1
	poeira.lifetime = 0.34
	poeira.spread = 55
	poeira.position = modelo.position + Vector3.UP * 0.18
	poeira.finished.connect(poeira.queue_free)
	add_child(poeira)

func largar(chao: Vector3) -> void:
	amostrar(chao)
	var impulso := impulso_do_arrasto()
	if impulso.is_zero_approx():
		if colheita.entregar_da_mao(chao) or suprimentos.entregar_da_mao(chao):
			return
		# 4A: só solto com a mão parada ele ganha o ofício do lugar.
		oficios.soltar(segurado, chao)
	iniciar_queda(impulso)

func largar_deitada() -> void:
	iniciar_queda(Vector3.ZERO)

func iniciar_queda(impulso: Vector3) -> void:
	voos[segurado] = impulso
	segurado.remove_meta("do_tutu")
	segurado = null
	na_mao = false
	apertou_em = -1
	chacoalho.zerar()

# Só um segundo gesto parado planta. Arrastar continua disponível sem limite de tempo.
func plantar_se_segurou() -> void:
	if not na_mao or apertou_em < 0 or segurado not in rotinas.reservas or segurado.scene_file_path.ends_with("/pedra.glb"):
		return
	if cursor.distance_to(pos_pressao) > 7:
		apertou_em = tempo
		pos_pressao = cursor
	if tempo - apertou_em < SEGURAR_PARA_PLANTAR:
		return
	var chao = terreno()
	if chao == null:
		return
	if suprimentos.entregar_da_mao(chao):
		return
	if construcao.ligado(rotinas.plano(chao), true):
		largar_deitada()
		return
	var objeto := segurado
	segurado = null
	na_mao = false
	apertou_em = -1
	pousar(objeto, chao, Vector3.ZERO)

func destino(chao: Variant) -> Vector3:
	# Clicar na copa sem arrastar deve manter a base da árvore onde estava.
	# Com a árvore presa na mão, mover a câmera também conta como sair do lugar.
	if chao == null or chao.y <= 0 or (cursor.distance_to(clique) < 3 and camera.global_transform.is_equal_approx(vista_no_clique)):
		return origem
	return chao

func eixo(positivo: Key, negativo: Key, seta_pos: Key, seta_neg: Key) -> int:
	var frente := Input.is_key_pressed(positivo) or Input.is_key_pressed(seta_pos)
	var tras := Input.is_key_pressed(negativo) or Input.is_key_pressed(seta_neg)
	return int(frente) - int(tras)

var cenario := preload("res://cenario_lotes.gd").new()
var multidao := preload("res://multidao.gd").new()

func _process(dt: float) -> void:
	multidao.atualizar(self, dt)
	if not esperando:
		auras.atualizar(self, dt)
	cenario.atualizar(self)
	desejos.animar(dt)

# 3A: `dt` é o tempo da simulação deste passo (já multiplicado pela velocidade, zero em pausa).
# A interação usa o tempo real do passo. Em 2× e 3× ela roda uma vez por quadro desenhado, com o
# tempo real somado, para não pesar com os passos a mais.
func _physics_process(dt: float) -> void:
	var real := dt / Engine.time_scale if Engine.time_scale > 0.0 else 1.0 / Engine.physics_ticks_per_second
	tempo += real
	if esperando:
		# Nada anda antes de plantar: nem dia, nem fome, nem gente, nem bicho.
		return semente.passo(real)
	if nascendo:
		return semente.cena.passo(real)
	ciclo.avancar(dt)
	deus.atualizar(dt)
	if rotinas:
		rotinas.noite = ciclo.noite()
	dt_ceu += dt
	atualizar_voos(dt)
	arvores.atualizar(dt)
	milagres.atualizar(dt)
	# 3C: o trigo cresce no tempo da simulação, de dia e de noite.
	campos.atualizar(dt)
	colheita.colher(dt, chao_do_quadro)
	# 3E: a vila come do celeiro.
	celeiros.comer(dt)
	simular_aldeoes(dt)
	essencia.atualizar(dt)
	real_acumulado += real
	var quadro := Engine.get_process_frames()
	if ritmo > 1 and Engine.is_in_physics_frame() and quadro == quadro_interativo:
		tutu.atualizar(dt, chao_do_quadro)
		return
	quadro_interativo = quadro
	real = real_acumulado
	real_acumulado = 0.0
	for evento in eventos:
		mouse(evento)
	eventos.clear()
	plantar_se_segurou()
	if colheita.armada or apertou_em >= 0:
		colheita.conferir_gesto(terreno())
	if com_foco and ancora == null and not livro.aberto():
		camera_pelo_teclado(real)
	# Com o Livro aberto a câmera espera e termina o deslize depois de fechar (GPTÉCO, 26 dez).
	if not livro.aberto():
		deslizar_camera(real)
	# Revisão 3A: o céu e as janelas mudam uma vez por quadro desenhado, com o tempo somado.
	ceu.atualizar(dt_ceu)
	dt_ceu = 0.0
	var chao = terreno()
	chao_do_quadro = chao
	tutu.atualizar(dt, chao)
	pintar_ceu()
	if molde_mudou(chao):
		construcao.atualizar(chao)
		texto_do_molde = construcao.aviso.text
	construcao.catalogo.atualizar()
	$AcoesDoDeus/Controles.visible = construcao.tipo != ""
	construcao.posicionar_barras(chao)
	milagres.mirar(chao)
	# Revisão do GPTÉCO da 3C.1: com o menu de construções aberto, nada do mundo acende nem mostra dica
	# (o estoque do armazém cobria o custo dos cartões).
	var catalogo_aberto: bool = construcao.catalogo.aberto()
	if chao != null and not segurado and ancora == null and construcao.tipo == "" and milagres.escolha == "" and not catalogo_aberto and not colheita.ativa:
		destacar(escolher(chao))
	else:
		destacar(null)
	if pesada_demais(iluminado):
		construcao.aviso.text = tr("PEDRA_PESADA")
	elif construcao.aviso.text == tr("PEDRA_PESADA"):
		construcao.aviso.text = ""
	# R13: apontar uma casa mostra quantos moram nela (ex.: 2/3).
	var texto_casa := ""
	var mao_livre: bool = chao != null and iluminado == null and not segurado and ancora == null and construcao.tipo == "" and milagres.escolha == "" and not catalogo_aberto
	construcao.acender_beira(chao if ancora == null and not segurado and not catalogo_aberto else null, mao_livre, real)
	var predio: Node3D = construcao.predio_no_raio(chao) if mao_livre else null
	texto_casa = armazens.dica(predio if predio in armazens.locais else null,cursor,real)
	var dica_celeiro: String = celeiros.dica(predio if predio in celeiros.locais else null,cursor,real)
	if not dica_celeiro.is_empty():
		texto_casa = dica_celeiro
	# 3C: campo de trigo sob a mão livre (os do mapa e os construídos): estágio, colheita e quantos alimenta.
	var dica_campo: String = campos.dica(campos.no_ponto(chao) if mao_livre else null,cursor,real)
	if not dica_campo.is_empty():
		texto_casa = dica_campo
	if predio and construcao.ficha_de(predio).vagas > 0:
		texto_casa = rotinas.texto_ocupacao(predio)
	# 4A: com um aldeão na mão, o que ele vira se for solto ali; com a mão livre, o ofício dele ou o marco.
	if segurado and e_aldeao(segurado):
		texto_casa = oficios.previa(segurado, chao)
	else:
		var livre: bool = chao != null and not segurado and ancora == null and construcao.tipo == "" and milagres.escolha == "" and not catalogo_aberto
		var dica_oficio: String = oficios.dica(chao if livre else null, iluminado if livre else null, cursor, real)
		if not dica_oficio.is_empty():
			texto_casa = dica_oficio
		# A árvore só fala se não há prédio na frente dela.
		var atras: bool = predio != null and camera.position.distance_to(predio.position) < camera.position.distance_to(desejos.no.position)
		var dica_desejo: String = desejos.dica(chao if mao_livre and not atras and dica_oficio.is_empty() else null, cursor, real)
		if not dica_desejo.is_empty():
			texto_casa = dica_desejo
	if colheita.tem_trigo():
		texto_casa = colheita.texto(chao)
	oficios.painel.atualizar()
	oficios.gestao.atualizar()
	livro.atualizar()
	if livro.aberto():
		livro.acompanhar()
	if not texto_casa.is_empty():
		construcao.aviso.text = texto_casa
	elif not dica_casa.is_empty() and construcao.aviso.text == dica_casa:
		construcao.aviso.text = ""
	dica_casa = texto_casa
	rotinas.mostrar_detalhe(cursor)
	construcao.aviso.visible = not construcao.aviso.text.is_empty()
	if segurado and chao != null:
		amostrar(chao)
		chao = destino(chao)
	mao.atualizar(self,chao,real)
	colheita.animar(real)
	milagres.seguir_mao()

func camera_pelo_teclado(real: float) -> void:
	if construcao.tipo in ["", "Estrada", construcao.MARTELO]:
		giro += (int(Input.is_key_pressed(KEY_Q)) - int(Input.is_key_pressed(KEY_E))) * real * 1.6 * Opcoes.valor("velocidade_camera")
	var movimento := Vector3(
		eixo(KEY_D, KEY_A, KEY_RIGHT, KEY_LEFT), 0,
		eixo(KEY_S, KEY_W, KEY_DOWN, KEY_UP))
	if not movimento.is_zero_approx():
		destino_da_camera = null
	mover_camera(movimento.rotated(Vector3.UP, giro) * distancia * real * 0.9 * Opcoes.valor("velocidade_camera"))
	atualizar_camera()

func pintar_ceu() -> void:
	var cor := Color("65c9ff") if deus.alinhamento >= 0 else Color("b84c36")
	# 3A: o céu do ciclo, com o tom do alinhamento mais fraco de noite.
	cor = ceu.cor_do_ceu.lerp(cor, lerpf(0.35, 1.0, 1.0 - ceu.escuro))
	camera.environment.background_color = ceu.cor_do_ceu.lerp(cor,absf(deus.fracao()))
	camera.environment.fog_light_color = camera.environment.background_color

func simular_aldeoes(dt: float) -> void:
	# Só os passos novos do motor são agrupados. Uma chamada a mais no mesmo passo (testes) simula sempre.
	var fisico := Engine.get_physics_frames()
	var passo_novo := fisico != passo_aldeoes
	passo_aldeoes = fisico
	if not agrupar_passos or not Engine.is_in_physics_frame() or not passo_novo:
		rotinas.atualizar(dt)
		return
	dt_aldeoes += dt
	var quadro := Engine.get_process_frames()
	if quadro == quadro_aldeoes:
		return
	quadro_aldeoes = quadro
	var acumulado := dt_aldeoes
	dt_aldeoes = 0.0
	rotinas.atualizar(acumulado)

func amostrar(ponto: Vector3) -> void:
	while not historico.is_empty() and tempo - historico[0].y > 0.12:
		historico.pop_front()
	historico.append(Vector3(ponto.x, tempo, ponto.z))

func soltar(chao: Variant) -> void:
	var ponto := destino(chao)
	if segurado == milagres.bola:
		amostrar(ponto)
		# Item 2: a mão pode estar mais alta (por cima de telhado ou copa); a bola sai de onde ela está.
		segurado.position = ponto + Vector3.UP * (1.2 + mao.acima)
		voos[segurado] = impulso_do_arrasto()
		milagres.lancar(segurado)
		segurado.create_tween().tween_property(segurado, "scale", Vector3.ONE * 2.2, 0.2)
		milagres.bola = null

# Até esta velocidade (m/s no chão) soltar é soltar; acima, é arremesso.
const LIMITE_PARADA := 13.0
func mao_parada() -> bool:
	if historico.size() < 2:
		return true
	var delta := historico[-1] - historico[0]
	return Vector2(delta.x, delta.z).length() / maxf(0.016, delta.y) <= LIMITE_PARADA

func impulso_do_arrasto() -> Vector3:
	var delta := historico[-1] - historico[0]
	var velocidade := Vector3(delta.x, 0, delta.z) / maxf(0.016, delta.y)
	if velocidade.length() <= LIMITE_PARADA:
		return Vector3.ZERO
	velocidade = velocidade.limit_length(75)
	if segurado and segurado in caixas:
		velocidade *= 1.0 - 0.3 * mao.peso_da_pedra(segurado, caixas[segurado])
	return velocidade * 1.1 + Vector3.UP * (7 + velocidade.length() * 0.22)

# Consulta síncrona no passo de física. Reutilizar os parâmetros, nunca a altura.
var raio_solo := PhysicsRayQueryParameters3D.create(Vector3.UP * 60, Vector3.ZERO, 2)

func solo_em(ponto: Vector3) -> Variant:
	raio_solo.from = Vector3(ponto.x, 60, ponto.z)
	raio_solo.to = Vector3(ponto.x, 0, ponto.z)
	return get_world_3d().direct_space_state.intersect_ray(raio_solo).get("position")

func atualizar_voos(dt: float) -> void:
	if dt <= 0:
		return
	for objeto: Node3D in voos.keys():
		if arvores.usa_corpo(objeto):
			if objeto not in arvores.corpos:
				arvores.ativar(objeto, voos[objeto])
			arvores.avancar(objeto, dt)
			continue
		voos[objeto].y -= 30 * dt
		var proximo := objeto.position + voos[objeto] * dt
		var solo = solo_em(proximo)
		# Item 23: checagem contínua. Rápido contra uma encosta, o passo pode pular o ponto em que
		# o corpo encosta no chão; procurar o primeiro contato ao longo do trecho.
		var passos := ceili(Vector2(voos[objeto].x, voos[objeto].z).length() * dt / 0.35)
		if passos > 1 and (solo == null or proximo.y > solo.y):
			for k in range(1, passos):
				var meio := objeto.position.lerp(proximo, float(k) / passos)
				var solo_meio = solo_em(meio)
				if solo_meio != null and meio.y <= solo_meio.y:
					proximo = meio
					solo = solo_meio
					break
		if proximo.y > (solo.y if solo != null else 0.0):
			objeto.position = proximo
			continue
		var impacto: Vector3 = voos[objeto]
		# R2: o aldeão cai já no primeiro impacto. O repique acontece deitado, dentro da queda (rotinas.gd),
		# em vez de um segundo voo em pé que o fazia cair duas vezes.
		voos.erase(objeto)
		if objeto not in caixas:
			objeto.queue_free()
			milagres.explodir(solo if solo != null else Vector3(proximo.x,0,proximo.z))
		else:
			pousar(objeto, solo, impacto, false, true)

# assentado: a física já deixou o objeto em repouso (pedra rolando, árvore tombando, corpo arremessado).
# Ele fica onde parou; só é acomodado se tiver terminado em cima de outra coisa.
# fisica: a árvore parou no corpo rígido (R14). Fica exatamente como ele deixou: sem endireitar nem acomodar.
func pousar(objeto: Node3D, solo: Variant, impacto: Vector3, deitar := false, assentado := false, fisica := false) -> void:
	if objeto in lenha.pilhas:
		lenha.soltar(objeto, solo)
		return
	var fonte: bool = objeto in rotinas.reservas
	# O que o Tutu joga por conta própria não é ato do jogador: nem alinhamento nem missão (Jean, 25 dez).
	var do_tutu: bool = objeto.has_meta("do_tutu")
	objeto.remove_meta("do_tutu")
	# A árvore do corpo rígido já fez o baque nas pancadas; parar não faz barulho.
	if solo != null and not fisica:
		som.tocar(baque_de(objeto))
	if solo == null:
		if fonte:
			remover_arvore(objeto)
		else:
			var ato := "mar"
			for m in rotinas.moradores:
				if m.corpo == objeto:
					if m.crianca:
						ato = "mar_crianca"
					m.esperar()
					m.animar("Man_Death")
					familias.perder(m)
					rotinas.moradores.erase(m)
					break
			caixas.erase(objeto)
			var player: AnimationPlayer = objeto.get_node("AnimationPlayer")
			player.animation_finished.connect(func(_nome): objeto.queue_free(), CONNECT_ONE_SHOT)
			if not do_tutu:
				deus.agir(ato)
				missao("Mar")
		return
	var pedra := objeto.scene_file_path.ends_with("/pedra.glb")
	# Item 8 (Jean 21 dez): árvore ou pedra solta (ou parada pela física) em cima de prédio pronto não
	# fica dentro nem em cima dele: vai pro chão do lado, como as pilhas de uma obra.
	var ao_lado := false
	# A entrega no armazém vale pelo ponto onde caiu, antes de qualquer desvio.
	if fonte and armazens.proximo(Vector2(solo.x, solo.z)) == null:
		var em_cima: Vector2 = rotinas.plano(objeto.position) if fisica else Vector2(solo.x, solo.z)
		var lote_embaixo = predio_embaixo(em_cima, 0.1)
		# Parada pela física, a base pode ficar fora e o tronco deitado em cima do telhado: vale o meio dele.
		if lote_embaixo == null and fisica and objeto in caixas:
			em_cima = rotinas.plano(objeto.to_global(caixas[objeto].get_center()))
			lote_embaixo = predio_embaixo(em_cima, 0.1)
		if lote_embaixo != null and (pedra or not recanto.da_pro_tutu(Vector2(solo.x, solo.z))):
			var lado = lugar_ao_lado(lote_embaixo, em_cima, 1.0, objeto)
			if lado != null:
				objeto.position = lado
				if pedra:
					apoiar_pedra(objeto)
				solo = lado
				ao_lado = true
	var p := Vector2(solo.x,solo.z)
	var armazem: Node3D = armazens.proximo(p) if fonte else null
	if armazem:
		som.tocar("entrega")
		if pedra:
			var sobra: int = lenha.entregar(3,armazem,"pedra")
			if sobra>0:
				lenha.criar(solo,sobra,false,"pedra")
		else:
			var sobra: int = lenha.entregar(lenha.rendimento(objeto),armazem)
			if sobra > 0:
				lenha.criar(solo, sobra)
			missao("Madeira")
		remover_arvore(objeto)
		return
	var lancado := not Vector2(impacto.x,impacto.z).is_zero_approx()
	if fonte and not pedra:
		lenha.liberar(objeto)
		if p.distance_to(rotinas.plano(tutu.corpo.position)) < 3.8:
			tutu.comer()
			remover_arvore(objeto)
			return
		if fisica:
			if ao_lado:
				# Deitada no chão (mesmo rumo), como a física deixaria; acomoda pra o tronco não voltar pra dentro.
				objeto.rotation = Vector3(0, objeto.rotation.y, PI / 2)
				acomodar(objeto, solo)
			lenha.marcar(objeto)
			return
		# A árvore ocupa espaço diferente deitada. Definir a posição do tronco antes de acomodar.
		if not (assentado and arvore_deitada(objeto)):
			objeto.rotation.z = PI/2 if lancado or deitar or construcao.ligado(p, true) else 0.0
	if lancado:
		for m in rotinas.moradores:
			if not m.corpo.visible or m.corpo in voos or m.corpo == tutu.carga or m.corpo == segurado:
				continue
			# Item 27: a pedra acerta o aldeão por colisão de verdade no voo (arvore_fisica.bater_em_pessoas), não pela
			# distância de onde pousou.
			if m.corpo == objeto and -impacto.y > 14 and not do_tutu:
				deus.agir("arremesso_crianca" if m.crianca else "arremesso")
				break
	acomodar(objeto, solo, assentado)
	if fonte and not pedra:
		lenha.marcar(objeto)
	# B5: o aldeão arremessado cai, desliza e levanta uma única vez.
	for m in rotinas.moradores:
		if m.corpo == objeto:
			# A reacomodação depois do giro da queda fica em rotinas.derrubar (vale pra pedrada também).
			rotinas.derrubar(m, impacto)
			break

# Item 27 (Jean 21 dez): a força da pedrada é o peso da pedra vezes a velocidade. Fraca, o aldeão
# cambaleia, para um instante e segue; forte, cai, desliza e levanta. Só a queda pesa no alinhamento.
const FORCA_CAMBALEIO := 1.0
const FORCA_QUEDA := 4.0
func impacto_de_pedra(m, vel: Vector3, peso: float) -> String:
	if m.estado in ["caido", "suspenso"] or m.corpo in voos or m.corpo == segurado or m.corpo == tutu.carga:
		return ""
	var forca := peso * vel.length()
	if forca >= FORCA_QUEDA:
		pedrada(m, vel)
		return "queda"
	if forca >= FORCA_CAMBALEIO:
		rotinas.cambalear(m, vel)
		return "cambaleio"
	return ""

func pedrada(m, impacto: Vector3) -> void:
	deus.agir("pedrada_crianca" if m.crianca else "pedrada")
	missao("Pedra")
	rotinas.derrubar(m, Vector3(impacto.x, minf(impacto.y, -rotinas.QUEDA_MINIMA), impacto.z))

# Item 19 (Jean 21 dez): a física bate só na construção pronta de verdade (paredes e telhado, girada
# com ela), não no retângulo do lote alinhado ao mundo nem numa caixa de 10 m de altura. Lote de prédio
# pronto → {giro, centro, meia}: caixa do modelo no mundo. Obras, templo, poço, depósito e Tutu ficam
# como eram (o retângulo). Refeito quando muda a lista de lotes ou de prédios.
var _solidos := {}
var _solidos_chave := 0
var _solidos_quadro := -1
func solidos_dos_lotes() -> Dictionary:
	# A chave é conferida uma vez por quadro de física; o lote do Tutu (muda a cada passo dele) fica de fora.
	var quadro := Engine.get_physics_frames()
	if quadro == _solidos_quadro and _solidos_chave != 0:
		return _solidos
	_solidos_quadro = quadro
	var sem_tutu := fixos.duplicate()
	if indice_tutu >= 0 and indice_tutu < sem_tutu.size():
		sem_tutu[indice_tutu] = Rect2()
	var chave := hash([sem_tutu, construcao.prontos.keys()])
	if chave == _solidos_chave:
		return _solidos
	_solidos_chave = chave
	_solidos = {}
	for predio: Node3D in construcao.prontos:
		if not is_instance_valid(predio) or not predio.is_inside_tree():
			continue
		var p := Vector2(predio.global_position.x, predio.global_position.z)
		# O menor lote que contém o prédio (nunca o do templo ou do Tutu em volta).
		var lote_dele = null
		for i in fixos.size():
			if i != indice_tutu and fixos[i].has_point(p) and (lote_dele == null or fixos[i].get_area() < lote_dele.get_area()):
				lote_dele = fixos[i]
		# Depósito e armazéns ficam abertos como antes: pedra e árvore que caem neles são entregues.
		if lote_dele == null or armazens.proximo(lote_dele.get_center(), 0.8):
			continue
		if not predio.has_meta("caixa_do_modelo"):
			var local := AABB()
			var primeira := true
			var inversa := predio.global_transform.affine_inverse()
			for parte: MeshInstance3D in predio.find_children("*", "MeshInstance3D", true, false):
				var dela := (inversa * parte.global_transform) * parte.get_aabb()
				local = dela if primeira else local.merge(dela)
				primeira = false
			if primeira:
				continue
			predio.set_meta("caixa_do_modelo", local)
		var caixa: AABB = predio.get_meta("caixa_do_modelo")
		var escala := predio.global_transform.basis.get_scale()
		var giro := predio.global_transform.basis.orthonormalized()
		_solidos[lote_dele] = {
			giro = giro,
			inversa = giro.transposed(),
			centro = predio.global_transform * caixa.get_center(),
			meia = caixa.size * escala * 0.5,
		}
		# Lote aberto: além da caixa inteira (nada fica largado lá dentro), as coisas sólidas uma a uma.
		if recanto.aberto(lote_dele):
			_solidos[lote_dele].partes = recanto.partes()
	return _solidos

# Item 19: o retângulo (de uma caixa, alinhado ao mundo) encosta no prédio de verdade? Prédio pronto vale
# pela caixa girada dele; os outros lotes, pelo retângulo. Teste de eixos separadores em 2D.
# `gente`: num lote aberto, uma pessoa só bate no que é sólido; pedra, árvore e pilha, no lote todo.
func bate_no_lote(lote: Rect2, area: Rect2, gente := false) -> bool:
	if not lote.intersects(area):
		return false
	var s = solidos_dos_lotes().get(lote)
	if gente and desejos.lote_aberto(lote):
		return desejos.bate(area)
	if s == null:
		return true
	if gente and s.has("partes"):
		return s.partes.any(func(parte): return bate_na_caixa(parte, area))
	return bate_na_caixa(s, area)

func bate_na_caixa(s: Dictionary, area: Rect2) -> bool:
	var c := Vector2(s.centro.x, s.centro.z)
	var u := Vector2(s.giro.x.x, s.giro.x.z).normalized()
	var w := Vector2(s.giro.z.x, s.giro.z.z).normalized()
	var meia_u: float = s.meia.x
	var meia_w: float = s.meia.z
	var ca := area.get_center()
	var ha := area.size * 0.5
	var d := ca - c
	# Eixos do mundo.
	var ext_x := absf(u.x) * meia_u + absf(w.x) * meia_w
	var ext_z := absf(u.y) * meia_u + absf(w.y) * meia_w
	if absf(d.x) >= ha.x + ext_x or absf(d.y) >= ha.y + ext_z:
		return false
	# Eixos da casa.
	for eixo in [[u, meia_u], [w, meia_w]]:
		var e: Vector2 = eixo[0]
		var r_area := ha.x * absf(e.x) + ha.y * absf(e.y)
		if absf(d.dot(e)) >= eixo[1] + r_area:
			return false
	return true

# Item 8: lote do prédio pronto (caixa girada, com folga) que fica embaixo do ponto, ou null.
func predio_embaixo(p: Vector2, folga := 0.0) -> Variant:
	for lote: Rect2 in solidos_dos_lotes():
		if not lote.grow(folga).has_point(p):
			continue
		var s: Dictionary = _solidos[lote]
		var l: Vector3 = s.inversa * Vector3(p.x - s.centro.x, 0, p.y - s.centro.z)
		if absf(l.x) < s.meia.x + folga and absf(l.z) < s.meia.z + folga:
			return lote
	return null

# Item 8: no chão colado ao prédio, como as pilhas de uma obra (na borda do lote), do lado de onde veio
# a mão. Tenta oito rumos e depois um pouco mais longe; chão firme, fora de outros prédios e lotes.
func lugar_ao_lado(lote: Rect2, de: Vector2, raio: float, proprio: Node3D = null) -> Variant:
	var s: Dictionary = solidos_dos_lotes().get(lote, {})
	if s.is_empty():
		return null
	return lugar_ao_lado_de(s, de, raio, proprio)

# Itens 9 e 10: o mesmo lugar, encostado do lado de fora do lote da obra (onde já ficam as pilhas do canteiro).
func lugar_ao_lado_da_obra(o: Dictionary, de: Vector2, raio: float, proprio: Node3D = null) -> Variant:
	var l: Rect2 = o.lote
	var s := {giro = Basis(), inversa = Basis(), centro = Vector3(l.get_center().x, 0, l.get_center().y), meia = Vector3(l.size.x * 0.5, 0, l.size.y * 0.5)}
	return lugar_ao_lado_de(s, de, raio, proprio)

func lugar_ao_lado_de(s: Dictionary, de: Vector2, raio: float, proprio: Node3D = null) -> Variant:
	var c := Vector2(s.centro.x, s.centro.z)
	var rumo := c.direction_to(de)
	if rumo.is_zero_approx():
		rumo = Vector2(s.giro.z.x, s.giro.z.z).normalized()
	for longe in [0.0, 1.2, 2.4, 3.6, 5.0]:
		for giro_rumo in [0.0, PI / 4, -PI / 4, PI / 2, -PI / 2, PI * 0.75, -PI * 0.75, PI]:
			var d := rumo.rotated(giro_rumo)
			var dl: Vector3 = s.inversa * Vector3(d.x, 0, d.y)
			var ate_a_borda := minf(s.meia.x / maxf(absf(dl.x), 0.001), s.meia.z / maxf(absf(dl.z), 0.001))
			var q: Vector2 = c + d * (ate_a_borda + raio + 0.25 + longe)
			var area_q := Rect2(q - Vector2.ONE * raio, Vector2.ONE * raio * 2)
			if fixos.any(func(f: Rect2): return bate_no_lote(f, area_q)):
				continue
			# Revisão do GPT (22 dez): nem em cima de pilha, árvore ou pedra que já está ali.
			if ocupado_por_objeto(area_q, proprio):
				continue
			var solo = solo_em(Vector3(q.x, 0, q.y))
			if solo != null and solo.y >= 0.8:
				return solo
	return null

# O ponto fica a até `folga` metros das paredes deste prédio pronto (caixa girada)?
func perto_do_predio(lote: Rect2, p: Vector2, folga: float) -> bool:
	var s: Dictionary = solidos_dos_lotes().get(lote, {})
	if s.is_empty():
		return false
	var l: Vector3 = s.inversa * Vector3(p.x - s.centro.x, 0, p.y - s.centro.z)
	return absf(l.x) < s.meia.x + folga and absf(l.z) < s.meia.z + folga

func ocupado_por_objeto(area_q: Rect2, proprio: Node3D) -> bool:
	var c := area_q.get_center()
	for outro: Node3D in caixas:
		if outro == proprio or outro in voos or outro == segurado:
			continue
		if absf(outro.position.x - c.x) > 8 or absf(outro.position.z - c.y) > 8:
			continue
		if outro not in rotinas.reservas and outro not in lenha.pilhas:
			continue
		if area(outro, outro.position).intersects(area_q):
			return true
	return false

# Ponto dentro do prédio pronto, abaixo do telhado: devolve a saída mais curta (horizontal) e o topo.
func dentro_de_predio(ponto: Vector3) -> Dictionary:
	var p := Vector2(ponto.x, ponto.z)
	for lote: Rect2 in solidos_dos_lotes():
		if not lote.has_point(p):
			continue
		for s: Dictionary in _solidos[lote].get("partes", [_solidos[lote]]):
			var topo: float = s.centro.y + s.meia.y
			if ponto.y >= topo or ponto.y < s.centro.y - s.meia.y - 0.5:
				continue
			var l: Vector3 = s.inversa * (ponto - s.centro)
			if absf(l.x) >= s.meia.x or absf(l.z) >= s.meia.z:
				continue
			var fora := Vector3(signf(l.x) if l.x != 0 else 1.0, 0, 0) if s.meia.x - absf(l.x) < s.meia.z - absf(l.z) else Vector3(0, 0, signf(l.z) if l.z != 0 else 1.0)
			return {topo = topo, fora = (s.giro * fora).normalized()}
	return {}

func projecao(caixa: AABB) -> Rect2:
	return Rect2(caixa.position.x, caixa.position.z, caixa.size.x, caixa.size.z)

func area(objeto: Node3D, ponto: Vector3) -> Rect2:
	return projecao(Transform3D(objeto.basis, ponto) * caixas[objeto])

# No máximo um baque a cada 0,25 s por objeto, para um tronco rolando não metralhar o som.
var ultimo_baque := {}
func relogio_baque(objeto: Node3D) -> bool:
	if tempo - ultimo_baque.get(objeto, -INF) < 0.25:
		return false
	ultimo_baque[objeto] = tempo
	return true

func arvore_deitada(objeto: Node3D) -> bool:
	return objeto in rotinas.reservas and not objeto.scene_file_path.ends_with("/pedra.glb") and absf(objeto.basis.y.normalized().y) < 0.54

func baque_de(objeto: Node3D) -> String:
	if objeto.scene_file_path.ends_with("/pedra.glb"):
		return "baque_pedra"
	return "baque_madeira" if objeto in rotinas.reservas else "baque_aldeao"

func sobreposto_na_fisica(objeto: Node3D) -> bool:
	var aqui := area(objeto, objeto.position)
	var gente := e_aldeao(objeto)
	if fixos.any(func(r: Rect2): return bate_no_lote(r, aqui, gente)):
		return true
	for outro in caixas:
		if outro != objeto and outro not in voos and outro.scene_file_path.ends_with("/pedra.glb"):
			var dela := area(outro, outro.position)
			if dela.grow(-0.3 * minf(dela.size.x, dela.size.y)).intersects(aqui):
				return true
	return false

# Pedra girada pela física: a origem dela não fica na base, então o meio é que vai à altura do raio.
func apoiar_pedra(pedra: Node3D) -> void:
	var caixa: AABB = caixas[pedra]
	pedra.position.y += maxf(0.3, caixa.size.y * pedra.scale.y * 0.5) - (pedra.basis * caixa.get_center()).y

func acomodar(objeto: Node3D, ponto: Vector3, manter := false) -> void:
	var arvore: bool = objeto in rotinas.reservas and not objeto.scene_file_path.ends_with("/pedra.glb")
	var gente := e_aldeao(objeto)
	var deitada := arvore_deitada(objeto)
	# Item 19: prédio pronto vale pela caixa girada dele (bate_no_lote); o resto, pelo retângulo.
	var ocupados: Array[Rect2] = []
	for outro in caixas:
		if outro != objeto and outro not in voos:
			ocupados.append(area(outro, origem if outro == segurado else outro.position))
	# Onde a física deixou fica, sem teleporte no fim. A física já rebate nos lotes e nos troncos;
	# aqui só se acomoda o que terminou dentro de um lote, do Tutu ou de outra pedra.
	if manter and not sobreposto_na_fisica(objeto):
		if not objeto.scene_file_path.ends_with("/pedra.glb"):
			var chao = solo_em(objeto.position)
			if chao != null:
				objeto.position.y = chao.y + (0.85 * objeto.scale.x if deitada else 0.0)
		return
	# Procurar primeiro perto do impacto, projetando cada alternativa no relevo.
	for anel in range(81):
		var passos := maxi(1, anel * 6)
		for i in passos:
			var candidato := ponto + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / passos) * anel * 0.75
			var limite := area(objeto, candidato).grow(0.05)
			if ocupados.any(func(r: Rect2): return r.intersects(limite)) or fixos.any(func(r: Rect2): return bate_no_lote(r, limite, gente)):
				continue
			# Se a grama estiver ocupada, não desviar o plantio para a rua.
			if arvore and not deitada and construcao.ligado(Vector2(candidato.x, candidato.z), true):
				continue
			var solo = solo_em(candidato)
			if solo != null:
				objeto.position = solo
				if objeto.scene_file_path.ends_with("/pedra.glb"):
					apoiar_pedra(objeto)
				if deitada:
					objeto.position.y += 0.85 * objeto.scale.x
				return

# 3A · Pausa, 1×, 2× e 3×. Mais passos de física por segundo, cada um com 1/60 s de simulação:
# a física e a produção rendem o mesmo no mesmo tempo simulado. Em pausa o motor segue com passos
# de tempo zero, e a mão e a câmera continuam pelo relógio real.
func definir_ritmo(novo: int) -> void:
	novo = clampi(novo, 0, RITMOS[-1])
	# Revisão 3A: pausar pelo botão ou pelo − também guarda a velocidade pra o Espaço voltar nela.
	if novo == 0 and ritmo > 0:
		ritmo_antes_da_pausa = ritmo
	var passos := maxi(novo, 1)
	Engine.physics_ticks_per_second = PASSOS_POR_SEGUNDO * passos
	Engine.max_physics_steps_per_frame = PASSOS_POR_QUADRO * passos
	Engine.time_scale = float(novo)
	var mudou := novo != ritmo
	ritmo = novo
	if mudou:
		ritmo_mudou.emit(ritmo)

# Espaço pausa e retoma (volta à velocidade de antes da pausa).
var ritmo_antes_da_pausa := 1
func alternar_pausa() -> void:
	if ritmo == 0:
		definir_ritmo(ritmo_antes_da_pausa)
	else:
		definir_ritmo(0)

# Menu, tela inicial e vitória ficam no ritmo normal do motor (as animações da interface andam
# mesmo com a ilha em pausa ou em 3×). Ao voltar, a velocidade escolhida volta junto.
func suspender_ritmo(sim: bool) -> void:
	if sim:
		Engine.time_scale = 1.0
		Engine.physics_ticks_per_second = PASSOS_POR_SEGUNDO
		Engine.max_physics_steps_per_frame = PASSOS_POR_QUADRO
	else:
		definir_ritmo(ritmo)

func _exit_tree() -> void:
	# Ao sair da ilha (tela inicial, testes), o motor volta ao normal.
	suspender_ritmo(true)
