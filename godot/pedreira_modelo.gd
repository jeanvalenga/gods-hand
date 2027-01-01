extends RefCounted

# As duas pedreiras do GPTÉCO (construcoes_modelo.gd): frentes de corte sob uma grua, com a boca no +Z. Aqui fica o que o jogo precisa
# saber do desenho: os postos, por onde se entra, o que é sólido e os dois movimentos. As medidas são as da planta dele
# (Pedreira.json e Pedreira-2.json), no plano (x, z) do prédio, em metros. Quem trabalha nela e quanto rende é a mecânica (pedreiras.gd).
const Construcoes = preload("res://construcoes_modelo.gd")
const Particulas = preload("res://particulas.gd")
# O lote do jogo é quadrado; o desenho ocupa 6,8 x 5,8 no meio dele, e a rota vai até a beira.
const LOTE := 6.8
const BOCA := LOTE * 0.5
# Metade da entrada, e o piso do pátio acima da base do modelo.
const VAO := 1.9
const PISO := 0.046
# Onde a picareta bate: 0,63 m à frente do posto.
const GOLPE := 0.63
# Por nível (o meta `nivel` do prédio), com as medidas da planta de cada desenho:
# postos: um mineiro por posto, com 0,45 m livres em volta: o centro, pra onde ele olha e o caminho da boca até ali (a volta é a
# mesma, ao contrário). solidos: a rocha, os lampiões e as pilhas de blocos, com a altura; o resto do pátio é livre.
# roda, corda (altura de cima e comprimento) e sobe: os movimentos da grua.
static var NIVEIS := {
	"": {
		postos = [
			{centro = Vector2(-2.1, 0.18), olha = Vector2.UP, entrada = [Vector2(-1.53, BOCA), Vector2(-1.53, 1.11)]},
			{centro = Vector2(-0.7, 0.18), olha = Vector2.UP, entrada = [Vector2(-0.51, BOCA), Vector2(-0.51, 1.11)]},
			{centro = Vector2(0.7, 0.18), olha = Vector2.UP, entrada = [Vector2(0.51, BOCA), Vector2(0.51, 1.11)]},
			{centro = Vector2(2.1, 0.18), olha = Vector2.UP, entrada = [Vector2(1.53, BOCA), Vector2(1.53, 1.11)]},
		],
		solidos = [[Rect2(-3.3, -2.70, 6.6, 2.25), 2.4], [Rect2(-3.23, 1.18, 1.22, 1.5), 0.95], [Rect2(2.01, 1.18, 1.22, 1.5), 0.95]],
		roda = Vector3(-2.37, 2.59, 0), corda = Vector2(3.875, 0.61), sobe = 0.2,
	},
	# Dois setores em L: quatro no fundo e dois de cada lado (Pedreira-2.json). A boca é de todos.
	"pedreira_2": {
		postos = [
			{centro = Vector2(-1.77, -1.37), olha = Vector2.UP, entrada = [Vector2(-0.79, BOCA), Vector2(-0.84, -0.25), Vector2(-1.28, -0.6975)]},
			{centro = Vector2(-0.59, -1.37), olha = Vector2.UP, entrada = [Vector2(-0.32, BOCA), Vector2(-0.4, -0.4)]},
			{centro = Vector2(0.59, -1.37), olha = Vector2.UP, entrada = [Vector2(0.32, BOCA), Vector2(0.4, -0.4)]},
			{centro = Vector2(1.77, -1.37), olha = Vector2.UP, entrada = [Vector2(0.79, BOCA), Vector2(0.84, -0.25), Vector2(1.28, -0.6975)]},
			{centro = Vector2(-1.97, -0.025), olha = Vector2.LEFT, entrada = [Vector2(-1.03, BOCA), Vector2(-0.89, 0.3)]},
			{centro = Vector2(-1.97, 1.18), olha = Vector2.LEFT, entrada = [Vector2(-1.32, BOCA), Vector2(-1.32, 1.68)]},
			{centro = Vector2(1.97, -0.025), olha = Vector2.RIGHT, entrada = [Vector2(1.03, BOCA), Vector2(0.89, 0.3)]},
			{centro = Vector2(1.97, 1.18), olha = Vector2.RIGHT, entrada = [Vector2(1.32, BOCA), Vector2(1.32, 1.68)]},
		],
		solidos = [[Rect2(-3.36, -3.37, 6.72, 1.46), 3.96], [Rect2(-3.35, -1.91, 0.9, 3.7), 2.5], [Rect2(2.45, -1.91, 0.9, 3.7), 2.5],
			[Rect2(-3.04, 1.79, 0.32, 0.24), 2.16], [Rect2(2.72, 1.79, 0.32, 0.24), 2.16], [Rect2(-3.29, 1.89, 1.4, 1.39), 1.35], [Rect2(1.89, 1.89, 1.4, 1.39), 1.35]],
		roda = Vector3(-2.19, 3.2116, 0), corda = Vector2(4.80624, 0.75144), sobe = 0.25,
	},
}

static func criar() -> Node3D:
	return Construcoes.criar("pedreira")

static func nivel(n: Node3D) -> Dictionary:
	return NIVEIS[n.get_meta("nivel", "")]

# Da boca até o posto; a volta é a mesma, ao contrário.
static func entrada(n: Node3D, vaga: int) -> PackedVector2Array:
	var p: Dictionary = nivel(n).postos[vaga]
	return PackedVector2Array(p.entrada + [p.centro])

# O caminho que passa mais perto do ponto: [vaga, trecho]. O trecho k vai do ponto k ao k + 1 da entrada.
static func caminho_perto(n: Node3D, q: Vector2) -> Array:
	var melhor := [0, 0]
	var menor := INF
	for vaga in nivel(n).postos.size():
		var rota := entrada(n, vaga)
		for k in rota.size() - 1:
			var d := q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q, rota[k], rota[k + 1]))
			if d < menor - 0.0001:
				menor = d
				melhor = [vaga, k]
	return melhor

static func solido(n: Node3D, q: Vector2, folga := 0.0) -> bool:
	return nivel(n).solidos.any(func(s): return s[0].grow(folga).has_point(q))

# Um bloco ficou pronto: a roda gira, a carga sobe um pouco e desce de volta. Chamado de novo no meio, espera acabar.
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
	var d := nivel(n)
	var gira := Basis(Vector3.BACK, -TAU * 0.75 * t)
	n.get_node("Roda").transform = Transform3D(gira, d.roda - gira * d.roda)
	n.get_node("Carga").position.y = d.sobe * t
	var resta: float = 1.0 - d.sobe * t / d.corda.y
	n.get_node("Corda").scale.y = resta
	n.get_node("Corda").position.y = d.corda.x * (1.0 - resta)

# A picareta bateu: duas lascas e um sopro curto de pó, no corte da frente do posto.
static func golpe(n: Node3D, vaga: int, efeitos: Particulas) -> void:
	var nome := "Golpe%d" % vaga
	if not n.has_node(nome):
		var no := Node3D.new()
		no.name = nome
		var posto: Dictionary = nivel(n).postos[vaga]
		var onde: Vector2 = posto.centro + posto.olha * (GOLPE - 0.06)
		no.position = Vector3(onde.x, 0.55, onde.y)
		# As lascas voltam pra quem bateu.
		no.rotation.y = atan2(-posto.olha.x, -posto.olha.y)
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
