@tool
extends EditorScenePostImport

# Os modelos provisórios de Ávora usam cores de vértice em sRGB.
func _post_import(cena: Node) -> Object:
	for objeto in cena.find_children("*", "MeshInstance3D", true, false):
		var malha: Mesh = objeto.mesh
		for i in malha.get_surface_count():
			var material := malha.surface_get_material(i) as StandardMaterial3D
			if material:
				material.metallic_specular = 0.08
				if malha.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR:
					material.vertex_color_use_as_albedo = true
					material.vertex_color_is_srgb = true
	# A árvore é uma peça só em todo o jogo (lotes, contorno, brilho, caixa): a versão de longe vai guardada na malha de perto,
	# e copas.gd junta as duas. As construções ficam com o nó delas (construcoes_modelo.gd).
	var arquivo := get_source_file().get_file().get_basename()
	if arquivo in ["arvore", "arvore_b", "frutifera", "pinheiro"]:
		var longe := cena.find_child("Longe", true, false) as MeshInstance3D
		var perto := cena.find_child(arquivo, true, false) as MeshInstance3D
		if longe and perto:
			perto.mesh.set_meta("longe", longe.mesh)
			longe.get_parent().remove_child(longe)
			longe.free()
	return cena
