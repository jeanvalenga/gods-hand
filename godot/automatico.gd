extends RefCounted

# Modo automático da Casa de Ofícios (Jean e GPTÉCO, 28 dez; no lugar das porcentagens de 26 dez). O jogador liga e a vila
# decide quantos trabalham em quê, pelo que falta: comida, vagas, obra que tem como andar, estoque e o que as obras pedem.
# Cada ofício tem uma regra em `regras`, que devolve {minimo, quer}: o que a vila garante primeiro e quantos têm serviço
# de verdade. Aqui só se compara e troca gente. Ofício novo: mais uma função na lista. Sem regra, o automático não mexe nele.
# De noite nada muda: ninguém trabalha, e o campo parado não quer dizer que sobra agricultor.
# Quem o jogador pôs num ofício, com a mão ou pelo painel, fica nele por um dia (`m.da_mao_ate`).
# O crescimento é outra chave: no manual, o automático não põe nem tira reprodutor.
# Libera quando a cidade com a Casa de pé chega a MORADORES, e não volta a trancar se ela encolher.
# Guardado na cidade (cidade.automatico): vazio antes de liberar; depois, {ligado, crescimento}.

const Oficios = preload("res://oficios.gd")
const MORADORES := 100
# Segundos entre as conferências e trocas em cada uma.
const CONFERIR := 10.0
const POR_VEZ := 3
const POR_VEZ_NA_FOME := 10
# Só sai gente do que passou do maior alvo das últimas tantas conferências, contadas de dia: 3 min, e no campo 8 min, pra
# esperar a colheita seguinte. E o mínimo que cada um fica no ofício.
const CONFIRMA := 18
const CONFIRMA_CAMPO := 48
const FICA := 180.0
const DA_MAO := 1200.0

# Minutos de comida guardada em que todas as vagas do campo têm gente e em que bastam duas por campo, e a parte do que cabe
# nos celeiros que vale no lugar deles: 212 moradores com um celeiro só guardam 9,4 min com ele cheio.
const COMIDA_ALVO := 10.0
const COMIDA_ALVO_PARTE := 0.6
# Freio do reprodutor, na mesma conta: abaixo do primeiro não entra nenhum novo; só volta no segundo.
const COMIDA_PARA := 10.0
const COMIDA_PARA_PARTE := 0.35
const COMIDA_VOLTA := 15.0
const COMIDA_VOLTA_PARTE := 0.6
# Abaixo disto, com campo chamando, o reforço vem na hora, de qualquer ofício.
const COMIDA_ACABANDO := 1.0
# Com as quatro vagas ocupadas o campo sustenta tantas vezes o que sustenta com duas (campos.SAFRAS_POR_DIA).
const CAMPO_CHEIO := 1.33
# Folga de comida pra quem planta: campo a mais que isto não pede gente.
const SOBRA_DE_CAMPO := 1.15

# Parte do estoque que a vila tenta manter além do que as obras pedem, e quanto um lenhador e um mineiro trazem até lá.
const RESERVA := {madeira = 0.5, pedra = 0.8}
const POR_LENHADOR := 6.0
const POR_MINEIRO := 6.0
# A vaga da Pedreira tem dono (31 dez): um mineiro por vaga, e um a mais que fica sempre de fora, na pedra solta.
const DE_FORA := 1
# Teto de construtores, em parte dos adultos, e quantos ficam de prontidão sem obra nenhuma.
const TETO_CONSTRUTOR := 0.2
const PRONTIDAO := 2
const PRONTIDAO_PARTE := 0.04

var v: Node3D
var espera := 0.0
# Vai no save com o automático: aberto com a comida entre parar e voltar, o freio continuava solto.
var comida_pouca: bool:
	get:
		return v.cidade.automatico.get("freio", false)
	set(x):
		if x and liberado():
			v.cidade.automatico.freio = true
		else:
			v.cidade.automatico.erase("freio")
var regras := {}
# Os alvos das últimas conferências de dia, de cada ofício.
var antes := []
# O que a última conferência viu, pro painel: ofício -> {minimo, quer, alvo, tem}.
var visto := {}
var trocas := 0

func _init() -> void:
	regras = {Oficios.AGRICULTOR: agricultores, Oficios.LENHADOR: lenhadores, Oficios.PEDREIRO: mineiros, Oficios.CONSTRUTOR: construtores}

func liberado() -> bool:
	return not v.cidade.automatico.is_empty()

func ligado() -> bool:
	return liberado() and v.cidade.automatico.ligado

func ligar(sim: bool) -> void:
	v.cidade.automatico.ligado = sim
	espera = 0.0
	antes.clear()
	visto.clear()

func cresce() -> bool:
	return liberado() and v.cidade.automatico.crescimento

func crescer(sim: bool) -> void:
	v.cidade.automatico.crescimento = sim
	espera = 0.0

func atualizar(dt: float) -> void:
	espera -= dt
	if espera > 0.0:
		return
	espera = CONFERIR
	if not v.oficios.pode_gerir():
		return
	if not liberado() and v.rotinas.moradores.size() >= MORADORES:
		v.cidade.automatico = {ligado = false, crescimento = false}
		v.familias.avisar(v.tr("AUTOMATICO_LIBERADO"))
	comida_pouca = v.celeiros.cobertura() < (volta() if comida_pouca else para())
	if ligado() and not v.rotinas.noite:
		medir()
		distribuir()

# --- Comida ----------------------------------------------------------------------------------------

# Minutos que os celeiros cheios seguram.
func cheio() -> float:
	return v.celeiros.capacidade() / maxf(1.0, v.rotinas.moradores.size() * v.campos.CONSUMO_POR_MINUTO)

func para() -> float:
	return minf(COMIDA_PARA, COMIDA_PARA_PARTE * cheio())

func volta() -> float:
	return minf(COMIDA_VOLTA, COMIDA_VOLTA_PARTE * cheio())

# 1 com a comida em zero, 0 com a reserva que basta.
func aperto() -> float:
	return clampf(1.0 - v.celeiros.cobertura() / minf(COMIDA_ALVO, COMIDA_ALVO_PARTE * cheio()), 0.0, 1.0)

# --- O que cada ofício pede ------------------------------------------------------------------------

func agricultores() -> Dictionary:
	var vagas := 0
	var equipe := 0
	for c in v.campos.lista:
		if c.alcancavel:
			vagas += v.campos.vagas(c.area())
			equipe += mini(v.campos.EQUIPE, v.campos.vagas(c.area()))
	var gente: float = v.rotinas.moradores.size()
	var sustentam: float = maxf(1.0, v.campos.cabem(false))
	var minimo := ceili(equipe * minf(1.0, gente * SOBRA_DE_CAMPO / sustentam))
	# A terceira e a quarta vaga: pela reserva, ou porque com duas por campo a vila come mais do que colhe.
	var pressao := maxf(aperto(), clampf((gente / sustentam - 1.0) / (CAMPO_CHEIO - 1.0), 0.0, 1.0))
	return {minimo = minimo, quer = minimo + ceili((vagas - minimo) * pressao), vagas = vagas}

func lenhadores() -> Dictionary:
	var arvores: int = v.mata.arvores().size() - v.mata.mudas.size()
	return pela_falta("madeira", POR_LENHADOR, arvores, v.lareira.por_noite())

func mineiros() -> Dictionary:
	var soltas: int = v.rotinas.reservas.keys().filter(func(n): return v.rotinas.reservas[n] > 0 and n.scene_file_path.ends_with("/pedra.glb")).size()
	return pela_falta("pedra", POR_MINEIRO, soltas + (0 if v.pedreiras.locais.is_empty() else v.pedreiras.todas_as_vagas() + DE_FORA))

# `gasto`: o que sai do estoque todo dia, fora as obras.
func pela_falta(tipo: String, por_pessoa: float, lugares: int, gasto := 0) -> Dictionary:
	if lugares <= 0:
		return {minimo = 0, quer = 0, vagas = 0}
	var cabe := 0
	for local in v.armazens.locais.values():
		cabe += local[tipo].limite
	var falta: float = v.armazens.pedem(tipo) + gasto + RESERVA[tipo] * cabe - v.armazens.total(tipo)
	return {minimo = 1, quer = clampi(ceili(falta / por_pessoa), 1, lugares), vagas = lugares}

# Só conta a obra que anda: com serviço agora, com material vindo, ou com o que falta à disposição no estoque.
func construtores() -> Dictionary:
	var c = v.construcao
	var ha := {madeira = v.armazens.total("madeira", true), pedra = v.armazens.total("pedra", true)}
	var vindo := {}
	for m in v.rotinas.moradores:
		if not m.obra.is_empty() and (not m.frete.is_empty() or m.madeira > 0):
			vindo[m.obra.placa] = true
	var vagas := 0
	for o in c.em_ordem():
		if o.tipo == "Estrada":
			var tipo: String = c.material_da_estrada(o)
			var livres := 0
			for k in o.trechos:
				if o.feitos[k] >= c.TRABALHO_TRECHO - 0.0001:
					continue
				if not c.trecho_precisa_material(o, k):
					livres += 1
				elif ha[tipo] > 0:
					ha[tipo] -= 1
					livres += 1
			vagas += mini(v.rotinas.EQUIPE_ESTRADA, livres)
			continue
		var anda: bool = c.tem_servico(o) or vindo.has(o.placa)
		for tipo in o.custo:
			var falta: int = o.custo[tipo] - o.entregue[tipo]
			if falta > 0 and ha[tipo] > 0:
				anda = true
				ha[tipo] -= falta
		if anda:
			vagas += c.fichas[o.tipo].construtores
	var de_prontidao := maxi(PRONTIDAO, roundi(adultos() * PRONTIDAO_PARTE))
	return {minimo = PRONTIDAO, quer = clampi(vagas, de_prontidao, maxi(de_prontidao, ceili(adultos() * TETO_CONSTRUTOR)))}

# --- A conta ---------------------------------------------------------------------------------------

func adultos() -> int:
	return v.rotinas.moradores.filter(func(m): return not m.crianca and (not m.idoso or m.oficio != Oficios.LIVRE)).size()

# Quantos cada ofício deve ter com a gente que há: primeiro o mínimo de cada um, na ordem da lista; o que sobra de gente se
# reparte na proporção do que ainda falta a cada um.
func medir() -> void:
	v.creches.procurar_cuidador()
	var n: Dictionary = v.oficios.contar()
	var gente: int = n[Oficios.LIVRE]
	var alvos := {}
	visto = {}
	for oficio in regras:
		if v.oficios.conhecido(oficio):
			gente += n[oficio]
			visto[oficio] = regras[oficio].call()
	var falta := 0
	for oficio in visto:
		alvos[oficio] = mini(visto[oficio].minimo, gente)
		gente -= alvos[oficio]
		falta += visto[oficio].quer - visto[oficio].minimo
	var parte := minf(1.0, float(gente) / maxi(1, falta))
	for oficio in visto:
		alvos[oficio] += floori((visto[oficio].quer - visto[oficio].minimo) * parte + 0.001)
		visto[oficio].alvo = alvos[oficio]
		visto[oficio].tem = n[oficio]
	antes.append(alvos)
	if antes.size() > CONFIRMA_CAMPO:
		antes.pop_front()

# Sobra só o que passou do maior alvo das últimas conferências.
func sobram(oficio: String, n: Dictionary) -> int:
	var quantas := CONFIRMA_CAMPO if oficio == Oficios.AGRICULTOR else CONFIRMA
	if antes.size() < quantas or not visto.has(oficio):
		return 0
	return maxi(0, n[oficio] - antes.slice(-quantas).reduce(func(maior, alvos): return maxi(maior, alvos.get(oficio, 0)), 0))

func distribuir() -> void:
	var fome: bool = v.celeiros.cobertura() < COMIDA_ACABANDO and v.campos.faltam > 0
	var restam := POR_VEZ_NA_FOME if fome else POR_VEZ
	if cresce():
		restam -= aumentar(restam)
	while restam > 0:
		var n: Dictionary = v.oficios.contar()
		var com_fome: bool = fome and n[Oficios.AGRICULTOR] < visto[Oficios.AGRICULTOR].alvo
		var para_onde := Oficios.AGRICULTOR if com_fome else o_que_mais_falta(n)
		var quem = null
		if para_onde != "":
			quem = v.oficios.candidato(para_onde, Oficios.LIVRE, sem_creche).quem
			if quem == null:
				quem = de_onde_sobra(para_onde, n)
			if quem == null and com_fome:
				quem = de_qualquer_um(n)
		else:
			quem = de_onde_sobra(Oficios.LIVRE, n)
		if quem == null:
			return
		passar(quem, para_onde)
		if para_onde == Oficios.LIVRE:
			v.creches.procurar_cuidador()
		restam -= 1

# A maior falta em proporção ao que ele deve ter.
func o_que_mais_falta(n: Dictionary) -> String:
	var maior := 0.0
	var qual := ""
	for oficio in visto:
		var alvo: int = visto[oficio].alvo
		if alvo > n[oficio] and float(alvo - n[oficio]) / alvo > maior:
			maior = float(alvo - n[oficio]) / alvo
			qual = oficio
	return qual

func de_onde_sobra(para_onde: String, n: Dictionary):
	var maior := 0
	var quem = null
	for oficio in visto:
		var sobra := sobram(oficio, n)
		if oficio != para_onde and sobra > maior:
			var m = v.oficios.candidato(para_onde, oficio, pode_sair).quem
			if m != null:
				maior = sobra
				quem = m
	return quem

# Fome com campo chamando: sai de quem tem mais gente além do mínimo.
func de_qualquer_um(n: Dictionary):
	var maior := 0
	var quem = null
	for oficio in visto:
		if oficio != Oficios.AGRICULTOR and n[oficio] - visto[oficio].minimo > maior:
			var m = v.oficios.candidato(Oficios.AGRICULTOR, oficio, func(x): return not da_mao(x)).quem
			if m != null:
				maior = n[oficio] - visto[oficio].minimo
				quem = m
	return quem

# Quem cuida da creche fica com ela.
func sem_creche(m) -> bool:
	return m.cuida == null

func da_mao(m) -> bool:
	return m.da_mao_ate > v.familias.agora()

# Nem quem o jogador pôs, nem quem acabou de entrar, nem quem está trabalhando ou com carga. O agricultor e o mineiro que
# foram buscar material pra uma obra estão ocupados: só sobram quando voltam.
func pode_sair(m) -> bool:
	return not da_mao(m) and v.familias.agora() - m.oficio_desde >= FICA and v.oficios.servico(m) < 2 \
		and (m.obra.is_empty() or not v.rotinas.so_carrega(m))

func passar(m, oficio: String) -> void:
	v.oficios.trocar(m, oficio)
	trocas += 1

# Um reprodutor a cada três adultos, enquanto a comida e os campos aguentam.
func aumentar(ate: int) -> int:
	if comida_pouca or v.rotinas.moradores.size() >= v.campos.cabem() * CAMPO_CHEIO:
		return 0
	var entraram := 0
	while entraram < ate and v.oficios.contar()[Oficios.REPRODUTOR] < adultos() / v.familias.ADULTOS_POR_REPRODUTOR:
		var m = v.oficios.candidato(Oficios.REPRODUTOR, Oficios.LIVRE, sem_creche).quem
		if m == null:
			break
		passar(m, Oficios.REPRODUTOR)
		entraram += 1
	return entraram

# --- O que a tela diz ------------------------------------------------------------------------------

# Uma frase só: a prioridade e o que mais trava. Chave de ui/textos.csv.
func frase() -> String:
	if not ligado():
		return "AUTOMATICO_TEXTO"
	if visto.is_empty():
		return "AUTOMATICO_COMECANDO"
	var gente: int = v.rotinas.moradores.size()
	var campo: Dictionary = visto.get(Oficios.AGRICULTOR, {quer = 0, vagas = 0, alvo = 0})
	if aperto() >= 0.5:
		if campo.vagas == 0 or gente > v.campos.cabem() * CAMPO_CHEIO:
			return "AUTOMATICO_FALTA_CAMPO"
		return "AUTOMATICO_FALTA_CELEIRO" if cheio() < COMIDA_ALVO else "AUTOMATICO_COMIDA"
	for falta in [["pedra", Oficios.PEDREIRO, "AUTOMATICO_PEDRA"], ["madeira", Oficios.LENHADOR, "AUTOMATICO_MADEIRA"]]:
		if falta[1] in visto and v.armazens.pedem(falta[0]) > v.armazens.total(falta[0]):
			var vagas: int = visto[falta[1]].vagas
			return falta[2] + ("_ACABOU" if vagas == 0 else "_CHEIA" if visto[falta[1]].alvo >= vagas else "")
	if cresce() and (comida_pouca or gente >= v.campos.cabem() * CAMPO_CHEIO):
		return "AUTOMATICO_CRESCE_COMIDA" if comida_pouca else "AUTOMATICO_CRESCE_CAMPO"
	if visto.values().any(func(o): return o.alvo < o.quer):
		return "AUTOMATICO_FALTA_GENTE"
	return "AUTOMATICO_EM_DIA" if v.construcao.obras.is_empty() else "AUTOMATICO_OBRAS"

# Save de antes trazia as porcentagens: elas não contam mais.
static func lido(d: Dictionary) -> Dictionary:
	if d.is_empty():
		return {}
	var lidos := {ligado = d.ligado, crescimento = d.get("crescimento", false)}
	if d.get("freio", false):
		lidos.freio = true
	return lidos

static func valido(d: Variant) -> bool:
	return d is Dictionary and (d.is_empty() or (d.get("ligado") is bool and d.get("crescimento", false) is bool and d.get("freio", false) is bool))
