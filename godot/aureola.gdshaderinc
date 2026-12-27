// Auréola da região de plantar (semente.gd), somada no próprio chão e na grama: acompanha o relevo sem malha por cima, então
// não pisca nem afunda. centro x, centro z, raio e força; com força 0 (a partida inteira, depois de plantar) não custa nada.
uniform vec4 aureola = vec4(0.0);

vec3 luz_da_aureola(vec2 p) {
	vec2 q = p - aureola.xy;
	float d = length(q) - aureola.z;
	if (d > 4.0) {
		return vec3(0.0);
	}
	float a = atan(q.y, q.x);
	float onda = 0.5 + 0.5 * sin(a * 9.0 - TIME * 0.7) * sin(a * 5.0 + TIME * 0.45);
	float fio = exp(-d * d / 0.1764);
	float brilho = exp(-abs(d) / (d > 0.0 ? 0.85 : 2.3)) * (0.55 + 0.45 * onda);
	// Dentro, um véu bem leve que diz "aqui pode".
	float dentro = (1.0 - smoothstep(-2.0, 0.0, d)) * 0.055;
	return (vec3(0.62, 1.0, 0.42) * fio * 0.75 + vec3(0.16, 0.85, 0.22) * (brilho * 0.62 + dentro)) * aureola.w;
}
