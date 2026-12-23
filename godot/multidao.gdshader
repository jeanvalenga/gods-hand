shader_type spatial;

// Cada linha contém uma pose do modelo original. Três texels por osso (matriz 3x4).
uniform sampler2D poses : filter_linear, repeat_disable;
uniform sampler2D paleta : source_color, filter_nearest, repeat_disable;
varying vec3 tinta;
varying float aspereza;

// Centro exato da coluna do osso e linha fracionária para misturar poses na GPU.
mat4 osso(int i, vec2 quadro) {
	float x = float(3 * i) + 0.5;
	return transpose(mat4(textureLod(poses, vec2(x * quadro.x, quadro.y), 0.0),
		textureLod(poses, vec2((x + 1.0) * quadro.x, quadro.y), 0.0),
		textureLod(poses, vec2((x + 2.0) * quadro.x, quadro.y), 0.0), vec4(0., 0., 0., 1.)));
}

void vertex() {
	vec2 tamanho = vec2(textureSize(poses, 0));
	vec2 quadro = vec2(1.0, INSTANCE_CUSTOM.x + 0.5) / tamanho;
	ivec4 ids = ivec4(CUSTOM0 + vec4(0.5));
	mat4 pose = osso(ids.x, quadro) * CUSTOM1.x;
	if (CUSTOM1.y > 0.) { pose += osso(ids.y, quadro) * CUSTOM1.y; }
	if (CUSTOM1.z > 0.) { pose += osso(ids.z, quadro) * CUSTOM1.z; }
	if (CUSTOM1.w > 0.) { pose += osso(ids.w, quadro) * CUSTOM1.w; }
	VERTEX = (pose * vec4(VERTEX, 1.)).xyz;
	NORMAL = normalize(mat3(pose) * NORMAL);
	// 4B: cabelo comprido e saia (UV.y a partir de 10) somem em quem não é mulher.
	if (UV.y > 5.0 && INSTANCE_CUSTOM.w < 0.5) { VERTEX = vec3(0.0); }
	int parte = int(UV.x + 0.5);
	// Meia precisão no Compatibility: as cores vêm em dois canais de 6 bits (multidao.gd, dados()).
	int cores = int(INSTANCE_CUSTOM.y + 0.5) | (int(INSTANCE_CUSTOM.z + 0.5) << 6);
	int cor = parte < 4 ? ((cores >> (3 * parte)) & 7) : 0;
	tinta = texelFetch(paleta, ivec2(cor, parte), 0).rgb;
	aspereza = UV.y > 5.0 ? UV.y - 10.0 : UV.y;
}

void fragment() {
	ALBEDO = tinta;
	ROUGHNESS = aspereza;
}
