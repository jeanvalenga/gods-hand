extends MultiMeshInstance3D

# 4A · Cor do ofício no chão, em volta de cada aldeão. Um lote só para a vila inteira, sem nó, luz ou partícula
# por pessoa: o disco é desenhado em aura.gdshader (cor, borda clara e uma forma por ofício: círculo, triângulo,
# quadrado, hexágono ou coração). Só aparece quando o jogador precisa (Jean, 23 dez): em todos com a aba Ofícios do mural aberta e, com um
# aldeão na mão, só no dele. No resto do tempo não desenha nada, e a opção do menu desliga de vez.
const Opcoes = preload("res://opcoes.gd")
const Oficios = preload("res://oficios.gd")
const HUD = preload("res://hud.gd")
# Aparece e some em um quarto de segundo.
const RITMO := 4.0
# Doze números da pose e quatro do lote (o primeiro é o ofício) por pessoa.
const PASSO := 16
const INDICE := {"": 0, "agricultor": 1, "lenhador": 2, "construtor": 3, "reprodutor": 4, "pedreiro": 5}
var dados := PackedFloat32Array()
var forca := 0.0
# Quem está mostrando: todos ou só o que está (ou acabou de sair) da mão. Fica guardado enquanto some.
var todos := false
var da_mao: Node3D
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
	material.set_shader_parameter("forca", forca)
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
	if modo == 2 or not vila.oficios.liberado():
		visible = false
		forca = 0.0
		return
	var segurado: Node3D = vila.segurado
	var na_mao: bool = segurado != null and vila.caixas.get(segurado) == vila.CAIXA_ALDEAO
	var geral: bool = modo == 0 or vila.oficios.painel.mostrando("oficios") or vila.oficios.gestao.aberto()
	if geral or na_mao:
		todos = geral
		da_mao = segurado if na_mao else null
	var alvo := 1.0 if geral or na_mao else 0.0
	if forca != alvo:
		# Tempo de verdade: com o jogo pausado (dt zero) a aura também aparece e some.
		var real := dt / Engine.time_scale if Engine.time_scale > 0.0 else 1.0 / 60.0
		forca = move_toward(forca, alvo, real * RITMO)
		material.set_shader_parameter("forca", forca)
	visible = forca > 0.0
	if not visible:
		return
	var moradores: Array = vila.rotinas.moradores
	if moradores.size() > multimesh.instance_count:
		reservar(moradores.size())
	var carga: Node3D = vila.tutu.carga
	var voos: Dictionary = vila.voos
	var n := 0
	for m in moradores:
		if m.oficio == "":
			continue
		var corpo: Node3D = m.corpo
		# O da mão mostra a aura debaixo dos pés, no ar mesmo: é ele que está trocando de ofício.
		if corpo != da_mao and (not todos or not corpo.visible or corpo == carga or corpo in voos):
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
