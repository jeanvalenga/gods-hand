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
// 1 tronco, 2 base de pedra, 3 metal, 4 capim, 5 sol, 6 espinhos e correntes, 7 desejos.
uniform float mal = 0.0;
uniform int papel = 0;
varying float chama;
varying vec3 lugar;

void vertex() {
	chama = COLOR.a;
	lugar = VERTEX;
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
			float racha = smoothstep(0.27, 0.09, t.a) * smoothstep(0.35, 0.85, veio);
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
			brasa = vec3(0.85, 0.20, 0.03) * smoothstep(0.80, 1.0, mal) * smoothstep(0.695, 0.70, lugar.y) * smoothstep(0.74, 0.73, lugar.y) * smoothstep(5.05, 5.0, length(lugar.xz)) * smoothstep(3.0, 3.1, length(lugar.xz)) * 0.45;
		} else if (papel == 4) {
			cor = mix(cor, vec3(0.34, 0.085, 0.13) * (0.15 + luz * 2.2), smoothstep(0.3, 0.8, mal));
		} else if (papel == 5) {
			// O eclipse: a lua entra de lado e cobre o sol até sobrar só a borda acesa.
			vec2 p = lugar.xy - vec2(0.0, -1.10);
			vec2 lua = normalize(vec2(1.0, 0.45)) * 1.30 * (1.0 - smoothstep(0.05, 0.98, mal));
			float d = length(p - lua);
			float dentro = 1.0 - smoothstep(0.595, 0.612, d);
			float disco = 1.0 - smoothstep(0.70, 0.72, length(p));
			cor = mix(cor, cor * vec3(1.15, 0.62, 0.34), smoothstep(0.2, 0.9, mal));
			brasa = vec3(1.0, 0.34, 0.06) * exp(-max(d - 0.60, 0.0) * 9.0) * smoothstep(0.1, 1.0, mal) * disco * 1.4;
			cor = mix(cor, vec3(0.004, 0.002, 0.003), dentro * disco);
			brasa *= 1.0 - dentro * disco;
			lustro *= 1.0 - dentro * disco;
			chama_do_sol = 1.0 - dentro * disco;
		} else if (papel == 6) {
			lustro = 0.45;
			aspero = 0.45;
			brasa = vec3(1.0, 0.26, 0.05) * smoothstep(0.55, 1.0, UV.y) * smoothstep(0.75, 1.0, mal) * 0.55;
		}
	}
	ALBEDO = cor;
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
