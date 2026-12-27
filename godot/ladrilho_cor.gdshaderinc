// Metros de um ladrilho (ferramentas/ladrilho/gerar.py, LADO).
const float LADO = 8.0;
// O grão da pedra da árvore, o mesmo do calçamento da praça.
uniform sampler2D grao : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

vec3 cor_da_pedra(vec3 cor, vec2 onde) {
	// As cores do calçamento passam por pow 2,2 a partir do valor da tela; aqui a textura já chega linear.
	return pow(cor, vec3(2.2)) * texture(grao, onde * 0.42).r * 1.32;
}

vec2 inclinacao(vec2 rg) {
	return (rg * 2.0 - 1.0) * 1.6;
}
