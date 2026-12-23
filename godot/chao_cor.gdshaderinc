// Cor do chão, usada pelo terreno e pela raiz da grama, para as duas combinarem em qualquer lugar.
uniform sampler2D detalhe : filter_linear_mipmap_anisotropic, repeat_enable;

const vec3 GRAMA_VIVA = vec3(0.205, 0.325, 0.062);
const vec3 GRAMA_CLARA = vec3(0.400, 0.460, 0.110);
const vec3 GRAMA_SECA = vec3(0.520, 0.415, 0.130);
const vec3 TERRA = vec3(0.330, 0.215, 0.110);
const vec3 AREIA = vec3(0.730, 0.590, 0.350);
const vec3 ROCHA = vec3(0.270, 0.245, 0.215);
const vec3 ROCHA_CLARA = vec3(0.500, 0.460, 0.400);

// Quanto o lugar é seco, pela pintura original da ilha (verde contra vermelho).
float secura(vec3 pintura) {
	return clamp((pintura.r - pintura.g * 0.80) / max(pintura.g, 0.02) * 1.7, 0.0, 1.0);
}

vec3 cor_da_grama(vec2 xz, float seco, float mancha_grande, float mancha) {
	vec3 c = mix(GRAMA_VIVA, GRAMA_CLARA, smoothstep(0.32, 0.72, mancha_grande * 0.6 + mancha * 0.4));
	return mix(c, GRAMA_SECA, smoothstep(0.45, 1.0, seco * 0.75 + (mancha - 0.5) * 0.7) * 0.75);
}
