extends RefCounted

# As sonecas do Tutu de dia (Jean, 30 dez): uma ou duas, de um a dois minutos e meio, no feno do Recanto ou, sem ele por perto,
# enrolado na grama. Só livre. Cansado ou depois de comer alguém, ele dorme mais. Não ensina nada e não entra no livrinho.
# Quem dorme é recanto.gd (COCHILAR) ou tutu_vida.gd ("soneca"); aqui fica só a hora de cada uma. Tudo que acorda ele passa por
# tutu.acordar. O tempo que ele dormiu volta depois: acorda disposto e decide o próximo ato em metade da espera, então a soneca
# não tira a vez de ajudar nem de aprontar.
const DURA := Vector2(90, 150)
# Um quarto do dia claro, contando as duas.
const NO_MAXIMO := 200.0
# Menos que isto não vale deitar.
const NO_MINIMO := 45.0
const NO_MAXIMO_POR_DIA := 2
const CHANCE_DE_DUAS := 0.5
# De quando amanhece até a primeira, e de uma até a outra.
const DEPOIS_DE_ACORDAR := Vector2(150, 420)
const ENTRE := Vector2(200, 380)
# De barriga cheia, dá sono logo.
const BARRIGA_CHEIA := Vector2(25, 70)
const DE_NOVO_EM := 30.0
const LONGE_DO_RECANTO := 45.0
const CHUVA_A := 14.0

var vila: Node3D
var falta := 0
var espera := 0.0
var dormiu := 0.0
var disposto := 0.0
var dia := -1

func _init(cena: Node3D) -> void:
	vila = cena

static func sortear(faixa: Vector2) -> float:
	return randf_range(faixa.x, faixa.y)

func dormindo() -> bool:
	return not vila.rotinas.noite and vila.tutu.dormindo()

func passar(dt: float) -> void:
	var t = vila.tutu
	if vila.ciclo.dias != dia:
		dia = vila.ciclo.dias
		dormiu = 0.0
		falta = 2 if vila.deus.tutu.alegria < vila.deus.tutu.CANSADO or randf() < CHANCE_DE_DUAS else 1
		espera = sortear(DEPOIS_DE_ACORDAR)
	if dormindo():
		dormiu += dt
		disposto = minf(disposto + dt, NO_MAXIMO)
		return
	espera = maxf(0.0, espera - dt * (2.0 if vila.deus.tutu.alegria < vila.deus.tutu.CANSADO else 1.0))
	if disposto > 0.0 and t.a_toa():
		disposto = maxf(0.0, disposto - dt)
		t.espera -= dt
	if com_sono():
		deitar()

# Comeu alguém: mais uma, e já.
func encher() -> void:
	falta = mini(falta + 1, NO_MAXIMO_POR_DIA)
	espera = minf(espera, sortear(BARRIGA_CHEIA))

func com_sono() -> bool:
	return falta > 0 and espera <= 0.0 and NO_MAXIMO - dormiu >= NO_MINIMO and not vila.rotinas.noite and vila.recanto.fazendo == "" \
		and not vila.deus.tutu.ajudando and vila.tutu.recente <= 0.0 and vila.tutu.caminho.is_empty() and vila.tutu.a_toa()

func dura() -> float:
	return minf(sortear(DURA), NO_MAXIMO - dormiu)

func deitar() -> void:
	var t = vila.tutu
	var rec = vila.recanto
	espera = DE_NOVO_EM
	if rec.predio != null and rec.desperto <= 0.0 and rec.dentro_de(LONGE_DO_RECANTO, vila.rotinas.plano(t.corpo.position)) and rec.comecar(rec.COCHILAR):
		return
	if chove_perto(t.corpo.position, INF):
		return
	t.vida.largar()
	var q: Vector2 = t.coco.lugar_perto(vila.rotinas.plano(t.corpo.position), 0.0, 14.0)
	if q != Vector2.INF:
		t.vida.ir_deitar()

# Pegou no sono mesmo: conta como uma das do dia.
func comecou() -> void:
	falta = maxi(0, falta - 1)
	espera = sortear(ENTRE)

func chove_perto(p: Vector3, alcance := CHUVA_A) -> bool:
	return vila.milagres.chuvas.any(func(r): return p.distance_to(r.centro) < alcance)

# --- Save -----------------------------------------------------------------------------------------------

func dados() -> Dictionary:
	return {falta = falta, espera = espera, dormiu = dormiu, disposto = disposto, dia = dia}

static func valido(d: Variant) -> bool:
	return d is Dictionary and d.get("falta") is int and d.falta >= 0 and d.falta <= NO_MAXIMO_POR_DIA and d.get("dia") is int \
		and [["espera", DEPOIS_DE_ACORDAR.y], ["dormiu", 2.0 * NO_MAXIMO], ["disposto", NO_MAXIMO]].all(func(par):
			var x = d.get(par[0])
			return x is float and is_finite(x) and x >= 0.0 and x <= par[1])

func carregar(d: Dictionary) -> void:
	if d.is_empty():
		return
	falta = d.falta
	espera = d.espera
	dormiu = d.dormiu
	disposto = d.disposto
	dia = d.dia
