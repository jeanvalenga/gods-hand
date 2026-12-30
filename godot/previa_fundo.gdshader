shader_type spatial;
// Só a profundidade da prévia (previa_melhoria.gd), um fio atrás do desenho: não pinta nada.
render_mode unshaded, depth_draw_always, cull_back, fog_disabled, shadows_disabled;

void vertex() {
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	p.xyz *= 1.0008;
	POSITION = PROJECTION_MATRIX * p;
}

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
