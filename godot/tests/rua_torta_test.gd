extends "res://tests/rua_no_lote_test.gd"

# Jean, 28 dez (print da vila dele): numa rua inclinada em relação à grade, os aldeões iam em zigue-zague.
# Rodar: godot --headless --path godot --script res://tests/rua_torta_test.gd

# Graus virados e quantas vezes virou pra um lado e depois pro outro (mais de 12 graus), no caminho andado.
func viradas(rota: PackedVector2Array) -> Array:
	var graus := 0.0
	var trocas := 0
	var antes := 0.0
	for i in range(2, rota.size()):
		var a := rad_to_deg((rota[i - 1] - rota[i - 2]).angle_to(rota[i] - rota[i - 1]))
		graus += absf(a)
		if absf(a) > 12.0:
			trocas += int(antes * a < 0.0)
			antes = a
	return [graus, trocas]

func testar() -> void:
	# Mais gente que MINIMO_PARA_ESPACAR: de longe, quem saía de casa ia com a rota crua.
	var v = await ilha(64)
	limpar(v)
	var ruim := []
	var graus_da_praca: float = c.cidade(1, 0).angle_to_point(c.cidade(0, 0))
	for giro in [8, 20, 33, 45, 58, 71, 84]:
		var rumo := Vector2.from_angle(graus_da_praca + deg_to_rad(giro)) * 30.0
		var meio: Vector2 = c.cidade(12, -20)
		var uma := rua([c.praca.plano(meio - rumo / 2), c.praca.plano(meio + rumo / 2)])
		var largura: float = uma.vias[0][0].raio
		for lado in [1, -1]:
			for desvio in [-0.6, 0.0, 0.6]:
				var de: Vector2 = meio - rumo * 0.46 * lado + rumo.orthogonal().normalized() * desvio
				var ate: Vector2 = meio + rumo * 0.46 * lado
				var m = r.moradores[0]
				for estado in ["passear", "templo", "canteiro"]:
					for longe in [false, true]:
						m.esperar()
						m.corpo.position = chao(v, de)
						v.camera.position = m.corpo.position + Vector3(0, 90 if longe else 15, 5)
						var crua: PackedVector2Array = r.calcular_rota(m.corpo.position, chao(v, ate), estado, 0.0)
						r.iniciar_rota(m, crua, chao(v, ate), estado)
						var rota := PackedVector2Array([de])
						rota.append_array(m.caminho)
						var q := viradas(rota)
						var fora := 0.0
						for k in range(1, rota.size()):
							for q2 in [rota[k - 1].lerp(rota[k], 0.5), rota[k]]:
								fora = maxf(fora, q2.distance_to(Geometry2D.get_closest_point_to_segment(q2, meio - rumo / 2, meio + rumo / 2)) - largura)
						if crua.size() < 15 or q[0] > 60.0 or q[1] > 1 or fora > 0.3:
							ruim.append([giro, lado, desvio, largura, estado, longe, q, snappedf(fora, 0.1), rota])
		r.moradores[0].esperar()
		c.demolicao.tirar_estrada(uma)
	conferir(ruim.is_empty(), "Rua reta em qualquer ângulo: anda reto e pela rua, %d de 252 fora %s" % [ruim.size(), ruim.slice(0, 5)])
	await fim(v)
	if sucesso and casos == 1:
		print("TUDO OK")
	quit(0 if sucesso else 1)
