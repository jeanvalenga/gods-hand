shader_type spatial;
// O contorno das melhorias (contorno.gd): a casca do prédio, engrossada uns pontos de tela e vista só por trás. A largura é
// em pontos de uma tela de 1080 linhas, igual de perto e de longe.
render_mode unshaded, cull_front, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(0.259, 0.878, 0.769);
uniform float luz = 1.0;
// Largura em pontos e opacidade: x suave, y debaixo da mão. São duas passadas, o fio e o halo em volta dele.
uniform vec2 largura = vec2(3.2, 4.6);
uniform vec2 cobre = vec2(0.9, 1.0);
const float RECUO = 0.35;
varying float forca;

void vertex() {
	forca = INSTANCE_CUSTOM.x;
	vec4 olho = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// Um palmo mais longe da câmera, no mesmo lugar da tela: janela, moldura e viga ficam na frente dela e não pintam a parede.
	olho.xyz *= 1.0 + RECUO / length(olho.xyz);
	vec4 p = PROJECTION_MATRIX * olho;
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec2 lado = (PROJECTION_MATRIX * vec4(n, 0.0)).xy;
	lado.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	lado = normalize(lado + vec2(0.00001));
	lado.x *= VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	p.xy += lado * mix(largura.x, largura.y, forca) / 540.0 * p.w;
	POSITION = p;
}

void fragment() {
	ALBEDO = cor * mix(1.0, 1.15, forca);
	ALPHA = mix(cobre.x, cobre.y, forca) * luz;
}
