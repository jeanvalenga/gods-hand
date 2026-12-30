#include "chao_cor.gdshaderinc"
#include "aureola.gdshaderinc"
#include "influencia.gdshaderinc"

// Um mesmo canteiro de tufos serve para a ilha inteira: a altura, a pintura e a máscara do lugar vêm de
// texturas. Aplainar o chão ou construir só muda um pedaço da textura, sem refazer malha.
uniform sampler2D alturas : filter_linear, repeat_disable;
uniform sampler2D pintura_da_ilha : filter_linear, repeat_disable;
// Branco onde a grama pode nascer.
uniform sampler2D mascara : filter_linear, repeat_disable;
uniform vec2 inicio_do_mapa;
uniform float tamanho_do_mapa = 460.0;
uniform float some_em = 80.0;
#ifdef PLANTA
// Plantas do GPTÉCO (planta.gdshader): a textura já traz a cor. Flores e moitas nascem em grupos, cada uma no seu.
uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_disable;
uniform float moita = 0.0;
// As cores das flores que a chuva planta (milagres.CORES_FLOR): o número dela, a partir de 1, vem no z de cada cópia.
uniform vec3 cores[5];
#endif
// A prévia da praça na mão (semente.gd): centro x, centro z e raio. A grama some debaixo dela e volta quando ela anda.
uniform vec3 previa = vec3(0.0);
varying vec3 tom;
varying vec3 normal_da_vista;
varying vec3 luz;

void vertex() {
	vec2 lugar = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
	vec2 uv = (lugar - inicio_do_mapa) / tamanho_do_mapa;
	float passo = 1.64 / tamanho_do_mapa;
	float y = textureLod(alturas, uv, 0.0).r;
	float dx = textureLod(alturas, uv + vec2(passo, 0.0), 0.0).r - y;
	float dz = textureLod(alturas, uv + vec2(0.0, passo), 0.0).r - y;
	float inclinado = length(vec2(dx, dz)) / 1.64;
	vec4 m = textureLod(detalhe, lugar * 0.067 + 0.37, 3.0);
	float grande = textureLod(detalhe, lugar * 0.0113, 2.0).g;
	vec3 pintada = pow(textureLod(pintura_da_ilha, uv, 0.0).rgb, vec3(2.2));
	float marrom = clamp((pintada.r - pintada.g * 1.12) * 9.0, 0.0, 1.0);
	// Falhas naturais: a densidade segue as manchas do chão. Flores e moitas nascem em grupos.
	// Valor negativo é o que a chuva plantou: só respeita as construções.
	float cabe = INSTANCE_CUSTOM.x;
#ifdef PLANTA
	float denso = smoothstep(0.60, 0.72, textureLod(detalhe, lugar * mix(0.031, 0.019, moita) + 0.7, 2.0).g);
#else
	float denso = smoothstep(0.18, 0.62, m.g);
#endif
	float natural = step(cabe, denso) * step(2.3, y) * step(inclinado, 0.62) * step(marrom, 0.55) * step(y, 24.0);
	float vivo = max(natural, step(cabe, -0.5)) * step(0.6, textureLod(mascara, uv, 0.0).r);
	vivo *= step(previa.z, distance(lugar, previa.xy) + 0.001);
	float longe = distance(CAMERA_POSITION_WORLD, vec3(lugar.x, y, lugar.y));
	float tamanho = vivo * (1.0 - smoothstep(some_em * 0.62, some_em, longe)) * mix(0.72, 1.22, m.r);
#ifdef PLANTA
	float ponta = clamp(VERTEX.y / 0.7, 0.0, 1.0);
#else
	float ponta = UV.y;
#endif
	vec3 p = mat3(MODEL_MATRIX) * VERTEX * tamanho;
	float vento = sin(TIME * 1.7 + lugar.x * 0.23 + lugar.y * 0.17) + 0.5 * sin(TIME * 3.9 + lugar.x * 0.9);
	p.xz += vec2(0.8, 0.45) * vento * 0.055 * ponta * ponta * tamanho;
	vec3 mundo = vec3(lugar.x, y - 0.03, lugar.y) + p;
	mundo.y += dot(p.xz, vec2(dx, dz)) / 1.64;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(mundo, 1.0)).xyz;
	// Normal do chão: a luz da grama fica igual à do terreno, sem lâmina preta.
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * normalize(vec3(-dx, 1.64, -dz)));
	normal_da_vista = (VIEW_MATRIX * vec4(normalize(vec3(-dx, 1.64, -dz)), 0.0)).xyz;
	luz = aureola.w > 0.0 ? luz_da_aureola(lugar) * mix(0.55, 1.0, ponta) : vec3(0.0);
	luz += area_liga > 0.0 ? luz_da_area(lugar) * mix(0.55, 1.0, ponta) : vec3(0.0);
#ifdef PLANTA
	tom = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * mix(0.85, 1.1, INSTANCE_CUSTOM.y);
	// Só a pétala pega a cor da flor da chuva: na malha ela é a parte branca.
	if (INSTANCE_CUSTOM.z > 0.5 && min(COLOR.r, COLOR.b) > 0.95) {
		tom *= pow(cores[int(INSTANCE_CUSTOM.z) - 1], vec3(1.5));
	}
#else
	vec3 chao = cor_da_grama(lugar, secura(pintada), grande, m.g);
	tom = chao * mix(vec3(0.72), vec3(1.5), ponta) * mix(0.85, 1.2, INSTANCE_CUSTOM.y);
#endif
}

void fragment() {
#ifdef PLANTA
	vec4 t = texture(textura, UV);
	ALBEDO = tom * t.rgb;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
#else
	ALBEDO = tom;
#endif
	NORMAL = normalize(normal_da_vista);
	ROUGHNESS = 0.95;
	SPECULAR = 0.05;
	EMISSION = luz;
}
