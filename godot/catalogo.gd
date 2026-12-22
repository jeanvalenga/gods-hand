extends RefCounted
const Escala = preload("res://escala.gd")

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
	var alinhamento: int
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

	func _init(preco: Vector2i, metade: float, duracao: float, efeito: int, modelo: Callable) -> void:
		custo = preco
		raio = metade
		trabalho = duracao
		alinhamento = efeito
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

	# O estágio sai só do andamento, sem campo no save: saves antigos caem no estágio certo.
	static func estagio(progresso: float) -> int:
		if progresso < FIM_DA_FUNDACAO:
			return FUNDACAO
		return PAREDES if progresso < FIM_DAS_PAREDES else ACABAMENTO

static func predios() -> Dictionary[String, Ficha]:
	var casa := Ficha.new(Vector2i(6, 0), 1.875, 45, 3, criar_casa)
	# Moradores por casa vêm da ficha de cada tipo (R13). A casa básica abriga 3; as moradias
	# melhores do planejamento (3.1) terão fichas próprias com mais vagas.
	casa.vagas = 3
	casa.pontos["entrada"] = ^"Entrada"
	var santuario := Ficha.new(Vector2i(8, 4), 1.8, 120, 14, criar_santuario)
	var totem := Ficha.new(Vector2i(6, 6), 1.1, 90, -14, criar_totem)
	santuario.permite_oracao = true
	totem.permite_oracao = true
	var armazem := Ficha.new(Vector2i(10,4),4.2,120,0,criar_armazem)
	armazem.escala = Escala.ARMAZEM
	# 3B (plano da Fase 3, 22 dez): celeiro por 12 madeiras e 4 pedras, guarda 200 de comida.
	var celeiro := Ficha.new(Vector2i(12, 4), CELEIRO_RAIO, 100, 0, criar_celeiro)
	celeiro.pontos["entrada"] = ^"Entrada"
	return {"Casa": casa, "Santuário": santuario, "Totem": totem, "Armazém": armazem, "Celeiro": celeiro}

static func criar_armazem() -> Node3D:
	return escalar(preload("res://modelos/deposito.glb").instantiate(), Escala.ARMAZEM)

static func criar_casa() -> Node3D:
	return escalar(preload("res://casa.tscn").instantiate(), Escala.CASA)

static func escalar(n: Node3D, fator: float) -> Node3D:
	n.scale = Vector3.ONE * fator
	return n

static func criar_santuario() -> Node3D:
	var n := Node3D.new()
	bloco(n, Vector3(3.6, 0.72, 3.6), 0.2, "917765")
	for x in [-1.2, 1.2]:
		for z in [-1.2, 1.2]:
			bloco(n, Vector3(0.38, 2.5, 0.38), 1.55, "ffe2ab").position += Vector3(x, 0, z)
	bloco(n, Vector3(3.6, 0.45, 3.6), 2.95, "26858a")
	bloco(n, Vector3(2.5, 0.45, 2.5), 3.4, "40aba0")
	bloco(n, Vector3.ONE * 0.85, 4.15, "ffc34a").rotation.z = PI/4
	return escalar(n, Escala.CASA)

static func criar_totem() -> Node3D:
	var n := Node3D.new()
	bloco(n, Vector3(2.2, 0.44, 2.2), 0.2, "917765")
	bloco(n, Vector3(1, 3.5, 1), 2, "834930")
	bloco(n, Vector3(2.2, 0.45, 0.6), 2.8, "319c94")
	bloco(n, Vector3.ONE * 0.85, 4.15, "ffc34a").rotation.z = PI/4
	return escalar(n, Escala.CASA)

static func bloco(pai: Node3D, tamanho: Vector3, y: float, cor: String) -> MeshInstance3D:
	var parte := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(cor)
	caixa.material = material
	parte.mesh = caixa
	parte.position.y = y
	pai.add_child(parte)
	return parte

# --- Celeiro (3B) ---------------------------------------------------------------------------------
# Visual da ideia 20: galpão baixo e largo (1,5× a largura, 1,2× a profundidade e 1,15× a altura da
# casa da escala B, que mede 3,8 × 4,31 × 3,8 no modelo), base de pedra, tábuas cor de mel, telhado de
# duas águas em terracota, espiga dourada no frontão e porta dupla no meio da frente (+Z, como a casa).
# Na frente, duas baias cobertas, uma de cada lado da porta, com 5 lugares de sacos cada (3 embaixo,
# 2 em cima). Os grupos de sacos ficam escondidos; celeiros.gd mostra conforme a comida guardada.
const CELEIRO_RAIO := 2.9
const CELEIRO_LARGURA := 5.7
const CELEIRO_PROFUNDIDADE := 4.56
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
	var n := Node3D.new()
	var largura := CELEIRO_LARGURA
	var fundo := -2.45
	var frente := 1.5
	var meio_z := (fundo + frente) * 0.5
	var corpo := frente - fundo
	# Base de pedra.
	peca(n, caixa(Vector3(largura, 0.5, corpo + 0.1)), "8b8379", Vector3(0, 0.2, meio_z))
	# Paredes de tábua cor de mel e as ripas mais escuras da frente e do fundo.
	var parede_y := 0.45
	var parede_h := 2.3
	peca(n, caixa(Vector3(largura - 0.4, parede_h, corpo - 0.3)), "c99a5b", Vector3(0, parede_y + parede_h * 0.5, meio_z))
	for x in [-2.35, -1.55, 1.55, 2.35]:
		for z in [frente - 0.13, fundo + 0.13]:
			peca(n, caixa(Vector3(0.12, parede_h, 0.06)), "9e7240", Vector3(x, parede_y + parede_h * 0.5, z))
	# Frontão de madeira (triângulo) e o telhado de duas águas em terracota, cumeeira de frente para trás.
	var beiral := parede_y + parede_h
	var cumeeira := CELEIRO_ALTURA - 0.16
	var prisma := PrismMesh.new()
	prisma.size = Vector3(largura - 0.4, cumeeira - beiral - 0.05, corpo - 0.3)
	peca(n, prisma, "c99a5b", Vector3(0, beiral + prisma.size.y * 0.5, meio_z))
	var meia := largura * 0.5 + 0.25
	var subida := cumeeira - beiral + 0.25
	var inclinacao := atan2(subida, meia)
	var aba := meia / cos(inclinacao)
	for lado in [-1.0, 1.0]:
		var centro := Vector3(lado * meia * 0.5, cumeeira - subida * 0.5 + 0.1, meio_z)
		peca(n, caixa(Vector3(aba, 0.16, corpo + 0.5)), "b5532f", centro, Vector3(0, 0, -lado * inclinacao))
	peca(n, caixa(Vector3(0.22, 0.2, corpo + 0.55)), "8f3d22", Vector3(0, cumeeira + 0.12, meio_z))
	# Espiga dourada grande no frontão (grão e duas folhas).
	var espiga := Node3D.new()
	espiga.name = "Espiga"
	espiga.position = Vector3(0, beiral + 0.95, frente - 0.1)
	n.add_child(espiga)
	var grao := CapsuleMesh.new()
	grao.radius = 0.24
	grao.height = 1.25
	peca(espiga, grao, "e0a526", Vector3(0, 0.15, 0.02))
	# Grãos em relevo, em duas fileiras, para ler como espiga de longe.
	var caroco := SphereMesh.new()
	caroco.radius = 0.1
	caroco.height = 0.2
	for i in 5:
		for lado in [-1.0, 1.0]:
			peca(espiga, caroco, "f0c24a", Vector3(lado * 0.12, -0.22 + i * 0.16, 0.13))
	for lado in [-1.0, 1.0]:
		var folha := CapsuleMesh.new()
		folha.radius = 0.08
		folha.height = 0.8
		peca(espiga, folha, "b8862a", Vector3(lado * 0.24, -0.42, 0.0), Vector3(0, 0, lado * 0.65))
	# Porta dupla no meio da frente, com batente.
	for lado in [-1.0, 1.0]:
		peca(n, caixa(Vector3(0.68, 1.75, 0.1)), "6b4423", Vector3(lado * 0.36, parede_y + 0.875, frente + 0.02))
	peca(n, caixa(Vector3(1.72, 0.16, 0.16)), "8a5a30", Vector3(0, parede_y + 1.83, frente + 0.03))
	# Duas baias cobertas na frente, uma de cada lado da porta.
	for lado in [-1.0, 1.0]:
		var centro_x: float = lado * 1.78
		peca(n, caixa(Vector3(1.72, 0.08, 0.96)), "a88a62", Vector3(centro_x, parede_y + 0.0, 1.98))
		for x in [lado * 0.95, lado * 2.62]:
			peca(n, caixa(Vector3(0.1, 1.45, 0.1)), "8a5a30", Vector3(x, parede_y + 0.72, 2.4))
		peca(n, caixa(Vector3(1.85, 0.09, 1.12)), "b5532f", Vector3(centro_x, parede_y + 1.55, 1.95), Vector3(0.28, 0, 0))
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
