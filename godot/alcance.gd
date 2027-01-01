extends RefCounted

# Até onde a mão do jogador vai (Jean e GPTÉCO, 29 dez): a área de influência da cidade dele (influencia.gd) e uma folga
# de uns metros em volta. Mais longe a mão não pega, não copia e não lança milagre; segurando algo, para ali, mas dá pra
# arremessar pra fora. Construir conta a partir da linha desenhada.
# Câmera, martelo, cartões, painéis e o carinho e o tapa no Tutu não perguntam nada aqui, e quem anda sozinho (aldeões, Tutu)
# também não. As regras vêm primeiro; depois o desenho da borda, no chão e na grama (influencia.gdshaderinc).
const Influencia = preload("res://influencia.gd")
# As suítes que não testam isto, e pegam coisa em qualquer canto da ilha, tiram o limite. O jogo nunca liga.
static var livre := false
# A mão e os milagres vão uns metros além da linha: coisa colada nela por fora não pode ficar só na vista (Jean, 30 dez).
const FOLGA := 5.0
# Construção (fora campo e estrada): basta este tanto do lote do lado de dentro da linha (Jean, 30 dez).
const NA_AREA := 0.25

var v: Node3D

func _init(vila: Node3D) -> void:
	v = vila

func vale() -> bool:
	return not livre and not v.esperando

# Dentro da linha: é o que vale pra construir e puxar estrada.
func tem(p: Vector2, folga := 0.0) -> bool:
	return not vale() or v.cidade.area().tem(p, folga)

# Onde a mão pega, solta e lança milagre.
func alcanca(p: Vector2, folga := 0.0) -> bool:
	return tem(p, FOLGA + folga)

func tem_o(n: Node3D) -> bool:
	if not is_instance_valid(n):
		return false
	return alcanca(Vector2(n.position.x, n.position.z)) or tem_campo(v.campos.em_obra.get(n, v.campos.de(n)))

# Pra plantar um campo basta um pedaço dentro da linha (Jean, 30 dez).
func tem_lote(centro: Vector2, giro: float, meia: Vector2) -> bool:
	return not vale() or v.cidade.area().toca(centro, giro, meia)

# De pé, ele se copia e se colhe inteiro se a mão alcança um pedaço.
func tem_campo(c: Variant) -> bool:
	return c != null and (not vale() or v.cidade.area().toca(c.centro, c.giro, c.meia, FOLGA))

# As outras construções podem ficar até uns 3/4 pra fora da linha.
func tem_predio(centro: Vector2, giro: float, meio: float, redondo: bool) -> bool:
	return tem(centro) or v.cidade.area().quanto(centro, giro, meio, redondo) >= NA_AREA

# --- A mão cheia para na folga ------------------------------------------------------------------------

var _preso := []
# O ponto do chão onde a mão cheia fica: o do mouse ou, longe demais, o fim da folga mais perto dele. Com trigo, ela também anda por
# cima do campo que passa da borda.
func prender(chao: Variant) -> Variant:
	if chao == null or not vale():
		return chao
	var area: RefCounted = v.cidade.area()
	var trigo: bool = v.colheita.tem_trigo()
	if _preso.size() == 4 and _preso[0] == chao and _preso[1] == area.versao and _preso[3] == trigo:
		return _preso[2]
	var p := Vector2(chao.x, chao.z)
	var fica = chao
	if not area.tem(p, FOLGA):
		var q: Vector2 = area.perto(p, FOLGA)
		if trigo:
			for c in v.campos.lista:
				if c.distancia(p) < p.distance_to(q) and tem_campo(c):
					q = c.centro + c.local(p).clamp(-c.meia, c.meia).rotated(-c.giro)
		fica = Vector3(q.x, v.relevo.altura_em(q.x, q.y), q.y)
	_preso = [chao, area.versao, fica, trigo]
	return fica

func mao_cheia() -> bool:
	return v.segurado != null or v.milagres.escolha != ""

func da_mao(chao: Variant) -> Variant:
	return prender(chao) if mao_cheia() else chao

# --- Tentou fora ---------------------------------------------------------------------------------------

const LER := 1.8
var ler_ate := -1.0
# O clique que caiu numa coisa longe demais. Arrastar puxa o mapa; soltar ali mesmo é que é tentar pegar.
var tentou: Variant = null

func sinal() -> void:
	v.som.tocar("cancelar")
	ler_ate = v.tempo + LER

func recado() -> String:
	return v.tr("ALCANCE_FORA") if v.tempo < ler_ate else ""

func soltou() -> void:
	if tentou != null and v.cursor.distance_to(tentou) <= v.toque.FOLGA:
		sinal()
	tentou = null

# --- A borda no chão -----------------------------------------------------------------------------------

# A distância até a borda numa grade do tamanho do mapa. Com 3,6 m por ponto, o erro no meio de dois pontos é de uns 10 cm.
const LADO := 128
# Daqui pra fora não precisa ser exata: é até onde a borda anda quando um templo fica pronto.
const LONGE := 40.0
# Quanto da conta cabe num quadro, em microssegundos.
const POR_QUADRO := 900
const CRESCER := 2.0
# Com a mão vazia, a borda acende em volta dela quando chega a esta distância.
const CHEGOU := 12.0
const EM_VOLTA := 34.0
const BEM := Color(1.0, 0.62, 0.16)
const NEUTRO := Color(0.78, 0.56, 0.30)
const MAL := Color(1.0, 0.20, 0.09)

var antes := PackedFloat32Array()
var agora := PackedFloat32Array()
var desenhados: Array[Vector3] = []
var versao := -1
# De 0 a 1, o quanto a borda andou de `antes` pra `agora`.
var andou := 1.0
var onda := Vector4(0, 0, 1, 0)
# A conta em andamento: {lista, saida, area (em pontos da grade), linha, pronto}.
var conta := {}
var imagens := {}
var forca := 0.0
var perto := 0.0
var perda := 0.0
# O prédio debaixo do martelo que tem conta pronta de como ficaria sem ele.
var medido: Node3D
var perdeu := false
# O prédio na mão: o círculo dele (o último que valeu, enquanto apaga) e as construções soltas que ele religaria.
var novo := Vector3.ZERO
var ganha := 0.0
var religa: Array[Vector3] = []
var religou := 0.0
var cor := NEUTRO
# A borda fica sempre à vista, bem leve (Jean, 30 dez): só o fio, com esta parte da força cheia. Combinado era 15% e 8%, mas
# na imagem ela sumia na grama.
const DE_DIA := 0.4
const DE_NOITE := 0.28
var sempre := 0.0
var onde_acende := Vector2.ZERO
# O que o shader já sabe: parada, a borda não manda nada de novo.
var dito := {}
var ultimo := -1.0

func inicio() -> float:
	return v.relevo.inicio

func passo() -> float:
	return v.relevo.passo * (v.relevo.lado - 1) / (LADO - 1)

func calcular(lista: Array[Vector3], base: PackedFloat32Array, area: Rect2i, pronto: Callable) -> void:
	conta = {lista = lista, saida = base.duplicate(), area = area, linha = area.position.y, pronto = pronto}

func adiantar(limite: int) -> void:
	var ate := Time.get_ticks_usec() + limite
	var p0 := inicio()
	var dp := passo()
	while not conta.is_empty() and Time.get_ticks_usec() < ate:
		var a: Rect2i = conta.area
		if conta.linha >= a.end.y:
			var feita := conta
			conta = {}
			feita.pronto.call(feita.saida)
			return
		for x in range(a.position.x, a.end.x):
			conta.saida[conta.linha * LADO + x] = minf(LONGE, Influencia.distancia(conta.lista, Vector2(p0 + x * dp, p0 + conta.linha * dp)))
		conta.linha += 1

# O pedaço da grade que muda quando estes círculos entram ou saem.
func pedaco(mudados: Array) -> Rect2i:
	var tudo := Rect2i()
	for c: Vector3 in mudados:
		var de := Vector2i(((Vector2(c.x, c.y) - Vector2.ONE * (c.z + LONGE + inicio())) / passo()).floor())
		var ate := Vector2i(((Vector2(c.x, c.y) + Vector2.ONE * (c.z + LONGE - inicio())) / passo()).ceil()) + Vector2i.ONE
		tudo = Rect2i(de, ate - de) if not tudo.has_area() else tudo.merge(Rect2i(de, ate - de))
	return tudo.intersection(Rect2i(0, 0, LADO, LADO))

func mostrar(nome: String, campo: PackedFloat32Array) -> void:
	var imagem := Image.create_from_data(LADO, LADO, false, Image.FORMAT_RF, campo.to_byte_array())
	imagem.convert(Image.FORMAT_RH)
	if imagens.has(nome):
		imagens[nome].update(imagem)
		return
	imagens[nome] = ImageTexture.create_from_image(imagem)
	# Meio ponto: a imagem tem um valor por vértice da grade.
	for m in materiais():
		m.set_shader_parameter(nome, imagens[nome])

func materiais() -> Array:
	return [v.paisagem.material_chao, v.paisagem.material_grama, v.paisagem.material_flor, v.paisagem.material_moita]

func por(nome: String, valor: Variant) -> void:
	if dito.get(nome) == valor:
		return
	dito[nome] = valor
	for m in materiais():
		m.set_shader_parameter(nome, valor)

# Uma construção entrou ou saiu: só o pedaço em volta dela é refeito, e a borda anda de onde estava até o lugar novo.
func refazer() -> void:
	# Uma demolição pode voltar à área já desenhada, sem iniciar outra conta.
	conta = {}
	var lista: Array[Vector3] = v.cidade.area().circulos
	versao = v.cidade.area().versao
	medido = null
	religa = []
	if agora.is_empty():
		var nova := PackedFloat32Array()
		nova.resize(LADO * LADO)
		nova.fill(LONGE)
		var ja := lista.duplicate()
		calcular(lista, nova, pedaco(lista), func(campo: PackedFloat32Array):
			desenhados = ja
			agora = campo
			# Partida nova: a área nasce na árvore e se abre. Save: já está aberta.
			andou = 0.0 if v.ciclo.simulado < 5.0 else 1.0
			antes = campo.duplicate()
			if andou == 0.0:
				for i in antes.size():
					antes[i] += Influencia.DA_PRACA
				acender_onda(lista)
			mostrar("area_antes", antes)
			mostrar("area_agora", agora)
			mostrar("area_sem", agora))
		return
	var entrou := lista.filter(func(c): return c not in desenhados)
	var saiu := desenhados.filter(func(c): return c not in lista)
	if entrou.is_empty() and saiu.is_empty():
		return
	calcular(lista, agora, pedaco(entrou + saiu), func(campo: PackedFloat32Array):
		# A anterior ainda andava: ela para onde está e segue daí.
		if andou < 1.0:
			var k := curva()
			for i in antes.size():
				antes[i] = lerpf(antes[i], agora[i], k)
		else:
			antes = agora
		agora = campo
		andou = 0.0
		desenhados = lista
		mostrar("area_antes", antes)
		mostrar("area_agora", agora)
		acender_onda(entrou if not entrou.is_empty() else saiu))

func acender_onda(quais: Array) -> void:
	var c: Vector3 = quais[0]
	var cerca := Rect2(c.x - c.z, c.y - c.z, c.z * 2, c.z * 2)
	for o: Vector3 in quais:
		cerca = cerca.merge(Rect2(o.x - o.z, o.y - o.z, o.z * 2, o.z * 2))
	var meio := cerca.get_center()
	onda = Vector4(meio.x, meio.y, cerca.size.length() * 0.5 + 25.0, 1.0)

func curva() -> float:
	return smoothstep(0.0, 1.0, andou)

# Com o martelo em cima de um prédio pronto: o que some sem ele.
func medir_perda() -> void:
	var a: Dictionary = v.construcao.demolicao.alvo if v.construcao.demolicao else {}
	var predio = a.get("predio")
	if predio == null or not is_instance_valid(predio) or not v.cidade.prontos.has(predio):
		medido = null
		return
	# A imagem `area_sem` serve às duas prévias, uma de cada vez.
	if predio == medido or not conta.is_empty() or agora.is_empty() or religou > 0.0:
		return
	medido = predio
	perdeu = false
	perda = 0.0
	var lista: Array[Vector3] = Influencia.contar(v.cidade, predio)
	var somem := desenhados.filter(func(c): return c not in lista)
	if Influencia.raio(v.cidade.prontos[predio]) == 0.0 or somem.is_empty():
		return
	calcular(lista, agora, pedaco(somem), func(campo: PackedFloat32Array):
		mostrar("area_sem", campo)
		religa = []
		perdeu = medido == predio)

# Com um prédio na mão, em lugar que vale: o que a área ganharia. O círculo dele anda com o molde e vai direto pro shader; só
# as soltas que ele religa precisam de imagem, e ela muda quando muda a lista delas.
func medir_ganho(dt: float) -> void:
	var o = v.construcao
	var raio: float = Influencia.raio(o.tipo)
	var lista: Array[Vector3] = []
	if o.molde != null and o.tipo != "Estrada" and raio > 0.0 and o.local_livre and o.molde.visible:
		lista = v.cidade.area().ganho(Vector3(o.molde.position.x, o.molde.position.z, raio))
	if not lista.is_empty():
		novo = lista[0]
	ganha = move_toward(ganha, 0.0 if lista.is_empty() else 1.0, dt / 0.2)
	var soltas := lista.slice(1)
	if not soltas.is_empty() and soltas != religa and conta.is_empty() and perda == 0.0 and not agora.is_empty():
		var todos := desenhados.duplicate()
		todos.append_array(soltas)
		calcular(todos, agora, pedaco(soltas), func(campo: PackedFloat32Array):
			mostrar("area_sem", campo)
			religa = soltas)
	religou = move_toward(religou, 1.0 if not soltas.is_empty() and soltas == religa else 0.0, dt / 0.2)

# Uma vez por quadro desenhado, no relógio real.
func desenhar() -> void:
	var dt: float = clampf(v.tempo - ultimo, 0.0, 0.1) if ultimo >= 0.0 else 0.0
	ultimo = v.tempo
	if v.esperando or v.nascendo or livre or v.paisagem == null or v.paisagem.material_moita == null:
		return
	if versao != v.cidade.area().versao:
		refazer()
	medir_perda()
	medir_ganho(dt)
	adiantar(POR_QUADRO)
	if agora.is_empty():
		return
	andou = move_toward(andou, 1.0, dt / CRESCER)
	onda.w = move_toward(onda.w, 0.0, dt / 0.6) if andou >= 1.0 else 1.0
	var chao = v.chao_do_quadro
	var vazia: bool = not mao_cheia() and v.construcao.tipo == ""
	var some: bool = perdeu and medido != null
	forca = move_toward(forca, 1.0 if mao_cheia() or some or v.construcao.tipo not in [""] + v.construcao.FERRAMENTAS else 0.0, dt / 0.25)
	var ali: bool = vazia and chao != null and v.ancora == null and (v.tempo < ler_ate or absf(Influencia.distancia(desenhados, Vector2(chao.x, chao.z))) < CHEGOU)
	perto = move_toward(perto, 1.0 if ali else 0.0, dt / 0.35)
	perda = move_toward(perda, 1.0 if some else 0.0, dt / 0.2)
	var a: float = v.deus.fracao()
	cor = cor.lerp(NEUTRO.lerp(BEM if a > 0.0 else MAL, sqrt(absf(a))), 1.0 - exp(-dt * 0.8) if v.deus.arrastado == null else 1.0)
	sempre = move_toward(sempre, 1.0, dt)
	var meio := passo() * 0.5
	por("area_mapa", Vector4(inicio() - meio, inicio() - meio, passo() * LADO, curva()))
	# De noite a mesma luz ofuscaria.
	por("area_cor", Vector3(cor.r, cor.g, cor.b) * lerpf(1.0, 0.65, v.ceu.escuro))
	por("area_forcas", Vector3(forca, perda, clampf(v.distancia / 45.0, 1.0, 3.0)))
	por("area_fio", sempre * lerpf(DE_DIA, DE_NOITE, v.ceu.escuro))
	if chao != null and perto > 0.0:
		onde_acende = Vector2(chao.x, chao.z)
	por("area_perto", Vector4(onde_acende.x, onde_acende.y, EM_VOLTA, perto))
	por("area_onda", onda)
	por("area_novo", Vector4(novo.x, novo.y, novo.z, ganha))
	por("area_religa", religou)
	por("area_liga", 1.0)
