extends SceneTree
# uso: -- pasta=/x hora=h so=a,b ign=0 festa=0
var arg := {}
func _initialize() -> void:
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
	v.realocar_fontes()
	for n in v.get_children():
		if n is Control: n.modulate.a = 0
	for i in 20: await physics_frame
	v.set_physics_process(false)
	var M = load("res://arvore_desejos.gd")
	var t: Node3D = v.get_node("Templo")
	var T := t.position
	t.hide()
	var ar: Node3D = M.criar()
	v.add_child(ar)
	ar.position = T
	ar.rotation.y = float(arg.get("rot", "0.55"))
	if arg.has("templo"): ar.hide(); t.show()
	if arg.has("hora"):
		v.ciclo.hora = float(arg.hora); v.ceu.atualizar(0.0)
		v.camera.environment.background_color = v.ceu.cor_do_ceu; v.camera.environment.fog_light_color = v.ceu.cor_do_ceu
	for c in v.ceu.copias_templo: c.visible = false
	M.anoitecer(ar, smoothstep(0.3, 0.9, v.ceu.escuro))
	M.estado(ar, float(arg.get("ign","0")), float(arg.get("festa","0")))
	v.mao.mao.hide()
	if arg.has("icones"): M.icones(ar, ["criancas","comida","moradia"])
	var g: float = ar.rotation.y
	var alvos := {
		"a_arte": [T+Vector3.UP*4.6, 21.0, g, 0.42],
		"b_frente": [T+Vector3.UP*5.2, 21.0, g, 0.04],
		"c_lado": [T+Vector3.UP*5.2, 21.0, g+PI/2, 0.06],
		"d_cima": [T+Vector3.UP*4, 24.0, g, 1.5],
		"e_tras": [T+Vector3.UP*4.6, 21.0, g+PI, 0.42],
		"f_jogo": [T+Vector3.UP*1, 45.0, g+0.3, 0.75],
		"g_longe": [Vector3(5,15.4,22), 74.0, 1.03, 0.63],
		"h_tronco": [T+Vector3.UP*3.6, 10.0, g, 0.16],
		"i_desejosE": [ar.to_global(M.PONTOS.gancho_criancas*Vector3(.85,1,1)+Vector3.DOWN*.6), 6.0, g, 0.12],
		"j_desejosD": [ar.to_global(M.PONTOS.gancho_moradia+Vector3.DOWN*.6), 5.0, g+0.2, 0.12],
		"k_base": [ar.to_global(Vector3(2.4,.8,4.6)), 5.5, g+0.35, 0.45],
		"l_vizinhos": [T.lerp(v.get_node("Poco").position, .45)+Vector3.UP*2.5, 27.0, g-0.5, 0.36],
		"p_casas": [T+Vector3.UP*4.2, 25.0, g-0.42, 0.33],
		"q_cima": [T+Vector3.UP*3, 30.0, g+0.2, 1.12],
		"r_perto": [T+Vector3.UP*4.0, 14.0, g-0.25, 0.20],
		"m_copa": [T+Vector3(0,8.2,0), 11.0, g+.3, 0.5],
	}
	for nome in alvos:
		if arg.has("so") and not Array(arg.so.split(",")).any(func(s): return nome.begins_with(s)): continue
		var a = alvos[nome]
		v.alvo = a[0]; v.distancia = a[1]; v.giro = a[2]; v.inclinacao = a[3]
		v.atualizar_camera()
		if a[3] > 1.4: v.camera.look_at_from_position(a[0]+Vector3(sin(g)*.4,a[1],cos(g)*.4), a[0])
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(arg.pasta.path_join(nome+".png"))
		print(nome, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
