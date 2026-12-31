shader_type spatial;
// Calçamento da praça nova: a cor de cada pedra vem do vértice (alfa = o quanto a textura aparece) e o grão, da
// pedra da árvore. Serve também às pedras soltas da beira, que somem debaixo de estrada e de prédio pela mesma
// máscara da grama.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mascara : filter_linear, repeat_disable;
uniform vec2 inicio_do_mapa;
uniform float tamanho_do_mapa = 460.0;
uniform bool solta = false;
// 0 de dia, 1 de noite: a luz dos seis braseiros no chão. Nenhuma luz de verdade.
uniform float noite = 0.0;
uniform float raio_dos_braseiros = 4.42;
// As oito folhas de mosaico em volta (GPTÉCO, 30 dez) seguem o alinhamento que a árvore mostra (desejos.lado): em zero, azuis
// com a nervura clara; no bem viram ouro e a nervura acende; no mal, pedra negra com a nervura em brasa.
uniform sampler2D folhas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float raio = 8.5;
uniform float bem = 0.0;
uniform float mal = 0.0;
// O começo da ilha (nascer.gd): até que distância do meio o calçamento já surgiu.
uniform float nasce = 1000.0;
// Onde a mão puxaria uma estrada (construcao.acender_beira): as pedras da beira em volta dali acendem.
uniform vec2 puxar = vec2(0.0);
uniform float puxar_forca = 0.0;
varying vec2 lugar;
varying float acabou_de_subir;

const float SETOR = 1.0471975;

void vertex() {
	lugar = VERTEX.xz;
	acabou_de_subir = 0.0;
	if (nasce < 100.0) {
		// CUSTOM0: o meio da pedra e, no y, o atraso dela. A argamassa não tem atraso: o disco dela cresce.
		float d = length(CUSTOM0.xz);
		if (CUSTOM0.y > 0.0 || solta) {
			float k = clamp((nasce - d - CUSTOM0.y * 0.9) / 1.2, 0.0, 1.0);
			float q = k - 1.0;
			float sobe = 1.0 + 2.7 * q * q * q + 1.7 * q * q;
			VERTEX = vec3(CUSTOM0.x, VERTEX.y, CUSTOM0.z) + vec3(VERTEX.x - CUSTOM0.x, 0.0, VERTEX.z - CUSTOM0.z) * (0.25 + 0.75 * k) + vec3(0.0, 0.34 * (sobe - 1.0), 0.0);
			acabou_de_subir = k * exp(-max(nasce - d - 1.2, 0.0) * 0.9);
		} else {
			float r = length(VERTEX.xz);
			VERTEX.xz *= min(1.0, max(nasce - 0.5, 0.0) / max(r, 0.001));
			VERTEX.y -= 0.12 * step(nasce, 1.7);
		}
	}
	if (solta) {
		vec2 pe = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xz;
		float livre = smoothstep(0.55, 0.75, textureLod(mascara, (pe - inicio_do_mapa) / tamanho_do_mapa, 0.0).r);
		VERTEX = mix(CUSTOM0.xyz - vec3(0.0, 0.3, 0.0), VERTEX, livre);
	}
}

void fragment() {
	vec4 t = texture(textura, UV);
	vec3 cor = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * mix(1.0, t.r * 1.32, COLOR.a);
	ROUGHNESS = 0.88;
	SPECULAR = 0.18;
	float r = length(lugar);
	// O tamanho do pixel no chão.
	float pixel = length(dFdx(lugar)) + length(dFdy(lugar));
	vec3 brilho = vec3(0.0);
	float ao_largo = (r / raio - 0.69) / 0.215;
	if (!solta && ao_largo > 0.0 && ao_largo < 1.0) {
		// Derivadas pela distância, e não pelo ângulo: na emenda da volta o ângulo pula e riscaria o piso.
		vec2 passo = vec2(8.0 / (6.2831853 * r), 1.0 / (0.215 * raio)) * pixel * 0.7;
		vec4 f = textureGrad(folhas, vec2(atan(lugar.y, lugar.x) / 6.2831853 * 8.0, ao_largo), vec2(passo.x, 0.0), vec2(0.0, passo.y));
		float dentro = smoothstep(0.35, 0.65, f.a);
		if (dentro > 0.0) {
			float nervura = smoothstep(0.10, 0.45, f.r);
			float grao = 0.70 + 0.42 * t.r;
			float claro = dot(f.rgb, vec3(0.25, 0.45, 0.30));
			float negra = smoothstep(0.08, 0.62, mal);
			vec3 mosaico = mix(f.rgb * 0.72, mix(vec3(0.50, 0.255, 0.035) * (0.45 + 3.2 * claro), vec3(0.90, 0.72, 0.34), nervura), smoothstep(0.0, 1.0, bem));
			mosaico = mix(mosaico, mix(vec3(0.030, 0.022, 0.028) * (0.5 + 4.0 * claro), vec3(0.16, 0.03, 0.01), nervura), negra) * grao;
			cor = mix(cor, mosaico, dentro);
			ROUGHNESS = mix(ROUGHNESS, mix(0.42, 0.34, negra), dentro);
			SPECULAR = mix(SPECULAR, 0.5, dentro);
			NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), dentro * 0.7));
			brilho = vec3(1.0, 0.55, 0.12) * (0.12 + nervura) * smoothstep(0.25, 1.0, bem) * mix(0.16, 0.34, noite);
			// A brasa da nervura respira.
			brilho += vec3(1.0, 0.20, 0.025) * nervura * smoothstep(0.35, 0.95, mal) * (0.75 + 0.25 * sin(TIME * 1.3 - r * 1.8)) * mix(1.5, 1.1, noite);
			brilho *= dentro;
		}
	}
	if (puxar_forca > 0.0) {
		float na_beira = smoothstep(length(puxar) - 0.65, length(puxar) - 0.25, r);
		float perto = length(lugar - puxar) / 2.2;
		brilho += (vec3(0.50, 0.31, 0.07) + cor * vec3(1.4, 1.0, 0.45)) * puxar_forca * na_beira * exp(-perto * perto);
	}
	ALBEDO = cor;
	EMISSION = brilho + cor * vec3(1.0, 0.72, 0.34) * acabou_de_subir * 0.9;
	if (noite > 0.0) {
		float a = mod(atan(lugar.y, lugar.x) - SETOR * 0.5, SETOR) - SETOR * 0.5;
		// Cada braseiro fica a 30°, 90°, 150°... do eixo: o chão se dobra em seis e a conta é uma só.
		float d = length(vec2(cos(a), sin(a)) * length(lugar) - vec2(raio_dos_braseiros, 0.0));
		EMISSION += cor * vec3(1.0, 0.52, 0.20) * noite * 1.5 * pow(clamp(1.0 - d / 3.4, 0.0, 1.0), 2.0);
	}
}
