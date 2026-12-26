extends "res://ui/painel_oficios.gd"

# Painel da Casa de Ofícios (Jean e GPTÉCO, 23 dez): abre clicando no prédio pronto. O + dá o ofício a um adulto livre.
# Sem ninguém que sirva entre os livres, o painel pergunta de qual ofício sai um: cada linha ganha "Tirar daqui", e o jogador
# troca quantos quiser até concluir. Nada é sorteado nem automático. Só os ofícios já liberados aparecem.
const RECADO_POR := 4.0
var botoes := {}
# Ofício que está recebendo gente de outro ("" fora da troca).
var destino := ""
var pergunta := ""
var recado_ate := 0.0

func nome_da_caixa() -> String:
	return "PainelCasaDeOficios"

func titulo() -> String:
	return Oficios.CASA

func montar(coluna: Control) -> void:
	for oficio in ORDEM:
		var linha := linha_do_oficio(coluna, oficio)
		# A linha dos livres também guarda o lugar do botão, pra os números ficarem alinhados.
		var b := botao("Mais", "+", "OFICIOS_DICA_MAIS", apertar.bind(oficio))
		b.custom_minimum_size.x = 112
		linha.add_child(b)
		botoes[oficio] = b
	rodape(coluna)

func comecar() -> void:
	destino = ""
	recado_ate = 0.0
	conferir()
	centrar()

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
	pergunta = vila.tr("CASA_DE_ONDE_PAR" if livre.motivo == "par" else "CASA_DE_ONDE") % nome(oficio)
	vila.som.tocar("girar")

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
	var saem := de_onde() if destino != "" else []
	for oficio in ORDEM:
		var b: Button = botoes[oficio]
		var mostra: bool = oficio != Oficios.LIVRE and (destino == "" or oficio == destino or oficio in saem)
		b.text = "+" if destino == "" else vila.tr("CASA_CHEGA" if oficio == destino else "CASA_TIRAR")
		b.tooltip_text = vila.tr("OFICIOS_DICA_MAIS" if destino == "" else "CASA_DICA_TIRAR") if oficio != destino else ""
		b.theme_type_variation = "BotaoPrincipal" if destino != "" and oficio == destino else "BotaoFrio"
		b.disabled = not mostra
		b.modulate.a = 1.0 if mostra else 0.0
	if vila.tempo >= recado_ate:
		recado.text = pergunta if destino != "" else vila.tr("CASA_TEXTO")
