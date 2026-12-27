extends RefCounted

# Fase 3 · Rodada 3C (plano aprovado pelo Jean em 22 dez): campo de trigo.
# Cada campo cresce sozinho em três estágios, com um relógio só dele: broto (3 min), verde (3 min) e
# dourado (pronto, espera a colheita). Cresce de dia e de noite, no tempo da simulação (parado em pausa,
# mais rápido em 2× e 3×). Cada milagre de chuva completa o estágio em que ele está (4B.1). O campo pronto já
# nasce semeado (a obra faz o preparo). O consumo da comida (3E) fica em celeiros.gd.
#
# Rodada 3D: o campo chama aldeões livres, como as obras (convocar). O dourado é ceifado (o corte abre
# faixas de restolho e vira feixes na borda do campo), quem ceifa leva os feixes até a porta do celeiro
# (celeiros.gd) e depois a terra é preparada e semeada de novo. De noite ninguém trabalha, mas quem já
# está levando trigo termina a entrega. Sem celeiro com espaço, os feixes esperam no campo, sem perda.
#
# Partida nova sem campos (Jean, 22 dez à noite; os fixos voltam na futura ilha introdutória). Os campos
# são prédios do catálogo ("Campo", aba Vegetação): obra de 2 madeiras, salvam pela obra e saem com o
# martelo. Saves da 3C com os três campos do mapa os ganham como campos normais (converter_do_mapa).
#
# O campo não bloqueia a passagem (aldeões, Tutu, árvores e pedras passam por cima, como antes) e não é
# sólido para a física. Ele só impede casas, estradas e árvores novas em cima (construcao.livre).
# As plantas de cada campo são uma MultiMesh só, trocando de malha por estágio.

const Catalogo = preload("res://catalogo.gd")
const Ciclo = preload("res://ciclo.gd")
const Oficios = preload("res://oficios.gd")
const TIPO := "Campo"
# PREPARO: ceifado, só restolho, esperando preparo e semeadura.
enum {BROTO, VERDE, DOURADO, PREPARO}
const NOME_DO_ESTAGIO := ["CAMPO_BROTO", "CAMPO_VERDE", "CAMPO_DOURADO", "CAMPO_RESTOLHO"]
# Segundos de simulação em cada estágio antes do próximo (ideia 18). Dourado espera a colheita.
const DURACAO := [180.0, 180.0]
# Trigo da Fase 4 (GPTÉCO e Jean, 25 dez): 0,40 de comida por m² por safra e quatro vagas num campo de 86 m² (uma
# por 21 m², mínimo 1, máximo 5; eram três, a quarta dá lugar a quem sobrava na vila grande). Meta: 40 moradores com 4 campos e 8 agricultores, com uns 5% de sobra. Preparo e colheita
# levam 2,7 s de trabalho por m² cada (270 s por 100 m²); cada morador come 0,25 por minuto.
const COMIDA_POR_M2 := 0.40
const M2_POR_VAGA := 21.0
const MAX_VAGAS := 5
# A equipe de cada campo. Da vaga seguinte em diante é folga: só ocupa depois que todo campo com serviço tem a dele.
const EQUIPE := 2
const TRABALHO_POR_M2 := 2.7
const CONSUMO_POR_MINUTO := 0.25
# Safras por dia de 20 min com dois agricultores por campo (medido em 25 dez, 6 sementes: 1,47 a 1,55): a noite para a
# colheita e o plantio. O campo de 86 m² sustenta uns 10,5 moradores; com quatro agricultores, uns 14.
const SAFRAS_POR_DIA := 1.5
# Colheita com a mão (colheita_mao.gd): segundos de um campo inteiro e quanto cabe na mão, uma safra de 86 m².
const COM_A_MAO := 15.0
const SAFRA_NA_MAO := 35
# Comida que um aldeão leva por viagem: um campo de 86 m² (35 por safra) sai em três. Um feixe vale 3.
const CARGA := 12
const POR_FEIXE := 3
# Quantos moradores um agricultor alimenta quando sobra campo, medido com a noite (4 dias, 25 dez): 2 seguram uns 18,
# 4 uns 30, 8 em 6 campos uns 58. Fica em 6 por causa de campo longe, cansaço e idade.
const POR_AGRICULTOR := 6
# Crise (comida em zero): os livres trazem no máximo isto de trigo maduro, uma vez por crise.
const SOCORRO := 4
# Campo pedindo gente há tanto tempo, de dia e sem ninguém nele, vira aviso.
const ESPERA_DE_GENTE := 40.0
# Sem caminho do campo até um celeiro: espera isto antes de procurar de novo.
const ESPERA_SEM_SAIDA := 8.0
# Chuva: vale para o campo que tem algum pedaço a até 10 m do centro dela (o alcance do apagar fogo).
const ALCANCE_DA_CHUVA := 10.0
# Depois da chuva o trigo sobe à vista, em segundos de simulação, da altura do estágio antigo até a do novo.
const CRESCE_EM := 1.6
const ALTURA_DO_TUFO := [0.2, 0.55, 0.95]
# Campos do mapa no plano da cidade (u, v), só pra converter saves da 3C (converter_do_mapa). Antes da 3C
# eram só enfeite; desde 22 dez à noite a partida nova não tem campo nenhum.
const DO_MAPA := [Vector2(-44, -17), Vector2(44, 17), Vector2(-15, 25)]

class Campo:
	var no: Node3D
	var centro: Vector2
	var giro: float
	var meia: Vector2
	var estagio := BROTO
	var tempo := 0.0
	var plantas: MultiMeshInstance3D
	# 4B.1: onde fica cada planta, e o crescimento da chuva em andamento (0 a 1, a partir de qual altura).
	var poses: Array[Transform3D] = []
	var crescido := 1.0
	var altura_antes := 1.0
	# 3D: segundos de trabalho já feitos na colheita ou no preparo, a comida já ceifada nesta colheita
	# (sai da conta do trabalho) e a que está em feixes no campo, esperando transporte.
	var trabalho := 0.0
	var ceifado := 0
	var feixes := 0
	var sem_saida := 0.0
	# Há caminho da praça até o campo? Conferido de tempos em tempos, quando ele precisa de gente.
	var alcancavel := true
	var conferido_em := -INF
	# 4A: há quanto tempo precisa de alguém e não tem ninguém (só conta de dia).
	var sem_gente := 0.0
	var sem_resposta := 0.0
	var restolho: MultiMeshInstance3D
	var montes: MultiMeshInstance3D
	# Altura do chão no espaço do campo (x, z -> y). As plantas (e a terra dos campos do mapa) são
	# montadas no primeiro passo da simulação, quando o chão já responde ao raio.
	var relevo: Callable

	# Ponto do mundo (x, z) no espaço do campo (eixos do lote).
	func local(p: Vector2) -> Vector2:
		return (p - centro).rotated(giro)

	func contem(p: Vector2, margem := 0.0) -> bool:
		var q := local(p).abs()
		return q.x < meia.x + margem and q.y < meia.y + margem

	# Distância do ponto até o retângulo do campo (zero dentro).
	func distancia(p: Vector2) -> float:
		var q := local(p).abs() - meia
		return Vector2(maxf(q.x, 0), maxf(q.y, 0)).length()

	func area() -> float:
		return 4.0 * meia.x * meia.y

var v: Node3D
var lista: Array[Campo] = []
# Campos em obra (modelo da obra -> Campo, sem plantas; a chave é o nó, porque o dicionário da obra
# muda a cada passo). Ocupam o chão como os prontos: casa, estrada e árvore não
# entram, outro campo pode encostar, e não bloqueiam a passagem nem entram nos fixos.
var em_obra := {}
# Encaixe do molde: a menos disso da borda de outro campo, o molde gruda nela, alinhado.
const ENCAIXE := 1.5
var espera := preload("res://espera_de_dica.gd").new()
static var malhas := []

func _init(vila: Node3D) -> void:
	v = vila

# --- Contas ---------------------------------------------------------------------------------------

static func vagas(area: float) -> int:
	return clampi(floori(area / M2_POR_VAGA), 1, MAX_VAGAS)

static func comida_da_safra(area: float) -> int:
	return roundi(area * COMIDA_POR_M2)

# Quantos moradores ele sustenta com dois agricultores, dia e noite. Arredonda pra baixo: o painel não promete a mais.
static func alimenta(area: float) -> int:
	return floori(comida_da_safra(area) * SAFRAS_POR_DIA / (Ciclo.DURACAO / 60.0) / CONSUMO_POR_MINUTO)

# Moradores que os campos da vila sustentam (3E): os prontos a que se chega e os em obra com o material
# já entregue. É a "produção" do aviso de comida.
func sustentam() -> int:
	return mini(cabem(), int(v.oficios.bracos_no_campo() * POR_AGRICULTOR))

# Só pelos campos, sem contar a gente que trabalha neles.
func cabem(com_obras := true) -> int:
	var soma := 0
	for c in lista:
		if c.alcancavel:
			soma += alimenta(c.area())
	for o in (v.construcao.obras if com_obras else []):
		if o.tipo == TIPO and o.entregue == o.custo:
			soma += alimenta(em_obra[o.modelo].area())
	return soma

# 3E (Jean, 23 dez): o primeiro campo da partida nasce verde, para a primeira entrega vir antes de os 60
# iniciais acabarem. Uma vez por partida (cidade.campo_verde_dado).
func adiantar_primeiro(c: Campo) -> void:
	if v.cidade.campo_verde_dado:
		return
	v.cidade.campo_verde_dado = true
	mudar(c, VERDE)

# Segundos até ficar dourado (zero se já está).
static func falta_para_colher(c: Campo) -> float:
	if c.estagio >= DOURADO:
		return 0.0
	var falta: float = DURACAO[c.estagio] - c.tempo
	for e in range(c.estagio + 1, DOURADO):
		falta += DURACAO[e]
	return maxf(falta, 0.0)

# --- Tempo e chuva --------------------------------------------------------------------------------

func atualizar(dt: float) -> void:
	# Um campo por passo, para não juntar todos os raios do relevo num quadro só.
	for c in lista:
		if c.plantas == null:
			montar(c)
			break
	if dt <= 0:
		return
	for c in lista:
		if c.crescido < 1.0:
			c.crescido = minf(1.0, c.crescido + dt / CRESCE_EM)
			esticar(c)
		if c.estagio >= DOURADO:
			continue
		c.tempo += dt
		while c.estagio < DOURADO and c.tempo >= DURACAO[c.estagio]:
			c.tempo -= DURACAO[c.estagio]
			mudar(c, c.estagio + 1)

# Cada milagre de chuva completa o estágio de cada campo que alcança, sem limite por safra (Jean, 23 dez). É chamado
# a cada passo enquanto as gotas caem: `molhados` guarda os campos que esta mesma chuva já adiantou. Devolve
# quantos adiantou agora.
func chover(centro: Vector3, molhados: Array) -> int:
	var p := Vector2(centro.x, centro.z)
	var adiantados := 0
	for c in lista:
		if c.estagio >= DOURADO or c in molhados or c.distancia(p) > ALCANCE_DA_CHUVA:
			continue
		molhados.append(c)
		var antes := c.estagio
		c.tempo = 0.0
		mudar(c, c.estagio + 1)
		crescer(c, antes)
		adiantados += 1
	return adiantados

# O trigo sobe da altura antiga até a nova, com pontos dourados saindo da terra.
func crescer(c: Campo, antes: int) -> void:
	c.altura_antes = ALTURA_DO_TUFO[antes] / ALTURA_DO_TUFO[c.estagio]
	c.crescido = 0.0
	esticar(c)
	var brilho: CPUParticles3D = v.milagres.efeitos.particulas("ffe27a", 1.0, 1.3)
	brilho.emission_box_extents = Vector3(c.meia.x, 0.1, c.meia.y)
	brilho.amount = 90
	brilho.lifetime = 1.3
	brilho.one_shot = true
	brilho.explosiveness = 0.55
	(brilho.mesh as QuadMesh).size = Vector2(0.3, 0.42)
	brilho.position = Vector3(c.centro.x, c.no.position.y + 0.3, c.centro.y)
	brilho.rotation.y = c.giro
	v.add_child(brilho)
	brilho.finished.connect(brilho.queue_free)

# Altura de todas as plantas do campo de uma vez (o lote do MultiMesh: 12 números por planta, o sexto é a altura).
func esticar(c: Campo) -> void:
	if c.plantas == null:
		return
	var k := lerpf(c.altura_antes, 1.0, 1.0 - pow(1.0 - c.crescido, 2.0))
	var lote := PackedFloat32Array()
	lote.resize(c.poses.size() * 12)
	var i := 0
	for t in c.poses:
		var b := t.basis
		lote[i] = b.x.x
		lote[i + 2] = b.z.x
		lote[i + 3] = t.origin.x
		lote[i + 5] = b.y.y * k
		lote[i + 7] = t.origin.y
		lote[i + 8] = b.x.z
		lote[i + 10] = b.z.z
		lote[i + 11] = t.origin.z
		i += 12
	c.plantas.multimesh.buffer = lote

func mudar(c: Campo, estagio: int) -> void:
	c.estagio = clampi(estagio, BROTO, PREPARO)
	c.trabalho = 0.0
	c.ceifado = 0
	if c.estagio >= DOURADO:
		c.tempo = 0.0
	if c.plantas and c.estagio != PREPARO:
		c.plantas.multimesh.mesh = malha(c.estagio)
	mostrar(c)

# Nova safra, depois do preparo: volta ao broto.
func semear(c: Campo) -> void:
	c.tempo = 0.0
	mudar(c, BROTO)

# --- Plantio, colheita e feixes (3D) ---------------------------------------------------------------

static func trabalho_total(c: Campo) -> float:
	return TRABALHO_POR_M2 * c.area()

# Ceifar ou preparar a terra. Com uma safra inteira em feixes parada no campo (celeiros cheios), o
# trigo novo espera em pé.
func tem_trabalho(c: Campo) -> bool:
	return c.estagio == PREPARO or (c.estagio == DOURADO and c.feixes < comida_da_safra(c.area()))

func tem_frete(c: Campo) -> bool:
	return c.feixes > 0 and v.rotinas.relogio >= c.sem_saida and v.celeiros.aceita(mini(POR_FEIXE, c.feixes))

# Quantos aldeões o campo quer agora.
func pedido(c: Campo) -> int:
	if tem_trabalho(c):
		return vagas(c.area())
	return clampi(ceili(float(c.feixes) / CARGA), 1, vagas(c.area())) if tem_frete(c) else 0

func trabalhadores(c: Campo) -> int:
	return v.rotinas.moradores.filter(func(m): return m.campo == c).size()

# Uma vez por rodada: há campo pedindo gente, e há quanto tempo cada um está abandonado.
var chamando := false
var conferida_em := 0.0
func conferir_gente() -> void:
	var r = v.rotinas
	var dt: float = r.relogio - conferida_em
	conferida_em = r.relogio
	chamando = false
	if v.celeiros.total() <= 0:
		v.cidade.socorro = maxi(v.cidade.socorro, 0)
	elif v.cidade.socorro >= 0 and v.celeiros.cobertura() >= v.celeiros.AVISO_ABAIXO:
		v.cidade.socorro = -1
	if lista.is_empty() or r.noite:
		return
	var equipe := {}
	for m in r.moradores:
		if m.campo != null:
			equipe[m.campo] = equipe.get(m.campo, 0) + 1
	for c in lista:
		var tem: int = equipe.get(c, 0)
		if c.alcancavel and pedido(c) > tem and r.relogio >= c.sem_resposta:
			chamando = true
		c.sem_gente = c.sem_gente + dt if tem == 0 and c.alcancavel and tem_trabalho(c) else 0.0

# Aviso do alto da tela quando um campo está parado por falta de agricultor.
func aviso_de_gente() -> String:
	if v.rotinas.noite:
		return ""
	var plantio := false
	for c in lista:
		if c.sem_gente >= ESPERA_DE_GENTE:
			if c.estagio == DOURADO:
				return tr("AVISO_SEM_AGRICULTOR")
			plantio = true
	return tr("AVISO_SEM_PLANTIO") if plantio else ""

# 4D: o campo que mais explica a falta de comida: maduro sem ninguém, terra por plantar sem ninguém, sem
# caminho, com gente de menos ou, se todos andam bem, o que colhe primeiro. Nulo sem campos.
func com_problema() -> Campo:
	var pior: Campo
	var menor := INF
	for c in lista:
		var gente := trabalhadores(c)
		var nota := 4.0 + falta_para_colher(c)
		if not c.alcancavel:
			nota = 2.0
		elif gente == 0 and tem_trabalho(c):
			nota = 0.0 if c.estagio == DOURADO else 1.0
		elif gente < equipe_de(c):
			nota = 3.0
		if nota < menor:
			menor = nota
			pior = c
	return pior

# Quantos bastam pro campo andar: a equipe, sem contar a vaga de folga.
func equipe_de(c: Campo) -> int:
	return mini(EQUIPE, pedido(c))

func andando(c: Campo) -> bool:
	return c.alcancavel and trabalhadores(c) >= equipe_de(c)

# Outro campo, com caminho e com quem chegue lá, que ainda não tem a equipe dele: o de menos gente, ou nulo.
func outro_sem_equipe(c: Campo) -> Campo:
	var melhor: Campo
	var menos := EQUIPE
	for d in lista:
		var tem := trabalhadores(d)
		if d != c and tem < mini(menos, equipe_de(d)) and v.rotinas.relogio >= d.sem_resposta and com_caminho(d):
			melhor = d
			menos = tem
	return melhor

# Chama os agricultores à toa, um por vaga: cada campo ganha o primeiro antes de algum ganhar o segundo.
# Quem tem um campo de preferência (onde foi solto) vai pra ele, e só atende outro quando o dele já tem a equipe ou não
# precisa. A vaga de folga vem por último, depois de completar a equipe de todos com quem houver, de qualquer campo.
const RODADAS := [[0, true], [1, true], [0, false], [1, false], [2, true], [3, true], [4, true]]
func convocar(livres: Array) -> void:
	if lista.is_empty() or livres.is_empty():
		return
	var r = v.rotinas
	var ocupadas := {}
	for m in r.moradores:
		if m.campo != null:
			ocupadas.get_or_add(m.campo, []).append(m.vaga)
	var abertos := lista.filter(func(c): return pedido(c) > ocupadas.get(c, []).size() and com_caminho(c))
	for rodada in RODADAS:
		var n: int = rodada[0]
		for c: Campo in abertos.duplicate():
			if livres.is_empty() or r.orcamento <= 0:
				return
			var tomadas: Array = ocupadas.get_or_add(c, [])
			if tomadas.size() > n:
				continue
			if tomadas.size() >= pedido(c):
				abertos.erase(c)
				continue
			var gente := livres.filter(func(m): return m.campo_preferido == c)
			if gente.is_empty():
				gente = livres.filter(func(m): return not rodada[1] or m.campo_preferido == null or m.campo_preferido not in abertos)
			if gente.is_empty():
				continue
			var vaga := 0
			while vaga in tomadas:
				vaga += 1
			var m = r.reservar(gente, c.no, posto(c, vaga), "lavoura")
			if m == null:
				# Ninguém à toa chega lá (longe demais ou sem rota): por um tempo não tira ninguém de outra obra.
				c.sem_resposta = r.relogio + ESPERA_SEM_SAIDA
				abertos.erase(c)
				continue
			livres.erase(m)
			m.campo = c
			m.vaga = vaga
			m.posto_no_campo = Vector2.INF
			tomadas.append(vaga)

# O trigo que a mão largou no chão. Já está colhido, então vem antes do campo; a pilha longe de todo celeiro só
# depois, pra não tirar todo mundo da colheita. Uma carga por agricultor.
const PILHA_PERTO := 60.0
func recolher_pilhas(gente: Array, longe := false) -> void:
	var lenha = v.lenha
	if v.celeiros.locais.is_empty():
		return
	# As vagas dos celeiros, menos o que já vai sair das pilhas.
	var espaco := 0
	for s in v.celeiros.locais.values():
		espaco += s.vagas()
	for s in lenha.pilhas.values():
		if s.tipo == "trigo":
			espaco -= s.reservado
	for n in lenha.pilhas:
		if gente.is_empty():
			return
		var s = lenha.pilhas[n]
		if s.tipo != "trigo" or n == v.segurado or n in v.voos or (v.celeiros.proximo(v.rotinas.plano(n.position), PILHA_PERTO) == null) != longe:
			continue
		while s.quantidade > s.reservado and not gente.is_empty() and v.rotinas.orcamento > 0:
			var qtd := mini(mini(CARGA, s.quantidade - s.reservado), espaco)
			if qtd <= 0 or not v.celeiros.aceita(mini(POR_FEIXE, qtd)):
				break
			var m = v.rotinas.reservar(gente, n, n.position, "buscar")
			if m == null:
				break
			lenha.atribuir(m, n, qtd)
			espaco -= qtd

# Crise: um livre por vez vai a um campo maduro sem ninguém e traz trigo, até SOCORRO por crise. É um gesto de
# socorro; quem resolve é o agricultor.
func socorrer(livres: Array) -> void:
	var usado: int = v.cidade.socorro
	if usado < 0 or usado >= SOCORRO or lista.is_empty() or v.rotinas.moradores.any(func(m): return m.socorro):
		return
	for c in lista:
		if (c.estagio == DOURADO or c.feixes > 0) and trabalhadores(c) == 0 and com_caminho(c):
			var m = v.rotinas.reservar(livres, c.no, posto(c, 0), "lavoura")
			if m != null:
				m.campo = c
				m.vaga = 0
				m.socorro = true
				m.posto_no_campo = Vector2.INF
				return

# Campo cercado sem passagem não chama ninguém: três rotas impossíveis por tentativa varriam a ilha
# inteira. A busca sai do campo, então num pedaço fechado ela acaba logo.
func com_caminho(c: Campo) -> bool:
	var r = v.rotinas
	if r.relogio - c.conferido_em >= ESPERA_SEM_SAIDA:
		c.conferido_em = r.relogio
		# O campo dentro de um bolsão também não serve: a célula com caminho fica longe do posto.
		c.alcancavel = r.posto_acessivel(r.plano(posto(c, 0)))
	return c.alcancavel

# Onde está a beira do trabalho, no z do campo: a ceifa vem da borda +z para a -z e o preparo volta.
func beira(c: Campo) -> float:
	var feito := c.trabalho / trabalho_total(c)
	return lerpf(c.meia.y, -c.meia.y, feito if c.estagio == DOURADO else 1.0 - feito)

# Lugar do trabalhador: no pedaço já feito, ao lado da beira, cada um na sua parte da fileira.
func posto(c: Campo, vaga: int) -> Vector3:
	var n := vagas(c.area())
	var x := c.meia.x * (2.0 * (vaga + 0.5) / n - 1.0)
	var z := clampf(beira(c) + (0.6 if c.estagio == DOURADO else -0.6), -c.meia.y + 0.4, c.meia.y - 0.4)
	var p := c.centro + Vector2(x, z).rotated(-c.giro)
	return Vector3(p.x, 0, p.y)

# Chegou ao posto (rotinas.andar).
func comecar(m) -> void:
	var c: Campo = m.campo
	if c == null or not c.contem(v.rotinas.plano(m.corpo.position), 2.0):
		m.esperar()
		m.disponivel_em = v.rotinas.relogio + v.rotinas.PAUSA
		return
	m.estado = "lavrar"
	var frente := Vector2(0, -1 if c.estagio == DOURADO else 1).rotated(-c.giro)
	m.direcao_final = atan2(frente.x, frente.y)
	m.animar("Man_Clapping")

# Um passo de quem está no campo: leva uma carga pronta, acompanha a beira ou trabalha.
func lavrar(m, dt: float) -> void:
	var r = v.rotinas
	var c: Campo = m.campo
	if r.noite or (m.oficio != Oficios.AGRICULTOR and not m.socorro):
		m.esperar()
		return
	if m.socorro:
		var quota: int = SOCORRO - v.cidade.socorro
		var maduro: bool = c.estagio == DOURADO and tem_trabalho(c)
		if quota <= 0 or v.cidade.socorro < 0 or (c.feixes == 0 and not maduro):
			m.esperar()
		elif c.feixes >= quota or not maduro:
			if levar(m, quota):
				v.cidade.socorro += m.trigo
			else:
				m.esperar()
		else:
			trabalhar(c, dt * r.folego(m))
		return
	# Carga completa, ou o resto da safra quando já não há o que ceifar.
	if (c.feixes >= CARGA or (c.feixes > 0 and (c.estagio != DOURADO or not tem_trabalho(c)))) and levar(m):
		return
	if not tem_trabalho(c):
		m.esperar()
		return
	var alvo := posto(c, m.vaga)
	# Só anda quando a beira avançou: se a célula do posto estiver ocupada, trabalha de onde chegou.
	if r.plano(alvo).distance_to(m.posto_no_campo) > 1.0:
		m.posto_no_campo = r.plano(alvo)
		if r.plano(m.corpo.position).distance_to(m.posto_no_campo) > 1.0 and r.ir(m, alvo, "lavoura"):
			return
	trabalhar(c, dt * r.folego(m))

func trabalhar(c: Campo, dt: float) -> void:
	var total := trabalho_total(c)
	c.trabalho = minf(c.trabalho + dt, total)
	var acabou := c.trabalho >= total
	if c.estagio == PREPARO:
		if acabou:
			semear(c)
	elif c.estagio == DOURADO:
		contar_ceifado(c)
		if acabou:
			mudar(c, PREPARO)
	mostrar(c)

# A mão colhe do mesmo trabalho e da mesma safra dos agricultores: o que ela tira não vira feixe. `cabe` é o espaço
# na mão; cheia, o corte para na unidade exata. Devolve quanto foi pra mão.
func ceifar_com_a_mao(c: Campo, dt: float, cabe: int) -> int:
	if c.estagio != DOURADO or cabe <= 0 or dt <= 0.0:
		return 0
	var total := trabalho_total(c)
	var safra := comida_da_safra(c.area())
	var antes := c.ceifado
	c.trabalho = minf(c.trabalho + total * dt / COM_A_MAO, total * minf(1.0, float(antes + cabe) / safra))
	contar_ceifado(c, false)
	var colhido := c.ceifado - antes
	if c.trabalho >= total:
		mudar(c, PREPARO)
	else:
		mostrar(c)
	return colhido

# A comida sai aos poucos com o corte e fecha exatamente a safra no fim.
func contar_ceifado(c: Campo, somar := true) -> void:
	var safra := comida_da_safra(c.area())
	var novo := clampi(floori(safra * c.trabalho / trabalho_total(c) + 0.0001), 0, safra)
	if somar:
		c.feixes += novo - c.ceifado
	c.ceifado = novo

# Pega os feixes só com a viagem até o celeiro garantida. Falso: não há para onde levar agora.
func levar(m, maximo := CARGA) -> bool:
	var c: Campo = m.campo
	if v.rotinas.relogio < c.sem_saida:
		return false
	var minimo := mini(POR_FEIXE, c.feixes)
	if not v.celeiros.aceita(minimo):
		return false
	m.trigo_do_kit = false
	if v.celeiros.locais.is_empty():
		# Sem celeiro, a carga vira pilha no chão ali perto.
		var qtd := mini(mini(maximo, c.feixes), v.celeiros.vagas_no_chao())
		c.feixes -= qtd
		m.trigo = qtd
		mostrar(c)
		v.rotinas.mostrar_pacote(m)
		v.celeiros.ao_chao(m)
		return true
	var viagem: Dictionary = v.celeiros.rota(m.corpo.position, minimo)
	if viagem.is_empty():
		c.sem_saida = v.rotinas.relogio + ESPERA_SEM_SAIDA
		return false
	m.trigo = mini(mini(maximo, c.feixes), viagem.saldo.vagas())
	c.feixes -= m.trigo
	mostrar(c)
	v.rotinas.mostrar_pacote(m)
	v.celeiros.partir(m, viagem)
	return true

# Entregou: volta ao campo se ainda há serviço para ele. Quem é a folga do campo vai completar a equipe de outro.
func voltar(m) -> void:
	var c: Campo = m.campo
	if c != null and c in lista and m.oficio == Oficios.AGRICULTOR and not v.rotinas.noite and not m.recolhido:
		if trabalhadores(c) > EQUIPE:
			var outro := outro_sem_equipe(c)
			if outro != null:
				var tomadas: Array = v.rotinas.moradores.filter(func(k): return k.campo == outro).map(func(k): return k.vaga)
				var vaga := 0
				while vaga in tomadas:
					vaga += 1
				if v.rotinas.ir(m, posto(outro, vaga), "lavoura"):
					m.campo = outro
					m.vaga = vaga
					m.posto_no_campo = Vector2.INF
					return
		if trabalhadores(c) <= pedido(c):
			m.posto_no_campo = Vector2.INF
			if v.rotinas.ir(m, posto(c, m.vaga), "lavoura"):
				return
	m.esperar()

# Com trigo nas costas e nenhum celeiro que aceite: devolve em feixes ao campo mais perto. Sem campo
# alcançável, leva para casa (ou para a praça) e tenta de novo de tempos em tempos.
func devolver(m) -> void:
	var r = v.rotinas
	m.campo = null
	var p: Vector2 = r.plano(m.corpo.position)
	var ordem := lista.duplicate()
	ordem.sort_custom(func(a, b): return a.distancia(p) < b.distancia(p))
	for c: Campo in ordem.slice(0, 3):
		if c.distancia(p) <= 1.0:
			c.feixes += m.trigo
			m.trigo = 0
			mostrar(c)
			r.mostrar_pacote(m)
			m.esperar()
			return
		var dentro := c.local(p).clamp(-c.meia + Vector2.ONE * 0.5, c.meia - Vector2.ONE * 0.5)
		var q := c.centro + dentro.rotated(-c.giro)
		if r.posto_acessivel(q) and r.ir(m, Vector3(q.x, 0, q.y), "devolver_trigo"):
			return
	if not r.ir(m, r.frente_da_casa(m), "voltar"):
		m.esperar()
		m.tempo = r.PAUSA

# --- Campos do mapa e construídos -----------------------------------------------------------------

# Save da 3C (campo "campos_iniciais"): os três campos do mapa viram campos normais do catálogo, que o
# martelo tira e a mão copia, no mesmo lugar e com o mesmo estágio. O chão embaixo é aplainado uma vez.
func converter_do_mapa(estados: Variant) -> void:
	if not estados is Array:
		return
	var c = v.construcao
	var praca = v.cidade.praca
	var h := Catalogo.CAMPO_RAIO
	for k in mini(estados.size(), DO_MAPA.size()):
		var centro: Vector2 = praca.mundo(DO_MAPA[k])
		var alturas := PackedFloat32Array()
		for x in range(-3, 4):
			for z in range(-3, 4):
				var q := centro + (Vector2(x, z) * h / 3).rotated(-praca.giro)
				var s = v.solo_em(Vector3(q.x, 0, q.y))
				if s != null:
					alturas.append(s.y)
		if alturas.is_empty():
			continue
		var media: float = preload("res://chao.gd").classificar(alturas, 2.0 * h).altura
		v.relevo.aplainar({centro = centro, giro = praca.giro, meio = h, altura = media, medio = false})
		var pose := Transform3D(Basis(Vector3.UP, praca.giro), Vector3(centro.x, media, centro.y))
		var lote: Rect2 = v.projecao(pose * AABB(Vector3(-h, 0, -h), Vector3(2 * h, 4, 2 * h)))
		var ficha = c.fichas[TIPO]
		c.restaurar({tipo = TIPO, transform = pose, lote = lote, feito = ficha.trabalho, total = ficha.trabalho,
			entregue = {madeira = ficha.custo.x, pedra = ficha.custo.y}})
		restaurar(de(c.historico.back().modelo), estados[k])

# Campo construído: a obra terminou (construcao.conferir). Nasce semeado, no começo do broto.
func registrar_construido(n: Node3D) -> Campo:
	var meia := Vector2.ONE * Catalogo.CAMPO_RAIO * n.scale.x
	var relevo := func(x: float, z: float) -> float:
		var s = v.solo_em(n.transform * Vector3(x, 0, z))
		return clampf((s.y if s != null else n.position.y) - n.position.y, -0.3, 0.3)
	return registrar(n, Vector2(n.position.x, n.position.z), n.rotation.y, meia, relevo)

func registrar(n: Node3D, centro: Vector2, giro: float, meia: Vector2, relevo: Callable) -> Campo:
	var c := Campo.new()
	c.no = n
	c.centro = centro
	c.giro = giro
	c.meia = meia
	c.relevo = relevo
	lista.append(c)
	mudar(c, BROTO)
	return c

func de(n: Node3D) -> Campo:
	for c in lista:
		if c.no == n:
			return c
	return null

# Demolição pelo martelo: sai da lista (as plantas afundam com o nó). Os feixes vão para os celeiros
# com espaço, como a comida de um celeiro demolido; quem já leva trigo segue com a entrega.
func remover(n: Node3D) -> void:
	var c := de(n)
	if c == null:
		return
	lista.erase(c)
	v.celeiros.guardar_ou_empilhar(c.feixes, n.position)
	c.feixes = 0
	for m in v.rotinas.moradores:
		if m.campo_preferido == c:
			m.campo_preferido = null
		if m.campo == c:
			if m.trigo > 0:
				m.campo = null
			else:
				m.esperar()

# Algum campo (pronto ou em obra) ocupa o ponto (com folga)? Casas, estradas e árvores não entram.
func ocupa(p: Vector2, margem := 0.0) -> bool:
	for c: Campo in todos():
		if c.contem(p, margem):
			return true
	return false

func todos() -> Array:
	return lista + em_obra.values()

# Obra de campo posta (construcao.instalar), terminada ou desfeita.
func registrar_obra(o: Dictionary) -> void:
	var n: Node3D = o.modelo
	var c := Campo.new()
	c.no = n
	c.centro = Vector2(n.position.x, n.position.z)
	c.giro = n.rotation.y
	c.meia = Vector2.ONE * Catalogo.CAMPO_RAIO * n.scale.x
	em_obra[o.modelo] = c

func tirar_obra(o: Dictionary) -> void:
	em_obra.erase(o.get("modelo"))

# Os retângulos (centro, giro, meia) se sobrepõem por mais que `tolerancia`? Teste de eixos separadores.
# Com tolerância positiva, encostar (ou quase) não conta.
static func sobrepoe(a_centro: Vector2, a_giro: float, a_meia: Vector2, b_centro: Vector2, b_giro: float, b_meia: Vector2, tolerancia := 0.0) -> bool:
	var eixos := [Vector2.RIGHT.rotated(-a_giro), Vector2.DOWN.rotated(-a_giro), Vector2.RIGHT.rotated(-b_giro), Vector2.DOWN.rotated(-b_giro)]
	var d := b_centro - a_centro
	for e: Vector2 in eixos:
		var ra := a_meia.x * absf(e.dot(Vector2.RIGHT.rotated(-a_giro))) + a_meia.y * absf(e.dot(Vector2.DOWN.rotated(-a_giro)))
		var rb := b_meia.x * absf(e.dot(Vector2.RIGHT.rotated(-b_giro))) + b_meia.y * absf(e.dot(Vector2.DOWN.rotated(-b_giro)))
		if absf(d.dot(e)) >= ra + rb - tolerancia:
			return false
	return true

# O ponto cai no quadrado girado (centro, giro, meio lado)?
static func no_retangulo(p: Vector2, centro: Vector2, giro: float, meio: float) -> bool:
	var q := (p - centro).rotated(giro).abs()
	return maxf(q.x, q.y) <= meio

# O retângulo invade algum campo (pronto ou em obra)? Campo com campo pode encostar (tolerância de 5 cm);
# para casa, `folga` afasta.
func invade(centro: Vector2, giro: float, meia: Vector2, folga := 0.0) -> bool:
	for c: Campo in todos():
		if sobrepoe(centro, giro, meia + Vector2.ONE * folga, c.centro, c.giro, c.meia, 0.05):
			return true
	return false

# Molde de campo perto de outro campo: gruda na borda dele, com o mesmo giro (ou girado de 90°), e
# alinhado com ele se a ponta estiver a menos de ENCAIXE. Devolve [centro, giro, altura do vizinho] ou
# null. O campo colado fica na altura do vizinho, pra borda dos dois ficar no mesmo nível.
func encaixar(centro: Vector2, meia: Vector2) -> Variant:
	var melhor = null
	var perto := INF
	for c: Campo in todos():
		var q := c.local(centro)
		# Lado de encosto: o eixo em que o molde está mais pra fora do vizinho.
		var fora := q.abs() - c.meia - meia
		var eixo := 0 if fora.x > fora.y else 1
		var distancia: float = fora[eixo]
		if distancia > ENCAIXE or distancia < -minf(meia[eixo], c.meia[eixo]):
			continue
		var outro := 1 - eixo
		# Do lado, precisa estar encostado de verdade no comprimento (não só pela quina).
		if absf(q[outro]) > c.meia[outro] + meia[outro] - 0.5:
			continue
		var novo := q
		novo[eixo] = signf(q[eixo]) * (c.meia[eixo] + meia[eixo])
		# Alinhado com o vizinho (mesma fileira) quando a diferença é pequena.
		var desalinho: float = q[outro]
		if absf(desalinho) < ENCAIXE:
			novo[outro] = 0.0
		elif absf(absf(desalinho) - (c.meia[outro] - meia[outro])) < ENCAIXE:
			novo[outro] = signf(desalinho) * (c.meia[outro] - meia[outro])
		if absf(distancia) < perto:
			perto = absf(distancia)
			melhor = [c.centro + novo.rotated(-c.giro), c.giro, c.no.position.y if is_instance_valid(c.no) else null]
	return melhor

func no_ponto(p: Variant) -> Campo:
	if p == null:
		return null
	var q := Vector2(p.x, p.z)
	for c in lista:
		if c.contem(q):
			return c
	return null

# --- Painel ---------------------------------------------------------------------------------------

func dica(c: Campo, cursor: Vector2, dt: float) -> String:
	if not espera.pronta(c, cursor, dt):
		return ""
	return texto(c)

func texto(c: Campo) -> String:
	var partes := PackedStringArray([tr("CAMPO_DE_TRIGO"), tr(NOME_DO_ESTAGIO[c.estagio])])
	var feito := floori(100.0 * c.trabalho / trabalho_total(c))
	if c.estagio == PREPARO:
		partes.append(tr("CAMPO_PREPARANDO") % feito if feito > 0 else tr("CAMPO_ESPERA_PREPARO"))
	elif c.estagio == DOURADO:
		partes.append(tr("CAMPO_COLHENDO") % feito if feito > 0 else tr("CAMPO_PRONTO"))
	else:
		partes.append(tr("CAMPO_COLHE_EM") % maxi(1, ceili(falta_para_colher(c) / 60.0)))
	if c.feixes > 0:
		var feixes := tr("CAMPO_FEIXES") % c.feixes
		if not v.celeiros.aceita(1):
			feixes += tr("CAMPO_FALTA_CELEIRO") if v.celeiros.locais.is_empty() else tr("CAMPO_SEM_CELEIRO") if v.celeiros.locais.values().all(func(s): return s.vagas() <= 0) else tr("CAMPO_SEM_ACESSO")
		partes.append(feixes)
	if c.estagio >= DOURADO and not c.alcancavel:
		partes.append(tr("CAMPO_SEM_CAMINHO"))
	partes.append(tr("CAMPO_TRABALHADORES") % [trabalhadores(c), vagas(c.area())])
	if c.estagio >= DOURADO and c.alcancavel and not v.rotinas.noite and trabalhadores(c) == 0 and (c.sem_gente >= ESPERA_DE_GENTE or v.oficios.contar()[Oficios.AGRICULTOR] == 0):
		partes.append(tr("CAMPO_SEM_AGRICULTOR"))
	partes.append(tr("CAMPO_ALIMENTA") % alimenta(c.area()))
	return "  •  ".join(partes)

# --- Save -----------------------------------------------------------------------------------------

static func dados(c: Campo) -> Dictionary:
	return {estagio = c.estagio, tempo = c.tempo, trabalho = c.trabalho, feixes = c.feixes}

func restaurar(c: Campo, d: Dictionary) -> void:
	if c == null or not valido(d):
		return
	var estagio: int = d.estagio
	mudar(c, estagio)
	c.tempo = clampf(float(d.tempo), 0.0, DURACAO[estagio]) if estagio < DOURADO else 0.0
	# 3D: saves de antes não têm o trabalho nem os feixes.
	c.trabalho = clampf(float(d.get("trabalho", 0.0)), 0.0, trabalho_total(c)) if estagio >= DOURADO else 0.0
	c.feixes = d.get("feixes", 0)
	if estagio == DOURADO:
		contar_ceifado(c, false)
	mostrar(c)

static func valido(d: Variant) -> bool:
	return d is Dictionary and d.get("estagio") is int and d.estagio >= BROTO and d.estagio <= PREPARO \
		and typeof(d.get("tempo")) in [TYPE_INT, TYPE_FLOAT] and is_finite(d.tempo) and d.tempo >= 0 \
		and typeof(d.get("trabalho", 0.0)) in [TYPE_INT, TYPE_FLOAT] and is_finite(d.get("trabalho", 0.0)) \
		and d.get("trabalho", 0.0) >= 0 and d.get("feixes", 0) is int and d.get("feixes", 0) >= 0

# --- Plantas --------------------------------------------------------------------------------------

# Terra no relevo (campos do mapa) e plantas, uma vez. Espera o chão responder ao raio.
func montar(c: Campo) -> void:
	if v.solo_em(Vector3(c.centro.x, 0, c.centro.y)) == null:
		return
	# O relevo é medido uma vez a cada 0,5 m; as plantas usam a mesma medida.
	var medido := {}
	var bruto: Callable = c.relevo
	c.relevo = func(x: float, z: float) -> float:
		var chave := Vector2i(roundi(x * 2.0), roundi(z * 2.0))
		if not medido.has(chave):
			medido[chave] = bruto.call(chave.x * 0.5, chave.y * 0.5)
		return medido[chave]
	var pontos := lugares(c.meia, c.relevo)
	c.poses = pontos.duplicate()
	c.plantas = lote_de_malhas("Plantas", malha(mini(c.estagio, DOURADO)), pontos)
	# O restolho ocupa os mesmos lugares na ordem contrária: cresce por onde a ceifa passou.
	pontos.reverse()
	c.restolho = lote_de_malhas("Restolho", malha_restolho(), pontos)
	# Feixes em pé na borda interna, a partir do lado em que a ceifa começa, duas fileiras.
	var lugar: Array[Transform3D] = []
	var por_fileira := maxi(1, floori((2.0 * c.meia.y - 0.6) / 0.85))
	for i in por_fileira * 2:
		var x := c.meia.x - 0.4 - 0.6 * (i / por_fileira)
		var z := c.meia.y - 0.5 - 0.85 * (i % por_fileira)
		lugar.append(Transform3D(Basis(Vector3.UP, i * 1.7), Vector3(x, c.relevo.call(x, z) + 0.05, z)))
	c.montes = lote_de_malhas("Feixes", malha_feixe(), lugar)
	for n in [c.plantas, c.restolho, c.montes]:
		c.no.add_child(n)
	mostrar(c)

# O que aparece no campo: trigo em pé, faixas de restolho e feixes, conforme o trabalho feito.
func mostrar(c: Campo) -> void:
	if c.plantas == null:
		return
	var total := c.plantas.multimesh.instance_count
	var feitas := roundi(total * c.trabalho / trabalho_total(c))
	c.plantas.visible = c.estagio != PREPARO
	c.plantas.multimesh.visible_instance_count = total - feitas
	c.restolho.visible = c.estagio >= DOURADO
	c.restolho.multimesh.visible_instance_count = feitas if c.estagio == DOURADO else total - feitas
	c.montes.multimesh.visible_instance_count = mini(ceili(float(c.feixes) / POR_FEIXE), c.montes.multimesh.instance_count)

# Fileiras a cada 0,5 m (ao longo de x, como os sulcos), plantas a cada 0,3 m com um pouco de variação.
# Uma MultiMesh por campo; a malha muda com o estágio.
func lugares(meia: Vector2, relevo: Callable) -> Array[Transform3D]:
	var gerador := RandomNumberGenerator.new()
	gerador.seed = hash(meia) ^ lista.size()
	var pontos: Array[Transform3D] = []
	var z := -meia.y + 0.25
	while z < meia.y - 0.1:
		var x := -meia.x + 0.3
		while x < meia.x - 0.2:
			var p := Vector2(x + gerador.randf_range(-0.08, 0.08), z + gerador.randf_range(-0.05, 0.05))
			var y: float = relevo.call(p.x, p.y) + 0.04
			var b := Basis(Vector3.UP, gerador.randf() * TAU).scaled(Vector3.ONE * gerador.randf_range(0.85, 1.15))
			pontos.append(Transform3D(b, Vector3(p.x, y, p.y)))
			x += 0.3
		z += 0.5
	return pontos

static func lote_de_malhas(nome: String, m: ArrayMesh, pontos: Array[Transform3D]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = pontos.size()
	for i in pontos.size():
		mm.set_instance_transform(i, pontos[i])
	var no := MultiMeshInstance3D.new()
	no.name = nome
	no.multimesh = mm
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return no

# Malha de um tufo por estágio (ideia 20): broto na canela, verde na cintura, dourado no peito do
# aldeão (que mede ~1,1 m na escala B), com as espigas inclinadas.
static func malha(estagio: int) -> ArrayMesh:
	if malhas.is_empty():
		malhas = [
			tufo(5, 0.2, 0.045, Color("5d9a3c"), Color("a8e07a"), 0.0, 0.25),
			tufo(6, 0.55, 0.055, Color("2f6324"), Color("5a9a3a"), 0.0, 0.2),
			tufo(5, 0.78, 0.03, Color("a07f2e"), Color("d9b44c"), 0.21, 0.3),
		]
	return malhas[clampi(estagio, BROTO, DOURADO)]

static func tufo(folhas: int, altura: float, largura: float, base: Color, ponta: Color, espiga: float, abertura: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in folhas:
		var giro := TAU * i / folhas
		var lado := Vector3(cos(giro), 0, sin(giro))
		var frente := Vector3(-lado.z, 0, lado.x) * largura
		var h := altura * (0.8 + 0.4 * fmod(i * 0.37, 1.0))
		var topo := lado * abertura * h + Vector3.UP * h
		var a := -frente
		var b := frente
		st.set_color(base)
		st.add_vertex(a)
		st.add_vertex(b)
		st.set_color(ponta)
		st.add_vertex(topo)
		if espiga > 0:
			espigar(st, topo, (lado * 0.55 + Vector3.UP).normalized(), espiga, base.lerp(ponta, 0.15), ponta)
	return fechar(st)

# Espiga: fuso de três faces, mais cheio perto da haste e afinando na ponta, com duas barbas finas.
static func espigar(st: SurfaceTool, pe: Vector3, eixo: Vector3, tamanho: float, escuro: Color, claro: Color) -> void:
	var u := eixo.cross(Vector3.RIGHT if absf(eixo.x) < 0.7 else Vector3.BACK).normalized()
	var w := eixo.cross(u)
	var ponta := pe + eixo * tamanho
	var anel := []
	for k in 3:
		anel.append(pe + eixo * tamanho * 0.32 + (u * cos(TAU * k / 3) + w * sin(TAU * k / 3)) * tamanho * 0.12)
	for k in 3:
		var a: Vector3 = anel[k]
		var b: Vector3 = anel[(k + 1) % 3]
		st.set_color(escuro)
		st.add_vertex(pe)
		st.set_color(claro)
		st.add_vertex(b)
		st.add_vertex(a)
		st.add_vertex(a)
		st.add_vertex(b)
		st.set_color(claro.lightened(0.25))
		st.add_vertex(ponta)
	for s in [-1.0, 1.0]:
		var raiz: Vector3 = pe + eixo * tamanho * 0.45
		st.set_color(claro)
		st.add_vertex(raiz - w * 0.006)
		st.add_vertex(raiz + w * 0.006)
		st.set_color(claro.lightened(0.35))
		st.add_vertex(raiz + eixo * tamanho * 0.95 + u * s * tamanho * 0.32)

static var restolho_pronto: ArrayMesh
static var feixe_pronto: ArrayMesh

# Restolho: hastes curtas cortadas, cor de palha.
static func malha_restolho() -> ArrayMesh:
	if restolho_pronto == null:
		restolho_pronto = tufo(5, 0.18, 0.035, Color("8a6d33"), Color("d8bd78"), 0.0, 0.35)
	return restolho_pronto

# Feixe de trigo em pé (0,75 m): saia de hastes, amarra no meio e as espigas abertas em cima.
static func malha_feixe() -> ArrayMesh:
	if feixe_pronto != null:
		return feixe_pronto
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LADOS := 7
	# Altura, raio e cor de cada anel, de baixo para cima.
	var aneis := [[0.0, 0.2, Color("a07f2e")], [0.33, 0.1, Color("c9a344")], [0.4, 0.1, Color("8a5a30")], [0.6, 0.19, Color("d9b44c")]]
	for i in aneis.size() - 1:
		for k in LADOS:
			var q := []
			for canto in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var anel: Array = aneis[canto[0]]
				q.append([Vector3(cos(TAU * canto[1] / LADOS) * anel[1], anel[0], sin(TAU * canto[1] / LADOS) * anel[1]), anel[2]])
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_color(q[j][1])
				st.add_vertex(q[j][0])
	for k in LADOS + 1:
		var fora := Vector3.ZERO if k == LADOS else Vector3(cos(TAU * k / LADOS), 0, sin(TAU * k / LADOS))
		espigar(st, Vector3(0, 0.54, 0) + fora * 0.13, (Vector3.UP + fora * 0.6).normalized(), 0.24, Color("c9a344"), Color("e3c25a"))
	feixe_pronto = fechar(st)
	return feixe_pronto

static func fechar(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	var m := st.commit()
	var tinta := StandardMaterial3D.new()
	tinta.vertex_color_use_as_albedo = true
	tinta.cull_mode = BaseMaterial3D.CULL_DISABLED
	tinta.roughness = 1.0
	m.surface_set_material(0, tinta)
	return m
