extends RefCounted
# O que lenha_sim.gd e lenha_cidade_sim.gd têm em comum (ideias/31). Tudo por ambiente:
# LENHA=consumo=2,reserva=12,descanso=0.65,replantio=1,pedra_rara=1  TUTU=1|0.7|0 (madeira que ele traz)  MAO=120 (uma árvore a cada tantos s)
# LENHADORES=2 PEDREIROS=1 (número fixo; sem isso, o de sempre)  PEDRA=1 (custos novos; a confortável segue em 6, ou PEDRA_CASA=10)
# CORTE_EM=90: daí em diante nenhum lenhador, nenhuma obra nova e nenhum reprodutor.
const Lareira = preload("res://lareira.gd")
const Tutu = preload("res://tutu.gd")
static var CORTE := float(OS.get_environment("CORTE_EM")) * 60.0
var pronto := false
var ultima_mao := 0.0
var lenhador := {servico = 0, ajuda = 0, parado = 0}
var pedreiro := {servico = 0, ajuda = 0, parado = 0}
var mata := []
var sem_madeira := 0
var sem_pedra := 0
var cansados := 0
var pessoas := 0
var feliz := 0.0
var vezes := 0
var no_corte := {}

static func numero(nome: String, padrao: float) -> float:
	return float(OS.get_environment(nome)) if OS.get_environment(nome) != "" else padrao

func preparar(v) -> void:
	pronto = true
	for par in OS.get_environment("LENHA").split(",", false):
		var x := float(par.get_slice("=", 1))
		match par.get_slice("=", 0):
			"consumo": Lareira.CONSUMO = int(x)
			"reserva": Lareira.RESERVA = int(x)
			"descanso": Lareira.DESCANSO = x
			"pedra_rara": Lareira.PEDRA_RARA = x > 0.0
			"replantio": Lareira.REPLANTIO = x > 0.0
	var t := numero("TUTU", 1.0)
	if t <= 0.0:
		Tutu.TRAZ_MADEIRA = false
	elif t < 1.0:
		Tutu.PAUSA_DEPOIS_DE_AJUDAR = numero("PAUSA_TUTU", 260.0)
	if numero("PEDRA", 0.0) > 0.0:
		var c = v.construcao
		c.MELHORIAS.confortavel.custo = Vector2i(4, int(numero("PEDRA_CASA", 6)))
		c.fichas["Creche"].custo = Vector2i(12, 6)
		c.fichas["Templo"].custo = Vector2i(20, 18)
		c.fichas["Casa de Ofícios"].custo = Vector2i(14, 12)

func cortou(v) -> bool:
	return CORTE > 0.0 and v.ciclo.simulado >= CORTE

func quantos(oficio: String, padrao: int, v) -> int:
	if oficio == "lenhador" and cortou(v):
		return 0
	return int(numero("LENHADORES" if oficio == "lenhador" else "PEDREIROS", padrao))

# Antes do jogador automático, a cada segundo.
func antes(v) -> void:
	if not pronto:
		preparar(v)
	for o in ["lenhador", "pedreiro"]:
		var n := quantos(o, 999, v)
		var gente: Array = v.rotinas.moradores.filter(func(m): return m.oficio == o)
		for m in gente.slice(n):
			v.oficios.dar(m, "")
	if cortou(v):
		if no_corte.is_empty():
			no_corte = {pop = v.rotinas.moradores.size(), madeira = v.armazens.total("madeira"), adultas = v.mata.arvores().size() - v.mata.mudas.size(), saiu = v.lareira.saiu.duplicate(), minuto = v.ciclo.simulado / 60.0}
		for m in v.rotinas.moradores:
			if m.oficio == "reprodutor":
				v.oficios.dar(m, "construtor")
	usar_a_mao(v)
	medir(v)

func depois(v, sim) -> void:
	for o in ["lenhador", "pedreiro"]:
		var n := quantos(o, 0, v)
		if n > 0:
			sim.designar(v, o, n)

# O jogador leva uma árvore adulta inteira pro armazém, de dia, se couber.
func usar_a_mao(v) -> void:
	var cada := numero("MAO", 0.0)
	if cada <= 0.0 or v.rotinas.noite or v.ciclo.simulado - ultima_mao < cada or v.armazens.locais.is_empty():
		return
	var cabe: Array = v.armazens.locais.keys().filter(func(n): return v.armazens.saldo(n, "madeira").vagas() >= 16)
	if cabe.is_empty():
		return
	for n in v.rotinas.fontes_livres(false):
		if n not in v.mata.mudas and v.mata.tipo(n) != "frutifera":
			ultima_mao = v.ciclo.simulado
			var q: int = v.lenha.rendimento(n)
			v.lareira.saiu.mao += q
			v.armazens.receber(cabe[0], "madeira", q)
			v.remover_arvore(n)
			return

func ocupacao(m, tipo: String) -> String:
	if not m.obra.is_empty() or not m.frete.is_empty() or m.campo or m.trigo > 0 or m.madeira > 0:
		return "ajuda"
	if m.tipo == tipo and (m.fonte != null or m.carga > 0):
		return "servico"
	return "parado"

func medir(v) -> void:
	var r = v.rotinas
	vezes += 1
	feliz += v.animo.bem
	if vezes % 600 == 1:
		var todas: Array = v.mata.arvores()
		mata.append([roundi(v.ciclo.simulado / 60.0), todas.size() - v.mata.mudas.size(), v.mata.mudas.size(), v.armazens.total("madeira"), v.armazens.total("pedra"), r.moradores.size(), v.lareira.saiu.duplicate(), v.lareira.pedra.duplicate(), v.lareira.gastou, v.oficios.contar(), v.construcao.casas_em_ordem().size()])
	if r.noite:
		return
	for m in r.moradores:
		if m.oficio == "lenhador":
			lenhador[ocupacao(m, "madeira")] += 1
		elif m.oficio == "pedreiro":
			pedreiro[ocupacao(m, "pedra")] += 1
		pessoas += 1
		cansados += 1 if m.vigor < 1.0 else 0
	for o in v.construcao.obras:
		if o.has("custo"):
			if o.entregue.madeira < o.custo.madeira and v.armazens.total("madeira", true) <= 0:
				sem_madeira += 1
				break
	for o in v.construcao.obras:
		if o.has("custo"):
			if o.entregue.pedra < o.custo.pedra and v.armazens.total("pedra", true) <= 0:
				sem_pedra += 1
				break

func extra(v, res: Dictionary) -> void:
	res.lenha = {saiu = v.lareira.saiu, pedra = v.lareira.pedra, noites = v.lareira.noites, gastou = v.lareira.gastou, plantou = v.lareira.plantou, sem_lugar = v.lareira.sem_lugar,
		lenhador = lenhador, pedreiro = pedreiro, mata = mata, obra_sem_madeira = sem_madeira / 60.0, obra_sem_pedra = sem_pedra / 60.0, cansados = float(cansados) / maxi(1, pessoas), bem = feliz / maxi(1, vezes),
		no_corte = no_corte, segundos = Time.get_ticks_msec() / 1000.0}
