extends "res://tests/oficios_test.gd"

# Bugs pequenos (2 jan): um caso por item dos "Bugs raros" do backlog. Os do portão da creche e da boca da Pedreira ficam na
# quina_test e na tronco_no_portao_test.
# Rodar: godot --headless --path godot --script res://tests/bugs_test.gd [-- nome do caso]

func testar() -> void:
	var lista := {pilhas = pilhas_na_casa_vizinha, estrada = estrada_cortada, porta = saida_sem_destino, viuvos = viuvos_com_filhos,
		copa = copa_na_frente_do_tutu, cartao = cartao_com_dois_botoes, diagonal = mira_na_diagonal, freio = freio_no_save,
		pena = pena_no_save, campo = campo_sem_caminho, gravida = gravida_com_carga, celeiro = primeiro_celeiro, exausto = exausto_no_quarteirao,
		antigo = copia_do_antigo, fruta = fruta_no_celeiro, alto = pedra_de_cima, cruzamento = martelo_no_cruzamento}
	var pedidos := OS.get_cmdline_user_args()
	for nome in lista:
		if pedidos.is_empty() or nome in pedidos:
			print("--- ", nome)
			await lista[nome].call()
	conferir(casos == (lista.size() if pedidos.is_empty() else pedidos.size()), "Todos os casos foram até o fim")
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func acabou(v) -> void:
	v.queue_free()
	await process_frame

func demolir(v, n: Node3D) -> void:
	v.construcao.demolicao.demolir({predio = n, obra = v.construcao.demolicao.obra_de(n)})

# Uma construção pronta, com o giro dado, em `p`. Vazio se não couber.
func erguer_em(v, tipo: String, p: Vector2, giro := 0.0) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	c.sem_ima = true
	c.angulo = giro
	c.giro_manual = true
	var solo = v.solo_em(Vector3(p.x, 0, p.y))
	if solo != null:
		c.atualizar(solo)
	if solo == null or not c.local_livre:
		c.cancelar()
		return {}
	c.confirmar()
	c.cancelar()
	var o: Dictionary = c.obras.back()
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total)
	return o

# --- Demolição -------------------------------------------------------------------------------------

func pilhas_na_casa_vizinha() -> void:
	for quantas in [1, 3]:
		var v = await ilha(4)
		var c = v.construcao
		var armazem: Dictionary = {}
		var casas := []
		# Um armazém com casas coladas nele, de lado ou em volta.
		for raio in range(16, 90, 3):
			for i in 24:
				var p: Vector2 = plano(v.centro_da_praca()) + Vector2.RIGHT.rotated(TAU * i / 24) * raio
				armazem = erguer_em(v, "Armazém", p)
				if armazem.is_empty():
					continue
				var longe: float = c.fichas["Armazém"].raio_mundo() + c.fichas["Casa"].raio_mundo() + 0.55
				casas = []
				for lado in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
					if casas.size() < quantas:
						var o := erguer_em(v, "Casa", p + lado * longe)
						if not o.is_empty():
							casas.append(o)
				if casas.size() == quantas:
					break
				for o in casas + [armazem]:
					demolir(v, o.modelo)
			if casas.size() == quantas:
				break
		conferir(casas.size() == quantas, "Armazém com %d casas coladas" % quantas)
		var antes := [0, 0]
		for n in v.lenha.pilhas:
			v.lenha.pilhas[n].quantidade = 0
			v.lenha.atualizar(n)
		var centro: Vector3 = armazem.modelo.position
		var lote: Rect2 = armazem.lote
		demolir(v, armazem.modelo)
		for n in v.lenha.pilhas.keys():
			v.lenha.pilhas[n].quantidade = 0
			v.lenha.atualizar(n)
		v.construcao.demolicao.colocar_pilhas(centro, lote, {madeira = 250, pedra = 150})
		var dentro := 0
		var juntas := 0
		for n in v.lenha.pilhas:
			antes[int(v.lenha.pilhas[n].tipo == "pedra")] += v.lenha.pilhas[n].quantidade
			if v.fixos.any(func(f): return f != v.fixos[v.indice_tutu] and v.bate_no_lote(f, Rect2(plano(n.position) - Vector2.ONE * 0.4, Vector2.ONE * 0.8))):
				dentro += 1
			juntas += int(v.lenha.pilhas.keys().any(func(o): return o != n and o.position.distance_to(n.position) < 0.5))
		conferir(antes == [250, 150], "Todo o material fica no chão %s" % [antes])
		conferir(dentro == 0, "Nenhuma das %d pilhas dentro de outro prédio (%d)" % [v.lenha.pilhas.size(), dentro])
		conferir(juntas == 0, "Nem uma em cima da outra (%d)" % juntas)
		await acabou(v)
	casos += 1

# Entregue e por começar: volta tudo, no chão ou no que ficou da estrada.
func pedras(v) -> int:
	var soma: int = v.armazens.total("pedra")
	for o in v.construcao.historico:
		if o.tipo == "Estrada":
			for k in o.trechos:
				soma += int(o.pagos[k] and o.feitos[k] <= 0.0 and o.cobra[k] and not o.gratis[k])
	return soma

func estrada_cortada() -> void:
	var perdas := []
	var vezes := 0
	for metros in [31, 21, 26, 33]:
		for pagos_ate in [7, 5]:
			for k in 7:
				var v = await ilha(4)
				var c = v.construcao
				var p = v.cidade.praca
				var pontos := PackedVector2Array()
				for q in metros + 1:
					pontos.append(p.lugar(3.2, p.raio - 0.5 + q))
				var n: int = c.quantos_trechos(c.comprimento_da_trilha(pontos), 0.0)
				if k >= n:
					await acabou(v)
					continue
				var feitos := range(n).map(func(j): return 1.5 if j == 0 else 0.0)
				c.restaurar({tipo = "Estrada", piso = "ladrilho", transform = Transform3D(), lote = Rect2(), pontos = pontos, feitos = feitos, pagos = range(n).map(func(j): return j < pagos_ate), sobre_terra = false})
				var o: Dictionary = c.historico.back()
				var antes := pedras(v)
				var d = c.demolicao
				var comprimento: float = c.comprimento_da_trilha(o.trilha)
				d.demolir({obra = o, trecho = k, so_pedaco = true, pedacos = [d.com_tocos({obra = o, de = k * c.TRECHO, ate = minf((k + 1) * c.TRECHO, comprimento)})]})
				vezes += 1
				if pedras(v) != antes:
					perdas.append("%d m (%.1f), trecho %d de %d, pagos até %d: %d viraram %d" % [metros, comprimento, k, n, pagos_ate, antes, pedras(v)])
				await acabou(v)
	for texto in perdas:
		print("  ", texto)
	conferir(perdas.is_empty() and vezes > 30, "Cortar 5 m da estrada não perde nem cria pedra (%d de %d cortes erram)" % [perdas.size(), vezes])
	casos += 1

# --- Gente -----------------------------------------------------------------------------------------

# Vila sem nada pra buscar: quem sai de casa tem pra onde ir.
func saida_sem_destino() -> void:
	var a_toa := []
	var saidas := 0
	for semente in [105, 11, 12, 13]:
		var v = await ilha(16)
		seed(semente)
		var r = v.rotinas
		for n in r.reservas:
			r.reservas[n] = 0
		v.ciclo.hora = 120.0
		var antes := {}
		for i in 5000:
			for m in r.moradores:
				antes[m] = [m.estado, m.depois_de_sair.duplicate(), m.recolhido, m.carga, m.sem_tarefa, m.caminho.size()]
			r.atualizar(0.1)
			for m in r.moradores:
				if antes[m][0] in ["sair", "em_casa"] and m.estado not in ["sair", "em_casa"]:
					saidas += 1
					if m.estado in ["espera", "livre"] and m.carga == 0:
						a_toa.append("semente %d, %.1f s: %s -> %s %s" % [semente, i * 0.1, antes[m], m.estado, v.ciclo.hora])
		await acabou(v)
	for texto in a_toa.slice(0, 12):
		print("  ", texto)
	conferir(a_toa.is_empty() and saidas > 100, "Ninguém sai de casa pra ficar parado na porta (%d de %d saídas)" % [a_toa.size(), saidas])
	casos += 1

# Cada um sozinho com as próprias crianças. Numa casa em que cabem todos, a família de um vai inteira pra casa do outro.
func viuvos_com_filhos() -> void:
	for cabem in [4, 3]:
		var v = await ilha(4)
		var f = v.familias
		v.construcao.fichas["Casa"].vagas = cabem
		var casas: Array = casas_com(v, 2)
		for m in v.rotinas.moradores.slice(2):
			v.rotinas.moradores.erase(m)
			m.corpo.queue_free()
		var a = v.rotinas.moradores[0]
		var b = v.rotinas.moradores[1]
		f.definir(a, true, 1500.0)
		f.definir(b, false, 1500.0)
		por_na_casa(v, a, casas[0])
		por_na_casa(v, b, casas[1])
		var filhos := []
		for k in 2:
			var m = crianca_nova(v, casas[k])
			m.pais = [[a, b][k].id] as Array[int]
			m.nasceu = v.ciclo.simulado
			filhos.append(m)
		v.oficios.dar(b, "reprodutor")
		f.formar(a, b)
		v.ciclo.hora = 120.0
		var juntou := -1.0
		var com_adulto := true
		for i in 600:
			v.rotinas.atualizar(0.1)
			v.familias.conferir()
			var lares: Dictionary = f.censo()
			com_adulto = com_adulto and lares.values().all(func(l): return l.criancas.is_empty() or not l.adultos.is_empty()) and lares.keys().all(func(n): return lares[n].adultos.size() + lares[n].criancas.size() + lares[n].gravidas <= cabem)
			if f.juntos(a):
				juntou = i * 0.1
				break
		conferir((juntou >= 0.0) == (cabem == 4), "Casa de %d: %s" % [cabem, "juntos em %.1f s" % juntou if juntou >= 0.0 else "esperam, não cabem os quatro"])
		if cabem == 4:
			conferir(filhos.all(func(m): return m.casa == a.casa), "As duas crianças na mesma casa")
		conferir(com_adulto, "Nenhuma criança sozinha nem casa passando das camas")
		await acabou(v)
	casos += 1

func casas_com(v, quantas: int) -> Array:
	var casas: Array = v.construcao.casas_em_ordem()
	for casa in casas.slice(quantas):
		demolir(v, casa)
	return casas.slice(0, quantas)

func por_na_casa(v, m, casa) -> void:
	m.casa = v.construcao.ponto_de_uso(casa, "entrada") if casa != null else null
	m.filho = false
	m.crianca = false
	m.par = null
	m.gravida_ate = -1.0
	m.esperar()
	m.corpo.show()

func crianca_nova(v, casa):
	var m = v.rotinas.registrar(v.criar_aldeao(v.centro_da_praca() + Vector3(5, 0, 5)), null)
	v.familias.definir(m, true, 0.0)
	m.crianca = true
	m.casa = v.construcao.ponto_de_uso(casa, "entrada") if casa != null else null
	return m

# --- Mão, mouse e Tutu -----------------------------------------------------------------------------

func copa_na_frente_do_tutu() -> void:
	var v = await ilha(4)
	var t = v.tutu
	t.corpo.position = v.solo_em(v.centro_da_praca() + Vector3(6, 0, 6))
	v.alvo = t.corpo.position
	v.distancia = 30.0
	v.inclinacao = 0.5
	v.atualizar_camera()
	conferir(t.na_tela(), "O Tutu à vista")
	# A árvore na mão, bem na linha da câmera.
	var n: Node3D = v.rotinas.reservas.keys().filter(func(q): return not q.scene_file_path.ends_with("/pedra.glb"))[0]
	v.segurado = n
	v.na_mao = true
	var raio: Vector3 = v.camera.global_position.direction_to(t.corpo.to_global(t.limites().get_center()))
	var copa: float = v.caixas[n].end.y * n.scale.y * 0.65
	n.position = v.camera.global_position + raio * 14.0 - Vector3.UP * copa
	conferir(not t.na_tela(), "Com a copa da árvore da mão na frente, ele não está à vista")
	n.position += v.camera.global_basis.x * 12.0
	conferir(t.na_tela(), "Com ela de lado, está")
	v.segurado = null
	await acabou(v)
	casos += 1

func clique(t, onde: Vector2, botao: int, apertado: bool, ainda: int) -> void:
	var e := InputEventMouseButton.new()
	e.position = onde
	e.button_index = botao
	e.pressed = apertado
	e.button_mask = ainda
	t.deixar_passar(e)

func cartao_com_dois_botoes() -> void:
	var v = await ilha(4)
	var t = v.tutu
	var fora: Vector2 = t.cartao.get_global_rect().end + Vector2(200, -200)
	var passa := func() -> bool: return t.cartao.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_DISABLED
	clique(t, fora, MOUSE_BUTTON_LEFT, true, MOUSE_BUTTON_MASK_LEFT)
	clique(t, fora, MOUSE_BUTTON_RIGHT, true, MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT)
	conferir(passa.call(), "Arrastando com dois botões, o cartão deixa passar")
	clique(t, fora, MOUSE_BUTTON_RIGHT, false, MOUSE_BUTTON_MASK_LEFT)
	conferir(passa.call(), "Soltou um, o outro continua arrastando por cima dele")
	clique(t, fora, MOUSE_BUTTON_LEFT, false, 0)
	conferir(not passa.call(), "Soltou os dois, o cartão volta a receber o mouse")
	clique(t, t.cartao.get_global_rect().get_center(), MOUSE_BUTTON_LEFT, true, MOUSE_BUTTON_MASK_LEFT)
	conferir(not passa.call(), "Clique nele é dele")
	await acabou(v)
	casos += 1

func mira_na_diagonal() -> void:
	var v = await ilha(4)
	var c = v.construcao
	var o := obra(v, "Casa", false, 20)
	c.cancelar()
	var n: Node3D = v.rotinas.reservas.keys().filter(func(q): return not q.scene_file_path.ends_with("/pedra.glb"))[0]
	v.segurado = n
	v.mao.anterior = n
	v.tutu.corpo.position = v.solo_em(v.centro_da_praca())
	v.alvo = o.alvo
	v.distancia = 40.0
	v.inclinacao = 1.2
	v.atualizar_camera()
	# O desenho da árvore em cima da obra.
	n.position = v.camera.global_position.lerp(o.alvo, 0.8)
	var giro: float = o.modelo.rotation.y
	var raio: float = c.fichas["Casa"].raio_mundo()
	var longe := 0.0
	for k in 72:
		var rumo := Vector2.RIGHT.rotated(TAU * k / 72)
		for d in range(0, 60):
			var q: Vector2 = plano(o.alvo) + rumo * (d * 0.1)
			if v.suprimentos.obra_na_mira(n, q) == o:
				var l: Vector2 = ((q - plano(o.alvo)).rotated(giro).abs() - Vector2.ONE * raio).max(Vector2.ZERO)
				longe = maxf(longe, l.length())
	conferir(longe > 1.5 and longe <= 2.05, "A obra pega o que é solto a até 2 m dela, também na diagonal (%.2f m)" % longe)
	v.segurado = null
	await acabou(v)
	casos += 1

# --- Save ------------------------------------------------------------------------------------------

func reaberta(d: Dictionary):
	var w = preload("res://avora.tscn").instantiate()
	root.add_child(w)
	w.set_physics_process(false)
	await physics_frame
	await physics_frame
	conferir(Pronta.restaurar(w, d), "O save abre")
	return w

func freio_no_save() -> void:
	var v = await ilha(16)
	v.cidade.automatico = {ligado = true, crescimento = true}
	v.oficios.automatico.comida_pouca = true
	var w = await reaberta(gravar_e_ler_aqui(v))
	conferir(w.oficios.automatico.comida_pouca, "O freio dos nascimentos continua puxado ao abrir")
	await acabou(v)
	w.oficios.automatico.comida_pouca = false
	var x = await reaberta(gravar_e_ler_aqui(w))
	conferir(not x.oficios.automatico.comida_pouca, "E solto continua solto")
	await acabou(w)
	await acabou(x)
	casos += 1

func gravar_e_ler_aqui(v) -> Dictionary:
	var caminho := "user://teste-bugs.save"
	conferir(Arquivo.gravar(caminho, Arquivo.capturar(v)), "Grava")
	var d := Arquivo.ler(caminho)
	DirAccess.remove_absolute(caminho)
	return d

func pena_no_save() -> void:
	var v = await ilha(4)
	v.deus.ignorar(0.7)
	var antes: int = v.deus.alinhamento
	var w = await reaberta(gravar_e_ler_aqui(v))
	w.deus.ignorar(0.4)
	conferir(w.deus.alinhamento == antes - 1, "O que faltava pra um centésimo de pena não some ao abrir")
	await acabou(v)
	await acabou(w)
	casos += 1

# --- Campo -----------------------------------------------------------------------------------------

# Fecha a grade em volta do campo, como um cinturão de prédios.
func cercar(v, c, fechar: bool) -> void:
	var r = v.rotinas
	var meio: Vector2 = plano(c.no.position)
	for x in range(-9, 10):
		for z in range(-9, 10):
			if maxi(absi(x), absi(z)) >= 8:
				r.mapa.set_point_solid(Vector2i(meio.round()) + Vector2i(x, z), fechar)

func campo_sem_caminho() -> void:
	var v = await ilha(6)
	var c = campo(v, Campos.VERDE, 24)
	c.tempo = 0.0
	v.campos.atualizar(0.1)
	conferir(v.campos.cabem() > 0, "Com caminho, o campo sustenta gente")
	cercar(v, c, true)
	for i in 100:
		v.rotinas.relogio += 0.1
		c.conferido_em = -INF if i == 0 else c.conferido_em
		v.campos.com_caminho(c)
		v.campos.atualizar(0.01)
	conferir(v.campos.cabem() == 0, "Cercado, não conta")
	cercar(v, c, false)
	for i in 200:
		v.rotinas.relogio += 0.1
		v.campos.atualizar(0.01)
	conferir(c.estagio < Campos.DOURADO and v.campos.cabem() > 0, "Reabriu o caminho: volta a contar sem esperar o trigo dourar")
	# Ao abrir o save, o cercado não vale como campo novo antes da primeira colheita.
	c.alcancavel = true
	c.conferido_em = -INF
	cercar(v, c, true)
	v.campos.atualizar(0.01)
	conferir(v.campos.cabem() == 0, "Recém-aberto do save e cercado: não conta nem por um instante")
	await acabou(v)
	casos += 1

# --- Carga e comida --------------------------------------------------------------------------------

func gravida_com_carga() -> void:
	var v = await ilha(4)
	var a = v.rotinas.moradores[0]
	var b = v.rotinas.moradores[1]
	v.familias.definir(a, true, 1500.0)
	v.familias.definir(b, false, 1500.0)
	v.oficios.dar(b, "reprodutor")
	a.par = null
	b.par = null
	v.familias.formar(a, b)
	var no_colo := 0
	for i in 12:
		a.gravida_ate = -1.0
		a.pronto_em = -INF
		a.espera = 0.0
		b.pronto_em = -INF
		b.espera = 0.0
		a.carga = 0
		v.rotinas.mostrar_pacote(a)
		a.tipo = "pedra"
		a.carga = 1
		v.rotinas.mostrar_pacote(a)
		v.familias.engravidar()
		conferir(a.gravida_ate > 0.0, "Engravidou levando pedra") if i == 0 else null
		no_colo += int(a.jeito == "colo")
	conferir(no_colo == 0, "Grávida não segue com a carga na frente da barriga (%d de 12)" % no_colo)
	await acabou(v)
	casos += 1

# A vila comeu o kit e só tem trigo colhido no chão: o celeiro fica pronto, e a comida está ali do lado.
func primeiro_celeiro() -> void:
	var v = await ilha(12)
	v.deus.conhecimentos.append("fome")
	for n in v.celeiros.locais.keys():
		v.celeiros.saldo(n).quantidade = 0
		demolir(v, n)
	for n in v.lenha.pilhas.keys():
		v.lenha.pilhas[n].quantidade = 0
		v.lenha.atualizar(n)
	for m in v.rotinas.moradores.slice(0, 3):
		v.oficios.dar(m, Oficios.AGRICULTOR)
	v.celeiros.por_no_chao(40, v.centro_da_praca() + Vector3(8, 0, 4))
	v.celeiros.consumindo = true
	v.celeiros.sentir_fome(0.1)
	conferir(v.celeiros.total() == 40 and not v.celeiros.crise, "Sem celeiro, o do chão alimenta")
	var o := obra(v, "Celeiro", true, 16)
	var abriu := false
	var entregou := -1.0
	for i in 1200:
		v._physics_process(0.1)
		abriu = abriu or v.celeiros.crise
		if v.celeiros.saldo(o.modelo).quantidade > 0:
			entregou = i * 0.1
			break
	conferir(entregou > 0.0, "Os agricultores levam pro celeiro (%.1f s)" % entregou)
	conferir(not abriu, "E a crise de fome não abre enquanto eles levam")
	# Ninguém leva: a crise vem.
	v.celeiros.saldo(o.modelo).quantidade = 0
	for m in v.rotinas.moradores:
		m.trigo = 0
	for n in v.lenha.pilhas.keys():
		v.lenha.pilhas[n].quantidade = 0
		v.lenha.atualizar(n)
	v.celeiros.sentir_fome(0.1)
	conferir(v.celeiros.crise, "Sem comida nenhuma, abre na hora")
	await acabou(v)
	casos += 1

func fruta_no_celeiro() -> void:
	var v = await ilha(4)
	var n: Node3D = v.celeiros.locais.keys()[0]
	v.celeiros.saldo(n).quantidade = 20
	for x in v.lenha.pilhas.keys():
		v.lenha.pilhas[x].quantidade = 0
		v.lenha.atualizar(x)
	var m = v.rotinas.moradores[0]
	m.trigo = 6
	m.fruta = true
	m.trigo_do_kit = false
	m.entrega = v.celeiros.saldo(n)
	v.celeiros.chegada(m)
	conferir(v.celeiros.saldo(n).quantidade == 26 and "colheita" not in v.essencia.cumpridos(), "Guardou 6 frutas com 20 do kit, e isso não é colheita")
	var w = await reaberta(gravar_e_ler_aqui(v))
	for ilha_ in [v, w]:
		demolir(ilha_, ilha_.celeiros.locais.keys()[0])
		var kit := 0
		var fruta := 0
		for x in ilha_.lenha.pilhas:
			var s = ilha_.lenha.pilhas[x]
			if s.tipo == "trigo":
				kit += s.quantidade if x.get_meta("kit", false) else 0
				fruta += s.quantidade if x.get_meta("fruta", false) else 0
		conferir(kit == 20 and fruta == 6, "Demolido%s: 20 do kit e 6 de fruta (%d e %d)" % [" depois de abrir o save" if ilha_ == w else "", kit, fruta])
	await acabou(v)
	await acabou(w)
	casos += 1

# --- Casa -------------------------------------------------------------------------------------------

# Casas coladas em volta da dele, sem vão: de dia, o exausto dorme onde a rota acaba em vez de cortar a casa do vizinho.
func exausto_no_quarteirao() -> void:
	var v = await ilha(4)
	var c = v.construcao
	for casa in c.casas_em_ordem():
		demolir(v, casa)
	for x in v.lenha.pilhas.keys():
		v.lenha.pilhas[x].quantidade = 0
		v.lenha.atualizar(x)
	var passo: float = c.fichas["Casa"].raio_mundo() * 2.0 + 0.55
	var dele: Node3D = null
	var vizinhas := []
	for raio in range(18, 80, 3):
		for i in 24:
			var meio: Vector2 = plano(v.centro_da_praca()) + Vector2.RIGHT.rotated(TAU * i / 24) * raio
			var feitas := []
			for x in range(-2, 3):
				for z in range(-2, 3):
					var o := erguer_em(v, "Casa", meio + Vector2(x, z) * passo)
					if o.is_empty():
						break
					feitas.append(o.modelo)
				if feitas.size() % 5 != 0 or feitas.is_empty():
					break
			if feitas.size() == 25:
				dele = feitas[12]
				feitas.remove_at(12)
				vizinhas = feitas
				break
			for n in feitas:
				demolir(v, n)
			for n in v.lenha.pilhas.keys():
				v.lenha.pilhas[n].quantidade = 0
				v.lenha.atualizar(n)
		if dele != null:
			break
	conferir(dele != null, "Quarteirão de 25 casas")
	if dele != null:
		v.ciclo.hora = 300.0
		var raio: float = c.fichas["Casa"].raio_mundo()
		var acordados := 0
		var cortaram := 0
		var pior := -INF
		var miolo: Array = (vizinhas + [dele]).filter(func(n): return maxf(absf(n.position.x - dele.position.x), absf(n.position.z - dele.position.z)) < passo * 1.5)
		for k in miolo.size() * 2:
			var n: Node3D = miolo[k % miolo.size()]
			var m = v.rotinas.moradores[0]
			m.casa = c.ponto_de_uso(n, "entrada")
			m.cama = null
			m.esperar()
			var rumo := Vector2.RIGHT.rotated(k * 1.3) * (passo * 2.5 + 7.0)
			var solo = v.solo_em(dele.position + Vector3(rumo.x, 0, rumo.y))
			if solo == null:
				continue
			m.corpo.position = solo
			m.corpo.show()
			m.exausto = true
			m.recolhido = true
			v.sono.recolher(m)
			var fundo := -INF
			for i in 900:
				v.rotinas.atualizar(0.1)
				if m.corpo.visible and m.estado != "em_casa":
					for outra in vizinhas + [dele]:
						if outra != m.pouso.get_parent() if m.pouso != null else true:
							var l: Vector2 = plano(m.corpo.position - outra.position).rotated(outra.rotation.y).abs()
							fundo = maxf(fundo, raio - maxf(l.x, l.y))
				if m.estado in ["em_casa", "praca"]:
					break
			acordados += int(m.estado not in ["em_casa", "praca"])
			cortaram += int(fundo > 0.1)
			pior = maxf(pior, fundo)
		conferir(acordados == 0, "Os exaustos dormem, em casa ou ali mesmo (%d de pé)" % acordados)
		conferir(cortaram == 0, "Sem atravessar a casa de ninguém (%d de %d, até %.2f m pra dentro)" % [cortaram, miolo.size() * 2, pior])
	await acabou(v)
	casos += 1

# --- Arquivo ---------------------------------------------------------------------------------------

# Save de antes, e a cópia dele não sai (disco cheio, pasta travada): o automático não grava por cima do único que existe.
func copia_do_antigo() -> void:
	var caminho := "user://teste-antigo-%d.save" % Time.get_ticks_usec()
	var v = await ilha(4)
	var d := Arquivo.capturar(v)
	await acabou(v)
	d.versao -= 1
	Arquivo.gravar(caminho, d)
	var velho := FileAccess.get_file_as_bytes(caminho)
	var destino := caminho + ".antigo"
	DirAccess.make_dir_absolute(destino)
	var jogo = preload("res://partida.tscn").instantiate()
	jogo.caminho = caminho
	root.add_child(jogo)
	for i in 600:
		await physics_frame
		if jogo.carregado:
			break
	conferir(jogo.carregado, "A partida nova abre")
	jogo.iniciado = true
	jogo.vila.esperando = false
	jogo.salvar()
	conferir(FileAccess.get_file_as_bytes(caminho) == velho, "Sem a cópia, o arquivo velho fica como estava")
	conferir(jogo.erro.visible, "E a tela avisa que não salvou")
	DirAccess.remove_absolute(destino)
	jogo.salvar()
	conferir(FileAccess.get_file_as_bytes(destino) == velho and not Arquivo.ler(caminho).is_empty(), "Deu pra copiar: guarda o velho e volta a salvar")
	jogo.iniciado = false
	jogo.free()
	for x in [caminho, destino]:
		DirAccess.remove_absolute(x)
	casos += 1

# --- Física ----------------------------------------------------------------------------------------

# Solta bem em cima de uma obra que mal começou, do Tutu ou do poço: bate no que existe de verdade, não numa caixa de 8 m.
func pedra_de_cima() -> void:
	var v = await ilha(4)
	v.set_physics_process(false)
	var o := obra(v, "Casa", false, 20)
	v.construcao.cancelar()
	var pedra: Node3D = v.rotinas.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb"))[0]
	for caso in [["obra", o.alvo], ["Tutu", v.tutu.corpo.position]]:
		var alvo: Vector3 = caso[1]
		v.arvores.esquecer(pedra)
		pedra.position = alvo + Vector3(0.2, 11.0, 0.1)
		pedra.rotation = Vector3.ZERO
		v.voos[pedra] = Vector3.ZERO
		var parada_no_alto := 0
		var salto := 0.0
		var antes: float = pedra.position.y
		for i in 900:
			if pedra not in v.voos:
				break
			await physics_frame
			v.tempo += 1.0 / 60
			v.atualizar_voos(1.0 / 60)
			var agora: float = pedra.position.y
			if absf(agora - antes) < 0.01 and agora > alvo.y + 4.5:
				parada_no_alto += 1
			salto = maxf(salto, antes - agora)
			antes = agora
		conferir(parada_no_alto < 15, "Pedra em cima de %s: não para no ar (%d quadros)" % [caso[0], parada_no_alto])
		conferir(salto < 1.0, "Nem aparece no chão de repente (%.1f m num quadro)" % salto)
	await acabou(v)
	casos += 1

# Bem no meio do cruzamento, o martelo marca um lado da rua, e não os dois.
func martelo_no_cruzamento() -> void:
	var v = await ilha(4)
	var c = v.construcao
	var p = v.cidade.praca
	var eixo: Vector2 = p.lugar(3.2, 0.0).direction_to(p.lugar(3.2, 1.0))
	var inicio: Vector2 = p.lugar(3.2, p.raio + 12.0)
	var ruas := []
	for traco in [[inicio, inicio + eixo * 30.0], [inicio + eixo * 15.0, inicio + eixo * 15.0 + eixo.orthogonal() * 12.0]]:
		var pontos := PackedVector2Array()
		for q in roundi(traco[0].distance_to(traco[1])) + 1:
			pontos.append(traco[0].move_toward(traco[1], q))
		var n: int = c.quantos_trechos(c.comprimento_da_trilha(pontos), 0.0)
		c.restaurar({tipo = "Estrada", piso = "ladrilho", transform = Transform3D(), lote = Rect2(), pontos = pontos, feitos = range(n).map(func(_k): return 1.5), pagos = range(n).map(func(_k): return true), sobre_terra = false})
		ruas.append(c.historico.back())
	for caso in [[0, 15.0, 15.0], [0, 14.0, 15.0], [0, 16.0, 15.0], [0, 0.0, 15.0], [0, 30.0, 15.0], [1, 0.0, 12.0]]:
		var o: Dictionary = ruas[caso[0]]
		var onde: Vector2 = c.ponto_da_trilha(o.trilha, caso[1] / c.comprimento_da_trilha(o.trilha))[0]
		var pedaco: Dictionary = c.demolicao.rua_em(o, onde)[0]
		conferir(absf(pedaco.ate - pedaco.de - caso[2]) < 0.6, "Rua %d, a %.0f m do começo: marca %.1f m (de %.1f a %.1f)" % [caso[0] + 1, caso[1], pedaco.ate - pedaco.de, pedaco.de, pedaco.ate])
	await acabou(v)
	casos += 1
