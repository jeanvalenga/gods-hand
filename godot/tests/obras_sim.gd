extends "res://tests/animo_sim.gd"
# Construtores parados e tempo das obras, na partida de animo_sim (mesmas opções). Sai em `duracoes` do SAIDA:
# `obras` (tipo -> segundos de dia da confirmação até o fim), `construtor` (segundos de dia, com obra aberta, em cada situação)
# e `pela_metade` (obras começadas e sem ninguém trabalhando, somadas por segundo).
const SEGUNDO := 1.0
var nascidas := {}
var feitos := {}
var casos := {trabalha = 0, parado = 0, carrega = 0, a_caminho = 0, sem_obra = 0}
var pior_parado := {}

# Os casais do começo vêm antes dos outros ofícios. Na ordem de animo_sim, o segundo campo ficar pronto uns segundos antes ou
# depois decide se sobra gente pro terceiro casal, e a vitória pula entre 46 e 58 min só por isso.
func administrar(v, pop: int) -> void:
	if v.tempo >= 60 and v.tempo < 600:
		designar(v, "reprodutor", roundi((pop - v.familias.contar().criancas) / REP))
	super(v, pop)

func medir_obras(v) -> void:
	super(v)
	if not duracoes.has("obras"):
		duracoes.merge({obras = {}, construtor = casos, pela_metade = 0, abertas = 0, paradas_longas = 0})
	if v.rotinas.noite:
		return
	var predios: Array = v.construcao.obras.filter(func(o): return o.tipo != "Estrada" and not v.rotinas.esperando_sair(o))
	var andou := {}
	for o in predios:
		var n := nome(o)
		if not nascidas.has(o.placa):
			nascidas[o.placa] = [0.0, n]
		nascidas[o.placa][0] += SEGUNDO
		andou[o.placa] = o.feito > feitos.get(o.placa, 0.0)
		feitos[o.placa] = o.feito
		duracoes.abertas += 1
		if o.feito > 0.0 and not andou[o.placa]:
			duracoes.pela_metade += 1
	for placa in nascidas.keys():
		if not is_instance_valid(placa) or placa.is_queued_for_deletion():
			if not duracoes.obras.has(nascidas[placa][1]):
				duracoes.obras[nascidas[placa][1]] = []
			duracoes.obras[nascidas[placa][1]].append(nascidas[placa][0])
			nascidas.erase(placa)
			feitos.erase(placa)
	if predios.is_empty():
		return
	for m in v.rotinas.moradores:
		if m.oficio != "construtor" or m.recolhido:
			continue
		var caso := "sem_obra"
		if not m.obra.is_empty() and m.obra.tipo != "Estrada":
			if m.estado == "construir":
				caso = "trabalha" if andou.get(m.obra.placa, false) else "parado"
			else:
				caso = "a_caminho" if m.frete.is_empty() else "carrega"
		casos[caso] += 1
		if caso == "parado":
			pior_parado[m] = pior_parado.get(m, 0) + 1
			if pior_parado[m] == 10:
				duracoes.paradas_longas += 1
		else:
			pior_parado.erase(m)

func nome(o: Dictionary) -> String:
	return "reforma " + o.reforma if o.has("reforma") else o.tipo
