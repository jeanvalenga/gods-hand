shader_type spatial;
// Onde a mão puxaria uma estrada nova de uma rua (construcao.acender_beira): por cima do chão da rua, só em volta do ponto.
// A mesma cor da beira da praça (praca.gdshader).
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled;

uniform vec2 puxar = vec2(0.0);
uniform float puxar_forca = 0.0;
varying vec2 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float perto = length(lugar - puxar) / 1.5;
	ALBEDO = vec3(0.62, 0.40, 0.12) * puxar_forca * exp(-perto * perto);
}
