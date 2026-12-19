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
		var volume := lerpf(1.06, 0.98, smoothstep(0.03,0.57,t))
		v.x *= volume
		v.z *= volume
		v.x -= signf(base.position.x) * (0.29 if braco else 0.11) * (1.0 - smoothstep(-0.16,0.42,t))
		vertices[i] = v
		if t < 0.77 and cores[i].b > 0.4:
			cores[i] = Color("ec7928")
		cores[i] = cores[i].lerp(Color("ffefc9"), smoothstep(0.68, 0.95, t))
	dados[Mesh.ARRAY_VERTEX] = vertices
	dados[Mesh.ARRAY_COLOR] = cores
	vincular(parte, dados)
	var textura: Texture2D = parte.mesh.surface_get_material(0).albedo_texture
	for dedo in pata.get_children():
		if dedo is MeshInstance3D:
			texturizar(dedo, textura)
	pelagem(parte, false)

static func texturizar(parte: MeshInstance3D, textura: Texture2D) -> void:
	var mat: StandardMaterial3D = parte.mesh.surface_get_material(0).duplicate()
	mat.albedo_texture = textura
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.28
	parte.material_override = mat

# Tufos curtos, distribuídos pela área dos triângulos, no mesmo esqueleto
# da superfície. Gerar só na montagem, sem alterar o sorteio da partida.
func pelagem(parte: MeshInstance3D, orelha: bool) -> void:
	var dados := parte.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var normais: PackedVector3Array = dados[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
	var rng := RandomNumberGenerator.new()
	rng.seed = 311
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, indices.size(), 3):
		var a := indices[i]
		var b := indices[i+1]
		var c := indices[i+2]
		var area := (pontos[b]-pontos[a]).cross(pontos[c]-pontos[a]).length() * 0.5
		for j in int(area * 380 + rng.randf()):
			var u := sqrt(rng.randf())
			var v := rng.randf() * u
			var p := pontos[a]*(1-u) + pontos[b]*(u-v) + pontos[c]*v
			if orelha and p.y > 0.38:
				continue
			var n := (normais[a]*(1-u) + normais[b]*(u-v) + normais[c]*v).normalized()
			var lateral := n.cross(Vector3.UP).normalized()
			var base := p - n * 0.009
			var fio := n * rng.randf_range(0.025,0.066) + lateral * rng.randf_range(-0.03,0.03)
			fio.y += rng.randf_range(0.032,0.097) * (1 if orelha else -1)
			var branco := 0.0 if orelha else smoothstep(0.67,0.91, p.y / pata.position.y)
			var cor := Color("df6723").lerp(Color("ffefcf"), branco).darkened(rng.randf_range(0,0.18))
			st.set_normal(n)
			st.set_color(cor)
			st.add_vertex(base - lateral * 0.010)
			st.add_vertex(base + lateral * 0.010)
			st.add_vertex(base + fio)
	var tufos := MeshInstance3D.new()
	tufos.name = "Pelagem"
	ossos.get_parent().add_child(tufos)
	tufos.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	tufos.mesh.surface_set_material(0,mat)
	tufos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vincular(tufos)

func dobrar(angulo: float, punho: float) -> void:
	ossos.set_bone_pose_rotation(1, Quaternion(Vector3.RIGHT, angulo))
	ossos.set_bone_pose_rotation(2, Quaternion(Vector3.RIGHT, punho))
	pata.transform = deformacao(2) * repouso_pata
