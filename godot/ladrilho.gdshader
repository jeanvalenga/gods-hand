shader_type spatial;
render_mode cull_disabled;
// Estrada de ladrilho com a pedra da praça (ideia 25, rodada 5): o desenho sai de ferramentas/ladrilho e segue a
// coordenada do mundo, então rua com rua, curva e junção casam sem emenda. Mesma conta de cor do praca.gdshader.
#include "res://ladrilho_cor.gdshaderinc"
#include "res://puxar_cor.gdshaderinc"
uniform sampler2D pedras : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo : filter_linear_mipmap_anisotropic, repeat_enable;
// Escurece o trecho em obra.
uniform vec4 tinta : source_color = vec4(1.0);
varying vec3 mundo;
varying vec3 cima;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cima = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec2 uv = mundo.xz / LADO;
	vec2 cai = inclinacao(texture(relevo, uv).rg);
	ALBEDO = cor_da_pedra(texture(pedras, uv).rgb, mundo.xz) * tinta.rgb;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(cima) + vec3(cai.x, 0.0, cai.y), 0.0)).xyz);
	EMISSION = brilho_de_puxar(ALBEDO, mundo.xz);
	ROUGHNESS = 0.88;
	SPECULAR = 0.18;
}
