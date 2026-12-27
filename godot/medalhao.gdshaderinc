// A metade da lua no medalhão do equilíbrio: bronze escuro, lua fina e três estrelas em ouro.
vec3 noite_do_medalhao(vec2 p, float ha) {
	vec3 fundo = vec3(0.150, 0.080, 0.040) * (1.0 + 0.5 * smoothstep(0.35, 0.56, length(p)));
	vec2 c = p - vec2(0.275, 0.10);
	float lua = (1.0 - smoothstep(0.170, 0.182, length(c))) * smoothstep(0.160, 0.172, length(c - vec2(-0.075, 0.045)));
	float estrelas = 0.0;
	vec2 onde[3] = { vec2(0.13, 0.37), vec2(0.17, -0.33), vec2(0.35, -0.24) };
	for (int i = 0; i < 3; i++) {
		vec2 q = abs(p - onde[i]);
		estrelas = max(estrelas, 1.0 - smoothstep(0.040, 0.050, sqrt(q.x * q.y) * 1.9 + max(q.x, q.y) * 0.62));
	}
	return mix(fundo, vec3(0.72, 0.42, 0.10), max(lua, estrelas) * ha);
}

// O lado bom: quanto da lua ainda cobre o ponto `p`. A divisa anda do centro (`andou` 0) até sair do disco (1) e se inclina
// no caminho: a lua se põe pra baixo e pra direita, onde o tufo da frente não a esconde na câmera da tecla 4. x = lua, y = filete.
vec2 lua_do_bem(vec2 p, float andou, float falta, float beira) {
	float passou = dot(p, normalize(vec2(1.0, -1.1 * (1.0 - falta) * (1.0 - falta)))) - 0.615 * andou;
	float r = length(p);
	return vec2(smoothstep(-0.006, 0.006, passou) * (1.0 - smoothstep(beira, beira + 0.015, r)),
			(1.0 - smoothstep(0.012, 0.022, abs(passou))) * (1.0 - smoothstep(beira + 0.010, beira + 0.025, r)));
}
