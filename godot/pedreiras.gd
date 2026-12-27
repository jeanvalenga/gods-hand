extends RefCounted

# Pedreira (Jean, 26 dez): construção do Livro da Criação com vaga pra quatro pedreiros. A pedra sai devagar e nunca acaba; a
# solta, que rende mais, continua valendo a pena enquanto houver. O ofício é da vila: o pedreiro prefere a pedreira onde foi
# solto, e quem sobra das pedras soltas ocupa as vagas livres.
# `recurso` é um dado de cada uma: hoje só pedra. Os minérios (planejamento 4.8 a 4.10) entram por aí.

const TIPO := "Pedreira"
const VAGAS := 4
const RECURSO := "pedra"
# Segundos de trabalho por bloco (na pedra solta são 2) e blocos por viagem. Ritmo do Jean (26 dez): com quatro, uns 20 por
# dia, menos de meio armazém. Leva um de cada vez: a noite e a fome não acham ninguém com horas de trabalho nas costas.
const SEGUNDOS := 120.0
const CARGA := 1

var v: Node3D
# Prédio pronto -> {recurso, lote}.
var locais := {}
var espera := preload("res://espera_de_dica.gd").new()

func _init(vila: Node3D) -> void:
	v = vila

func registrar(n: Node3D, lote: Rect2, recurso := RECURSO) -> void:
	locais[n] = {recurso = recurso, lote = lote}

# O martelo levou: quem tem pedra nas costas entrega, os outros procuram outro serviço.
func remover(n: Node3D) -> void:
	if not locais.erase(n):
		return
	for m in v.rotinas.moradores:
		if m.pedreira == n:
			m.pedreira = null
		if m.fonte == n:
			m.esperar()

func equipe(n: Node3D) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.fonte == n)

# De frente pro corte, encostado na rocha: dois na frente e um de cada lado.
func posto(n: Node3D, vaga: int) -> Vector3:
	var h: float = v.construcao.fichas[TIPO].raio
	var q: Vector2 = [Vector2(-0.42 * h, h + 0.25), Vector2(0.42 * h, h + 0.25), Vector2(-h - 0.25, 0.3 * h), Vector2(h + 0.25, 0.3 * h)][vaga]
	return n.to_global(Vector3(q.x, 0, q.y))

# A grade fecha o retângulo inteiro em volta do prédio girado: a rota vai até a beira dele e o resto é em linha reta (encostar).
func acesso(n: Node3D, vaga: int) -> Vector3:
	var lote: Rect2 = locais[n].lote
	var p := posto(n, vaga)
	var fora := (p - n.position).slide(Vector3.UP).normalized() * 0.1
	while lote.has_point(Vector2(p.x, p.z)):
		p += fora
	# Prédio colado: a célula livre mais perto pode estar além do vão. O resto é em linha reta, do mesmo jeito.
	var livre: Vector2i = v.rotinas.perto(v.rotinas.plano(p))
	return Vector3(livre.x, p.y, livre.y) if v.rotinas.mapa.is_in_boundsv(livre) else p

# Chegou à beira (rotinas.andar): dá os últimos passos até a rocha e começa.
func encostar(m) -> void:
	var p := posto(m.fonte, m.posto)
	m.caminho = PackedVector2Array([Vector2(p.x, p.z)])
	m.estado = "encostar"
	# Conta de trava começa de novo: a rota acabou de chegar em zero e nenhum avanço contaria.
	m.distancia_restante = INF

func comecar(m) -> void:
	m.estado = "trabalhar"
	m.tempo = SEGUNDOS
	var frente: Vector2 = v.rotinas.plano(m.fonte.position - m.corpo.position)
	m.direcao_final = atan2(frente.x, frente.y)
	m.animar("Man_Clapping", v.rotinas.folego(m))

# Quem foi solto numa pedreira vai pra ela antes de tudo; os outros (`todos`) só depois das pedras soltas.
func convocar(gente: Array, todos: bool) -> void:
	var r = v.rotinas
	for n in locais:
		if gente.is_empty() or r.espaco_pedra <= 0:
			return
		var tomadas := equipe(n).map(func(m): return m.posto)
		for vaga in VAGAS:
			if vaga in tomadas:
				continue
			var fila := gente.filter(func(m): return m.pedreira == n)
			if fila.is_empty() and todos:
				fila = gente
			if fila.is_empty() or r.espaco_pedra <= 0:
				break
			if r.orcamento <= 0:
				r.falta_tentar = true
				return
			var m = r.reservar(fila, n, acesso(n, vaga), "buscar")
			if m == null:
				continue
			gente.erase(m)
			m.fonte = n
			m.posto = vaga
			m.tipo = locais[n].recurso
			r.espaco_pedra -= CARGA

# A pedreira apontada pela mão, ou a de até `folga` do dedo: {no, d}.
func perto_de(chao: Vector3, folga: float) -> Dictionary:
	if locais.is_empty():
		return {}
	var q := Vector2(chao.x, chao.z)
	var apontada: Node3D = v.construcao.predio_no_raio(chao)
	var melhor := {}
	for n in locais:
		var lote: Rect2 = locais[n].lote
		var d := 0.0 if n == apontada else q.distance_to(q.clamp(lote.position, lote.end))
		if d <= folga and d < melhor.get("d", INF):
			melhor = {no = n, d = d}
	return melhor

func dica(n: Node3D, cursor: Vector2, dt: float) -> String:
	if not espera.pronta(n, cursor, dt):
		return ""
	return v.tr("PEDREIRA_DICA") % [equipe(n).size(), VAGAS]
