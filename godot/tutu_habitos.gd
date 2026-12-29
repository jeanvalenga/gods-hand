extends RefCounted

# O que o Tutu aprendeu (ideia 34, Jean e GPTÉCO, 29 dez). É do deus: passa de uma ilha pra outra (deus.tutu).
# Cada ação tem a vontade dela, de 0 a 1. Fazer sobe um pouquinho, carinho sobe bastante, tapa desce. O tapa leva a zero de
# verdade, e zero é definitivo: ele nunca mais escolhe aquilo.
# AÇÃO NOVA: uma entrada em ACOES, o caso dela em tutu.gd (alvo_de e decidir) e os dois textos em textos.csv. O sorteio, o ensino, a índole,
# o save e o livrinho (ui/livrinho_tutu.gd) entram sozinhos.
#
# `lado`: pra que lado a ação puxa a índole. `comeca`: a vontade de nascença. `ajuda`: nunca duas seguidas. `fez`: a mensagem de depois.
const ACOES := {
	"madeira": {lado = 1.0, comeca = 0.50, ajuda = true, nome = "TUTU_ACAO_MADEIRA", fez = "TUTU_FEZ_MADEIRA"},
	"brincar": {lado = 1.0, comeca = 0.50, nome = "TUTU_ACAO_BRINCAR", fez = "TUTU_FEZ_BRINCAR"},
	"jogar_gente": {lado = -1.0, comeca = 0.35, nome = "TUTU_ACAO_JOGAR", fez = "TUTU_FEZ_JOGAR_GENTE"},
}
# Continuar à toa está sempre no sorteio: senão a ação que sobrasse sairia sempre, por menor que fosse a vontade.
const A_TOA := 0.30
const CARINHO := 0.30
const TAPA := 0.60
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
var indole := 0.0
var vivido := 0.0

# Ação -> {vontade, rumo (última lição: 1 carinho, -1 tapa, 0 nenhuma), feitas}.
var acoes := {}
# O último ato dele e se ele já valeu uma lição: uma só por ato.
var ultimo := ""
var ensinado := false

func _init() -> void:
	for a in ACOES:
		acoes[a] = {vontade = ACOES[a].comeca, rumo = 0, feitas = 0}

func vontade(a: String) -> float:
	return acoes[a].vontade

# O que saiu no sorteio passado: só pra não repetir ajuda.
var passado := ""

# Uma das `possiveis` ou "" (continuar à toa).
func sortear(possiveis: Array) -> String:
	var roda := possiveis.filter(func(a): return vontade(a) > 0.0 and not (ACOES[a].get("ajuda", false) and passado == a))
	var total := A_TOA
	for a in roda:
		total += vontade(a)
	var k := randf() * total
	passado = ""
	for a in roda:
		k -= vontade(a)
		if k < 0.0:
			passado = a
			break
	return passado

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
	dela.vontade += GOSTINHO * dela.vontade * (1.0 - dela.vontade)
	vivido = clampf(vivido + (VIVIDO_BOM if ACOES[a].lado > 0.0 else -VIVIDO_MAU), -VIVIDO_ATE, VIVIDO_ATE)

func ensinar(a: String, carinho: bool) -> void:
	var dela: Dictionary = acoes[a]
	ensinado = true
	dela.rumo = 1 if carinho else -1
	if carinho:
		if dela.vontade > 0.0:
			dela.vontade += (1.0 - dela.vontade) * CARINHO
	else:
		dela.vontade *= TAPA
		if dela.vontade < ACOES[a].comeca * ZERA:
			dela.vontade = 0.0

# Pra onde a índole anda: o que ele aprendeu a gostar e a largar, mais o que ele viveu.
func alvo_da_indole() -> float:
	var soma := 0.0
	for a in ACOES:
		var c: float = ACOES[a].comeca
		var v: float = vontade(a)
		soma += ACOES[a].lado * ((v - c) / (1.0 - c) if v > c else (v - c) / c)
	return clampf(soma / ACOES.size() + vivido, -1.0, 1.0)

func atualizar(dt: float) -> void:
	indole = move_toward(indole, alvo_da_indole(), INDOLE_POR_MINUTO * dt / 60.0)

# --- No livrinho ------------------------------------------------------------------------------------

const ADORA := 0.7
const GOSTA := 0.4

# "" se ele nunca fez.
func palavra(a: String) -> String:
	if acoes[a].feitas == 0 and acoes[a].rumo == 0:
		return ""
	var v := vontade(a)
	if v <= 0.0:
		return "LIVRINHO_NUNCA_MAIS"
	if largando(a):
		return "LIVRINHO_LARGANDO"
	return "LIVRINHO_ADORA" if v >= ADORA else "LIVRINHO_GOSTA" if v >= GOSTA else "LIVRINHO_AS_VEZES"

# --- Save -------------------------------------------------------------------------------------------

func dados() -> Dictionary:
	return {acoes = acoes.duplicate(true), indole = indole, vivido = vivido, ultimo = ultimo, ensinado = ensinado, passado = passado}

static func fracao(x, de: float, ate: float) -> bool:
	return x is float and is_finite(x) and x >= de and x <= ate

static func valido(d) -> bool:
	if not d is Dictionary or not d.get("acoes") is Dictionary or not d.get("ultimo") is String or not d.get("ensinado") is bool \
			or not d.get("passado", "") is String:
		return false
	if not fracao(d.get("indole"), -1.0, 1.0) or not fracao(d.get("vivido"), -VIVIDO_ATE, VIVIDO_ATE):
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
	passado = d.get("passado", "")
