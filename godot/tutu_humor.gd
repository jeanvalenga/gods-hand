extends RefCounted

# Livre ou "Só ajudar" (ideia 34, rodada 3, Jean e GPTÉCO, 29 dez). Mandado ajudar, o Tutu emenda um serviço no outro, não
# apronta e não aprende nada, e a alegria cai. O corpo mostra em três fases: normal, cansado e irritado. No zero ele faz birra:
# corre pro mato até o outro dia e passa a gostar um pouco menos de ajudar. Solto, se espreguiça e sai correndo.
# A alegria, o modo e a birra são do deus e vão no save (tutu_habitos.gd); aqui fica só o que ele faz com isso.
const Habitos = preload("res://tutu_habitos.gd")
const AJUDAS := ["madeira", "pedra", "comida", "obra", "construir"]
# O respiro entre um serviço e outro, e de quanto em quanto ele procura o próximo.
static var ENTRE_SERVICOS := Vector2(6, 10)
const PROCURA_A_CADA := 1.0
# Cansado: anda mais devagar e para no caminho pra tomar fôlego.
const LENTO := 0.8
const ENTRE_FOLEGOS := Vector2(6, 11)
const FOLEGO := 2.2
# Irritado: larga um serviço em cada três, com a carga já nas patas.
const LARGA := 1.0 / 3.0
const LARGA_EM := Vector2(2, 6)
# A birra é no mato: uma árvore longe da praça, a esta distância dele.
const MATO := Vector2(25, 80)
const TENTATIVAS := 6
const CORRENDO := 7.5

var vila: Node3D
var pausa := 0.0
var procura := 0.0
var olha_obra := 0.0
var ultima := ""
# O que ele leva agora, e em quanto tempo para pra respirar ou larga.
var levando: Node3D
var larga_em := INF
var folego_em := 0.0
var folego := 0.0
# Acabou de ser solto: 2 vai se espreguiçar, 1 vai sair correndo.
var festa := 0
var refugio := Vector2.INF
var fugas := 0
var passou_noite := false

func _init(cena: Node3D) -> void:
	vila = cena

func dele() -> RefCounted:
	return vila.deus.tutu

# Num serviço ou no respiro entre dois.
func em_servico() -> bool:
	var t = vila.tutu
	return t.ajuda.ocupado() or t.carga != null or is_instance_valid(t.arvore) or pausa > 0.0

# --- O tempo passando -----------------------------------------------------------------------------------

func passar(dt: float) -> void:
	var h := dele()
	var noite: bool = vila.rotinas.noite
	pausa = maxf(0.0, pausa - dt)
	if h.ajudando:
		if not noite:
			h.alegrar(-(h.CANSA if em_servico() else h.ESPERA) * dt / 60.0)
		if h.alegria <= 0.0:
			fazer_birra()
		else:
			trocar_pela_obra(dt)
	elif not noite and h.alegria < h.LIVRE_ATE:
		h.alegria = minf(h.LIVRE_ATE, h.alegria + h.DESCANSA * dt / 60.0)
	if h.birra:
		if noite:
			passou_noite = true
		elif passou_noite:
			voltar_do_mato()
	elif h.emburrado and h.alegria >= h.OBEDECE:
		h.emburrado = false
	if festa > 0:
		festejar()

# Quanto o corpo mostra: cansaço e irritação (animacao_tutu.gd). Só enquanto ele obedece; livre, anda como sempre.
func mostrar() -> void:
	var h := dele()
	var fase: int = h.fase() if h.ajudando else 0
	vila.tutu.animacao.sentir(1.0 if fase == 1 else 0.0, 1.0 if fase == 2 or h.birra else 0.0, folego > 0.0)

# --- Só ajudar ------------------------------------------------------------------------------------------

func alternar() -> void:
	if dele().ajudando:
		soltar()
	else:
		mandar()

func mandar() -> void:
	var h := dele()
	var t = vila.tutu
	if h.ajudando or h.emburrado:
		return
	h.ajudando = true
	festa = 0
	pausa = 0.0
	procura = 0.0
	# O que ele aprontava para ali mesmo; a ajuda que já começou continua, e quem estava nas patas desce vivo.
	t.recente = 0.0
	t.vitima = null
	if t.carga and not t.ajuda.ocupado() and t.carga not in vila.rotinas.reservas:
		t.soltar()
	if not vila.rotinas.noite:
		t.acordar(0.0)
	t.animacao.reagir("carinho")

func soltar() -> void:
	var h := dele()
	if not h.ajudando:
		return
	h.ajudando = false
	festa = 2
	pausa = 0.0
	vila.tutu.espera = randf_range(vila.tutu.ENTRE_ATOS.x, vila.tutu.ENTRE_ATOS.y)

# Se ainda leva ou ergue alguma coisa, termina antes.
func festejar() -> void:
	var t = vila.tutu
	if dele().ajudando or dele().birra or vila.rotinas.noite:
		festa = 0
	elif festa == 2 and t.a_toa():
		t.acordar(0.0)
		t.vida.comecar("espreguicar")
		festa = 1
	elif festa == 1 and t.vida.fazendo == "":
		festa = 0
		if t.a_toa() and t.vida.passear("fora", CORRENDO):
			t.animacao.reagir("carinho")

# Livre e de dia, escolhe o próximo serviço. Verdadeiro se saiu.
func trabalhar(dt: float) -> bool:
	var h := dele()
	if not h.ajudando or vila.rotinas.noite or (pausa > 0.0 and h.fase() > 0):
		return false
	procura -= dt
	if procura > 0.0:
		return false
	procura = PROCURA_A_CADA
	var t = vila.tutu
	# Alegre, ele nem respira com uma obra pronta pra erguer (Jean, 29 dez).
	if pausa > 0.0 and t.alvo_de("construir") == null:
		return false
	pausa = 0.0
	var alvos := {}
	for a in AJUDAS:
		var alvo: Node3D = t.alvo_de(a) if h.vontade(a) > 0.0 else null
		if alvo:
			alvos[a] = alvo
	t.arvore = null
	if alvos.is_empty():
		return false
	var qual := escolher(alvos.keys())
	ultima = qual
	t.vida.largar()
	t.parar()
	t.comecar_ato(qual, alvos[qual])
	return true

# Indo buscar alguma coisa, com as patas vazias, e uma obra ficou pronta pra erguer: larga a viagem e vai (Jean, 29 dez). Com
# carga, entrega antes; a emenda é em `trabalhar`.
func trocar_pela_obra(dt: float) -> void:
	olha_obra -= dt
	if olha_obra > 0.0:
		return
	olha_obra = PROCURA_A_CADA
	var t = vila.tutu
	var tarefa: Dictionary = t.ajuda.tarefa
	var buscando: bool = is_instance_valid(t.arvore) or (tarefa.get("fase", "") == "indo" and tarefa.acao != "construir")
	if not buscando or t.carga != null or vila.rotinas.noite or t.seguir > 0.0 or t.saindo:
		return
	var obra: Node3D = t.alvo_de("construir")
	if obra == null:
		return
	largar_tudo()
	ultima = "construir"
	t.comecar_ato("construir", obra)

# Obra com tudo, pra erguer, e obra esperando material vão na frente. No resto vale o gosto dele, sem repetir enquanto houver outra coisa.
func escolher(quais: Array) -> String:
	for a in ["construir", "obra"]:
		if a in quais:
			return a
	if quais.size() > 1:
		quais.erase(ultima)
	var pesos := {}
	for a in quais:
		pesos[a] = dele().vontade(a)
	return Habitos.por_peso(pesos)

# Entregou. Normal, já olha pro próximo; cansado, boceja; irritado, senta de costas.
func acabou_servico() -> void:
	pausa = randf_range(ENTRE_SERVICOS.x, ENTRE_SERVICOS.y)
	procura = 0.0
	var fase: int = dele().fase()
	if fase > 0:
		vila.tutu.vida.comecar("bocejar" if fase == 1 else "emburrar")
		pausa = maxf(pausa, vila.tutu.vida.resta + 0.6)

# A cada passo com carga nas patas. Verdadeiro se ele largou ou parou pra respirar.
func pesar(dt: float) -> bool:
	var t = vila.tutu
	var h := dele()
	folego = maxf(0.0, folego - dt)
	if not h.ajudando or t.carga == null:
		levando = null
		folego = 0.0
		return false
	var fase: int = h.fase()
	if levando != t.carga:
		levando = t.carga
		larga_em = randf_range(LARGA_EM.x, LARGA_EM.y) if fase == 2 and randf() < LARGA else INF
		folego_em = randf_range(ENTRE_FOLEGOS.x, ENTRE_FOLEGOS.y)
	if t.ajuda.ceifando():
		return false
	larga_em -= dt
	if larga_em <= 0.0:
		largar_servico()
		return true
	if fase == 1:
		folego_em -= dt
		if folego_em <= 0.0:
			folego_em = randf_range(ENTRE_FOLEGOS.x, ENTRE_FOLEGOS.y)
			folego = FOLEGO
	return folego > 0.0

# Já decidiu largar o que tem nas patas: nem mira com o Coletor avançado (GPTÉCO, 29 dez), leva a pé até cansar.
func vai_largar() -> bool:
	return levando != null and levando == vila.tutu.carga and larga_em < INF

# O que ele leva cai ali mesmo e volta a ser de todos.
func largar_servico() -> void:
	var t = vila.tutu
	largar_tudo()
	t.vida.comecar("emburrar")
	pausa = t.vida.resta + 0.6

func largar_tudo() -> void:
	var t = vila.tutu
	if t.ajuda.ocupado():
		t.ajuda.desistir()
	elif t.carga in vila.rotinas.reservas:
		t.largar_tronco()
	elif t.carga:
		t.soltar()
	t.arvore = null
	t.vitima = null

# --- Birra ----------------------------------------------------------------------------------------------

func fazer_birra() -> void:
	largar_tudo()
	dele().birrou()
	vila.tutu.acordar(0.0)
	vila.tutu.seguir = 0.0
	vila.tutu.animacao.reagir("tapa")
	festa = 0
	pausa = 0.0
	refugio = Vector2.INF
	fugas = 0
	passou_noite = false

func voltar_do_mato() -> void:
	dele().birra = false
	refugio = Vector2.INF
	vila.tutu.vida.largar()
	vila.tutu.espera = randf_range(vila.tutu.ENTRE_ATOS.x, vila.tutu.ENTRE_ATOS.y)

# O passo dele no mato: corre até lá e fica emburrado ou deitado. Devolve a velocidade.
func no_mato(dt: float) -> float:
	var t = vila.tutu
	if t.vida.cuidar(dt):
		return t.vida.velocidade
	if t.caminho.is_empty():
		var aqui: Vector2 = vila.rotinas.plano(t.corpo.position)
		if aqui.distance_to(refugio) > 6.0 and fugas < TENTATIVAS:
			# A primeira vez, ou uma obra nova cortou o caminho.
			fugas += 1
			refugio = achar_mato(aqui)
		if t.caminho.is_empty():
			t.vida.comecar("deitar" if vila.rotinas.noite or randf() < 0.5 else "emburrar")
	return CORRENDO

# Já toma o caminho. Salvo no meio da birra, ele procura de novo: perto de uma árvore longe da vila, fica onde está.
func achar_mato(aqui: Vector2) -> Vector2:
	var t = vila.tutu
	var r = vila.rotinas
	var praca: Vector2 = vila.cidade.praca.centro
	var arvores: Array = r.reservas.keys().filter(func(n): return r.reservas[n] > 0 and not n.scene_file_path.ends_with("/pedra.glb") and n not in vila.voos and n != vila.segurado)
	var lugares: Array = arvores.map(func(n): return r.plano(n.position)).filter(func(q): return q.distance_to(aqui) < MATO.y)
	if refugio == Vector2.INF and aqui.distance_to(praca) > r.raio_da_vila() and lugares.any(func(q): return q.distance_to(aqui) < 5.0):
		return aqui
	lugares = lugares.filter(func(q): return q.distance_to(aqui) > MATO.x)
	lugares.sort_custom(func(a, b): return a.distance_squared_to(praca) > b.distance_squared_to(praca))
	lugares = lugares.slice(0, TENTATIVAS * 2)
	lugares.shuffle()
	for q in lugares.slice(0, TENTATIVAS):
		var beira: Vector2 = q + q.direction_to(aqui) * 2.5
		if t.ir(beira) and not t.caminho.is_empty() and t.caminho[-1].distance_to(beira) < 4.0:
			return t.caminho[-1]
	var fora = r.ponto_nos_arredores(aqui)
	if fora != null and t.ir(fora) and not t.caminho.is_empty():
		return t.caminho[-1]
	t.parar()
	return aqui

# --- No cartão ------------------------------------------------------------------------------------------

# A carinha da alegria (ui/carinhas.png), da brava à sorridente.
func carinha() -> int:
	var h := dele()
	return 0 if h.birra or h.alegria < h.IRRITADO else 1 if h.alegria < h.CANSADO else 2 if h.alegria < 70.0 else 3 if h.alegria < 85.0 else 4

# O modo em palavras, com o que ele está fazendo. Vazio: livre e sem nada pra dizer.
func no_cartao(acao: String) -> String:
	var h := dele()
	if h.birra:
		return vila.tr("TUTU_DE_BIRRA")
	if not h.ajudando:
		return acao
	if acao == "":
		acao = ["", vila.tr("TUTU_CANSADO"), vila.tr("TUTU_IRRITADO")][h.fase()]
	return vila.tr("TUTU_SO_AJUDANDO") + ("" if acao == "" else " • " + acao)
