shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Disco no chão, virado para a câmera: cor suave, borda clara, contorno escuro e a forma do ofício. As cinco
// formas se distinguem sem depender da cor. De longe ele cresce um pouco para continuar legível.
uniform vec3 cor_agricultor : source_color;
uniform vec3 cor_lenhador : source_color;
uniform vec3 cor_construtor : source_color;
uniform vec3 cor_reprodutor : source_color;
uniform vec3 cor_pedreiro : source_color;
uniform float forca = 1.0;
const float RAIO = 0.78;
const float CRESCE_DESDE = 34.0;
const float CRESCE_ATE = 2.4;
// Puxa o disco para perto da câmera sem mudar o lugar na tela: encosta e grama não o cortam.
const float FOLGA = 0.35;
varying vec2 lugar;
varying float oficio;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 direita = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 frente = cross(vec3(0.0, 1.0, 0.0), direita);
	float raio = RAIO * clamp(distance(CAMERA_POSITION_WORLD, centro) / CRESCE_DESDE, 1.0, CRESCE_ATE);
	lugar = VERTEX.xy;
	oficio = INSTANCE_CUSTOM.x;
	vec3 mundo = centro + (direita * lugar.x + frente * lugar.y) * raio + vec3(0.0, 0.05, 0.0);
	vec3 vista = (VIEW_MATRIX * vec4(mundo, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(vista * (1.0 - FOLGA / length(vista)), 1.0);
}

float triangulo(vec2 p, float r) {
	const float k = 1.7320508;
	p.x = abs(p.x) - r;
	p.y = p.y + r / k;
	if (p.x + k * p.y > 0.0) { p = vec2(p.x - k * p.y, -k * p.x - p.y) * 0.5; }
	p.x -= clamp(p.x, -2.0 * r, 0.0);
	return -length(p) * sign(p.y);
}

// Em pé, com uma ponta virada para a câmera; r é a distância do meio até o lado.
float hexagono(vec2 p, float r) {
	p = abs(p);
	return max(p.x, p.x * 0.5 + p.y * 0.8660254) - r;
}

float ponto2(vec2 v) { return dot(v, v); }

float coracao(vec2 p) {
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) { return length(p - vec2(0.25, 0.75)) - 0.35355339; }
	return sqrt(min(ponto2(p - vec2(0.0, 1.0)), ponto2(p - 0.5 * max(p.x + p.y, 0.0)))) * sign(p.x - p.y);
}

void fragment() {
	// Distância até a borda da forma, negativa por dentro.
	float d;
	vec3 cor;
	if (oficio < 1.5) {
		d = length(lugar) - 0.74;
		cor = cor_agricultor;
	} else if (oficio < 2.5) {
		d = triangulo(lugar + vec2(0.0, 0.12), 0.76) - 0.06;
		cor = cor_lenhador;
	} else if (oficio > 4.5) {
		d = hexagono(lugar, 0.68) - 0.04;
		cor = cor_pedreiro;
	} else if (oficio > 3.5) {
		// Coração com o bico virado para a câmera.
		d = coracao(vec2(lugar.x, lugar.y) / 1.5 + vec2(0.0, 0.52)) * 1.5;
		cor = cor_reprodutor;
	} else {
		vec2 q = abs(lugar) - vec2(0.60);
		d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.05;
		cor = cor_construtor;
	}
	float fino = max(fwidth(d), 0.004);
	float dentro = 1.0 - smoothstep(-fino, fino, d);
	float borda = dentro * smoothstep(-0.13 - fino, -0.13 + fino, d);
	float contorno = (1.0 - dentro) * (1.0 - smoothstep(0.05, 0.16, d));
	float miolo = dentro * mix(0.30, 0.72, smoothstep(-0.6, -0.1, d));
	vec3 clara = mix(cor, vec3(1.0), 0.72);
	ALBEDO = mix(mix(cor, clara, borda), vec3(0.02, 0.03, 0.05), contorno);
	ALPHA = max(max(miolo, borda * 0.95), contorno * 0.42) * forca;
}
