extends RefCounted

# A fileira de casas numa rua com curva (Jean, 26 dez): onde a casa para, pra que lado ela vira e o vão até a do lado.
# A rua chega aqui em pedaços retos. Eles são emendados pela ponta, suavizados, e a fileira é a linha por onde o meio
# da casa anda, de um lado da rua, na mesma distância da beirada que na reta.
# Rua reta não passa por aqui: `construcao.ima_da_rua` só chama com uma curva por perto (`curva_perto`).

const PASSO := 0.25
# Metros de rua emendados pra cada lado do pedaço debaixo do molde: o bastante pra casa do lado e a dobra antes dela.
const ALCANCE := 14.0
# Dobra a menos disso do molde, pela rua, já conta como curva.
const PERTO := 10.0
const DOBRA := deg_to_rad(0.5)
# Meia janela da média que arredonda as emendas, em metros.
const SUAVE := 1.2
# A fileira só fica mais perto da rua do que na reta até este tanto (a média corta o bico da dobra por dentro).
const SOBRA := 0.1
# Num cruzamento a fileira segue pela rua que continua quase reto; numa emenda só, até uma dobra fechada.
const DOBRA_NO_CRUZAMENTO := deg_to_rad(45.0)
const DOBRA_NA_EMENDA := deg_to_rad(120.0)
# O molde só troca de lugar por um que esteja mais perto do mouse por esta folga, pra não ficar pulando na divisa.
const TEIMOSIA := 0.35
const NO_EIXO := 0.2
# Casa fora da fileira por mais que isso não conta como vizinha (a mesma folga da rua reta).
const FORA_DA_FILEIRA := 0.8

var c
# Muda a cada via posta ou tirada (construcao.indexar_via): a rua guardada abaixo se refaz.
var versao := 0
var guardada := {}
# Da última vez: o ponto da fileira mais perto do mouse e onde o molde ficou. INF se não houve.
var livre_antes := Vector2.INF
var ultimo := Vector2.INF

func _init(construcao) -> void:
	c = construcao

func mudou() -> void:
	versao += 1

func esquecer() -> void:
	livre_antes = Vector2.INF
	ultimo = Vector2.INF

# --- A rua -----------------------------------------------------------------------------------------

# A rua que passa por esta via: {pontos, dobras (metros do começo), via_em (onde a via começa e acaba), filas}.
func rua_de(via: Dictionary) -> Dictionary:
	if not guardada.is_empty() and guardada.versao == versao and is_same(guardada.via, via):
		return guardada
	var pontos := PackedVector2Array([via.a, via.b])
	var usadas := [via]
	crescer(pontos, usadas, via)
	var depois := comprimento(pontos)
	pontos.reverse()
	crescer(pontos, usadas, via)
	pontos.reverse()
	var antes := comprimento(pontos) - depois
	var dobras := PackedFloat32Array()
	var arco := 0.0
	for i in range(1, pontos.size() - 1):
		arco += pontos[i - 1].distance_to(pontos[i])
		if absf((pontos[i] - pontos[i - 1]).angle_to(pontos[i + 1] - pontos[i])) > DOBRA:
			dobras.append(arco)
	guardada = {via = via, versao = versao, pontos = pontos, dobras = dobras, antes = antes, filas = {}}
	return guardada

static func comprimento(pontos: PackedVector2Array) -> float:
	var soma := 0.0
	for i in range(1, pontos.size()):
		soma += pontos[i - 1].distance_to(pontos[i])
	return soma

# Emenda pedaços na ponta final de `pontos` até ALCANCE metros.
func crescer(pontos: PackedVector2Array, usadas: Array, via: Dictionary) -> void:
	var feito := 0.0
	while feito < ALCANCE:
		var ponta := pontos[-1]
		var rumo := ponta - pontos[-2]
		var ligadas := []
		for outra in c.setores_vias.get(Vector2i((ponta / c.SETOR_VIA).floor()), []):
			if outra.a.distance_to(outra.b) < 0.02 or usadas.any(func(u): return is_same(u, outra)):
				continue
			for lado in [[outra.a, outra.b], [outra.b, outra.a]]:
				if ponta.distance_to(lado[0]) < 0.05:
					ligadas.append({via = outra, ate = lado[1], dobra = absf(rumo.angle_to(lado[1] - lado[0]))})
					break
		if ligadas.is_empty():
			return
		ligadas.sort_custom(func(x, y): return x.dobra < y.dobra)
		var escolhida: Dictionary = ligadas[0]
		if escolhida.dobra > (DOBRA_NA_EMENDA if ligadas.size() == 1 else DOBRA_NO_CRUZAMENTO) or absf(escolhida.via.raio - via.raio) > 0.01:
			return
		usadas.append(escolhida.via)
		pontos.append(escolhida.ate)
		feito += ponta.distance_to(escolhida.ate)

# Há curva perto deste ponto da via?
func curva_perto(via: Dictionary, q: Vector2) -> bool:
	var rua := rua_de(via)
	var aqui: float = rua.antes + q.distance_to(via.a)
	for onde in rua.dobras:
		if absf(onde - aqui) < PERTO:
			return true
	return false

# --- A fileira -------------------------------------------------------------------------------------

# A linha do meio das casas de um lado (1 = esquerda de quem segue `pontos`, na conta de `orthogonal`):
# {pos, porta (pra onde a porta olha), arco}. Um salto em `arco` separa partes que não se ligam.
const SALTO := 100.0
func fila(rua: Dictionary, lado: float, certo: float) -> Dictionary:
	var chave := Vector2(lado, certo)
	if rua.filas.has(chave):
		return rua.filas[chave]
	var pontos: PackedVector2Array = rua.pontos
	var meio := amaciar(repartir(pontos))
	var pos := PackedVector2Array()
	var fora := PackedVector2Array()
	for i in meio.size():
		var eixo := (meio[mini(i + 1, meio.size() - 1)] - meio[maxi(i - 1, 0)]).normalized()
		var normal := eixo.orthogonal() * lado
		var p := meio[i] + normal * certo
		var falta := certo - SOBRA - distancia(p, pontos)
		if falta > 0.0:
			# Por fora da dobra, afasta até o lugar; por dentro de uma dobra fechada o ponto está em cima da outra
			# perna da rua, e não existe lugar ali.
			p += normal * minf(falta, 0.5)
			if distancia(p, pontos) < certo - SOBRA - 0.05:
				continue
		pos.append(p)
		fora.append(normal)
	var arco := PackedFloat32Array()
	for i in pos.size():
		var andou := 0.0 if i == 0 else pos[i - 1].distance_to(pos[i])
		arco.append(0.0 if i == 0 else arco[i - 1] + (andou if andou < 1.0 else SALTO))
	# A casa vira aos poucos na quina de dentro.
	var porta := PackedVector2Array()
	for i in pos.size():
		var soma := fora[i]
		for k in range(1, 5):
			if i - k >= 0 and i + k < pos.size() and arco[i + k] - arco[i - k] < SALTO:
				soma += fora[i - k] + fora[i + k]
		porta.append(-soma.normalized())
	var feita := {pos = pos, porta = porta, arco = arco}
	rua.filas[chave] = feita
	return feita

static func repartir(pontos: PackedVector2Array) -> PackedVector2Array:
	var total := comprimento(pontos)
	var n := maxi(2, ceili(total / PASSO))
	var passo := total / n
	var saida := PackedVector2Array([pontos[0]])
	var i := 1
	var antes := 0.0
	for k in range(1, n):
		var alvo := passo * k
		while i < pontos.size() - 1 and antes + pontos[i - 1].distance_to(pontos[i]) < alvo:
			antes += pontos[i - 1].distance_to(pontos[i])
			i += 1
		saida.append(pontos[i - 1] + pontos[i - 1].direction_to(pontos[i]) * (alvo - antes))
	saida.append(pontos[-1])
	return saida

# Média numa janela de SUAVE pra cada lado, menor perto das pontas. Trecho reto sai igual.
static func amaciar(pontos: PackedVector2Array) -> PackedVector2Array:
	var janela := int(SUAVE / PASSO)
	var soma := PackedVector2Array([Vector2.ZERO])
	for p in pontos:
		soma.append(soma[-1] + (p - pontos[0]))
	var saida := PackedVector2Array()
	for i in pontos.size():
		var k := mini(janela, mini(i, pontos.size() - 1 - i))
		saida.append(pontos[0] + (soma[i + k + 1] - soma[i - k]) / (2 * k + 1))
	return saida

static func distancia(p: Vector2, pontos: PackedVector2Array) -> float:
	var menor := INF
	for i in range(1, pontos.size()):
		menor = minf(menor, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, pontos[i - 1], pontos[i])))
	return sqrt(menor)

# --- Onde a casa para ------------------------------------------------------------------------------

# O lugar da fileira mais perto de `p`: {pos, porta, arco, longe}, ou vazio. Com `perto_de`, só até 1 m dali.
static func achar(f: Dictionary, p: Vector2, perto_de := Vector2.INF) -> Dictionary:
	var menor := INF
	var melhor := {}
	for i in range(1, f.pos.size()):
		if f.arco[i] - f.arco[i - 1] >= SALTO:
			continue
		var q := Geometry2D.get_closest_point_to_segment(p, f.pos[i - 1], f.pos[i])
		var d := p.distance_to(q)
		if d < menor and (perto_de == Vector2.INF or q.distance_to(perto_de) < 1.0):
			menor = d
			melhor = {i = i, q = q}
	if melhor.is_empty():
		return {}
	var achado := entre(f, melhor.i, inverse_lerp(0.0, maxf(f.pos[melhor.i - 1].distance_to(f.pos[melhor.i]), 0.0001), f.pos[melhor.i - 1].distance_to(melhor.q)))
	achado.longe = menor
	return achado

static func entre(f: Dictionary, i: int, t: float) -> Dictionary:
	return {pos = f.pos[i - 1].lerp(f.pos[i], t), porta = f.porta[i - 1].lerp(f.porta[i], t).normalized(), arco = lerpf(f.arco[i - 1], f.arco[i], t)}

# Vão entre dois lotes quadrados girados, da quina de um até a parede do outro; 0 se um entra no outro.
static func vao(p: Vector2, porta_p: Vector2, hp: float, q: Vector2, porta_q: Vector2, hq: float) -> float:
	if p.distance_to(q) < hp + hq:
		return 0.0
	var menor := INF
	for par in [[p, porta_p, hp, q, porta_q, hq], [q, porta_q, hq, p, porta_p, hp]]:
		var u: Vector2 = par[1]
		var v := u.orthogonal()
		for canto in [u + v, u - v, -u + v, -u - v]:
			var d: Vector2 = par[0] + canto * par[2] - par[3]
			var fora := Vector2(absf(d.dot(par[4])) - par[5], absf(d.dot(par[4].orthogonal())) - par[5]).max(Vector2.ZERO)
			menor = minf(menor, fora.length())
	return menor

# As casas em volta: [{pos, porta, meio}], prontas e em obra.
func casas_perto(p: Vector2, longe: float) -> Array:
	var lista := []
	for predio: Node3D in c.prontos:
		if is_instance_valid(predio) and c.plano3(predio.position).distance_to(p) < longe and c.ficha_de(predio).espacar:
			lista.append(casa(predio, c.ficha_de(predio)))
	for o in c.obras:
		if c.fichas.has(o.tipo) and c.fichas[o.tipo].espacar and c.plano3(o.modelo.position).distance_to(p) < longe:
			lista.append(casa(o.modelo, c.fichas[o.tipo]))
	return lista

func casa(predio: Node3D, ficha) -> Dictionary:
	return {pos = c.plano3(predio.position), porta = Vector2(sin(predio.rotation.y), cos(predio.rotation.y)), meio = ficha.raio_mundo()}

# [centro, giro, vizinhas, apertado] pro molde de casa com o mouse em `mouse`, na rua desta via, ou null se não há
# fileira ali. `apertado`: ao lado de outra casa e sem lugar com o vão certo dentro do alcance.
func lugar(via: Dictionary, mouse: Vector2, hm: float, certo: float) -> Variant:
	var rua := rua_de(via)
	var desvio := desvio_de(rua.pontos, mouse)
	# Em cima do eixo não há lado: fica no de antes.
	if ultimo != Vector2.INF and absf(desvio) < NO_EIXO:
		desvio = desvio_de(rua.pontos, ultimo)
	if absf(desvio) < 0.05:
		return null
	var lado := signf(desvio)
	var f := fila(rua, lado, certo)
	var livre := achar(f, mouse)
	if livre.is_empty():
		return null
	if livre_antes != Vector2.INF:
		var ali := achar(f, mouse, livre_antes)
		if not ali.is_empty() and ali.longe < livre.longe + TEIMOSIA:
			livre = ali
	# Por dentro de uma quina a fileira começa longe do vértice: além do alcance do ímã, o molde fica solto.
	if livre.longe > c.ALCANCE_DO_IMA:
		return null
	livre_antes = livre.pos
	var vizinhas := []
	for v in casas_perto(livre.pos, c.ESPACO_ENTRE_CASAS + c.ALCANCE_DO_IMA + 4.0):
		var nela := achar(f, v.pos)
		if nela.longe <= FORA_DA_FILEIRA:
			v.arco = nela.arco
			vizinhas.append(v)
	var escolhido := livre
	var menor := INF
	var apertado := false
	for v in vizinhas:
		apertado = apertado or vao(livre.pos, livre.porta, hm, v.pos, v.porta, v.meio) < vao_certo(hm, v) - 0.02
		for sentido in [1, -1]:
			var vaga := vaga_ao_lado(f, v, sentido, hm, livre.arco)
			if vaga.is_empty():
				continue
			var custo := absf(vaga.arco - livre.arco)
			if ultimo.distance_to(vaga.pos) < 0.3:
				custo -= TEIMOSIA
			if custo > c.ALCANCE_DO_IMA:
				continue
			# Primeiro as vagas com o vão certo pra todas; sem nenhuma, a que não encosta na outra, como na rua reta.
			for outra in vizinhas:
				if vao(vaga.pos, vaga.porta, hm, outra.pos, outra.porta, outra.meio) < vao_certo(hm, outra) - 0.02:
					custo += SALTO
			if custo < menor and c.cabe_na_rua(vaga.pos, giro_de(vaga.porta), hm, vizinhas):
				menor = custo
				escolhido = vaga
	ultimo = escolhido.pos
	return [escolhido.pos, giro_de(escolhido.porta), vizinhas, apertado and menor == INF]

func vao_certo(hm: float, vizinha: Dictionary) -> float:
	return c.ESPACO_ENTRE_CASAS - hm - vizinha.meio

static func giro_de(porta: Vector2) -> float:
	return atan2(porta.x, porta.y)

# O primeiro lugar da fileira, andando da vizinha pra um lado, em que as quinas mais próximas guardam o vão da reta.
func vaga_ao_lado(f: Dictionary, v: Dictionary, sentido: int, hm: float, ate: float) -> Dictionary:
	var certo := vao_certo(hm, v)
	var minimo: float = certo + hm + v.meio
	var i: int = f.arco.bsearch(v.arco)
	if sentido < 0:
		i -= 1
	while i >= 0 and i < f.pos.size():
		var anterior: int = i - sentido
		if absf(f.arco[i] - v.arco) >= SALTO or (f.arco[i] - ate) * sentido > c.ALCANCE_DO_IMA + 0.5:
			return {}
		if anterior >= 0 and anterior < f.pos.size() and f.pos[i].distance_to(v.pos) >= minimo - 0.001 and vao(f.pos[i], f.porta[i], hm, v.pos, v.porta, v.meio) >= certo:
			var a := 0.0
			var b := 1.0
			for k in 9:
				var t := (a + b) * 0.5
				var teste := entre(f, maxi(i, anterior), t if sentido > 0 else 1.0 - t)
				if vao(teste.pos, teste.porta, hm, v.pos, v.porta, v.meio) >= certo:
					b = t
				else:
					a = t
			return entre(f, maxi(i, anterior), b if sentido > 0 else 1.0 - b)
		i += sentido
	return {}

# Metros do eixo da rua até o ponto, de través, com o sinal do lado; 0 em cima dele ou além da ponta, na direção dela.
static func desvio_de(pontos: PackedVector2Array, p: Vector2) -> float:
	var menor := INF
	var soma := 0.0
	for i in range(1, pontos.size()):
		var q := Geometry2D.get_closest_point_to_segment(p, pontos[i - 1], pontos[i])
		var d := p.distance_to(q)
		var de_lado := (p - q).dot((pontos[i] - pontos[i - 1]).normalized().orthogonal())
		if d < menor - 0.001:
			menor = d
			soma = de_lado
		elif d < menor + 0.001:
			# Na ponta de uma dobra os dois pedaços empatam: os dois lados somados acertam.
			soma += de_lado
	return soma
