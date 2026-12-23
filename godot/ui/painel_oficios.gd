extends RefCounted

# 4A · Painel do marco da praça: quantos aldeões há em cada ofício. Os contadores aparecem desde o começo; o + e
# o − valem a partir de 25 moradores. Sem cotas: cada toque muda uma pessoa. Não para o jogo nem ocupa a mão:
# dá para mexer com os aldeões de painel aberto. Fecha no X, no Esc ou clicando de novo no marco.
# Cores, fontes e caixas vêm do tema (ui/tema.tres).
const HUD = preload("res://hud.gd")
const Oficios = preload("res://oficios.gd")
const ORDEM := [Oficios.AGRICULTOR, Oficios.LENHADOR, Oficios.CONSTRUTOR, Oficios.LIVRE]
const RECADO_POR := 4.0
# 4B: linha só com o número, sem botão.
const CRIANCA := "crianca"

var vila: Node3D
var caixa := PanelContainer.new()
var numeros := {}
var botoes := {}
var linhas := {}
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
	topo.add_child(texto(vila.tr("OFICIOS_TITULO"), true))
	var x := botao("X", "✕", "OFICIOS_FECHAR", fechar)
	topo.add_child(x)
	for oficio in ORDEM + [CRIANCA]:
		var linha := HBoxContainer.new()
		linha.name = "Linha_" + (oficio if oficio != "" else "livre")
		linha.add_theme_constant_override("separation", 8)
		linha.custom_minimum_size.y = 36
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Só os ofícios que o jogador já liberou; os outros entram na lista quando chegar a hora (conferir).
		linha.visible = vila.oficios.conhecido(oficio)
		linhas[oficio] = linha
		coluna.add_child(linha)
		linha.add_child(simbolo(oficio))
		linha.add_child(texto(vila.tr(Oficios.NOMES.get(oficio, "OFICIOS_CRIANCAS")), true))
		var numero := texto("0", false)
		numero.name = "Numero"
		numero.custom_minimum_size.x = 34
		numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		linha.add_child(numero)
		numeros[oficio] = numero
		if oficio == Oficios.LIVRE or oficio == CRIANCA:
			continue
		botoes[oficio] = [botao("Menos", "−", "OFICIOS_DICA_MENOS", mudar.bind(oficio, false)), botao("Mais", "+", "OFICIOS_DICA_MAIS", mudar.bind(oficio, true))]
		for b in botoes[oficio]:
			linha.add_child(b)
	recado.theme_type_variation = "TextoPequeno"
	recado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recado.custom_minimum_size = Vector2(292, 40)
	recado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(recado)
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
	b.tooltip_text = vila.tr(dica)
	b.theme_type_variation = "BotaoFrio"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(40, 34)
	b.pressed.connect(acao)
	return b

# A mesma forma da aura e do marco: círculo, triângulo e quadrado; o livre é só um anel.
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
	if oficio == CRIANCA:
		s.draw_circle(meio, 4.0, HUD.cor("Bruma"))
		return
	if oficio == Oficios.LIVRE:
		s.draw_arc(meio, 7.0, 0, TAU, 24, HUD.cor("Bruma"), 2.0, true)
		return
	var pontos := PackedVector2Array()
	var n: int = {Oficios.AGRICULTOR: 24, Oficios.LENHADOR: 3, Oficios.CONSTRUTOR: 4}[oficio]
	var raio: float = {Oficios.AGRICULTOR: 9.0, Oficios.LENHADOR: 11.0, Oficios.CONSTRUTOR: 11.0}[oficio]
	for i in n:
		pontos.append(meio + Vector2.UP.rotated(TAU * i / n + (PI / 4 if n == 4 else 0.0)) * raio + (Vector2(0, 2) if n == 3 else Vector2.ZERO))
	s.draw_colored_polygon(pontos, HUD.cor(Oficios.COR[oficio]))
	pontos.append(pontos[0])
	s.draw_polyline(pontos, borda, 2.0, true)

func aberto() -> bool:
	return caixa.visible

func abrir() -> void:
	if vila.construcao.catalogo.aberto():
		vila.construcao.catalogo.fechar()
	caixa.show()
	recado_ate = 0.0
	conferir()

func fechar() -> void:
	caixa.hide()

func alternar() -> void:
	if aberto():
		fechar()
	else:
		abrir()

func mudar(oficio: String, mais: bool) -> void:
	var motivo: String = vila.oficios.mais(oficio) if mais else vila.oficios.menos(oficio)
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
	numeros[CRIANCA].text = str(vila.familias.contar().criancas)
	for oficio in ORDEM:
		linhas[oficio].visible = vila.oficios.conhecido(oficio)
		numeros[oficio].text = str(n[oficio])
		if oficio in botoes:
			botoes[oficio][0].disabled = not pode or n[oficio] == 0
			# Sem ninguém livre o + continua clicável: o recado explica.
			botoes[oficio][1].disabled = not pode
	if vila.tempo >= recado_ate:
		recado.text = vila.tr("OFICIOS_DICA") if pode else vila.tr("OFICIOS_AOS_25") % vila.oficios.MORADORES_PARA_GERIR

func atualizar() -> void:
	if aberto() and vila.tempo >= proxima:
		conferir()
