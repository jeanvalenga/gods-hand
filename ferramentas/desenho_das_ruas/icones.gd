extends SceneTree
# Os ícones do GPTÉCO (os SVG desta pasta) viram imagem .res, que abre sem importar. A 3x, pra tela grande.
# godot --headless --path godot --script ../ferramentas/desenho_das_ruas/icones.gd
func _initialize() -> void:
	var aqui: String = ProjectSettings.globalize_path("res://") + "../ferramentas/desenho_das_ruas/"
	for nome in ["circulo", "cruz", "livre"]:
		var imagem := Image.new()
		imagem.load_svg_from_string(FileAccess.get_file_as_string(aqui + nome + ".svg"), 3.0)
		imagem.generate_mipmaps()
		print(nome, " ", imagem.get_size(), " ", ResourceSaver.save(ImageTexture.create_from_image(imagem), "res://modelos/desenho_das_ruas/%s.res" % nome, ResourceSaver.FLAG_COMPRESS))
	quit()
