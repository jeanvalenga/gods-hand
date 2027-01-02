// O ambiente do jogo passa tudo pela curva de filme (avora.gd, TONE_MAPPER_FILMIC), que lava as cores acesas. Devolve a cor que, depois dela,
// aparece na tela como foi pintada. `cor` é linear, de 0 a 1. Mudou a exposição em avora.gd: mudar aqui (gravidade_test confere).
const float EXPOSICAO = 0.76;

vec3 tinta_exata(vec3 cor) {
	const float FILME_A = 0.88;
	const float FILME_B = 0.60;
	const float FILME_C = 0.10;
	const float FILME_D = 0.20;
	const float FILME_E = 0.01;
	const float FILME_F = 0.30;
	const float BRANCO = (FILME_A + FILME_C * FILME_B + FILME_D * FILME_E) / (FILME_A + FILME_B + FILME_D * FILME_F) - FILME_E / FILME_F;
	vec3 k = min(cor, vec3(0.98)) * BRANCO + FILME_E / FILME_F;
	vec3 b = FILME_B * (FILME_C - k);
	vec3 a = FILME_A * (1.0 - k);
	return (-b + sqrt(max(vec3(0.0), b * b - 4.0 * a * FILME_D * (FILME_E - k * FILME_F)))) / (2.0 * a) / EXPOSICAO;
}
