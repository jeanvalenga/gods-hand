extends RefCounted

# Fase 4 · Rodada 4A (desenho aprovado pelo Jean em 23 dez, ideia 22): o ofício de cada aldeão.
# Agricultor, lenhador e construtor; quem não tem ofício é livre. O jogador dá o ofício soltando o aldeão, com a
# mão parada, no campo, na mata ou na obra; no marco da praça ele volta a livre. Arremessar nunca muda ofício.
# O ofício é da vila, não do prédio: o agricultor prefere o campo onde foi solto e atende os outros.
# Quem faz o quê fica em rotinas.distribuir. O reprodutor só entra na 4C.

const Escala = preload("res://escala.gd")
const Moldador = preload("res://moldador.gd")
const HUD = preload("res://hud.gd")
const LIVRE := ""
const AGRICULTOR := "agricultor"
const LENHADOR := "lenhador"
const CONSTRUTOR := "construtor"
const TODOS := [AGRICULTOR, LENHADOR, CONSTRUTOR]
const NOMES := {LIVRE: "OFICIO_LIVRE", AGRICULTOR: "OFICIO_AGRICULTOR", LENHADOR: "OFICIO_LENHADOR", CONSTRUTOR: "OFICIO_CONSTRUTOR"}
const VIRA := {LIVRE: "OFICIO_VIRA_LIVRE", AGRICULTOR: "OFICIO_VIRA_AGRICULTOR", LENHADOR: "OFICIO_VIRA_LENHADOR", CONSTRUTOR: "OFICIO_VIRA_CONSTRUTOR"}
const JA_E := {LIVRE: "OFICIO_JA_LIVRE", AGRICULTOR: "OFICIO_JA_AGRICULTOR", LENHADOR: "OFICIO_JA_LENHADOR", CONSTRUTOR: "OFICIO_JA_CONSTRUTOR"}
# Uniforme (aparencia.gd): palha, gorro, boné; o livre anda sem chapéu.
const CHAPEU := {LIVRE: 0, AGRICULTOR: 1, LENHADOR: 3, CONSTRUTOR: 2}
const COR := {AGRICULTOR: "OuroForte", LENHADOR: "Folha", CONSTRUTOR: "Safira"}
# Mata: três árvores em pé a até 8 m do dedo. Obra: até 1,5 m do lote (ou do traçado da estrada).
const ARVORES_DA_MATA := 3
const RAIO_DA_MATA := 8.0
const FOLGA_DA_OBRA := 1.5
# Quem não é construtor rende 40% numa obra, e só um por obra que não tem construtor.
const RITMO_DO_AJUDANTE := 0.4
# Vila (25 moradores) libera o + e o −. Uma vez Vila, a cidade não volta atrás.
const MORADORES_PARA_GERIR := 25

var v: Node3D
var marco: Node3D
var painel
var espera := preload("res://espera_de_dica.gd").new()

func _init(vila: Node3D) -> void:
	v = vila

# Mecânica liberada? Na campanha, sempre. A ilha introdutória ensina aos poucos.
func liberado() -> bool:
	return v.deus.sabe("oficios")

# --- Dar e tirar -----------------------------------------------------------------------------------

func dar(m, oficio: String, campo = null) -> void:
	m.campo_preferido = campo if oficio == AGRICULTOR else null
	m.obra_pedida = {}
	if m.oficio == oficio:
		return
	m.oficio = oficio
	v.Aparencia.vestir(m.corpo, CHAPEU[oficio])
	m.estilo = CHAPEU[oficio]
	# Livre não planta: larga o campo na hora. Quem já leva trigo, madeira ou pedra termina a entrega.
	if m.campo and oficio != AGRICULTOR and not m.socorro and m.trigo == 0 and m.estado in ["lavoura", "lavrar"]:
		m.esperar()

func contar() -> Dictionary:
	var n := {LIVRE: 0, AGRICULTOR: 0, LENHADOR: 0, CONSTRUTOR: 0}
	for m in v.rotinas.moradores:
		n[m.oficio] += 1
	return n

func de(corpo: Node3D):
	for m in v.rotinas.moradores:
		if m.corpo == corpo:
			return m
	return null

# O que aconteceria se o aldeão fosse solto aqui: {oficio, campo ou obra}, ou vazio (mantém o que tem).
# Com dois sentidos no mesmo lugar, vale o mais perto do dedo.
func lugar_de(chao: Variant) -> Dictionary:
	if chao == null or not liberado():
		return {}
	if no_marco(chao):
		return {oficio = LIVRE}
	var q := Vector2(chao.x, chao.z)
	var melhor := {}
	var perto := INF
	for o in v.construcao.obras:
		var d := distancia_da_obra(o, q)
		if d <= FOLGA_DA_OBRA and d < perto:
			perto = d
			melhor = {oficio = CONSTRUTOR, obra = o}
	for c in v.campos.lista:
		var d: float = c.distancia(q)
		if d <= 0.5 and d < perto:
			perto = d
			melhor = {oficio = AGRICULTOR, campo = c}
	if perto > 0.0 and distancia_da_mata(q) < perto:
		melhor = {oficio = LENHADOR}
	return melhor

func distancia_da_obra(o: Dictionary, q: Vector2) -> float:
	if o.tipo == "Estrada":
		return maxf(0.0, v.construcao.distancia_da_trilha(q, o.trilha) - v.construcao.MEIA_LARGURA)
	return q.distance_to(q.clamp(o.lote.position, o.lote.end))

# Até a árvore em pé mais perto, ou INF se aqui não é mata (nem na rua, na praça ou em cima de prédio).
func distancia_da_mata(q: Vector2) -> float:
	var perto := INF
	var n := 0
	for a: Node3D in v.rotinas.reservas:
		if absf(a.position.x - q.x) > RAIO_DA_MATA or absf(a.position.z - q.y) > RAIO_DA_MATA:
			continue
		if a.scene_file_path.ends_with("/pedra.glb") or a in v.lenha.caidas or a in v.voos or a == v.segurado:
			continue
		var d := q.distance_to(Vector2(a.position.x, a.position.z))
		if d <= RAIO_DA_MATA:
			n += 1
			perto = minf(perto, d)
	if n < ARVORES_DA_MATA or v.construcao.ligado(q, true) or v.fixos.any(func(f: Rect2): return f.has_point(q)):
		return INF
	return perto

# Prévia com o aldeão na mão: o que ele vira se for solto agora. Com a mão em movimento, nada (seria arremesso).
func previa(corpo: Node3D, chao: Variant) -> String:
	var m = de(corpo)
	if m == null or not v.mao_parada():
		return ""
	var lugar := lugar_de(chao)
	if lugar.is_empty():
		return tr(NOMES[m.oficio])
	return tr((JA_E if m.oficio == lugar.oficio else VIRA)[lugar.oficio])

# Solto com a mão parada (avora.largar). O corpo ainda vai pousar; o trabalho começa logo depois.
func soltar(corpo: Node3D, chao: Variant) -> void:
	var m = de(corpo)
	var lugar := lugar_de(chao)
	if m == null or lugar.is_empty():
		return
	var mudou: bool = m.oficio != lugar.oficio
	dar(m, lugar.oficio, lugar.get("campo"))
	m.obra_pedida = lugar.get("obra", {})
	m.recem = true
	if mudou:
		v.som.tocar("entrega")

# --- Contadores do marco ---------------------------------------------------------------------------

func pode_gerir() -> bool:
	return v.cidade.nivel >= 1 or v.rotinas.moradores.size() >= MORADORES_PARA_GERIR

func disponivel(m) -> bool:
	return m.corpo != v.segurado and m.corpo != v.tutu.carga and m.corpo not in v.voos

# O + só pega gente livre, a mais perto do trabalho, de preferência sem nada nas mãos. Devolve o motivo se não deu.
func mais(oficio: String) -> String:
	if not pode_gerir():
		return tr("OFICIOS_AOS_25") % MORADORES_PARA_GERIR
	var onde := onde_trabalha(oficio)
	var melhor = null
	var menor := INF
	for m in v.rotinas.moradores:
		if m.oficio != LIVRE or not disponivel(m):
			continue
		var d: float = m.corpo.position.distance_to(onde) + 1000.0 * servico(m)
		if d < menor:
			menor = d
			melhor = m
	if melhor == null:
		return tr("OFICIOS_SEM_LIVRE")
	dar(melhor, oficio)
	return ""

# O − solta quem está com menos serviço na mão.
func menos(oficio: String) -> String:
	if not pode_gerir():
		return tr("OFICIOS_AOS_25") % MORADORES_PARA_GERIR
	var melhor = null
	var menor := INF
	for m in v.rotinas.moradores:
		if m.oficio == oficio and disponivel(m) and servico(m) < menor:
			menor = servico(m)
			melhor = m
	if melhor == null:
		return tr("OFICIOS_NINGUEM")
	dar(melhor, LIVRE)
	return ""

# 0 à toa, 1 indo ou esperando, 2 trabalhando, 3 levando carga.
func servico(m) -> int:
	if m.carga > 0 or m.madeira > 0 or m.trigo > 0 or m.frete.get("retirado", false):
		return 3
	if m.estado in ["trabalhar", "construir", "lavrar"]:
		return 2
	return 1 if m.fonte or m.campo or not m.obra.is_empty() else 0

func onde_trabalha(oficio: String) -> Vector3:
	var centro: Vector3 = v.armazens.inicial.position
	match oficio:
		AGRICULTOR:
			var melhor = null
			for c in v.campos.lista:
				if melhor == null or v.campos.trabalhadores(c) < v.campos.trabalhadores(melhor):
					melhor = c
			if melhor != null:
				return Vector3(melhor.centro.x, centro.y, melhor.centro.y)
		CONSTRUTOR:
			if not v.construcao.obras.is_empty():
				return v.construcao.obras[0].alvo
	return centro

# --- Começo e saves antigos --------------------------------------------------------------------------

# Partida nova com 16: 3 de cada e 7 livres. Com mais gente (testador de FPS), a mesma proporção.
func repartir() -> void:
	var lista: Array = v.rotinas.moradores
	for i in lista.size():
		var k := i % 16
		dar(lista[i], TODOS[k % 3] if k < 9 else LIVRE)

# Save de antes da 4A: ninguém tem ofício. Um agricultor por campo e mais um em cada campo enquanto houver gente
# (até um terço da vila), lenhadores no limite antigo (1 a cada 10, mínimo 2), 3 construtores e o resto livre.
# Quem estava num serviço segue nele.
func migrar(campos: int) -> void:
	var lista: Array = v.rotinas.moradores.duplicate()
	var n := lista.size()
	var quantos := {AGRICULTOR: mini(2 * campos, n / 3), LENHADOR: maxi(2, n / 10), CONSTRUTOR: 3}
	for oficio in TODOS:
		var fila := lista.filter(func(m): return ja_faz(m, oficio)) + lista.filter(func(m): return not ja_faz(m, oficio))
		for m in fila.slice(0, quantos[oficio]):
			dar(m, oficio)
			lista.erase(m)
	for m in lista:
		dar(m, LIVRE)

func ja_faz(m, oficio: String) -> bool:
	match oficio:
		AGRICULTOR:
			return m.trigo > 0
		LENHADOR:
			return m.meta_corte > 0
	return not m.obra.is_empty()

# --- Marco da praça ----------------------------------------------------------------------------------

# No plano da cidade: na praça, abaixo da rua de pedra, longe do depósito, do celeiro e do poço nos dois mapas.
# No mapa novo cai em cima de um assento dos sem-teto (rotinas.assentos_da_praca): assim só toma esse um.
const LUGAR := Vector2(3.143, 5.286)
const MEIO_LOTE := 0.45
const ALCANCE := 1.3
const ALTURA := 2.0

func criar_marco() -> void:
	marco = MeshInstance3D.new()
	marco.name = "Marco"
	marco.mesh = malha_do_marco()
	var uv := LUGAR * (Escala.PRACA if v.mapa >= 2 else 1.0)
	var p: Vector2 = preload("res://construcao.gd").CENTRO + uv.rotated(-0.55)
	marco.position = Vector3(p.x, v.get_node("Deposito").position.y, p.y)
	marco.rotation.y = 0.55
	v.add_child(marco)
	v.fixos.append(lote_do_marco(marco.position))

func lote_do_marco(p: Vector3) -> Rect2:
	return Rect2(p.x - MEIO_LOTE, p.z - MEIO_LOTE, 2 * MEIO_LOTE, 2 * MEIO_LOTE)

func mover_marco(p: Vector3) -> void:
	var antigo := lote_do_marco(marco.position)
	marco.position = p
	var novo := lote_do_marco(p)
	var i: int = v.fixos.find(antigo)
	if i >= 0:
		v.fixos[i] = novo
	var r = v.rotinas
	if r.mapa.region.size != Vector2i.ZERO:
		r.liberar_lote(antigo)
		r.bloquear(novo)

# Save de antes da 4A: se o jogador deixou pilha, pedra, árvore ou o Tutu no lugar, vai pro ponto livre mais perto.
func acomodar_marco() -> void:
	var origem := marco.position
	for anel in range(0, 12):
		for i in maxi(1, anel * 6):
			var p := origem + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / maxi(1, anel * 6)) * anel
			if lugar_ok(p):
				if anel > 0:
					mover_marco(v.solo_em(p))
				return

func lugar_ok(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	var c = v.construcao
	if v.solo_em(p) == null or not c.na_praca(q, 0.8):
		return false
	for via in c.vias:
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q, via.a, via.b)) < via.raio + MEIO_LOTE:
			return false
	var lote := lote_do_marco(p).grow(0.4)
	var proprio := lote_do_marco(marco.position)
	if v.fixos.any(func(f: Rect2): return f != proprio and f.intersects(lote)):
		return false
	for n: Node3D in v.lenha.pilhas.keys() + v.rotinas.reservas.keys():
		if Vector2(n.position.x, n.position.z).distance_to(q) < 1.6:
			return false
	return true

# O dedo aponta para o marco (o poste na linha da câmera) ou para o chão junto dele.
func no_marco(chao: Variant) -> bool:
	if marco == null or chao == null or not marco.visible:
		return false
	if Vector2(chao.x - marco.position.x, chao.z - marco.position.z).length() <= ALCANCE:
		return true
	var caixa := AABB(marco.position - Vector3(0.7, 0, 0.7), Vector3(1.4, ALTURA, 1.4))
	return caixa.intersects_segment(v.camera.global_position, chao) != null

func clicar(chao: Variant) -> bool:
	if not liberado() or not no_marco(chao):
		return false
	painel.alternar()
	return true

# Mexendo com aldeões: um na mão ou o painel aberto. As auras ficam fortes.
func gerenciando() -> bool:
	return (painel != null and painel.aberto()) or (v.segurado != null and v.caixas.get(v.segurado) == v.CAIXA_ALDEAO)

# Texto do que está sob a mão livre: o marco, ou o ofício do aldeão apontado.
func dica(chao: Variant, corpo: Node3D, cursor: Vector2, dt: float) -> String:
	if not liberado():
		return ""
	var alvo = corpo if corpo != null and v.caixas.get(corpo) == v.CAIXA_ALDEAO else (marco if corpo == null and no_marco(chao) else null)
	if not espera.pronta(alvo, cursor, dt):
		return ""
	if alvo == marco:
		return tr("MARCO_DICA")
	var m = de(alvo)
	return tr(NOMES[m.oficio]) if m != null else ""

# Poste com três placas na cor e na forma de cada ofício (as mesmas da aura e do painel).
static func malha_do_marco() -> ArrayMesh:
	var m := Moldador.new(4)
	var viga := Color("6b4526")
	m.torno([Vector2(0.44, 0), Vector2(0.44, 0.1), Vector2(0.34, 0.16), Vector2(0, 0.16)], Vector3.ZERO, Color("958b7a"), 8, false)
	m.torno([Vector2(0.27, 0.16), Vector2(0.27, 0.28), Vector2(0.2, 0.33), Vector2(0, 0.33)], Vector3.ZERO, Color("857c6d"), 8, false)
	m.bloco(Vector3(0.14, 1.6, 0.14), Vector3(0, 1.0, 0), viga)
	m.bloco(Vector3(0.22, 0.1, 0.22), Vector3(0, 1.83, 0), viga.lightened(0.1))
	m.torno([Vector2(0.09, 1.88), Vector2(0.12, 1.96), Vector2(0, 2.06)], Vector3.ZERO, Color("f0b83a"), 8)
	for k in 3:
		var y := 1.58 - k * 0.36
		m.bloco(Vector3(0.52, 0.32, 0.05), Vector3(0, y, 0.1), viga.lightened(0.18), Vector3.ZERO, 0.02)
		var cor: Color = HUD.cor(COR[TODOS[k]])
		var lados: int = [12, 3, 4][k]
		m.forma = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, y - (0.03 if k == 1 else 0.0), 0.125))
		var giro: float = [0.0, PI, PI / 4][k]
		m.forma.basis = m.forma.basis * Basis(Vector3.UP, giro)
		m.torno([Vector2(0.15, 0), Vector2(0.15, 0.03), Vector2(0, 0.03)], Vector3.ZERO, Color.WHITE, lados, false)
		m.torno([Vector2(0.115, 0.03), Vector2(0.115, 0.045), Vector2(0, 0.045)], Vector3.ZERO, cor, lados, false)
		m.forma = Transform3D.IDENTITY
	return m.malha()
