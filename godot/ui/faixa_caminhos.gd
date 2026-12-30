extends RefCounted

# A faixa em cima da barra, com o cinzel na mão (cinzel.gd): os caminhos de cada prédio que tem mais de um aprendido, hoje
# Popular e Confortável da casa. Com um caminho só ela não aparece. Nada vem escolhido na primeira vez.
const HUD = preload("res://hud.gd")
# Distância da beira de baixo: logo acima da BarraPrincipal.
const EM_CIMA_DA_BARRA := 94.0
# O aviso sobe pra cima dela.
const AVISO := -100.0
const CHAMAR := 0.9

var vila: Node3D
var cinzel
var caixa := PanelContainer.new()
var linha := HBoxContainer.new()
# Melhoria -> botão.
var botoes := {}
var chamando := 0.0
var normal := caixa.modulate

func _init(cena: Node3D, ferramenta) -> void:
	vila = cena
	cinzel = ferramenta
	caixa.name = "FaixaDosCaminhos"
	caixa.theme_type_variation = "FaixaDosCaminhos"
	caixa.mouse_filter = Control.MOUSE_FILTER_STOP
	vila.add_child(caixa)
	linha.add_theme_constant_override("separation", 10)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(linha)
	HUD.canto(caixa, Control.PRESET_CENTER_BOTTOM, Vector2(0, -EM_CIMA_DA_BARRA))
	caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caixa.grow_vertical = Control.GROW_DIRECTION_BEGIN
	caixa.hide()

func aberta() -> bool:
	return caixa.visible

# Em cima de um controle `vila.cursor` fica parado onde estava: quem sabe é a própria interface.
func no_mouse() -> bool:
	var sob: Control = vila.get_viewport().gui_get_hovered_control()
	return aberta() and sob != null and (sob == caixa or caixa.is_ancestor_of(sob))

func montar() -> void:
	for antes in linha.get_children():
		linha.remove_child(antes)
		antes.queue_free()
	botoes.clear()
	var sabe: Dictionary = cinzel.aprendidas()
	for tipo in sabe:
		if sabe[tipo].size() < 2:
			continue
		var nome := Label.new()
		nome.text = vila.tr(tipo)
		nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(nome)
		for nivel in sabe[tipo]:
			var m: Dictionary = cinzel.c.MELHORIAS[nivel]
			var b := Button.new()
			b.name = nivel
			b.toggle_mode = true
			b.theme_type_variation = "BotaoCaminho"
			b.focus_mode = Control.FOCUS_NONE
			b.text = cinzel.c.nome_da_melhoria(nivel) + "\n" + cinzel.efeito(m)
			b.pressed.connect(func():
				cinzel.escolher(nivel)
				marcar())
			linha.add_child(b)
			botoes[nivel] = b
	marcar()
	caixa.visible = not botoes.is_empty()
	caixa.reset_size()
	HUD.canto(caixa, Control.PRESET_CENTER_BOTTOM, Vector2(0, -EM_CIMA_DA_BARRA))
	subir_aviso(caixa.get_combined_minimum_size().y + 6.0 if aberta() else 0.0)

func marcar() -> void:
	for nivel in botoes:
		botoes[nivel].set_pressed_no_signal(cinzel.escolhida(cinzel.c.MELHORIAS[nivel].tipo) == nivel)
	chamando = 0.0
	caixa.modulate = normal

func fechar() -> void:
	caixa.hide()
	subir_aviso(0.0)

func subir_aviso(quanto: float) -> void:
	var aviso: Label = cinzel.c.aviso
	aviso.offset_bottom = AVISO - quanto
	aviso.offset_top = AVISO - quanto

# Clicou numa casa sem ter escolhido: ela pisca devagar pra ser vista, e nada começa.
func chamar() -> void:
	chamando = CHAMAR

func animar(dt: float) -> void:
	if chamando <= 0.0:
		return
	chamando = maxf(0.0, chamando - dt)
	var onda := sin((1.0 - chamando / CHAMAR) * TAU * 1.5)
	caixa.modulate = normal * (1.0 + 0.7 * maxf(0.0, onda)) if chamando > 0.0 else normal
