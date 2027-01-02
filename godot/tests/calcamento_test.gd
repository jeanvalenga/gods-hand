extends SceneTree

# Jean, 25 dez (print): demolir uma estrada ligada a outras deixava um buraco no cruzamento. Depois de cada demolição,
# todo ponto das estradas que ficaram tem calçamento, sem ladrilho dobrado, e a malha é a mesma que sai do save.
# Rodar: godot --headless --path godot --script res://tests/calcamento_test.gd [-- nome do caso]

const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const PASSO := 0.1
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
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.construcao.demolicao.so_pedaco_forcado = false
	return v

func estradas(v) -> Array:
	return v.construcao.historico.filter(func(o): return o.tipo == "Estrada")

# Estrada por estes pontos (u, w da cidade), com tudo pronto ou só os primeiros `prontos` trechos.
func rua(v, pontos: Array, prontos := 99) -> Dictionary:
	var c = v.construcao
	var trilha := PackedVector2Array()
	for p in pontos:
		trilha.append(c.cidade(p.x, p.y))
	var n := maxi(1, ceili(c.comprimento_da_trilha(trilha) / c.TRECHO - 0.001))
	var feitos := []
	var pagos := []
	for k in n:
		feitos.append(c.TRABALHO_TRECHO if k < prontos else 0.0)
		pagos.append(k <= prontos)
	c.restaurar({tipo = "Estrada", piso = "ladrilho", transform = Transform3D(), lote = Rect2(), feito = 0.0, feitos = feitos, pagos = pagos, pontos = trilha})
	return c.historico.back()

# Um quarto de volta de (0, 0) subindo até (raio, raio).
func curva(centro: Vector2, raio: float, lado: float) -> Array:
	var pontos := []
	for i in 13:
		var a := PI / 2 * i / 12.0
		pontos.append(centro + Vector2(lado * raio * (1.0 - cos(a)), raio * sin(a)))
	return pontos

func martelo(v, p: Vector2) -> bool:
	var c = v.construcao
	var q: Vector2 = c.cidade(p.x, p.y)
	var alvo: Dictionary = c.demolicao.alvo_em(v.solo_em(Vector3(q.x, 0, q.y)))
	if not alvo.has("pedacos"):
		return false
	c.demolicao.demolir(alvo)
	return true

func triangulos(v) -> Array:
	var lista := []
	for o in estradas(v):
		var malha: Mesh = o.modelo.get_child(0).mesh
		for k in malha.get_surface_count():
			var pontos: PackedVector3Array = malha.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
			for i in range(0, pontos.size() - 2, 3):
				var t := PackedVector2Array([Vector2(pontos[i].x, pontos[i].z), Vector2(pontos[i + 1].x, pontos[i + 1].z), Vector2(pontos[i + 2].x, pontos[i + 2].z)])
				if absf((t[1] - t[0]).cross(t[2] - t[0])) > 0.0001:
					lista.append([t, Rect2(t[0], Vector2.ZERO).expand(t[1]).expand(t[2]), Plane(pontos[i], pontos[i + 1], pontos[i + 2])])
	return lista

# [buracos, dobrados]: pontos das ruas sem calçamento e pontos com dois ladrilhos na mesma altura, que piscam. A ponta
# redonda por baixo da rua que sai dela não conta: é o mesmo desenho, mais de 1 cm abaixo.
func calcamento(v) -> Array:
	var c = v.construcao
	var cobertura := {}
	for t in triangulos(v):
		var caixa: Rect2 = t[1]
		for x in range(ceili(caixa.position.x / PASSO), floori(caixa.end.x / PASSO) + 1):
			for z in range(ceili(caixa.position.y / PASSO), floori(caixa.end.y / PASSO) + 1):
				# Um fio fora da grade: ponto em cima da aresta de dois triângulos contaria duas vezes.
				if Geometry2D.point_is_inside_triangle(Vector2(x, z) * PASSO + Vector2(0.0137, 0.0071), t[0][0], t[0][1], t[0][2]):
					var y = t[2].intersects_ray(Vector3(x * PASSO, 50, z * PASSO), Vector3.DOWN)
					cobertura.get_or_add(Vector2i(x, z), []).append(y.y if y != null else 0.0)
	var buracos := {}
	for o in estradas(v):
		for grupo in o.vias:
			for via in grupo:
				var caixa := Rect2(via.a, Vector2.ZERO).expand(via.b).grow(via.raio)
				for x in range(ceili(caixa.position.x / PASSO), floori(caixa.end.x / PASSO) + 1):
					for z in range(ceili(caixa.position.y / PASSO), floori(caixa.end.y / PASSO) + 1):
						var id := Vector2i(x, z)
						var q := Vector2(x, z) * PASSO + Vector2(0.0137, 0.0071)
						var t: float = (q - via.a).dot(via.b - via.a) / via.a.distance_squared_to(via.b)
						if t < 0.0 or t > 1.0 or cobertura.has(id):
							continue
						if q.distance_to(Geometry2D.get_closest_point_to_segment(q, via.a, via.b)) < via.raio - 0.08:
							buracos[id] = true
	# Conta só o miolo (o ponto e os quatro vizinhos): na beira de um triângulo a grade erra por um fio.
	var dobrados := {}
	for id in cobertura:
		var alturas: Array = cobertura[id]
		alturas.sort()
		if range(1, alturas.size()).any(func(k): return alturas[k] - alturas[k - 1] < 0.005):
			dobrados[id] = true
	return [miolo(buracos), miolo(dobrados)]

func miolo(pontos: Dictionary) -> int:
	return pontos.keys().filter(func(id): return [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].all(func(d): return pontos.has(id + d))).size()

func malhas(v) -> Array:
	return estradas(v).map(func(o):
		var m: Mesh = o.modelo.get_child(0).mesh
		return range(m.get_surface_count()).map(func(k): return m.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]))

func iguais(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		print("ruas ", a.size(), " ", b.size())
		return false
	for i in a.size():
		if a[i].size() != b[i].size():
			print("rua ", i, " com ", a[i].size(), " e ", b[i].size(), " superfícies")
			return false
		for k in a[i].size():
			if a[i][k].size() != b[i][k].size():
				print("rua ", i, " trecho ", k, " ", a[i][k].size(), " ", b[i][k].size())
				return false
			for j in a[i][k].size():
				if a[i][k][j].distance_to(b[i][k][j]) > 0.02:
					print("rua ", i, " trecho ", k, " ", a[i][k][j], " ", b[i][k][j])
					return false
	return true

func salvar_e_abrir(v):
	var dados = str_to_var(var_to_str(Arquivo.capturar(v)))
	var w = await ilha()
	Pronta.restaurar(w, dados)
	return w

# Cada caso: as ruas, na ordem em que foram feitas, e as marteladas.
func casos() -> Dictionary:
	return {
		"T, tira a saída": [[[Vector2(0, 0), Vector2(0, 18)], [Vector2(0, 9), Vector2(9, 9)]], [Vector2(6, 9)]],
		"T, tira metade da principal": [[[Vector2(0, 0), Vector2(0, 18)], [Vector2(0, 9), Vector2(9, 9)]], [Vector2(0, 4)]],
		"X, braço por braço": [[[Vector2(0, 0), Vector2(0, 18)], [Vector2(0, 9), Vector2(9, 9)], [Vector2(0, 9), Vector2(-9, 9)]], [Vector2(0, 4), Vector2(6, 9), Vector2(-6, 9)]],
		"X, tira os lados": [[[Vector2(0, 0), Vector2(0, 18)], [Vector2(0, 9), Vector2(9, 9)], [Vector2(0, 9), Vector2(-9, 9)]], [Vector2(-6, 9), Vector2(6, 9)]],
		"X de ruas inteiras": [[[Vector2(0, 0), Vector2(0, 18)], [Vector2(-9, 9), Vector2(9, 9)]], [Vector2(0, 4), Vector2(6, 9)]],
		"X de quatro pontas": [[[Vector2(0, 0), Vector2(0, 9)], [Vector2(0, 9), Vector2(9, 9)], [Vector2(0, 9), Vector2(0, 18)], [Vector2(0, 9), Vector2(-9, 9)]], [Vector2(0, 4), Vector2(0, 14)]],
		"X torto": [[[Vector2(0, 0), Vector2(0, 18)], [Vector2(0, 9), Vector2(8, 13)], [Vector2(0, 9), Vector2(-8, 6)]], [Vector2(0, 4), Vector2(6, 12)]],
		"Curva com saída": [[curva(Vector2(-9, 0), 9.0, 1.0), [Vector2(-6.4, 6.4), Vector2(-9, 15)]], [Vector2(-8.7, 2.5)]],
		"Saída em curva": [[[Vector2(0, 0), Vector2(0, 18)], curva(Vector2(0, 9), 8.0, 1.0).map(func(p): return Vector2(p.y - 9, 9 + p.x)), [Vector2(0, 9), Vector2(-9, 9)]], [Vector2(0, 14), Vector2(-6, 9)]],
		"Quarteirão": [[[Vector2(-8, 0), Vector2(-8, 18)], [Vector2(-8, 4), Vector2(8, 4)], [Vector2(-8, 14), Vector2(8, 14)], [Vector2(8, 4), Vector2(8, 14)], [Vector2(0, 4), Vector2(0, 14)]], [Vector2(0, 9), Vector2(4, 4), Vector2(-8, 9), Vector2(-4, 14)]],
		"Em obra": [[[Vector2(0, 0), Vector2(0, 18)], [Vector2(-9, 9), Vector2(9, 9)], [Vector2(0, 4), Vector2(9, 4)]], [Vector2(0, 14), Vector2(6, 9)], 1],
	}

# Chão plano e sem nada, longe da praça: canto de baixo do desenho, no meio.
func lugar(v) -> Variant:
	var c = v.construcao
	for w in [-60.0, 40.0, -50.0, 30.0, -40.0, 50.0, 22.0]:
		for x in [0.0, 30.0, -30.0, 45.0, -45.0, 60.0, -60.0, 15.0, -15.0]:
			var ok := true
			for i in range(-10, 11, 2):
				for j in range(-1, 20, 2):
					var q: Vector2 = c.cidade(x + i, w + j)
					var s = v.solo_em(Vector3(q.x, 0, q.y))
					ok = ok and s != null and s.y > 1.2 and not c.na_praca(q, 3.0) and not v.fixos.any(func(f): return f.grow(1.5).has_point(q)) \
						and not c.vias.any(func(r): return q.distance_to(Geometry2D.get_closest_point_to_segment(q, r.a, r.b)) < 4.0)
				if not ok:
					break
			if ok:
				return Vector2(x, w)
	return null

# Clicar com a mão vazia: em cima do calçamento puxa a estrada; dentro do lote de verdade copia o prédio (Jean, 25 dez:
# a estrada ao lado de um campo girado copiava o campo).
func testar_clique() -> void:
	var v = await ilha()
	var c = v.construcao
	var base: Vector2 = lugar(v)
	Pronta.estoque(v).madeira = 200
	Pronta.estoque(v).pedra = 100
	rua(v, [base, base + Vector2(0, 18)])
	# Tipo, lado da rua e altura dela.
	for item in [["Campo", 1.0, 14.0], ["Casa", -1.0, 15.0], ["Celeiro", -1.0, 6.0]]:
		var tipo: String = item[0]
		var lado_dele: float = item[1]
		var hm: float = c.fichas[tipo].raio_mundo()
		c.selecionar(tipo)
		c.sem_ima = true
		c.giro_manual = true
		c.angulo = 0.55
		var fora: float = c.MEIA_LARGURA + hm + (0.15 if tipo == "Campo" else c.AFASTAMENTO_DA_RUA)
		for tentativa in 12:
			var centro: Vector2 = c.cidade(base.x + lado_dele * fora, base.y + item[2])
			c.atualizar(v.solo_em(Vector3(centro.x, 0, centro.y)))
			if c.local_livre:
				break
			fora += 0.1
		conferir(c.local_livre, "%s encostado na rua, girado com ela, a %.1f m do eixo dela %s" % [tipo, fora - hm, c.motivo_predio])
		if not c.local_livre:
			break
		c.confirmar()
		c.cancelar()
		c.sem_ima = false
		var o: Dictionary = c.obras.back()
		# De cima e de lado, por trás do prédio.
		var antes: Transform3D = v.camera.global_transform
		for pronta in [false, true]:
			if pronta:
				o.entregue = o.custo.duplicate()
				c.trabalhar(o, o.total)
			for vista in [["de cima", Vector3(0, 40, 0.5)], ["por trás", lado_dele * Vector3(c.cidade(12, 0).x - c.cidade(0, 0).x, 0, c.cidade(12, 0).y - c.cidade(0, 0).y) + Vector3.UP * 16]]:
				var erros := []
				for w in range(1, 19):
					for lado in [-0.7, 0.0, 0.7]:
						var q: Vector2 = c.cidade(base.x + lado, base.y + w - 0.2)
						var p: Vector3 = v.solo_em(Vector3(q.x, 0, q.y))
						v.camera.global_position = p + vista[1]
						c.copiar(p)
						# Prédio alto na frente da rua: ali é ele que se vê.
						if c.tipo != "Estrada" and not (c.tipo in ["Casa", "Celeiro"] and vista[0] == "por trás"):
							erros.append([lado, w, c.tipo])
						c.cancelar()
				var dentro := 0
				for k in 5:
					var q: Vector2 = c.cidade(base.x + lado_dele * fora + (k - 2) * hm * 0.45, base.y + item[2])
					var p: Vector3 = v.solo_em(Vector3(q.x, 0, q.y))
					v.camera.global_position = p + Vector3(0, 40, 0.5)
					c.copiar(p)
					dentro += 1 if c.tipo == tipo else 0
					c.cancelar()
				conferir(erros.is_empty() and dentro == 5, "%s %s, vista %s: na rua puxa a estrada, no lote copia (%s, %d de 5)" % [tipo, "pronto" if pronta else "em obra", vista[0], str(erros.slice(0, 4)), dentro])
		v.camera.global_transform = antes
	v.queue_free()
	await process_frame

# O que o martelo marca em cada ponto: [de, até, comprimento] da estrada, arredondado.
func parte(v, p: Vector2) -> Array:
	var c = v.construcao
	var q: Vector2 = c.cidade(p.x, p.y)
	var alvo: Dictionary = c.demolicao.alvo_em(v.solo_em(Vector3(q.x, 0, q.y)))
	if alvo.get("pedacos", []).size() != 1:
		return []
	var ped: Dictionary = alvo.pedacos[0]
	return [snappedf(ped.de, 0.5), snappedf(ped.ate, 0.5), snappedf(c.comprimento_da_trilha(ped.obra.trilha), 0.5)]

# Jean, 25 dez: o lado esquerdo e o de baixo, feitos em duas puxadas, saíam juntos no martelo.
func testar_partes() -> void:
	# Canto arredondado, como a mão faz.
	var canto := []
	for i in 7:
		var a := PI / 2 * i / 6.0
		canto.append(Vector2(-7 + 1.2 * (1 - cos(a)), 4 - 1.2 * sin(a)))
	var desenhos := {
		"L em duas puxadas": [[Vector2(-7, 16), Vector2(-7, 2.8)], [Vector2(-7, 2.8), Vector2(8, 2.8)]],
		"L numa puxada só": [[Vector2(-7, 16)] + canto + [Vector2(8, 2.8)]],
		"L de quina viva": [[Vector2(-7, 16), Vector2(-7, 2.8), Vector2(8, 2.8)]],
	}
	for nome in desenhos:
		var v = await ilha()
		var base: Vector2 = lugar(v)
		for r in desenhos[nome]:
			rua(v, r.map(func(p): return base + p))
		var antes := calcamento(v)
		var esquerdo := parte(v, base + Vector2(-7, 10))
		var baixo := parte(v, base + Vector2(2, 2.8))
		var w = await salvar_e_abrir(v)
		conferir(esquerdo == parte(w, base + Vector2(-7, 10)) and baixo == parte(w, base + Vector2(2, 2.8)), "%s: as mesmas partes depois do save (%s e %s)" % [nome, esquerdo, baixo])
		w.queue_free()
		var saiu := martelo(v, base + Vector2(2, 2.8))
		var c = v.construcao
		var perto := func(p: Vector2) -> bool: return estradas(v).any(func(o): return c.distancia_da_trilha(c.cidade((base + p).x, (base + p).y), o.trilha) < 0.5)
		var agora := calcamento(v)
		conferir(saiu and antes[0] == 0 and agora[0] == 0 and not perto.call(Vector2(-4, 2.8)) and not perto.call(Vector2(7, 2.8)) and perto.call(Vector2(-7, 5.5)) and perto.call(Vector2(-7, 15)), "%s: sai o de baixo, fica o esquerdo inteiro (%s)" % [nome, agora])
		w = await salvar_e_abrir(v)
		conferir(iguais(malhas(v), malhas(w)) and parte(w, base + Vector2(-7, 10)) == parte(v, base + Vector2(-7, 10)), "%s: igual depois de salvar e abrir" % nome)
		w.queue_free()
		conferir(martelo(v, base + Vector2(-7, 10)) and estradas(v).is_empty(), "%s: a segunda martelada tira o esquerdo" % nome)
		v.queue_free()
		await process_frame
	# Curva aberta não separa, e o Shift tira só 5 m.
	var v = await ilha()
	var base: Vector2 = lugar(v)
	rua(v, [Vector2(-9, 0)] .map(func(p): return base + p) + curva(Vector2(-9, 1), 9.0, 1.0).map(func(p): return base + p) + [base + Vector2(8, 10)])
	var inteira := parte(v, base + Vector2(4, 10))
	conferir(inteira.size() == 3 and inteira[0] == 0.0 and inteira[1] == inteira[2], "Curva aberta: uma parte só (%s)" % str(inteira))
	v.construcao.demolicao.so_pedaco_forcado = true
	var pedaco := parte(v, base + Vector2(4, 10))
	conferir(pedaco.size() == 3 and pedaco[1] - pedaco[0] <= 8.0, "Com Shift, só o pedaço (%s)" % str(pedaco))
	v.queue_free()
	await process_frame

# Estrada em obra no cruzamento: a demolição da vizinha só refaz o desenho dela.
func testar_em_obra() -> void:
	var v = await ilha()
	var base: Vector2 = lugar(v)
	rua(v, [base, base + Vector2(0, 18)])
	var o := rua(v, [base + Vector2(0, 9), base + Vector2(12, 9)], 1)
	var m = v.rotinas.moradores[0]
	m.obra = o
	m.trecho = 1
	m.estado = "construir"
	var antes := [o.feitos.duplicate(), o.pagos.duplicate(), o.feito, o.placa, o.modelo]
	conferir(martelo(v, base + Vector2(0, 4)), "Sai a vizinha até o cruzamento")
	conferir(v.construcao.historico.any(func(k): return is_same(k, o)) and o in v.construcao.obras and antes == [o.feitos, o.pagos, o.feito, o.placa, o.modelo], "A obra continua a mesma: trechos feitos, madeira paga e barra")
	conferir(is_same(m.obra, o) and m.estado == "construir" and m.trecho == 1, "Quem trabalhava nela continua")
	var faixa: MeshInstance3D = o.modelo.get_child(0)
	conferir(range(o.trechos).all(func(k): return o.superficies[k] < 0 or faixa.get_surface_override_material(o.superficies[k]) == o.pisos[k]), "Cada trecho com a cor do andamento dele")
	Pronta.terminar_rua(v, o)
	conferir(o not in v.construcao.obras and faixa.mesh.get_surface_count() == 1 and calcamento(v)[0] == 0, "E termina normalmente (%d superfícies, %s)" % [faixa.mesh.get_surface_count(), calcamento(v)])
	v.queue_free()
	await process_frame

# Altura do calçamento em cima do ponto, INF sem calçamento.
func faixa_em(tris: Array, q: Vector2) -> float:
	var alto := -INF
	for t in tris:
		if t[1].has_point(q) and Geometry2D.point_is_inside_triangle(q, t[0][0], t[0][1], t[0][2]):
			alto = maxf(alto, t[2].intersects_ray(Vector3(q.x, 60, q.y), Vector3.DOWN).y)
	return alto if is_finite(alto) else INF

func niveis(v) -> Array:
	return estradas(v).map(func(o): return v.construcao.demolicao.nivel_de(o))

# Jean, 26 dez (print): os aldeões andavam com as pernas dentro da estrada. Cada rua saindo de outra subia um fio a mais,
# sem fim, e eles pisam no chão embaixo dela. Uma rede puxada uma da outra, em ziguezague.
func testar_rede() -> void:
	var v = await ilha()
	var c = v.construcao
	var base: Vector2 = lugar(v)
	var fila := [Vector2(-9, 0)]
	for k in 5:
		fila.append_array([Vector2(8 if k % 2 == 0 else -8, k * 4), Vector2(8 if k % 2 == 0 else -8, k * 4 + 4)])
	for k in fila.size() - 1:
		rua(v, [base + fila[k], base + fila[k + 1]])
	var tris := triangulos(v)
	var fundo := 0.0
	var raso := INF
	for o in estradas(v):
		for ponto in c.amostras(o.trilha):
			for lado in [-0.4, 0.0, 0.4]:
				var q: Vector2 = ponto[0] + ponto[1].orthogonal() * lado
				var acima: float = faixa_em(tris, q) - v.solo_em(Vector3(q.x, 0, q.y)).y
				if is_finite(acima):
					fundo = maxf(fundo, acima)
					raso = minf(raso, acima)
	conferir(estradas(v).size() == 10 and niveis(v).max() <= 2, "Dez ruas, uma saindo da outra, sem subir a cada emenda %s" % [niveis(v)])
	conferir(fundo < 0.12 and raso > 0.0, "Calçamento rente ao chão, sem grama por cima (de %.3f a %.3f m)" % [raso, fundo])
	# Quem anda, o Tutu e a aura (que usa a posição do corpo): os pés no máximo uns centímetros dentro da faixa.
	var r = v.rotinas
	var m = r.moradores[0]
	var de: Vector2 = c.cidade(base.x + fila[8].x, base.y + fila[8].y)
	var ate: Vector2 = c.cidade(base.x + fila[9].x, base.y + fila[9].y)
	m.corpo.position = v.solo_em(Vector3(de.x, 0, de.y))
	m.estado = "passear"
	m.caminho = PackedVector2Array([ate])
	m.ultimo_ponto = de
	var pior := 0.0
	var medidas := 0
	for i in 60 * 30:
		if m.caminho.is_empty():
			break
		r.andar(m, 1.0 / 60)
		var y := faixa_em(tris, r.plano(m.corpo.position))
		if i % 10 == 0 and is_finite(y):
			medidas += 1
			pior = maxf(pior, y - m.corpo.position.y)
	conferir(medidas > 20 and pior < 0.10, "Aldeão atravessa a última rua com os pés à mostra (%.3f m em %d medidas)" % [pior, medidas])
	var t = v.tutu
	var meio := de.lerp(ate, 0.5)
	t.por_em(meio, 0.0)
	conferir(faixa_em(tris, meio) - t.corpo.position.y < 0.10, "O Tutu também")
	# Tirar uma do meio refaz a altura das seguintes que mudam junto, igual ao que o save abre.
	for p in [[Vector2(0, 0), 0], [Vector2(0, 8), 0]]:
		conferir(martelo(v, base + p[0]), "Martelo na rede")
		var w = await salvar_e_abrir(v)
		var agora := calcamento(v)
		conferir(agora[0] == 0 and agora[1] <= 4 and niveis(v) == niveis(w) and iguais(malhas(v), malhas(w)), "Rede igual depois de salvar e abrir (%s, %s, %s)" % [agora, niveis(v), niveis(w)])
		w.queue_free()
	v.queue_free()
	await process_frame

func testar() -> void:
	seed(7)
	var pedidos := OS.get_cmdline_user_args()
	if pedidos.is_empty() or "clique" in pedidos:
		await testar_clique()
	if pedidos.is_empty() or "partes" in pedidos:
		await testar_partes()
	if pedidos.is_empty() or "obra" in pedidos:
		await testar_em_obra()
	if pedidos.is_empty() or "rede" in pedidos:
		await testar_rede()
	var todos := casos()
	for nome in todos:
		if not pedidos.is_empty() and nome not in pedidos:
			continue
		var v = await ilha()
		var base = lugar(v)
		if base == null:
			conferir(false, "Lugar livre para " + nome)
			break
		var ruas: Array = todos[nome][0]
		for i in ruas.size():
			var ultima: bool = todos[nome].size() > 2 and i > 0
			rua(v, ruas[i].map(func(p): return base + p), todos[nome][2] if ultima else 99)
		var antes := calcamento(v)
		conferir(antes[0] == 0, "%s: inteiro antes do martelo (%s)" % [nome, str(antes)])
		var aberta = await salvar_e_abrir(v)
		conferir(iguais(malhas(v), malhas(aberta)), "%s: rua certa não muda ao abrir o save" % nome)
		aberta.queue_free()
		var n := 0
		for p in todos[nome][1]:
			n += 1
			var saiu := martelo(v, base + p)
			var agora := calcamento(v)
			conferir(saiu and agora[0] == 0 and agora[1] <= antes[1] + 4, "%s, martelada %d: sem buraco nem ladrilho dobrado (%s)" % [nome, n, str(agora)])
			var w = await salvar_e_abrir(v)
			var depois := calcamento(w)
			conferir(depois[0] == 0 and iguais(malhas(v), malhas(w)), "%s, martelada %d: igual depois de salvar e abrir (%s)" % [nome, n, str(depois)])
			w.queue_free()
			await process_frame
		v.queue_free()
		await process_frame
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
