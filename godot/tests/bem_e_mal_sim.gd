extends "res://tests/desenho_sim.gd"
# Jogar bem contra jogar mal, e o que falta ou sobra de madeira, pedra e comida (ideia 41). É a partida nova de animo_sim, com as
# medidas de ruas_sim e a mão de rua de desenho_sim: aqui só se juntam as peças e se anota até os 70 moradores.
# PERFIL=bom|neutro|mau JEITO=creche,pedreira PARAR=120 MINUTOS=120 SEMENTE=17 SAIDA=arquivo.json godot --headless --fixed-fps 60 --path . --script res://tests/bem_e_mal_sim.gd
# Sai em `bem_e_mal` do SAIDA. As opções de animo_sim valem todas (ATO_A_CADA, CASA, ANIMO, JEITO). SEM_RUA=1: não puxa rua até os prédios.
# O que muda no jogador, igual pros três perfis: casais antes dos outros ofícios (obras_sim), Pedreira com a equipe cheia e o nível 2,
# um adulto livre guardado por creche (sem ele não há cuidador e ela não abre), outro celeiro quando enche, e uma rua de ladrilho paga da rede até cada prédio longe dela, uma por vez.
# CHEIA=1: a Pedreira enche antes de os casais pegarem gente, pra medir ela rendendo tudo.
# TURNO=1: toda noite, a obra mais antiga ganha a ordem de trabalhar no escuro (turno.gd).
# Regras de mentira, só pra medir sugestão (nada disso existe no jogo). FILHOS_MEDO=0.2: com o medo em 100, a mãe espera 20% a menos de um
# parto ao outro. FORASTEIROS=20: com totem de pé e medo de 80 pra cima, a cada 20 min chegam quatro adultos de fora (os refugiados do jogo).
var anotado := {marcos = {}, quadros = {}, causas = {}, casa_sem_lugar = 0}
var janela := {}
var soma := {segundos = 0, livres = 0.0, casais = 0.0, separados = 0.0, bem = 0.0, medo = 0.0}
var maes := {}
var ultimos_de_fora := 0.0
static var guardados := 0

# O mesmo de equilibrio_test, sem dar ofício aos adultos livres guardados pra cuidar das creches.
static func designar(v, oficio: String, quantos: int) -> void:
	if oficio in ["agricultor", "reprodutor"] or (oficio == "pedreiro" and OS.get_environment("CHEIA") == "1") or v.rotinas.moradores.filter(func(m): return m.oficio == "" and not m.crianca and not m.idoso and m.cuida == null).size() > guardados:
		super(v, oficio, quantos)

func trocar_desenho() -> bool:
	Ruas.ja_vem = "circulo"
	FIM = float(OS.get_environment("PARAR")) if OS.get_environment("PARAR") != "" else 120.0
	return true

func estudar(v) -> void:
	super(v)
	if tem("pedreira") and v.construcao.ja_tem("Pedreira") and not v.essencia.sabe("pedreira_2"):
		v.essencia.aprender("pedreira_2")

func administrar(v, pop: int) -> void:
	var c = v.construcao
	if v.tempo >= 60:
		guardados = v.creches.locais.size() - v.rotinas.moradores.filter(func(m): return m.cuida != null).size()
		if OS.get_environment("CHEIA") == "1":
			mineiros(v)
		var n: Dictionary = v.familias.contar()
		designar(v, "reprodutor", roundi((pop - n.criancas - n.idosos) / REP))
	super(v, pop)
	mineiros(v)
	for n in v.pedreiras.locais:
		if v.essencia.sabe("pedreira_2") and nivel_da_pedreira(v) == 1 and c.reforma_de(n).is_empty() and v.armazens.total("madeira") >= 40 and v.armazens.total("pedra") >= 14:
			c.reformar(n, "pedreira_2")
	var erguendo: Array = c.obras.map(func(o): return o.tipo)
	if c.ja_tem("Celeiro") and "Celeiro" not in erguendo and v.celeiros.total() > 0.8 * v.celeiros.limite():
		construir(v, "Celeiro")
	# Faltou cama, tinha frente livre e nem assim saiu casa: não achou lugar.
	if v.familias.camas_livres() < folga(pop) and "Casa" not in erguendo and melhoria() != "popular" and erguendo.filter(func(t): return t != "Estrada").size() < frentes(pop) \
			and not c.obras.any(func(o): return o.tipo == "Casa"):
		anotado.casa_sem_lugar += 1

func mineiros(v) -> void:
	for n in v.pedreiras.locais:
		designar(v, "pedreiro", v.pedreiras.vagas(n) + 1)

func medir_obras(v) -> void:
	super(v)
	var r = v.rotinas
	var minuto: float = v.ciclo.simulado / 60.0
	if OS.get_environment("SEM_RUA") == "":
		rua_ate_os_predios(v)
	regras_de_mentira(v)
	if OS.get_environment("TURNO") == "1" and r.noite and not r.turno.usada() and r.turno.obra.is_empty():
		for o in v.construcao.em_ordem():
			if o.tipo != "Estrada" and v.construcao.tem_servico(o):
				r.turno.marcar(o)
				anotado.turnos = anotado.get("turnos", 0) + 1
				break
	for n in [20, 25, 30, 40, 50, 60, 70, 80]:
		if r.moradores.size() >= n and not anotado.marcos.has(str(n)):
			anotado.marcos[str(n)] = snappedf(minuto, 0.1)
	for tipo in ["madeira", "pedra"]:
		if not v.armazens.locais.is_empty() and v.armazens.vagas(tipo, false) == 0:
			janela["cheio_" + tipo] = janela.get("cheio_" + tipo, 0.0) + 1.0 / 60
	janela.crise = janela.get("crise", 0.0) + (1.0 / 60 if v.celeiros.crise else 0.0)
	janela.sem_comida = janela.get("sem_comida", 0.0) + (1.0 / 60 if v.celeiros.total() <= 0 else 0.0)
	janela.menos_comida = minf(janela.get("menos_comida", INF), v.celeiros.cobertura())
	if minuto > 10.0 and not anotado.marcos.has("70"):
		soma.segundos += 1
		soma.livres += v.oficios.contar()[""]
		var casais: Array = r.moradores.filter(func(m): return m.mulher and v.familias.com_reprodutor(m))
		soma.casais += casais.size()
		soma.separados += casais.filter(func(m): return not v.familias.juntos(m)).size()
		soma.bem += v.animo.bem
		soma.medo += v.animo.medo
		anotado.causas[v.familias.causa] = anotado.causas.get(v.familias.causa, 0) + 1
	var agora := str(floori(minuto / 30.0) * 30)
	if agora in ["30", "60", "90", "120"] and not anotado.quadros.has(agora):
		anotado.quadros[agora] = quadro(v)
		janela = {}

func quadro(v) -> Dictionary:
	var c = v.construcao
	var q := janela.duplicate()
	for tipo in ["madeira", "pedra"]:
		q[tipo] = v.armazens.total(tipo)
		q["limite_" + tipo] = v.armazens.locais.values().reduce(func(s, l): return s + l[tipo].limite, 0)
		q["usou_" + tipo] = usou(v, tipo)
		q["esperou_" + tipo] = saiu["predio_sem_" + tipo]
		q["rua_esperou_" + tipo] = saiu["sem_" + tipo]
	q.merge({gente = v.rotinas.moradores.size(), comida = v.celeiros.total(), limite_comida = v.celeiros.limite(), cobertura = v.celeiros.cobertura(), campos = v.campos.lista.size(), oficios = v.oficios.contar(),
		pedreira = nivel_da_pedreira(v), predios = c.prontos.size(), ruas = conta.puxadas, creches = v.creches.locais.size(), casas = c.casas_em_ordem().size(), camas = c.capacidade(), partos = v.familias.proximo, alinhamento = v.deus.porcento(), medo = v.animo.medo, bem = v.animo.bem})
	return q

# Madeira e pedra que já foram pra dentro de obra, rua e melhoria.
func usou(v, tipo: String) -> int:
	var quanto := 0
	for o in v.construcao.historico + v.construcao.obras.filter(func(o): return o.has("reforma")):
		if o.has("entregue"):
			quanto += o.entregue.get(tipo, 0)
	for p in v.construcao.prontos:
		if is_instance_valid(p) and p.has_meta("nivel"):
			var custo: Vector2i = v.construcao.MELHORIAS[p.get_meta("nivel")].custo
			quanto += custo.x if tipo == "madeira" else custo.y
	return quanto

func rua_ate_os_predios(v) -> void:
	var c = v.construcao
	if c.obras.any(func(o): return o.tipo == "Estrada"):
		return
	for o in c.historico.duplicate():
		if o.tipo in ["Estrada", "Campo"] or servidos.has(o.placa) or o in c.obras:
			continue
		servidos[o.placa] = true
		var q: Vector2 = v.rotinas.plano(o.modelo.position)
		var de: Vector2 = v.cidade.praca.borda(q)
		for via in c.vias:
			var ali := Geometry2D.get_closest_point_to_segment(q, via.a, via.b)
			if ali.distance_to(q) < de.distance_to(q):
				de = ali
		var longe: float = de.distance_to(q) - c.fichas[o.tipo].raio_mundo() - 1.0
		if longe >= 4.0:
			de_ate(v, de, de.move_toward(q, longe))
			return

func regras_de_mentira(v) -> void:
	var filhos := float(OS.get_environment("FILHOS_MEDO"))
	for m in v.rotinas.moradores:
		if not m.mulher or m.crianca:
			continue
		# Parto novo: a espera acabou de ser marcada.
		if filhos > 0.0 and m.filhos > maes.get(m, 0):
			var menos: float = (m.espera + v.familias.GRAVIDEZ) * filhos * v.animo.medo / 100.0
			m.pronto_em -= menos
			m.espera = maxf(0.0, m.espera - menos)
		maes[m] = m.filhos
	var cada := 60.0 * float(OS.get_environment("FORASTEIROS"))
	if cada > 0.0:
		if not v.construcao.prontos.values().has("Totem"):
			ultimos_de_fora = v.ciclo.simulado
		elif v.animo.medo >= 80.0 and v.ciclo.simulado - ultimos_de_fora >= cada and v.velhice.chegar_refugiados():
			ultimos_de_fora = v.ciclo.simulado
			anotado.de_fora = anotado.get("de_fora", 0) + 1

func extra(v, res: Dictionary) -> void:
	super(v, res)
	for k in soma:
		if k != "segundos":
			anotado["media_" + k] = soma[k] / maxi(1, soma.segundos)
	anotado.partos = v.familias.proximo
	anotado.gente = v.rotinas.moradores.size()
	res.bem_e_mal = anotado
