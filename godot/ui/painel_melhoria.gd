extends "res://ui/painel_oficios.gd"

# Melhorar a casa (ideia 29, Jean e GPTÉCO, 28 dez). Com a mão livre parada em cima de uma casa inicial pronta aparece o
# botão Melhorar no alto dela; ele abre este painel, com os dois caminhos. A escolha é uma só por casa. O clique na casa
# continua copiando ela.
const ACIMA_DA_CASA := 3.2
# Quanto o botão espera a mão sair da casa e chegar nele.
const SEGURA := 0.6
var casa: Node3D
var na_casa := Button.new()
var dona: Node3D
var solta_em := 0.0
var parada := preload("res://espera_de_dica.gd").new()

func _init(cena: Node3D) -> void:
	super(cena)
	na_casa.name = "MelhorarCasa"
	na_casa.text = vila.tr("MELHORIA_BOTAO")
	na_casa.theme_type_variation = "BotaoPrincipal"
	na_casa.focus_mode = Control.FOCUS_NONE
	na_casa.pressed.connect(func(): abrir_da(dona))
	na_casa.hide()
	vila.add_child(na_casa)

func nome_da_caixa() -> String:
	return "PainelMelhoria"

func titulo() -> String:
	return "MELHORIA_TITULO"

func montar(coluna: Control) -> void:
	var melhorias: Dictionary = vila.construcao.MELHORIAS
	for nivel in melhorias:
		var m: Dictionary = melhorias[nivel]
		var linha := HBoxContainer.new()
		linha.name = "Opcao_" + nivel
		linha.add_theme_constant_override("separation", 10)
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coluna.add_child(linha)
		var textos := VBoxContainer.new()
		textos.add_theme_constant_override("separation", 2)
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(textos)
		textos.add_child(texto(vila.tr("CASA_NIVEL_%s" % nivel.to_upper()), true))
		for t in [efeito(m), custo(m)]:
			var l := texto(t, true)
			l.theme_type_variation = "TextoPequeno"
			textos.add_child(l)
		var b := botao("Fazer", vila.tr("MELHORIA_FAZER"), "", escolher.bind(nivel))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(b)
	recado.text = vila.tr("MELHORIA_AVISO")
	rodape(coluna)

func efeito(m: Dictionary) -> String:
	return vila.tr("MELHORIA_EFEITO") % [m.vagas, "%+d" % m.conforto]

func custo(m: Dictionary) -> String:
	return vila.tr("MELHORIA_CUSTO") % m.custo.x if m.custo.y == 0 else vila.tr("MELHORIA_CUSTO_PEDRA") % [m.custo.x, m.custo.y]

func abrir_da(predio: Node3D) -> void:
	if not serve(predio):
		return
	na_casa.hide()
	abrir()
	casa = predio

func comecar() -> void:
	proxima = 0.0
	centrar()

# A casa caiu ou entrou em reforma por outro lado: não há mais o que escolher.
func conferir() -> void:
	proxima = vila.tempo + 0.25
	if not serve(casa):
		fechar()

func serve(predio) -> bool:
	return is_instance_valid(predio) and vila.construcao.pode_reformar(predio)

func escolher(nivel: String) -> void:
	if serve(casa):
		vila.construcao.reformar(casa, nivel)
		vila.som.tocar("entrega")
	fechar()

func fechar() -> void:
	casa = null
	super()

# A cada quadro. `predio` é o que está sob a mão livre, ou nulo.
func apontar(predio: Node3D, livre: bool, real: float) -> void:
	if not livre:
		na_casa.hide()
		return
	var alvo: Node3D = predio if serve(predio) and not aberto() else null
	if parada.pronta(alvo, vila.cursor, real):
		dona = alvo
		solta_em = SEGURA
	elif alvo != null and alvo == dona:
		solta_em = SEGURA
	elif na_casa.visible and na_casa.get_global_rect().grow(8).has_point(vila.cursor):
		solta_em = SEGURA
	else:
		solta_em -= real
	na_casa.visible = solta_em > 0.0 and serve(dona) and not aberto()
	if not na_casa.visible:
		return
	var alto: Vector3 = dona.global_position + Vector3.UP * ACIMA_DA_CASA
	na_casa.visible = vila.camera.is_position_in_frustum(alto)
	na_casa.position = (vila.camera.unproject_position(alto) - na_casa.size * Vector2(0.5, 1.0)).round()
