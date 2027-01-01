extends RefCounted

# A reza no templo (Jean, 30 dez): sobem os degraus e rezam em roda na varanda, entre as colunas, de frente pro meio. "Quem couber
# vai fora, e quem não couber entra lá dentro": sem lugar na roda, entra pela porta e reza escondido, com a mesma fé.
# O lugar é `m.roda`: o número dele na varanda, DENTRO, ou SEM enquanto não chegou. Estados: `templo` (a caminho, pelo chão),
# `subir` (os degraus, em linha reta) e `rezar`. `m.alvo` é sempre o templo.
# Quem está lá em cima sai pelos mesmos degraus, seja qual for o motivo: a rota parte de `origem` e começa por `descer`.

const SEM := -1
const DENTRO := 99
# Medidas do templo.glb, no plano (x, z) do modelo: onde acaba a varanda e onde começam os degraus (a altura sobe de fora pra
# dentro), a parede, e a porta no +Z entre os dois lampiões.
const VARANDA := 5.9
const DEGRAUS := 7.05
const PISO := 0.85
const PORTA := Vector2(0, 4.45)
# Em pé na roda, no meio do vão entre a parede (4,35) e a beira. As oito colunas ficam a 20 graus dos eixos: cabem três nos vãos
# das diagonais e dois nos dos lados e no de trás. O da frente fica livre pra porta.
const RAIO_DA_RODA := 5.1
const ANGULOS := [-45.0, 45.0, -135.0, 135.0]
const VAOS := [0.0, 180.0, -90.0]
# Até onde o começo dos degraus pode estar do chão livre: mais que isto, há um prédio colado ali.
const ENCOSTADO := 3.0

var v: Node3D
# Lugares em graus a partir do +X, no sentido do +Z (a porta é 90).
var lugares := PackedVector2Array()

func _init(vila: Node3D) -> void:
	v = vila
	for a in ANGULOS:
		for d in [0.0, -14.5, 14.5]:
			lugares.append(Vector2.from_angle(deg_to_rad(a + d)))
	for a in VAOS:
		for d in [-10.4, 10.4]:
			lugares.append(Vector2.from_angle(deg_to_rad(a + d)))

func registrar(n: Node3D) -> void:
	v.relevo.abrir_degraus(n, VARANDA, DEGRAUS, PISO)

# O martelo: quem rezava na roda desce, quem estava dentro aparece na porta e vai saindo.
func remover(n: Node3D) -> void:
	v.relevo.fechar_patio(n)
	var da_porta := 0
	var saidas := lugares_de_saida(n)
	for m in v.rotinas.moradores:
		if m.estado in ["templo", "subir", "rezar"] or (m.estado == "sair" and m.depois_de_sair.get("estado") == "templo"):
			var estava_dentro: bool = m.estado == "rezar" and m.roda == DENTRO
			m.esperar()
			if estava_dentro:
				if da_porta < saidas.size():
					m.corpo.position = saidas[da_porta]
				m.tempo = 0.2 + 0.3 * da_porta
				da_porta += 1

# Cada anel começa na frente do templo e abre pros dois lados. A demolição
# ainda não liberou o lote na grade. Mantém livres também as portas vizinhas.
func lugares_de_saida(n: Node3D) -> Array[Vector3]:
	var r = v.rotinas
	var faltam: int = r.moradores.filter(func(m): return m.estado == "rezar" and m.roda == DENTRO).size()
	var saidas: Array[Vector3] = []
	for anel in 40:
		var raio := DEGRAUS + 0.8 + anel
		var total := floori(TAU * raio)
		for i in total:
			if faltam == 0:
				return saidas
			var passo := (i + 1) / 2 if i % 2 else -i / 2
			var q := no_mundo(n, Vector2.DOWN.rotated(TAU * passo / total) * raio)
			var id := Vector2i(q.round())
			if not r.mapa.is_in_boundsv(id) or r.mapa.is_point_solid(id) or not r.parada_livre(q):
				continue
			if v.fixos.any(func(lote): return lote.grow(0.3).has_point(q)) or v.relevo.rampa_em(q.x, q.y) > r.RAMPA_LADEIRA:
				continue
			var solo = v.solo_em(Vector3(q.x, 0, q.y))
			if solo != null and solo.y >= 1.0:
				saidas.append(solo)
				faltam -= 1
	return saidas

func no_mundo(n: Node3D, q: Vector2) -> Vector2:
	return v.rotinas.plano(n.to_global(Vector3(q.x, 0, q.y)))

# O chão livre logo depois dos degraus, no rumo dado (do modelo), ou null com um prédio colado ali.
func acesso(n: Node3D, rumo: Vector2) -> Variant:
	var r = v.rotinas
	var p := no_mundo(n, rumo * DEGRAUS)
	var fora: Vector2 = (p - r.plano(n.position)).normalized()
	for i in 8:
		var celula := Vector2i(p.round())
		if not r.mapa.is_in_boundsv(celula):
			return null
		if not r.mapa.is_point_solid(celula):
			return Vector3(celula.x, n.position.y, celula.y)
		p += fora * 0.5
		if i * 0.5 > ENCOSTADO:
			break
	return null

# O rumo de quem está ali: o do lugar dele, ou o da porta.
func rumo_de(roda: int) -> Vector2:
	return Vector2.DOWN if roda == DENTRO else lugares[roda]

func vagos(m) -> Array:
	var tomados := {}
	for o in v.rotinas.moradores:
		if o != m and o.roda != SEM:
			tomados[o.roda] = true
	return range(lugares.size()).filter(func(i): return not tomados.has(i))

func mais_perto(fila: Array, p: Vector2) -> Array:
	var n: Node3D = v.templo
	fila.sort_custom(func(a, b): return p.distance_squared_to(no_mundo(n, lugares[a] * DEGRAUS)) < p.distance_squared_to(no_mundo(n, lugares[b] * DEGRAUS)))
	return fila

# Pra que lado do templo sair andando: o do lugar vago mais perto, ou já o da porta. Ninguém guarda lugar de longe.
func destino(m, de: Vector3) -> Vector3:
	var fila := vagos(m)
	var rumo := rumo_de(DENTRO if fila.is_empty() else mais_perto(fila, v.rotinas.plano(de))[0])
	var onde = acesso(v.templo, rumo)
	return onde if onde != null else v.templo.position

# Chegou perto do templo: fica com o lugar vago mais perto na roda e, sem nenhum, vai pra porta. Falso: não há por onde.
func escolher(m) -> bool:
	var n: Node3D = v.templo
	var p: Vector2 = v.rotinas.plano(m.corpo.position)
	var fila := mais_perto(vagos(m), p)
	# Três tentativas: o lado pode estar tomado por um prédio vizinho.
	for roda in fila.slice(0, 3) + [DENTRO]:
		var onde = acesso(n, rumo_de(roda))
		if onde == null:
			continue
		if p.distance_to(v.rotinas.plano(onde)) < 1.5:
			m.roda = roda
			subir(m)
			return true
		if v.rotinas.ir(m, onde, "templo"):
			m.alvo = n.position
			m.roda = roda
			return true
	return false

func subir(m) -> void:
	var n: Node3D = v.templo
	m.caminho = PackedVector2Array([no_mundo(n, PORTA if m.roda == DENTRO else lugares[m.roda] * RAIO_DA_RODA)])
	m.ultimo_ponto = v.rotinas.plano(m.corpo.position)
	m.estado = "subir"
	m.alvo = n.position
	m.pontos_restantes = 1
	m.distancia_restante = INF

# Acabou a caminhada (rotinas.andar).
func chegar(m) -> void:
	if m.estado == "templo":
		if m.roda != SEM:
			subir(m)
		elif not escolher(m):
			m.esperar()
		return
	m.estado = "rezar"
	m.tempo = randf_range(9, 16)
	if m.roda == DENTRO:
		m.corpo.hide()
		return
	m.brilho.emitting = true
	v.rotinas.Gestos.trabalhar(m, 0.0, 1.0)

# --- Sair de lá -------------------------------------------------------------------------------------

func dentro(p: Vector3) -> bool:
	return v.templo != null and v.rotinas.plano(p).distance_to(v.rotinas.plano(v.templo.position)) < (DEGRAUS - 0.3) * v.templo.scale.x

# Do lugar em que está, reto pra fora; de dentro, pela porta. Com um prédio colado no rumo dele, também pela frente.
func rumo_da_saida(p: Vector3) -> Vector2:
	var q: Vector3 = v.templo.to_local(p)
	return Vector2(q.x, q.z).normalized() if Vector2(q.x, q.z).length() > 0.5 else Vector2.DOWN

func origem(p: Vector3) -> Vector3:
	if not dentro(p):
		return p
	var onde = acesso(v.templo, rumo_da_saida(p))
	return onde if onde != null else p

func descer(p: Vector3) -> PackedVector2Array:
	if not dentro(p):
		return PackedVector2Array()
	return PackedVector2Array([no_mundo(v.templo, rumo_da_saida(p) * (DEGRAUS + 0.2))])
