extends "res://tests/animo_sim.gd"
# Uma vila pronta, parada, melhorando casa inicial pra confortável (ideias/31).
# VILA=/caminho/copia.save abre um save; sem isso, monta GENTE moradores como cidade_sim. MELHORAR=25 casas; FRENTES=3 ao mesmo tempo.
# Lenha, Tutu e ofício fixo: lenha_medidas.gd. Sem ofício fixo, quem distribui é o automático da Casa de Ofícios.
# PED2=1 manda melhorar a Pedreira logo no começo, com a bandeira de prioridade.
# SOLTAS=0 tira as pedras soltas da ilha antes de começar. ESTOQUE=pedra guardada no começo.
const Cidade = preload("res://tests/cidade_sim.gd")
var medidas = preload("res://tests/lenha_medidas.gd").new()

func pedras(v) -> Array:
	var soltas: Array = v.rotinas.reservas.keys().filter(func(n): return is_instance_valid(n) and n.scene_file_path.ends_with("/pedra.glb"))
	return [soltas.size(), soltas.reduce(func(s, n): return s + v.rotinas.reservas[n], 0)]

func niveis(v) -> Dictionary:
	var d := {inicial = 0, popular = 0, confortavel = 0}
	for p in v.construcao.casas_em_ordem():
		d[p.get_meta("nivel", "inicial")] += 1
	return d

func resumo(v) -> Dictionary:
	return {pop = v.rotinas.moradores.size(), gente = v.familias.contar(), oficios = v.oficios.contar(), sem_casa = v.rotinas.sem_casa().size(), casas = niveis(v), pedem = pedem(v), obras = v.construcao.obras.map(func(o): return o.tipo + (":" + o.reforma if o.has("reforma") else "")),
		madeira = v.armazens.total("madeira"), pedra = v.armazens.total("pedra"), limite = v.armazens.locais.values().map(func(l): return [l.madeira.limite, l.pedra.limite]), soltas = pedras(v), arvores = [v.mata.arvores().size() - v.mata.mudas.size(), v.mata.mudas.size()],
		comida = v.celeiros.total(), campos = v.campos.lista.size(), pedreiras = v.pedreiras.locais.size(), predios = contar_predios(v), minuto = v.ciclo.simulado / 60.0, dia = v.ciclo.dias, hora = v.ciclo.hora, bem = v.animo.bem, tutu = v.deus.tutu.indole, automatico = v.cidade.automatico, conhecimentos = v.deus.conhecimentos}

func contar_predios(v) -> Dictionary:
	var d := {}
	for t in v.construcao.prontos.values():
		d[t] = d.get(t, 0) + 1
	return d

func executar() -> void:
	seed(int(OS.get_environment("SEMENTE")))
	var salvo := OS.get_environment("VILA")
	if salvo == "":
		preload("res://avora.gd").plantar_em = preload("res://praca.gd").REGIAO.centro
	var j = Partida.instantiate()
	j.caminho = "user://vila-%d-%d.save" % [OS.get_process_id(), Time.get_ticks_usec()]
	if salvo != "":
		DirAccess.copy_absolute(salvo, ProjectSettings.globalize_path(j.caminho))
	root.add_child(j)
	j.set_physics_process(false)
	await physics_frame
	await physics_frame
	var v = j.vila
	var r = v.rotinas
	j.abrir()
	j.comecar()
	v.set_physics_process(false)
	v.som.button_pressed = true
	r.preparar_mapa()
	if salvo == "":
		montar(v, int(OS.get_environment("GENTE")))
	# CUIDADOR=1: uma creche pronta e Casa de Ofícios, com e sem a regra do cuidador.
	var com_creche := OS.get_environment("CUIDADOR") == "1"
	if com_creche:
		v.deus.conhecimentos.append("creche")
		erguer(v, "Creche")
		erguer(v, "Casa de Ofícios")
	var primeiro: int = v.familias.proximo
	var partos := {}
	var res := {no_comeco = resumo(v), prontas = [], linhas = []}
	var alvo: int = mini(int(medidas.numero("MELHORAR", 25)), niveis(v).inicial)
	if OS.get_environment("SO_LER") != "":
		print(JSON.stringify(res.no_comeco))
		quit()
		return
	if OS.get_environment("LENHADORES") + OS.get_environment("PEDREIROS") == "" and v.oficios.automatico.liberado():
		v.cidade.automatico = {ligado = true, crescimento = false}
	else:
		v.cidade.automatico.ligado = false
	if medidas.numero("SOLTAS", 1.0) == 0.0:
		for n in r.reservas.keys():
			if n.scene_file_path.ends_with("/pedra.glb"):
				v.remover_arvore(n)
	var comeco: float = v.ciclo.simulado
	var pedreira = v.pedreiras.locais.keys()[0] if not v.pedreiras.locais.is_empty() else null
	if medidas.numero("PED2", 0.0) > 0.0:
		v.deus.conhecimentos.append("pedreira_2")
		v.construcao.reformar(pedreira, "pedreira_2")
		v.construcao.priorizar(v.construcao.reforma_de(pedreira))
	if OS.get_environment("SABE") == "1" and not v.essencia.sabe("tutu_construtor"):
		v.deus.conhecimentos.append("tutu_construtor")
	if OS.get_environment("COLETOR") == "1" and not v.essencia.sabe("tutu_coletor"):
		v.deus.conhecimentos.append("tutu_coletor")
	var tinha: int = niveis(v).confortavel
	var espera := 0.0
	for i in int(medidas.numero("MINUTOS", 100) * 600) + 1:
		if i % 10 == 0:
			if com_creche:
				for m in r.moradores:
					if m.id >= primeiro and m.pais.size() == 2:
						partos[m.id] = true
			medidas.antes(v)
			if OS.get_environment("AJUDAR") == "sempre":
				v.tutu.humor.mandar()
			medidas.depois(v, self)
			manter_casais(v)
			var feitas: int = niveis(v).confortavel - tinha
			while res.prontas.size() < feitas:
				res.prontas.append(snappedf((v.ciclo.simulado - comeco) / 60.0, 0.1))
			if pedreira != null and pedreira.get_meta("nivel", "") != "" and not res.has("melhorou"):
				res.melhorou = (v.ciclo.simulado - comeco) / 60.0
			if feitas < alvo and v.construcao.obras.filter(func(o): return o.get("reforma", "") == "confortavel").size() + feitas < alvo:
				pedir(v)
			var falta_material: bool = v.construcao.obras.any(func(o): return o.get("reforma", "") == "confortavel" and o.entregue.pedra < o.custo.pedra)
			espera += 1.0 / 60 if falta_material and v.armazens.total("pedra", true) <= 0 else 0.0
			if i % 6000 == 0:
				res.linhas.append([i / 600, r.moradores.size(), feitas, v.armazens.total("madeira"), v.armazens.total("pedra"), pedras(v), v.oficios.contar(), pedem(v)])
			if feitas >= alvo and OS.get_environment("ATE_O_FIM") == "":
				break
		j._physics_process(DT)
		v._physics_process(DT)
		if paused:
			paused = false
	if com_creche:
		res.partos = partos.size()
	res.alvo = alvo
	res.levou = (v.ciclo.simulado - comeco) / 60.0
	res.sem_pedra = espera
	res.no_fim = resumo(v)
	medidas.extra(v, res)
	var arq := FileAccess.open(OS.get_environment("SAIDA"), FileAccess.WRITE)
	arq.store_string(JSON.stringify(res))
	arq.close()
	quit()

# O jogador repõe os reprodutores que envelhecem: sem isso a vila encolhe no meio da medida.
var casais := -1

func manter_casais(v) -> void:
	var tem_agora: int = v.oficios.contar().reprodutor
	casais = tem_agora if casais < 0 else casais
	if tem_agora >= casais:
		return
	for m in v.rotinas.moradores:
		if m.oficio in ["", "construtor", "agricultor"] and not m.crianca and not m.idoso and m.par == null and v.oficios.disponivel(m):
			v.oficios.dar(m, "reprodutor")
			return

# Pedra que as obras abertas ainda pedem: [prédios e reformas, ladrilho].
func pedem(v) -> Array:
	var d := [0, 0]
	for o in v.construcao.obras:
		if o.has("custo"):
			d[0] += o.custo.pedra - o.entregue.pedra
		elif v.construcao.material_da_estrada(o) == "pedra":
			for k in o.trechos:
				d[1] += int(v.construcao.trecho_precisa_material(o, k))
	return d

# O jogador manda melhorar mesmo sem a pedra toda guardada, até FRENTES ao mesmo tempo.
func pedir(v) -> void:
	var c = v.construcao
	if c.obras.filter(func(o): return o.has("reforma")).size() >= int(medidas.numero("FRENTES", 3)):
		return
	for o in c.historico:
		if o.tipo == "Casa" and o not in c.obras and "confortavel" in c.melhorias_de(o.modelo):
			c.reformar(o.modelo, "confortavel")
			return

func montar(v, gente: int) -> void:
	for x in ["pedreira", "confortavel", "armazem_2", "casa_de_oficios"]:
		if not v.essencia.sabe(x):
			v.deus.conhecimentos.append(x)
	for tipo in ["Armazém", "Celeiro", "Templo", "Pedreira"]:
		erguer(v, tipo)
	for i in ceili(gente * 1.07 / v.construcao.fichas["Casa"].vagas):
		erguer(v, "Casa")
	for tipo in ["Santuário", "Armazém", "Celeiro", "Celeiro"]:
		erguer(v, tipo)
	while v.campos.cabem() < gente + 10 and erguer(v, "Campo"):
		pass
	var r = v.rotinas
	while r.moradores.size() < gente:
		var k: int = r.moradores.size()
		var m = r.nascer(r.casa_com_vaga())
		v.acomodar(m.corpo, m.corpo.position)
		v.familias.definir(m, k % 2 == 1, v.familias.anos_de_adulto(k) if k % 4 else fposmod(k * 0.618034, 1.0) * v.familias.INFANCIA)
	r.realojar()
	for s in v.armazens.locais.values():
		s.madeira.quantidade = 50
		s.pedra.quantidade = int(medidas.numero("ESTOQUE", 20)) / 2
	for s in v.celeiros.locais.values():
		s.quantidade = 150
	v.tempo += 600
	for alvo in [["agricultor", ceili(gente / float(v.campos.POR_AGRICULTOR))], ["construtor", ceili(gente / 7.0)], ["lenhador", int(medidas.numero("LENHADORES", 2))], ["pedreiro", int(medidas.numero("PEDREIROS", 4))], ["reprodutor", roundi(gente / 9.0)]]:
		for k in alvo[1]:
			designar(v, alvo[0], alvo[1])
	v.animo.bem = v.animo.media()

func erguer(v, tipo: String) -> bool:
	if not construir(v, tipo):
		push_error("Não coube " + tipo)
		return false
	var o: Dictionary = v.construcao.obras.back()
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	v.campos.atualizar(0.0)
	return true
