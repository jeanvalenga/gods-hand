shader_type spatial;
// O material liso do poço com pano e flor que balançam (construcoes_modelo.gd). UV.x é o quanto o vento leva o ponto, em
// metros (0 = parado), e UV.y a fase da peça. Cada casa sai num tempo, pelo lugar dela.
uniform float aspereza : hint_range(0.0, 1.0) = 0.85;
uniform float especular : hint_range(0.0, 1.0) = 0.08;

void vertex() {
	if (UV.x > 0.0) {
		vec3 lugar = MODEL_MATRIX[3].xyz;
		float t = TIME * 1.7 + UV.y * 6.283 + lugar.x * 0.35 + lugar.z * 0.5;
		// Sopro que vem e vai, com um tremor por cima. O pano só se afasta da casa.
		float sopro = 0.45 + 0.35 * sin(t) + 0.20 * sin(t * 2.7 + 1.3);
		VERTEX.z += UV.x * sopro;
		VERTEX.x += UV.x * 0.35 * sin(t * 1.3 + 0.7);
	}
	// A cor do vértice é sRGB, como nos materiais do poço.
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = aspereza;
	SPECULAR = especular;
}
