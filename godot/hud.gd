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

# O sol entre dois arcos (guia da interface): o ícone da Essência e o ornamento do Livro da Criação. `raio` é o do sol.
static func sol(no: Control, meio: Vector2, raio: float, tinta: Color) -> void:
	no.draw_circle(meio, raio * 0.62, tinta)
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8)
		no.draw_line(meio + d * raio * 0.8, meio + d * raio * 1.12, tinta, maxf(1.2, raio * 0.17), true)
	for lado in [0.0, PI]:
		no.draw_arc(meio, raio * 1.62, lado - 0.95, lado + 0.95, 16, tinta, maxf(1.4, raio * 0.22), true)

static func canto(no: Control, ancora: Control.LayoutPreset, deslocamento: Vector2) -> void:
	no.set_anchors_and_offsets_preset(ancora)
	no.position += deslocamento
