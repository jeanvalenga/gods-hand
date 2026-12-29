extends Node2D

# Um atlas, sem controles por casa nem captura de clique.
const ATLAS := preload("res://ui/carinhas.png")
const LADO := 28
# Na casa em obra ainda não mora ninguém: é o que quem morar ali vai achar.
const EM_OBRA := Color(1, 1, 1, 0.6)
var pontos := {}
# Lugar das casas em obra. A reforma fica de fora: é casa pronta, com gente.
var obras := PackedVector3Array()
var modo := ""
var onde := Vector3.INF
var revisao := -1
var proxima := 0.0

static func humor(media: float) -> int:
	var x := roundi(media)
	return 0 if x < 30 else 1 if x < 50 else 2 if x < 70 else 3 if x < 85 else 4

static func efeito(delta: int) -> int:
	return 0 if delta <= -6 else 1 if delta < 0 else 2 if delta == 0 else 3 if delta < 6 else 4

func mural(v) -> void:
	var a = v.animo
	var comida: float = a.comida()
	var totais := {}
	for m in v.rotinas.moradores:
		if m.casa != null:
			var casa = m.casa.get_parent()
			totais[casa] = totais.get(casa, Vector2.ZERO) + Vector2(a.de(m, comida), 1)
	# A mesma inércia e o mesmo medo do número da vila, preservando diferenças entre lares.
	var ajuste: float = a.felicidade() - a.media()
	for casa in totais:
		var par: Vector2 = totais[casa]
		pontos[casa.position] = humor(par.x / par.y + ajuste)

func previa(v) -> void:
	var z = v.vizinhanca
	var p := Vector2(onde.x, onde.z)
	if modo == "Casa":
		pontos[onde] = efeito(z.saldo(p, false))
		return
	for casa in v.construcao.casas_em_ordem():
		var delta: int = z.diferenca(casa, modo, p)
		if delta != 0:
			pontos[casa.position] = efeito(delta)
	for lugar in obras:
		var delta: int = z.diferenca_vazia(Vector2(lugar.x, lugar.z), modo, p)
		if delta != 0:
			pontos[lugar] = efeito(delta)

func casas_em_obra(c) -> PackedVector3Array:
	var lugares := PackedVector3Array()
	for o in c.obras:
		if o.tipo == "Casa" and not o.has("reforma"):
			lugares.append(o.modelo.position)
	return lugares

func atualizar(v) -> void:
	var c = v.construcao
	var z = v.vizinhanca
	var atual := ""
	var p := Vector3.INF
	if c.molde != null and c.molde.visible:
		if c.tipo == "Casa" or c.tipo in z.EFEITOS:
			atual = c.tipo
			p = c.molde.position
	elif v.oficios.painel.aberto():
		atual = "painel"
	if atual == "" and modo == "":
		return
	var em_obra := casas_em_obra(c) if atual in z.EFEITOS else PackedVector3Array()
	if atual != modo or p != onde or em_obra != obras or revisao != z.revisao or (atual == "painel" and v.tempo >= proxima):
		modo = atual
		onde = p
		obras = em_obra
		pontos.clear()
		if modo == "painel":
			mural(v)
			proxima = v.tempo + 1.0
		elif modo != "":
			previa(v)
		revisao = z.revisao
	queue_redraw()

func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var area := get_viewport_rect().grow(LADO)
	for p in pontos:
		var topo: Vector3 = p + Vector3.UP * 3.6
		if cam.is_position_behind(topo):
			continue
		var tela := cam.unproject_position(topo).round() - Vector2(LADO / 2, LADO)
		if area.has_point(tela):
			draw_texture_rect_region(ATLAS, Rect2(tela, Vector2.ONE * LADO), Rect2(pontos[p] * 128, 0, 128, 128), EM_OBRA if p in obras else Color.WHITE)
