extends MultiMeshInstance3D

# 4A · Cor do ofício no chão, em volta de cada aldeão. Um lote só para a vila inteira, sem nó, luz ou partícula
# por pessoa: o disco é desenhado em aura.gdshader (cor, borda clara e uma forma por ofício: círculo, triângulo
# ou quadrado). Forte ao mexer com aldeões, fraca no resto, e a opção do menu desliga (custo zero).
const Opcoes = preload("res://opcoes.gd")
const Oficios = preload("res://oficios.gd")
const HUD = preload("res://hud.gd")
const FRACA := 0.34
# Doze números da pose e quatro do lote (o primeiro é o ofício) por pessoa.
const PASSO := 16
const INDICE := {"": 0, "agricultor": 1, "lenhador": 2, "construtor": 3}
var dados := PackedFloat32Array()
var forca := FRACA
var material: ShaderMaterial

func _init() -> void:
	name = "Auras"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Cobre a ilha: o lote nunca precisa medir o próprio tamanho.
	custom_aabb = AABB(Vector3(-240, -10, -240), Vector3(480, 120, 480))
	material = ShaderMaterial.new()
	material.shader = preload("res://aura.gdshader")
	for oficio in Oficios.TODOS:
		material.set_shader_parameter("cor_" + oficio, HUD.cor(Oficios.COR[oficio]))
	material_override = material
	var quadro := QuadMesh.new()
	quadro.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quadro

func reservar(n: int) -> void:
	var total := maxi(32, nearest_po2(n))
	multimesh.instance_count = total
	dados.resize(total * PASSO)
	dados.fill(0.0)
	for i in total:
		dados[i * PASSO] = 1.0
		dados[i * PASSO + 5] = 1.0
		dados[i * PASSO + 10] = 1.0

func atualizar(vila, dt: float) -> void:
	var modo: int = Opcoes.valor("auras")
	visible = modo != 2 and vila.oficios.liberado()
	if not visible:
		return
	var alvo := 1.0 if modo == 0 or vila.oficios.gerenciando() else FRACA
	if forca != alvo:
		forca = move_toward(forca, alvo, dt * 4.0)
		material.set_shader_parameter("forca", forca)
	var moradores: Array = vila.rotinas.moradores
	if moradores.size() > multimesh.instance_count:
		reservar(moradores.size())
	var segurado: Node3D = vila.segurado
	var carga: Node3D = vila.tutu.carga
	var voos: Dictionary = vila.voos
	var n := 0
	for m in moradores:
		if m.oficio == "":
			continue
		var corpo: Node3D = m.corpo
		if not corpo.visible or corpo == segurado or corpo == carga or corpo in voos:
			continue
		var p: Vector3 = m.pose_visual.origin if m.em_lote else corpo.position
		dados[n + 3] = p.x
		dados[n + 7] = p.y
		dados[n + 11] = p.z
		dados[n + 12] = INDICE[m.oficio]
		n += PASSO
	multimesh.visible_instance_count = n / PASSO
	if n > 0:
		multimesh.buffer = dados
