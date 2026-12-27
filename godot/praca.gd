extends RefCounted

# A praça da vila (ideia 25): onde fica, o giro e a forma. Mora na cidade (cidade.praca), e toda conta que
# depende da forma dela sai daqui. Nada fora deste arquivo compara com os lados da praça.
# Quadrada: a dos mapas 1, 2 e 3, com a rua de pedra atravessando. Redonda: a do mapa 4 (partida nova), que vai no save.
# "Plano da praça" (uv) é o chão visto do centro dela, desgirado: u ao longo da rua de pedra, v de través.

const Escala = preload("res://escala.gd")

# Os mapas 1, 2 e 3 têm a mesma vila: o centro é o cruzamento com a rua de pedra, e no 2 e no 3 ela encolhe
# em volta dele com Escala.PRACA.
const CENTRO_DO_MAPA := Vector2(6, 24)
const GIRO_DO_MAPA := 0.55
const ANTIGA := Rect2(-15, -18, 30, 30)
# Rua de pedra no plano da praça, no tamanho do mapa 1: de u a u, e a largura.
const RUA_DE_PEDRA := [-46.0, 46.0, 5.0]

# Praça redonda: o contorno é um polígono por dentro do círculo (sobra de 2 cm em 9 m de raio), pra estrada
# recortada por ele entrar por baixo do piso, sem vão.
const LADOS := 48
const MAPA_DA_REDONDA := 4
const RAIO_DA_NOVA := 9.0

# Rodada 4: onde a semente pode ser plantada (Jean, 26 e 27 dez), um círculo no meio da ilha. A praça tem de caber
# inteira nele, então a árvore anda até 11 m pra cada lado do meio. Ilha nova põe a dela, e só entra no jogo se todos os
# pontos passarem na semente_test.
const REGIAO := {centro = CENTRO_DO_MAPA, raio = 20.0}

var centro := CENTRO_DO_MAPA
var giro := GIRO_DO_MAPA
# No plano da praça: o retângulo da quadrada, ou a caixa do círculo.
var area := ANTIGA
# Raio da redonda; 0 = quadrada.
var raio := 0.0
# Meia largura da rua que atravessa a praça; 0 = nenhuma.
var rua := 0.0

static func do_mapa(mapa: int) -> RefCounted:
	if mapa >= MAPA_DA_REDONDA:
		return redonda(CENTRO_DO_MAPA, RAIO_DA_NOVA)
	var escala := Escala.PRACA if mapa >= 2 else 1.0
	var nova: RefCounted = new()
	nova.area = Rect2(ANTIGA.position * escala, ANTIGA.size * escala)
	nova.rua = RUA_DE_PEDRA[2] * escala * 0.5
	return nova

static func redonda(onde: Vector2, de_raio: float, girada := GIRO_DO_MAPA) -> RefCounted:
	var nova: RefCounted = new()
	nova.centro = onde
	nova.raio = de_raio
	nova.giro = girada
	nova.area = Rect2(-Vector2.ONE * de_raio, Vector2.ONE * 2.0 * de_raio)
	return nova

# --- Save (só a redonda: a quadrada sai do número do mapa) ---------------------------------------------

func dados() -> Dictionary:
	return {centro = centro, giro = giro, raio = raio} if raio > 0.0 else {}

static func valida(d: Variant) -> bool:
	return d is Dictionary and d.get("centro") is Vector2 and d.centro.is_finite() and d.centro.length() < 150.0 \
		and d.get("giro") is float and is_finite(d.giro) and d.get("raio") is float and d.raio >= 6.0 and d.raio <= 20.0

# A praça cabe ali? O chão inteiro dela na ilha, longe da água e sem barranco. `altura`: (x, z) -> metros. Serve pro
# save (GPTÉCO, 26 dez: um centro sem terreno passava) e pra semente (rodada 4).
const DESNIVEL := 1.5
const CHAO_MINIMO := 1.9

static func cabe(onde: Vector2, de_raio: float, altura: Callable) -> bool:
	var menor := INF
	var maior := -INF
	for anel in 5:
		for i in maxi(1, anel * 8):
			var q := onde + Vector2.from_angle(TAU * i / maxi(1, anel * 8)) * de_raio * anel / 4.0
			var y: float = altura.call(q.x, q.y)
			menor = minf(menor, y)
			maior = maxf(maior, y)
	return menor >= CHAO_MINIMO and maior - menor <= DESNIVEL

# A praça daqui fica inteira na região de plantar?
static func na_regiao(onde: Vector2, de_raio := RAIO_DA_NOVA) -> bool:
	return onde.distance_to(REGIAO.centro) + de_raio <= REGIAO.raio + 0.001

# A altura do chão aplainado: a média de como a ilha veio. Sai do lugar, então não vai no save.
func nivel() -> float:
	var altura: Callable = load("res://chao.gd").altura_de_fabrica
	var soma := 0.0
	var pontos := 0
	for anel in 10:
		for i in maxi(1, anel * 6):
			var q := centro + Vector2.from_angle(TAU * i / maxi(1, anel * 6)) * raio * anel / 9.0
			soma += altura.call(q.x, q.y)
			pontos += 1
	return soma / pontos

static func de_dados(d: Dictionary) -> RefCounted:
	return redonda(d.centro, d.raio, d.giro)

# A do mapa 1, no tamanho de antes da escala B: assentos e folgas próprios.
func antiga() -> bool:
	return raio == 0.0 and area == ANTIGA

func mundo(uv: Vector2) -> Vector2:
	return centro + uv.rotated(-giro)

func plano(p: Vector2) -> Vector2:
	return (p - centro).rotated(giro)

# --- Dentro, fora e a beira ------------------------------------------------------------------------

# folga > 0: tanto pra dentro da beira. folga < 0: até tanto pra fora dela.
func dentro(p: Vector2, folga := 0.0) -> bool:
	if raio > 0.0:
		return p.distance_to(centro) <= raio - folga
	return area.grow(-folga).has_point((p - centro).rotated(giro))

# Metros de um ponto de fora até a beira; 0 dentro dela.
func distancia(p: Vector2) -> float:
	if raio > 0.0:
		return maxf(p.distance_to(centro) - raio, 0.0)
	var uv := plano(p)
	return uv.distance_to(uv.clamp(area.position, area.end))

# Metros até a beira, negativos dentro da praça.
func margem(p: Vector2) -> float:
	if raio > 0.0:
		return p.distance_to(centro) - raio
	var uv := plano(p)
	if area.has_point(uv):
		return -minf(minf(uv.x - area.position.x, area.end.x - uv.x), minf(uv.y - area.position.y, area.end.y - uv.y))
	return uv.distance_to(uv.clamp(area.position, area.end))

# Onde a estrada que vem de `p`, de fora, para: `entra` metros pra dentro da beira.
func encosto(p: Vector2, entra: float) -> Vector2:
	if raio > 0.0:
		return centro + centro.direction_to(p) * (raio - entra)
	var uv := plano(p)
	var beirada := uv.clamp(area.position, area.end)
	return mundo(beirada + uv.direction_to(beirada) * entra)

# De onde sai a estrada: `ENTRA` metros pra dentro da beira, no ponto dela mais perto de `p`, que pode estar dentro ou fora.
const ENTRA := 0.5
func borda(p: Vector2) -> Vector2:
	if raio > 0.0:
		return lugar(0.0, raio - ENTRA) if p.is_equal_approx(centro) else encosto(p, ENTRA)
	var b := beira(p)
	var miolo := area.grow(-ENTRA)
	return mundo(plano(Geometry2D.get_closest_point_to_segment(p, b.a, b.b)).clamp(miolo.position, miolo.end))

# Onde a mão que vai de `de` a `ate` deixa a praça. Com ela ainda dentro (ou vindo de fora), a borda mais perto.
func saida(de: Vector2, ate: Vector2) -> Vector2:
	if dentro(ate, ENTRA) or not dentro(de, ENTRA):
		return borda(ate if dentro(ate, ENTRA) else de)
	var a := 0.0
	var b := 1.0
	for i in 16:
		var meio_termo := (a + b) * 0.5
		if dentro(de.lerp(ate, meio_termo), ENTRA):
			a = meio_termo
		else:
			b = meio_termo
	return de.lerp(ate, a)

# O quanto a direção aponta pra beira, de -1 a 1 (1 = em cheio).
func mira(p: Vector2, direcao: Vector2) -> float:
	if raio > 0.0:
		return direcao.normalized().dot(p.direction_to(centro))
	var uv := plano(p)
	return direcao.rotated(giro).normalized().dot(uv.direction_to(uv.clamp(area.position, area.end)))

# Direção da porta de um prédio de fora virado pra praça.
func frente(p: Vector2) -> Vector2:
	if raio > 0.0:
		return p.direction_to(centro)
	var uv := plano(p)
	var falta := uv.clamp(area.position, area.end) - uv
	falta = Vector2(signf(falta.x), 0) if absf(falta.x) >= absf(falta.y) else Vector2(0, signf(falta.y))
	return falta.rotated(-giro)

# Eixo de que saem os encaixes de 45° e 90° da estrada puxada em `p`.
func eixo(p: Vector2) -> Vector2:
	if raio > 0.0 and not p.is_equal_approx(centro):
		return centro.direction_to(p)
	return Vector2.RIGHT.rotated(-giro)

# A beira mais perto do ponto, como uma via de raio zero: um lado da quadrada, ou a tangente da redonda.
func beira(p: Vector2) -> Dictionary:
	if raio > 0.0:
		var fora := eixo(p)
		var ali := centro + fora * raio
		var ao_longo := fora.orthogonal() * raio
		return {a = ali - ao_longo, b = ali + ao_longo, raio = 0.0, nivel = 0, praca = true}
	var melhor := {}
	var menor := INF
	var cantos := contorno()
	for k in 4:
		var a := cantos[k]
		var b := cantos[(k + 1) % 4]
		var dist := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
		if dist < menor:
			menor = dist
			melhor = {a = a, b = b, raio = 0.0, nivel = 0, praca = true}
	return melhor

# Onde a reta por `p` cruza a beira da redonda, do lado pra onde `rumo` sai dela. Nulo se passa ao largo.
func cruza(p: Vector2, rumo: Vector2) -> Variant:
	var pe := centro + (p - centro).slide(rumo)
	var meia_corda := raio * raio - pe.distance_squared_to(centro)
	return pe + rumo * sqrt(meia_corda) if meia_corda >= 0.0 else null

# Canto arredondado de um lado da estrada que sai da redonda, da beira da praça até a beira da estrada (GPTÉCO, 26 dez:
# com a tangente, a saída em diagonal deixava vão). `q`: um ponto da beira da estrada; `rumo`: pra onde ela sai;
# `lado`: pra fora dela. O centro do arco fica a `r` da praça e a `r` da estrada.
func canto(q: Vector2, rumo: Vector2, lado: Vector2, r: float, passos: int) -> Array:
	var pontos := []
	var beirada := (q - centro).dot(lado)
	if beirada < raio:
		var c := centro + lado * (beirada + r) + rumo * sqrt((raio + r) * (raio + r) - (beirada + r) * (beirada + r))
		var de := c.angle_to_point(centro)
		var giro_do_arco := angle_difference(de, (-lado).angle())
		for k in passos + 1:
			pontos.append(c + Vector2.from_angle(de + giro_do_arco * k / passos) * r)
		return pontos
	# Quase de raspão, a beira de fora passa ao largo da praça: a ponta da estrada arredonda até ela.
	var folga := beirada - raio
	for k in passos + 1:
		pontos.append(centro + lado * raio + lado * folga * sin(PI * 0.5 * k / passos) - rumo * folga * cos(PI * 0.5 * k / passos))
	return pontos

# O pedaço da beira da redonda entre dois pontos dela, um fio pra dentro: é por onde a peça dos cantos encosta na praça.
func arco_da_beira(de: Vector2, ate: Vector2) -> Array:
	var pontos := []
	var passos := maxi(2, ceili(de.distance_to(ate) / 0.8))
	for k in range(1, passos):
		pontos.append(centro + centro.direction_to(de.lerp(ate, float(k) / passos)) * (raio - 0.03))
	return pontos

# O contorno no mundo, pra recortar o calçamento das estradas.
func contorno() -> PackedVector2Array:
	var pontos := PackedVector2Array()
	if raio > 0.0:
		for i in LADOS:
			pontos.append(mundo(Vector2.from_angle(TAU * i / LADOS) * raio))
		return pontos
	for canto in [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]:
		pontos.append(mundo(canto))
	return pontos

# --- Gente na praça --------------------------------------------------------------------------------

# Onde nascem os três primeiros aldeões, longe da árvore do meio.
func primeiros() -> Array:
	if raio > 0.0:
		return [0.9, 1.6, 2.3].map(func(a): return lugar(a, raio - 2.4))
	return [Vector2.ZERO, Vector2(3, -2), Vector2(-3, 2)].map(func(q): return centro + q)

# Um ponto no mundo pelo rumo (0 = o +u do plano da praça, crescendo pro +v) e a distância do centro.
func lugar(rumo: float, longe: float) -> Vector2:
	return mundo(Vector2.from_angle(rumo) * longe)

# O giro (rotation.y) de um modelo em `p` com a frente (+Z) virada pro centro.
func virado(p: Vector2) -> float:
	var d := p.direction_to(centro)
	return atan2(d.x, d.y)

# Um ponto qualquer dela, a pelo menos `folga` da beira.
func sorteio(folga: float) -> Vector2:
	if raio > 0.0:
		return centro + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * maxf(raio - folga, 0.0)
	var miolo := area.grow(-folga)
	return mundo(Vector2(randf_range(miolo.position.x, miolo.end.x), randf_range(miolo.position.y, miolo.end.y)))

# Células da grade de caminhos em cima dela.
func celulas() -> Array[Vector2i]:
	var lista: Array[Vector2i] = []
	var alcance := ceili(raio) if raio > 0.0 else ceili(area.size.length() * 0.5 + area.get_center().length())
	for x in range(-alcance, alcance + 1):
		for z in range(-alcance, alcance + 1):
			var ponto := Vector2i(centro) + Vector2i(x, z)
			if dentro(Vector2(ponto)):
				lista.append(ponto)
	return lista

# Lugares dos sem-teto, no plano da praça, na ordem em que enchem: os de fora primeiro, a 1,5 m da beira.
# Mapa 1: 10 por fileira a 2,8 m. Mapas 2 e 3: fileiras a `passo`, fora da rua de pedra, alternando a frente
# e o fundo. Redonda: rodas da beira (a 1,1 m dela) pro meio, juntas o bastante pra caberem três em volta da árvore. Quem chama tira os que caem em construção.
func assentos(passo: float) -> Array[Vector2]:
	var lista: Array[Vector2] = []
	if antiga():
		for v in [8.0, -15.0, 5.0, -12.0, 2.0, -9.0, -1.0, -6.0]:
			for k in 10:
				lista.append(Vector2(-12.6 + k * 2.8, v))
		return lista
	if raio > 0.0:
		var r := raio - 1.1
		while r >= passo:
			var gente := int(TAU * r / passo)
			for k in gente:
				lista.append(Vector2.from_angle(TAU * k / gente) * r)
			r -= passo - 0.05
		return lista
	var miolo := area.grow(-1.5)
	var linhas := []
	var v := miolo.end.y
	while v >= miolo.position.y:
		if absf(v) > rua + 0.5:
			linhas.append(v)
		v -= passo
	var ordem := []
	while not linhas.is_empty():
		ordem.append(linhas.pop_front())
		if not linhas.is_empty():
			ordem.append(linhas.pop_back())
	for linha in ordem:
		var u := miolo.position.x
		while u <= miolo.end.x:
			lista.append(Vector2(u, linha))
			u += passo
	return lista

# Pontos em volta dela, no mundo, a `fora` metros da beira e a `passo` um do outro.
func volta(fora: float, passo: float) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	if raio > 0.0:
		var n := maxi(1, int(TAU * (raio + fora) / passo))
		for k in n:
			pontos.append(mundo(Vector2.from_angle(TAU * k / n) * (raio + fora)))
		return pontos
	var borda := area.grow(fora)
	var cantos := [borda.position, Vector2(borda.end.x, borda.position.y), borda.end, Vector2(borda.position.x, borda.end.y)]
	for lado in 4:
		var de: Vector2 = cantos[lado]
		var ate: Vector2 = cantos[(lado + 1) % 4]
		var passos := maxi(1, int(de.distance_to(ate) / passo))
		for k in passos:
			pontos.append(mundo(de.lerp(ate, float(k) / passos)))
	return pontos

# --- Tela inicial ----------------------------------------------------------------------------------

# O meio dela no mundo: na quadrada não é o centro da vila, que fica na rua de pedra.
func meio() -> Vector2:
	return mundo(area.get_center())

# Raio da roda dos figurantes em volta do meio, em duas fileiras (0 e 1). Na praça de 70% a árvore (ou o
# templo) chega mais perto do centro: a roda fica do lado de fora dele.
func roda(fileira: int) -> float:
	if raio > 0.0:
		return raio + 1.2 + 0.4 * fileira
	return 12.5 + fileira if antiga() else 12.3 + 0.4 * fileira
