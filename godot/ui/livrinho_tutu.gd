extends "res://ui/paginas.gd"

# O livrinho do Tutu (Jean, 29 dez): o que ele já aprendeu, em palavras, sem número nenhum. Abre pelo menu dele. Uma linha por
# ação, com o quanto ele gosta e uma setinha com a última lição (pra cima carinho, pra baixo tapa). O que ele nunca fez
# aparece como ???.
# SEÇÃO NOVA (alegria, brinquedos, milagres): uma entrada em SECOES, com o título e quem dá as linhas dela.
const Habitos = preload("res://tutu_habitos.gd")
const PAGINA := Vector2(390, 430)
const SECOES := {
	"acoes": {titulo = "LIVRINHO_ACOES", itens = Habitos.ACOES},
}

# Ação -> {nome, seta, palavra}.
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
	meio.add_child(desenho(Vector2(150, 140), desenhar_pata))
	coluna.add_child(meio)
	coluna.add_child(paragrafo(vila.tr("LIVRINHO_TEXTO"), "TextoPagina", PAGINA.x - 60))

func desenhar_pata(d: Control) -> void:
	var c := d.size / 2 + Vector2(0, 14)
	for camada_ in [[HUD.cor("Bronze"), 4.0], [HUD.cor("Pelo"), 0.0]]:
		var mais: float = camada_[1]
		for dedo in [Vector2(-46, -28), Vector2(-17, -54), Vector2(17, -54), Vector2(46, -28)]:
			d.draw_circle(c + dedo, 14.5 + mais, camada_[0], true, -1.0, true)
		for almofada in [[Vector2(0, 0), 27.0], [Vector2(-21, 17), 18.0], [Vector2(21, 17), 18.0], [Vector2(0, 21), 17.0]]:
			d.draw_circle(c + almofada[0], almofada[1] + mais, camada_[0], true, -1.0, true)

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
			var palavra := texto("")
			palavra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			palavra.custom_minimum_size.x = 112
			l.add_child(palavra)
			linhas[a] = {nome = nome, seta = seta, palavra = palavra}

func desenhar_seta(d: Control, a: String) -> void:
	var rumo: int = vila.deus.tutu.acoes[a].rumo
	if rumo == 0:
		return
	var meio := d.size / 2
	d.draw_colored_polygon(PackedVector2Array([meio + Vector2(-7, 5 * rumo), meio + Vector2(7, 5 * rumo), meio + Vector2(0, -6 * rumo)]), HUD.cor("Folha" if rumo > 0 else "Brasa"))

func conferir() -> void:
	var h = vila.deus.tutu
	for a in linhas:
		var palavra: String = h.palavra(a)
		var feita := palavra != ""
		var nome: String = vila.tr(Habitos.ACOES[a].nome)
		linhas[a].nome.text = nome.left(1).to_upper() + nome.substr(1) if feita else vila.tr("LIVRINHO_NAO_SEI")
		linhas[a].palavra.text = vila.tr(palavra) if feita else ""
		for l in [linhas[a].nome, linhas[a].palavra]:
			l.theme_type_variation = "TextoPagina" if feita else "TextoPaginaClaro"
		linhas[a].seta.queue_redraw()
