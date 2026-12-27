extends RefCounted

# Árvore da Aurora (Jean e GPTÉCO, 25 dez): o espelho da Árvore do Eclipse, para o alinhamento bom. Quem
# liga ao alinhamento é desejos.gd. `vestir(raiz)` vem depois do Eclipse.vestir; `clarear(raiz, bem)` recebe de 0 a 1 (+100%).
#   +25%: verde mais vivo e as primeiras flores grandes · +50%: pontas das folhas douradas · +75%: fios de luz sobem pelo
#   tronco e braseiros acesos de dia · +100%: copa florida, sol com raios, roda de sol no piso, vaga-lumes.
# `equilibrar(raiz, fracao)` é o zero da arte: folhas amarelas e ruivas, sem flores, medalhão meio sol meio lua.
# A 25% de qualquer lado não sobra nada dele nas folhas e nas flores, então os estágios não mudam.
# O medalhão é o medidor do alinhamento (Jean, 26 dez): a divisa anda até o sol inteiro em +100% ou a lua inteira em -100%.
# Desejo ignorado: as flores caem todas, a folha desbota e a luz apaga. Atendido: a copa doura e chove pétala.
const Arvore = preload("res://arvore_desejos.gd")
const EQUILIBRIO := 0.25
const BRASEIROS := 0.62
const VAGALUMES := 0.80
# Quantas das flores grandes estão abertas em 0, 25, 50, 75 e 100%.
const FLORADA := [0.0, 0.13, 0.36, 0.66, 1.0]
const SOL := """
shader_type spatial;
render_mode cull_disabled;
#include "res://medalhao.gdshaderinc"
// Abóbada, aro e raios do sol. CUSTOM0 = pé da peça e a hora em que ela nasce. A abóbada nasce antes do +100%, então
// a lua que ainda falta sair do medalhão passa por cima dela também.
uniform float linha = 1.0;
varying vec3 lugar;
uniform float bem = 0.0;
uniform float noite = 0.0;
uniform float apagado = 0.0;
uniform float triste = 0.0;
void vertex() {
	VERTEX = mix(CUSTOM0.xyz, VERTEX, smoothstep(0.0, 1.0, (bem - CUSTOM0.w) / 0.14));
	lugar = VERTEX;
}
void fragment() {
	vec3 cor = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.35)) * 1.1;
	cor = mix(cor, vec3(dot(cor, vec3(0.3, 0.59, 0.11))) * vec3(0.75, 0.62, 0.45), triste * 0.85);
	ALBEDO = cor;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.34;
	SPECULAR = 0.6;
	EMISSION = cor * mix(0.95, 1.05, noite) * vec3(1.0, 0.86, 0.55) * (1.0 - 0.8 * triste);
	if (bem < 1.0) {
		vec2 p = lugar.xy - vec2(0.0, -1.10);
		vec2 lua = lua_do_bem(p, linha, 1.0 - bem, 0.605);
		vec3 escuro = noite_do_medalhao(p, 1.0);
		ALBEDO = mix(ALBEDO, escuro, lua.x);
		EMISSION = mix(EMISSION, escuro * mix(0.55, 0.28, noite), lua.x);
		SPECULAR *= 1.0 - 0.75 * lua.x;
	}
}
"""
# Fitas de luz no tronco: a cor é quase toda própria, sem luz de verdade. UV.x = 0 na beira, 1 no meio.
const VEIO := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform float bem = 0.0;
uniform float noite = 0.0;
uniform float triste = 0.0;
varying float alto;
void vertex() {
	alto = VERTEX.y;
	VERTEX = mix(CUSTOM0.xyz, VERTEX, smoothstep(0.0, 1.0, (bem - CUSTOM0.w) / 0.06));
}
void fragment() {
	vec3 cor = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.6));
	float pulso = 0.93 + 0.07 * sin(TIME * 1.1 - alto * 0.9);
	float forte = mix(0.84, 0.90, smoothstep(0.75, 1.0, bem)) * mix(1.0, 1.35, noite) * pulso;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = mix(cor * 0.35, vec3(0.10, 0.055, 0.025), triste);
	ROUGHNESS = 0.5;
	EMISSION = cor * forte * (1.0 - triste);
}
"""
# Desejo atendido: chuva de pétalas no bem, fagulhas de brasa subindo no mal. Uma malha só, que se mexe no shader.
const PETALA := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float festa = 0.0;
uniform float noite = 0.0;
uniform float bem = 0.0;
uniform float mal = 0.0;
varying float vida;
void vertex() {
	vec4 s = COLOR;
	float t = fract(TIME * (0.10 + 0.05 * s.y) + s.x);
	float a = s.z * 6.2832 + t * 1.6;
	vec3 p = vec3(cos(a), 0.0, sin(a)) * (1.8 + 5.4 * s.w) + vec3(0.0, 9.4 - 8.4 * t, 0.0);
	p.xz += vec2(sin(TIME * 1.6 + s.x * 40.0), cos(TIME * 1.3 + s.z * 40.0)) * 0.45;
	if (mal > 0.0) {
		p = vec3(cos(a), 0.0, sin(a)) * (3.4 + 4.2 * s.w) + vec3(sin(TIME * 1.6 + s.x * 40.0) * 0.45, 2.0 + 11.5 * t, 0.0);
	}
	vida = t;
	float g = TIME * (1.6 + s.y) + s.x * 30.0;
	vec3 lado = vec3(cos(g), 0.35 * sin(g * 1.3), sin(g));
	vec3 cima = normalize(vec3(-sin(g) * 0.5, 0.8, cos(g) * 0.5));
	float tam = 0.27 * smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.93, 1.0, t)) * festa * step(s.y, max(bem, mal * 1.5) * 1.1);
	tam *= mal > 0.0 ? 1.5 - 0.7 * t : 1.0;
	VERTEX = p + (lado * (UV.x - 0.5) * 0.7 + cima * (UV.y - 0.5)) * tam;
}
void fragment() {
	vec2 q = (UV - vec2(0.5)) * 2.0;
	if (q.x * q.x * (1.6 - 0.7 * q.y) + q.y * q.y > 0.95) {
		discard;
	}
	if (mal > 0.0) {
		// Losango de brasa: miolo amarelo, beira vermelha, que esfria enquanto sobe.
		float d = abs(q.x) + abs(q.y);
		if (d > 0.95) {
			discard;
		}
		ALBEDO = mix(mix(vec3(1.0, 0.86, 0.42), vec3(1.0, 0.30, 0.03), smoothstep(0.10, 0.75, d)), vec3(0.75, 0.07, 0.01), smoothstep(0.45, 1.0, vida) * 0.8);
	} else {
		ALBEDO = mix(vec3(1.0, 0.72, 0.22), vec3(1.0, 0.95, 0.80), smoothstep(-0.9, 0.1, q.y)) * mix(1.0, 0.75, noite);
	}
}
"""

static func vestir(raiz: Node3D) -> void:
	# As flores da festa ganham material próprio: no equilíbrio as da copa somem, e a festa continua.
	raiz.get_node("FloresFesta").material_override = Arvore.folhagem("flores_festa", 1.0)
	var flores := Arvore.parte(raiz, "FloresAurora", "flores_aurora", Arvore.folhagem("flores_aurora", 1.0))
	var sol := Arvore.parte(raiz, "SolAurora", "sol_aurora", Arvore.do_codigo("sol_aurora", SOL), "gancho_sol")
	var veios := Arvore.parte(raiz, "VeiosAurora", "veios_aurora", Arvore.do_codigo("veios_aurora", VEIO))
	var petalas := MeshInstance3D.new()
	petalas.name = "Petalas"
	petalas.mesh = Arvore.malha_das_fagulhas()
	petalas.material_override = Arvore.do_codigo("petala", PETALA)
	petalas.custom_aabb = AABB(Vector3(-8, 0, -8), Vector3(16, 14, 16))
	raiz.add_child(petalas)
	for n in [flores, sol, veios, petalas]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.hide()

# bem: 0 (alinhamento zero ou ruim) a 1 (+100%).
static func clarear(raiz: Node3D, bem: float) -> void:
	for nome in Arvore.materiais:
		var valor := bem
		match nome:
			"chama":
				valor = smoothstep(BRASEIROS, 0.75, bem)
			"halo":
				valor = 0.16 * smoothstep(0.6, 1.0, bem)
			"fagulha":
				valor = 0.85 * smoothstep(VAGALUMES, 1.0, bem)
		Arvore.materiais[nome].set_shader_parameter("bem", valor)
	var k := clampf(bem, 0.0, 1.0) * 4.0
	var i := mini(int(k), 3)
	Arvore.materiais["flores_aurora"].set_shader_parameter("abre", lerpf(FLORADA[i], FLORADA[i + 1], k - i))
	raiz.get_node("FloresAurora").visible = bem > 0.0
	raiz.get_node("SolAurora").visible = bem > 0.70
	raiz.get_node("VeiosAurora").visible = bem > 0.50
	raiz.set_meta("bem", bem)
	raiz.set_meta("braseiros", bem > BRASEIROS or raiz.get_meta("braseiros", false) and bem <= 0.0)
	raiz.set_meta("aurora", bem > 0.6)
	Arvore.acender(raiz)

# Onde a divisa do medalhão fica pra que a área conquistada acompanhe o alinhamento: 0 no centro, 1 na beira.
# Metade do caminho é três quartos do disco; andando reto, o medalhão pareceria cheio bem antes de 100%.
static func divisa(quanto: float) -> float:
	var de := 0.0
	var ate := 1.0
	for i in 16:
		var x := (de + ate) * 0.5
		if (asin(x) + x * sqrt(1.0 - x * x)) * 2.0 / PI < quanto:
			de = x
		else:
			ate = x
	return ate

# O zero da arte. `fracao` é o alinhamento de -1 a 1. Folhas e flores: a 25% de qualquer lado não sobra nada dele.
# O medalhão vai até 100%.
static func equilibrar(raiz: Node3D, fracao: float) -> void:
	var meio := clampf(1.0 - absf(fracao) / EQUILIBRIO, 0.0, 1.0)
	Arvore.materiais["folhas"].set_shader_parameter("meio", meio)
	Arvore.materiais["sol"].set_shader_parameter("meio", 1.0 - minf(absf(fracao), 1.0))
	for nome in ["sol", "sol_aurora"]:
		Arvore.materiais[nome].set_shader_parameter("linha", divisa(absf(fracao)))
	Arvore.materiais["flores"].set_shader_parameter("abre", 1.0 - meio)
	raiz.set_meta("meio", meio)
