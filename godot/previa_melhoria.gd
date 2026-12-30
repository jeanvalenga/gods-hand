extends RefCounted

# A prévia do cinzel (ideia do GPTÉCO, 29 dez): o prédio debaixo da mão se recolhe e o melhorado aparece meio transparente no
# lugar dele. Um por vez, e não um por cima do outro, que piscava. É só desenho: o nó do prédio, a visibilidade das peças
# dele, a colisão, a mira, quem mora e o save ficam como estão. Quem some são as camadas de desenho (`layers`).
const Construcoes = preload("res://construcoes_modelo.gd")
const FUNDO := preload("res://previa_fundo.gdshader")
const TRANSPARENCIA := 0.62
const BRILHO := Color(0.259, 0.878, 0.769)

static var fundo: ShaderMaterial
# Material do modelo -> o mesmo, transparente.
static var claros := {}

var vila: Node3D
# O prédio recolhido, a melhoria à mostra e as peças dele com a camada que tinham.
var predio: Node3D
var nivel := ""
var recolhidas := {}
# Melhoria -> o desenho dela, feito uma vez e guardado.
var modelos := {}
var altura := {}

func _init(cena: Node3D) -> void:
	vila = cena

static func tem(qual: String) -> bool:
	return qual in Construcoes.MELHORADOS

func mostrar(n: Node3D, qual: String) -> void:
	if n == predio and qual == nivel:
		return
	esconder()
	if n == null or not tem(qual):
		return
	predio = n
	nivel = qual
	for parte: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		recolhidas[parte] = parte.layers
		parte.layers = 0
	if not modelos.has(qual):
		modelos[qual] = criar(qual)
		vila.add_child(modelos[qual], true)
		altura[qual] = preload("res://canteiro.gd").caixa_de(modelos[qual]).end.y
	var modelo: Node3D = modelos[qual]
	modelo.global_transform = Transform3D(n.global_transform.basis.orthonormalized(), n.global_position)
	modelo.show()
	# A luz da janela é um lote à parte: sem refazer, ela ficava acesa no ar.
	vila.ceu.atualizar_janelas(0.0)

# O ponto mais alto do que está à mostra, no mundo.
func topo() -> float:
	return -INF if predio == null else predio.global_position.y + altura[nivel]

func esconder() -> void:
	if nivel == "":
		return
	modelos[nivel].hide()
	for parte in recolhidas:
		if is_instance_valid(parte):
			parte.layers = recolhidas[parte]
	recolhidas.clear()
	predio = null
	nivel = ""
	vila.ceu.atualizar_janelas(0.0)

# Cada peça vai duas vezes: a primeira só marca a profundidade, pra não aparecer o avesso das paredes na segunda.
static func criar(qual: String) -> Node3D:
	var n := Construcoes.criar(qual)
	n.name = "PreviaDaMelhoria"
	for parte: MeshInstance3D in n.get_children():
		var marca := MeshInstance3D.new()
		marca.mesh = parte.mesh
		marca.material_override = material_do_fundo()
		marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(marca)
		for i in parte.mesh.get_surface_count():
			parte.set_surface_override_material(i, claro(parte.mesh.surface_get_material(i)))
	n.hide()
	return n

static func material_do_fundo() -> ShaderMaterial:
	if fundo == null:
		fundo = ShaderMaterial.new()
		fundo.shader = FUNDO
		fundo.render_priority = 1
	return fundo

static func claro(original: Material) -> Material:
	if original.has_meta("parado"):
		original = original.get_meta("parado")
	if not claros.has(original):
		var m: StandardMaterial3D = original.duplicate()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.albedo_color.a = TRANSPARENCIA
		m.emission_enabled = true
		m.emission = BRILHO
		m.emission_energy_multiplier = 0.10
		m.render_priority = 2
		claros[original] = m
	return claros[original]
