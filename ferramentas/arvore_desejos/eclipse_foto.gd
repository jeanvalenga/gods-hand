extends SceneTree
# Fotos da Árvore do Eclipse e da Aurora na ilha: -- pasta=/x mal=0,0.25,0.5,0.75,1 so=a,p hora=h ign=0 festa=0
# Aurora: mal=-0.25 é +25%.
var arg := {}
func _initialize() -> void:
	# Relógio dos shaders parado: duas fotos iguais saem iguais, ponto por ponto.
	Engine.time_scale = 0.0
	for a in OS.get_cmdline_user_args():
		var p = a.split("="); arg[p[0]] = p[1] if p.size()>1 else "1"
	rodar.call_deferred()
func rodar() -> void:
	seed(42017)
	root.size = Vector2i(int(arg.get("w","1280")),int(arg.get("h","800")))
	var v = load("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_process_unhandled_input(false)
	await physics_frame
	await physics_frame
	if v.rotinas.mapa.region.size == Vector2i.ZERO: v.rotinas.preparar_mapa()
	for n in v.get_children():
		if n is Control: n.modulate.a = 0
	for i in 20: await physics_frame
	v.set_physics_process(false)
	var M = load("res://arvore_desejos.gd")
	var E = load("res://arvore_eclipse.gd")
	var ar: Node3D = v.desejos.no
	var A = load("res://arvore_aurora.gd") if ResourceLoader.exists("res://arvore_aurora.gd") else null
	if A != null and not ar.has_node("FloresAurora"): A.vestir(ar)
	var T := ar.position
	for nome in M.DESEJOS: ar.get_node("Desejo"+nome.capitalize()).visible = not arg.has("semdesejo"); ar.get_node("Desejo"+nome.capitalize()).scale = Vector3.ONE * M.ESCALA_DOS_DESEJOS
	if arg.has("hora"):
		v.ciclo.hora = float(arg.hora); v.ceu.atualizar(0.0)
		v.camera.environment.background_color = v.ceu.cor_do_ceu; v.camera.environment.fog_light_color = v.ceu.cor_do_ceu
	M.estado(ar, float(arg.get("ign","0")), float(arg.get("festa","0")))
	v.mao.mao.hide()
	# A foto manda: o jogo não mexe mais na árvore.
	v.desejos.colocada = false
	if arg.has("tutu"): v.tutu.corpo.position = ar.to_global(Vector3(3.5, 0, 8.5)); v.tutu.corpo.position.y = T.y
	var g: float = ar.rotation.y
	var alvos := {
		"a_arte": [T+Vector3.UP*4.6, 21.0, g, 0.42],
		"b_frente": [T+Vector3.UP*5.2, 21.0, g, 0.04],
		"e_tras": [T+Vector3.UP*4.6, 21.0, g+PI, 0.42],
		"f_jogo": [T+Vector3.UP*1, 45.0, g+0.3, 0.75],
		"g_longe": [T+Vector3.UP*2, 74.0, g+0.3, 0.63],
		"h_tronco": [T+Vector3.UP*3.6, 10.0, g, 0.16],
		"i_desejosE": [ar.to_global(M.PONTOS.gancho_criancas*Vector3(.85,1,1)+Vector3.DOWN*.6), 6.0, g, 0.12],
		"j_desejosD": [ar.to_global(M.PONTOS.gancho_moradia+Vector3.DOWN*.6), 5.0, g+0.2, 0.12],
		"n_berco": [ar.to_global(M.PONTOS.gancho_criancas+Vector3(.6,-1.0,0)), 3.6, g+0.45, 0.18],
		"k_base": [ar.to_global(Vector3(2.4,.8,4.6)), 5.5, g+0.35, 0.45],
		"l_vizinhos": [T.lerp(v.get_node("Poco").position, .45)+Vector3.UP*2.5, 27.0, g-0.5, 0.36],
		"q_piso": [T+Vector3(0,.7,0), 13.0, g+.2, 1.25],
		"m_copa": [T+Vector3(0,8.2,0), 11.0, g+.3, 0.5],
		"p_casas": [T+Vector3.UP*4.2, 25.0, g-0.42, 0.33],
		"t_tecla4": [T+Vector3.UP*4.4, 22.57, g+0.165, 0.339],
		"s_alta": [T+Vector3.UP*2.0, 26.0, g, 0.70],
		"c_medalhao": [ar.to_global(M.PONTOS.centro_do_sol), 3.4, g, 0.12],
		"r_perto": [T+Vector3.UP*4.0, 14.0, g-0.25, 0.20],
	}
	for mal in arg.get("mal", "0,0.25,0.5,0.75,1").split(","):
		M.anoitecer(ar, smoothstep(0.3, 0.9, v.ceu.escuro))
		var t0 := maxf(float(mal), 0.0)
		E.escurecer(ar, t0)
		if A != null:
			A.clarear(ar, maxf(-float(mal), 0.0))
			A.equilibrar(ar, -float(mal))
			M.estado(ar, float(arg.get("ign","0")), float(arg.get("festa","0")))
		for nome in v.desejos.materiais:
			v.desejos.materiais[nome].set_shader_parameter("mal", t0)
			v.desejos.materiais[nome].set_shader_parameter("noite", smoothstep(0.3, 0.9, v.ceu.escuro))
		for nome in alvos:
			if arg.has("so") and not Array(arg.so.split(",")).any(func(s): return nome.begins_with(s)): continue
			var a = alvos[nome]
			v.alvo = a[0]; v.distancia = a[1]; v.giro = a[2]; v.inclinacao = a[3]
			v.atualizar_camera()
			for i in 4: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg.pasta.path_join("%s_%d.png" % [nome, roundi(float(mal) * 100)]))
			print(nome, " ", mal, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " desenhos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
