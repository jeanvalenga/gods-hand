extends RefCounted

# Cadeia no espaço local da peça. A curva de repouso acompanha o GLB.
var ossos := Skeleton3D.new()
var curva: PackedVector3Array
var pele: Skin

func _init(base: Node3D, pontos: PackedVector3Array) -> void:
	curva = pontos
	base.add_child(ossos)
	for i in curva.size():
		ossos.add_bone("Junta%d" % i)
		var origem := curva[i]
		if i > 0:
			ossos.set_bone_parent(i, i - 1)
			origem -= curva[i-1]
		ossos.set_bone_rest(i, Transform3D(Basis.IDENTITY, origem))
	ossos.reset_bone_poses()
	pele = ossos.create_skin_from_rest_transforms()

func vincular(parte: MeshInstance3D) -> void:
	var dados := parte.mesh.surface_get_arrays(0)
	var indices := PackedInt32Array()
	var pesos := PackedFloat32Array()
	for v: Vector3 in dados[Mesh.ARRAY_VERTEX]:
		var menor := INF
		var junta := 0
		var peso := 0.0
		for i in curva.size() - 1:
			var eixo := curva[i+1] - curva[i]
			var t := clampf((v - curva[i]).dot(eixo) / eixo.length_squared(), 0, 1)
			var d := v.distance_squared_to(curva[i] + t * eixo)
			if d < menor:
				menor = d
				junta = i
				peso = smoothstep(0.0, 1.0, t)
		indices.append_array([junta, junta+1, 0, 0])
		pesos.append_array([1.0-peso, peso, 0.0, 0.0])
	dados[Mesh.ARRAY_BONES] = indices
	dados[Mesh.ARRAY_WEIGHTS] = pesos
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	malha.surface_set_material(0, parte.mesh.surface_get_material(0))
	parte.mesh = malha
	parte.skin = pele
	parte.skeleton = parte.get_path_to(ossos)

func deformacao(i: int) -> Transform3D:
	return ossos.get_bone_global_pose(i) * Transform3D(Basis.IDENTITY, -curva[i])
