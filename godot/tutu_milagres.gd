extends RefCounted

# Os milagres do Tutu (ideia 34, rodada 5, Jean e GPTÉCO, 29 dez). Aprendidos no Livro, depois que o jogador lança o dele. Quem
# paga é o fôlego do Tutu: um milagre por dia, dos dois juntos. Nada aqui mexe em fé, alinhamento, marco nem ajuda do jogador.
#
# Chuva (bom): apaga incêndio na hora, se estiver à toa e por perto; no sorteio, rega o campo que mais ganha com ela e, sem campo,
# as mudas. Fogo (mau): só brinca com uma chama, longe de tudo; ela não sai da pata. Só com PERIGO de vontade, ensinado com
# carinho, ele joga de verdade numa árvore ou num adulto. O fogo queima árvore e faz correr, mas não mata nem queima prédio: se
# um dia matar ou queimar casa, rever as travas (ideia 34, seção 7).
#
# Enquanto `ativo()`, o turno é daqui (cuidar). Quem interrompe chama tutu.acordar: o milagre não sai e o fôlego fica.
const ENTRE := 1200.0
# Pra chuva e pro alvo do fogo, a até tantos metros dele. O incêndio ele acode de mais perto, sem sair do lugar.
const ALCANCE := 60.0
const ALCANCE_DO_FOGO := 45.0
const SOCORRE_A := 40.0
# Até onde a explosão põe fogo em árvore (milagres.explodir).
const ALCANCE_DA_EXPLOSAO := 7.0
# De quantos metros ele chama a chuva: fora dela, que gato não gosta de se molhar.
const CHAMA_A := 13.0
# Regar um campo que fica dourado daqui a pouco é desperdício: a chuva adianta pelo menos isto, em segundos, somando os campos.
const VALE_A_PENA := 60.0
const PERIGO := 0.6
# Brincando, ninguém, árvore nem prédio a menos disto.
const LONGE_DE_TUDO := 20.0
const TENTATIVAS := 40
const JOGA_A := Vector2(9.0, 15.0)
const PRAZO := 45.0
# Quanto dura cada passo. `mirando` é o tempo de um tapa cancelar; `acudindo`, a chuva tem de chegar antes de a árvore sumir (3 s).
const TEMPOS := {chamando = 2.6, acudindo = 0.6, brincando = 5.5, mirando = 4.0}
const CHAMA := 0.55

var vila: Node3D
# Quanto falta pro próximo milagre.
var descanso := 0.0
# "" = nada. "indo", "chamando", "acudindo", "brincando", "cacando" ou "mirando".
var fase := ""
var ato := ""
var resta := 0.0
var prazo := 0.0
var velocidade := 3.2
var onde := Vector3.INF
var alvo: Node3D
var chama: Node3D
var conferir_em := 0.0
# Já começou de verdade neste ato: chegar mais perto e mirar de novo não vale outra lição.
var comecou := false

func _init(cena: Node3D) -> void:
	vila = cena

func ativo() -> bool:
	return fase != ""

func em_ato() -> bool:
	return comecou

func plano(p: Vector3) -> Vector2:
	return vila.rotinas.plano(p)

func aqui() -> Vector2:
	return plano(vila.tutu.corpo.position)

func passar(dt: float) -> void:
	descanso = maxf(0.0, descanso - dt)

# Com fôlego, de dia e solto.
func pode() -> bool:
	return descanso <= 0.0 and not vila.rotinas.noite and not vila.deus.tutu.ajudando

# --- Escolher (tutu.alvo_de) ----------------------------------------------------------------------------

func procurar(a: String) -> Node3D:
	if not pode() or not vila.deus.tutu.existe(a, vila.deus.conhecimentos):
		return null
	if a == "chuva":
		return onde_regar().get("no")
	if tem_fogo():
		return null
	return alvo_do_fogo() if perigoso() else vila.tutu.corpo

# {no, centro}: o campo em que a chuva adianta mais trigo, contando os vizinhos que ela pega junto; sem campo, a muda com mais
# mudas em volta. {} se não há o que regar.
func onde_regar() -> Dictionary:
	if not vila.milagres.chuvas.is_empty():
		return {}
	var campos = vila.campos
	var p := aqui()
	var melhor := {}
	var mais := VALE_A_PENA
	var crescendo: Array = campos.lista.filter(func(c): return c.estagio < campos.DOURADO)
	for c in crescendo:
		if c.distancia(p) > ALCANCE:
			continue
		var ganha := 0.0
		for d in crescendo:
			if d.distancia(c.centro) <= campos.ALCANCE_DA_CHUVA:
				ganha += campos.DURACAO[d.estagio] - d.tempo
		if ganha > mais:
			mais = ganha
			melhor = {no = c.no, centro = c.centro}
	if not melhor.is_empty():
		return melhor
	var mudas: Array = vila.mata.mudas.keys().filter(func(n): return vila.mata.plantada(n))
	var quantas := 0
	for n in mudas:
		var q := plano(n.position)
		if q.distance_to(p) > ALCANCE:
			continue
		var juntas := mudas.filter(func(x): return plano(x.position).distance_to(q) < vila.mata.ALCANCE_DA_CHUVA).size()
		if juntas > quantas:
			quantas = juntas
			melhor = {no = n, centro = q}
	return melhor

# Outro fogo aceso ou no ar, de quem for.
func tem_fogo() -> bool:
	return not vila.milagres.incendios.is_empty() or vila.voos.keys().any(func(n): return n not in vila.caixas) \
		or vila.rotinas.moradores.any(func(m): return m.estado == "em_chamas")

# A explosão em `p` pegou em alguma coisa: incêndio longe dali não conta.
func pegou_fogo(p: Vector2) -> bool:
	return vila.milagres.incendios.keys().any(func(n): return is_instance_valid(n) and p.distance_to(plano(n.position)) < ALCANCE_DA_EXPLOSAO) \
		or vila.rotinas.moradores.any(func(m): return m.estado == "em_chamas" and p.distance_to(plano(m.corpo.position)) < ALCANCE_DA_EXPLOSAO)

# A água ali ainda faz crescer alguma coisa, e não está chovendo: enquanto ele andava, o jogador pode ter colhido, demolido ou molhado.
func ainda_rega() -> bool:
	var p := plano(onde)
	return vila.milagres.chuvas.is_empty() and (vila.campos.lista.any(func(c): return c.estagio < vila.campos.DOURADO and c.distancia(p) <= vila.campos.ALCANCE_DA_CHUVA) \
		or vila.mata.mudas.keys().any(func(n): return vila.mata.plantada(n) and p.distance_to(plano(n.position)) < vila.mata.ALCANCE_DA_CHUVA))

# Só fica perigoso quem foi ensinado: chegar lá só repetindo não vale.
func perigoso() -> bool:
	var h = vila.deus.tutu
	return h.vontade("fogo") >= PERIGO and h.acoes.fogo.rumo > 0 and vila.animo.protecao <= 0.0

# Metade das vezes uma árvore, metade gente; sem um, o outro. O mais perto.
func alvo_do_fogo() -> Node3D:
	var arvore := arvore_perto()
	var gente: Node3D = vila.tutu.mais_perto_na_rua(serve)
	if arvore == null or gente == null:
		return arvore if gente == null else gente
	return arvore if randf() < 0.5 else gente

func arvore_perto() -> Node3D:
	var perto: Node3D = null
	var menor := ALCANCE_DO_FOGO
	for n in vila.rotinas.reservas:
		if queima(n):
			var d := aqui().distance_to(plano(n.position))
			if d < menor:
				menor = d
				perto = n
	return perto

func queima(n) -> bool:
	return is_instance_valid(n) and vila.mata.e_arvore(n) and n not in vila.mata.mudas and vila.mata.plantada(n)

# Nunca criança nem grávida, como nos outros atos dele.
func serve(m) -> bool:
	return vila.tutu.coco.serve(m)

func alvo_serve() -> bool:
	return is_instance_valid(alvo) and (queima(alvo) or serve(vila.tutu.vida.morador(alvo)))

# --- Longe de tudo --------------------------------------------------------------------------------------

func isolado(q: Vector2) -> bool:
	if vila.construcao.na_praca(q, -LONGE_DE_TUDO) or vila.campos.ocupa(q, LONGE_DE_TUDO):
		return false
	for i in vila.fixos.size():
		if i != vila.indice_tutu and vila.fixos[i].grow(LONGE_DE_TUDO).has_point(q):
			return false
	for n in vila.rotinas.reservas:
		if is_instance_valid(n) and vila.mata.e_arvore(n) and q.distance_to(plano(n.position)) < LONGE_DE_TUDO:
			return false
	return vila.rotinas.moradores.all(func(m): return not m.corpo.visible or q.distance_to(plano(m.corpo.position)) >= LONGE_DE_TUDO)

# Já toma o caminho.
func canto_isolado() -> bool:
	var giro := randf() * TAU
	for i in TENTATIVAS:
		var q := aqui() + Vector2.from_angle(giro + i * 2.4) * lerpf(0.0, 90.0, sqrt(float(i) / TENTATIVAS))
		var solo = vila.solo_em(Vector3(q.x, 0, q.y))
		if solo != null and solo.y > 0.8 and isolado(q) and (aqui().distance_to(q) < 1.5 or (vila.tutu.ir(q) and not vila.tutu.caminho.is_empty() and isolado(vila.tutu.caminho[-1]))):
			return true
	return false

# --- Fazer ----------------------------------------------------------------------------------------------

func soltar_o_resto() -> void:
	vila.tutu.vida.largar()
	vila.recanto.largar()
	vila.tutu.parar()

func passo(nova: String) -> void:
	fase = nova
	resta = TEMPOS.get(nova, 0.0)
	if TEMPOS.has(nova):
		vila.tutu.parar()
		if not comecou:
			comecou = true
			vila.deus.tutu.comecou(ato)
	vila.tutu.animacao.posar("chamar_chuva" if nova in ["chamando", "acudindo"] else "")

func comecar(a: String) -> void:
	soltar_o_resto()
	ato = a
	alvo = null
	comecou = false
	prazo = PRAZO
	velocidade = 3.2
	if a == "chuva":
		var lugar := onde_regar()
		if lugar.is_empty():
			largar()
			return
		alvo = lugar.no
		onde = chao(lugar.centro)
		passo("indo")
	elif perigoso():
		alvo = alvo_do_fogo()
		velocidade = 4.8
		conferir_em = 0.0
		passo("cacando")
	elif canto_isolado():
		passo("indo")
	else:
		largar()

func chao(q: Vector2) -> Vector3:
	var solo = vila.solo_em(Vector3(q.x, 0, q.y))
	return solo if solo != null else Vector3(q.x, 0, q.y)

# O jogador pôs fogo em `p`. À toa e com vontade, o Tutu chama a chuva dali mesmo: a árvore some em 3 s, não dá tempo de correr.
func socorrer(p: Vector3) -> void:
	var t = vila.tutu
	if not pode() or not pegou_fogo(plano(p)) or not vila.deus.tutu.existe("chuva", vila.deus.conhecimentos) or randf() >= vila.deus.tutu.vontade("chuva") \
			or aqui().distance_to(plano(p)) > SOCORRE_A or t.recente > 0.0 or not t.a_toa():
		return
	soltar_o_resto()
	# Não passa por tutu.comecar_ato: o último serviço por ordem não conta aqui.
	vila.deus.tutu.mandado = false
	ato = "chuva"
	comecou = false
	alvo = null
	onde = p
	passo("acudindo")

# Verdadeiro enquanto o turno é daqui.
func cuidar(dt: float) -> bool:
	if fase == "":
		return false
	var t = vila.tutu
	resta -= dt
	prazo -= dt
	if not pode() or (prazo <= 0.0 and fase not in TEMPOS):
		largar()
		return false
	match fase:
		"indo":
			if ato == "chuva":
				if aqui().distance_to(plano(onde)) < CHAMA_A:
					if ainda_rega():
						passo("chamando")
					else:
						largar()
				elif t.caminho.is_empty() and not (t.ir(plano(onde)) and not t.caminho.is_empty()):
					largar()
			elif t.caminho.is_empty():
				# Confere de novo antes de acender: alguém pode ter vindo pra cá.
				if isolado(aqui()) and not tem_fogo():
					passo("brincando")
					acender()
				else:
					largar()
		"chamando", "acudindo":
			virar(onde, dt)
			if resta <= 0.0 and fase == "chamando" and not ainda_rega():
				largar()
			elif resta <= 0.0:
				vila.milagres.chover(onde, true)
				vila.som.tocar("chuva")
				acabar()
		"brincando":
			if resta <= 0.0:
				vila.milagres.fumacinha(chama)
				acabar()
		"cacando":
			cacar(dt)
		"mirando":
			if alvo_serve():
				virar(alvo.position, dt)
			if resta <= 0.0:
				jogar()
	return fase != ""

func virar(p: Vector3, dt: float) -> void:
	var corpo: Node3D = vila.tutu.corpo
	var d := p - corpo.position
	corpo.rotation.y = rotate_toward(corpo.rotation.y, atan2(d.x, d.z), 6.0 * dt)

func cacar(dt: float) -> void:
	conferir_em -= dt
	if not alvo_serve() or tem_fogo():
		largar()
		return
	var d := aqui().distance_to(plano(alvo.position))
	if d >= JOGA_A.x and d <= JOGA_A.y:
		passo("mirando")
		acender()
	elif conferir_em <= 0.0:
		conferir_em = 0.3
		# Perto demais, recua até a distância de jogar.
		var q := plano(alvo.position) if d > JOGA_A.y else plano(alvo.position) + plano(alvo.position).direction_to(aqui()) * JOGA_A.x * 1.25
		if not vila.tutu.ir(q) or vila.tutu.caminho.is_empty():
			largar()

# Confere tudo de novo na hora de lançar: o alvo, a distância, a proteção e se já há outro fogo. Mudou, a chama apaga.
func jogar() -> void:
	var t = vila.tutu
	if not perigoso() or not alvo_serve() or tem_fogo():
		largar()
		return
	var d := aqui().distance_to(plano(alvo.position))
	if d < JOGA_A.x or d > JOGA_A.y * 1.3:
		largar()
		return
	var bola := chama
	chama = null
	bola.set_meta("do_tutu", true)
	var falta := alvo.position + Vector3.UP * 0.6 - bola.position
	var voo := clampf(d / 15.0, 0.6, 1.1)
	# A mesma queda de avora.atualizar_voos: 30 m/s² e o passo da física.
	vila.voos[bola] = Vector3(falta.x / voo, falta.y / voo + 15.0 * (voo + 1.0 / Engine.physics_ticks_per_second), falta.z / voo)
	vila.milagres.rastro_de_fogo(bola)
	bola.create_tween().tween_property(bola, "scale", Vector3.ONE * 1.8, 0.2)
	t.animacao.reagir("lancar")
	vila.som.tocar("pegar")
	acabar()

func acender() -> void:
	if chama:
		return
	chama = vila.milagres.bola_de_fogo(vila.tutu.animacao.pata())
	chama.scale = Vector3.ONE * CHAMA
	vila.milagres.clarao(chama.position, 0.5, "ffd27a", 0.25)

func acabar() -> void:
	var a := ato
	descanso = ENTRE
	limpar()
	vila.tutu.terminou(a)

func limpar() -> void:
	fase = ""
	ato = ""
	alvo = null
	comecou = false
	if chama:
		chama.queue_free()
		chama = null
	vila.tutu.animacao.posar("")
	vila.tutu.parar()

# Para tudo. A chama apaga na pata, e o fôlego fica pra depois.
func largar() -> void:
	if fase == "":
		return
	if chama:
		vila.milagres.fumacinha(chama)
	limpar()

# Depois de andar e mexer os braços. Brincando, a chama sobe e desce da pata, como uma bolinha.
func acompanhar() -> void:
	if chama == null:
		return
	var pula := 0.0
	if fase == "brincando":
		var t := fmod(TEMPOS.brincando - resta, 1.1) / 1.1
		pula = 2.6 * 4.0 * t * (1.0 - t)
	chama.position = vila.tutu.animacao.pata() + Vector3.UP * (0.45 + pula)

# Não conta o que ele vai fazer com ela.
func no_cartao() -> String:
	return "TUTU_COM_FOGO" if ato == "fogo" else "TUTU_CHAMANDO_CHUVA"

func olhar() -> Vector3:
	if fase == "brincando" and chama:
		return chama.position
	if fase in ["cacando", "mirando"] and is_instance_valid(alvo):
		return alvo.position + Vector3.UP
	return Vector3.INF

# --- Save -----------------------------------------------------------------------------------------------

# Só o descanso vai no save (cidade.tutu_descanso). O que ele ia fazer, esquece; a bola no ar e a chuva voltam com as do jogador.
static func valido(x: Variant) -> bool:
	return x is float and is_finite(x) and x >= 0.0 and x <= ENTRE
