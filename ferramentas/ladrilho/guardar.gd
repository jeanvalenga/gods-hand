extends SceneTree
# godot --headless --path godot --script ../ferramentas/ladrilho/guardar.gd -- <pasta do gerar.py>
func _initialize() -> void:
	var de: String = OS.get_cmdline_user_args()[0]
	var para := "res://modelos/ladrilho/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(para))
	for nome in ["cor", "relevo", "beira", "beira_relevo"]:
		var imagem := Image.load_from_file(de.path_join(nome + ".png"))
		imagem.convert(Image.FORMAT_RG8 if "relevo" in nome else Image.FORMAT_RGBA8 if nome == "beira" else Image.FORMAT_RGB8)
		imagem.generate_mipmaps()
		ResourceSaver.save(ImageTexture.create_from_image(imagem), para + nome + ".res", ResourceSaver.FLAG_COMPRESS)
	quit()
