extends RefCounted

# O que o Tutu aprendeu (ideia 34, Jean e GPTÉCO, 29 dez). É do deus: passa de uma ilha pra outra (deus.tutu).
# Cada ação tem a vontade dela, de 0 a 1. Fazer sobe um pouquinho, carinho sobe bastante, tapa desce. O tapa leva a zero de
# verdade, e zero é definitivo: ele nunca mais escolhe aquilo.
# AÇÃO NOVA: uma entrada em ACOES, o caso dela em tutu.gd (alvo_de e decidir) e os dois textos em textos.csv. As ajudas de
# carregar e erguer moram em tutu_ajuda.gd. O sorteio, o ensino, a índole,
# o save e o livrinho (ui/livrinho_tutu.gd) entram sozinhos.
#
# `lado`: pra que lado a ação puxa a índole. `comeca`: a vontade de nascença. `fez`: a mensagem de depois.
# `tipo`: primeiro ele sorteia o tipo (TIPOS), depois a ação dentro dele. Ajudar é uma família: conta uma vez só na índole, nunca
# sai duas vezes seguidas, e a lição numa mexe um pouco nas outras. `pesa` (1): quanto conta na índole. `gosto`, `carinho` e `vivido`: no lugar de GOSTINHO, CARINHO e VIVIDO_MAU. `saber`: só existe (sorteio, lição da família, livrinho) depois de aprendida no Livro da Criação; numa lista, basta uma.
# `coco_na_porta` e as de brinquedo têm hora própria (tutu_coco.gd e recanto.gd): não entram no sorteio geral (tutu.decidir).
const ACOES := {
	"madeira": {tipo = "ajudar", lado = 1.0, comeca = 0.50, nome = "TUTU_ACAO_MADEIRA", fez = "TUTU_FEZ_MADEIRA"},
	"pedra": {tipo = "ajudar", lado = 1.0, comeca = 0.50, nome = "TUTU_ACAO_PEDRA", fez = "TUTU_FEZ_PEDRA"},
	"comida": {tipo = "ajudar", lado = 1.0, comeca = 0.50, nome = "TUTU_ACAO_COMIDA", fez = "TUTU_FEZ_COMIDA"},
	"obra": {tipo = "ajudar", lado = 1.0, comeca = 0.50, nome = "TUTU_ACAO_OBRA", fez = "TUTU_FEZ_OBRA"},
	"construir": {tipo = "ajudar", lado = 1.0, comeca = 0.50, saber = "tutu_construtor", nome = "TUTU_ACAO_CONSTRUIR", fez = "TUTU_FEZ_CONSTRUIR"},
	"brincar": {tipo = "brincar", lado = 1.0, comeca = 0.50, nome = "TUTU_ACAO_BRINCAR", fez = "TUTU_FEZ_BRINCAR"},
	"jogar_gente": {tipo = "aprontar", lado = -1.0, comeca = 0.35, nome = "TUTU_ACAO_JOGAR", fez = "TUTU_FEZ_JOGAR_GENTE"},
	"enterrar": {tipo = "coco", lado = 1.0, comeca = 0.50, pesa = 0.5, nome = "TUTU_ACAO_ENTERRAR", fez = "TUTU_FEZ_ENTERRAR"},
	"comer_coco": {tipo = "coco", lado = 0.0, comeca = 0.25, nome = "TUTU_ACAO_COMER_COCO", fez = "TUTU_FEZ_COMER_COCO"},
	"jogar_coco": {tipo = "coco", lado = -1.0, comeca = 0.25, pesa = 0.5, nome = "TUTU_ACAO_JOGAR_COCO", fez = "TUTU_FEZ_JOGAR_COCO"},
	"coco_na_porta": {tipo = "coco", lado = -1.0, comeca = 0.35, pesa = 0.5, nome = "TUTU_ACAO_COCO_NA_PORTA", fez = "TUTU_FEZ_COCO_NA_PORTA"},
	"chuva": {tipo = "milagre", lado = 1.0, comeca = 0.50, saber = "tutu_chuva", nome = "TUTU_ACAO_CHUVA", fez = "TUTU_FEZ_CHUVA"},
	"fogo": {tipo = "milagre", lado = -1.0, comeca = 0.15, saber = "tutu_fogo", nome = "TUTU_ACAO_FOGO", fez = "TUTU_FEZ_FOGO"},
	"comer_gente": {tipo = "aprontar", lado = -1.0, comeca = 0.12, gosto = 0.25, carinho = 0.10, vivido = 0.10, nome = "TUTU_ACAO_COMER_GENTE", fez = "TUTU_FEZ_COMER_GENTE"},
	"brinquedo_carinho": {tipo = "brinquedo", lado = 0.0, comeca = 0.30, saber = SOLTOS, nome = "TUTU_ACAO_BRINQUEDO_CARINHO", fez = "TUTU_FEZ_BRINQUEDO_CARINHO"},
	"brinquedo_bater": {tipo = "brinquedo", lado = 0.0, comeca = 0.40, saber = SOLTOS, nome = "TUTU_ACAO_BRINQUEDO_BATER", fez = "TUTU_FEZ_BRINQUEDO_BATER"},
	"brinquedo_jogar": {tipo = "brinquedo", lado = 0.0, comeca = 0.30, saber = SOLTOS, nome = "TUTU_ACAO_BRINQUEDO_JOGAR", fez = "TUTU_FEZ_BRINQUEDO_JOGAR"},
}
# Os brinquedos que ele acaricia, bate ou joga longe (brinquedo.gd, `solto`); o arranhador ele só arranha.
const SOLTOS := ["tutu_novelo", "tutu_peixe"]
# Quanto o tipo pesa no sorteio: a soma das vontades do que dá pra fazer agora, até este teto. Ação nova entra no tipo dela sem
# mexer no teto: divide a vez com as do mesmo tipo e não tira a dos outros. O que ele aprendeu a gostar passa por cima do teto.
# Hoje cada teto é a soma das de nascença. Ajudar não soma: pesa a que ele mais gosta. Brinquedo tem o relógio do Recanto.
const TIPOS := {"brincar": 0.50, "aprontar": 0.47, "coco": 1.00, "milagre": 0.65, "brinquedo": 1.00}
# Continuar à toa está sempre no sorteio: senão a ação que sobrasse sairia sempre, por menor que fosse a vontade.
const A_TOA := 0.30
const CARINHO := 0.30
const TAPA := 0.60
# O que a lição numa ajuda faz nas outras: um quarto dela. Só o tapa direto zera.
const CARINHO_NA_FAMILIA := 1.1
const TAPA_NA_FAMILIA := 0.9
const FAMILIA_ATE := 0.02
# Abaixo desta parte da vontade de nascença, o tapa zera: uns quatro seguidos, saindo dela.
const ZERA := 0.15
# Quanto cada ato aumenta a vontade, sem teto: cada vez menos perto de 1.
const GOSTINHO := 0.02
# Abaixo desta parte da vontade de nascença, depois de tapa, ele às vezes vai, hesita e desiste.
const HESITA := 0.5
const DESISTE := 0.5

# Índole: de -1 (mau) a 1 (bom). O jogador não vê número nem aviso; a aparência dele vai sair daqui.
const VIVIDO_BOM := 0.02
const VIVIDO_MAU := 0.04
const VIVIDO_ATE := 0.3
const INDOLE_POR_MINUTO := 0.05
# Três coisas aprendidas até o fim levam a índole ao extremo.
const INDOLE_CHEIA := 3.0
var indole := 0.0
var vivido := 0.0

# Ação -> {vontade, rumo (última lição: 1 carinho, -1 tapa, 0 nenhuma), feitas}.
var acoes := {}
# O último ato dele e se ele já valeu uma lição: uma só por ato.
var ultimo := ""
var ensinado := false
# O ato de agora foi por ordem (Só ajudar): não vira gosto, índole nem lição, mesmo que o jogador solte ele no meio (GPTÉCO, 29 dez).
var mandado := false

func _init() -> void:
	for a in ACOES:
		acoes[a] = {vontade = ACOES[a].comeca, rumo = 0, feitas = 0}

func vontade(a: String) -> float:
	return acoes[a].vontade

static func ajuda(a: String) -> bool:
	return ACOES[a].tipo == "ajudar"

# `conhecimentos`: os do deus (deus.conhecimentos).
static func existe(a: String, conhecimentos: Array) -> bool:
	var saber = ACOES[a].get("saber", "")
	return saber.any(func(s): return s in conhecimentos) if saber is Array else saber == "" or saber in conhecimentos

# O que saiu no sorteio passado: só pra não ajudar duas vezes seguidas.
var passado := ""

func ajudou_agora() -> bool:
	return ACOES.has(passado) and ajuda(passado)

# Uma das `possiveis` ou "" (continuar à toa): o tipo primeiro, e a vontade de cada uma escolhe qual.
func sortear(possiveis: Array) -> String:
	var grupos := {}
	for a in possiveis:
		if vontade(a) > 0.0 and not (ajuda(a) and ajudou_agora()):
			grupos.get_or_add(ACOES[a].tipo, {})[a] = vontade(a)
	var roda := {}
	for tipo in grupos:
		roda[tipo] = peso_do_tipo(tipo, grupos[tipo])
	passado = por_peso(roda, A_TOA)
	if passado != "":
		passado = por_peso(grupos[passado])
	return passado

# `vontades`: ação -> vontade das que dão pra fazer agora.
static func peso_do_tipo(tipo: String, vontades: Dictionary) -> float:
	if tipo == "ajudar":
		return vontades.values().max()
	var soma := 0.0
	var gosto := 0.0
	for a in vontades:
		soma += vontades[a]
		gosto += maxf(0.0, vontades[a] - ACOES[a].comeca)
	return no_teto(soma, gosto, TIPOS[tipo])

static func no_teto(soma: float, gosto: float, teto: float) -> float:
	return minf(soma, teto + gosto)

# "" quando cai no `nada`.
static func por_peso(pesos: Dictionary, nada := 0.0) -> String:
	var k: float = randf() * (nada + pesos.values().reduce(func(x, y): return x + y, 0.0))
	for a in pesos:
		k -= pesos[a]
		if k < 0.0:
			return a
	return "" if nada > 0.0 or pesos.is_empty() else pesos.keys()[-1]

func largando(a: String) -> bool:
	return acoes[a].rumo < 0 and vontade(a) < ACOES[a].comeca * HESITA

func hesita(a: String) -> bool:
	return largando(a) and randf() < DESISTE

# Começou um ato: ainda não valeu lição.
func comecou(a: String) -> void:
	ultimo = a
	ensinado = false

func fez(a: String) -> void:
	var dela: Dictionary = acoes[a]
	dela.feitas += 1
	# Mandado, ele não toma gosto nem muda de lado.
	if ajudando or mandado:
		return
	var ficha: Dictionary = ACOES[a]
	# O `gosto` maior só vem se a vez passada ficou sem tapa: quem é repreendido não toma gosto.
	var quanto: float = ficha.get("gosto", GOSTINHO) if dela.feitas > 1 and dela.rumo >= 0 else GOSTINHO
	dela.vontade += quanto * dela.vontade * (1.0 - dela.vontade)
	var viveu: float = ficha.lado * ficha.get("pesa", 1.0) * (VIVIDO_BOM if ficha.lado > 0.0 else ficha.get("vivido", VIVIDO_MAU))
	vivido = clampf(vivido + viveu, -VIVIDO_ATE, VIVIDO_ATE)

func ensinar(a: String, carinho: bool, conhecimentos := []) -> void:
	var dela: Dictionary = acoes[a]
	ensinado = true
	dela.rumo = 1 if carinho else -1
	if carinho:
		if dela.vontade > 0.0:
			dela.vontade += (1.0 - dela.vontade) * ACOES[a].get("carinho", CARINHO)
	else:
		dela.vontade *= TAPA
		if dela.vontade < ACOES[a].comeca * ZERA:
			dela.vontade = 0.0
	if not ajuda(a):
		return
	for outra in ACOES:
		if outra != a and ajuda(outra) and existe(outra, conhecimentos) and vontade(outra) > 0.0:
			var v := vontade(outra)
			acoes[outra].vontade = minf(v * CARINHO_NA_FAMILIA, 1.0) if carinho else maxf(v * TAPA_NA_FAMILIA, minf(v, FAMILIA_ATE))

# Pra onde a índole anda: o que ele aprendeu a gostar e a largar, mais o que ele viveu. As ajudas contam juntas, como uma.
func alvo_da_indole() -> float:
	var soma := 0.0
	var ajudas := 0.0
	var quantas := 0
	for a in ACOES:
		var c: float = ACOES[a].comeca
		var v: float = vontade(a)
		var puxa: float = ACOES[a].lado * ACOES[a].get("pesa", 1.0) * ((v - c) / (1.0 - c) if v > c else (v - c) / c)
		if ajuda(a):
			ajudas += puxa
			quantas += 1
		else:
			soma += puxa
	return clampf((soma + ajudas / quantas) / INDOLE_CHEIA + vivido, -1.0, 1.0)

func atualizar(dt: float) -> void:
	afagos_resta = maxf(0.0, afagos_resta - dt)
	if afagos_resta <= 0.0:
		afagos = 0
	indole = move_toward(indole, alvo_da_indole(), INDOLE_POR_MINUTO * dt / 60.0)

# --- Alegria e modo (rodada 3) --------------------------------------------------------------------------
# Quem gasta e devolve é tutu_humor.gd. O jogador só vê a carinha no cartão e o corpo dele, nunca o número.

const ALEGRIA := 70.0
# Por minuto: mandado ajudar, com serviço e sem; e solto, até LIVRE_ATE.
static var CANSA := 5.0
static var ESPERA := 2.0
const DESCANSA := 2.5
const LIVRE_ATE := 80.0
const BRINQUEDO := 6.0
const BRINCAR := 5.0
const NOITE_NO_RECANTO := 10.0
const AFAGO := 4.0
const BATIDA := 4.0
# Carinho repetido vale menos, como no alinhamento: cada um AFAGO_QUEDA do anterior, até passar AFAGO_VOLTA segundos sem nenhum.
const AFAGO_QUEDA := 0.7
const AFAGO_VOLTA := 1200.0
# Abaixo disto ele está cansado, e abaixo disto, irritado.
const CANSADO := 60.0
const IRRITADO := 30.0
# Depois da birra só volta a obedecer com esta alegria, e as ajudas perdem esta parte da vontade.
const OBEDECE := 50.0
const BIRRA_TIRA := 0.05
var alegria := ALEGRIA
# O jogador mandou só ajudar; está no mato; ainda não obedece.
var ajudando := false
var birra := false
var emburrado := false
var afagos := 0
var afagos_resta := 0.0

# 0 normal, 1 cansado, 2 irritado.
func fase() -> int:
	return 0 if alegria >= CANSADO else 1 if alegria >= IRRITADO else 2

func alegrar(quanto: float) -> void:
	alegria = clampf(alegria + quanto, 0.0, 100.0)

func afagado() -> void:
	alegrar(AFAGO * pow(AFAGO_QUEDA, afagos))
	afagos = mini(afagos + 1, 100)
	afagos_resta = AFAGO_VOLTA

# Quem abusa cria um Tutu que gosta menos de ajudar. Só o tapa direto zera: aqui nada chega a zero.
func birrou() -> void:
	ajudando = false
	birra = true
	emburrado = true
	for a in ACOES:
		if ajuda(a) and vontade(a) > 0.0:
			acoes[a].vontade = maxf(vontade(a) * (1.0 - BIRRA_TIRA), minf(vontade(a), FAMILIA_ATE))

# --- No livrinho ------------------------------------------------------------------------------------

# Ele já fez, ou já levou lição disso.
func conhecida(a: String) -> bool:
	return acoes[a].feitas > 0 or acoes[a].rumo != 0

# --- Save -------------------------------------------------------------------------------------------

func dados() -> Dictionary:
	return {acoes = acoes.duplicate(true), indole = indole, vivido = vivido, ultimo = ultimo, ensinado = ensinado, mandado = mandado, passado = passado,
		alegria = alegria, ajudando = ajudando, birra = birra, emburrado = emburrado, afagos = afagos, afagos_resta = afagos_resta}

static func fracao(x, de: float, ate: float) -> bool:
	return x is float and is_finite(x) and x >= de and x <= ate

static func valido(d) -> bool:
	if not d is Dictionary or not d.get("acoes") is Dictionary or not d.get("ultimo") is String or not d.get("ensinado") is bool \
			or not d.get("passado", "") is String:
		return false
	if not fracao(d.get("indole"), -1.0, 1.0) or not fracao(d.get("vivido"), -VIVIDO_ATE, VIVIDO_ATE):
		return false
	if not fracao(d.get("alegria", ALEGRIA), 0.0, 100.0) or not fracao(d.get("afagos_resta", 0.0), 0.0, AFAGO_VOLTA) or not d.get("afagos", 0) is int or d.get("afagos", 0) < 0:
		return false
	if ["ajudando", "birra", "emburrado", "mandado"].any(func(c): return not d.get(c, false) is bool):
		return false
	return d.acoes.keys().all(func(a):
		var x = d.acoes[a]
		return a is String and x is Dictionary and fracao(x.get("vontade"), 0.0, 1.0) and x.get("rumo") is int and absi(x.rumo) <= 1 \
			and x.get("feitas") is int and x.feitas >= 0)

# Ação que saiu do jogo é esquecida; a que ainda não estava no save fica de nascença.
func carregar(d: Dictionary) -> void:
	_init()
	for a in d.get("acoes", {}):
		if ACOES.has(a):
			acoes[a] = d.acoes[a].duplicate()
	indole = d.get("indole", 0.0)
	vivido = d.get("vivido", 0.0)
	ultimo = d.get("ultimo", "") if ACOES.has(d.get("ultimo", "")) else ""
	ensinado = d.get("ensinado", false)
	mandado = d.get("mandado", false)
	passado = d.get("passado", "")
	alegria = d.get("alegria", ALEGRIA)
	birra = d.get("birra", false)
	emburrado = d.get("emburrado", false) or birra
	ajudando = d.get("ajudando", false) and not emburrado
	afagos = d.get("afagos", 0)
	afagos_resta = d.get("afagos_resta", 0.0)
