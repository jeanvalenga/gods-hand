extends RefCounted

# O cocô do Tutu (ideia 34, rodada 4, Jean e GPTÉCO, 29 dez). Uma vez por dia, duas se comeu alguém, ele faz um; depois cheira e
# resolve pela vontade: enterra, come fazendo careta, joga num aldeão ou deixa lá. Some em meio dia ou com chuva; enterrado,
# em um dia, e a chuva não leva. Enquanto está lá, solto ou enterrado, aduba os campos por perto (Jean, 30 dez). Os atos são hábitos como os outros (tutu_habitos.gd); aqui mora o que acontece no chão e nas patas.
#
# Enquanto `ativo()`, o turno do Tutu é daqui (cuidar). Quem interrompe chama tutu.acordar, que larga o cocô no chão. O que está
# no chão não é sólido, não entra em `caixas` e a mão não pega. O que ele jogou voa sozinho em `voo` e sempre acerta.
const Escala = preload("res://escala.gd")
const COCO = preload("res://modelos/tutu/coco.res")
const MONTINHO = preload("res://modelos/tutu/montinho.res")
const ATOS := ["enterrar", "comer_coco", "jogar_coco"]
# Na porta de uma casa com gente (Jean, 29 dez), uma por vez na vila e no máximo uma por dia. É um cocô a mais: não gasta o do
# dia, então enterrar, comer e jogar seguem no ritmo de antes. Quem mora ali fica menos feliz até a chuva lavar ou ele sumir.
const NA_PORTA := "coco_na_porta"
const TIRA := 5.0
# O peso de fazer num cantinho, contra a vontade de ir pra porta: de nascença, metade das vezes.
const NO_CANTO := 0.35
# A partir da porta, pra frente e pro lado: nunca no caminho de quem entra e sai.
const FRENTES := [0.8, 1.2, 0.5]
const LADO := 1.0
const ATRAS := 2.1
const TENTATIVAS := 5
const NO_CHAO := 6
const DURA := 600.0
const MONTINHO_DURA := 1200.0
const NO_MAXIMO_POR_DIA := 2
# De quando amanhece, ou de quando comeu alguém, até dar vontade; e se foi interrompido.
const VONTADE_EM := Vector2(60, 480)
const DE_NOVO_EM := 30.0

const ALCANCE := 45.0
const PERTO := 3.4 * Escala.TUTU
# Cada um aduba até tantos campos crescendo, a até tantos metros da beira deles (campos.COM_ADUBO).
const ADUBA_A := 10.0
const ADUBA_ATE := 3
const JOGA_A := 9.0
const VOO := 0.65
const PRAZO := 45.0
# Quanto dura cada passo: fazer, cheirar o que fez, cavar, comer, a careta e mirar.
const TEMPOS := {encostando = 0.8, fazendo = 3.4, cheirando = 2.4, cavando = 3.2, comendo = 1.4, careta = 3.6, mirando = 0.7}
const POSES := {fazendo = "fazer_coco", cheirando = "cheirar", cavando = "cavar", comendo = "cheirar", careta = "careta"}

var vila: Node3D
# {no, resta} de cada um no chão, do mais velho pro mais novo.
var cocos := []
var montinhos := []
# O que ele jogou: {no, alvo, de, t} ou {}.
var voo := {}

# Quantos ele ainda tem pra fazer, daqui a quanto dá vontade, e o dia da última conta.
var falta := 0
var espera := 0.0
var dia := -1

# {x: o item de `cocos`, casa} do que está na porta de alguém, ou {}; e o dia em que ele fez o último.
var porta := {}
var dia_da_porta := -1

# "" = nada. "procurando", "rondando" e "encostando" (na porta), "fazendo", "saindo", "cheirando", "indo", "levando", "cavando", "comendo", "careta", "cacando" ou "mirando".
var fase := ""
var ato := ""
var resta := 0.0
var prazo := 0.0
var velocidade := 3.2
# O cocô do ato (o item de `cocos`) e, com ele na pata, só o nó.
var qual := {}
# A casa e o lugar do cocô na porta dela, e de onde ele encosta.
var casa: Node3D
var chao := Vector2.INF
var vem := Transform3D.IDENTITY
var na_pata: Node3D
var alvo: Node3D
var onde := Vector2.INF
var conferir_em := 0.0
var arrumar_em := 0.0

func _init(cena: Node3D) -> void:
	vila = cena

func ativo() -> bool:
	return fase != ""

# Já começou de verdade: carinho e tapa valem.
func em_ato() -> bool:
	return ato != "" and fase not in ["", "indo"]

func plano(p: Vector3) -> Vector2:
	return vila.rotinas.plano(p)

# --- O tempo passando -----------------------------------------------------------------------------------

func passar(dt: float) -> void:
	if vila.ciclo.dias != dia:
		dia = vila.ciclo.dias
		falta = maxi(falta, 1)
		espera = sortear(VONTADE_EM)
	espera = maxf(0.0, espera - dt)
	voar(dt)
	if not melados.is_empty():
		correr()
	for lista in [cocos, montinhos]:
		for x in lista.duplicate():
			x.resta -= dt
			if x.resta <= 0.0:
				sumir(x, lista)
	for x in cocos:
		zunir(x.no, dt)
	for c in vila.campos.lista:
		c.adubo = maxf(0.0, c.adubo - dt)
	arrumar_em -= dt
	if arrumar_em <= 0.0:
		arrumar_em = 1.0
		arrumar()
		adubar()
		if not porta.is_empty() and not (no_chao(porta.x) and is_instance_valid(porta.casa) and porta.casa in vila.construcao.prontos):
			# Sem a casa, é um cocô como os outros.
			porta = {}

# Puseram uma obra, uma rua ou um campo em cima, ou o chão mudou de altura.
func arrumar() -> void:
	for lista in [cocos, montinhos]:
		for x in lista.duplicate():
			var solo = vila.solo_em(x.no.position)
			if solo == null or coberto(plano(x.no.position), is_same(lista, montinhos)):
				sumir(x, lista)
			else:
				x.no.position = solo

# Quem aduba quem: do cocô mais velho pro mais novo, enterrado primeiro porque dura mais, cada um fica com os campos mais perto
# que ainda não têm nenhum. Assim um campo nunca soma dois, e o segundo cocô vai pros que sobraram. Sai sempre do que está no
# chão, então o save não guarda nada. Devolve os campos que não tinham e ganharam agora.
func adubar() -> Array:
	var sem: Array = vila.campos.lista.filter(func(c): return c.estagio < vila.campos.DOURADO)
	var novos := []
	var antes := sem.filter(func(c): return c.adubo > 0.0)
	for c in vila.campos.lista:
		c.adubo = 0.0
	for x in montinhos + cocos:
		if sem.is_empty():
			break
		var p := plano(x.no.position)
		var perto: Array = sem.filter(func(c): return c.distancia(p) <= ADUBA_A)
		perto.sort_custom(func(a, b): return a.distancia(p) < b.distancia(p))
		for c in perto.slice(0, ADUBA_ATE):
			c.adubo = x.resta
			sem.erase(c)
			if c not in antes:
				novos.append(c)
	return novos

func cabe(q: Vector2) -> bool:
	return vila.construcao.lugar_de_arvore(q, false)

func coberto(q: Vector2, rua: bool) -> bool:
	if vila.campos.ocupa(q, 0.0) or (rua and vila.construcao.ligado(q, true)):
		return true
	return range(vila.fixos.size()).any(func(i): return i != vila.indice_tutu and vila.fixos[i].has_point(q) and vila.construcao.no_lote(vila.fixos[i], q))

# Um lugar de grama onde ele chega. Já toma o caminho.
func lugar_perto(centro: Vector2, de: float, ate: float) -> Vector2:
	var giro := randf() * TAU
	for i in 24:
		var q := centro + Vector2.from_angle(giro + i * 2.4) * lerpf(de, ate, i / 23.0)
		var solo = vila.solo_em(Vector3(q.x, 0, q.y))
		if solo != null and solo.y > 0.8 and cabe(q) and ir(q):
			return q
	return Vector2.INF

func ir(q: Vector2) -> bool:
	var t = vila.tutu
	if plano(t.corpo.position).distance_to(q) < 1.5:
		return true
	return t.ir(q) and (t.caminho.is_empty() or t.caminho[-1].distance_to(q) < PERTO)

# Comeu alguém: mais um hoje.
func encher() -> void:
	falta = mini(falta + 1, NO_MAXIMO_POR_DIA)
	espera = maxf(espera, sortear(VONTADE_EM) * 0.5)

static func sortear(faixa: Vector2) -> float:
	return randf_range(faixa.x, faixa.y)

# --- No chão --------------------------------------------------------------------------------------------

func criar(malha: Mesh, p: Vector3, giro: float) -> Node3D:
	var n := MeshInstance3D.new()
	n.mesh = malha
	n.position = p
	n.rotation.y = giro
	vila.add_child(n)
	return n

func por_coco(p: Vector3, giro := 0.0, tempo := DURA) -> Dictionary:
	var x := {no = criar(COCO, p, giro), resta = tempo}
	x.no.add_child(enxame())
	juntar(x, cocos)
	return x

func por_montinho(p: Vector3, giro := 0.0, tempo := MONTINHO_DURA) -> void:
	juntar({no = criar(MONTINHO, p, giro), resta = tempo}, montinhos)

func juntar(x: Dictionary, lista: Array) -> void:
	while lista.size() >= NO_CHAO:
		sumir(lista[0], lista)
	lista.append(x)
	# Os campos que ganharam soltam uns pontos dourados da terra.
	for c in adubar():
		if c.plantas:
			vila.campos.brilhar(c)

func sumir(x: Dictionary, lista: Array) -> void:
	tirar(x, lista)
	x.no.set_meta("sumindo", true)
	var some: Tween = x.no.create_tween()
	some.tween_property(x.no, "scale", Vector3.ONE * 0.02, 0.6)
	some.tween_callback(x.no.queue_free)

func tirar(x: Dictionary, lista: Array) -> void:
	var i := lista.find_custom(func(y): return is_same(x, y))
	if i >= 0:
		lista.remove_at(i)
		adubar()

func no_chao(x: Dictionary) -> bool:
	return cocos.any(func(y): return is_same(x, y))

# A chuva lava (milagres.gd).
const LAVA_A := 10.0
func chover(centro: Vector3) -> void:
	for x in cocos.duplicate():
		if plano(x.no.position).distance_to(plano(centro)) < LAVA_A:
			sumir(x, cocos)

# Três mosquinhas dando volta, em sentidos diferentes.
static var mosca: SphereMesh
func enxame() -> Node3D:
	if mosca == null:
		mosca = SphereMesh.new()
		mosca.radius = 0.035
		mosca.height = 0.05
		mosca.radial_segments = 6
		mosca.rings = 3
		var tinta := StandardMaterial3D.new()
		tinta.albedo_color = Color("241c18")
		tinta.roughness = 1.0
		mosca.material = tinta
	var todas := Node3D.new()
	todas.name = "Moscas"
	for i in 3:
		var eixo := Node3D.new()
		eixo.rotation.y = i * 2.1
		var m := MeshInstance3D.new()
		m.mesh = mosca
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(0.42 + 0.12 * i, 0.72 + 0.2 * i, 0)
		eixo.add_child(m)
		todas.add_child(eixo)
	return todas

func zunir(no: Node3D, dt: float) -> void:
	var todas := no.get_node("Moscas")
	for i in 3:
		var eixo: Node3D = todas.get_child(i)
		eixo.rotation.y += dt * [2.6, -3.3, 4.1][i]
		eixo.position.y = 0.09 * sin(eixo.rotation.y * 3.0 + i)

# --- Escolher (tutu.alvo_de) ----------------------------------------------------------------------------

func mais_perto() -> Dictionary:
	var melhor := {}
	var menor := ALCANCE
	for x in cocos:
		if is_same(x, porta.get("x")):
			continue
		var d := plano(x.no.position).distance_to(plano(vila.tutu.corpo.position))
		if d < menor:
			menor = d
			melhor = x
	return melhor

func procurar(a: String) -> Node3D:
	var x := mais_perto()
	if x.is_empty() or vila.rotinas.noite or (a == "jogar_coco" and vitima() == null):
		return null
	return x.no

# Adulto à toa ou andando por aí, a até ALCANCE; nunca criança nem grávida.
func vitima() -> Node3D:
	var perto: Node3D = null
	var menor := ALCANCE
	for m in vila.rotinas.moradores:
		var d: float = vila.tutu.corpo.position.distance_to(m.corpo.position)
		if d < menor and serve(m):
			menor = d
			perto = m.corpo
	return perto

func serve(m) -> bool:
	return m != null and not m.crianca and m.gravida_ate < 0.0 and vila.tutu.na_rua(m)

# --- Na porta dos outros --------------------------------------------------------------------------------

# Quanto tira da felicidade de quem mora em `n`.
func tira(n: Node3D) -> float:
	return TIRA if not porta.is_empty() and is_same(porta.casa, n) and no_chao(porta.x) else 0.0

func com_gente(n: Node3D) -> bool:
	return vila.construcao.reforma_de(n).is_empty() and not vila.rotinas.moradores_da_casa(n).is_empty()

# Escolhe uma casa e já toma o caminho. Nunca na proteção do começo.
func procurar_porta() -> bool:
	if not porta.is_empty() or dia_da_porta == vila.ciclo.dias or vila.animo.protecao > 0.0:
		return false
	var aqui := plano(vila.tutu.corpo.position)
	var casas: Array = vila.construcao.casas_em_ordem().filter(func(n): return aqui.distance_to(plano(n.position)) < ALCANCE and com_gente(n))
	casas.shuffle()
	for n in casas.slice(0, TENTATIVAS):
		var q := na_porta_de(n)
		if q == Vector2.INF:
			continue
		var p := q + frente(n) * ATRAS
		var solo = vila.solo_em(Vector3(p.x, 0, p.y))
		if solo != null and not coberto(p, false) and ir(p):
			casa = n
			chao = q
			onde = p
			return true
	return false

func entrada(n: Node3D) -> Vector2:
	return plano(vila.construcao.ponto_de_uso(n, "entrada").global_position)

func frente(n: Node3D) -> Vector2:
	return plano(n.position).direction_to(entrada(n))

# Na grama ao lado da porta, fora da rua e de outro lote, ou INF.
func na_porta_de(n: Node3D) -> Vector2:
	var f := frente(n)
	for longe in FRENTES:
		for s in [1.0, -1.0]:
			var q: Vector2 = entrada(n) + f * longe + f.orthogonal() * s * LADO
			var solo = vila.solo_em(Vector3(q.x, 0, q.y))
			if solo != null and solo.y > 0.8 and not coberto(q, false) \
					and [Vector2.ZERO, f * 0.4, f.orthogonal() * 0.4, f.orthogonal() * -0.4].all(func(d): return not vila.construcao.ligado(q + d, true)):
				return q
	return Vector2.INF

# O campo mais perto que ainda ganha com adubo, a até `ate` da beira.
func campo_pra_adubar(p: Vector2, ate: float) -> Variant:
	var melhor = null
	var menor := ate
	for c in vila.campos.lista:
		var d: float = c.distancia(p)
		if d <= menor and vila.campos.quer_adubo(c):
			menor = d
			melhor = c
	return melhor

# --- Fazer ----------------------------------------------------------------------------------------------

# O brinquedo do Recanto ele termina antes.
func com_vontade() -> bool:
	return falta > 0 and espera <= 0.0 and vila.recanto.fazendo == "" and not vila.rotinas.noite and not vila.deus.tutu.ajudando and vila.tutu.recente <= 0.0 and vila.tutu.a_toa()

func soltar_o_resto() -> void:
	vila.tutu.vida.largar()
	vila.recanto.largar()
	vila.tutu.parar()

func passo(nova: String) -> void:
	fase = nova
	resta = TEMPOS.get(nova, 0.0)
	if TEMPOS.has(nova):
		vila.tutu.parar()
	vila.tutu.animacao.posar(POSES.get(nova, ""))

func comecar(a: String) -> void:
	var x := mais_perto()
	if x.is_empty():
		return
	soltar_o_resto()
	ato = a
	qual = x
	prazo = PRAZO
	velocidade = 3.2
	passo("indo")
	if not ir(plano(x.no.position)):
		largar()

# Verdadeiro enquanto o turno é daqui.
func cuidar(dt: float) -> bool:
	var t = vila.tutu
	if fase == "":
		if not com_vontade():
			return false
		soltar_o_resto()
		prazo = PRAZO
		velocidade = 4.8
		var h = vila.deus.tutu
		if h.por_peso({NA_PORTA: h.vontade(NA_PORTA)}, NO_CANTO) == NA_PORTA and procurar_porta():
			if h.hesita(NA_PORTA):
				espera = DE_NOVO_EM
				t.vida.ir_ate("desistir", casa)
				casa = null
				return false
			velocidade = 3.2
			passo("rondando")
			return true
		onde = lugar_perto(plano(t.corpo.position), 1.0, 14.0)
		if onde == Vector2.INF:
			espera = DE_NOVO_EM
			return false
		passo("procurando")
	resta -= dt
	prazo -= dt
	if prazo <= 0.0 and fase not in TEMPOS:
		if fase == "saindo":
			acabar()
			return true
		largar()
		return false
	match fase:
		"procurando":
			if t.caminho.is_empty():
				passo("fazendo")
		"rondando":
			if not is_instance_valid(casa) or casa not in vila.construcao.prontos or not com_gente(casa) or coberto(chao, true):
				largar()
			elif t.caminho.is_empty():
				if plano(t.corpo.position).distance_to(onde) < PERTO + 0.6:
					vem = t.corpo.transform
					passo("encostando")
				elif not ir(onde):
					largar()
		"encostando":
			# De costas pra casa.
			var k := smoothstep(0.0, 1.0, 1.0 - clampf(resta / TEMPOS.encostando, 0.0, 1.0))
			var f := chao.direction_to(onde)
			t.por_em(plano(vem.origin).lerp(onde, k), lerp_angle(vem.basis.get_euler().y, atan2(f.x, f.y), k))
			if resta <= 0.0:
				ato = NA_PORTA
				vila.deus.tutu.mandado = false
				vila.deus.tutu.comecou(ato)
				passo("fazendo")
		"saindo":
			if t.caminho.is_empty():
				acabar()
				return true
		"fazendo":
			if resta <= 0.0:
				fez()
		"cheirando":
			if not no_chao(qual):
				largar()
				return false
			virar(qual.no.position, dt)
			if resta <= 0.0:
				largar()
				t.decidir(ATOS)
		"indo":
			if not no_chao(qual):
				# A chuva levou, ou sumiu com o tempo.
				largar()
			elif perto_de(plano(qual.no.position)):
				chegou()
			elif t.caminho.is_empty() and not ir(plano(qual.no.position)):
				largar()
		"levando":
			if t.caminho.is_empty():
				cavar()
		"cavando":
			# De costas pro campo: o montinho fica fora dele.
			if onde != Vector2.INF:
				virar(Vector3(onde.x, 0, onde.y), dt)
			if resta <= 0.0:
				enterrou()
		"comendo":
			if not no_chao(qual):
				largar()
				return false
			virar(qual.no.position, dt)
			if resta <= 0.0:
				tirar(qual, cocos)
				qual.no.queue_free()
				t.animacao.reagir("comer")
				passo("careta")
		"careta":
			if resta <= 0.0:
				acabar()
		"cacando":
			cacar(dt)
		"mirando":
			if not is_instance_valid(alvo) or not serve(t.vida.morador(alvo)):
				passo("cacando")
			else:
				virar(alvo.position, dt)
				if resta <= 0.0:
					jogar()
	return fase != ""

func perto_de(q: Vector2) -> bool:
	return plano(vila.tutu.corpo.position).distance_to(q) < PERTO

func virar(p: Vector3, dt: float) -> void:
	var corpo: Node3D = vila.tutu.corpo
	var d := p - corpo.position
	corpo.rotation.y = rotate_toward(corpo.rotation.y, atan2(d.x, d.z), 6.0 * dt)

# Fica atrás dele, e ele se vira pra cheirar.
func fez() -> void:
	var corpo: Node3D = vila.tutu.corpo
	if ato == NA_PORTA:
		var ali = vila.solo_em(Vector3(chao.x, 0, chao.y))
		porta = {x = por_coco(ali if ali != null else corpo.position, randf() * TAU), casa = casa}
		dia_da_porta = vila.ciclo.dias
		# O do dia ainda vem.
		espera = sortear(VONTADE_EM) * 0.5
		vila.som.tocar("pegar")
		# De fininho, como quem não fez nada.
		passo("saindo")
		prazo = 15.0
		velocidade = 2.4
		# Pra longe da casa, sem passar por cima do que fez.
		var longe := chao.direction_to(onde) * randf_range(8.0, 12.0)
		for giro in [0.0, 0.7, -0.7, 1.3, -1.3]:
			if ir(plano(corpo.position) + longe.rotated(giro)):
				break
		return
	var p := corpo.to_global(Vector3(0, 0, -2.1))
	var solo = vila.solo_em(p)
	falta -= 1
	espera = sortear(VONTADE_EM)
	qual = por_coco(solo if solo != null else corpo.position, randf() * TAU)
	vila.som.tocar("pegar")
	passo("cheirando")

# Do lado do cocô: aqui o ato começa.
func chegou() -> void:
	var t = vila.tutu
	vila.deus.tutu.comecou(ato)
	match ato:
		"comer_coco":
			passo("comendo")
		"enterrar":
			pegar()
			var c = campo_pra_adubar(plano(t.corpo.position), ALCANCE)
			onde = Vector2.INF
			if c != null and c.distancia(plano(t.corpo.position)) > ADUBA_A * 0.5:
				onde = beira(c)
			if onde == Vector2.INF:
				# Sem campo por perto, ou já do lado dele: enterra aqui mesmo.
				cavar()
			else:
				prazo = PRAZO
				velocidade = 3.2
				passo("levando")
		"jogar_coco":
			pegar()
			prazo = PRAZO
			velocidade = 4.8
			alvo = null
			passo("cacando")

# Na grama, pouco depois da beira do campo, do lado de onde ele vem. Já toma o caminho.
func beira(c) -> Vector2:
	var vem: float = (c.local(plano(vila.tutu.corpo.position)) / c.meia).angle()
	for i in 16:
		var a := vem + (i + 1) / 2 * (0.4 if i % 2 == 0 else -0.4)
		var d := Vector2.from_angle(a)
		# Do meio até o retângulo com folga: o que passar primeiro.
		var folga: Vector2 = c.meia + Vector2.ONE * 2.6
		var q: Vector2 = d * minf(folga.x / maxf(absf(d.x), 0.001), folga.y / maxf(absf(d.y), 0.001))
		q = c.centro + q.rotated(-c.giro)
		if cabe(q) and ir(q):
			return q
	return Vector2.INF

func pegar() -> void:
	tirar(qual, cocos)
	na_pata = qual.no
	vila.som.tocar("pegar")

func cavar() -> void:
	var p := plano(vila.tutu.corpo.position)
	var c = campo_pra_adubar(p, ADUBA_A)
	onde = p + (p - c.centro).normalized() * 5.0 if c != null else Vector2.INF
	passo("cavando")

func enterrou() -> void:
	var corpo: Node3D = vila.tutu.corpo
	var solo = vila.solo_em(corpo.to_global(Vector3(0, 0, 1.9)))
	var p: Vector3 = solo if solo != null else corpo.position
	na_pata.queue_free()
	na_pata = null
	por_montinho(p, corpo.rotation.y)
	vila.construcao.demolicao.poeira(p, 0.7)
	acabar()

func cacar(dt: float) -> void:
	var t = vila.tutu
	conferir_em -= dt
	if not is_instance_valid(alvo) or not serve(t.vida.morador(alvo)):
		alvo = vitima()
		conferir_em = 0.0
		if alvo == null:
			largar()
			return
	if plano(t.corpo.position).distance_to(plano(alvo.position)) < JOGA_A:
		passo("mirando")
	elif conferir_em <= 0.0:
		conferir_em = 0.3
		if not ir(plano(alvo.position)):
			largar()

func jogar() -> void:
	var t = vila.tutu
	voo = {no = na_pata, alvo = alvo, de = na_pata.position, t = 0.0}
	na_pata = null
	t.animacao.reagir("lancar")
	vila.som.tocar("pegar")
	acabar()

# Vai até onde a pessoa estiver. Se ela saiu do mundo antes, cai onde estava.
func voar(dt: float) -> void:
	if voo.is_empty():
		return
	voo.t += dt / VOO
	if is_instance_valid(voo.alvo):
		voo.para = voo.alvo.position + Vector3.UP * 0.9
	var para: Vector3 = voo.get("para", voo.de)
	var k := minf(voo.t, 1.0)
	voo.no.position = voo.de.lerp(para, k) + Vector3.UP * 6.0 * k * (1.0 - k)
	voo.no.rotation.x += 9.0 * dt
	if k < 1.0:
		return
	var foi := voo
	voo = {}
	foi.no.queue_free()
	respingar(para)
	var m = vila.tutu.vida.morador(foi.alvo) if is_instance_valid(foi.alvo) else null
	# Pego pela mão, recolhido ou grávida no meio segundo do voo (GPTÉCO, 29 dez): só suja.
	if not serve(m) or not m.corpo.visible:
		return
	var rumo := Vector2(para.x - foi.de.x, para.z - foi.de.z).normalized() * 6.0
	vila.animo.assustar_do_tutu("cocada", m.corpo)
	var tranco := Vector3(rumo.x, -vila.rotinas.QUEDA_MINIMA, rumo.y)
	if vila.rotinas.derrubar(m, tranco):
		vila.vida.levar_arremesso(m, tranco, true)
		melados.append(m)

func respingar(p: Vector3) -> void:
	var gotas: CPUParticles3D = preload("res://particulas.gd").new().particulas("6b3a20", 0.35, 2.6)
	gotas.amount = 18
	gotas.one_shot = true
	gotas.explosiveness = 0.9
	gotas.spread = 80
	gotas.gravity = Vector3(0, -9, 0)
	gotas.position = p
	gotas.finished.connect(gotas.queue_free)
	vila.add_child(gotas)
	gotas.emitting = true
	vila.som.tocar("tapa")

# Levantou, corre dele.
var melados := []
func correr() -> void:
	for m in melados.duplicate():
		if not is_instance_valid(m.corpo) or m not in vila.rotinas.moradores:
			melados.erase(m)
		elif m.estado != "caido":
			melados.erase(m)
			vila.rotinas.correr_da_mao(m, plano(vila.tutu.corpo.position))

func acabar() -> void:
	var a := ato
	limpar()
	vila.tutu.animacao.posar("")
	vila.tutu.parar()
	vila.tutu.terminou(a)

func limpar() -> void:
	fase = ""
	ato = ""
	qual = {}
	alvo = null
	casa = null

# Para tudo. O que está na pata fica no chão.
func largar() -> void:
	if fase == "":
		return
	if fase in ["procurando", "rondando", "encostando", "fazendo"]:
		espera = DE_NOVO_EM
	var fugia := fase == "saindo"
	if na_pata:
		var solo = vila.solo_em(vila.tutu.corpo.to_global(Vector3(0, 0, 1.9)))
		na_pata.position = solo if solo != null else vila.tutu.corpo.position
		na_pata.rotation = Vector3(0, na_pata.rotation.y, 0)
		juntar(qual, cocos)
		na_pata = null
	limpar()
	vila.tutu.animacao.posar("")
	vila.tutu.parar()
	if fugia:
		# Já estava feito: conta, e ainda dá pra ensinar.
		vila.deus.tutu.fez(NA_PORTA)
		if not vila.deus.tutu.ajudando:
			vila.tutu.abrir_janela()

# Depois de andar e mexer os braços.
func acompanhar() -> void:
	if na_pata == null:
		return
	if fase == "cavando":
		# Afunda na terra, na frente dele.
		var solo = vila.solo_em(vila.tutu.corpo.to_global(Vector3(0, 0, 1.9)))
		na_pata.position = (solo if solo != null else vila.tutu.corpo.position) - Vector3.UP * 0.85 * (1.0 - resta / TEMPOS.cavando)
		return
	na_pata.position = vila.tutu.animacao.pata() - Vector3.UP * 0.1
	na_pata.rotation = Vector3(0, vila.tutu.corpo.rotation.y, 0)

# Não conta o que ele vai fazer com ele.
func no_cartao() -> String:
	return "TUTU_FAZENDO_COCO" if fase in ["procurando", "rondando", "encostando", "fazendo"] else "TUTU_SAINDO" if fase == "saindo" else "TUTU_ENTERRANDO" if fase == "cavando" else "TUTU_COM_CARETA" if fase == "careta" else "TUTU_COM_COCO"

func olhar() -> Vector3:
	if fase in ["cacando", "mirando"] and is_instance_valid(alvo):
		return alvo.position + Vector3.UP
	return qual.no.position if fase == "indo" and is_instance_valid(qual.no) else Vector3.INF

# --- Save -----------------------------------------------------------------------------------------------

# O que está na pata volta no chão, do lado dele: o ato ele esquece. O que está no ar já foi jogado, e some.
func dados() -> Dictionary:
	var lista := cocos.map(func(x): return [x.no.position, x.no.rotation.y, x.resta])
	if na_pata:
		var solo = vila.solo_em(vila.tutu.corpo.to_global(Vector3(0, 0, 1.9)))
		lista.append([solo if solo != null else vila.tutu.corpo.position, 0.0, qual.get("resta", DURA)])
	var d := {cocos = lista.slice(-NO_CHAO), montinhos = montinhos.map(func(x): return [x.no.position, x.no.rotation.y, x.resta]),
		falta = falta, espera = espera, dia = dia, dia_da_porta = dia_da_porta}
	var i := cocos.find_custom(func(x): return is_same(x, porta.get("x"))) - maxi(0, lista.size() - NO_CHAO)
	if not porta.is_empty() and i >= 0:
		d.porta = i
	return d

static func numero(x, ate: float) -> bool:
	return x is float and is_finite(x) and x >= 0.0 and x <= ate

static func valido(d: Variant) -> bool:
	if not d is Dictionary or not d.get("falta") is int or d.falta < 0 or d.falta > NO_MAXIMO_POR_DIA or not d.get("dia") is int or not numero(d.get("espera"), VONTADE_EM.y):
		return false
	for par in [["cocos", DURA], ["montinhos", MONTINHO_DURA]]:
		var lista = d.get(par[0])
		if not lista is Array or lista.size() > NO_CHAO:
			return false
		if not lista.all(func(x): return x is Array and x.size() == 3 and x[0] is Vector3 and x[0].is_finite() and x[1] is float and is_finite(x[1]) and numero(x[2], par[1])):
			return false
	return d.get("dia_da_porta", -1) is int and d.get("porta", 0) is int and (not d.has("porta") or (d.porta >= 0 and d.porta < d.cocos.size()))

func carregar(d: Dictionary) -> void:
	if d.is_empty():
		return
	falta = d.falta
	espera = d.espera
	dia = d.dia
	for x in d.cocos:
		por_coco(x[0], x[1], x[2])
	dia_da_porta = d.get("dia_da_porta", -1)
	if d.has("porta"):
		# De que casa é: a da porta mais perto dele.
		var x: Dictionary = cocos[d.porta]
		var p := plano(x.no.position)
		var casas: Array = vila.construcao.casas_em_ordem().filter(func(n): return entrada(n).distance_to(p) < 2.5)
		casas.sort_custom(func(a, b): return entrada(a).distance_to(p) < entrada(b).distance_to(p))
		if not casas.is_empty():
			porta = {x = x, casa = casas[0]}
	for x in d.montinhos:
		por_montinho(x[0], x[1], x[2])
