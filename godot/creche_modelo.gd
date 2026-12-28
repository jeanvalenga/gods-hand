extends RefCounted

# Creche do Cata-vento, do GPTÉCO (construcoes_modelo.gd): casinha no fundo e um pátio cercado pra dez crianças, com o portão no
# +Z. Aqui fica o que o jogo precisa saber do desenho: os lugares, por onde se entra e o que é sólido, nas medidas da planta dele
# (Creche.json), no plano (x, z) do prédio, em metros. Quem vai e o que ela muda é a mecânica (creches.gd).
const Construcoes = preload("res://construcoes_modelo.gd")
const LOTE := 5.6
const BOCA := LOTE * 0.5
# De fora, no vão do portão (1,52 m) e logo depois dele. O de fora segura a curva: sem ele, quem sai raspava no mourão.
const PORTAO: Array[Vector2] = [Vector2(0, 3.16), Vector2(0, 2.62), Vector2(0, 2.13)]
# Cada lugar: onde fica, pra onde olha, por onde passa depois do portão (sem encostar em quem já está lá) e o gesto dele.
const LUGARES := [
	{onde = Vector2(-1.44, 0.37), olha = Vector2(-0.998999, -0.044731), por = Vector2(-0.9, 1.5), gesto = "Apontar"},
	{onde = Vector2(1.65, 0.37), olha = Vector2(0.999856, -0.016947), por = Vector2(0.95, 1.5), gesto = "Apontar"},
	{onde = Vector2(-0.67, -0.084), olha = Vector2(0.726351, 0.687324), por = Vector2(0, 0.5), gesto = "Man_Clapping"},
	{onde = Vector2(-0.66, 0.955), olha = Vector2(0.852323, -0.523016), gesto = "Dancar"},
	{onde = Vector2(-2.05, 1.69), olha = Vector2(0.883431, 0.46856), por = Vector2(-0.95, 1.45), gesto = "Pular"},
	{onde = Vector2(-1.145, 2.17), olha = Vector2(-0.883431, -0.46856), gesto = "Pular"},
	{onde = Vector2(0.67, -0.084), olha = Vector2(-0.726351, 0.687324), por = Vector2(0, 0.5), gesto = "Man_Clapping"},
	{onde = Vector2(0.66, 0.955), olha = Vector2(-0.852323, -0.523016), gesto = "Dancar"},
	{onde = Vector2(2.05, 1.69), olha = Vector2(-0.883431, 0.46856), por = Vector2(0.95, 1.45), gesto = "Pular"},
	{onde = Vector2(1.145, 2.17), olha = Vector2(0.883431, -0.46856), gesto = "Apontar"},
]
# [chão do sólido, altura]: a casinha, a porta, as cercas, o cavalinho e o ábaco.
const SOLIDOS := [
	[Rect2(-2.44, -2.79, 4.88, 2.225), 2.76],
	[Rect2(-0.63, -0.565, 1.26, 0.055), 1.91],
	[Rect2(-2.73, -0.95, 0.22, 3.68), 0.82],
	[Rect2(2.51, -0.95, 0.22, 3.68), 0.82],
	[Rect2(-2.51, -0.95, 0.07, 0.21), 0.6],
	[Rect2(2.44, -0.95, 0.07, 0.21), 0.6],
	[Rect2(-2.51, 2.51, 1.75, 0.22), 0.93],
	[Rect2(0.76, 2.51, 1.75, 0.22), 0.93],
	[Rect2(-2.38, -0.35, 0.54, 1.41), 1.04],
	[Rect2(2.15, -0.31, 0.18, 1.35), 1.04],
]

static func criar() -> Node3D:
	return Construcoes.criar("creche")

# Do portão até o lugar; a volta é a mesma, ao contrário.
static func entrada(vaga: int) -> Array:
	var l: Dictionary = LUGARES[vaga]
	return PORTAO + ([l.por] if l.has("por") else []) + [l.onde]

static func solido(q: Vector2, folga := 0.0) -> bool:
	return SOLIDOS.any(func(s): return s[0].grow(folga).has_point(q))
