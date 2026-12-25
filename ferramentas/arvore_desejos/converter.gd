extends SceneTree
# Lê a saída do Python e grava as malhas e texturas em .res, sem precisar importar.
func _initialize():
	var org: String = OS.get_cmdline_user_args()[0]
	var des := "res://modelos/arvore_desejos/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(des))
	var meta = JSON.parse_string(FileAccess.get_file_as_string(org + "/meta.json"))
	for nome in meta.malhas:
		var q := FileAccess.get_file_as_bytes(org + "/" + nome + ".v").to_float32_array()
		var idx := FileAccess.get_file_as_bytes(org + "/" + nome + ".i").to_int32_array()
		var n := q.size() / 17
		var folha: bool = nome in ["folhas", "flores", "flores_festa", "folhas_longe", "flores_longe"]
		var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var c := PackedColorArray(); var e := PackedFloat32Array()
		for k in n:
			var o := k * 17
			v.append(Vector3(q[o], q[o+1], q[o+2])); nn.append(Vector3(q[o+3], q[o+4], q[o+5])); uv.append(Vector2(q[o+6], q[o+7])); c.append(Color(q[o+8], q[o+9], q[o+10], q[o+11]))
			if folha:
				e.append_array([q[o+12], q[o+13], q[o+14], q[o+15]]); uv2.append(Vector2(q[o+16], 0))
		var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = idx
		var fl := 0
		if folha:
			a[Mesh.ARRAY_TEX_UV2] = uv2; a[Mesh.ARRAY_CUSTOM0] = e; fl = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, nome, fl)
		if not folha:
			# Fica só com os níveis que não estragam a forma: abaixo de um quarto do peso o piso e os desejos somem.
			im.generate_lods(60, 25, [])
			var niveis := {}
			for k in im.get_surface_lod_count(0):
				if im.get_surface_lod_indices(0, k).size() > idx.size() * (0.1 if nome.begins_with("tronco") else 0.24):
					niveis[im.get_surface_lod_size(0, k)] = im.get_surface_lod_indices(0, k)
			im = ImporterMesh.new()
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], niveis, null, nome, fl)
		var m := im.get_mesh()
		m.resource_name = nome
		ResourceSaver.save(m, des + nome + ".res", ResourceSaver.FLAG_COMPRESS)
		var l := []
		if not folha: for k in im.get_surface_lod_count(0): l.append(im.get_surface_lod_indices(0, k).size() / 3)
		print(nome, " ", idx.size() / 3, " níveis ", l)
	for t in ["casca", "pedra", "metal", "icones"]:
		if not FileAccess.file_exists(org + "/../" + t + ".png"): continue
		var i := Image.load_from_file(org + "/../" + t + ".png"); i.generate_mipmaps()
		var pt := PortableCompressedTexture2D.new(); pt.create_from_image(i, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
		ResourceSaver.save(ImageTexture.create_from_image(i), des + "tex_" + t + ".res", ResourceSaver.FLAG_COMPRESS)
	print(meta.pontos)
	var s := "" 
	for p in meta.pontos: s += "\t\"%s\": Vector3(%.3f, %.3f, %.3f),\n" % [p, meta.pontos[p][0], meta.pontos[p][1], meta.pontos[p][2]]
	FileAccess.open(org + "/pontos.txt", FileAccess.WRITE).store_string(s)
	quit()
