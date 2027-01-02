shader_type spatial;
// A roda da Gravidade no chão (gravidade_visual.gd): quatro arcos, cada um com uma folha virada pra dentro. UV é o ângulo a partir do meio
// do arco e a distância do centro, com 1 na borda; UV2 diz qual das alturas do chão é a deste vértice.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://tinta_exata.gdshaderinc"

const float RAIO = 9.0;
const float MEIO_ARCO = 0.6109;
// O comprimento da folha, em ângulo, e quanto a ponta dela entra.
const float FOLHA = 0.29;
const float ENTRA = 0.24;
const float FRENTE = 0.35;

// A altura do chão, com o centro em zero: uma coluna por item, quatro distâncias em cada.
uniform vec4 alturas[60];
uniform float luz = 1.0;
uniform vec3 cor_nucleo : source_color = vec3(0.09, 0.055, 0.14);
uniform vec3 cor_ramo : source_color = vec3(0.718, 0.604, 1.0);
uniform vec3 cor_beira : source_color = vec3(1.0, 0.941, 0.859);

void vertex() {
	VERTEX.y = alturas[int(UV2.x + 0.5)][int(UV2.y + 0.5)] + 0.12;
	// Um pouco na direção da câmera: a grama e as quinas do chão não cortam o traço.
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	p *= 1.0 - min(0.5, FRENTE / length(p));
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float a = UV.x;
	float r = UV.y;
	float px = max(fwidth(r) * RAIO, 0.0001);
	px = max(px, fwidth(a) * r * RAIO);
	float d = length(vec2(max(0.0, abs(a) - MEIO_ARCO), r - 1.0) * vec2(r, 1.0)) * RAIO;
	// A folha sai da ponta do arco, acompanha ele e se curva pra dentro.
	float t = (MEIO_ARCO - a) / FOLHA;
	float dentro = 0.0;
	if (t > -0.1 && t < 1.15) {
		float x = clamp(t, 0.0, 1.0);
		float cima = 1.0 - ENTRA * x * x * x * x;
		float baixo = 1.0 - ENTRA * pow(x, 1.8);
		float sai = max(0.0, abs(t - 0.5) - 0.5) * FOLHA * r;
		float d_cima = (r - cima) / sqrt(1.0 + pow(4.0 * ENTRA * x * x * x / FOLHA, 2.0));
		float d_baixo = (r - baixo) / sqrt(1.0 + pow(1.8 * ENTRA * pow(x, 0.8) / FOLHA, 2.0));
		d = min(d, min(length(vec2(d_cima, sai)), length(vec2(d_baixo, sai))) * RAIO + 0.02);
		dentro = smoothstep(0.0, px, d_baixo * RAIO) * smoothstep(0.0, px, -d_cima * RAIO) * step(0.0, t) * step(t, 1.0);
	}
	float claro = max(0.05, px * 0.8);
	float escuro = max(0.10, px * 1.6);
	float traco = 1.0 - smoothstep(claro - px * 0.5, claro + px * 0.5, d);
	float sombra = 1.0 - smoothstep(escuro - px * 0.5, escuro + px * 0.5, d);
	vec3 cor = mix(cor_nucleo, cor_ramo, 0.22);
	float alfa = 0.55 * sombra;
	cor = mix(cor, cor_ramo, dentro);
	alfa = max(alfa, 0.8 * dentro);
	cor = mix(cor, mix(cor_ramo, cor_beira, 0.6), traco);
	alfa = max(alfa, traco);
	ALBEDO = tinta_exata(cor);
	ALPHA = alfa * luz;
}
