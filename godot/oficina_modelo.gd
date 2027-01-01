extends RefCounted

# Casa de Ofícios: modelo do GPTÉCO (construcoes_modelo.gd), com a marcenaria à esquerda, a forja à direita e a frente no +Z.
# De noite, a brasa da forja e as frestas da porta brilham numa malha só, que soma luz. Ela entra com a obra pronta e é um MultiMesh
# de uma cópia: quem mede a caixa ou as faces do prédio (martelo, colisão, clique) só olha MeshInstance3D.
const Construcoes = preload("res://construcoes_modelo.gd")
const BRASA := Color("ff7a2b")
const FRESTA := Color("ffb45e")
# Meio da cuba de brasas, no plano do prédio.
const FORJA := Vector3(1.72, 0.84, -1.05)
const BOCA := Vector3(1.8, 0.95, 0.65)

static var material_luz: ShaderMaterial
static var malha_luz: ArrayMesh

const SHADER_LUZ := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float noite = 0.0;
void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	}
}
void fragment() {
	// UV vai do meio (0,5) à beira; a fresta fica toda no meio.
	float a = pow(clamp(1.0 - length(UV - vec2(0.5)) * 2.0, 0.0, 1.0), 1.7);
	float fogo = 0.90 + 0.07 * sin(TIME * 5.1) + 0.05 * sin(TIME * 11.3 + 1.0);
	ALBEDO = COLOR.rgb * COLOR.a * 2.0 * a * fogo * noite;
}
"""

static func criar() -> Node3D:
	return Construcoes.criar("casa_de_oficios")

# A obra ficou pronta.
static func acender(n: Node3D) -> void:
	preparar()
	var lote := MultiMesh.new()
	lote.transform_format = MultiMesh.TRANSFORM_3D
	lote.mesh = malha_luz
	lote.instance_count = 1
	lote.set_instance_transform(0, Transform3D.IDENTITY)
	var no := MultiMeshInstance3D.new()
	no.name = "Luzes"
	no.multimesh = lote
	no.material_override = material_luz
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.visible = false
	n.add_child(no)

static func anoitecer(n: Variant, noite: float) -> void:
	if n == null or not is_instance_valid(n) or not n.has_node("Luzes"):
		return
	n.get_node("Luzes").visible = noite > 0.001
	material_luz.set_shader_parameter("noite", noite)

static func preparar() -> void:
	if material_luz != null:
		return
	material_luz = ShaderMaterial.new()
	material_luz.shader = Shader.new()
	material_luz.shader.code = SHADER_LUZ
	malha_luz = luzes()

static func luzes() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# `u` e `v` são as meias medidas; `beira` 1 apaga até a borda, 0 é cheia.
	var placa := func(c: Vector3, u: Vector3, v: Vector3, cor: Color, forca: float, beira := 1.0) -> void:
		for q in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
			st.set_color(Color(cor, forca))
			st.set_uv(Vector2(q[0], q[1]) * 0.5 * beira + Vector2(0.5, 0.5))
			st.add_vertex(c + u * q[0] + v * q[1])
	if Construcoes.e_florestal("casa_de_oficios"):
		# A boca do forno do modelo florestal, virada pra frente, e a mancha no chão do alpendre. A porta dele não tem fresta.
		placa.call(BOCA + Vector3(0, 0, 0.05), Vector3(0.62, 0, 0), Vector3(0, 0.46, 0), BRASA, 0.8)
		placa.call(Vector3(BOCA.x, 0.15, BOCA.z + 0.62), Vector3(0.62, 0, 0), Vector3(0, 0, 0.55), BRASA, 0.42)
		return st.commit()
	# Brasa: a cuba acesa, o clarão em volta e a mancha no chão do alpendre.
	placa.call(FORJA + Vector3(0, 0.05, 0), Vector3(0.36, 0, 0), Vector3(0, 0, 0.36), BRASA, 1.0)
	for k in 3:
		var d := Vector3(sin(PI * k / 3), 0, cos(PI * k / 3))
		placa.call(FORJA + Vector3(0, 0.12, 0), d * 0.55, Vector3.UP * 0.42, BRASA, 0.30)
	placa.call(Vector3(1.85, 0.10, -0.35), Vector3(0.62, 0, 0), Vector3(0, 0, 0.95), BRASA, 0.42)
	# Porta: o vão do meio, a soleira, o alto e os dois lados, por trás das tábuas. E um pouco de luz no degrau.
	var z := 1.476
	placa.call(Vector3(0, 1.06, z), Vector3(0.03, 0, 0), Vector3(0, 0.92, 0), FRESTA, 0.55, 0.0)
	for y in [0.12, 2.0]:
		placa.call(Vector3(0, y, z), Vector3(0.66, 0, 0), Vector3(0, 0.02, 0), FRESTA, 0.55, 0.0)
	for x in [-0.663, 0.663]:
		placa.call(Vector3(x, 1.06, z), Vector3(0.017, 0, 0), Vector3(0, 0.92, 0), FRESTA, 0.45, 0.0)
	placa.call(Vector3(0, 0.175, 1.78), Vector3(0.75, 0, 0), Vector3(0, 0, 0.30), FRESTA, 0.22)
	return st.commit()
