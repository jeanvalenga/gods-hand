extends RefCounted

# A ilha usa um mapa de alturas e caixas de ocupação, sem corpos rígidos
# para cada árvore. Integrar só as pedras em movimento, em passos curtos.
const G := 30.0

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
				if Vector2(ponto.x,ponto.z).distance_to(v.rotinas.plano(v.get_node("Deposito").position)) < 5.5:
					v.voos.erase(pedra)
					v.pousar(pedra, solo.position, vel)
					return
			if ponto.y < altura + 8:
				var normal := obstaculo(v, pedra, ponto, raio, vel)
				if not normal.is_zero_approx() and vel.dot(normal) < 0:
					vel = vel.bounce(normal) * 0.43
					ponto.x = pe.x
					ponto.z = pe.z
			if ponto.y <= altura + 0.002 and vel.length() < 0.12:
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

func obstaculo(v, pedra: Node3D, ponto: Vector3, raio: float, vel: Vector3) -> Vector3:
	var p := Vector2(ponto.x,ponto.z)
	for lote: Rect2 in v.fixos:
		var borda := p.clamp(lote.position, lote.end)
		if p.distance_squared_to(borda) < raio * raio:
			var n := (p - borda).normalized()
			if n.dot(Vector2(vel.x,vel.z)) < 0:
				return Vector3(n.x,0,n.y)
	for outro: Node3D in v.caixas:
		if outro == pedra or not outro.visible or outro == v.segurado or outro == v.tutu.carga:
			continue
		var d := ponto - outro.position
		if absf(d.x) > raio + 6 or absf(d.z) > raio + 6:
			continue
		var caixa: AABB = v.caixas[outro]
		var pessoa := outro.scene_file_path.ends_with("/aldeao.glb")
		var tamanho := 0.45 if pessoa else minf(1.5, caixa.size.x * outro.scale.x * 0.32)
		if d.y > caixa.end.y * outro.scale.y or d.y < -2 * raio:
			continue
		d.y = 0
		if pessoa and vel.length() > 4 and d.length_squared() < (raio+tamanho)**2:
			for m in v.rotinas.moradores:
				if m.corpo == outro and m.estado != "caido" and outro not in v.voos:
					v.pedrada(m, vel)
					break
		if d.length_squared() > (raio+tamanho)**2 or vel.dot(d) >= 0:
			continue
		return d.normalized()
	return Vector3.ZERO
