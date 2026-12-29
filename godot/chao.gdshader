shader_type spatial;
#include "chao_cor.gdshaderinc"
#include "aureola.gdshaderinc"
#include "influencia.gdshaderinc"

// Grama, terra, areia e rocha misturadas pela inclinação, pela altura e pela pintura original da ilha.
varying vec3 mundo;
varying vec3 normal_mundo;
varying vec3 pintura;

void vertex() {
	mundo = VERTEX;
	normal_mundo = NORMAL;
	// A pintura da ilha está em sRGB.
	pintura = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
}

void fragment() {
	vec4 perto = texture(detalhe, mundo.xz * 0.31);
	vec4 medio = texture(detalhe, mundo.xz * 0.067 + 0.37);
	vec4 longe = texture(detalhe, mundo.xz * 0.0113);
	float plano = normalize(normal_mundo).y;
	float seco = secura(pintura);
	float folha = mix(perto.r, medio.r, 0.35);

	vec3 c = cor_da_grama(mundo.xz, seco, longe.g, medio.g) * (0.62 + 0.76 * folha);

	// Terra batida: onde a pintura já era marrom, com borda irregular.
	float marrom = clamp((pintura.r - pintura.g * 1.12) * 9.0, 0.0, 1.0);
	float terra = smoothstep(0.45, 1.05, marrom + (medio.a - 0.5) * 0.9);
	c = mix(c, TERRA * (0.6 + 0.8 * perto.a), terra * 0.8);

	// Areia na beira do mar.
	float areia = 1.0 - smoothstep(0.9, 2.7, mundo.y + (medio.g - 0.5) * 2.2);
	c = mix(c, AREIA * (0.82 + 0.34 * perto.a) * mix(0.62, 1.0, smoothstep(0.05, 0.75, mundo.y)), areia);

	// Rocha nas encostas, com camadas na horizontal.
	float pedra = 1.0 - smoothstep(0.66, 0.80, plano + (medio.b - 0.5) * 0.26);
	pedra = max(pedra, smoothstep(19.0, 27.0, mundo.y + (medio.g - 0.5) * 9.0) * (1.0 - smoothstep(0.80, 0.97, plano)));
	vec2 lado = abs(normal_mundo.x) > abs(normal_mundo.z) ? mundo.zy : mundo.xy;
	float camada = mix(texture(detalhe, lado * vec2(0.09, 0.16)).b, medio.b, 0.35);
	c = mix(c, mix(ROCHA, ROCHA_CLARA, smoothstep(0.3, 0.75, camada)) * (0.75 + 0.5 * perto.a), pedra);

	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.08;
	if (aureola.w > 0.0) {
		EMISSION = luz_da_aureola(mundo.xz);
	}
	if (area_liga > 0.0) {
		EMISSION += luz_da_area(mundo.xz);
	}
}
