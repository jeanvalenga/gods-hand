shader_type spatial;
// 2.2.5 · Prédio em obra visto do chão até a altura do andamento.
// Copia o básico do StandardMaterial3D dos modelos (cor, textura, cor do vértice,
// aspereza e especular). Um material por material original, compartilhado entre
// as obras; a altura de corte vem de cada instância.
render_mode cull_disabled;

uniform vec4 cor : source_color = vec4(1.0);
uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool cor_do_vertice = false;
uniform float aspereza : hint_range(0.0, 1.0) = 0.85;
uniform float especular : hint_range(0.0, 1.0) = 0.5;
uniform vec2 escala_uv = vec2(1.0);
uniform vec2 deslocamento_uv = vec2(0.0);
// Altura do corte no mundo. Sem valor, mostra tudo.
instance uniform float corte = 100000.0;

varying float altura;

void vertex() {
	altura = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	UV = UV * escala_uv + deslocamento_uv;
}

void fragment() {
	// Cor sem opacidade: o fogo do prédio, que só acende com a obra pronta.
	if (altura > corte || cor.a < 0.01) {
		discard;
	}
	vec4 base = cor * texture(textura, UV);
	if (cor_do_vertice) {
		base *= COLOR;
	}
	ALBEDO = base.rgb;
	ROUGHNESS = aspereza;
	SPECULAR = especular;
}
