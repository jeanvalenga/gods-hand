shader_type spatial;
// A névoa do milagre da cura (cura.gd), rente ao chão e seguindo o relevo. Uma malha só, em três camadas (UV2.x): 0 é o aro e
// um véu na grama, 1 e 2 são as faixas de névoa; na de cima correm o fio de luz e as faíscas. UV vai de -1 a 1 na área.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D nevoa : repeat_enable, filter_linear_mipmap;
uniform vec3 cor_nevoa : source_color = vec3(0.149, 0.792, 0.596);
uniform vec3 cor_fio : source_color = vec3(0.933, 1.0, 0.733);
// Segundos desde que nasceu: 0 a 1 brota, 1 a 9 cheia, 9 a 10 some. Parado com o jogo em pausa.
uniform float idade = 5.0;
uniform float brilho = 1.0;

float risco(float d, float largo) {
	float fino = max(largo, fwidth(d) * 1.5);
	return 1.0 - smoothstep(0.0, fino, abs(d));
}

void fragment() {
	float r = length(UV);
	float a = atan(UV.y, UV.x);
	float some = 1.0 - smoothstep(9.0, 10.0, idade);
	// A névoa se espalha do centro; o aro já nasce inteiro.
	float ate = mix(0.18, 1.0, smoothstep(0.0, 1.0, idade));
	float dentro = 1.0 - smoothstep(ate * 0.72, ate * 0.97, r);
	vec2 q = UV * 1.35 + UV2.x * vec2(0.37, 0.61);
	q += 0.10 * vec2(sin(q.y * 3.1 + idade * 0.55), cos(q.x * 2.6 - idade * 0.45));
	float faixa = texture(nevoa, q + vec2(idade * 0.045, 0.0)).a;
	vec4 outra = texture(nevoa, q.yx * 0.8 - vec2(idade * 0.03, 0.2));
	float densa = smoothstep(0.12, 0.72, faixa * 0.75 + outra.a * 0.55);
	vec3 cor = cor_nevoa * mix(0.75, 1.2, outra.r);
	float alfa;
	if (UV2.x < 0.5) {
		alfa = (0.16 + 0.22 * densa) * dentro;
		float giro = sin(a * 2.0 - idade * 0.7);
		float aro = risco(r - 0.965 - 0.008 * sin(a * 3.0 + idade * 0.6), 0.013) * mix(0.35, 1.0, 0.5 + 0.5 * giro);
		aro += risco(r - 0.925 - 0.012 * sin(a * 2.0 - idade * 0.4), 0.008) * mix(0.0, 0.6, 0.5 - 0.5 * giro);
		aro *= smoothstep(0.0, 0.15, idade);
		cor = mix(cor, cor_fio, clamp(aro, 0.0, 1.0));
		alfa = max(alfa, min(aro, 1.0) * 0.9);
	} else {
		alfa = densa * mix(0.42, 0.30, UV2.x - 1.0) * dentro;
		if (UV2.x > 1.5) {
			float onda = ate * (0.66 + 0.045 * sin(a * 3.0 + idade * 0.5) + 0.025 * sin(a * 5.0 - idade * 0.8));
			float fio = risco(r - onda, 0.014) * mix(0.15, 0.85, 0.5 + 0.5 * sin(a - idade * 1.1));
			fio += (1.0 - smoothstep(0.0, 0.09, abs(r - onda))) * 0.16;
			// Faíscas: uma por casa de uma grade, acendendo cada uma na sua hora.
			vec2 g = UV * 9.0;
			vec2 casa = floor(g);
			vec2 sorte = fract(sin(vec2(dot(casa, vec2(127.1, 311.7)), dot(casa, vec2(269.5, 183.3)))) * 43758.5);
			float pisca = pow(max(0.0, sin(idade * 1.6 + sorte.x * 6.283)), 6.0);
			fio += (1.0 - smoothstep(0.02, 0.10, length(fract(g) - 0.25 - sorte * 0.5))) * pisca * step(0.5, sorte.y) * dentro;
			cor = mix(cor, cor_fio, clamp(fio * 1.4, 0.0, 1.0));
			alfa = max(alfa, min(fio, 1.0));
		}
	}
	ALBEDO = cor * brilho;
	ALPHA = clamp(alfa * some, 0.0, 1.0);
}
