extends RefCounted

const Cadeia = preload("res://articulacao_tutu.gd")
var cotovelos: Array[Cadeia]
var joelhos: Array[Cadeia]
var coluna: Cadeia
var rabo: Cadeia
var ponta: Node3D
var repouso_ponta: Transform3D
var orelhas: Array[Node3D]
var auriculares: Array[Cadeia]
var ombros: Array[Vector3]
var pescoco: Vector3
var quadril: Array[Vector3]
var modelo: Node3D
var rumo: float
var impulso := 0.0
var correcoes: Array[Quaternion]
var atraso := PackedFloat32Array()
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
	pescoco = cabeca.position
	modelo = corpo
	rumo = corpo.rotation.y
	for i in 2:
		for membro in [bracos[i], pernas[i]]:
			var braco: bool = membro == bracos[i]
			var pata: Vector3 = membro.get_child(1).position
			var meio := Vector3(pata.x * 0.35, pata.y * 0.51, -0.07 if braco else 0.09)
			var cadeia := Cadeia.new(membro, [Vector3.ZERO, meio, pata])
			cadeia.preparar_membro(membro, braco)
			if braco:
				cotovelos.append(cadeia)
			else:
				joelhos.append(cadeia)
		ombros.append(bracos[i].position)
		quadril.append(pernas[i].position)
	for no in cabeca.get_children():
		if no is Node3D and not no is MeshInstance3D and no.position.y > 0.5:
			orelhas.append(no)
			# Todas as camadas, inclusive o forro e os pelos, dobram juntas.
			var orelha := Cadeia.new(no, [Vector3.ZERO, Vector3.UP * 0.32, Vector3.UP * 0.78])
			auriculares.append(orelha)
			for parte in no.get_children():
				if parte is MeshInstance3D:
					var dados: Array = parte.mesh.surface_get_arrays(0)
					var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
					for k in pontos.size():
						var raiz := 1.0 - smoothstep(-0.12, 0.45, pontos[k].y)
						pontos[k].x -= signf(no.position.x) * 0.13 * raiz
						pontos[k].y -= 0.21 * raiz
						if parte.get_index() >= 2:
							# Recuar o forro na base para a pelagem cobrir a junção.
							pontos[k].z -= 0.17 * raiz
						pontos[k].z *= 1.0 + 0.21 * raiz
					dados[Mesh.ARRAY_VERTEX] = pontos
					orelha.vincular(parte, dados)
			orelha.pelagem(no.get_child(0), true)
	coluna = Cadeia.new(tronco, [Vector3.UP * 1.25, Vector3.UP * 2.17, Vector3.UP * 2.9])
	for parte in tronco.get_children():
		if parte is MeshInstance3D:
			coluna.vincular(parte)
	ponta = cauda.get_child(1)
	repouso_ponta = ponta.transform
	rabo = Cadeia.new(cauda, [Vector3.ZERO, Vector3(-0.16,-0.21,-0.51),
		Vector3(-0.53,-0.31,-0.95), Vector3(-0.96,-0.1,-1.29),
		Vector3(-1.29,0.36,-1.47), Vector3(-1.53,0.84,-1.48),
		Vector3(-1.78,1.28,-1.30), Vector3(-1.95,1.42,-1.13), Vector3(-2.06,1.48,-1.02)])
	# O GLB já traz uma curva permanente à esquerda. Alinhar cada
	# tangente de repouso ao plano vertical sem mudar os comprimentos.
	for i in rabo.curva.size() - 1:
		var eixo := rabo.curva[i].direction_to(rabo.curva[i+1])
		var plano := Vector3(0, eixo.y, -Vector2(eixo.x, eixo.z).length())
		correcoes.append(Quaternion(eixo, plano))
	correcoes.append(correcoes.back())
	rabo.vincular(cauda.get_child(0))
	Cadeia.texturizar(ponta, cauda.get_child(0).mesh.surface_get_material(0).albedo_texture)
	atraso.resize(rabo.curva.size())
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
	var torcao := passo * (1.0 - levantar)
	coluna.ossos.set_bone_pose_rotation(0, Quaternion(Vector3.UP, -0.10 * torcao))
	coluna.ossos.set_bone_pose_rotation(1, Quaternion.from_euler(Vector3(0.07 * passada + respirar * 0.02, 0.15 * torcao, 0)))
	coluna.ossos.set_bone_pose_rotation(2, Quaternion(Vector3.UP, 0.09 * torcao))
	coluna.ossos.set_bone_pose_scale(1, Vector3(1.0 + 0.016 * respirar, 1, 1.0 + 0.03 * respirar))
	var peito := coluna.deformacao(2)
	cabeca.position = peito * pescoco
	animar_cauda(dt, feliz, susto)
	for i in orelhas.size():
		var lado := signf(orelhas[i].position.x)
		var pulso := pow(maxf(0.0, sin(tempo * (1.5 + lado * 0.21) + lado)), 24)
		var escuta := maxf(0, lado * olhar.y)
		var dobra := Quaternion.from_euler(Vector3(-0.42 * susto + 0.12 * escuta, -lado * escuta * 0.3, -lado * (0.23 * pulso + 0.35 * susto)))
		var rig := auriculares[i].ossos
		rig.set_bone_pose_rotation(1, dobra)
		rig.set_bone_pose_rotation(2, Quaternion(Vector3.FORWARD, lado * (0.15 * pulso + 0.16 * susto)))
	cabeca.rotation.x = olhar.x + respirar * 0.05 + susto * 0.4 + mastigar * 0.3 + feliz * sin(progresso * TAU * 3) * 0.32
	cabeca.rotation.y = olhar.y + sin(tempo * 1.6) * 0.1 + susto * sin(progresso * TAU * 3) * 0.48
	boca.scale.y = 1.0 + feliz + mastigar * 1.5 - susto * 0.4
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		pernas[i].position = coluna.deformacao(0) * quadril[i]
		bracos[i].position = peito * ombros[i]
		pernas[i].rotation.x = lado * passo
		var flexao := maxf(0, -lado * cos(fase)) * passada
		joelhos[i].dobrar(0.78 * flexao, -lado * passo - 0.55 * flexao)
		var dobra := (0.18 + 0.34 * maxf(0, lado * passo) + 0.08 * respirar) * (1.0 - levantar)
		cotovelos[i].dobrar(-dobra, 0.4 * dobra)
		var balanco := -lado * passo + respirar * 0.07 - salto * 2.3 - susto * 0.7
		bracos[i].rotation = Vector3(lerpf(balanco, -2.65, levantar), 0, lado * (0.16 + feliz * 0.45))

# Cada junta recebe o giro filtrado da anterior. A onda se propaga até
# a ponta mesmo quando o corpo já parou de virar.
func animar_cauda(dt: float, feliz: float, susto: float) -> void:
	var atual: float = modelo.rotation.y
	var giro := angle_difference(rumo, atual)
	rumo = atual
	impulso = clampf(impulso * exp(-5 * dt) - giro, -0.9, 0.9)
	var onda := sin(tempo * 2.5) * 0.98 + feliz * sin(tempo * 10) * 0.36
	var anterior := clampf(impulso + onda, -1.28, 1.28)
	var pai := Quaternion.IDENTITY
	for i in atraso.size():
		var u := float(i) / (atraso.size()-1)
		atraso[i] = lerpf(atraso[i], anterior, 1.0 - exp(-16 * dt))
		anterior = atraso[i]
		var flexao := 0.16 * sin(tempo * 5 - u * 3) + susto * 0.24 + smoothstep(0.58, 1, u) * 0.85
		var giro_local := Quaternion(Vector3.UP, anterior) * Quaternion(Vector3.RIGHT, flexao)
		var absoluto: Quaternion = giro_local * correcoes[i]
		rabo.ossos.set_bone_pose_rotation(i, (pai.inverse() * absoluto).normalized())
		pai = absoluto
	ponta.transform = rabo.deformacao(atraso.size()-1) * repouso_ponta
