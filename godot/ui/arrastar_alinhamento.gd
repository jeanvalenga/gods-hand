extends Control

# Só pra teste (Jean, 30 dez): arrastar a barra do bem e do mal pra ver como a vila fica em qualquer porcentagem. Liga com
# `-- --arrastar-bem-e-mal` (Testar-bem-e-mal.cmd na raiz) e só em depuração; no jogo normal nem é criado.
# Mexe só no que se vê (deus.arrastado): não entra no save nem em conta nenhuma. Botão direito volta pro de verdade.
const Deus = preload("res://deus.gd")
# A barra tem 12 pontos de altura: isto sobra em cima e embaixo pra pegar fácil.
const SOBRA := 10.0

var v: Node3D
var puxando := false

static func ligado() -> bool:
	return OS.is_debug_build() and "--arrastar-bem-e-mal" in OS.get_cmdline_user_args()

func _init(vila: Node3D) -> void:
	v = vila
	name = "ArrastarAlinhamento"
	tooltip_text = tr("TESTE_ARRASTAR")
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var barra: ProgressBar = v.rotinas.barra_alinhamento
	barra.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_top = -SOBRA
	offset_bottom = SOBRA

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			v.deus.arrastado = null
		elif event.button_index == MOUSE_BUTTON_LEFT:
			puxando = event.pressed
	elif not event is InputEventMouseMotion:
		return
	if puxando:
		v.deus.arrastado = roundi(clampf(event.position.x / size.x * 2.0 - 1.0, -1.0, 1.0) * Deus.TETO)
	accept_event()
