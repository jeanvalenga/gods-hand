shader_type spatial;
// Mar plano com cor pela profundidade (mapa de alturas da ilha), espuma na praia e brilho nas ondas.
uniform sampler2D alturas : filter_linear, repeat_disable;
uniform sampler2D detalhe : filter_linear_mipmap, repeat_enable;
uniform vec2 inicio_do_mapa;
uniform float tamanho_do_mapa = 460.0;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = (mundo.xz - inicio_do_mapa) / tamanho_do_mapa;
	float dentro = step(0.0, uv.x) * step(0.0, uv.y) * step(uv.x, 1.0) * step(uv.y, 1.0);
	float fundo = mix(60.0, mundo.y - texture(alturas, uv).r, dentro);
	float n1 = texture(detalhe, mundo.xz * 0.021 + TIME * vec2(0.006, 0.004)).g;
	float n2 = texture(detalhe, mundo.xz * 0.047 - TIME * vec2(0.005, 0.009)).g;
	float onda = n1 + n2 - 1.0;
	vec3 raso = vec3(0.170, 0.520, 0.450);
	vec3 meio = vec3(0.030, 0.270, 0.340);
	vec3 funda = vec3(0.012, 0.115, 0.205);
	float f = fundo + onda * 1.2;
	vec3 c = mix(raso, meio, smoothstep(0.2, 5.0, f));
	c = mix(c, funda, smoothstep(5.0, 32.0, f));
	c *= 1.0 + onda * 0.35;
	// Areia aparecendo no rasinho e duas linhas de espuma que vão e voltam.
	c = mix(vec3(0.55, 0.50, 0.33), c, smoothstep(0.0, 0.9, fundo));
	float vai = sin(TIME * 0.7 + n1 * 9.0) * 0.16;
	float espuma = smoothstep(0.42, 0.18, fundo + vai + (n2 - 0.5) * 0.9);
	espuma = max(espuma, smoothstep(0.16, 0.0, abs(fundo - 1.35 - vai * 2.0 + (n1 - 0.5) * 2.4)) * smoothstep(0.42, 0.6, n2) * 0.7);
	ALBEDO = mix(c, vec3(0.92, 0.96, 0.95), clamp(espuma, 0.0, 1.0) * 0.85);
	vec3 n = normalize(vec3(dFdx(onda), 0.0, dFdy(onda)) * 2.0 + vec3(0.0, 1.0, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3((n1 - 0.5) * 0.55, 1.0, (n2 - 0.5) * 0.55)), 0.0)).xyz);
	ROUGHNESS = mix(0.22, 0.9, espuma);
	SPECULAR = 0.5;
}
