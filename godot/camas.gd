extends RefCounted

# Onde cada um dorme (Jean, 31 dez, "Meio-termo"): com a cidade grande, quem trabalhava longe chegava em casa já de dia.
# Casal, grávida, criança e quem cuida dela dormem na casa da família. Os outros, ao anoitecer, escolhem a cama livre mais perto
# e ficam com ela até acordar. Quem é do casal e está longe demais também dorme perto, só naquela noite.
# `m.cama` é a entrada da casa em que ele dorme hoje (vazia: a dele); `m.pouso`, a porta que vale agora. Dormir fora não muda `m.casa`:
# ocupação, família, creche e felicidade continuam na casa dele.
# Quem dorme fora deixa a cama livre pra outro. Sem cama acessível, passa a noite na praça.

# Em metros, em linha reta: daqui em diante a casa da família é longe demais, e a cama de perto precisa estar a menos da metade disso.
const LONGE := 90.0
# A própria casa ganha de outra que só é mais perto por isto.
const FOLGA := 8.0

var v: Node3D
# A conta da rodada: casa -> vagas, casa -> camas tomadas, e quem é da família.
var contado := -1.0
var vagas := {}
var tomadas := {}
var familia := {}
var de_noite := false

func _init(vila: Node3D) -> void:
	v = vila

func contar() -> void:
	var r = v.rotinas
	contado = r.relogio
	vagas.clear()
	tomadas.clear()
	familia.clear()
	for n in v.construcao.casas_em_ordem():
		vagas[n] = r.vagas_de(n)
		tomadas[n] = 0
	# Entrada -> os pais das crianças que moram ali, e quantos adultos ela tem.
	var pais := {}
	var adultos := {}
	for m in r.moradores:
		if m.casa == null:
			continue
		if m.crianca:
			for p in [0] + m.pais:
				pais.get_or_add(m.casa, {})[p] = true
		else:
			adultos[m.casa] = adultos.get(m.casa, 0) + 1
	for m in r.moradores:
		if m.pouso == null:
			continue
		if m.crianca or m.gravida_ate >= 0.0 or v.familias.juntos(m) or (m.casa != null and pais.has(m.casa) and (adultos[m.casa] == 1 or pais[m.casa].has(m.id))):
			familia[m] = true
		# O solteiro na rua ainda não escolheu: a cama dele está livre pra quem chegar antes.
		if m.cama != null or familia.has(m) or m.estado in ["em_casa", "entrar"]:
			var predio: Node3D = m.pouso.get_parent()
			tomadas[predio] = tomadas.get(predio, 0) + 1 + int(m.gravida_ate >= 0.0)

# Chamada por rotinas.voltar, de quem está indo dormir.
func escolher(m) -> void:
	m.sem_cama = false
	if not (v.rotinas.noite or m.exausto) or m.partindo or m.casa == null:
		m.cama = null
		return
	if m.cama != null or m.crianca or m.gravida_ate >= 0.0:
		return
	if contado != v.rotinas.relogio:
		contar()
	var p: Vector2 = v.rotinas.plano(m.corpo.position)
	var dele: Node3D = m.casa.get_parent()
	var ate_a_dele: float = p.distance_to(v.rotinas.plano(dele.global_position))
	var da_familia: bool = familia.has(m)
	if da_familia and (ate_a_dele <= LONGE or deixa_sozinha(m)):
		return
	var melhor: Node3D
	var menor := ate_a_dele * 0.5 if da_familia else INF
	for n in vagas:
		if tomadas.get(n, 0) >= vagas[n] or (da_familia and n == dele):
			continue
		var d: float = p.distance_to(v.rotinas.plano(n.global_position)) - (FOLGA if n == dele else 0.0)
		if d < menor:
			menor = d
			melhor = n
	if melhor == null:
		if da_familia:
			return
		m.sem_cama = true
		return
	if da_familia:
		tomadas[dele] -= 1
	tomadas[melhor] = tomadas.get(melhor, 0) + 1
	m.cama = v.construcao.ponto_de_uso(melhor, "entrada")

# A primeira rota falhou. A reserva antiga ainda está em m.cama. Descontar
# só a dele, sem liberar o lugar de outra visita que ficou na residência.
func tentar_cama(m, casa) -> bool:
	m.cama = v.construcao.ponto_de_uso(casa, "entrada")
	return v.rotinas.ir(m, v.rotinas.frente_da_casa(m), "voltar")

func outra_rota(m) -> bool:
	var r = v.rotinas
	var falhou: Node3D = m.cama.get_parent()
	contar()
	tomadas[falhou] -= 1
	contado = -1.0
	var opcoes := vagas.keys().filter(func(n): return n != falhou and tomadas[n] < vagas[n])
	var p: Vector3 = m.corpo.position
	opcoes.sort_custom(func(a, b): return p.distance_squared_to(a.position) < p.distance_squared_to(b.position))
	if m.casa != null and m.casa.get_parent() in opcoes:
		opcoes.erase(m.casa.get_parent())
		if tentar_cama(m, m.casa.get_parent()):
			return true
	for n in opcoes.slice(0, 3):
		if tentar_cama(m, n):
			return true
	m.cama = null
	m.sem_cama = true
	return r.ir(m, r.lugar_na_praca(m), "voltar")

# Sem ele, a criança da casa passaria a noite sem nenhum adulto da família.
func deixa_sozinha(m) -> bool:
	var ha_crianca := false
	for x in v.rotinas.moradores:
		if x == m or x.casa != m.casa:
			continue
		if x.crianca:
			ha_crianca = true
		elif x.cama == null and familia.has(x):
			return false
	return ha_crianca

# Anoiteceu com gente já voltando pra casa: também escolhe a cama, e só muda de rumo se for outra.
func anoitecer() -> void:
	if de_noite:
		return
	de_noite = true
	# Nenhuma escolha de ontem sobra pra hoje.
	for m in v.rotinas.moradores:
		if m.cama != null and m.estado not in ["em_casa", "entrar"]:
			m.cama = null
	for m in v.rotinas.moradores:
		if m.estado == "voltar":
			escolher(m)
			if m.cama != null and m.cama != m.casa:
				var ocioso: bool = m.sem_tarefa
				if not v.rotinas.voltar(m):
					m.esperar()
				m.sem_tarefa = ocioso

# A casa caiu: quem dormia nela de visita sai pela porta, e quem vinha escolhe outra.
func despejar(predio: Node3D) -> void:
	contado = -1.0
	for m in v.rotinas.moradores:
		if m.cama == null or m.cama.get_parent() != predio:
			continue
		if m.estado in ["em_casa", "entrar"]:
			m.corpo.position = v.rotinas.frente_da_casa(m)
			m.animar("Man_Idle")
		m.cama = null
		if m.estado in ["em_casa", "entrar", "sair", "voltar"]:
			m.esperar()

# --- Save: o índice da casa em que dorme fora ---

func restaurar(m, casas: Array, i: Variant) -> void:
	if i is int and i >= 0 and i < casas.size():
		m.cama = v.construcao.ponto_de_uso(casas[i], "entrada")
