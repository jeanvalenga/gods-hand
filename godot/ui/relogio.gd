extends HBoxContainer

# Fase 3 · 3A: no alto à direita, a hora do dia (sol ou lua desenhados), o dia da partida e a
# velocidade (pausa, 1×, 2× e 3×). Cores do tema (HUD.cor), textos em textos.csv.
const HUD = preload("res://hud.gd")

const PERIODOS := {amanhecer="PERIODO_AMANHECER", dia="PERIODO_DIA", entardecer="PERIODO_ENTARDECER", noite="PERIODO_NOITE"}
var vila: Node3D
var icone := Control.new()
var dia := Label.new()
var botoes := {}

func _init(cena: Node3D) -> void:
	vila = cena
	name = "Relogio"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)

func _ready() -> void:
	var caixa := PanelContainer.new()
	caixa.theme_type_variation = "CaixaHUD"
	caixa.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(caixa)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(linha)
	icone.custom_minimum_size = Vector2(22, 22)
	icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icone.draw.connect(desenhar_icone)
	linha.add_child(icone)
	dia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(dia)
	for r in vila.RITMOS:
		var b := Button.new()
		b.name = "Ritmo%d" % r
		b.text = tr("RITMO_PAUSA") if r == 0 else tr("RITMO_X") % r
		b.tooltip_text = tr("DICA_RITMO_PAUSA") if r == 0 else tr("DICA_RITMO")
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.theme_type_variation = "BotaoFrio"
		b.pressed.connect(vila.definir_ritmo.bind(r))
		linha.add_child(b)
		botoes[r] = b
	vila.ritmo_mudou.connect(func(_r): marcar())
	marcar()
	atualizar()

# A velocidade ativa fica dourada (botão principal); as outras, no azul do HUD.
func marcar() -> void:
	for r in botoes:
		botoes[r].set_pressed_no_signal(r == vila.ritmo)
		botoes[r].theme_type_variation = "BotaoPrincipal" if r == vila.ritmo else "BotaoFrio"

var periodo_desenhado := ""
var andamento_desenhado := -1.0
func atualizar() -> void:
	var ciclo = vila.ciclo
	dia.text = tr("RELOGIO_DIA") % (ciclo.dias + 1)
	var periodo: String = ciclo.periodo()
	tooltip_text = tr(PERIODOS[periodo])
	get_child(0).tooltip_text = tooltip_text
	var andamento := snappedf(ciclo.andamento(), 0.02)
	if periodo != periodo_desenhado or andamento != andamento_desenhado:
		periodo_desenhado = periodo
		andamento_desenhado = andamento
		icone.queue_redraw()

func _process(_dt: float) -> void:
	atualizar()

# Sol com raios de dia; no amanhecer e no entardecer, metade do sol sobre a linha do horizonte;
# de noite, uma lua crescente.
func desenhar_icone() -> void:
	var centro := icone.size / 2
	var raio := 7.0
	match periodo_desenhado:
		"noite":
			var lua := PackedVector2Array()
			for i in 25:
				var a := lerpf(-PI * 0.62, PI * 0.62, i / 24.0) + PI
				lua.append(centro + Vector2(cos(a), sin(a)) * raio)
			for i in 25:
				var a := lerpf(PI * 0.5, -PI * 0.5, i / 24.0) + PI
				lua.append(centro + Vector2(cos(a) * 0.45 - 0.25, sin(a)) * raio * 0.92)
			icone.draw_colored_polygon(lua, HUD.cor("Nevoa"))
		"dia":
			icone.draw_circle(centro, raio * 0.62, HUD.cor("Ouro"))
			for i in 8:
				var a := TAU * i / 8.0
				var d := Vector2(cos(a), sin(a))
				icone.draw_line(centro + d * raio * 0.85, centro + d * raio * 1.25, HUD.cor("Ouro"), 2.0, true)
		_:
			var horizonte := centro.y + 3.0
			var meio := PackedVector2Array()
			for i in 13:
				var a := lerpf(PI, TAU, i / 12.0)
				meio.append(Vector2(centro.x, horizonte) + Vector2(cos(a), sin(a)) * raio * 0.8)
			icone.draw_colored_polygon(meio, HUD.cor("Fogo"))
			icone.draw_line(Vector2(1, horizonte), Vector2(icone.size.x - 1, horizonte), HUD.cor("OuroClaro"), 2.0, true)
