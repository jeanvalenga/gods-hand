shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pano : source_color, filter_linear_mipmap, repeat_disable;
void vertex() {
	VERTEX.z += 0.05 * UV.x * UV.x * sin(TIME * 3.0 - UV.x * 5.0);
}
void fragment() {
	ALBEDO = texture(pano, UV).rgb;
	ROUGHNESS = 0.95;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
