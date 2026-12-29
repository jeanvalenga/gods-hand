// Onde a mão puxaria uma estrada nova de uma rua (construcao.acender_rua): x e y são o ponto no chão, z a força. É global,
// então vale pra toda rua que passe ali, pronta ou em obra, sem trocar o material de nenhuma.
global uniform vec3 rua_puxada;

// O mesmo dourado da beira da praça (praca.gdshader), com a cor da pedra dentro.
vec3 brilho_de_puxar(vec3 cor, vec2 onde) {
	float perto = length(onde - rua_puxada.xy) / 2.2;
	return (vec3(0.50, 0.31, 0.07) + cor * vec3(1.4, 1.0, 0.45)) * rua_puxada.z * exp(-perto * perto);
}
