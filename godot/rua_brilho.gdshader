shader_type spatial;
// O brilho de puxar estrada na rua de terra, que usa o material comum do Godot: vai numa camada por cima dela, só enquanto
// acesa. A de ladrilho acende no próprio shader. `fog_disabled`: somando, a névoa clareava a rua inteira (Jean, 28 dez).
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://puxar_cor.gdshaderinc"
uniform sampler2D terra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 escala = vec2(1.0);
varying vec2 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	UV *= escala;
}

void fragment() {
	// A terra é mais clara que a pedra; pela metade, o dourado fica igual ao do ladrilho.
	ALBEDO = brilho_de_puxar(texture(terra, UV).rgb * 0.5, lugar) * 0.8;
}
