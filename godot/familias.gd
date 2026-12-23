extends RefCounted

# Fase 4 · Rodada 4B (desenho aprovado pelo Jean em 23 dez, ideia 22): idade, sexo e quem mora onde.
# Cada morador guarda a data em que nasceu, no tempo da simulação (ciclo.simulado, que só anda pra frente): a
# idade é uma conta, não um contador. A criança come, ocupa vaga e conta pra cidade, mas não trabalha; em 10 min
# vira adulto livre. Casa nova fica vazia até alguém se mudar.
# Provisório até a 4C (casais, reprodutor e gravidez): nasce um a cada 30 a 45 s de uma casa com um homem e uma
# mulher adultos (rotinas.casa_para_nascer), e criança nunca mora sem um adulto.

const INFANCIA := 600.0
# Tamanho do recém-nascido e de quem está quase adulto; o último pulo é virar adulto.
const TAMANHO_BEBE := 0.5
const TAMANHO_JOVEM := 0.82
# Fundadores e adultos sem idade guardada: até 60 min de vida adulta, espalhados.
const ADULTO_ATE := 3600.0
const MENINO_ENTRE := Vector2(0.35, 0.65)
const ENTRE_CONFERENCIAS := 5.0
const RECADO_POR := 6.0

var v: Node3D
var falta := ENTRE_CONFERENCIAS
var volta := 0
var recado := ""
var recado_ate := 0.0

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
	v.Aparencia.vestir_corpo(m.corpo, mulher, m.crianca)
	v.caixas[m.corpo] = v.CAIXA_CRIANCA if m.crianca else v.CAIXA_ALDEAO
	medir(m)

func medir(m) -> void:
	m.tamanho = lerpf(TAMANHO_BEBE, TAMANHO_JOVEM, clampf(idade(m) / INFANCIA, 0.0, 1.0)) if m.crianca else 1.0
	m.corpo.scale = m.corpo.get_meta("adulto", m.corpo.scale) * m.tamanho

static func anos_de_adulto(i: int) -> float:
	return INFANCIA + fposmod(i * 0.618034, 1.0) * ADULTO_ATE

# Partida nova e save de antes da 4B: metade homens, metade mulheres, alternando dentro de cada casa para as casas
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
	var n := {homens = 0, mulheres = 0, criancas = 0}
	for m in v.rotinas.moradores:
		if m.mulher:
			n.mulheres += 1
		else:
			n.homens += 1
		if m.crianca:
			n.criancas += 1
	return n

# Só os adultos: o mural mostra homens, mulheres e crianças à parte.
func adultos() -> Dictionary:
	var n := {homens = 0, mulheres = 0}
	for m in v.rotinas.moradores:
		if not m.crianca:
			n["mulheres" if m.mulher else "homens"] += 1
	return n

# Compensa a diferença: a chance de menino acompanha a parte de mulheres na vila, entre 35 e 65%.
func chance_de_menino() -> float:
	var n := contar()
	var todos: int = n.homens + n.mulheres
	return clampf(float(n.mulheres) / todos, MENINO_ENTRE.x, MENINO_ENTRE.y) if todos > 0 else 0.5

# --- Nascer e crescer ------------------------------------------------------------------------------

# O bebê nasce dentro da casa e fica um tempo nela. Casa vazia só recebe criança se um adulto se mudar junto.
func nascer(casa: Node3D):
	if not abrir_com_adulto(casa, censo()):
		return null
	var menina := randf() >= chance_de_menino()
	var m = v.rotinas.nascer(casa)
	definir(m, menina, 0.0)
	m.estado = "em_casa"
	m.sem_tarefa = true
	m.tempo = randf_range(20, 40)
	m.corpo.hide()
	return m

func crescer(m) -> void:
	m.crianca = false
	m.filho = m.casa != null
	definir(m, m.mulher, idade(m))

func atualizar(dt: float) -> void:
	falta -= dt
	if falta > 0:
		return
	falta = ENTRE_CONFERENCIAS
	conferir()

func conferir() -> void:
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
			recado = v.tr("CRESCEU_F" if cresceram[0].mulher else "CRESCEU")
		else:
			recado = v.tr("CRESCERAM") % cresceram.size()
		recado_ate = v.tempo + RECADO_POR
	if criancas > 0 and amparar():
		return
	if not v.rotinas.noite:
		mudar_adulto()

# --- Moradia ---------------------------------------------------------------------------------------

# Casa pronta -> {adultos, criancas, homens, mulheres}, as vazias também. Os dois números são de quem pode formar
# casal: o filho que ainda mora com os pais não entra.
func censo() -> Dictionary:
	var lares := {}
	for predio in v.construcao.casas_em_ordem():
		lares[predio] = {adultos = [], criancas = [], homens = 0, mulheres = 0}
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
			if not m.filho:
				lar["mulheres" if m.mulher else "homens"] += 1
	return lares

func cabe(predio: Node3D, lar: Dictionary) -> bool:
	return lar.adultos.size() + lar.criancas.size() < v.rotinas.vagas_de(predio)

func tem_casal(lar: Dictionary) -> bool:
	return lar.mulheres > 0 and lar.homens > 0

# A casa tem casal e deixa de ter se esta pessoa sair.
func desfaz_casal(lar: Dictionary, m) -> bool:
	return tem_casal(lar) and not m.filho and lar["mulheres" if m.mulher else "homens"] == 1

# Onde uma criança pode morar: a casa mais perto com vaga e um adulto; senão uma vazia pra onde alguém possa ir junto.
func vaga_de_crianca(perto: Vector3, lares: Dictionary) -> Node3D:
	var melhor: Node3D
	var menor := INF
	var vazia: Node3D
	var menor_vazia := INF
	for predio in lares:
		if not cabe(predio, lares[predio]):
			continue
		var d: float = predio.global_position.distance_squared_to(perto)
		if lares[predio].adultos.is_empty():
			if d < menor_vazia:
				menor_vazia = d
				vazia = predio
		elif d < menor:
			menor = d
			melhor = predio
	if melhor != null or vazia == null:
		return melhor
	return vazia if quem_se_muda(vazia, lares) != null else null

# Um adulto que pode ir para outra casa sem deixar criança sozinha nem desfazer o último casal da vila: primeiro o
# filho que cresceu, depois quem sobra numa casa de três adultos, depois quem mora com alguém do mesmo sexo.
func quem_se_muda(para: Node3D, lares: Dictionary):
	var casais := 0
	for predio in lares:
		casais += int(tem_casal(lares[predio]))
	var melhor = null
	var menor := INF
	for predio in lares:
		var lar: Dictionary = lares[predio]
		if predio == para or lar.adultos.size() < 2:
			continue
		for m in lar.adultos:
			if m.estado == "sair":
				continue
			var desfaz := desfaz_casal(lar, m)
			if desfaz and casais <= 1:
				continue
			var d: float = predio.global_position.distance_to(para.global_position)
			d += (0.0 if m.filho else 1000.0) + (0.0 if lar.adultos.size() > 2 else 2000.0) + (4000.0 if desfaz else 0.0)
			if d < menor:
				menor = d
				melhor = m
	return melhor

func mudar(m, predio: Node3D) -> void:
	# Dormindo ou entrando na casa antiga: sai pela porta dela antes.
	if m.casa and m.estado in ["em_casa", "entrar"]:
		v.rotinas.tirar_de_casa(m)
	v.rotinas.dar_casa(m, predio)

# Garante um adulto na casa que vai receber uma criança.
func abrir_com_adulto(predio: Node3D, lares: Dictionary) -> bool:
	if not lares.has(predio) or not cabe(predio, lares[predio]):
		return false
	if lares[predio].adultos.is_empty():
		var quem = quem_se_muda(predio, lares)
		if quem == null:
			return false
		mudar(quem, predio)
	return true

# Criança sozinha (o adulto da casa caiu no mar): um adulto vai pra lá ou ela vai pra casa de alguém. Com as casas
# cheias e só um casal sobrando na vila, ela espera (o casal fica junto pra continuar nascendo gente).
func amparar() -> bool:
	var lares := censo()
	for predio in lares:
		var lar: Dictionary = lares[predio]
		if lar.criancas.is_empty() or not lar.adultos.is_empty():
			continue
		if not abrir_com_adulto(predio, lares):
			for m in lar.criancas:
				var outra := vaga_de_crianca(predio.global_position, censo())
				if outra != null and abrir_com_adulto(outra, censo()):
					mudar(m, outra)
		return true
	return false

# De dia, uma mudança por conferência: o filho que cresceu, ou quem sobra numa casa com três adultos, vai para junto
# de um adulto sozinho do outro sexo ou para uma casa vazia. Casal que mora separado entra na 4C.
func mudar_adulto() -> void:
	var lares := censo()
	var sozinhos := []
	var vazias := []
	var filhos := []
	var sobrando := []
	var casais := 0
	for predio in lares:
		var lar: Dictionary = lares[predio]
		var n: int = lar.adultos.size()
		casais += int(tem_casal(lar))
		if n < 2:
			if cabe(predio, lar):
				(sozinhos if n == 1 else vazias).append(predio)
			continue
		for m in lar.adultos:
			if m.filho:
				filhos.append(m)
			elif n >= 3 and not desfaz_casal(lar, m):
				sobrando.append(m)
	if sozinhos.is_empty() and vazias.is_empty():
		return
	# Vila sem nenhum casal: quem mora sozinho, sem criança, também se junta a alguém. Senão ela nunca mais cresceria.
	if casais == 0:
		for predio in sozinhos:
			if lares[predio].criancas.is_empty():
				sobrando.append(lares[predio].adultos[0])
		vazias.clear()
	for m in filhos + sobrando:
		# Saindo pela porta, espera a próxima: a volta dele ainda é pela porta antiga.
		if not v.oficios.disponivel(m) or m.estado == "sair":
			continue
		for predio in sozinhos:
			if lares[predio].adultos[0].mulher != m.mulher:
				mudar(m, predio)
				return
		if not vazias.is_empty():
			mudar(m, vazias[0])
			return
