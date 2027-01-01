extends RefCounted

# Creche da Lagarta, do GPTÉCO (construcoes_modelo.gd): o abrigo com os berços no fundo, a lagarta na esquerda e um pátio cercado
# pra dez crianças, com o portão no +Z. Aqui fica o que o jogo precisa saber do desenho: os lugares, por onde se entra e o que é
# sólido, nas medidas da planta dele (Creche.json), no plano (x, z) do prédio, em metros. Quem vai e o que ela muda é a mecânica
# (creches.gd).
const Construcoes = preload("res://construcoes_modelo.gd")
const LOTE := 5.6
const BOCA := LOTE * 0.5
const VAO := 0.75
# O piso do pátio, acima da base do modelo.
const PISO := 0.012
# De fora, no vão do portão (1,5 m) e logo depois dele.
const PORTAO: Array[Vector2] = [Vector2(0, 3.16), Vector2(0, 2.64), Vector2(0, 2.01)]
# Cada lugar: onde fica, pra onde olha, por onde passa depois do portão (sem encostar em quem já está lá) e o gesto dele.
const LUGARES := [
	{onde = Vector2(-0.685, -0.728), olha = Vector2(0.65516, 0.75549), por = Vector2(0, -0.728), gesto = "Apontar"},
	{onde = Vector2(-0.685, 0.187), olha = Vector2(0.932458, 0.361279), por = Vector2(0, 0.187), gesto = "Man_Clapping"},
	{onde = Vector2(-0.685, 1.102), olha = Vector2(0.935328, -0.353781), por = Vector2(0, 1.102), gesto = "Dancar"},
	{onde = Vector2(-0.685, 2.017), olha = Vector2(0.658154, -0.752884), por = Vector2(0, 2.017), gesto = "Pular"},
	{onde = Vector2(0.603, 0.187), olha = Vector2(-0.196931, 0.980417), por = Vector2(0, 0.187), gesto = "Dancar"},
	{onde = Vector2(0.603, 1.102), olha = Vector2(-0.201531, -0.979482), por = Vector2(0, 1.102), gesto = "Man_Clapping"},
	{onde = Vector2(1.57, -0.728), olha = Vector2(-0.609711, 0.792624), por = Vector2(1.045, 1.898), gesto = "Apontar"},
	{onde = Vector2(1.93, 0.187), olha = Vector2(-0.950738, 0.309994), por = Vector2(1.019, 1.675), gesto = "Pular"},
	{onde = Vector2(1.99, 1.102), olha = Vector2(-0.956392, -0.292087), por = Vector2(1.242, 1.97), gesto = "Dancar"},
	{onde = Vector2(1.995, 2.017), olha = Vector2(-0.735733, -0.677271), por = Vector2(1.22, 2.01), gesto = "Man_Clapping"},
	# O do adulto que cuida delas, na frente dos berços.
	{onde = Vector2(0.603, -0.728), olha = Vector2(-0.067336, 0.99773), por = Vector2(0, -0.728), gesto = "Conversar"},
]
# [chão do sólido, altura]: o abrigo com os berços, a lagarta e as cercas (direita, esquerda e as duas da frente).
const SOLIDOS := [
	[Rect2(-2.79, -2.79, 5.58, 1.58), 2.88],
	[Rect2(-2.79, -1.21, 1.56, 2.99), 2.11],
	[Rect2(2.47, -1.21, 0.31, 4), 0.81],
	[Rect2(-2.79, 1.78, 0.32, 1.01), 0.81],
	[Rect2(-2.47, 2.5, 1.72, 0.29), 0.81],
	[Rect2(0.75, 2.5, 1.72, 0.29), 0.81],
]

static func criar() -> Node3D:
	return Construcoes.criar("creche")

# Do portão até o lugar; a volta é a mesma, ao contrário.
static func entrada(vaga: int) -> Array:
	var l: Dictionary = LUGARES[vaga]
	return PORTAO + [l.por, l.onde]

static func solido(q: Vector2, folga := 0.0) -> bool:
	return SOLIDOS.any(func(s): return s[0].grow(folga).has_point(q))
