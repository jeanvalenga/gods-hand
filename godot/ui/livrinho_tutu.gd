extends "res://ui/paginas.gd"

# O livrinho do Tutu (Jean, 29 dez): o que ele já aprendeu, sem número nenhum. Na tela ele se chama Aprendizados (Jean, 30 dez).
# Abre pelo menu dele. Uma linha por ação, com uma barrinha dourada do quanto ele gosta (vazia 0, cheia 1) e uma setinha com a última lição (pra cima carinho, pra baixo tapa).
# O que zerou diz "nunca mais" no lugar da barrinha, o que ele nunca fez aparece como ???, e o que ainda falta aprender no Livro da Criação nem aparece.
# ABA NOVA: uma entrada em ABAS, com o título e os tipos de ação (tutu_habitos.gd) que moram nela. Todo tipo está em uma. A aba em
# que não há nada que ele possa fazer some. Milagre, construção ou brinquedo novo entra numa linha que já existe; linha nova, só pra
# um comportamento diferente de verdade (Jean, 29 dez).
const Habitos = preload("res://tutu_habitos.gd")
const PAGINA := Vector2(410, 430)
const BARRA := Vector2(100, 12)
const LINHA := 32
const ABAS := {
	"vila": {titulo = "LIVRINHO_NA_VILA", desenho = "casinha", tipos = ["ajudar", "brincar", "aprontar", "coco", "milagre"]},
	"brinquedos": {titulo = "LIVRINHO_BRINQUEDOS", desenho = "novelo", tipos = ["brinquedo"]},
}

# Ação -> {linha, nome, seta, barra, nunca}.
var linhas := {}
# Aba -> {botao, lista, acoes}. A aberta vale até fechar o jogo e não vai no save.
var abas := {}
var aba := ""

func _init(cena: Node3D) -> void:
	vila = cena
	var folhas := montar_capa("LivrinhoDoTutu")
	montar_apresentacao(pagina(folhas, "PaginaEsquerda", PAGINA))
	montar_abas(pagina(folhas, "PaginaDireita", PAGINA))

func abrir() -> void:
	if aberto() or not pode_abrir():
		return
	conferir()
	mostrar()

func montar_apresentacao(coluna: Control) -> void:
	coluna.add_child(texto(vila.tr("LIVRINHO_TITULO"), "TituloPagina"))
	traco(coluna, PAGINA.x - 60)
	var meio := CenterContainer.new()
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.add_child(desenho(Vector2(150, 140), desenhar_pata.bind(1.0)))
	coluna.add_child(meio)
	coluna.add_child(paragrafo(vila.tr("LIVRINHO_TEXTO"), "TextoPagina", PAGINA.x - 60))

func montar_abas(coluna: Control) -> void:
	var topo := linha(coluna, 6)
	var fileira := linha(topo, 6)
	fileira.name = "Abas"
	fileira.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fileira.draw.connect(func():
		fileira.draw_line(Vector2(0, fileira.size.y), fileira.size, HUD.cor("Bronze"), 2.0))
	topo.add_child(botao_de_fechar())
	# Do tamanho da aba mais comprida: a página não encolhe na troca.
	var folha := Control.new()
	folha.name = "Folha"
	folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folha.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(folha)
	for s in ABAS:
		var b := Button.new()
		b.name = "Aba_" + s
		b.text = vila.tr(ABAS[s].titulo)
		b.toggle_mode = true
		b.theme_type_variation = "AbaDaPagina"
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			if s != aba:
				vila.som.tocar("girar")
			abrir_aba(s))
		var figura := desenho(Vector2(28, 28), Callable(self, ABAS[s].desenho))
		b.add_child(figura)
		figura.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 8)
		fileira.add_child(b)
		var lista := VBoxContainer.new()
		lista.name = "Lista_" + s
		lista.add_theme_constant_override("separation", 4)
		lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
		folha.add_child(lista)
		lista.set_anchors_preset(Control.PRESET_TOP_WIDE)
		lista.minimum_size_changed.connect(func(): folha.custom_minimum_size.y = maxf(folha.custom_minimum_size.y, lista.get_combined_minimum_size().y))
		var acoes := Habitos.ACOES.keys().filter(func(a): return Habitos.ACOES[a].tipo in ABAS[s].tipos)
		abas[s] = {botao = b, lista = lista, acoes = acoes}
		for a in acoes:
			var l := linha(lista)
			l.name = "Tutu_" + a
			l.custom_minimum_size.y = LINHA
			var nome := texto("", "TextoPagina", true)
			nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			l.add_child(nome)
			var seta := desenho(Vector2(16, 16), desenhar_seta.bind(a))
			l.add_child(seta)
			var barra := desenho(BARRA, desenhar_barra.bind(a))
			l.add_child(barra)
			var nunca := texto(vila.tr("LIVRINHO_NUNCA_MAIS"))
			nunca.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			nunca.custom_minimum_size.x = BARRA.x
			l.add_child(nunca)
			linhas[a] = {linha = l, nome = nome, seta = seta, barra = barra, nunca = nunca}
	abrir_aba(ABAS.keys()[0])

func abrir_aba(qual: String) -> void:
	aba = qual
	for s in abas:
		abas[s].lista.visible = s == aba
		abas[s].botao.set_pressed_no_signal(s == aba)

func casinha(d: Control) -> void:
	var m := d.size / 2
	d.draw_rect(Rect2(m + Vector2(-8, -2), Vector2(16, 12)), HUD.cor("Bronze"))
	d.draw_rect(Rect2(m + Vector2(-2.5, 3), Vector2(5, 7)), HUD.cor("Pergaminho"))
	d.draw_colored_polygon(PackedVector2Array([m + Vector2(-12, -1), m + Vector2(0, -12), m + Vector2(12, -1)]), HUD.cor("Telha"))

func novelo(d: Control) -> void:
	var m := d.size / 2
	d.draw_circle(m, 10.5, HUD.cor("Brasa"), true, -1.0, true)
	for k in 3:
		d.draw_arc(m + Vector2(-9 + 5 * k, 9 - 5 * k), 9.0, -1.9, 0.35, 14, HUD.cor("Pergaminho"), 1.6, true)

func desenhar_seta(d: Control, a: String) -> void:
	var rumo: int = vila.deus.tutu.acoes[a].rumo
	if rumo == 0:
		return
	var meio := d.size / 2
	d.draw_colored_polygon(PackedVector2Array([meio + Vector2(-7, 5 * rumo), meio + Vector2(7, 5 * rumo), meio + Vector2(0, -6 * rumo)]), HUD.cor("Folha" if rumo > 0 else "Brasa"))

# Uma cor só: verde em "comer gente" parecia elogio (GPTÉCO e Jean, 30 dez).
func desenhar_barra(d: Control, a: String) -> void:
	var v: float = vila.deus.tutu.vontade(a)
	var toda := Rect2(Vector2.ZERO, d.size)
	d.draw_rect(toda, Color(HUD.cor("Sepia"), 0.22))
	d.draw_rect(Rect2(0, 0, d.size.x * v, d.size.y), HUD.cor("OuroForte"))
	d.draw_rect(toda, HUD.cor("Sepia"), false, 1.5)

func conferir() -> void:
	var h = vila.deus.tutu
	for a in linhas:
		linhas[a].linha.visible = h.existe(a, vila.deus.conhecimentos)
		var feita: bool = h.conhecida(a)
		var nunca: bool = feita and h.vontade(a) <= 0.0
		var nome: String = vila.tr(Habitos.ACOES[a].nome)
		linhas[a].nome.text = nome.left(1).to_upper() + nome.substr(1) if feita else vila.tr("LIVRINHO_NAO_SEI")
		linhas[a].nome.theme_type_variation = "TextoPagina" if feita else "TextoPaginaClaro"
		linhas[a].nunca.visible = nunca
		linhas[a].barra.visible = feita and not nunca
		linhas[a].barra.queue_redraw()
		linhas[a].seta.queue_redraw()
	for s in abas:
		abas[s].botao.visible = abas[s].acoes.any(func(a): return h.existe(a, vila.deus.conhecimentos))
	if not abas[aba].botao.visible:
		abrir_aba(ABAS.keys()[0])
