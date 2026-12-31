extends MeshInstance3D

# Jean, 30 dez: uma casa quase sem desnível ganhou uma laje de pedra embaixo. O chão colado em rua, praça, campo ou outro
# lote não muda (chao.vertices_presos), então sobra um vão entre ele e o prédio nivelado. Aqui o vão pequeno vira terra com
# grama: plana no lote, na altura do piso, descendo macia até o chão em volta e acabando antes da rua e do vizinho.
# É só desenho e altura de pisar (chao.pisar_em): estrada, lote novo e física seguem no chão da ilha.

# Quanto a terra avança pra fora do lote para cada metro de vão, e os limites disso.
const AVANCA := 2.2
const LARGURA_MIN := 0.35
const LARGURA_MAX := 1.3
# Onde ela acaba antes da beira da rua ou do vizinho.
const FOLGA := 0.08
const ANEIS := [0.0, 0.12, 0.3, 0.5, 0.7, 0.85, 1.0]
const AMOSTRA := 0.35
# A ponta entra um pouco no chão, para não ver fresta.
const ENTERRA := 0.04
# Encosta de terra, nunca de rocha: a normal não deita mais que isto (chao.gdshader).
const EM_PE_MIN := 0.88

var vila
var centro: Vector2
var giro: float
var meio: float
var piso: float
var redondo: bool
var largura: float
var caixa: Rect2
var velho := true
# O que está em volta: [de, até, raio] das ruas, e [centro, giro, meia, redondo] de lotes e campos.
var ruas := []
var lotes := []

func _init(v, onde: Vector2, virado: float, meio_lado: float, altura: float, em_circulo: bool, vao: float) -> void:
	vila = v
	centro = onde
	giro = virado
	meio = meio_lado
	piso = altura
	redondo = em_circulo
	largura = clampf(vao * AVANCA, LARGURA_MIN, LARGURA_MAX)
	name = "Aterro"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	caixa = Rect2(centro, Vector2.ZERO).grow((meio if redondo else meio * (absf(cos(giro)) + absf(sin(giro)))) + largura + 0.05)

func olhar_em_volta() -> void:
	velho = false
	ruas.clear()
	lotes.clear()
	var c = vila.construcao
	var alcance := caixa.size.x * 0.75
	for r in c.vias:
		if centro.distance_to(Geometry2D.get_closest_point_to_segment(centro, r.a, r.b)) < alcance + r.raio:
			ruas.append([r.a, r.b, r.raio + FOLGA])
	for k in vila.fixos.size():
		var f: Rect2 = vila.fixos[k]
		if k == vila.indice_tutu or not f.intersects(caixa) or f.get_center().distance_to(centro) < 0.05:
			continue
		var dono: Array = c.dono_do_lote(f)
		if dono.is_empty():
			lotes.append([f.get_center(), 0.0, f.size * 0.5, false])
		else:
			lotes.append([f.get_center(), dono[0].rotation.y, Vector2.ONE * dono[1].raio_mundo(), dono[1].redondo])
	for campo in vila.campos.todos():
		if campo.centro.distance_to(centro) < alcance + campo.meia.length():
			lotes.append([campo.centro, campo.giro, campo.meia, false])

# Distância de um ponto até a beira de um lote; 0 dentro dele.
func ate(p: Vector2, onde: Vector2, virado: float, meia: Vector2, em_circulo: bool) -> float:
	if em_circulo:
		return maxf(p.distance_to(onde) - meia.x, 0.0)
	return vila.construcao.ate_o_quadrado(p, onde, virado, meia)

func livre_ate(p: Vector2) -> float:
	var menor: float = vila.construcao.praca.distancia(p) - FOLGA
	for r in ruas:
		menor = minf(menor, p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[0], r[1])) - r[2])
	for l in lotes:
		menor = minf(menor, ate(p, l[0], l[1], l[2], l[3]) - FOLGA)
	return maxf(menor, 0.0)

# Quanto deste ponto é terra do aterro: 1 no lote, 0 onde ela acaba.
func peso(p: Vector2) -> float:
	var d := ate(p, centro, giro, Vector2.ONE * meio, redondo)
	if d <= 0.0:
		return 1.0
	if d >= largura:
		return 0.0
	if velho:
		olhar_em_volta()
	return 1.0 - smoothstep(0.0, 1.0, d / (d + minf(livre_ate(p), largura - d)))

func altura(p: Vector2, solo: float) -> float:
	return maxf(solo, lerpf(solo, piso, peso(p)))

func altura_em(p: Vector2) -> float:
	return altura(p, vila.relevo.altura_em(p.x, p.y))

# A beira do lote, com a direção para fora em cada ponto: os lados, e um leque em cada quina.
func beira() -> Array:
	var pontos := []
	if redondo:
		var n := maxi(24, ceili(TAU * meio / AMOSTRA))
		for k in n:
			var fora := Vector2.from_angle(TAU * k / n)
			pontos.append([fora * meio, fora])
		return pontos
	var n := maxi(3, ceili(meio * 2.0 / AMOSTRA))
	for lado in 4:
		var fora := Vector2.from_angle(PI * 0.5 * lado)
		var ao_longo := fora.orthogonal() * -1.0
		for k in n + 1:
			pontos.append([(fora + ao_longo * (2.0 * k / n - 1.0)) * meio, fora])
		for k in [1, 2]:
			pontos.append([(fora + ao_longo) * meio, Vector2.from_angle(PI * 0.5 * (lado + k / 3.0))])
	return pontos

func desenhar() -> void:
	olhar_em_volta()
	material_override = vila.paisagem.material_chao
	var pontos := beira()
	var v := PackedVector3Array([Vector3(centro.x, piso, centro.y)])
	var nm := PackedVector3Array([Vector3.UP])
	var cor := PackedColorArray([vila.relevo.cor_em(centro)])
	var idx := PackedInt32Array()
	var n := pontos.size()
	for i in n:
		for k in ANEIS.size():
			var q: Vector2 = centro + (pontos[i][0] + pontos[i][1] * largura * ANEIS[k]).rotated(-giro)
			var y := altura_em(q)
			nm.append(normal_em(q) if k > 0 else Vector3.UP)
			v.append(Vector3(q.x, y - ENTERRA * (1.0 - smoothstep(0.0, 0.08, peso(q))), q.y))
			cor.append(vila.relevo.cor_em(q))
		var aqui := 1 + i * ANEIS.size()
		var ali := 1 + (i + 1) % n * ANEIS.size()
		idx.append_array([0, aqui, ali])
		for k in ANEIS.size() - 1:
			idx.append_array([aqui + k, aqui + k + 1, ali + k, ali + k, aqui + k + 1, ali + k + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nm
	arrays[Mesh.ARRAY_COLOR] = cor
	arrays[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = malha

func normal_em(q: Vector2) -> Vector3:
	const E := 0.12
	var a := Vector3(altura_em(q - Vector2(E, 0)) - altura_em(q + Vector2(E, 0)), 2.0 * E, altura_em(q - Vector2(0, E)) - altura_em(q + Vector2(0, E))).normalized()
	if a.y >= EM_PE_MIN:
		return a
	var deitado := Vector2(a.x, a.z).normalized() * sqrt(1.0 - EM_PE_MIN * EM_PE_MIN)
	return Vector3(deitado.x, EM_PE_MIN, deitado.y)
