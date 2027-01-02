extends RefCounted

# R14 · Árvore com RigidBody3D só enquanto se move. Em pé (ou deitada e parada) ela é um nó comum,
# sem corpo físico, para dezenas de árvores brotando na chuva não pesarem. Ao ser arremessada, solta
# da mão ou do Tutu, ganha um corpo rígido com tronco (cápsula) e copa (esfera) que rola no morro,
# bate nas construções, pedras e outras árvores e tomba sozinha. Ao parar, o corpo some e a árvore
# fica exatamente onde ele deixou, sem ser acomodada.
#
# Varredura, rodada 5 (23 dez) · A pedra usa o mesmo corpo rígido, com a forma dela (casco), mais peso e a
# queda mais rápida de antes. O que é só dela: bater nos aldeões (bater_em_pessoas) e escorregar do telhado.
#
# A ilha é o único corpo estático do mundo (camada 2). Construções, pedras e árvores paradas entram
# como caixas provisórias (OBSTACULO) perto das árvores em movimento, refeitas a cada REFAZER s.

const CAMADA_ILHA := 2
const CAMADA_ARVORE := 8
const CAMADA_OBSTACULO := 16
const REFAZER := 0.3
const ALCANCE := 28.0
# Parada: devagar por PARADA_S seguidos (ou o motor pôs o corpo para dormir), depois de MINIMO_QUADROS.
const PARADA_S := 0.45
const MINIMO_QUADROS := 8
const PARADA_APOIADA := 1.5
const LENTO := 0.25
# Mais rápido que isto (m/s) foi jogada, não solta: assusta quem está perto (animo.gd).
const SUSTO := 10.0
const GIRO_LENTO := 0.35
# Espécies que já usam o corpo rígido (prova com uma espécie antes de ampliar).
const ESPECIES := ["arvore", "arvore_b", "pinheiro", "frutifera", "pedra"]
# Pedra: gravidade de 30 (a de sempre dela; a árvore cai a 9,8) e uma batida por aldeão a cada 0,4 s.
const GRAVIDADE_DA_PEDRA := 30.0
const INTERVALO_BATIDA := 0.4
# Folga da pedra encostada no Tutu, que bate na caixa dele.
const ENCOSTA := 0.25

var v
var corpos := {}
var giros_pendentes := {}
var obstaculos: StaticBody3D
var relogio_obstaculos := 0.0
var material := PhysicsMaterial.new()
var material_pedra := PhysicsMaterial.new()
static var cascos := {}

func _init(vila) -> void:
	v = vila
	material.friction = 0.9
	material.rough = true
	material.bounce = 0.12
	material_pedra.friction = 0.9
	material_pedra.bounce = 0.3

func usa_corpo(objeto: Node3D) -> bool:
	return objeto in v.rotinas.reservas and objeto.scene_file_path.get_file().get_basename() in ESPECIES

func ativar(arvore: Node3D, velocidade: Vector3) -> void:
	var caixa: AABB = v.caixas[arvore]
	var escala := arvore.scale
	var corpo := RigidBody3D.new()
	corpo.name = "CorpoDaArvore"
	corpo.collision_layer = CAMADA_ARVORE
	corpo.collision_mask = CAMADA_ILHA | CAMADA_ARVORE | CAMADA_OBSTACULO
	corpo.continuous_cd = true
	corpo.linear_damp = 0.05
	corpo.angular_damp = 0.6
	if e_pedra(arvore):
		formar_pedra(corpo, arvore)
	else:
		formar_arvore(corpo, caixa, escala)
	v.add_child(corpo)
	corpo.global_transform = Transform3D(arvore.global_transform.basis.orthonormalized(), arvore.global_position)
	corpo.linear_velocity = velocidade
	var giro = giros_pendentes.get(arvore)
	giros_pendentes.erase(arvore)
	if giro == null and e_pedra(arvore):
		# Já sai rolando para o lado em que foi jogada.
		giro = Vector3.UP.cross(velocidade).limit_length(20.0)
	elif giro == null:
		giro = Vector3.ZERO
		# Em pé: começa a tombar para o lado em que foi jogada (ou um lado qualquer, se só foi solta).
		if absf(corpo.global_basis.y.normalized().y) > 0.8:
			var lado := Vector3(velocidade.x, 0, velocidade.z)
			if lado.length_squared() < 0.01:
				lado = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
			giro = Vector3.UP.cross(lado.normalized()) * 0.9
	corpo.angular_velocity = giro
	corpos[arvore] = {corpo=corpo, escala=escala, quadros=0, devagar=0.0}
	relogio_obstaculos = 0.0
	refazer_obstaculos()

static func e_pedra(objeto: Node3D) -> bool:
	return objeto.scene_file_path.ends_with("/pedra.glb")

func formar_arvore(corpo: RigidBody3D, caixa: AABB, escala: Vector3) -> void:
	corpo.mass = 60.0
	corpo.physics_material_override = material
	var altura := caixa.end.y * escala.y
	# Muda recém-nascida tem corpo mínimo: menor que isso ela atravessava o chão.
	var raio_copa := maxf(0.25, minf(caixa.size.x, caixa.size.z) * 0.34 * escala.x)
	var centro_copa := maxf(raio_copa, altura - raio_copa * 1.05)
	var tronco := CapsuleShape3D.new()
	tronco.radius = maxf(0.12, 0.3 * escala.x)
	tronco.height = maxf(centro_copa, tronco.radius * 2.0 + 0.01)
	var forma_tronco := CollisionShape3D.new()
	forma_tronco.shape = tronco
	forma_tronco.position = Vector3.UP * tronco.height * 0.5
	corpo.add_child(forma_tronco)
	var copa := SphereShape3D.new()
	copa.radius = raio_copa
	var forma_copa := CollisionShape3D.new()
	forma_copa.shape = copa
	forma_copa.position = Vector3.UP * centro_copa
	corpo.add_child(forma_copa)
	# Peso no meio da altura: em pé, um empurrão pequeno já faz tombar.
	corpo.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	corpo.center_of_mass = Vector3.UP * altura * 0.5

# Uma vez por modelo, no carregamento (avora.preparar_ilha): são uns 60 ms.
static func preparar_cascos(pedra: Node3D) -> void:
	for parte: MeshInstance3D in pedra.find_children("*", "MeshInstance3D", true, false):
		if not cascos.has(parte.mesh):
			cascos[parte.mesh] = parte.mesh.create_convex_shape(true, true).points

func formar_pedra(corpo: RigidBody3D, pedra: Node3D) -> void:
	corpo.mass = 40.0 + 260.0 * v.mao.peso_da_pedra(pedra, v.caixas[pedra])
	corpo.physics_material_override = material_pedra
	corpo.gravity_scale = GRAVIDADE_DA_PEDRA / 9.8
	# Resistência ao rolar: solta numa encosta ela desce uns metros e para, em vez de ir até o mar.
	corpo.angular_damp = 1.5
	preparar_cascos(pedra)
	for parte: MeshInstance3D in pedra.find_children("*", "MeshInstance3D", true, false):
		var casco := ConvexPolygonShape3D.new()
		casco.points = Transform3D(Basis.from_scale(pedra.scale), Vector3.ZERO) * parte.transform * (cascos[parte.mesh] as PackedVector3Array)
		var forma := CollisionShape3D.new()
		forma.shape = casco
		corpo.add_child(forma)

# Devolve true quando a árvore saiu do voo (parou, foi entregue, comida ou caiu no mar).
func avancar(arvore: Node3D, dt: float) -> bool:
	var d: Dictionary = corpos[arvore]
	var corpo: RigidBody3D = d.corpo
	d.quadros += 1
	if e_pedra(arvore):
		bater_no_tutu(arvore, d)
		bater_em_pessoas(arvore, d)
		escorregar_do_telhado(arvore, corpo)
	arvore.global_transform = Transform3D(corpo.global_basis.orthonormalized() * Basis.from_scale(d.escala), corpo.global_position)
	v.voos[arvore] = corpo.linear_velocity
	var base := corpo.global_position
	var solo = v.solo_em(base)
	# Sem chão acima da água: some no mar, também na água rasa, onde o fundo a seguraria para sempre.
	if base.y < -3.0 or (solo == null and base.y < -0.5):
		encerrar(arvore)
		v.pousar(arvore, null, corpo.linear_velocity)
		return true
	# Começou dentro da caixa de um lote e foi empurrada para baixo do chão: volta para cima dele.
	if solo != null and corpo.global_position.y < solo.y - 1.0:
		corpo.global_position.y = solo.y + v.caixas[arvore].size.y * d.escala.y
		corpo.linear_velocity = Vector3.ZERO
		base = corpo.global_position
	var no_chao: bool = solo != null and base.y - solo.y < 2.5
	if no_chao and v.armazens.proximo(Vector2(base.x,base.z)):
		var vel := corpo.linear_velocity
		encerrar(arvore)
		v.pousar(arvore, solo, vel, false, true, true)
		return true
	# Baque de madeira ou de pedra em cada pancada forte (queda no chão, batida num obstáculo).
	var antes: Vector3 = d.get("vel", corpo.linear_velocity)
	if (antes - corpo.linear_velocity).length() > 5.0 and v.relogio_baque(arvore):
		v.som.tocar(v.baque_de(arvore))
	# Simulação (animo.gd): pedra ou árvore jogada com força perto de alguém. Uma vez por voo; soltar devagar não conta.
	if not d.has("assustou") and antes.length() >= SUSTO and (antes - corpo.linear_velocity).length() > 5.0 and not arvore.has_meta("do_tutu"):
		d.assustou = v.animo.assustar("pedra_perto", base)
	d.vel = corpo.linear_velocity
	var lento := corpo.linear_velocity.length() < LENTO and corpo.angular_velocity.length() < GIRO_LENTO
	d.devagar = d.devagar + dt if lento else 0.0
	# Apoiada acima do chão (base para fora de um barranco, sobre uma pedra ou outra árvore): parada
	# de verdade quando o motor a pôs para dormir ou ficou devagar por PARADA_APOIADA s.
	var parada: bool = corpo.sleeping or d.devagar >= PARADA_S
	if d.quadros >= MINIMO_QUADROS and parada and (no_chao or corpo.sleeping or d.devagar >= PARADA_APOIADA):
		encerrar(arvore)
		v.pousar(arvore, solo if solo != null or base.y <= 0.6 else base, Vector3.ZERO, false, true, true)
		return true
	return false

# Item 27: a pedra acerta o aldeão no corpo, de lado ou de cima; a força decide cambalear ou cair, e ela
# quica para o lado em vez de parar em cima dele. O aldeão não tem corpo físico, então o caminho do passo
# inteiro é conferido aqui (rápida, ela atravessaria entre um passo e outro).
func bater_em_pessoas(pedra: Node3D, d: Dictionary) -> void:
	var corpo: RigidBody3D = d.corpo
	var vel := corpo.linear_velocity
	var meio: Vector3 = pedra.basis * v.caixas[pedra].get_center()
	var antes := pedra.global_position + meio
	var agora: Vector3 = corpo.global_position + corpo.global_basis.orthonormalized() * (v.caixas[pedra].get_center() * d.escala)
	var raio: float = maxf(0.3, v.caixas[pedra].size.y * d.escala.y * 0.5)
	var batidas: Dictionary = pedra.get_meta("batidas", {})
	var alcance: float = raio + antes.distance_to(agora) + 1.0
	for m in v.rotinas.moradores:
		var pessoa: Node3D = m.corpo
		if absf(pessoa.position.x - agora.x) > alcance or absf(pessoa.position.z - agora.z) > alcance:
			continue
		if not pessoa.visible or pessoa == v.segurado or pessoa == v.tutu.carga:
			continue
		if v.tempo - float(batidas.get(pessoa.get_instance_id(), -INF)) < INTERVALO_BATIDA:
			continue
		var altura: float = v.caixas[pessoa].end.y * pessoa.scale.y
		var perto := Geometry3D.get_closest_point_to_segment(pessoa.position + Vector3.UP * minf(altura * 0.5, raio), antes, agora)
		var lado := Vector2(perto.x - pessoa.position.x, perto.z - pessoa.position.z)
		var pe := perto.y - raio - pessoa.position.y
		if pe > altura or pe < -2.0 * raio or lado.length() >= raio + 0.45 * v.Escala.ALDEAO:
			continue
		# A direção vem de onde a pedra estava no passo anterior. Colada no centro dele, contra a velocidade.
		lado = Vector2(antes.x - pessoa.position.x, antes.z - pessoa.position.z)
		if lado.length() < 0.15:
			var rumo := Vector2(vel.x, vel.z)
			lado = -rumo if rumo.length() > 0.3 else Vector2.RIGHT.rotated(randf() * TAU)
		var de_cima := -vel.y > Vector2(vel.x, vel.z).length()
		var normal := (Vector3(lado.x, 0, lado.y).normalized() + (Vector3.UP * 0.8 if de_cima else Vector3.ZERO)).normalized()
		# Força pela velocidade em direção a ele: pedra que só raspa ou já se afasta bate fraco.
		var contra := -vel.dot(normal)
		if contra <= 0:
			continue
		if v.impacto_de_pedra(m, normal * -contra, v.mao.peso_da_pedra(pedra, v.caixas[pedra]), pedra.has_meta("do_tutu")) == "queda":
			d.assustou = true # A pedrada já assustou.
		for id in batidas.keys():
			if v.tempo - batidas[id] >= INTERVALO_BATIDA:
				batidas.erase(id)
		batidas[pessoa.get_instance_id()] = v.tempo
		pedra.set_meta("batidas", batidas)
		corpo.global_position += antes - agora
		corpo.linear_velocity = vel.bounce(normal) * 0.43
		return

# O Tutu é um obstáculo de verdade: a pedra já bate e quica nele. Aqui só entra o dano, pela velocidade de antes da batida.
func bater_no_tutu(pedra: Node3D, d: Dictionary) -> void:
	var gato: Node3D = v.tutu.corpo
	if pedra.has_meta("do_tutu") or v.tempo - float(d.get("no_tutu", -INF)) < INTERVALO_BATIDA:
		return
	var corpo: RigidBody3D = d.corpo
	var meio: Vector3 = corpo.global_position + corpo.global_basis.orthonormalized() * (v.caixas[pedra].get_center() * d.escala)
	var raio: float = v.caixas[pedra].size.length() * 0.5 * d.escala.y
	var longe := Vector2(meio.x - gato.position.x, meio.z - gato.position.z)
	if longe.length() > v.tutu.RAIO + raio + ENCOSTA or meio.y - raio - gato.position.y > v.tutu.limites().end.y * gato.scale.y:
		return
	var vel: Vector3 = d.get("vel", corpo.linear_velocity)
	var rumo := Vector3(-longe.x, minf(0.0, gato.position.y - meio.y), -longe.y).normalized()
	var forca: float = v.mao.peso_da_pedra(pedra, v.caixas[pedra]) * vel.dot(rumo)
	if forca < v.FORCA_CAMBALEIO:
		return
	d.no_tutu = v.tempo
	v.tutu.reagir(false)
	v.vida.levar_pedra(v.tutu, forca)

# Item 19: em cima de prédio pronto ela escorrega para fora pelo lado mais perto.
func escorregar_do_telhado(pedra: Node3D, corpo: RigidBody3D) -> void:
	var baixo: Vector3 = corpo.global_position - Vector3.UP * (v.caixas[pedra].size.y * pedra.scale.y * 0.5 + 0.4)
	var telhado: Dictionary = v.dentro_de_predio(baixo)
	if not telhado.is_empty():
		corpo.apply_central_force(telhado.fora * GRAVIDADE_DA_PEDRA * corpo.mass * 1.1)

func encerrar(arvore: Node3D) -> void:
	var d: Dictionary = corpos[arvore]
	var corpo: RigidBody3D = d.corpo
	arvore.global_transform = Transform3D(corpo.global_basis.orthonormalized() * Basis.from_scale(d.escala), corpo.global_position)
	corpos.erase(arvore)
	v.voos.erase(arvore)
	corpo.queue_free()
	if corpos.is_empty():
		limpar_obstaculos()
	else:
		# Parada, ela já vale como obstáculo para as que ainda rolam.
		relogio_obstaculos = REFAZER

func giro_de(arvore: Node3D) -> Vector3:
	return corpos[arvore].corpo.angular_velocity if arvore in corpos else Vector3.ZERO

# A árvore saiu do voo por outro caminho (removida, pega de novo): o corpo vai junto.
func esquecer(arvore: Node3D) -> void:
	if arvore in corpos:
		corpos[arvore].corpo.queue_free()
		corpos.erase(arvore)
		if corpos.is_empty():
			limpar_obstaculos()

func atualizar(dt: float) -> void:
	for arvore in corpos.keys():
		if not is_instance_valid(arvore) or arvore not in v.voos:
			esquecer(arvore)
	if corpos.is_empty():
		return
	relogio_obstaculos += dt
	if relogio_obstaculos >= REFAZER:
		relogio_obstaculos = 0.0
		refazer_obstaculos()

func limpar_obstaculos() -> void:
	if obstaculos:
		obstaculos.queue_free()
		obstaculos = null
	formas.clear()

# Incremental: só cria, move ou tira as caixas que mudaram desde a última vez.
var formas := {}

# Altura de verdade do Tutu e da obra, até onde ela já subiu. O que não se sabe fica com 8 m.
func altura_em(lote: Rect2, chao: float) -> float:
	if v.indice_tutu >= 0 and v.indice_tutu < v.fixos.size() and lote == v.fixos[v.indice_tutu]:
		return maxf(0.5, v.tutu.corpo.to_global(v.tutu.limites().end).y - chao)
	for o in v.construcao.obras:
		if o.tipo != "Estrada" and o.lote == lote:
			var canteiro = o.get("canteiro")
			return clampf(canteiro.corte - chao, 0.5, 8.0) if is_instance_valid(canteiro) and is_finite(canteiro.corte) else 8.0
	return 8.0

func refazer_obstaculos() -> void:
	if obstaculos == null:
		obstaculos = StaticBody3D.new()
		obstaculos.name = "ObstaculosDasArvores"
		obstaculos.collision_layer = CAMADA_OBSTACULO
		obstaculos.collision_mask = 0
		v.add_child(obstaculos)
		formas.clear()
	var perto: Array[Vector2] = []
	for arvore in corpos:
		var p: Vector3 = corpos[arvore].corpo.global_position
		perto.append(Vector2(p.x, p.z))
	var alcance := func(q: Vector2) -> bool: return perto.any(func(c): return c.distance_to(q) < ALCANCE)
	var vistas := {}
	# Construções, poço, templo e o Tutu: caixas altas sobre o lote. O depósito fica aberto: árvore
	# que cai nele é entregue.
	var solidos: Dictionary = v.solidos_dos_lotes()
	for lote: Rect2 in v.fixos:
		if not lote.has_area() or not alcance.call(lote.get_center()) or v.armazens.proximo(lote.get_center(),0.8):
			continue
		# Prédio pronto: a caixa dele, girada e na altura do telhado (item 19).
		if solidos.has(lote):
			var s: Dictionary = solidos[lote]
			var pedacos: Array = s.get("partes", [s])
			for i in pedacos.size():
				var chave_predio := "predio %s %d" % [lote, i]
				vistas[chave_predio] = true
				caixa_estatica(chave_predio, Transform3D(pedacos[i].giro, pedacos[i].centro), pedacos[i].meia * 2.0)
			continue
		var centro := lote.get_center()
		var solo = v.solo_em(Vector3(centro.x, 0, centro.y))
		var y: float = solo.y if solo != null else 0.0
		var chave := "lote %s" % lote
		vistas[chave] = true
		# De 2 m abaixo do chão até o alto do que está ali.
		var alto := altura_em(lote, y)
		caixa_estatica(chave, Transform3D(Basis(), Vector3(centro.x, y + alto * 0.5 - 1.0, centro.y)), Vector3(lote.size.x, alto + 2.0, lote.size.y))
	# Pedras e árvores paradas. Das árvores, só o tronco: a copa deixa passar galhos.
	for objeto: Node3D in v.caixas:
		if objeto in corpos or objeto in v.voos or not objeto.visible or objeto == v.segurado or objeto == v.tutu.carga:
			continue
		if objeto.scene_file_path == v.ALDEAO.resource_path or not alcance.call(Vector2(objeto.position.x, objeto.position.z)):
			continue
		var caixa: AABB = v.caixas[objeto]
		var escala := objeto.scale
		var giro := objeto.basis.orthonormalized()
		var chave: int = objeto.get_instance_id()
		vistas[chave] = true
		if objeto in v.lenha.pilhas or objeto.scene_file_path.ends_with("/pedra.glb"):
			caixa_estatica(chave, Transform3D(giro, objeto.to_global(caixa.get_center())), caixa.size * escala * 0.8)
		else:
			var altura := caixa.end.y * escala.y * 0.6
			caixa_estatica(chave, Transform3D(giro, objeto.position + giro.y * altura * 0.5), Vector3(0.6 * escala.x, altura, 0.6 * escala.x))
	for chave in formas.keys():
		if not vistas.has(chave):
			formas[chave].queue_free()
			formas.erase(chave)

func caixa_estatica(chave: Variant, onde: Transform3D, tamanho: Vector3) -> void:
	tamanho = tamanho.max(Vector3.ONE * 0.1)
	var forma: CollisionShape3D = formas.get(chave)
	if forma == null:
		forma = CollisionShape3D.new()
		forma.shape = BoxShape3D.new()
		obstaculos.add_child(forma)
		formas[chave] = forma
	if not (forma.shape as BoxShape3D).size.is_equal_approx(tamanho):
		(forma.shape as BoxShape3D).size = tamanho
	if not forma.transform.is_equal_approx(onde):
		forma.transform = onde
