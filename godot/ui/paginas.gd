extends RefCounted

# O que os livros do jogo têm em comum (guia da interface, superfície Livro): capa de bronze e páginas claras por cima do jogo
# escurecido e em pausa. Fecha no X, no Esc ou clicando fora. Livro da Criação (livro.gd) e livrinho do Tutu
# (livrinho_tutu.gd). Só um aberto por vez: com ele na tela, teclado e mouse são dele (avora.lendo_livro).
const HUD = preload("res://hud.gd")

var vila: Node3D
var camada := CanvasLayer.new()
var fundo := ColorRect.new()
var capa := PanelContainer.new()
var ritmo_antes := 0

# Devolve a linha onde entram as páginas.
func montar_capa(nome: String) -> HBoxContainer:
	camada.name = nome
	camada.layer = 2
	camada.hide()
	vila.add_child(camada)
	fundo.color = HUD.cor("Veu")
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	fundo.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			fechar())
	camada.add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.theme_type_variation = "CapaDoLivro"
	capa.mouse_filter = Control.MOUSE_FILTER_STOP
	centro.add_child(capa)
	var folhas := HBoxContainer.new()
	folhas.add_theme_constant_override("separation", 2)
	capa.add_child(folhas)
	return folhas

func aberto() -> bool:
	return camada.visible

func pode_abrir() -> bool:
	if vila.mao_vazia():
		return true
	vila.som.tocar("cancelar")
	return false

# Fecha o que estiver na frente, para o jogo e aparece.
func mostrar() -> void:
	vila.construcao.catalogo.fechar()
	vila.oficios.painel.fechar()
	vila.oficios.gestao.fechar()
	vila.melhoria.fechar()
	vila.tutu.menu.hide()
	ritmo_antes = vila.ritmo
	vila.definir_ritmo(0)
	camada.show()
	vila.som.tocar("girar")

func fechar() -> void:
	if not aberto():
		return
	camada.hide()
	vila.definir_ritmo(ritmo_antes)

# --- Páginas ------------------------------------------------------------------------------------------

func pagina(folhas: Control, lado: String, tamanho: Vector2) -> VBoxContainer:
	var folha := PanelContainer.new()
	folha.name = lado
	folha.theme_type_variation = lado
	folha.custom_minimum_size = tamanho
	folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folha.draw.connect(desenhar_dobra.bind(folha, lado == "PaginaEsquerda"))
	folhas.add_child(folha)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 6)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folha.add_child(coluna)
	return coluna

# A sombra da dobra, do lado da lombada, e um fio de bronze em volta da folha.
func desenhar_dobra(folha: Control, esquerda: bool) -> void:
	var sepia := HUD.cor("Sepia")
	for k in 14:
		var x := folha.size.x - (k + 1) * 3.0 if esquerda else k * 3.0
		folha.draw_rect(Rect2(x, 0, 3.0, folha.size.y), Color(sepia, 0.15 * pow(1.0 - k / 14.0, 2)))
	folha.draw_rect(Rect2(Vector2(11, 11), folha.size - Vector2(22, 22)), Color(HUD.cor("Bronze"), 0.45), false, 1.5)

func texto(t: String, tipo := "TextoPagina", cresce := false) -> Label:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = tipo
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if cresce:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func paragrafo(t: String, tipo: String, largura: float) -> Label:
	var l := texto(t, tipo)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = largura
	return l

func desenho(tamanho: Vector2, desenhar: Callable) -> Control:
	var d := Control.new()
	d.custom_minimum_size = tamanho
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.draw.connect(func(): desenhar.call(d))
	return d

func linha(coluna: Control, separacao := 10) -> HBoxContainer:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", separacao)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(l)
	return l

func traco(coluna: Control, largura: float) -> void:
	coluna.add_child(desenho(Vector2(largura, 10), func(d: Control):
		var meio := d.size / 2
		var bronze := HUD.cor("Bronze")
		d.draw_line(Vector2(0, meio.y), Vector2(meio.x - 8, meio.y), bronze, 1.5)
		d.draw_line(Vector2(meio.x + 8, meio.y), Vector2(d.size.x, meio.y), bronze, 1.5)
		d.draw_colored_polygon(PackedVector2Array([meio + Vector2(-5, 0), meio + Vector2(0, -4), meio + Vector2(5, 0), meio + Vector2(0, 4)]), bronze)))

func botao_de_fechar() -> Button:
	var x := Button.new()
	x.name = "X"
	x.text = "✕"
	x.tooltip_text = vila.tr("LIVRO_FECHAR")
	x.theme_type_variation = "BotaoDaPagina"
	x.focus_mode = Control.FOCUS_NONE
	x.custom_minimum_size = Vector2(40, 34)
	x.pressed.connect(fechar)
	return x

# A pata do Tutu. Em tamanho 1 ocupa uns 150 x 140.
func desenhar_pata(d: Control, tamanho: float) -> void:
	var c := d.size / 2 + Vector2(0, 14) * tamanho
	for camada_ in [[HUD.cor("Bronze"), 4.0], [HUD.cor("Pelo"), 0.0]]:
		var mais: float = camada_[1]
		for dedo in [Vector2(-46, -28), Vector2(-17, -54), Vector2(17, -54), Vector2(46, -28)]:
			d.draw_circle(c + dedo * tamanho, (14.5 + mais) * tamanho, camada_[0], true, -1.0, true)
		for almofada in [[Vector2(0, 0), 27.0], [Vector2(-21, 17), 18.0], [Vector2(21, 17), 18.0], [Vector2(0, 21), 17.0]]:
			d.draw_circle(c + almofada[0] * tamanho, (almofada[1] + mais) * tamanho, camada_[0], true, -1.0, true)
