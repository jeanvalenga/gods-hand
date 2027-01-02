extends SkeletonModifier3D
const Escala = preload("res://escala.gd")
const Gestos = preload("res://gestos.gd")

# O Godot aplica esta camada depois do AnimationPlayer e restaura a pose
# original ao terminar o quadro. Não altera o corpo que segue o caminho.
var corpo: Node3D
var ossos: Skeleton3D
var fase: float
var cabeca: int
var peito: int
var bracos: Array[int]
var pernas: Array[int]
var pes: Array[int]
var olhar := Vector2.ZERO
var inclinacao := Vector2.ZERO
var normal := Vector3.UP
var alvo_normal := Vector3.UP
var amostra := 0.0
var rumo: float
var velocidade := 0.0
var oscilacao := 0.0
var folego := 0.0
var postura := 0.0
var livre := 0.0
var protege := 1.0
var giro_visual := 0.0
var eixos: Basis
var antecipacao := 0.0
# 4E: cansado, boceja de tempos em tempos, cada um na sua hora. De 0 a 1.
const ENTRE_BOCEJOS := 14.0
const BOCEJO := 2.8
var bocejo := 0.0
var fim_bocejo := -1.0
var manhecer_turno := -1
var cochilo := 0.0
# 4F: as costas curvas do idoso, com a cabeça levantada pra olhar em frente. O corpo dele está em corpos.gd.
const CURVA_DO_IDOSO := 0.3
var curva := 0.0
# Com medo (animo.gd), perto da mão: se encolhe pra longe dela, protege o corpo com os braços e treme. De 0 a 1.
const ENCOLHE := 0.3
const TREMOR := 0.035
var susto := 0.0
var da_mao := Vector2.ZERO
var tremor := 0.0
# Muito ferido (vida.gd), manca: curva o tronco, cai pro lado da perna ruim quando pisa nela, arrasta essa perna e segura a
# barriga com o braço do mesmo lado, se ele estiver livre. De 0 a 1. O passo mais lento é de rotinas.andar.
const CURVA_DO_MANCO := 0.16
const TOMBO_DO_MANCO := 0.2
var manca := 0.0
var perna_ruim := 1.0

func preparar(modelo: Node3D, variacao: float) -> void:
	corpo = modelo
	ossos = corpo.find_children("*", "Skeleton3D", true, false)[0]
	active = false
	ossos.add_child(self)
	cabeca = ossos.find_bone("Head")
	peito = ossos.find_bone("Torso")
	for lado in [".L", ".R"]:
		bracos.append(ossos.find_bone("UpperArm" + lado))
		pernas.append(ossos.find_bone("LowerLeg" + lado))
		pes.append(ossos.find_bone("Foot" + lado))
	fase = variacao * TAU
	amostra = variacao * 0.14
	postura = 0.035 * sin(fase)
	perna_ruim = 1.0 if variacao < 0.5 else -1.0
	eixos = (ossos.global_basis.inverse() * corpo.global_basis).orthonormalized()

func atualizar(vila, m, dt: float, tempo: float, distancia := -1.0) -> void:
	if distancia < 0:
		distancia = corpo.position.distance_squared_to(vila.camera.position)
	# Desempenho 3: a camada procedural vale até 32 m (antes 48 m), sumindo aos poucos dos 24 aos 32 m.
	var perto: bool = distancia < 32.0 * 32.0 and corpo.visible and m.estado not in ["suspenso", "caido", "em_casa"]
	if not perto:
		if m.sombra:
			Gestos.sombrear(m, false)
		if active:
			active = false
			influence = 0
			normal = Vector3.UP
			alvo_normal = Vector3.UP
			inclinacao = Vector2.ZERO
			olhar = Vector2.ZERO
		return
	if m.sombra != (distancia < Gestos.SOMBRA_ATE * Gestos.SOMBRA_ATE):
		Gestos.sombrear(m, not m.sombra)
	if not active:
		rumo = corpo.rotation.y
		velocidade = m.velocidade
		influence = 0
		active = true
	influence = minf(influence + dt * 5, 1.0 - smoothstep(24, 32, sqrt(distancia)))
	var giro := angle_difference(rumo, corpo.rotation.y) / dt
	var aceleracao: float = (m.velocidade - velocidade) / dt / Escala.ALDEAO
	rumo = corpo.rotation.y
	velocidade = m.velocidade
	var andar := clampf(velocidade / (1.7 * Escala.ALDEAO), 0, 1)
	var inclinar := Vector2(clampf(aceleracao * 0.009, -0.08, 0.12) + andar * 0.045, -clampf(giro * 0.024, -0.16, 0.16) * andar)
	inclinacao = inclinacao.lerp(inclinar, 1.0 - exp(-9 * dt))
	var destino := Vector2.ZERO
	var alvo: Vector3 = vila.mao.ponto if vila.mao.mao.visible else Vector3.INF
	if corpo.position.distance_squared_to(alvo) > 100:
		alvo = vila.tutu.corpo.position + Vector3.UP * (1.2 if vila.tutu.animacao.deitado() else 4.0)
	if corpo.position.distance_squared_to(alvo) < 100:
		var d: Vector3 = m.desvio.affine_inverse() * corpo.to_local(alvo) - Vector3.UP * 4.2
		if d.z > 0.1:
			destino = Vector2(clampf(-atan2(d.y, Vector2(d.x,d.z).length()), -0.35, 0.25), clampf(atan2(d.x,d.z), -0.58, 0.58))
	# R6: sem mão ou Tutu por perto, a cabeça antecipa a curva da rota.
	if destino == Vector2.ZERO and andar > 0.1:
		destino.y = clampf(m.antecipa * 0.6, -0.45, 0.45)
	olhar = olhar.lerp(destino, 1.0 - exp(-5 * dt))
	antecipacao = lerpf(antecipacao, clampf(m.antecipa, -0.6, 0.6) * andar, 1.0 - exp(-4 * dt))
	var hora := fposmod(tempo + fase * 9.0, ENTRE_BOCEJOS)
	var trabalhou: bool = manhecer_turno == vila.ciclo.dias and vila.ciclo.hora < vila.ciclo.AMANHECER
	if trabalhou and hora < BOCEJO and not m.dormindo:
		manhecer_turno = -1
		# Reutiliza o bocejo inteiro, mesmo quando já teve tempo de dormir.
		fim_bocejo = tempo + BOCEJO
	if tempo < fim_bocejo:
		hora = BOCEJO - (fim_bocejo - tempo)
	bocejo = smoothstep(0.0, 0.35, sin(PI * hora / BOCEJO)) if hora < BOCEJO and (m.vigor < 1.0 or tempo < fim_bocejo) and not m.dormindo else 0.0
	curva = CURVA_DO_IDOSO if m.idoso else 0.0
	manca = move_toward(manca, 1.0 if m.vital.manco and not m.dormindo else 0.0, dt * 2.0)
	cochilo = move_toward(cochilo, 1.0 if m.dormindo else 0.0, dt * 0.7)
	giro_visual = m.giro_visual
	susto = lerpf(susto, vila.animo.susto_em(corpo.position), 1.0 - exp(-7 * dt))
	if susto > 0.01 and vila.mao.mao.visible:
		var dela: Vector3 = vila.mao.lugar()
		var rumo_dela: Vector3 = corpo.to_local(Vector3(dela.x, corpo.position.y, dela.z))
		da_mao = da_mao.lerp(Vector2(rumo_dela.x, rumo_dela.z).normalized().rotated(giro_visual), 1.0 - exp(-6 * dt))
	tremor = TREMOR * susto * sin(tempo * 41.0 + fase * 3.0)
	folego = sin(tempo * (2.1 + postura * 5) + fase)
	livre = move_toward(livre, 0.0 if m.armado or m.carregando else 1.0, dt * 6)
	# O susto levanta os dois braços juntos, com a ferramenta neles; quem leva carga não larga dela.
	protege = move_toward(protege, 0.0 if m.carregando and not m.armado else 1.0, dt * 6)
	var player: AnimationPlayer = corpo.get_node("AnimationPlayer")
	oscilacao = 0
	if andar > 0 and player.is_playing() and player.current_animation_length > 0:
		oscilacao = andar * sin(TAU * player.current_animation_position / player.current_animation_length)
	# Uma amostra espaçada do chão local serve para orientar os dois pés.
	amostra -= dt
	if amostra <= 0:
		amostra = 0.14
		var p := corpo.global_position
		var raio := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p - Vector3.UP, 2)
		var hit := corpo.get_world_3d().direct_space_state.intersect_ray(raio)
		alvo_normal = hit.get("normal", Vector3.UP)
	normal = normal.lerp(alvo_normal, 1.0 - exp(-10 * dt))

func girar(id: int, ajuste: Basis) -> void:
	var pose := ossos.get_bone_global_pose(id)
	pose.basis = eixos * ajuste * eixos.transposed() * pose.basis
	ossos.set_bone_global_pose(id, pose)

func _process_modification_with_delta(_dt: float) -> void:
	# O tronco gira um pouco para o lado da curva que vem (R6).
	var encolhe := da_mao * ENCOLHE * susto * (0.5 + 0.5 * protege)
	# Só na hora em que o peso cai na perna ruim.
	var pisa := manca * maxf(0.0, -perna_ruim * oscilacao)
	girar(peito, Basis.from_euler(Vector3(inclinacao.x + curva + manca * CURVA_DO_MANCO + postura - 0.018 * folego - encolhe.y, oscilacao * 0.045 + antecipacao * 0.25 + tremor, inclinacao.y + encolhe.x + tremor - perna_ruim * TOMBO_DO_MANCO * pisa)))
	# 4E: no bocejo a cabeça vai pra trás e, de mãos vazias, os braços espreguiçam; dormindo sentado, ela pende.
	girar(cabeca, Basis.from_euler(Vector3(olhar.x - inclinacao.x * 0.6 - curva * 0.8 - manca * CURVA_DO_MANCO * 0.6 - 0.45 * bocejo + 0.55 * cochilo, olhar.y * (1.0 - cochilo), -inclinacao.y * 0.5)))
	var n := (corpo.global_basis.orthonormalized() * Basis(Vector3.UP, giro_visual)).transposed() * normal
	var declive := Basis.from_euler(Vector3(clampf(n.z,-0.32,0.32), 0, -clampf(n.x,-0.32,0.32)))
	for i in 2:
		var lado := 1.0 if i == 0 else -1.0
		var ruim := manca if lado == perna_ruim else 0.0
		girar(bracos[i], Basis.from_euler(Vector3(-0.55 * ruim * livre + livre * (lado * oscilacao * 0.07 + postura - 2.5 * bocejo) - 0.9 * susto * protege + tremor * (0.6 + 1.4 * protege), 0, lado * folego * 0.022 - lado * 0.35 * ruim * livre)))
		girar(pernas[i], Basis(Vector3.RIGHT, maxf(0, lado * oscilacao) * 0.06 + ruim * (0.12 + 0.28 * maxf(0.0, lado * oscilacao))))
		girar(pes[i], declive)
