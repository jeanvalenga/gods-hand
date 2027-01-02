extends RefCounted

# Pedreira (Jean, 26 dez): construção do Livro da Criação com vaga pra quatro pedreiros. A pedra sai devagar e nunca acaba; a
# solta, que rende mais, continua valendo a pena enquanto houver.
# As vagas são fixas (Jean, 31 dez): pronta, ela se enche sozinha dos mineiros mais perto, e cada um fica com o mesmo lugar
# (`m.pedreira` e `m.corte`) até mudar de ofício ou morrer. Um fica sempre de fora, na pedra solta da ilha (preencher).
# `recurso` é um dado de cada uma: hoje só pedra. Os minérios (planejamento 4.8 a 4.10) entram por aí.

const Modelo = preload("res://pedreira_modelo.gd")
const Gestos = preload("res://gestos.gd")
const TIPO := "Pedreira"
const VAGAS := 4
const RECURSO := "pedra"
# Segundos de trabalho por bloco em cada nível (na pedra solta são 2) e blocos por viagem. Ritmo do Jean (1 jan): cheia e ao lado
# do armazém, uns 45 por dia no nível 1 e 70 no 2, medido por pedreira_sim. No 2 o bloco demora mais porque são oito, com três
# por viagem: a 50 s ele passaria de 100.
# Melhorada (construcao.MELHORIAS; ideia 31, 28 dez), cabem mais e cada um leva mais: quem dá os números é vagas() e blocos().
static var SEGUNDOS := {"": 50.0, "pedreira_2": 85.0}
const CARGA := 1
const GOLPE_ATE := 32.0

var v: Node3D
# Prédio pronto -> {recurso, lote}. Uma por cidade (Ficha.unico), mas nada aqui depende disso.
var locais := {}
var espera := preload("res://espera_de_dica.gd").new()

var bocas: RefCounted

func _init(vila: Node3D) -> void:
	v = vila
	bocas = preload("res://boca_do_patio.gd").new(vila)

func registrar(n: Node3D, lote: Rect2, recurso := RECURSO) -> void:
	locais[n] = {recurso = recurso, lote = lote}
	v.relevo.abrir_patio(n, Modelo.BOCA, Modelo.VAO, Modelo.PISO)

# O martelo levou: quem tem pedra nas costas entrega, os outros procuram outro serviço.
func remover(n: Node3D) -> void:
	if not locais.erase(n):
		return
	bocas.esquecer(n)
	v.relevo.fechar_patio(n)
	for m in v.rotinas.moradores:
		if m.pedreira == n:
			largar(m)
		if m.fonte == n:
			m.esperar()

func melhoria(n: Node3D) -> Dictionary:
	return v.construcao.MELHORIAS.get(n.get_meta("nivel", ""), {})

func vagas(n: Node3D) -> int:
	return melhoria(n).get("postos", VAGAS)

func blocos(n: Node3D) -> int:
	return melhoria(n).get("blocos", CARGA)

func segundos(n: Node3D) -> float:
	return SEGUNDOS[n.get_meta("nivel", "")]

func todas_as_vagas() -> int:
	return locais.keys().reduce(func(soma, n): return soma + vagas(n), 0)

# --- Vaga fixa ---

func fixos(n: Node3D) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.pedreira == n)

# Os lugares que não são de ninguém.
func sem_dono(n: Node3D) -> Array:
	var donos := fixos(n).map(func(m): return m.corte)
	return range(vagas(n)).filter(func(vaga): return vaga not in donos)

# A vaga é dele. Quem estava só ajudando naquele lugar sai. Falso: já está cheia.
func fixar(m, n: Node3D) -> bool:
	if m.pedreira == n:
		return true
	if n not in locais:
		return false
	var livres := sem_dono(n)
	if livres.is_empty():
		return false
	m.pedreira = n
	# Já cortando lá: fica com o lugar em que está. Senão, de preferência um vazio.
	var usados := equipe(n).map(func(x): return x.posto)
	var vazios := livres.filter(func(vaga): return vaga not in usados)
	m.corte = m.posto if m.fonte == n and m.posto in livres else livres[0] if vazios.is_empty() else vazios[0]
	for x in equipe(n):
		if x != m and x.posto == m.corte:
			x.esperar()
	return true

func largar(m) -> void:
	m.pedreira = null
	m.corte = -1

# Vaga sem dono fica com o mineiro mais perto. O último de fora não entra: alguém continua atrás da pedra solta.
func preencher() -> void:
	var fora: Array = []
	for n in locais:
		var faltam := sem_dono(n).size()
		if faltam == 0:
			continue
		if fora.is_empty():
			fora = v.rotinas.moradores.filter(func(m): return m.oficio == v.rotinas.Oficios.PEDREIRO and m.pedreira == null)
		var onde: Vector3 = n.position
		# Quem já está ajudando nela não perde o bloco.
		fora.sort_custom(func(a, b): return (a.fonte == n and b.fonte != n) if (a.fonte == n) != (b.fonte == n) else a.corpo.position.distance_squared_to(onde) < b.corpo.position.distance_squared_to(onde))
		while faltam > 0 and fora.size() > 1:
			fixar(fora.pop_front(), n)
			faltam -= 1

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
	return no_mundo(n, Modelo.nivel(n).postos[vaga].centro)

# A grade fecha a caixa inteira em volta do prédio girado: a rota vai até a célula livre em frente à boca, e o pátio se anda
# pelo caminho do desenho (encostar e sair_do_patio).
func acesso(n: Node3D, vaga: int) -> Vector3:
	var q: Vector2 = passagem(n, vaga).pontos[0]
	return Vector3(q.x, n.position.y, q.y)

# Da célula livre à boca, dando a volta na quina do vizinho.
func passagem(n: Node3D, vaga: int) -> Dictionary:
	var lote: Rect2 = locais[n].lote
	var boca := no_mundo(n, Modelo.entrada(n, vaga)[0])
	var p := boca
	var fora := no_mundo(n, Vector2(0, 0.1)) - no_mundo(n, Vector2.ZERO)
	while lote.has_point(p):
		p += fora
	return bocas.ate(n, vaga, lote, boca, p, fora.normalized(), Modelo.BOCA)

# Chegou em frente à boca (rotinas.andar): entra pelo pátio até o posto dele e começa.
func encostar(m) -> void:
	m.caminho = passagem(m.fonte, m.posto).pontos.slice(1) + PackedVector2Array(Array(Modelo.entrada(m.fonte, m.posto)).map(func(q): return no_mundo(m.fonte, q)))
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

func no_patio(n: Node3D, p: Vector3) -> Vector2:
	var q: Vector3 = n.to_local(p)
	return Vector2(q.x, q.z)

# Quem está no pátio parte da boca, seja qual for o destino: a rota é calculada de lá (rotinas.calcular_rota)...
func origem(p: Vector3) -> Vector3:
	var n := dentro(p)
	return p if n == null else acesso(n, Modelo.caminho_perto(n, no_patio(n, p))[0])

# ...e o caminho do pátio, o da entrada ao contrário, vem antes dela (rotinas.iniciar_rota).
func sair_do_patio(p: Vector3) -> PackedVector2Array:
	var n := dentro(p)
	if n == null:
		return PackedVector2Array()
	var perto: Array = Modelo.caminho_perto(n, no_patio(n, p))
	var volta: Array = Array(Modelo.entrada(n, perto[0])).slice(0, perto[1] + 1)
	volta.reverse()
	var caminho := PackedVector2Array(volta.map(func(q): return no_mundo(n, q)))
	# Com um prédio por perto, passa pelo mesmo chão da entrada antes de seguir a rota.
	var saida := passagem(n, perto[0])
	if saida.apertado:
		var pontos: PackedVector2Array = saida.pontos.duplicate()
		pontos.reverse()
		caminho.append_array(pontos)
	return caminho

# Uma pessoa lá dentro só bate na rocha e nas pilhas; o pátio é livre (avora.bate_no_lote).
func partes(n: Node3D) -> Array:
	var giro := n.global_transform.basis.orthonormalized()
	return Modelo.nivel(n).solidos.map(func(s):
		var r: Rect2 = s[0]
		var alto: float = s[1]
		var q := r.get_center()
		return {giro = giro, inversa = giro.transposed(), centro = n.to_global(Vector3(q.x, alto * 0.5, q.y)), meia = Vector3(r.size.x, alto, r.size.y) * 0.5})

func comecar(m, tempo := 0.0) -> void:
	m.estado = "trabalhar"
	m.tempo = tempo if tempo > 0.0 else segundos(m.fonte)
	var olha: Vector2 = Modelo.nivel(m.fonte).postos[m.posto].olha
	var frente: Vector3 = m.fonte.global_transform.basis * Vector3(olha.x, 0, olha.y)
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
	m.tempo = segundos(m.fonte)
	if m.carga >= m.blocos or v.armazens.espaco("pedra") <= m.carga:
		m.fonte = null
		m.esperar()
		v.rotinas.decidir(m)

# --- Save: quem está cortando volta no mesmo posto, com o mesmo bloco pela metade ---

func dados_de(m) -> Dictionary:
	return {posto = m.posto, tempo = m.tempo, blocos = m.blocos} if m.estado == "trabalhar" and m.fonte in locais else {}

static func valido(d: Variant) -> bool:
	return d is Dictionary and d.get("posto") is int and d.posto >= 0 and d.get("blocos", 1) is int and d.get("blocos", 1) in range(1, 10) and d.get("tempo") is float and d.tempo > 0.0 and d.tempo <= SEGUNDOS.values().max()

func devolver_vaga(m, n: Node3D, corte: int) -> void:
	if corte in sem_dono(n):
		m.pedreira = n
		m.corte = corte

func restaurar(m, n: Node3D, d: Dictionary) -> void:
	if d.posto >= vagas(n) or equipe(n).any(func(x): return x.posto == d.posto):
		return
	m.fonte = n
	m.posto = d.posto
	m.blocos = mini(d.get("blocos", 1), blocos(n))
	m.tipo = locais[n].recurso
	comecar(m, minf(d.tempo, segundos(n)))

# Cada dono pro lugar dele. `de_fora`: sem pedra solta pra buscar, o mineiro sem vaga ajuda num lugar sem dono, uma viagem por vez.
func convocar(gente: Array, de_fora := false) -> void:
	var r = v.rotinas
	for n in locais:
		if gente.is_empty() or r.espaco_pedra <= 0:
			return
		var tomadas := equipe(n).map(func(m): return m.posto)
		var lugares: Array = sem_dono(n).map(func(vaga): return [vaga, gente]) if de_fora else gente.filter(func(m): return m.pedreira == n).map(func(m): return [m.corte, gente.filter(func(x): return x == m)])
		for lugar in lugares:
			var vaga: int = lugar[0]
			if vaga in tomadas:
				continue
			if gente.is_empty() or r.espaco_pedra <= 0:
				break
			if r.orcamento <= 0:
				r.falta_tentar = true
				return
			var fila: Array = lugar[1]
			# As tentativas do dono são só dele: um sem caminho não segura os outros.
			var m = r.reservar(fila, n if de_fora else fila[0].corpo, acesso(n, vaga), "buscar")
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
	return v.tr("PEDREIRA_DICA") % [v.construcao.nome_do_predio(n), fixos(n).size() + equipe(n).filter(func(m): return m.pedreira != n).size(), vagas(n)]
