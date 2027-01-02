extends RefCounted

# A vida de todos (Jean, 2 jan 2027): aldeões e Tutu, e mais tarde soldado e inimigo. Dano só por `ferir`, cura só por
# `curar`, e `pontos`, `maximo` e `parte` dizem quanto há. Cada um leva a sua em `vital` (classe Vital).
# O que se guarda é a parte da vida (de 0 a 1), não os pontos: quem cresce ou envelhece muda de máximo e mantém a porcentagem.
# Com a vida cheia ninguém custa nada: só quem está em `feridos` é conferido a cada passo.
# Soldado, inimigo ou idade do Tutu: uma linha em MAXIMO e um caso em `tipo`.

const MAXIMO := {crianca = 60.0, adulto = 100.0, idoso = 80.0, tutu = 800.0}

# --- Dano, em pontos ---
# Bola de fogo: no centro, na borda e até onde pega gente (rotinas.assustar).
const FOGO_NO_CENTRO := 60.0
const FOGO_NA_BORDA := 15.0
const RAIO_DO_FOGO := 3.0
# Em chamas: por segundo, e quantos segundos doem. A correria dura mais, e fogo novo começa a conta de novo.
const QUEIMADURA := 5.0
const QUEIMA_POR := 4.0
# Uma bola só, com a queimadura dela, nunca mata quem estava com a vida cheia: sobra isto.
const SOBRA := 10.0
# O que vem do Tutu machuca, mas nunca mata.
const SOBRA_DO_TUTU := 1.0
# Pedrada: a fraca (cambaleio) e a mais forte. A força é a de avora.impacto_de_pedra, peso vezes velocidade.
const PEDRA_FRACA := 12.0
const PEDRA_FORTE := 30.0
const FORCA_DA_PEDRA_FORTE := 30.0
# Arremesso: da menor queda que derruba (rotinas.QUEDA_MINIMA) até a batida mais forte, em m/s.
const ARREMESSO := Vector2(5.0, 40.0)
const BATIDA_FORTE := 70.0

# --- Cura, em parte da vida por segundo ---
const A_TOA := 0.0010
const NA_PRACA := 0.0025
const EM_CASA := 0.0050
# Só depois deste tempo sem levar nada. O milagre não espera: chama `curar` direto.
const ESPERA := 10.0
# Entre uma etapa e outra do serviço a pessoa fica livre um instante: só conta como à toa depois disto.
const LIVRE_DESDE := 5.0
const PARADO := ["em_casa", "praca", "passeio_pausa"]

# Abaixo disto manca, anda mais devagar e a barra fica vermelha e sempre à vista. Continua trabalhando.
const FRACA := 0.4
const MEDIA := 0.7
const PASSO_MANCO := 0.75
# Quanto a barra fica à vista depois de um dano.
const MOSTRA := 4.0

class Vital:
	var parte := 1.0
	# Segundos desde o último dano.
	var calma := INF
	var mostra := 0.0
	# Segundos de queimadura que faltam, quem pôs o fogo e até onde este fogo pode levar, em pontos.
	var queima := 0.0
	var do_tutu := false
	var piso := 0.0
	# O que passou desde a última conferência dele (`atualizar`).
	var pendente := 0.0
	# Há quanto tempo está livre, sem serviço.
	var livre := 0.0
	var manco: bool:
		get:
			return parte < FRACA
	var morto: bool:
		get:
			return parte <= 0.0

var v: Node3D
# Morador ou Tutu -> true: quem não está inteiro, pega fogo ou ainda mostra a barra.
var feridos := {}

func _init(vila: Node3D) -> void:
	v = vila

# --- Quanto cada um tem ------------------------------------------------------------------------------

func tipo(quem) -> String:
	if quem == v.tutu:
		return "tutu"
	return "crianca" if quem.crianca else "idoso" if quem.idoso else "adulto"

# A cura da mão só vale pro povo do jogador. Inimigo, quando existir, tem o tipo dele em `tipo` e entra aqui.
const INIMIGOS := ["inimigo"]
func aliado(quem) -> bool:
	return tipo(quem) not in INIMIGOS

func maximo(quem) -> float:
	return MAXIMO[tipo(quem)]

func pontos(quem) -> float:
	return quem.vital.parte * maximo(quem)

func parte(quem) -> float:
	return quem.vital.parte

func inteiro(quem) -> bool:
	return quem.vital.parte >= 1.0

# --- Dano e cura -------------------------------------------------------------------------------------

# O único caminho do dano. `origem`: "fogo", "queimadura", "pedra" ou "arremesso". `do_tutu`: foi ele quem fez, e aí nunca
# mata. Devolve quanto tirou. Zerou: o aldeão morre na hora e o Tutu vai se recuperar.
func ferir(quem, quanto: float, origem: String, do_tutu := false) -> float:
	var c: Vital = quem.vital
	if quanto <= 0.0 or (c.morto and quem != v.tutu):
		return 0.0
	var tinha := pontos(quem)
	var chao := SOBRA_DO_TUTU if do_tutu and quem != v.tutu else 0.0
	if origem in ["fogo", "queimadura"]:
		chao = maxf(chao, c.piso)
	var fica := maxf(minf(tinha, chao), tinha - quanto)
	# Menos que isto é sobra de conta, não vida.
	c.parte = fica / maximo(quem) if fica > 0.001 else 0.0
	c.calma = 0.0
	c.pendente = 0.0
	c.livre = 0.0
	c.mostra = MOSTRA
	feridos[quem] = true
	if c.morto:
		if quem == v.tutu:
			cair_tutu()
		else:
			matar(quem)
	return tinha - fica

# O único caminho da cura, em parte da vida máxima (0,05 = 5%). Verdadeiro se a vida subiu.
func curar(quem, quanto: float) -> bool:
	var c: Vital = quem.vital
	if quanto <= 0.0 or c.parte >= 1.0 or (c.morto and quem != v.tutu):
		return false
	c.parte = minf(1.0, c.parte + quanto)
	feridos[quem] = true
	return true

func encher(quem) -> void:
	apagar(quem)
	quem.vital = Vital.new()
	feridos.erase(quem)

# Morre pelo caminho de sempre: larga a carga, as reservas, a casa e a família. Quem já estava caído não se levanta pra cair.
func matar(m) -> void:
	var deitado: bool = m.estado == "caido"
	var onde: Vector3 = m.chao_queda
	v.velhice.morrer(m)
	if deitado and m.corpo.visible:
		m.corpo.position = onde
		m.player.seek(1.15, true)

# Saiu da vila por qualquer caminho (familias.perder).
func esquecer(quem) -> void:
	feridos.erase(quem)

# --- Cada dano ---------------------------------------------------------------------------------------

static func dano_do_fogo(distancia: float) -> float:
	return lerpf(FOGO_NO_CENTRO, FOGO_NA_BORDA, clampf(distancia / RAIO_DO_FOGO, 0.0, 1.0))

static func dano_da_pedra(forca: float, fraca: float, forte: float) -> float:
	return PEDRA_FRACA if forca < fraca else remap(clampf(forca, fraca, forte), fraca, forte, PEDRA_FRACA, PEDRA_FORTE)

func dano_do_arremesso(impacto: Vector3) -> float:
	var minimo: float = v.rotinas.QUEDA_MINIMA
	var batida := maxf(Vector2(impacto.x, impacto.z).length(), -impacto.y)
	return remap(clampf(batida, minimo, BATIDA_FORTE), minimo, BATIDA_FORTE, ARREMESSO.x, ARREMESSO.y)

# Uma bola de fogo a esta distância. `pega`: também sai em chamas (ou recomeça a queimadura de quem já estava).
func levar_fogo(quem, distancia: float, do_tutu := false, pega := true) -> void:
	var c: Vital = quem.vital
	c.piso = SOBRA if inteiro(quem) else 0.0
	c.do_tutu = do_tutu
	ferir(quem, dano_do_fogo(distancia), "fogo", do_tutu)
	if pega and not (c.morto and quem != v.tutu):
		c.queima = QUEIMA_POR
		if quem == v.tutu:
			acender_tutu()

func levar_pedra(quem, forca: float, do_tutu := false) -> void:
	ferir(quem, dano_da_pedra(forca, v.FORCA_QUEDA, FORCA_DA_PEDRA_FORTE), "pedra", do_tutu)

func levar_arremesso(quem, impacto: Vector3, do_tutu := false) -> void:
	ferir(quem, dano_do_arremesso(impacto), "arremesso", do_tutu)

# --- O passo -----------------------------------------------------------------------------------------

# Desempenho: com muita gente ferida, quem só espera sarar é conferido a cada RITMO passos, com o tempo somado, em turmas
# alternadas. Com poucos, e em chamas, todo passo.
const POUCOS := 40
const RITMO := 6
var turma := 0

# Chamado no fim de rotinas.atualizar, fora do laço dos moradores: aqui alguém pode morrer.
func atualizar(tempo: float) -> void:
	var muitos := feridos.size() > POUCOS
	turma = (turma + 1) % RITMO
	var i := turma
	for quem in feridos.keys():
		var c: Vital = quem.vital
		c.pendente += tempo
		i += 1
		if muitos and i % RITMO != 0 and c.queima <= 0.0:
			continue
		if not is_instance_valid(quem.corpo):
			feridos.erase(quem)
			continue
		var dt := c.pendente
		c.pendente = 0.0
		c.calma += dt
		c.mostra = maxf(0.0, c.mostra - dt)
		if c.queima > 0.0:
			# Chuva, poço e água apagam o fogo, e a dor para junto.
			var doi := minf(dt, c.queima) if em_chamas(quem) else 0.0
			c.queima = c.queima - doi if doi > 0.0 else 0.0
			ferir(quem, QUEIMADURA * doi, "queimadura", c.do_tutu)
			if c.queima <= 0.0 and quem == v.tutu:
				apagar(quem)
		elif c.parte < 1.0:
			c.livre = c.livre + dt if quem != v.tutu and quem.estado == "livre" else 0.0
			if c.calma >= ESPERA:
				curar(quem, ritmo(quem) * dt)
		if c.parte >= 1.0 and c.mostra <= 0.0 and c.queima <= 0.0:
			feridos.erase(quem)

func em_chamas(quem) -> bool:
	return chamas_do_tutu != null if quem == v.tutu else quem.estado == "em_chamas"

# Quanto o corpo cura sozinho agora. Trabalhando, andando ou na mão, nada.
func ritmo(quem) -> float:
	if quem == v.tutu:
		return ritmo_do_tutu()
	if quem.dormindo:
		return EM_CASA if quem.estado == "em_casa" else NA_PRACA
	if not quem.caminho.is_empty():
		return 0.0
	return A_TOA if quem.estado in PARADO or (quem.estado == "livre" and quem.vital.livre >= LIVRE_DESDE) else 0.0

# --- O Tutu ------------------------------------------------------------------------------------------
# Zerou: larga o que faz e vai deitar no Recanto. Sem Recanto ou sem caminho até ele, ao pé da Árvore dos Desejos; sem
# caminho nenhum, deita onde está. Só volta a agir com a vida cheia.

const ATE_DEITAR := 90.0
const AO_PE_DA_ARVORE := 7.0
const TENTATIVAS := 3
const PASSO_DO_TUTU := 3.2
# Tamanho das chamas nele, na medida das do aldeão, e a roda em que nascem, por fora do corpo.
const CHAMAS_DO_TUTU := 2.6
const RODA_DAS_CHAMAS := 0.75

var recuperando := false
var deitado := false
var sem_recanto := false
var tentativas := 0
var prazo := 0.0
var chamas_do_tutu: Node3D

func ritmo_do_tutu() -> float:
	var t = v.tutu
	if recuperando:
		return EM_CASA if deitado else 0.0
	if v.recanto.dormindo():
		return EM_CASA
	if t.dormindo() or (v.rotinas.noite and t.animacao.deitado()):
		return NA_PRACA
	return A_TOA if t.a_toa() and t.caminho.is_empty() else 0.0

func acender_tutu() -> void:
	if chamas_do_tutu == null:
		chamas_do_tutu = v.milagres.chamas_de_pessoa(v.tutu.corpo, CHAMAS_DO_TUTU, RODA_DAS_CHAMAS)

func apagar(quem) -> void:
	if quem != v.tutu:
		v.rotinas.apagar_fogo(quem)
	elif chamas_do_tutu != null:
		quem.vital.queima = 0.0
		v.milagres.fumacinha(quem.corpo)
		chamas_do_tutu.queue_free()
		chamas_do_tutu = null

func cair_tutu() -> void:
	if recuperando:
		return
	var t = v.tutu
	t.humor.largar_tudo()
	t.acordar(0.0)
	t.seguir = 0.0
	t.parar()
	recuperando = true
	deitado = false
	sem_recanto = false
	tentativas = 0
	prazo = ATE_DEITAR

# O turno dele enquanto se recupera (tutu.atualizar). Devolve a velocidade.
func cuidar_tutu(dt: float) -> float:
	if inteiro(v.tutu):
		levantar_tutu()
		return 0.0
	if not deitado:
		prazo -= dt
	if v.recanto.predio != null and not sem_recanto:
		no_recanto(dt)
	else:
		na_arvore()
	return PASSO_DO_TUTU

func no_recanto(dt: float) -> void:
	var r = v.recanto
	if r.fazendo != r.DORMIR and not r.comecar(r.DORMIR):
		sem_recanto = true
		return
	r.cuidar(dt)
	deitado = r.dormindo()
	if not deitado and prazo <= 0.0:
		r.largar()
		sem_recanto = true

func na_arvore() -> void:
	var t = v.tutu
	if deitado and t.vida.fazendo == "deitar":
		return
	deitado = false
	if prazo > 0.0:
		if not t.caminho.is_empty():
			return
		# Chegou, ou uma obra cortou o caminho.
		var aqui: Vector2 = v.rotinas.plano(t.corpo.position)
		var pe: Vector2 = v.rotinas.plano(v.desejos.no.position) if v.desejos.no != null else aqui
		if aqui.distance_to(pe) > AO_PE_DA_ARVORE + 2.0 and tentativas < TENTATIVAS:
			tentativas += 1
			if t.ir(pe + pe.direction_to(aqui) * AO_PE_DA_ARVORE) and not t.caminho.is_empty():
				return
	t.vida.comecar("deitar")
	t.vida.resta = INF
	deitado = true

func levantar_tutu() -> void:
	recuperando = false
	deitado = false
	var r = v.recanto
	if r.fazendo == r.DORMIR:
		# De noite ele já está na cama certa.
		if not v.rotinas.noite:
			r.levantar()
	elif v.tutu.vida.fazendo == "deitar":
		v.tutu.vida.levantar()

# --- Save --------------------------------------------------------------------------------------------

# Vazio pra quem está inteiro. O fogo leva junto a correria: quanto falta, a rota e se ela vai até a água.
func dados_de(quem) -> Dictionary:
	if quem not in feridos and not (quem == v.tutu and recuperando):
		return {}
	var c: Vital = quem.vital
	var d := {vida = c.parte, calma = minf(c.calma, 3600.0)}
	if em_chamas(quem):
		d.fogo = {queima = c.queima, piso = c.piso, do_tutu = c.do_tutu}
		if quem != v.tutu:
			d.fogo.merge({falta = quem.tempo, agua = quem.para_agua, caminho = quem.caminho.duplicate()})
	if quem == v.tutu and recuperando:
		d.recuperando = true
	return d

func restaurar(quem, d: Dictionary) -> void:
	encher(quem)
	if quem == v.tutu:
		recuperando = d.get("recuperando", false)
		deitado = false
		sem_recanto = false
		tentativas = 0
		prazo = ATE_DEITAR
	if d.is_empty():
		return
	var c: Vital = quem.vital
	c.parte = d.vida
	c.calma = d.calma
	feridos[quem] = true
	if not d.has("fogo"):
		return
	c.queima = d.fogo.queima
	c.piso = d.fogo.piso
	c.do_tutu = d.fogo.do_tutu
	if quem == v.tutu:
		acender_tutu()
		return
	quem.chamas = v.milagres.chamas_de_pessoa(quem.corpo)
	quem.estado = "em_chamas"
	quem.tempo = d.fogo.falta
	quem.para_agua = d.fogo.agua and not d.fogo.caminho.is_empty()
	quem.caminho = d.fogo.caminho.duplicate()
	quem.sem_progresso = 0.0
	quem.animar("Man_Run")

static func valido(d: Variant, tutu := false) -> bool:
	if not d is Dictionary or not numero(d.get("vida"), 1.0) or not numero(d.get("calma"), 3600.0) or (d.vida <= 0.0 and not tutu):
		return false
	if d.has("recuperando") and not (tutu and d.recuperando is bool):
		return false
	if not d.has("fogo"):
		return true
	var f = d.fogo
	if not f is Dictionary or not numero(f.get("queima"), QUEIMA_POR) or not numero(f.get("piso"), SOBRA) or not f.get("do_tutu") is bool:
		return false
	return tutu or (numero(f.get("falta"), 10.0) and f.get("agua") is bool and f.get("caminho") is PackedVector2Array)

static func numero(x: Variant, ate: float) -> bool:
	return x is float and x >= 0.0 and x <= ate
