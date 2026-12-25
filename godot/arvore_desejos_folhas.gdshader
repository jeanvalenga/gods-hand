shader_type spatial;
render_mode cull_disabled;
// Folhas e flores da Árvore dos Desejos. CUSTOM0 = pé da folha e um sorteio (2 no miolo da copa); UV2.x = vento.
uniform float noite = 0.0;
uniform float murcha = 0.0;
uniform float queda = 0.0;
uniform float festa = 0.0;
uniform float flor = 0.0;
varying float chama;
varying float sorte;

void vertex() {
	chama = COLOR.a;
	sorte = CUSTOM0.w;
	vec3 lugar = MODEL_MATRIX[3].xyz;
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = mix(CUSTOM0.xyz, VERTEX, sorte > 1.5 ? 1.0 - 0.85 * smoothstep(0.0, 0.5, queda) : 1.0 - smoothstep(sorte, sorte + 0.08, queda * 1.08 - 0.08));
	float onda = sin(TIME * 1.1 + mundo.x * 0.35 + mundo.z * 0.27 + lugar.x);
	float fina = sin(TIME * 2.9 + mundo.x * 2.3 + mundo.y * 1.9 + sorte * 6.0);
	VERTEX += vec3(0.030, 0.012, 0.022) * (onda + 0.45 * fina * UV2.x);
}

void fragment() {
	// O max evita cor negativa na beirada do triângulo (pow dá inválido e sai preto).
	vec3 cor = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.35)) * 1.1;
	float cinza = dot(cor, vec3(0.3, 0.59, 0.11));
	cor = mix(cor, mix(vec3(0.42, 0.30, 0.17), vec3(0.30, 0.27, 0.20), sorte) * (0.25 + cinza * 4.5), murcha);
	cor = mix(cor, cor * vec3(1.5, 1.2, 0.6) + vec3(0.05, 0.035, 0.0), festa * smoothstep(0.35, 0.9, UV.y) * (1.0 - flor));
	ALBEDO = cor;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.82;
	SPECULAR = 0.18;
	// Folha contra a luz: um pouco do sol atravessa.
	BACKLIGHT = cor * 0.35;
	EMISSION = cor * 0.10 * (1.0 - noite) + cor * (vec3(1.0, 0.70, 0.36) * (chama * 3.0 + 0.62) + vec3(0.10, 0.16, 0.22) * flor * 1.5) * noite;
}
