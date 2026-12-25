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
varying float chama;

void vertex() {
	chama = COLOR.a;
}

void fragment() {
	vec4 t = texture(textura, UV);
	// O max evita cor negativa: na beirada do triângulo a interpolação passa do limite, pow dá inválido e sai preto.
	vec3 cor = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.35)) * t.rgb * 1.25;
	cor = mix(cor, vec3(dot(cor, vec3(0.3, 0.59, 0.11))) * vec3(1.0, 0.93, 0.84), apagado * 0.75);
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
	ROUGHNESS = aspereza;
	SPECULAR = brilho;
	METALLIC = metal;
	EMISSION = cor * vec3(1.0, 0.94, 0.84) * rebatida * (1.0 - noite) + cor * vec3(1.0, 0.62, 0.26) * chama * noite * noturno;
}
