shader_type spatial;
// A onda turquesa que sobe pelas paredes quando o cinzel bate (cinzel.gd). Vai por cima do prédio, somando luz.
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(0.259, 0.878, 0.769);
// Altura da crista no mundo, e quanto ela ainda brilha.
uniform float altura = 0.0;
uniform float forca = 1.0;
varying float y;

void vertex() {
	y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float d = altura - y;
	// Crista fina em cima e um rastro que se apaga pra baixo.
	float crista = 1.0 - smoothstep(0.0, 0.16, abs(d));
	float rastro = step(0.0, d) * exp(-d * 2.2) * 0.45;
	ALBEDO = cor * (crista + rastro) * forca;
}
