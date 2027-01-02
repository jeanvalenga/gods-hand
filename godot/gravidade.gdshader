shader_type spatial;
// Milagre da Gravidade (gravidade.gd), visual provisório: a esfera escura e o anel que fecha quando ela enche. Os dois se desfazem
// em pedaços nos últimos segundos (`firme` de 1 a 0).
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform bool anel = false;
uniform float cheio = 1.0;
uniform float firme = 1.0;
uniform vec3 fundo : source_color = vec3(0.035, 0.02, 0.09);
uniform vec3 luz : source_color = vec3(0.61, 0.55, 1.0);
varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec3 casa = floor(p * 11.0);
	float sorte = fract(sin(dot(casa, vec3(127.1, 311.7, 74.7))) * 43758.5);
	if (sorte > firme * 1.01) {
		discard;
	}
	if (anel) {
		float volta = atan(p.z, p.x) / 6.2831853 + 0.5;
		if (volta > cheio) {
			discard;
		}
		ALBEDO = luz;
	} else {
		float beira = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.5);
		ALBEDO = mix(fundo, luz, beira * 0.85);
	}
}
