extends RefCounted

# Creche (Jean e GPTÉCO, 28 dez): construção do Livro da Criação, quantas o jogador quiser. Dez crianças que
# moram perto passam o dia no pátio e voltam pra casa à noite. O que ela dá: a mãe descansa 30% menos até o próximo filho.
# Vaga (`m.creche`, e o lugar do pátio em `m.posto`): a creche mais perto com lugar, a até PERTO metros da casa e com caminho,
# as mais novas primeiro. Quem já tem fica até crescer ou se mudar pra longe; perder a casa não tira a vaga.
# Desconto: um por parto, na hora em que o recém-nascido ou um irmão tem vaga, sobre o descanso que ainda falta. Quem marca é
# `m.descontou`, que só zera no parto seguinte: demolir e refazer a creche não vale de novo.
# Quem cuida assume o posto antes de receber as crianças. À noite o vínculo basta para o desconto.
# A creche nunca segura ninguém: tudo o que chama a criança (mão, susto, sono, obra em cima) vem antes.

const Modelo = preload("res://creche_modelo.gd")
const Gestos = preload("res://gestos.gd")
const TIPO := "Creche"
const VAGAS := 10
const CUIDADOR := 10
const PERTO := 30.0
static var DESCANSO := 0.7
# Rotas por conferência de vaga (5 s) e por rodada (0,25 s): numa vila grande, tudo de uma vez dava engasgo.
const ROTAS := 6
const SAIDAS := 2
# Sem caminho até ela, tenta de novo depois deste tempo.
const SEM_CAMINHO := 60.0
# O recém-nascido fica um pouco em casa antes de sair pela primeira vez.
const PRIMEIROS := 40.0
# De noite saem um de cada vez pelo portão.
const ENTRE_SAIDAS := 0.9
# Pontos a mais que a volta pela quina de um vizinho pode pôr antes do portão.
const VOLTA := 12
const NA_CRECHE := ["ir_creche", "patio_creche", "creche"]

var v: Node3D
# Prédio pronto -> {lote}.
var locais := {}
# [casa, creche] (ids) -> [tem caminho, até quando vale a resposta].
var caminhos := {}
var rotas := ROTAS
var espera := preload("res://espera_de_dica.gd").new()
var bocas: RefCounted

func _init(vila: Node3D) -> void:
	v = vila
	bocas = preload("res://boca_do_patio.gd").new(vila)

func registrar(n: Node3D, lote: Rect2) -> void:
	locais[n] = {lote = lote}
	v.relevo.abrir_patio(n, Modelo.BOCA, Modelo.VAO, Modelo.PISO)

func remover(n: Node3D) -> void:
	if not locais.erase(n):
		return
	bocas.esquecer(n)
	v.relevo.fechar_patio(n)
	for m in v.rotinas.moradores:
		if onde(m) == n:
			sair(m)
	caminhos.clear()

# A creche dele: a da vaga da criança, ou a que o adulto cuida.
func onde(m) -> Node3D:
	return m.creche if m.creche != null else m.cuida

# Perdeu a vaga (cresceu, mudou, demoliram): quem estava lá ou a caminho procura outra coisa.
func sair(m) -> void:
	if m.cuida in locais:
		locais[m.cuida].erase("responsavel")
	m.creche = null
	m.cuida = null
	# Também quem ainda sai pela porta de casa pra ir até ela.
	if m.estado in NA_CRECHE or (m.estado == "sair" and m.depois_de_sair.get("estado") == "ir_creche"):
		m.esperar()

# --- Vagas -------------------------------------------------------------------------------------------

func matriculados(n: Node3D) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.creche == n)

func casa_de(m) -> Vector2:
	return v.rotinas.plano(m.casa.get_parent().global_position)

func perto_de_casa(m, n: Node3D) -> bool:
	return casa_de(m).distance_to(v.rotinas.plano(n.position)) <= PERTO

# A cada 5 s (familias.ETAPAS), depois dos partos.
func conferir() -> void:
	if locais.is_empty():
		return
	rotas = ROTAS
	var livres := {}
	for n in locais:
		livres[n] = range(VAGAS)
	var fila := []
	for m in v.rotinas.moradores:
		if m.creche != null and (not m.crianca or (m.casa != null and not perto_de_casa(m, m.creche))):
			sair(m)
		if m.creche != null:
			livres[m.creche].erase(m.posto)
		elif m.crianca and m.casa != null:
			fila.append(m)
	for n in locais:
		if livres[n].is_empty():
			livres.erase(n)
	if not livres.is_empty():
		matricular(fila, livres)
	procurar_cuidador()
	descontar()

# --- Quem cuida --------------------------------------------------------------------------------------

func cuidador(n: Node3D):
	return locais.get(n, {}).get("responsavel")

func atribuir(m, n: Node3D) -> void:
	m.cuida = n
	locais[n].responsavel = m

func retirar(m) -> void:
	if m != null and m.cuida != null:
		m.sem_cuidar_dia = v.ciclo.dias
		sair(m)

func pode_cuidar(m) -> bool:
	return not m.crianca and m.oficio == v.rotinas.Oficios.LIVRE and not m.partindo and m.sem_cuidar_dia != v.ciclo.dias

func aberta(n: Node3D) -> bool:
	var m = cuidador(n)
	return m != null and m.estado == "creche" and not m.partindo and v.oficios.disponivel(m)

# Primeiro os postos vazios. A troca por um idoso espera o fim do expediente.
func procurar_cuidador() -> void:
	if locais.is_empty():
		return
	var com_crianca := {}
	var idosos := []
	var livres := []
	for m in v.rotinas.moradores:
		if m.creche != null:
			com_crianca[m.creche] = true
	for m in v.rotinas.moradores:
		if m.cuida != null and (not pode_cuidar(m) or not com_crianca.has(m.cuida)):
			sair(m)
		if m.cuida == null and pode_cuidar(m) and v.oficios.disponivel(m) and m.creche_em <= v.rotinas.relogio:
			(idosos if m.idoso else livres).append(m)
	for n in com_crianca:
		if cuidador(n) == null:
			convocar(n, idosos if not idosos.is_empty() else livres)
	if v.rotinas.noite:
		for n in com_crianca:
			var atual = cuidador(n)
			if atual != null and not atual.idoso and atual.estado not in NA_CRECHE and not idosos.is_empty():
				sair(atual)
				convocar(n, idosos)

func convocar(n: Node3D, fila: Array) -> void:
	if fila.is_empty():
		return
	var melhor = fila[0]
	for m in fila:
		if distancia_de_casa(m, n) < distancia_de_casa(melhor, n):
			melhor = m
	fila.erase(melhor)
	atribuir(melhor, n)

func distancia_de_casa(m, n: Node3D) -> float:
	return (m.casa if m.casa != null else m.corpo).global_position.distance_to(n.position)

func matricular(fila: Array, livres: Dictionary) -> void:
	fila.sort_custom(func(a, b): return a.nasceu > b.nasceu)
	for m in fila:
		var perto := livres.keys().filter(func(n): return perto_de_casa(m, n))
		var de := casa_de(m)
		perto.sort_custom(func(a, b): return de.distance_squared_to(v.rotinas.plano(a.position)) < de.distance_squared_to(v.rotinas.plano(b.position)))
		for n in perto:
			var livre = rota_da_casa(m, n)
			if livre == null:
				return # Sem orçamento de rotas. A mais velha não passa na frente.
			if not livre:
				continue
			m.creche = n
			m.posto = livres[n].pop_front()
			if livres[n].is_empty():
				livres.erase(n)
			break

# Matrícula e desconto dividem o cache e o limite por conferência.
func rota_da_casa(m, n: Node3D) -> Variant:
	var par := [m.casa.get_instance_id(), n.get_instance_id()]
	if v.rotinas.relogio >= caminhos.get(par, [false, 0.0])[1]:
		if rotas <= 0:
			return null
		rotas -= 1
		caminhos[par] = [ha_caminho(m, n), v.rotinas.relogio + SEM_CAMINHO]
	return caminhos[par][0]

func ha_caminho(m, n: Node3D) -> bool:
	return not v.rotinas.calcular_rota(v.rotinas.frente_da_casa(m), acesso(n), "buscar", 0.0).is_empty()

# Crianças que moram perto e não têm vaga em nenhuma.
func esperando(n: Node3D) -> int:
	return v.rotinas.moradores.filter(func(m): return m.crianca and m.creche == null and m.casa != null and perto_de_casa(m, n)).size()

# --- O descanso da mãe --------------------------------------------------------------------------------

func descontar() -> void:
	var maes := {}
	for m in v.rotinas.moradores:
		if m.mulher and m.filhos > 0 and not m.descontou and m.gravida_ate < 0.0 and m.pronto_em + m.espera - v.familias.agora() > v.familias.FORMAR:
			maes[m.id] = m
	if maes.is_empty():
		return
	# Um irmão mantém a matrícula mesmo com o caminho fechado. Só dá o desconto quando dá pra chegar.
	for filho in v.rotinas.moradores:
		if filho.creche == null or filho.casa == null:
			continue
		if cuidador(filho.creche) == null or (not v.rotinas.noite and not aberta(filho.creche)):
			continue
		for p in filho.pais:
			if maes.has(p) and rota_da_casa(filho, filho.creche):
				encurtar(maes[p])
				maes.erase(p)

# O minuto de formar o casal fica inteiro. `espera` é o que conta de novo com o casal separado (familias.proxima_gravidez): o
# desconto vale sobre o que falta nos dois casos.
func encurtar(m) -> void:
	var agora: float = v.familias.agora()
	var junto: float = m.pronto_em - agora
	var separado: float = junto + m.espera
	if separado <= v.familias.FORMAR:
		return
	var novo := com_creche(junto)
	m.pronto_em = agora + novo
	m.espera = com_creche(separado) - novo
	m.descontou = true

func com_creche(falta: float) -> float:
	var formar: float = v.familias.FORMAR
	return formar + (falta - formar) * DESCANSO if falta > formar else falta

# --- Ir, brincar e voltar ------------------------------------------------------------------------------

func no_mundo(n: Node3D, q: Vector2) -> Vector2:
	return v.rotinas.plano(n.to_global(Vector3(q.x, 0, q.y)))

# Como na pedreira: a grade fecha o lote inteiro. A rota vai até a célula livre em frente ao portão, e o pátio se anda pelo
# caminho do desenho.
func acesso(n: Node3D) -> Vector3:
	var q: Vector2 = passagem(n).pontos[0]
	return Vector3(q.x, n.position.y, q.y)

# Da célula livre ao portão, dando a volta na quina do vizinho.
func passagem(n: Node3D) -> Dictionary:
	var lote: Rect2 = locais[n].lote
	var boca := no_mundo(n, Modelo.PORTAO[0])
	var p := no_mundo(n, Vector2(0, Modelo.BOCA))
	var fora := no_mundo(n, Vector2(0, 0.1)) - no_mundo(n, Vector2.ZERO)
	while lote.has_point(p):
		p += fora
	return bocas.ate(n, 0, lote, boca, p, fora.normalized(), Modelo.BOCA)

# De dia, quem tem vaga e está à toa vai pra lá. Tira da lista quem foi (rotinas.distribuir).
func levar(gente: Array) -> void:
	if locais.is_empty():
		return
	var r = v.rotinas
	var saidas := SAIDAS
	for i in range(gente.size() - 1, -1, -1):
		var m = gente[i]
		if onde(m) == null or m.recolhido or v.familias.idade(m) < PRIMEIROS or r.relogio < m.creche_em or not v.oficios.disponivel(m):
			continue
		if m.creche != null and not aberta(m.creche):
			continue
		if saidas <= 0:
			return
		saidas -= 1
		var alvo := acesso(onde(m))
		var origem: Vector3 = r.frente_da_casa(m) if m.estado == "em_casa" else m.corpo.position
		var rota: PackedVector2Array = r.calcular_rota(origem, alvo, "ir_creche", 0.0)
		if rota.is_empty():
			# Fechada por uma obra, por exemplo: brinca por aí e tenta mais tarde. A vaga continua dela.
			m.creche_em = r.relogio + SEM_CAMINHO
			if m.cuida != null:
				sair(m)
			continue
		if m.cuida != null:
			m.posto = CUIDADOR
		m.sem_tarefa = false
		m.passeio.clear()
		gente.remove_at(i)
		if m.estado == "em_casa":
			r.sair_para(m, rota, alvo, "ir_creche")
		else:
			r.iniciar_rota(m, rota, alvo, "ir_creche")

# Fim da rota (rotinas.andar): em frente ao portão, entra; no lugar, brinca.
func chegar(m) -> void:
	if deve_voltar(m) or m.recolhido:
		pra_casa(m)
		return
	if m.estado == "ir_creche":
		entrar_no_patio(m)
		return
	comecar(m)

func entrar_no_patio(m, restantes := 0) -> void:
	var pontos: PackedVector2Array = passagem(onde(m)).pontos.slice(1) + PackedVector2Array(Modelo.entrada(m.posto).map(func(q): return no_mundo(onde(m), q)))
	var inicio := maxi(0, pontos.size() - restantes) if restantes > 0 else 0
	m.caminho = pontos.slice(inicio)
	m.ultimo_ponto = pontos[inicio - 1] if inicio > 0 else v.rotinas.plano(m.corpo.position)
	m.estado = "patio_creche"
	m.pontos_restantes = m.caminho.size()
	m.distancia_restante = INF

func comecar(m) -> void:
	m.estado = "creche"
	m.tempo = 0.3 + m.posto * ENTRE_SAIDAS
	var olha: Vector2 = Modelo.LUGARES[m.posto].olha
	var frente: Vector3 = onde(m).global_transform.basis * Vector3(olha.x, 0, olha.y)
	m.direcao_final = atan2(frente.x, frente.z)
	Gestos.brincar(m, 0.0)

func deve_voltar(m) -> bool:
	return v.rotinas.noite or onde(m) == null or (m.creche != null and not aberta(m.creche))

# A cada passo de quem está no pátio.
func brincar(m, dt: float) -> void:
	if deve_voltar(m):
		m.tempo -= dt
		if m.tempo <= 0.0:
			pra_casa(m)
			return
	Gestos.brincar(m, dt)

func pra_casa(m) -> void:
	if not v.rotinas.voltar(m):
		m.esperar()
	m.sem_tarefa = true

# A creche em cujo pátio (ou casinha) o ponto do mundo está, ou null.
func dentro(p: Vector3) -> Node3D:
	for n in locais:
		var q: Vector3 = n.to_local(p)
		if maxf(absf(q.x), absf(q.z)) < Modelo.BOCA - 0.01:
			return n
	return null

# Quem está no pátio parte do portão (rotinas.calcular_rota), e o caminho até ele vem antes da rota (rotinas.iniciar_rota).
func origem(p: Vector3) -> Vector3:
	var n := dentro(p)
	return p if n == null else acesso(n)

func sair_do_patio(p: Vector3) -> PackedVector2Array:
	var n := dentro(p)
	if n == null:
		return PackedVector2Array()
	var q := Vector2(n.to_local(p).x, n.to_local(p).z)
	# Do lugar mais perto, o caminho de volta dele.
	var vaga: int = range(Modelo.LUGARES.size()).reduce(func(a, b): return b if q.distance_squared_to(Modelo.LUGARES[b].onde) < q.distance_squared_to(Modelo.LUGARES[a].onde) else a)
	var volta := Modelo.entrada(vaga)
	volta.pop_back()
	volta.reverse()
	if q.y > Modelo.PORTAO[-1].y and absf(q.x) < 0.76:
		volta = [Modelo.PORTAO[1], Modelo.PORTAO[0]]
	var caminho := PackedVector2Array(volta.map(func(x): return no_mundo(n, x)))
	# Com um prédio por perto, a rota começa de lado: sem passar por ela, a volta cortava a própria cerca ou a quina do vizinho.
	var saida := passagem(n)
	if saida.apertado or absf(n.to_local(acesso(n)).x) > 1.0:
		var pontos: PackedVector2Array = saida.pontos.duplicate()
		pontos.reverse()
		caminho.append_array(pontos)
	return caminho

# Uma pessoa lá dentro só bate no que é sólido; o pátio é livre (avora.bate_no_lote).
func partes(n: Node3D) -> Array:
	var giro := n.global_transform.basis.orthonormalized()
	return Modelo.SOLIDOS.map(func(s):
		var q: Vector2 = s[0].get_center()
		return {giro = giro, inversa = giro.transposed(), centro = n.to_global(Vector3(q.x, s[1] * 0.5, q.y)), meia = Vector3(s[0].size.x, s[1], s[0].size.y) * 0.5})

func dica(n: Node3D, cursor: Vector2, dt: float) -> String:
	if not espera.pronta(n, cursor, dt):
		return ""
	var fora := esperando(n)
	var quem = cuidador(n)
	var total := matriculados(n).size()
	var motivo := ""
	if total > 0 and quem == null:
		motivo = v.tr("CRECHE_FECHADA")
	elif quem != null and not v.rotinas.noite and not aberta(n):
		motivo = v.tr("CRECHE_AGUARDA")
	return v.tr("CRECHE_DICA") % [total, VAGAS] + (v.tr("CRECHE_DICA_FILA") % fora if fora > 0 else "") + motivo \
		+ ("" if quem == null else v.tr("CRECHE_DICA_CUIDA" + ("_IDOSO" if quem.idoso else "") + ("_F" if quem.mulher else "")))

# --- Save: a vaga, o lugar e se estava brincando; na mãe, se o desconto deste parto já foi ---------------

func dados_de(m) -> Dictionary:
	if onde(m) == null:
		return {}
	var d := {lugar = CUIDADOR if m.cuida != null else m.posto, brinca = m.estado == "creche"}
	# O percurso é fixo por posto. Basta saber quantos pontos faltam.
	if m.estado == "patio_creche":
		d.patio = m.caminho.size()
	return d

static func valido(d: Variant) -> bool:
	if not (d is Dictionary and d.get("lugar") is int and d.lugar >= 0 and d.lugar <= CUIDADOR and d.get("brinca") is bool):
		return false
	return not d.has("patio") or (not d.brinca and d.patio is int and d.patio > 0 and d.patio <= Modelo.entrada(d.lugar).size() + VOLTA)

func restaurar(m, n: Node3D, d: Dictionary) -> void:
	if n not in locais:
		return
	if d.lugar == CUIDADOR:
		if not pode_cuidar(m) or cuidador(n) != null:
			return
		atribuir(m, n)
	else:
		if not m.crianca or v.rotinas.moradores.any(func(o): return o != m and o.creche == n and o.posto == d.lugar):
			return
		m.creche = n
	m.posto = d.lugar
	if d.brinca:
		comecar(m)
	elif d.has("patio"):
		entrar_no_patio(m, d.patio)
