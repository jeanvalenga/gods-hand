extends "res://tests/oficios_test.gd"

# Gestos do trabalho (28 dez): cada serviço com os dele, a ferramenta que aparece e some, o save, o lote de longe e a
# simulação igual. Rodar: godot --headless --path godot --script res://tests/gestos_test.gd (aceita nomes de casos)
const Gestos = preload("res://gestos.gd")
const Multidao = preload("res://multidao.gd")

func testar() -> void:
	var lista := {clipes = clipes, sorteio = sorteio, vila = vila_trabalhando, estrada = estrada, some = ferramenta_some, guardado = save, longe = lote_de_longe}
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
	if g == "":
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
		var osso := ossos.find_bone(Gestos.osso_da_ferramenta(nome))
		for k in 24:
			m.player.seek(a.length * k / 24.0, true)
			var mao := ossos.get_bone_global_pose(osso).origin * 100.0
			solta = maxf(solta, mao.distance_to(ossos.get_bone_global_pose(palma).origin * 100.0))
			mexe += mao.distance_to(antes) if antes.is_finite() else 0.0
			antes = mao
			for s in ["Foot.L", "Foot.R"]:
				pe = minf(pe, ossos.get_bone_global_pose(ossos.find_bone(s)).origin.z * 100.0)
		m.player.seek(0.0, true)
		var comeco := ossos.get_bone_global_pose(palma)
		m.player.seek(a.length - 0.001, true)
		var emenda := comeco.origin.distance_to(ossos.get_bone_global_pose(palma).origin) * 100.0
		conferir(a.loop_mode == Animation.LOOP_LINEAR and Gestos.sobra[nome] < 0.45 and solta < 0.6 and pe > -0.05 and emenda < 0.1 and (mexe > 0.5 or nome in Gestos.PAUSAS) and na_mao_certa(m),
			"%s: ferramenta na mão, pé no chão e volta sem tranco (sobra %.2f)" % [nome, Gestos.sobra[nome]])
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
			certos = certos and na_mao_certa(m) and (s == "" or Gestos.SERVICOS[s].has(g))
			if s != "":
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
	# Fruta e pilha continuam com a palma, até a parte do campo.
	m.esperar()
	m.fonte = v.mata.frutas.keys()[0]
	m.tipo = "fruta"
	m.estado = "trabalhar"
	Gestos.trabalhar(m, 0.0, 1.0)
	conferir(m.player.current_animation == Gestos.PALMA and na_mao_certa(m), "Fruta não se apanha com machado")
	m.esperar()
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
		certo = certo and c.g < 2048 and c.r < 256 and int(c.g) >> 6 == k and (int(c.g) & 63) | (int(c.b) << 6) == 4095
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
