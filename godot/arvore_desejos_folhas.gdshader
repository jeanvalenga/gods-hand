shader_type spatial;
render_mode cull_disabled;
// Folhas e flores da Árvore dos Desejos. CUSTOM0 = pé da folha e um sorteio (2 no miolo da copa); UV2.x = vento.
uniform float noite = 0.0;
uniform float murcha = 0.0;
uniform float queda = 0.0;
uniform float festa = 0.0;
uniform float flor = 0.0;
// Árvore do Eclipse (ver arvore_desejos.gdshader): 0 a 1, onde 1 é -100%.
uniform float mal = 0.0;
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
	vec3 noturna = vec3(1.0, 0.70, 0.36);
	float ponta = 0.0;
	if (mal > 0.0) {
		// Uma folha de cada vez: primeiro ruiva (em -25%, 4 de cada 10; todas em -50%), depois vinho.
		float s = sorte > 1.5 ? 0.6 : sorte;
		float ruiva = smoothstep(0.0, 1.0, (mal - 0.067 - s * 0.333) / 0.10);
		float vinho = smoothstep(0.0, 1.0, (mal - 0.30 - s * 0.16) / 0.40);
		float luz = smoothstep(0.03, 0.52, cinza);
		vec3 nova = mix(mix(vec3(0.130, 0.024, 0.014), vec3(0.560, 0.120, 0.050), luz), mix(vec3(0.075, 0.006, 0.030), vec3(0.400, 0.018, 0.098), luz), vinho);
		nova = mix(nova, mix(vec3(1.0, 0.80, 0.62), vec3(0.72, 0.34, 0.12), vinho) * (0.25 + cinza * 0.85), flor);
		cor = mix(cor, nova, ruiva);
		ponta = smoothstep(0.80, 1.0, UV.y) * smoothstep(0.72, 1.0, mal) * (1.0 - flor) * (1.0 - murcha) * step(sorte, 1.0);
		noturna = mix(noturna, vec3(1.0, 0.42, 0.22), smoothstep(0.4, 1.0, mal));
	}
	cor = mix(cor, mix(vec3(0.42, 0.30, 0.17), vec3(0.30, 0.27, 0.20), sorte) * (0.25 + cinza * 4.5), murcha);
	cor = mix(cor, cor * vec3(1.5, 1.2, 0.6) + vec3(0.05, 0.035, 0.0), festa * smoothstep(0.35, 0.9, UV.y) * (1.0 - flor));
	ALBEDO = cor;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.82;
	SPECULAR = 0.18;
	// Folha contra a luz: um pouco do sol atravessa.
	BACKLIGHT = cor * 0.35;
	EMISSION = cor * 0.10 * (1.0 - noite) + cor * (noturna * (chama * 3.0 + 0.62) + vec3(0.10, 0.16, 0.22) * flor * 1.5) * noite + vec3(0.75, 0.11, 0.03) * ponta * 0.40;
}
