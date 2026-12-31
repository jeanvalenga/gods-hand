shader_type spatial;
render_mode cull_disabled;
// Copa e tronco num material só (copas.gd). A normal é a do modelo dos dois lados, então a copa tem um lado claro e um de sombra.
// As pontas balançam com o vento.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 normal_da_vista;
varying float copa;

void vertex() {
	copa = COLOR.a;
	vec3 lugar = MODEL_MATRIX[3].xyz;
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float vento = sin(TIME * 1.3 + lugar.x * 0.31 + lugar.z * 0.19) + 0.4 * sin(TIME * 3.1 + mundo.x * 1.7 + mundo.y);
	VERTEX.xz += vec2(0.035, 0.02) * vento * copa * max(VERTEX.y - 1.0, 0.0) * 0.45;
	normal_da_vista = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// A cor do vértice é sRGB, como nas construções.
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	vec4 t = texture(textura, UV);
	ALBEDO = t.rgb * COLOR.rgb;
	// O tronco é aberto embaixo: com a árvore deitada ou na mão, o oco fica escuro em vez de mostrar a casca do outro lado.
	if (!FRONT_FACING && copa < 0.5) {
		ALBEDO *= 0.32;
	}
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	NORMAL = normalize(normal_da_vista);
	ROUGHNESS = 0.92;
	SPECULAR = 0.1;
}
