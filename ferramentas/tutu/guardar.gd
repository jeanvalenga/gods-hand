extends SceneTree
# O cocô e o montinho do Tutu, desenho do GPTÉCO (29 dez), do GLB pro .res: assim o jogo abre sem importar.
# godot --headless --path godot --script ../ferramentas/tutu/guardar.gd -- <pasta deste arquivo>
func _initialize() -> void:
	var de: String = OS.get_cmdline_user_args()[0]
	var para := "res://modelos/tutu/"
	# Com a luz do jogo o castanho virava quase preto e o ocre, laranja: só o tom, multiplicando a cor de cada vértice.
	var tom := {coco = Color(1.3, 2.1, 3.2), montinho = Color(1.0, 1.35, 2.1)}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(para))
	for nome in ["coco", "montinho"]:
		var doc := GLTFDocument.new()
		var estado := GLTFState.new()
		assert(doc.append_from_file(de.path_join(nome + ".glb"), estado) == OK)
		var cena := doc.generate_scene(estado)
		var malha: Mesh = cena.find_children("*", "MeshInstance3D", true, false)[0].mesh
		var mat: StandardMaterial3D = malha.surface_get_material(0)
		print(nome, " ", malha.get_faces().size() / 3, " triângulos, ", malha.get_aabb(), " cor por vértice: ", mat.vertex_color_use_as_albedo, " ", malha.surface_get_arrays(0)[Mesh.ARRAY_COLOR][0])
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = tom[nome]
		ResourceSaver.save(malha, para + nome + ".res", ResourceSaver.FLAG_COMPRESS)
		cena.free()
	quit()
