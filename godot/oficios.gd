extends RefCounted

# Fase 4 · Rodada 4A (desenho aprovado pelo Jean em 23 dez, ideia 22): o ofício de cada aldeão.
# Agricultor, lenhador, construtor e pedreiro (Jean, 26 dez); quem ainda não tem ofício é livre. O jogador dá o ofício
# soltando o aldeão, com a mão parada, no campo, numa árvore, na obra, numa pedra ou na pedreira. Desde a 4B.1 (Jean, 23 dez) quem
# tem ofício não volta a livre: soltar em outro lugar troca, sem aviso nem custo. Arremessar nunca muda ofício.
# O ofício é da vila, não do prédio: o agricultor prefere o campo onde foi solto e atende os outros.
# Quem faz o quê fica em rotinas.distribuir.
# Reprodutor (4C): não trabalha, e só o casal dele tem filhos (familias.gd). Solto em cima de um adulto qualquer, o da
# mão ganha o ofício; se os dois podem ser um casal, já ficam juntos, senão ele procura par sozinho.

const Escala = preload("res://escala.gd")
const Marco = preload("res://marco.gd")
const LIVRE := ""
const CUIDADOR := "cuidador"
const AGRICULTOR := "agricultor"
const LENHADOR := "lenhador"
const CONSTRUTOR := "construtor"
const PEDREIRO := "pedreiro"
const REPRODUTOR := "reprodutor"
# A lista de ofícios do jogo. Os painéis, a conta e o modo automático saem dela: um ofício novo entra aqui e nas tabelas
# de baixo e aparece sozinho, em 0%, quando o conhecimento dele (`exige`) for liberado (Jean, 28 dez).
static var TODOS := [AGRICULTOR, LENHADOR, CONSTRUTOR, PEDREIRO, REPRODUTOR]
# A partida nova, na ordem dos moradores (repartir). Quem passa daqui, até 16, começa livre.
const NO_COMECO := [AGRICULTOR, LENHADOR, CONSTRUTOR, AGRICULTOR, LENHADOR, CONSTRUTOR, AGRICULTOR, LENHADOR, CONSTRUTOR, REPRODUTOR, REPRODUTOR, PEDREIRO]
static var NOMES := {LIVRE: "OFICIO_LIVRE", AGRICULTOR: "OFICIO_AGRICULTOR", LENHADOR: "OFICIO_LENHADOR", CONSTRUTOR: "OFICIO_CONSTRUTOR", PEDREIRO: "OFICIO_PEDREIRO", REPRODUTOR: "OFICIO_REPRODUTOR"}
const VIRA := {AGRICULTOR: "OFICIO_VIRA_AGRICULTOR", LENHADOR: "OFICIO_VIRA_LENHADOR", CONSTRUTOR: "OFICIO_VIRA_CONSTRUTOR", PEDREIRO: "OFICIO_VIRA_PEDREIRO", REPRODUTOR: "OFICIO_VIRA_REPRODUTOR"}
const JA_E := {AGRICULTOR: "OFICIO_JA_AGRICULTOR", LENHADOR: "OFICIO_JA_LENHADOR", CONSTRUTOR: "OFICIO_JA_CONSTRUTOR", PEDREIRO: "OFICIO_JA_PEDREIRO", REPRODUTOR: "OFICIO_JA_REPRODUTOR"}
# Uniforme (aparencia.gd): palha, gorro, boné, lenço amarrado; o livre e o reprodutor andam sem chapéu.
const CHAPEU := {LIVRE: 0, AGRICULTOR: 1, LENHADOR: 3, CONSTRUTOR: 2, PEDREIRO: 4, REPRODUTOR: 0}
# Conhecimento do deus que libera o ofício ("" ou ausente = desde o começo), a mesma regra das fichas de construção.
# Sem ele o ofício não aparece no painel, nem apagado, e soltar aldeão não o dá (Jean, 23 dez).
static var exige := {}
static var COR := {AGRICULTOR: "OuroForte", LENHADOR: "Folha", CONSTRUTOR: "Safira", PEDREIRO: "Rocha", REPRODUTOR: "Rosa"}
# Símbolo nos painéis: lados e raio do polígono (24 lados é o círculo). O do reprodutor é um coração.
static var FORMA := {AGRICULTOR: [24, 9.0], LENHADOR: [3, 11.0], CONSTRUTOR: [4, 11.0], PEDREIRO: [6, 10.0]}
# Lenhador (4B.1): basta uma árvore em pé, apontada pela mão ou com o tronco a até 2,5 m do dedo, também na beira da
# rua. Pedreiro: o mesmo, com uma pedra. Obra: até 1,5 m do lote (ou do traçado da estrada).
const PERTO_DA_FONTE := 2.5
# Apontando a copa, o chão debaixo do mouse fica atrás da árvore: até esta distância vale conferir a linha da câmera.
const ATRAS_DA_ARVORE := 16.0
const FOLGA_DA_OBRA := 1.5
# Em cima de alguém: apontado pela mão ou a esta distância do dedo. Campo, árvore e obra vencem: neles sempre há gente.
const PERTO_DE_ALGUEM := 0.7
# Quem não é construtor rende 40% numa obra, e só um por obra que não tem construtor.
const RITMO_DO_AJUDANTE := 0.4
# Quem, sem serviço no próprio ofício, só leva material pras obras e nunca ergue (Jean, 28 dez): rotinas.so_carrega. Ofício
# novo com a mesma regra entra aqui.
static var SO_CARREGAM := [AGRICULTOR, PEDREIRO]
# A construção do Livro da Criação que assume o painel (catalogo.gd).
const CASA := "Casa de Ofícios"

var v: Node3D
var marco: Node3D
# O mural (só mostra) e a Casa de Ofícios (dá e troca), com o prédio dela quando está de pé.
var painel
var gestao
var automatico = preload("res://automatico.gd").new()
var casa: Node3D
# As faces do prédio da Casa, pra o clique valer só em cima dela, e não na rua encostada.
var faces_da_casa: TriangleMesh
var casa_das_faces: Node3D
var espera := preload("res://espera_de_dica.gd").new()

func _init(vila: Node3D) -> void:
	v = vila
	automatico.v = vila

# Mecânica liberada? Na campanha, sempre. A ilha introdutória ensina aos poucos.
func liberado() -> bool:
	return v.deus.sabe("oficios")

func conhecido(oficio: String) -> bool:
	var preciso: String = exige.get(oficio, "")
	return preciso == "" or preciso in v.deus.conhecimentos

# --- Dar e tirar -----------------------------------------------------------------------------------

func dar(m, oficio: String, campo = null, pedreira = null) -> void:
	if not pode(m, oficio):
		return
	m.campo_preferido = campo if oficio == AGRICULTOR else null
	m.obra_pedida = {}
	# A vaga da pedreira só se perde mudando de ofício: solto numa pedra da ilha, ele continua com a dele.
	if oficio != PEDREIRO:
		v.pedreiras.largar(m)
	elif pedreira != null and m.pedreira == null:
		v.pedreiras.fixar(m, pedreira)
	if m.oficio == oficio:
		return
	m.oficio = oficio
	m.oficio_desde = v.familias.agora()
	v.Aparencia.vestir(m.corpo, CHAPEU[oficio])
	m.estilo = CHAPEU[oficio]
	# Só agricultor planta: larga o campo na hora. Quem já leva trigo, madeira ou pedra termina a entrega.
	if m.campo and oficio != AGRICULTOR and not m.socorro and m.trigo == 0 and m.estado in ["lavoura", "lavrar"]:
		m.esperar()
	# Só pedreiro trabalha na pedreira: quem já tem pedra nas costas entrega.
	if oficio != PEDREIRO and m.fonte in v.pedreiras.locais:
		m.esperar()
	if oficio != LIVRE and m.cuida != null:
		v.creches.retirar(m)
	# Quem ganhou trabalho não reza mais: sai do templo já.
	if m.estado in ["templo", "subir", "rezar"] and not v.rotinas.reza(m):
		m.esperar()
	# O reprodutor larga o serviço na hora; com carga, termina a entrega.
	if oficio == REPRODUTOR and m.carga == 0 and m.madeira == 0 and m.trigo == 0 and not m.frete.get("retirado", false) and (m.fonte or m.campo or not m.obra.is_empty()):
		m.esperar()

# 4F: o idoso só fica no campo.
static func pode(m, oficio: String) -> bool:
	return not m.idoso or oficio in [LIVRE, AGRICULTOR]

# Só adultos (4B): criança não tem ofício nem conta como livre. Idoso conta no campo ou na creche.
func contar() -> Dictionary:
	var n := {LIVRE: 0}
	for oficio in TODOS:
		n[oficio] = 0
	for m in v.rotinas.moradores:
		if m.cuida != null:
			n[CUIDADOR] = n.get(CUIDADOR, 0) + 1
		elif not m.crianca and (not m.idoso or m.oficio != LIVRE):
			n[m.oficio] += 1
	return n

# Quantos agricultores a vila tem, com o idoso valendo o que rende.
func bracos_no_campo() -> float:
	var soma := 0.0
	for m in v.rotinas.moradores:
		if m.oficio == AGRICULTOR and not m.crianca:
			soma += v.rotinas.Velhice.RITMO if m.idoso else 1.0
	return soma

# O nome no feminino quando é mulher (chave com _F). "Livre" serve para os dois.
func nome(tabela: Dictionary, oficio: String, m) -> String:
	return tr(tabela[oficio] + ("_F" if m.mulher and oficio != LIVRE else ""))

# Quem é o aldeão apontado: o ofício, e a idade se já é idoso.
func texto_da_pessoa(m) -> String:
	if m.cuida != null:
		return tr("OFICIO_CUIDADOR")
	if not m.idoso:
		return nome(NOMES, m.oficio, m)
	var idoso := tr("IDOSA" if m.mulher else "IDOSO")
	return idoso if m.oficio == LIVRE else nome(NOMES, m.oficio, m) + "  •  " + idoso.to_lower()

func texto_da_crianca(m) -> String:
	return tr("CRIANCA_MENINA" if m.mulher else "CRIANCA_MENINO") % v.familias.minutos_ate_crescer(m)

func de(corpo: Node3D):
	for m in v.rotinas.moradores:
		if m.corpo == corpo:
			return m
	return null

# O que aconteceria se o aldeão fosse solto aqui: {oficio, campo ou obra}, ou vazio (mantém o que tem).
# Com dois sentidos no mesmo lugar, vale o mais perto do dedo.
# `quem`: o aldeão da mão. Com ele, soltar em cima de outro adulto também é um lugar: {oficio = REPRODUTOR, pessoa}.
func lugar_de(chao: Variant, quem = null) -> Dictionary:
	if chao == null or not liberado() or no_marco(chao):
		return {}
	var q := Vector2(chao.x, chao.z)
	var melhor := {}
	var perto := INF
	if conhecido(CONSTRUTOR):
		for o in v.construcao.obras:
			var d := distancia_da_obra(o, q)
			if d <= FOLGA_DA_OBRA and d < perto:
				perto = d
				melhor = {oficio = CONSTRUTOR, obra = o}
	if conhecido(AGRICULTOR):
		for c in v.campos.lista:
			var d: float = c.distancia(q)
			if d <= 0.5 and d < perto:
				perto = d
				melhor = {oficio = AGRICULTOR, campo = c}
	for oficio in [LENHADOR, PEDREIRO]:
		if conhecido(oficio) and perto > 0.0:
			var d := distancia_da_fonte(chao, oficio == PEDREIRO)
			if d < perto:
				perto = d
				melhor = {oficio = oficio}
	if conhecido(PEDREIRO) and perto > 0.0:
		var p: Dictionary = v.pedreiras.perto_de(chao, FOLGA_DA_OBRA)
		if not p.is_empty() and p.d < perto:
			perto = p.d
			melhor = {oficio = PEDREIRO, pedreira = p.no}
	if melhor.is_empty() and quem != null and conhecido(REPRODUTOR):
		var pessoa = pessoa_em(chao, quem)
		if pessoa != null:
			melhor = {oficio = REPRODUTOR, pessoa = pessoa}
	return melhor

# O adulto apontado pela mão, ou o mais perto do dedo.
func pessoa_em(chao: Vector3, quem):
	var olho: Vector3 = v.camera.global_position
	var melhor = null
	var perto := PERTO_DE_ALGUEM
	for m in v.rotinas.moradores:
		if m == quem or m.crianca or not m.corpo.visible or not disponivel(m):
			continue
		var p: Vector3 = m.corpo.global_position
		if absf(p.x - chao.x) > ATRAS_DA_ARVORE or absf(p.z - chao.z) > ATRAS_DA_ARVORE:
			continue
		var d := Vector2(p.x - chao.x, p.z - chao.z).length()
		var local: Transform3D = m.corpo.global_transform.affine_inverse()
		var toque = v.caixas[m.corpo].intersects_segment(local * olho, local * chao)
		if toque != null:
			# Dois na mesma linha da câmera: vale o da frente, que é o que se vê.
			d = (m.corpo.global_transform * toque).distance_to(olho) - 100000.0
		if d < perto:
			perto = d
			melhor = m
	return melhor

func distancia_da_obra(o: Dictionary, q: Vector2) -> float:
	if o.tipo == "Estrada":
		return maxf(0.0, v.construcao.distancia_da_trilha(q, o.trilha) - v.construcao.MEIA_LARGURA)
	var ficha = v.construcao.fichas[o.tipo]
	var ate: float = v.construcao.ate_o_quadrado(q, v.rotinas.plano(o.modelo.position), o.modelo.rotation.y, Vector2.ZERO if ficha.redondo else Vector2.ONE * ficha.raio_mundo())
	return maxf(0.0, ate - ficha.raio_mundo()) if ficha.redondo else ate

# Até a árvore em pé (ou a pedra) mais perto do dedo: zero se a mão aponta pra ela, INF se não há nenhuma ao alcance. Em
# cima de prédio, só vale apontar pra ela mesma.
func distancia_da_fonte(chao: Vector3, pedra: bool) -> float:
	var q := Vector2(chao.x, chao.z)
	var olho: Vector3 = v.camera.global_position
	var no_predio: bool = v.fixos.any(func(f: Rect2): return f.has_point(q))
	var perto := INF
	for a: Node3D in v.rotinas.reservas:
		if absf(a.position.x - q.x) > ATRAS_DA_ARVORE or absf(a.position.z - q.y) > ATRAS_DA_ARVORE:
			continue
		if a.scene_file_path.ends_with("/pedra.glb") != pedra or a in v.lenha.caidas or a in v.voos or a == v.segurado or a == v.tutu.carga:
			continue
		var local := a.global_transform.affine_inverse()
		if a in v.caixas:
			# A caixa sem os cantos: a copa é redonda.
			var copa: AABB = v.caixas[a]
			var canto := Vector3(copa.size.x, 0, copa.size.z) * 0.15
			if AABB(copa.position + canto, copa.size - canto * 2).intersects_segment(local * olho, local * chao) != null:
				return 0.0
		var d := q.distance_to(Vector2(a.position.x, a.position.z))
		if d <= PERTO_DA_FONTE and not no_predio:
			perto = minf(perto, d)
	return perto

# Prévia com o aldeão na mão: o que ele vira se for solto agora. Com a mão em movimento, nada (seria arremesso).
func previa(corpo: Node3D, chao: Variant) -> String:
	var m = de(corpo)
	if m == null or not v.mao_parada():
		return ""
	var lugar := lugar_de(chao, m)
	if m.crianca:
		return texto_da_crianca(m) + ("" if lugar.is_empty() else tr("CRIANCA_NAO_TRABALHA"))
	if lugar.is_empty():
		return texto_da_pessoa(m)
	if not pode(m, lugar.oficio):
		return texto_da_pessoa(m) + tr("IDOSO_NAO_PODE")
	if lugar.oficio == REPRODUTOR:
		return previa_do_par(m, lugar.pessoa)
	return nome(JA_E if m.oficio == lugar.oficio else VIRA, lugar.oficio, m)

# Quem está na mão vira reprodutor de qualquer jeito; o texto diz se já sai um casal, ou por que ele vai procurar outro.
func previa_do_par(m, outro) -> String:
	var ele := nome(JA_E if m.oficio == REPRODUTOR else VIRA, REPRODUTOR, m)
	if m.par != null:
		return ele + tr("PAR_JA_TEM")
	var motivo: String = v.familias.impedimento(m, outro)
	if motivo == "":
		return ele + tr("PAR_FORMA_COM_ELA" if outro.mulher else "PAR_FORMA_COM_ELE")
	return ele + tr({"SEXO": "PAR_NAO_SEXO", "PAR": "PAR_NAO_PAR", "IDOSO": "PAR_NAO_IDOSO", "PARENTE": "PAR_NAO_PARENTE"}[motivo])

# Solto com a mão parada (avora.largar). O corpo ainda vai pousar; o trabalho começa logo depois.
func soltar(corpo: Node3D, chao: Variant) -> void:
	var m = de(corpo)
	var lugar := lugar_de(chao, m)
	if m == null or m.crianca or lugar.is_empty() or not pode(m, lugar.oficio):
		return
	var mudou: bool = m.oficio != lugar.oficio
	dar(m, lugar.oficio, lugar.get("campo"), lugar.get("pedreira"))
	if lugar.has("pessoa") and m.par == null and v.familias.impedimento(m, lugar.pessoa) == "":
		v.familias.formar(m, lugar.pessoa)
		mudou = true
	m.obra_pedida = lugar.get("obra", {})
	m.recem = true
	da_mao(m)
	if mudou:
		v.som.tocar("entrega")

# --- Casa de Ofícios ---------------------------------------------------------------------------

# Com ela de pé, o painel (ui/painel_casa.gd) dá e troca ofícios de longe. Antes dela, só a mão (Jean, 23 dez).
func pode_gerir() -> bool:
	return casa != null and liberado()

# O martelo levou a casa: o painel some; o conhecimento fica.
func fechar_casa() -> void:
	gestao.fechar()
	casa = null
	casa_das_faces = null

func disponivel(m) -> bool:
	return m.corpo != v.segurado and m.corpo != v.tutu.carga and m.corpo not in v.voos

# Quem sai do ofício `de` pro `oficio`: o mais perto do trabalho novo, de preferência sem nada nas mãos. Sem ninguém, `motivo`
# diz se faltou gente ou par, e `fora`, por que cada um que é desse ofício não serve: {motivo: quantos} (nao_serve).
# `serve`: um filtro a mais (o automático não tira quem está trabalhando).
func candidato(oficio: String, de := LIVRE, serve := Callable()) -> Dictionary:
	var aptos := []
	var sem_par := false
	var fora := {}
	for m in v.rotinas.moradores:
		if m.crianca or m.idoso or m.cuida != null or m.oficio != de or (serve.is_valid() and not serve.call(m)):
			continue
		var porque := nao_serve(m, oficio)
		if porque == "":
			aptos.append(m)
			continue
		fora[porque] = fora.get(porque, 0) + 1
		sem_par = sem_par or porque not in ["MAO", "TUTU", "AR"]
	var melhor = null
	var menor := INF
	var onde := onde_trabalha(oficio) if not aptos.is_empty() else Vector3.ZERO
	# Do mineiro, sai primeiro quem não tem vaga na pedreira; o último de fora fica, e sai um com vaga.
	var de_fora: int = 0 if de != PEDREIRO else v.rotinas.moradores.filter(func(m): return m.oficio == PEDREIRO and m.pedreira == null).size()
	for m in aptos:
		var d: float = m.corpo.position.distance_to(onde) + 1000.0 * servico(m)
		if de == PEDREIRO and (m.pedreira == null) == (de_fora <= 1):
			d += 10000.0
		if d < menor:
			menor = d
			melhor = m
	return {quem = melhor, motivo = "" if melhor != null else ("par" if sem_par else "gente"), fora = fora}

# Por que este adulto não pode entrar no ofício agora ("" = pode). Os textos são CASA_LIVRE_... (ui/textos.csv).
func nao_serve(m, oficio: String) -> String:
	if m.corpo == v.segurado:
		return "MAO"
	if m.corpo == v.tutu.carga:
		return "TUTU"
	if m.corpo in v.voos:
		return "AR"
	if oficio != REPRODUTOR:
		return ""
	# O reprodutor sai já com par: só ganha esse ofício quem tem com quem formar um casal novo.
	if v.familias.com_reprodutor(m):
		return "CASAL"
	if m.luto_ate > v.familias.agora():
		return "LUTO"
	if m.par != null or v.familias.melhor_par(m) != null:
		return ""
	var solteiros: Array = v.rotinas.moradores.filter(func(x): return x != m and not x.crianca and not x.idoso and x.mulher != m.mulher and x.par == null)
	if solteiros.is_empty():
		return "SOLTEIRO"
	return "PARENTE" if solteiros.all(func(x): return v.familias.parentes(m, x)) else "ESPERA"

# O + do painel: um adulto livre entra no ofício. Devolve o motivo se não deu.
func mais(oficio: String) -> String:
	return transferir(LIVRE, oficio)

# Tira um do ofício `de` e põe no `oficio`. Quem leva carga termina a entrega; quem só ia ou trabalhava larga na hora.
func transferir(de: String, oficio: String) -> String:
	if not conhecido(oficio):
		return tr("OFICIO_NAO_LIBERADO")
	if not pode_gerir():
		return tr("OFICIOS_SEM_CASA")
	var c := candidato(oficio, de)
	if c.quem == null:
		if de == LIVRE:
			return tr("OFICIOS_SEM_PAR" if c.motivo == "par" else "OFICIOS_SEM_LIVRE")
		return tr("OFICIOS_TROCA_SEM_PAR" if c.motivo == "par" else "OFICIOS_TROCA_SEM_GENTE")
	trocar(c.quem, oficio)
	da_mao(c.quem)
	return ""

func trocar(m, oficio: String) -> void:
	if m.oficio != LIVRE and servico(m) in [1, 2]:
		m.esperar()
	dar(m, oficio)
	if oficio == REPRODUTOR and m.par == null:
		v.familias.formar(m, v.familias.melhor_par(m))

# O jogador escolheu: por um dia o automático não mexe nele.
func da_mao(m) -> void:
	m.da_mao_ate = v.familias.agora() + automatico.DA_MAO

# 0 à toa, 1 indo ou esperando, 2 trabalhando, 3 levando carga.
func servico(m) -> int:
	if m.carga > 0 or m.madeira > 0 or m.trigo > 0 or m.frete.get("retirado", false):
		return 3
	if m.estado in ["trabalhar", "construir", "lavrar"]:
		return 2
	return 1 if m.fonte or m.campo or not m.obra.is_empty() else 0

func onde_trabalha(oficio: String) -> Vector3:
	var centro: Vector3 = v.patio_da_vila()
	match oficio:
		AGRICULTOR:
			# Conta uma vez só: `campos.trabalhadores` passa pela vila inteira a cada campo.
			var gente := {}
			for m in v.rotinas.moradores:
				if m.campo:
					gente[m.campo] = gente.get(m.campo, 0) + 1
			var melhor = null
			for c in v.campos.lista:
				if melhor == null or gente.get(c, 0) < gente.get(melhor, 0):
					melhor = c
			if melhor != null:
				return Vector3(melhor.centro.x, centro.y, melhor.centro.y)
		CONSTRUTOR:
			if not v.construcao.obras.is_empty():
				return v.construcao.obras[0].alvo
	return centro

# --- Começo ------------------------------------------------------------------------------------------

# Partida nova com 16: 3 agricultores, 3 lenhadores, 3 construtores, 2 reprodutores, 1 pedreiro (Jean, 27 dez) e 4 livres.
# Com mais gente (testador de FPS), a mesma proporção. Ofício ainda não liberado não é dado: a parte dele fica livre.
func repartir() -> void:
	var lista: Array = v.rotinas.moradores.filter(func(m): return not m.crianca)
	for i in lista.size():
		var k := i % 16
		var oficio: String = NO_COMECO[k] if k < NO_COMECO.size() else LIVRE
		dar(lista[i], oficio if conhecido(oficio) else LIVRE)

# --- Marco da praça ----------------------------------------------------------------------------------
# Na tela ele é o mural da vila (modelo em marco.gd).

const MEIO_LOTE := 0.45
const ALCANCE := 1.3
const ALTURA := Marco.ALTURA

# O mural é uma construção do jogador (catalogo.gd). Nulo enquanto não houver.
func por_marco(n: Node3D) -> void:
	marco = n
	if n == null:
		painel.fechar()
	elif marco:
		marco.visible = liberado()

# O dedo aponta para o marco (o mural na linha da câmera) ou para o chão junto dele.
func no_marco(chao: Variant) -> bool:
	if marco == null or chao == null or not marco.visible:
		return false
	if Vector2(chao.x - marco.position.x, chao.z - marco.position.z).length() <= ALCANCE:
		return true
	var caixa := AABB(marco.position - Vector3(0.7, 0, 0.7), Vector3(1.4, ALTURA, 1.4))
	return caixa.intersects_segment(v.camera.global_position, chao) != null

func clicar(chao: Variant) -> bool:
	if not liberado():
		return false
	if no_marco(chao):
		painel.alternar()
	elif na_casa(chao):
		gestao.alternar()
	else:
		return false
	return true

func na_casa(chao: Variant) -> bool:
	if casa == null or chao == null:
		return false
	var c = v.construcao
	return c.mira_no_lote(casa, c.fichas[CASA].raio, false, chao) != null and c.predio_no_raio(chao) == casa and no_modelo(chao)

func no_modelo(chao: Vector3) -> bool:
	if casa_das_faces != casa:
		casa_das_faces = casa
		var todas := PackedVector3Array()
		for parte: MeshInstance3D in casa.find_children("*", "MeshInstance3D", true, false):
			todas.append_array((casa.global_transform.affine_inverse() * parte.global_transform) * parte.mesh.get_faces())
		faces_da_casa = TriangleMesh.new()
		faces_da_casa.create_from_faces(todas)
	var olho := casa.to_local(v.camera.global_position)
	# Passa um pouco do chão: o ponto apontado pode cair bem na base.
	var fim := casa.to_local(chao)
	return not faces_da_casa.intersect_segment(olho, fim + (fim - olho).normalized() * 0.3).is_empty()

# Texto do que está sob a mão livre: o marco, ou o ofício do aldeão apontado.
func dica(chao: Variant, corpo: Node3D, cursor: Vector2, dt: float) -> String:
	if not liberado():
		return ""
	var alvo = corpo if corpo != null and v.e_aldeao(corpo) else null
	if corpo == null:
		alvo = marco if no_marco(chao) else (casa if na_casa(chao) else null)
	if not espera.pronta(alvo, cursor, dt):
		return ""
	if marco and alvo == marco:
		return tr("MARCO_DICA")
	if alvo == casa:
		return tr("CASA_DE_OFICIOS_DICA")
	var m = de(alvo)
	if m == null:
		return ""
	return (texto_da_crianca(m) if m.crianca else texto_da_pessoa(m) + v.familias.texto_do_par(m)) + v.sono.texto(m)
