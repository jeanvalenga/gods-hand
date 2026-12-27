extends RefCounted

# A praça da vila (ideia 25): um círculo, com o centro, o giro e o raio guardados na cidade (cidade.praca) e no save. Toda
# conta que depende da forma dela sai daqui; nada fora deste arquivo compara com a beira da praça.
# "Plano da praça" (uv) é o chão visto do centro dela, desgirado.

const GIRO := 0.55

# O contorno é um polígono por dentro do círculo (sobra de 2 cm em 9 m de raio), pra estrada recortada por ele entrar por
# baixo do piso, sem vão.
const LADOS := 48
const RAIO_DA_NOVA := 9.0

# Rodada 4: onde a semente pode ser plantada (Jean, 26 e 27 dez), um círculo no meio da ilha. A praça tem de caber
# inteira nele, então a árvore anda até 11 m pra cada lado do meio. Ilha nova põe a dela, e só entra no jogo se todos os
# pontos passarem na semente_test.
const REGIAO := {centro = Vector2(6, 24), raio = 20.0}

var centro: Vector2 = REGIAO.centro
var giro := GIRO
var raio := RAIO_DA_NOVA

static func redonda(onde: Vector2, de_raio: float, girada := GIRO) -> RefCounted:
	var nova: RefCounted = new()
	nova.centro = onde
	nova.raio = de_raio
	nova.giro = girada
	return nova

# --- Save ------------------------------------------------------------------------------------------

func dados() -> Dictionary:
	return {centro = centro, giro = giro, raio = raio}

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

func mundo(uv: Vector2) -> Vector2:
	return centro + uv.rotated(-giro)

func plano(p: Vector2) -> Vector2:
	return (p - centro).rotated(giro)

# --- Dentro, fora e a beira ------------------------------------------------------------------------

# folga > 0: tanto pra dentro da beira. folga < 0: até tanto pra fora dela.
func dentro(p: Vector2, folga := 0.0) -> bool:
	return p.distance_to(centro) <= raio - folga

# Metros de um ponto de fora até a beira; 0 dentro dela.
func distancia(p: Vector2) -> float:
	return maxf(p.distance_to(centro) - raio, 0.0)

# Metros até a beira, negativos dentro da praça.
func margem(p: Vector2) -> float:
	return p.distance_to(centro) - raio

# Onde a estrada que vem de `p`, de fora, para: `entra` metros pra dentro da beira.
func encosto(p: Vector2, entra: float) -> Vector2:
	return centro + centro.direction_to(p) * (raio - entra)

# De onde sai a estrada: `ENTRA` metros pra dentro da beira, no ponto dela mais perto de `p`, que pode estar dentro ou fora.
const ENTRA := 0.5
func borda(p: Vector2) -> Vector2:
	return lugar(0.0, raio - ENTRA) if p.is_equal_approx(centro) else encosto(p, ENTRA)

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
	return direcao.normalized().dot(p.direction_to(centro))

# Direção da porta de um prédio de fora virado pra praça.
func frente(p: Vector2) -> Vector2:
	return p.direction_to(centro)

# Eixo de que saem os encaixes de 45° e 90° da estrada puxada em `p`.
func eixo(p: Vector2) -> Vector2:
	return centro.direction_to(p) if not p.is_equal_approx(centro) else Vector2.RIGHT.rotated(-giro)

# A beira mais perto do ponto, como uma via de raio zero: a tangente.
func beira(p: Vector2) -> Dictionary:
	var fora := eixo(p)
	var ali := centro + fora * raio
	var ao_longo := fora.orthogonal() * raio
	return {a = ali - ao_longo, b = ali + ao_longo, raio = 0.0, nivel = 0, praca = true}

# Onde a reta por `p` cruza a beira, do lado pra onde `rumo` sai dela. Nulo se passa ao largo.
func cruza(p: Vector2, rumo: Vector2) -> Variant:
	var pe := centro + (p - centro).slide(rumo)
	var meia_corda := raio * raio - pe.distance_squared_to(centro)
	return pe + rumo * sqrt(meia_corda) if meia_corda >= 0.0 else null

# Canto arredondado de um lado da estrada que sai da praça, da beira da praça até a beira da estrada (GPTÉCO, 26 dez:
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

# O pedaço da beira entre dois pontos dela, um fio pra dentro: é por onde a peça dos cantos encosta na praça.
func arco_da_beira(de: Vector2, ate: Vector2) -> Array:
	var pontos := []
	var passos := maxi(2, ceili(de.distance_to(ate) / 0.8))
	for k in range(1, passos):
		pontos.append(centro + centro.direction_to(de.lerp(ate, float(k) / passos)) * (raio - 0.03))
	return pontos

# O contorno no mundo, pra recortar o calçamento das estradas.
func contorno() -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for i in LADOS:
		pontos.append(mundo(Vector2.from_angle(TAU * i / LADOS) * raio))
	return pontos

# --- Gente na praça --------------------------------------------------------------------------------

# Onde nascem os três primeiros aldeões, longe da árvore do meio.
func primeiros() -> Array:
	return [0.9, 1.6, 2.3].map(func(a): return lugar(a, raio - 2.4))

# Um ponto no mundo pelo rumo (0 = o +u do plano da praça, crescendo pro +v) e a distância do centro.
func lugar(rumo: float, longe: float) -> Vector2:
	return mundo(Vector2.from_angle(rumo) * longe)

# O giro (rotation.y) de um modelo em `p` com a frente (+Z) virada pro centro.
func virado(p: Vector2) -> float:
	var d := p.direction_to(centro)
	return atan2(d.x, d.y)

# Um ponto qualquer dela, a pelo menos `folga` da beira.
func sorteio(folga: float) -> Vector2:
	return centro + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * maxf(raio - folga, 0.0)

# Células da grade de caminhos em cima dela.
func celulas() -> Array[Vector2i]:
	var lista: Array[Vector2i] = []
	var alcance := ceili(raio)
	for x in range(-alcance, alcance + 1):
		for z in range(-alcance, alcance + 1):
			var ponto := Vector2i(centro) + Vector2i(x, z)
			if dentro(Vector2(ponto)):
				lista.append(ponto)
	return lista

# Lugares dos sem-teto, no plano da praça, na ordem em que enchem: rodas da beira (a 1,1 m dela) pro meio, juntas o
# bastante pra caberem três em volta da árvore. Quem chama tira os que caem em construção.
func assentos(passo: float) -> Array[Vector2]:
	var lista: Array[Vector2] = []
	var r := raio - 1.1
	while r >= passo:
		var gente := int(TAU * r / passo)
		for k in gente:
			lista.append(Vector2.from_angle(TAU * k / gente) * r)
		r -= passo - 0.05
	return lista

# Pontos em volta dela, no mundo, a `fora` metros da beira e a `passo` um do outro.
func volta(fora: float, passo: float) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	var n := maxi(1, int(TAU * (raio + fora) / passo))
	for k in n:
		pontos.append(mundo(Vector2.from_angle(TAU * k / n) * (raio + fora)))
	return pontos

# --- Tela inicial ----------------------------------------------------------------------------------

# Raio da roda dos figurantes em volta do meio, em duas fileiras (0 e 1).
func roda(fileira: int) -> float:
	return raio + 1.2 + 0.4 * fileira
