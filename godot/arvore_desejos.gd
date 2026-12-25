extends RefCounted

# Árvore dos Desejos (ideia do Jean e do GPTÉCO, 25 dez). Só o modelo: quem liga os desejos ao jogo é outra rodada.
# As malhas saem de ferramentas/arvore_desejos (Python) e ficam em .res, então o atalho do Jean abre sem importar.
# Medidas do mundo: base de 12 m, uns 10 m de altura, a frente é o +Z. Cada parte é um nó com nome próprio:
#   Tronco, Folhas, Flores, FloresFesta, Base, Metal, Verde, Tigelas, Chamas, Sol e os três desejos.
# Os pontos de encaixe (PONTOS) têm dois ganchos vagos para desejos futuros.
const PASTA = "res://modelos/arvore_desejos/"
const PONTOS := {
	"gancho_criancas": Vector3(-4.771, 5.130, 1.413),
	"gancho_comida": Vector3(-3.320, 4.617, 0.370),
	"gancho_moradia": Vector3(4.149, 4.920, 1.480),
	"gancho_vago_1": Vector3(1.037, 4.688, -3.124),
	"gancho_vago_2": Vector3(0.999, 5.187, -4.746),
	"gancho_sol": Vector3(0.000, 5.620, 0.000),
	"centro_do_sol": Vector3(0.000, 4.570, 0.000),
	"chama_1": Vector3(3.828, 1.000, 2.210),
	"chama_2": Vector3(0.000, 1.000, 4.420),
	"chama_3": Vector3(-3.828, 1.000, 2.210),
	"chama_4": Vector3(-3.828, 1.000, -2.210),
	"chama_5": Vector3(-0.000, 1.000, -4.420),
	"chama_6": Vector3(3.828, 1.000, -2.210),
}
const DESEJOS := {"criancas": "gancho_criancas", "comida": "gancho_comida", "moradia": "gancho_moradia"}
# nome do nó: [malha, textura, relevo, aspereza, brilho, metal]
# Distância da câmera em que a copa troca para a versão leve.
const LONGE := 58.0
const PARTES := {
	"Tronco": ["tronco", "casca", 0.05, 0.9, 0.12, 0.0],
	"Base": ["base", "pedra", 0.012, 0.88, 0.2, 0.0],
	"Metal": ["metal", "metal", 0.0, 0.42, 0.55, 0.0],
	"Tigelas": ["tigelas", "metal", 0.0, 0.40, 0.55, 0.0],
	"Verde": ["verde", "", 0.0, 0.95, 0.05, 0.0],
}
const CHAMA := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float noite = 0.0;
varying float fase;
void vertex() {
	fase = MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z * 2.3;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
	VERTEX *= step(0.01, noite);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME * 5.0 + fase;
	p.x += (sin(t + p.y * 5.0) * 0.10 + sin(t * 1.7 + p.y * 9.0) * 0.05) * p.y;
	float alto = 0.62 + 0.05 * sin(t * 1.3);
	float y = (p.y - 0.10) / alto;
	float larg = 0.30 * sqrt(clamp(y * 3.2, 0.0, 1.0)) * pow(clamp(1.0 - y, 0.0, 1.0), 0.8);
	float corpo = smoothstep(larg, larg * 0.35, abs(p.x)) * step(0.0, y) * step(y, 1.0);
	float halo = pow(clamp(1.0 - length(vec2(p.x, (p.y - 0.35) * 1.5)), 0.0, 1.0), 2.4);
	vec3 cor = mix(vec3(1.0, 0.42, 0.08), vec3(1.0, 0.93, 0.62), smoothstep(larg, 0.0, abs(p.x)) * (1.0 - y * 0.6));
	ALBEDO = (cor * corpo * 1.25 + vec3(1.0, 0.55, 0.18) * halo * 0.38) * noite;
}
"""
const HALO := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float forca = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(1.0, 0.70, 0.30) * pow(clamp(1.0 - d, 0.0, 1.0), 2.2) * (0.92 + 0.08 * sin(TIME * 1.7)) * forca;
}
"""
static var materiais := {}

static func criar() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "ArvoreDosDesejos"
	for nome in PARTES:
		var p: Array = PARTES[nome]
		parte(raiz, nome, p[0], material(p[0], p[1], p[2], p[3], p[4], p[5]))
	# De longe entram folhas maiores e em menor número (um quinto do peso); a sombra é sempre a delas.
	alcance(parte(raiz, "Folhas", "folhas", folhagem("folhas", 0.0)), 0.0, LONGE)
	alcance(parte(raiz, "FolhasLonge", "folhas_longe", folhagem("folhas", 0.0)), LONGE, 0.0)
	alcance(parte(raiz, "Flores", "flores", folhagem("flores", 1.0)), 0.0, LONGE)
	alcance(parte(raiz, "FloresLonge", "flores_longe", folhagem("flores", 1.0)), LONGE, 0.0)
	for nome in ["Metal", "Verde"]:
		raiz.get_node(nome).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.get_node("Tronco").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# O tronco faz sombra por uma forma mais magra: assim ele não risca serrilhado em si mesmo.
	parte(raiz, "SombraDoTronco", "tronco_sombra", materiais["tronco"]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var sombra := parte(raiz, "SombraDaCopa", "folhas_longe", folhagem("folhas", 0.0))
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	sombra.position.y = -0.22
	var festa := parte(raiz, "FloresFesta", "flores_festa", folhagem("flores", 1.0))
	festa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	festa.visible = false
	parte(raiz, "Sol", "sol", material("sol", "metal", 0.0, 0.34, 0.6, 0.0), "gancho_sol")
	materiais["sol"].set_shader_parameter("rebatida", 0.6)
	for nome in DESEJOS:
		parte(raiz, "Desejo" + nome.capitalize(), "desejo_" + nome, material("desejos", "metal", 0.0, 0.8, 0.2, 0.0), DESEJOS[nome])
	for nome in PONTOS:
		var m := Marker3D.new()
		m.name = nome.to_pascal_case()
		m.position = PONTOS[nome]
		raiz.add_child(m)
	var fogo := QuadMesh.new()
	fogo.size = Vector2(0.9, 1.1)
	fogo.center_offset = Vector3(0, 0.50, 0)
	fogo.material = do_codigo("chama", CHAMA)
	for k in 6:
		luz(raiz, "Chama%d" % (k + 1), fogo, PONTOS["chama_%d" % (k + 1)])
	var brilho := QuadMesh.new()
	brilho.size = Vector2.ONE * 4.2
	brilho.material = do_codigo("halo", HALO)
	luz(raiz, "HaloDoSol", brilho, PONTOS.centro_do_sol)
	return raiz

static func alcance(n: GeometryInstance3D, perto: float, longe: float) -> void:
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_begin = perto
	n.visibility_range_end = longe

static func parte(raiz: Node3D, nome: String, malha: String, mat: Material, ponto := "") -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = nome
	n.mesh = load(PASTA + malha + ".res")
	n.material_override = mat
	if ponto != "":
		n.position = PONTOS[ponto]
	raiz.add_child(n)
	return n

static func luz(raiz: Node3D, nome: String, malha: Mesh, lugar: Vector3) -> void:
	var n := MeshInstance3D.new()
	n.name = nome
	n.mesh = malha
	n.position = lugar
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visible = false
	n.add_to_group("luz_da_arvore")
	raiz.add_child(n)

static func material(nome: String, textura: String, relevo: float, aspereza: float, brilho: float, metal: float) -> ShaderMaterial:
	if not materiais.has(nome):
		var m := ShaderMaterial.new()
		m.shader = preload("res://arvore_desejos.gdshader")
		if textura != "":
			m.set_shader_parameter("textura", load(PASTA + "tex_" + textura + ".res"))
		for par in {"relevo": relevo, "aspereza": aspereza, "brilho": brilho, "metal": metal}.keys():
			m.set_shader_parameter(par, {"relevo": relevo, "aspereza": aspereza, "brilho": brilho, "metal": metal}[par])
		materiais[nome] = m
	return materiais[nome]

static func folhagem(nome: String, flor: float) -> ShaderMaterial:
	if not materiais.has(nome):
		var m := ShaderMaterial.new()
		m.shader = preload("res://arvore_desejos_folhas.gdshader")
		m.set_shader_parameter("flor", flor)
		materiais[nome] = m
	return materiais[nome]

static func do_codigo(nome: String, codigo: String) -> ShaderMaterial:
	if not materiais.has(nome):
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = codigo
		materiais[nome] = m
	return materiais[nome]

# 0 de dia, 1 de noite: acende o sol, as tigelas e a luz quente já calculada nas malhas.
static func anoitecer(raiz: Node3D, valor: float) -> void:
	for nome in materiais:
		materiais[nome].set_shader_parameter("forca" if nome == "halo" else "noite", valor * (0.42 if nome == "halo" else 1.0))
	for n in raiz.get_children():
		if n.is_in_group("luz_da_arvore"):
			n.visible = valor > 0.01

# Estados da arte do GPTÉCO: ignorado de 0 a 1 (desbota e perde folhas) e festa de 0 a 1 (florida e dourada).
static func estado(raiz: Node3D, ignorado: float, festa: float) -> void:
	for nome in ["folhas", "flores"]:
		if materiais.has(nome):
			materiais[nome].set_shader_parameter("murcha", ignorado)
			materiais[nome].set_shader_parameter("queda", ignorado * (0.62 if nome == "folhas" else 1.0))
			materiais[nome].set_shader_parameter("festa", festa)
	raiz.get_node("FloresFesta").visible = festa > 0.0
	materiais["sol"].set_shader_parameter("apagado", ignorado)
	materiais["desejos"].set_shader_parameter("apagado", ignorado * 0.8)
