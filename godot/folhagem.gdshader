shader_type spatial;
render_mode cull_disabled;
// Copa e tronco num material só. A luz da copa vem de uma normal arredondada (copas.gd), então ela tem um
// lado claro e um lado de sombra em vez de papel amassado. As pontas balançam com o vento.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 normal_da_vista;
varying float copa;

void vertex() {
	copa = COLOR.a;
	vec3 lugar = MODEL_MATRIX[3].xyz;
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float vento = sin(TIME * 1.3 + lugar.x * 0.31 + lugar.z * 0.19) + 0.4 * sin(TIME * 3.1 + mundo.x * 1.7 + mundo.y);
	VERTEX.xz += vec2(0.035, 0.02) * vento * copa * max(VERTEX.y - 1.0, 0.0) * 0.45;
	normal_da_vista = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 t = texture(textura, UV);
	ALBEDO = t.rgb * pow(max(COLOR.rgb, vec3(0.0)), vec3(1.25));
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	NORMAL = normalize(normal_da_vista);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
