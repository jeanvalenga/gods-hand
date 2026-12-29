extends RefCounted

# Essência v1 · A Essência no alto da tela, o recado de cada marco e o Livro da Criação (guia da interface): capa de bronze
# e duas páginas claras por cima do jogo escurecido e em pausa. À esquerda os marcos da ilha; à direita o que dá pra aprender,
# por ramo. Só aparece o que já existe no jogo: item novo entra em essencia.CONHECIMENTOS e o ramo dele nasce junto.
# Abre pelo botão da Essência ou pela tecla L; fecha no X, no Esc, no L ou clicando fora.
const HUD = preload("res://hud.gd")
const Essencia = preload("res://essencia.gd")
const Miniaturas = preload("res://miniaturas.gd")
# Ramo -> nome, cor e desenho.
const RAMOS := {
	"engenharia": ["RAMO_ENGENHARIA", "Telha", "engrenagem"],
}
const PAGINA := Vector2(500, 560)
const FOTO := Vector2(130, 102)
const BRILHO := 1.4

# O botão de encher a Essência é só pra testar: no jogo exportado como versão final ele nem é criado.
static var de_teste := OS.is_debug_build()
var vila: Node3D
var camada := CanvasLayer.new()
var fundo := ColorRect.new()
var capa := PanelContainer.new()
var botao := Button.new()
var recado := Label.new()
var saldo := Label.new()
var linhas := {}
var cartoes := {}
var ritmo_antes := 0

func _init(cena: Node3D) -> void:
	vila = cena
	montar_botao()
	camada.name = "Livro"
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
	montar_marcos(pagina(folhas, "PaginaEsquerda"))
	montar_conhecimentos(pagina(folhas, "PaginaDireita"))

# --- No alto da tela ----------------------------------------------------------------------------------

func montar_botao() -> void:
	botao.name = "Essencia"
	botao.theme_type_variation = "BotaoEssencia"
	botao.focus_mode = Control.FOCUS_NONE
	botao.tooltip_text = vila.tr("DICA_ESSENCIA")
	botao.pressed.connect(alternar)
	botao.draw.connect(desenhar_icone)
	vila.rotinas.linha_do_deus.add_child(botao)
	HUD.legenda(recado, "CaixaEssencia")
	recado.name = "RecadoDaEssencia"
	vila.add_child(recado)
	recado.hide()

# O ícone brilha uma vez a cada ganho.
func desenhar_icone() -> void:
	var meio := Vector2(18, botao.size.y / 2)
	var forca := clampf(1.0 - (vila.tempo - vila.essencia.ganhou_em) / BRILHO, 0.0, 1.0)
	var tinta := HUD.cor("Centelha")
	if forca > 0.0:
		for k in 3:
			botao.draw_circle(meio, 10.0 + 6.0 * k * (1.3 - forca), Color(tinta, forca * 0.28))
		tinta = tinta.lerp(HUD.cor("Nevoa"), forca)
	HUD.sol(botao, meio, 6.0, tinta)

func atualizar() -> void:
	var e = vila.essencia
	botao.visible = e.liberada()
	var texto: String = vila.tr("PAINEL_ESSENCIA") % vila.deus.essencia
	if botao.text != texto:
		botao.text = texto
	if vila.tempo - e.ganhou_em < BRILHO + 0.2:
		botao.queue_redraw()
	var aviso: String = e.recado()
	recado.visible = aviso != ""
	if recado.visible:
		recado.text = aviso
		recado.reset_size()
		var deus: Rect2 = vila.rotinas.deus.get_global_rect()
		recado.position = Vector2(deus.get_center().x - recado.size.x / 2, deus.end.y + 8)

# --- Abrir e fechar -------------------------------------------------------------------------------------

func aberto() -> bool:
	return camada.visible

func alternar() -> void:
	if aberto():
		fechar()
	else:
		abrir()

func abrir() -> void:
	if aberto() or not vila.essencia.liberada():
		return
	if not vila.mao_vazia():
		vila.som.tocar("cancelar")
		return
	vila.construcao.catalogo.fechar()
	vila.oficios.painel.fechar()
	vila.oficios.gestao.fechar()
	vila.melhoria.fechar()
	vila.tutu.menu.hide()
	ritmo_antes = vila.ritmo
	vila.definir_ritmo(0)
	Miniaturas.preparar(vila, predios())
	conferir()
	camada.show()
	vila.som.tocar("girar")

func fechar() -> void:
	if not aberto():
		return
	camada.hide()
	vila.definir_ritmo(ritmo_antes)

func predios() -> Array[String]:
	var lista: Array[String] = []
	for c in Essencia.CONHECIMENTOS:
		if Essencia.CONHECIMENTOS[c].predio != "":
			lista.append(foto(c))
	return lista

# A melhoria com modelo próprio mostra ele; o resto, a construção.
static func foto(c: String) -> String:
	return c if c in Miniaturas.Modelos.MELHORADOS else Essencia.CONHECIMENTOS[c].predio

# --- Páginas ------------------------------------------------------------------------------------------

func pagina(folhas: Control, lado: String) -> VBoxContainer:
	var folha := PanelContainer.new()
	folha.name = lado
	folha.theme_type_variation = lado
	folha.custom_minimum_size = PAGINA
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

func paragrafo(t: String, tipo := "TextoPaginaPequeno", largura := PAGINA.x - 60) -> Label:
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

func traco(coluna: Control) -> void:
	coluna.add_child(desenho(Vector2(PAGINA.x - 60, 10), func(d: Control):
		var meio := d.size / 2
		var bronze := HUD.cor("Bronze")
		d.draw_line(Vector2(0, meio.y), Vector2(meio.x - 8, meio.y), bronze, 1.5)
		d.draw_line(Vector2(meio.x + 8, meio.y), Vector2(d.size.x, meio.y), bronze, 1.5)
		d.draw_colored_polygon(PackedVector2Array([meio + Vector2(-5, 0), meio + Vector2(0, -4), meio + Vector2(5, 0), meio + Vector2(0, 4)]), bronze)))

func montar_marcos(coluna: Control) -> void:
	var topo := linha(coluna, 14)
	topo.add_child(desenho(Vector2(34, 34), func(d: Control): HUD.sol(d, d.size / 2, 9.0, HUD.cor("Bronze"))))
	topo.add_child(texto(vila.tr("LIVRO_ESSENCIA"), "TituloPagina", true))
	saldo.theme_type_variation = "TituloPagina"
	saldo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(saldo)
	coluna.add_child(paragrafo(vila.tr("LIVRO_MARCOS_TEXTO")))
	traco(coluna)
	for m in Essencia.MARCOS:
		var l := linha(coluna)
		l.name = "Marco_" + m
		l.custom_minimum_size.y = 30
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.tooltip_text = vila.essencia.dica(m)
		var marca := desenho(Vector2(24, 24), desenhar_marca.bind(m))
		l.add_child(marca)
		var nome := texto(vila.essencia.nome(m), "TextoPagina", true)
		nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(nome)
		var valor := texto("+%d" % Essencia.valor(m))
		valor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(valor)
		linhas[m] = {marca = marca, nome = nome, valor = valor}
	if de_teste:
		var encher := Button.new()
		encher.name = "EncherEssencia"
		encher.text = vila.tr("LIVRO_ENCHER")
		encher.theme_type_variation = "BotaoAprender"
		encher.focus_mode = Control.FOCUS_NONE
		encher.custom_minimum_size.y = 40
		encher.pressed.connect(func():
			vila.essencia.encher()
			conferir())
		coluna.add_child(encher)

# Cumprido: sol cheio com o visto. Falta: só o anel.
func desenhar_marca(d: Control, marco: String) -> void:
	var meio := d.size / 2
	if marco not in vila.essencia.cumpridos():
		d.draw_arc(meio, 8.0, 0, TAU, 24, Color(HUD.cor("Bronze"), 0.6), 1.8, true)
		return
	d.draw_circle(meio, 10.0, HUD.cor("OuroForte"))
	d.draw_arc(meio, 10.0, 0, TAU, 28, HUD.cor("Bronze"), 1.8, true)
	d.draw_polyline(PackedVector2Array([meio + Vector2(-4.5, 0.5), meio + Vector2(-1.2, 4), meio + Vector2(5, -4)]), HUD.cor("Sepia"), 2.4, true)

func montar_conhecimentos(coluna: Control) -> void:
	var topo := linha(coluna)
	topo.add_child(texto(vila.tr("LIVRO_TITULO"), "TituloPagina", true))
	var x := Button.new()
	x.name = "X"
	x.text = "✕"
	x.tooltip_text = vila.tr("LIVRO_FECHAR")
	x.theme_type_variation = "BotaoDaPagina"
	x.focus_mode = Control.FOCUS_NONE
	x.custom_minimum_size = Vector2(40, 34)
	x.pressed.connect(fechar)
	topo.add_child(x)
	coluna.add_child(paragrafo(vila.tr("LIVRO_TEXTO")))
	traco(coluna)
	# A lista rola quando passa da página.
	var rolagem := ScrollContainer.new()
	rolagem.name = "Conhecimentos"
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(rolagem)
	# Folga entre os cartões e a barra de rolar.
	var folga := MarginContainer.new()
	folga.add_theme_constant_override("margin_right", 12)
	folga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	folga.mouse_filter = Control.MOUSE_FILTER_PASS
	rolagem.add_child(folga)
	coluna = VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	coluna.mouse_filter = Control.MOUSE_FILTER_PASS
	folga.add_child(coluna)
	for ramo in RAMOS:
		var dele := Essencia.CONHECIMENTOS.keys().filter(func(c): return Essencia.CONHECIMENTOS[c].ramo == ramo)
		if dele.is_empty():
			continue
		var titulo := linha(coluna)
		titulo.add_child(desenho(Vector2(30, 30), engrenagem.bind(RAMOS[ramo][1])))
		var nome := texto(vila.tr(RAMOS[ramo][0]))
		nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		titulo.add_child(nome)
		for c in dele:
			montar_cartao(coluna, c)

func engrenagem(d: Control, cor: String) -> void:
	var meio := d.size / 2
	var pontos := PackedVector2Array()
	for i in 32:
		pontos.append(meio + Vector2.from_angle(TAU * (i + 0.5) / 32) * (13.0 if i % 4 < 2 else 9.6))
	d.draw_colored_polygon(pontos, HUD.cor(cor))
	d.draw_circle(meio, 4.2, HUD.cor("Pergaminho"))

func montar_cartao(coluna: Control, c: String) -> void:
	# A foto à esquerda; o nome, o que faz e o botão à direita.
	var cartao := linha(coluna, 14)
	var moldura := PanelContainer.new()
	moldura.theme_type_variation = "MolduraDaPagina"
	moldura.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartao.add_child(moldura)
	coluna = VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartao.add_child(coluna)
	var retrato := TextureRect.new()
	retrato.custom_minimum_size = FOTO
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura.add_child(retrato)
	coluna.add_child(texto(vila.essencia.nome_do_saber(c), "TituloPagina"))
	var chave := "SABER_" + c.to_upper()
	var largura := PAGINA.x - 60 - FOTO.x - 70
	coluna.add_child(paragrafo(vila.tr(chave), "TextoPagina", largura))
	var estado := paragrafo("", "TextoPaginaPequeno", largura)
	coluna.add_child(estado)
	var aprender := Button.new()
	aprender.name = "Aprender_" + c
	aprender.theme_type_variation = "BotaoAprender"
	aprender.focus_mode = Control.FOCUS_NONE
	aprender.custom_minimum_size.y = 46
	aprender.pressed.connect(func():
		if vila.essencia.aprender(c):
			conferir())
	coluna.add_child(aprender)
	cartoes[c] = {foto = retrato, estado = estado, botao = aprender}

# Números, vistos e botões de agora.
func conferir() -> void:
	var e = vila.essencia
	saldo.text = str(vila.deus.essencia)
	for m in linhas:
		var fez: bool = m in e.cumpridos()
		linhas[m].nome.text = e.no_livro(m)
		linhas[m].nome.theme_type_variation = "TextoPagina" if fez else "TextoPaginaClaro"
		linhas[m].valor.theme_type_variation = linhas[m].nome.theme_type_variation
		linhas[m].marca.queue_redraw()
	for c in cartoes:
		var predio: String = Essencia.CONHECIMENTOS[c].predio
		var melhoria: Dictionary = vila.construcao.MELHORIAS.get(c, {})
		var preco: Vector2i = melhoria.custo if not melhoria.is_empty() else vila.construcao.preco_base(predio)
		# A estrada custa por trecho e fica em outra aba.
		var rua: bool = not vila.construcao.fichas.has(predio)
		var falta: int = e.falta(c)
		var chave := ("LIVRO_CONSTRUA" if e.sabe(c) else "LIVRO_DEPOIS") + ("_RUA" if rua else ("_MELHORIA" if not melhoria.is_empty() else ""))
		var material = vila.tr("LIVRO_MATERIAL") % [preco.x, preco.y] if preco.y > 0 else vila.tr("LIVRO_SO_MADEIRA") % preco.x
		cartoes[c].estado.text = vila.tr(chave) % (preco.y if rua else material)
		cartoes[c].botao.disabled = e.sabe(c) or falta > 0
		cartoes[c].botao.text = vila.tr("LIVRO_APRENDIDO") if e.sabe(c) else (vila.tr("LIVRO_FALTA") % [e.custo(c), falta] if falta > 0 else vila.tr("LIVRO_APRENDER") % e.custo(c))
		cartoes[c].foto.texture = Miniaturas.de(foto(c))

# A miniatura fica pronta uns quadros depois da primeira abertura.
func acompanhar() -> void:
	for c in cartoes:
		if cartoes[c].foto.texture == null:
			cartoes[c].foto.texture = Miniaturas.de(foto(c))
