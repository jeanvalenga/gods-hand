extends "res://ui/painel_oficios.gd"

# Melhorar um prédio (casas: ideia 29, Jean e GPTÉCO; armazém: Jean; 28 dez). Com a mão livre parada em cima de um que
# tenha melhoria pra fazer, aparece o botão Melhorar no alto dele; ele abre este painel, com as opções daquele tipo. É uma
# escolha só por prédio. O clique no prédio continua copiando ele.
# Tipo -> altura do botão, título e aviso.
const TIPOS := {
	"Casa": [3.2, "MELHORIA_TITULO_CASA", "MELHORIA_AVISO_CASA"],
	"Armazém": [3.8, "MELHORIA_TITULO_ARMAZEM", "MELHORIA_AVISO_ARMAZEM"],
}
# Quanto o botão espera a mão sair do prédio e chegar nele.
const SEGURA := 0.6
var alvo: Node3D
var opcoes := {}
var no_alto := Button.new()
var dona: Node3D
var solta_em := 0.0
var parada := preload("res://espera_de_dica.gd").new()

func _init(cena: Node3D) -> void:
	super(cena)
	no_alto.name = "Melhorar"
	no_alto.text = vila.tr("MELHORIA_BOTAO")
	no_alto.theme_type_variation = "BotaoPrincipal"
	no_alto.focus_mode = Control.FOCUS_NONE
	no_alto.pressed.connect(func(): abrir_da(dona))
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
	rodape(coluna)

func efeito(m: Dictionary) -> String:
	if m.has("limite"):
		return vila.tr("MELHORIA_GUARDA") % [m.limite.x, m.limite.y]
	return vila.tr("MELHORIA_EFEITO") % [m.vagas, "%+d" % m.conforto]

func custo(m: Dictionary) -> String:
	return vila.tr("MELHORIA_CUSTO") % m.custo.x if m.custo.y == 0 else vila.tr("MELHORIA_CUSTO_PEDRA") % [m.custo.x, m.custo.y]

func abrir_da(predio: Node3D) -> void:
	if not serve(predio):
		return
	no_alto.hide()
	var textos: Array = TIPOS[vila.construcao.prontos[predio]]
	cabeca.text = vila.tr(textos[1])
	recado.text = vila.tr(textos[2])
	var pode: Array = vila.construcao.melhorias_de(predio)
	for nivel in opcoes:
		opcoes[nivel].visible = nivel in pode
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
		vila.construcao.reformar(alvo, nivel)
		vila.som.tocar("entrega")
	fechar()

func fechar() -> void:
	alvo = null
	super()

# A cada quadro. `predio` é o que está sob a mão livre, ou nulo.
func apontar(predio: Node3D, livre: bool, real: float) -> void:
	if not livre:
		no_alto.hide()
		return
	var sob: Node3D = predio if serve(predio) and not aberto() else null
	if parada.pronta(sob, vila.cursor, real):
		dona = sob
		solta_em = SEGURA
	elif sob != null and sob == dona:
		solta_em = SEGURA
	elif no_alto.visible and no_alto.get_global_rect().grow(8).has_point(vila.cursor):
		solta_em = SEGURA
	else:
		solta_em -= real
	no_alto.visible = solta_em > 0.0 and serve(dona) and not aberto()
	if not no_alto.visible:
		return
	var alto: Vector3 = dona.global_position + Vector3.UP * TIPOS[vila.construcao.prontos[dona]][0]
	no_alto.visible = vila.camera.is_position_in_frustum(alto)
	no_alto.position = (vila.camera.unproject_position(alto) - no_alto.size * Vector2(0.5, 1.0)).round()
