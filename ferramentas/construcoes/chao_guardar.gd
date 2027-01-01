extends SceneTree
# godot --headless --path godot --script ../ferramentas/construcoes/chao_guardar.gd -- <pasta do chao.py>
func _initialize() -> void:
	var de: String = OS.get_cmdline_user_args()[0]
	var imagem := Image.load_from_file(de.path_join("terra.png"))
	imagem.convert(Image.FORMAT_RGBA8)
	imagem.generate_mipmaps()
	ResourceSaver.save(ImageTexture.create_from_image(imagem), "res://modelos/terra.res", ResourceSaver.FLAG_COMPRESS)
	quit()
