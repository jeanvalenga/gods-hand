extends "res://ui/painel_oficios.gd"

# Melhorar um prédio (casas: ideia 29, Jean e GPTÉCO; armazém: Jean; 28 dez). O clique curto num que tenha melhoria pra
# fazer mostra o botão Melhorar no alto dele (toque.gd); o botão abre este painel, com as opções daquele tipo. É uma
# escolha só por prédio.
# "Não perguntar de novo" (Jean, 28 dez), uma por tipo de prédio: enquanto o tipo só tem uma melhoria aprendida, o botão
# já faz ela. Na casa, aprendido o segundo caminho no Livro, volta a perguntar.
# Tipo -> altura do botão, título, aviso e a opção que diz se pergunta (opcoes.gd).
const TIPOS := {
	"Casa": [3.2, "MELHORIA_TITULO_CASA", "MELHORIA_AVISO_CASA", "confirmar_melhoria_casa"],
	"Armazém": [3.8, "MELHORIA_TITULO_ARMAZEM", "MELHORIA_AVISO_ARMAZEM", "confirmar_melhoria_armazem"],
	"Pedreira": [3.2, "MELHORIA_TITULO_PEDREIRA", "MELHORIA_AVISO_PEDREIRA", "confirmar_melhoria_pedreira"],
}
const Opcoes = preload("res://opcoes.gd")
var alvo: Node3D
var opcoes := {}
var no_alto := Button.new()
# De quem é o botão à mostra: um prédio pra melhorar ou uma obra em andamento, reforma também, pra pôr na frente das outras
# (construcao.priorizar; Jean e GPTÉCO, 28 dez).
var dona: Node3D
var da_obra := {}
const ALTURA_NA_OBRA := 3.6
var sem_perguntar := CheckBox.new()

func _init(cena: Node3D) -> void:
	super(cena)
	no_alto.name = "Melhorar"
	no_alto.text = vila.tr("MELHORIA_BOTAO")
	no_alto.theme_type_variation = "BotaoPrincipal"
	no_alto.focus_mode = Control.FOCUS_NONE
	no_alto.pressed.connect(melhorar)
	no_alto.hide()
	vila.add_child(no_alto)

func nome_da_caixa() -> String:
	return "PainelMelhoria"

func titulo() -> String:
	return "MELHORIA_TITULO_CASA"

func montar(coluna: Control) -> void:
	var melhorias: Dictionary = vila.construcao.MELHORIAS
	for nivel in melhorias:
		var m: Dictionary = melhorias[nivel]
		var linha := HBoxContainer.new()
		linha.name = "Opcao_" + nivel
		opcoes[nivel] = linha
		linha.add_theme_constant_override("separation", 10)
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coluna.add_child(linha)
		var textos := VBoxContainer.new()
		textos.add_theme_constant_override("separation", 2)
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(textos)
		textos.add_child(texto(vila.construcao.nome_da_melhoria(nivel), true))
		for t in [efeito(m), custo(m)]:
			var l := texto(t, true)
			l.theme_type_variation = "TextoPequeno"
			textos.add_child(l)
		var b := botao("Fazer", vila.tr("MELHORIA_FAZER"), "", escolher.bind(nivel))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(b)
	sem_perguntar.name = "SemPerguntar"
	sem_perguntar.text = vila.tr("MELHORIA_SEM_PERGUNTAR")
	sem_perguntar.focus_mode = Control.FOCUS_NONE
	coluna.add_child(sem_perguntar)
	rodape(coluna)

func efeito(m: Dictionary) -> String:
	if m.has("limite"):
		return vila.tr("MELHORIA_GUARDA") % [m.limite.x, m.limite.y]
	if m.has("postos"):
		return vila.tr("MELHORIA_POSTOS") % [m.postos, m.blocos]
	return vila.tr("MELHORIA_EFEITO") % [m.vagas, "%+d" % m.conforto]

func custo(m: Dictionary) -> String:
	return vila.tr("MELHORIA_CUSTO") % m.custo.x if m.custo.y == 0 else vila.tr("MELHORIA_CUSTO_PEDRA") % [m.custo.x, m.custo.y]

func abrir_da(predio: Node3D) -> void:
	if not serve(predio):
		return
	esconder()
	var textos: Array = TIPOS[vila.construcao.prontos[predio]]
	cabeca.text = vila.tr(textos[1])
	recado.text = vila.tr(textos[2])
	var pode: Array = vila.construcao.melhorias_de(predio)
	for nivel in opcoes:
		opcoes[nivel].visible = nivel in pode
	sem_perguntar.visible = pode.size() == 1
	sem_perguntar.button_pressed = false
	abrir()
	alvo = predio

func comecar() -> void:
	proxima = 0.0
	centrar()

# O prédio caiu ou entrou em reforma por outro lado: não há mais o que escolher.
func conferir() -> void:
	proxima = vila.tempo + 0.25
	if not serve(alvo):
		fechar()

func serve(predio) -> bool:
	return is_instance_valid(predio) and not vila.construcao.melhorias_de(predio).is_empty()

func escolher(nivel: String) -> void:
	if serve(alvo) and nivel in vila.construcao.melhorias_de(alvo):
		if sem_perguntar.visible and sem_perguntar.button_pressed:
			Opcoes.definir(TIPOS[vila.construcao.prontos[alvo]][3], false)
		fazer(alvo, nivel)
	fechar()

func fazer(predio: Node3D, nivel: String) -> void:
	vila.construcao.reformar(predio, nivel)
	vila.som.tocar("entrega")

func fechar() -> void:
	alvo = null
	super()

# O botão Melhorar: faz direto o que não precisa mais perguntar, ou abre o painel.
func melhorar() -> void:
	if not da_obra.is_empty():
		var c = vila.construcao
		var tira: bool = is_same(da_obra, c.da_vez())
		c.priorizar({} if tira else da_obra)
		vila.som.tocar("cancelar" if tira else "entrega")
		return esconder()
	var predio := dona
	esconder()
	if not serve(predio):
		return
	var pode: Array = vila.construcao.melhorias_de(predio)
	if pode.size() == 1 and not Opcoes.valor(TIPOS[vila.construcao.prontos[predio]][3]):
		fazer(predio, pode[0])
	else:
		abrir_da(predio)

# Clique curto num prédio.
func mostrar(predio) -> void:
	var reforma: Dictionary = vila.construcao.reforma_de(predio)
	if not reforma.is_empty():
		return mostrar_obra(reforma)
	esconder()
	no_alto.text = vila.tr("MELHORIA_BOTAO")
	if serve(predio) and not (aberto() and predio == alvo):
		if aberto():
			fechar()
		dona = predio

func mostrar_obra(obra: Dictionary) -> void:
	esconder()
	if aberto():
		fechar()
	da_obra = obra
	no_alto.text = vila.tr("PRIORIDADE_TIRAR" if is_same(obra, vila.construcao.da_vez()) else "PRIORIDADE_POR")
	no_alto.reset_size()

func esconder() -> void:
	dona = null
	da_obra = {}
	no_alto.hide()

# A cada quadro: o botão segue o prédio na tela até outro clique, Esc ou a mão pegar alguma coisa.
func acompanhar(livre: bool) -> void:
	vila.construcao.da_vez()
	if dona == null and da_obra.is_empty():
		return
	var alto: Vector3
	if not da_obra.is_empty():
		if not livre or not vila.construcao.obras.any(func(o): return is_same(o, da_obra)):
			return esconder()
		alto = da_obra.posicao_placa + Vector3.UP * (ALTURA_NA_OBRA - 2.0)
	else:
		if not livre or not serve(dona):
			return esconder()
		alto = dona.global_position + Vector3.UP * TIPOS[vila.construcao.prontos[dona]][0]
	no_alto.visible = vila.camera.is_position_in_frustum(alto)
	no_alto.position = (vila.camera.unproject_position(alto) - no_alto.size * Vector2(0.5, 1.0)).round()
