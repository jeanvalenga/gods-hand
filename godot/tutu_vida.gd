extends RefCounted

# A vida à toa do Tutu (ideia 34, Jean, 29 dez): entre um ato e outro ele anda pela vila toda, senta, se lambe, deita no sol,
# cheira as casas e olha quem trabalha. Aqui também mora o que ele faz com gente por perto sem mexer em nada do jogo: brincar,
# ficar triste quando fogem dele e a cena de quem está largando um hábito.
# É como o recanto (recanto.gd): qualquer outra coisa dele vem primeiro, e `largar` deixa tudo em pé.
const Escala = preload("res://escala.gd")
const Gestos = preload("res://gestos.gd")

# Lugar do passeio -> peso no sorteio e o que ele faz ao chegar ("" = só para um instante).
const LUGARES := {
	"praca": {"peso": 2, "faz": {"sentar": 3, "lamber": 3, "": 1}},
	"predio": {"peso": 3, "faz": {"cheirar": 4, "sentar": 2, "lamber": 1, "": 1}},
	"gente": {"peso": 3, "faz": {"assistir": 5, "": 1}},
	"fora": {"peso": 2, "faz": {"deitar": 4, "espreguicar": 2, "cheirar": 2, "": 1}},
}
# De noite, sem recanto, ele dorme pela vila mesmo.
const DE_NOITE := {"deitar": 4, "": 1}
# Quanto dura cada coisa, em segundos. `assistir` é sentado, de olho em quem trabalha.
const DURA := {sentar = Vector2(7, 13), lamber = Vector2(7, 11), espreguicar = Vector2(3.4, 3.4), deitar = Vector2(16, 28), cheirar = Vector2(4, 7),
	assistir = Vector2(9, 15), pensar = Vector2(4, 6), triste = Vector2(4, 5), brincar = Vector2(10, 14),
	soneca = Vector2(90, 150), bocejar = Vector2(3.0, 3.0), emburrar = Vector2(7, 11)}
const SONO_NO_CHAO := Vector2(45, 75)
const POSES := {assistir = "sentar", pensar = "sentar", soneca = "deitar"}
const ENTRE_PASSEIOS := Vector2(1.0, 4.0)
const TROTE := 0.35
const TENTATIVAS := 4
# A quantos metros de quem trabalha ele senta pra olhar.
const ASSISTE_A := 5.0

# Brincar: com quem está à toa, até tantos por vez.
const ALCANCE := 45.0
const CHEGA_A := 4.2 * Escala.TUTU
const RODA := 7.0
const TURMA := 4
const DESISTE_DE_CHEGAR := 25.0
const GESTOS_DA_BRINCADEIRA := ["Pular", "Dancar", "Acenar"]
# Cada brincadeira tira um pouco do medo que a vila tem dele, e só dele.
const ALIVIA := 3.0

# Com este medo dele (animo.medo_tutu), quem está à toa se afasta e não brinca.
const FOGE_DESDE := 8.0
const FOGE_A := 3.4

const HESITA_A := 5.5 * Escala.TUTU
const OLHA_O_ALVO := 1.8
const OLHA_A_MAO := 2.6

var vila: Node3D
# O que faz ("" = nada, ou só andando), em que pé está ("indo", "nele", "mao", "levantando") e quanto falta.
var fazendo := ""
var fase := ""
var resta := 0.0
# Pra onde vai e o que faz ao chegar do passeio.
var depois := ""
var velocidade := 3.2
var alvo: Node3D
var turma := []
# Até quando nenhuma tarefa pega quem brinca.
var roda_ate := 0.0
var conferir := 0.0

func _init(cena: Node3D) -> void:
	vila = cena

# --- O passo ------------------------------------------------------------------------------------------

func brincando() -> bool:
	return fazendo == "brincar" and fase == "nele"

func dormindo() -> bool:
	return fazendo == "soneca" and fase == "nele"

# Fazendo alguma coisa que não é só passar o tempo: a hora do próximo ato espera.
func em_cena() -> bool:
	return fazendo in ["brincar", "desistir", "triste", "pensar", "soneca"]

# Verdadeiro enquanto ele está ocupado aqui.
func cuidar(dt: float) -> bool:
	if fazendo == "":
		return false
	resta -= dt
	match fase:
		"indo":
			aproximar(dt)
		"nele":
			acompanhar(dt)
			if resta <= 0.0 or (fazendo == "soneca" and (vila.rotinas.noite or vila.tutu.soneca.chove_perto(vila.tutu.corpo.position))):
				acabar()
		"mao":
			if resta <= 0.0:
				levantar()
		"levantando":
			if resta <= 0.0:
				largar()
	return fazendo != ""

func comecar(o_que: String) -> void:
	largar()
	fazendo = o_que
	fase = "nele"
	resta = sortear(SONO_NO_CHAO if o_que == "deitar" and vila.rotinas.noite else DURA[o_que])
	if o_que == "soneca":
		vila.tutu.soneca.comecou()
		resta = vila.tutu.soneca.dura()
	vila.tutu.parar()
	vila.tutu.animacao.posar(POSES.get(o_que, o_que))

func levantar() -> void:
	fase = "levantando"
	resta = 0.6
	vila.tutu.animacao.posar("")

func largar() -> void:
	depois = ""
	if fazendo == "":
		return
	if brincando():
		for m in turma:
			if na_roda(m):
				m.tempo = minf(m.tempo, 1.0)
			# Acabou antes da hora: volta a pegar tarefa já. Só desfaz a espera que a brincadeira pôs.
			if m.disponivel_em == roda_ate:
				m.disponivel_em = vila.rotinas.relogio
	fazendo = ""
	fase = ""
	alvo = null
	turma = []
	vila.tutu.parar()
	vila.tutu.animacao.posar("")

func acabar() -> void:
	if fazendo == "brincar":
		vila.animo.medo_tutu = maxf(0.0, vila.animo.medo_tutu - ALIVIA)
		vila.deus.tutu.alegrar(vila.deus.tutu.BRINCAR)
		var t = vila.tutu
		largar()
		t.terminou("brincar")
	elif fazendo == "desistir":
		# Olhou, quis, lembrou do tapa.
		fase = "mao"
		resta = OLHA_A_MAO
		vila.tutu.animacao.posar("triste")
	elif fazendo == "soneca" and not vila.rotinas.noite:
		comecar("espreguicar")
	else:
		levantar()

static func sortear(faixa: Vector2) -> float:
	return randf_range(faixa.x, faixa.y)

static func por_peso(opcoes: Dictionary) -> Variant:
	var total := 0
	for k in opcoes:
		total += opcoes[k]
	var x := randi_range(1, total)
	for k in opcoes:
		x -= opcoes[k]
		if x <= 0:
			return k
	return null

# --- O passeio ------------------------------------------------------------------------------------------

# Chamado quando ele está parado sem nada pra fazer. Falso se não achou pra onde ir. `so` e `pressa`: um lugar certo, correndo.
func passear(so := "", pressa := 0.0) -> bool:
	var pesos := {}
	for lugar in LUGARES:
		# Só ajudando, ele não se afasta: o próximo serviço é na vila.
		if not (vila.rotinas.noite and lugar in ["gente", "fora"]) and not (vila.deus.tutu.ajudando and lugar == "fora"):
			pesos[lugar] = LUGARES[lugar].peso
	if so != "":
		pesos = {so: 1}
	for vez in TENTATIVAS:
		var lugar: String = por_peso(pesos)
		var q = ponto(lugar)
		if q == null or not vila.tutu.ir(q) or vila.tutu.caminho.is_empty():
			alvo = null
			continue
		depois = por_peso(DE_NOITE if vila.rotinas.noite else LUGARES[lugar].faz)
		velocidade = pressa if pressa > 0.0 else 4.8 if randf() < TROTE else 3.2
		return true
	return false

# O caminho até um canto de grama já está tomado (tutu_soneca.gd).
func ir_deitar() -> void:
	depois = "soneca"
	alvo = null
	velocidade = 3.2

func ponto(lugar: String) -> Variant:
	var r = vila.rotinas
	var c = vila.construcao
	match lugar:
		"praca":
			return c.praca.centro + Vector2.from_angle(randf() * TAU) * randf_range(8, 16)
		"predio":
			var prontos: Array = c.prontos.keys()
			if prontos.is_empty():
				return null
			return r.plano(mais_perto(prontos.pick_random(), prontos.pick_random()).global_position) + Vector2.from_angle(randf() * TAU) * 5.0
		"gente":
			var ocupados: Array = r.moradores.filter(trabalhando)
			if ocupados.is_empty():
				return null
			alvo = mais_perto(ocupados.pick_random().corpo, ocupados.pick_random().corpo)
			var p: Vector2 = r.plano(alvo.position)
			return p + p.direction_to(r.plano(vila.tutu.corpo.position)) * ASSISTE_A
		"fora":
			return r.ponto_nos_arredores(r.plano(vila.tutu.corpo.position))
	return null

# De dois sorteados, o mais perto: ele conhece a vila toda sem viver só andando.
func mais_perto(a: Node3D, b: Node3D) -> Node3D:
	var aqui: Vector3 = vila.tutu.corpo.position
	return a if aqui.distance_squared_to(a.global_position) < aqui.distance_squared_to(b.global_position) else b

func trabalhando(m) -> bool:
	return m.armado and m.estado != "passeio_pausa" and m.corpo.visible

# A rota acabou: faz o que veio fazer. Devolve se fez alguma coisa.
func chegou() -> bool:
	var o_que := depois
	depois = ""
	if o_que == "soneca" and (vila.rotinas.noite or vila.tutu.soneca.chove_perto(vila.tutu.corpo.position)):
		return false
	if o_que == "" or (o_que == "deitar" and (not vila.milagres.chuvas.is_empty() or (vila.rotinas.noite and vila.recanto.predio != null))):
		return false
	if o_que != "assistir":
		comecar(o_que)
	elif is_instance_valid(alvo):
		var quem := alvo
		comecar(o_que)
		alvo = quem
	return fazendo != ""

# --- Com os outros --------------------------------------------------------------------------------------

# À toa na rua: passeando ou parado, sem nada nas mãos nem no caminho.
func a_toa(m) -> bool:
	return (m.estado in ["passear", "passeio_pausa"] or (m.estado in ["livre", "espera", "praca"] and m.obra.is_empty() and m.fonte == null and m.campo == null)) \
		and m.corpo.visible and not m.dormindo and not m.recolhido and not m.carregando and m.trigo == 0 and m.carga == 0 and m.madeira == 0 \
		and m.cambaleio <= 0.0 and m != vila.desejos.mensageiro and vila.oficios.disponivel(m)

func companheiro() -> Node3D:
	if vila.rotinas.noite:
		return null
	var perto: Node3D = null
	var menor := ALCANCE
	var aqui: Vector3 = vila.tutu.corpo.position
	for m in vila.rotinas.moradores:
		var d: float = aqui.distance_to(m.corpo.position)
		if d < menor and a_toa(m):
			menor = d
			perto = m.corpo
	return perto

func morador(corpo: Node3D) -> Variant:
	for m in vila.rotinas.moradores:
		if m.corpo == corpo:
			return m
	return null

# Sai atrás de alguém pra brincar, ou de quem ou do quê ele quase escolheu.
func ir_ate(o_que: String, quem: Node3D) -> void:
	largar()
	fazendo = o_que
	fase = "indo"
	alvo = quem
	resta = DESISTE_DE_CHEGAR
	velocidade = 4.8 if o_que == "brincar" else 3.2
	conferir = 0.0

func aproximar(dt: float) -> void:
	var t = vila.tutu
	if resta <= 0.0 or not is_instance_valid(alvo) or not alvo.visible or alvo == vila.segurado or alvo in vila.voos:
		largar()
		return
	var p: Vector2 = vila.rotinas.plano(t.corpo.position)
	var q: Vector2 = vila.rotinas.plano(alvo.position)
	# Prédio e obra são largos: na beira deles já é perto.
	if p.distance_to(q) < (CHEGA_A if fazendo == "brincar" else HESITA_A) or (fazendo == "desistir" and conferir > 0.0 and t.caminho.is_empty()):
		t.parar()
		if fazendo == "brincar":
			chamar_pra_roda()
		else:
			fase = "nele"
			resta = OLHA_O_ALVO
		return
	conferir -= dt
	if conferir <= 0.0:
		conferir = 0.5
		if fazendo == "brincar":
			var m = morador(alvo)
			if m == null or not a_toa(m):
				largar()
				return
		if not t.ir(q):
			largar()

func com_medo() -> bool:
	return vila.animo.medo_tutu >= FOGE_DESDE

func chamar_pra_roda() -> void:
	var t = vila.tutu
	var aqui: Vector3 = t.corpo.position
	var perto: Array = vila.rotinas.moradores.filter(func(m): return aqui.distance_to(m.corpo.position) < RODA and a_toa(m))
	if com_medo():
		# Ninguém quer: correm, e ele fica olhando. Não conta como brincadeira nem ensina nada.
		for m in perto:
			fugir(m)
		var foi := alvo
		comecar("triste")
		alvo = foi
		return
	if perto.is_empty():
		largar()
		return
	perto.sort_custom(func(a, b): return aqui.distance_squared_to(a.corpo.position) < aqui.distance_squared_to(b.corpo.position))
	comecar("brincar")
	vila.deus.tutu.comecou("brincar")
	turma = perto.slice(0, TURMA)
	roda_ate = vila.rotinas.relogio + resta
	for i in turma.size():
		var m = turma[i]
		m.esperar()
		m.estado = "passeio_pausa"
		m.tempo = resta + randf_range(0.3, 1.8)
		m.disponivel_em = maxf(m.disponivel_em, roda_ate)
		m.corpo.rotation.y = atan2(aqui.x - m.corpo.position.x, aqui.z - m.corpo.position.z)
		Gestos.comecar_folga(m, GESTOS_DA_BRINCADEIRA[i % GESTOS_DA_BRINCADEIRA.size()])
		m.player.seek(randf() * m.player.current_animation_length)

func na_roda(m) -> bool:
	return is_instance_valid(m.corpo) and m.estado == "passeio_pausa"

# A cada passo, já no lugar: vira pra quem está olhando.
func acompanhar(dt: float) -> void:
	var rumo := olhar()
	if rumo.is_finite() and fazendo not in ["deitar", "soneca"]:
		var corpo: Node3D = vila.tutu.corpo
		var d := rumo - corpo.position
		if Vector2(d.x, d.z).length() > 0.5:
			corpo.rotation.y = rotate_toward(corpo.rotation.y, atan2(d.x, d.z), 3.5 * dt)

func olhar() -> Vector3:
	if fazendo == "":
		return Vector3.INF
	if fazendo == "pensar" or fase == "mao":
		return vila.mao.ponto
	if fazendo == "emburrar":
		# De costas pra mão.
		var aqui: Vector3 = vila.tutu.corpo.position
		var d: Vector3 = aqui - vila.mao.ponto
		if not d.is_finite() or Vector2(d.x, d.z).length() < 0.1:
			return Vector3.INF
		return aqui + Vector3(d.x, 0, d.z).normalized() * 6.0 + Vector3.UP
	if fazendo == "brincar" and fase == "nele":
		var soma := Vector3.ZERO
		var quantos := 0
		for m in turma:
			if na_roda(m):
				soma += m.corpo.position
				quantos += 1
		return soma / quantos + Vector3.UP if quantos > 0 else Vector3.INF
	return alvo.position + Vector3.UP if is_instance_valid(alvo) else Vector3.INF

# --- Quem tem medo dele ----------------------------------------------------------------------------------

func fugir(m) -> void:
	if vila.rotinas.relogio >= m.corre_em and vila.rotinas.correr_da_mao(m, vila.rotinas.plano(vila.tutu.corpo.position)):
		m.corre_em = vila.rotinas.relogio + vila.animo.CORRE_DE_NOVO

var olhada := 0.0
func espantar(dt: float) -> void:
	olhada -= dt
	if olhada > 0.0:
		return
	olhada = 0.25
	if not com_medo():
		return
	var aqui: Vector3 = vila.tutu.corpo.position
	for m in vila.rotinas.moradores:
		if m.corpo.visible and aqui.distance_squared_to(m.corpo.position) < FOGE_A * FOGE_A:
			fugir(m)
