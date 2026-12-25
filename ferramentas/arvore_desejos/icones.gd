extends SceneTree
# Fotografa os três desejos em fundo vazio (icones.py monta as medalhas).
func _initialize(): rodar.call_deferred()
func rodar():
	var M = load("res://arvore_desejos.gd")
	root.size = Vector2i(512,512); root.transparent_bg = true
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.7, 0.5, 0); l.light_energy = 1.3; root.add_child(l)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; root.add_child(c)
	for nome in M.DESEJOS:
		var ar: Node3D = M.criar()
		root.add_child(ar)
		for n in ar.get_children():
			if n is Node3D: n.visible = n.name == "Desejo" + nome.capitalize()
		var d: MeshInstance3D = ar.get_node("Desejo" + nome.capitalize())
		var q: AABB = d.mesh.get_aabb()
		var baixo := {"criancas": 0.62, "comida": 0.86, "moradia": 0.80}
		var alto: float = q.size.y * baixo[nome]
		var centro := d.position + Vector3(0, q.position.y + alto * 0.5, 0)
		c.size = maxf(alto, q.size.x) * 1.10
		c.look_at_from_position(centro + Vector3(4, 2.6, 9) if nome != "comida" else centro + Vector3(0, 1, 9), centro)
		for k in 4: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/ic_%s.png" % nome)
		ar.free()
	quit()
