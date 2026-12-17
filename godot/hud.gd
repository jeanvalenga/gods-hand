extends RefCounted

# A janela escala o canvas inteiro a partir de 1440 × 810.
static func caixa(fundo: String, borda: String) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(fundo)
	estilo.border_color = Color(borda)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(12)
	estilo.content_margin_left = 14
	estilo.content_margin_right = 14
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8
	estilo.shadow_color = Color("03111d66")
	estilo.shadow_size = 4
	return estilo

static func legenda(rotulo: Label, cor := "efffff", tamanho := 18) -> void:
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", Color(cor))
	rotulo.add_theme_constant_override("line_spacing", 6)
	rotulo.add_theme_stylebox_override("normal", caixa("082032ed", "497382"))
	rotulo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

static func botao(b: Button, destaque := "ffda87") -> void:
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color(destaque))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color("102739"))
	b.add_theme_stylebox_override("normal", caixa("103549", destaque))
	b.add_theme_stylebox_override("hover", caixa("215367", "efffff"))
	b.add_theme_stylebox_override("pressed", caixa(destaque, "fff4ce"))

static func canto(no: Control, ancora: Control.LayoutPreset, deslocamento: Vector2) -> void:
	no.set_anchors_and_offsets_preset(ancora)
	no.position += deslocamento
