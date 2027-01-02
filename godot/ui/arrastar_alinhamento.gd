extends Control

# Só pra teste (Jean, 30 dez): arrastar a barra do bem e do mal pra ver como a vila fica em qualquer porcentagem. Ligado em
# todo jogo aberto pelo Godot (Jean, 1 jan); no executável exportado pra venda nem é criado.
# Mexe só no que se vê (deus.arrastado): não entra no save nem em conta nenhuma. Botão direito volta pro de verdade.
const Deus = preload("res://deus.gd")
# A barra tem 12 pontos de altura: isto sobra em cima e embaixo pra pegar fácil.
const SOBRA := 10.0

var v: Node3D
var puxando := false

static func ligado() -> bool:
	return OS.is_debug_build()

func _init(vila: Node3D) -> void:
	v = vila
	name = "ArrastarAlinhamento"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var barra: ProgressBar = v.rotinas.barra_alinhamento
	barra.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_top = -SOBRA
	offset_bottom = SOBRA

# Só segura o mouse com a mão vazia e sem botão apertado: girando a câmera, carregando ou plantando, tudo passa pro mundo.
func _process(_dt: float) -> void:
	var segura: bool = puxando or (v.mao_vazia() and not v.esperando and not v.nascendo and Input.get_mouse_button_mask() == 0)
	mouse_filter = Control.MOUSE_FILTER_STOP if segura else Control.MOUSE_FILTER_IGNORE

# A dica de como a vila vive continua em cima da barra, com a do teste embaixo.
func _get_tooltip(_onde: Vector2) -> String:
	return (v.rotinas.linha_do_alinhamento.tooltip_text + "\n" + tr("TESTE_ARRASTAR")).strip_edges()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			v.deus.arrastado = null
		elif event.button_index == MOUSE_BUTTON_LEFT:
			puxando = event.pressed
		else:
			# A roda segue pra câmera.
			return
	elif not event is InputEventMouseMotion:
		return
	if puxando:
		v.deus.arrastado = roundi(clampf(event.position.x / size.x * 2.0 - 1.0, -1.0, 1.0) * Deus.TETO)
	accept_event()
