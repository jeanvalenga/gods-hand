extends SceneTree

# Gera godot/ui/tema.tres, o tema único da interface (U1), a partir do guia de estilo.
# A paleta inteira mora aqui e no tema gerado. Nenhuma tela escreve cor no código.
# Rodar da raiz do repositório depois de mudar algo:
#   godot --headless --path godot --script res://ui/gerar_tema.gd

const PALETA := {
	"Noite": "082032ed", "MarFundo": "103549", "Mar": "215367", "Mare": "497382", "Espuma": "90cfc9",
	"Nevoa": "efffff", "Bruma": "b2cbd1", "Ouro": "ffda87", "OuroForte": "f5bc58",
	"OuroForteHover": "ffdc85", "OuroFortePressionado": "dfa043", "OuroClaro": "ffe1a0",
	"OuroEscuro": "c59b55", "Tinta": "102739", "Agua": "a9e9df", "Folha": "44bc87", "Brasa": "cb493a",
	"BrasaEscura": "a63a2e", "BrasaClara": "ffbfaa", "Fogo": "e8833a", "FogoClaro": "ffc08a", "Telha": "c9774a",
	"Centelha": "cdbbff", "Safira": "5aa2ee", "Rosa": "f07fb0", "Rocha": "aeb6c6", "Pelo": "f0a050", "Pergaminho": "f3e6c8", "Sepia": "3a2a1c", "Bronze": "a8742f",
	"Turquesa": "42e0c4",
	"DesativadoFundo": "0d2a3a", "DesativadoBorda": "2f4a57", "DesativadoTexto": "6f8a93",
	"Veu": "03172580", "Sombra": "03111d66", "SombraJanela": "00121c80",
}
const GRANDE := 56
const TITULO := 28
const NORMAL := 18
const PEQUENO := 15

var tema := Theme.new()

func cor(nome: String) -> Color:
	return Color(PALETA[nome])

func caixa(fundo: String, borda: String, raio := 12, borda_px := 2) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor(fundo) if fundo != "" else Color.TRANSPARENT
	estilo.border_color = cor(borda) if borda != "" else Color.TRANSPARENT
	estilo.set_border_width_all(borda_px)
	estilo.set_corner_radius_all(raio)
	estilo.content_margin_left = 14
	estilo.content_margin_right = 14
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8
	return estilo

func caixa_hud(borda := "Mare") -> StyleBoxFlat:
	var estilo := caixa("Noite", borda)
	estilo.shadow_color = cor("Sombra")
	estilo.shadow_size = 4
	return estilo

func foco() -> StyleBoxFlat:
	var estilo := caixa("", "Espuma", 15)
	estilo.set_expand_margin_all(4)
	return estilo

func botao(tipo: String, texto: String, normal: StyleBoxFlat, hover: StyleBoxFlat, pressionado: StyleBoxFlat, texto_hover := "", texto_pressionado := "") -> void:
	tema.set_stylebox("normal", tipo, normal)
	tema.set_stylebox("hover", tipo, hover)
	tema.set_stylebox("pressed", tipo, pressionado)
	tema.set_stylebox("hover_pressed", tipo, pressionado)
	tema.set_stylebox("disabled", tipo, caixa("DesativadoFundo", "DesativadoBorda"))
	tema.set_stylebox("focus", tipo, foco())
	tema.set_color("font_color", tipo, cor(texto))
	tema.set_color("font_focus_color", tipo, cor(texto))
	tema.set_color("font_hover_color", tipo, cor(texto_hover if texto_hover != "" else texto))
	tema.set_color("font_pressed_color", tipo, cor(texto_pressionado if texto_pressionado != "" else texto))
	tema.set_color("font_hover_pressed_color", tipo, cor(texto_pressionado if texto_pressionado != "" else texto))
	tema.set_color("font_disabled_color", tipo, cor("DesativadoTexto"))

func variacao(nome: String, base: String) -> void:
	tema.set_type_variation(nome, base)

func _initialize() -> void:
	var texto := load("res://ui/fontes/alegreya_sans/AlegreyaSans-Regular.ttf") as FontFile
	var titulo := FontVariation.new()
	titulo.base_font = load("res://ui/fontes/cinzel/Cinzel.ttf")
	titulo.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	tema.default_font = texto
	tema.default_font_size = NORMAL

	# Paleta lida pelo que é desenhado à mão (barra do Tutu, véu da abertura).
	for nome in PALETA:
		tema.set_color(nome, "Paleta", cor(nome))

	# Botões: secundário (padrão), principal, frio e perigo.
	botao("Button", "Nevoa", caixa("MarFundo", "Mare"), caixa("Mar", "Espuma"), caixa("Noite", "Espuma"))
	variacao("BotaoPrincipal", "Button")
	botao("BotaoPrincipal", "Tinta", caixa("OuroForte", "Ouro"), caixa("OuroForteHover", "OuroClaro"), caixa("OuroFortePressionado", "Ouro"))
	variacao("BotaoFrio", "Button")
	botao("BotaoFrio", "Agua", caixa("MarFundo", "Agua"), caixa("Mar", "Espuma"), caixa("Noite", "Espuma"), "Nevoa", "Nevoa")
	variacao("BotaoPerigo", "Button")
	var perigo_pressionado := caixa("Brasa", "BrasaClara")
	perigo_pressionado.bg_color = cor("Brasa").darkened(0.2)
	botao("BotaoPerigo", "BrasaClara", caixa("MarFundo", "BrasaClara"), caixa("Brasa", "BrasaClara"), perigo_pressionado, "Nevoa", "Nevoa")

	# Textos.
	tema.set_color("font_color", "Label", cor("Nevoa"))
	tema.set_constant("line_spacing", "Label", 6)
	for nome in ["CaixaHUD", "CaixaHUDOuro", "CaixaHUDBruma", "CaixaAviso", "CaixaAlerta", "CaixaRecusa"]:
		variacao(nome, "Label")
	tema.set_stylebox("normal", "CaixaHUD", caixa_hud())
	tema.set_stylebox("normal", "CaixaHUDOuro", caixa_hud())
	tema.set_color("font_color", "CaixaHUDOuro", cor("Ouro"))
	tema.set_stylebox("normal", "CaixaHUDBruma", caixa_hud())
	tema.set_color("font_color", "CaixaHUDBruma", cor("Bruma"))
	tema.set_font_size("font_size", "CaixaHUDBruma", PEQUENO)
	# 3E: aviso amarelo (pouca comida). O vermelho é a CaixaRecusa.
	tema.set_stylebox("normal", "CaixaAviso", caixa_hud("OuroForte"))
	tema.set_color("font_color", "CaixaAviso", cor("OuroClaro"))
	# 4D: alerta laranja (menos de 5 min de comida).
	tema.set_stylebox("normal", "CaixaAlerta", caixa_hud("Fogo"))
	tema.set_color("font_color", "CaixaAlerta", cor("FogoClaro"))
	tema.set_stylebox("normal", "CaixaRecusa", caixa_hud("Brasa"))
	tema.set_color("font_color", "CaixaRecusa", cor("BrasaClara"))
	variacao("Titulo", "Label")
	tema.set_font("font", "Titulo", titulo)
	tema.set_font_size("font_size", "Titulo", TITULO)
	tema.set_color("font_color", "Titulo", cor("OuroClaro"))
	variacao("TituloGrande", "Label")
	tema.set_font("font", "TituloGrande", titulo)
	tema.set_font_size("font_size", "TituloGrande", GRANDE)
	tema.set_color("font_color", "TituloGrande", cor("OuroClaro"))
	variacao("Subtitulo", "Label")
	tema.set_color("font_color", "Subtitulo", cor("Agua"))
	variacao("TextoPequeno", "Label")
	tema.set_font_size("font_size", "TextoPequeno", PEQUENO)
	tema.set_color("font_color", "TextoPequeno", cor("Bruma"))
	variacao("AvisoObra", "Label")
	var aviso := caixa("Noite", "", 6, 0)
	aviso.content_margin_top = 2
	aviso.content_margin_bottom = 2
	tema.set_stylebox("normal", "AvisoObra", aviso)
	tema.set_font_size("font_size", "AvisoObra", PEQUENO)
	variacao("TextoPagina", "Label")
	tema.set_color("font_color", "TextoPagina", cor("Sepia"))

	# Painéis.
	variacao("CaixaHUD", "PanelContainer")
	tema.set_stylebox("panel", "CaixaHUD", caixa_hud())
	var janela := caixa("Noite", "OuroEscuro", 20)
	janela.bg_color = Color(cor("Noite"), 0.97)
	janela.shadow_size = 22
	janela.shadow_color = cor("SombraJanela")
	janela.set_content_margin_all(38)
	tema.set_stylebox("panel", "Janela", janela)
	variacao("Janela", "PanelContainer")
	var pagina := caixa("Pergaminho", "Bronze", 20)
	pagina.set_content_margin_all(24)
	tema.set_stylebox("panel", "Pagina", pagina)
	variacao("Pagina", "PanelContainer")

	# A tecla no canto do botão ([C] no Carinho do Tutu).
	variacao("TeclaNoBotao", "Label")
	tema.set_color("font_color", "TeclaNoBotao", cor("Bruma"))
	tema.set_font_size("font_size", "TeclaNoBotao", PEQUENO)

	# Livro da Criação (Essência v1): capa de couro e bronze com duas páginas de pergaminho. Texto sempre em Sépia.
	var capa := caixa("Sepia", "Bronze", 16, 3)
	capa.set_content_margin_all(10)
	capa.shadow_color = cor("SombraJanela")
	capa.shadow_size = 22
	tema.set_stylebox("panel", "CapaDoLivro", capa)
	variacao("CapaDoLivro", "PanelContainer")
	for lado in ["PaginaEsquerda", "PaginaDireita"]:
		var folha := caixa("Pergaminho", "", 10, 0)
		folha.content_margin_left = 30
		folha.content_margin_right = 30
		folha.content_margin_top = 22
		folha.content_margin_bottom = 22
		if lado == "PaginaEsquerda":
			folha.corner_radius_top_right = 0
			folha.corner_radius_bottom_right = 0
		else:
			folha.corner_radius_top_left = 0
			folha.corner_radius_bottom_left = 0
		tema.set_stylebox("panel", lado, folha)
		variacao(lado, "PanelContainer")
	variacao("TituloPagina", "Label")
	tema.set_font("font", "TituloPagina", titulo)
	tema.set_font_size("font_size", "TituloPagina", TITULO)
	tema.set_color("font_color", "TituloPagina", cor("Sepia"))
	variacao("TextoPaginaPequeno", "Label")
	tema.set_font_size("font_size", "TextoPaginaPequeno", PEQUENO)
	tema.set_color("font_color", "TextoPaginaPequeno", Color(cor("Sepia"), 0.82))
	variacao("TextoPaginaClaro", "Label")
	tema.set_color("font_color", "TextoPaginaClaro", Color(cor("Sepia"), 0.68))
	var moldura := caixa("Pergaminho", "Bronze", 10)
	moldura.bg_color = cor("Pergaminho").darkened(0.1)
	moldura.set_content_margin_all(6)
	tema.set_stylebox("panel", "MolduraDaPagina", moldura)
	variacao("MolduraDaPagina", "PanelContainer")
	variacao("BotaoAprender", "Button")
	botao("BotaoAprender", "Tinta", caixa("OuroForte", "Bronze"), caixa("OuroForteHover", "Bronze"), caixa("OuroFortePressionado", "Bronze"))
	var apagado := caixa("Pergaminho", "Bronze")
	apagado.bg_color = cor("Pergaminho").darkened(0.12)
	apagado.border_color = Color(cor("Bronze"), 0.45)
	tema.set_stylebox("disabled", "BotaoAprender", apagado)
	tema.set_color("font_disabled_color", "BotaoAprender", Color(cor("Sepia"), 0.75))
	variacao("BotaoDaPagina", "Button")
	var claro := caixa("Pergaminho", "Bronze")
	var claro_hover := caixa("Pergaminho", "Bronze")
	claro_hover.bg_color = cor("OuroForteHover")
	botao("BotaoDaPagina", "Sepia", claro, claro_hover, claro_hover)
	# Abas da página: a aberta é da cor do papel, com texto cheio; as outras, mais escuras. Lugar pro desenho à esquerda.
	variacao("AbaDaPagina", "Button")
	var abas: Array[StyleBoxFlat] = []
	for escuro in [0.14, 0.07, 0.0]:
		var aba := caixa("Pergaminho", "Bronze", 10)
		aba.bg_color = cor("Pergaminho").darkened(escuro) if escuro > 0.0 else cor("Pergaminho").lightened(0.35)
		aba.border_color = Color(cor("Bronze"), 1.0 - 3.5 * escuro)
		aba.corner_radius_bottom_left = 0
		aba.corner_radius_bottom_right = 0
		aba.content_margin_left = 40
		aba.content_margin_right = 16
		abas.append(aba)
	botao("AbaDaPagina", "Sepia", abas[0], abas[1], abas[2])
	tema.set_color("font_color", "AbaDaPagina", Color(cor("Sepia"), 0.8))
	# Essência no alto da tela: botão que abre o Livro, na cor Centelha, com lugar pro sol à esquerda. E o recado do ganho.
	variacao("BotaoEssencia", "Button")
	var essencia := []
	for par in [["MarFundo", "Mare"], ["Mar", "Centelha"], ["Noite", "Centelha"]]:
		var estilo := caixa(par[0], par[1], 10)
		estilo.content_margin_left = 34
		estilo.content_margin_right = 12
		estilo.content_margin_top = 3
		estilo.content_margin_bottom = 3
		essencia.append(estilo)
	botao("BotaoEssencia", "Centelha", essencia[0], essencia[1], essencia[2], "Nevoa", "Nevoa")
	variacao("CaixaEssencia", "Label")
	tema.set_stylebox("normal", "CaixaEssencia", caixa_hud("Centelha"))
	tema.set_color("font_color", "CaixaEssencia", cor("Centelha"))

	# 3C.1 · Menu de construções: placa escura com borda de bronze (o instrumental divino), abas e
	# cartões frios que acendem em ouro, custo em Bruma e o material que falta em Brasa clara.
	var catalogo := caixa("Noite", "OuroEscuro", 16)
	catalogo.shadow_color = cor("Sombra")
	catalogo.shadow_size = 6
	catalogo.content_margin_left = 16
	catalogo.content_margin_right = 16
	catalogo.content_margin_top = 12
	catalogo.content_margin_bottom = 12
	tema.set_stylebox("panel", "Catalogo", catalogo)
	variacao("Catalogo", "PanelContainer")
	variacao("AbaCatalogo", "Button")
	botao("AbaCatalogo", "Bruma", caixa("Noite", "Mare"), caixa("Mar", "Espuma"), caixa("MarFundo", "Ouro"), "Nevoa", "Ouro")
	# O ícone da aba acende junto com o nome dela.
	for estado in ["", "_hover", "_pressed", "_hover_pressed", "_focus"]:
		tema.set_color("icon%s_color" % ("_normal" if estado == "" else estado), "AbaCatalogo", tema.get_color("font%s_color" % estado, "AbaCatalogo"))
	tema.set_constant("icon_max_width", "AbaCatalogo", 28)
	tema.set_constant("h_separation", "AbaCatalogo", 10)
	variacao("CartaoObra", "Button")
	var cartao := caixa("MarFundo", "Mare")
	var cartao_hover := caixa("Mar", "Ouro")
	var cartao_pressionado := caixa("Noite", "Ouro")
	for estilo in [cartao, cartao_hover, cartao_pressionado]:
		estilo.set_content_margin_all(6)
	botao("CartaoObra", "Nevoa", cartao, cartao_hover, cartao_pressionado, "Ouro", "Ouro")
	variacao("CustoObra", "Label")
	tema.set_font_size("font_size", "CustoObra", PEQUENO)
	tema.set_color("font_color", "CustoObra", cor("Bruma"))
	variacao("CustoFalta", "Label")
	tema.set_font_size("font_size", "CustoFalta", PEQUENO)
	# Vermelho que se lê no cartão escuro (Brasa um pouco clareada): o material que falta.
	tema.set_color("font_color", "CustoFalta", cor("Brasa").lightened(0.15))

	# A faixa dos caminhos do cinzel (Jean e GPTÉCO, 29 dez): o escolhido acende em turquesa, a cor das melhorias.
	var faixa := caixa_hud("Turquesa")
	faixa.content_margin_top = 6
	faixa.content_margin_bottom = 6
	tema.set_stylebox("panel", "FaixaDosCaminhos", faixa)
	variacao("FaixaDosCaminhos", "PanelContainer")
	variacao("BotaoCaminho", "Button")
	botao("BotaoCaminho", "Nevoa", caixa("MarFundo", "Mare"), caixa("Mar", "Turquesa"), caixa("Turquesa", "Nevoa"), "", "Tinta")
	tema.set_font_size("font_size", "BotaoCaminho", PEQUENO)

	# Barra de andamento das obras (B6): trilho Mar fundo, parte cheia Ouro.
	variacao("BarraObra", "ProgressBar")
	var trilho := caixa("MarFundo", "Mare", 5, 1)
	trilho.set_content_margin_all(0)
	var cheio := caixa("Ouro", "", 4, 0)
	cheio.set_content_margin_all(0)
	tema.set_stylebox("background", "BarraObra", trilho)
	tema.set_stylebox("fill", "BarraObra", cheio)

	# Barra de alinhamento do Tutu: degradê de Brasa a Folha, sem parte cheia (a marca é desenhada).
	variacao("BarraAlinhamento", "ProgressBar")
	var degrade := GradientTexture1D.new()
	degrade.gradient = Gradient.new()
	degrade.gradient.colors = PackedColorArray([cor("Brasa"), cor("Folha")])
	var fundo_alinhamento := StyleBoxTexture.new()
	fundo_alinhamento.texture = degrade
	tema.set_stylebox("background", "BarraAlinhamento", fundo_alinhamento)
	tema.set_stylebox("fill", "BarraAlinhamento", StyleBoxEmpty.new())

	# Controles das opções (M8): trilho Mar fundo, parte cheia Água, alça Névoa.
	var trilho_deslizante := caixa("MarFundo", "Mare", 4, 1)
	trilho_deslizante.set_content_margin_all(3)
	var cheio_deslizante := caixa("Agua", "", 4, 0)
	cheio_deslizante.set_content_margin_all(3)
	tema.set_stylebox("slider", "HSlider", trilho_deslizante)
	tema.set_stylebox("grabber_area", "HSlider", cheio_deslizante)
	tema.set_stylebox("grabber_area_highlight", "HSlider", cheio_deslizante)
	tema.set_stylebox("focus", "HSlider", foco())
	for tipo in ["CheckBox", "CheckButton"]:
		tema.set_color("font_color", tipo, cor("Nevoa"))
		tema.set_color("font_hover_color", tipo, cor("Nevoa"))
		tema.set_color("font_pressed_color", tipo, cor("Nevoa"))
		tema.set_stylebox("normal", tipo, StyleBoxEmpty.new())
		tema.set_stylebox("hover", tipo, StyleBoxEmpty.new())
		tema.set_stylebox("pressed", tipo, StyleBoxEmpty.new())
		tema.set_stylebox("hover_pressed", tipo, StyleBoxEmpty.new())
		tema.set_stylebox("focus", tipo, foco())
	tema.set_stylebox("panel", "TabContainer", caixa("MarFundo", "Mare"))
	tema.set_stylebox("tab_selected", "TabContainer", caixa("Mar", "Espuma"))
	tema.set_stylebox("tab_unselected", "TabContainer", caixa("Noite", "Mare"))
	tema.set_stylebox("tab_hovered", "TabContainer", caixa("Mar", "Mare"))
	tema.set_stylebox("tab_focus", "TabContainer", foco())
	tema.set_color("font_selected_color", "TabContainer", cor("Ouro"))
	tema.set_color("font_unselected_color", "TabContainer", cor("Bruma"))
	tema.set_color("font_hovered_color", "TabContainer", cor("Nevoa"))
	tema.set_stylebox("panel", "PopupMenu", caixa("Noite", "Mare"))
	tema.set_stylebox("hover", "PopupMenu", caixa("Mar", "Espuma"))
	tema.set_color("font_color", "PopupMenu", cor("Nevoa"))
	tema.set_color("font_hover_color", "PopupMenu", cor("Ouro"))

	var erro := ResourceSaver.save(tema, "res://ui/tema.tres")
	print("Tema salvo: ", erro == OK)
	quit(0 if erro == OK else 1)
