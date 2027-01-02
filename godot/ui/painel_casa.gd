extends "res://ui/painel_oficios.gd"

# Painel da Casa de Ofícios (Jean e GPTÉCO, 23 dez): abre clicando no prédio pronto. O + dá o ofício a um adulto livre.
# Sem ninguém que sirva entre os livres, o painel pergunta de qual ofício sai um: cada linha ganha "Tirar daqui", e o jogador
# troca quantos quiser até concluir. Só os ofícios já liberados aparecem.
# Com a cidade grande (automatico.gd) aparece a aba Automático (Jean e GPTÉCO, 28 dez): ligar, crescimento da população e
# uma frase com o que a vila está priorizando. Os números ficam na aba Ofícios.
const ABAS_DA_CASA := {"oficios": "MURAL_ABA_OFICIOS", "automatico": "CASA_ABA_AUTOMATICO"}
const RECADO_POR := 4.0
var botoes := {}
# Ofício que está recebendo gente de outro ("" fora da troca).
var destino := ""
var pergunta := ""
var recado_ate := 0.0
var fileira: Control
var chave: Button
# false = manual, true = automático.
var crescimento := {}
var frase := Label.new()

func nome_da_caixa() -> String:
	return "PainelCasaDeOficios"

func titulo() -> String:
	return Oficios.CASA

func montar(coluna: Control) -> void:
	fileira = montar_abas(coluna, ABAS_DA_CASA)
	var lista := lista_rolavel(paginas.oficios)
	for oficio in ordem():
		var linha := linha_do_oficio(lista, oficio)
		if oficio == Oficios.CUIDADOR:
			var espaco := Control.new()
			espaco.custom_minimum_size.x = 112
			linha.add_child(espaco)
			continue
		# A linha dos livres também guarda o lugar do botão, pra os números ficarem alinhados.
		var b := botao("Mais", "+", "OFICIOS_DICA_MAIS", apertar.bind(oficio))
		b.custom_minimum_size.x = 112
		linha.add_child(b)
		botoes[oficio] = b
	rodape(paginas.oficios)
	montar_automatico(paginas.automatico)

func montar_automatico(pagina: Control) -> void:
	chave = botao("Chave", "", "", trocar_chave)
	pagina.add_child(chave)
	pagina.add_child(texto(vila.tr("AUTOMATICO_CRESCIMENTO"), true))
	var linha := HBoxContainer.new()
	linha.name = "Crescimento"
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pagina.add_child(linha)
	for sim in [false, true]:
		var qual := "AUTOMATICO" if sim else "MANUAL"
		var chave := "CRESCIMENTO_" + qual
		var b := botao(qual.capitalize(), vila.tr(chave), "CRESCIMENTO_DICA_" + qual, escolher_crescimento.bind(sim))
		b.toggle_mode = true
		b.theme_type_variation = "AbaCatalogo"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(b)
		crescimento[sim] = b
	frase.name = "Frase"
	frase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	frase.custom_minimum_size = Vector2(292, 72)
	frase.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frase.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pagina.add_child(frase)
	pagina.add_child(botao("Numeros", vila.tr("AUTOMATICO_NUMEROS"), "", mostrar.bind("oficios")))

func escolher_crescimento(sim: bool) -> void:
	vila.oficios.automatico.crescer(sim)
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
	contar_oficios()
	fileira.visible = vila.oficios.automatico.liberado()
	if fileira.visible:
		conferir_automatico()
	var saem := de_onde() if destino != "" else []
	for oficio in ordem():
		if oficio == Oficios.CUIDADOR:
			continue
		var b: Button = botoes[oficio]
		var mostra: bool = oficio != Oficios.LIVRE and (destino == "" or oficio == destino or oficio in saem)
		b.text = "+" if destino == "" else vila.tr("CASA_CHEGA" if oficio == destino else "CASA_TIRAR")
		b.tooltip_text = vila.tr("OFICIOS_DICA_MAIS" if destino == "" else "CASA_DICA_TIRAR") if oficio != destino else ""
		b.theme_type_variation = "BotaoPrincipal" if destino != "" and oficio == destino else "BotaoFrio"
		b.disabled = not mostra
		b.modulate.a = 1.0 if mostra else 0.0
	if vila.tempo >= recado_ate:
		recado.text = pergunta if destino != "" else vila.tr("CASA_TEXTO")

func conferir_automatico() -> void:
	var a = vila.oficios.automatico
	frase.text = vila.tr(a.frase())
	for sim in crescimento:
		crescimento[sim].set_pressed_no_signal(a.cresce() == sim)
	chave.text = vila.tr("AUTOMATICO_DESLIGAR" if a.ligado() else "AUTOMATICO_LIGAR")
	chave.theme_type_variation = "BotaoFrio" if a.ligado() else "BotaoPrincipal"
