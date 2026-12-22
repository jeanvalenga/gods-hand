extends RefCounted

# Fase 3 · Rodada 3B (plano aprovado pelo Jean em 22 dez): a comida da cidade fica nos celeiros.
# Cada celeiro guarda até 200 (um Saldo de "comida", como a madeira e a pedra dos armazéns). A ilha
# começa com um celeiro pronto com 60, na frente da praça. Nesta rodada a comida não cai (o consumo é
# da 3E) e só serve para os nascimentos: sem comida ninguém nasce e o painel avisa.
# Na frente de cada celeiro, até 10 grupos de sacos mostram quanto tem guardado (ideia 20): cada grupo
# vale até 20, arredondando para cima, e só muda ao cruzar uma faixa.

const Saldo = preload("res://saldo.gd")
const Catalogo = preload("res://catalogo.gd")
const Chao = preload("res://chao.gd")
const TIPO := "Celeiro"
const CAPACIDADE := 200
const INICIAL := 60
const POR_GRUPO := 20
const ESPERA := 0.4
# Celeiro inicial no plano da cidade (u ao longo da rua de pedra, v de través, como as casas do mapa
# novo): logo fora da borda da frente da praça, entre o depósito e o poço, com a porta para a praça.
# No mapa antigo a praça é maior e uma rua de terra sai do meio da frente, então ele vai um pouco ao lado.
const LUGAR_MAPA_NOVO := Vector2(1.5, 11.4)
const LUGAR_MAPA_ANTIGO := Vector2(6.5, 15.3)
var v: Node3D
var locais := {}
var inicial: Node3D
var apontado: Node3D
var inicio := Vector2.ZERO
var espera := 0.0

func _init(vila: Node3D) -> void:
	v = vila

func registrar(n: Node3D, primeiro := false, comida := 0) -> void:
	if primeiro:
		inicial = n
	var s := Saldo.new("comida", CAPACIDADE, {})
	s.quantidade = clampi(comida, 0, CAPACIDADE)
	locais[n] = s
	exibir(n)

func saldo(n: Node3D) -> RefCounted:
	return locais[n]

func total() -> int:
	var soma := 0
	for n in locais:
		soma += locais[n].quantidade
	return soma

func capacidade() -> int:
	return locais.size() * CAPACIDADE

# Guarda no celeiro com vaga, o mais perto do ponto primeiro. Devolve o que não coube em nenhum.
func guardar(qtd: int, perto := Vector3.INF) -> int:
	var ordem: Array = locais.keys()
	if perto.is_finite():
		ordem.sort_custom(func(a, b): return a.position.distance_squared_to(perto) < b.position.distance_squared_to(perto))
	for n in ordem:
		if qtd <= 0:
			break
		qtd = locais[n].receber(qtd)
		exibir(n)
	return qtd

# Quantos grupos de sacos aparecem com essa quantidade.
static func grupos(quantidade: int) -> int:
	return clampi(ceili(float(quantidade) / POR_GRUPO), 0, Catalogo.LUGARES_DE_SACOS)

func exibir(n: Node3D) -> void:
	var cheios := grupos(locais[n].quantidade)
	if n.get_meta("grupos_de_sacos", -1) == cheios:
		return
	n.set_meta("grupos_de_sacos", cheios)
	for k in Catalogo.LUGARES_DE_SACOS:
		var grupo := n.get_node_or_null("Sacos%d" % k) as Node3D
		if grupo:
			grupo.visible = k < cheios

func dica(n: Node3D, cursor: Vector2, dt: float) -> String:
	if n != apontado or inicio.distance_to(cursor) > 5:
		apontado = n
		inicio = cursor
		espera = 0
	if not n:
		return ""
	espera += dt
	if espera < ESPERA:
		return ""
	return tr("SALDO_CELEIRO") % [locais[n].quantidade, CAPACIDADE]

# Demolição de um celeiro feito pelo jogador: a comida vai para os outros celeiros com vaga, o que não
# couber se perde (ainda não há saco de comida solto no chão). Devolve (levada, perdida).
func esvaziar(n: Node3D) -> Vector2i:
	if n not in locais:
		return Vector2i.ZERO
	var comida: int = locais[n].quantidade
	locais.erase(n)
	for k in Catalogo.LUGARES_DE_SACOS:
		var grupo := n.get_node_or_null("Sacos%d" % k) as Node3D
		if grupo:
			grupo.hide()
	var perdida := guardar(comida, n.position)
	return Vector2i(comida - perdida, perdida)

# Quanto da comida dele cabe nos outros celeiros (para a dica do martelo, sem mexer em nada).
func cabe_nos_outros(n: Node3D) -> int:
	var livre := 0
	for outro in locais:
		if outro != n:
			livre += locais[outro].vagas()
	return mini(livre, locais[n].quantidade) if n in locais else 0

func dados(n: Node3D) -> Dictionary:
	return {comida = locais[n].quantidade}

func restaurar(n: Node3D, d: Dictionary) -> void:
	if n in locais:
		locais[n].quantidade = clampi(int(d.get("comida", 0)), 0, CAPACIDADE)
		exibir(n)

# --- Celeiro inicial ------------------------------------------------------------------------------

# Cria o celeiro inicial pronto, no lugar do mapa. Chamado pela ilha (avora.preparar_ilha) antes da
# construção registrar os prédios prontos.
func criar_inicial() -> Node3D:
	var c := preload("res://construcao.gd")
	var n := Catalogo.criar_celeiro()
	n.name = "Celeiro"
	var uv := LUGAR_MAPA_NOVO if v.mapa >= 2 else LUGAR_MAPA_ANTIGO
	var p: Vector2 = c.CENTRO + uv.rotated(-0.55)
	# A porta (+Z do modelo) fica virada para a praça (-v).
	var porta := Vector2(0, -1).rotated(-0.55)
	n.transform = Transform3D(Basis(Vector3.UP, atan2(porta.x, porta.y)).scaled(n.scale), Vector3(p.x, v.get_node("Deposito").position.y, p.y))
	v.add_child(n)
	v.fixos.append(lote_de(n))
	return n

func lote_de(n: Node3D) -> Rect2:
	var h := Catalogo.CELEIRO_RAIO
	var giro := Transform3D(Basis(Vector3.UP, n.rotation.y) * escala_casa(), n.position)
	return v.projecao(giro * AABB(Vector3(-h, 0, -h), Vector3(2 * h, 4, 2 * h)))

static func escala_casa() -> Basis:
	return Basis.from_scale(Vector3.ONE * preload("res://escala.gd").CASA)

# Save de antes da 3B: o celeiro inicial é novo na ilha. Se o jogador já construiu ou abriu estrada no
# lugar dele, procura o lugar livre mais perto (fora da praça, das ruas, dos campos e dos lotes, chão
# plano), com a porta para a rua ou a praça mais perto.
func acomodar_inicial() -> void:
	var n := inicial
	if n == null:
		return
	var antigo := lote_de(n)
	if lugar_ok(n.position, n.rotation.y, antigo):
		return
	var c = v.construcao
	var origem := Vector2(n.position.x, n.position.z)
	var hm := Catalogo.CELEIRO_RAIO * preload("res://escala.gd").CASA
	for anel in range(1, 40):
		for i in anel * 8:
			var q := origem + Vector2.RIGHT.rotated(TAU * i / (anel * 8)) * anel
			var frente = c.frente_para_rua(q, hm)
			var giro: float = atan2(frente.x, frente.y) if frente != null else n.rotation.y
			var solo = v.solo_em(Vector3(q.x, 0, q.y))
			if solo == null:
				continue
			if lugar_ok(Vector3(q.x, solo.y, q.y), giro, antigo):
				mover_inicial(Vector3(q.x, solo.y, q.y), giro, antigo)
				return
	push_warning("Celeiro inicial: nenhum lugar livre por perto; ficou no lugar de sempre.")

func lugar_ok(p: Vector3, giro: float, antigo: Rect2) -> bool:
	var c = v.construcao
	var hm := Catalogo.CELEIRO_RAIO * preload("res://escala.gd").CASA
	var lote: Rect2 = v.projecao(Transform3D(Basis(Vector3.UP, giro) * escala_casa(), p) * AABB(Vector3(-Catalogo.CELEIRO_RAIO, 0, -Catalogo.CELEIRO_RAIO), Vector3(2 * Catalogo.CELEIRO_RAIO, 4, 2 * Catalogo.CELEIRO_RAIO)))
	var proprio := false
	for fixo in v.fixos:
		if not proprio and fixo == antigo:
			proprio = true
			continue
		if lote.grow(0.5).intersects(fixo):
			return false
	for o in c.obras:
		if o.tipo != "Estrada" and lote.grow(0.5).intersects(o.lote):
			return false
	for n in v.lenha.pilhas:
		if lote.grow(0.5).has_point(Vector2(n.position.x, n.position.z)):
			return false
	var centro := Vector2(p.x, p.z)
	var alturas := PackedFloat32Array()
	for x in range(-3, 4):
		for z in range(-3, 4):
			var q := centro + (Vector2(x, z) * hm / 3).rotated(-giro)
			var s = v.solo_em(Vector3(q.x, 0, q.y))
			if s == null or s.y < 1.3 or s.y > 40 or not c.livre(q, 0, false):
				return false
			alturas.append(s.y)
	return Chao.classificar(alturas, 2.0 * hm).faixa == "leve"

func mover_inicial(p: Vector3, giro: float, antigo: Rect2) -> void:
	var n := inicial
	n.transform = Transform3D(Basis(Vector3.UP, giro) * escala_casa(), p)
	var novo: Rect2 = lote_de(n)
	var i: int = v.fixos.find(antigo)
	if i >= 0:
		v.fixos[i] = novo
	else:
		v.fixos.append(novo)
	var r = v.rotinas
	if r.mapa.region.size != Vector2i.ZERO:
		r.liberar_lote(antigo)
		r.bloquear(novo)
	n.remove_meta("caixa_do_modelo")
	v._solidos_chave = 0
