extends RefCounted

# Coletor avançado (Jean, 29 dez; ideia 34): em vez de carregar até a porta, o Tutu joga madeira, pedra e comida no armazém ou
# no celeiro, de até ALCANCE metros. Nunca erra e não acerta ninguém: só joga com a vaga da carga toda guardada, e a carga no ar
# não encosta em nada. Material de obra continua indo a pé.
#
# No ar a carga está em `vila.voos`, como tudo que voa, mas quem anda com ela é `voar`. A reserva dela e a vaga no destino passam
# pro número da própria carga, porque ele já pode estar buscando outra.
const SABER := "tutu_coletor"
const ALCANCE := 60.0
# Arma o arremesso virado pro destino; não virando a tempo, joga assim mesmo.
const ARMA := 0.55
const ARMA_NO_MAXIMO := 1.6
const DE_FRENTE := 0.35
const VOO := Vector2(0.8, 0.028)
const ALTO := Vector2(3.0, 0.16)

var vila: Node3D
# Número da carga -> {no, local, de, para, t, dura, giro}.
var no_ar := {}
var armando := 0.0

func _init(cena: Node3D) -> void:
	vila = cena

func sabe() -> bool:
	return SABER in vila.deus.conhecimentos

func voando(n: Node3D) -> bool:
	return not no_ar.is_empty() and no_ar.has(n.get_instance_id())

func de_pe(local: Variant) -> bool:
	return is_instance_valid(local) and (local in vila.armazens.locais or local in vila.celeiros.locais)

func saldo_em(local: Node3D, tipo: String) -> RefCounted:
	return vila.celeiros.saldo(local) if local in vila.celeiros.locais else vila.armazens.saldo(local, tipo)

func tipo_de(n: Node3D) -> String:
	return vila.lenha.pilhas[n].tipo if n in vila.lenha.pilhas else "madeira"

func quanto(n: Node3D) -> int:
	return vila.lenha.pilhas[n].quantidade if n in vila.lenha.pilhas else vila.lenha.rendimento(n)

# --- Mirar e jogar --------------------------------------------------------------------------------------

# Com a carga nas patas e a vaga guardada em `local`. Verdadeiro enquanto ele mira, e no passo em que joga (a carga já não está
# mais com ele). Falso: não sabe, está longe, não coube tudo ou ele já decidiu largar, e segue a pé.
func jogar(local: Node3D, dt: float) -> bool:
	var t = vila.tutu
	var a_pe: bool = not sabe() or t.humor.vai_largar() or not de_pe(local) or t.corpo.position.distance_to(local.position) > ALCANCE \
		or saldo_em(local, tipo_de(t.carga)).entradas.get(t.get_instance_id(), 0) < quanto(t.carga)
	if a_pe:
		armando = 0.0
		return false
	# Só o caminho: `parar` soltaria a vaga da madeira.
	t.caminho.clear()
	t.destino = Vector2.INF
	armando += dt
	var d: Vector3 = local.position - t.corpo.position
	var rumo := atan2(d.x, d.z)
	t.corpo.rotation.y = rotate_toward(t.corpo.rotation.y, rumo, 7.0 * dt)
	if armando < ARMA or (absf(angle_difference(t.corpo.rotation.y, rumo)) > DE_FRENTE and armando < ARMA_NO_MAXIMO):
		return true
	lancar(t.carga, local)
	return true

func lancar(n: Node3D, local: Node3D) -> void:
	var t = vila.tutu
	var id := n.get_instance_id()
	var qtd := quanto(n)
	armando = 0.0
	var s := saldo_em(local, tipo_de(n))
	s.entradas.erase(t.get_instance_id())
	s.reservar_entrada(id, qtd)
	t.armazem = null
	t.carga = null
	if n in vila.lenha.pilhas:
		vila.lenha.pilhas[n].reservas = {id: qtd}
	vila.voos[n] = Vector3.ZERO
	var para := boca_de(local, tipo_de(n))
	no_ar[id] = {no = n, local = local, de = n.position, para = para, t = 0.0, dura = VOO.x + VOO.y * n.position.distance_to(para), giro = n.quaternion}
	t.animacao.reagir("lancar")
	vila.som.tocar("pegar")

# Onde cai: em cima da pilha à mostra do armazém; no celeiro, no meio do telhado.
func boca_de(local: Node3D, tipo: String) -> Vector3:
	var pilha := local.get_node_or_null(tipo) as Node3D if local in vila.armazens.locais else null
	return pilha.global_position + Vector3.UP * 0.6 if pilha else local.position + Vector3.UP * 2.2

# --- No ar ----------------------------------------------------------------------------------------------

func voar(dt: float) -> void:
	for id in no_ar.keys():
		var d: Dictionary = no_ar[id]
		if not is_instance_valid(d.no) or d.no not in vila.voos:
			# A vila comeu a carga (celeiros.comer_do_chao).
			esquecer(id)
			continue
		d.t += dt
		var k := clampf(d.t / d.dura, 0.0, 1.0)
		var alto: float = ALTO.x + ALTO.y * d.de.distance_to(d.para)
		d.no.position = d.de.lerp(d.para, k) + Vector3.UP * 4.0 * alto * k * (1.0 - k)
		d.no.quaternion = d.giro * Quaternion(Vector3.UP, TAU * k)
		if k >= 1.0:
			chegar(id)

func esquecer(id: int) -> void:
	var d: Dictionary = no_ar[id]
	no_ar.erase(id)
	if de_pe(d.local):
		for tipo in (["trigo"] if d.local in vila.celeiros.locais else ["madeira", "pedra"]):
			saldo_em(d.local, tipo).entradas.erase(id)

func chegar(id: int) -> void:
	var d: Dictionary = no_ar[id]
	var n: Node3D = d.no
	esquecer(id)
	vila.voos.erase(n)
	if n in vila.lenha.pilhas:
		var s = vila.lenha.pilhas[n]
		s.reservas.erase(id)
		s.limite = vila.lenha.LIMITES[s.tipo]
	if not de_pe(d.local):
		# Demoliram com ela no ar: cai ali e volta a ser de todos.
		cair(n)
		return
	vila.som.tocar("entrega")
	vila.construcao.demolicao.poeira(d.para - Vector3.UP * 0.5, 0.8)
	if n in vila.lenha.pilhas:
		vila.tutu.ajuda.guardar_pilha(n, d.local)
		return
	var sobra: int = vila.lenha.excedente(vila.armazens.receber(d.local, "madeira", vila.lenha.rendimento(n)), d.local, "madeira")
	if sobra <= 0:
		vila.remover_arvore(n)
	else:
		vila.rotinas.reservas[n] = sobra
		cair(n)

func cair(n: Node3D) -> void:
	vila.voos[n] = Vector3.ZERO
	if n not in vila.lenha.pilhas:
		n.set_meta("do_tutu", true)

# --- Save -----------------------------------------------------------------------------------------------

# Vai junto da própria carga (a pilha ou a árvore), sem índice nenhum.
func dados(n: Node3D) -> Dictionary:
	if not voando(n):
		return {}
	var d: Dictionary = no_ar[n.get_instance_id()]
	# O destino demolido: ao abrir, ela cai lá mesmo.
	return {local = d.local.position if de_pe(d.local) else d.para, de = d.de, para = d.para, t = d.t, dura = d.dura}

static func valido(d: Variant) -> bool:
	if not d is Dictionary or not ["local", "de", "para"].all(func(c): return d.get(c) is Vector3 and d[c].is_finite()):
		return false
	return ["t", "dura"].all(func(c): return d.get(c) is float and is_finite(d[c]) and d[c] >= 0.0) and d.dura > 0.0 and d.dura < 20.0 and d.t <= d.dura

# A carga já foi posta no ar pelo save. Sem o destino de pé ou sem vaga, ela cai onde ia chegar, e não no mar do caminho.
func restaurar(n: Node3D, d: Dictionary) -> void:
	var tipo := tipo_de(n)
	var p := Vector2(d.local.x, d.local.z)
	var local: Node3D = vila.celeiros.proximo(p, 0.1) if tipo == "trigo" else vila.armazens.proximo(p, 0.1)
	if local == null or saldo_em(local, tipo).vagas() < quanto(n):
		n.position = d.para
		cair(n)
		return
	var id := n.get_instance_id()
	saldo_em(local, tipo).reservar_entrada(id, quanto(n))
	if n in vila.lenha.pilhas:
		var s = vila.lenha.pilhas[n]
		s.reservas = {id: s.quantidade}
		s.limite = s.quantidade
	vila.voos[n] = Vector3.ZERO
	no_ar[id] = {no = n, local = local, de = d.de, para = d.para, t = d.t, dura = d.dura, giro = n.quaternion}
