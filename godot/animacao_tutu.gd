extends RefCounted

# O GLB conserva os piv?s da vers?o procedural web. S? movemos a arte.
var tronco: Node3D
var cabeca: Node3D
var boca: Node3D
var cauda: Node3D
var pernas: Array[Node3D]
var bracos: Array[Node3D]
var tempo := 0.0
var fase := 0.0
var passada := 0.0
var levantar := 0.0
var gesto := ""
var restante := 0.0
var olhar := Vector2.ZERO

func _init(corpo: Node3D) -> void:
	tronco = corpo.find_child("Tronco", true, false)
	cabeca = tronco.get_node("Cabeca")
	boca = cabeca.get_node("Boca")
	cauda = tronco.get_node("Cauda")
	pernas = [tronco.get_node("PernaE"), tronco.get_node("PernaD")]
	bracos = [tronco.get_node("BracoE"), tronco.get_node("BracoD")]
	atualizar(0, 0, false)

func reagir(acao: String) -> void:
	gesto = acao
	restante = 1.4 if acao == "comer" else 1.8

func apoio() -> Vector3:
	return tronco.transform * Vector3(0, 4.2, 1.55)

# O focinho aponta para +Z. Medir no espaço do tronco evita realimentar o giro da cabeça.
func olhar_para(alvo: Vector3, dt: float) -> void:
	var destino := Vector2.ZERO
	if alvo.is_finite() and restante <= 0:
		var d := tronco.to_local(alvo) - cabeca.position
		var horizontal := Vector2(d.x, d.z).length()
		if horizontal > 0.1 and d.z > -0.25 * horizontal:
			destino.x = clampf(-atan2(d.y, horizontal), -0.32, 0.38)
			destino.y = clampf(atan2(d.x, d.z), -0.65, 0.65)
	olhar = olhar.lerp(destino, 1.0 - exp(-8.0 * dt))

func atualizar(dt: float, velocidade: float, carregando: bool) -> void:
	tempo += dt
	var correr := velocidade > 3.2
	fase += dt * (11.0 if correr else 7.0)
	passada = move_toward(passada, (0.78 if correr else 0.5) if velocidade > 0 else 0.0, dt * 5)
	levantar = move_toward(levantar, 1.0 if carregando else 0.0, dt * 6)
	var passo := sin(fase) * passada
	var respirar := sin(tempo * 2.6)
	restante = maxf(0, restante - dt)
	if restante == 0:
		gesto = ""
	var progresso := 1.0 - restante / (1.4 if gesto == "comer" else 1.8)
	var intensidade := sin(PI * progresso)
	var feliz := intensidade if gesto == "carinho" else 0.0
	var susto := intensidade if gesto == "tapa" else 0.0
	var mastigar := intensidade * absf(sin(progresso * TAU * 3)) if gesto == "comer" else 0.0
	var salto := absf(sin(progresso * TAU)) * (0.85 if gesto == "comer" else 0.65 * feliz)

	tronco.position.y = 0.04 + 0.21 * absf(passo) + salto
	tronco.rotation.z = passo * 0.075
	tronco.scale.y = 1.0 + respirar * 0.012 - susto * 0.23
	cauda.rotation.z = sin(tempo * 5) * 0.25 + feliz * sin(tempo * 14) * 0.5
	cabeca.rotation.x = olhar.x + respirar * 0.05 + susto * 0.4 + mastigar * 0.3 + feliz * sin(progresso * TAU * 3) * 0.32
	cabeca.rotation.y = olhar.y + sin(tempo * 1.6) * 0.1 + susto * sin(progresso * TAU * 3) * 0.48
	boca.scale.y = 1.0 + feliz + mastigar * 1.5 - susto * 0.4
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		pernas[i].rotation.x = lado * passo
		var balanco := -lado * passo + respirar * 0.07 - salto * 2.3 - susto * 0.7
		bracos[i].rotation = Vector3(lerpf(balanco, -2.65, levantar), 0, lado * (0.16 + feliz * 0.45))
