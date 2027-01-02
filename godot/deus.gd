extends RefCounted

# T1 · O que é do deus e vale para todas as cidades: fé, Essência, conhecimentos, alinhamento,
# milagres aprendidos e o aprendizado do Tutu. A fé dos módulos antigos (rotinas.fe)
# é lida e gravada aqui.

var fe := 20.0
var essencia := 0
var conhecimentos: Array[String] = []
# Essência v1: ilha -> marcos já pagos (essencia.gd). Uma vez por ilha, pra sempre.
var marcos := {}
# 4B.1 (Jean, 23 dez): bem mais lento, 100% só lá pela terceira ilha. Guardado de -10.000 a +10.000 (centésimos de
# por cento) e mostrado em por cento. É do deus: passa de uma ilha pra outra. Só muda por agir(), desfazer(), ignorar() e viver().
const TETO := 10000
# O grosso vem de como a vila vive (viver, lá embaixo); os atos somam por cima (ideia 32, Jean, 29 dez).
const ATOS := {
	"casa": 30, "colheita": 20, "santuario": 200, "chuva": 30, "carinho": 15, "cura": 30,
	"totem": -300, "fogo": -30, "arremesso": -40, "arremesso_crianca": -150,
	"pedrada": -40, "pedrada_crianca": -120, "mar": -80, "mar_crianca": -150, "arrancar": -5,
}
# Repetir o mesmo ato rende cada vez menos; cada repetição é esquecida em DESCANSO segundos de simulação.
const CANSACO := 0.25
const DESCANSO := 180.0
# Jogar gente no mar e machucar criança (Jean, 25 dez), chover e fazer carinho (Jean, 26 dez: dava pra encher a bondade
# só repetindo) e curar (2 jan, igual à chuva): atos da mesma TRAVA dividem um contador só. O efeito no trigo, no fogo e no Tutu não muda. Cada vez em
# sequência vale TRAVA_QUEDA da anterior, até não mudar mais nada, e só volta a valer inteiro depois de TRAVA_VOLTA
# segundos de simulação sem nenhum. SEGREDO: nenhum texto, aviso, dica ou número pode contar isso ao jogador.
const TRAVA := {"mar": "mar", "mar_crianca": "mar", "arremesso_crianca": "crianca", "pedrada_crianca": "crianca",
	"chuva": "chuva", "carinho": "carinho", "cura": "cura"}
const TRAVA_QUEDA := 0.7
const TRAVA_VOLTA := 1200.0
# Trava -> {vezes, resta}: quantas vezes seguidas e quanto falta para esquecer.
var travas := {}
var alinhamento := 0
# Ato -> quantas repetições ainda pesam.
var repetidos := {}
var milagres: Array[String] = ["Chuva", "Fogo", "Cura", "Gravidade"]
# Os que o jogador já lançou alguma vez: abrem no Livro o par do Tutu.
var lancados: Array[String] = []
# O que o Tutu aprendeu, uma vontade por ação, e a índole dele. Ensinar com tapa nunca pesa no jogador (Jean, 29 dez).
var tutu := preload("res://tutu_habitos.gd").new()
# Benefício permanente para os moradores. Não gera fé, Essência ou alinhamento extra.
var ajuda := 0.0

func ajudar(pontos := 0.1) -> void:
	ajuda = minf(10.0, ajuda + pontos)

# 4A: na campanha tudo vem liberado. Só a ilha introdutória liga o aprendizado aos poucos.
var aprendendo := false

func sabe(mecanica: String) -> bool:
	return not aprendendo or mecanica in conhecimentos

# Toda ação que pesa no alinhamento passa por aqui. Devolve quanto mudou.
func agir(ato: String) -> int:
	if not ATOS.has(ato):
		return 0
	if TRAVA.has(ato):
		var vezes: int = travas.get(TRAVA[ato], {vezes = 0}).vezes
		if ato == "chuva" and vezes == 0:
			ajudar()
		travas[TRAVA[ato]] = {vezes = mini(vezes + 1, 100), resta = TRAVA_VOLTA}
		return mudar(roundi(ATOS[ato] * pow(TRAVA_QUEDA, vezes)))
	var n: float = repetidos.get(ato, 0.0)
	repetidos[ato] = n + 1.0
	return mudar(roundi(ATOS[ato] / (1.0 + CANSACO * n)))

# Ato que chega aos pedaços: `parte` do valor e do cansaço de uma vez inteira. A fração de ponto fica pra próxima.
var fracoes := {}
func agir_em_parte(ato: String, parte: float) -> int:
	if ato == "colheita":
		ajudar(0.3 * parte)
	var n: float = repetidos.get(ato, 0.0)
	repetidos[ato] = n + parte
	var soma: float = fracoes.get(ato, 0.0) + ATOS[ato] * parte / (1.0 + CANSACO * n)
	var inteiro := floori(soma + 0.001)
	fracoes[ato] = soma - inteiro
	return mudar(inteiro)

# Desejo da vila ignorado (desejos.gd): desce aos pouquinhos, sem cansaço. Em centésimos de por cento.
var ignorado := 0.0
func ignorar(quanto: float) -> void:
	ignorado += quanto
	var inteiro := floori(ignorado + 0.0001)
	ignorado -= inteiro
	mudar(-inteiro)

# --- Como a vila vive (ideia 32) ---
# Vila feliz sem medo puxa pro bem, vila com medo puxa pro mal, em centésimos de por cento por minuto. A vila só bem
# cuidada, em casa inicial, fica perto de FELIZ_DESDE e não puxa nada.
const VIVER_BEM := 50.0
const VIVER_COM_MEDO := 50.0
const FELIZ_DESDE := 65.0
const FELIZ_CHEIO := 80.0
# Com este medo a felicidade já não conta como bondade.
const MEDO_CALA := 50.0
# O máximo que o jeito de viver de uma cidade dá, pra cada lado. Sem ele, ficar numa ilha só enchia a barra.
const TETO_DO_VIVER := 2500.0
# Santuários e totens de pé que contam no alinhamento e na ajuda, de cada tipo: empilhar enchia a barra na primeira ilha.
const PREDIOS_QUE_CONTAM := 2

# Pra que lado a vila puxa agora, e com que força, por minuto.
static func puxao(felicidade: float, medo: float, moradores := 40) -> float:
	var bem := VIVER_BEM * clampf(inverse_lerp(FELIZ_DESDE, FELIZ_CHEIO, felicidade), 0.0, 1.0) * maxf(0.0, 1.0 - medo / MEDO_CALA)
	return (bem - VIVER_COM_MEDO * medo / 100.0) * minf(2.0, moradores / 40.0)

# `ja`: o que a cidade já deu (cidade.vida). Devolve o novo; o alinhamento anda o mesmo tanto. Com a barra no fim, só
# conta o que ela andou: senão a vila tirava depois pontos que nunca deu.
func viver(ja: float, felicidade: float, medo: float, dt: float, moradores := 40, pico := 0) -> float:
	var teto := TETO_DO_VIVER * minf(1.0, maxi(moradores, pico) / 40.0)
	var novo := clampf(ja + puxao(felicidade, medo, moradores) * dt / 60.0, -teto, teto)
	var falta := roundi(novo) - roundi(ja)
	var andou := mudar(falta)
	return novo if andou == falta else float(roundi(ja) + andou)

# A frase da barra (chave de textos.csv). Sem número, teto nem trava: isso o jogador não vê.
const QUASE_NADA := 1.0
static func como_vive(felicidade: float, medo: float, moradores := 40) -> String:
	var p := puxao(felicidade, medo, moradores)
	return "VIDA_FELIZ" if p >= QUASE_NADA else "VIDA_COM_MEDO" if p <= -QUASE_NADA else "VIDA_NEUTRA"

# Prédio demolido leva embora exatamente o que deu.
func desfazer(valor: int) -> void:
	mudar(-valor)

func mudar(valor: int) -> int:
	var antes := alinhamento
	alinhamento = clampi(alinhamento + valor, -TETO, TETO)
	return alinhamento - antes

func atualizar(dt: float) -> void:
	tutu.atualizar(dt)
	for ato in repetidos.keys():
		repetidos[ato] -= dt / DESCANSO
		if repetidos[ato] <= 0.0:
			repetidos.erase(ato)
	for trava in travas.keys():
		travas[trava].resta -= dt
		if travas[trava].resta <= 0.0:
			travas.erase(trava)

# Só em depuração (ui/arrastar_alinhamento.gd): o valor em que o Jean deixou a barra, pra ver a vila mudar. Vale só
# pro que se vê; `alinhamento`, as contas e o save seguem com o de verdade.
var arrastado: Variant = null
func a_vista() -> int:
	return alinhamento if arrastado == null else arrastado

# De -100 a 100 (barra) e de -1 a 1 (céu). Só pra mostrar: conta de regra usa `alinhamento`.
func porcento() -> float:
	return a_vista() * 100.0 / TETO

func fracao() -> float:
	return float(a_vista()) / TETO

# "+2,4%", "-13%", "0%": casa decimal só abaixo de 10%, pra dar pra ver cada ato no começo.
static func em_porcento(valor: int) -> String:
	var p := snappedf(valor * 100.0 / TETO, 0.1)
	if is_zero_approx(p):
		return "0%"
	if absf(p) >= 10.0 or is_equal_approx(p, roundf(p)):
		return "%+d%%" % roundi(p)
	return ("%+.1f%%" % p).replace(".", ",")

func texto_alinhamento() -> String:
	return em_porcento(a_vista())

func dados() -> Dictionary:
	var d := {ajuda=ajuda, fe=fe, essencia=essencia, conhecimentos=conhecimentos.duplicate(), marcos=marcos.duplicate(true), alinhamento=roundi(alinhamento * 100.0 / TETO),
		alinhamento_fino=alinhamento, repetidos=repetidos.duplicate(),
		milagres=milagres.duplicate(), tutu=tutu.dados()}
	if not travas.is_empty():
		d.travas = travas.duplicate(true)
	if ignorado > 0.0:
		d.ignorado = ignorado
	if aprendendo:
		d.aprendendo = true
	if not lancados.is_empty():
		d.lancados = lancados.duplicate()
	return d

static func valido(d: Dictionary) -> bool:
	var beneficio = d.get("ajuda", 0.0)
	if not beneficio is float or not is_finite(beneficio) or beneficio < 0 or beneficio > 10:
		return false
	if typeof(d.alinhamento) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(d.alinhamento):
		return false
	if d.has("alinhamento_fino") and not (d.alinhamento_fino is int and absi(d.alinhamento_fino) <= TETO):
		return false
	if d.has("ignorado") and not (d.ignorado is float and d.ignorado >= 0.0 and d.ignorado < 1.0):
		return false
	if d.has("essencia") and not (d.essencia is int and d.essencia >= 0):
		return false
	var c = d.get("conhecimentos", [])
	if not c is Array or not c.all(func(nome): return nome is String):
		return false
	var usados = d.get("lancados", [])
	if not usados is Array or not usados.all(func(nome): return nome is String):
		return false
	var feitos = d.get("marcos", {})
	if not feitos is Dictionary or not feitos.keys().all(func(ilha): return ilha is String and feitos[ilha] is Array \
			and feitos[ilha].all(func(marco): return marco is String)):
		return false
	if d.has("tutu") and not preload("res://tutu_habitos.gd").valido(d.tutu):
		return false
	var t = d.get("travas", {})
	if not t is Dictionary or not t.keys().all(func(k): return k is String and t[k] is Dictionary \
			and t[k].get("vezes") is int and t[k].vezes >= 0 and t[k].vezes <= 100 \
			and t[k].get("resta") is float and is_finite(t[k].resta) and t[k].resta <= TRAVA_VOLTA):
		return false
	var r = d.get("repetidos", {})
	return r is Dictionary and r.keys().all(func(ato): return ato is String and r[ato] is float and is_finite(r[ato]) and r[ato] >= 0.0)

func carregar(d: Dictionary) -> void:
	ajuda = d.get("ajuda", 0.0)
	fe = d.fe
	essencia = d.get("essencia", 0)
	conhecimentos.assign(d.get("conhecimentos", []))
	marcos = d.get("marcos", {}).duplicate(true)
	# Save de antes da 4B.1: o mesmo valor na tela, na escala nova.
	alinhamento = clampi(d.get("alinhamento_fino", roundi(d.alinhamento * TETO / 100.0)), -TETO, TETO)
	ignorado = d.get("ignorado", 0.0)
	repetidos = {}
	for ato in d.get("repetidos", {}):
		# Ato que saiu da tabela não estraga o save: só deixa de contar.
		if ATOS.has(ato) and not TRAVA.has(ato):
			repetidos[ato] = d.repetidos[ato]
	travas = {}
	for trava in d.get("travas", {}):
		if trava in TRAVA.values():
			travas[trava] = {vezes = d.travas[trava].vezes, resta = d.travas[trava].resta}
	milagres.assign(d.get("milagres", ["Chuva", "Fogo", "Cura", "Gravidade"]))
	lancados.assign(d.get("lancados", []))
	tutu.carregar(d.get("tutu", {}))
	aprendendo = d.get("aprendendo", false)
