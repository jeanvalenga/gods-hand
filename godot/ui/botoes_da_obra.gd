extends RefCounted

# Os botões em cima da obra clicada (toque.gd): pôr na frente das outras (construcao.priorizar; Jean e GPTÉCO, 28 dez) e, na
# reforma, cancelar (29 dez). Seguem a obra na tela até outro clique, Esc ou a mão pegar alguma coisa. Melhorar é do cinzel
# (cinzel.gd).
const ALTURA := 1.6

var vila: Node3D
var caixa := HBoxContainer.new()
var prioridade := Button.new()
var cancelar := Button.new()
var obra := {}

func _init(cena: Node3D) -> void:
	vila = cena
	caixa.name = "BotoesDaObra"
	caixa.add_theme_constant_override("separation", 8)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vila.add_child(caixa)
	for par in [[prioridade, "Prioridade", "BotaoPrincipal", priorizar], [cancelar, "CancelarReforma", "BotaoPerigo", cancelar_reforma]]:
		var b: Button = par[0]
		b.name = par[1]
		b.theme_type_variation = par[2]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(par[3])
		caixa.add_child(b)
	cancelar.text = vila.tr("REFORMA_CANCELAR")
	caixa.hide()

func priorizar() -> void:
	var c = vila.construcao
	var tira: bool = is_same(obra, c.da_vez())
	c.priorizar({} if tira else obra)
	vila.som.tocar("cancelar" if tira else "entrega")
	esconder()

func cancelar_reforma() -> void:
	var qual := obra
	esconder()
	vila.construcao.cancelar_reforma(qual)

# Clique curto num prédio: só fala se ele está em reforma.
func mostrar_do_predio(predio: Node3D) -> void:
	esconder()
	var reforma: Dictionary = vila.construcao.reforma_de(predio)
	if not reforma.is_empty():
		mostrar(reforma)

func mostrar(qual: Dictionary) -> void:
	esconder()
	obra = qual
	prioridade.text = vila.tr("PRIORIDADE_TIRAR" if is_same(obra, vila.construcao.da_vez()) else "PRIORIDADE_POR")
	cancelar.visible = obra.has("reforma")
	caixa.reset_size()

func esconder() -> void:
	obra = {}
	caixa.hide()

# Uma vez por quadro.
func acompanhar(livre: bool) -> void:
	vila.construcao.da_vez()
	if obra.is_empty():
		return
	if not livre or not vila.construcao.obras.any(func(o): return is_same(o, obra)):
		return esconder()
	var alto: Vector3 = obra.posicao_placa + Vector3.UP * ALTURA
	caixa.visible = vila.camera.is_position_in_frustum(alto)
	caixa.position = (vila.camera.unproject_position(alto) - caixa.size * Vector2(0.5, 1.0)).round()
