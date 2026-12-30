extends "res://ui/paginas.gd"

# O livrinho do Tutu (Jean, 29 dez): o que ele já aprendeu, sem número nenhum. Abre pelo menu dele. Uma linha por ação, com
# uma barrinha do quanto ele gosta (vazia 0, cheia 1) e uma setinha com a última lição (pra cima carinho, pra baixo tapa).
# O que zerou diz "nunca mais" no lugar da barrinha, o que ele nunca fez aparece como ???, e o que ainda falta aprender no Livro da Criação nem aparece.
# SEÇÃO NOVA (alegria, brinquedos, milagres): uma entrada em SECOES, com o título e quem dá as linhas dela.
const Habitos = preload("res://tutu_habitos.gd")
const PAGINA := Vector2(390, 430)
const BARRA := Vector2(112, 12)
const SECOES := {
	"acoes": {titulo = "LIVRINHO_ACOES", itens = Habitos.ACOES},
}

# Ação -> {linha, nome, seta, barra, nunca}.
var linhas := {}

func _init(cena: Node3D) -> void:
	vila = cena
	var folhas := montar_capa("LivrinhoDoTutu")
	montar_apresentacao(pagina(folhas, "PaginaEsquerda", PAGINA))
	montar_secoes(pagina(folhas, "PaginaDireita", PAGINA))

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

func montar_secoes(coluna: Control) -> void:
	for s in SECOES:
		var topo := linha(coluna)
		topo.add_child(texto(vila.tr(SECOES[s].titulo), "TituloPagina", true))
		if s == SECOES.keys()[0]:
			topo.add_child(botao_de_fechar())
		traco(coluna, PAGINA.x - 60)
		for a in SECOES[s].itens:
			var l := linha(coluna)
			l.name = "Tutu_" + a
			l.custom_minimum_size.y = 38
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

func desenhar_seta(d: Control, a: String) -> void:
	var rumo: int = vila.deus.tutu.acoes[a].rumo
	if rumo == 0:
		return
	var meio := d.size / 2
	d.draw_colored_polygon(PackedVector2Array([meio + Vector2(-7, 5 * rumo), meio + Vector2(7, 5 * rumo), meio + Vector2(0, -6 * rumo)]), HUD.cor("Folha" if rumo > 0 else "Brasa"))

# Vermelha no começo, amarela no meio, verde no fim.
static func cor_da_barra(v: float) -> Color:
	var meio := HUD.cor("OuroForte")
	return HUD.cor("Brasa").lerp(meio, v * 2.0) if v < 0.5 else meio.lerp(HUD.cor("Folha"), v * 2.0 - 1.0)

func desenhar_barra(d: Control, a: String) -> void:
	var v: float = vila.deus.tutu.vontade(a)
	var toda := Rect2(Vector2.ZERO, d.size)
	d.draw_rect(toda, Color(HUD.cor("Sepia"), 0.22))
	d.draw_rect(Rect2(0, 0, d.size.x * v, d.size.y), cor_da_barra(v))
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
