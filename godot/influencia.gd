extends RefCounted

# A área de influência de uma cidade (Jean e GPTÉCO, 29 dez): até onde o deus dela alcança com a mão. É a união dos círculos
# da praça e das construções prontas, só dos que encostam na praça, direto ou uns pelos outros. O que se soltou continua
# funcionando, só não passa influência; religou, volta sozinho. Sai sempre de `cidade.prontos` e `cidade.praca`, então não vai
# no save. Quem pergunta usa `cidade.area()`; quem muda a lista chama `mudou()`. A mão e o desenho ficam em alcance.gd.
const DA_PRACA := 55.0
const COMUM := 18.0
const RAIOS := {"Santuário": 24.0, "Totem": 24.0, "Templo": 28.0}
# O campo é barato demais pra abrir caminho, e o poço e o mural são de graça. Estrada nem entra nos prontos.
const NAO_CONTAM := ["Campo", "Poço", "Mural"]
# Nas junções a borda se arredonda; é também o máximo que a conta olha em volta dela.
const CANTO := 10.0

# x, z e raio de cada círculo que aparece na borda (quem está inteiro dentro de outro fica de fora).
var circulos: Array[Vector3] = []
var suja := true
# Sobe a cada mudança, pra quem guarda conta feita com ela.
var versao := 0

func mudou() -> void:
	suja = true
	versao += 1

static func raio(tipo: String) -> float:
	return 0.0 if tipo in NAO_CONTAM else RAIOS.get(tipo, COMUM)

func refazer(cidade: RefCounted) -> void:
	suja = false
	circulos = contar(cidade)

# Os círculos ligados à praça. `sem`: como ficaria sem este prédio (demolicao.gd).
static func contar(cidade: RefCounted, sem: Node3D = null) -> Array[Vector3]:
	var dentro: Array[Vector3] = [Vector3(cidade.praca.centro.x, cidade.praca.centro.y, DA_PRACA)]
	var soltos: Array[Vector3] = []
	for n: Node3D in cidade.prontos:
		if n != sem and raio(cidade.prontos[n]) > 0.0:
			soltos.append(Vector3(n.position.x, n.position.z, raio(cidade.prontos[n])))
	# Um puxa o outro: a lista cresce enquanto é percorrida.
	var i := 0
	while i < dentro.size() and not soltos.is_empty():
		var c := dentro[i]
		var resto: Array[Vector3] = []
		for s in soltos:
			if Vector2(s.x - c.x, s.y - c.y).length() <= s.z + c.z:
				dentro.append(s)
			else:
				resto.append(s)
		soltos = resto
		i += 1
	var vistos: Array[Vector3] = []
	for k in dentro.size():
		var c := dentro[k]
		var coberto := false
		for j in dentro.size():
			var o := dentro[j]
			if j != k and (o.z > c.z or (o.z == c.z and j < k)) and Vector2(o.x - c.x, o.y - c.y).length() + c.z <= o.z + 0.01:
				coberto = true
				break
		if not coberto:
			vistos.append(c)
	return vistos

# Metros até a borda, negativos dentro. A mesma conta serve pra regra e pro desenho, então a mão pega até onde a luz mostra.
static func distancia(lista: Array[Vector3], p: Vector2) -> float:
	var menor := INF
	var ds := PackedFloat32Array()
	for c in lista:
		var d := sqrt((p.x - c.x) * (p.x - c.x) + (p.y - c.y) * (p.y - c.y)) - c.z
		ds.append(d)
		if d < menor:
			menor = d
	if absf(menor) >= CANTO:
		return menor
	var perto: Array[int] = []
	for i in ds.size():
		if ds[i] < menor + CANTO:
			perto.append(i)
	# Onde dois círculos se cruzam, o canto entre eles se enche um pouco (até 2,5 m). Pra círculos que olham pro mesmo lado,
	# como duas casas vizinhas, nada muda: a borda não engorda por ter muita casa junta.
	var melhor := menor
	for a in perto.size():
		var ca := lista[perto[a]]
		var da := Vector2(p.x - ca.x, p.y - ca.y).normalized()
		for b in range(a + 1, perto.size()):
			var cb := lista[perto[b]]
			var k := CANTO * clampf(1.0 - da.dot(Vector2(p.x - cb.x, p.y - cb.y).normalized()), 0.0, 1.0)
			var h := k - absf(ds[perto[a]] - ds[perto[b]])
			if h > 0.0:
				melhor = minf(melhor, minf(ds[perto[a]], ds[perto[b]]) - h * h / (4.0 * k))
	return melhor

func tem(p: Vector2, folga := 0.0) -> bool:
	return distancia(circulos, p) <= folga

# O ponto de dentro mais perto de um de fora, colado na borda.
func perto(p: Vector2) -> Vector2:
	var melhor := p
	var menor := INF
	for c in circulos:
		var centro := Vector2(c.x, c.y)
		var d := centro.distance_to(p) - c.z
		if d < menor:
			menor = d
			melhor = centro.move_toward(p, c.z - 0.1)
	# A borda de verdade pode estar um pouco adiante, no canto cheio.
	var a := melhor
	var b := melhor.move_toward(p, CANTO * 0.3)
	for i in 6:
		var meio := (a + b) * 0.5
		if distancia(circulos, meio) <= -0.05:
			a = meio
		else:
			b = meio
	return a
