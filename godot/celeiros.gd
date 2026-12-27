extends RefCounted

# Fase 3 · Rodada 3B (plano aprovado pelo Jean em 22 dez): a comida da cidade fica nos celeiros.
# Cada celeiro guarda até 500 (eram 200 até o Jean pedir em 25 dez; um Saldo de "comida", como a madeira e a pedra dos armazéns). A ilha
# começa com um celeiro pronto com 60, na frente da praça. Desde a 3D o trigo chega dos campos nas
# costas dos aldeões (rota, partir, chegada). Desde a 3E a vila come daqui (comer): sem comida nenhum
# casal engravida, e quem avisa é o trigo na Árvore dos Desejos (comida_no_fim).
# Desde a 4D a vila fica lenta aos poucos (sentir_fome).
# Na frente de cada celeiro, até 10 grupos de sacos mostram quanto tem guardado (ideia 20): cada grupo
# vale até 50, arredondando para cima, e só muda ao cruzar uma faixa.

const Saldo = preload("res://saldo.gd")
const Catalogo = preload("res://catalogo.gd")
const Chao = preload("res://chao.gd")
const TIPO := "Celeiro"
const CAPACIDADE := 500
const INICIAL := 60
const POR_GRUPO := 50
# Celeiro inicial no plano da cidade (u ao longo da rua de pedra, v de través, como as casas do mapa
# novo): logo fora da borda da frente da praça, entre o depósito e o poço, com a porta para a praça.
# No mapa antigo a praça é maior e uma rua de terra sai do meio da frente, então ele vai um pouco ao lado.
const LUGAR_MAPA_NOVO := Vector2(1.5, 11.4)
const LUGAR_MAPA_ANTIGO := Vector2(6.5, 15.3)
# Na praça redonda: rumo e distância da beira, com a porta pra praça.
const LUGAR_NA_REDONDA := Vector2(1.28, 8.4)
var v: Node3D
var locais := {}
var inicial: Node3D
var espera := preload("res://espera_de_dica.gd").new()

# --- Consumo e nível (3E) -------------------------------------------------------------------------

# Cada morador come 0,25 por minuto (campos.CONSUMO_POR_MINUTO). A vila come junta a cada 5 s: cada um
# conta 1, e 48 fazem uma unidade. O que sobra da conta fica para a próxima, sem perder nem arredondar.
const ENTRE_REFEICOES := 5.0
const POR_UNIDADE := 48
# Os níveis não aparecem mais na tela (Jean, 25 dez): só dizem quando a crise acaba e se a vila pode querer crianças.
# Amarelo: menos de 10 min de comida e campos de menos para a vila. Some com 12 min, ou quando os
# campos bastam. Só a reserva não serve: com a vila grande ela vive abaixo de 10 min mesmo com sobra.
const AVISO_ABAIXO := 10.0
const AVISO_ATE := 12.0
# 4D: laranja com menos de 5 min guardados quando falta campo ou agricultor; com a produção bastando, só com
# menos de 2 (Jean, 24 dez: a vila grande vive com pouca reserva e ele ficava aceso mais da metade do tempo).
# Some 1 min acima do limite, para não piscar a cada entrega. Com a comida acabando aos poucos, ele sempre vem
# antes do vermelho.
const LARANJA_ABAIXO := 5.0
const LARANJA_BASTANDO := 2.0
const LARANJA_FOLGA := 1.0
# O pedido de comida da Árvore dos Desejos (Jean, 25 dez): com 10% ou menos do que cabe nos celeiros ou menos de 2 min
# guardados, o que vier primeiro. Com 500 por celeiro, 10% são 12 min pra 16 moradores: os 10% só valem com menos de
# 5 min. Sai com o dobro de cada um, para não piscar a cada entrega.
const PEDIDO_PARTE := 0.1
const PEDIDO_MINUTOS := 2.0
const PEDIDO_PARTE_ATE := 5.0
const PEDIDO_FOLGA := 2.0
# Gente demais pra pouco celeiro nunca guardaria os 4 min: quase cheio também tira o pedido.
const PEDIDO_CHEIO := 0.8
var proxima_refeicao := ENTRE_REFEICOES
var conta := 0
var pouca := false
var critica := false
# Os testes que contam cada feixe desligam.
var consumindo := true

# --- Fome (4D) ------------------------------------------------------------------------------------

# Tempo sem comida, em segundos da simulação, e o ritmo da vila em cada um: cai aos poucos até 75% aos 2 min e
# 40% aos 5 min, e fica aí. De noite não aumenta (a vila dorme e o campo não trabalha). Com comida de novo,
# volta tudo em até 1 min. Ninguém morre. Quem anda ou trabalha mais devagar: rotinas.folego.
const PONTOS_DA_FOME: Array[Vector2] = [Vector2(0, 1.0), Vector2(120, 0.75), Vector2(300, 0.4)]
const FOME_MAXIMA := 300.0
const RECUPERACAO := 60.0
var fome := 0.0
# Do primeiro zero de comida até haver 6 min guardados e nenhum aviso. Uma volta a 1× por crise. Vai no save.
var crise := false

static func ritmo_com(tempo: float) -> float:
	for i in range(1, PONTOS_DA_FOME.size()):
		var a := PONTOS_DA_FOME[i - 1]
		var b := PONTOS_DA_FOME[i]
		if tempo <= b.x:
			return lerpf(a.y, b.y, inverse_lerp(a.x, b.x, tempo))
	return PONTOS_DA_FOME[-1].y

# De 0,4 a 1.
func ritmo() -> float:
	return ritmo_com(fome)

func sentir_fome(dt: float) -> void:
	if total() > 0 or v.rotinas.moradores.is_empty() or not v.deus.sabe("fome"):
		fome = maxf(0.0, fome - dt * FOME_MAXIMA / RECUPERACAO)
		return
	if not crise:
		crise = true
		# O jogador pode acelerar de novo: só o começo da crise mexe na velocidade.
		if v.ritmo > 1:
			v.definir_ritmo(1)
	if not v.ciclo.noite():
		fome = minf(fome + dt, FOME_MAXIMA)

func comer(dt: float) -> void:
	if dt <= 0 or not consumindo:
		return
	sentir_fome(dt)
	proxima_refeicao -= dt
	while proxima_refeicao <= 0:
		proxima_refeicao += ENTRE_REFEICOES
		conta += v.rotinas.moradores.size()
		gastar(conta / POR_UNIDADE)
		conta %= POR_UNIDADE
		# Os níveis têm folga: precisam ser olhados sempre, mesmo sem ninguém mostrando.
		var nivel := alerta()
		# 6 min guardados e nenhum aviso. Só o aviso sumir (3 min) reabria a crise, e o 1×, a cada aperto.
		if crise and fome <= 0.0 and cobertura() >= LARANJA_ABAIXO + LARANJA_FOLGA and nivel == "":
			crise = false

# Tira do celeiro mais cheio e segue para os outros. O que falta não vira dívida.
func gastar(qtd: int) -> void:
	while qtd > 0:
		var cheio: Node3D = null
		for n in locais:
			if locais[n].quantidade > 0 and (cheio == null or locais[n].quantidade > locais[cheio].quantidade):
				cheio = n
		if cheio == null:
			comer_do_chao(qtd)
			return
		var tirado := mini(qtd, locais[cheio].quantidade)
		locais[cheio].quantidade -= tirado
		qtd -= tirado
		exibir(cheio)

# --- Comida no chão (ideia 25, rodada 3) ------------------------------------------------------------

# Sem celeiro nenhum, o trigo produzido vira pilha no chão, até isto (3 pilhas); o resto da safra espera no campo.
const NO_CHAO := 105
# Uma pilha por perto recebe a carga seguinte.
const PILHA_POR_PERTO := 15.0

func do_kit(n: Node3D) -> bool:
	return n != null and n.get_meta("kit", false)

# Esta pilha alimenta a vila? A do kit, sempre. As outras, só enquanto não há celeiro (Jean e GPTÉCO, 26 dez): com ele
# pronto, o trigo colhido precisa ser entregue. Nos mapas de antes sempre há celeiro e nunca há kit: nenhuma vale.
func vale(n: Node3D) -> bool:
	return v.lenha.pilhas[n].tipo == "trigo" and (locais.is_empty() or do_kit(n))

func no_chao() -> int:
	var soma := 0
	for n in v.lenha.pilhas:
		if vale(n):
			soma += v.lenha.pilhas[n].quantidade
	return soma

# O colhido antes do kit, a menor pilha primeiro. A que está na mão ou no ar fica por último, mas também vale: segurar
# a comida não pode começar uma crise nem adiar uma.
func comer_do_chao(qtd: int) -> void:
	var fila: Array = v.lenha.pilhas.keys().filter(vale)
	var peso := func(n): return int(do_kit(n)) * 1000 + int(n == v.segurado or n in v.voos) * 2000 + v.lenha.pilhas[n].quantidade
	fila.sort_custom(func(a, b): return peso.call(a) < peso.call(b))
	for n in fila:
		if qtd <= 0:
			return
		var s = v.lenha.pilhas[n]
		var tirado := mini(qtd, s.quantidade)
		s.quantidade -= tirado
		qtd -= tirado
		# Quem vinha buscar o que a vila comeu escolhe outra coisa: uma reserva maior que a pilha não abre no save.
		if s.reservado > s.quantidade:
			v.lenha.cancelar(n)
		if s.quantidade <= 0:
			v.voos.erase(n)
			if n == v.segurado:
				v.colheita.parar()
				v.segurado = null
				v.na_mao = false
				v.apertou_em = -1
		if n == v.segurado:
			v.colheita.medir()
		else:
			v.lenha.atualizar(n)

func vagas_no_chao() -> int:
	var soma := NO_CHAO
	for n in v.lenha.pilhas:
		if v.lenha.pilhas[n].tipo == "trigo" and not do_kit(n):
			soma -= v.lenha.pilhas[n].quantidade
	for m in v.rotinas.moradores:
		if not m.trigo_do_kit:
			soma -= m.trigo
	return maxi(0, soma)

# Leva o trigo das costas pra uma pilha perto, ou pro chão livre mais perto. Sem caminho, larga ali mesmo.
func ao_chao(m) -> void:
	var alvo := Vector3.INF
	var menor := PILHA_POR_PERTO
	for n in v.lenha.pilhas:
		if recebe(n, m.trigo_do_kit) and n.position.distance_to(m.corpo.position) < menor:
			menor = n.position.distance_to(m.corpo.position)
			alvo = n.position
	if not alvo.is_finite():
		alvo = v.lenha.lugar_no_patio(m.corpo.position, 2)
	if not alvo.is_finite() or not v.rotinas.ir(m, alvo, "levar_trigo"):
		empilhar(m, m.corpo.position)

func recebe(n: Node3D, kit: bool) -> bool:
	var s = v.lenha.pilhas[n]
	return s.tipo == "trigo" and do_kit(n) == kit and s.quantidade < s.limite and n != v.segurado and n not in v.voos

func empilhar(m, onde: Vector3) -> void:
	por_no_chao(m.trigo, onde, m.trigo_do_kit)
	if not m.trigo_do_kit:
		v.essencia.acontecer("colheita")
	m.trigo = 0
	m.trigo_do_kit = false
	m.viagens += 1
	v.rotinas.mostrar_pacote(m)
	v.campos.voltar(m)

func por_no_chao(qtd: int, onde: Vector3, kit := false) -> void:
	for n in v.lenha.pilhas.keys():
		if qtd > 0 and recebe(n, kit) and n.position.distance_to(onde) < 3.0:
			qtd = v.lenha.pilhas[n].receber(qtd)
			v.lenha.atualizar(n)
	while qtd > 0:
		var lugar = v.solo_em(onde)
		if lugar == null or v.ocupado_lenha(lugar) or not v.construcao.lugar_de_arvore(v.rotinas.plano(onde)):
			var livre: Vector3 = v.lenha.lugar_no_patio(onde, 2)
			if livre.is_finite():
				lugar = livre
		var parte := mini(qtd, v.lenha.LIMITES.trigo)
		v.lenha.criar(lugar if lugar != null else onde, parte, false, "trigo", kit)
		qtd -= parte

# O que sobrou de um campo demolido ou das costas de quem morreu: pros celeiros ou, sem nenhum, pro chão.
func guardar_ou_empilhar(qtd: int, onde: Vector3, kit := false) -> void:
	if locais.is_empty():
		por_no_chao(qtd, onde, kit)
	else:
		guardar(qtd, onde)

# Minutos que a comida guardada dura com a vila de agora, sem contar a colheita que ainda vem.
func cobertura() -> float:
	var gente: int = v.rotinas.moradores.size()
	return total() / (gente * v.campos.CONSUMO_POR_MINUTO) if gente > 0 else INF

# "" (tudo bem), "pouca" (amarelo), "critica" (laranja) ou "acabou" (vermelho).
func alerta() -> String:
	if v.rotinas.moradores.is_empty():
		pouca = false
		critica = false
		return ""
	if total() <= 0:
		pouca = true
		critica = true
		return "acabou"
	var minutos := cobertura()
	# 4A: a produção conta os campos e os agricultores. Campo sem gente não apaga o aviso.
	var basta: bool = v.campos.sustentam() >= v.rotinas.moradores.size()
	critica = minutos < (LARANJA_BASTANDO if basta else LARANJA_ABAIXO) + (LARANJA_FOLGA if critica else 0.0)
	pouca = minutos < (AVISO_ATE if pouca else AVISO_ABAIXO) and not basta
	return "critica" if critica else "pouca" if pouca else ""

func comida_no_fim() -> bool:
	return cobertura() < PEDIDO_MINUTOS or (total() <= PEDIDO_PARTE * capacidade() and cobertura() < PEDIDO_PARTE_ATE)

func comida_de_volta() -> bool:
	if comida_no_fim():
		return false
	if total() >= PEDIDO_CHEIO * capacidade() or cobertura() >= PEDIDO_FOLGA * PEDIDO_PARTE_ATE:
		return true
	return total() >= PEDIDO_FOLGA * PEDIDO_PARTE * capacidade() and cobertura() >= PEDIDO_FOLGA * PEDIDO_MINUTOS

func faltam_campos() -> bool:
	return v.campos.cabem() < v.rotinas.moradores.size()

func faltam_agricultores() -> bool:
	return v.campos.sustentam() < mini(v.campos.cabem(), v.rotinas.moradores.size())

# 4D: onde está o problema, para o clique no aviso: o campo parado, sem caminho ou que falta colher. Se o que
# falta é campo, a praça.
func lugar_do_problema() -> Vector3:
	var c = v.campos.com_problema()
	if c == null or (v.campos.andando(c) and faltam_campos() and not faltam_agricultores()):
		return v.oficios.marco.position if v.oficios.marco else v.centro_da_praca()
	return c.no.position

func texto_da_cobertura() -> String:
	var texto := tr("COMIDA_DURA") % [ceili(minf(cobertura(), 999.0)), v.campos.sustentam(), v.rotinas.moradores.size()]
	return texto if ritmo() >= 0.995 else texto + "\n" + tr("FOME_RITMO") % roundi(ritmo() * 100)

func _init(vila: Node3D) -> void:
	v = vila

func registrar(n: Node3D, primeiro := false, comida := 0) -> void:
	if primeiro:
		inicial = n
	var s := Saldo.new("comida", CAPACIDADE, {})
	s.quantidade = clampi(comida, 0, CAPACIDADE)
	locais[n] = s
	exibir(n)

func saldo(n: Node3D) -> RefCounted:
	return locais[n]

func total() -> int:
	var soma := 0
	for n in locais:
		soma += locais[n].quantidade
	return soma + no_chao()

# O celeiro em que se solta o trigo da mão, com o mesmo alcance do armazém.
func proximo(p: Vector2, alcance := 5.5) -> Node3D:
	var alvo: Node3D
	for n in locais:
		var d := p.distance_to(Vector2(n.position.x, n.position.z))
		if d < alcance:
			alvo = n
			alcance = d
	return alvo

# Sem celeiro, as contas do pedido de comida valem como se houvesse um.
func capacidade() -> int:
	return maxi(1, locais.size()) * CAPACIDADE

# Guarda no celeiro com vaga, o mais perto do ponto primeiro. Devolve o que não coube em nenhum.
func guardar(qtd: int, perto := Vector3.INF) -> int:
	var ordem: Array = locais.keys()
	if perto.is_finite():
		ordem.sort_custom(func(a, b): return a.position.distance_squared_to(perto) < b.position.distance_squared_to(perto))
	for n in ordem:
		if qtd <= 0:
			break
		qtd = locais[n].receber(qtd)
		exibir(n)
	return qtd

# --- Entrega do trigo (3D) ------------------------------------------------------------------------

const SEM_ACESSO := Vector2i(999, 999)
const RECONFERIR_ACESSO := 8.0
const VOLTA_DO_LOTE := 2.0
var acessos := {}

# Célula da grade onde se entrega: a mais perto da porta que tenha caminho até a praça. O ponto em
# frente à porta (construcao.ponto_de_entrega) pode cair dentro da área bloqueada do prédio girado, e a
# célula livre mais perto dele pode ser uma ilhota entre casas (a lição da estrada travada). Por isso
# olha a volta toda do lote: cada pedaço contínuo de células livres é testado uma vez, o da porta
# primeiro. Guardado por alguns segundos, porque uma casa nova pode fechar ou abrir o acesso.
func acesso(n: Node3D) -> Vector2i:
	var r = v.rotinas
	var guardado = acessos.get(n)
	if guardado != null and guardado[1] == n.position and r.relogio - guardado[2] < RECONFERIR_ACESSO:
		return guardado[0]
	var porta: Vector2 = v.construcao.ponto_de_entrega(n)
	var area := lote_de(n).grow(r.FOLGA_LOTE + VOLTA_DO_LOTE)
	var volta: Array[Vector2i] = []
	for x in range(ceili(area.position.x), floori(area.end.x) + 1):
		for z in range(ceili(area.position.y), floori(area.end.y) + 1):
			var id := Vector2i(x, z)
			if r.mapa.is_in_boundsv(id) and not r.mapa.is_point_solid(id):
				volta.append(id)
	volta.sort_custom(func(a, b): return porta.distance_squared_to(a) < porta.distance_squared_to(b))
	var achado := SEM_ACESSO
	var descartadas := {}
	for id in volta:
		if descartadas.has(id):
			continue
		if r.celula_acessivel(id):
			achado = id
			break
		var fila: Array[Vector2i] = [id]
		descartadas[id] = true
		while not fila.is_empty():
			var p: Vector2i = fila.pop_back()
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if p + d in volta and not descartadas.has(p + d):
					descartadas[p + d] = true
					fila.append(p + d)
	if achado == SEM_ACESSO:
		# Cercado de casas: entrega da célula com caminho mais perto, com o mesmo alcance do armazém.
		var fora: Vector2i = r.perto(porta, 0.0, r.mapa, 9)
		if r.mapa.is_in_boundsv(fora) and porta.distance_to(Vector2(fora)) <= 8.0 and r.celula_acessivel(fora):
			achado = fora
	acessos[n] = [achado, n.position, r.relogio]
	return achado

# Quem está com trigo em casa ou parado tem pra onde levar?
func tem_destino(origem: Vector3) -> bool:
	return locais.is_empty() or not rota(origem).is_empty()

# Algum celeiro alcançável com espaço para pelo menos isto (descontando o que já vem a caminho)?
func aceita(minimo: int) -> bool:
	if locais.is_empty():
		return vagas_no_chao() >= minimo
	for n in locais:
		if locais[n].vagas() >= minimo and acesso(n) != SEM_ACESSO:
			return true
	return false

# O celeiro com espaço de menor caminho até a entrega. Vazio se nenhum serve.
func rota(origem: Vector3, minimo := 1) -> Dictionary:
	var r = v.rotinas
	var de: Vector2 = r.plano(origem)
	var ordem: Array = locais.keys()
	ordem.sort_custom(func(a, b): return a.position.distance_squared_to(origem) < b.position.distance_squared_to(origem))
	var melhor := {}
	var menor := INF
	for n in ordem:
		if de.distance_to(r.plano(n.position)) - 8.0 >= menor:
			break
		if locais[n].vagas() < minimo:
			continue
		var celula := acesso(n)
		if celula == SEM_ACESSO:
			continue
		var caminho: PackedVector2Array = r.calcular_rota(origem, Vector3(celula.x, 0, celula.y), "levar_trigo", 0)
		# O Tutu pode estar sentado bem na porta: vale a célula livre ao lado, não uma do outro lado da rua.
		if caminho.is_empty() or caminho[-1].distance_to(celula) > 3.0:
			continue
		var custo: float = r.comprimento_da_rota(caminho, de)
		if custo < menor:
			menor = custo
			melhor = {local = n, caminho = caminho, saldo = locais[n]}
	return melhor

func partir(m, viagem: Dictionary) -> void:
	m.entrega = viagem.saldo
	m.entrega.reservar_entrada(m.get_instance_id(), m.trigo)
	v.rotinas.iniciar_rota(m, viagem.caminho, viagem.local.position, "levar_trigo")

# Quem já está com trigo nas costas: para um celeiro, ou de volta a um campo.
func despachar(m) -> void:
	if locais.is_empty():
		ao_chao(m)
		return
	var viagem := rota(m.corpo.position)
	if viagem.is_empty():
		v.campos.devolver(m)
	else:
		partir(m, viagem)

func chegada(m) -> void:
	var n = locais.find_key(m.entrega)
	m.entrega = null
	if locais.is_empty():
		empilhar(m, m.alvo)
		return
	if n != null:
		var trazia: int = m.trigo
		m.trigo = locais[n].receber(m.trigo)
		if m.trigo < trazia and not m.trigo_do_kit:
			v.essencia.acontecer("colheita")
		exibir(n)
		v.rotinas.mostrar_pacote(m)
	if m.trigo > 0:
		despachar(m)
		return
	m.viagens += 1
	v.campos.voltar(m)

# Quantos grupos de sacos aparecem com essa quantidade.
static func grupos(quantidade: int) -> int:
	return clampi(ceili(float(quantidade) / POR_GRUPO), 0, Catalogo.LUGARES_DE_SACOS)

func exibir(n: Node3D) -> void:
	var cheios := grupos(locais[n].quantidade)
	if n.get_meta("grupos_de_sacos", -1) == cheios:
		return
	n.set_meta("grupos_de_sacos", cheios)
	for k in Catalogo.LUGARES_DE_SACOS:
		var grupo := n.get_node_or_null("Sacos%d" % k) as Node3D
		if grupo:
			grupo.visible = k < cheios

func dica(n: Node3D, cursor: Vector2, dt: float) -> String:
	if not espera.pronta(n, cursor, dt):
		return ""
	var texto := tr("SALDO_CELEIRO") % [locais[n].quantidade, CAPACIDADE]
	if locais[n].a_caminho > 0:
		texto += "  ·  " + tr("SALDO_A_CAMINHO") % locais[n].a_caminho
	return texto

# Demolição de um celeiro feito pelo jogador: a comida vai para os outros celeiros com vaga, o que não
# couber se perde. Do zero, o último celeiro devolve tudo ao chão, como o armazém. Devolve (levada, perdida).
func esvaziar(n: Node3D) -> Vector2i:
	if n not in locais:
		return Vector2i.ZERO
	var comida: int = locais[n].quantidade
	var chegando: Array = v.rotinas.moradores.filter(func(m): return m.entrega == locais[n])
	locais.erase(n)
	acessos.erase(n)
	for k in Catalogo.LUGARES_DE_SACOS:
		var grupo := n.get_node_or_null("Sacos%d" % k) as Node3D
		if grupo:
			grupo.hide()
	var perdida := 0
	if volta_ao_chao():
		por_no_chao(comida, n.position)
	else:
		perdida = guardar(comida, n.position)
	# Quem vinha trazer trigo segue para outro celeiro ou devolve ao campo.
	for m in chegando:
		m.entrega = null
		despachar(m)
	return Vector2i(comida - perdida, perdida)

# Sem nenhum celeiro de pé, a vila que começou do zero come do chão: a comida não some com o prédio.
func volta_ao_chao() -> bool:
	return locais.is_empty() and v.do_zero()

# Quanto da comida dele cabe nos outros celeiros (para a dica do martelo, sem mexer em nada).
func cabe_nos_outros(n: Node3D) -> int:
	var livre := 0
	for outro in locais:
		if outro != n:
			livre += locais[outro].vagas()
	return mini(livre, locais[n].quantidade) if n in locais else 0

func dados(n: Node3D) -> Dictionary:
	return {comida = locais[n].quantidade}

func restaurar(n: Node3D, d: Dictionary) -> void:
	if n in locais:
		locais[n].quantidade = clampi(int(d.get("comida", 0)), 0, CAPACIDADE)
		exibir(n)

# 3E: tempo até a próxima refeição e a conta dela. Saves de antes começam uma refeição nova.
func dados_da_refeicao() -> Dictionary:
	return {falta = proxima_refeicao, conta = conta}

# 4D: só quando há fome ou crise. Save sem o campo começa sem fome.
func dados_da_fome() -> Dictionary:
	return {tempo = fome, crise = crise} if fome > 0.0 or crise else {}

func restaurar_fome(d: Variant) -> void:
	fome = d.tempo if d is Dictionary else 0.0
	crise = d.crise if d is Dictionary else false
	critica = false

static func fome_valida(d: Variant) -> bool:
	return d is Dictionary and d.get("tempo") is float and d.tempo >= 0.0 and d.tempo <= FOME_MAXIMA and d.get("crise") is bool

func restaurar_refeicao(d: Variant) -> void:
	proxima_refeicao = d.falta if d is Dictionary else ENTRE_REFEICOES
	conta = d.conta if d is Dictionary else 0
	pouca = false

static func refeicao_valida(d: Variant) -> bool:
	return d is Dictionary and d.get("falta") is float and d.falta > 0 and d.falta <= ENTRE_REFEICOES \
		and d.get("conta") is int and d.conta >= 0 and d.conta < POR_UNIDADE

# --- Celeiro inicial ------------------------------------------------------------------------------

# Cria o celeiro inicial pronto, no lugar do mapa. Chamado pela ilha (avora.preparar_ilha) antes da
# construção registrar os prédios prontos.
func criar_inicial() -> Node3D:
	var n := Catalogo.criar_celeiro()
	n.name = "Celeiro"
	var uv := LUGAR_MAPA_NOVO if v.mapa >= 2 else LUGAR_MAPA_ANTIGO
	var praca = v.cidade.praca
	var p: Vector2 = praca.mundo(uv)
	# A porta (+Z do modelo) fica virada para a praça (-v).
	var porta := Vector2(0, -1).rotated(-praca.giro)
	if praca.raio > 0.0:
		p = praca.lugar(LUGAR_NA_REDONDA.x, praca.raio + LUGAR_NA_REDONDA.y)
		porta = praca.frente(p)
	n.transform = Transform3D(Basis(Vector3.UP, atan2(porta.x, porta.y)).scaled(n.scale), Vector3(p.x, v.get_node("Deposito").position.y, p.y))
	v.add_child(n)
	v.fixos.append(lote_de(n))
	return n

func lote_de(n: Node3D) -> Rect2:
	var h := Catalogo.CELEIRO_RAIO
	var giro := Transform3D(Basis(Vector3.UP, n.rotation.y) * escala_casa(), n.position)
	return v.projecao(giro * AABB(Vector3(-h, 0, -h), Vector3(2 * h, 4, 2 * h)))

static func escala_casa() -> Basis:
	return Basis.from_scale(Vector3.ONE * preload("res://escala.gd").CASA)

# Save de antes da 3B: o celeiro inicial é novo na ilha. Se o jogador já construiu ou abriu estrada no
# lugar dele, procura o lugar livre mais perto (fora da praça, das ruas, dos campos e dos lotes, chão
# plano), com a porta para a rua ou a praça mais perto.
func acomodar_inicial() -> void:
	var n := inicial
	if n == null:
		return
	var antigo := lote_de(n)
	if lugar_ok(n.position, n.rotation.y, antigo):
		return
	var c = v.construcao
	var origem := Vector2(n.position.x, n.position.z)
	var hm := Catalogo.CELEIRO_RAIO * preload("res://escala.gd").CASA
	for anel in range(1, 40):
		for i in anel * 8:
			var q := origem + Vector2.RIGHT.rotated(TAU * i / (anel * 8)) * anel
			var frente = c.frente_para_rua(q, hm)
			var giro: float = atan2(frente.x, frente.y) if frente != null else n.rotation.y
			var solo = v.solo_em(Vector3(q.x, 0, q.y))
			if solo == null:
				continue
			if lugar_ok(Vector3(q.x, solo.y, q.y), giro, antigo):
				mover_inicial(Vector3(q.x, solo.y, q.y), giro, antigo)
				return
	push_warning("Celeiro inicial: nenhum lugar livre por perto; ficou no lugar de sempre.")

func lugar_ok(p: Vector3, giro: float, antigo: Rect2) -> bool:
	var c = v.construcao
	var hm := Catalogo.CELEIRO_RAIO * preload("res://escala.gd").CASA
	var lote: Rect2 = v.projecao(Transform3D(Basis(Vector3.UP, giro) * escala_casa(), p) * AABB(Vector3(-Catalogo.CELEIRO_RAIO, 0, -Catalogo.CELEIRO_RAIO), Vector3(2 * Catalogo.CELEIRO_RAIO, 4, 2 * Catalogo.CELEIRO_RAIO)))
	var proprio := false
	for fixo in v.fixos:
		if not proprio and fixo == antigo:
			proprio = true
			continue
		if lote.grow(0.5).intersects(fixo):
			return false
	for o in c.obras:
		if o.tipo != "Estrada" and lote.grow(0.5).intersects(o.lote):
			return false
	for n in v.lenha.pilhas:
		if lote.grow(0.5).has_point(Vector2(n.position.x, n.position.z)):
			return false
	var centro := Vector2(p.x, p.z)
	var alturas := PackedFloat32Array()
	for x in range(-3, 4):
		for z in range(-3, 4):
			var q := centro + (Vector2(x, z) * hm / 3).rotated(-giro)
			var s = v.solo_em(Vector3(q.x, 0, q.y))
			if s == null or s.y < 1.3 or s.y > 40 or not c.livre(q, 0, false):
				return false
			alturas.append(s.y)
	return Chao.classificar(alturas, 2.0 * hm).faixa == "leve"

func mover_inicial(p: Vector3, giro: float, antigo: Rect2) -> void:
	var n := inicial
	n.transform = Transform3D(Basis(Vector3.UP, giro) * escala_casa(), p)
	var novo: Rect2 = lote_de(n)
	var i: int = v.fixos.find(antigo)
	if i >= 0:
		v.fixos[i] = novo
	else:
		v.fixos.append(novo)
	var r = v.rotinas
	if r.mapa.region.size != Vector2i.ZERO:
		r.liberar_lote(antigo)
		r.bloquear(novo)
	v.paisagem.proibir_lote(novo)
	n.remove_meta("caixa_do_modelo")
	v._solidos_chave = 0
