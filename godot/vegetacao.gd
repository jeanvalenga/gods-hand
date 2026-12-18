extends RefCounted

# O mato é uma malha indexada por setor. O piso tem triângulos sem índice
# nas coordenadas da vila, inclusive nas peças de junção.
static func limpar(mato: Node3D, piso: MeshInstance3D, superficie: int) -> void:
	if superficie < 0:
		return
	var pontos := PackedVector2Array()
	for p in piso.mesh.surface_get_arrays(superficie)[Mesh.ARRAY_VERTEX]:
		var mundo: Vector3 = piso.global_transform * p
		pontos.append(Vector2(mundo.x, mundo.z))
	var limites := Rect2(pontos[0], Vector2.ZERO)
	for p in pontos:
		limites = limites.expand(p)
	limites = limites.grow(0.001)
	for setor: MeshInstance3D in mato.find_children("*", "MeshInstance3D", true, false):
		if not setor.visible:
			continue
		var caixa: AABB = setor.global_transform * setor.get_aabb()
		var area := Rect2(caixa.position.x, caixa.position.z, caixa.size.x, caixa.size.z)
		if area.intersects(limites):
			recortar(setor, limites, pontos)

static func recortar(setor: MeshInstance3D, limites: Rect2, piso: PackedVector2Array) -> void:
	var dados := setor.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
	var dentro := PackedByteArray()
	dentro.resize(vertices.size())
	var transformacao := setor.global_transform
	var mudou := false
	for i in vertices.size():
		var p := transformacao * vertices[i]
		var q := Vector2(p.x, p.z)
		if not limites.has_point(q):
			continue
		for j in range(0, piso.size(), 3):
			if Geometry2D.point_is_inside_triangle(q, piso[j], piso[j+1], piso[j+2]):
				dentro[i] = 1
				mudou = true
				break
	if not mudou:
		return

	# Conservar a malha importada para as outras partidas e instâncias.
	var fim := 0
	for i in range(0, indices.size(), 3):
		if dentro[indices[i]] or dentro[indices[i+1]] or dentro[indices[i+2]]:
			continue
		indices[fim] = indices[i]
		indices[fim+1] = indices[i+1]
		indices[fim+2] = indices[i+2]
		fim += 3
	if fim == indices.size():
		return
	if fim == 0:
		setor.hide()
		return
	indices.resize(fim)
	dados[Mesh.ARRAY_INDEX] = indices
	var nova := ArrayMesh.new()
	nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	nova.surface_set_material(0, setor.mesh.surface_get_material(0))
	setor.mesh = nova
