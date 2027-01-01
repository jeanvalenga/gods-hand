extends RefCounted

# A ajuda do Tutu (ideia 34, rodada 2, Jean e GPTÉCO, 29 dez): leva pedra pro armazém, comida pro celeiro e material até a
# obra, e, com o Construtor avançado aprendido no Livro, ergue o prédio ou a reforma que já tem tudo. A árvore inteira mora em tutu.gd.
# Ele só pega o que sobrou: serviço que ninguém reservou há SOBRA_POR segundos. Não corta e não quebra pedra.
# A exceção é o campo maduro (Jean, 29 dez): ali ele ceifa com a pata até encher a carga, com agricultor no campo ou não.
#
# A carga nas patas é uma pilha comum (lenha.pilhas), toda reservada pra ele e com o limite no que ela já tem: por isso ninguém
# pega dela, nada junta nela e os totais da vila seguem certos. Largada no meio do caminho, volta a ser uma pilha qualquer.
const Escala = preload("res://escala.gd")
const CARGA := {madeira = 12, pedra = 6, trigo = 12}
const SOBRA_POR := 20.0
const OLHA_A_CADA := 2.0
const ALCANCE := 60.0
const FORCA := 6.0
const IR_NO_MAXIMO := 45.0
const LEVAR_NO_MAXIMO := 90.0
# Não achou onde pôr: um tempo sem pegar carga.
const DESCANSO := 90.0
const FOLGA_DA_OBRA := 3.0
const PERTO := 3.5 * Escala.TUTU
const POEIRA_A_CADA := 0.7
# A ceifa dele, comparada com a da mão do jogador: 12 de um campo de 35 em uns 7 s.
const CEIFA := 0.7
# Quanto ele anda por segundo acompanhando o corte, e a que distância da beira fica, no pedaço já ceifado.
const PASSO_NA_CEIFA := 1.6
const ATRAS_DA_BEIRA := 1.3
# Entre uma ceifa e outra: sem isto ele trazia 21% da comida da vila (medido em 29 dez), e o camponês fazia menos falta.
static var ENTRE_CEIFAS := 240.0
# O campo quase no fim parece até isto mais perto: ele prefere terminar.
const QUASE_NO_FIM := 0.6

var vila: Node3D
# {} ou {acao, fase, tipo, qtd, fonte, obra, local, resta}. fase: "indo", "ceifando", "levando" ou "erguendo". `obra` vazia: vai
# pra um armazém ou celeiro (`local`). Ceifando, `cabe` é até quanto ele vai, com a vaga no celeiro já guardada.
var tarefa := {}
# O que `procurar` achou pra cada ação neste sorteio.
var planos := {}
# Serviço sobrando -> desde quando, e os que já chamaram ele uma vez.
var desde := {}
var chamaram := {}
var descanso := 0.0
var sem_ceifar := 0.0
var olhada := 0.0
var poeira := 0.0

func _init(cena: Node3D) -> void:
	vila = cena

func ocupado() -> bool:
	return not tarefa.is_empty()

func levando() -> bool:
	return tarefa.get("fase", "") == "levando"

func ceifando() -> bool:
	return tarefa.get("fase", "") == "ceifando"

func erguendo() -> bool:
	return tarefa.get("fase", "") == "erguendo"

func velocidade() -> float:
	return 5.5 if tarefa.get("acao", "") == "construir" else 4.0

# O que ele já vai buscar ou traz pra esta obra (suprimentos.falta).
func trazendo(o: Dictionary, tipo: String) -> int:
	return tarefa.qtd if tarefa.get("acao", "") == "obra" and tarefa.tipo == tipo and is_same(tarefa.obra, o) else 0

# --- O que sobrou ---------------------------------------------------------------------------------------

func solta(n: Node3D) -> bool:
	return is_instance_valid(n) and n != vila.segurado and n not in vila.voos and n != vila.tutu.carga and n not in vila.milagres.incendios

func livre(n: Node3D) -> int:
	var s = vila.lenha.pilhas[n]
	return s.quantidade - s.reservado

# A pedra da ilha que cabe inteira numa viagem. Maior que isso é serviço de picareta.
func pedra_leve(n: Node3D) -> bool:
	var quanto: int = vila.rotinas.reservas.get(n, 0)
	return quanto > 0 and quanto <= CARGA.pedra and n.scene_file_path.ends_with("/pedra.glb") and solta(n) \
		and not vila.rotinas.moradores.any(func(m): return m.fonte == n)

func feixes_esquecidos(c) -> bool:
	return c.feixes >= vila.campos.POR_FEIXE and vila.campos.trabalhadores(c) == 0

func em_pe(c) -> int:
	return vila.campos.comida_da_safra(c.area()) - c.ceifado if c.estagio == vila.campos.DOURADO else 0

# O trigo em pé que ele pode cortar. Com agricultor lá, o último feixe fica pra eles, também no meio da ceifa (GPTÉCO, 29 dez).
func pode_ceifar(c) -> int:
	return maxi(0, em_pe(c) - (vila.campos.POR_FEIXE if vila.campos.trabalhadores(c) > 0 else 0))

# O que dá pra ele levar deste campo: o trigo maduro em pé e, sem ninguém trabalhando nele, os feixes já cortados.
func tem_no_campo(c) -> int:
	return pode_ceifar(c) + (c.feixes if c.feixes > 0 and vila.campos.trabalhadores(c) == 0 else 0)

func maduro(c) -> bool:
	var quanto := pode_ceifar(c)
	return quanto >= vila.campos.POR_FEIXE or (quanto > 0 and vila.campos.trabalhadores(c) == 0)

static func chave_do_maduro(c) -> Array:
	return [c.no.get_instance_id(), "maduro"]

func aberta(o: Dictionary) -> bool:
	return vila.construcao.obras.any(func(x): return is_same(x, o))

func recebe_material(o: Dictionary) -> bool:
	return o.tipo != "Estrada" and o.entregue != o.custo and not vila.rotinas.esperando_sair(o)

# Qualquer prédio ou reforma (Jean, 29 dez; antes, só casa). Estrada e campo ficam com os aldeões.
const NAO_ERGUE := ["Estrada", "Campo"]
func pronta_pra_erguer(o: Dictionary) -> bool:
	return o.tipo not in NAO_ERGUE and o.entregue == o.custo and o.feito < o.total and not vila.rotinas.esperando_sair(o)

# Obra em que ele não conseguiu chegar -> quando tenta de novo. Sem isto, mandado trabalhar, ele insistiria nela a cada segundo.
var sem_caminho := {}
func da_pra_chegar(o: Dictionary) -> bool:
	return vila.rotinas.relogio >= sem_caminho.get(o.modelo.get_instance_id(), -INF)

func nao_chegou() -> void:
	if is_instance_valid(tarefa.obra.modelo):
		sem_caminho[tarefa.obra.modelo.get_instance_id()] = vila.rotinas.relogio + DESCANSO

func equipe_de(o: Dictionary) -> Array:
	return vila.rotinas.moradores.filter(func(m): return is_same(m.obra, o))

static func chave(o: Dictionary, tipo: String) -> Array:
	return [o.modelo.get_instance_id(), tipo]

func sobrando() -> Array:
	var lista := []
	for n in vila.lenha.pilhas:
		if vila.lenha.pilhas[n].tipo != "madeira" and solta(n) and livre(n) > 0:
			lista.append(n.get_instance_id())
	for n in vila.rotinas.reservas:
		if pedra_leve(n):
			lista.append(n.get_instance_id())
	for c in vila.campos.lista:
		if maduro(c):
			lista.append(chave_do_maduro(c))
		elif feixes_esquecidos(c):
			lista.append(c.no.get_instance_id())
	for o in vila.construcao.obras:
		if recebe_material(o):
			var equipe := equipe_de(o)
			for tipo in o.custo:
				if vila.suprimentos.falta(o, tipo, equipe) > 0:
					lista.append(chave(o, tipo))
	return lista

func sobrou(qual: Variant) -> bool:
	return desde.has(qual) and vila.rotinas.relogio - desde[qual] >= SOBRA_POR

func esquecido(qual: Variant) -> bool:
	return sobrou(qual) and not ja_chamou(qual)

# De tempos em tempos, só de dia: de noite a vila dorme, e o que ficou não é serviço esquecido.
func vigiar(dt: float) -> void:
	descanso = maxf(0.0, descanso - dt)
	sem_ceifar = maxf(0.0, sem_ceifar - dt)
	olhada -= dt
	if olhada > 0.0:
		return
	olhada = OLHA_A_CADA
	var agora := {}
	if not vila.rotinas.noite:
		for qual in sobrando():
			agora[qual] = desde.get(qual, vila.rotinas.relogio)
	desde = agora
	var abertas: Array = vila.construcao.obras.map(func(o): return chave(o, ERGUER))
	for qual in chamaram.keys():
		if not desde.has(qual) and qual not in abertas:
			chamaram.erase(qual)
	ouvir_o_chamado()

# Serviço esquecido chama ele uma vez, e a vontade decide se ele vai. Só no sorteio de sempre, ele quase nunca passava bem na hora
# em que uma obra esperava material, e a obra com tudo ficava pronta antes (medido em 29 dez).
const ERGUER := "erguer"
const CHAMAM := ["construir", "obra", "pedra", "comida"]
# Durante o chamado, quem já chamou sai da procura: o mais perto não esconde outro do mesmo tipo (GPTÉCO, 29 dez).
var ouvindo := false
func ja_chamou(qual: Variant) -> bool:
	return ouvindo and chamaram.has(qual)

# A carga de pedra tem reserva e rota próprias, mas a lição é a mesma do tronco.
static func habito(servico: String) -> String:
	return "madeira" if servico == "pedra" else servico

func ouvir_o_chamado() -> void:
	var h = vila.deus.tutu
	if h.ajudando or vila.rotinas.noite or h.ajudou_agora() or not vila.tutu.a_toa():
		return
	for a in CHAMAM:
		if a != "construir" and espera_obra():
			return
		ouvindo = true
		var alvo := procurar(a)
		ouvindo = false
		if alvo == null:
			continue
		chamaram[planos[a].qual] = true
		var vontade: float = h.vontade(habito(a))
		if randf() * (vontade + h.A_TOA) < vontade:
			h.passado = habito(a)
			# O chamado da pilha acorda a coleta, não força a pedra.
			if a == "pedra" and not precisa_de_pedra() and vila.tutu.sem_buscar <= 0.0:
				vila.tutu.buscar()
				if vila.tutu.arvore:
					alvo = vila.tutu.arvore
					vila.tutu.arvore = null
					a = "madeira"
			vila.tutu.comecar_ato(a, alvo)
			return

# Sabendo construir e com casa subindo, ele não gasta a vez da ajuda com o resto: vai quando o material dela chegar. Prédio maior
# espera material por muito tempo: ele só se guarda quando não falta buscar mais nada, e se ainda não chamou.
func espera_obra() -> bool:
	var h = vila.deus.tutu
	return h.existe("construir", vila.deus.conhecimentos) and h.vontade("construir") > 0.0 and vila.construcao.obras.any(func(o): return o.tipo == "Casa" or quase_pronta_pra_erguer(o))

func quase_pronta_pra_erguer(o: Dictionary) -> bool:
	if o.tipo in NAO_ERGUE or chamaram.has(chave(o, ERGUER)) or longe(o.modelo) >= ALCANCE or not da_pra_chegar(o):
		return false
	var equipe := equipe_de(o)
	return o.custo.keys().all(func(tipo): return vila.suprimentos.falta(o, tipo, equipe) <= 0)

# --- Escolher -------------------------------------------------------------------------------------------

# O que ele pegaria, ou pra onde iria, se saísse agora pra isso. Nulo: não há serviço.
func procurar(a: String) -> Node3D:
	planos.erase(a)
	if vila.deus.tutu.vontade(habito(a)) <= 0.0 or vila.rotinas.noite or (a != "construir" and descanso > 0.0) or not vila.deus.tutu.existe(habito(a), vila.deus.conhecimentos):
		return null
	var plano := {}
	match a:
		"pedra":
			plano = pedra_pro_armazem()
		"comida":
			plano = comida_pro_celeiro()
		"obra":
			plano = material_pra_obra()
		"construir":
			plano = obra_pra_erguer()
	if plano.is_empty():
		return null
	# `qual`: o serviço, como em `desde` e `chamaram`.
	plano.merge({acao = a, fase = "indo", resta = IR_NO_MAXIMO, tipo = "", qtd = 0, fonte = null, obra = {}, local = null})
	planos[a] = plano
	return plano.fonte if plano.fonte else plano.obra.modelo

func longe(n: Node3D) -> float:
	return vila.rotinas.plano(vila.tutu.corpo.position).distance_to(vila.rotinas.plano(n.global_position))

func mais_perto(nos: Array) -> Node3D:
	var melhor: Node3D = null
	var menor := ALCANCE
	for n in nos:
		var d := longe(n)
		if d >= ALCANCE:
			continue
		var c = vila.campos.de(n)
		if c != null and c.estagio == vila.campos.DOURADO:
			d *= 1.0 - QUASE_NO_FIM * c.ceifado / vila.campos.comida_da_safra(c.area())
		if d < menor:
			menor = d
			melhor = n
	return melhor

func precisa_de_pedra() -> bool:
	var a = vila.armazens
	# A pilha solta é justamente o que ele ainda precisa trazer ao depósito.
	var pedra: int = a.pedem("pedra")
	var madeira: int = a.pedem("madeira") + vila.lareira.por_noite()
	for local in a.locais.values():
		pedra -= local.pedra.quantidade + local.pedra.a_caminho
		madeira -= local.madeira.quantidade + local.madeira.a_caminho
	return pedra > madeira

func pedra_pro_armazem() -> Dictionary:
	var vagas := 0
	for local in vila.armazens.locais.values():
		vagas = maxi(vagas, local.pedra.vagas())
	if vagas <= 0:
		return {}
	var nos: Array = vila.lenha.pilhas.keys().filter(func(n): return vila.lenha.pilhas[n].tipo == "pedra" and esquecido(n.get_instance_id()) and solta(n) and livre(n) > 0)
	nos.append_array(vila.rotinas.reservas.keys().filter(func(n): return esquecido(n.get_instance_id()) and pedra_leve(n) and vila.rotinas.reservas[n] <= vagas))
	var n := mais_perto(nos)
	if n == null:
		return {}
	return {tipo = "pedra", fonte = n, qual = n.get_instance_id(), qtd = mini(vagas, vila.rotinas.reservas[n] if n in vila.rotinas.reservas else mini(CARGA.pedra, livre(n)))}

func comida_pro_celeiro() -> Dictionary:
	var vagas := 0
	for s in vila.celeiros.locais.values():
		vagas = maxi(vagas, s.vagas())
	if vagas <= 0:
		return {}
	var nos: Array = vila.lenha.pilhas.keys().filter(func(n): return vila.lenha.pilhas[n].tipo == "trigo" and esquecido(n.get_instance_id()) and solta(n) and livre(n) > 0)
	var dos_campos := {}
	for c in vila.campos.lista:
		if sem_ceifar <= 0.0 and maduro(c) and not ja_chamou(chave_do_maduro(c)):
			dos_campos[c.no] = chave_do_maduro(c)
		elif feixes_esquecidos(c) and esquecido(c.no.get_instance_id()):
			dos_campos[c.no] = c.no.get_instance_id()
	nos.append_array(dos_campos.keys())
	var n := mais_perto(nos)
	if n == null:
		return {}
	return {tipo = "trigo", fonte = n, qual = dos_campos.get(n, n.get_instance_id()), qtd = mini(vagas, mini(CARGA.trigo, livre(n) if n in vila.lenha.pilhas else tem_no_campo(vila.campos.de(n))))}

# Na ordem de sempre: a obra da bandeira e depois a de confirmação. O que falta às da frente não vai pras de trás.
func material_pra_obra() -> Dictionary:
	var s = vila.suprimentos
	var devido := {madeira = 0, pedra = 0}
	for o in vila.construcao.em_ordem():
		if not recebe_material(o):
			continue
		var equipe := equipe_de(o)
		for tipo in s.na_ordem(o, equipe):
			var falta: int = s.falta(o, tipo, equipe)
			if falta > 0 and esquecido(chave(o, tipo)) and s.pode_usar(o, tipo) and longe(o.modelo) < ALCANCE:
				var fonte := fonte_de(o, tipo, mini(mini(falta, CARGA[tipo]), vila.armazens.total(tipo, true) - devido[tipo]))
				if not fonte.is_empty():
					fonte.merge({tipo = tipo, obra = o, qual = chave(o, tipo)})
					return fonte
		for tipo in devido:
			devido[tipo] += s.falta(o, tipo, equipe)
	return {}

# De onde sai a carga mais cheia e, empatando, a viagem mais curta.
func fonte_de(o: Dictionary, tipo: String, qtd: int) -> Dictionary:
	var melhor := {}
	var menor := INF
	var opcoes := {}
	for n in vila.armazens.locais:
		opcoes[n] = vila.armazens.saldo(n, tipo)
	for n in vila.lenha.pilhas:
		if vila.lenha.pilhas[n].tipo == tipo and solta(n):
			opcoes[n] = vila.lenha.pilhas[n]
	for n in opcoes:
		var pega := mini(qtd, opcoes[n].quantidade - opcoes[n].reservado)
		var anda: float = longe(n) + vila.rotinas.plano(n.position).distance_to(vila.rotinas.plano(o.alvo))
		if pega > 0 and longe(n) < ALCANCE and (pega > melhor.get("qtd", 0) or (pega == melhor.get("qtd", 0) and anda < menor)):
			menor = anda
			melhor = {fonte = n, qtd = pega}
	return melhor

# A da bandeira do jogador na frente; das outras, a mais perto (GPTÉCO, 29 dez).
func obra_pra_erguer() -> Dictionary:
	var c = vila.construcao
	var prontas: Array = c.obras.filter(func(o): return pronta_pra_erguer(o) and da_pra_chegar(o) and not ja_chamou(chave(o, ERGUER)))
	var primeira: Dictionary = c.da_vez()
	var n: Node3D = null
	if prontas.any(func(o): return is_same(o, primeira)):
		n = mais_perto([primeira.modelo])
	if n == null:
		n = mais_perto(prontas.map(func(o): return o.modelo))
	if n == null:
		return {}
	var o: Dictionary = c.obras[c.obras.find_custom(func(x): return x.modelo == n)]
	return {obra = o, qual = chave(o, ERGUER)}

# --- Fazer ----------------------------------------------------------------------------------------------

func eu() -> int:
	return vila.tutu.get_instance_id()

func comecar(a: String) -> void:
	tarefa = planos.get(a, {})
	planos = {}
	if tarefa.is_empty():
		return
	var s = estoque()
	if s != null:
		tarefa.qtd = s.reservar(eu(), tarefa.qtd)
	if (s != null and tarefa.qtd <= 0) or not rumo():
		if a == "construir":
			nao_chegou()
		desistir()

# O saldo de onde ele vai tirar. Nulo na pedra inteira, no campo e na obra que ele vai erguer.
func estoque() -> Variant:
	var n = tarefa.fonte
	if not is_instance_valid(n):
		return null
	if n in vila.lenha.pilhas:
		return vila.lenha.pilhas[n]
	return vila.armazens.saldo(n, tarefa.tipo) if n in vila.armazens.locais else null

func destino() -> Node3D:
	if tarefa.fase == "indo" and tarefa.acao != "construir":
		return tarefa.fonte
	return tarefa.local if tarefa.obra.is_empty() else tarefa.obra.modelo

# Pra onde ele anda: o meio do destino ou, no campo maduro, a beira do corte.
func ponto(n: Node3D) -> Vector2:
	var c = vila.campos.de(n)
	return na_beira(c) if c != null and c.estagio == vila.campos.DOURADO else vila.rotinas.plano(n.global_position)

# No pedaço já ceifado, de frente pro trigo, na última vaga sem ninguém.
func na_beira(c) -> Vector2:
	var tomadas: Array = vila.rotinas.moradores.filter(func(m): return m.campo == c).map(func(m): return m.vaga)
	var vagas: int = vila.campos.vagas(c.area())
	var vaga := vagas - 1
	while vaga > 0 and vaga in tomadas:
		vaga -= 1
	var x: float = 0.0 if vaga in tomadas else c.meia.x * (2.0 * (vaga + 0.5) / vagas - 1.0)
	return c.centro + Vector2(x, minf(vila.campos.beira(c) + ATRAS_DA_BEIRA, c.meia.y)).rotated(-c.giro)

# A que distância do meio dele já vale como ter chegado.
func alcance(n: Node3D) -> float:
	if not tarefa.obra.is_empty() and n == tarefa.obra.modelo:
		return vila.construcao.fichas[tarefa.obra.tipo].raio_mundo() * sqrt(2.0) + FOLGA_DA_OBRA
	var c = vila.campos.de(n)
	if c != null:
		return c.meia.length() + FOLGA_DA_OBRA
	return PERTO if n in vila.lenha.pilhas or n in vila.rotinas.reservas else 9.0

func rumo() -> bool:
	var n := destino()
	if not is_instance_valid(n):
		return false
	var caminho := rota_ate(n, alcance(n))
	if caminho.is_empty():
		return false
	vila.tutu.parar()
	vila.tutu.caminho = caminho
	vila.tutu.destino = ponto(n)
	return true

# Pela grade dele, que tem folga maior que a dos aldeões.
func rota_ate(n: Node3D, ate: float) -> PackedVector2Array:
	var r = vila.rotinas
	var grade: AStarGrid2D = vila.tutu.mapa
	var p: Vector2 = r.plano(vila.tutu.corpo.position)
	var centro := ponto(n)
	var a: Vector2i = r.perto(p, 0, grade)
	var b: Vector2i = r.perto(centro, 0, grade, ceili(ate) + 1)
	if not grade.is_in_boundsv(a) or not grade.is_in_boundsv(b) or centro.distance_to(b) > ate + 1.0:
		return PackedVector2Array()
	return r.suavizar(grade.get_point_path(a, b), p, grade)

func chegou() -> bool:
	var n := destino()
	var d: float = vila.rotinas.plano(vila.tutu.corpo.position).distance_to(ponto(n))
	# No campo ele vai até a beira do trigo antes de começar.
	var c = vila.campos.de(n)
	return d < (1.0 if c != null and c.estagio == vila.campos.DOURADO else PERTO) or (vila.tutu.caminho.is_empty() and d <= alcance(n) + 2.0)

# O passo dele enquanto ajuda (tutu.atualizar).
func cuidar(dt: float) -> void:
	tarefa.resta -= dt
	match tarefa.fase:
		"indo":
			if tarefa.resta <= 0.0 or not ainda_vale():
				if tarefa.acao == "construir" and tarefa.resta <= 0.0:
					nao_chegou()
				desistir()
			elif chegou():
				if tarefa.acao == "construir":
					erguer()
				else:
					pegar()
			elif vila.tutu.caminho.is_empty() and not rumo():
				if tarefa.acao == "construir":
					nao_chegou()
				desistir()
		"ceifando":
			ceifar(dt)
		"levando":
			levar(dt)
		"erguendo":
			martelar(dt)

func ainda_vale() -> bool:
	if tarefa.acao == "construir":
		return aberta(tarefa.obra) and pronta_pra_erguer(tarefa.obra)
	var n = tarefa.fonte
	if not is_instance_valid(n):
		return false
	if tarefa.acao == "obra" and not aberta(tarefa.obra):
		return false
	if n in vila.armazens.locais:
		return true
	if n in vila.lenha.pilhas:
		return solta(n)
	return pedra_leve(n) if n in vila.rotinas.reservas else vila.campos.de(n) != null and tem_no_campo(vila.campos.de(n)) > 0

# Larga o que ia fazer. Com carga nas patas, `largar`.
func desistir() -> void:
	if tarefa.is_empty():
		return
	if ceifando():
		vila.tutu.animacao.posar("")
	if levando() or ceifando():
		largar()
		return
	var s = estoque()
	if s != null:
		s.reservas.erase(eu())
	if erguendo():
		vila.tutu.animacao.posar("")
	tarefa = {}
	vila.tutu.parar()

# Lugar pra carga: o armazém ou o celeiro com vaga pra ela toda. Reserva a vaga e já toma o caminho.
func guardar(qtd: int) -> bool:
	var trigo: bool = tarefa.tipo == "trigo"
	var locais: Array = vila.celeiros.locais.keys() if trigo else vila.armazens.locais.keys()
	locais = locais.filter(func(n): return saldo_de(n).vagas() >= qtd)
	locais.sort_custom(func(a, b): return longe(a) < longe(b))
	for n in locais.slice(0, 3):
		tarefa.local = n
		var caminho := rota_ate(n, 9.0)
		if not caminho.is_empty():
			saldo_de(n).reservar_entrada(eu(), qtd)
			vila.tutu.parar()
			vila.tutu.caminho = caminho
			vila.tutu.destino = vila.rotinas.plano(n.position)
			return true
	tarefa.local = null
	return false

func saldo_de(n: Node3D) -> RefCounted:
	return vila.celeiros.saldo(n) if tarefa.tipo == "trigo" else vila.armazens.saldo(n, tarefa.tipo)

func local_de_pe() -> bool:
	return is_instance_valid(tarefa.local) and (tarefa.local in vila.armazens.locais or tarefa.local in vila.celeiros.locais)

func soltar_vaga() -> void:
	if local_de_pe():
		saldo_de(tarefa.local).entradas.erase(eu())
	tarefa.local = null

# Na fonte: só tira com o lugar da carga garantido.
func pegar() -> void:
	var n: Node3D = tarefa.fonte
	var s = estoque()
	var campo = vila.campos.de(n)
	var qtd: int = tarefa.qtd
	if s != null:
		qtd = mini(s.quantidade, s.reservas.get(eu(), 0))
	elif campo != null:
		qtd = mini(CARGA.trigo, tem_no_campo(campo))
		# O celeiro pode ter enchido no caminho: ceifa só o que cabe.
		qtd = mini(qtd, vila.celeiros.locais.values().reduce(func(m, l): return maxi(m, l.vagas()), 0))
	if qtd <= 0:
		desistir()
		return
	if tarefa.obra.is_empty() and not guardar(qtd):
		descanso = DESCANSO
		desistir()
		return
	var kit: bool = n.get_meta("kit", false)
	var fruta: bool = n.get_meta("fruta", false)
	if campo != null:
		vila.deus.tutu.comecou("comida")
		var cortado: int = mini(qtd, campo.feixes) if vila.campos.trabalhadores(campo) == 0 else 0
		campo.feixes -= cortado
		vila.campos.mostrar(campo)
		if cortado < qtd:
			tarefa.fase = "ceifando"
			tarefa.cabe = qtd
			sem_ceifar = ENTRE_CEIFAS
			tarefa.resta = LEVAR_NO_MAXIMO
			tarefa.qtd = 0
			vila.tutu.parar()
			vila.tutu.animacao.posar(POSE_DA_CEIFA)
			juntar(cortado)
		else:
			segurar(vila.lenha.criar(vila.tutu.corpo.position, qtd, false, "trigo"))
		return
	elif s == null:
		vila.remover_arvore(n)
	else:
		s.retirar(eu())
		if n in vila.lenha.pilhas:
			vila.lenha.atualizar(n)
		else:
			vila.armazens.exibir(n)
	segurar(vila.lenha.criar(vila.tutu.corpo.position, qtd, false, tarefa.tipo, kit, fruta))
	vila.deus.tutu.comecou(habito(tarefa.acao))
	if not tarefa.obra.is_empty() and not rumo():
		largar()

func segurar(pilha: MeshInstance3D) -> void:
	tarefa.fase = "levando"
	tarefa.fonte = null
	tarefa.resta = LEVAR_NO_MAXIMO
	vila.tutu.carga = pilha
	travar()

# Tudo o que está na carga é dele, e nada mais entra.
func travar() -> void:
	var s = vila.lenha.pilhas[vila.tutu.carga]
	tarefa.qtd = s.quantidade
	s.reservar(eu(), s.quantidade)
	s.limite = s.quantidade

# Trigo cortado agora: engorda o monte ao lado dele, que já é a carga.
func juntar(qtd: int) -> void:
	if qtd <= 0:
		return
	if na_pata():
		vila.lenha.pilhas[vila.tutu.carga].quantidade += qtd
		vila.lenha.atualizar(vila.tutu.carga)
	else:
		vila.tutu.carga = vila.lenha.criar(vila.tutu.corpo.position, qtd, false, "trigo")
	travar()

# Corta da mesma safra dos agricultores (campos.ceifar_com_a_mao), até encher a carga, acabar o maduro ou anoitecer.
# A pose do novelo: agachado, uma pata de cada vez rente ao chão.
const POSE_DA_CEIFA := "novelo"
func ceifar(dt: float) -> void:
	tarefa.resta -= dt
	var c = vila.campos.de(tarefa.fonte) if is_instance_valid(tarefa.fonte) else null
	var falta: int = mini(tarefa.cabe - tarefa.qtd, pode_ceifar(c)) if c != null else 0
	if c == null or c.estagio != vila.campos.DOURADO or falta <= 0 or tarefa.resta <= 0.0 or vila.rotinas.noite or not local_de_pe() \
			or (tarefa.qtd > 0 and not na_pata()):
		parar_de_ceifar()
		return
	var corpo: Node3D = vila.tutu.corpo
	var frente := Vector2(0, -1).rotated(-c.giro)
	var p: Vector2 = vila.rotinas.plano(corpo.position)
	vila.tutu.por_em(p.move_toward(na_beira(c), PASSO_NA_CEIFA * dt), rotate_toward(corpo.rotation.y, atan2(frente.x, frente.y), 6.0 * dt))
	# Primeiro as patas ficam prontas.
	if vila.tutu.animacao.peso > 0.5:
		juntar(vila.campos.ceifar_com_a_mao(c, dt * CEIFA, falta))

# Leva o que cortou; a vaga do celeiro encolhe pra isso. Sem nada, desiste.
func parar_de_ceifar() -> void:
	if not na_pata():
		desistir()
		return
	vila.tutu.animacao.posar("")
	tarefa.fase = "levando"
	tarefa.fonte = null
	tarefa.resta = LEVAR_NO_MAXIMO
	if local_de_pe():
		saldo_de(tarefa.local).reservar_entrada(eu(), tarefa.qtd)
		if not rumo():
			descanso = DESCANSO
			largar()

# A pilha volta a ser de todos.
func soltar_carga() -> MeshInstance3D:
	var pilha: MeshInstance3D = vila.tutu.carga
	var s = vila.lenha.pilhas[pilha]
	s.reservas.erase(eu())
	s.limite = vila.lenha.LIMITES[s.tipo]
	vila.tutu.carga = null
	return pilha

# Deixa cair a carga aqui mesmo.
func largar() -> void:
	soltar_vaga()
	if na_pata():
		vila.voos[soltar_carga()] = Vector3.ZERO
	vila.tutu.carga = null
	tarefa = {}
	vila.tutu.parar()

func na_pata() -> bool:
	return is_instance_valid(vila.tutu.carga) and vila.tutu.carga in vila.lenha.pilhas

func levar(dt: float) -> void:
	if not na_pata():
		# A vila comeu o que ele trazia (celeiros.comer_do_chao).
		largar()
		return
	if not tarefa.obra.is_empty() and (not aberta(tarefa.obra) or tarefa.obra.entregue[tarefa.tipo] >= tarefa.obra.custo[tarefa.tipo]):
		# Demoliram, ou ela não precisa mais: guarda num armazém.
		tarefa.obra = {}
		vila.tutu.parar()
	if tarefa.obra.is_empty() and not local_de_pe() and not guardar(vila.lenha.pilhas[vila.tutu.carga].quantidade):
		descanso = DESCANSO
		largar()
	elif tarefa.obra.is_empty() and vila.tutu.coletor.jogar(tarefa.local, dt):
		if vila.tutu.carga == null:
			var acao: String = tarefa.acao
			tarefa = {}
			vila.tutu.parar()
			# A que ia pra uma obra não é o ato que ele queria (entregar).
			if acao != "obra":
				vila.tutu.terminou(acao)
	elif tarefa.resta <= 0.0:
		descanso = DESCANSO
		largar()
	elif chegou():
		entregar()
	elif vila.tutu.caminho.is_empty() and not rumo():
		descanso = DESCANSO
		largar()

func entregar() -> void:
	var acao: String = tarefa.acao
	var tipo: String = tarefa.tipo
	var obra: Dictionary = tarefa.obra
	var local: Node3D = tarefa.local
	# A que ia pra uma obra e acabou num armazém não é o ato que ele queria: não conta nem espera lição.
	var valeu := acao != "obra" or not obra.is_empty()
	soltar_vaga()
	tarefa = {}
	var pilha := soltar_carga()
	if obra.is_empty():
		guardar_pilha(pilha, local)
	else:
		var s = vila.lenha.pilhas[pilha]
		var entra := mini(s.quantidade, obra.custo[tipo] - obra.entregue[tipo])
		obra.entregue[tipo] += entra
		vila.construcao.conferir(obra)
		sobrar(pilha, s.quantidade - entra)
	vila.som.tocar("entrega")
	vila.tutu.parar()
	if valeu:
		vila.tutu.terminou(acao)

# A pilha entra no armazém ou no celeiro; o que não couber fica no pátio ou no chão.
func guardar_pilha(pilha: MeshInstance3D, local: Node3D) -> void:
	var tipo: String = vila.lenha.pilhas[pilha].tipo
	var trazia: int = vila.lenha.pilhas[pilha].quantidade
	var sobra := 0
	if tipo == "trigo":
		sobra = vila.celeiros.saldo(local).receber(trazia)
		vila.celeiros.exibir(local)
		if sobra < trazia and not pilha.get_meta("kit", false) and not pilha.get_meta("fruta", false):
			vila.essencia.acontecer("colheita")
	else:
		sobra = vila.lenha.excedente(vila.armazens.receber(local, tipo, trazia), local, tipo)
	sobrar(pilha, sobra)

func sobrar(pilha: MeshInstance3D, sobra: int) -> void:
	vila.lenha.pilhas[pilha].quantidade = sobra
	vila.lenha.atualizar(pilha)
	if sobra > 0:
		vila.voos[pilha] = Vector3.ZERO

# --- Erguer ---------------------------------------------------------------------------------------------

func erguer() -> void:
	tarefa.fase = "erguendo"
	tarefa.resta = LEVAR_NO_MAXIMO
	poeira = 0.0
	vila.tutu.parar()
	vila.tutu.animacao.posar("construir")
	# Reabrir o save no meio não vale outra lição.
	if not tarefa.get("retomou", false):
		vila.deus.tutu.comecou("construir")

# A força dele soma com a de quem já está lá.
func martelar(dt: float) -> void:
	var o: Dictionary = tarefa.obra
	if not aberta(o) or not vila.construcao.tem_servico(o):
		desistir()
		return
	var corpo: Node3D = vila.tutu.corpo
	var d: Vector3 = o.alvo - corpo.position
	corpo.rotation.y = rotate_toward(corpo.rotation.y, atan2(d.x, d.z), 6.0 * dt)
	poeira -= dt
	if poeira <= 0.0:
		poeira = POEIRA_A_CADA
		vila.construcao.demolicao.poeira(corpo.position + Vector3(d.x, 0, d.z).limit_length(2.2) + Vector3.UP, 1.0)
	vila.construcao.trabalhar(o, dt * FORCA)
	if not aberta(o):
		desistir()
		vila.tutu.terminou("construir")

# --- Save -----------------------------------------------------------------------------------------------

# Só o que mexe no mundo: a carga nas patas ou a obra que ele ergue. Ceifando, volta já levando o que cortou. A caminho da fonte, ele esquece e escolhe de novo.
# `pilhas`: nó da pilha -> índice no save.
func dados(pilhas: Dictionary) -> Dictionary:
	if not levando() and not erguendo() and not ceifando():
		return {}
	var o: Dictionary = tarefa.obra
	var d := {acao = tarefa.acao, obra = -1, pilha = -1 if erguendo() else pilhas.get(vila.tutu.carga, -1)}
	if not o.is_empty():
		d.obra = vila.construcao.historico.find_custom(func(x): return x.modelo == o.modelo)
	elif local_de_pe():
		# Guardar o destino da carga, mesmo com mais de um depósito na ilha.
		d.local = vila.construcao.historico.find_custom(func(x): return x.modelo == tarefa.local)
	# Na pausa ou com o menu dele aberto ele não anda, e a obra demolida ou a carga comida ainda está na tarefa.
	return {} if (d.obra if erguendo() else d.pilha) < 0 else d

static func valido(d: Variant, pilhas: Array, obras: Array) -> bool:
	if not d is Dictionary or not d.get("acao") is String or not d.get("obra") is int or not d.get("pilha") is int:
		return false
	if d.obra < -1 or d.obra >= obras.size() or d.pilha < -1 or d.pilha >= pilhas.size():
		return false
	if d.obra >= 0 and obras[d.obra].tipo == "Estrada":
		return false
	if d.has("local"):
		if not d.local is int or d.local < 0 or d.local >= obras.size() or d.obra >= 0 or d.pilha < 0:
			return false
		if not obras[d.local].has("celeiro" if pilhas[d.pilha].tipo == "trigo" else "armazem"):
			return false
	if d.acao == "construir":
		return d.pilha == -1 and d.obra >= 0 and obras[d.obra].tipo not in NAO_ERGUE
	if d.pilha < 0:
		return false
	var p: Dictionary = pilhas[d.pilha]
	match d.acao:
		"comida":
			return p.tipo == "trigo" and d.obra == -1 and p.quantidade <= CARGA.trigo
		"pedra":
			return p.tipo == "pedra" and d.obra == -1 and p.quantidade <= CARGA.pedra
		"obra":
			return p.tipo != "trigo" and p.quantidade <= CARGA[p.tipo]
	return false

func restaurar(d: Dictionary, pilhas: Array) -> void:
	var o := {}
	if d.obra >= 0:
		o = vila.construcao.historico[d.obra]
		var reforma: Dictionary = vila.construcao.reforma_de(o.modelo)
		if not reforma.is_empty():
			o = reforma
	tarefa = {acao = d.acao, fase = "indo", tipo = "", qtd = 0, fonte = null, obra = o, local = null, resta = IR_NO_MAXIMO, retomou = true}
	if d.pilha >= 0:
		tarefa.tipo = vila.lenha.pilhas[pilhas[d.pilha]].tipo
		segurar(pilhas[d.pilha])
		# A vaga já precisa estar ocupada na pausa. A rota volta no primeiro passo.
		if d.has("local"):
			var local: Node3D = vila.construcao.historico[d.local].modelo
			var saldo = saldo_de(local)
			if saldo.vagas() >= tarefa.qtd:
				tarefa.local = local
				saldo.reservar_entrada(eu(), tarefa.qtd)
