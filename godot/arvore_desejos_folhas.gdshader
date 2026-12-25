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
// Árvore da Aurora e equilíbrio (idem). `abre`: quantas flores já abriram, na ordem do sorteio de cada uma.
uniform float bem = 0.0;
uniform float meio = 0.0;
uniform float abre = 1.0;
varying float chama;
varying float sorte;
varying float buque;

void vertex() {
	chama = COLOR.a;
	sorte = CUSTOM0.w;
	vec3 lugar = MODEL_MATRIX[3].xyz;
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = mix(CUSTOM0.xyz, VERTEX, sorte > 1.5 ? 1.0 - 0.85 * smoothstep(0.0, 0.5, queda) : 1.0 - smoothstep(sorte, sorte + 0.08, queda * 1.08 - 0.08));
	if (abre < 1.0) {
		VERTEX = mix(CUSTOM0.xyz, VERTEX, smoothstep(sorte, sorte + 0.12, abre * 1.12));
	}
	// Desejo atendido na copa já florida: as flores crescem.
	if (flor * festa * max(bem, mal) > 0.0) {
		VERTEX = CUSTOM0.xyz + (VERTEX - CUSTOM0.xyz) * (1.0 + 0.35 * festa * max(bem, mal));
	}
	// Folhas vizinhas mudam juntas no equilíbrio: um sorteio por pedaço de copa, tirado do pé da folha.
	vec3 pedaco = floor(CUSTOM0.xyz / vec3(0.62, 1.6, 0.62));
	buque = fract(sin(dot(pedaco, vec3(127.1, 311.7, 74.7))) * 43758.5453);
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
	float ponta_boa = 0.0;
	vec3 ardor = vec3(0.0);
	if (meio > 0.0 && flor < 0.5) {
		// Equilíbrio: uns poucos punhados amarelos e ruivos no meio do verde.
		float s = sorte > 1.5 ? 2.0 : sorte;
		float amarela = step(buque, 0.075) * step(s, 0.62);
		float ferrugem = step(0.935, buque) * step(s, 0.62);
		float vai = smoothstep(s, s + 0.25, meio * 1.25);
		float luz = smoothstep(0.02, 0.50, cinza);
		cor = mix(cor, mix(vec3(0.26, 0.150, 0.014), vec3(0.88, 0.62, 0.110), luz), amarela * vai);
		cor = mix(cor, mix(vec3(0.16, 0.048, 0.014), vec3(0.50, 0.230, 0.075), luz), ferrugem * vai);
	}
	if (bem > 0.0) {
		if (flor < 0.5) {
			// Verde mais vivo até +25%; de +25% a +75%, uma folha de cada vez, a ponta fica dourada.
			float s = sorte > 1.5 ? 0.5 : sorte;
			float luz = smoothstep(0.0, 0.52, cinza);
			vec3 vivo = mix(mix(vec3(0.010, 0.050, 0.006), vec3(0.060, 0.235, 0.012), smoothstep(0.0, 0.5, luz)), vec3(0.330, 0.560, 0.030), smoothstep(0.45, 1.0, luz));
			noturna = mix(noturna, vec3(0.86, 0.92, 0.46), smoothstep(0.0, 0.5, bem));
			cor = mix(cor, vivo, 0.80 * smoothstep(0.0, 0.25, bem));
			float vez = smoothstep(0.0, 1.0, (bem - 0.27 - s * 0.38) / 0.10) * step(sorte, 1.0);
			float quanto = mix(0.45, 1.0, fract(sorte * 7.3));
			float beira = abs(UV.x - 0.5) * 2.0 * smoothstep(0.35, 0.75, UV.y);
			float oura = smoothstep(0.62, 1.0, UV.y + 0.16 * beira) * vez * quanto;
			cor = mix(cor, vec3(1.0, 0.63, 0.045) * (0.42 + 0.75 * luz), oura);
			ponta_boa = oura;
			// Desejo atendido: a folha inteira doura.
			cor = mix(cor, vec3(1.0, 0.62, 0.06) * (0.30 + 0.90 * luz), 0.42 * festa * smoothstep(0.1, 0.6, bem));
		} else {
			cor = mix(cor, cor * vec3(1.0, 0.84, 0.45), 0.35 * festa * smoothstep(0.1, 0.6, bem));
		}
	}
	if (mal > 0.0) {
		// Uma folha de cada vez: primeiro ruiva (em -25%, 4 de cada 10; todas em -50%), depois vinho.
		float s = sorte > 1.5 ? 0.6 : sorte;
		float ruiva = smoothstep(0.0, 1.0, (mal - 0.067 - s * 0.333) / 0.10);
		float vinho = smoothstep(0.0, 1.0, (mal - 0.30 - s * 0.16) / 0.40);
		float luz = smoothstep(0.03, 0.52, cinza);
		vec3 nova = mix(mix(vec3(0.130, 0.024, 0.014), vec3(0.560, 0.120, 0.050), luz), mix(vec3(0.075, 0.006, 0.030), vec3(0.400, 0.018, 0.098), luz), vinho);
		if (flor > 0.5) {
			// Flor do mal já nasce em cobre e vai pro laranja, sem passar pelo branco (GPTÉCO, 25 dez).
			nova = mix(vec3(0.62, 0.250, 0.100), vec3(0.90, 0.330, 0.060), vinho) * (0.25 + cinza * 0.85);
			ruiva = smoothstep(0.0, 0.02, mal);
		}
		cor = mix(cor, nova, ruiva);
		ponta = smoothstep(0.80, 1.0, UV.y) * smoothstep(0.72, 1.0, mal) * (1.0 - flor) * (1.0 - murcha) * step(sorte, 1.0);
		noturna = mix(noturna, vec3(1.0, 0.42, 0.22), smoothstep(0.4, 1.0, mal));
	}
	cor = mix(cor, mix(vec3(0.42, 0.30, 0.17), vec3(0.30, 0.27, 0.20), sorte) * (0.25 + cinza * 4.5), murcha);
	// Desejo atendido na árvore do mal (Jean, 25 dez): a copa acende em brasa, da ponta da folha pro pé, e as flores ficam
	// laranja vivo. Perto do zero vale a festa de sempre.
	float brasa = festa * smoothstep(0.05, 0.40, mal);
	cor = mix(cor, cor * vec3(1.5, 1.2, 0.6) + vec3(0.05, 0.035, 0.0), festa * (1.0 - brasa) * smoothstep(0.35, 0.9, UV.y) * (1.0 - flor));
	if (brasa > 0.0) {
		float claro = smoothstep(0.0, 0.35, cinza);
		float sopro = 0.80 + 0.20 * sin(TIME * 2.2 + buque * 6.2832);
		float quente = smoothstep(0.30, 1.0, UV.y) * (0.35 + 0.65 * claro) * step(sorte, 1.5) * (1.0 - flor);
		cor = mix(cor, mix(vec3(0.30, 0.016, 0.008), vec3(0.95, 0.20, 0.018), quente), brasa * mix(0.55, 0.85, quente) * (1.0 - flor));
		cor = mix(cor, vec3(1.0, 0.42, 0.020) * (0.25 + 0.55 * cinza), brasa * flor);
		ardor = mix(mix(vec3(1.0, 0.10, 0.010), vec3(1.0, 0.30, 0.040), quente), vec3(1.0, 0.46, 0.020), flor) * (quente * quente * 0.75 + flor * 0.42 * claro) * brasa * sopro * mix(1.0, 0.75, noite);
	}
	ALBEDO = cor;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.82;
	SPECULAR = 0.18;
	// Folha contra a luz: um pouco do sol atravessa.
	BACKLIGHT = cor * 0.35;
	EMISSION = cor * 0.10 * (1.0 - noite) + cor * (noturna * (chama * 3.0 + 0.62) + vec3(0.10, 0.16, 0.22) * flor * 1.5) * noite + vec3(0.75, 0.11, 0.03) * ponta * 0.40 + cor * ponta_boa * (1.0 - murcha) * mix(0.12, 0.35, noite) + ardor;
}
