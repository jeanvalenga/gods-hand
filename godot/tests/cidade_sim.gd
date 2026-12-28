extends "res://tests/animo_sim.gd"
# A cidade de 150 da ideia 29: já começa de pé, com tudo que uma vila desse tamanho tem, e roda MINUTOS com o mesmo jogador
# automático de animo_sim. As camas são as mesmas em todo caso; o que muda é o tipo de casa.
# PERFIL=... CASAS=inicial|popular|confortavel SEMENTE=17 MINUTOS=60 SAIDA=arquivo.json
static var GENTE := int(OS.get_environment("GENTE")) if OS.get_environment("GENTE") != "" else 150
static var CAMAS := ceili(GENTE * 1.07)
var casas_de := OS.get_environment("CASAS")
var gasto := 0
var colhido := 0

func folga(pop: int) -> int:
	return maxi(3, pop / 15)

func frentes(pop: int) -> int:
	return maxi(2, pop / 25)

func erguer(v, tipo: String) -> bool:
	if not construir(v, tipo):
		push_error("Não coube " + tipo)
		return false
	var o: Dictionary = v.construcao.obras.back()
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	v.campos.atualizar(0.0)
	if tipo == "Casa" and casas_de != "inicial":
		o.modelo.set_meta("nivel", casas_de)
	return true

# Recursos que a vila juntou até agora, contando o que saiu pelo ralo.
func total_junto(v) -> int:
	return juntou(v) + gasto

# O armazém nunca enche: o que passa da metade some, como se fosse pra outro lugar.
func esvaziar(v) -> void:
	for local in v.armazens.locais.values():
		for s in [local.madeira, local.pedra]:
			while s.quantidade - s.reservado > s.limite / 2 + 5:
				s.quantidade -= 5
				gasto += 5

# Durante a encomenda não falta material: o que entra aqui sai da conta.
func encher(v) -> void:
	for local in v.armazens.locais.values():
		for s in [local.madeira, local.pedra]:
			gasto -= maxi(0, s.limite - s.quantidade)
			s.quantidade = maxi(s.quantidade, s.limite)

func moradia(v) -> Dictionary:
	var c = v.construcao
	var d := {casas = 0, madeira = 0, pedra = 0, chao = 0.0}
	for o in c.historico:
		if o.tipo == "Casa" and o not in c.obras:
			d.casas += 1
			d.madeira += o.custo.madeira
			d.pedra += o.custo.pedra
			var hm: float = c.fichas["Casa"].raio_mundo()
			d.chao += 4.0 * hm * hm
			if o.modelo.has_meta("nivel"):
				var custo: Vector2i = c.MELHORIAS[o.modelo.get_meta("nivel")].custo
				d.madeira += custo.x
				d.pedra += custo.y
	return d

func executar() -> void:
	trocar_numeros()
	# Logo de manhã, com a mesma gente em todo caso, e o dobro de prédios.
	projeto_em = 60.0
	PROJETO = PROJETO + PROJETO
	jeito.append("sem_casa" if casas_de == "inicial" else casas_de)
	preload("res://avora.gd").plantar_em = preload("res://praca.gd").REGIAO.centro
	seed(int(OS.get_environment("SEMENTE")))
	var j = Partida.instantiate()
	j.caminho = "user://cidade.save"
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
	var vagas: int = v.construcao.MELHORIAS[casas_de].vagas if casas_de != "inicial" else v.construcao.fichas["Casa"].vagas
	for tipo in ["Armazém", "Celeiro", "Templo"]:
		erguer(v, tipo)
	for i in ceili(CAMAS / float(vagas)):
		erguer(v, "Casa")
	for tipo in ["Totem" if perfil in ["mau", "misto"] else "Santuário", "Armazém", "Armazém", "Celeiro", "Celeiro"]:
		erguer(v, tipo)
	while v.campos.cabem() < GENTE + 10 and erguer(v, "Campo"):
		pass
	while r.moradores.size() < GENTE:
		var k: int = r.moradores.size()
		var m = r.nascer(r.casa_com_vaga())
		v.acomodar(m.corpo, m.corpo.position)
		# Um em cada quatro é criança, como numa vila que cresceu até aqui.
		v.familias.definir(m, k % 2 == 1, v.familias.anos_de_adulto(k) if k % 4 else fposmod(k * 0.618034, 1.0) * v.familias.INFANCIA)
	r.realojar()
	for s in v.armazens.locais.values():
		s.madeira.quantidade = 15
		s.pedra.quantidade = 10
	for s in v.celeiros.locais.values():
		s.quantidade = 120
	v.tempo += 600
	# A mesma repartição do jogador automático; sobram uns livres, como na vila que cresceu.
	var adultos: int = GENTE - v.familias.contar().criancas
	for alvo in [["agricultor", ceili(GENTE / float(v.campos.POR_AGRICULTOR))], ["lenhador", lenhadores(GENTE)], ["construtor", ceili(GENTE / 7.0)], ["pedreiro", GENTE / 16], ["reprodutor", roundi(adultos / REP)]]:
		for k in alvo[1]:
			designar(v, alvo[0], alvo[1])
	v.animo.medo = 60.0 if perfil in ["mau", "misto"] else 0.0
	v.animo.bem = v.animo.media()
	print("Montada: ", r.moradores.size(), " ", v.oficios.contar(), " camas ", v.construcao.capacidade(), " campos ", v.campos.lista.size(), " cabem ", v.campos.cabem(), " bem ", v.animo.bem)
	var minimo := float(OS.get_environment("MINUTOS")) if OS.get_environment("MINUTOS") != "" else 60.0
	var no_comeco := moradia(v)
	var res := {perfil = perfil, casas = casas_de, linhas = [], feliz = 0.0, bem = 0.0, medo = 0.0, medidos = 0, na_rua = 0.0, crise = 0.0, pop_media = 0.0, sem_arvore = 0.0, sem_pedra = 0.0, livres = 0.0, dias = 0}
	var inicio := total_junto(v)
	var comida: int = v.celeiros.total()
	for i in int(minimo * 600) + 1:
		var pop: int = r.moradores.size()
		if i % 10 == 0:
			esvaziar(v)
			res.medidos += 1
			res.feliz += v.animo.felicidade()
			res.bem += v.animo.bem
			res.medo += v.animo.medo
			res.na_rua += r.sem_casa().size() / 60.0
			res.crise += 1.0 / 60 if v.celeiros.crise else 0.0
			res.pop_media += pop
			# O que segura a produção, de dia: falta braço ou falta árvore?
			if i % 100 == 0 and not r.noite:
				res.dias += 1
				res.sem_arvore += 1.0 if r.fontes_livres(false).is_empty() else 0.0
				res.sem_pedra += 1.0 if r.fontes_livres(true).is_empty() else 0.0
				res.livres += r.moradores.filter(func(m): return m.oficio == "lenhador" and m.sem_tarefa).size() / maxf(1.0, v.oficios.contar().lenhador)
			medir_obras(v)
			if i % 6000 == 0:
				res["pop_%d" % (i / 600)] = pop
				res["junto_%d" % (i / 600)] = total_junto(v) - inicio
				res["colhido_%d" % (i / 600)] = colhido
				res.linhas.append([i / 600, pop, r.sem_casa().size(), v.familias.camas_livres(), roundi(v.animo.felicidade()), roundi(v.animo.medo), v.armazens.total("madeira"), v.armazens.total("pedra"), v.celeiros.total(), v.construcao.obras.size(), r.fontes_livres(false).size(), r.fontes_livres(true).size(), v.oficios.contar()])
			if not res.has("projeto"):
				if encomendar(v, res):
					encher(v)
			else:
				administrar(v, pop)
				designar(v, "pedreiro", pop / 16)
			if perfil == "bom" or perfil == "misto":
				fazer_o_bem(v)
			if perfil == "mau" or perfil == "misto":
				meter_medo(v)
		j._physics_process(DT)
		v._physics_process(DT)
		var tem_agora: int = v.celeiros.total()
		colhido += maxi(0, tem_agora - comida)
		comida = tem_agora
		if paused:
			paused = false
	for k in ["feliz", "bem", "medo", "pop_media"]:
		res[k] /= maxi(1, res.medidos)
	for k in ["sem_arvore", "sem_pedra", "livres"]:
		res[k] /= maxi(1, res.dias)
	res.moradia = [no_comeco, moradia(v)]
	res.camas = v.construcao.capacidade()
	res.atos = atos
	res.duracoes = duracoes
	res.fim = r.moradores.size()
	extra(v, res)
	var arq := FileAccess.open(OS.get_environment("SAIDA"), FileAccess.WRITE)
	arq.store_string(JSON.stringify(res))
	arq.close()
	quit()
