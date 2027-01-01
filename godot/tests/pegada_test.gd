extends SceneTree

# Pegar com a mão inteira (Jean, 30 dez): do começo da palma à ponta dos dedos, em qualquer ângulo; com dois, o mais central;
# à vista primeiro, nunca através de prédio; e o clique pega o que já estava aceso.
# Rodar: godot --headless --path godot --script res://tests/pegada_test.gd -- [casos]
const Pronta = preload("res://vila_pronta.gd")
const Opcoes = preload("res://opcoes.gd")
const Escala = preload("res://escala.gd")
const Pegada = preload("res://pegada.gd")
const DT := 1.0 / 60
const INCLINACOES := [0.2, 0.45, 0.8, 1.15, 1.4]
const DISTANCIAS := [8.0, 20.0, 40.0, 80.0]
var sucesso := true
var v
var c
var gente: Node3D
var outro: Node3D

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	testar.call_deferred()

func testar() -> void:
	seed(7)
	root.size = Vector2i(1440, 810)
	Opcoes.caminho = "user://teste-pegada.cfg"
	Opcoes.valores = {}
	v = load("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.set_process(false)
	v.som.button_pressed = true
	for i in 3:
		await physics_frame
	v.rotinas.preparar_mapa()
	c = v.construcao
	Pronta.povoar(v)
	v.alcance.livre = true
	v.tutu.espera = 9999.0
	v.tutu.corpo.position = v.solo_em(Vector3(-60, 0, 30))
	gente = v.rotinas.moradores[0].corpo
	outro = v.rotinas.moradores[1].corpo
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["area_desenhada", "pega", "central", "predio", "no_dedo", "recados", "voando", "custo"]:
		if pedidos.is_empty() or caso in pedidos:
			limpar()
			call(caso)
	limpar()
	v.free()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func limpar() -> void:
	c.cancelar()
	v.ancora = null
	v.segurado = null
	v.na_mao = false
	v.destacar(null)
	# Ninguém por perto: cada caso põe quem precisa.
	for m in v.rotinas.moradores:
		m.corpo.position = v.solo_em(Vector3(-60, 0, 20 + m.corpo.get_index() % 7))

func na_tela(q: Vector3) -> Vector2:
	return v.camera.unproject_position(q)

func olhar(p: Vector3, longe: float, altura: float, giro: float) -> void:
	v.alvo = p
	v.distancia = longe
	v.inclinacao = altura
	v.giro = giro
	v.atualizar_camera()

func quadro(quantos := 1) -> void:
	for i in quantos:
		v.tempo += DT
		v.congelado_ate_mexer = false
		var chao = v.terreno()
		if v.segurado == null:
			v.destacar(v.pegada.mirar(chao) if chao != null else null)
		v.mao.atualizar(v, chao, DT)

func clicar(aperta: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = aperta
	e.position = v.cursor
	v.mouse(e)

func area() -> PackedVector2Array:
	return v.mao.area_na_tela(na_tela(v.terreno()))

# O chão que aparece no ponto `p` da tela.
func chao_em(p: Vector2) -> Vector3:
	var antes: Vector2 = v.cursor
	v.cursor = p
	var q = v.terreno_sob_o_cursor()
	v.cursor = antes
	return q

# Um campo aberto, sem árvore, pedra nem prédio a menos de 14 m.
var _aberto = null
func aberto() -> Vector3:
	if _aberto != null:
		return _aberto
	for raio in range(22, 70, 4):
		for k in 24:
			var p = v.solo_em(v.centro_da_praca() + Vector3(raio, 0, 0).rotated(Vector3.UP, TAU * k / 24))
			if p == null or p.y < 2.0 or v.mouse_na_interface():
				continue
			if v.rotinas.reservas.keys().any(func(n): return n.position.distance_to(p) < 14.0) or c.prontos.keys().any(func(n): return n.position.distance_to(p) < 16.0):
				continue
			_aberto = p
			return p
	return v.centro_da_praca()

# A área segue a mão desenhada: palma e dedos dentro, pulso e bracelete fora, em todo ângulo e distância.
func area_desenhada() -> void:
	var errados := []
	for longe in DISTANCIAS:
		for i in INCLINACOES.size():
			olhar(aberto(), longe, INCLINACOES[i], 0.5 + 1.3 * i)
			v.cursor = Vector2(720, 400)
			quadro(40)
			var mao: Transform3D = v.mao.ossos.global_transform
			var meio := Pegada.centro_de(area())
			# Um fio de folga: a junta é a própria borda.
			var dela := PackedVector2Array(Array(area()).map(func(p): return meio + (p - meio) * 1.02))
			var pulso := Geometry2D.is_point_in_polygon(na_tela(mao * Vector3(0, 0, 1.7)), dela)
			var palma := Geometry2D.is_point_in_polygon(na_tela(mao * Vector3(0, 0, 0.3)), dela)
			var dedos := 0
			for k in 5:
				dedos += int(Geometry2D.is_point_in_polygon(na_tela(mao * v.mao.ossos.get_bone_global_pose(3 * k + 2).origin), dela))
			if pulso or not palma or dedos < 5:
				errados.append([longe, INCLINACOES[i], pulso, palma, dedos])
	conferir(errados.is_empty(), "A área vai do começo da palma à ponta dos dedos %s" % [errados])

# Gente, pedra, árvore e pilha no meio da palma, longe do dedo: acende, e o clique pega. Debaixo do pulso, não.
func pega() -> void:
	var livres: Array = v.rotinas.reservas.keys()
	var pedra: Node3D = livres.filter(func(n): return n.scene_file_path.ends_with("/pedra.glb") and not v.pesada_demais(n))[0]
	var arvore: Node3D = livres.filter(func(n): return n.scene_file_path.ends_with("/arvore.glb"))[0]
	if v.lenha.pilhas.is_empty():
		v.lenha.empilhar(v.solo_em(v.centro_da_praca() + Vector3(20, 0, -14)), 12)
	var pilha: Node3D = v.lenha.pilhas.keys()[0]
	var lugar := aberto()
	for par in [["aldeão", gente], ["pedra", pedra], ["árvore", arvore], ["pilha", pilha]]:
		var n: Node3D = par[1]
		var volta: Vector3 = n.position
		var acesos := 0
		var pegos := 0
		var so_o_dedo := 0
		var no_pulso := 0
		var vezes := 0
		for longe in DISTANCIAS:
			for i in INCLINACOES.size():
				n.position = Vector3(-60, 3, 30)
				v.destacar(null)
				olhar(lugar, longe, INCLINACOES[i], 0.5 + 1.3 * i)
				v.cursor = Vector2(720, 400)
				quadro(40)
				vezes += 1
				var meio := Pegada.centro_de(area())
				n.position = chao_em(meio)
				var chao: Vector3 = v.terreno()
				so_o_dedo += int(v.escolher(chao) == n)
				quadro(30)
				acesos += int(v.iluminado == n)
				clicar(true)
				pegos += int(v.segurado == n)
				v.segurado = null
				v.ancora = null
				v.na_mao = false
				v.destacar(null)
				# Abaixo do pulso, fora da mão.
				n.position = Vector3(-60, 3, 30)
				quadro(20)
				var mao: Transform3D = v.mao.ossos.global_transform
				var topo: float = na_tela(mao * Vector3(0, 0, 1.0)).distance_to(v.cursor)
				var rumo: Vector2 = (na_tela(mao * Vector3(0, 0, 2.0)) - v.cursor).normalized()
				if n != arvore and INCLINACOES[i] > 0.6:
					var h: float = v.caixas[n].size[v.caixas[n].size.max_axis_index()] * n.scale.y
					var px: float = h * 810.0 / (2.0 * tan(deg_to_rad(v.camera.fov) / 2.0) * longe)
					n.position = chao_em(v.cursor + rumo * (topo + px * 1.6))
					quadro(20)
					no_pulso += int(v.iluminado == n)
		n.position = volta
		conferir(acesos == vezes and pegos == vezes, "%s na palma acende e vem no clique: %d e %d de %d (só com o dedo seriam %d)" % [par[0], acesos, pegos, vezes, so_o_dedo])
		conferir(no_pulso == 0, "%s depois do pulso não acende (%d)" % [par[0], no_pulso])

# Dois na mão: o mais central, e a criança do lado do adulto também, cada um na sua vez.
func central() -> void:
	var certos := 0
	var vezes := 0
	v.caixas[outro] = v.CAIXA_CRIANCA
	var tamanho := outro.scale
	outro.scale *= 0.6
	for longe in [20.0, 40.0]:
		for i in INCLINACOES.size():
			for troca in [false, true]:
				limpar()
				olhar(aberto(), longe, INCLINACOES[i], 0.5 + 1.3 * i)
				v.cursor = Vector2(720, 400)
				quadro(40)
				var meio := Pegada.centro_de(area())
				var lado: Vector2 = Vector2(area()[0].distance_to(meio), 0) * 0.7
				var no_centro := outro if troca else gente
				var do_lado := gente if troca else outro
				no_centro.position = chao_em(meio)
				do_lado.position = chao_em(meio + lado)
				# O meio do corpo de cada um no lugar, e não o pé.
				no_centro.position = chao_em(meio + meio - na_tela(no_centro.to_global(v.caixas[no_centro].get_center())))
				do_lado.position = chao_em(meio + lado + meio + lado - na_tela(do_lado.to_global(v.caixas[do_lado].get_center())))
				quadro(30)
				vezes += 1
				certos += int(v.iluminado == no_centro)
				# Parado, não fica trocando de um pro outro.
				var antes: Node3D = v.iluminado
				for k in 120:
					quadro()
					if v.iluminado != antes:
						certos -= 100
	v.caixas[outro] = v.CAIXA_ALDEAO
	outro.scale = tamanho
	conferir(certos == vezes, "Com dois na mão, o mais central, sem ficar trocando: %d de %d" % [certos, vezes])

# Nada sai de trás de prédio. O que está à vista ganha do que está atrás da copa.
func predio() -> void:
	var casa: Node3D = c.casas_em_ordem()[0]
	var atras := 0
	var frente := 0
	var vezes := 0
	for altura in [0.15, 0.25, 0.35]:
		for giro in [0.4, 2.0, 4.0]:
			limpar()
			olhar(casa.global_position + Vector3.UP, 20.0, altura, giro)
			var fundo: Vector3 = ((casa.global_position - v.camera.global_position) * Vector3(1, 0, 1)).normalized()
			for dir in [1.0, -1.0]:
				gente.position = v.solo_em(casa.global_position + fundo * 4.2 * dir)
				var p := na_tela(gente.global_position + Vector3.UP * 0.6)
				v.cursor = p - Vector2(0, 30)
				quadro(30)
				if dir > 0:
					vezes += 1
					var alvo: Node3D = v.iluminado
					var visto: bool = not c.atras_de_predio(gente.global_position + Vector3.UP * 0.7) or not c.atras_de_predio(gente.global_position + Vector3.UP * 1.2)
					atras += int(alvo == gente and not visto)
				else:
					frente += int(v.iluminado == gente)
	# Atrás da copa, no centro da palma, perde pra árvore, que está à vista.
	limpar()
	var arvore: Node3D = v.rotinas.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/arvore.glb"))[0]
	var volta: Vector3 = arvore.position
	olhar(aberto(), 24.0, 0.8, 0.5)
	v.cursor = Vector2(720, 400)
	quadro(40)
	var meio := Pegada.centro_de(area())
	var rumo: Vector3 = ((aberto() - v.camera.global_position) * Vector3(1, 0, 1)).normalized()
	gente.position = chao_em(meio)
	arvore.position = v.solo_em(gente.position - rumo * 1.8)
	quadro(20)
	conferir(v.iluminado == arvore, "Gente escondida atrás da árvore: vem a árvore, que se vê")
	arvore.position = v.solo_em(gente.position + rumo * 1.8)
	v.destacar(null)
	quadro(20)
	conferir(v.iluminado == gente, "Na frente da árvore, mais central, vem a gente")
	arvore.position = volta
	conferir(atras == 0, "Gente atrás da casa não vem através dela (%d de %d)" % [atras, vezes])
	conferir(frente == vezes, "Na frente da casa, na palma, vem (%d de %d)" % [frente, vezes])

# Com o dedo em cima do Tutu, do mural ou do trigo no ponto, o clique é deles mesmo com gente na palma.
func no_dedo() -> void:
	var casa: Node3D = c.casas_em_ordem()[0]
	var tutu_antes: Vector3 = v.tutu.corpo.position
	v.tutu.corpo.position = aberto()
	olhar(aberto(), 30.0, 0.9, 0.5)
	v.cursor = na_tela(v.tutu.corpo.position + Vector3.UP)
	quadro(40)
	gente.position = chao_em(Pegada.centro_de(area()) + Vector2(0, 10))
	quadro(20)
	conferir(v.tutu.apontado(v.terreno()) and v.iluminado != gente, "Dedo no Tutu: vale o Tutu")
	v.tutu.corpo.position = tutu_antes
	quadro(20)
	conferir(v.iluminado == gente, "Sem ele ali, vem o aldeão da palma")
	c.selecionar("Demolir")
	conferir(c.tipo == "Demolir" and not v.segurado, "Com o martelo, a mão não pega")
	c.cancelar()

# Longe demais ou pesada demais: só com o dedo em cima, pra dar o recado, e sem tomar o lugar de quem dá pra pegar.
func recados() -> void:
	var pedra: Node3D = v.rotinas.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb"))[0]
	var antes: Vector3 = pedra.position
	var tamanho := pedra.scale
	pedra.scale = Vector3.ONE * 1.6
	olhar(aberto(), 30.0, 0.9, 0.5)
	v.cursor = Vector2(720, 400)
	quadro(40)
	var longe_do_dedo := Pegada.centro_de(area())
	pedra.position = chao_em(longe_do_dedo)
	while v.escolher(v.terreno()) == pedra:
		longe_do_dedo.y += 4
		pedra.position = chao_em(longe_do_dedo)
	quadro(20)
	conferir(v.pesada_demais(pedra) and v.iluminado == null, "Pedra pesada na palma não acende")
	v.cursor = na_tela(pedra.position)
	quadro(20)
	conferir(v.iluminado == pedra, "Com o dedo nela, acende pra dar o recado")
	gente.position = chao_em(Pegada.centro_de(area()) + Vector2(25, 0))
	quadro(20)
	conferir(v.iluminado == gente, "Com gente na palma, vem a gente")
	pedra.position = antes
	pedra.scale = tamanho

# O que ainda está caindo também vem com a palma.
func voando() -> void:
	olhar(aberto(), 30.0, 0.9, 0.5)
	v.cursor = Vector2(720, 400)
	quadro(40)
	gente.position = chao_em(Pegada.centro_de(area())) + Vector3.UP * 1.0
	v.voos[gente] = Vector3.ZERO
	quadro(2)
	conferir(v.iluminado == gente, "Aldeão no ar acende na palma")
	clicar(true)
	conferir(v.segurado == gente and v.pego_no_ar and gente not in v.voos, "E o clique pega ele no ar")
	v.segurado = null
	v.voos.clear()

# 300 moradores na vila, a câmera baixa e a mão no meio deles.
func custo() -> void:
	while v.rotinas.moradores.size() + extras < 300:
		v.criar_aldeao(v.solo_em(v.centro_da_praca() + Vector3(randf_range(-30, 30), 0, randf_range(-30, 30))))
		extras += 1
	for altura in [0.35, 0.9]:
		olhar(v.centro_da_praca(), 40.0, altura, 0.4)
		v.cursor = Vector2(720, 420)
		quadro(20)
		var antes := 0
		var agora := 0
		for i in 200:
			v.cursor.x += 1
			var chao: Vector3 = v.terreno()
			var t := Time.get_ticks_usec()
			v.escolher(chao)
			antes += Time.get_ticks_usec() - t
			t = Time.get_ticks_usec()
			v.destacar(v.pegada.mirar(chao))
			agora += Time.get_ticks_usec() - t
			v.mao.atualizar(v, chao, DT)
		print("Mirar com 300 moradores: %.3f ms por quadro, era %.3f" % [agora / 200000.0, antes / 200000.0])
var extras := 0
