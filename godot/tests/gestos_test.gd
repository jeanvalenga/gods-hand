extends "res://tests/oficios_test.gd"

# Gestos do trabalho (28 dez): cada serviço com os dele, a ferramenta que aparece e some, o save, o lote de longe e a
# simulação igual. Rodar: godot --headless --path godot --script res://tests/gestos_test.gd (aceita nomes de casos)
const Gestos = preload("res://gestos.gd")
const Multidao = preload("res://multidao.gd")

func testar() -> void:
	Gestos.sorte.seed = 42
	var lista := {clipes = clipes, sorteio = sorteio, vila = vila_trabalhando, estrada = estrada, some = ferramenta_some, campo = lavoura, reza = reza, folga = folga, carga = carga, lugar = no_lugar, susto = susto, pedreira = pedreira, guardado = save, longe = lote_de_longe, chapeu_longe = chapeu_de_longe}
	var pedidos := OS.get_cmdline_user_args()
	for nome in lista:
		if pedidos.is_empty() or nome in pedidos:
			await lista[nome].call()
	conferir(casos == (lista.size() if pedidos.is_empty() else pedidos.size()), "Todos os casos foram até o fim")
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func trabalhando(v) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.estado in ["trabalhar", "construir"] and m.caminho.is_empty() and gesto_de(m) != "")

func gesto_de(m) -> String:
	return m.player.current_animation if Gestos.GESTOS.has(m.player.current_animation) else ""

# O que ele tem na mão combina com o clipe?
func na_mao_certa(m) -> bool:
	var g: String = gesto_de(m)
	if g == "" or not Gestos.GESTOS[g].has("ferramenta"):
		return m.ferramenta == null or (not m.ferramenta.visible and not m.ferramenta.get_meta("apoio").visible)
	var apoio: MeshInstance3D = m.ferramenta.get_meta("apoio")
	return m.ferramenta.visible and m.ferramenta.get_child(0).mesh == Gestos.malha(Gestos.GESTOS[g].ferramenta) \
		and apoio.visible == Gestos.GESTOS[g].has("apoio") and (not apoio.visible or apoio.mesh == Gestos.malha(Gestos.GESTOS[g].apoio))

func clipes() -> void:
	var v = await ilha(4)
	var m = v.rotinas.moradores[0]
	m.corpo.show()
	var ossos: Skeleton3D = m.postura.ossos
	m.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var usados := {}
	for servico in Gestos.SERVICOS:
		usados.merge(Gestos.SERVICOS[servico])
	conferir(usados.size() == Gestos.GESTOS.size() and usados.keys().all(func(n): return Gestos.GESTOS.has(n)), "Todo gesto tem serviço, e todo serviço tem gesto")
	conferir(Gestos.SERVICOS.obra.size() == 5 and Gestos.SERVICOS.arvore.size() == 3 and Gestos.SERVICOS.pedra.size() == 3, "Cinco de obra, três de árvore e três de pedra")
	conferir(Multidao.CLIPES.size() <= Multidao.MAX_CLIPES and Gestos.GESTOS.keys().all(func(n): return n in Multidao.CLIPES), "O lote de longe conhece todos")
	for nome in Gestos.GESTOS:
		var a: Animation = m.player.get_animation(nome)
		m.animar(nome)
		m.player.advance(0.5) # passa da transição
		var mexe := 0.0
		var solta := 0.0
		var pe := INF
		var antes := Vector3.INF
		var palma := ossos.find_bone("Palm.L" if Gestos.GESTOS[nome].get("esquerda", false) else "Palm.R")
		var osso := ossos.find_bone(Gestos.osso_da_ferramenta(nome)) if Gestos.GESTOS[nome].has("ferramenta") else palma
		var livre := ossos.find_bone("Palm.R" if Gestos.GESTOS[nome].get("esquerda", false) else "Palm.L")
		var livre_antes := Vector3.INF
		for k in 24:
			m.player.seek(a.length * k / 24.0, true)
			var mao := ossos.get_bone_global_pose(osso).origin * 100.0
			solta = maxf(solta, mao.distance_to(ossos.get_bone_global_pose(palma).origin * 100.0))
			mexe += mao.distance_to(antes) if antes.is_finite() else 0.0
			antes = mao
			var outra := ossos.get_bone_global_pose(livre).origin * 100.0
			mexe += outra.distance_to(livre_antes) if livre_antes.is_finite() else 0.0
			livre_antes = outra
			for s in ["Foot.L", "Foot.R"]:
				pe = minf(pe, ossos.get_bone_global_pose(ossos.find_bone(s)).origin.z * 100.0)
		m.player.seek(0.0, true)
		var comeco := ossos.get_bone_global_pose(palma)
		m.player.seek(a.length - 0.001, true)
		var emenda := comeco.origin.distance_to(ossos.get_bone_global_pose(palma).origin) * 100.0
		conferir(a.loop_mode == Animation.LOOP_LINEAR and Gestos.sobra[nome] < 0.45 and solta < 0.6 and pe > -0.05 and emenda < 0.1 and (mexe > 0.5 or nome in Gestos.PAUSAS or nome == "Sentar") and na_mao_certa(m),
			"%s: ferramenta na mão, pé no chão e volta sem tranco (sobra %.2f)" % [nome, Gestos.sobra[nome]])
	# Com carga: as pernas do clipe de fábrica, as mãos paradas nela.
	for jeito in Gestos.COM_CARGA:
		for de in Gestos.COM_CARGA[jeito]:
			var nome: String = Gestos.COM_CARGA[jeito][de]
			var a: Animation = m.player.get_animation(nome)
			var firme := 0.0
			var pernas := 0.0
			var primeira := Vector3.INF
			for k in 12:
				var t := a.length * k / 12.0
				m.player.play(de, 0.0)
				m.player.seek(t, true)
				var pe := ossos.get_bone_global_pose(ossos.find_bone("Foot.L")).origin
				var joelho := ossos.get_bone_global_pose(ossos.find_bone("LowerLeg.R")).origin
				m.player.play(nome, 0.0)
				m.player.seek(t, true)
				pernas = maxf(pernas, maxf(pe.distance_to(ossos.get_bone_global_pose(ossos.find_bone("Foot.L")).origin), joelho.distance_to(ossos.get_bone_global_pose(ossos.find_bone("LowerLeg.R")).origin)) * 100.0)
				var mao := ossos.get_bone_global_pose(ossos.find_bone("Palm.R")).origin * 100.0
				primeira = mao if k == 0 else primeira
				firme = maxf(firme, mao.distance_to(primeira))
			conferir(is_equal_approx(a.length, m.player.get_animation(de).length) and pernas < 0.01 and firme < 0.75 and Gestos.sobra[nome] < 0.6, "%s: o passo é o mesmo e as mãos não largam a carga (%.2f, sobra %.2f)" % [nome, firme, Gestos.sobra[nome]])
	# Depois de um gesto o punho volta ao normal no passo.
	var punho := ossos.find_bone("Palm.R")
	m.animar("Man_Walk")
	for k in 3:
		m.player.advance(0.3)
	conferir(ossos.get_bone_pose_rotation(punho).is_equal_approx(ossos.get_bone_rest(punho).basis.get_rotation_quaternion()) and na_mao_certa(m), "Andando, o punho desentorta e a mão fica vazia")
	await fim(v)

func sorteio() -> void:
	seed(5)
	var a := [randf(), randf()]
	seed(5)
	var b := [randf()]
	var vistos := {}
	var pausa_na_chegada := false
	var seguidos := 0
	var atual := ""
	for i in 300:
		pausa_na_chegada = pausa_na_chegada or Gestos.sortear("obra", "Man_Walk") in Gestos.PAUSAS
		var novo := Gestos.sortear("obra", atual)
		seguidos += int(novo == atual)
		atual = novo
		vistos[novo] = true
	b.append(randf())
	conferir(a == b, "O sorteio da simulação não muda")
	conferir(vistos.size() == 5 and seguidos == 0 and not pausa_na_chegada, "Saem os cinco, nunca o mesmo em seguida, e ninguém chega já parado")
	casos += 1

func vila_trabalhando() -> void:
	var v = await ilha(24)
	for i in 24:
		v.oficios.dar(v.rotinas.moradores[i], [Oficios.LENHADOR, Oficios.PEDREIRO, Oficios.CONSTRUTOR][i % 3])
	obra(v, "Casa")
	obra(v, "Celeiro")
	var vistos := {}
	var certos := true
	var de_frente := true
	var juntos := 0
	for i in 2400:
		v._physics_process(DT)
		var pontos := {}
		for m in trabalhando(v):
			var s := Gestos.servico(m)
			var g := gesto_de(m)
			certos = certos and na_mao_certa(m) and Gestos.SERVICOS[s].has(g)
			vistos.get_or_add(s, {})[g] = true
			if s in ["arvore", "pedra"] and not is_finite(m.direcao_final):
				var d: Vector2 = plano(m.fonte.position) - plano(m.corpo.position)
				de_frente = de_frente and absf(angle_difference(m.corpo.rotation.y, atan2(d.x, d.y))) < 0.1
			var ponto := [g, roundi(m.player.current_animation_position * 30)]
			juntos += int(pontos.has(ponto))
			pontos[ponto] = true
		for m in v.rotinas.moradores:
			certos = certos and na_mao_certa(m)
	conferir(certos, "Cada serviço com o gesto e a ferramenta dele, e mais ninguém com ferramenta")
	conferir(de_frente, "De frente pra árvore e pra pedra")
	conferir(vistos.obra.size() >= 4 and vistos.arvore.size() >= 2 and vistos.pedra.size() == 3, "Varia (%s)" % str(vistos.values().map(func(d): return d.size())))
	conferir(juntos < 40, "Dois quase nunca batem no mesmo instante (%d)" % juntos)
	await fim(v)

func estrada() -> void:
	var v = await ilha(8)
	todos(v, Oficios.CONSTRUTOR)
	parados(v)
	var o: Dictionary
	Pronta.rua(v, 0.0, 12.0, "terra")
	o = v.construcao.historico.back()
	var m = v.rotinas.moradores[0]
	m.obra = o
	m.estado = "construir"
	var vistos := {}
	for i in 600:
		Gestos.trabalhar(m, DT, 1.0)
		vistos[gesto_de(m)] = na_mao_certa(m)
	conferir(o.tipo == "Estrada" and vistos.size() == 3 and vistos.keys().all(func(g): return Gestos.SERVICOS.estrada.has(g) and vistos[g]), "Na estrada: joelhos, pilão e conferir (%s)" % str(vistos.keys()))
	await fim(v)

func ferramenta_some() -> void:
	var v = await ilha(16)
	todos(v, Oficios.LENHADOR)
	parados(v)
	for caso in ["na mão", "no susto", "pegando fogo", "no fim do serviço"]:
		var achou := andar(v, 200.0, func(): return trabalhando(v).any(func(m): return Gestos.servico(m) == "arvore"))
		var m = trabalhando(v).filter(func(n): return Gestos.servico(n) == "arvore")[0] if achou else null
		if m == null:
			conferir(false, "Ninguém cortando (%s)" % caso)
			continue
		var tinha: bool = na_mao_certa(m) and gesto_de(m) != ""
		match caso:
			"na mão":
				v.segurado = m.corpo
				v._physics_process(DT)
				v.rotinas.atualizar(DT)
			"no susto":
				v.rotinas.assustar(plano(m.corpo.position) + Vector2(1, 0))
			"pegando fogo":
				v.rotinas.pegar_fogo(m)
			"no fim do serviço":
				m.esperar()
		conferir(tinha and gesto_de(m) == "" and na_mao_certa(m), "A ferramenta some %s" % caso)
		v.segurado = null
		if caso == "pegando fogo":
			m.esperar()
	# Pedrada fraca: some no tranco e volta com o serviço.
	andar(v, 200.0, func(): return trabalhando(v).any(func(m): return Gestos.servico(m) == "arvore"))
	var m = trabalhando(v).filter(func(n): return Gestos.servico(n) == "arvore")[0]
	var g := gesto_de(m)
	m.anim_antes = g
	m.animar("Man_Idle")
	var vazia := na_mao_certa(m) and gesto_de(m) == ""
	m.animar(m.anim_antes, 1.0)
	conferir(vazia and gesto_de(m) == g and na_mao_certa(m), "E volta com o gesto depois do tranco")
	# A fruta vai pro cesto.
	m.esperar()
	m.fonte = v.rotinas.reservas.keys().filter(func(n): return v.mata.tipo(n) == "frutifera")[0]
	v.mata.frutas[m.fonte] = 600.0 # As frutas estão desligadas no jogo (mata.da_fruta).
	m.tipo = "fruta"
	m.estado = "trabalhar"
	Gestos.trabalhar(m, 0.0, 1.0)
	conferir(Gestos.SERVICOS.fruta.has(gesto_de(m)) and na_mao_certa(m), "Fruta não se apanha com machado")
	m.esperar()
	await fim(v)

# O campo inteiro com quatro agricultores: ceifa e plantio, cada um com os dele.
func lavoura() -> void:
	var v = await ilha(8)
	todos(v, Oficios.AGRICULTOR)
	parados(v)
	var c := campo(v, v.campos.DOURADO)
	var vistos := {}
	var certos := true
	for i in 60 * 60 * 6:
		v._physics_process(DT)
		for m in v.rotinas.moradores:
			certos = certos and na_mao_certa(m)
			if m.estado == "lavrar" and m.caminho.is_empty():
				var s := Gestos.servico(m)
				certos = certos and (gesto_de(m) == "" or Gestos.SERVICOS.ceifa.has(gesto_de(m)) or Gestos.SERVICOS.plantio.has(gesto_de(m)))
				vistos.get_or_add(s, {})[gesto_de(m)] = true
		if vistos.has("plantio") and c.estagio == v.campos.BROTO:
			break
	conferir(certos and vistos.get("ceifa", {}).has("Foice") and vistos.ceifa.has("Amarrar"), "Ceifa com foice e amarra o feixe (%s)" % str(vistos.get("ceifa", {}).keys()))
	conferir(vistos.get("plantio", {}).has("Enxada") and vistos.plantio.has("Semear"), "Prepara com enxada e semeia (%s)" % str(vistos.get("plantio", {}).keys()))
	await fim(v)

func reza() -> void:
	var v = await ilha(12)
	parados(v)
	obra(v, "Templo", true)
	var vistos := {}
	var certos := true
	for m in v.rotinas.moradores:
		m.esperar()
		if not m.crianca:
			m.oficio = ""
			v.rotinas.rezar_perto(m)
	andar(v, 60.0, func():
		for m in v.rotinas.moradores:
			if m.estado == "rezar":
				vistos[gesto_de(m)] = true
				certos = certos and na_mao_certa(m) and m.brilho.emitting
		return vistos.has("Reza_De_Joelhos") and vistos.has("Reza_Ao_Ceu"))
	vistos.erase("")
	conferir(certos and vistos.size() == 2 and vistos.keys().all(func(g): return Gestos.SERVICOS.reza.has(g)), "Reza de joelhos ou de braços pro céu (%s)" % str(vistos.keys()))
	await fim(v)
	# Jean, 28 dez: ao acabar de rezar, o aldeão deslizava rápido pro lado. Chegam oito no mesmo ponto de cada lugar de
	# oração, rezam lado a lado e vão embora. Em nenhum passo o desenho anda de lado.
	for tipo in ["Templo"]:
		v = await ilha(12)
		parados(v)
		var predio: Node3D = obra(v, tipo, true).modelo
		var r = v.rotinas
		var oito: Array = r.moradores.filter(func(m): return not m.crianca).slice(0, 8)
		for m in oito:
			m.esperar()
			m.oficio = ""
		r.rezar_perto(oito[0])
		var chegada: Vector2 = r.plano(oito[0].corpo.position) if oito[0].caminho.is_empty() else oito[0].caminho[-1]
		for m in oito:
			m.esperar()
			var fora: Vector2 = r.plano(predio.position).direction_to(chegada)
			m.corpo.position = v.solo_em(Vector3(chegada.x + fora.x, 0, chegada.y + fora.y))
			r.iniciar_rota(m, PackedVector2Array([chegada]), predio.position, "templo")
			m.recolhido = false
		var antes := {}
		var de_lado := 0.0
		var rezaram := {}
		var juntos := 0
		for i in 1500:
			v.tempo += DT
			r.atualizar(DT)
			var rezando: Array = oito.filter(func(m): return m.estado == "rezar")
			for m in oito:
				if m.estado == "rezar":
					rezaram[m] = true
				# O desenho, com o que ele sai do lugar da pessoa.
				var onde: Vector3 = m.corpo.transform * m.desvio.origin
				if antes.has(m) and m.corpo.visible and m.estado in ["voltar", "rezar", "templo"]:
					var frente: Vector3 = (m.corpo.global_basis * m.desvio.basis.z).normalized()
					var anda: Vector3 = (onde - antes[m]) / DT
					anda.y = 0.0
					if anda.length() > 0.4 and absf(anda.normalized().dot(frente)) < 0.5:
						de_lado = maxf(de_lado, anda.length())
				antes[m] = onde
			for a in rezando:
				for b in rezando:
					if a != b and r.plano(a.corpo.transform * a.desvio.origin).distance_to(r.plano(b.corpo.transform * b.desvio.origin)) < 0.6 and a.armado and b.armado:
						juntos += 1
			if rezaram.size() == 8 and oito.all(func(m): return m.estado not in ["templo", "rezar"]) and i > 300:
				break
		casos -= 1
		conferir(rezaram.size() == 8 and juntos == 0 and de_lado < 1.0, "%s: %d rezaram, %d um em cima do outro, deslizada de lado de até %.1f m/s" % [tipo, rezaram.size(), juntos, de_lado])
		await fim(v)

func folga() -> void:
	var v = await ilha(6)
	parados(v)
	var a = v.rotinas.moradores[0]
	var b = v.rotinas.moradores[1]
	for m in v.rotinas.moradores:
		m.esperar()
		m.corpo.position += Vector3(30, 0, 0) * int(m not in [a, b])
	b.corpo.position = a.corpo.position + Vector3(1.4, 0, 0.3)
	for m in [a, b]:
		m.estado = "passeio_pausa"
		m.tempo = 4.0
	var giro: float = a.corpo.rotation.y
	Gestos.folga(v, a)
	conferir(gesto_de(a) == "Conversar" and gesto_de(b) == "Conversar", "Dois parados juntos conversam")
	for i in 60:
		Gestos.acomodar(a, DT)
		Gestos.acomodar(b, DT)
	var frente := func(m) -> Vector3: return (m.corpo.basis * m.figura.basis * Vector3.BACK).normalized()
	conferir(frente.call(a).dot((b.corpo.position - a.corpo.position).normalized()) > 0.99 and frente.call(b).dot((a.corpo.position - b.corpo.position).normalized()) > 0.99 and a.corpo.rotation.y == giro, "Virados um pro outro, sem girar a pessoa da simulação")
	var meio: float = absf(fposmod(a.player.current_animation_position - b.player.current_animation_position, 6.0) - 3.0)
	conferir(meio < 0.1, "Um fala enquanto o outro escuta")
	a.animar("Man_Walk")
	for i in 60:
		Gestos.acomodar(a, DT)
	conferir(not a.fora_do_lugar and a.figura.transform.is_equal_approx(Transform3D.IDENTITY), "Andando, volta pro lugar")
	# Sozinho: senta, se espreguiça, acena pra alguém ou fica quieto.
	var vistos := {}
	b.estado = "espera"
	for i in 80:
		a.animar("Man_Idle")
		a.tempo = 4.0
		Gestos.folga(v, a)
		vistos[gesto_de(a)] = true
	conferir(vistos.size() == 4 and vistos.has("") and vistos.has("Sentar") and vistos.has("Acenar") and vistos.has("Espreguicar"), "Sozinho, varia (%s)" % str(vistos.keys()))
	a.animar("Man_Idle")
	Gestos.comecar_folga(a, "Acenar")
	for i in 400:
		if a.armado:
			Gestos.folgar(a, DT)
	conferir(a.player.current_animation == "Man_Idle", "O aceno acaba")
	seed(9)
	var x := randf()
	seed(9)
	Gestos.folga(v, a)
	conferir(x == randf(), "E não gasta o sorteio da simulação")
	await fim(v)

func carga() -> void:
	var v = await ilha(6)
	parados(v)
	var r = v.rotinas
	var m = r.moradores[0]
	m.esperar()
	var certo := true
	var jeitos := {}
	# O sorteio das cargas usa o gerador visual e independe dos quadros dos casos anteriores.
	Gestos.sorte.seed = 42
	for tipo in ["madeira", "pedra", "trigo", "fruta"]:
		for i in 12:
			m.tipo = tipo if tipo in ["madeira", "pedra"] else "madeira"
			m.carga = 2 if tipo in ["madeira", "pedra"] else 0
			m.trigo = 6 if tipo in ["trigo", "fruta"] else 0
			m.fruta = tipo == "fruta"
			m.animar("Man_Walk")
			r.mostrar_pacote(m)
			jeitos.get_or_add(tipo, {})[m.jeito] = true
			certo = certo and m.pacote.visible and m.player.current_animation == Gestos.COM_CARGA[m.jeito].Man_Walk
			m.animar("Man_Idle")
			certo = certo and m.player.current_animation == Gestos.COM_CARGA[m.jeito].Man_Idle
			m.animar("Man_Run")
			certo = certo and m.player.current_animation == Gestos.COM_CARGA[m.jeito].Man_Run
			var nas_maos: Mesh = m.pacote.get_child(0).mesh
			m.animar("Machado_De_Lado")
			certo = certo and m.pacote.get_child(0).mesh != nas_maos and m.pacote.get_child(0).mesh.get_aabb().position.y < 0.3
			m.animar("Man_Walk")
			certo = certo and m.pacote.get_child(0).mesh == nas_maos
			m.carga = 0
			m.trigo = 0
			r.mostrar_pacote(m)
			certo = certo and not m.pacote.visible and m.player.current_animation == "Man_Walk"
	conferir(certo, "Anda, corre e espera segurando a carga; trabalhando, ela fica no chão; entregou, os braços soltam")
	conferir(jeitos.keys().all(func(tipo): return jeitos[tipo].size() == 2), "Dois jeitos pra cada carga (%s)" % str(jeitos.values().map(func(d): return d.keys())))
	m.gravida_ate = 1e9
	var no_colo := false
	for i in 20:
		m.carga = 1
		m.tipo = "pedra"
		r.mostrar_pacote(m)
		no_colo = no_colo or m.jeito == "colo"
		m.carga = 0
		r.mostrar_pacote(m)
	conferir(not no_colo, "Grávida não leva nada na frente da barriga")
	m.gravida_ate = -1.0
	await fim(v)

# O machado chega no tronco: o desenho dá o passo que falta e a pessoa da simulação não sai do lugar.
func no_lugar() -> void:
	var v = await ilha(16)
	todos(v, Oficios.LENHADOR)
	parados(v)
	var pior := 0.0
	var vistos := 0
	for i in 2400:
		v._physics_process(DT)
		for m in trabalhando(v):
			var g: Dictionary = Gestos.GESTOS[gesto_de(m)]
			if Gestos.servico(m) != "arvore" or not g.has("alcance") or not is_equal_approx(m.avanco, m.avanco_alvo) or is_finite(m.direcao_final):
				continue
			var d: float = plano(m.fonte.position).distance_to(plano(m.corpo.position)) / m.corpo.scale.x
			vistos += 1
			pior = maxf(pior, absf(d - m.avanco - g.alcance - m.fonte.scale.x * 0.18 / m.corpo.scale.x))
	conferir(vistos > 50 and pior < 0.3, "A lâmina chega na casca (%d vezes, pior %.2f)" % [vistos, pior])
	await fim(v)

# Na pedreira, contra o corte em pé: a ferramenta encosta e não atravessa a rocha, e o pó sai na batida.
func pedreira() -> void:
	var v = await ilha(8)
	todos(v, Oficios.PEDREIRO)
	parados(v)
	obra(v, "Pedreira", true)
	var n: Node3D = v.pedreiras.locais.keys()[0]
	var m = v.rotinas.moradores[0]
	v.camera.position = n.global_position + Vector3(0, 8, 8)
	m.esperar()
	m.fonte = n
	m.posto = 1
	m.tipo = "pedra"
	var p: Vector2 = v.pedreiras.posto(n, 1)
	m.corpo.position = v.solo_em(Vector3(p.x, 0, p.y))
	v.pedreiras.comecar(m)
	var frente: Vector3 = -n.global_basis.z.normalized()
	m.corpo.rotation.y = atan2(frente.x, frente.z)
	conferir(Gestos.servico(m) == "pedreira" and Gestos.SERVICOS.pedreira.has(gesto_de(m)) and na_mao_certa(m), "Pedreiro na pedreira com a picareta")
	var ossos: Skeleton3D = m.postura.ossos
	var golpe: float = preload("res://pedreira_modelo.gd").GOLPE
	for nome in Gestos.SERVICOS.pedreira:
		m.animar(nome)
		if Gestos.GESTOS[nome].has("alcance"):
			Gestos.aproximar(m, Gestos.GESTOS[nome].alcance)
		Gestos.acomodar(m, INF)
		m.player.advance(0.5)
		var fundo := -INF
		for k in 40:
			m.player.seek(m.player.current_animation_length * k / 40.0, true)
			var mao: Transform3D = m.corpo.global_transform.affine_inverse() * ossos.global_transform * ossos.get_bone_global_pose(ossos.find_bone(Gestos.osso_da_ferramenta(nome)))
			mao.basis = mao.basis.orthonormalized()
			for q in Gestos.molde(Gestos.GESTOS[nome].ferramenta).pontos:
				fundo = maxf(fundo, (mao * q).z * m.corpo.scale.x)
		if nome == "Talhadeira":
			for q in Gestos.molde("talhadeira").pontos:
				fundo = maxf(fundo, (m.desvio * q).z * m.corpo.scale.x)
		conferir(fundo < golpe + 0.1 and (not Gestos.GESTOS[nome].has("bate") or fundo > golpe - 0.1), "%s: chega a %.2f m, a rocha está a %.2f" % [nome, fundo, golpe])
	# Uma batida por volta do clipe, no instante em que encosta, em qualquer ritmo.
	m.animar("Picareta_Na_Parede")
	m.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	m.player.seek(0.0, true)
	Gestos.bateu(m)
	var batidas := 0
	var na_hora := true
	for i in 380:
		m.player.advance(0.05)
		if Gestos.bateu(m):
			batidas += 1
			na_hora = na_hora and absf(m.player.current_animation_position / m.player.current_animation_length - 0.36) < 0.04
	conferir(batidas == 10 and na_hora, "O pó sai na batida (%d em 10 voltas)" % batidas)
	await fim(v)

# Com medo e a mão do deus em cima, o golpe quase para e os braços sobem com a ferramenta; a mão foi embora, o serviço volta.
func susto() -> void:
	var v = await ilha(8)
	todos(v, Oficios.LENHADOR)
	parados(v)
	andar(v, 200.0, func(): return trabalhando(v).any(func(m): return Gestos.servico(m) == "arvore"))
	var m = trabalhando(v).filter(func(n): return Gestos.servico(n) == "arvore")[0]
	v.camera.position = m.corpo.position + Vector3(0, 6, 8)
	m.tempo = 1e6
	var falta: float = m.tempo
	var passo := func(n: int):
		for i in n:
			m.postura.atualizar(v, m, DT, i * DT)
			Gestos.trabalhar(m, DT, 1.0)
	v.animo.medo = 100.0
	v.mao.mao.show()
	v.mao.ponto = m.corpo.position + Vector3(0.5, 0, 0.5)
	passo.call(120)
	conferir(m.postura.susto > 0.95 and m.player.speed_scale < 0.2 and na_mao_certa(m) and gesto_de(m) != "" and m.tempo == falta, "O susto segura o golpe, com a ferramenta na mão e sem mexer no serviço")
	v.mao.ponto += Vector3(60, 0, 0)
	passo.call(240)
	conferir(m.postura.susto < 0.01 and m.player.speed_scale > 0.99 and na_mao_certa(m), "A mão foi embora, volta a bater")
	v.mao.ponto = m.corpo.position
	passo.call(60)
	v.camera.position += Vector3(0, 200, 0)
	passo.call(2)
	conferir(m.player.speed_scale == 1.0, "Longe da câmera não fica preso no susto")
	# À toa, com um gesto do tempo livre: corre e larga o gesto.
	m.esperar()
	m.estado = "passeio_pausa"
	m.tempo = 5.0
	Gestos.comecar_folga(m, "Sentar")
	conferir(v.rotinas.correr_da_mao(m, plano(m.corpo.position) + Vector2(0.5, 0)) and m.estado == "fugir" and m.player.current_animation == "Man_Run", "Sentado, levanta e corre da mão")
	await fim(v)

func save() -> void:
	var v = await ilha(8)
	todos(v, Oficios.LENHADOR)
	parados(v)
	andar(v, 200.0, func(): return trabalhando(v).any(func(m): return Gestos.servico(m) == "arvore"))
	var i: int = v.rotinas.moradores.find(trabalhando(v).filter(func(m): return Gestos.servico(m) == "arvore")[0])
	var caminho := "user://gestos_test.save"
	conferir(Arquivo.gravar(caminho, Arquivo.capturar(v)), "Gravou no meio do corte")
	var d := Arquivo.ler(caminho)
	conferir(not str(d).contains("Machado"), "O gesto não vai no save")
	var w = preload("res://avora.tscn").instantiate()
	w.praca_salva = Arquivo.praca_de(d)
	root.add_child(w)
	w.set_physics_process(false)
	await physics_frame
	await physics_frame
	w.rotinas.preparar_mapa()
	conferir(Arquivo.restaurar(w, d), "Abriu")
	var m = w.rotinas.moradores[i]
	conferir(m.estado == "trabalhar" and Gestos.SERVICOS.arvore.has(gesto_de(m)) and na_mao_certa(m), "Volta com o machado na mão (%s)" % gesto_de(m))
	w.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	await fim(v)

func lote_de_longe() -> void:
	var v = await ilha(80)
	todos(v, Oficios.LENHADOR)
	parados(v)
	andar(v, 200.0, func(): return trabalhando(v).size() >= 3)
	var gente := trabalhando(v)
	v.camera.position = gente[0].corpo.position + Vector3.UP * 120
	v.multidao.atualizar(v, 0.1)
	var na_ilha := func() -> int: return v.multidao.lotes_de_ferramenta.reduce(func(a, l): return a + l.mm.visible_instance_count, 0)
	conferir(gente.all(func(m): return m.em_lote and not m.ferramenta.is_visible_in_tree()) and na_ilha.call() >= gente.size(), "De longe a ferramenta vai pro lote (%d)" % na_ilha.call())
	# O que vai pra placa cabe em meia precisão: inteiros até 2048, e o quadro com sobra de fração.
	var certo := true
	for k in Multidao.CLIPES.size():
		var c := Multidao.dados(v.multidao.clipes[Multidao.CLIPES[k]].y, 4095, true, k)
		certo = certo and c.g < 2048 and c.r < 256 and (int(c.g) >> 6) | (int(c.a) >> 1) << 5 == k and int(c.a) & 1 == 1 and (int(c.g) & 63) | (int(c.b) << 6) == 4095
	conferir(certo, "Clipe, cores e quadro voltam inteiros")
	v.camera.position = gente[0].corpo.position + Vector3.UP * 8
	v.multidao.atualizar(v, 0.1)
	conferir(not gente[0].em_lote and na_mao_certa(gente[0]) and gente[0].ferramenta.is_visible_in_tree(), "De perto ela volta pra mão")
	parados(v)
	for m in v.rotinas.moradores:
		m.animar("Man_Idle")
	v.multidao.atualizar(v, 0.1)
	conferir(na_ilha.call() == 0, "Sem serviço o lote de ferramentas fica vazio")
	await fim(v)

# Jean, 28 dez: de longe sumia o corpo e ficava só a carga. Quem trabalhou e depois trocou de ofício tem a ferramenta presa no
# esqueleto antes do chapéu, e era ela que entrava no molde: a malha saía vazia pra todo mundo com aquele chapéu.
func chapeu_de_longe() -> void:
	var pontos := []
	for trabalhou in [false, true]:
		var v = await ilha(80)
		parados(v)
		var gente: Array = v.rotinas.moradores
		var lista := Oficios.CHAPEU.keys()
		for i in gente.size():
			var m = gente[i]
			m.corpo.show()
			if trabalhou:
				m.animar("Machado_De_Lado")
				m.animar("Man_Idle")
			m.oficio = lista[i % lista.size()]
			m.estilo = Oficios.CHAPEU[m.oficio]
			v.Aparencia.vestir(m.corpo, m.estilo)
			m.carga = 1 + i % 3
			v.rotinas.mostrar_pacote(m)
		v.camera.position = gente[0].corpo.position + Vector3.UP * 300
		v.multidao.atualizar(v, 0.1)
		var malhas: Dictionary = v.multidao.malhas
		conferir(gente.all(func(m): return m.em_lote and m.pacote.is_visible_in_tree() and malhas.get(m.estilo) != null) \
			and v.multidao.lotes.values().all(func(l): return l.mm.mesh != null), "De longe, quem leva carga tem corpo, com os %d chapéus%s" % [malhas.size(), " postos depois da ferramenta" if trabalhou else ""])
		var estilos := malhas.keys()
		estilos.sort()
		pontos.append(estilos.map(func(e): return malhas[e].surface_get_array_len(0) if malhas[e] else 0))
		v.queue_free()
		await process_frame
	casos += 1
	conferir(pontos[0] == pontos[1] and pontos[0].size() == 5, "O chapéu de longe é o mesmo, com ou sem ferramenta no corpo")
