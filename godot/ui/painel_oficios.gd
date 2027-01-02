extends RefCounted

# 4A · Painel do mural da praça. Desde a 4B.1 (Jean, 23 dez) são duas abas. Vila: a gente e o alinhamento, só com o
# que já existe no jogo (a felicidade e o medo entraram em 28 dez, animo.gd). Ofícios: quantos há em cada um. Dar e trocar
# é na mão ou, com ela construída, na Casa de Ofícios (painel_casa.gd, que aproveita a moldura e os símbolos daqui).
# Abre sempre na aba Vila. Não para o jogo nem ocupa a mão: dá para mexer com os aldeões de painel aberto. Fecha no X,
# no Esc ou clicando de novo no marco.
# Cores, fontes e caixas vêm do tema (ui/tema.tres).
const HUD = preload("res://hud.gd")
const Oficios = preload("res://oficios.gd")
const ABAS := {"vila": "MURAL_ABA_VILA", "oficios": "MURAL_ABA_OFICIOS"}
# Linhas da aba Vila, na ordem. Homens, mulheres, crianças e idosos somam a população.
# Felicidade e medo explicam o que são com a mão parada em cima (MURAL_DICA_...).
const COM_DICA := ["sem_lenha", "felicidade", "medo"]
const DADOS := {"populacao": "MURAL_POPULACAO", "homens": "MURAL_HOMENS", "mulheres": "MURAL_MULHERES", "criancas": "OFICIOS_CRIANCAS", "idosos": "MURAL_IDOSOS", "livres": "MURAL_LIVRES", "casais": "MURAL_CASAIS", "gravidas": "MURAL_GRAVIDAS", "sem_casa": "MURAL_SEM_CASA", "sem_lenha": "MURAL_SEM_LENHA", "felicidade": "MURAL_FELICIDADE", "medo": "MURAL_MEDO", "alinhamento": "MURAL_ALINHAMENTO"}

var vila: Node3D
var caixa := PanelContainer.new()
var numeros := {}
var linhas := {}
var abas := {}
var paginas := {}
var dados := {}
var recado := Label.new()
var cabeca: Label
var proxima := 0.0
# Caixas com rolagem: a lista de ofícios pode crescer mais que a tela.
var listas: Array[ScrollContainer] = []

func _init(cena: Node3D) -> void:
	vila = cena
	caixa.name = nome_da_caixa()
	caixa.theme_type_variation = "Catalogo"
	caixa.mouse_filter = Control.MOUSE_FILTER_STOP
	vila.add_child(caixa)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 6)
	coluna.custom_minimum_size.x = 292
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(coluna)
	var topo := HBoxContainer.new()
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(topo)
	cabeca = texto(vila.tr(titulo()), true)
	topo.add_child(cabeca)
	topo.add_child(botao("X", "✕", "OFICIOS_FECHAR", fechar))
	montar(coluna)
	HUD.canto(caixa, Control.PRESET_CENTER_LEFT, Vector2(18, 0))
	caixa.grow_vertical = Control.GROW_DIRECTION_BOTH
	caixa.hide()

func nome_da_caixa() -> String:
	return "PainelOficios"

func titulo() -> String:
	return "MURAL_TITULO"

func montar(coluna: Control) -> void:
	montar_abas(coluna, ABAS)
	for chave in DADOS:
		var linha := HBoxContainer.new()
		linha.name = "Dado_" + chave
		linha.custom_minimum_size.y = 28
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paginas.vila.add_child(linha)
		linha.add_child(texto(vila.tr(DADOS[chave]), true))
		dados[chave] = texto("", false)
		linha.add_child(dados[chave])
		if chave in COM_DICA:
			linha.mouse_filter = Control.MOUSE_FILTER_PASS
			linha.tooltip_text = vila.tr("MURAL_DICA_%s" % chave.to_upper())
	var lista := lista_rolavel(paginas.oficios)
	for oficio in ordem():
		linha_do_oficio(lista, oficio)
	rodape(paginas.oficios)

# Todo ofício do jogo e, no fim, os livres.
static func ordem() -> Array:
	return Oficios.TODOS + [Oficios.CUIDADOR, Oficios.LIVRE]

func lista_rolavel(pai: Control) -> VBoxContainer:
	var rolagem := ScrollContainer.new()
	rolagem.name = "Lista"
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.mouse_filter = Control.MOUSE_FILTER_PASS
	pai.add_child(rolagem)
	var linhas_da_lista := VBoxContainer.new()
	linhas_da_lista.add_theme_constant_override("separation", 6)
	linhas_da_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linhas_da_lista.mouse_filter = Control.MOUSE_FILTER_PASS
	rolagem.add_child(linhas_da_lista)
	listas.append(rolagem)
	return linhas_da_lista

# Do tamanho das linhas até onde cabe na tela, com a moldura, as abas e o rodapé (FORA_DA_LISTA); daí em diante, rola.
const FORA_DA_LISTA := 300.0

func medir_listas() -> void:
	var cabe := maxf(120.0, vila.get_viewport().get_visible_rect().size.y - FORA_DA_LISTA)
	for rolagem in listas:
		rolagem.custom_minimum_size.y = minf(rolagem.get_child(0).get_combined_minimum_size().y, cabe)

# A fileira de botões e uma página pra cada aba.
func montar_abas(coluna: Control, nomes: Dictionary) -> HBoxContainer:
	var fileira := HBoxContainer.new()
	fileira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(fileira)
	for aba in nomes:
		var b := botao("Aba_" + aba, vila.tr(nomes[aba]), "", mostrar.bind(aba))
		b.toggle_mode = true
		b.theme_type_variation = "AbaCatalogo"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fileira.add_child(b)
		abas[aba] = b
		var pagina := VBoxContainer.new()
		pagina.name = "Pagina_" + aba
		pagina.add_theme_constant_override("separation", 4 if aba == "vila" else 6)
		pagina.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coluna.add_child(pagina)
		paginas[aba] = pagina
	return fileira

# Símbolo, nome e quantos há. Só os ofícios que o jogador já liberou; os outros entram na lista quando chegar a hora.
func linha_do_oficio(pai: Control, oficio: String) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.name = "Linha_" + (oficio if oficio != "" else "livre")
	linha.add_theme_constant_override("separation", 8)
	linha.custom_minimum_size.y = 32
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.visible = oficio != Oficios.CUIDADOR and vila.oficios.conhecido(oficio)
	linhas[oficio] = linha
	pai.add_child(linha)
	linha.add_child(simbolo(oficio))
	linha.add_child(texto(vila.tr("OFICIO_CUIDADOR" if oficio == Oficios.CUIDADOR else Oficios.NOMES[oficio]), true))
	var numero := texto("0", false)
	numero.name = "Numero"
	numero.custom_minimum_size.x = 34
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha.add_child(numero)
	numeros[oficio] = numero
	return linha

func rodape(pai: Control) -> void:
	recado.theme_type_variation = "TextoPequeno"
	recado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recado.custom_minimum_size = Vector2(292, 40)
	recado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(recado)

func texto(t: String, cresce: bool) -> Label:
	var l := Label.new()
	l.text = t
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if cresce:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func botao(nome: String, t: String, dica: String, acao: Callable) -> Button:
	var b := Button.new()
	b.name = nome
	b.text = t
	b.tooltip_text = vila.tr(dica) if dica != "" else ""
	b.theme_type_variation = "BotaoFrio"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(40, 34)
	b.pressed.connect(acao)
	return b

# A mesma forma da aura: círculo, triângulo, quadrado, hexágono e coração; o livre é só um anel.
func simbolo(oficio: String) -> Control:
	var s := Control.new()
	s.name = "Simbolo"
	s.custom_minimum_size = Vector2(24, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.draw.connect(desenhar.bind(s, oficio))
	return s

func desenhar(s: Control, oficio: String) -> void:
	var meio := s.size / 2
	var borda := HUD.cor("Nevoa")
	if oficio in [Oficios.LIVRE, Oficios.CUIDADOR]:
		s.draw_arc(meio, 7.0, 0, TAU, 24, HUD.cor("Bruma"), 2.0, true)
		return
	var pontos := PackedVector2Array()
	if oficio == Oficios.REPRODUTOR:
		for i in 32:
			var a := TAU * i / 32
			pontos.append(meio + Vector2(16.0 * pow(sin(a), 3), -13.0 * cos(a) + 5.0 * cos(2 * a) + 2.0 * cos(3 * a) + cos(4 * a)) * 0.62)
		s.draw_colored_polygon(pontos, HUD.cor(Oficios.COR[oficio]))
		pontos.append(pontos[0])
		s.draw_polyline(pontos, borda, 2.0, true)
		return
	var forma: Array = Oficios.FORMA.get(oficio, [5, 10.0])
	var n: int = forma[0]
	var raio: float = forma[1]
	for i in n:
		pontos.append(meio + Vector2.UP.rotated(TAU * i / n + (PI / 4 if n == 4 else 0.0)) * raio + (Vector2(0, 2) if n == 3 else Vector2.ZERO))
	s.draw_colored_polygon(pontos, HUD.cor(Oficios.COR[oficio]))
	pontos.append(pontos[0])
	s.draw_polyline(pontos, borda, 2.0, true)

func aberto() -> bool:
	return caixa.visible

func mostrando(aba: String) -> bool:
	return aberto() and paginas[aba].visible

func mostrar(aba: String) -> void:
	for nome in paginas:
		paginas[nome].visible = nome == aba
		abas[nome].set_pressed_no_signal(nome == aba)
	conferir()
	# As duas abas do mural com a mesma altura: sem isso o painel pula ao trocar.
	if "vila" in paginas:
		paginas.oficios.custom_minimum_size.y = paginas.vila.get_combined_minimum_size().y
	centrar()

# Do tamanho do que mostra, crescendo do meio da tela pros dois lados.
func centrar() -> void:
	caixa.offset_right = caixa.offset_left
	caixa.offset_top = 0
	caixa.offset_bottom = 0

func abrir() -> void:
	vila.construcao.catalogo.fechar()
	vila.oficios.painel.fechar()
	vila.oficios.gestao.fechar()
	caixa.show()
	comecar()

func comecar() -> void:
	mostrar("vila")

func fechar() -> void:
	caixa.hide()

func alternar() -> void:
	if aberto():
		fechar()
	else:
		abrir()

func contar_oficios() -> Dictionary:
	var n: Dictionary = vila.oficios.contar()
	for oficio in ordem():
		linhas[oficio].visible = n.has(oficio) if oficio == Oficios.CUIDADOR else vila.oficios.conhecido(oficio)
		numeros[oficio].text = str(n.get(oficio, 0))
	medir_listas()
	return n

func conferir() -> void:
	proxima = vila.tempo + 0.25
	conferir_vila(contar_oficios()[Oficios.LIVRE])
	recado.text = vila.tr("OFICIOS_DICA_COM_CASA" if vila.oficios.pode_gerir() else "OFICIOS_DICA")

func conferir_vila(livres: int) -> void:
	var g: Dictionary = vila.familias.adultos()
	var todos: int = vila.rotinas.moradores.size()
	dados.populacao.text = "%d / %d" % [todos, vila.construcao.capacidade()]
	dados.homens.text = str(g.homens)
	dados.mulheres.text = str(g.mulheres)
	dados.criancas.text = str(todos - g.homens - g.mulheres - g.idosos)
	dados.idosos.text = str(g.idosos)
	dados.livres.text = str(livres)
	dados.casais.text = str(g.casais)
	dados.gravidas.text = str(g.gravidas)
	dados.sem_casa.text = str(vila.rotinas.sem_teto)
	dados.sem_casa.get_parent().visible = vila.rotinas.sem_teto > 0
	var no_frio: int = vila.lareira.no_frio()
	dados.sem_lenha.text = str(no_frio)
	dados.sem_lenha.get_parent().visible = no_frio > 0
	dados.felicidade.text = "%d%%" % roundi(vila.animo.felicidade())
	dados.medo.text = "%d%%" % roundi(vila.animo.medo_total())
	dados.alinhamento.text = vila.deus.texto_alinhamento()

func atualizar() -> void:
	if aberto() and vila.tempo >= proxima:
		conferir()
