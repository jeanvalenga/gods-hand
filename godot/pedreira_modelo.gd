extends RefCounted

# Pedreira do GPTÉCO (construcoes_modelo.gd): quatro frentes de corte sob uma grua, com a boca no +Z. Aqui fica o que o jogo precisa
# saber do desenho: os postos, por onde se entra, o que é sólido e os dois movimentos. As medidas são as da planta dele
# (Pedreira.json), no plano (x, z) do prédio, em metros. Quem trabalha nela e quanto rende é a mecânica (pedreiras.gd).
const Construcoes = preload("res://construcoes_modelo.gd")
const Particulas = preload("res://particulas.gd")
# O lote do jogo é quadrado; o desenho ocupa 6,8 x 5,8 no meio dele, e a rota vai até a beira.
const LOTE := 6.8
const BOCA := LOTE * 0.5
# Um pedreiro por posto, de frente pro -Z, com 0,45 m livres em volta.
const POSTOS: Array[Vector2] = [Vector2(-2.1, 0.18), Vector2(-0.7, 0.18), Vector2(0.7, 0.18), Vector2(2.1, 0.18)]
const EIXOS := [-1.53, -0.51, 0.51, 1.53]
const LEQUE := 1.11
# Por nível (o meta `nivel` do prédio). No nível 2 são oito na mesma frente de corte, dois por corredor, até chegar o desenho dele.
const NIVEIS := {
	"": {postos = POSTOS, eixos = EIXOS},
	"pedreira_2": {
		postos = [Vector2(-2.45, 0.18), Vector2(-1.75, 0.18), Vector2(-1.05, 0.18), Vector2(-0.35, 0.18), Vector2(0.35, 0.18), Vector2(1.05, 0.18), Vector2(1.75, 0.18), Vector2(2.45, 0.18)],
		eixos = [-1.53, -1.53, -0.51, -0.51, 0.51, 0.51, 1.53, 1.53],
	},
}
# Onde a picareta bate: 0,63 m à frente do posto.
const GOLPE := 0.63
# A rocha e as duas pilhas de blocos. O resto do pátio é livre.
const SOLIDOS: Array[Rect2] = [Rect2(-3.3, -2.70, 6.6, 2.25), Rect2(-3.23, 1.18, 1.22, 1.5), Rect2(2.01, 1.18, 1.22, 1.5)]
const ALTO_DA_ROCHA := 2.4
const ALTO_DA_PILHA := 0.95
const EIXO_DA_RODA := Vector3(-2.37, 2.59, 0)
const ALTO_DA_CORDA := 3.875
const COMPRIMENTO_DA_CORDA := 0.61
const SOBE := 0.2

static func criar() -> Node3D:
	return Construcoes.criar("pedreira")

static func nivel(n: Node3D) -> Dictionary:
	return NIVEIS[n.get_meta("nivel", "")]

# Da boca até o posto; a volta é a mesma, ao contrário.
static func entrada(n: Node3D, vaga: int) -> PackedVector2Array:
	var x: float = nivel(n).eixos[vaga]
	return PackedVector2Array([Vector2(x, BOCA), Vector2(x, LEQUE), nivel(n).postos[vaga]])

static func solido(q: Vector2, folga := 0.0) -> bool:
	return SOLIDOS.any(func(r: Rect2): return r.grow(folga).has_point(q))

# Um bloco ficou pronto: a roda gira, a carga sobe 0,20 e desce de volta. Chamado de novo no meio, espera acabar.
static func icar(n: Node3D) -> void:
	if n.has_meta("icando"):
		return
	n.set_meta("icando", true)
	var giro := n.create_tween()
	giro.tween_method(grua.bind(n), 0.0, 1.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	giro.tween_interval(0.7)
	giro.tween_method(grua.bind(n), 1.0, 0.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	giro.tween_callback(n.remove_meta.bind("icando"))

# A grua em `t`: 0 com o bloco embaixo, 1 no alto. A corda encurta pela roldana.
static func grua(t: float, n: Node3D) -> void:
	var gira := Basis(Vector3.BACK, -TAU * 0.75 * t)
	n.get_node("Roda").transform = Transform3D(gira, EIXO_DA_RODA - gira * EIXO_DA_RODA)
	n.get_node("Carga").position.y = SOBE * t
	var resta := 1.0 - SOBE * t / COMPRIMENTO_DA_CORDA
	n.get_node("Corda").scale.y = resta
	n.get_node("Corda").position.y = ALTO_DA_CORDA * (1.0 - resta)

# A picareta bateu: duas lascas e um sopro curto de pó, no corte da frente do posto.
static func golpe(n: Node3D, vaga: int, efeitos: Particulas) -> void:
	var nome := "Golpe%d" % vaga
	if not n.has_node(nome):
		var no := Node3D.new()
		no.name = nome
		var onde: Vector2 = nivel(n).postos[vaga]
		no.position = Vector3(onde.x, 0.55, onde.y - GOLPE + 0.06)
		var po: CPUParticles3D = efeitos.particulas("b3946b", 0.09, 0.45)
		po.name = "Po"
		po.amount = 6
		po.lifetime = 0.55
		po.spread = 60
		po.scale_amount_min = 0.32
		po.scale_amount_max = 0.60
		var lascas := CPUParticles3D.new()
		lascas.name = "Lascas"
		lascas.amount = 2
		lascas.lifetime = 0.6
		lascas.direction = Vector3(0, 0.8, 1)
		lascas.spread = 35
		lascas.initial_velocity_min = 1.3
		lascas.initial_velocity_max = 2.1
		lascas.gravity = Vector3(0, -6, 0)
		lascas.scale_amount_min = 0.7
		lascas.scale_amount_max = 1.3
		lascas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pedra := BoxMesh.new()
		pedra.size = Vector3(0.09, 0.06, 0.11)
		pedra.material = StandardMaterial3D.new()
		pedra.material.albedo_color = Color("8e7866")
		lascas.mesh = pedra
		n.add_child(no)
		for p in [po, lascas]:
			p.one_shot = true
			p.explosiveness = 1.0
			p.emitting = false
			no.add_child(p)
	for p: CPUParticles3D in n.get_node(nome).get_children():
		p.restart()
