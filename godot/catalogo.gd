extends RefCounted
const Escala = preload("res://escala.gd")
const Construcoes = preload("res://construcoes_modelo.gd")

# 2.2.5 · Estágios da obra de um prédio, pela fração do trabalho feito.
enum {FUNDACAO, PAREDES, ACABAMENTO}
const FIM_DA_FUNDACAO = 0.2
const FIM_DAS_PAREDES = 0.8
const NOME_DO_ESTAGIO = ["OBRA_FUNDACAO", "OBRA_PAREDES", "OBRA_ACABAMENTO"]

# A chave usada no catálogo também identifica o tipo no save v1.
# Custo em madeira e pedra. O raio é a metade do lado do lote quadrado.
class Ficha:
	var custo: Vector2i
	# Raio no espaço do modelo (antes da escala B). No mundo: raio_mundo().
	var raio: float
	# Escala B: escala do nó do prédio (o modelo, o lote e a entrada encolhem juntos).
	var escala := Escala.CASA
	var trabalho: float
	# Ato do deus que a obra pronta vale (deus.ATOS), ou "".
	var ato: String
	var criar_modelo: Callable
	var vagas := 0
	var pontos: Dictionary[String, NodePath] = {}
	var permite_oracao := false
	# Item 18 (Jean 21 dez): construtores ao mesmo tempo. Casa, santuário, totem e armazém até 3;
	# só os prédios bem maiores (Fase 3) passam disso, até 4.
	var construtores := 3
	# 2.2.5 · Pares (fração do trabalho, fração da altura do modelo à mostra).
	# Fundação até 20%, paredes até 80% (topo das paredes perto de 58% da altura) e telhado no fim.
	var etapas := PackedVector2Array([Vector2(0, 0), Vector2(FIM_DA_FUNDACAO, 0.08), Vector2(FIM_DAS_PAREDES, 0.58), Vector2(1, 1)])
	# Aba do menu Construir (uma de menu_construcoes.ABAS; toda ficha escolhe a sua) e a chave do
	# texto curto que o cartão mostra com o mouse em cima.
	var aba := ""
	var descricao := ""
	# 3C: o campo não tem andaime e só aceita chão quase plano (sem base de pedra).
	var andaime := true
	var aceita_desnivel_medio := true
	# Nome de cada estágio da obra na placa e cor da laje (o campo é arado e semeado, não erguido).
	var nomes_dos_estagios: Array = NOME_DO_ESTAGIO
	var cor_da_laje := Color("8f7f6c")
	# Revisão do GPTÉCO da 3C: o campo é chão, não prédio. A mira (martelo e cópia) pega o campo só
	# quando o ponto do chão sob o mouse está dentro dele, sem a caixa de 4,6 m dos prédios.
	var mira_no_chao := false
	# Jean (22 dez): prédio com frente (porta) é atraído pela rua perto: porta virada pra ela, na mesma
	# distância da beirada. A casa também acerta o espaçamento com a casa do lado.
	var frente := false
	var espacar := false
	# O lote é o círculo de raio `raio`, e não o quadrado (o templo): as quinas são chão livre.
	var redondo := false
	# Recanto do Tutu: só um por cidade. Não dá pra copiar, e com ele de pé ou em obra o molde fica vermelho.
	var unico := false
	# 3C.1: conhecimento do deus que libera a construção no menu ("" = desde o começo). Sem o
	# conhecimento a construção e a aba dela nem aparecem.
	var conhecimento := ""

	func _init(preco: Vector2i, metade: float, duracao: float, feito: String, modelo: Callable) -> void:
		custo = preco
		raio = metade
		trabalho = duracao
		ato = feito
		criar_modelo = modelo

	func raio_mundo() -> float:
		return raio * escala

	# Fração da altura do modelo que aparece com este andamento.
	func altura(progresso: float) -> float:
		for i in range(1, etapas.size()):
			var a := etapas[i - 1]
			var b := etapas[i]
			if progresso <= b.x:
				return lerpf(a.y, b.y, clampf(inverse_lerp(a.x, b.x, progresso), 0, 1))
		return etapas[-1].y

	# O estágio sai só do andamento, sem campo no save.
	static func estagio(progresso: float) -> int:
		if progresso < FIM_DA_FUNDACAO:
			return FUNDACAO
		return PAREDES if progresso < FIM_DAS_PAREDES else ACABAMENTO

static func predios() -> Dictionary[String, Ficha]:
	var casa := Ficha.new(Vector2i(10, 0), 1.875, 45, "casa", criar_casa)
	# Moradores por casa vêm da ficha de cada tipo (R13). A casa básica abriga 5 desde 27 dez (eram 3, por 6 madeiras); as
	# moradias melhores do planejamento (3.1) terão fichas próprias.
	casa.vagas = 5
	casa.pontos["entrada"] = ^"Entrada"
	casa.aba = "Moradia"
	var santuario := Ficha.new(Vector2i(8, 4), 1.8, 120, "santuario", criar_santuario)
	var totem := Ficha.new(Vector2i(6, 6), 1.1, 90, "totem", criar_totem)
	# Templo (Jean, 25 dez): básico, liberado desde o começo, um por cidade. É o que mais rende fé.
	var templo := Ficha.new(Vector2i(20, 18), 7.0, 220, "", criar_templo)
	templo.escala = Escala.TEMPLO
	templo.permite_oracao = true
	templo.frente = true
	templo.redondo = true
	templo.unico = true
	templo.aba = "Fé"
	templo.descricao = "DESC_TEMPLO"
	var armazem := Ficha.new(Vector2i(10,4),4.2,120,"",criar_armazem)
	armazem.escala = Escala.ARMAZEM
	armazem.aba = "Armazenamento"
	# 3B (plano da Fase 3, 22 dez): celeiro por 12 madeiras e 4 pedras, guarda 500 de comida.
	var celeiro := Ficha.new(Vector2i(12, 4), CELEIRO_RAIO, 100, "", criar_celeiro)
	celeiro.pontos["entrada"] = ^"Entrada"
	celeiro.aba = "Armazenamento"
	# Recanto do Tutu (Jean, 25 dez): básico, liberado desde o começo, um por cidade. Barato, entre a casa e o celeiro.
	var recanto := Ficha.new(Vector2i(6, 4), 4.15, 70, "", criar_recanto)
	recanto.escala = 1.0
	recanto.frente = true
	recanto.unico = true
	recanto.mira_no_chao = true
	recanto.aba = "Comunidade"
	recanto.descricao = "DESC_RECANTO"
	# Casa de Ofícios (Jean, 23 dez; regras de 26 dez): a primeira do Livro da Criação, uma por cidade. O preço fica entre o
	# celeiro e o templo.
	var oficios := Ficha.new(Vector2i(14, 12), OFICIOS_RAIO, 150, "", criar_casa_de_oficios)
	oficios.escala = 1.0
	oficios.frente = true
	oficios.unico = true
	oficios.conhecimento = "casa_de_oficios"
	oficios.aba = "Comunidade"
	oficios.descricao = "DESC_CASA_DE_OFICIOS"
	# Poço e mural (ideia 25, rodada 3): o jogador põe os dois, de graça e um de cada por
	# vila. Básicos, fora do Livro da Criação e sem marco de Essência.
	var poco := Ficha.new(Vector2i.ZERO, POCO_RAIO, 25, "", criar_poco)
	poco.unico = true
	poco.aba = "Comunidade"
	poco.descricao = "DESC_POCO"
	var mural := Ficha.new(Vector2i.ZERO, MURAL_RAIO, 15, "", criar_mural)
	mural.escala = 1.0
	mural.unico = true
	mural.frente = true
	mural.aba = "Comunidade"
	mural.descricao = "DESC_MURAL"
	# Pedreira (Jean, 26 dez), no Livro da Criação: quatro vagas de pedreiro (pedreiras.gd). Custa só madeira, pra vila que gastou
	# toda a pedra da ilha ainda poder erguer uma.
	var pedreira := Ficha.new(Vector2i(20, 0), PEDREIRA_RAIO, 150, "", criar_pedreira)
	pedreira.escala = 1.0
	pedreira.unico = true
	pedreira.frente = true
	pedreira.conhecimento = "pedreira"
	pedreira.aba = "Produção"
	pedreira.descricao = "DESC_PEDREIRA"
	# Creche (Jean, 28 dez), no Livro da Criação: quantas quiser, sem funcionário (creches.gd).
	var creche := Ficha.new(Vector2i(12, 6), CRECHE_RAIO, 110, "", criar_creche)
	creche.escala = 1.0
	creche.frente = true
	creche.conhecimento = "creche"
	creche.aba = "Moradia"
	creche.descricao = "DESC_CRECHE"
	casa.frente = true
	casa.espacar = true
	armazem.frente = true
	celeiro.frente = true
	santuario.aba = "Fé"
	totem.aba = "Fé"
	casa.descricao = "DESC_CASA"
	santuario.descricao = "DESC_SANTUARIO"
	totem.descricao = "DESC_TOTEM"
	armazem.descricao = "DESC_ARMAZEM"
	celeiro.descricao = "DESC_CELEIRO"
	# 3C (decisão de 22 dez): campo de trigo por 2 madeiras, obra curta, do tamanho dos campos do mapa
	# (~86 m²). Fica na aba Produção. Pronto, ele cresce sozinho (campos.gd).
	var campo := Ficha.new(Vector2i(2, 0), CAMPO_RAIO, 30, "", criar_campo)
	campo.escala = 1.0
	campo.aba = "Produção"
	campo.descricao = "DESC_CAMPO"
	campo.andaime = false
	campo.aceita_desnivel_medio = false
	campo.nomes_dos_estagios = ["OBRA_CAMPO_ARANDO", "OBRA_CAMPO_ARANDO", "OBRA_CAMPO_SEMEANDO"]
	campo.cor_da_laje = COR_TERRA
	campo.mira_no_chao = true
	campo.etapas = PackedVector2Array([Vector2(0, 0), Vector2(0.5, 0.3), Vector2(1, 1)])
	# Nesta ordem os cartões aparecem no menu Construir, aba por aba.
	return {"Casa": casa, "Creche": creche, "Campo": campo, "Pedreira": pedreira, "Armazém": armazem, "Celeiro": celeiro, "Poço": poco, "Mural": mural, "Casa de Ofícios": oficios, "Recanto do Tutu": recanto, "Templo": templo, "Santuário": santuario, "Totem": totem}

static func criar_templo() -> Node3D:
	if Construcoes.e_florestal("templo"):
		return escalar(Construcoes.criar("templo"), Escala.TEMPLO)
	return escalar(preload("res://modelos/templo.glb").instantiate(), Escala.TEMPLO)

const POCO_RAIO := 1.5
static func criar_poco() -> Node3D:
	if Construcoes.e_florestal("poco"):
		return Construcoes.criar_em("poco", Escala.CASA)
	return escalar(preload("res://modelos/poco.glb").instantiate(), Escala.CASA)

const MURAL_RAIO := 0.9
static func criar_mural() -> Node3D:
	if Construcoes.e_florestal("mural"):
		return Construcoes.criar("mural")
	var n := Node3D.new()
	var parte := MeshInstance3D.new()
	parte.mesh = preload("res://marco.gd").malha()
	n.add_child(parte)
	return n

const OFICIOS_RAIO := 2.6
static func criar_casa_de_oficios() -> Node3D:
	return preload("res://oficina_modelo.gd").criar()

const PEDREIRA_RAIO := 3.4
static func criar_pedreira() -> Node3D:
	return preload("res://pedreira_modelo.gd").criar()

const CRECHE_RAIO := 2.8
static func criar_creche() -> Node3D:
	return preload("res://creche_modelo.gd").criar()

static func criar_recanto() -> Node3D:
	return preload("res://recanto_modelo.gd").criar()

static func criar_armazem() -> Node3D:
	if Construcoes.e_florestal("armazem"):
		return Construcoes.criar_em("armazem", Escala.ARMAZEM)
	return escalar(preload("res://modelos/deposito.glb").instantiate(), Escala.ARMAZEM)

static func criar_casa() -> Node3D:
	return escalar(preload("res://casa.tscn").instantiate(), Escala.CASA)

static func escalar(n: Node3D, fator: float) -> Node3D:
	n.scale = Vector3.ONE * fator
	return n

# Santuário, totem e celeiro saem do moldador numa malha só, feita uma vez e dividida por todos.
const Moldador = preload("res://moldador.gd")
const PEDRA := Color("8f846f")
const MARMORE := Color("cbbd9f")
const OURO := Color("d99b2b")
static var prontas := {}

static func predio(nome: String, molde: Callable) -> Node3D:
	if not prontas.has(nome):
		prontas[nome] = molde.call()
	var n := Node3D.new()
	var parte := MeshInstance3D.new()
	parte.name = "Predio"
	parte.mesh = prontas[nome]
	n.add_child(parte)
	return n

# Santuário: três degraus de pedra, seis colunas em volta do altar com a chama dourada, anel e cúpula verde
# como a do templo.
static func criar_santuario() -> Node3D:
	if Construcoes.e_florestal("santuario"):
		return Construcoes.criar_em("santuario", Escala.CASA)
	return escalar(predio("Santuário", func() -> ArrayMesh:
		var m := Moldador.new(3)
		m.pedras(Vector3(3.6, 0.36, 3.6), Vector3(0, 0.02, 0), PEDRA, 1, 0.6)
		m.torno([Vector2(1.72, 0.18), Vector2(1.72, 0.36), Vector2(1.66, 0.40), Vector2(0, 0.40)], Vector3.ZERO, MARMORE.darkened(0.06), 24)
		m.torno([Vector2(1.52, 0.40), Vector2(1.52, 0.56), Vector2(1.46, 0.60), Vector2(0, 0.60)], Vector3.ZERO, MARMORE, 24)
		for k in 6:
			var g := TAU * k / 6 + PI / 6
			var p := Vector3(sin(g), 0, cos(g)) * 1.2
			m.bloco(Vector3(0.46, 0.14, 0.46), p + Vector3(0, 0.67, 0), MARMORE.darkened(0.08), Vector3(0, g, 0))
			m.torno([Vector2(0.21, 0.74), Vector2(0.17, 0.84), Vector2(0.175, 1.6), Vector2(0.14, 2.45), Vector2(0.2, 2.56), Vector2(0.23, 2.62)], p, MARMORE, 10, false)
			m.bloco(Vector3(0.5, 0.1, 0.5), p + Vector3(0, 2.66, 0), OURO, Vector3(0, g, 0), 0.02)
		m.torno([Vector2(0.98, 2.70), Vector2(1.52, 2.70), Vector2(1.52, 2.94), Vector2(1.62, 2.98), Vector2(1.62, 3.06), Vector2(1.44, 3.10)], Vector3.ZERO, MARMORE, 24)
		m.torno([Vector2(1.535, 2.77), Vector2(1.535, 2.87)], Vector3.ZERO, OURO, 24)
		var gomos := []
		for k in 8:
			var a := PI / 2 * k / 7
			gomos.append(Vector2(cos(a) * 1.42 + 0.02, 3.08 + sin(a) * 1.05))
		m.torno(gomos, Vector3.ZERO, Color("236253"), 12, false)
		for k in 6:
			var g := TAU * k / 6
			for i in 7:
				var a: Vector2 = gomos[i]
				var b: Vector2 = gomos[i + 1]
				var meio := (a + b) * 0.5
				m.bloco(Vector3(0.07, 0.07, a.distance_to(b) + 0.03), Vector3(sin(g) * meio.x, meio.y, cos(g) * meio.x), OURO, Vector3(atan2(b.y - a.y, a.x - b.x), g, 0), 0.0)
		m.torno([Vector2(0.24, 4.08), Vector2(0.12, 4.2), Vector2(0.2, 4.36), Vector2(0.13, 4.5), Vector2(0, 4.72)], Vector3.ZERO, OURO, 10)
		m.torno([Vector2(0.42, 0.6), Vector2(0.3, 0.72), Vector2(0.24, 1.15), Vector2(0.46, 1.34), Vector2(0.46, 1.42), Vector2(0.3, 1.36)], Vector3.ZERO, PEDRA.lightened(0.15), 12)
		m.fogo([Vector2(0.2, 1.36), Vector2(0.26, 1.56), Vector2(0.12, 1.86), Vector2(0, 2.12)], Vector3.ZERO, Color("ffc247"), 8)
		return m.malha()), Escala.CASA)

# Totem: pedra escura afunilada com caveira de criatura, chifres e brasas. É a construção do lado cruel.
static func criar_totem() -> Node3D:
	if Construcoes.e_florestal("totem"):
		return Construcoes.criar_em("totem", Escala.CASA)
	return escalar(predio("Totem", func() -> ArrayMesh:
		var m := Moldador.new(5)
		var escura := Color("5b4d48")
		var madeira := Color("7a3b26")
		m.pedras(Vector3(2.2, 0.34, 2.2), Vector3(0, 0.06, 0), escura, 1, 0.5)
		m.pedras(Vector3(1.6, 0.30, 1.6), Vector3(0, 0.38, 0), escura.lightened(0.08), 1, 0.45)
		m.torno([Vector2(0.52, 0.5), Vector2(0.46, 0.62), Vector2(0.44, 1.5), Vector2(0.50, 1.56), Vector2(0.50, 1.68), Vector2(0.43, 1.74), Vector2(0.41, 2.5)], Vector3.ZERO, madeira, 8, false)
		for y in [0.95, 1.2, 2.0, 2.24]:
			m.torno([Vector2(0.47, y - 0.05), Vector2(0.49, y), Vector2(0.47, y + 0.05)], Vector3.ZERO, Color("c4502b") if y < 1.5 else Color("d9a441"), 8, false)
		# Cabeça: testa, focinho, olhos acesos e dentes.
		m.bloco(Vector3(1.0, 0.82, 0.86), Vector3(0, 2.9, 0), madeira.lightened(0.06), Vector3.ZERO, 0.12)
		m.bloco(Vector3(0.62, 0.36, 0.42), Vector3(0, 2.72, 0.5), madeira.lightened(0.16), Vector3.ZERO, 0.08)
		m.bloco(Vector3(1.08, 0.16, 0.3), Vector3(0, 3.14, 0.38), Color("2e2220"), Vector3(0.25, 0, 0), 0.04)
		for lado in [-1.0, 1.0]:
			m.bloco(Vector3(0.24, 0.15, 0.08), Vector3(lado * 0.27, 2.98, 0.44), Color("ffb02e"), Vector3(0, 0, lado * 0.3), 0.02)
			for i in 2:
				m.torno([Vector2(0.055, 0), Vector2(0, -0.2)], Vector3(lado * (0.1 + i * 0.15), 2.55, 0.66), Color("efe3c8"), 5)
			# Chifre em três gomos curvando para cima.
			var p := Vector3(lado * 0.46, 3.16, 0)
			var dir := Vector3(lado, 0.25, 0)
			for i in 4:
				var q := p + dir.normalized() * 0.34
				var r := 0.17 - i * 0.04
				m.forma = Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), p)
				m.torno([Vector2(r, 0), Vector2(maxf(r - 0.04, 0.0), 0.37)], Vector3.ZERO, Color("e9dcc0").darkened(0.1 * (3 - i) / 3.0), 7)
				m.forma = Transform3D.IDENTITY
				p = q
				dir = dir + Vector3(-lado * 0.18, 0.6, 0)
		m.torno([Vector2(0.44, 3.3), Vector2(0.5, 3.42), Vector2(0.5, 3.5), Vector2(0.34, 3.44)], Vector3.ZERO, Color("2e2220"), 8, false)
		m.fogo([Vector2(0.3, 3.42), Vector2(0.34, 3.66), Vector2(0.16, 4.02), Vector2(0, 4.4)], Vector3.ZERO, Color("ff7a24"))
		# Quatro brasas nos cantos da base.
		for g in 4:
			var a := TAU * g / 4 + PI / 4
			m.torno([Vector2(0.13, 0.22), Vector2(0.17, 0.42), Vector2(0.08, 0.40)], Vector3(sin(a), 0, cos(a)) * 1.2, Color("3a2c28"), 6)
			m.fogo([Vector2(0.08, 0.4), Vector2(0, 0.66)], Vector3(sin(a), 0, cos(a)) * 1.2, Color("ff9a35"), 5)
		return m.malha()), Escala.CASA)

# --- Celeiro (3B) ---------------------------------------------------------------------------------
# Visual da ideia 20: galpão baixo e largo (1,5× a largura, 1,2× a profundidade e 1,15× a altura da
# casa da escala B, que mede 3,8 × 4,31 × 3,8 no modelo), base de pedra, reboco com vigas, telhado de
# duas águas em terracota, espiga dourada no frontão e porta dupla no meio da frente (+Z, como a casa).
# Na frente, duas baias cobertas, uma de cada lado da porta, com 5 lugares de sacos cada (3 embaixo,
# 2 em cima). Os grupos de sacos ficam escondidos; celeiros.gd mostra conforme a comida guardada.
const CELEIRO_RAIO := 2.9
const CELEIRO_LARGURA := 5.7
const CELEIRO_ALTURA := 4.96
const LUGARES_DE_SACOS := 10
static var malha_sacos: ArrayMesh
static var tintas := {}

static func tinta(cor: String) -> StandardMaterial3D:
	if not tintas.has(cor):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(cor)
		m.roughness = 0.9
		tintas[cor] = m
	return tintas[cor]

static func peca(pai: Node3D, malha: PrimitiveMesh, cor: String, onde: Vector3, giro := Vector3.ZERO) -> MeshInstance3D:
	var parte := MeshInstance3D.new()
	malha.material = tinta(cor)
	parte.mesh = malha
	parte.position = onde
	parte.rotation = giro
	pai.add_child(parte)
	return parte

static func caixa(tamanho: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = tamanho
	return b

# Lugar k (0 a 9) do grupo de sacos: alterna as baias (par à esquerda, ímpar à direita); em cada baia
# enche primeiro os 3 de baixo, depois os 2 de cima (cresce em largura, depois em altura).
static func lugar_do_saco(k: int) -> Vector3:
	var lado := -1.0 if k % 2 == 0 else 1.0
	var i := k / 2
	var centro_da_baia := lado * 1.78
	var x := [-0.52, 0.0, 0.52, -0.26, 0.26][i] as float
	var y := 0.47 + (0.0 if i < 3 else 0.33)
	return Vector3(centro_da_baia + x, y, 1.98)

# Um grupo = dois sacos de estopa lado a lado, numa malha só (dividida por todos os celeiros).
static func sacos() -> ArrayMesh:
	if malha_sacos != null:
		return malha_sacos
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bola := SphereMesh.new()
	bola.radius = 0.5
	bola.height = 1.0
	bola.radial_segments = 10
	bola.rings = 6
	var arrays := bola.get_mesh_arrays()
	var forma := ArrayMesh.new()
	forma.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for z in [-0.17, 0.17]:
		var t := Transform3D(Basis.from_scale(Vector3(0.5, 0.36, 0.32)), Vector3(0, 0.18, z))
		st.append_from(forma, 0, t)
	# Boca amarrada de cada saco (um caroço menor em cima).
	for z in [-0.17, 0.17]:
		st.append_from(forma, 0, Transform3D(Basis.from_scale(Vector3(0.15, 0.13, 0.13)), Vector3(0, 0.38, z)))
	malha_sacos = st.commit()
	malha_sacos.surface_set_material(0, tinta("b99a62"))
	return malha_sacos

static func criar_celeiro() -> Node3D:
	var n := Construcoes.criar_em("celeiro", Escala.CASA) if Construcoes.e_florestal("celeiro") else predio("Celeiro", malha_do_celeiro)
	for k in LUGARES_DE_SACOS:
		var grupo := MeshInstance3D.new()
		grupo.name = "Sacos%d" % k
		grupo.mesh = sacos()
		grupo.position = lugar_do_saco(k)
		grupo.rotation.y = 0.18 * (1 if k % 3 == 0 else -1)
		grupo.visible = false
		n.add_child(grupo)
	var entrada := Marker3D.new()
	entrada.name = "Entrada"
	entrada.position = Vector3(0, 0, CELEIRO_RAIO + 0.2)
	n.add_child(entrada)
	return escalar(n, Escala.CASA)

# Mesmas medidas, porta e baias da 3B, com pedra, madeira e telha no estilo das casas.
static func malha_do_celeiro() -> ArrayMesh:
	var m := Moldador.new(9)
	var largura := CELEIRO_LARGURA
	var fundo := -2.45
	var frente := 1.5
	var meio_z := (fundo + frente) * 0.5
	var corpo := frente - fundo
	var reboco := Color("b79c6b")
	var viga := Color("5d3a20")
	var telha := Color("98401f")
	m.pedras(Vector3(largura - 0.1, 0.62, corpo), Vector3(0, 0.26, meio_z), Color("857c6d"), 2, 0.6)
	var base := 0.55
	var alto := 2.2
	var beiral := base + alto
	var cume := CELEIRO_ALTURA - 0.28
	m.bloco(Vector3(largura - 0.45, alto, corpo - 0.35), Vector3(0, base + alto * 0.5, meio_z), reboco, Vector3.ZERO, 0.0)
	# Frontões.
	for z in [frente - 0.175, fundo + 0.175]:
		var x := largura * 0.5 - 0.22
		var s := 1.0 if z > meio_z else -1.0
		m.quad(Vector3(-x * s, beiral, z), Vector3(x * s, beiral, z), Vector3(0, cume, z), Vector3(0, cume, z), reboco.darkened(0.05), reboco.darkened(0.18))
	# Vigas: cantos, meio das paredes, frechais e escoras cruzadas.
	for z in [frente - 0.15, fundo + 0.15]:
		for x in [-largura * 0.5 + 0.24, -1.05, 1.05, largura * 0.5 - 0.24]:
			m.bloco(Vector3(0.2, alto, 0.16), Vector3(x, base + alto * 0.5, z), m.varia(viga))
		m.bloco(Vector3(largura - 0.3, 0.2, 0.2), Vector3(0, beiral, z), viga)
		m.bloco(Vector3(0.16, cume - beiral, 0.14), Vector3(0, (cume + beiral) * 0.5 - 0.1, z), viga)
		m.bloco(Vector3(2.9, 0.14, 0.13), Vector3(0, beiral + 0.72, z), viga)
	for x in [-largura * 0.5 + 0.2, largura * 0.5 - 0.2]:
		for z in [fundo + 0.15, meio_z - 0.6, meio_z + 0.6, frente - 0.15]:
			m.bloco(Vector3(0.16, alto, 0.2), Vector3(x, base + alto * 0.5, z), m.varia(viga))
		for s in [-1.0, 1.0]:
			m.bloco(Vector3(0.12, 0.13, 1.95), Vector3(x, base + alto * 0.5, meio_z + s * 1.22), viga.lightened(0.05), Vector3(s * 1.03, 0, 0))
	# Telhado de telhas, com cumeeira e pontas das terças.
	var meia := largura * 0.5 + 0.17
	var sobe := cume - beiral + 0.42
	var aba := Vector2(meia, sobe).length()
	for lado in [-1.0, 1.0]:
		var eixo := Vector3(-lado * meia, sobe, 0).normalized()
		var fora := Vector3(lado * sobe, meia, 0).normalized()
		var t := Transform3D(Basis(eixo, fora, eixo.cross(fora)), Vector3(lado * meia, cume + 0.12 - sobe, meio_z))
		m.telhas(corpo + 0.7, aba, t, telha, 9, 13)
	for k in 9:
		m.bloco(Vector3(0.34, 0.16, (corpo + 0.7) / 9 - 0.02), Vector3(0, cume + 0.2, fundo - 0.35 + (corpo + 0.7) * (k + 0.5) / 9), m.varia(telha.darkened(0.15), 0.1), Vector3.ZERO, 0.07)
	for z in [frente + 0.3, fundo - 0.3]:
		for lado in [-1.0, 1.0]:
			m.bloco(Vector3(aba, 0.2, 0.1), Vector3(lado * meia * 0.5, cume - sobe * 0.5 + 0.06, z), viga, Vector3(0, 0, -lado * atan2(sobe, meia)))
	# Espiga dourada no frontão: haste, grãos em pares e duas folhas.
	var ouro := Color("f0b83a")
	var e := Vector3(0, beiral + 1.02, frente - 0.02)
	m.torno([Vector2(0.62, 0), Vector2(0.62, 0.05)], e, viga, 16)
	m.forma = Transform3D(Basis(Vector3.RIGHT, PI / 2), e)
	m.torno([Vector2(0.62, -0.06), Vector2(0.62, 0.05), Vector2(0.56, 0.08), Vector2(0, 0.08)], Vector3.ZERO, Color("7b2f1c"), 18)
	m.forma = Transform3D.IDENTITY
	m.bloco(Vector3(0.05, 0.9, 0.05), e + Vector3(0, -0.05, 0.1), ouro)
	for i in 5:
		for lado in [-1.0, 1.0]:
			m.bloco(Vector3(0.13, 0.22, 0.09), e + Vector3(lado * 0.1, -0.12 + i * 0.13, 0.12), m.varia(ouro, 0.08), Vector3(0, 0, -lado * 0.5), 0.03)
	m.bloco(Vector3(0.12, 0.22, 0.09), e + Vector3(0, 0.5, 0.12), ouro, Vector3.ZERO, 0.03)
	# Porta dupla de tábuas com ferragens.
	for lado in [-1.0, 1.0]:
		for k in 3:
			m.bloco(Vector3(0.24, 1.72, 0.08), Vector3(lado * (0.14 + k * 0.25), base + 0.86, frente - 0.02), m.varia(Color("7d4e2a"), 0.12), Vector3.ZERO, 0.02)
		for y in [0.35, 1.4]:
			m.bloco(Vector3(0.7, 0.09, 0.05), Vector3(lado * 0.4, base + y, frente + 0.04), Color("2f2a28"), Vector3.ZERO, 0.01)
		m.bloco(Vector3(0.18, 1.9, 0.2), Vector3(lado * 0.9, base + 0.92, frente), viga)
	m.bloco(Vector3(2.1, 0.22, 0.24), Vector3(0, base + 1.92, frente), viga)
	m.bloco(Vector3(1.9, 0.16, 0.7), Vector3(0, 0.1, frente + 0.3), Color("857c6d"), Vector3.ZERO, 0.05)
	m.bloco(Vector3(1.6, 0.18, 0.4), Vector3(0, 0.27, frente + 0.18), Color("958b7a"), Vector3.ZERO, 0.05)
	# Baias cobertas dos sacos, uma de cada lado da porta.
	for lado in [-1.0, 1.0]:
		var x0: float = lado * 1.78
		for k in 6:
			m.bloco(Vector3(0.27, 0.09, 0.96), Vector3(x0 - 0.72 + k * 0.288, 0.43, 1.98), m.varia(Color("9a764c"), 0.1), Vector3.ZERO, 0.02)
		for x in [lado * 0.98, lado * 2.6]:
			m.bloco(Vector3(0.14, 1.9, 0.14), Vector3(x, 0.95, 2.42), viga)
		m.bloco(Vector3(1.86, 0.13, 0.13), Vector3(x0, 1.86, 2.42), viga)
		var cai := Vector3(0, 0.36, -1.0).normalized()
		var fora := Vector3(0, 1.0, 0.36).normalized()
		m.telhas(1.95, 1.18, Transform3D(Basis(cai, fora, cai.cross(fora)), Vector3(x0, 1.9, 2.62)), telha.lightened(0.04), 4, 6)
	return m.malha()

# --- Campo de trigo (3C) -------------------------------------------------------------------------
# Lado de 9,3 m (~86 m², a área dos três campos do mapa). Terra escura com sulcos, estacas baixas nos
# cantos e o lote (só a forma, sem corpo físico: aldeões, árvores e pedras passam por cima). As
# plantas são desenhadas em lote por campos.gd, depois da obra.
const CAMPO_RAIO := 4.65
const COR_TERRA := Color("5e4430")
const COR_SULCO := Color("46321f")
static var malha_terra_plana: ArrayMesh

static func criar_campo() -> Node3D:
	var n := Node3D.new()
	var terra := MeshInstance3D.new()
	terra.name = "Terra"
	if malha_terra_plana == null:
		malha_terra_plana = malha_terra(Vector2.ONE * CAMPO_RAIO, Callable())
	terra.mesh = malha_terra_plana
	terra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(terra)
	estacas(n, Vector2.ONE * CAMPO_RAIO, Callable())
	var lote := CollisionShape3D.new()
	lote.name = "Lote"
	var forma := BoxShape3D.new()
	forma.size = Vector3(2 * CAMPO_RAIO, 1, 2 * CAMPO_RAIO)
	lote.shape = forma
	lote.position.y = 0.5
	n.add_child(lote)
	return n

# Terra do campo em grade de 0,5 m, com os sulcos (faixas mais escuras) ao longo de x. Com `altura`
# (local x, z -> y), a malha acompanha o relevo; sem ela, fica plana (o chão da obra é aplainado).
static func malha_terra(meia: Vector2, altura: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colunas := maxi(2, ceili(meia.x * 4))
	var linhas := maxi(2, ceili(meia.y * 4))
	var pontos := []
	for j in linhas + 1:
		var linha := []
		for i in colunas + 1:
			var x := -meia.x + 2 * meia.x * i / colunas
			var z := -meia.y + 2 * meia.y * j / linhas
			var y := 0.05 if not altura.is_valid() else float(altura.call(x, z)) + 0.05
			linha.append(Vector3(x, y, z))
		pontos.append(linha)
	for j in linhas:
		var cor := COR_SULCO if j % 2 == 0 else COR_TERRA
		st.set_color(cor)
		for i in colunas:
			var a: Vector3 = pontos[j][i]
			var b: Vector3 = pontos[j][i + 1]
			var c: Vector3 = pontos[j + 1][i + 1]
			var d: Vector3 = pontos[j + 1][i]
			for v in [a, b, c, a, c, d]:
				st.add_vertex(v)
	st.generate_normals()
	var m := st.commit()
	var tinta_terra := StandardMaterial3D.new()
	tinta_terra.vertex_color_use_as_albedo = true
	tinta_terra.roughness = 1.0
	m.surface_set_material(0, tinta_terra)
	return m

# Estacas baixas nos quatro cantos.
static func estacas(n: Node3D, meia: Vector2, altura: Callable) -> void:
	for canto in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var q: Vector2 = canto * (meia - Vector2.ONE * 0.1)
		var y := 0.0 if not altura.is_valid() else float(altura.call(q.x, q.y))
		var estaca := peca(n, caixa(Vector3(0.09, 0.55, 0.09)), "8a6a45", Vector3(q.x, y + 0.27, q.y))
		estaca.name = "Estaca"
