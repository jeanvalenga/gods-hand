shader_type spatial;
// Teste do visual florestal: o liso do poço com o vento (vento.gdshader) e a paleta do GPTÉCO. UV.x é o vento em metros e
// UV.y a linha da paleta. As três colunas são Eclipse, Equilíbrio e Aurora; `lado` vai de -1 a 1 e passa de uma pra outra.
uniform float aspereza : hint_range(0.0, 1.0) = 0.76;
uniform float especular : hint_range(0.0, 1.0) = 0.08;
uniform float lado : hint_range(-1.0, 1.0) = 0.0;
uniform sampler2D paleta : source_color, filter_nearest, repeat_disable;
uniform sampler2D brilho : source_color, filter_nearest, repeat_disable;
varying flat vec3 tom;
varying flat vec3 aceso;

void vertex() {
	if (UV.x > 0.0) {
		vec3 lugar = MODEL_MATRIX[3].xyz;
		float t = TIME * 1.7 + UV.y * 6.283 + lugar.x * 0.35 + lugar.z * 0.5;
		// Sopro que vem e vai, com um tremor por cima. O pano só se afasta da casa.
		float sopro = 0.45 + 0.35 * sin(t) + 0.20 * sin(t * 2.7 + 1.3);
		VERTEX.z += UV.x * sopro;
		VERTEX.x += UV.x * 0.35 * sin(t * 1.3 + 0.7);
	}
	float ponta = lado < 0.0 ? 1.0 / 6.0 : 5.0 / 6.0;
	tom = mix(textureLod(paleta, vec2(0.5, UV.y), 0.0).rgb, textureLod(paleta, vec2(ponta, UV.y), 0.0).rgb, abs(lado));
	aceso = textureLod(brilho, vec2(ponta, UV.y), 0.0).rgb * abs(lado);
	// A cor do vértice é sRGB, como nos materiais do poço.
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb * tom;
	EMISSION = aceso;
	ROUGHNESS = aspereza;
	SPECULAR = especular;
}
