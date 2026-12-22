extends RefCounted

# R14 · Árvore com RigidBody3D só enquanto se move. Em pé (ou deitada e parada) ela é um nó comum,
# sem corpo físico, para dezenas de árvores brotando na chuva não pesarem. Ao ser arremessada, solta
# da mão ou do Tutu, ganha um corpo rígido com tronco (cápsula) e copa (esfera) que rola no morro,
# bate nas construções, pedras e outras árvores e tomba sozinha. Ao parar, o corpo some e a árvore
# fica exatamente onde ele deixou, sem ser acomodada.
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
const GIRO_LENTO := 0.35
# Espécies que já usam o corpo rígido (prova com uma espécie antes de ampliar).
const ESPECIES := ["arvore", "arvore_b", "pinheiro", "frutifera"]

var v
var corpos := {}
var giros_pendentes := {}
var obstaculos: StaticBody3D
var relogio_obstaculos := 0.0
var material := PhysicsMaterial.new()

func _init(vila) -> void:
	v = vila
	material.friction = 0.9
	material.rough = true
	material.bounce = 0.12

func usa_corpo(objeto: Node3D) -> bool:
	return objeto in v.rotinas.reservas and objeto.scene_file_path.get_file().get_basename() in ESPECIES

func ativar(arvore: Node3D, velocidade: Vector3) -> void:
	var caixa: AABB = v.caixas[arvore]
	var escala := arvore.scale
	var corpo := RigidBody3D.new()
	corpo.name = "CorpoDaArvore"
	corpo.collision_layer = CAMADA_ARVORE
	corpo.collision_mask = CAMADA_ILHA | CAMADA_ARVORE | CAMADA_OBSTACULO
	corpo.mass = 60.0
	corpo.physics_material_override = material
	corpo.continuous_cd = true
	corpo.linear_damp = 0.05
	corpo.angular_damp = 0.6
	var altura := caixa.end.y * escala.y
	var raio_copa := minf(caixa.size.x, caixa.size.z) * 0.34 * escala.x
	var centro_copa := maxf(raio_copa, altura - raio_copa * 1.05)
	var tronco := CapsuleShape3D.new()
	tronco.radius = 0.3 * escala.x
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
	v.add_child(corpo)
	corpo.global_transform = Transform3D(arvore.global_transform.basis.orthonormalized(), arvore.global_position)
	corpo.linear_velocity = velocidade
	var giro = giros_pendentes.get(arvore)
	giros_pendentes.erase(arvore)
	if giro == null:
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

# Devolve true quando a árvore saiu do voo (parou, foi entregue, comida ou caiu no mar).
func avancar(arvore: Node3D, dt: float) -> bool:
	var d: Dictionary = corpos[arvore]
	var corpo: RigidBody3D = d.corpo
	d.quadros += 1
	arvore.global_transform = Transform3D(corpo.global_basis.orthonormalized() * Basis.from_scale(d.escala), corpo.global_position)
	v.voos[arvore] = corpo.linear_velocity
	var base := corpo.global_position
	if base.y < -3.0:
		encerrar(arvore)
		v.pousar(arvore, null, corpo.linear_velocity)
		return true
	var solo = v.solo_em(base)
	var no_chao: bool = solo != null and base.y - solo.y < 2.5
	if no_chao and v.armazens.proximo(Vector2(base.x,base.z)):
		var vel := corpo.linear_velocity
		encerrar(arvore)
		v.pousar(arvore, solo, vel, false, true, true)
		return true
	# Baque de madeira em cada pancada forte (queda no chão, batida num obstáculo).
	var antes: Vector3 = d.get("vel", corpo.linear_velocity)
	if (antes - corpo.linear_velocity).length() > 5.0 and v.relogio_baque(arvore):
		v.som.tocar("baque_madeira")
	d.vel = corpo.linear_velocity
	var lento := corpo.linear_velocity.length() < LENTO and corpo.angular_velocity.length() < GIRO_LENTO
	d.devagar = d.devagar + dt if lento else 0.0
	# Apoiada acima do chão (base para fora de um barranco, sobre uma pedra ou outra árvore): parada
	# de verdade quando o motor a pôs para dormir ou ficou devagar por PARADA_APOIADA s.
	var parada: bool = corpo.sleeping or d.devagar >= PARADA_S
	if d.quadros >= MINIMO_QUADROS and parada and (no_chao or corpo.sleeping or d.devagar >= PARADA_APOIADA):
		encerrar(arvore)
		v.pousar(arvore, solo if solo != null else base, Vector3.ZERO, false, true, true)
		return true
	return false

func encerrar(arvore: Node3D) -> void:
	var d: Dictionary = corpos[arvore]
	var corpo: RigidBody3D = d.corpo
	arvore.global_transform = Transform3D(corpo.global_basis.orthonormalized() * Basis.from_scale(d.escala), corpo.global_position)
	corpos.erase(arvore)
	v.voos.erase(arvore)
	v.quedas.erase(arvore)
	corpo.queue_free()
	if corpos.is_empty():
		limpar_obstaculos()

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
			var chave_predio := "predio %s" % lote
			vistas[chave_predio] = true
			caixa_estatica(chave_predio, Transform3D(s.giro, s.centro), s.meia * 2.0)
			continue
		var centro := lote.get_center()
		var solo = v.solo_em(Vector3(centro.x, 0, centro.y))
		var y: float = solo.y if solo != null else 0.0
		var chave := "lote %s" % lote
		vistas[chave] = true
		caixa_estatica(chave, Transform3D(Basis(), Vector3(centro.x, y + 3.0, centro.y)), Vector3(lote.size.x, 10.0, lote.size.y))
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
