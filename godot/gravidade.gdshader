shader_type spatial;
// A esfera da Gravidade (gravidade_visual.gd), com a arte do GPTÉCO: um quadro só, sempre de frente pra câmera. De dentro pra fora:
// o núcleo escuro com a beira clara, o ramo que cresce pelos dois lados e se fecha no alto, o halo e as lascas da casca no fim.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://tinta_exata.gdshaderinc"

// Medidas em metros: meio lado do quadro, núcleo, e o ramo, que é um aro deitado com a mesma abertura em qualquer câmera.
const float QUADRO = 1.7;
const float NUCLEO = 0.62;
const float RAMO = 1.0;
const float DEITADO = 0.70;
// Quanto o quadro vem na direção da câmera, pra palma e os dedos não cortarem a esfera.
const float FRENTE = 0.8;

// A parte do aro que está acesa: 0 vazia, 1 fechada.
uniform float cheio = 0.0;
// 0 casca inteira, 1 sumiu.
uniform float abre = 0.0;
// A luz do ramo, que se apaga no fim.
uniform float luz = 1.0;
uniform float halo = 1.0;
uniform float balanco = 0.0;
uniform vec3 cor_nucleo : source_color = vec3(0.09, 0.055, 0.14);
uniform vec3 cor_ramo : source_color = vec3(0.718, 0.604, 1.0);
uniform vec3 cor_beira : source_color = vec3(1.0, 0.941, 0.859);
varying vec2 q;

void vertex() {
	float escala = length(MODEL_MATRIX[0].xyz);
	q = (UV * 2.0 - 1.0) * vec2(QUADRO, -QUADRO);
	vec3 p = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz + vec3(q * escala, 0.0);
	p *= 1.0 - min(0.5, FRENTE * escala / length(p));
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
}

void por_cima(inout vec4 tela, vec3 cor, float a) {
	float fica = a + tela.a * (1.0 - a);
	tela.rgb = mix(tela.rgb, cor, a / max(fica, 0.0001));
	tela.a = fica;
}

mat2 girar(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

// Uma folha de ponta a ponta em x (0 a 1). Negativo dentro dela, na unidade de y.
float folha(float x, float y, float largura) {
	return abs(y) - largura * sin(PI * pow(clamp(x, 0.0, 1.0), 0.75)) + 10.0 * max(0.0, abs(x - 0.5) - 0.5);
}

// As fendas da casca: folhas curvas que se alargam, cada uma na sua hora. 0 é buraco.
float fendas(vec2 p, float px) {
	p = girar(-0.62) * p / NUCLEO;
	float fica = 1.0;
	for (int i = 0; i < 5; i++) {
		float n = float(i);
		float a = smoothstep(0.1 * mod(n * 2.0, 5.0), 1.0, abre);
		float x = (p.x + 0.95 - 0.16 * mod(n, 2.0)) / 1.85;
		float y = p.y - (-0.78 + 0.39 * n) - 0.20 * (p.x * p.x - 0.4);
		fica = min(fica, smoothstep(-px, px, folha(x, y, 0.20 * a) + 2.0 * px * (1.0 - min(1.0, a * 10.0))));
	}
	return fica;
}

void fragment() {
	vec4 tela = vec4(cor_ramo, 0.0);
	float r = length(q);
	float px = max(length(vec2(dFdx(q.x), dFdy(q.x))), 0.0001);

	// Halo, só por fora do núcleo: pelas fendas se vê o chão.
	float fora = max(0.0, r - NUCLEO);
	por_cima(tela, cor_ramo, 0.42 * halo * luz * exp(-fora * fora / 0.09) * smoothstep(NUCLEO - 0.08, NUCLEO + 0.02, r) * (1.0 - 0.6 * abre));

	// Núcleo.
	float casca = 1.0 - pow(abre, 1.6);
	if (r < NUCLEO + 0.1 && casca > 0.0) {
		vec2 n = q / NUCLEO;
		float rn = length(n);
		vec3 cor = mix(cor_nucleo, cor_ramo, 0.30 * exp(-dot(n - vec2(0.26, 0.30), n - vec2(0.26, 0.30)) * 7.0));
		// A luz que volta do ramo, por baixo.
		cor = mix(cor, cor_ramo * 0.55, smoothstep(0.62, 1.0, rn) * (1.0 - smoothstep(-0.9, 0.5, n.y)) * 0.8);
		// O brilho no alto, à esquerda.
		cor = mix(cor, cor_beira, 0.8 * smoothstep(0.80, 0.93, rn) * smoothstep(0.72, 0.98, dot(n / max(rn, 0.001), vec2(-0.707, 0.707))));
		float meia = max(0.018, px * 0.8);
		cor = mix(cor, cor_beira, 1.0 - smoothstep(meia, meia + px * 1.5, abs(r - NUCLEO + meia)));
		float a = (1.0 - smoothstep(NUCLEO - px, NUCLEO + px, r)) * casca;
		if (abre > 0.0) {
			a *= fendas(q, px / NUCLEO * 1.5);
		}
		por_cima(tela, cor, a);
	}

	// Ramo. No plano do aro: 0 embaixo, e cresce igual pros dois lados.
	vec2 e = girar(-0.33 - balanco) * q;
	vec2 u = vec2(e.x, e.y / DEITADO);
	float ru = max(length(u), 0.001);
	float d = (ru - RAMO) / length(vec2(u.x, u.y / DEITADO) / ru);
	float ang = abs(atan(u.x, -u.y));
	float ate = cheio * PI;
	if (cheio > 0.001) {
		float passo_do_arco = length(vec2(u.y / ru, u.x / ru * DEITADO)) * RAMO;
		float s = (ate - ang) * passo_do_arco;
		float tem = smoothstep(-px, px, s);
		float fio = max(0.026, px * 0.9);
		float brilho = exp(-d * d / 0.008) * smoothstep(-0.10, 0.06, s);
		por_cima(tela, cor_ramo * 0.72, 0.75 * brilho * luz);
		// De dia, a sombra dos lados segura o traço em cima da palma e da pedra clara.
		por_cima(tela, mix(cor_nucleo, cor_ramo, 0.35), 0.5 * (1.0 - smoothstep(fio + px * 0.5, fio * 1.9 + px, abs(d))) * tem * luz);
		por_cima(tela, mix(cor_ramo, vec3(1.0), 0.45), (1.0 - smoothstep(fio - px * 0.5, fio + px, abs(d))) * tem * luz);
		// A folha na ponta, deitada sobre o arco: cheias, as duas se tocam no alto.
		float comprida = min(0.36, ate * passo_do_arco);
		float borda = folha(s / comprida, d, 0.088 * comprida / 0.36);
		float pa = 1.0 - smoothstep(-px, px, borda);
		por_cima(tela, mix(cor_nucleo, cor_ramo, 0.35), 0.5 * (1.0 - smoothstep(0.0, 0.03 + px, borda)) * luz);
		por_cima(tela, mix(cor_ramo, cor_beira, 0.62), pa * luz);
		por_cima(tela, cor_ramo * 0.85, pa * luz * 0.6 * (1.0 - smoothstep(0.004, 0.004 + px * 1.5, abs(d))));
	}

	// Lascas: folhinhas que se soltam da casca.
	if (abre > 0.0) {
		for (int i = 0; i < 6; i++) {
			float n = float(i);
			float t = clamp((abre - 0.08 * n) / 0.6, 0.0, 1.0);
			float para = 0.35 + 0.47 * n;
			vec2 p = girar(-para - 0.5 * t) * q - vec2(NUCLEO * 0.9 + (0.45 + 0.08 * mod(n, 3.0)) * t, 0.0);
			p = girar(0.9 + n + 1.1 * t) * p;
			float tam = 0.17 - 0.02 * mod(n, 4.0);
			float pa = 1.0 - smoothstep(-px, px, folha(p.x / tam + 0.5, p.y, tam * 0.27));
			por_cima(tela, mix(cor_ramo, cor_beira, 0.5), pa * smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.65, 1.0, t)) * luz);
		}
	}
	ALBEDO = tinta_exata(tela.rgb);
	ALPHA = tela.a;
}
