extends RefCounted

# Pegar com a mão inteira (Jean, 30 dez): vale qualquer coisa de pegar que esteja, na tela, entre o começo da palma e a
# ponta dos dedos, em qualquer ângulo. Com duas ou mais, a mais central na mão; a árvore conta inteira, com a copa. O que
# está à vista ganha do que está atrás, e nada sai de trás de prédio ou de morro.
# A área é a da mão desenhada (mao.area_na_tela). Só entra o que dá pra pegar mesmo: longe demais ou pesado demais continua
# valendo só com o dedo em cima, pra dar o recado. Tutu, mural, Casa de Ofícios e trigo no ponto com o dedo em cima ficam
# com o clique deles; construção, ferramenta e milagre usam sempre o ponto exato do mouse.
const Ponteiro = preload("res://ponteiro.gd")
# O que já está aceso só perde o lugar se sair da mão por esta folga ou se outro ficar mais central por esta parte. Com o
# mouse e a câmera parados, só se sair: a mão respira e muda de pose, e sem isso ele piscaria.
const FOLGA := 1.1
const FICA := 0.8
# A caixa de clicar no aldeão é mais larga que ele; aqui vale o corpo.
const CORPO := 0.55
# A silhueta da árvore, do pé ao topo: [altura, raio], em partes da caixa dela.
const ARVORE := [[0.0, 0.08], [0.35, 0.36], [0.62, 0.5], [0.85, 0.36], [1.0, 0.1]]
# Nenhuma árvore passa disto (metros, do pé à ponta).
const MAIOR := 9.0

var v: Node3D
# O aceso está na mão, mas não debaixo da ponta do dedo: ela paira como está, em vez de encostar (mao.gd).
var fora_do_dedo := false
# Onde estavam o mouse e a câmera quando ele acendeu.
var _mouse := Vector2.INF
var _camera := Transform3D()

func _init(vila: Node3D) -> void:
	v = vila

# O que a mão livre pegaria agora, com o ponto do chão debaixo do mouse.
func mirar(chao: Vector3) -> Node3D:
	var exato: Node3D = v.escolher(chao)
	var achado := na_mao(chao)
	if achado == null or (achado != exato and so_o_dedo(chao)):
		achado = exato
	fora_do_dedo = achado != exato
	_mouse = v.cursor
	_camera = v.camera.global_transform
	return achado

# No clique vale o que já estava aceso. Se o mouse ou a câmera mexeu desde então, procura de novo.
func no_clique(chao: Vector3) -> Node3D:
	var aceso: Node3D = v.iluminado if is_instance_valid(v.iluminado) else null
	if aceso and parado() and v.caixas.has(aceso) and pegavel(aceso):
		return aceso
	return mirar(chao)

func parado() -> bool:
	return _mouse == v.cursor and _camera.is_equal_approx(v.camera.global_transform)

func pegavel(n: Node3D) -> bool:
	return n.visible and n != v.segurado and n != v.tutu.carga and n not in v.milagres.incendios and not v.tutu.coletor.voando(n)

# Com o dedo em cima destes, o clique é deles.
func so_o_dedo(chao: Vector3) -> bool:
	if v.tutu.apontado(chao):
		return true
	if v.oficios.liberado() and (v.oficios.no_marco(chao) or v.oficios.na_casa(chao)):
		return true
	if v.colheita.maduro(chao) == null:
		return false
	var predio: Node3D = v.construcao.predio_no_raio(chao)
	return predio != null and v.construcao.prontos[predio] == v.campos.TIPO

func na_mao(chao: Vector3) -> Node3D:
	var camera: Camera3D = v.camera
	var area: PackedVector2Array = v.mao.area_na_tela(camera.unproject_position(chao))
	if area.size() < 3:
		return null
	var meio := centro_de(area)
	var larga := PackedVector2Array()
	var alcance_px := 0.0
	for p in area:
		larga.append(meio + (p - meio) * FOLGA)
		alcance_px = maxf(alcance_px, larga[-1].distance_to(meio))
	var olho := camera.global_position
	var raio := camera.project_ray_normal(meio)
	# Quanto a mão abre, em metros, a cada metro de distância da câmera.
	var abre := camera.project_ray_normal(meio + Vector2(0, alcance_px)).angle_to(raio) * 1.5
	var px_por_metro := camera.unproject_position(olho + raio * 10.0 + camera.global_basis.y * 0.5).distance_to(meio) * 20.0
	var achados := []
	var fica := 0.0 if parado() else FICA
	for n: Node3D in v.caixas:
		# A conta barata primeiro: são centenas, e quase todos estão longe da mão.
		var d := n.position - olho
		var fundo := d.dot(raio)
		var ate := abre * fundo + MAIOR
		if fundo < -MAIOR or d.length_squared() - fundo * fundo > ate * ate:
			continue
		var caixa: AABB = v.caixas[n]
		var centro := n.transform * caixa.get_center()
		if (centro - olho).dot(raio) <= 0.5:
			continue
		# A esfera em volta da caixa, na tela, com sobra pra perspectiva.
		var no_meio := camera.unproject_position(centro)
		var raio_px := (n.basis * caixa.size).length() * 0.65 * px_por_metro / (centro - olho).dot(raio)
		if no_meio.distance_to(meio) > alcance_px + raio_px or not pegavel(n):
			continue
		var aceso: bool = n == v.iluminado
		# Com o centro na mão nem precisa do contorno.
		if not Geometry2D.is_point_in_polygon(no_meio, area):
			var contorno := Array(silhueta(n, caixa))
			if contorno.any(camera.is_position_behind) or Geometry2D.intersect_polygons(Geometry2D.convex_hull(PackedVector2Array(contorno.map(camera.unproject_position))), larga if aceso else area).is_empty():
				continue
		if not v.alcance.tem_o(n) or v.pesada_demais(n):
			continue
		achados.append({no = n, longe = no_meio.distance_to(meio) * (fica if aceso else 1.0), fundo = olho.distance_to(centro), centro = centro})
	achados.sort_custom(func(a, b): return a.longe < b.longe)
	var atras: Node3D = null
	for a in achados:
		var vistos := a_vista(a, area, meio, olho)
		if vistos.is_empty():
			continue
		for b in achados:
			if b.fundo < a.fundo and not v.e_aldeao(b.no):
				vistos = Ponteiro.sem_tampa(b.no, olho, vistos)
		if not vistos.is_empty():
			return a.no
		if atras == null:
			atras = a.no
	return atras

# Até quatro pontos dele, de preferência os que estão na mão, que a câmera vê sem morro nem prédio na frente.
func a_vista(a: Dictionary, area: PackedVector2Array, meio: Vector2, olho: Vector3) -> Array[Vector3]:
	var na_mao_dele := []
	for p in silhueta(a.no, v.caixas[a.no]):
		var q: Vector2 = v.camera.unproject_position(p)
		if Geometry2D.is_point_in_polygon(q, area):
			na_mao_dele.append([q.distance_squared_to(meio), p])
	na_mao_dele.sort()
	var pontos: Array[Vector3] = [a.centro]
	for par in na_mao_dele.slice(0, 3):
		# Pra dentro: a beira da caixa dele é ar.
		pontos.append(par[1].lerp(a.centro, 0.4))
	var espaco: PhysicsDirectSpaceState3D = v.get_world_3d().direct_space_state
	pontos = pontos.filter(func(p): return espaco.intersect_ray(PhysicsRayQueryParameters3D.create(olho, p, 2)).is_empty())
	return v.construcao.sem_predio_na_frente(pontos)

# Os pontos que fazem o contorno dele, no mundo.
func silhueta(n: Node3D, caixa: AABB) -> PackedVector3Array:
	var pontos := PackedVector3Array()
	var meio := caixa.get_center()
	if v.e_aldeao(n):
		caixa = AABB(Vector3(meio.x - caixa.size.x * 0.5 * CORPO, caixa.position.y, meio.z - caixa.size.z * 0.5 * CORPO),
			Vector3(caixa.size.x * CORPO, caixa.size.y, caixa.size.z * CORPO))
	elif n in v.rotinas.reservas and not n.scene_file_path.ends_with("/pedra.glb"):
		for i in ARVORE.size():
			for k in 4:
				var lado: Vector2 = Vector2.from_angle(PI / 2 * k + PI / 4 * (i % 2)) * ARVORE[i][1]
				pontos.append(Vector3(meio.x + lado.x * caixa.size.x, caixa.position.y + ARVORE[i][0] * caixa.size.y, meio.z + lado.y * caixa.size.z))
		return n.global_transform * pontos
	for i in 8:
		pontos.append(caixa.get_endpoint(i))
	return n.global_transform * pontos

# O centro de massa de um polígono.
static func centro_de(area: PackedVector2Array) -> Vector2:
	var soma := Vector2.ZERO
	var total := 0.0
	for i in area.size():
		var a := area[i] - area[0]
		var b := area[(i + 1) % area.size()] - area[0]
		total += a.cross(b)
		soma += (a + b) * a.cross(b)
	return area[0] + (soma / (3.0 * total) if absf(total) > 0.001 else Vector2.ZERO)
