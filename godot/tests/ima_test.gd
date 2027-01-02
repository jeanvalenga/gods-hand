extends SceneTree

# Ímã das construções (Jean, 22 dez). Casa: porta pra rua, na mesma distância da beirada, e o mesmo
# espaço da casa do lado. Armazém e celeiro (têm frente): só a rua. Santuário e totem: livres.
# Shift solta. Estrada desenhada perto da entrada de um prédio sem rua gruda no ponto de entrega.

const Pronta = preload("res://vila_pronta.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://alcance.gd").livre = true # Aqui se constrói e se pega em qualquer canto da ilha.
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func ilha():
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	Pronta.estoque(v).madeira = 500
	Pronta.estoque(v).pedra = 200
	return v

func p3(v, q: Vector2):
	return v.solo_em(Vector3(q.x, 0, q.y))

# Rua reta de 30 m, pronta, num campo aberto longe da vila.
func rua_reta(v) -> void:
	var c = v.construcao
	for u in [36.0, -36.0, 30.0, -30.0, 24.0, -24.0]:
		for lado in [-1.0, 1.0]:
			var a: Vector2 = c.cidade(u, lado * 6.0)
			var b: Vector2 = c.cidade(u, lado * 36.0)
			var livre := true
			for i in 31:
				var q := a.lerp(b, i / 30.0)
				for k in [-9.0, 0.0, 9.0]:
					var w: Vector2 = q + a.direction_to(b).orthogonal() * k
					var solo = v.solo_em(Vector3(w.x, 0, w.y))
					if solo == null or solo.y < 1.5 or v.fixos.any(func(f): return f.grow(2.0).has_point(w)):
						livre = false
			if not livre:
				continue
			var trechos := ceili(a.distance_to(b) / c.TRECHO - 0.001)
			var feitos := []
			var pagos := []
			for k in trechos:
				feitos.append(c.TRABALHO_TRECHO)
				pagos.append(true)
			c.restaurar({tipo = "Estrada", piso = "ladrilho", transform=Transform3D(), lote=Rect2(), feito=0.0, feitos=feitos, pagos=pagos, pontos=PackedVector2Array([a, b])})
			c.atualizar_caminhos()
			return

# Lugar da rua reta com os dois lados livres: [via, ponto no eixo, normal do lado livre].
func lugar_na_rua(v, tipo: String) -> Array:
	var c = v.construcao
	c.selecionar(tipo)
	var hm: float = c.fichas[tipo].raio_mundo()
	for r in c.vias:
		if not r.get("pronta", false) or r.a.distance_to(r.b) < 3.0 or r.get("pedra", false):
			continue
		var eixo: Vector2 = (r.b - r.a).normalized()
		for f in [0.3, 0.5, 0.7, 0.2, 0.8]:
			var q: Vector2 = r.a.lerp(r.b, f)
			for s in [1.0, -1.0]:
				var n: Vector2 = eixo.orthogonal() * s
				var certo: float = r.raio + c.AFASTAMENTO_DA_RUA + hm
				var ok := true
				for k in [-1.0, 0.0, 1.0]:
					var alvo = p3(v, q + n * certo + eixo * k * c.ESPACO_ENTRE_CASAS)
					if alvo == null:
						ok = false
						break
					c.sem_ima = false
					c.atualizar(alvo)
					if not c.valido:
						ok = false
						break
				if ok:
					return [r, q, n, eixo, certo]
	return []

# Até a beirada da rua mais perto (a rua reta é feita de pedaços de 5 m).
func distancia_da_beira(c, _r: Dictionary, centro: Vector2) -> float:
	var menor := INF
	for r in c.vias:
		menor = minf(menor, centro.distance_to(Geometry2D.get_closest_point_to_segment(centro, r.a, r.b)) - r.raio)
	return menor

func testar() -> void:
	var v = await ilha()
	var c = v.construcao
	rua_reta(v)
	print("vias ", c.vias.size(), " prontas ", c.vias.filter(func(x): return x.get("pronta", false)).size())
	var lugar := lugar_na_rua(v, "Casa")
	if lugar.is_empty():
		conferir(false, "Lugar livre perto da rua")
		quit(1)
		return
	var r: Dictionary = lugar[0]
	var q: Vector2 = lugar[1]
	var n: Vector2 = lugar[2]
	var eixo: Vector2 = lugar[3]
	var certo: float = lugar[4]
	var hm: float = c.fichas["Casa"].raio_mundo()
	# 1. Casa a 1,5 m mais longe e mais perto: vai pra mesma distância da beirada, porta virada pra rua.
	var distancias := []
	var portas := true
	for desvio in [1.5, -0.8, 0.4]:
		c.selecionar("Casa")
		c.atualizar(p3(v, q + n * (certo + desvio)))
		var centro := Vector2(c.molde.position.x, c.molde.position.z)
		distancias.append(snappedf(distancia_da_beira(c, r, centro) - hm, 0.01))
		var porta := Vector2(sin(c.molde.rotation.y), cos(c.molde.rotation.y))
		portas = portas and porta.dot(-n) > 0.99
	print("Casa: distância da frente à beirada ", distancias)
	conferir(distancias.all(func(d): return absf(d - c.AFASTAMENTO_DA_RUA) < 0.05) and portas, "Casa gruda na rua com a porta pra ela, sempre na mesma distância")
	# 2. Longe demais (além do alcance), fica onde o mouse está.
	c.selecionar("Casa")
	var longe: Vector2 = q + n * (certo + c.ALCANCE_DO_IMA + 2.0)
	c.atualizar(p3(v, longe))
	conferir(Vector2(c.molde.position.x, c.molde.position.z).distance_to(longe) < 0.05, "Casa longe da rua não é puxada")
	# 3. Shift (sem_ima): fica onde o mouse está.
	c.selecionar("Casa")
	c.sem_ima = true
	var solta := q + n * (certo + 1.5)
	c.atualizar(p3(v, solta))
	conferir(Vector2(c.molde.position.x, c.molde.position.z).distance_to(solta) < 0.05, "Shift solta o ímã")
	c.sem_ima = false
	# 4. Vizinha: a primeira casa confirmada, a segunda a 6,5 m dela vai pra ESPACO_ENTRE_CASAS.
	c.selecionar("Casa")
	c.atualizar(p3(v, q + n * certo))
	conferir(c.local_livre, "Primeira casa da fileira")
	c.confirmar()
	var primeira: Node3D = c.obras.back().modelo
	var a := Vector2(primeira.position.x, primeira.position.z)
	c.selecionar("Casa")
	c.atualizar(p3(v, a + eixo * 6.5 + n * 0.6))
	var b := Vector2(c.molde.position.x, c.molde.position.z)
	var espaco := absf((b - a).dot(eixo))
	print("Casa vizinha: espaço ", snappedf(espaco, 0.01), " m, frente ", snappedf(distancia_da_beira(c, r, b) - hm, 0.01))
	conferir(absf(espaco - c.ESPACO_ENTRE_CASAS) < 0.05 and absf(distancia_da_beira(c, r, b) - hm - c.AFASTAMENTO_DA_RUA) < 0.05, "Casa do lado com o mesmo espaçamento e a mesma frente")
	c.cancelar()
	# 5. Armazém (tem frente): gruda na rua, mas sem o espaçamento da casa.
	var lugar_armazem := lugar_na_rua(v, "Armazém")
	if lugar_armazem.is_empty():
		conferir(false, "Lugar pro armazém")
	else:
		var ra: Dictionary = lugar_armazem[0]
		var hma: float = c.fichas["Armazém"].raio_mundo()
		c.selecionar("Armazém")
		var mira: Vector2 = lugar_armazem[1] + lugar_armazem[2] * (lugar_armazem[4] + 1.2) + lugar_armazem[3] * 0.7
		c.atualizar(p3(v, mira))
		var centro := Vector2(c.molde.position.x, c.molde.position.z)
		var porta := Vector2(sin(c.molde.rotation.y), cos(c.molde.rotation.y))
		var ao_longo: float = (centro - mira).dot(lugar_armazem[3])
		conferir(absf(distancia_da_beira(c, ra, centro) - hma - c.AFASTAMENTO_DA_RUA) < 0.05 and porta.dot(-lugar_armazem[2]) > 0.99 and absf(ao_longo) < 0.05, "Armazém gruda na rua, sem espaçamento de casa")
		c.cancelar()
	# 6. Santuário e totem (sem frente): sem ímã.
	for tipo in ["Santuário", "Totem"]:
		c.selecionar(tipo)
		var hs: float = c.fichas[tipo].raio_mundo()
		var mira: Vector2 = q + n * (r.raio + c.AFASTAMENTO_DA_RUA + hs + 1.3)
		c.atualizar(p3(v, mira))
		conferir(Vector2(c.molde.position.x, c.molde.position.z).distance_to(mira) < 0.05, tipo + " fica livre")
		c.cancelar()
	# 7. Estrada perto da entrada de um prédio sem rua: a ponta gruda no ponto de entrega.
	var sem := false
	for x in range(-40, 41, 6):
		for z in range(-40, 41, 6):
			if sem:
				break
			var alvo = v.solo_em(Vector3(x, 0, z))
			if alvo == null:
				continue
			c.selecionar("Casa")
			c.atualizar(alvo)
			if not c.local_livre:
				continue
			var centro := Vector2(c.molde.position.x, c.molde.position.z)
			var perto_da_rua: bool = c.vias.any(func(via): return centro.distance_to(Geometry2D.get_closest_point_to_segment(centro, via.a, via.b)) < 12.0)
			if perto_da_rua or c.na_praca(centro, -12.0):
				continue
			c.confirmar()
			var obra: Dictionary = c.obras.back()
			c.trabalhar(obra, obra.total, true)
			for i in 20:
				v.rotinas.atualizar(0.1)
			if obra.modelo not in c.prontos:
				continue
			var predio: Node3D = obra.modelo
			sem = c.sem_rua(predio)
			if not sem:
				continue
			var e = c.entrada_da_rua(predio)
			if e == null:
				conferir(false, "Entrada com lugar pra rua")
				break
			var porta := Vector2(sin(predio.rotation.y), cos(predio.rotation.y))
			print("Prédio sem rua girado ", snappedf(rad_to_deg(predio.rotation.y), 1), "°, ponta a ", snappedf(e.distance_to(c.ponto_de_entrega(predio)), 0.01), " m do ponto de entrega")
			c.selecionar("Estrada")
			var mouse: Vector2 = e + porta * 1.2 + porta.orthogonal() * 0.9
			c.trilha = PackedVector2Array([e + porta * 20.0, mouse])
			var grudou: Vector2 = c.grudar(mouse, 20.0)
			c.trilha = PackedVector2Array()
			conferir(grudou.distance_to(e) < 0.01 and c.livre(grudou, c.MEIA_LARGURA, true), "Estrada gruda na entrada do prédio sem rua (num ponto válido)")
			c.cancelar()
	conferir(sem, "Prédio sem rua pro teste da entrada")
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)
