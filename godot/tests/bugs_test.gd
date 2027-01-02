extends "res://tests/oficios_test.gd"

# Bugs pequenos (2 jan): um caso por item dos "Bugs raros" do backlog. Os do portão da creche e da boca da Pedreira ficam na
# quina_test e na tronco_no_portao_test.
# Rodar: godot --headless --path godot --script res://tests/bugs_test.gd [-- nome do caso]

func testar() -> void:
	var lista := {pilhas = pilhas_na_casa_vizinha, estrada = estrada_cortada, porta = saida_sem_destino, viuvos = viuvos_com_filhos}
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
