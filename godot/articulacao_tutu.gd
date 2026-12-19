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

func vincular(parte: MeshInstance3D, dados := []) -> void:
	if dados.is_empty():
		dados = parte.mesh.surface_get_arrays(0)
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

# O cotovelo/joelho divide a malha contínua. A pata acompanha o último osso.
var pata: Node3D
var repouso_pata: Transform3D

func preparar_membro(base: Node3D, braco: bool) -> void:
	pata = base.get_child(1)
	repouso_pata = pata.transform
	var parte: MeshInstance3D = base.get_child(0)
	var dados := parte.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var cores: PackedColorArray = dados[Mesh.ARRAY_COLOR]
	for i in vertices.size():
		var v := vertices[i]
		var t := -v.y / absf(pata.position.y)
		# Ombro e coxa mais cheios junto ao tronco, afinando antes da pata.
		var volume := lerpf(1.24, 0.93, smoothstep(0.03,0.57,t))
		v.x *= volume
		v.z *= volume
		v.x -= signf(base.position.x) * (0.14 if braco else 0.10) * (1.0 - smoothstep(-0.2,0.25,t))
		vertices[i] = v
		if t < 0.92 and cores[i].b > 0.4:
			cores[i] = Color("ec7928")
	dados[Mesh.ARRAY_VERTEX] = vertices
	dados[Mesh.ARRAY_COLOR] = cores
	vincular(parte, dados)

func dobrar(angulo: float, punho: float) -> void:
	ossos.set_bone_pose_rotation(1, Quaternion(Vector3.RIGHT, angulo))
	ossos.set_bone_pose_rotation(2, Quaternion(Vector3.RIGHT, punho))
	pata.transform = deformacao(2) * repouso_pata
