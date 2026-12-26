shader_type spatial;
// Calçamento da praça nova: a cor de cada pedra vem do vértice (alfa = o quanto a textura aparece) e o grão, da
// pedra da árvore. Serve também às pedras soltas da beira, que somem debaixo de estrada e de prédio pela mesma
// máscara da grama.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mascara : filter_linear, repeat_disable;
uniform vec2 inicio_do_mapa;
uniform float tamanho_do_mapa = 460.0;
uniform bool solta = false;
// 0 de dia, 1 de noite: a luz dos seis braseiros no chão. Nenhuma luz de verdade.
uniform float noite = 0.0;
uniform float raio_dos_braseiros = 4.42;
varying vec2 lugar;

void vertex() {
	lugar = VERTEX.xz;
	if (solta) {
		vec2 pe = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xz;
		float livre = smoothstep(0.55, 0.75, textureLod(mascara, (pe - inicio_do_mapa) / tamanho_do_mapa, 0.0).r);
		VERTEX = mix(CUSTOM0.xyz - vec3(0.0, 0.3, 0.0), VERTEX, livre);
	}
}

void fragment() {
	vec4 t = texture(textura, UV);
	vec3 cor = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * mix(1.0, t.r * 1.32, COLOR.a);
	ALBEDO = cor;
	ROUGHNESS = 0.88;
	SPECULAR = 0.18;
	if (noite > 0.0) {
		float setor = 1.0471975;
		float a = mod(atan(lugar.y, lugar.x) - setor * 0.5, setor) - setor * 0.5;
		// Cada braseiro fica a 30°, 90°, 150°... do eixo: o chão se dobra em seis e a conta é uma só.
		float d = length(vec2(cos(a), sin(a)) * length(lugar) - vec2(raio_dos_braseiros, 0.0));
		EMISSION = cor * vec3(1.0, 0.52, 0.20) * noite * 1.5 * pow(clamp(1.0 - d / 3.4, 0.0, 1.0), 2.0);
	}
}
