extends RefCounted
const Escala = preload("res://escala.gd")

# A ilha usa um mapa de alturas e caixas de ocupação, sem corpos rígidos
# para cada árvore. Integrar só as pedras em movimento, em passos curtos.
const G := 30.0
const INTERVALO_BATIDA := 0.4

func avancar(v, pedra: Node3D, dt: float) -> void:
	var caixa: AABB = v.caixas[pedra]
	var raio := maxf(0.3, caixa.size.y * pedra.scale.y * 0.5)
	var centro := caixa.get_center()
	var pe := pedra.to_global(centro) - Vector3.UP * raio
	var passos := maxi(1, ceili(dt * maxf(60, v.voos[pedra].length() / raio)))
	var h := dt / passos
	for i in passos:
		var vel: Vector3 = v.voos[pedra] - Vector3.UP * G * h
		var ponto := pe + vel * h
		var raio_solo := PhysicsRayQueryParameters3D.create(Vector3(ponto.x,60,ponto.z),Vector3(ponto.x,0,ponto.z),2)
		var solo := pedra.get_world_3d().direct_space_state.intersect_ray(raio_solo)
		if solo.is_empty():
			if ponto.y <= 0:
				v.voos.erase(pedra)
				v.pousar(pedra, null, vel)
				return
		else:
			var altura: float = solo.position.y
			if ponto.y <= altura + 0.002 and vel.dot(solo.normal) < 0:
				ponto.y = altura
				# Quicar no impacto. Na encosta, a gravidade tangencial vence o atrito.
				vel = resposta_solo(vel, solo.normal, h)
				if v.armazens.proximo(Vector2(ponto.x,ponto.z)):
					v.voos.erase(pedra)
					v.pousar(pedra, solo.position, vel)
					return
			if ponto.y < altura + 8:
				var normal := obstaculo(v, pedra, ponto, raio, vel, pe)
				if not normal.is_zero_approx() and vel.dot(normal) < 0:
					vel = vel.bounce(normal) * 0.43
					ponto.x = pe.x
					ponto.z = pe.z
			# Item 19: caiu no telhado de um prédio pronto. Fica por cima dele e escorrega pra fora pelo lado
			# mais perto (a física só tem o chão da ilha; sem isto a pedra afundava dentro da casa).
			var telhado: Dictionary = v.dentro_de_predio(ponto)
			if not telhado.is_empty():
				ponto.y = telhado.topo
				if vel.y < 0:
					vel.y = -vel.y * 0.25
				vel += telhado.fora * G * 0.6 * h
			# Na encosta um passo lento pode ser o começo da descida.
			# Exigir repouso contínuo também resolve pequenos rebotes contra obstáculos.
			var parou := ponto.y <= altura + 0.002 and vel.length_squared() < 0.0144
			if parou:
				v.voos.erase(pedra)
				var parada := pedra.position
				v.pousar(pedra, solo.position, Vector3.ZERO, false, true)
				# Só ajusta a altura se precisou ser acomodada longe de onde parou.
				if pedra in v.caixas and pedra.position != parada:
					pedra.position.y += raio - (pedra.basis * centro).y
				return
		var eixo := Vector3.UP.cross(vel)
		if eixo.length_squared() > 0.001:
			pedra.global_rotate(eixo.normalized(), eixo.length() * h / raio)
		pe = ponto
		pedra.position = pe + Vector3.UP * raio - pedra.basis * centro
		v.voos[pedra] = vel

func resposta_solo(vel: Vector3, normal: Vector3, dt: float) -> Vector3:
	var incidencia := -vel.dot(normal)
	var tangente := vel.slide(normal)
	if incidencia > 3.5:
		return tangente * 0.68 + normal * incidencia * 0.32
	return tangente.move_toward(Vector3.ZERO, 3.8 * dt)

# Item 19: prédio pronto como caixa girada com a altura do telhado. Por cima dele a pedra passa.
func contra_predio(s: Dictionary, ponto: Vector3, p: Vector2, raio: float, vel: Vector3) -> Vector3:
	var centro: Vector3 = s.centro
	var meia: Vector3 = s.meia
	var topo := centro.y + meia.y
	# ponto é o pé da pedra (o ponto mais baixo).
	if ponto.y > topo:
		return Vector3.ZERO
	var giro: Basis = s.giro
	var local: Vector3 = (s.inversa as Basis) * Vector3(p.x - centro.x, 0, p.y - centro.z)
	var l := Vector2(local.x, local.z)
	var borda := Vector2(clampf(l.x, -meia.x, meia.x), clampf(l.y, -meia.z, meia.z))
	if l.distance_squared_to(borda) >= raio * raio:
		return Vector3.ZERO
	var n := (l - borda).normalized()
	if n.is_zero_approx():
		return Vector3.ZERO
	var mundo := giro * Vector3(n.x, 0, n.y)
	mundo.y = 0
	mundo = mundo.normalized()
	if mundo.dot(Vector3(vel.x, 0, vel.z)) < 0:
		return mundo
	return Vector3.ZERO

func obstaculo(v, pedra: Node3D, ponto: Vector3, raio: float, vel: Vector3, antes := Vector3.INF) -> Vector3:
	var p := Vector2(ponto.x,ponto.z)
	var solidos: Dictionary = v.solidos_dos_lotes()
	for lote: Rect2 in v.fixos:
		if solidos.has(lote):
			var normal := contra_predio(solidos[lote], ponto, p, raio, vel)
			if normal != Vector3.ZERO:
				return normal
			continue
		var borda := p.clamp(lote.position, lote.end)
		if p.distance_squared_to(borda) < raio * raio:
			var n := (p - borda).normalized()
			if n.dot(Vector2(vel.x,vel.z)) < 0:
				return Vector3(n.x,0,n.y)
	var alcance := raio + 6
	for outro: Node3D in v.caixas:
		if outro == pedra or not outro.visible or outro == v.segurado or outro == v.tutu.carga:
			continue
		var d := ponto - outro.position
		if absf(d.x) > alcance or absf(d.z) > alcance:
			continue
		var caixa: AABB = v.caixas[outro]
		var pessoa := outro.scene_file_path.ends_with("/aldeao.glb")
		var tamanho := 0.45 * Escala.ALDEAO if pessoa else minf(1.5, caixa.size.x * outro.scale.x * 0.32)
		if d.y > caixa.end.y * outro.scale.y or d.y < -2 * raio:
			continue
		d.y = 0
		if pessoa and d.length_squared() < (raio+tamanho)**2:
			# Uma batida por aldeão a cada 0,4 s, guardada por aldeão nesta pedra: quicando entre dois, ela
			# não volta a acertar o primeiro logo em seguida.
			if pedra != null and v.tempo - float(pedra.get_meta("batidas", {}).get(outro.get_instance_id(), -INF)) < INTERVALO_BATIDA:
				continue
			# Item 27: bateu no corpo (de lado ou de cima). A força decide cambalear ou cair, e a pedra
			# quica pro lado em vez de parar em cima dele.
			# A direção do impacto vem de onde a pedra estava no passo anterior (o lado de onde ela veio):
			# rápida, num passo ela pode já ter passado do centro do corpo.
			var lado := Vector2(d.x, d.z)
			if antes.is_finite():
				lado = Vector2(antes.x - outro.position.x, antes.z - outro.position.z)
			if lado.length() < 0.15:
				# Revisão do GPT (22 dez): colada no centro do corpo, a direção vem de onde a pedra veio
				# (contra a velocidade); antes, de lado, ela atravessava sem bater.
				var rumo := Vector2(vel.x, vel.z)
				lado = -rumo if rumo.length() > 0.3 else Vector2.RIGHT.rotated(randf() * TAU)
			var de_cima := -vel.y > Vector2(vel.x, vel.z).length()
			var normal := (Vector3(lado.x, 0, lado.y).normalized() + (Vector3.UP * 0.8 if de_cima else Vector3.ZERO)).normalized()
			# Força pela velocidade em direção a ele: pedra que só raspa ou já se afasta bate fraco.
			var contra := -vel.dot(normal)
			if contra > 0:
				var peso: float = v.mao.peso_da_pedra(pedra, v.caixas[pedra]) if pedra != null and pedra in v.caixas else 0.5
				for m in v.rotinas.moradores:
					if m.corpo == outro:
						v.impacto_de_pedra(m, normal * -contra, peso)
						break
				if pedra != null:
					var batidas: Dictionary = pedra.get_meta("batidas", {})
					for id in batidas.keys():
						if v.tempo - batidas[id] >= INTERVALO_BATIDA:
							batidas.erase(id)
					batidas[outro.get_instance_id()] = v.tempo
					pedra.set_meta("batidas", batidas)
				return normal
			continue
		if d.length_squared() > (raio+tamanho)**2 or vel.dot(d) >= 0:
			continue
		return d.normalized()
	return Vector3.ZERO
