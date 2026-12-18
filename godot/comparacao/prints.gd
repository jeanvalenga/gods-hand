extends SceneTree

# Prints de comparação entre renderizadores. Mesma ilha, mesma semente, mesmos ângulos.
# Uso: Godot --path godot --rendering-method <metodo> --resolution 1440x810 --script res://comparacao/prints.gd -- <pasta> <prefixo>
const ILHA = preload("res://avora.tscn")

func _initialize() -> void:
	executar.call_deferred()

func executar() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta: String = args[0] if args.size() > 0 else ProjectSettings.globalize_path("user://comparacao")
	var prefixo: String = args[1] if args.size() > 1 else RenderingServer.get_current_rendering_method()
	DirAccess.make_dir_recursive_absolute(pasta)
	seed(42017)
	var v = ILHA.instantiate()
	root.add_child(v)
	v.set_process_unhandled_input(false)
	for no in ["Atalhos", "Controles"]:
		if v.has_node(no):
			v.get_node(no).hide()
	# Deixa os aldeões saírem de casa e congela tudo para os dois renderizadores verem a mesma cena.
	var quadros := 0
	var inicio := Time.get_ticks_msec()
	while Time.get_ticks_msec() - inicio < 4000:
		await process_frame
		quadros += 1
	paused = true
	var aldeao: Vector3 = v.rotinas.moradores[0].corpo.global_position
	var vistas := {
		"1_geral": func(): v.vista(1),
		"2_praca": func():
			v.vista(1)
			v.alvo = Vector3(9, 15.4, 24)
			v.distancia = 30
			v.inclinacao = deg_to_rad(38)
			v.giro = deg_to_rad(40)
			v.atualizar_camera(),
		"3_casa": func(): v.vista(2),
		"4_aldeoes": func():
			v.vista(1)
			v.alvo = aldeao + Vector3.UP * 1.0
			v.distancia = 9
			v.inclinacao = deg_to_rad(24)
			v.giro = deg_to_rad(30)
			v.atualizar_camera(),
		"5_tutu": func(): v.vista(3),
		"6_templo": func(): v.vista(4),
	}
	for nome in vistas:
		vistas[nome].call()
		for i in 8:
			await process_frame
		var imagem := root.get_texture().get_image()
		imagem.save_png(pasta.path_join("%s_%s.png" % [prefixo, nome]))
	print("Prints em ", pasta, " | ", RenderingServer.get_current_rendering_method(), " | ", quadros, " quadros de aquecimento")
	quit()
