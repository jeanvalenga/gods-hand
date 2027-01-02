extends SceneTree
# Peso de CPU por quadro (passo de física e quadro desenhado, 60 FPS) na cidade do testador de FPS, sem render. Serve pra comparar duas
# versões: o mesmo arquivo roda nas antigas, que não têm vida nem Gravidade.
# A cidade vive e muda, e de uma partida pra outra o peso varia uns 15%. Por isso os casos se revezam na mesma partida, em blocos curtos:
# todos inteiros, 1 ferido em cada 10, todos feridos (mancando, com a barra à vista) e a esfera da Gravidade cheia.
# GENTE=300 SEMENTE=1 [BLOCOS=6] godot --headless --path godot --script res://tests/peso_sim.gd
const PASSO := 1.0 / 60
const QUADROS := 120
# Os primeiros quadros de cada bloco ainda são da troca.
const TROCA := 20
var gente := int(OS.get_environment("GENTE")) if OS.get_environment("GENTE") != "" else 300
var blocos := int(OS.get_environment("BLOCOS")) if OS.get_environment("BLOCOS") != "" else 6
var v
var chao: Vector3

func _initialize() -> void:
	var s := GDScript.new()
	s.source_code = FileAccess.get_file_as_string("res://cidade_cheia.gd").replace("const GENTE := 300", "const GENTE := %d" % gente)
	s.reload()
	preload("res://avora.gd").pronta = s
	medir.call_deferred(s)

func medir(cidade_script: GDScript) -> void:
	seed(int(OS.get_environment("SEMENTE")))
	# Sem isto o quadro espera a tela, e o peso do desenho some na espera.
	OS.low_processor_usage_mode = false
	Engine.max_fps = 0
	v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.set_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	if v.rotinas.mapa.region.size == Vector2i.ZERO:
		v.rotinas.preparar_mapa()
	var cidade = cidade_script.new(v)
	cidade.erguer()
	cidade.arrumar()
	cidade.passar(cidade.ACOMODAR)
	v.camera.look_at_from_position(Vector3(cidade.centro.x, 55, cidade.centro.y + 60), Vector3(cidade.centro.x, 10, cidade.centro.y))
	chao = v.solo_em(Vector3(cidade.centro.x, 0, cidade.centro.y))
	var casos: Array = ["inteiros", "alguns", "feridos", "esfera"] if "vida" in v else ["inteiros"]
	var passos := {}
	var desenhos := {}
	for caso in casos:
		passos[caso] = PackedFloat32Array()
		desenhos[caso] = PackedFloat32Array()
	for b in blocos * casos.size():
		var caso: String = casos[b % casos.size()]
		preparar(caso)
		for i in QUADROS:
			if caso == "esfera":
				# Sempre cheia: o tempo dela não acaba durante a medida.
				v.milagres.gravidade.resta = 5.0
			var t := Time.get_ticks_usec()
			v._physics_process(PASSO)
			v._process(PASSO)
			var fim := Time.get_ticks_usec()
			if i >= TROCA:
				passos[caso].append((fim - t) / 1000.0)
			# O resto é do motor: animações e o desenho das barras de vida.
			Engine.max_fps = 0
			await process_frame
			if i >= TROCA:
				desenhos[caso].append((Time.get_ticks_usec() - fim) / 1000.0)
		desfazer(caso)
	for caso in casos:
		var tempos: PackedFloat32Array = passos[caso]
		tempos.sort()
		print("PESO gente %d %s: média %.3f ms, mediana %.3f, p95 %.3f, pior %.2f | motor %.3f ms, moradores %d" % [gente, caso, media(tempos), tempos[tempos.size() / 2],
			tempos[int(tempos.size() * 0.95)], tempos[-1], media(desenhos[caso]), v.rotinas.moradores.size()])
	quit()

func media(lista: PackedFloat32Array) -> float:
	return Array(lista).reduce(func(a, x): return a + x, 0.0) / maxf(1.0, lista.size())

func preparar(caso: String) -> void:
	if caso in ["alguns", "feridos"]:
		for m in v.rotinas.moradores:
			if caso == "feridos" or m.id % 10 == 0:
				m.vital.parte = 0.3
				v.vida.feridos[m] = true
	elif caso == "esfera":
		for k in 3:
			v.lenha.criar(v.solo_em(chao + Vector3(k * 2 - 2, 0, 3)), 9)
		v.rotinas.fe = 500.0
		v.chao_do_quadro = chao
		v.milagres.escolha = "Gravidade"
		v.milagres.gravidade.abrir(chao)

func desfazer(caso: String) -> void:
	if caso in ["alguns", "feridos"]:
		for m in v.rotinas.moradores:
			v.vida.encher(m)
	elif caso == "esfera":
		v.cancelar()
		for i in 240:
			v.milagres.gravidade.atualizar(PASSO)
		for n in v.lenha.pilhas.keys():
			if v.rotinas.plano(n.position).distance_to(v.rotinas.plano(chao)) < 12.0:
				v.lenha.cancelar(n)
				v.lenha.pilhas[n].quantidade = 0
				v.lenha.atualizar(n)
