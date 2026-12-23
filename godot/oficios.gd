extends RefCounted

# Fase 4 · Rodada 4A (desenho aprovado pelo Jean em 23 dez, ideia 22): o ofício de cada aldeão.
# Agricultor, lenhador e construtor; quem ainda não tem ofício é livre. O jogador dá o ofício soltando o aldeão, com
# a mão parada, no campo, numa árvore ou na obra. Desde a 4B.1 (Jean, 23 dez) quem tem ofício não volta a livre:
# soltar em outro lugar troca, sem aviso nem custo. Arremessar nunca muda ofício.
# O ofício é da vila, não do prédio: o agricultor prefere o campo onde foi solto e atende os outros.
# Quem faz o quê fica em rotinas.distribuir. O reprodutor só entra na 4C.

const Escala = preload("res://escala.gd")
const Marco = preload("res://marco.gd")
const LIVRE := ""
const AGRICULTOR := "agricultor"
const LENHADOR := "lenhador"
const CONSTRUTOR := "construtor"
const TODOS := [AGRICULTOR, LENHADOR, CONSTRUTOR]
const NOMES := {LIVRE: "OFICIO_LIVRE", AGRICULTOR: "OFICIO_AGRICULTOR", LENHADOR: "OFICIO_LENHADOR", CONSTRUTOR: "OFICIO_CONSTRUTOR"}
const VIRA := {AGRICULTOR: "OFICIO_VIRA_AGRICULTOR", LENHADOR: "OFICIO_VIRA_LENHADOR", CONSTRUTOR: "OFICIO_VIRA_CONSTRUTOR"}
const JA_E := {AGRICULTOR: "OFICIO_JA_AGRICULTOR", LENHADOR: "OFICIO_JA_LENHADOR", CONSTRUTOR: "OFICIO_JA_CONSTRUTOR"}
# Uniforme (aparencia.gd): palha, gorro, boné; o livre anda sem chapéu.
const CHAPEU := {LIVRE: 0, AGRICULTOR: 1, LENHADOR: 3, CONSTRUTOR: 2}
# Conhecimento do deus que libera o ofício ("" ou ausente = desde o começo), a mesma regra das fichas de construção.
# Sem ele o ofício não aparece no painel, nem apagado, e soltar aldeão não o dá (Jean, 23 dez).
static var exige := {}
const COR := {AGRICULTOR: "OuroForte", LENHADOR: "Folha", CONSTRUTOR: "Safira"}
# Lenhador (4B.1): basta uma árvore em pé, apontada pela mão ou com o tronco a até 2,5 m do dedo, também na beira da
# rua. Obra: até 1,5 m do lote (ou do traçado da estrada).
const PERTO_DA_ARVORE := 2.5
# Apontando a copa, o chão debaixo do mouse fica atrás da árvore: até esta distância vale conferir a linha da câmera.
const ATRAS_DA_ARVORE := 16.0
const FOLGA_DA_OBRA := 1.5
# Quem não é construtor rende 40% numa obra, e só um por obra que não tem construtor.
const RITMO_DO_AJUDANTE := 0.4
# Vila (25 moradores) libera o +. Uma vez Vila, a cidade não volta atrás.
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

func conhecido(oficio: String) -> bool:
	var preciso: String = exige.get(oficio, "")
	return preciso == "" or preciso in v.deus.conhecimentos

# --- Dar e tirar -----------------------------------------------------------------------------------

func dar(m, oficio: String, campo = null) -> void:
	m.campo_preferido = campo if oficio == AGRICULTOR else null
	m.obra_pedida = {}
	if m.oficio == oficio:
		return
	m.oficio = oficio
	v.Aparencia.vestir(m.corpo, CHAPEU[oficio])
	m.estilo = CHAPEU[oficio]
	# Só agricultor planta: larga o campo na hora. Quem já leva trigo, madeira ou pedra termina a entrega.
	if m.campo and oficio != AGRICULTOR and not m.socorro and m.trigo == 0 and m.estado in ["lavoura", "lavrar"]:
		m.esperar()

# Só adultos (4B): criança não tem ofício nem conta como livre.
func contar() -> Dictionary:
	var n := {LIVRE: 0, AGRICULTOR: 0, LENHADOR: 0, CONSTRUTOR: 0}
	for m in v.rotinas.moradores:
		if not m.crianca:
			n[m.oficio] += 1
	return n

# O nome no feminino quando é mulher (chave com _F). "Livre" serve para os dois.
func nome(tabela: Dictionary, oficio: String, m) -> String:
	return tr(tabela[oficio] + ("_F" if m.mulher and oficio != LIVRE else ""))

func texto_da_crianca(m) -> String:
	return tr("CRIANCA_MENINA" if m.mulher else "CRIANCA_MENINO") % v.familias.minutos_ate_crescer(m)

func de(corpo: Node3D):
	for m in v.rotinas.moradores:
		if m.corpo == corpo:
			return m
	return null

# O que aconteceria se o aldeão fosse solto aqui: {oficio, campo ou obra}, ou vazio (mantém o que tem).
# Com dois sentidos no mesmo lugar, vale o mais perto do dedo.
func lugar_de(chao: Variant) -> Dictionary:
	if chao == null or not liberado() or no_marco(chao):
		return {}
	var q := Vector2(chao.x, chao.z)
	var melhor := {}
	var perto := INF
	if conhecido(CONSTRUTOR):
		for o in v.construcao.obras:
			var d := distancia_da_obra(o, q)
			if d <= FOLGA_DA_OBRA and d < perto:
				perto = d
				melhor = {oficio = CONSTRUTOR, obra = o}
	if conhecido(AGRICULTOR):
		for c in v.campos.lista:
			var d: float = c.distancia(q)
			if d <= 0.5 and d < perto:
				perto = d
				melhor = {oficio = AGRICULTOR, campo = c}
	if conhecido(LENHADOR) and perto > 0.0 and distancia_da_arvore(chao) < perto:
		melhor = {oficio = LENHADOR}
	return melhor

func distancia_da_obra(o: Dictionary, q: Vector2) -> float:
	if o.tipo == "Estrada":
		return maxf(0.0, v.construcao.distancia_da_trilha(q, o.trilha) - v.construcao.MEIA_LARGURA)
	return q.distance_to(q.clamp(o.lote.position, o.lote.end))

# Até a árvore em pé mais perto do dedo: zero se a mão aponta pra ela, INF se não há nenhuma ao alcance. Em cima de
# prédio, só vale apontar pra árvore mesmo.
func distancia_da_arvore(chao: Vector3) -> float:
	var q := Vector2(chao.x, chao.z)
	var olho: Vector3 = v.camera.global_position
	var no_predio: bool = v.fixos.any(func(f: Rect2): return f.has_point(q))
	var perto := INF
	for a: Node3D in v.rotinas.reservas:
		if absf(a.position.x - q.x) > ATRAS_DA_ARVORE or absf(a.position.z - q.y) > ATRAS_DA_ARVORE:
			continue
		if a.scene_file_path.ends_with("/pedra.glb") or a in v.lenha.caidas or a in v.voos or a == v.segurado or a == v.tutu.carga:
			continue
		var local := a.global_transform.affine_inverse()
		if a in v.caixas:
			# A caixa sem os cantos: a copa é redonda.
			var copa: AABB = v.caixas[a]
			var canto := Vector3(copa.size.x, 0, copa.size.z) * 0.15
			if AABB(copa.position + canto, copa.size - canto * 2).intersects_segment(local * olho, local * chao) != null:
				return 0.0
		var d := q.distance_to(Vector2(a.position.x, a.position.z))
		if d <= PERTO_DA_ARVORE and not no_predio:
			perto = minf(perto, d)
	return perto

# Prévia com o aldeão na mão: o que ele vira se for solto agora. Com a mão em movimento, nada (seria arremesso).
func previa(corpo: Node3D, chao: Variant) -> String:
	var m = de(corpo)
	if m == null or not v.mao_parada():
		return ""
	var lugar := lugar_de(chao)
	if m.crianca:
		return texto_da_crianca(m) + ("" if lugar.is_empty() else tr("CRIANCA_NAO_TRABALHA"))
	if lugar.is_empty():
		return nome(NOMES, m.oficio, m)
	return nome(JA_E if m.oficio == lugar.oficio else VIRA, lugar.oficio, m)

# Solto com a mão parada (avora.largar). O corpo ainda vai pousar; o trabalho começa logo depois.
func soltar(corpo: Node3D, chao: Variant) -> void:
	var m = de(corpo)
	var lugar := lugar_de(chao)
	if m == null or m.crianca or lugar.is_empty():
		return
	var mudou: bool = m.oficio != lugar.oficio
	dar(m, lugar.oficio, lugar.get("campo"))
	m.obra_pedida = lugar.get("obra", {})
	m.recem = true
	if mudou:
		v.som.tocar("entrega")

# --- Painel do mural ---------------------------------------------------------------------------

func pode_gerir() -> bool:
	return v.cidade.nivel >= 1 or v.rotinas.moradores.size() >= MORADORES_PARA_GERIR

func disponivel(m) -> bool:
	return m.corpo != v.segurado and m.corpo != v.tutu.carga and m.corpo not in v.voos

# O + só pega gente livre, a mais perto do trabalho, de preferência sem nada nas mãos. Devolve o motivo se não deu.
func mais(oficio: String) -> String:
	if not conhecido(oficio):
		return tr("OFICIO_NAO_LIBERADO")
	if not pode_gerir():
		return tr("OFICIOS_AOS_25") % MORADORES_PARA_GERIR
	var onde := onde_trabalha(oficio)
	var melhor = null
	var menor := INF
	for m in v.rotinas.moradores:
		if m.crianca or m.oficio != LIVRE or not disponivel(m):
			continue
		var d: float = m.corpo.position.distance_to(onde) + 1000.0 * servico(m)
		if d < menor:
			menor = d
			melhor = m
	if melhor == null:
		return tr("OFICIOS_SEM_LIVRE")
	dar(melhor, oficio)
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

# Partida nova com 16: 3 de cada e 7 livres. Com mais gente (testador de FPS), a mesma proporção. Ofício ainda não
# liberado não é dado: a parte dele fica livre.
func repartir() -> void:
	var lista: Array = v.rotinas.moradores.filter(func(m): return not m.crianca)
	for i in lista.size():
		var k := i % 16
		dar(lista[i], TODOS[k % 3] if k < 9 and conhecido(TODOS[k % 3]) else LIVRE)

# Save de antes da 4A: ninguém tem ofício. Um agricultor por campo e mais um em cada campo enquanto houver gente
# (até um terço da vila), lenhadores no limite antigo (1 a cada 10, mínimo 2), 3 construtores e o resto livre.
# Quem estava num serviço segue nele.
func migrar(campos: int) -> void:
	var lista: Array = v.rotinas.moradores.duplicate()
	var n := lista.size()
	var quantos := {AGRICULTOR: mini(2 * campos, n / 3), LENHADOR: maxi(2, n / 10), CONSTRUTOR: 3}
	for oficio in TODOS.filter(conhecido):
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
# Na tela ele é o mural da vila (modelo em marco.gd).

# No plano da cidade: na praça, abaixo da rua de pedra, longe do depósito, do celeiro e do poço nos dois mapas.
# No mapa novo cai em cima de um assento dos sem-teto (rotinas.assentos_da_praca): assim só toma esse um.
const LUGAR := Vector2(3.143, 5.286)
const MEIO_LOTE := 0.45
const ALCANCE := 1.3
const ALTURA := Marco.ALTURA

func criar_marco() -> void:
	marco = MeshInstance3D.new()
	marco.name = "Marco"
	marco.mesh = Marco.malha()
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
	v.mao._predios_extras_conta = -1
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

# O dedo aponta para o marco (o mural na linha da câmera) ou para o chão junto dele.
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

# Texto do que está sob a mão livre: o marco, ou o ofício do aldeão apontado.
func dica(chao: Variant, corpo: Node3D, cursor: Vector2, dt: float) -> String:
	if not liberado():
		return ""
	var alvo = corpo if corpo != null and v.e_aldeao(corpo) else (marco if corpo == null and no_marco(chao) else null)
	if not espera.pronta(alvo, cursor, dt):
		return ""
	if alvo == marco:
		return tr("MARCO_DICA")
	var m = de(alvo)
	if m == null:
		return ""
	return texto_da_crianca(m) if m.crianca else nome(NOMES, m.oficio, m)
