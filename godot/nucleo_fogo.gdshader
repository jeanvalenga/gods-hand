shader_type spatial;
render_mode unshaded, shadows_disabled;

// Correntes quentes sob a superfície. A posição local evita uma costura nos polos.
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 p = local * 10.0;
	p.y -= TIME * 4.0;
	float onda = sin(p.x + sin(p.y + p.z)) + sin(p.y * 1.7 + cos(p.z - p.x));
	float borda = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float calor = smoothstep(0.12, 1.08, borda + 0.23 * onda);
	ALBEDO = mix(vec3(1.0, 0.16, 0.012), vec3(1.0, 0.97, 0.54), calor);
	EMISSION = vec3(0.48, 0.11, 0.01) * calor;
}
