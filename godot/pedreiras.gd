extends RefCounted

# Pedreira (Jean, 26 dez): construção do Livro da Criação com vaga pra quatro pedreiros. A pedra sai devagar e nunca acaba; a
# solta, que rende mais, continua valendo a pena enquanto houver. O ofício é da vila: o pedreiro prefere a pedreira onde foi
# solto, e quem sobra das pedras soltas ocupa as vagas livres.
# `recurso` é um dado de cada uma: hoje só pedra. Os minérios (planejamento 4.8 a 4.10) entram por aí.

const Modelo = preload("res://pedreira_modelo.gd")
const Gestos = preload("res://gestos.gd")
const TIPO := "Pedreira"
const VAGAS := 4
const RECURSO := "pedra"
# Segundos de trabalho por bloco (na pedra solta são 2) e blocos por viagem. Ritmo do Jean (26 dez): com quatro, uns 20 por
# dia, menos de meio armazém. Leva um de cada vez: a noite e a fome não acham ninguém com horas de trabalho nas costas.
# Melhorada (construcao.MELHORIAS; ideia 31, 28 dez), cabem mais e cada um leva mais: quem dá os números é vagas() e blocos().
const SEGUNDOS := 120.0
const CARGA := 1
const GOLPE_ATE := 32.0

var v: Node3D
# Prédio pronto -> {recurso, lote}. Uma por cidade (Ficha.unico), mas nada aqui depende disso.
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

func melhoria(n: Node3D) -> Dictionary:
	return v.construcao.MELHORIAS.get(n.get_meta("nivel", ""), {})

func vagas(n: Node3D) -> int:
	return melhoria(n).get("postos", VAGAS)

func blocos(n: Node3D) -> int:
	return melhoria(n).get("blocos", CARGA)

func todas_as_vagas() -> int:
	return locais.keys().reduce(func(soma, n): return soma + vagas(n), 0)

# Os lugares mudam com o desenho novo: quem estava lá sai e volta pro dele. O bloco pela metade se perde.
func por_nivel(n: Node3D, nivel: String) -> void:
	var gente := equipe(n)
	preload("res://construcoes_modelo.gd").vestir_pedreira(n, nivel)
	for m in gente:
		m.esperar()

func equipe(n: Node3D) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.fonte == n)

# O modelo diz onde se trabalha, por onde se entra e o que é sólido (pedreira_modelo.gd); aqui vira ponto do mundo.
func no_mundo(n: Node3D, q: Vector2) -> Vector2:
	return v.rotinas.plano(n.to_global(Vector3(q.x, 0, q.y)))

func posto(n: Node3D, vaga: int) -> Vector2:
	return no_mundo(n, Modelo.nivel(n).postos[vaga])

# A grade fecha a caixa inteira em volta do prédio girado: a rota vai até a célula livre em frente à boca, e o pátio se anda
# pelo caminho do desenho (encostar e sair_do_patio).
func acesso(n: Node3D, vaga: int) -> Vector3:
	var lote: Rect2 = locais[n].lote
	var p := no_mundo(n, Modelo.entrada(n, vaga)[0])
	var fora := no_mundo(n, Vector2(0, 0.1)) - no_mundo(n, Vector2.ZERO)
	while lote.has_point(p):
		p += fora
	# Prédio colado: a célula livre mais perto pode estar além do vão.
	var livre: Vector2i = v.rotinas.perto(p)
	return Vector3(livre.x, n.position.y, livre.y) if v.rotinas.mapa.is_in_boundsv(livre) else Vector3(p.x, n.position.y, p.y)

# Chegou em frente à boca (rotinas.andar): entra pelo pátio até o posto dele e começa.
func encostar(m) -> void:
	m.caminho = PackedVector2Array(Array(Modelo.entrada(m.fonte, m.posto)).map(func(q): return no_mundo(m.fonte, q)))
	m.ultimo_ponto = v.rotinas.plano(m.corpo.position)
	m.estado = "encostar"
	# Conta de trava começa de novo: a rota acabou de chegar em zero e nenhum avanço contaria.
	m.pontos_restantes = m.caminho.size()
	m.distancia_restante = INF

# A pedreira em cujo pátio (ou rocha) o ponto do mundo está, ou null.
func dentro(p: Vector3) -> Node3D:
	for n in locais:
		var q: Vector3 = n.to_local(p)
		if maxf(absf(q.x), absf(q.z)) < Modelo.BOCA - 0.01:
			return n
	return null

func vaga_perto(n: Node3D, p: Vector3) -> int:
	var q: Vector3 = n.to_local(p)
	var desenho := Modelo.nivel(n)
	var xis: Array = desenho.eixos if q.z > Modelo.LEQUE else desenho.postos.map(func(c): return c.x)
	return range(vagas(n)).reduce(func(a, b): return b if absf(xis[b] - q.x) < absf(xis[a] - q.x) else a)

# Quem está no pátio parte da boca, seja qual for o destino: a rota é calculada de lá (rotinas.calcular_rota)...
func origem(p: Vector3) -> Vector3:
	var n := dentro(p)
	return p if n == null else acesso(n, vaga_perto(n, p))

# ...e o caminho do pátio, o da entrada ao contrário, vem antes dela (rotinas.iniciar_rota).
func sair_do_patio(p: Vector3) -> PackedVector2Array:
	var n := dentro(p)
	if n == null:
		return PackedVector2Array()
	var volta: Array = Array(Modelo.entrada(n, vaga_perto(n, p)))
	volta.pop_back()
	volta.reverse()
	if n.to_local(p).z > Modelo.LEQUE:
		volta.pop_front()
	return PackedVector2Array(volta.map(func(q): return no_mundo(n, q)))

# Uma pessoa lá dentro só bate na rocha e nas pilhas; o pátio é livre (avora.bate_no_lote).
func partes(n: Node3D) -> Array:
	var giro := n.global_transform.basis.orthonormalized()
	return Modelo.SOLIDOS.map(func(r: Rect2):
		var alto: float = Modelo.ALTO_DA_ROCHA if r.size.x > 3.0 else Modelo.ALTO_DA_PILHA
		var q := r.get_center()
		return {giro = giro, inversa = giro.transposed(), centro = n.to_global(Vector3(q.x, alto * 0.5, q.y)), meia = Vector3(r.size.x, alto, r.size.y) * 0.5})

func comecar(m, tempo := SEGUNDOS) -> void:
	m.estado = "trabalhar"
	m.tempo = tempo
	var frente: Vector3 = -m.fonte.global_transform.basis.z
	m.direcao_final = atan2(frente.x, frente.z)
	Gestos.trabalhar(m, 0.0, v.rotinas.folego(m))

# Quando a picareta encosta no corte, pó e lascas, só perto da câmera: de longe não se vê.
func bater(m, distancia2: float) -> void:
	if distancia2 < GOLPE_ATE * GOLPE_ATE and Gestos.bateu(m):
		Modelo.golpe(m.fonte, m.posto, v.milagres.efeitos)

# Um bloco pronto: vai pras costas de quem cortou, e a grua sobe o dela. Completou a viagem, ou não cabe mais um no armazém, sai.
func bloco(m) -> void:
	Modelo.icar(m.fonte)
	m.carga += 1
	v.rotinas.mostrar_pacote(m)
	m.tempo = SEGUNDOS
	if m.carga >= m.blocos or v.armazens.espaco("pedra") <= m.carga:
		m.fonte = null
		m.esperar()
		v.rotinas.decidir(m)

# --- Save: quem está cortando volta no mesmo posto, com o mesmo bloco pela metade ---

func dados_de(m) -> Dictionary:
	return {posto = m.posto, tempo = m.tempo, blocos = m.blocos} if m.estado == "trabalhar" and m.fonte in locais else {}

static func valido(d: Variant) -> bool:
	return d is Dictionary and d.get("posto") is int and d.posto >= 0 and d.get("blocos", 1) is int and d.get("blocos", 1) in range(1, 10) and d.get("tempo") is float and d.tempo > 0.0 and d.tempo <= SEGUNDOS

func restaurar(m, n: Node3D, d: Dictionary) -> void:
	if d.posto >= vagas(n) or equipe(n).any(func(x): return x.posto == d.posto):
		return
	m.fonte = n
	m.posto = d.posto
	m.blocos = mini(d.get("blocos", 1), blocos(n))
	m.tipo = locais[n].recurso
	comecar(m, d.tempo)

# Quem foi solto numa pedreira vai pra ela antes de tudo; os outros (`todos`) só depois das pedras soltas.
func convocar(gente: Array, todos: bool) -> void:
	var r = v.rotinas
	for n in locais:
		if gente.is_empty() or r.espaco_pedra <= 0:
			return
		var tomadas := equipe(n).map(func(m): return m.posto)
		for vaga in vagas(n):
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
			# Espaço pra um só: leva um, e a outra vaga do armazém não fica prometida.
			m.blocos = mini(blocos(n), r.espaco_pedra)
			r.espaco_pedra -= m.blocos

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
	return v.tr("PEDREIRA_DICA") % [v.construcao.nome_do_predio(n), equipe(n).size(), vagas(n)]
