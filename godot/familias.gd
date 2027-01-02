extends RefCounted

# Fase 4 · Rodadas 4B e 4C (desenho aprovado pelo Jean em 23 dez, ideia 22): idade, sexo, quem mora onde, casais,
# parentesco, gravidez e a criança secreta.
# Tudo é data no tempo da simulação (ciclo.simulado, que só anda pra frente): idade, gravidez, recuperação e luto são
# contas, não contadores. A criança come, ocupa vaga e conta pra cidade, mas não trabalha; em 20 min vira adulto
# livre. Casa nova fica vazia até alguém se mudar.
# Só nasce gente de um casal com um reprodutor (oficios.gd). O par é fixo: espera 1 min, 6 de gravidez, e o descanso da
# mãe cresce a cada filho dela. Casa não segura nascimento (Jean, 25 dez): só comida e casal. Sem cama, o bebê nasce sem
# casa; casal que não mora junto espera o dobro. A cama que houver fica guardada desde o começo da gravidez.

# Um dia inteiro (Jean, 27 dez). Era 10 min: a criança crescia rápido demais pro dia de 20.
const INFANCIA := 1200.0
# Tamanho do recém-nascido e de quem está quase adulto; o último pulo é virar adulto.
const TAMANHO_BEBE := 0.5
const TAMANHO_JOVEM := 0.82
# Fundadores e adultos sem idade guardada: até 60 min de vida adulta, espalhados.
const ADULTO_ATE := 3600.0
const MENINO_ENTRE := Vector2(0.35, 0.65)
const ENTRE_CONFERENCIAS := 5.0
const ETAPAS := ["conferir_criancas", "conferir_creches", "conferir_velhice", "conferir_casais", "conferir_moradia"]
const RECADO_POR := 6.0
# Formar vale antes de cada gravidez, somado ao descanso (veja descanso()).
const FORMAR := 60.0
const GRAVIDEZ := 360.0
# Teto escondido, só pelo desempenho: daqui pra cima ninguém engravida.
const MAXIMO_DE_GENTE := 1000
const LUTO := 120.0
# Quanto o parto espera uma cama na casa dos pais antes de o bebê ir pra outra casa.
const PARTO_ESPERA := 60.0
# Reprodutores que procuram par, casais que tentam se juntar e casas de dois casais em cada conferência.
const TENTATIVAS := 3
# Criança secreta (Jean, 23 dez): só com zero alternativas, e o jogador nunca é informado.
const ENTRE_CONFERENCIAS_DE_SAIDA := 30.0
const ESPERA_SECRETA := 180.0
const ENTRE_SECRETAS := 300.0
# Aviso de crescimento: abaixo de um reprodutor a cada tantos adultos a vila anda devagar. Com a infância de 20 min, 4
# levaria aos 40 moradores em 65 min, e 3 leva em 48 (Jean, 27 dez).
const ADULTOS_POR_REPRODUTOR := 3
const AVISO_DEPOIS_DE := 15.0
const AVISO_DEVAGAR_POR := 40.0
const AVISO_DEVAGAR_A_CADA := 300.0

var v: Node3D
var proximo := 1
# Desde quando não há casal possível na vila (-1: há), e a partir de quando outra criança secreta pode vir.
var sem_saida_desde := -1.0
var proxima_secreta := 0.0
var proxima_saida := 0.0
var aviso := ""
var causa := ""
var causa_desde := 0.0
var falta := ENTRE_CONFERENCIAS
var etapa := ETAPAS.size()
var volta := 0
var recado := ""
var recado_ate := 0.0
# Recados que esperam o da tela sair (rotinas.mostrar_recado).
var recados: Array[String] = []
const RECADOS_NA_FILA := 4

func _init(vila: Node3D) -> void:
	v = vila

func idade(m) -> float:
	return v.ciclo.simulado - m.nasceu

func minutos_ate_crescer(m) -> int:
	return maxi(1, ceili((INFANCIA - idade(m)) / 60.0))

# --- Quem é cada um --------------------------------------------------------------------------------

func definir(m, mulher: bool, anos: float) -> void:
	m.mulher = mulher
	m.nasceu = v.ciclo.simulado - anos
	m.crianca = anos < INFANCIA
	vestir(m)
	v.caixas[m.corpo] = v.CAIXA_CRIANCA if m.crianca else v.CAIXA_ALDEAO
	medir(m)

# 4F: o corpo de quem ele é agora (homem, mulher, criança ou velho) e o tamanho da barriga.
func vestir(m) -> void:
	v.Aparencia.vestir_corpo(m.corpo, m.mulher, m.crianca, m.idoso, barriga(m))

# Três estágios de 2 min. Passou da hora, esperando cama ou presa na mão, fica no último.
func barriga(m) -> int:
	return clampi(3 - floori(3.0 * (m.gravida_ate - agora()) / GRAVIDEZ), 1, 3) if m.gravida_ate >= 0.0 else 0

func medir(m) -> void:
	m.tamanho = lerpf(TAMANHO_BEBE, TAMANHO_JOVEM, clampf(idade(m) / INFANCIA, 0.0, 1.0)) if m.crianca else 1.0
	m.corpo.scale = m.corpo.get_meta("adulto", m.corpo.scale) * m.tamanho

static func anos_de_adulto(i: int) -> float:
	return INFANCIA + fposmod(i * 0.618034, 1.0) * ADULTO_ATE

# Partida nova: metade homens, metade mulheres, alternando dentro de cada casa para as casas
# terem os dois. Sempre igual para a mesma lista. Todos adultos.
func repartir() -> void:
	var casas: Array = v.construcao.casas_em_ordem()
	var fila := []
	var lista: Array = v.rotinas.moradores
	for i in lista.size():
		var onde := casas.find(lista[i].casa.get_parent()) if lista[i].casa else casas.size()
		fila.append(onde * lista.size() + i)
	fila.sort()
	for k in fila.size():
		var i: int = fila[k] % lista.size()
		definir(lista[i], k % 2 == 1, anos_de_adulto(i))

func contar() -> Dictionary:
	var n := {homens = 0, mulheres = 0, criancas = 0, idosos = 0}
	for m in v.rotinas.moradores:
		n.idosos += int(m.idoso)
		if m.mulher:
			n.mulheres += 1
		else:
			n.homens += 1
		if m.crianca:
			n.criancas += 1
	return n

# Só os adultos: o mural mostra homens, mulheres, crianças e idosos (4F) à parte. `casais` só conta os que têm filhos.
func adultos() -> Dictionary:
	var n := {homens = 0, mulheres = 0, casais = 0, gravidas = 0, idosos = 0}
	for m in v.rotinas.moradores:
		if m.crianca:
			continue
		if m.idoso:
			n.idosos += 1
			continue
		n["mulheres" if m.mulher else "homens"] += 1
		if m.mulher and com_reprodutor(m):
			n.casais += 1
		if m.gravida_ate >= 0.0:
			n.gravidas += 1
	return n

# Compensa a diferença: a chance de menino acompanha a parte de mulheres entre crianças e adultos, entre 35 e 65%.
func chance_de_menino() -> float:
	var jovens := gente_jovem()
	var todos := jovens.size()
	var mulheres := jovens.filter(func(m): return m.mulher).size()
	return clampf(float(mulheres) / todos, MENINO_ENTRE.x, MENINO_ENTRE.y) if todos > 0 else 0.5

# --- Casais e parentesco (4C) ----------------------------------------------------------------------

func agora() -> float:
	return v.ciclo.simulado

func numerar(m) -> void:
	m.id = proximo
	proximo += 1
	v.velhice.sortear(m)

# 4F: quem ainda tem, ou vai ter, idade pra ter filhos.
func gente_jovem() -> Array:
	return v.rotinas.moradores.filter(func(m): return not m.idoso)

# Pai ou mãe com filho, e irmãos, também só por um dos pais. Vale depois de mudar de casa e com os pais mortos.
static func parentes(a, b) -> bool:
	return a.id in b.pais or b.id in a.pais or a.pais.any(func(p): return p in b.pais)

# Por que estes dois não formam casal ("" se formam). É o fim da chave do texto da prévia.
func impedimento(a, b) -> String:
	if a.idoso or b.idoso:
		return "IDOSO"
	if a.mulher == b.mulher:
		return "SEXO"
	if b.par != null:
		return "PAR"
	return "PARENTE" if parentes(a, b) else ""

# A mão do deus pode juntar alguém de luto; quem procura sozinho e o + esperam o luto passar.
func formar(a, b) -> void:
	a.par = b
	b.par = a
	for m in [a, b]:
		m.luto_ate = -1.0
		# O descanso que ela ainda deve, no simples ou no dobro, não some com o par novo.
		var dobro: float = maxf(m.pronto_em + m.espera, agora() + 2.0 * FORMAR)
		m.pronto_em = maxf(m.pronto_em, agora() + FORMAR)
		m.espera = dobro - m.pronto_em

# Caiu no mar: quem fica entra em luto e depois pode formar outro par. A gravidez é de quem está grávida.
func perder(m) -> void:
	v.vida.esquecer(m)
	var viuvo = m.par
	m.par = null
	if viuvo != null:
		viuvo.par = null
		viuvo.luto_ate = agora() + LUTO

static func com_reprodutor(m) -> bool:
	return m.par != null and (m.oficio == "reprodutor" or m.par.oficio == "reprodutor")

static func juntos(m) -> bool:
	return m.par != null and m.casa != null and m.casa == m.par.casa

func tem_filho_em(m, lar: Dictionary) -> bool:
	return lar.criancas.any(func(c): return m.id in c.pais)

# O par que o jogo escolhe: solteiro, sem parentesco e fora do luto; de preferência que não seja reprodutor (senão são
# dois braços a menos pro mesmo filho), sem criança pra cuidar e que more perto.
func melhor_par(m):
	var com_filhos := {}
	for c in v.rotinas.moradores:
		if c.crianca:
			for p in c.pais:
				com_filhos[p] = true
	var onde: Vector3 = m.casa.global_position if m.casa else m.corpo.position
	var melhor = null
	var menor := INF
	for x in v.rotinas.moradores:
		if x.crianca or x.idoso or x == m or x.luto_ate > agora() or impedimento(m, x) != "" or not v.oficios.disponivel(x):
			continue
		var d := onde.distance_to(x.casa.global_position if x.casa else x.corpo.position)
		d += 10000.0 if x.oficio == "reprodutor" else 0.0
		d += 1000.0 if com_filhos.has(x.id) else 0.0
		if d < menor:
			menor = d
			melhor = x
	return melhor

func procurar_pares() -> void:
	var fila: Array = v.rotinas.moradores.filter(func(m): return m.oficio == "reprodutor" and m.par == null and m.luto_ate <= agora() and v.oficios.disponivel(m))
	for k in mini(TENTATIVAS, fila.size()):
		var m = fila[(volta + k) % fila.size()]
		var par = melhor_par(m) if m.par == null else null
		if par != null:
			formar(m, par)

# --- Gravidez e parto ------------------------------------------------------------------------------

func gravidas() -> int:
	var n := 0
	for m in v.rotinas.moradores:
		n += int(m.gravida_ate >= 0.0)
	return n

# Camas sem dono na vila inteira: quem está sem casa e os bebês que vêm já têm a deles.
func camas_livres() -> int:
	return v.construcao.capacidade() - v.rotinas.moradores.size() - gravidas()

# Descanso da mãe depois do filho número n: 3, 5, 8, 12, 17, 23 min e segue. Conta os filhos dela, com qualquer par.
static func descanso(n: int) -> float:
	return 60.0 * (3.0 + (n - 1) * (n + 2) / 2.0)

# `espera` guarda o tamanho inteiro: enquanto o casal não mora junto, ela conta em dobro.
func esperar_por(m, segundos: float) -> void:
	m.pronto_em = agora() + segundos
	m.espera = segundos

# Quando este casal pode ter o próximo. Casa nova no meio da espera já vale: some o dobro na hora.
func proxima_gravidez(m) -> float:
	var vezes := 0.0 if juntos(m) else 1.0
	return maxf(m.pronto_em + m.espera * vezes, m.par.pronto_em + m.par.espera * vezes)

func pronta_para_engravidar(m) -> bool:
	return m.mulher and m.gravida_ate < 0.0 and com_reprodutor(m) and agora() >= proxima_gravidez(m)

# Só comida e casal. Cama e casa não seguram ninguém: quem administra a falta delas é o jogador.
func engravidar() -> void:
	if v.celeiros.total() <= 0 or not v.deus.sabe("familias"):
		return
	var cabem: int = MAXIMO_DE_GENTE - v.rotinas.moradores.size() - gravidas()
	for m in v.rotinas.moradores:
		if cabem <= 0:
			return
		if not pronta_para_engravidar(m):
			continue
		m.gravida_ate = agora() + GRAVIDEZ
		m.pai_do_bebe = m.par.id
		vestir(m)
		v.rotinas.mostrar_pacote(m)
		cabem -= 1

func partos() -> void:
	for m in v.rotinas.moradores:
		if m.gravida_ate >= 0.0:
			vestir(m)
	for m in v.rotinas.moradores.filter(func(x): return x.gravida_ate >= 0.0 and agora() >= x.gravida_ate):
		# Na mão, no ar, com o Tutu ou no chão: espera a próxima conferência.
		if not v.oficios.disponivel(m) or m.estado in ["suspenso", "caido", "em_chamas"]:
			continue
		# Com cama sobrando na vila, espera um pouco alguém abrir lugar. Sem, nasce na hora.
		if m.casa != null and not abrir_cama(m.casa.get_parent()) and camas_livres() >= 0 and agora() < m.gravida_ate + PARTO_ESPERA:
			continue
		dar_a_luz(m)

func dar_a_luz(m) -> void:
	var pais: Array[int] = [m.id, m.pai_do_bebe]
	m.gravida_ate = -1.0
	m.pai_do_bebe = 0
	vestir(m)
	m.filhos += 1
	m.descontou = false
	esperar_por(m, v.animo.entre_filhos(descanso(m.filhos) + FORMAR, GRAVIDEZ))
	# Sem cama na vila, o bebê aparece na porta, não dentro da casa onde a mãe dorme.
	nascer(casa_do_bebe(m), pais, null, v.rotinas.frente_da_casa(m) if m.estado == "em_casa" else m.corpo.position)
	v.desejos.nasceu()

# A casa da mãe; cheia (casa demolida, vila lotada), a mais perto com cama e adulto; sem nenhuma, fica sem casa.
func casa_do_bebe(m) -> Node3D:
	var lares := censo()
	var dela: Node3D = m.casa.get_parent() if m.casa else null
	if dela != null and cabe(dela, lares[dela]):
		return dela
	return vaga_de_crianca(m.corpo.position, lares)

# Libera a cama guardada: o filho que cresceu, ou outro adulto que mora ali, vai pra onde couber.
func abrir_cama(predio: Node3D) -> bool:
	var lares := censo()
	var lar: Dictionary = lares[predio]
	if lar.adultos.size() + lar.criancas.size() < v.rotinas.vagas_de(predio):
		return true
	for m in de_saida(lar):
		var outro := outro_lar(m, lares, true)
		if outro != null:
			mudar(m, outro)
			return true
	return false

func minutos_ate_nascer(m) -> int:
	return maxi(1, ceili((m.gravida_ate - agora()) / 60.0))

# Continuação da dica do aldeão apontado.
func texto_do_par(m) -> String:
	if m.gravida_ate >= 0.0:
		return v.tr("PAR_GRAVIDA") % minutos_ate_nascer(m)
	if m.par != null:
		var texto: String = v.tr("PAR_COM")
		if com_reprodutor(m):
			var falta := proxima_gravidez(m) - agora()
			if falta > 0.0 and maxi(m.filhos, m.par.filhos) > 0 and m.par.gravida_ate < 0.0:
				texto += v.tr("PAR_DESCANSO") % ceili(falta / 60.0)
			if not juntos(m):
				texto += v.tr("PAR_SEPARADOS")
		return texto
	if m.oficio != "reprodutor":
		return ""
	return v.tr("PAR_LUTO") if m.luto_ate > agora() else v.tr("PAR_PROCURA")

# --- Criança secreta -------------------------------------------------------------------------------

# Há como nascer mais alguém: uma gravidez, ou um homem e uma mulher sem parentesco, já crescidos ou crescendo. Casa,
# comida e ofício o jogador resolve sozinho, então não contam.
func tem_saida() -> bool:
	return v.rotinas.moradores.any(func(m): return m.gravida_ate >= 0.0) or ha_casal_possivel(gente_jovem())

func ha_casal_possivel(gente: Array) -> bool:
	var homens := []
	var mulheres := []
	for m in gente:
		(mulheres if m.mulher else homens).append(m)
	for h in homens:
		for m in mulheres:
			if not parentes(h, m):
				return true
	return false

# O jogador nunca é informado: nada de aviso, recado, dica ou número diferente por causa dela.
func conferir_saida() -> void:
	if agora() < proxima_saida:
		return
	proxima_saida = agora() + ENTRE_CONFERENCIAS_DE_SAIDA
	if tem_saida():
		sem_saida_desde = -1.0
		return
	if sem_saida_desde < 0.0:
		sem_saida_desde = agora()
	if agora() - sem_saida_desde < ESPERA_SECRETA or agora() < proxima_secreta or v.celeiros.total() <= 0 or not v.deus.sabe("familias"):
		return
	if criar_secreta():
		proxima_secreta = agora() + ENTRE_SECRETAS
		sem_saida_desde = -1.0

func criar_secreta() -> bool:
	var gente := gente_jovem()
	var adultos_: Array = gente.filter(func(m): return not m.crianca and v.oficios.disponivel(m))
	# Sem nenhum adulto que não seja idoso, só os refugiados (velhice.gd).
	if adultos_.is_empty():
		return false
	adultos_.shuffle()
	var pais: Array[int] = []
	var menina = null
	var perto = adultos_[0]
	# Filha ou filho de alguém que tenha, na vila, um par possível para a criança fora da família dela.
	for m in adultos_:
		var par = gente.filter(func(x): return x != m and not parentes(x, m))
		if not par.is_empty():
			perto = m
			pais = [m.id]
			menina = not par.pick_random().mulher
			break
	if menina == null:
		# Todos da mesma família: a criança não é filha de ninguém dela. Com um adulto só na vila, a primeira é filha
		# dele e a próxima, sem parentesco, forma o casal com ela.
		var outros := gente.filter(func(x): return x != perto)
		if outros.is_empty():
			pais = [perto.id]
			menina = not perto.mulher
		else:
			menina = not outros.pick_random().mulher
	var lares := censo()
	var casa: Node3D = perto.casa.get_parent() if perto.casa else null
	if casa == null or not cabe(casa, lares[casa]):
		casa = vaga_de_crianca(perto.corpo.position, lares)
	return nascer(casa, pais, menina, perto.corpo.position) != null

# --- Aviso de crescimento --------------------------------------------------------------------------

# Há reprodutor, mas nenhum forma casal nem tem com quem: quem serve já está casado com outro. O jogador resolve dando
# o ofício a alguém de um casal.
func reprodutores_sem_par() -> bool:
	var fila: Array = v.rotinas.moradores.filter(func(m): return not m.crianca and (m.oficio == "reprodutor" or m.par != null))
	if fila.any(func(m): return com_reprodutor(m) or m.gravida_ate >= 0.0):
		return false
	return fila.all(func(m): return m.oficio != "reprodutor" or (m.luto_ate <= agora() and melhor_par(m) == null))

# 4F: todos os casais que têm filhos passam da idade em até 15 min. O jogador ainda tem tempo de dar o ofício a outros.
func casais_envelhecendo() -> bool:
	var casais: Array = v.rotinas.moradores.filter(func(m): return m.mulher and com_reprodutor(m))
	return not casais.is_empty() and casais.all(func(m): return minf(v.velhice.falta_pra_velhice(m), v.velhice.falta_pra_velhice(m.par)) < v.velhice.AVISO_ANTES)

# Falta casa? Só a Árvore dos Desejos conta isso ao jogador (Jean, 25 dez; desejos.gd). Sem um casal possível entre os
# adultos, não: a casinha que aparecesse com a criança secreta a denunciaria.
func falta_casa() -> bool:
	return not v.rotinas.sem_casa().is_empty() and not v.velhice.so_idosos() and ha_casal_possivel(quem_pode_ter_filhos())

func quem_pode_ter_filhos() -> Array:
	return v.rotinas.moradores.filter(func(m): return not m.crianca and not m.idoso)

# O que vai parar a vila, com a causa. Com a comida em zero, nada: o que falta é comida, e a árvore já pede. Sem um casal possível entre os adultos, nada é
# dito, pelo mesmo motivo. A linha "Sem casa" do painel continua contando todos.
func conferir_aviso() -> void:
	var nova := ""
	if v.velhice.so_idosos():
		nova = "SO_IDOSOS" if not v.rotinas.moradores.is_empty() else "VAZIA"
	elif not ha_casal_possivel(quem_pode_ter_filhos()):
		pass
	elif v.oficios.liberado() and v.oficios.conhecido("reprodutor") and v.deus.sabe("familias") and v.celeiros.total() > 0:
		var n: Dictionary = v.oficios.contar()
		var quantos: int = quem_pode_ter_filhos().size()
		if n.reprodutor == 0:
			nova = "REPRODUTOR"
		elif reprodutores_sem_par():
			nova = "PAR"
		elif casais_envelhecendo():
			nova = "CASAIS_JOVENS"
		elif n.reprodutor * ADULTOS_POR_REPRODUTOR < quantos and camas_livres() > 0 and v.rotinas.moradores.any(func(m): return not m.pais.is_empty()):
			nova = "DEVAGAR"
	if nova != causa:
		causa_desde = agora()
		causa = nova
	var ha := agora() - causa_desde
	if causa == "DEVAGAR":
		aviso = "NASCER_DEVAGAR" if ha >= AVISO_DEPOIS_DE and fposmod(ha - AVISO_DEPOIS_DE, AVISO_DEVAGAR_A_CADA) < AVISO_DEVAGAR_POR else ""
	elif causa in ["SO_IDOSOS", "VAZIA"]:
		aviso = "VILA_" + causa
	else:
		aviso = "NASCER_FALTA_" + causa if causa != "" and ha >= AVISO_DEPOIS_DE else ""

# --- Nascer e crescer ------------------------------------------------------------------------------

# O bebê nasce dentro da casa e fica um tempo nela. Casa vazia só recebe criança se um adulto se mudar junto. Sem casa,
# aparece ao lado da mãe e espera uma na praça. `pais`: números (vazio, sem parentesco). `menina`: null sorteia.
func nascer(casa: Node3D, pais: Array[int] = [], menina = null, onde := Vector3.INF):
	if casa != null and not abrir_com_adulto(casa, censo()):
		return null
	if menina == null:
		menina = randf() >= chance_de_menino()
	var m = v.rotinas.nascer(casa) if casa != null else v.rotinas.registrar(v.criar_aldeao(onde), null)
	definir(m, menina, 0.0)
	m.pais = pais.duplicate()
	v.rotinas.nasceu_alguem = true
	if casa == null:
		return m
	m.estado = "em_casa"
	m.sem_tarefa = true
	m.tempo = randf_range(20, 40)
	m.corpo.hide()
	return m

func crescer(m) -> void:
	m.crianca = false
	m.filho = m.casa != null
	definir(m, m.mulher, idade(m))

# A cada 5 s, em passos seguidos da simulação: numa vila grande, tudo no mesmo passo dava um engasgo.
func atualizar(dt: float) -> void:
	falta -= dt
	if falta <= 0:
		falta = ENTRE_CONFERENCIAS
		etapa = 0
	if etapa < ETAPAS.size():
		call(ETAPAS[etapa])
		etapa += 1

func conferir() -> void:
	for nome in ETAPAS:
		call(nome)

func conferir_criancas() -> void:
	var cresceram := []
	var criancas := 0
	volta += 1
	for m in v.rotinas.moradores:
		if not m.crianca:
			continue
		criancas += 1
		# Na mão, no ar, com o Tutu ou no chão: espera a próxima conferência.
		if not v.oficios.disponivel(m) or m.estado in ["suspenso", "caido", "em_chamas"]:
			continue
		if idade(m) >= INFANCIA:
			crescer(m)
			cresceram.append(m)
		elif (criancas + volta) % 6 == 0:
			# O tamanho muda devagar: cada uma é medida de novo a cada 30 s, em turmas.
			medir(m)
	if not cresceram.is_empty():
		if cresceram.size() == 1:
			avisar(v.tr("CRESCEU_F" if cresceram[0].mulher else "CRESCEU"))
		else:
			avisar(v.tr("CRESCERAM") % cresceram.size())
	partos()

func conferir_creches() -> void:
	v.creches.conferir()

func conferir_velhice() -> void:
	v.velhice.conferir()

# Um recado por vez no canto da cidade; o seguinte espera o de antes sair.
func avisar(texto: String) -> void:
	if recados.is_empty() and (recado.is_empty() or v.tempo >= recado_ate):
		mostrar(texto)
	elif recados.size() < RECADOS_NA_FILA:
		recados.append(texto)

func mostrar(texto: String) -> void:
	recado = texto
	recado_ate = v.tempo + RECADO_POR

func conferir_casais() -> void:
	procurar_pares()
	engravidar()
	conferir_saida()
	conferir_aviso()

func conferir_moradia() -> void:
	if v.rotinas.moradores.any(func(m): return m.crianca) and amparar():
		return
	if not v.rotinas.noite:
		mudar_alguem()

# --- Moradia ---------------------------------------------------------------------------------------

# Casa pronta -> {adultos, criancas, gravidas, casal}, as vazias também. `gravidas`: camas guardadas. `casal`: um par com
# reprodutor mora junto nela.
func censo() -> Dictionary:
	var lares := {}
	for predio in v.construcao.casas_em_ordem():
		lares[predio] = {adultos = [], criancas = [], gravidas = 0, casal = false}
	for m in v.rotinas.moradores:
		if not m.casa:
			continue
		var lar = lares.get(m.casa.get_parent())
		if lar == null:
			continue
		if m.crianca:
			lar.criancas.append(m)
		else:
			lar.adultos.append(m)
			lar.gravidas += int(m.gravida_ate >= 0.0)
			if m.par != null and m.par.casa == m.casa and com_reprodutor(m):
				lar.casal = true
	return lares

func cabe(predio: Node3D, lar: Dictionary, quantos := 1) -> bool:
	return lar.adultos.size() + lar.criancas.size() + lar.gravidas + quantos <= v.rotinas.vagas_de(predio)

# Sair desta casa não separa um casal nem deixa um filho, ou uma criança sem outro adulto.
func pode_sair(m, lar: Dictionary) -> bool:
	return not juntos(m) and m.gravida_ate < 0.0 and (lar.criancas.is_empty() or (lar.adultos.size() > 1 and not tem_filho_em(m, lar)))

# Quem sai pra dar cama ao casal, os filhos que cresceram primeiro. Saindo pela porta, espera a próxima: a volta dele
# ainda é pela porta antiga.
func de_saida(lar: Dictionary) -> Array:
	var fila: Array = lar.adultos.filter(func(m): return pode_sair(m, lar) and v.oficios.disponivel(m) and m.estado != "sair")
	return fila.filter(func(m): return m.filho) + fila.filter(func(m): return not m.filho)

# Onde uma criança pode morar: com os pais, se couber; a casa mais perto com vaga e um adulto, de preferência sem casal
# (a cama dele é pro próximo filho); senão uma vazia pra onde alguém possa ir junto.
func vaga_de_crianca(perto: Vector3, lares: Dictionary, crianca = null) -> Node3D:
	var melhor: Node3D
	var menor := INF
	var vazia: Node3D
	var menor_vazia := INF
	for predio in lares:
		var lar: Dictionary = lares[predio]
		# Sem adulto lá, são duas camas: a dela e a de quem vai junto.
		if not cabe(predio, lar, 1 + int(lar.adultos.is_empty())):
			continue
		var d: float = predio.global_position.distance_to(perto)
		if lar.adultos.is_empty():
			if d < menor_vazia:
				menor_vazia = d
				vazia = predio
			continue
		if crianca != null and lar.adultos.any(func(m): return m.id in crianca.pais):
			d -= 10000.0
		elif lar.casal:
			d += 10000.0
		if d < menor:
			menor = d
			melhor = predio
	if melhor != null or vazia == null:
		return melhor
	return vazia if quem_se_muda(vazia, lares) != null else null

# Um adulto que pode ir para outra casa: primeiro o filho que cresceu, depois quem sobra numa casa de três adultos,
# depois quem divide a casa com alguém. Se todo adulto com casa mora com o par, um dos dois vai, pra criança não ficar
# na rua com cama sobrando: de preferência de um casal sem reprodutor. O casal com reprodutor se junta
# de novo quando der (juntar).
func quem_se_muda(para: Node3D, lares: Dictionary):
	var melhor = null
	var menor := INF
	for predio in lares:
		var lar: Dictionary = lares[predio]
		if predio == para or lar.adultos.size() < 2:
			continue
		for m in lar.adultos:
			if m.estado == "sair" or m.gravida_ate >= 0.0 or not (pode_sair(m, lar) or juntos(m)):
				continue
			var d: float = predio.global_position.distance_to(para.global_position)
			if juntos(m):
				d += 10000.0 + (10000.0 if com_reprodutor(m) else 0.0)
			d += (0.0 if m.filho else 1000.0) + (0.0 if lar.adultos.size() > 2 else 2000.0)
			if d < menor:
				menor = d
				melhor = m
	return melhor

func mudar(m, predio: Node3D) -> void:
	# Dormindo ou entrando na casa antiga: sai pela porta dela e segue pra nova, sem ficar parado ali.
	var de_dentro: bool = m.casa != null and m.estado in ["em_casa", "entrar"]
	var ocioso: bool = m.sem_tarefa
	if de_dentro:
		v.rotinas.tirar_de_casa(m)
	v.rotinas.dar_casa(m, predio)
	# Dormindo fora, o sono continua onde está.
	if de_dentro and m.estado == "espera" and v.rotinas.voltar(m):
		m.sem_tarefa = ocioso

# Garante um adulto na casa que vai receber `chegando` crianças, com cama pra todos.
func abrir_com_adulto(predio: Node3D, lares: Dictionary, chegando := 1) -> bool:
	if not lares.has(predio) or not cabe(predio, lares[predio], chegando + int(lares[predio].adultos.is_empty())):
		return false
	if lares[predio].adultos.is_empty():
		var quem = quem_se_muda(predio, lares)
		if quem == null:
			return false
		mudar(quem, predio)
	return true

# Criança sozinha (o adulto da casa caiu no mar): um adulto vai pra lá ou ela vai pra casa de alguém. Com as casas
# cheias, ela espera.
func amparar() -> bool:
	var lares := censo()
	for predio in lares:
		var lar: Dictionary = lares[predio]
		if lar.criancas.is_empty() or not lar.adultos.is_empty():
			continue
		var mudou := abrir_com_adulto(predio, lares, 0)
		if not mudou:
			for m in lar.criancas:
				var outra := vaga_de_crianca(predio.global_position, censo(), m)
				if outra != null and abrir_com_adulto(outra, censo()):
					mudar(m, outra)
					mudou = true
		if mudou:
			return true
	return false

# Dois casais com filhos na mesma casa: as 5 camas não dão pros filhos dos dois. Um deles, com os filhos que moram ali, vai
# pra uma casa sem casal; se faltar cama lá, os avulsos de lá vêm pro lugar deles.
func dividir_casais(lares: Dictionary) -> bool:
	var sem_casal := {}
	var apertadas := []
	for predio in lares:
		if not lares[predio].casal:
			sem_casal[predio] = lares[predio]
		elif lares[predio].adultos.size() >= 4:
			apertadas.append(predio)
	if sem_casal.is_empty():
		return false
	for k in mini(TENTATIVAS, apertadas.size()):
		var predio: Node3D = apertadas[(volta + k) % apertadas.size()]
		var lar: Dictionary = lares[predio]
		var maes: Array = lar.adultos.filter(func(m): return m.mulher and juntos(m) and com_reprodutor(m))
		if maes.size() < 2:
			continue
		var filhos := func(mae) -> Array: return lar.criancas.filter(func(c): return mae.id in c.pais or mae.par.id in c.pais)
		maes.sort_custom(func(a, b): return filhos.call(a).size() < filhos.call(b).size())
		for mae in maes:
			var familia: Array = [mae, mae.par] + filhos.call(mae)
			if not familia.all(func(m): return v.oficios.disponivel(m) and m.estado != "sair"):
				continue
			var para: Node3D
			var saem := []
			var menor := INF
			var levam: int = familia.size() + int(mae.gravida_ate >= 0.0)
			# Quantos podem vir pra cá quando eles saírem: a cama guardada do bebê vai com a mãe, e quem fica guarda as suas.
			var voltam: int = v.rotinas.vagas_de(predio) - (lar.adultos.size() + lar.criancas.size() + lar.gravidas - levam)
			for outro in sem_casal:
				var la: Dictionary = sem_casal[outro]
				var faltam: int = maxi(0, levam + la.adultos.size() + la.criancas.size() + la.gravidas - v.rotinas.vagas_de(outro))
				var d: float = faltam * 1000.0 + outro.global_position.distance_to(predio.global_position)
				if d >= menor or faltam > maxi(0, voltam):
					continue
				var avulsos := de_saida(la).filter(func(m): return m.par == null) if faltam > 0 else []
				if avulsos.size() >= faltam:
					menor = d
					para = outro
					saem = avulsos.slice(0, faltam)
			if para != null:
				for m in saem:
					mudar(m, predio)
				for m in familia:
					mudar(m, para)
				return true
	return false

# De dia, uma mudança por conferência: o casal se junta, dois casais com filhos na mesma casa se separam, a criança volta
# pra casa dos pais (cheia, troca de lugar com um adulto avulso de lá), quem ocupa a cama do casal sai, e o filho que
# cresceu, ou quem sobra numa casa com três adultos, vai pra junto de alguém sozinho ou pra uma vazia.
func mudar_alguem() -> bool:
	var separados := []
	var longe_dos_pais := []
	for m in v.rotinas.moradores:
		if m.par != null:
			if m.mulher and not juntos(m) and com_reprodutor(m):
				separados.append(m)
		elif m.crianca and not m.pais.is_empty():
			longe_dos_pais.append(m)
	for k in mini(TENTATIVAS, separados.size()):
		if juntar(separados[(volta + k) % separados.size()]):
			return true
	var lares := censo()
	if dividir_casais(lares):
		return true
	var mora := {}
	for predio in lares:
		for m in lares[predio].adultos:
			mora[m.id] = predio
	for c in longe_dos_pais:
		var com_eles: Array = c.pais.map(func(p): return mora.get(p)).filter(func(predio): return predio != null)
		if com_eles.is_empty() or c.estado == "sair" or not v.oficios.disponivel(c) or (c.casa != null and c.casa.get_parent() in com_eles):
			continue
		for predio in com_eles:
			if cabe(predio, lares[predio]):
				mudar(c, predio)
				return true
		# Cheia: quem mora lá sem par nem filho troca de casa com ela. Ninguém perde a cama.
		if c.casa == null:
			continue
		for predio in com_eles:
			for m in de_saida(lares[predio]):
				if m.par == null:
					var dela: Node3D = c.casa.get_parent()
					mudar(c, predio)
					mudar(m, dela)
					return true
	# Só procura quem sai se há pra onde: a vila cheia não paga a busca.
	var abertas := {}
	var quase_vazias := {}
	for predio in lares:
		var lar: Dictionary = lares[predio]
		if not lar.casal and cabe(predio, lar):
			abertas[predio] = lar
			if lar.adultos.size() < 2:
				quase_vazias[predio] = lar
	if abertas.is_empty():
		return false
	for predio in lares:
		var lar: Dictionary = lares[predio]
		if lar.casal and not cabe(predio, lar) or lar.adultos.size() + lar.criancas.size() > v.rotinas.vagas_de(predio):
			for m in de_saida(lar):
				var outro := outro_lar(m, abertas, false)
				if outro != null:
					mudar(m, outro)
					return true
	if quase_vazias.is_empty():
		return false
	for so_filhos in [true, false]:
		for predio in lares:
			var lar: Dictionary = lares[predio]
			if lar.adultos.size() < (2 if so_filhos else 3):
				continue
			for m in de_saida(lar):
				if m.filho != so_filhos or m.par != null:
					continue
				var outro := outro_lar(m, quase_vazias, false)
				if outro != null:
					mudar(m, outro)
					return true
	return false

# Para onde este adulto pode ir: com alguém sozinho do outro sexo, uma casa vazia, uma com vaga; só no aperto, a de
# outro casal.
func outro_lar(m, lares: Dictionary, no_aperto: bool) -> Node3D:
	var aqui: Node3D = m.casa.get_parent() if m.casa else null
	var melhor: Node3D
	var menor := INF
	for predio in lares:
		var lar: Dictionary = lares[predio]
		if predio == aqui or not cabe(predio, lar) or (lar.casal and not no_aperto):
			continue
		var d: float = predio.global_position.distance_to(m.corpo.position)
		if lar.casal:
			d += 30000.0
		elif lar.adultos.is_empty():
			d += 10000.0
		elif lar.adultos.size() > 1 or lar.adultos[0].mulher == m.mulher or lar.adultos[0].par != null:
			d += 20000.0
		if d < menor:
			menor = d
			melhor = predio
	return melhor

# Os dois na mesma casa, a que tiver mais lugar (a cama do bebê), de preferência sem outro casal e a de um deles. Se
# nenhuma comporta os dois, um troca de lugar com quem mora com o outro.
func juntar(a) -> bool:
	var b = a.par
	if not [a, b].all(func(m): return v.oficios.disponivel(m) and m.estado != "sair"):
		return false
	var lares := censo()
	var lar_de := func(m): return lares.get(m.casa.get_parent()) if m.casa else null
	var solto := func(m): return lar_de.call(m) == null or lar_de.call(m).criancas.is_empty() or (lar_de.call(m).adultos.size() > 1 and not tem_filho_em(m, lar_de.call(m)))
	# Único adulto da casa: só se muda levando junto todas as crianças de lá.
	var leva := func(m): return [] if solto.call(m) or lar_de.call(m).adultos.size() > 1 else lar_de.call(m).criancas
	var pode_ir := func(m): return solto.call(m) or (lar_de.call(m).adultos.size() == 1 and lar_de.call(m).criancas.all(func(c): return v.oficios.disponivel(c) and c.estado != "sair"))
	var camas := 2 + int(a.gravida_ate >= 0.0) + int(b.gravida_ate >= 0.0)
	var melhor: Node3D
	var menor := INF
	for predio in lares:
		var lar: Dictionary = lares[predio]
		var aqui := [a, b].filter(func(m): return m in lar.adultos)
		var outros: int = lar.adultos.size() + lar.criancas.size() + lar.gravidas
		for m in aqui:
			outros -= 1 + int(m.gravida_ate >= 0.0)
		for m in [a, b]:
			if m not in aqui:
				outros += leva.call(m).size()
		if outros + camas > v.rotinas.vagas_de(predio) or not [a, b].all(func(m): return m in aqui or pode_ir.call(m)):
			continue
		var d: float = outros * 1000.0 - aqui.size() * 500.0 + (10000.0 if lar.casal else 0.0) + predio.global_position.distance_to(a.corpo.position)
		if d < menor:
			menor = d
			melhor = predio
	if melhor != null:
		for m in [a, b]:
			if m not in lares[melhor].adultos:
				for c in leva.call(m):
					mudar(c, melhor)
				mudar(m, melhor)
		return true
	for dupla in [[a, b], [b, a]]:
		var fica = dupla[0]
		var vem = dupla[1]
		if fica.casa == null or vem.casa == null or vem.gravida_ate >= 0.0 or not solto.call(vem):
			continue
		var de: Node3D = vem.casa.get_parent()
		var para: Node3D = fica.casa.get_parent()
		for m in de_saida(lares[para]):
			if m != fica and m.par == null:
				mudar(m, de)
				mudar(vem, para)
				return true
	return false

# --- Save ------------------------------------------------------------------------------------------

func dados() -> Dictionary:
	return {proximo = proximo, sem_saida = agora() - sem_saida_desde if sem_saida_desde >= 0.0 else -1.0,
		secreta = maxf(0.0, proxima_secreta - agora()), saida = maxf(0.0, proxima_saida - agora())}

func dados_de(m) -> Dictionary:
	var d := {id = m.id}
	if not m.pais.is_empty():
		d.pais = Array(m.pais)
	if m.par != null:
		d.par = m.par.id
	if m.gravida_ate >= 0.0:
		d.gravidez = {falta = m.gravida_ate - agora(), pai = m.pai_do_bebe}
	if m.pronto_em + m.espera > agora():
		# Já negativo: morando juntos podiam; separados, o dobro ainda conta.
		d.pronto = m.pronto_em - agora()
		d.espera = m.espera
	if m.mulher:
		d.filhos = m.filhos
	if m.luto_ate > agora():
		d.luto = m.luto_ate - agora()
	if m.da_mao_ate > agora():
		# A soma e a volta arredondam: sem o teto, passava de um dia por um fio e o save era recusado.
		d.da_mao = minf(m.da_mao_ate - agora(), v.oficios.automatico.DA_MAO)
	return d

func restaurar_pessoa(m, d: Dictionary) -> void:
	if not d.has("id"):
		return
	m.id = d.id
	m.pais.assign(d.get("pais", []))
	if d.has("gravidez") and m.mulher and not m.crianca:
		m.gravida_ate = agora() + d.gravidez.falta
		m.pai_do_bebe = d.gravidez.pai
		vestir(m)
	m.pronto_em = agora() + d.get("pronto", 0.0)
	m.espera = d.get("espera", d.get("pronto", 0.0))
	m.filhos = d.get("filhos", 0)
	m.luto_ate = agora() + d.luto if d.has("luto") else -1.0
	m.da_mao_ate = agora() + d.get("da_mao", 0.0)

# Depois de todas as pessoas. O par só vale se os dois se apontam e ainda podem ser um casal.
func carregar(d: Dictionary, pessoas: Array) -> void:
	var por_id := {}
	proximo = d.get("proximo", 1)
	for m in v.rotinas.moradores:
		por_id[m.id] = m
		proximo = maxi(proximo, m.id + 1)
	for i in pessoas.size():
		var m = v.rotinas.moradores[i]
		var outro = por_id.get(pessoas[i].get("par", 0))
		if outro == null or m.crianca or outro.crianca or m.mulher == outro.mulher or parentes(m, outro):
			continue
		if pessoas[v.rotinas.moradores.find(outro)].get("par", 0) == m.id:
			m.par = outro
	sem_saida_desde = agora() - d.sem_saida if d.get("sem_saida", -1.0) >= 0.0 else -1.0
	proxima_secreta = agora() + d.get("secreta", 0.0)
	proxima_saida = agora() + d.get("saida", 0.0)
