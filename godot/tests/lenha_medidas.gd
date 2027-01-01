extends RefCounted
# O que lenha_sim, lenha_cidade_sim e vila_sim têm em comum (ideia 31). Tudo por ambiente:
# LENHADORES=2 PEDREIROS=1 (número fixo; sem isso, o de sempre)  TUTU=110 (segundos de pausa; 0 = não traz madeira)
# LENHA=0 desliga a lenha.
# Quem trouxe o quê sai de olhar cada pessoa a cada segundo: nada disso mora no código do jogo.
const Tutu = preload("res://tutu.gd")
var pronto := false
var saiu := {lenhador = 0, livre = 0, outro = 0, tutu = 0}
var pedra := {pedreiro = 0, livre = 0, outro = 0}
var noites := []
var gastou := 0
var antes_de := {}
var tronco := 0
var paga := -1
var lenhador := {servico = 0, ajuda = 0, parado = 0}
var pedreiro := {servico = 0, ajuda = 0, parado = 0}
var mata := []
var sem_madeira := 0
var sem_pedra := 0
var sem_comida := 0
var cansados := 0
var pessoas := 0
var feliz := 0.0
var vezes := 0

static func numero(nome: String, padrao: float) -> float:
	return float(OS.get_environment(nome)) if OS.get_environment(nome) != "" else padrao

func preparar(v) -> void:
	pronto = true
	if numero("TUTU", 1.0) > 1.0:
		(Tutu as GDScript).set("PAUSA_DEPOIS_DE_AJUDAR", numero("TUTU", 1.0))
	if "lareira" in v:
		v.lareira.ligada = numero("LENHA", 1.0) > 0.0

# Antes do jogador automático, a cada segundo.
var parado := 0
var amostras := 0

func antes(v) -> void:
	if not v.rotinas.noite:
		amostras += 1
		var t = v.tutu
		if t.caminho.is_empty() and not t.ajuda.ocupado() and not t.carga and not is_instance_valid(t.arvore):
			parado += 1
	if not pronto:
		preparar(v)
	if numero("TUTU", 1.0) == 0.0:
		v.tutu.sem_buscar = 999.0
	for par in [["LENHADORES", "lenhador"], ["PEDREIROS", "pedreiro"]]:
		if OS.get_environment(par[0]) != "":
			var gente: Array = v.rotinas.moradores.filter(func(m): return m.oficio == par[1])
			for m in gente.slice(int(numero(par[0], 0))):
				v.oficios.dar(m, "")
	medir(v)

func depois(v, sim) -> void:
	for par in [["LENHADORES", "lenhador"], ["PEDREIROS", "pedreiro"]]:
		if numero(par[0], 0.0) > 0.0:
			sim.designar(v, par[1], int(numero(par[0], 0)))

func ocupacao(m, tipo: String) -> String:
	if not m.obra.is_empty() or not m.frete.is_empty() or m.campo or m.trigo > 0 or m.madeira > 0:
		return "ajuda"
	return "servico" if m.estado == "plantar" or (m.tipo == tipo and (m.fonte != null or m.carga > 0)) else "parado"

# A carga que cresceu desde o segundo passado, de quem estava numa árvore, pedra ou pedreira.
func contar(v) -> void:
	for m in v.rotinas.moradores:
		var a: Array = antes_de.get(m, [0, false])
		if a[1] and m.carga > a[0]:
			var conta: Dictionary = pedra if m.tipo == "pedra" else saiu
			var dono := "pedreiro" if m.tipo == "pedra" else "lenhador"
			conta[dono if m.oficio == dono else "livre" if m.oficio == "" else "outro"] += m.carga - a[0]
		antes_de[m] = [m.carga, m.fonte != null and is_instance_valid(m.fonte) and (m.fonte in v.rotinas.reservas or m.fonte in v.pedreiras.locais) and m.fonte not in v.lenha.caidas]
	# O Tutu entregou: a pausa recomeçou.
	var t = v.tutu
	if tronco > 0 and t.carga == null:
		if t.sem_buscar > Tutu.PAUSA_SEM_ENTREGA:
			saiu.tutu += tronco
		tronco = 0
	if t.carga != null and is_instance_valid(t.carga) and t.carga in v.rotinas.reservas:
		tronco = v.rotinas.reservas[t.carga]

func medir(v) -> void:
	var r = v.rotinas
	contar(v)
	if "lareira" in v and v.lareira.paga != paga:
		paga = v.lareira.paga
		var casas: int = v.lareira.ocupadas().size()
		noites.append([snappedf(v.ciclo.simulado / 60.0, 0.1), casas, v.lareira.frias.size(), v.armazens.total("madeira")])
		gastou += (casas - v.lareira.frias.size()) * v.lareira.CONSUMO
	vezes += 1
	feliz += v.animo.bem
	sem_comida += int(v.celeiros.total() <= 0 and vezes > 600)
	if vezes % 600 == 1:
		mata.append([roundi(v.ciclo.simulado / 60.0), v.mata.arvores().size() - v.mata.mudas.size(), v.mata.mudas.size(), v.armazens.total("madeira"), v.armazens.total("pedra"), r.moradores.size(), saiu.duplicate(), pedra.duplicate(), gastou, v.oficios.contar(), v.construcao.casas_em_ordem().size(), v.essencia.cumpridos().duplicate()])
	if r.noite:
		return
	for m in r.moradores:
		if m.oficio == "lenhador":
			lenhador[ocupacao(m, "madeira")] += 1
		elif m.oficio == "pedreiro":
			pedreiro[ocupacao(m, "pedra")] += 1
		pessoas += 1
		cansados += 1 if m.vigor < 1.0 else 0
	for tipo in ["madeira", "pedra"]:
		if v.armazens.total(tipo, true) <= 0 and v.construcao.obras.any(func(o): return o.has("custo") and o.entregue[tipo] < o.custo[tipo]):
			if tipo == "madeira":
				sem_madeira += 1
			else:
				sem_pedra += 1

func extra(v, res: Dictionary) -> void:
	var h = v.deus.tutu
	var entregas := 0
	for a in h.acoes:
		if h.ajuda(a) and a != "construir":
			entregas += h.acoes[a].feitas
	res.ritmo = {entregas = entregas, obras = h.acoes.construir.feitas, parado = parado, dia = amostras}
	res.lenha = {saiu = saiu, pedra = pedra, noites = noites, gastou = gastou, lenhador = lenhador, pedreiro = pedreiro, mata = mata, essencia = v.deus.essencia,
		obra_sem_madeira = sem_madeira / 60.0, obra_sem_pedra = sem_pedra / 60.0, sem_comida = sem_comida / 60.0, cansados = float(cansados) / maxi(1, pessoas), bem = feliz / maxi(1, vezes), minutos = vezes / 60.0}
