shader_type spatial;
// Calçamento da praça nova: a cor de cada pedra vem do vértice (alfa = o quanto a textura aparece) e o grão, da
// pedra da árvore. Serve também às pedras soltas da beira, que somem debaixo de estrada e de prédio pela mesma
// máscara da grama.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mascara : filter_linear, repeat_disable;
uniform vec2 inicio_do_mapa;
uniform float tamanho_do_mapa = 460.0;
uniform bool solta = false;
// 0 de dia, 1 de noite: a luz dos seis braseiros no chão. Nenhuma luz de verdade.
uniform float noite = 0.0;
uniform float raio_dos_braseiros = 4.42;
// O mosaico (ideia 25, rodada 5) segue o alinhamento que a árvore mostra (desejos.lado): os dois em zero é metade ouro,
// metade turquesa; no bem o ouro toma a faixa e acende; no mal ela vira pedra negra com um fio de brasa.
uniform float bem = 0.0;
uniform float mal = 0.0;
// O começo da ilha (nascer.gd): até que distância do meio o calçamento já surgiu.
uniform float nasce = 1000.0;
// Onde a mão puxaria uma estrada (construcao.acender_beira): as pedras da beira em volta dali acendem.
uniform vec2 puxar = vec2(0.0);
uniform float puxar_forca = 0.0;
varying vec2 lugar;
varying float acabou_de_subir;

const float SETOR = 1.0471975;

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Seis faixas curvas que saem de baixo das raízes, uma longa e uma curta, entre os braseiros. Devolve a distância até o
// meio dela (com sinal), a meia largura ali e o quanto já andou (0 a 1).
vec3 faixa(vec2 p, float r) {
	float a = atan(p.y, p.x);
	float qual = floor(a / SETOR + 0.5);
	a -= qual * SETOR;
	bool longa = mod(qual, 2.0) < 0.5;
	float fim = (longa ? 7.7 : 6.5) + (longa ? 0.5 : 0.7) * max(bem, mal);
	float u = (r - 2.1) / (fim - 2.1);
	float onda = u * 4.6 - 0.9;
	float desvio = 0.85 * sin(onda);
	float torce = 0.85 * cos(onda) * 4.6 / (fim - 2.1);
	float d = (a * r - desvio) / sqrt(1.0 + torce * torce);
	float meia = (0.42 + 0.08 * max(bem, mal)) * pow(clamp(1.0 - u * u, 0.0, 1.0), 0.75) * smoothstep(-0.05, 0.10, u);
	return vec3(d, meia, u);
}

void vertex() {
	lugar = VERTEX.xz;
	acabou_de_subir = 0.0;
	if (nasce < 100.0) {
		// CUSTOM0: o meio da pedra e, no y, o atraso dela. A argamassa não tem atraso: o disco dela cresce.
		float d = length(CUSTOM0.xz);
		if (CUSTOM0.y > 0.0 || solta) {
			float k = clamp((nasce - d - CUSTOM0.y * 0.9) / 1.2, 0.0, 1.0);
			float q = k - 1.0;
			float sobe = 1.0 + 2.7 * q * q * q + 1.7 * q * q;
			VERTEX = vec3(CUSTOM0.x, VERTEX.y, CUSTOM0.z) + vec3(VERTEX.x - CUSTOM0.x, 0.0, VERTEX.z - CUSTOM0.z) * (0.25 + 0.75 * k) + vec3(0.0, 0.34 * (sobe - 1.0), 0.0);
			acabou_de_subir = k * exp(-max(nasce - d - 1.2, 0.0) * 0.9);
		} else {
			float r = length(VERTEX.xz);
			VERTEX.xz *= min(1.0, max(nasce - 0.5, 0.0) / max(r, 0.001));
			VERTEX.y -= 0.12 * step(nasce, 1.7);
		}
	}
	if (solta) {
		vec2 pe = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xz;
		float livre = smoothstep(0.55, 0.75, textureLod(mascara, (pe - inicio_do_mapa) / tamanho_do_mapa, 0.0).r);
		VERTEX = mix(CUSTOM0.xyz - vec3(0.0, 0.3, 0.0), VERTEX, livre);
	}
}

void fragment() {
	vec4 t = texture(textura, UV);
	vec3 cor = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * mix(1.0, t.r * 1.32, COLOR.a);
	ROUGHNESS = 0.88;
	SPECULAR = 0.18;
	float r = length(lugar);
	// O tamanho do pixel no chão. A conta da faixa pula de uma pra outra na divisa dos seis setores, e o fwidth dela ali
	// riscava o piso (GPTÉCO, 27 dez): a suavização nunca passa daqui.
	float pixel = length(dFdx(lugar)) + length(dFdy(lugar));
	vec3 brilho = vec3(0.0);
	if (!solta && r > 2.0 && r < 8.4) {
		vec3 f = faixa(lugar, r);
		float fino = min(fwidth(f.x), pixel * 1.5) * 0.75 + 0.002;
		// Mais fina que o pixel ela some junto com a largura: a suavização sozinha seguia desenhando um fio depois da ponta.
		float dentro = (1.0 - smoothstep(-fino, fino, abs(f.x) - f.y)) * clamp(f.y / fino, 0.0, 1.0);
		if (dentro > 0.0) {
			// Onde o ouro acaba e o turquesa começa, de -1 a 1 na largura.
			float divisa = f.y * mix(0.0, -0.80, bem);
			float ouro = smoothstep(-fino, fino, f.x - divisa);
			// Pecinhas: fiadas ao longo da faixa, desencontradas de um lado e do outro.
			float lado = step(0.0, f.x);
			float ao_longo = r / 0.24 + lado * 0.5;
			vec2 peca = vec2(floor(ao_longo), lado);
			float s = acaso(peca + floor(atan(lugar.y, lugar.x) / SETOR + 0.5) * 17.0);
			float beirada = (0.5 - abs(fract(ao_longo) - 0.5)) * 0.24;
			float junta = 1.0 - smoothstep(0.006, 0.006 + fino, min(beirada, abs(f.x)));
			float contorno = smoothstep(f.y - 0.028 - fino, f.y - 0.028, abs(f.x));
			float grao = 0.70 + 0.42 * t.r;
			vec3 mosaico = mix(vec3(0.085, 0.330, 0.340), vec3(0.700, 0.430, 0.060), ouro) * (0.78 + 0.44 * s) * grao;
			float negra = smoothstep(0.08, 0.62, mal);
			mosaico = mix(mosaico, vec3(0.034, 0.024, 0.030) * (0.7 + 0.9 * s) * grao, negra);
			mosaico = mix(mosaico, vec3(0.045, 0.026, 0.014), max(junta * (1.0 - negra * 0.5), contorno) * 0.80);
			cor = mix(cor, mosaico, dentro);
			ROUGHNESS = mix(ROUGHNESS, mix(0.42, 0.34, negra), dentro);
			SPECULAR = mix(SPECULAR, 0.5, dentro);
			NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), dentro));
			brilho = vec3(1.0, 0.55, 0.10) * ouro * (1.0 - junta) * (1.0 - contorno) * smoothstep(0.25, 1.0, bem) * mix(0.16, 0.34, noite) * (0.8 + 0.4 * s);
			// O fio de brasa corre pelo meio e respira.
			float fio = exp(-pow(max(abs(f.x) - 0.018, 0.0) / 0.030, 2.0)) + 0.22 * exp(-abs(f.x) / 0.11);
			brilho += vec3(1.0, 0.20, 0.025) * fio * smoothstep(0.35, 0.95, mal) * (0.75 + 0.25 * sin(TIME * 1.3 - r * 1.8)) * mix(1.5, 1.1, noite);
			brilho *= dentro;
		}
	}
	if (puxar_forca > 0.0) {
		float na_beira = smoothstep(length(puxar) - 0.65, length(puxar) - 0.25, r);
		float perto = length(lugar - puxar) / 2.2;
		brilho += (vec3(0.50, 0.31, 0.07) + cor * vec3(1.4, 1.0, 0.45)) * puxar_forca * na_beira * exp(-perto * perto);
	}
	ALBEDO = cor;
	EMISSION = brilho + cor * vec3(1.0, 0.72, 0.34) * acabou_de_subir * 0.9;
	if (noite > 0.0) {
		float a = mod(atan(lugar.y, lugar.x) - SETOR * 0.5, SETOR) - SETOR * 0.5;
		// Cada braseiro fica a 30°, 90°, 150°... do eixo: o chão se dobra em seis e a conta é uma só.
		float d = length(vec2(cos(a), sin(a)) * length(lugar) - vec2(raio_dos_braseiros, 0.0));
		EMISSION += cor * vec3(1.0, 0.52, 0.20) * noite * 1.5 * pow(clamp(1.0 - d / 3.4, 0.0, 1.0), 2.0);
	}
}
