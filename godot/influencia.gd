extends RefCounted

# A área de influência de uma cidade (Jean e GPTÉCO, 29 dez): até onde o deus dela alcança com a mão. É a união dos círculos
# da praça e das construções prontas, só dos que encostam na praça, direto ou uns pelos outros. O que se soltou continua
# funcionando, só não passa influência; religou, volta sozinho. Sai sempre de `cidade.prontos` e `cidade.praca`, então não vai
# no save. Quem pergunta usa `cidade.area()`; quem muda a lista chama `mudou()`. A mão e o desenho ficam em alcance.gd.
const DA_PRACA := 32.0
const COMUM := 14.0
const RAIOS := {"Santuário": 20.0, "Totem": 20.0, "Templo": 24.0}
# O campo é barato demais pra abrir caminho, e o poço e o mural são de graça. Estrada nem entra nos prontos.
const NAO_CONTAM := ["Campo", "Poço", "Mural"]
# Nas junções a borda se arredonda; é também o máximo que a conta olha em volta dela.
const CANTO := 10.0

# x, z e raio de cada círculo que aparece na borda (quem está inteiro dentro de outro fica de fora).
var circulos: Array[Vector3] = []
# Os prontos que não encostam em nada ligado à praça: um prédio novo no meio pode religar eles.
var soltas: Array[Vector3] = []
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
	soltas = soltos(cidade)
	circulos = visiveis(ligar([Vector3(cidade.praca.centro.x, cidade.praca.centro.y, DA_PRACA)], soltas))

# Os círculos ligados à praça. `sem`: como ficaria sem este prédio (demolicao.gd).
static func contar(cidade: RefCounted, sem: Node3D = null) -> Array[Vector3]:
	return visiveis(ligar([Vector3(cidade.praca.centro.x, cidade.praca.centro.y, DA_PRACA)], soltos(cidade, sem)))

static func soltos(cidade: RefCounted, sem: Node3D = null) -> Array[Vector3]:
	var todos: Array[Vector3] = []
	for n: Node3D in cidade.prontos:
		if n != sem and raio(cidade.prontos[n]) > 0.0:
			todos.append(Vector3(n.position.x, n.position.z, raio(cidade.prontos[n])))
	return todos

static func encosta(a: Vector3, b: Vector3) -> bool:
	return Vector2(a.x - b.x, a.y - b.y).length() <= a.z + b.z

# Quem está ligado a `dentro`, direto ou uns pelos outros. Tira de `fora` os que ligou.
static func ligar(dentro: Array[Vector3], fora: Array[Vector3]) -> Array[Vector3]:
	# Um puxa o outro: a lista cresce enquanto é percorrida.
	var i := 0
	while i < dentro.size() and not fora.is_empty():
		var c := dentro[i]
		var resto: Array[Vector3] = []
		for s in fora:
			if encosta(c, s):
				dentro.append(s)
			else:
				resto.append(s)
		fora.assign(resto)
		i += 1
	return dentro

static func visiveis(dentro: Array[Vector3]) -> Array[Vector3]:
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

# O que entraria na área com mais este círculo: ele e as soltas que ele religa. Vazio se não encosta em nada ou já está todo
# dentro de outro. É pergunta de todo quadro (o molde anda), então não refaz a lista da cidade.
func ganho(novo: Vector3) -> Array[Vector3]:
	var liga := false
	for c in circulos:
		if encosta(c, novo):
			liga = true
			if Vector2(c.x - novo.x, c.y - novo.y).length() + novo.z <= c.z:
				return []
	return ligar([novo], soltas.duplicate()) if liga else []

# Metros até a borda, negativos dentro. A mesma conta serve pro desenho e pras regras: a mão e os milagres vão uns metros além
# da luz (alcance.gd, FOLGA), e construir conta a partir da linha.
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

# Um pedaço deste lote girado (centro, giro e meia, como em campos.gd) está dentro, ou a menos de `folga` da borda? Só encostar
# por fora não conta.
func toca(centro: Vector2, giro: float, meia: Vector2, folga := 0.0) -> bool:
	var ali: Array[Vector3] = []
	for c in circulos:
		var q := ((Vector2(c.x, c.y) - centro).rotated(giro).abs() - meia).max(Vector2.ZERO)
		var d := q.length() - c.z - folga
		if d < -0.05:
			return true
		if d < CANTO:
			ali.append(c)
	# Sobrou o canto cheio entre dois círculos: quem entra nele passa pela beira do lote.
	if ali.size() < 2:
		return false
	for lado in 4:
		var eixo := Vector2.RIGHT if lado < 2 else Vector2.DOWN
		var a := meia * (Vector2.ONE if lado % 2 == 0 else -Vector2.ONE)
		var b := a - 2.0 * a * eixo
		for i in ceili(a.distance_to(b) / 0.5):
			if distancia(ali, centro + a.move_toward(b, i * 0.5).rotated(-giro)) < folga - 0.05:
				return true
	return false

# Quanto deste lote está dentro, de 0 a 1, no olho: ele dividido em 10 por 10 (o redondo, só no círculo).
const PARTES := 10
func quanto(centro: Vector2, giro: float, meio: float, redondo := false) -> float:
	var ali: Array[Vector3] = []
	for c in circulos:
		if Vector2(c.x, c.y).distance_to(centro) < c.z + meio * sqrt(2.0) + CANTO:
			ali.append(c)
	if ali.is_empty():
		return 0.0
	var dentro := 0
	var todos := 0
	for i in PARTES * PARTES:
		var q := (Vector2(i % PARTES, i / PARTES) + Vector2.ONE * 0.5) * 2.0 / PARTES - Vector2.ONE
		if redondo and q.length() > 1.0:
			continue
		todos += 1
		dentro += int(distancia(ali, centro + (q * meio).rotated(-giro)) <= 0.0)
	return float(dentro) / todos

# O ponto mais perto de um de fora, colado na borda ou, com `folga`, uns metros além dela.
func perto(p: Vector2, folga := 0.0) -> Vector2:
	var melhor := p
	var menor := INF
	for c in circulos:
		var centro := Vector2(c.x, c.y)
		var d := centro.distance_to(p) - c.z
		if d < menor:
			menor = d
			melhor = centro.move_toward(p, c.z + folga - 0.1)
	# A borda de verdade pode estar um pouco adiante, no canto cheio.
	var a := melhor
	var b := melhor.move_toward(p, CANTO * 0.3)
	for i in 6:
		var meio := (a + b) * 0.5
		if distancia(circulos, meio) <= folga - 0.05:
			a = meio
		else:
			b = meio
	return a
