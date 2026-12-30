extends SceneTree
# godot --headless --path godot --script ../ferramentas/construcoes/chao_guardar.gd -- <pasta do chao.py>
func _initialize() -> void:
	var de: String = OS.get_cmdline_user_args()[0]
	for caso in [["terra", "res://modelos/terra.res"], ["faixa", "res://modelos/faixa_da_praca.res"]]:
		var imagem := Image.load_from_file(de.path_join(caso[0] + ".png"))
		imagem.convert(Image.FORMAT_RGBA8)
		imagem.generate_mipmaps()
		ResourceSaver.save(ImageTexture.create_from_image(imagem), caso[1], ResourceSaver.FLAG_COMPRESS)
	quit()
