extends RefCounted

# Árvore dos Desejos (ideia do Jean e do GPTÉCO, 25 dez). Só o modelo: quem liga os desejos ao jogo é outra rodada.
# As malhas saem de ferramentas/arvore_desejos (Python) e ficam em .res, então o atalho do Jean abre sem importar.
# Medidas do mundo: base de 12 m, uns 10 m de altura, a frente é o +Z. Cada parte é um nó com nome próprio:
#   Tronco, Folhas, Flores, FloresFesta, Base, Metal, Verde, Tigelas, Chamas, Sol e os três desejos.
# Os pontos de encaixe (PONTOS) têm dois ganchos vagos para desejos futuros.
const PASTA = "res://modelos/arvore_desejos/"
const PONTOS := {
	"gancho_criancas": Vector3(-6.030, 5.508, 1.840),
	"gancho_comida": Vector3(-4.021, 4.910, 0.533),
	"gancho_moradia": Vector3(5.437, 5.337, 1.666),
	"gancho_vago_1": Vector3(1.037, 4.688, -3.124),
	"gancho_vago_2": Vector3(0.999, 5.187, -4.746),
	"gancho_sol": Vector3(0.000, 5.700, 0.000),
	"centro_do_sol": Vector3(0.000, 4.600, 0.000),
	"chama_1": Vector3(3.828, 1.000, 2.210),
	"chama_2": Vector3(0.000, 1.000, 4.420),
	"chama_3": Vector3(-3.828, 1.000, 2.210),
	"chama_4": Vector3(-3.828, 1.000, -2.210),
	"chama_5": Vector3(-0.000, 1.000, -4.420),
	"chama_6": Vector3(3.828, 1.000, -2.210),
	"icone_criancas": Vector3(-6.151, 10.400, 1.877),
	"icone_comida": Vector3(-4.101, 10.400, 0.544),
	"icone_moradia": Vector3(5.546, 10.400, 1.699),
}
# Tamanho dos enfeites pendurados: 30% menores que na malha (Jean e GPTÉCO, 25 dez). De longe, valem as medalhas.
const ESCALA_DOS_DESEJOS := 0.7
const DESEJOS := {"criancas": "gancho_criancas", "comida": "gancho_comida", "moradia": "gancho_moradia"}
# nome do nó: [malha, textura, relevo, aspereza, brilho, metal]
# Distância da câmera em que a copa troca para a versão leve, a mesma das construções (construcoes_modelo.gd). A 58 m as folhas
# cresciam à vista; é uma árvore só, 23 mil triângulos a mais enquanto a câmera está entre as duas distâncias.
const LONGE := 100.0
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
uniform float mal = 0.0;
uniform float bem = 0.0;
varying float fase;
void vertex() {
	fase = MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z * 2.3;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
	VERTEX *= step(0.01, max(noite, max(mal, bem)));
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME * 5.0 + fase;
	p.x += (sin(t + p.y * 5.0) * 0.10 + sin(t * 1.7 + p.y * 9.0) * 0.05) * p.y;
	float alto = 0.62 + 0.05 * sin(t * 1.3);
	float y = (p.y - 0.10) / alto;
	float larg = max(0.30 * sqrt(clamp(y * 3.2, 0.0, 1.0)) * pow(clamp(1.0 - y, 0.0, 1.0), 0.8), 0.001);
	float corpo = (1.0 - smoothstep(larg * 0.35, larg, abs(p.x))) * step(0.0, y) * step(y, 1.0);
	float halo = pow(clamp(1.0 - length(vec2(p.x, (p.y - 0.35) * 1.5)), 0.0, 1.0), 2.4);
	vec3 cor = mix(vec3(1.0, 0.42, 0.08), vec3(1.0, 0.93, 0.62), (1.0 - smoothstep(0.0, larg, abs(p.x))) * (1.0 - y * 0.6));
	// Braseiro do Eclipse: chama vermelha, acesa de dia também.
	cor = mix(cor, mix(vec3(0.95, 0.10, 0.02), vec3(1.0, 0.50, 0.16), (1.0 - smoothstep(0.0, larg, abs(p.x))) * (1.0 - y * 0.6)), mal);
	ALBEDO = (cor * corpo * 1.25 + mix(vec3(1.0, 0.55, 0.18), vec3(1.0, 0.20, 0.06), mal) * halo * 0.38) * max(noite, max(mal, bem));
}
"""
const HALO := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float forca = 0.0;
uniform float mal = 0.0;
uniform float bem = 0.0;
uniform float triste = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	// No Eclipse o clarão fica atrás da lua.
	VERTEX.z -= 0.75 * smoothstep(0.0, 0.2, mal);
}
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = mix(vec3(1.0, 0.70, 0.30), vec3(1.0, 0.22, 0.08), mal) * pow(clamp(1.0 - d, 0.0, 1.0), 2.2) * (0.92 + 0.08 * sin(TIME * 1.7)) * (forca + bem) * (1.0 - 0.85 * triste * step(0.001, bem));
}
"""
# Medalha que flutua por cima da copa, para achar o desejo olhando de cima. Tamanho quase igual em qualquer distância.
const ICONE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D textura : source_color, filter_linear_mipmap;
uniform float qual = 0.0;
void vertex() {
	float longe = length((VIEW_MATRIX * MODEL_MATRIX[3]).xyz);
	float tam = clamp(longe / 26.0, 0.75, 2.6);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * tam, INV_VIEW_MATRIX[1] * tam, INV_VIEW_MATRIX[2] * tam, MODEL_MATRIX[3] + vec4(0.0, 0.18 * sin(TIME * 1.6 + qual * 2.0), 0.0, 0.0));
}
void fragment() {
	vec4 t = texture(textura, vec2((UV.x + qual) / 3.0, UV.y));
	ALBEDO = t.rgb;
	ALPHA = t.a;
}
"""
# Fagulhas douradas: uma malha só, que se mexe no próprio shader. Sem partículas de verdade.
const FAGULHAS := 48
const FAGULHA := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float noite = 0.0;
uniform float mal = 0.0;
uniform float bem = 0.0;
uniform float triste = 0.0;
varying float vida;
void vertex() {
	vec4 s = COLOR;
	float t = fract(TIME * (0.035 + 0.03 * s.y) + s.x);
	float a = s.z * 6.2832 + TIME * 0.12 * (s.y - 0.4) + t * 1.4;
	vec3 p = vec3(cos(a), 0.0, sin(a)) * (2.6 + 4.6 * s.w) + vec3(0.0, 1.4 + 9.6 * t, 0.0);
	p.xz += vec2(sin(TIME * 0.9 + s.x * 40.0), cos(TIME * 0.7 + s.z * 40.0)) * 0.35;
	vida = smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.7, 1.0, t)) * (0.55 + 0.45 * sin(TIME * (2.0 + 2.0 * s.y) + s.x * 60.0));
	vec3 lado = INV_VIEW_MATRIX[0].xyz;
	vec3 cima = INV_VIEW_MATRIX[1].xyz;
	float tam = (0.30 + 0.22 * s.y) * clamp(length((VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + p, 1.0)).xyz) / 24.0, 1.0, 2.2);
	vec3 q = MODEL_MATRIX[3].xyz + p + (lado * (UV.x - 0.5) + cima * (UV.y - 0.5)) * tam;
	VERTEX = (VIEW_MATRIX * vec4(q, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	float d = clamp(1.0 - length(UV - vec2(0.5)) * 2.0, 0.0, 1.0);
	ALBEDO = mix(vec3(1.0, 0.74, 0.28), vec3(1.0, 0.30, 0.10), mal) * (pow(d, 2.0) * 0.8 + pow(d, 7.0) * 2.4) * vida * max(noite, bem * (1.0 - triste));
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
	trocam(parte(raiz, "Folhas", "folhas", folhagem("folhas", 0.0)), parte(raiz, "FolhasLonge", "folhas_longe", folhagem("folhas", 0.0)))
	trocam(parte(raiz, "Flores", "flores", folhagem("flores", 1.0)), parte(raiz, "FloresLonge", "flores_longe", folhagem("flores", 1.0)))
	for nome in ["Metal", "Verde"]:
		raiz.get_node(nome).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.get_node("Tronco").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# O tronco faz sombra por uma forma mais magra: assim ele não risca serrilhado em si mesmo.
	parte(raiz, "SombraDoTronco", "tronco_sombra", materiais["tronco"]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var sombra := parte(raiz, "SombraDaCopa", "folhas_longe", folhagem("folhas", 0.0))
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	sombra.position.y = -0.22
	sombra.custom_aabb = sombra.get_aabb().grow(FOLGA_COPA)
	var festa := parte(raiz, "FloresFesta", "flores_festa", folhagem("flores", 1.0))
	festa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	festa.custom_aabb = festa.get_aabb().grow(FOLGA_COPA)
	festa.visible = false
	parte(raiz, "Sol", "sol", material("sol", "metal", 0.0, 0.34, 0.6, 0.0), "gancho_sol")
	materiais["sol"].set_shader_parameter("rebatida", 0.95)
	materiais["sol"].set_shader_parameter("noturno", 2.2)
	for nome in DESEJOS:
		parte(raiz, "Desejo" + nome.capitalize(), "desejo_" + nome, material("desejos", "metal", 0.0, 0.8, 0.2, 0.0), DESEJOS[nome]).scale = Vector3.ONE * ESCALA_DOS_DESEJOS
	# Sempre à sombra da copa: precisam de mais claridade própria para saltar da grama.
	materiais["desejos"].set_shader_parameter("rebatida", 0.8)
	for nome in PONTOS:
		if nome.begins_with("icone_"):
			continue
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
	brilho.size = Vector2.ONE * 5.4
	brilho.material = do_codigo("halo", HALO)
	luz(raiz, "HaloDoSol", brilho, PONTOS.centro_do_sol)
	var fagulhas := MeshInstance3D.new()
	fagulhas.name = "Fagulhas"
	fagulhas.mesh = malha_das_fagulhas()
	fagulhas.material_override = do_codigo("fagulha", FAGULHA)
	fagulhas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fagulhas.custom_aabb = AABB(Vector3(-8, 0, -8), Vector3(16, 13, 16))
	fagulhas.visible = false
	fagulhas.add_to_group("luz_da_arvore")
	raiz.add_child(fagulhas)
	var medalha := QuadMesh.new()
	medalha.size = Vector2.ONE * 1.5
	var k := 0
	for nome in DESEJOS:
		var n := MeshInstance3D.new()
		n.name = "Icone" + nome.capitalize()
		n.mesh = medalha
		var mat := do_codigo("icone_" + nome, ICONE)
		if ResourceLoader.exists(PASTA + "tex_icones.res"):
			mat.set_shader_parameter("textura", load(PASTA + "tex_icones.res"))
		mat.set_shader_parameter("qual", float(k))
		mat.render_priority = 10
		n.material_override = mat
		n.position = PONTOS["icone_" + nome]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		raiz.add_child(n)
		k += 1
	return raiz

# Sem a base (praça redonda, Jean, 26 dez): saem a pedra e a parte do Metal que é o aro e os raios do piso. O que o
# Metal tem lá em cima (medalhão, ganchos) fica, e o resto da árvore é o mesmo.
const TOPO_DA_BASE := 0.80
static var metal_de_cima: ArrayMesh

static func tirar_base(raiz: Node3D) -> void:
	raiz.get_node("Base").free()
	var metal: MeshInstance3D = raiz.get_node("Metal")
	if metal_de_cima == null:
		var dados := metal.mesh.surface_get_arrays(0)
		var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = dados[Mesh.ARRAY_INDEX] if dados[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pontos.size()))
		var ficam := PackedInt32Array()
		for i in range(0, indices.size(), 3):
			if maxf(pontos[indices[i]].y, maxf(pontos[indices[i + 1]].y, pontos[indices[i + 2]].y)) > TOPO_DA_BASE:
				ficam.append_array(indices.slice(i, i + 3))
		dados[Mesh.ARRAY_INDEX] = ficam
		var st := SurfaceTool.new()
		st.create_from_arrays(dados)
		metal_de_cima = st.commit()
	metal.mesh = metal_de_cima

# Quem liga os desejos decide quais ícones aparecem (por exemplo, com a câmera alta e o desejo atrás da copa).
static func icones(raiz: Node3D, quais: Array) -> void:
	for nome in DESEJOS:
		raiz.get_node("Icone" + nome.capitalize()).visible = nome in quais

static func malha_das_fagulhas() -> ArrayMesh:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 25
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in FAGULHAS:
		var c := Color(sorte.randf(), sorte.randf(), sorte.randf(), sorte.randf())
		for uv in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_color(c)
			st.set_uv(uv)
			st.add_vertex(Vector3.ZERO)
	return st.commit()

# As duas versões trocam em LONGE. O Godot mede a distância até o meio da caixa de cada uma: com caixas diferentes havia um vão de
# até 10 cm em que nenhuma aparecia, e a câmera parada ali deixava a árvore pelada (Jean, 30 dez). A caixa é a mesma nas duas.
# O vento soma até 0,044 m no X e a festa estica pétalas de até 0,27 m em 35%.
const FOLGA_COPA := 0.15

static func trocam(perto: MeshInstance3D, longe: MeshInstance3D) -> void:
	var caixa := perto.get_aabb().merge(longe.get_aabb()).grow(FOLGA_COPA)
	for n in [perto, longe]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = caixa
	perto.visibility_range_end = LONGE
	longe.visibility_range_begin = LONGE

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
	raiz.set_meta("noite", valor)
	acender(raiz)

# `braseiros` vem da Árvore do Eclipse (arvore_eclipse.gd): tigelas acesas de dia também. A chama é achada pelo
# material: os marcadores Chama1 a Chama6 já usam esses nomes.
static func acender(raiz: Node3D) -> void:
	for n in raiz.get_children():
		if n.is_in_group("luz_da_arvore"):
			n.visible = raiz.get_meta("noite", 0.0) > 0.01
			if not n.visible:
				var chama: bool = n.mesh.surface_get_material(0) == materiais["chama"]
				# Na Árvore da Aurora (arvore_aurora.gd), o clarão do sol e os vaga-lumes também aparecem de dia.
				n.visible = raiz.get_meta("braseiros", false) and chama or raiz.get_meta("aurora", false) and not chama

# O começo da ilha (nascer.gd). `raizes`: até que distância do meio elas já saíram do chão, INF = todas; `folhas`: quanto da
# copa ainda falta abrir, de 1 a 0, cada folha no pé dela. A forma e a cor não mudam.
static func brotar(raizes: float, folhas: float) -> void:
	for nome in ["tronco", "verde"]:
		materiais[nome].set_shader_parameter("raizes", minf(raizes, 1000.0))
	for nome in ["folhas", "flores"]:
		materiais[nome].set_shader_parameter("queda", folhas)

# Estados da arte do GPTÉCO: ignorado de 0 a 1 (desbota e perde folhas) e festa de 0 a 1 (florida e dourada).
static func estado(raiz: Node3D, ignorado: float, festa: float) -> void:
	for nome in ["folhas", "flores", "flores_festa", "flores_aurora"]:
		if materiais.has(nome):
			materiais[nome].set_shader_parameter("murcha", ignorado)
			materiais[nome].set_shader_parameter("queda", ignorado * (0.62 if nome == "folhas" else 1.0))
			materiais[nome].set_shader_parameter("festa", festa)
	raiz.get_node("FloresFesta").visible = festa > 0.0
	materiais["sol"].set_shader_parameter("apagado", ignorado)
	materiais["desejos"].set_shader_parameter("apagado", ignorado * 0.8)
	if materiais.has("sol_aurora"):
		for nome in ["tronco", "base", "metal", "sol_aurora", "veios_aurora", "halo", "fagulha"]:
			materiais[nome].set_shader_parameter("triste", ignorado)
		raiz.get_node("Petalas").visible = festa > 0.0 and maxf(raiz.get_meta("bem", 0.0), raiz.get_meta("mal", 0.0)) > 0.1
		materiais["petala"].set_shader_parameter("festa", festa)
	if materiais.has("eclipse_coroa"):
		materiais["eclipse_coroa"].set_shader_parameter("apagado", ignorado)
