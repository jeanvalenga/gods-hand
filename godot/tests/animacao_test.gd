extends SceneTree

# Item 25 (21 dez): aldeão que desliza com a pose parada. O monitor fica em res://monitor_deslize.gd
# (o mesmo do diagnóstico no jogo) e conta só os quadros com passo de física.
# 1) Partida nova, animação normal: ninguém visível pode deslizar.
# 2) Prova do monitor: congela a animação de todos de propósito (ritmo 0); ele tem que acusar.
# Rodar nos três ritmos de quadro (revisão do GPT: a 144 fps o monitor antigo não via o congelamento):
# godot --headless --fixed-fps 30 --path godot --script res://tests/animacao_test.gd
# godot --headless --fixed-fps 60 --path godot --script res://tests/animacao_test.gd
# godot --headless --fixed-fps 144 --path godot --script res://tests/animacao_test.gd
const Monitor = preload("res://monitor_deslize.gd")
const QUADROS := 4000
const QUADROS_CONGELADO := 600
const QUADROS_GRANDE := 3000

func _initialize() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func testar() -> void:
	seed(7)
	var j = preload("res://partida.tscn").instantiate()
	j.caminho = "user://animacao-%d.save" % Time.get_ticks_usec()
	root.add_child(j)
	await physics_frame
	await physics_frame
	var v = j.vila
	j.abrir()
	j.comecar()
	var r = v.rotinas
	r.preparar_mapa()
	var ok := true
	var monitor := Monitor.new()
	var falhas: Array[String] = []
	for f in QUADROS:
		await process_frame
		for d in monitor.observar(r, v.camera)["novos"]:
			if falhas.size() < 10:
				falhas.append("quadro %d %s" % [f, Monitor.linha(d)])
	for linha in falhas:
		print("  DESLIZANDO ", linha)
	print("Animação normal: passos andando ", monitor.passos_andando, " deslizes ", monitor.total)
	ok = ok and monitor.passos_andando > 1000 and monitor.total == 0
	# Item 25 (21 dez): cidade com mais de 60 moradores e câmera afastada. Quem está longe vai pro
	# lote da multidão; quem sai de casa já longe entrava no lote com o player desligado e deslizava.
	# O monitor agora também olha o lote (o tempo da animação tem que andar).
	# Sem a tela de vitória dos 40 moradores (ela pausa a partida).
	j.nivel = 2
	var casas = v.construcao.casas_em_ordem()
	while r.moradores.size() <= r.MINIMO_PARA_ESPACAR + 3:
		r.nascer(casas[r.moradores.size() % casas.size()])
	v.camera.position += Vector3(0, 25, 25)
	var grande := Monitor.new()
	var falhas_grande: Array[String] = []
	for f in QUADROS_GRANDE:
		await process_frame
		for d in grande.observar(r, v.camera)["novos"]:
			if falhas_grande.size() < 10:
				falhas_grande.append("quadro %d %s" % [f, Monitor.linha(d)])
	for linha in falhas_grande:
		print("  DESLIZANDO ", linha)
	print("Cidade grande (", r.moradores.size(), " moradores): passos andando ", grande.passos_andando, " no lote ", grande.passos_no_lote, " deslizes ", grande.total)
	ok = ok and grande.passos_no_lote > 500 and grande.total == 0
	# Revisão do GPT (21 dez): acima de 45 m a IA de cada aldeão roda a cada 3 passos; o monitor
	# zerava a contagem nos passos pulados e não via nada. Câmera a uns 67 m, animação congelada
	# de propósito: tem que acusar.
	var centro := Vector3.ZERO
	for m in r.moradores:
		centro += m.corpo.position
	centro /= r.moradores.size()
	v.camera.position = centro + Vector3(0, 50, 45)
	v.camera.look_at(centro)
	var longe := Monitor.new()
	var pulados := 0
	var acima_de_45 := 0
	for f in QUADROS_CONGELADO:
		for m in r.moradores:
			m.player.speed_scale = 0.0
		await process_frame
		for m in r.moradores:
			if m.dt_pendente > 0.0:
				pulados += 1
		for d in longe.observar(r, v.camera)["novos"]:
			if d["distancia"] > r.DISTANCIA_LONGE:
				acima_de_45 += 1
	print("Congelado a ~67 m: passos andando ", longe.passos_andando, " no lote ", longe.passos_no_lote, " pulados ", pulados, " deslizes ", longe.total, " (acima de 45 m: ", acima_de_45, ")")
	var acusou_longe: bool = longe.passos_no_lote > 200 and pulados > 1000 and acima_de_45 > 0
	if not acusou_longe:
		print("  FALHA: o monitor não viu a animação congelada com a IA espaçada")
	ok = ok and acusou_longe
	v.camera.position = centro + Vector3(0, 25, 25)
	v.camera.look_at(centro)
	for f in 30:
		for m in r.moradores:
			m.player.speed_scale = 1.0
		await process_frame
	# Congelado de propósito: a rotina refaz o ritmo ao trocar de animação, então zera a cada quadro.
	var congelado := Monitor.new()
	for f in QUADROS_CONGELADO:
		for m in r.moradores:
			m.player.speed_scale = 0.0
		await process_frame
		congelado.observar(r, v.camera)
	print("Animação congelada: passos andando ", congelado.passos_andando, " deslizes ", congelado.total)
	var acusou: bool = congelado.passos_andando > 200 and congelado.total > 0
	if not acusou:
		print("  FALHA: o monitor não viu a animação congelada")
	ok = ok and acusou
	print("TUDO OK" if ok else "FALHOU")
	j.queue_free()
	quit(0 if ok else 1)
