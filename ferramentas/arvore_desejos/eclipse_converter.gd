extends SceneTree
# Grava as peças do Eclipse em .res: godot --headless --path godot --script .../eclipse_converter.gd -- <pasta do eclipse.py>
func _initialize():
	var org: String = OS.get_cmdline_user_args()[0]
	for nome in JSON.parse_string(FileAccess.get_file_as_string(org + "/eclipse.json")):
		var q := FileAccess.get_file_as_bytes(org + "/" + nome + ".v").to_float32_array()
		var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var e := PackedFloat32Array()
		for o in range(0, q.size(), 17):
			v.append(Vector3(q[o], q[o+1], q[o+2])); n.append(Vector3(q[o+3], q[o+4], q[o+5])); uv.append(Vector2(q[o+6], q[o+7])); c.append(Color(q[o+8], q[o+9], q[o+10], q[o+11])); e.append_array([q[o+12], q[o+13], q[o+14], q[o+15]])
		var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_CUSTOM0] = e
		a[Mesh.ARRAY_INDEX] = FileAccess.get_file_as_bytes(org + "/" + nome + ".i").to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.resource_name = nome
		ResourceSaver.save(m, "res://modelos/arvore_desejos/" + nome + ".res", ResourceSaver.FLAG_COMPRESS)
		print(nome, " ", a[Mesh.ARRAY_INDEX].size() / 3, " triângulos")
	quit()
