extends RefCounted

# Do chão livre à boca de um pátio (creche e Pedreira) sem cortar a quina do prédio da frente. A grade fecha os lotes com
# folga, e a célula livre mais perto pode estar do outro lado do vizinho: aí o caminho dá a volta pelo vão entre os dois.

const ALCANCE := 6.0
const PASSO := 0.25
# Do meio do corpo até a parede do vizinho. O vão mínimo entre dois prédios é de uns 55 cm.
const FOLGA := 0.2

var v: Node3D
# [prédio, vaga] -> {chave, pontos, apertado}
var guardados := {}

func _init(vila: Node3D) -> void:
	v = vila

# {pontos: da célula livre até antes da boca, apertado: tem prédio por perto}. `p`: de onde procurar a célula livre;
# `fora`: pra frente do prédio; `meio`: metade do lado do lote.
func ate(n: Node3D, vaga: int, lote: Rect2, boca: Vector2, p: Vector2, fora: Vector2, meio: float) -> Dictionary:
	var r = v.rotinas
	var livre: Vector2i = r.perto(p)
	if not r.mapa.is_in_boundsv(livre):
		return {pontos = PackedVector2Array([p]), apertado = false}
	var vizinhos := []
	var area := Rect2(boca, Vector2.ZERO).grow(ALCANCE)
	for i in v.fixos.size():
		var f: Rect2 = v.fixos[i]
		if i != v.indice_tutu and f != lote and f.intersects(area) and not v.lote_aberto(f):
			vizinhos.append(f)
	if vizinhos.is_empty():
		return {pontos = PackedVector2Array([Vector2(livre)]), apertado = false}
	var chave := hash([vizinhos, livre, boca])
	var antes: Dictionary = guardados.get([n, vaga], {})
	if antes.get("chave") == chave and not r.mapa.is_point_solid(Vector2i(antes.pontos[0])):
		return antes
	var pontos := PackedVector2Array([Vector2(livre)])
	if not limpo(n, vizinhos, Vector2(livre), boca, meio):
		var volta := contornar(n, vizinhos, boca, fora, meio)
		if not volta.is_empty():
			pontos = volta
	guardados[[n, vaga]] = {chave = chave, pontos = pontos, apertado = true}
	return guardados[[n, vaga]]

func esquecer(n: Node3D) -> void:
	for k in guardados.keys():
		if k[0] == n:
			guardados.erase(k)

func livre_em(n: Node3D, vizinhos: Array, q: Vector2, meio: float) -> bool:
	var l: Vector3 = n.to_local(Vector3(q.x, n.position.y, q.y))
	if maxf(absf(l.x), absf(l.z)) < meio - 0.05:
		return false
	return not vizinhos.any(func(f): return v.construcao.no_lote(f, q, FOLGA))

func limpo(n: Node3D, vizinhos: Array, a: Vector2, b: Vector2, meio: float) -> bool:
	var passos := maxi(1, ceili(a.distance_to(b) / 0.1))
	for k in passos + 1:
		if not livre_em(n, vizinhos, a.lerp(b, float(k) / passos), meio):
			return false
	return true

# Da boca pra fora, numa grade fina alinhada com o prédio, até a primeira célula livre da grade de gente.
func contornar(n: Node3D, vizinhos: Array, boca: Vector2, fora: Vector2, meio: float) -> PackedVector2Array:
	var mapa: AStarGrid2D = v.rotinas.mapa
	var lado := fora.orthogonal()
	var onde := func(c: Vector2i) -> Vector2: return boca + (lado * c.x + fora * c.y) * PASSO
	var veio := {Vector2i.ZERO: null}
	var custo := {Vector2i.ZERO: 0.0}
	var fila := [Vector2i.ZERO]
	var no_barranco = null
	var fim = null
	while not fila.is_empty():
		var c: Vector2i = fila.reduce(func(a, b): return b if custo[b] < custo[a] else a)
		fila.erase(c)
		var q: Vector2 = onde.call(c)
		var celula := Vector2i(q.round())
		if mapa.is_in_boundsv(celula) and not mapa.is_point_solid(celula) and limpo(n, vizinhos, q, Vector2(celula), meio):
			if not v.rotinas.barranco(celula):
				fim = c
				break
			if no_barranco == null:
				no_barranco = c
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var d := c + Vector2i(dx, dy)
				var novo: float = custo[c] + Vector2(dx, dy).length()
				if novo >= custo.get(d, INF) or maxi(absi(d.x), absi(d.y)) * PASSO > ALCANCE:
					continue
				if not custo.has(d) and not livre_em(n, vizinhos, onde.call(d), meio):
					custo[d] = -1.0
					continue
				if not fila.has(d):
					fila.append(d)
				custo[d] = novo
				veio[d] = c
	if fim == null:
		fim = no_barranco
	if fim == null:
		return PackedVector2Array()
	var todos := PackedVector2Array([Vector2(Vector2(onde.call(fim)).round())])
	while fim != null:
		todos.append(onde.call(fim))
		fim = veio[fim]
	# Só as curvas.
	var pontos := PackedVector2Array([todos[0]])
	var i := 0
	while i < todos.size() - 1:
		var j := todos.size() - 1
		while j > i + 1 and not limpo(n, vizinhos, todos[i], todos[j], meio):
			j -= 1
		pontos.append(todos[j])
		i = j
	pontos.remove_at(pontos.size() - 1)
	return pontos
