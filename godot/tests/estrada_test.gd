extends SceneTree

# Jean, 23 dez (print): continuando a rua reto pela ponta, só com grama na frente, o jogo recusava com
# "Passa por cima de construção ou de rua". O lote de casa girada era medido pela caixa alinhada ao mundo,
# e o canto dessa caixa chegava no eixo da rua. Agora vale o lote de verdade, girado com a casa.
# Rodar: godot --headless --path godot --script res://tests/estrada_test.gd

var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").mapa_de_partida = 4 # a vila que nasce pronta; começar do zero é da comeco_test
	testar.call_deferred()

func p3(v, q: Vector2):
	return v.solo_em(Vector3(q.x, 0, q.y))

# Estrada pela ferramenta: começa em `a` e segue a mão pelos pontos, sem confirmar.
func puxar(v, a: Vector2, caminho: Array) -> void:
	var c = v.construcao
	c.cancelar()
	c.selecionar("Estrada")
	var ponta = c.ponta_perto(a)
	c.inicio = ponta.ponto if ponta != null else a
	c.direcao_inicial = ponta.direcao if ponta != null else Vector2.ZERO
	c.trilha = PackedVector2Array([c.inicio])
	for q in caminho:
		c.atualizar(p3(v, q))

func predio(v, tipo: String, q: Vector2, giro = null) -> Dictionary:
	var c = v.construcao
	c.cancelar()
	c.selecionar(tipo)
	if giro != null:
		c.giro_manual = true
		c.angulo = giro
	c.atualizar(p3(v, q))
	var o := {}
	if c.local_livre:
		c.confirmar()
		o = c.obras.back()
	c.cancelar()
	return o

# Some com a obra sem passar pelo martelo: só o lote e a lista importam aqui.
func tirar(v, o: Dictionary) -> void:
	var c = v.construcao
	c.demolicao.tirar_dos_fixos(o.lote)
	c.obras.erase(o)
	c.historico.erase(o)
	o.placa.queue_free()
	o.canteiro.queue_free()
	o.modelo.queue_free()

# Distância do ponto ao quadrado de verdade do prédio (0 dentro), pelos cantos do próprio nó.
func ate_o_predio(predio: Node3D, raio: float, p: Vector2) -> float:
	var cantos := PackedVector2Array()
	for q in [Vector3(-raio, 0, -raio), Vector3(raio, 0, -raio), Vector3(raio, 0, raio), Vector3(-raio, 0, raio)]:
		var g: Vector3 = predio.global_transform * q
		cantos.append(Vector2(g.x, g.z))
	if Geometry2D.is_point_in_polygon(p, cantos):
		return 0.0
	var menor := INF
	for k in 4:
		menor = minf(menor, p.distance_to(Geometry2D.get_closest_point_to_segment(p, cantos[k], cantos[(k + 1) % 4])))
	return menor

func terminar(v, o: Dictionary) -> void:
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)

func testar() -> void:
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	v.mapa = 2
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	var c = v.construcao
	v.rotinas.preparar_mapa()
	v.cidade.estoque.madeira = 200
	v.cidade.estoque.pedra = 100
	# A rua estreita emendada na ponta da rua larga de pedra, como no print.
	var pedra: Dictionary = c.vias[0]
	var eixo: Vector2 = pedra.b.direction_to(pedra.a)
	var n := eixo.orthogonal()
	puxar(v, pedra.a, [pedra.a + eixo * 5, pedra.a + eixo * 15.3])
	conferir(c.local_livre, "Rua estreita sai da ponta da rua larga")
	c.confirmar()
	c.cancelar()
	var rua: Dictionary = c.obras.back()
	var fim: Vector2 = rua.trilha[-1]
	c.trabalhar(rua, rua.total, true)
	var hm: float = c.fichas["Casa"].raio_mundo()
	var d: float = c.MEIA_LARGURA + c.AFASTAMENTO_DA_RUA + hm
	# 1. Obras dos dois lados, do meio da rua até passando da ponta: prolongar reto sempre passa.
	var retas := []
	for k in 19:
		var ao_longo := -3.0 + k * 0.25
		var feitas := []
		for lado in [-1.0, 1.0]:
			feitas.append(predio(v, "Casa", fim + eixo * ao_longo + n * lado * d))
		for comp in [5.3, 10.3]:
			puxar(v, fim, [fim + eixo * 2.0, fim + eixo * comp])
			if feitas.any(func(o): return o.is_empty()) or not c.local_livre:
				retas.append([ao_longo, comp, c.motivo])
			c.cancelar()
		for o in feitas:
			if not o.is_empty():
				tirar(v, o)
	print("recusadas: ", retas)
	conferir(retas.is_empty(), "Prolongar reto pela ponta com obras dos dois lados")
	# 2. Duas fileiras, uma pronta e outra em obra. Em cada direção e nas curvas, o trecho só é recusado
	# por construção onde a faixa encosta num prédio de verdade.
	var casas := []
	for ao_longo in [-6.5, -1.0, 4.5]:
		for lado in [-1.0, 1.0]:
			# Com a porta pra rua e sem o ímã, que só conhece a rua já feita.
			c.sem_ima = true
			var o := predio(v, "Casa", fim + eixo * ao_longo + n * lado * d, atan2(-n.x * lado, -n.y * lado))
			c.sem_ima = false
			if o.is_empty():
				print("sem lugar ", ao_longo, " ", lado)
				continue
			if lado > 0:
				terminar(v, o)
			casas.append(o.modelo)
	conferir(casas.size() == 6, "Fileiras de casas dos dois lados")
	var errados := []
	var recusas := 0
	var livres := 0
	for graus in range(-90, 91, 15):
		for abertura in [0, 30, -30]:
			var rumo: Vector2 = eixo.rotated(deg_to_rad(graus))
			puxar(v, fim, [fim + rumo * 3.3, fim + rumo * 6.0 + rumo.rotated(deg_to_rad(abertura)) * 6.0])
			for a in c.amostras(c.trilha):
				var dist := INF
				for casa in casas:
					dist = minf(dist, ate_o_predio(casa, c.fichas["Casa"].raio, a[0]))
				c.direcao_atual = a[1]
				var bom: bool = c.livre(a[0], c.MEIA_LARGURA, true)
				if dist < c.MEIA_LARGURA - 0.01:
					recusas += 1
					if bom:
						errados.append([graus, abertura, dist, "passou por cima"])
				elif dist > c.MEIA_LARGURA * sqrt(2.0) + 0.01:
					livres += 1
					if not bom:
						errados.append([graus, abertura, dist, "recusou na grama"])
	print("pontos em prédio ", recusas, ", na grama ", livres, ", errados ", errados)
	conferir(errados.is_empty() and recusas > 20 and livres > 100, "Só recusa onde encosta no prédio de verdade, em ângulo e em curva")
	puxar(v, fim, [fim + eixo * 2.0, fim + eixo * 12.3])
	conferir(c.local_livre, "Reto entre as duas fileiras passa")
	# 3. Por cima de casa pronta, de casa em obra e atravessando rua continua recusado.
	var barrou := []
	for casa in [casas[2], casas[3]]:
		var alvo := Vector2(casa.position.x, casa.position.z)
		var lado := signf((alvo - fim).dot(n))
		puxar(v, fim, [fim + n * lado * 2.0, fim + n * lado * 9.3])
		barrou.append(not c.local_livre and c.motivo == tr("MOTIVO_CONSTRUCAO"))
	conferir(barrou == [true, true], "Por cima de casa pronta ou em obra não passa")
	var meio := fim - eixo * 3.7
	c.cancelar()
	c.selecionar("Estrada")
	c.inicio = meio - n * 8.0
	c.trilha = PackedVector2Array([c.inicio])
	for k in range(1, 17):
		c.atualizar(p3(v, meio + n * (k - 8.0)))
	conferir(not c.local_livre and c.motivo != "", "Atravessar a rua não passa (%s)" % c.motivo)
	# 4. Os aldeões constroem o prolongamento entre as fileiras até o fim.
	for o in c.obras.duplicate():
		terminar(v, o)
	puxar(v, fim, [fim + eixo * 2.0, fim + eixo * 10.3])
	c.confirmar()
	c.cancelar()
	var nova: Dictionary = c.obras.back()
	v.set_physics_process(true)
	var passos := 0
	while nova in c.obras and passos < 60 * 150:
		await physics_frame
		passos += 1
	conferir(nova.tipo == "Estrada" and nova not in c.obras, "Aldeões terminam o trecho entre as casas (%d s)" % (passos / 60))
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
