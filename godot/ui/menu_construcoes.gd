extends RefCounted

# Rodada 3C.1 · Menu de construções (Jean e GPTÉCO, 22 dez). Painel embaixo, com cerca de 30% da
# altura e a cidade visível atrás. Seis abas por função (Jean e GPTÉCO, 29 dez), cada uma com um desenho; cada cartão tem a miniatura
# 3D do próprio modelo (miniaturas.gd, feita uma vez só), o nome, o custo com ícones e a descrição no
# topo do painel com o mouse em cima. Faltar material não bloqueia (2.2.3): só o número fica vermelho.
# Escolher um cartão fecha o painel e põe o molde na mão. Só aparecem as construções desbloqueadas, e
# uma aba sem nada desbloqueado some (progressão futura pelos conhecimentos do deus).
# Cores, fontes e caixas vêm do tema (ui/tema.tres). Aqui só posição e comportamento.

const HUD = preload("res://hud.gd")
const Miniaturas = preload("res://miniaturas.gd")

const ABAS = ["Moradia", "Produção", "Armazenamento", "Comunidade", "Fé", "Caminhos"]
const TEXTO_DA_ABA = {"Moradia": "ABA_MORADIA", "Produção": "ABA_PRODUCAO", "Armazenamento": "ABA_ARMAZENAMENTO",
	"Comunidade": "ABA_COMUNIDADE", "Fé": "ABA_FE", "Caminhos": "ABA_CAMINHOS"}
# Espaço do desenho da aba, à esquerda do nome.
const DESENHO := 28.0
# As duas estradas não têm ficha: a de ladrilho aparece depois de aprendida no Livro.
const ESTRADA = "Estrada"
const ESTRADA_DE_LADRILHO = "Estrada de ladrilho"
const ALTURA = 0.3
const CARTAO = Vector2(160, 150)
const FOTO = Vector2(126, 78)

var vila: Node3D
var c
var painel := PanelContainer.new()
var abas := HBoxContainer.new()
var descricao := Label.new()
var cartoes := HBoxContainer.new()
# A última aberta: fechar e abrir o menu volta nela.
var aba := "Moradia"
# Nome -> Button do cartão (só os da aba aberta).
var botoes := {}
var custos := {}
var fotos := {}
var conferido_em := -INF

func _init(cena: Node3D, construcao) -> void:
	vila = cena
	c = construcao
	painel.name = "MenuConstrucoes"
	painel.theme_type_variation = "Catalogo"
	painel.mouse_filter = Control.MOUSE_FILTER_STOP
	vila.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(coluna)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 8)
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Duas linhas de descrição, pra aba não mudar de altura com o mouse passeando.
	topo.custom_minimum_size.y = 36
	coluna.add_child(topo)
	abas.name = "Abas"
	abas.add_theme_constant_override("separation", 6)
	abas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(abas)
	descricao.name = "Descricao"
	descricao.theme_type_variation = "TextoPequeno"
	descricao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	descricao.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	descricao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# As seis abas tomam meia largura: a descrição comprida quebra em duas linhas, na altura das abas.
	descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	descricao.max_lines_visible = 2
	descricao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	descricao.custom_minimum_size.x = 200
	descricao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(descricao)
	var rolagem := ScrollContainer.new()
	rolagem.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.mouse_filter = Control.MOUSE_FILTER_PASS
	coluna.add_child(rolagem)
	cartoes.name = "Cartoes"
	cartoes.add_theme_constant_override("separation", 10)
	cartoes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cartoes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rolagem.add_child(cartoes)
	painel.hide()
	Miniaturas.preparar(vila, itens())

func rua(nome: String) -> bool:
	return nome in [ESTRADA, ESTRADA_DE_LADRILHO]

# Construções desbloqueadas, na ordem do catálogo, com as estradas por último (aba Caminhos).
func itens() -> Array[String]:
	var lista: Array[String] = []
	for nome in c.fichas:
		if desbloqueado(nome):
			lista.append(nome)
	lista.append(ESTRADA)
	if desbloqueado(ESTRADA_DE_LADRILHO):
		lista.append(ESTRADA_DE_LADRILHO)
	return lista

func desbloqueado(nome: String) -> bool:
	if nome == ESTRADA:
		return true
	if nome == ESTRADA_DE_LADRILHO:
		return "ladrilho" in vila.deus.conhecimentos
	var exige: String = c.fichas[nome].conhecimento
	return exige == "" or exige in vila.deus.conhecimentos

func aba_de(nome: String) -> String:
	return "Caminhos" if rua(nome) else c.fichas[nome].aba

func abas_visiveis() -> Array[String]:
	var lista: Array[String] = []
	var nomes := itens()
	for a in ABAS:
		for nome in nomes:
			if aba_de(nome) == a:
				lista.append(a)
				break
	return lista

func aberto() -> bool:
	return painel.visible

func abrir() -> void:
	vila.oficios.painel.fechar()
	vila.oficios.gestao.fechar()
	vila.melhoria.fechar()
	if not aba in abas_visiveis():
		aba = abas_visiveis()[0]
	# Construção liberada depois (conhecimento novo) ganha a miniatura na primeira abertura.
	Miniaturas.preparar(vila, itens())
	montar()
	painel.show()
	posicionar()
	c.acender()
	vila.tutu.cartao.hide()
	conferir_custos()

func fechar() -> void:
	painel.hide()
	descricao.text = ""
	c.acender()
	if vila.tutu:
		vila.tutu.atualizar_painel()

func posicionar() -> void:
	var tela := vila.get_viewport().get_visible_rect().size
	var barra: Control = vila.get_node_or_null("BarraPrincipal")
	var embaixo := tela.y - 18.0
	if barra:
		embaixo = barra.get_global_rect().position.y - 10.0
	var altura := roundf(tela.y * ALTURA)
	painel.position = Vector2(18, embaixo - altura)
	painel.size = Vector2(tela.x - 36, altura)

func montar() -> void:
	for filho in abas.get_children() + cartoes.get_children():
		filho.queue_free()
		filho.get_parent().remove_child(filho)
	botoes.clear()
	custos.clear()
	fotos.clear()
	for a in abas_visiveis():
		var b := Button.new()
		b.name = a
		b.text = tr(TEXTO_DA_ABA[a])
		b.toggle_mode = true
		b.button_pressed = a == aba
		b.theme_type_variation = "AbaCatalogo"
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(trocar_aba.bind(a))
		b.draw.connect(desenhar_aba.bind(b, a))
		abas.add_child(b)
		b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.custom_minimum_size.x = b.get_minimum_size().x + DESENHO
	for nome in itens():
		if aba_de(nome) == aba:
			cartoes.add_child(cartao(nome))
	descricao.text = tr("DICA_CATALOGO")

func trocar_aba(nova: String) -> void:
	aba = nova
	montar()
	conferir_custos()

func cartao(nome: String) -> Button:
	var b := Button.new()
	b.name = nome
	b.theme_type_variation = "CartaoObra"
	b.custom_minimum_size = CARTAO
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(escolher.bind(nome))
	b.mouse_entered.connect(mostrar_descricao.bind(nome))
	b.mouse_exited.connect(func(): descricao.text = tr("DICA_CATALOGO"))
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 2)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	b.add_child(coluna)
	var foto := TextureRect.new()
	foto.name = "Foto"
	foto.custom_minimum_size = FOTO
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	foto.texture = Miniaturas.de(nome)
	coluna.add_child(foto)
	fotos[nome] = foto
	var titulo := Label.new()
	titulo.name = "Nome"
	titulo.text = tr(nome)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(titulo)
	var linha := HBoxContainer.new()
	linha.name = "Custo"
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 4)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(linha)
	var preco: Vector2i = c.preco_base(nome)
	var numeros := {}
	for material in ["madeira", "pedra"]:
		var quanto: int = preco.x if material == "madeira" else preco.y
		if quanto <= 0:
			continue
		linha.add_child(icone(material))
		var n := Label.new()
		n.name = material
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.theme_type_variation = "CustoObra"
		n.text = tr("PRECO_ESTRADA_CARTAO") % quanto if rua(nome) else str(quanto)
		linha.add_child(n)
		numeros[material] = n
	custos[nome] = numeros
	botoes[nome] = b
	return b

# O desenho da aba: silhueta de uma cor só, a mesma do nome (acende em ouro na aba aberta).
func desenhar_aba(b: Button, qual: String) -> void:
	var tinta := b.get_theme_color("font_pressed_color" if b.button_pressed else "font_hover_color" if b.is_hovered() else "font_color")
	var o := Vector2(b.get_theme_stylebox("normal").content_margin_left + 10, b.size.y / 2)
	var traco := func(pontos: Array) -> void:
		b.draw_polyline(PackedVector2Array(pontos.map(func(p): return o + p)), tinta, 2.0, true)
	match qual:
		"Moradia": # casinha
			traco.call([Vector2(-10, 0), Vector2(0, -9), Vector2(10, 0)])
			traco.call([Vector2(-7, -1), Vector2(-7, 9), Vector2(7, 9), Vector2(7, -1)])
			b.draw_rect(Rect2(o + Vector2(-2, 3), Vector2(4, 6)), tinta)
		"Produção": # espiga
			traco.call([Vector2(0, 10), Vector2(0, -3)])
			for k in 3:
				for lado in [-1, 1]:
					grao(b, o + Vector2(lado * 3.6, -3.5 + k * 4.6), lado * 0.6, tinta)
			grao(b, o + Vector2(0, -7.5), 0.0, tinta)
		"Armazenamento": # caixote
			traco.call([Vector2(-9, -8), Vector2(9, -8), Vector2(9, 8), Vector2(-9, 8), Vector2(-9, -9)])
			traco.call([Vector2(-9, -3), Vector2(9, -3)])
			b.draw_rect(Rect2(o + Vector2(-3, 0.5), Vector2(6, 2.5)), tinta)
		"Comunidade": # três pessoas
			for quem in [[Vector2(-7, 1), 0.72], [Vector2(7, 1), 0.72], [Vector2(0, 0), 1.0]]:
				pessoa(b, o + quem[0], quem[1], tinta)
		"Fé":
			HUD.sol(b, o, 6.0, tinta)
		"Caminhos": # rua que some no longe
			traco.call([Vector2(-10, 9), Vector2(-3, -9)])
			traco.call([Vector2(10, 9), Vector2(3, -9)])
			for y in [[9, 4], [1, -3], [-6, -9]]:
				traco.call([Vector2(0, y[0]), Vector2(0, y[1])])

func grao(d: Control, onde: Vector2, giro: float, tinta: Color) -> void:
	d.draw_set_transform(onde, giro, Vector2(0.55, 1))
	d.draw_circle(Vector2.ZERO, 3.4, tinta, true, -1.0, true)
	d.draw_set_transform(Vector2.ZERO)

func pessoa(d: Control, onde: Vector2, escala: float, tinta: Color) -> void:
	d.draw_circle(onde + Vector2(0, -5) * escala, 3.6 * escala, tinta, true, -1.0, true)
	var corpo := PackedVector2Array()
	for i in 13:
		corpo.append(onde + (Vector2(0, 6) + Vector2.from_angle(PI + PI * i / 12) * Vector2(5.6, 6.2)) * escala)
	corpo.append(onde + Vector2(5.6, 9) * escala)
	corpo.append(onde + Vector2(-5.6, 9) * escala)
	d.draw_colored_polygon(corpo, tinta)

# Ícone do material desenhado à mão, com as cores da paleta: tora de madeira e pedra.
func icone(material: String) -> Control:
	var i := Control.new()
	i.name = "Icone_" + material
	i.custom_minimum_size = Vector2(18, 18)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	i.draw.connect(desenhar_icone.bind(i, material))
	return i

func desenhar_icone(i: Control, material: String) -> void:
	var meio := i.size / 2
	if material == "madeira":
		i.draw_rect(Rect2(meio + Vector2(-8, -4), Vector2(12, 8)), HUD.cor("Telha"))
		i.draw_circle(meio + Vector2(4, 0), 4.5, HUD.cor("Bronze"))
		i.draw_arc(meio + Vector2(4, 0), 2.2, 0, TAU, 12, HUD.cor("Sepia"), 1.2)
	else:
		var pontos := PackedVector2Array([meio + Vector2(-8, 5), meio + Vector2(-6, -3), meio + Vector2(0, -7),
			meio + Vector2(7, -3), meio + Vector2(8, 5)])
		i.draw_colored_polygon(pontos, HUD.cor("Bruma"))
		i.draw_polyline(pontos + PackedVector2Array([pontos[0]]), HUD.cor("Mare"), 1.5)

func mostrar_descricao(nome: String) -> void:
	var chave: String = c.fichas[nome].descricao if not rua(nome) else ("DESC_ESTRADA" if nome == ESTRADA else "DESC_ESTRADA_DE_LADRILHO")
	descricao.text = tr(nome) + ": " + tr(chave)

func escolher(nome: String) -> void:
	fechar()
	c.selecionar(nome)

# Quanto falta de cada material para a construção, olhando o estoque da cidade agora.
func falta(nome: String) -> Vector2i:
	var preco: Vector2i = c.preco_base(nome)
	return Vector2i(maxi(preco.x - vila.armazens.total("madeira"), 0), maxi(preco.y - vila.armazens.total("pedra"), 0))

func conferir_custos() -> void:
	conferido_em = vila.tempo
	for nome in custos:
		var f := falta(nome)
		for material in custos[nome]:
			var n: Label = custos[nome][material]
			n.theme_type_variation = "CustoFalta" if (f.x if material == "madeira" else f.y) > 0 else "CustoObra"
		var foto: TextureRect = fotos[nome]
		if foto.texture == null:
			foto.texture = Miniaturas.de(nome)

# Chamado a cada quadro interativo. Com o painel aberto, os números vermelhos acompanham o estoque.
func atualizar() -> void:
	if aberto() and vila.tempo - conferido_em > 0.25:
		posicionar()
		conferir_custos()
