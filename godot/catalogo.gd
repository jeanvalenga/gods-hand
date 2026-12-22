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
	return {"Casa": casa, "Santuário": santuario, "Totem": totem, "Armazém": armazem}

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
