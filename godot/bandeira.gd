extends RefCounted

# Só a obra prioritária leva este mastro. O pano aponta para +X local.
const MODELO = preload("res://modelos/bandeira.glb")
static var tecido: ShaderMaterial

static func criar() -> Node3D:
	var n := MODELO.instantiate()
	var pano: MeshInstance3D = n.get_node("Pano")
	if tecido == null:
		tecido = ShaderMaterial.new()
		tecido.shader = preload("res://bandeira.gdshader")
		tecido.set_shader_parameter("pano", pano.get_active_material(0).albedo_texture)
	pano.material_override = tecido
	pano.extra_cull_margin = 0.06
	return n

static func colocar(c, obra: Dictionary, n: Node3D) -> void:
	var opcoes := []
	if obra.tipo == "Estrada":
		for fracao in [0.5, 0.35, 0.65]:
			var trecho: Array = c.ponto_da_trilha(obra.trilha, fracao)
			var rumo: Vector2 = trecho[1]
			for s in [1, -1]:
				var q: Vector2 = trecho[0] + rumo.orthogonal() * s * (c.MEIA_LARGURA + c.LARGURA_DA_BEIRA + 0.18)
				opcoes.append([Vector3(q.x, 0, q.y), -rumo.angle()])
	else:
		var r: float = c.fichas[obra.tipo].raio_mundo()
		var giro: float = obra.modelo.rotation.y
		for lateral in [false, true]:
			for s in [1, -1]:
				var canto := Vector3(s * (r - 0.31), 0, r + 0.12)
				if lateral:
					canto = Vector3(s * (r + 0.12), 0, r - 0.31)
				opcoes.append([obra.modelo.position + canto.rotated(Vector3.UP, giro), giro + deg_to_rad(-35 if s == 1 else -145)])
	for opcao in opcoes:
		var p: Vector3 = opcao[0]
		var q := Vector2(p.x, p.z)
		if pe_livre(c, q):
			n.position = c.vila.solo_em(p)
			n.rotation.y = opcao[1]
			return
	n.position = c.vila.solo_em(opcoes[0][0])
	n.rotation.y = opcoes[0][1]

static func pe_livre(c, q: Vector2) -> bool:
	return c.livre(q, 0.09, true) and c.livre(q, 0.09, false)
