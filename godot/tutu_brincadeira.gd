extends RefCounted

# O brinquedo jogado longe (Jean, 29 dez): o Tutu joga o novelo ou o peixe pra fora do recanto, corre atrás, brinca lá mesmo e
# traz de volta. Caiu no mar, em cima de prédio ou onde ele não chega, o brinquedo reaparece no recanto. Qualquer coisa que tire
# o Tutu daqui (chamado, tapa, ajuda, recanto demolido) também devolve o brinquedo na hora: ele nunca se perde, e no save está
# sempre no lugar dele. No ar e no chão ele não encosta em ninguém nem em nada.
const Brinquedo = preload("res://brinquedo.gd")
const LONGE := Vector2(11, 24)
const VOO := Vector2(0.7, 0.045)
const PEGA_A := 3.0
const ENCOSTAR := 0.6
const DURA := Vector2(8, 13)
const NO_MAXIMO := 75.0
const TENTATIVAS := 4

var vila: Node3D
var brinquedo: Brinquedo
# "" = nenhum, "voando", "atras", "chegando", "brincando" ou "trazendo".
var fase := ""
var resta := 0.0
var prazo := 0.0
var tentou := 0
var de := Vector3.ZERO
var para := Vector3.ZERO
var dura := 1.0
var saida := Transform3D.IDENTITY

func _init(cena: Node3D) -> void:
	vila = cena

func ativa() -> bool:
	return fase != ""

func plano(p: Vector3) -> Vector2:
	return vila.rotinas.plano(p)

# Chamado pelo recanto, com ele de frente pro brinquedo.
func jogar(b: Brinquedo) -> void:
	var t = vila.tutu
	brinquedo = b
	vila.recanto.largar()
	fase = "voando"
	resta = 0.0
	prazo = NO_MAXIMO
	tentou = 0
	b.no.reparent(vila)
	de = b.no.position
	var q := plano(de) + Vector2.from_angle(randf() * TAU) * randf_range(LONGE.x, LONGE.y)
	var solo = vila.solo_em(Vector3(q.x, 0, q.y))
	para = solo if solo != null else Vector3(q.x, -0.8, q.y)
	dura = VOO.x + VOO.y * de.distance_to(para)
	t.animacao.reagir("lancar")

# Ele chega até ali? Já toma o caminho.
func alcanca() -> bool:
	var q := plano(para)
	if para.y <= 0.0 or vila.predio_embaixo(q, 0.4) != null or vila.recanto.predio == null:
		return false
	var t = vila.tutu
	if plano(t.corpo.position).distance_to(q) < PEGA_A:
		return true
	return t.ir(q) and not t.caminho.is_empty() and t.caminho[-1].distance_to(q) < PEGA_A

# Verdadeiro enquanto o turno é daqui.
func cuidar(dt: float) -> bool:
	if fase == "":
		return false
	var t = vila.tutu
	prazo -= dt
	if prazo <= 0.0 or not is_instance_valid(brinquedo.no):
		acabar()
		return false
	match fase:
		"voando":
			resta += dt
			var k := clampf(resta / dura, 0.0, 1.0)
			brinquedo.no.position = de.lerp(para, k) + Vector3.UP * 4.0 * (2.0 + 0.14 * de.distance_to(para)) * k * (1.0 - k)
			brinquedo.no.rotation.y += 7.0 * dt
			if k >= 1.0:
				if alcanca():
					fase = "atras"
				else:
					acabar()
		"atras":
			var longe := plano(t.corpo.position).distance_to(plano(para))
			if t.caminho.is_empty() or longe < PEGA_A * 0.8:
				if longe < PEGA_A + 0.6:
					t.parar()
					fase = "chegando"
					resta = ENCOSTAR
					saida = t.corpo.transform
				else:
					# Uma obra nova cortou a rota.
					tentou += 1
					if tentou > TENTATIVAS or not alcanca():
						acabar()
		"chegando":
			resta -= dt
			encostar(dt, 1.0 - clampf(resta / ENCOSTAR, 0.0, 1.0))
			if resta <= 0.0:
				fase = "brincando"
				resta = randf_range(DURA.x, DURA.y)
				t.animacao.posar(["afagar", brinquedo.ficha.faz].pick_random())
		"brincando":
			resta -= dt
			if resta <= 0.0 or vila.rotinas.noite:
				t.animacao.posar("")
				tentou = 0
				fase = "trazendo"
		"trazendo":
			if t.animacao.peso > 0.0:
				pass
			elif perto_de_casa():
				acabar()
			elif t.caminho.is_empty():
				tentou += 1
				if tentou > TENTATIVAS or not t.ir(vila.recanto.no_mundo(brinquedo.ficha.onde + brinquedo.ficha.fica)):
					acabar()
	return fase != ""

# Trazendo ele corre menos.
func velocidade() -> float:
	return 4.8 if fase == "trazendo" else 7.5

func perto_de_casa() -> bool:
	return vila.recanto.predio == null or plano(vila.tutu.corpo.position).distance_to(vila.recanto.no_mundo(brinquedo.ficha.onde)) < vila.recanto.CHEGOU

# Os últimos passos: ele fica do lado certo do brinquedo, e o brinquedo se vira pra ele, como no recanto.
func encostar(dt: float, k: float) -> void:
	var t = vila.tutu
	var fica: Vector2 = brinquedo.ficha.fica
	var lado := plano(para).direction_to(plano(saida.origin))
	if lado == Vector2.ZERO:
		lado = Vector2.DOWN
	brinquedo.no.rotation = Vector3(0, rotate_toward(brinquedo.no.rotation.y, fica.angle() - lado.angle(), 12.0 * dt) if k < 1.0 else fica.angle() - lado.angle(), 0)
	var q := plano(para) + lado * fica.length()
	var passo := smoothstep(0.0, 1.0, k)
	t.por_em(plano(saida.origin).lerp(q, passo), lerp_angle(saida.basis.get_euler().y, atan2(-lado.x, -lado.y), passo))

# Depois de andar e mexer a cabeça, senão o brinquedo fica um passo pra trás nas curvas.
func acompanhar() -> void:
	if fase == "trazendo" and vila.tutu.animacao.peso <= 0.0:
		var a = vila.tutu.animacao
		var no := brinquedo.no
		no.rotation = Vector3(0, vila.tutu.corpo.rotation.y, 0)
		# Preso pelo meio da bola ou do peixe; a origem deles fica no chão, com o fio de um lado.
		var meio: Node3D = no.get_node("Bola" if brinquedo.id == "novelo" else "Corpo")
		no.global_position = a.cabeca.to_global(a.NA_BOCA[brinquedo.id]) - no.global_basis * meio.position

func olhar() -> Vector3:
	return brinquedo.no.global_position if fase in ["voando", "atras"] and is_instance_valid(brinquedo.no) else Vector3.INF

# A brincadeira chegou ao fim, com o brinquedo trazido ou reaparecido. O ato é um só, de jogar até trazer.
func acabar() -> void:
	largar()
	vila.deus.tutu.alegrar(vila.deus.tutu.BRINQUEDO)
	vila.tutu.terminou(Brinquedo.JEITOS.jogar)

# Para tudo; o brinquedo está em casa.
func largar() -> void:
	if fase == "":
		return
	fase = ""
	var b := brinquedo
	brinquedo = null
	vila.tutu.animacao.posar("")
	vila.tutu.parar()
	if not is_instance_valid(b.no):
		return
	if vila.recanto.predio == null:
		b.no.queue_free()
		return
	var estava: Vector3 = b.no.global_position
	b.voltar(vila.recanto.predio)
	if estava.distance_to(b.no.global_position) > 1.5:
		for p in [estava, b.no.global_position]:
			vila.construcao.demolicao.poeira(p, 0.4)
