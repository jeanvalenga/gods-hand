extends SceneTree

# A mão sempre em cima do mouse (Jean, 30 dez): em qualquer inclinação e distância da câmera, a ponta dos dedos, o cristal do
# cinzel e a cabeça do martelo ficam no ponto do mouse na tela, na frente do que está ali, e o que acende é o que está
# debaixo deles. Segurando algo, a queda continua no mouse.
# Rodar: godot --headless --path godot --script res://tests/mao_no_mouse_test.gd -- [casos]
const Pronta = preload("res://vila_pronta.gd")
const Opcoes = preload("res://opcoes.gd")
const Ponteiro = preload("res://ponteiro.gd")
const DT := 1.0 / 60
const INCLINACOES := [0.12, 0.2, 0.35, 0.6, 1.0, 1.4]
const DISTANCIAS := [6.0, 14.0, 30.0, 80.0]
# Até quantos pontos de tela (de 810 de altura) o contato pode ficar do mouse.
const LIMITE := 6.0
var sucesso := true
var v
var c
var ponteiro_do_jogo

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	testar.call_deferred()

func testar() -> void:
	seed(11)
	root.size = Vector2i(1440, 810)
	Opcoes.caminho = "user://teste-mao-no-mouse.cfg"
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
	v.deus.conhecimentos.append_array(c.MELHORIAS.keys())
	v.alcance.livre = true
	v.tutu.espera = 9999.0
	v.tutu.animacao.posar("", true)
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["varrer", "inteira", "acende", "atras", "sem_tremer", "puxando", "segurando", "custo"]:
		if pedidos.is_empty() or caso in pedidos:
			call(caso)
			limpar()
	v.free()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func limpar() -> void:
	c.cancelar()
	v.ancora = null
	v.segurado = null
	v.destacar(null)
	v.lendo = null

func na_tela(q: Vector3) -> Vector2:
	return v.camera.unproject_position(q)

func olhar(p: Vector3, longe: float, altura: float, giro: float) -> void:
	v.alvo = p
	v.distancia = longe
	v.inclinacao = altura
	v.giro = giro
	v.atualizar_camera()

# O quadro do jogo que interessa aqui, com o mundo parado: o que acende, a ferramenta e a mão.
func quadro() -> void:
	v.tempo += DT
	v.congelado_ate_mexer = false
	var chao = v.terreno()
	v.lendo = v.lendo_desejo()
	if c.tipo == "" and v.ancora == null and v.segurado == null:
		v.destacar(v.pegada.mirar(chao) if chao != null and v.lendo == null else null)
	elif c.tipo == c.CINZEL:
		c.cinzel.apontar(chao)
	elif c.tipo == c.MARTELO:
		c.demolicao.apontar(chao)
	v.mao.atualizar(v, chao, DT)

func levar(p: Vector2, quadros := 40) -> void:
	v.cursor = p
	for i in quadros:
		quadro()

# A ponta desenhada: o meio das pontas dos dedos, a ponta do cristal ou a cabeça do martelo, medidas na malha.
func ponta() -> Vector3:
	if c.tipo == c.CINZEL:
		var cristal: MeshInstance3D = v.mao.cinzel.get_node("Cristal")
		return cristal.global_transform * Vector3(cristal.get_aabb().end.x, cristal.get_aabb().get_center().y, cristal.get_aabb().get_center().z)
	if c.tipo == c.MARTELO:
		return v.mao.martelo.get_node("Cabeca").global_position
	return v.mao.ossos.global_transform * v.mao.PONTA

func alvos() -> Dictionary:
	var perto := func(nome: String) -> Node3D:
		var iguais: Array = v.rotinas.reservas.keys().filter(func(n): return nome in n.scene_file_path and n.visible)
		var praca: Vector3 = v.centro_da_praca()
		iguais.sort_custom(func(a, b): return a.position.distance_squared_to(praca) < b.position.distance_squared_to(praca))
		return iguais[0]
	var pilha: Node3D = null
	for n in v.lenha.pilhas:
		pilha = n
	if pilha == null:
		v.lenha.empilhar(v.solo_em(v.centro_da_praca() + Vector3(20, 0, -14)), 12)
		pilha = v.lenha.pilhas.keys().back()
	return {
		"casa": [c.casas_em_ordem()[0], [0.4, 1.5, 3.0]], "armazém": [v.armazens.locais.keys()[0], [0.5, 2.0, 3.5]],
		"árvore": [perto.call("arvore"), [0.6, 2.5, 4.0]], "Árvore dos Desejos": [v.desejos.no, [1.5, 6.0, 9.0]],
		"pilha": [pilha, [0.3]], "aldeão": [v.rotinas.moradores[0].corpo, [0.5, 0.9]], "chão": [null, [0.0]],
	}

const FERRAMENTAS := {"mão livre": "", "cinzel": "Melhorias", "martelo": "Demolir"}

func varrer() -> void:
	var lista := alvos()
	for nome_da_mao in FERRAMENTAS:
		var pior := 0.0
		var onde := ""
		var vistas := 0
		var dentro := 0
		var na_cara := 0.0
		for nome in lista:
			c.cancelar()
			if FERRAMENTAS[nome_da_mao] != "":
				c.selecionar(FERRAMENTAS[nome_da_mao])
			var n: Node3D = lista[nome][0]
			var base: Vector3 = n.global_position if n else v.solo_em(v.centro_da_praca() + Vector3(24, 0, 26))
			for longe in DISTANCIAS:
				for i in INCLINACOES.size():
					olhar(base + Vector3.UP, longe, INCLINACOES[i], 0.4 + 1.7 * i)
					for alto in lista[nome][1]:
						for lado in [0.0, 0.7]:
							var p := na_tela(base + Vector3.UP * alto + v.camera.global_basis.x * lado)
							if not Rect2(Vector2.ZERO, Vector2(root.size)).has_point(p):
								continue
							levar(p, 30)
							if not v.mao.mao.visible or v.mouse_na_interface():
								continue
							vistas += 1
							var d: float = na_tela(ponta()).distance_to(p)
							if d > pior:
								pior = d
								onde = "%s a %.0f m, %.2f" % [nome, longe, INCLINACOES[i]]
							# Na frente do que está ali: a linha até a ponta não passa por dentro de nada.
							var formas: Array = v.mao.desvio.formas(v.camera.global_position, v.terreno())
							dentro += int(v.mao.desvio.primeira(formas, v.camera.global_position, v.mao.ponto) > 0.0)
							# O tamanho dela na tela, do punho à ponta.
							var fundo: float = -(v.camera.global_transform.affine_inverse() * v.mao.mao.global_position).z
							na_cara = maxf(na_cara, v.mao.mao.scale.x * 4.6 / maxf(0.01, fundo))
		conferir(vistas > 150 and pior <= LIMITE, "Com %s a ponta fica no mouse: pior %.1f pontos (%s), em %d lugares" % [nome_da_mao, pior, onde, vistas])
		conferir(dentro == 0, "Com %s ela fica na frente do que toca (%d atrás)" % [nome_da_mao, dentro])
		conferir(na_cara < 0.5, "Com %s ela não tapa a tela (%.2f)" % [nome_da_mao, na_cara])

# A mão inteira, até o punho, cabe: nem a palma nem o punho entram em casa, copa, pilha ou morro. Num canto apertado com a
# câmera quase no chão ela ainda pode encostar o punho: vale mais do que vir parar na cara da câmera.
func inteira() -> void:
	var lista := alvos()
	for nome_da_mao in FERRAMENTAS:
		var nas_coisas := 0
		var fundo := 0.0
		var na_terra := 0.0
		var vezes := 0
		for nome in lista:
			c.cancelar()
			if FERRAMENTAS[nome_da_mao] != "":
				c.selecionar(FERRAMENTAS[nome_da_mao])
			var n: Node3D = lista[nome][0]
			var base: Vector3 = n.global_position if n else v.solo_em(v.centro_da_praca() + Vector3(24, 0, 26))
			for longe in [14.0, 30.0, 80.0]:
				for i in INCLINACOES.size():
					olhar(base + Vector3.UP, longe, INCLINACOES[i], 0.9 + 1.3 * i)
					for alto in lista[nome][1]:
						levar(na_tela(base + Vector3.UP * alto), 40)
						if not v.mao.mao.visible or v.mouse_na_interface() or (v.iluminado != null and not v.pegada.fora_do_dedo):
							continue
						vezes += 1
						var formas: Array = v.mao.desvio.formas(v.camera.global_position, v.terreno())
						var entrou := false
						for d in v.mao.embaixo_da_mao:
							var q: Vector3 = v.mao.ponto + d
							entrou = entrou or formas.any(func(f): return f.caixa != null and f.caixa.has_point(f.inversa * q))
							var terra = v.solo_em(q)
							if terra != null and terra.y - q.y > na_terra:
								na_terra = terra.y - q.y
								fundo = INCLINACOES[i]
						nas_coisas += int(entrou)
		conferir(vezes > 100 and nas_coisas <= vezes * 0.04, "Com %s a mão inteira passa pela frente das coisas (%d de %d dentro)" % [nome_da_mao, nas_coisas, vezes])
		conferir(na_terra < 0.3, "Com %s ela não afunda no chão (%.2f m a %.2f)" % [nome_da_mao, na_terra, fundo])

# Varrendo a tela com a câmera deitada, o que acende é o que está debaixo da ponta.
func acende() -> void:
	for nome in ["Melhorias", "Demolir"]:
		c.selecionar(nome)
		var certos := 0
		var errados := 0
		for altura in [0.12, 0.3, 0.7, 1.2]:
			for giro in 3:
				olhar(v.centro_da_praca() + Vector3.UP * 2.0, 45.0, altura, 0.3 + giro * 2.1)
				for x in range(120, 1400, 130):
					for y in range(200, 600, 70):
						levar(Vector2(x, y), 12)
						if v.terreno() == null or v.mouse_na_interface():
							continue
						var aceso: Node3D = c.cinzel.alvo if nome == "Melhorias" else c.demolicao.alvo.get("predio")
						if aceso == null:
							continue
						# A linha da câmera até a ponta, esticada, passa pelo lote do que acendeu, e a ponta está antes dele.
						var olho: Vector3 = v.camera.global_position
						var fim: Vector3 = olho + (v.mao.ponto - olho) * 60.0
						var chega = c.mira_no_lote(aceso, c.ficha_de(aceso).raio, false, fim)
						var ok: bool = chega != null and olho.distance_to(v.mao.ponto) < olho.distance_to(aceso.to_global(chega)) + 6.0
						certos += int(ok)
						errados += int(not ok)
		conferir(certos > 20 and errados == 0, "%s: o que acende está debaixo da ponta (%d certos, %d errados)" % [nome, certos, errados])
		c.cancelar()

# Com a câmera deitada, o que está escondido atrás do que o mouse aponta não acende.
func atras() -> void:
	var casa: Node3D = c.casas_em_ordem()[0]
	var m = v.rotinas.moradores[0].corpo
	var volta: Vector3 = m.position
	var giro: float = 0.4
	olhar(casa.global_position + Vector3.UP, 20.0, 0.12, giro)
	var fundo: Vector3 = (casa.global_position - v.camera.global_position) * Vector3(1, 0, 1)
	m.position = v.solo_em(casa.global_position + fundo.normalized() * 6.0)
	levar(na_tela(m.global_position + Vector3.UP * 0.5))
	conferir(v.escolher(v.terreno()) != m and v.iluminado != m and c.predio_no_raio(v.terreno()) == casa, "Gente atrás da casa não acende: vale a casa")
	m.position = v.solo_em(casa.global_position - fundo.normalized() * 6.0)
	levar(na_tela(m.global_position + Vector3.UP * 0.5))
	conferir(v.iluminado == m, "Na frente dela, acende")
	m.position = volta
	# Uma casa atrás da Árvore dos Desejos.
	var no: Vector3 = v.desejos.no.global_position
	var achou := 0
	var errou := 0
	for outra: Node3D in c.casas_em_ordem():
		var rumo: Vector3 = (no - outra.global_position) * Vector3(1, 0, 1)
		olhar(no + Vector3.UP * 4.0, 34.0, 0.12, atan2(rumo.x, rumo.z))
		var p := na_tela(outra.global_position + Vector3.UP * 1.2)
		for nome in ["Demolir", "Melhorias"]:
			c.selecionar(nome)
			levar(p, 20)
			if v.desejos.distancia_ate(v.terreno()) < v.camera.global_position.distance_to(outra.global_position):
				achou += 1
				errou += int(c.demolicao.alvo.has("predio") if nome == "Demolir" else c.cinzel.alvo != null)
			c.cancelar()
	conferir(achou >= 6 and errou == 0, "Casa atrás da copa da árvore da praça não é demolida nem melhorada sem querer (%d de %d)" % [errou, achou])

# O mouse passando devagar por casa, árvore e copa: na tela a ponta não sai dele, e parada a mão não treme.
func sem_tremer() -> void:
	var lista := alvos()
	var pior := 0.0
	var treme := 0.0
	for nome in ["casa", "árvore", "Árvore dos Desejos", "armazém"]:
		var base: Vector3 = lista[nome][0].global_position
		for altura in [0.12, 0.35, 0.9]:
			for tipo in ["", "Melhorias"]:
				c.cancelar()
				if tipo:
					c.selecionar(tipo)
				olhar(base + Vector3.UP * 2.0, 26.0, altura, 0.7)
				var meio := na_tela(base + Vector3.UP * 1.5)
				levar(meio - Vector2(330, 0), 30)
				for i in 165:
					levar(meio + Vector2(-330 + 4 * i, 0), 1)
					if v.mao.mao.visible and not v.mouse_na_interface():
						pior = maxf(pior, na_tela(v.mao.ponto).distance_to(v.cursor))
					if i % 33 == 32:
						for k in 40:
							quadro()
						var antes: float = v.mao.vem
						for k in 60:
							quadro()
							treme = maxf(treme, (antes - v.mao.vem) / v.distancia)
							antes = maxf(antes, v.mao.vem)
	conferir(pior < 12.0, "Passando por cima das coisas a ponta segue o mouse (pior %.1f pontos)" % pior)
	conferir(treme < 0.002, "Parada, ela não vai e volta (voltou %.4f da distância)" % treme)

# Puxando o mapa ela agarra o que está debaixo do mouse, sem passar pra trás.
func puxando() -> void:
	var casa: Node3D = c.casas_em_ordem()[0]
	for altura in [0.2, 0.9]:
		for em_casa in [true, false]:
			var q: Vector3 = casa.global_position + Vector3.UP * 1.5 if em_casa else v.solo_em(v.centro_da_praca() + Vector3(24, 0, 26))
			olhar(q, 26.0, altura, 0.4)
			levar(na_tela(q))
			v.ancora = v.terreno()
			var presa: Vector3 = v.ancora
			var pior := 0.0
			var salto := 0.0
			for i in 60:
				v.cursor += Vector2(2, 1)
				var plano := Plane(Vector3.UP, presa.y)
				v.mover_camera(presa - plano.intersects_ray(v.camera.position, v.camera.project_ray_normal(v.cursor)))
				v.atualizar_camera()
				var antes: float = v.mao.vem
				quadro()
				pior = maxf(pior, na_tela(v.mao.toca).distance_to(na_tela(presa)))
				if i > 20:
					salto = maxf(salto, absf(v.mao.vem - antes))
			var dedos := INF
			for i in 4:
				dedos = minf(dedos, na_tela(v.mao.ossos.global_transform * v.mao.ossos.get_bone_global_pose(i * 3 + 2).origin).distance_to(v.cursor))
			conferir(v.ancora == presa and pior < 1.0 and salto < 0.5 and dedos < 60.0, "Puxando o mapa %s a %.1f: a mão agarrada no mouse (%.1f pontos, dedos a %.0f, salto %.2f m)" % ["na casa" if em_casa else "no chão", altura, pior, dedos, salto])
			v.ancora = null

# Segurando algo, ela fica em cima do lugar da queda; subindo por uma casa com a câmera deitada, o cursor mostra o lugar.
func segurando() -> void:
	var pedra: Node3D = v.rotinas.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb") and not v.pesada_demais(n))[0]
	var volta: Vector3 = pedra.position
	v.segurado = pedra
	v.origem = pedra.position
	v.clique = Vector2.ZERO
	var fora := 0.0
	for altura in [0.12, 0.35, 1.0]:
		olhar(c.casas_em_ordem()[0].global_position, 26.0, altura, 0.4)
		for x in range(300, 1200, 180):
			for y in range(330, 560, 60):
				levar(Vector2(x, y), 40)
				var chao = v.terreno()
				if chao != null and v.mao.mao.visible and not v.mouse_na_interface():
					fora = maxf(fora, Vector2(pedra.position.x - chao.x, pedra.position.z - chao.z).length())
	conferir(fora < 0.1, "Segurando uma pedra, ela cai no ponto do mouse (%.2f m)" % fora)
	v.segurado = null
	pedra.position = volta

func custo() -> void:
	olhar(v.centro_da_praca(), 40.0, 0.35, 0.4)
	levar(Vector2(720, 420))
	var t := Time.get_ticks_usec()
	for i in 300:
		v.cursor.x += 1
		v.mao.atualizar(v, v.terreno(), DT)
	print("Mão: %.3f ms por quadro" % ((Time.get_ticks_usec() - t) / 300000.0))
