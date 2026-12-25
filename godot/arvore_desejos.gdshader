shader_type spatial;
// Árvore dos Desejos: casca, pedra, metal e enfeites. A cor do vértice já traz a sombra das dobras; o alfa dela é
// a luz quente do sol de bronze e das tigelas à noite, calculada fora do jogo (nenhuma luz de verdade).
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float relevo = 0.0;
uniform float aspereza = 0.88;
uniform float brilho = 0.15;
uniform float metal = 0.0;
uniform float noite = 0.0;
uniform float apagado = 0.0;
uniform float noturno = 3.2;
// Claridade que o chão da praça devolve de dia: sem ela o tronco, sempre à sombra da copa, vira um vulto.
uniform float rebatida = 0.55;
// Árvore do Eclipse: alinhamento ruim do jogador, de 0 a 1 (-100%). Em zero nada muda. `papel` diz o que a malha é:
// 1 tronco, 2 base de pedra, 3 metal, 4 capim, 5 sol, 7 berço, 8 trigo, 9 casa.
uniform float mal = 0.0;
uniform int papel = 0;
// Árvore da Aurora (arvore_aurora.gd): alinhamento bom, de 0 a 1 (+100%), e o equilíbrio da arte, 1 em zero e 0 a
// partir de 25% pra qualquer lado. Com os dois em zero nada muda. `triste` = desejo ignorado: a luz dos veios apaga.
uniform float bem = 0.0;
uniform float meio = 0.0;
uniform float triste = 0.0;
varying float chama;
varying vec3 lugar;

void vertex() {
	chama = COLOR.a;
	lugar = VERTEX;
}

// A metade da lua no medalhão do equilíbrio: bronze escuro, lua fina e três estrelas em ouro.
vec3 noite_do_medalhao(vec2 p, float ha) {
	vec3 fundo = vec3(0.150, 0.080, 0.040) * (1.0 + 0.5 * smoothstep(0.35, 0.56, length(p)));
	vec2 c = p - vec2(0.275, 0.10);
	float lua = (1.0 - smoothstep(0.170, 0.182, length(c))) * smoothstep(0.160, 0.172, length(c - vec2(-0.075, 0.045)));
	float estrelas = 0.0;
	vec2 onde[3] = { vec2(0.13, 0.37), vec2(0.17, -0.33), vec2(0.35, -0.24) };
	for (int i = 0; i < 3; i++) {
		vec2 q = abs(p - onde[i]);
		estrelas = max(estrelas, 1.0 - smoothstep(0.040, 0.050, sqrt(q.x * q.y) * 1.9 + max(q.x, q.y) * 0.62));
	}
	return mix(fundo, vec3(0.72, 0.42, 0.10), max(lua, estrelas) * ha);
}

void fragment() {
	vec4 t = texture(textura, UV);
	float chama_do_sol = 1.0;
	// O max evita cor negativa: na beirada do triângulo a interpolação passa do limite, pow dá inválido e sai preto.
	vec3 cor = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.35)) * t.rgb * 1.25;
	cor = mix(cor, vec3(dot(cor, vec3(0.3, 0.59, 0.11))) * vec3(1.0, 0.93, 0.84), apagado * 0.75);
	float aspero = aspereza;
	float lustro = brilho;
	vec3 brasa = vec3(0.0);
	float plano = 0.0;
	vec3 noturna = vec3(1.0, 0.62, 0.26);
	if (mal > 0.0) {
		float luz = dot(cor, vec3(0.3, 0.59, 0.11));
		noturna = mix(noturna, vec3(1.0, 0.36, 0.14), smoothstep(0.4, 1.0, mal));
		if (papel == 1) {
			// Tronco: escurece até o carvão lustrado e, por fim, racha em brasa pelos veios da própria casca.
			float escuro = smoothstep(0.24, 0.62, mal);
			cor = mix(cor, mix(vec3(0.020, 0.012, 0.014), vec3(0.340, 0.225, 0.195), smoothstep(0.03, 0.62, luz)), escuro);
			aspero = mix(aspero, 0.52, escuro);
			lustro = mix(lustro, 0.42, escuro);
			float veio = 0.5 + 0.5 * sin(UV.y * 5.0 + sin(UV.x * 6.0) * 2.0 + lugar.y * 0.9);
			float racha = (1.0 - smoothstep(0.09, 0.27, t.a)) * smoothstep(0.35, 0.85, veio);
			racha *= smoothstep(0.55, 0.92, mal) * (0.80 + 0.20 * sin(TIME * 1.3 + lugar.y * 1.5 + lugar.x));
			brasa = mix(vec3(0.75, 0.09, 0.01), vec3(1.0, 0.42, 0.08), racha) * racha * 1.5;
		} else if (papel == 2) {
			// O piso vira pedra negra; os degraus de fora continuam claros, como a praça.
			float preto = smoothstep(0.42, 0.95, mal) * smoothstep(0.35, 0.40, lugar.y);
			cor = mix(cor, vec3(0.150, 0.118, 0.125) * (0.25 + luz), preto);
			aspero = mix(aspero, 0.62, preto);
		} else if (papel == 3) {
			float verde = smoothstep(0.0, 0.05, cor.g - cor.r);
			float ferro = smoothstep(0.35, 0.80, mal);
			cor = mix(cor, mix(cor * vec3(0.36, 0.21, 0.15), vec3(0.055, 0.040, 0.046) * (0.4 + luz * 2.0), verde), ferro);
			// Raios do piso: um fio de brasa.
			brasa = vec3(0.85, 0.20, 0.03) * smoothstep(0.80, 1.0, mal) * smoothstep(0.695, 0.70, lugar.y) * (1.0 - smoothstep(0.73, 0.74, lugar.y)) * (1.0 - smoothstep(5.0, 5.05, length(lugar.xz))) * smoothstep(3.0, 3.1, length(lugar.xz)) * 0.45;
		} else if (papel == 4) {
			cor = mix(cor, vec3(0.34, 0.085, 0.13) * (0.15 + luz * 2.2), smoothstep(0.3, 0.8, mal));
		} else if (papel == 5) {
			// O eclipse: a lua entra de lado e cobre o sol até sobrar só a borda acesa.
			vec2 p = lugar.xy - vec2(0.0, -1.10);
			vec2 lua = normalize(vec2(1.0, 0.45)) * 1.30 * (1.0 - smoothstep(0.05, 0.98, mal));
			float raio = 0.60;
			if (meio > 0.0) {
				// Do medalhão meio a meio até a mordida da lua: a linha reta se encurva e vira a borda dela.
				float borda = mix(length(lua) - raio, 0.0, meio);
				raio = 0.60 / max(1.0 - meio, 0.01);
				lua = normalize(vec2(1.0, 0.45 * (1.0 - meio))) * (borda + raio);
			}
			float d = length(p - lua);
			float dentro = 1.0 - smoothstep(raio - 0.005, raio + 0.012, d);
			float disco = 1.0 - smoothstep(mix(0.70, 0.565, meio), mix(0.72, 0.580, meio), length(p));
			cor = mix(cor, cor * vec3(1.15, 0.62, 0.34), smoothstep(0.2, 0.9, mal));
			brasa = vec3(1.0, 0.34, 0.06) * exp(-max(d - raio, 0.0) * 9.0) * smoothstep(0.1, 1.0, mal) * disco * 1.4;
			cor = mix(cor, mix(vec3(0.004, 0.002, 0.003), noite_do_medalhao(p, meio), meio), dentro * disco);
			if (meio > 0.0) {
				float filete = (1.0 - smoothstep(0.012, 0.022, abs(d - raio))) * (1.0 - smoothstep(0.575, 0.59, length(p))) * meio;
				cor = mix(cor, vec3(0.80, 0.46, 0.09), filete);
				plano = max(dentro * disco, filete);
			}
			brasa *= 1.0 - dentro * disco;
			lustro *= 1.0 - dentro * disco;
			chama_do_sol = 1.0 - dentro * disco * (1.0 - 0.75 * meio);
		} else if (papel >= 7) {
			// Desejos na árvore do mal: a mesma peça em ferro, palha queimada e carvão. O material sai da cor do vértice.
			float forte = max(max(COLOR.r, COLOR.g), max(COLOR.b, 0.001));
			vec3 tinta = max(COLOR.rgb, vec3(0.0)) / forte;
			float s = pow(clamp(forte, 0.0, 1.0), 1.35) * t.r * 1.25;
			float azul = smoothstep(0.0, 0.15, tinta.b - tinta.r);
			float vermelho = (1.0 - smoothstep(0.52, 0.60, tinta.g)) * (1.0 - azul);
			float claro = smoothstep(0.62, 0.70, tinta.b) * (1.0 - azul);
			float muda = smoothstep(0.28, 0.66, mal);
			vec3 nova = cor;
			if (papel == 7) {
				// Berço: ferro escuro, sóis e colchão vermelhos.
				// O gancho e as cordas, por baixo das correntes, também são de ferro.
				vermelho = max(vermelho, step(-1.12, lugar.y));
				nova = mix(vec3(0.52, 0.045, 0.034), vec3(0.165, 0.145, 0.155), vermelho);
				nova = mix(nova, vec3(0.330, 0.030, 0.045), claro);
				brasa = nova * (1.0 - vermelho) * muda * 0.5 * s * (1.0 - apagado);
				aspero = mix(aspero, 0.42, muda * vermelho);
				lustro = mix(lustro, 0.6, muda * vermelho);
			} else if (papel == 8) {
				// Trigo: ouro queimado, pontas de carvão, fita preta.
				float longe = length(lugar - vec3(0.0, -1.70, 0.0));
				float pontas = smoothstep(0.98, 1.36, longe + 0.10 * sin(lugar.x * 23.0 + lugar.z * 17.0));
				nova = mix(vec3(0.560, 0.265, 0.045), vec3(0.075, 0.045, 0.032), pontas);
				nova = mix(nova, vec3(0.034, 0.028, 0.034), azul);
			} else {
				// Casa: tábuas de carvão, telhado vinho, pedra escura e janela em brasa.
				nova = mix(vec3(0.170, 0.110, 0.080), vec3(0.185, 0.135, 0.115), azul);
				nova = mix(nova, vec3(0.340, 0.030, 0.062), vermelho * step(-1.33, lugar.y));
				nova = mix(nova, vec3(0.190, 0.165, 0.165), claro);
				float janela = step(0.9, chama);
				nova = mix(nova, vec3(0.90, 0.24, 0.05), janela);
				brasa = vec3(1.0, 0.26, 0.04) * janela * muda * (0.75 + 0.15 * sin(TIME * 2.1)) * (1.0 - apagado);
			}
			nova *= s * 1.25;
			// O berço de ferro e a casa de carvão sumiam no escuro (GPTÉCO, 25 dez): de noite, um clarão de brasa neles.
			if (papel != 8) {
				brasa += nova * vec3(1.0, 0.66, 0.52) * muda * noite * (1.0 - 0.6 * apagado) * 0.55;
			}
			nova = mix(nova, vec3(dot(nova, vec3(0.3, 0.59, 0.11))) * vec3(1.0, 0.93, 0.84), apagado * 0.75);
			cor = mix(cor, nova, muda);
		}
	}
	if (bem > 0.0 || (meio > 0.0 && mal == 0.0)) {
		float luz = dot(cor, vec3(0.3, 0.59, 0.11));
		if (papel == 1) {
			// Tronco: marrom mais quente. Os veios de luz são fitas à parte (arvore_aurora.gd); aqui, só o clarão deles.
			cor *= mix(vec3(1.0), vec3(1.08, 1.01, 0.90), smoothstep(0.1, 0.8, bem));
			brasa = cor * vec3(1.0, 0.62, 0.22) * smoothstep(0.55, 1.0, bem) * mix(0.10, 0.30, noite) * (1.0 - triste);
		} else if (papel == 2) {
			// Piso: pedra mais clara e uma roda de sol embutida em ouro, do aro pra fora das raízes.
			float em_cima = smoothstep(0.66, 0.68, lugar.y);
			float r = length(lugar.xz);
			cor = mix(cor, cor * vec3(1.10, 1.07, 1.0), smoothstep(0.3, 1.0, bem) * em_cima);
			float abre = smoothstep(0.76, 1.0, bem);
			if (abre > 0.0 && r > 2.6) {
				float setor = atan(lugar.z, lugar.x) / 6.2831853 * 20.0;
				float longo = 1.0 - mod(floor(setor), 2.0);
				float a = abs(fract(setor) - 0.5) * 6.2831853 / 20.0 * r;
				// Um raio cheio no meio de cada laje, um comprido e um curto, e dois aros.
				float ponta = mix(3.0, mix(4.25, 4.70, longo), abre);
				float larg = mix(0.17, 0.25, longo) * clamp((ponta - r) / (ponta - 2.9), 0.0, 1.0);
				float f = fwidth(r) * 0.7 + 0.003;
				// Distância até a beira do desenho: por dentro é ouro, e um filete escuro o destaca da laje ao sol.
				float dist = min(mix(9.0, a - larg, step(r, ponta + 0.03)), abs(r - 4.83) - 0.036);
				float risco = (1.0 - smoothstep(-f, f, dist)) * em_cima * abre;
				float filete = (1.0 - smoothstep(0.016, 0.022 + 2.0 * f, abs(dist))) * em_cima * abre;
				cor = mix(cor, vec3(0.90, 0.56, 0.055) * (0.62 + 0.45 * luz), risco);
				cor = mix(cor, vec3(0.22, 0.105, 0.030), filete * 0.8);
				aspero = mix(aspero, 0.40, risco);
				lustro = mix(lustro, 0.6, risco);
				brasa = vec3(1.0, 0.58, 0.12) * risco * mix(0.05, 0.30, noite) * (1.0 - triste);
			}
		} else if (papel == 3) {
			// Só o ouro clareia; o verde-cobre e o bronze das tigelas ficam.
			float ouro = smoothstep(0.02, 0.12, cor.r - cor.b) * smoothstep(0.10, 0.35, luz);
			cor = mix(cor, cor * vec3(1.18, 1.06, 0.80), ouro * smoothstep(0.3, 1.0, bem));
			brasa = vec3(1.0, 0.58, 0.12) * ouro * smoothstep(0.76, 1.0, bem) * mix(0.03, 0.22, noite) * (1.0 - triste);
		} else if (papel == 4) {
			cor = mix(cor, cor * vec3(0.92, 1.25, 0.70), smoothstep(0.0, 0.5, bem));
		} else if (papel == 5) {
			vec2 p = lugar.xy - vec2(0.0, -1.10);
			cor = mix(cor, cor * vec3(1.28, 1.12, 0.72) + vec3(0.03, 0.014, 0.0), smoothstep(0.0, 0.5, bem));
			brasa = vec3(1.0, 0.60, 0.12) * smoothstep(0.35, 1.0, bem) * luz * 0.45 * (1.0 - apagado);
			if (meio > 0.0) {
				// O sol nasce: a linha do meio anda pro lado até o medalhão ficar inteiro, em +25%.
				float borda = mix(0.64, 0.0, meio);
				float dentro = smoothstep(borda - 0.006, borda + 0.006, p.x) * (1.0 - smoothstep(0.565, 0.580, length(p)));
				cor = mix(cor, noite_do_medalhao(p, 1.0), dentro);
				float filete = (1.0 - smoothstep(0.012, 0.022, abs(p.x - borda))) * (1.0 - smoothstep(0.575, 0.59, length(p)));
				cor = mix(cor, vec3(0.80, 0.46, 0.09), filete);
				plano = max(dentro, filete);
				chama_do_sol = 1.0 - 0.75 * dentro;
			}
		}
	}
	ALBEDO = cor;
	if (plano > 0.0) {
		vec3 frente = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
		NORMAL = normalize(mix(NORMAL, frente * (dot(NORMAL, frente) < 0.0 ? -1.0 : 1.0), plano));
	}
	if (relevo > 0.0) {
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		float hx = texture(textura, UV + dFdx(UV)).a - t.a;
		float hy = texture(textura, UV + dFdy(UV)).a - t.a;
		vec3 rx = cross(dy, NORMAL);
		vec3 ry = cross(NORMAL, dx);
		float det = dot(dx, rx);
		vec3 g = sign(det) * (hx * rx + hy * ry);
		NORMAL = normalize(abs(det) * NORMAL - g * relevo);
	}
	ROUGHNESS = aspero;
	SPECULAR = lustro;
	METALLIC = metal;
	EMISSION = cor * vec3(1.0, 0.94, 0.84) * rebatida * (1.0 - noite) + cor * noturna * chama * chama_do_sol * noite * noturno + brasa;
}
