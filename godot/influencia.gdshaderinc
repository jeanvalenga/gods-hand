// A borda da área de influência (alcance.gd), somada no próprio chão e na grama, como a auréola de plantar. A distância até a
// borda vem de imagens de baixa resolução, refeitas só quando uma construção entra ou sai.
uniform sampler2D area_antes : filter_linear, repeat_disable;
uniform sampler2D area_agora : filter_linear, repeat_disable;
// Como ficaria sem o prédio debaixo do martelo, ou com as construções soltas que o prédio na mão religa.
uniform sampler2D area_sem : filter_linear, repeat_disable;
// Canto e tamanho do mapa, e o quanto a borda já andou de `antes` pra `agora`.
uniform vec4 area_mapa = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 area_cor = vec3(1.0, 0.8, 0.4);
// 0 antes de a cidade existir; 1 daí em diante.
uniform float area_liga = 0.0;
// A força do fio que fica sempre à vista, longe da mão.
uniform float area_fio = 0.0;
// Força na volta inteira, da parte que se perderia e a largura do fio (cresce com a câmera longe).
uniform vec3 area_forcas = vec3(0.0, 0.0, 1.0);
// Só um pedaço dela: centro x, centro z, raio e força. Em volta da mão e em volta de quem acabou de ficar pronto.
uniform vec4 area_perto = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 area_onda = vec4(0.0, 0.0, 1.0, 0.0);
// O prédio na mão: centro x, centro z, raio e força da prévia. E o quanto as soltas que ele religa já apareceram.
uniform vec4 area_novo = vec4(0.0, 0.0, 1.0, 0.0);
uniform float area_religa = 0.0;

float pedaco_da_area(vec2 p, vec4 onde) {
	return onde.w * (1.0 - smoothstep(onde.z * 0.4, onde.z, distance(p, onde.xy)));
}

vec3 fio_da_area(vec2 p, float d, vec3 cor) {
	d /= area_forcas.z;
	if (abs(d) > 9.0) {
		return vec3(0.0);
	}
	float onda = 0.5 + 0.5 * sin(p.x * 0.21 - TIME * 0.7) * sin(p.y * 0.17 + TIME * 0.45);
	float fio = exp(-d * d / 0.1764);
	float brilho = exp(-abs(d) / (d > 0.0 ? 0.7 : 2.0)) * (0.5 + 0.5 * onda);
	return cor * (fio * 0.8 + brilho * 0.5) + vec3(0.25) * fio * cor;
}

// O território que o prédio na mão traria: a mesma luz da borda, mais transparente, só onde a área ainda não chega.
vec3 luz_do_ganho(vec2 p, vec2 uv, float d) {
	float dele = distance(p, area_novo.xy) - area_novo.z;
	float base = area_religa > 0.0 ? mix(d, textureLod(area_sem, uv, 0.0).r, area_religa) : d;
	float novo = min(dele, base);
	// O canto cheio entre dois círculos, como em influencia.gd (CANTO = 10); o lado da borda sai da própria imagem.
	if (abs(novo) < 10.0 && abs(dele - base) < 20.0) {
		vec2 ponto = vec2(1.0 / 128.0, 0.0);
		vec2 sobe = area_religa > 0.5
			? vec2(textureLod(area_sem, uv + ponto.xy, 0.0).r - textureLod(area_sem, uv - ponto.xy, 0.0).r, textureLod(area_sem, uv + ponto.yx, 0.0).r - textureLod(area_sem, uv - ponto.yx, 0.0).r)
			: vec2(textureLod(area_agora, uv + ponto.xy, 0.0).r - textureLod(area_agora, uv - ponto.xy, 0.0).r, textureLod(area_agora, uv + ponto.yx, 0.0).r - textureLod(area_agora, uv - ponto.yx, 0.0).r);
		float k = 10.0 * clamp(1.0 - dot(normalize(p - area_novo.xy + vec2(1e-4)), normalize(sobe + vec2(1e-4))), 0.0, 1.0);
		float h = k - abs(dele - base);
		if (h > 0.0) {
			novo -= h * h / (4.0 * k);
		}
	}
	float fora = smoothstep(0.0, 1.2, d);
	return (fio_da_area(p, novo, area_cor) * 0.55 + area_cor * 0.2 * (1.0 - smoothstep(-0.6, 0.6, novo))) * fora;
}

vec3 luz_da_area(vec2 p) {
	vec2 uv = (p - area_mapa.xy) / area_mapa.z;
	float agora = textureLod(area_agora, uv, 0.0).r;
	float d = area_mapa.w < 1.0 ? mix(textureLod(area_antes, uv, 0.0).r, agora, area_mapa.w) : agora;
	vec3 luz = vec3(0.0);
	// Quase todo o chão está longe da borda e sai daqui sem fazer conta.
	if (abs(d) < 9.0 * area_forcas.z) {
		float forca = max(area_forcas.x, max(pedaco_da_area(p, area_perto), pedaco_da_area(p, area_onda)));
		float fino = d / area_forcas.z;
		luz = fio_da_area(p, d, area_cor) * forca + area_cor * exp(-fino * fino / 0.1764) * 1.05 * area_fio * (1.0 - forca);
	}
	if (area_forcas.y > 0.0) {
		float sem = textureLod(area_sem, uv, 0.0).r;
		float some = (1.0 - smoothstep(-0.6, 0.6, d)) * smoothstep(-0.6, 0.6, sem);
		vec3 vermelho = vec3(1.0, 0.13, 0.07);
		luz = mix(luz, fio_da_area(p, d, vermelho) + vermelho * 0.20, some * area_forcas.y);
		// E por onde a borda passaria.
		luz += fio_da_area(p, sem, area_cor) * 0.5 * area_forcas.y * smoothstep(0.3, 1.2, sem - agora);
	}
	if (area_novo.w > 0.0) {
		luz += luz_do_ganho(p, uv, d) * area_novo.w;
	}
	return luz;
}
