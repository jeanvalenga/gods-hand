extends RefCounted

# 4A · Painel do mural da praça. Desde a 4B.1 (Jean, 23 dez) são duas abas. Vila: a gente e o alinhamento, só com o
# que já existe no jogo (a felicidade entra quando o sistema existir). Ofícios, até a Casa de Ofícios
# existir: quantos há em cada um; o + vale a partir de 25 moradores e só pega gente livre (ninguém volta a livre, a
# troca é na mão). Abre sempre na aba Vila. Não para o jogo nem ocupa a mão:
# dá para mexer com os aldeões de painel aberto. Fecha no X, no Esc ou clicando de novo no marco.
# Cores, fontes e caixas vêm do tema (ui/tema.tres).
const HUD = preload("res://hud.gd")
const Oficios = preload("res://oficios.gd")
const ORDEM := [Oficios.AGRICULTOR, Oficios.LENHADOR, Oficios.CONSTRUTOR, Oficios.REPRODUTOR, Oficios.LIVRE]
const RECADO_POR := 4.0
const ABAS := {"vila": "MURAL_ABA_VILA", "oficios": "MURAL_ABA_OFICIOS"}
# Linhas da aba Vila, na ordem. Homens, mulheres, crianças e idosos somam a população.
const DADOS := {"populacao": "MURAL_POPULACAO", "homens": "MURAL_HOMENS", "mulheres": "MURAL_MULHERES", "criancas": "OFICIOS_CRIANCAS", "idosos": "MURAL_IDOSOS", "livres": "MURAL_LIVRES", "casais": "MURAL_CASAIS", "gravidas": "MURAL_GRAVIDAS", "sem_casa": "MURAL_SEM_CASA", "alinhamento": "MURAL_ALINHAMENTO"}

var vila: Node3D
var caixa := PanelContainer.new()
var numeros := {}
var botoes := {}
var linhas := {}
var abas := {}
var paginas := {}
var dados := {}
var recado := Label.new()
var recado_ate := 0.0
var proxima := 0.0

func _init(cena: Node3D) -> void:
	vila = cena
	caixa.name = "PainelOficios"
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
	topo.add_child(texto(vila.tr("MURAL_TITULO"), true))
	var x := botao("X", "✕", "OFICIOS_FECHAR", fechar)
	topo.add_child(x)
	var fileira := HBoxContainer.new()
	fileira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(fileira)
	for aba in ABAS:
		var b := botao("Aba_" + aba, vila.tr(ABAS[aba]), "", mostrar.bind(aba))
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
	for chave in DADOS:
		var linha := HBoxContainer.new()
		linha.name = "Dado_" + chave
		linha.custom_minimum_size.y = 28
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paginas.vila.add_child(linha)
		linha.add_child(texto(vila.tr(DADOS[chave]), true))
		dados[chave] = texto("", false)
		linha.add_child(dados[chave])
	for oficio in ORDEM:
		var linha := HBoxContainer.new()
		linha.name = "Linha_" + (oficio if oficio != "" else "livre")
		linha.add_theme_constant_override("separation", 8)
		linha.custom_minimum_size.y = 36
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Só os ofícios que o jogador já liberou; os outros entram na lista quando chegar a hora (conferir).
		linha.visible = vila.oficios.conhecido(oficio)
		linhas[oficio] = linha
		paginas.oficios.add_child(linha)
		linha.add_child(simbolo(oficio))
		linha.add_child(texto(vila.tr(Oficios.NOMES[oficio]), true))
		var numero := texto("0", false)
		numero.name = "Numero"
		numero.custom_minimum_size.x = 34
		numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		linha.add_child(numero)
		numeros[oficio] = numero
		if oficio == Oficios.LIVRE:
			continue
		botoes[oficio] = botao("Mais", "+", "OFICIOS_DICA_MAIS", mais.bind(oficio))
		linha.add_child(botoes[oficio])
	recado.theme_type_variation = "TextoPequeno"
	recado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recado.custom_minimum_size = Vector2(292, 40)
	recado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paginas.oficios.add_child(recado)
	HUD.canto(caixa, Control.PRESET_CENTER_LEFT, Vector2(18, 0))
	caixa.grow_vertical = Control.GROW_DIRECTION_BOTH
	caixa.hide()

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

# A mesma forma da aura: círculo, triângulo, quadrado e coração; o livre é só um anel.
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
	if oficio == Oficios.LIVRE:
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
	var n: int = {Oficios.AGRICULTOR: 24, Oficios.LENHADOR: 3, Oficios.CONSTRUTOR: 4}[oficio]
	var raio: float = {Oficios.AGRICULTOR: 9.0, Oficios.LENHADOR: 11.0, Oficios.CONSTRUTOR: 11.0}[oficio]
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
	# Do tamanho da aba, crescendo do meio da tela pros dois lados.
	caixa.offset_top = 0
	caixa.offset_bottom = 0

func abrir() -> void:
	if vila.construcao.catalogo.aberto():
		vila.construcao.catalogo.fechar()
	caixa.show()
	recado_ate = 0.0
	mostrar("vila")

func fechar() -> void:
	caixa.hide()

func alternar() -> void:
	if aberto():
		fechar()
	else:
		abrir()

func mais(oficio: String) -> void:
	var motivo: String = vila.oficios.mais(oficio)
	if motivo != "":
		recado.text = motivo
		recado_ate = vila.tempo + RECADO_POR
		vila.som.tocar("cancelar")
	else:
		recado_ate = 0.0
		vila.som.tocar("girar")
	conferir()

func conferir() -> void:
	proxima = vila.tempo + 0.25
	var n: Dictionary = vila.oficios.contar()
	var pode: bool = vila.oficios.pode_gerir()
	conferir_vila(n[Oficios.LIVRE])
	for oficio in ORDEM:
		linhas[oficio].visible = vila.oficios.conhecido(oficio)
		numeros[oficio].text = str(n[oficio])
		if oficio in botoes:
			# Sem ninguém livre o + continua clicável: o recado explica.
			botoes[oficio].disabled = not pode
	if vila.tempo >= recado_ate:
		recado.text = vila.tr("OFICIOS_DICA") if pode else vila.tr("OFICIOS_AOS_25") % vila.oficios.MORADORES_PARA_GERIR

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
	dados.alinhamento.text = vila.deus.texto_alinhamento()

func atualizar() -> void:
	if aberto() and vila.tempo >= proxima:
		conferir()
