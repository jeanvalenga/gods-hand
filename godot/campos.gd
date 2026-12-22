extends RefCounted

# Fase 3 · Rodada 3C (plano aprovado pelo Jean em 22 dez): campo de trigo.
# Cada campo cresce sozinho em três estágios, com um relógio só dele: broto (3 min), verde (3 min) e
# dourado (pronto, espera a colheita). Cresce de dia e de noite, no tempo da simulação (parado em pausa,
# mais rápido em 2× e 3×). Uma chuva por safra completa o estágio em que ele está. Plantio, colheita e
# entrega no celeiro são da 3D; o consumo, da 3E. Nesta rodada o campo pronto já nasce semeado (a obra
# faz o preparo) e o dourado fica esperando.
#
# Os três campos do mapa viram campos de verdade, cada um num estágio: o mais perto do celeiro inicial
# começa dourado, o do meio no começo do verde e o mais longe no começo do broto. Eles não saem com o
# martelo (como o celeiro inicial). Os construídos são prédios do catálogo ("Campo", aba Vegetação):
# obra de 2 madeiras, salvam pela obra e saem com o martelo.
#
# O campo não bloqueia a passagem (aldeões, Tutu, árvores e pedras passam por cima, como antes) e não é
# sólido para a física. Ele só impede casas, estradas e árvores novas em cima (construcao.livre).
# As plantas de cada campo são uma MultiMesh só, trocando de malha por estágio.

const Catalogo = preload("res://catalogo.gd")
const TIPO := "Campo"
enum {BROTO, VERDE, DOURADO}
const NOME_DO_ESTAGIO := ["CAMPO_BROTO", "CAMPO_VERDE", "CAMPO_DOURADO"]
# Segundos de simulação em cada estágio antes do próximo (ideia 18). Dourado espera a colheita.
const DURACAO := [180.0, 180.0]
# Números de referência para o painel (ideia 18, a calibrar na 3D e 3E): 0,30 de comida por m² por
# safra; uma vaga por 30 m² (mínimo 1, máximo 5); preparo e colheita levam 2,7 s de trabalho por m²
# cada (270 s por 100 m²); cada morador come 0,25 por minuto.
const COMIDA_POR_M2 := 0.30
const M2_POR_VAGA := 30.0
const MAX_VAGAS := 5
const TRABALHO_POR_M2 := 2.7
const CONSUMO_POR_MINUTO := 0.25
# Chuva: vale para o campo que tem algum pedaço a até 10 m do centro dela (o alcance do apagar fogo).
const ALCANCE_DA_CHUVA := 10.0
# Campos do mapa no plano da cidade (u, v) com meia largura e meia profundidade. São os mesmos nos dois
# mapas; antes da 3C eram só enfeite e ficavam fixos em construcao.livre.
const DO_MAPA := [Vector2(-44, -17), Vector2(44, 17), Vector2(-15, 25)]
const MEIA_DO_MAPA := Vector2(4.8, 4.5)
const GIRO_DO_MAPA := 0.55
const ESPERA := 0.4

class Campo:
	var no: Node3D
	var centro: Vector2
	var giro: float
	var meia: Vector2
	var estagio := BROTO
	var tempo := 0.0
	var chuva := false
	var inicial := false
	var plantas: MultiMeshInstance3D
	# Altura do chão no espaço do campo (x, z -> y). As plantas (e a terra dos campos do mapa) são
	# montadas no primeiro passo da simulação, quando o chão já responde ao raio.
	var relevo: Callable
	var terra_no_relevo := false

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
var iniciais: Array[Campo] = []
# Campos em obra (modelo da obra -> Campo, sem plantas; a chave é o nó, porque o dicionário da obra
# muda a cada passo). Ocupam o chão como os prontos: casa, estrada e árvore não
# entram, outro campo pode encostar, e não bloqueiam a passagem nem entram nos fixos.
var em_obra := {}
# Encaixe do molde: a menos disso da borda de outro campo, o molde gruda nela, alinhado.
const ENCAIXE := 1.5
var apontado: Campo
var inicio := Vector2.ZERO
var espera := 0.0
static var malhas := []

func _init(vila: Node3D) -> void:
	v = vila

# --- Contas ---------------------------------------------------------------------------------------

static func vagas(area: float) -> int:
	return clampi(floori(area / M2_POR_VAGA), 1, MAX_VAGAS)

static func comida_da_safra(area: float) -> int:
	return roundi(area * COMIDA_POR_M2)

# Minutos de uma safra com a equipe completa: crescer + preparar + colher (sem noite, chuva nem viagem).
static func minutos_da_safra(area: float) -> float:
	var trabalho := 2.0 * TRABALHO_POR_M2 * area / vagas(area)
	return (DURACAO[0] + DURACAO[1] + trabalho) / 60.0

# Quantos moradores ele sustenta com a equipe completa, arredondando pra baixo.
static func alimenta(area: float) -> int:
	return floori(comida_da_safra(area) / minutos_da_safra(area) / CONSUMO_POR_MINUTO)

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
		if c.estagio >= DOURADO:
			continue
		c.tempo += dt
		while c.estagio < DOURADO and c.tempo >= DURACAO[c.estagio]:
			c.tempo -= DURACAO[c.estagio]
			mudar(c, c.estagio + 1)

# Uma chuva por safra completa o estágio atual: o campo passa pro próximo no começo. Devolve quantos
# campos ela adiantou. Chamado a cada passo enquanto a chuva cai; o campo só conta uma vez.
func chover(centro: Vector3) -> int:
	var p := Vector2(centro.x, centro.z)
	var adiantados := 0
	for c in lista:
		if c.chuva or c.estagio >= DOURADO or c.distancia(p) > ALCANCE_DA_CHUVA:
			continue
		c.chuva = true
		c.tempo = 0.0
		mudar(c, c.estagio + 1)
		adiantados += 1
	return adiantados

func mudar(c: Campo, estagio: int) -> void:
	c.estagio = clampi(estagio, BROTO, DOURADO)
	if c.estagio == DOURADO:
		c.tempo = 0.0
	if c.plantas:
		c.plantas.multimesh.mesh = malha(c.estagio)

# Nova safra (a 3D chama depois da colheita e do plantio): volta ao broto e a chuva vale de novo.
func semear(c: Campo) -> void:
	c.tempo = 0.0
	c.chuva = false
	mudar(c, BROTO)

# --- Campos do mapa e construídos -----------------------------------------------------------------

# Os três campos do mapa, chamados pela ilha (avora.preparar_ilha) depois do celeiro inicial. O modelo
# antigo (enfeite) sai; cada um ganha terra e plantas no relevo.
func criar_iniciais() -> void:
	var antigo := v.get_node_or_null("Campo") as Node3D
	if antigo:
		antigo.hide()
	var c = preload("res://construcao.gd")
	for k in DO_MAPA.size():
		var centro: Vector2 = c.CENTRO + DO_MAPA[k].rotated(-GIRO_DO_MAPA)
		var n := Node3D.new()
		n.name = "CampoDoMapa%d" % k
		# A altura certa vem no primeiro passo (montar); até lá, a do depósito.
		n.position = Vector3(centro.x, v.get_node("Deposito").position.y, centro.y)
		n.rotation.y = GIRO_DO_MAPA
		v.add_child(n)
		var relevo := func(x: float, z: float) -> float:
			var q: Vector3 = n.transform * Vector3(x, 0, z)
			var s = v.solo_em(q)
			return (s.y if s != null else n.position.y) - n.position.y
		var campo := registrar(n, centro, GIRO_DO_MAPA, MEIA_DO_MAPA, relevo)
		campo.inicial = true
		campo.terra_no_relevo = true
		iniciais.append(campo)
	estagios_iniciais()

# Mais perto do celeiro inicial: dourado; o do meio, começo do verde; o mais longe, começo do broto.
func estagios_iniciais() -> void:
	var ordem := iniciais.duplicate()
	var celeiro: Node3D = v.celeiros.inicial if v.celeiros.inicial else v.get_node_or_null("Celeiro")
	if celeiro:
		var alvo := Vector2(celeiro.position.x, celeiro.position.z)
		ordem.sort_custom(func(a: Campo, b: Campo): return a.distancia(alvo) < b.distancia(alvo))
	var estagios := [DOURADO, VERDE, BROTO]
	for i in ordem.size():
		var c: Campo = ordem[i]
		c.tempo = 0.0
		c.chuva = false
		mudar(c, estagios[mini(i, estagios.size() - 1)])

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

# Demolição pelo martelo: sai da lista (as plantas afundam com o nó).
func remover(n: Node3D) -> void:
	var c := de(n)
	if c and not c.inicial:
		lista.erase(c)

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

# O retângulo invade algum campo (pronto ou em obra)? Campo com campo pode encostar (tolerância de 5 cm);
# para casa, `folga` afasta.
func invade(centro: Vector2, giro: float, meia: Vector2, folga := 0.0) -> bool:
	for c: Campo in todos():
		if sobrepoe(centro, giro, meia + Vector2.ONE * folga, c.centro, c.giro, c.meia, 0.05):
			return true
	return false

# Molde de campo perto de outro campo: gruda na borda dele, com o mesmo giro (ou girado de 90°), e
# alinhado com ele se a ponta estiver a menos de ENCAIXE. Devolve [centro, giro] ou null.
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
			melhor = [c.centro + novo.rotated(-c.giro), c.giro]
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
	if c != apontado or inicio.distance_to(cursor) > 5:
		apontado = c
		inicio = cursor
		espera = 0
	if c == null:
		return ""
	espera += dt
	if espera < ESPERA:
		return ""
	return texto(c)

func texto(c: Campo) -> String:
	var partes := PackedStringArray([tr("CAMPO_DE_TRIGO"), tr(NOME_DO_ESTAGIO[c.estagio])])
	if c.estagio >= DOURADO:
		partes.append(tr("CAMPO_PRONTO"))
	else:
		partes.append(tr("CAMPO_COLHE_EM") % maxi(1, ceili(falta_para_colher(c) / 60.0)))
	# Ninguém trabalha no campo até a 3D (plantio e colheita pelos livres).
	partes.append(tr("CAMPO_TRABALHADORES") % [0, vagas(c.area())])
	partes.append(tr("CAMPO_ALIMENTA") % alimenta(c.area()))
	if c.chuva:
		partes.append(tr("CAMPO_CHUVA_USADA"))
	return "  •  ".join(partes)

# --- Save -----------------------------------------------------------------------------------------

static func dados(c: Campo) -> Dictionary:
	return {estagio = c.estagio, tempo = c.tempo, chuva = c.chuva}

func restaurar(c: Campo, d: Dictionary) -> void:
	if c == null or not valido(d):
		return
	var estagio: int = d.estagio
	c.chuva = d.chuva
	mudar(c, estagio)
	c.tempo = clampf(float(d.tempo), 0.0, DURACAO[estagio]) if estagio < DOURADO else 0.0

func dados_iniciais() -> Array:
	var saida := []
	for c in iniciais:
		saida.append(dados(c))
	return saida

# Save de antes da 3C: os campos do mapa começam nos estágios da partida nova.
func restaurar_iniciais(d: Variant) -> void:
	if not d is Array or d.size() != iniciais.size():
		estagios_iniciais()
		return
	for i in iniciais.size():
		restaurar(iniciais[i], d[i])

static func valido(d: Variant) -> bool:
	return d is Dictionary and d.get("estagio") is int and d.estagio >= BROTO and d.estagio <= DOURADO \
		and typeof(d.get("tempo")) in [TYPE_INT, TYPE_FLOAT] and is_finite(d.tempo) and d.tempo >= 0 \
		and d.get("chuva") is bool

# --- Plantas --------------------------------------------------------------------------------------

# Terra no relevo (campos do mapa) e plantas, uma vez. Espera o chão responder ao raio.
func montar(c: Campo) -> void:
	if v.solo_em(Vector3(c.centro.x, 0, c.centro.y)) == null:
		return
	if c.terra_no_relevo:
		var solo = v.solo_em(Vector3(c.centro.x, 0, c.centro.y))
		c.no.position.y = solo.y
	# O relevo é medido uma vez a cada 0,5 m; terra, estacas e plantas usam a mesma medida.
	var medido := {}
	var bruto: Callable = c.relevo
	c.relevo = func(x: float, z: float) -> float:
		var chave := Vector2i(roundi(x * 2.0), roundi(z * 2.0))
		if not medido.has(chave):
			medido[chave] = bruto.call(chave.x * 0.5, chave.y * 0.5)
		return medido[chave]
	if c.terra_no_relevo:
		var terra := MeshInstance3D.new()
		terra.name = "Terra"
		terra.mesh = Catalogo.malha_terra(c.meia, c.relevo)
		terra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.no.add_child(terra)
		Catalogo.estacas(c.no, c.meia, c.relevo)
	c.plantas = plantar(c.meia, c.relevo)
	c.no.add_child(c.plantas)
	c.plantas.multimesh.mesh = malha(c.estagio)

# Fileiras a cada 0,5 m (ao longo de x, como os sulcos), plantas a cada 0,3 m com um pouco de variação.
# Uma MultiMesh por campo; a malha muda com o estágio.
func plantar(meia: Vector2, relevo: Callable) -> MultiMeshInstance3D:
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
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha(BROTO)
	mm.instance_count = pontos.size()
	for i in pontos.size():
		mm.set_instance_transform(i, pontos[i])
	var no := MultiMeshInstance3D.new()
	no.name = "Plantas"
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
			tufo(6, 0.78, 0.035, Color("a07f2e"), Color("e3c25a"), 0.11, 0.3),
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
			# Espiga: losango achatado no alto da haste.
			var cima := topo + lado * espiga * 0.3 + Vector3.UP * espiga
			var largo := frente * 1.6
			st.set_color(ponta)
			for v in [topo - largo, topo + largo, cima, topo - largo, cima, topo + largo]:
				st.add_vertex(v)
	st.generate_normals()
	var m := st.commit()
	var tinta := StandardMaterial3D.new()
	tinta.vertex_color_use_as_albedo = true
	tinta.cull_mode = BaseMaterial3D.CULL_DISABLED
	tinta.roughness = 1.0
	m.surface_set_material(0, tinta)
	return m
