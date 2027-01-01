extends "res://tests/lenha_sim.gd"
# O dia do Tutu (ideia 34): quantas vezes ele faz cada coisa e quanto tempo passa em cada uma. Tudo de lenha_sim, e mais:
# LICAO=nada|bom|mau|sem_jogar  TRAZ=0 (não traz madeira)  AJUDA=0 (nenhuma das ajudas da rodada 2)  SABE=1 (Construtor avançado desde o começo)
# CEIFAS=240: segundos entre uma ceifa dele e outra.
# FILA=6: o jogador confirma até tantas obras de uma vez, em vez de duas.
#   bom: três carinhos em cada ato bom e três tapas em jogar gente, no começo da partida, um por ato. mau: o contrário.
# AJUDAR=sempre (Só ajudar ligado o tempo todo; depois da birra, de novo assim que ele aceita) | esperto (liga alegre, solta irritado)
# COLETOR=1 (Coletor avançado desde o começo)
# COME=0.35: já nasce com este gosto por comer gente (0,35 são três carinhos)
# PORCARIA=0 (sem cocô e sem comer gente, como antes da rodada 4)
# MILAGRES=1 (Chuva e Fogo do Tutu desde o começo)  FOGO=0.75: já ensinado com carinho a mexer com fogo (três carinhos dão 0,71)
#   sem_jogar: só tapas em jogar gente, até zerar.
var licoes := {}
var tempos := {}
var diario_do_tutu := []
var antes_feitas := {}
var medo_dele := 0.0
var medidas_do_medo := 0
# O que ele carregou, por ato e material; quanto cada obra levou da confirmação até ficar pronta; e as casas que ele ergueu.
var levou := {}
var levava := false
var em_obra := {}
var obras_prontas := []
var ergueu := []

# Segundos de dia com algum serviço sobrando há 0, 5, 10 e 20 s, por tipo.
var sobras := {}
var de_dia := 0
# E segundos em que ele teria como fazer cada ajuda, se saísse agora.
var dava := {}

# Só ajudar: segundos de dia no modo, e quanto durou cada vez até a birra ou até ser solto, em minutos de jogo.
var no_modo := 0
var ligado_em := -1.0
var vezes_no_modo := []
var contados := {}
var ergueu_de := 0.0
# Rodada 4: quem ele comeu (minuto, moradores que ficaram) e quantas safras adubou.
var comidos := []
var adubos := 0
var adubado := {}

# Rodada 5: o que a chuva dele regou ou apagou, e o que o fogo perigoso queimou (minuto, madeira que se foi, gente que correu).
var chuvas_dele := []
var fogos_dele := []
var fase_antes := ""
var queimando := {}
var arvores_por_hora := []

func contar_milagres(v) -> void:
	var m = v.tutu.milagre
	var minuto := snappedf(v.ciclo.simulado / 60.0, 0.1)
	if int(v.ciclo.simulado) % 1200 == 0:
		arvores_por_hora.append(v.mata.arvores().size())
	for n in v.milagres.incendios:
		if not queimando.has(n.get_instance_id()):
			queimando[n.get_instance_id()] = true
			fogos_dele.append([minuto, "arvore", v.rotinas.reservas.get(n, 0)])
	for x in v.rotinas.moradores:
		if x.estado == "em_chamas" and not queimando.has(x.id):
			queimando[x.id] = true
			fogos_dele.append([minuto, "gente", 1])
		elif x.estado != "em_chamas":
			queimando.erase(x.id)
	if m.fase == "chamando" and fase_antes != "chamando":
		chuvas_dele.append([minuto, "campo" if v.campos.de(m.alvo) != null else "muda", v.campos.lista.filter(func(c): return c.estagio < v.campos.DOURADO and c.distancia(v.rotinas.plano(m.onde)) <= 10.0).size()])
	fase_antes = m.fase

func ajudar_sempre(v, como: String) -> void:
	var h = v.deus.tutu
	var humor = v.tutu.humor
	var agora: float = v.ciclo.simulado / 60.0
	if ligado_em >= 0.0 and not h.ajudando:
		vezes_no_modo.append([snappedf(agora - ligado_em, 0.1), "birra" if h.birra else "solto"])
		ligado_em = -1.0
	if h.ajudando:
		no_modo += int(not v.rotinas.noite)
		if como == "esperto" and h.alegria < 32.0:
			humor.soltar()
	elif not h.birra and not h.emburrado and (como == "sempre" or h.alegria >= 75.0):
		humor.mandar()
		if h.ajudando:
			ligado_em = agora

func frentes(pop: int) -> int:
	return int(OS.get_environment("FILA")) if OS.get_environment("FILA") != "" else super(pop)

func contar_sobras(v) -> void:
	if v.rotinas.noite:
		return
	de_dia += 1
	if not v.tutu.ajuda.ocupado():
		for a in ["pedra", "comida", "obra", "construir"]:
			if v.tutu.ajuda.procurar(a) != null:
				dava[a] = dava.get(a, 0) + 1
	var mais := {}
	for qual in v.tutu.ajuda.desde:
		var tipo := "obra" if qual is Array else "pilha ou campo"
		mais[tipo] = maxf(mais.get(tipo, 0.0), v.rotinas.relogio - v.tutu.ajuda.desde[qual])
	for tipo in mais:
		var conta: Array = sobras.get_or_add(tipo, [0, 0, 0, 0])
		for i in 4:
			conta[i] += int(mais[tipo] >= [0, 5, 10, 20][i])

func administrar(v, pop: int) -> void:
	super(v, pop)
	if OS.get_environment("CEIFAS") != "":
		v.tutu.ajuda.ENTRE_CEIFAS = float(OS.get_environment("CEIFAS"))
	contar_sobras(v)
	var t = v.tutu
	var h = v.deus.tutu
	if OS.get_environment("TRAZ") == "0":
		h.acoes.madeira.vontade = 0.0
	if OS.get_environment("PORCARIA") == "0":
		t.coco.falta = 0
		t.coco.espera = 9.0
		h.acoes.comer_gente.vontade = 0.0
	if OS.get_environment("COME") != "":
		h.acoes.comer_gente.vontade = maxf(h.vontade("comer_gente"), float(OS.get_environment("COME")))
	if OS.get_environment("MILAGRES") == "1":
		for saber in ["tutu_chuva", "tutu_fogo"]:
			if not v.essencia.sabe(saber):
				v.deus.conhecimentos.append(saber)
	if OS.get_environment("FOGO") != "" and h.acoes.fogo.rumo == 0:
		h.acoes.fogo.vontade = float(OS.get_environment("FOGO"))
		h.acoes.fogo.rumo = 1
	contar_milagres(v)
	for c in v.campos.lista:
		adubos += int(v.campos.adubado(c) and not adubado.get(c.no, false))
		adubado[c.no] = v.campos.adubado(c)
	if h.acoes.comer_gente.feitas > comidos.size():
		comidos.append([snappedf(v.ciclo.simulado / 60.0, 0.1), pop])
	for a in h.acoes:
		if h.acoes[a].feitas > antes_feitas.get(a, 0):
			antes_feitas[a] = h.acoes[a].feitas
			diario_do_tutu.append([snappedf(v.ciclo.simulado / 60.0, 0.1), a, snappedf(h.vontade(a), 0.01)])
	if OS.get_environment("AJUDA") == "0":
		for a in ["madeira", "comida", "obra", "construir"]:
			h.acoes[a].vontade = 0.0
	if OS.get_environment("SABE") == "1" and not v.essencia.sabe("tutu_construtor"):
		v.deus.conhecimentos.append("tutu_construtor")
	if OS.get_environment("COLETOR") == "1" and not v.essencia.sabe("tutu_coletor"):
		v.deus.conhecimentos.append("tutu_coletor")
	if OS.get_environment("AJUDAR") != "":
		ajudar_sempre(v, OS.get_environment("AJUDAR"))
	# Com o Coletor avançado a carga passa pelas patas em menos de um segundo: conta o que está no ar também.
	for n in ([t.carga] if t.carga != null else []) + t.coletor.no_ar.values().map(func(x): return x.no):
		if not is_instance_valid(n) or contados.has(n.get_instance_id()):
			continue
		contados[n.get_instance_id()] = true
		var que: String = "tronco" if n in v.rotinas.reservas else "guardou " + v.lenha.pilhas[n].tipo if n in v.lenha.pilhas and (t.ajuda.tarefa.get("acao") != "obra" or n != t.carga) else ""
		if que != "":
			levou[que] = levou.get(que, 0) + (v.rotinas.reservas[n] if n in v.rotinas.reservas else v.lenha.pilhas[n].quantidade)
	if t.ajuda.levando() and not levava:
		var chave: String = "%s %s" % [t.ajuda.tarefa.acao, t.ajuda.tarefa.tipo]
		levou[chave] = levou.get(chave, 0) + t.ajuda.tarefa.qtd
	if t.ajuda.erguendo() and not levava:
		ergueu_de += t.ajuda.tarefa.obra.total - t.ajuda.tarefa.obra.feito
		ergueu.append(snappedf(1.0 - t.ajuda.tarefa.obra.feito / t.ajuda.tarefa.obra.total, 0.01))
	levava = t.ajuda.levando() or t.ajuda.erguendo()
	var agora_abertas := {}
	for o in v.construcao.obras:
		if o.tipo != "Estrada":
			agora_abertas[o.modelo] = em_obra.get(o.modelo, [o.tipo + (" (reforma)" if o.has("reforma") else ""), v.ciclo.simulado])
	for n in em_obra:
		if not agora_abertas.has(n):
			obras_prontas.append([em_obra[n][0], snappedf(v.ciclo.simulado - em_obra[n][1], 0.1)])
	em_obra = agora_abertas
	var modo := OS.get_environment("LICAO")
	var qual: String = t.ato_aberto()
	if qual != "" and t.recente > 0 and modo not in ["", "nada"]:
		var bom: bool = h.ACOES[qual].lado > 0
		if licoes.get(qual, 0) < (3 if modo != "sem_jogar" else 99) and (modo != "sem_jogar" or not bom):
			licoes[qual] = licoes.get(qual, 0) + 1
			t.ensinar(bom if modo != "mau" else not bom)
	var agora: String = "segue" if t.seguir > 0 else "carrega" if t.carga != null else "busca" if is_instance_valid(t.arvore) or is_instance_valid(t.vitima) else t.vida.fazendo if t.vida.fazendo != "" else "recanto_" + v.recanto.fazendo if v.recanto.fazendo != "" else "anda" if not t.caminho.is_empty() else "parado"
	if not v.rotinas.noite:
		tempos[agora] = tempos.get(agora, 0) + 1
	medo_dele += v.animo.medo_tutu
	medidas_do_medo += 1

func extra(v, res: Dictionary) -> void:
	super(v, res)
	var h = v.deus.tutu
	res.tutu = {dias = float(OS.get_environment("MINUTOS")) / 20.0, atos = diario_do_tutu, tempos = tempos, feitas = antes_feitas, vontades = h.dados(), medo = medo_dele / maxi(1, medidas_do_medo), licoes = licoes,
		levou = levou, sobras = sobras, dava = dava, de_dia = de_dia, ergueu = ergueu, obras = obras_prontas}
	var gasto := {madeira = 0, pedra = 0}
	for o in v.construcao.historico:
		if o.has("entregue"):
			for tipo in gasto:
				gasto[tipo] += o.entregue[tipo]
	res.tutu.gasto_em_obra = gasto
	res.tutu.no_modo = no_modo
	res.tutu.comidos = comidos
	res.tutu.adubos = adubos
	res.tutu.chuvas = chuvas_dele
	res.tutu.fogos = fogos_dele
	res.tutu.arvores = arvores_por_hora
	res.tutu.vezes_no_modo = vezes_no_modo
	res.tutu.ergueu_de = ergueu_de
	res.tutu.trabalho = v.construcao.historico.reduce(func(s, o): return s + o.get("total", 0.0), 0.0)
