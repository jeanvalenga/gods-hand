extends Node2D

# Um atlas, sem controles por casa nem captura de clique.
const ATLAS := preload("res://ui/carinhas.png")
const LADO := 28
# Meio transparente: só vale quando a obra ficar pronta.
const EM_OBRA := Color(1, 1, 1, 0.6)
const ALTURA := 3.6
const ALTURA_DO_COCO := 1.3
const ALTURA_DO_TEMPLO := 10.4
var pontos := {}
var fracas := {}
var alturas := {}
# Obras que contam na prévia, tipo -> lugares. A reforma fica de fora: o prédio já está de pé.
var obras := {}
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
	# O motivo de uma casa mais triste que as vizinhas: o cocô na porta dela.
	var coco = v.tutu.coco
	if not coco.porta.is_empty():
		var p: Vector3 = coco.porta.x.no.position
		pontos[p] = efeito(-int(coco.TIRA))
		alturas[p] = ALTURA_DO_COCO

func previa(v) -> void:
	var z = v.vizinhanca
	var p := Vector2(onde.x, onde.z)
	if modo == "Casa":
		pontos[onde] = efeito(z.saldo(p, false, "", Vector2.ZERO, obras))
		if pontos[onde] != efeito(z.saldo(p, false)):
			fracas[onde] = true
		# O motivo, em cima de cada prédio que entrou na conta.
		for m in z.motivos(p, obras):
			pontos[m[1]] = efeito(int(z.EFEITOS[m[0]].y))
			if m[2]:
				fracas[m[1]] = true
			elif m[0] == "Templo":
				alturas[m[1]] = ALTURA_DO_TEMPLO
		return
	for casa in v.construcao.casas_em_ordem():
		var delta: int = z.diferenca(Vector2(casa.position.x, casa.position.z), z.com_crianca.has(casa), modo, p, obras)
		if delta != 0:
			pontos[casa.position] = efeito(delta)
	for lugar in obras.get("Casa", []):
		var delta: int = z.diferenca(Vector2(lugar.x, lugar.z), false, modo, p, obras)
		if delta != 0:
			pontos[lugar] = efeito(delta)
			fracas[lugar] = true

func em_obra(v) -> Dictionary:
	var lugares := {}
	for o in v.construcao.obras:
		if (o.tipo == "Casa" or o.tipo in v.vizinhanca.EFEITOS) and not o.has("reforma"):
			lugares.get_or_add(o.tipo, []).append(o.modelo.position)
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
	var agora := em_obra(v) if atual not in ["", "painel"] else {}
	if atual != modo or p != onde or agora != obras or revisao != z.revisao or (atual == "painel" and v.tempo >= proxima):
		modo = atual
		onde = p
		obras = agora
		pontos.clear()
		fracas.clear()
		alturas.clear()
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
		var topo: Vector3 = p + Vector3.UP * alturas.get(p, ALTURA)
		if cam.is_position_behind(topo):
			continue
		var tela := cam.unproject_position(topo).round() - Vector2(LADO / 2, LADO)
		if area.has_point(tela):
			draw_texture_rect_region(ATLAS, Rect2(tela, Vector2.ONE * LADO), Rect2(pontos[p] * 128, 0, 128, 128), EM_OBRA if p in fracas else Color.WHITE)
