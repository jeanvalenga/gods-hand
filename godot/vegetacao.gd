extends RefCounted

# O mato é uma malha indexada por setor. O piso tem triângulos sem índice
# nas coordenadas da vila, inclusive nas peças de junção.
# Com guardar, cada setor tocado tem a malha e a visibilidade anteriores guardadas uma vez,
# para o molde da estrada poder devolver o mato ao mudar ou ao ser cancelado.
static func limpar(mato: Node3D, piso: MeshInstance3D, superficie: int, guardar: Variant = null) -> void:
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
			if guardar != null and setor not in guardar:
				guardar[setor] = [setor.mesh, setor.visible]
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

# Para o molde da estrada, que muda a cada metro: uma grade de 2 m com os vértices de cada setor
# (feita uma vez por setor) e um único recorte por setor para todas as faixas juntas.
const CELULA = 2.0

static func grade(setor: MeshInstance3D, grades: Dictionary) -> Dictionary:
	var vertices: PackedVector3Array = setor.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if setor in grades and grades[setor].total == vertices.size() and grades[setor].transformacao == setor.global_transform:
		return grades[setor]
	var mapa := {}
	var mundo := PackedVector2Array()
	mundo.resize(vertices.size())
	var transformacao := setor.global_transform
	for i in vertices.size():
		var p := transformacao * vertices[i]
		mundo[i] = Vector2(p.x, p.z)
		var chave := Vector2i(floori(p.x / CELULA), floori(p.z / CELULA))
		if chave in mapa:
			mapa[chave].append(i)
		else:
			mapa[chave] = [i]
	grades[setor] = {total=vertices.size(), transformacao=transformacao, mapa=mapa, mundo=mundo}
	return grades[setor]

static func limpar_faixas(mato: Node3D, piso: MeshInstance3D, superficies: Array, guardar: Variant, grades: Dictionary, apenas: MeshInstance3D = null) -> void:
	var paisagem = mato.get_parent().get("paisagem")
	if paisagem and guardar == null and apenas == null:
		paisagem.proibir_piso(piso, superficies)
	var grupos := []
	var uniao := Rect2()
	for k in superficies:
		if k < 0:
			continue
		var pontos := PackedVector2Array()
		var vertices: PackedVector3Array
		if piso.mesh is BoxMesh:
			# Laje indexada. Projetar só os dois triângulos da base, sem as laterais.
			var caixa := piso.mesh.get_aabb()
			for canto in [0,1,5, 0,5,4]:
				vertices.append(caixa.get_endpoint(canto))
		else:
			vertices = piso.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
		for p in vertices:
			var mundo: Vector3 = piso.global_transform * p
			pontos.append(Vector2(mundo.x, mundo.z))
		if pontos.is_empty():
			continue
		var limites := Rect2(pontos[0], Vector2.ZERO)
		for p in pontos:
			limites = limites.expand(p)
		limites = limites.grow(0.001)
		uniao = limites if grupos.is_empty() else uniao.merge(limites)
		grupos.append({limites=limites, pontos=pontos})
	if grupos.is_empty():
		return
	for setor: MeshInstance3D in setores_em(mato, uniao) if apenas == null else [apenas]:
		if not setor.visible:
			continue
		var caixa: AABB = setor.global_transform * setor.get_aabb()
		var area := Rect2(caixa.position.x, caixa.position.z, caixa.size.x, caixa.size.z)
		var g := grade(setor, grades)
		var dentro := PackedByteArray()
		dentro.resize(g.total)
		var algum := false
		for grupo in grupos:
			var limites: Rect2 = grupo.limites
			if not limites.intersects(area):
				continue
			var piso_grupo: PackedVector2Array = grupo.pontos
			for cx in range(floori(limites.position.x / CELULA), floori(limites.end.x / CELULA) + 1):
				for cz in range(floori(limites.position.y / CELULA), floori(limites.end.y / CELULA) + 1):
					for i in g.mapa.get(Vector2i(cx, cz), []):
						if dentro[i]:
							continue
						var q: Vector2 = g.mundo[i]
						if not limites.has_point(q):
							continue
						for j in range(0, piso_grupo.size(), 3):
							if Geometry2D.point_is_inside_triangle(q, piso_grupo[j], piso_grupo[j+1], piso_grupo[j+2]):
								dentro[i] = 1
								algum = true
								break
		if not algum:
			continue
		if guardar != null and setor not in guardar:
			guardar[setor] = [setor.mesh, setor.visible]
		var dados := setor.mesh.surface_get_arrays(0)
		var indices: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
		var fim := 0
		for i in range(0, indices.size(), 3):
			if dentro[indices[i]] or dentro[indices[i+1]] or dentro[indices[i+2]]:
				continue
			indices[fim] = indices[i]
			indices[fim+1] = indices[i+1]
			indices[fim+2] = indices[i+2]
			fim += 3
		if fim == indices.size():
			continue
		if fim == 0:
			setor.hide()
			continue
		indices.resize(fim)
		dados[Mesh.ARRAY_INDEX] = indices
		var nova := ArrayMesh.new()
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
		nova.surface_set_material(0, setor.mesh.surface_get_material(0))
		setor.mesh = nova

static func setores_em(mato: Node3D, limites: Rect2) -> Array:
	var lista := []
	for setor: MeshInstance3D in mato.find_children("*", "MeshInstance3D", true, false):
		var caixa: AABB = setor.global_transform * setor.get_aabb()
		if setor.visible and Rect2(caixa.position.x, caixa.position.z, caixa.size.x, caixa.size.z).intersects(limites):
			lista.append(setor)
	return lista

static func limites_da_superficie(piso: MeshInstance3D, k: int) -> Rect2:
	var vertices: PackedVector3Array = piso.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
	var limites := Rect2()
	for i in vertices.size():
		var p: Vector3 = piso.global_transform * vertices[i]
		limites = Rect2(p.x, p.z, 0, 0) if i == 0 else limites.expand(Vector2(p.x, p.z))
	return limites.grow(0.001)
