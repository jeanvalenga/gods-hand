extends RefCounted

# A bandeirinha dourada da obra que o jogador pôs na frente (construcao.priorizar). Provisória e discreta: um mastro e um
# pano de três pontas. O desenho definitivo é do GPTÉCO.
const HUD = preload("res://hud.gd")
const ALTURA := 2.4
static var pano: ArrayMesh

static func criar() -> Node3D:
	var n := Node3D.new()
	n.name = "Bandeira"
	var mastro := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.035
	cilindro.bottom_radius = 0.05
	cilindro.height = ALTURA
	cilindro.radial_segments = 6
	mastro.mesh = cilindro
	mastro.position.y = ALTURA / 2
	mastro.material_override = tinta("OuroEscuro")
	n.add_child(mastro)
	if pano == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in [Vector3(0, 0.3, 0), Vector3(0.8, 0.02, 0), Vector3(0, -0.3, 0)]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(p)
		pano = st.commit()
	var flamula := MeshInstance3D.new()
	flamula.mesh = pano
	flamula.position.y = ALTURA - 0.32
	flamula.material_override = tinta("OuroForte")
	n.add_child(flamula)
	return n

static func tinta(nome: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = HUD.cor(nome)
	m.roughness = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
