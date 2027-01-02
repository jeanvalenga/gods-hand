shader_type spatial;
// Um fio da Gravidade (gravidade_visual.gd): liga o chão ao pé do que está subindo, ou abraça a base do tronco. A malha é sempre a mesma; o lugar
// vem nos uniforms, em coordenadas do mundo. UV.x vai do chão (0) ao pé (1). Com UV2.x em 1 é a mancha de luz no chão.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://tinta_exata.gdshaderinc"

// Meia largura da fita na tela, em pontos: no meio dela, o fio tem menos de 2.
const float FITA = 3.0;
const float MANCHA = 0.42;

uniform vec3 de;
uniform vec3 ate;
// Pra onde e quanto ele se curva. `abraca`: uma barriga só, em vez de um S.
uniform vec3 curva;
uniform float abraca = 0.0;
// A ponta de baixo se solta e sobe, de 0 a 1.
uniform float solta = 0.0;
uniform float forca = 1.0;
// Quanto ele vem na direção da câmera, em metros: em volta do tronco, passa na frente dos galhos baixos.
uniform float frente = 0.25;
uniform vec3 cor_ramo : source_color = vec3(0.718, 0.604, 1.0);
uniform vec3 cor_beira : source_color = vec3(1.0, 0.941, 0.859);

vec3 ponto(float t) {
	return mix(de, ate, t) + curva * mix(sin(t * TAU), 1.3 * sin(t * PI), abraca);
}

vec4 na_tela(vec3 p, mat4 vista, mat4 lente, float vem) {
	vec3 w = (vista * vec4(p, 1.0)).xyz;
	return lente * vec4(w * (1.0 - min(0.5, vem / length(w))), 1.0);
}

void vertex() {
	if (UV2.x > 0.5) {
		POSITION = na_tela(de + vec3(UV.x, 0.15, UV.y) * MANCHA, VIEW_MATRIX, PROJECTION_MATRIX, frente);
	} else {
		float t = mix(solta, 1.0, UV.x);
		vec4 aqui = na_tela(ponto(t), VIEW_MATRIX, PROJECTION_MATRIX, frente);
		vec4 ali = na_tela(ponto(t + 0.02), VIEW_MATRIX, PROJECTION_MATRIX, frente);
		vec2 rumo = (ali.xy / ali.w - aqui.xy / aqui.w) * VIEWPORT_SIZE;
		rumo = length(rumo) > 0.0001 ? normalize(rumo) : vec2(0.0, 1.0);
		aqui.xy += vec2(-rumo.y, rumo.x) * UV.y * FITA * 2.0 / VIEWPORT_SIZE * aqui.w;
		POSITION = aqui;
	}
}

void fragment() {
	if (UV2.x > 0.5) {
		float r = length(UV);
		ALBEDO = tinta_exata(mix(cor_ramo, cor_beira, 1.0 - smoothstep(0.15, 0.4, r)));
		ALPHA = (0.45 * pow(max(0.0, 1.0 - r), 1.5) + 0.5 * (1.0 - smoothstep(0.2, 0.36, r))) * (1.0 - solta) * forca;
	} else {
		float d = abs(UV.y) * FITA;
		ALBEDO = tinta_exata(mix(cor_ramo, cor_beira, 0.5));
		ALPHA = max(1.0 - smoothstep(0.35, 1.25, d), 0.22 * (1.0 - smoothstep(1.0, FITA, d))) * forca;
	}
}
