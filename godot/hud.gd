extends RefCounted

# A janela escala o canvas inteiro a partir de 1440 × 810.
# Cores, fontes e caixas vêm do tema único (ui/tema.tres, U1). Aqui só posição e comportamento.

# Texto de HUD numa caixa do tema: CaixaHUD, CaixaHUDOuro, CaixaHUDBruma ou CaixaRecusa.
static func legenda(rotulo: Label, variacao := "CaixaHUD") -> void:
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.theme_type_variation = variacao
	rotulo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# Cor da paleta do tema, para o que é desenhado à mão.
static func cor(nome: String) -> Color:
	return ThemeDB.get_project_theme().get_color(nome, "Paleta")

static func canto(no: Control, ancora: Control.LayoutPreset, deslocamento: Vector2) -> void:
	no.set_anchors_and_offsets_preset(ancora)
	no.position += deslocamento
