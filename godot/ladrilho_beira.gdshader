shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Uma fileira de pedras inteiras por fora da estrada de ladrilho, pra ela não acabar numa linha reta. UV.x anda ao longo da
// beira (em ladrilhos), UV.y vai da faixa pra fora.
#include "res://ladrilho_cor.gdshaderinc"
#include "res://puxar_cor.gdshaderinc"
uniform sampler2D pedras : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 p = texture(pedras, UV);
	vec2 cai = inclinacao(texture(relevo, UV).rg);
	// Pra que lado do mundo a beira anda, tirado da própria malha.
	vec2 a = dFdx(mundo.xz);
	vec2 b = dFdy(mundo.xz);
	vec2 ao_longo = a * dFdy(UV.y) - b * dFdx(UV.y);
	vec2 pra_fora = b * dFdx(UV.x) - a * dFdy(UV.x);
	float vira = sign(dFdx(UV.x) * dFdy(UV.y) - dFdy(UV.x) * dFdx(UV.y));
	vec2 cai_no_mundo = (normalize(ao_longo + vec2(1e-9)) * cai.x + normalize(pra_fora + vec2(1e-9)) * cai.y) * vira;
	ALBEDO = cor_da_pedra(p.rgb, mundo.xz);
	ALPHA = p.a * COLOR.a;
	NORMAL = normalize((VIEW_MATRIX * vec4(vec3(cai_no_mundo.x, 1.0, cai_no_mundo.y), 0.0)).xyz);
	EMISSION = brilho_de_puxar(ALBEDO, mundo.xz);
	ROUGHNESS = 0.88;
	SPECULAR = 0.18;
}
