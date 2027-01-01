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
# Recanto (recanto.gd) e vida à toa (tutu_vida.gd): pose pedida, a que está na tela e quanto dela já entrou (0 em pé, 1
# inteira). `seguinte`: a pedida com ele ainda em outra, que entra depois de ele ficar em pé.
var pose := ""
var seguinte := ""
var mostrada := ""
var peso := 0.0
var na_pose := 0.0
var olhos: Array[Node3D]
var giro_da_cauda: Array[Quaternion] = []
# Só ajudando (tutu_humor.gd): quanto ele mostra de cansaço e de irritação, e se parou pra tomar fôlego.
var cansaco := 0.0
var irritacao := 0.0
var ofegando := 0.0
var sente := [0.0, 0.0, false]
# Quanto da pata da frente está erguida com alguma coisa nela (tutu_coco.gd).
var segura := false
var na_mao := 0.0
# Onde fica o meio do brinquedo na boca, no espaço da cabeça.
const NA_BOCA := {novelo = Vector3(0, -0.86, 1.32), peixe = Vector3(0, -0.56, 1.34)}
const DEITADO := ["dormir", "cochilar", "deitar"]
const TEMPO_DA_POSE := 0.9
const FENO := 0.14

func _init(corpo: Node3D) -> void:
	tronco = corpo.find_child("Tronco", true, false)
	cabeca = tronco.get_node("Cabeca")
	boca = cabeca.get_node("Boca")
	cauda = tronco.get_node("Cauda")
	pernas = [tronco.get_node("PernaE"), tronco.get_node("PernaD")]
	bracos = [tronco.get_node("BracoE"), tronco.get_node("BracoD")]
	pescoco = cabeca.position
	olhos = [cabeca.get_node("Node7"), cabeca.get_node("Node8")]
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

const DURA_DO_GESTO := {comer = 1.4, lancar = 0.6}
func reagir(acao: String) -> void:
	# O gesto começa em pé, inclusive se a pose anterior ainda estava saindo.
	# Se o serviço continua (carinho na ceifa, por exemplo), retoma a pose depois.
	peso = 0.0
	na_pose = 0.0
	gesto = acao
	restante = DURA_DO_GESTO.get(acao, 1.8)

func sentir(cansado: float, irritado: float, sem_folego: bool) -> void:
	sente = [cansado, irritado, sem_folego]

func posar(nova: String, ja := false) -> void:
	seguinte = ""
	if not ja and nova != "" and nova != mostrada and peso > 0.0:
		seguinte = nova
		pose = ""
		return
	pose = nova
	if nova != "":
		if mostrada != nova:
			peso = 0.0
			na_pose = 0.0
		mostrada = nova
	if ja:
		peso = 1.0 if nova != "" else 0.0

func deitado() -> bool:
	return peso > 0.4 and mostrada in DEITADO

# Onde fica o que ele leva: a árvore e a pessoa na frente das patas; a carga de pedra, madeira ou trigo em cima da cabeça.
func apoio(na_cabeca := false) -> Vector3:
	return tronco.transform * (Vector3(0, 5.15, 0.5) if na_cabeca else Vector3(0, 4.2, 1.55))

# A palma da pata direita, no mundo.
func pata() -> Vector3:
	return bracos[1].get_child(1).global_position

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
	cansaco = move_toward(cansaco, sente[0], dt * 0.8)
	irritacao = move_toward(irritacao, sente[1], dt * 0.8)
	ofegando = move_toward(ofegando, 1.0 if sente[2] else 0.0, dt * 3.0)
	passada = move_toward(passada, (0.78 if correr else 0.5 - 0.16 * cansaco) if velocidade > 0 else 0.0, dt * 5)
	levantar = move_toward(levantar, 1.0 if carregando else 0.0, dt * 6)
	var passo := sin(fase) * passada
	var respirar := lerpf(sin(tempo * 2.6), 2.6 * sin(tempo * 9.0), ofegando)
	restante = maxf(0, restante - dt)
	if restante == 0:
		gesto = ""
	var progresso: float = 1.0 - restante / DURA_DO_GESTO.get(gesto, 1.8)
	var intensidade := sin(PI * progresso)
	var feliz := intensidade if gesto == "carinho" else 0.0
	var susto := intensidade if gesto == "tapa" else 0.0
	var mastigar := intensidade * absf(sin(progresso * TAU * 3)) if gesto == "comer" else 0.0
	var lance := intensidade if gesto == "lancar" else 0.0
	var salto := absf(sin(progresso * TAU)) * (0.85 if gesto == "comer" else 0.65 * feliz)

	# A pose em pé escreve cada peça inteira, todo quadro. As do recanto giram as mesmas peças em todos os eixos: um eixo
	# que ficasse de fora aqui guardaria o giro do sono depois de ele levantar.
	tronco.position = Vector3(0, 0.04 + 0.21 * absf(passo) + salto, 0)
	# Cansado ele anda caído pra frente; jogando longe, o corpo vai junto.
	tronco.rotation = Vector3(0.13 * cansaco + 0.10 * ofegando + 0.34 * lance, 0, passo * 0.075)
	tronco.scale = Vector3(1, 1.0 + respirar * 0.012 - susto * 0.23, 1)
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
	cabeca.rotation = Vector3(
		olhar.x + respirar * 0.05 + susto * 0.4 + mastigar * 0.3 + feliz * sin(progresso * TAU * 3) * 0.32,
		olhar.y + sin(tempo * 1.6) * 0.1 + susto * sin(progresso * TAU * 3) * 0.48, 0)
	cabeca.rotation.x += 0.30 * cansaco + 0.12 * irritacao
	boca.scale.y = 1.0 + feliz + mastigar * 1.5 - susto * 0.4 + ofegando * (0.9 + 0.5 * sin(tempo * 9.0))
	if irritacao > 0.0:
		# Balança a cabeça, contrariado.
		cabeca.rotation.y += irritacao * 0.16 * sin(tempo * 5.2) * maxf(0.0, sin(tempo * 0.9))
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		pernas[i].position = coluna.deformacao(0) * quadril[i]
		bracos[i].position = peito * ombros[i]
		pernas[i].rotation = Vector3(lado * passo, 0, 0)
		var flexao := maxf(0, -lado * cos(fase)) * passada
		joelhos[i].dobrar(0.78 * flexao, -lado * passo - 0.55 * flexao)
		var dobra := (0.18 + 0.34 * maxf(0, lado * passo) + 0.08 * respirar) * (1.0 - levantar)
		cotovelos[i].dobrar(-dobra, 0.4 * dobra)
		var balanco := -lado * passo + respirar * 0.07 - salto * 2.3 - susto * 0.7
		bracos[i].rotation = Vector3(lerpf(balanco, -2.65, levantar), 0, lado * (0.16 + feliz * 0.45))
	na_mao = move_toward(na_mao, 1.0 if segura else 0.0, dt * 5.0)
	if na_mao > 0.0:
		# Lançando, a pata vai lá atrás e volta.
		bracos[1].rotation = bracos[1].rotation.lerp(Vector3(-1.30 - 0.9 * lance, 0, 0.10), na_mao)
		cotovelos[1].dobrar(-0.25 * na_mao, 0.2 * na_mao)
	if cansaco > 0.0:
		baixar_orelhas(cansaco)
		arrastar_cauda(cansaco)
	if irritacao > 0.0:
		orelhas_pra_tras(irritacao)
		chicotear(irritacao)
	atualizar_pose(dt)

# --- Poses do recanto e da vida à toa ------------------------------------------------------------------------------
# Rodam por cima da pose em pé, já calculada neste passo: cada peça vai dela até a pose por `peso`.

func atualizar_pose(dt: float) -> void:
	peso = move_toward(peso, 1.0 if pose != "" and gesto == "" else 0.0, dt / TEMPO_DA_POSE)
	if peso <= 0.0:
		if mostrada != "":
			mostrada = ""
			for olho in olhos:
				olho.scale = Vector3.ONE
				olho.visible = true
			for risco in riscos:
				risco.visible = false
		if seguinte != "":
			posar(seguinte)
		return
	na_pose += dt
	mostrada = pose if pose != "" else mostrada
	var k := smoothstep(0.0, 1.0, peso)
	match mostrada:
		"dormir", "cochilar":
			enrolar(k, FENO)
		"deitar":
			enrolar(k, 0.0)
		"sentar":
			sentar(k)
		"lamber":
			lamber(k)
		"triste":
			sentar(k, 1.0)
		"espreguicar":
			espreguicar(k)
		"cheirar":
			cheirar(k)
		"brincar":
			brincar(k)
		"construir":
			construir(k)
		"arranhar":
			arranhar(k)
		"novelo":
			empurrar_novelo(k)
		"peixe":
			cacar_peixe(k)
		"afagar":
			afagar(k)
		"bocejar":
			bocejar(k)
		"emburrar":
			emburrar(k)
		"fazer_coco":
			fazer_coco(k)
		"cavar":
			cavar(k)
		"careta":
			careta(k)
		"chamar_chuva":
			chamar_chuva(k)

static func eixos(cima: Vector3, frente: Vector3) -> Basis:
	var y := cima.normalized()
	var x := y.cross(frente).normalized()
	return Basis(x, y, x.cross(y))

func levar(no: Node3D, giro: Basis, onde: Vector3, k: float) -> void:
	var escala := no.scale
	no.basis = Basis(no.basis.get_rotation_quaternion().slerp(giro.get_rotation_quaternion(), k)).scaled_local(escala)
	no.position = no.position.lerp(onde, k)

func dobrar_coluna(a: Vector3, b: Vector3, c: Vector3, k: float) -> void:
	var alvos := [a, b, c]
	for i in 3:
		coluna.ossos.set_bone_pose_rotation(i, coluna.ossos.get_bone_pose_rotation(i).slerp(Quaternion.from_euler(alvos[i]), k))

# Ombros, coxas e cabeça voltam pro lugar deles na coluna já dobrada. A cabeça olha pra `rosto` (no espaço do corpo).
# `ombros_em`: ombros fora da coluna, no espaço do corpo (deitado, as patas saem por baixo do queixo).
func prender(k: float, rosto: Basis, cabeca_em: Vector3, membros: Array, ombros_em := []) -> void:
	var peito := coluna.deformacao(2)
	levar(cabeca, tronco.basis.orthonormalized().inverse() * rosto, tronco.transform.affine_inverse() * cabeca_em, k)
	for i in 2:
		pernas[i].position = coluna.deformacao(0) * quadril[i]
		bracos[i].position = peito * ombros[i]
		if not ombros_em.is_empty():
			bracos[i].position = bracos[i].position.lerp(tronco.transform.affine_inverse() * ombros_em[i], k)
		for par in [[bracos[i], membros[i]], [pernas[i], membros[2 + i]]]:
			var alvo: Quaternion = Quaternion.from_euler(par[1][0]) if par[1][0] is Vector3 else (par[1][0] as Basis).get_rotation_quaternion()
			par[0].quaternion = par[0].quaternion.slerp(alvo, k)
		cotovelos[i].dobrar(lerp_angle(angulo_de(cotovelos[i], 1), membros[i][1], k), lerp_angle(angulo_de(cotovelos[i], 2), membros[i][2], k))
		joelhos[i].dobrar(lerp_angle(angulo_de(joelhos[i], 1), membros[2 + i][1], k), lerp_angle(angulo_de(joelhos[i], 2), membros[2 + i][2], k))

static func angulo_de(cadeia: Cadeia, osso: int) -> float:
	return cadeia.ossos.get_bone_pose_rotation(osso).get_euler().x

# De olho fechado só fica um risco curvo, com três cílios.
func fechar_olhos(k: float) -> void:
	if riscos.is_empty():
		for olho in olhos:
			var risco := MeshInstance3D.new()
			risco.name = "OlhoFechado"
			risco.mesh = risco_do_olho()
			risco.position = olho.position + Vector3(0, -0.02, RISCO_NA_FRENTE)
			risco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cabeca.add_child(risco)
			riscos.append(risco)
	for i in 2:
		olhos[i].scale = Vector3(1.0, lerpf(1.0, 0.12, minf(k * 1.4, 1.0)), 1.0)
		olhos[i].visible = k < 0.7
		riscos[i].visible = k >= 0.7

const RISCO_NA_FRENTE := 0.10
var riscos: Array[MeshInstance3D] = []

static func risco_do_olho() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 10
	var pontos := []
	for i in n + 1:
		var t := lerpf(-1.0, 1.0, float(i) / n)
		pontos.append([Vector3(t * 0.27, 0.11 * t * t - 0.08, -0.09 * t * t), 0.030 * (1.0 - 0.55 * t * t)])
	for i in n:
		var a: Vector3 = pontos[i][0]
		var b: Vector3 = pontos[i + 1][0]
		var ga := Vector3.UP * float(pontos[i][1])
		var gb := Vector3.UP * float(pontos[i + 1][1])
		for v in [a - ga, a + ga, b + gb, a - ga, b + gb, b - gb]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(v)
	var tinta := StandardMaterial3D.new()
	tinta.albedo_color = Color("3a1d12")
	tinta.roughness = 1.0
	tinta.cull_mode = BaseMaterial3D.CULL_DISABLED
	var m := st.commit()
	m.surface_set_material(0, tinta)
	return m

# Cauda por uma lista de direções no espaço do corpo, da raiz à ponta.
func curvar_cauda(k: float, direcoes: Array) -> void:
	var volta := tronco.basis.orthonormalized().inverse()
	var pai := Quaternion.IDENTITY
	var pai_novo := Quaternion.IDENTITY
	for i in atraso.size():
		var absoluto := pai * rabo.ossos.get_bone_pose_rotation(i)
		pai = absoluto
		var j := mini(i, rabo.curva.size() - 2)
		var u := float(i) / (atraso.size() - 1) * (direcoes.size() - 1)
		var d: Vector3 = direcoes[int(u)].lerp(direcoes[mini(int(u) + 1, direcoes.size() - 1)], u - int(u))
		var alvo := Quaternion(rabo.curva[j].direction_to(rabo.curva[j + 1]), (volta * d).normalized())
		var novo := absoluto.slerp(alvo, k)
		rabo.ossos.set_bone_pose_rotation(i, (pai_novo.inverse() * novo).normalized())
		pai_novo = novo
	ponta.transform = rabo.deformacao(atraso.size() - 1) * repouso_ponta

# Dormindo enrolado, no feno ou no chão (`alto`): deitado de lado, com a barriga pra frente, a cabeça nas patas e a cauda em volta.
func enrolar(k: float, alto: float) -> void:
	var sono := 0.5 + 0.5 * sin(na_pose * 1.35)
	levar(tronco, eixos(Vector3(-0.96, 0.06, -0.20), Vector3(-0.15, -0.74, 0.62)), Vector3(3.05, alto + 1.02, -0.72), k)
	dobrar_coluna(Vector3(0.10, 0, 0.12), Vector3(0.42, 0, 0.42), Vector3(0.40, 0, 0.40), k)
	coluna.ossos.set_bone_pose_scale(1, Vector3(1.0 + 0.03 * sono, 1, 1.0 + 0.05 * sono))
	prender(k, eixos(Vector3(0.20, 1, -0.10), Vector3(0.10, -0.14, 1)), Vector3(-0.62, alto + 1.42 + 0.03 * sono, 0.52),
		[[para(Vector3(0.10, -0.10, 1)), 0.0, 0.0], [para(Vector3(-0.12, -0.10, 1)), 0.0, 0.0], [para(Vector3(-1, -0.25, 0.75)), 0.0, 0.0], [para(Vector3(-1, -0.35, 0.55)), 0.0, 0.0]],
		[Vector3(-1.05, alto + 0.50, 0.30), Vector3(-0.15, alto + 0.50, 0.38)])
	fechar_olhos(k)
	curvar_cauda(k, [Vector3(0.6, -0.8, 0.4), Vector3(0.3, -0.35, 1), Vector3(-0.35, 0.0, 1), Vector3(-0.9, 0.02, 0.6), Vector3(-1, 0.02, 0.1), Vector3(-1, 0.04, -0.15)])

# Giro do braço ou da perna (que em repouso aponta pra baixo) pra apontar nessa direção do espaço do corpo, com o
# dorso da pata pra cima.
func para(direcao: Vector3, dorso := Vector3.UP) -> Basis:
	return tronco.basis.orthonormalized().inverse() * eixos(-direcao, dorso)

# Em pé, de frente pro arranhador: as patas sobem juntas da corda e descem uma de cada vez, com o corpo indo junto.
func arranhar(k: float) -> void:
	var t := na_pose * 7.5
	tronco.rotation.x = 0.10 * k
	tronco.rotation.z = lerpf(tronco.rotation.z, 0.06 * sin(t), k)
	tronco.rotation.y = lerpf(0.0, 0.10 * sin(t), k)
	tronco.position.y += 0.06 * k * absf(cos(t))
	cabeca.rotation.x = lerpf(cabeca.rotation.x, 0.16 + 0.05 * sin(t * 2.0), k)
	cabeca.rotation.y = lerpf(cabeca.rotation.y, 0.12 * sin(t), k)
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var desce := 0.5 + 0.5 * sin(t + (0.0 if i == 0 else PI))
		bracos[i].rotation = bracos[i].rotation.lerp(Vector3(lerpf(-1.42, -0.62, desce), 0, -lado * 0.42), k)
		cotovelos[i].dobrar(-0.25 * k * desce, 0.35 * k)
	erguer_cauda(k)

# Erguendo a casa: em pé, uma pata desce batendo enquanto a outra sobe, com um pulinho em cada batida.
func construir(k: float) -> void:
	var t := na_pose * 10.0
	tronco.rotation.x = 0.16 * k
	tronco.rotation.y = lerpf(0.0, 0.22 * sin(t), k)
	tronco.rotation.z = lerpf(tronco.rotation.z, 0.08 * sin(t), k)
	tronco.position.y += 0.22 * k * absf(cos(t))
	cabeca.rotation.x = lerpf(cabeca.rotation.x, 0.24 + 0.08 * sin(t * 2.0), k)
	cabeca.rotation.y = lerpf(cabeca.rotation.y, 0.0, k)
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var desce := smoothstep(0.25, 0.85, 0.5 + 0.5 * sin(t + (0.0 if i == 0 else PI)))
		bracos[i].rotation = bracos[i].rotation.lerp(Vector3(lerpf(-2.55, -0.95, desce), 0, -lado * 0.30), k)
		cotovelos[i].dobrar(-0.55 * k * (1.0 - desce), 0.35 * k)
	erguer_cauda(k)

func erguer_cauda(k: float) -> void:
	var onda := sin(na_pose * 3.1)
	curvar_cauda(k * 0.85, [Vector3(0, -0.2, -1), Vector3(0.1 * onda, 0.3, -1), Vector3(0.25 * onda, 1, -0.6), Vector3(0.4 * onda, 1, -0.1), Vector3(0.7 * onda, 1, 0.3), Vector3(0.9 * onda, 0.6, 0.6)])

# Agachado na frente, com o traseiro pra cima. `sobe` tira ele do chão no bote; `patas` diz pra onde cada braço vai.
func agachar(k: float, sobe: float, patas: Array, rosto: Vector3) -> void:
	var cima := Vector3(0, 0.62, 0.80)
	var quadril_em := Vector3(0.10 * sin(na_pose * 5.0), 1.16 + sobe, -0.95)
	var giro := eixos(cima, Vector3(0, -0.80, 0.62))
	levar(tronco, giro, quadril_em - giro.y * 1.31, k)
	dobrar_coluna(Vector3.ZERO, Vector3(-0.10, 0, 0), Vector3(-0.10, 0, 0), k)
	var ombro := quadril_em + giro.y * 1.45
	prender(k, eixos(Vector3(0, 1, 0.12), rosto), ombro + Vector3(0, 0.95, 0.72),
		[[para(patas[0], Vector3.BACK), 0.0, 0.0], [para(patas[1], Vector3.BACK), 0.0, 0.0], [para(Vector3(-0.06, -1, 0.05 - sobe * 0.6), Vector3.BACK), 0.0, 0.0], [para(Vector3(0.06, -1, 0.05 - sobe * 0.6), Vector3.BACK), 0.0, 0.0]])
	erguer_cauda(k)

# De quatro ou sentado: a bacia em `bacia`, a coluna apontando pra `cima` e as quatro patas nas direções dadas.
func assentar(k: float, bacia: Vector3, cima: Vector3, cabeca_em: Vector3, rosto: Vector3, patas: Array) -> void:
	var giro := eixos(cima, Vector3(0, -cima.z, cima.y))
	levar(tronco, giro, bacia - giro.y * 1.31, k)
	dobrar_coluna(Vector3.ZERO, Vector3(-0.06, 0, 0), Vector3(-0.06, 0, 0), k)
	prender(k, eixos(Vector3(0, 1, 0.05), rosto), bacia + giro.y * 1.45 + cabeca_em, patas.map(func(p): return [para(p, Vector3.BACK if absf(p.y) > 0.6 else Vector3.UP), 0.0, 0.0]))

# Pra onde ele está olhando (olhar_para), como direção do rosto.
func rosto_do_olhar(baixo := 0.0) -> Vector3:
	return Vector3(tan(olhar.y), -tan(olhar.x) - baixo, 1)

const PERNAS_SENTADO := [Vector3(-0.55, -0.16, 1), Vector3(0.55, -0.16, 1)]
# Sentado de gato, com as patas da frente no chão. `triste`: orelhas caídas e cabeça baixa.
func sentar(k: float, triste := 0.0) -> void:
	var folego := 0.02 * sin(na_pose * 2.2)
	assentar(k, Vector3(0, 0.60, -0.55), Vector3(0, 0.88, 0.47), Vector3(0, 1.16 - 0.22 * triste + folego, 0.22 + 0.10 * triste), rosto_do_olhar(0.18 * triste),
		[Vector3(0.10, -1, 0.10), Vector3(-0.10, -1, 0.10)] + PERNAS_SENTADO)
	baixar_orelhas(k * triste)
	cauda_no_chao(k)

func baixar_orelhas(k: float) -> void:
	for i in orelhas.size():
		var lado := signf(orelhas[i].position.x)
		var rig := auriculares[i].ossos
		rig.set_bone_pose_rotation(1, rig.get_bone_pose_rotation(1).slerp(Quaternion.from_euler(Vector3(-0.30, 0, -lado * 0.85)), k))
		rig.set_bone_pose_rotation(2, rig.get_bone_pose_rotation(2).slerp(Quaternion(Vector3.FORWARD, lado * 0.45), k))

func orelhas_pra_tras(k: float) -> void:
	for i in orelhas.size():
		var lado := signf(orelhas[i].position.x)
		var rig := auriculares[i].ossos
		rig.set_bone_pose_rotation(1, rig.get_bone_pose_rotation(1).slerp(Quaternion.from_euler(Vector3(-0.95, 0, -lado * 0.42)), k))
		rig.set_bone_pose_rotation(2, rig.get_bone_pose_rotation(2).slerp(Quaternion(Vector3.FORWARD, lado * 0.10), k))

# Caída atrás dele, quase no chão.
func arrastar_cauda(k: float) -> void:
	var onda := 0.12 * sin(tempo * 1.4)
	curvar_cauda(k * 0.9, [Vector3(0, -0.8, -1), Vector3(onda, -0.75, -1), Vector3(onda, -0.15, -1), Vector3(2.0 * onda, 0.02, -1), Vector3(3.0 * onda, 0.05, -1), Vector3(3.0 * onda, 0.12, -1)])

# De um lado pro outro, depressa.
func chicotear(k: float) -> void:
	var vai := sin(tempo * 8.5)
	curvar_cauda(k * 0.9, [Vector3(0.1 * vai, -0.1, -1), Vector3(0.35 * vai, 0.1, -1), Vector3(0.8 * vai, 0.2, -1), Vector3(1.2 * vai, 0.25, -0.7), Vector3(1.4 * vai, 0.3, -0.4), Vector3(1.5 * vai, 0.4, -0.2)])

# Sentado, a cabeça sobe devagar com a boca bem aberta e desce.
func bocejar(k: float) -> void:
	var abre := sin(PI * clampf((na_pose - 0.5) / 2.1, 0.0, 1.0))
	assentar(k, Vector3(0, 0.60, -0.55), Vector3(0, 0.88, 0.47), Vector3(0, 1.08 + 0.12 * abre, 0.24), Vector3(0, -0.12 + 0.75 * abre, 1),
		[Vector3(0.10, -1, 0.10), Vector3(-0.10, -1, 0.10)] + PERNAS_SENTADO)
	boca.scale.y = lerpf(boca.scale.y, 1.0 + 3.2 * abre, k)
	baixar_orelhas(k * (0.5 + 0.4 * abre))
	cauda_no_chao(k)
	fechar_olhos(k * smoothstep(0.35, 0.7, abre))

# Sentado de costas pra mão (tutu_vida.gd vira ele), de cara fechada, com a cauda batendo no chão.
func emburrar(k: float) -> void:
	var bate := absf(sin(na_pose * 4.2))
	assentar(k, Vector3(0, 0.60, -0.55), Vector3(0, 0.92, 0.38), Vector3(0, 1.10, 0.20), Vector3(0.10 * sin(na_pose * 0.8), 0.14, 1),
		[Vector3(0.12, -1, 0.10), Vector3(-0.12, -1, 0.10)] + PERNAS_SENTADO)
	orelhas_pra_tras(k)
	boca.scale.y = lerpf(boca.scale.y, 0.55, k)
	curvar_cauda(k, [Vector3(0.1, -0.7, -1), Vector3(0.5, -0.1, -1), Vector3(1, 0.0, -0.5), Vector3(1, 0.05 + 0.5 * bate, 0.2), Vector3(0.9, 0.10 + 0.9 * bate, 0.5), Vector3(0.8, 0.15 + 1.1 * bate, 0.6)])

# Agachado de gato, tremendo de esforço, com a cauda pra cima e o olho apertado.
func fazer_coco(k: float) -> void:
	var forca := 0.5 - 0.5 * cos(na_pose * 3.6)
	assentar(k, Vector3(0.03 * sin(na_pose * 38.0) * forca, 0.86 - 0.10 * forca, -0.80), Vector3(0, 0.74, 0.67), Vector3(0, 1.02 - 0.10 * forca, 0.36), Vector3(0, 0.10 - 0.25 * forca, 1),
		[Vector3(0.05, -1, 0.14), Vector3(-0.05, -1, 0.14), Vector3(-0.42, -0.62, 0.75), Vector3(0.42, -0.62, 0.75)])
	orelhas_pra_tras(k * (0.3 + 0.5 * forca))
	erguer_cauda(k)
	fechar_olhos(k * smoothstep(0.35, 0.7, forca))

# As duas patas da frente jogando terra pra trás, depressa, uma de cada vez.
func cavar(k: float) -> void:
	var t := na_pose * 13.0
	var patas := []
	for i in 2:
		var puxa := 0.5 + 0.5 * sin(t + PI * i)
		patas.append(Vector3(0.10 if i == 0 else -0.10, -0.95 + 0.25 * sin(t + PI * i + 1.2), 0.85 - 0.75 * puxa))
	agachar(k, 0.0, patas, Vector3(0.10 * sin(t * 0.5), -0.70, 1))

# Sentado, balança a cabeça com a boca aberta e o olho fechado: que nojo.
func careta(k: float) -> void:
	var nojo := 1.0 - smoothstep(2.4, 3.2, na_pose)
	var treme := sin(na_pose * 15.0) * nojo * (0.5 + 0.5 * sin(na_pose * 2.2))
	assentar(k, Vector3(0, 0.60, -0.55), Vector3(0, 0.90, 0.42), Vector3(0.05 * treme, 1.04, 0.26), Vector3(0.42 * treme, -0.22 * nojo, 1),
		[Vector3(0.14, -1, 0.12), Vector3(-0.14, -1, 0.12)] + PERNAS_SENTADO)
	boca.scale.y = lerpf(boca.scale.y, 1.0 + 2.4 * nojo, k)
	orelhas_pra_tras(k * nojo)
	cauda_no_chao(k)
	fechar_olhos(k * nojo)

# Em pé, as duas patas pro céu, balançando, de cara pra cima.
func chamar_chuva(k: float) -> void:
	var t := na_pose * 5.0
	tronco.rotation.x = lerpf(tronco.rotation.x, -0.12, k)
	tronco.rotation.z = lerpf(tronco.rotation.z, 0.09 * sin(t), k)
	tronco.position.y += 0.12 * k * absf(sin(t))
	cabeca.rotation.x = lerpf(cabeca.rotation.x, -0.40, k)
	cabeca.rotation.y = lerpf(cabeca.rotation.y, 0.10 * sin(t), k)
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		bracos[i].rotation = bracos[i].rotation.lerp(Vector3(-2.70 + 0.14 * sin(t * 2.0), 0, lado * (0.42 + 0.16 * sin(t + i * PI))), k)
		cotovelos[i].dobrar(-0.20 * k, 0.25 * k)
	boca.scale.y = lerpf(boca.scale.y, 1.8, k)
	erguer_cauda(k)

# Carinho no brinquedo: deitado de bruços na frente dele, passa uma pata devagar e encosta a cara.
func afagar(k: float) -> void:
	var passa := 0.5 + 0.5 * sin(na_pose * 2.6)
	var encosta := smoothstep(0.2, 0.9, 0.5 + 0.5 * sin(na_pose * 0.9))
	agachar(k, 0.0, [Vector3(0.10, -0.80, 0.55), Vector3(-0.22 + 0.34 * passa, -0.62 + 0.12 * passa, 1.0)], Vector3(0.22 * encosta, -0.50 - 0.15 * encosta, 1))
	fechar_olhos(k * smoothstep(0.55, 0.9, encosta))

func cauda_no_chao(k: float) -> void:
	var onda := sin(na_pose * 1.7)
	curvar_cauda(k, [Vector3(0.1, -0.7, -1), Vector3(0.5, -0.1, -1), Vector3(1, 0.0, -0.5), Vector3(1, 0.02, 0.4), Vector3(0.6 + 0.2 * onda, 0.10, 1), Vector3(0.2 + 0.5 * onda, 0.45, 1)])

# Sentado, lambe uma pata: a cabeça vai até ela e volta.
func lamber(k: float) -> void:
	var passa := 0.5 + 0.5 * sin(na_pose * 6.0)
	assentar(k, Vector3(0, 0.60, -0.55), Vector3(0, 0.94, 0.34), Vector3(-0.10, 1.10 - 0.10 * passa, 0.26), Vector3(-0.34, -0.42 - 0.18 * passa, 1),
		[Vector3(0.22, 0.10 + 0.16 * passa, 1), Vector3(-0.12, -1, 0.16)] + PERNAS_SENTADO)
	boca.scale.y = lerpf(boca.scale.y, 1.0 + 0.7 * passa, k)
	cauda_no_chao(k)

# O alongamento de gato: patas lá na frente, peito no chão e traseiro pra cima.
func espreguicar(k: float) -> void:
	var estica := sin(PI * clampf(na_pose / 3.4, 0.0, 1.0))
	assentar(k, Vector3(0, 1.26, -1.05 - 0.15 * estica), Vector3(0, 0.12 - 0.16 * estica, 1), Vector3(0, 0.62, 0.62), Vector3(0, 0.10 + 0.25 * estica, 1),
		[Vector3(-0.12, -0.85, 1), Vector3(0.12, -0.85, 1), Vector3(-0.06, -1, 0.10), Vector3(0.06, -1, 0.10)])
	erguer_cauda(k)
	fechar_olhos(k * estica)

# De quatro, com o focinho perto do chão, indo de um lado pro outro.
func cheirar(k: float) -> void:
	var fareja := 0.05 * sin(na_pose * 16.0)
	assentar(k, Vector3(0, 1.26, -1.05), Vector3(0, 0.34, 0.94), Vector3(0.30 * sin(na_pose * 1.3), -0.06 + fareja, 0.98), Vector3(0.45 * sin(na_pose * 1.3), -0.55, 1),
		[Vector3(-0.05, -1, 0.15), Vector3(0.05, -1, 0.15), Vector3(-0.06, -1, 0.10), Vector3(0.06, -1, 0.10)])
	erguer_cauda(k)

# Convite pra brincar: peito baixo, traseiro balançando, e um pulinho de cada vez pra um lado.
const ENTRE_PULINHOS := 1.5
func brincar(k: float) -> void:
	var t := fmod(na_pose, ENTRE_PULINHOS) / ENTRE_PULINHOS
	var lado := 1.0 if int(na_pose / ENTRE_PULINHOS) % 2 == 0 else -1.0
	var pulo := sin(PI * clampf((t - 0.62) / 0.38, 0.0, 1.0))
	var rebola := sin(na_pose * 11.0) * (1.0 - pulo) * 0.16
	assentar(k, Vector3(rebola, 1.26 + 0.55 * pulo, -1.0), Vector3(0.10 * lado * pulo, 0.12 + 0.35 * pulo, 1), Vector3(0, 0.78, 0.60), Vector3(0.30 * lado * pulo, -0.05, 1),
		[Vector3(-0.30, -0.82 + 0.7 * pulo, 1), Vector3(0.30, -0.82 + 0.7 * pulo, 1), Vector3(-0.10, -1, 0.10 - 0.6 * pulo), Vector3(0.10, -1, 0.10 - 0.6 * pulo)])
	boca.scale.y = lerpf(boca.scale.y, 1.5, k)
	erguer_cauda(k)

# O novelo vai de uma pata pra outra. `batida()` é o mesmo relógio que move o novelo (brinquedo.gd).
func batida() -> float:
	return sin(na_pose * 3.4)

func empurrar_novelo(k: float) -> void:
	var b := batida()
	var patas := []
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var bate := smoothstep(0.35, 1.0, b * lado)
		patas.append(Vector3(lado * 0.10 + b * 0.25, -1.0 + 0.55 * bate, 0.30 + 0.75 * bate))
	agachar(k, 0.0, patas, Vector3(b * 0.45, -0.62, 1))

# Bote no peixe: junta, pula e cai com as duas patas nele, a cada 2,2 s.
const ENTRE_BOTES := 2.2
func bote() -> float:
	return fmod(na_pose, ENTRE_BOTES) / ENTRE_BOTES

func cacar_peixe(k: float) -> void:
	var t := bote()
	var pulo := sin(PI * clampf((t - 0.45) / 0.22, 0.0, 1.0))
	var crava := smoothstep(0.60, 0.68, t) * (1.0 - smoothstep(0.82, 1.0, t))
	var estica := maxf(pulo, crava)
	agachar(k, 0.75 * pulo, [Vector3(-0.05 + 0.10 * estica, -1.0 + 0.35 * pulo, 0.15 + 0.75 * estica), Vector3(0.05 - 0.10 * estica, -1.0 + 0.35 * pulo, 0.15 + 0.75 * estica)], Vector3(0.12 * sin(na_pose * 2.0) * (1.0 - estica), -0.55, 1))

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
