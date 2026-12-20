shader_type spatial;

// Cada linha contém uma pose do modelo original. Três texels por osso (matriz 3x4).
uniform sampler2D poses : filter_nearest, repeat_disable;
uniform sampler2D paleta : source_color, filter_nearest, repeat_disable;
varying vec3 tinta;
varying float aspereza;

mat4 osso(int i, int quadro) {
	int x = 3 * i;
	return transpose(mat4(texelFetch(poses, ivec2(x, quadro), 0),
		texelFetch(poses, ivec2(x+1, quadro), 0),
		texelFetch(poses, ivec2(x+2, quadro), 0), vec4(0., 0., 0., 1.)));
}

void vertex() {
	int quadro = int(INSTANCE_CUSTOM.x + 0.5);
	ivec4 ids = ivec4(CUSTOM0 + vec4(0.5));
	mat4 pose = osso(ids.x, quadro) * CUSTOM1.x;
	if (CUSTOM1.y > 0.) { pose += osso(ids.y, quadro) * CUSTOM1.y; }
	if (CUSTOM1.z > 0.) { pose += osso(ids.z, quadro) * CUSTOM1.z; }
	if (CUSTOM1.w > 0.) { pose += osso(ids.w, quadro) * CUSTOM1.w; }
	VERTEX = (pose * vec4(VERTEX, 1.)).xyz;
	NORMAL = normalize(mat3(pose) * NORMAL);
	int parte = int(UV.x + 0.5);
	int cores = int(INSTANCE_CUSTOM.y + 0.5);
	int cor = parte < 4 ? ((cores >> (3 * parte)) & 7) : 0;
	tinta = texelFetch(paleta, ivec2(cor, parte), 0).rgb;
	aspereza = UV.y;
}

void fragment() {
	ALBEDO = tinta;
	ROUGHNESS = aspereza;
}
