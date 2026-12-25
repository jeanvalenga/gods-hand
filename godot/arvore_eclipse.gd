extends RefCounted

# Árvore do Eclipse (Jean e GPTÉCO, 25 dez): a mesma Árvore dos Desejos, mudando aos poucos com o alinhamento ruim.
# Quem liga ao alinhamento é desejos.gd. `vestir(raiz)` põe as peças a mais; `escurecer(raiz, mal)` recebe
# de 0 a 1 (-100%) e pode mudar todo quadro. Em zero as peças somem e a árvore é exatamente a de sempre.
#   -25%: folhas ruivas, a lua morde o sol · -50%: tronco escuro, folhas vinho, correntes · -75%: espinhos e rachaduras
#   em brasa · -100%: eclipse inteiro, garras, raízes pontudas, piso negro e braseiros acesos de dia.
# Ela nunca fica doente: murchar e perder folhas continua sendo só do desejo ignorado (Arvore.estado).
const Arvore = preload("res://arvore_desejos.gd")
const PAPEIS := {"tronco": 1, "base": 2, "metal": 3, "tigelas": 3, "verde": 4, "sol": 5}
# Cada desejo tem o material dele (desejos.gd copia um por enfeite).
const DESEJOS := {"criancas": 7, "comida": 8, "moradia": 9}
# Alinhamento em que a primeira peça de cada malha começa a crescer.
const COMECO := {"Espinhos": 0.50, "Correntes": 0.34, "Coroa": 0.55}
const BRASEIROS := 0.75
const PECA := """
shader_type spatial;
render_mode cull_disabled;
// Espinhos, garras e correntes. CUSTOM0 = pé da peça e a hora em que ela nasce; UV.y = do pé à ponta.
uniform float mal = 0.0;
uniform float noite = 0.0;
uniform float apagado = 0.0;
varying float chama;
void vertex() {
	chama = COLOR.a;
	VERTEX = mix(CUSTOM0.xyz, VERTEX, smoothstep(0.0, 1.0, (mal - CUSTOM0.w) / 0.14));
}
void fragment() {
	vec3 cor = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.35)) * 1.25;
	ALBEDO = cor;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.38;
	SPECULAR = 0.5;
	EMISSION = cor * 0.45 * (1.0 - noite) + cor * vec3(1.0, 0.36, 0.14) * (chama * 3.2 + 0.25) * noite + vec3(1.0, 0.26, 0.05) * pow(smoothstep(0.45, 1.0, UV.y), 2.0) * smoothstep(0.78, 1.0, mal) * 0.55;
}
"""
# Atrás da lua: um fundo de brasa escura e os raios da coroa, tapando o vão claro do tronco.
const COROA := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float mal = 0.0;
uniform float apagado = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	// Atrás do disco mesmo com a câmera alta, quando o quadro se inclina.
	VERTEX.z -= 0.75;
}
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 3.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float k = smoothstep(0.55, 1.0, mal);
	float par = abs(fract(a / 6.2832 * 8.0) - 0.5) * 2.0;
	float meio = abs(fract(a / 6.2832 * 8.0 + 0.5) - 0.5) * 2.0;
	float longe = mix(0.62, 1.22 + 0.04 * sin(TIME * 1.1), k);
	float curto = mix(0.62, 0.98, k);
	float raio = smoothstep(0.0, 0.10, par - 0.66 - 0.34 * clamp((r - 0.60) / (longe - 0.60), 0.0, 1.0)) * step(r, longe);
	raio = max(raio, smoothstep(0.0, 0.10, meio - 0.72 - 0.28 * clamp((r - 0.60) / (curto - 0.60), 0.0, 1.0)) * step(r, curto));
	float borda = exp(-abs(r - 0.66) * 11.0);
	float fundo = (1.0 - smoothstep(0.75, 1.45, r)) * 0.88;
	vec3 cor = vec3(0.16, 0.012, 0.012) * fundo + vec3(1.0, 0.44, 0.10) * raio * 0.95 + vec3(1.0, 0.36, 0.08) * borda * 0.9;
	float cobre = clamp(fundo + raio, 0.0, 1.0);
	float vivo = 1.0 - 0.75 * apagado;
	ALBEDO = cor * k * vivo;
	ALPHA = cobre * k;
}
"""

static func vestir(raiz: Node3D) -> void:
	for nome in PAPEIS:
		if Arvore.materiais.has(nome):
			Arvore.materiais[nome].set_shader_parameter("papel", PAPEIS[nome])
	var peca := Arvore.do_codigo("eclipse_pecas", PECA)
	peca_nova(raiz, "Espinhos", "espinhos", peca)
	for nome in Arvore.DESEJOS:
		peca_nova(raiz.get_node("Desejo" + nome.capitalize()), "Correntes", "corrente_" + nome, peca)
	var quadro := QuadMesh.new()
	quadro.size = Vector2.ONE * 3.0
	quadro.material = Arvore.do_codigo("eclipse_coroa", COROA)
	var coroa := MeshInstance3D.new()
	coroa.name = "Coroa"
	coroa.mesh = quadro
	coroa.position = Arvore.PONTOS.centro_do_sol
	coroa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coroa.hide()
	raiz.add_child(coroa)

static func peca_nova(pai: Node3D, nome: String, malha: String, mat: Material) -> void:
	var n := MeshInstance3D.new()
	n.name = nome
	n.mesh = load(Arvore.PASTA + malha + ".res")
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.hide()
	pai.add_child(n)

# mal: 0 (alinhamento zero ou bom) a 1 (-100%).
static func escurecer(raiz: Node3D, mal: float) -> void:
	for nome in Arvore.materiais:
		Arvore.materiais[nome].set_shader_parameter("mal", smoothstep(BRASEIROS, 1.0, mal) if nome == "chama" else mal)
	raiz.set_meta("mal", mal)
	raiz.get_node("Espinhos").visible = mal > COMECO.Espinhos
	raiz.get_node("Coroa").visible = mal > COMECO.Coroa
	for nome in Arvore.DESEJOS:
		raiz.get_node("Desejo" + nome.capitalize() + "/Correntes").visible = mal > COMECO.Correntes
	if raiz.get_meta("braseiros", false) != (mal > BRASEIROS):
		raiz.set_meta("braseiros", mal > BRASEIROS)
		Arvore.acender(raiz)
