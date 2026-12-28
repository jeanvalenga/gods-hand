extends "res://ui/painel_oficios.gd"

# Painel da Casa de Ofícios (Jean e GPTÉCO, 23 dez): abre clicando no prédio pronto. O + dá o ofício a um adulto livre.
# Sem ninguém que sirva entre os livres, o painel pergunta de qual ofício sai um: cada linha ganha "Tirar daqui", e o jogador
# troca quantos quiser até concluir. Só os ofícios já liberados aparecem.
# Com a cidade grande (automatico.gd, Jean, 26 dez) aparece a aba Automático: a proporção de cada ofício, de 5 em 5%.
const Automatico = preload("res://automatico.gd")
const ABAS_DA_CASA := {"oficios": "MURAL_ABA_OFICIOS", "automatico": "CASA_ABA_AUTOMATICO"}
const RECADO_POR := 4.0
var botoes := {}
# Ofício que está recebendo gente de outro ("" fora da troca).
var destino := ""
var pergunta := ""
var recado_ate := 0.0
var fileira: Control
# Por ofício: {linha, quantos, meta, menos, mais}.
var partes := {}
var sobra: Label
var chave: Button
var explica := Label.new()

func nome_da_caixa() -> String:
	return "PainelCasaDeOficios"

func titulo() -> String:
	return Oficios.CASA

func montar(coluna: Control) -> void:
	fileira = montar_abas(coluna, ABAS_DA_CASA)
	var lista := lista_rolavel(paginas.oficios)
	for oficio in ordem():
		var linha := linha_do_oficio(lista, oficio)
		# A linha dos livres também guarda o lugar do botão, pra os números ficarem alinhados.
		var b := botao("Mais", "+", "OFICIOS_DICA_MAIS", apertar.bind(oficio))
		b.custom_minimum_size.x = 112
		linha.add_child(b)
		botoes[oficio] = b
	rodape(paginas.oficios)
	montar_automatico(paginas.automatico)

func montar_automatico(pagina: Control) -> void:
	var lista := lista_rolavel(pagina)
	for oficio in Oficios.TODOS:
		var linha := linha_de_meta(lista, oficio)
		var p := {linha = linha, quantos = texto("", false), meta = texto("", false),
			menos = botao("Menos", "−", "AUTOMATICO_DICA_MENOS", mudar_meta.bind(oficio, -Automatico.PASSO)),
			mais = botao("Mais", "+", "AUTOMATICO_DICA_MAIS", mudar_meta.bind(oficio, Automatico.PASSO))}
		p.quantos.theme_type_variation = "TextoPequeno"
		p.quantos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		p.meta.custom_minimum_size.x = 52
		p.meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for parte in [p.quantos, p.menos, p.meta, p.mais]:
			linha.add_child(parte)
		partes[oficio] = p
	var resto := linha_de_meta(lista, Oficios.LIVRE)
	sobra = texto("", false)
	sobra.name = "Sobra"
	resto.add_child(sobra)
	chave = botao("Chave", "", "", trocar_chave)
	pagina.add_child(chave)
	explica.theme_type_variation = "TextoPequeno"
	explica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explica.custom_minimum_size.x = 292
	explica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pagina.add_child(explica)

func linha_de_meta(pagina: Control, oficio: String) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.name = "Meta_" + (oficio if oficio != "" else "livre")
	linha.add_theme_constant_override("separation", 8)
	linha.custom_minimum_size.y = 34
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pagina.add_child(linha)
	linha.add_child(simbolo(oficio))
	linha.add_child(texto(vila.tr(Oficios.NOMES[oficio] if oficio != "" else "AUTOMATICO_SOBRA"), true))
	return linha

func mudar_meta(oficio: String, quanto: int) -> void:
	vila.oficios.automatico.mudar(oficio, quanto)
	vila.som.tocar("girar")
	conferir()

func trocar_chave() -> void:
	var a = vila.oficios.automatico
	a.ligar(not a.ligado())
	vila.som.tocar("entrega" if a.ligado() else "cancelar")
	conferir()

func comecar() -> void:
	mostrar("oficios")

func mostrar(aba: String) -> void:
	destino = ""
	recado_ate = 0.0
	super(aba)

func apertar(oficio: String) -> void:
	if destino == "":
		dar_a_um_livre(oficio)
	elif oficio == destino:
		destino = ""
		recado_ate = 0.0
		vila.som.tocar("girar")
	else:
		trazer(oficio)
	conferir()

func dar_a_um_livre(oficio: String) -> void:
	var livre: Dictionary = vila.oficios.candidato(oficio)
	if livre.quem != null:
		vila.oficios.mais(oficio)
		recado_ate = 0.0
		vila.som.tocar("entrega")
		return
	destino = oficio
	recado_ate = 0.0
	if de_onde().is_empty():
		destino = ""
		dizer(vila.tr("CASA_NINGUEM"))
		vila.som.tocar("cancelar")
		return
	pergunta = "%s %s" % [por_que_nenhum(livre.fora), vila.tr("CASA_DE_ONDE") % nome(oficio)]
	vila.som.tocar("girar")

# O painel mostra "Livre 1" e mesmo assim nenhum serve: diz por quê (Jean, 28 dez).
func por_que_nenhum(fora: Dictionary) -> String:
	if fora.is_empty():
		return vila.tr("CASA_NINGUEM_LIVRE")
	if fora.values() == [1]:
		return vila.tr("CASA_UM_LIVRE") % vila.tr("CASA_LIVRE_%s" % fora.keys()[0])
	var partes_do_texto := fora.keys().map(func(k): return vila.tr("CASA_LIVRES_CADA") % [vila.tr("CASA_LIVRE_%s" % k), fora[k]])
	return vila.tr("CASA_VARIOS_LIVRES") % ", ".join(partes_do_texto)

func trazer(de: String) -> void:
	var motivo: String = vila.oficios.transferir(de, destino)
	dizer(motivo if motivo != "" else vila.tr("CASA_TROCOU") % [nome(de), nome(destino)])
	vila.som.tocar("entrega" if motivo == "" else "cancelar")

func nome(oficio: String) -> String:
	return vila.tr(Oficios.NOMES[oficio]).to_lower()

func dizer(t: String) -> void:
	recado.text = t
	recado_ate = vila.tempo + RECADO_POR

# Ofícios com alguém pra sair.
func de_onde() -> Array:
	var n: Dictionary = vila.oficios.contar()
	return Oficios.TODOS.filter(func(o): return o != destino and vila.oficios.conhecido(o) and n[o] > 0)

func conferir() -> void:
	proxima = vila.tempo + 0.25
	var n := contar_oficios()
	fileira.visible = vila.oficios.automatico.liberado()
	if fileira.visible:
		conferir_metas(n)
	var saem := de_onde() if destino != "" else []
	for oficio in ordem():
		var b: Button = botoes[oficio]
		var mostra: bool = oficio != Oficios.LIVRE and (destino == "" or oficio == destino or oficio in saem)
		b.text = "+" if destino == "" else vila.tr("CASA_CHEGA" if oficio == destino else "CASA_TIRAR")
		b.tooltip_text = vila.tr("OFICIOS_DICA_MAIS" if destino == "" else "CASA_DICA_TIRAR") if oficio != destino else ""
		b.theme_type_variation = "BotaoPrincipal" if destino != "" and oficio == destino else "BotaoFrio"
		b.disabled = not mostra
		b.modulate.a = 1.0 if mostra else 0.0
	if vila.tempo >= recado_ate:
		recado.text = pergunta if destino != "" else vila.tr("CASA_TEXTO")

func conferir_metas(n: Dictionary) -> void:
	var a = vila.oficios.automatico
	for oficio in partes:
		var p: Dictionary = partes[oficio]
		p.linha.visible = vila.oficios.conhecido(oficio)
		p.quantos.text = vila.tr("AUTOMATICO_QUANTOS") % [n[oficio], a.pede(oficio, n)]
		p.meta.text = "%d%%" % a.meta(oficio)
		p.menos.disabled = a.meta(oficio) == 0
		p.mais.disabled = a.sobra() == 0
	sobra.text = "%d%%" % a.sobra()
	explica.text = vila.tr("AUTOMATICO_POUCA_COMIDA" if a.comida_pouca and a.ligado() and a.meta(Oficios.REPRODUTOR) > 0 else "AUTOMATICO_TEXTO")
	chave.text = vila.tr("AUTOMATICO_DESLIGAR" if a.ligado() else "AUTOMATICO_LIGAR")
	chave.theme_type_variation = "BotaoFrio" if a.ligado() else "BotaoPrincipal"
