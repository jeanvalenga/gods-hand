extends RefCounted

# Gestos do trabalho (Jean, 28 dez): cada serviço tem os dele, com a ferramenta na mão, no lugar da palma de sempre. Só
# desenho: nada aqui muda tempo, custo, reserva, rota, sorteio da simulação ou save.
#
# Os clipes são feitos uma vez, no esqueleto de sempre, e divididos por todos (aparencia.aliviar). Cada gesto em
# `desenhos()` diz onde ficam as mãos, os pés, o tronco e a ferramenta em poucas poses; o resto do corpo sai da conta
# (`posar`). Medidas no espaço do modelo: x pra esquerda dele, y pra cima, z pra frente, 1 = uns 25 cm na ilha; o aldeão
# tem 5,5 de altura e a mão alcança 1,9 a partir do ombro.
#
# GESTO NOVO: uma entrada em GESTOS, outra em `desenhos()` e o nome em SERVICOS. O lote de longe (multidao.gd) e as
# ferramentas entram sozinhos. Quem carrega alguma coisa não usa gesto: anda, corre e espera com os braços na carga (JEITOS).

const Campos = preload("res://campos.gd")

# O que cada gesto segura. `apoio` é o que fica parado no chão, na frente. `esquerda`: a ferramenta vai na outra mão.
# `alcance`: até onde a lâmina chega, pra pessoa se acertar com o tronco ou a pedra. `bate`: em que ponto do clipe ela encosta. `baixo`: levanta e abaixa mais devagar.
const GESTOS := {
	Martelo_Joelhos = {ferramenta = "martelo", apoio = "tabua_no_chao", baixo = true},
	Martelo_Em_Pe = {ferramenta = "martelo", apoio = "armacao"},
	Serrote = {ferramenta = "serrote", apoio = "cavalete"},
	Tabua = {ferramenta = "tabua"},
	Conferir = {ferramenta = "martelo"},
	Machado_De_Lado = {ferramenta = "machado", alcance = 4.25},
	Machado_De_Cima = {ferramenta = "machado", alcance = 4.25},
	Suor = {ferramenta = "machado", esquerda = true},
	Picareta = {ferramenta = "picareta", alcance = 3.15},
	Marreta = {ferramenta = "marreta", alcance = 3.15},
	Alavanca = {ferramenta = "alavanca", alcance = 3.0},
	Soquete = {ferramenta = "soquete"},
	Picareta_Na_Parede = {ferramenta = "picareta", alcance = 2.55, bate = 0.36},
	Talhadeira = {ferramenta = "martelo", apoio = "talhadeira", alcance = 2.45, bate = 0.2},
	Suor_Da_Picareta = {ferramenta = "picareta", esquerda = true},
	Foice = {ferramenta = "foice"},
	Enxada = {ferramenta = "enxada"},
	Semear = {ferramenta = "sementes", esquerda = true},
	Amarrar = {ferramenta = "feixe", esquerda = true, baixo = true},
	Fruta_Do_Alto = {ferramenta = "cesto", esquerda = true},
	Fruta_Do_Galho = {ferramenta = "cesto", esquerda = true},
	Catar = {baixo = true},
	Erguer = {baixo = true},
	Reza_De_Joelhos = {baixo = true},
	Reza_Ao_Ceu = {},
	Conversar = {},
	Espreguicar = {},
	Sentar = {baixo = true},
	Acenar = {},
	Pendurar = {},
	Pular = {},
	Dancar = {},
	Apontar = {},
}
# Serviço → gesto → peso no sorteio. O último de cada um é pausa: nunca é o primeiro gesto de quem chega.
const SERVICOS := {
	obra = {Martelo_Joelhos = 3, Martelo_Em_Pe = 3, Serrote = 3, Tabua = 3, Conferir = 1},
	estrada = {Martelo_Joelhos = 3, Soquete = 3, Conferir = 1},
	arvore = {Machado_De_Lado = 3, Machado_De_Cima = 3, Suor = 1},
	tora = {Machado_De_Cima = 4, Suor = 1},
	pedra = {Picareta = 3, Marreta = 3, Alavanca = 2},
	pedreira = {Picareta_Na_Parede = 3, Talhadeira = 3, Suor_Da_Picareta = 1},
	ceifa = {Foice = 4, Amarrar = 2},
	plantio = {Enxada = 3, Semear = 3},
	fruta = {Fruta_Do_Alto = 1, Fruta_Do_Galho = 1},
	pilha = {Catar = 1, Erguer = 1},
	reza = {Reza_De_Joelhos = 1, Reza_Ao_Ceu = 1},
	folga = {Espreguicar = 2, Sentar = 3, Acenar = 2},
	conversa = {Conversar = 1},
	recado = {Pendurar = 1},
	# No pátio da creche quem escolhe o gesto é o lugar (brincar), e não o sorteio.
	creche = {Pular = 1, Dancar = 1, Apontar = 1},
}
const PAUSAS := ["Conferir", "Suor", "Suor_Da_Picareta"]
# Quantas voltas do clipe antes de trocar de gesto.
const VOLTAS := Vector2i(2, 4)

# --- Quem faz o quê --------------------------------------------------------------------------------

# Sorteio próprio, só do desenho: não gasta número do sorteio da simulação.
static var sorte := RandomNumberGenerator.new()

static func servico(m) -> String:
	match m.estado:
		"construir":
			return "estrada" if m.obra.tipo == "Estrada" else "obra"
		"lavrar":
			return "ceifa" if m.campo != null and m.campo.estagio == Campos.DOURADO else "plantio"
		"rezar":
			return "reza"
	var lenha = m.sono.v.lenha
	if m.fonte in m.sono.v.pedreiras.locais:
		return "pedreira"
	if m.fonte in lenha.pilhas:
		return "pilha"
	if m.tipo == "fruta" and m.fonte in m.sono.v.mata.frutas:
		return "fruta"
	return "tora" if m.fonte in lenha.caidas else "pedra" if m.tipo == "pedra" else "arvore"

# Chamado a cada passo de quem está trabalhando parado. Troca de gesto no fim de umas voltas do clipe.
static func trabalhar(m, dt: float, ritmo: float) -> void:
	# Com a mão do deus em cima e medo dela, o golpe quase para: ele se encolhe e treme com a ferramenta (animacao_aldeao.gd).
	if m.postura.active and m.postura.susto > 0.01:
		ritmo *= 1.0 - 0.85 * m.postura.susto
	m.gesto_resta -= dt * ritmo
	# Quase todo passo é este: no meio do gesto, só o ritmo pode mudar.
	if m.armado and m.gesto_resta > 0.0:
		if m.player.speed_scale != ritmo:
			m.player.speed_scale = ritmo
		return
	var qual := servico(m)
	var atual: String = m.player.current_animation
	var novo := sortear(qual, atual)
	m.animar(novo, ritmo)
	var volta: float = m.player.current_animation_length
	# Dois que chegam juntos não batem juntos: cada um entra num ponto do gesto. Apanhar da pilha é uma vez só, do começo.
	if novo != atual and qual != "pilha":
		m.player.seek(sorte.randf() * volta)
	m.gesto_resta = volta * sorte.randi_range(VOLTAS.x, VOLTAS.y) * (0.5 if novo in PAUSAS else 1.0)
	if m.fonte != null and GESTOS[novo].has("alcance") and qual in ["arvore", "pedra", "pedreira"]:
		aproximar(m, GESTOS[novo].alcance)

# Os dois últimos sorteados de cada serviço saem da roda enquanto sobrar outro: a equipe da mesma obra não repete. Com dois
# gestos só, vale o peso: senão metade do campo estaria sempre amarrando feixe.
static var recentes := {}

static func sortear(qual: String, atual: String) -> String:
	var opcoes: Dictionary = SERVICOS[qual]
	var chegando := not opcoes.has(atual)
	var ultimos: Array = recentes.get_or_add(qual, [])
	var roda: Array = opcoes.keys()
	if roda.size() > 2:
		roda = roda.filter(func(nome): return nome != atual and not (chegando and nome in PAUSAS))
		for nome in ultimos:
			if roda.size() > 1:
				roda.erase(nome)
	elif chegando:
		roda = roda.filter(func(nome): return nome not in PAUSAS)
	var total := 0
	for nome in roda:
		total += opcoes[nome]
	var k := sorte.randi_range(1, total)
	for nome in roda:
		k -= opcoes[nome]
		if k <= 0:
			ultimos.append(nome)
			if ultimos.size() > 2:
				ultimos.pop_front()
			return nome
	return roda[0]

# A ferramenta acabou de encostar? Pra soltar pó na hora certa, no ritmo que for.
static func bateu(m) -> bool:
	var agora: float = m.player.current_animation_position / maxf(m.player.current_animation_length, 0.01)
	var antes: float = m.golpe_antes
	m.golpe_antes = agora
	var ponto: float = GESTOS.get(m.player.current_animation, {}).get("bate", -1.0)
	return antes < ponto and agora >= ponto and agora - antes < 0.5

# --- Tempo livre -----------------------------------------------------------------------------------

const PERTO_PRA_CONVERSA := 2.4
const EM_CIMA := 0.6
const PERTO_PRA_ACENAR := 8.0

# Parou no passeio (rotinas.andar): puxa conversa com quem também parou ali, acena, senta ou se espreguiça. Às vezes, nada.
static func folga(vila, m) -> void:
	if m.carregando:
		return
	var p: Vector3 = m.corpo.position
	var par = null
	var perto = null
	for o in vila.rotinas.moradores:
		if o == m or not o.corpo.visible or o.dormindo:
			continue
		var d: float = p.distance_squared_to(o.corpo.position)
		if d < PERTO_PRA_ACENAR * PERTO_PRA_ACENAR and (perto == null or d < p.distance_squared_to(perto.corpo.position)):
			perto = o
		if d < PERTO_PRA_CONVERSA * PERTO_PRA_CONVERSA and d > EM_CIMA * EM_CIMA and o.estado == "passeio_pausa" and not o.carregando and o.tempo > 1.0 and (par == null or d < p.distance_squared_to(par.corpo.position)):
			par = o
	if vila.recanto.dentro(Vector2(p.x, p.z)):
		comecar_folga(m, "Acenar" if sorte.randf() < 0.6 else "Sentar")
	elif par != null:
		# Um fala enquanto o outro escuta: meia volta de diferença.
		comecar_folga(m, "Conversar", par)
		if par.player.current_animation != "Conversar":
			comecar_folga(par, "Conversar", m)
		m.player.seek(fposmod(par.player.current_animation_position + m.player.current_animation_length / 2.0, m.player.current_animation_length))
	elif sorte.randf() < 0.75:
		var nome := sortear("folga", "")
		if nome == "Acenar" and perto == null or m.tempo < 3.0:
			nome = "Espreguicar"
		comecar_folga(m, nome, perto if nome == "Acenar" else null)

static func comecar_folga(m, nome: String, com = null) -> void:
	m.animar(nome)
	m.conversa_com = com if nome == "Conversar" else null
	# Sentar e conversar vão até ele levantar pra ir embora.
	m.gesto_resta = {Espreguicar = 1.0, Acenar = 2.0}.get(nome, INF) * m.player.current_animation_length
	if com != null:
		var rumo: Vector3 = com.corpo.position - m.corpo.position
		m.giro_alvo = angle_difference(m.corpo.rotation.y, atan2(rumo.x, rumo.z))
		m.fora_do_lugar = true

# A cada passo de quem está parado no passeio com um gesto.
static func folgar(m, dt: float) -> void:
	m.gesto_resta -= dt
	# O outro foi embora: não fica falando sozinho.
	if m.gesto_resta <= 0.0 or (m.conversa_com != null and m.conversa_com.player.current_animation != "Conversar"):
		m.conversa_com = null
		m.animar("Man_Idle")

# --- No pátio da creche ----------------------------------------------------------------------------

# Cada lugar tem o gesto dele (creche_modelo.LUGARES): palmas, dançar, pular ou apontar. Brinca um pouco, para e recomeça, cada
# criança no seu tempo e num ponto diferente do gesto.
const VOLTAS_DA_BRINCADEIRA := Vector2i(3, 7)

static func brincar(m, dt: float) -> void:
	m.gesto_resta -= dt
	var nome: String = preload("res://creche_modelo.gd").LUGARES[m.posto].gesto
	var atual: String = m.player.current_animation
	if m.gesto_resta > 0.0 and atual in [nome, "Man_Idle"]:
		return
	if atual == nome:
		m.animar("Man_Idle")
		m.gesto_resta = sorte.randf_range(0.8, 3.0)
		return
	m.animar(nome, sorte.randf_range(0.88, 1.12))
	var volta: float = m.player.current_animation_length
	# Quem chega parado começa do começo; os outros ficam desencontrados pela pausa, que é sorteada.
	if atual != "Man_Idle":
		m.player.seek(sorte.randf() * volta)
	m.gesto_resta = volta * sorte.randi_range(VOLTAS_DA_BRINCADEIRA.x, VOLTAS_DA_BRINCADEIRA.y) / m.player.speed_scale

# --- Só o desenho sai do lugar ---------------------------------------------------------------------
#
# A pessoa da simulação fica onde está. O desenho vira pra quem conversa com ela e chega mais perto (ou se afasta) do tronco
# e da pedra: a rota acaba na célula livre mais próxima, que cada vez fica a uma distância.

const PASSO_MAIOR := Vector2(-1.2, 1.7)

static func aproximar(m, alcance: float) -> void:
	var escala: float = m.corpo.scale.x
	var p: Vector3 = m.fonte.position - m.corpo.position
	# O raio do tronco na altura do machado e o da pedra na altura dela, nas medidas dos modelos.
	var raio: float = m.fonte.scale.x * (0.7 if m.tipo == "pedra" else 0.18)
	# Na pedreira ele já está de frente pro corte, à distância do desenho.
	var falta: float = preload("res://pedreira_modelo.gd").GOLPE if m.fonte in m.sono.v.pedreiras.locais else Vector2(p.x, p.z).length() - raio
	m.avanco_alvo = clampf(falta / escala - alcance, PASSO_MAIOR.x, PASSO_MAIOR.y)
	m.fora_do_lugar = true

# A rota de todo mundo que vem do mesmo lado acaba na mesma célula em volta do templo, e eles rezavam um dentro do outro.
# Quem chega dá uns passos até o primeiro lugar vago dos lados e só então reza.
const LUGARES_DA_REZA := 21
const ENTRE_QUEM_REZA := 0.95

# Sete por fila, a de trás no vão da frente.
static func lugar_da_reza(k: int) -> Vector3:
	var fila := k / 7
	var passos := ceili(k % 7 / 2.0) + 0.5 * (fila % 2)
	return Vector3(passos * 4.2 * (1.0 if k % 2 == 0 else -1.0), 0, -0.15 * passos * passos - 3.6 * fila)

static func rezar(m, gente: Array) -> void:
	var usados: Array = gente.filter(func(o): return o != m and o.estado == "rezar").map(func(o): return o.onde_reza)
	# Ele ainda está acabando de se virar pro templo.
	var virado := Basis(Vector3.UP, m.direcao_final if is_finite(m.direcao_final) else m.corpo.rotation.y).scaled(m.corpo.scale)
	m.lugar_da_reza = 0
	while m.lugar_da_reza < LUGARES_DA_REZA:
		var onde: Vector3 = m.corpo.position + virado * lugar_da_reza(m.lugar_da_reza)
		m.onde_reza = onde
		if not usados.any(func(p): return Vector2(p.x - onde.x, p.z - onde.z).length() < ENTRE_QUEM_REZA):
			break
		m.lugar_da_reza += 1
	if m.lugar_da_reza == 0:
		trabalhar(m, 0.0, 1.0)
		return
	var onde := lugar_da_reza(m.lugar_da_reza)
	m.animar("Man_Walk")
	m.lado_alvo = onde.x
	m.avanco_alvo = onde.z
	m.giro_alvo = atan2(m.lado_alvo, m.avanco_alvo)
	m.fora_do_lugar = true

# A cada passo de quem reza: chegou no lugar, ajoelha ou levanta os braços.
static func rezando(m) -> void:
	var onde := Vector2(m.lado_alvo, m.avanco_alvo)
	if not m.armado and Vector2(m.lado, m.avanco).is_equal_approx(onde):
		trabalhar(m, 0.0, 1.0)
		m.lado_alvo = onde.x
		m.avanco_alvo = onde.y

static func voltar_pro_lugar(m, ja := false) -> void:
	m.giro_alvo = 0.0
	m.avanco_alvo = 0.0
	m.lado_alvo = 0.0
	if ja:
		acomodar(m, INF)

static func acomodar(m, dt: float) -> void:
	# Quase sempre já está no lugar.
	if m.giro_visual == m.giro_alvo and m.lado == m.lado_alvo and m.avanco == m.avanco_alvo and m.giro_alvo + m.lado_alvo + m.avanco_alvo != 0.0:
		return
	m.giro_visual = rotate_toward(m.giro_visual, m.giro_alvo, 7.0 * dt) if is_finite(dt) else m.giro_alvo
	var onde := Vector2(m.lado, m.avanco).move_toward(Vector2(m.lado_alvo, m.avanco_alvo), 4.0 * dt) if is_finite(dt) else Vector2(m.lado_alvo, m.avanco_alvo)
	# O Vector2 guarda menos casas: sem isto o lugar nunca bate com o alvo.
	if onde.is_equal_approx(Vector2(m.lado_alvo, m.avanco_alvo)):
		m.lado = m.lado_alvo
		m.avanco = m.avanco_alvo
	else:
		m.lado = onde.x
		m.avanco = onde.y
	m.fora_do_lugar = m.giro_visual != 0.0 or onde != Vector2.ZERO or m.giro_alvo != 0.0 or m.avanco_alvo != 0.0 or m.lado_alvo != 0.0
	m.desvio = Transform3D(Basis(Vector3.UP, m.giro_visual), Vector3(onde.x, 0, onde.y))
	m.figura.transform = m.desvio
	# A luz da reza sobe de onde ele aparece.
	m.brilho.position = Vector3(onde.x, 6, onde.y)

# --- O que ele leva --------------------------------------------------------------------------------
#
# Cada carga tem dois jeitos, sorteados quando ele pega. Trabalhando, a carga fica no chão do lado dele.

const JEITOS := {madeira = ["ombro", "colo"], pedra = ["colo", "costas"], trigo = ["costas", "ombro"], fruta = ["colo", "ombro"]}
const COM_CARGA := {
	ombro = {Man_Walk = "Ombro_Andando", Man_Idle = "Ombro_Parado", Man_Run = "Ombro_Correndo"},
	colo = {Man_Walk = "Colo_Andando", Man_Idle = "Colo_Parado", Man_Run = "Colo_Correndo"},
	costas = {Man_Walk = "Costas_Andando", Man_Idle = "Costas_Parado", Man_Run = "Costas_Correndo"},
}

# Todos os clipes que este arquivo cria.
static func nomes() -> Array:
	var lista := GESTOS.keys()
	for jeito in COM_CARGA.values():
		lista.append_array(jeito.values())
	return lista

# Chamado por rotinas.mostrar_pacote, com quantas peças aparecem.
static func carregar(m, tipo: String, itens: int) -> void:
	var tinha: bool = m.carregando
	m.carregando = itens > 0
	m.pacote.visible = m.carregando
	if m.carregando:
		if not tinha or m.leva_tipo != tipo:
			# Grávida não leva nada na frente da barriga.
			var jeitos: Array = JEITOS[tipo].filter(func(j): return j != "colo" or m.gravida_ate < 0.0)
			m.jeito = jeitos[sorte.randi() % jeitos.size()]
		m.leva_tipo = tipo
		m.leva_itens = itens
		arrumar(m)
	if tinha != m.carregando:
		# Andando ou parado, os braços pegam ou soltam agora.
		var atual: String = m.player.current_animation
		for jeito in COM_CARGA:
			for nome in COM_CARGA[jeito]:
				if atual in [nome, COM_CARGA[jeito][nome]]:
					m.animar(nome, m.player.speed_scale)
					return

# Onde a carga está com o clipe de agora.
static func arrumar(m) -> void:
	var atual: String = m.player.current_animation
	var onde: String = "chao" if m.armado or atual == "Man_Sitting" else "costas" if atual in ["Man_Jump", "Man_Death", "Man_Standing"] else m.jeito
	if m.pacote.get_child_count() == 0:
		m.pacote.add_child(MeshInstance3D.new())
	var peca: MeshInstance3D = m.pacote.get_child(0)
	var malha_nova := malha_da_carga(m.leva_tipo, m.leva_itens, onde, m.jeito)
	if peca.mesh != malha_nova:
		peca.mesh = malha_nova

static var cargas := {}

# Tudo o que ele leva numa malha só, já no lugar, em volta do corpo dele. Dividida por todos.
static func malha_da_carga(tipo: String, itens: int, onde: String, jeito: String) -> Mesh:
	var saco := tipo == "pedra" and jeito == "costas"
	var limite: int = {madeira = 4, fruta = 1}.get(tipo, 3)
	var chave := [tipo, 1 if saco else mini(itens, limite), onde, saco]
	if not cargas.has(chave):
		cargas[chave] = malha_do_molde(molde_do_saco(onde)) if saco else juntar(tipo, chave[1], onde)
	return cargas[chave]

static func juntar(tipo: String, itens: int, onde: String) -> ArrayMesh:
	var peca := peca_da_carga(tipo)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in itens:
		st.append_from(peca, 0, lugar_da_peca(tipo, i, onde))
	if tipo == "trigo" and onde == "costas":
		var cordas := Molde.new()
		alcas(cordas, Vector3(0, 3.3, -0.75))
		st.append_from(malha_do_molde(cordas), 0, Transform3D.IDENTITY)
	var nova := st.commit()
	nova.surface_set_material(0, peca.surface_get_material(0))
	return nova

static func peca_da_carga(tipo: String) -> Mesh:
	if tipo == "trigo":
		return Campos.malha_feixe()
	if tipo == "fruta":
		return preload("res://mata.gd").malha_do_cesto()
	if not cargas.has(tipo):
		var peca: PrimitiveMesh = SphereMesh.new() if tipo == "pedra" else CylinderMesh.new()
		peca.radial_segments = 6 if tipo == "pedra" else 8
		peca.rings = 3 if tipo == "pedra" else 0
		var tinta := StandardMaterial3D.new()
		tinta.albedo_color = Color("87909e" if tipo == "pedra" else "95532c")
		peca.material = tinta
		cargas[tipo] = peca
	return cargas[tipo]

static func lugar_da_peca(tipo: String, i: int, onde: String) -> Transform3D:
	match tipo:
		"madeira":
			var deitada := Basis(Vector3.BACK if onde in ["colo", "costas"] else Vector3.RIGHT, PI / 2).scaled_local(Vector3(0.56, 1.25, 0.56))
			return Transform3D(deitada, {
				ombro = [Vector3(-0.72, 4.32, 0.1), Vector3(-1.27, 4.32, 0.25), Vector3(-1.0, 4.79, 0.0), Vector3(-1.55, 4.79, 0.15)],
				colo = [Vector3(0, 2.66, 0.95), Vector3(0.1, 2.66, 1.51), Vector3(-0.08, 3.14, 1.23), Vector3(0.05, 3.19, 0.68)],
				costas = [Vector3(0, 3, -1), Vector3(0, 3, -1.56), Vector3(0, 3.56, -1), Vector3(0, 3.56, -1.56)],
				chao = [Vector3(-1.75, 0.26, -0.3), Vector3(-2.32, 0.26, -0.15), Vector3(-2.03, 0.74, -0.25), Vector3(-2.88, 0.26, -0.35)]}[onde][i])
		"pedra":
			var centro: Vector3 = {ombro = Vector3(-1.0, 4.3, 0), colo = Vector3(0, 2.62, 1.12), costas = Vector3(0, 3, -1), chao = Vector3(-2.0, 0.16, -0.2)}[onde]
			return Transform3D(Basis.from_scale(Vector3(1, 0.62, 0.95)), centro + [Vector3(-0.42, 0, 0), Vector3(0.42, 0.04, 0), Vector3(0, 0.52, 0)][i])
		"fruta":
			return Transform3D(Basis.from_scale(Vector3.ONE * (2.0 if onde == "ombro" else 2.2)), {ombro = Vector3(-1.05, 4.02, 0.05), colo = Vector3(0, 2.15, 1.2), costas = Vector3(0, 2.7, -1.35), chao = Vector3(-1.9, 0, -0.1)}[onde])
	# Trigo: feixes deitados, espigas alternando os lados.
	var lado := 1.0 if i % 2 == 0 else -1.0
	if onde == "ombro":
		return Transform3D(Basis(Vector3.RIGHT, -PI / 2).scaled_local(Vector3.ONE * 2.6), Vector3([-0.78, -1.3, -1.02][i], [4.38, 4.38, 4.95][i], [1.0, 1.15, 0.9][i]))
	var base: Vector3 = {colo = Vector3(0, 2.6, 1.3), costas = Vector3(0, 3, -1), chao = Vector3(-2.2, 0.42, -0.2)}[onde]
	return Transform3D(Basis(Vector3.BACK, lado * PI / 2).scaled_local(Vector3.ONE * 2.6), base + Vector3(lado, 0.75 if i == 2 else 0.0, -0.8 if i == 1 else 0.0))

# --- A ferramenta na mão ---------------------------------------------------------------------------

# Chamado por Morador.animar sempre que o clipe muda: a ferramenta é a do clipe, e some com ele.
static func equipar(m, nome: String) -> void:
	var gesto: Dictionary = GESTOS.get(nome, {})
	m.armado = GESTOS.has(nome)
	if m.fora_do_lugar:
		voltar_pro_lugar(m, nome in ["Man_Jump", "Man_Death"])
	if m.ferramenta == null:
		if not gesto.has("ferramenta"):
			return
		m.ferramenta = criar_encaixe(m.postura.ossos)
		sombrear(m, m.sombra)
	var encaixe: BoneAttachment3D = m.ferramenta
	encaixe.visible = gesto.has("ferramenta")
	encaixe.get_meta("apoio").visible = gesto.has("apoio")
	if not encaixe.visible:
		return
	var osso := empunhar(m.postura.ossos, nome)
	if encaixe.bone_idx != osso:
		encaixe.bone_idx = osso
	(encaixe.get_child(0) as MeshInstance3D).mesh = malha(gesto.ferramenta)
	if gesto.has("apoio"):
		(encaixe.get_meta("apoio") as MeshInstance3D).mesh = malha(gesto.apoio)

# A ferramenta só faz sombra bem de perto (animacao_aldeao.gd): mais longe ela é um risco no chão e custa outro desenho.
const SOMBRA_ATE := 16.0

static func sombrear(m, com_sombra: bool) -> void:
	m.sombra = com_sombra
	if m.ferramenta != null:
		var modo := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if com_sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(m.ferramenta.get_child(0) as MeshInstance3D).cast_shadow = modo
		(m.ferramenta.get_meta("apoio") as MeshInstance3D).cast_shadow = modo

# Põe o osso da ferramenta no meio da mão fechada. Devolve o osso.
static func empunhar(esqueleto: Skeleton3D, nome: String) -> int:
	var osso := esqueleto.find_bone(osso_da_ferramenta(nome))
	esqueleto.set_bone_pose_position(osso, pega["Palm.L" if GESTOS[nome].get("esquerda", false) else "Palm.R"].meio / ESCALA)
	return osso

# Os dois vão no esqueleto, então somem com ele quando a pessoa entra no lote de longe.
static func criar_encaixe(ossos: Skeleton3D) -> BoneAttachment3D:
	var encaixe := BoneAttachment3D.new()
	encaixe.name = "Ferramenta"
	ossos.add_child(encaixe)
	var peca := MeshInstance3D.new()
	peca.scale = Vector3.ONE / ESCALA
	encaixe.add_child(peca)
	var apoio := MeshInstance3D.new()
	apoio.name = "Apoio"
	apoio.transform = no_modelo.affine_inverse()
	ossos.add_child(apoio)
	encaixe.set_meta("apoio", apoio)
	return encaixe

# Osso que nenhuma peça do corpo usa, filho da palma: nos gestos ele é a ferramenta.
static func osso_da_ferramenta(nome: String) -> String:
	return "MiddleHand.L" if GESTOS[nome].get("esquerda", false) else "MiddleHand.R"

# --- Os gestos -------------------------------------------------------------------------------------
#
# Cada um: `dura` (segundos) e `poses`, uma lista de [instante de 0 a 1, o que muda, como chega]. O que a pose não diz
# continua como na anterior, e a última tem de ser igual à primeira. Como chega: "" macio, "bate" acelerando, "volta" freando.
#
#   mao      centro da empunhadura principal            corpo    quanto a bacia sai do lugar de pé
#   cabo     pra onde a cabeça da ferramenta aponta      dobra    tronco: x pra frente, y gira pra esquerda, z tomba
#   gume     pra onde ela bate                           bacia    o mesmo, na bacia
#   livre    a mão sem a ferramenta, e `dedos` dela      olha     ponto que a cabeça procura
#   pega     de 0 (solta) a 1 (na ferramenta), em        pe_e/d   tornozelos; `ponta_e/d`: x levanta o calcanhar, y abre
#            `pega_em`, medida ao longo do cabo          joelho_e/d, cotovelo_e/d   pra onde dobram
#   passo    quanto o conjunto todo vai pra frente, pra alcançar o tronco
#   solta    1: a mão principal também está vazia. Aí `polegar_d` e `polegar_e` dizem pra onde vira cada polegar (zero: tanto
#            faz) e `dedos_d` são os dedos da principal
const EM_PE := {
	mao = Vector3(-0.8, 2.2, 0.4), cabo = Vector3(0, 0, 1), gume = Vector3(0, -1, 0),
	livre = Vector3(0.75, 1.95, 0.2), dedos = Vector3(0, -1, 0.1), pega = 0.0, pega_em = -0.9,
	solta = 0.0, polegar_d = Vector3.ZERO, polegar_e = Vector3.ZERO, dedos_d = Vector3(0, -1, 0.1),
	passo = 0.0, corpo = Vector3.ZERO, dobra = Vector3.ZERO, bacia = Vector3.ZERO, olha = Vector3(0, 3.5, 4),
	pe_e = Vector3(0.45, 0.054, -0.1), pe_d = Vector3(-0.45, 0.054, -0.1), ponta_e = Vector3(0, 14, 0), ponta_d = Vector3(0, -14, 0),
	joelho_e = Vector3(0.25, 0, 1), joelho_d = Vector3(-0.25, 0, 1),
	cotovelo_e = Vector3(0.7, -0.7, -0.4), cotovelo_d = Vector3(-0.7, -0.7, -0.4),
}

static func desenhos() -> Dictionary:
	# Um joelho no chão, o outro pé plantado na frente.
	var joelhos := {corpo = Vector3(0, -1.1, 0.05), pe_e = Vector3(0.62, 0.054, 0.75), pe_d = Vector3(-0.45, 0.62, -1.0), ponta_d = Vector3(62, 0, 0),
		joelho_d = Vector3(-0.2, -1, 0.6), olha = Vector3(0, 0.4, 1.9)}
	# Pés abertos, um na frente, pra golpe de duas mãos. O corpo dá um passo até a árvore ou a pedra.
	var golpe := {pega = 1.0, pe_e = Vector3(0.62, 0.054, 1.15), pe_d = Vector3(-0.68, 0.054, 0.05), ponta_d = Vector3(0, -38, 0), corpo = Vector3(0, -0.18, 0.62),
		cotovelo_e = Vector3(0.8, -0.6, 0.0), cotovelo_d = Vector3(-0.8, -0.6, -0.1)}
	return {
		Martelo_Joelhos = {dura = 2.6, base = joelhos.merged({livre = Vector3(0.5, 0.86, 1.36), dedos = Vector3(-0.4, -0.4, 0.8), dobra = Vector3(38, 0, 0)}), poses = bater([
			{mao = Vector3(-0.72, 2.1, 1.15), cabo = Vector3(0.12, 0.85, 0.25), gume = Vector3(0, -0.35, 0.85), dobra = Vector3(30, -10, 0)},
			{mao = Vector3(-0.34, 0.98, 0.72), cabo = Vector3(0.2, -0.05, 1), gume = Vector3(0, -1, -0.05), dobra = Vector3(42, 4, 0)}],
			[0.16, 0.36, 0.56], {mao = Vector3(-0.8, 1.55, 1.05), cabo = Vector3(-0.1, 0.5, 0.85), livre = Vector3(0.12, 0.84, 1.42), olha = Vector3(0.1, 0.5, 1.6)}, 0.78)},
		Martelo_Em_Pe = {dura = 2.3, base = {livre = Vector3(0.78, 2.82, 1.62), dedos = Vector3(-0.35, 0.1, 0.9), olha = Vector3(-0.1, 2.6, 1.9), dobra = Vector3(10, 0, 0),
			pe_e = Vector3(0.5, 0.054, 0.5), pe_d = Vector3(-0.55, 0.054, -0.35), corpo = Vector3(0, -0.06, 0.1)}, poses = bater([
			{mao = Vector3(-0.85, 4.15, 0.75), cabo = Vector3(0.1, 0.95, -0.15), gume = Vector3(0, 0.15, 0.95), dobra = Vector3(2, -16, 0)},
			{mao = Vector3(-0.42, 3.02, 0.82), cabo = Vector3(0.18, -0.04, 1), gume = Vector3(0, -1, -0.04), dobra = Vector3(16, 6, 0)}],
			[0.2, 0.46, 0.72], {mao = Vector3(-0.9, 3.15, 1.2), cabo = Vector3(-0.1, 0.7, 0.6)}, 0.88)},
		Serrote = {dura = 2.4, base = {livre = Vector3(0.62, 2.05, 1.55), dedos = Vector3(0.1, -0.15, 1), dobra = Vector3(30, -8, 0), olha = Vector3(-0.3, 1.8, 1.9), corpo = Vector3(0, -0.12, 0.0),
			pe_e = Vector3(0.6, 0.054, 0.75), pe_d = Vector3(-0.6, 0.054, -0.45), ponta_d = Vector3(0, -30, 0), cabo = Vector3(0, -0.30, 0.95), gume = Vector3(0, -0.95, -0.30),
			cotovelo_d = Vector3(-0.35, 0.2, -1)}, poses = [
			[0.0, {mao = Vector3(-0.42, 2.62, 0.42)}], [0.14, {mao = Vector3(-0.42, 2.36, 1.22), dobra = Vector3(35, 2, 0)}], [0.28, {mao = Vector3(-0.42, 2.62, 0.42), dobra = Vector3(30, -8, 0)}],
			[0.42, {mao = Vector3(-0.42, 2.34, 1.25), dobra = Vector3(35, 2, 0)}], [0.56, {mao = Vector3(-0.42, 2.60, 0.42), dobra = Vector3(30, -8, 0)}],
			[0.70, {mao = Vector3(-0.42, 2.30, 1.28), dobra = Vector3(36, 3, 0)}], [0.84, {mao = Vector3(-0.42, 2.62, 0.40), dobra = Vector3(30, -8, 0)}], [1.0, {}]]},
		Tabua = {dura = 3.6, base = {pega = 1.0, pega_em = 1.3, cabo = Vector3(1, 0, 0), gume = Vector3(0, 0, 1), cotovelo_e = Vector3(0.9, -0.5, 0.1), cotovelo_d = Vector3(-0.9, -0.5, 0.1),
			pe_e = Vector3(0.55, 0.054, 0.45), pe_d = Vector3(-0.55, 0.054, -0.35)}, poses = [
			[0.0, {mao = Vector3(-0.65, 1.55, 1.15), corpo = Vector3(0, -0.5, 0.0), dobra = Vector3(34, 0, 0), olha = Vector3(0, 1.2, 2.2)}],
			[0.10, {}],
			[0.34, {mao = Vector3(-0.65, 3.5, 1.15), corpo = Vector3(0, -0.02, 0.05), dobra = Vector3(2, 0, 0), olha = Vector3(0, 4.2, 3)}],
			[0.50, {mao = Vector3(-0.65, 4.95, 0.85), dobra = Vector3(-7, 0, 0), olha = Vector3(0, 6.2, 2.4)}],
			[0.58, {mao = Vector3(-0.65, 4.85, 1.2), corpo = Vector3(0, 0, 0.2), dobra = Vector3(2, 0, 0), cabo = Vector3(1, 0.05, 0)}, "bate"],
			[0.66, {mao = Vector3(-0.65, 4.95, 0.95), cabo = Vector3(1, -0.05, 0)}], [0.72, {mao = Vector3(-0.65, 4.85, 1.2), cabo = Vector3(1, 0, 0)}, "bate"],
			[0.80, {}], [1.0, {mao = Vector3(-0.65, 1.55, 1.15), corpo = Vector3(0, -0.5, 0.0), dobra = Vector3(34, 0, 0), olha = Vector3(0, 1.2, 2.2)}]]},
		Conferir = {dura = 5.0, base = {mao = Vector3(-1.0, 2.75, 0.7), cabo = Vector3(0.0, 0.8, -0.6), gume = Vector3(0, 0.65, 0.75), dobra = Vector3(-5, 0, 0)}, poses = [
			[0.0, {livre = Vector3(0.12, 4.78, 0.78), dedos = Vector3(-1, 0.1, 0.1), cotovelo_e = Vector3(0.9, -0.3, 0.3), olha = Vector3(1.2, 5.2, 4), corpo = Vector3(0.06, 0, 0)}],
			[0.10, {}], [0.26, {olha = Vector3(-1.6, 5.0, 4), dobra = Vector3(-5, -10, 0), corpo = Vector3(-0.08, 0, 0)}], [0.40, {}],
			[0.52, {livre = Vector3(0.75, 4.15, 1.65), dedos = Vector3(0.1, 0.35, 1), dobra = Vector3(0, -6, 0), olha = Vector3(0.4, 5.4, 4)}],
			[0.60, {livre = Vector3(0.75, 4.0, 1.6)}], [0.68, {livre = Vector3(0.6, 4.15, 1.68)}], [0.76, {}],
			[0.90, {livre = Vector3(0.12, 4.78, 0.78), dedos = Vector3(-1, 0.1, 0.1), olha = Vector3(1.2, 5.2, 4), dobra = Vector3(-5, 0, 0), corpo = Vector3(0.06, 0, 0)}], [1.0, {}]]},
		Machado_De_Lado = {dura = 1.7, base = golpe.merged({passo = 0.6, olha = Vector3(0, 2.4, 4)}), poses = [
			[0.0, {mao = Vector3(-1.32, 3.5, 0.4), cabo = Vector3(-0.6, 0.45, -0.65), gume = Vector3(-0.65, 0, 0.75), dobra = Vector3(4, -42, 0), bacia = Vector3(0, -22, 0)}],
			[0.14, {mao = Vector3(-1.32, 3.58, 0.33)}],
			[0.27, {mao = Vector3(-1.05, 3.0, 1.35), cabo = Vector3(-0.9, 0.02, 0.45), gume = Vector3(0.45, -0.1, 0.9), dobra = Vector3(12, -20, 0), bacia = Vector3(0, -8, 0)}, "bate"],
			[0.36, {mao = Vector3(-0.42, 2.5, 2.05), cabo = Vector3(0.02, -0.12, 1), gume = Vector3(1, 0, -0.02), dobra = Vector3(20, 14, 0), bacia = Vector3(0, 8, 0)}, "reto"],
			[0.40, {mao = Vector3(-0.46, 2.5, 2.0), cabo = Vector3(-0.05, -0.12, 1)}],
			[0.54, {}],
			[0.64, {mao = Vector3(-0.6, 2.6, 1.75), cabo = Vector3(-0.15, -0.1, 1), dobra = Vector3(14, 4, 0)}],
			[1.0, {mao = Vector3(-1.32, 3.5, 0.4), cabo = Vector3(-0.6, 0.45, -0.65), gume = Vector3(-0.65, 0, 0.75), dobra = Vector3(4, -42, 0), bacia = Vector3(0, -22, 0)}]]},
		Machado_De_Cima = {dura = 1.9, base = golpe.merged({passo = 0.6, olha = Vector3(0, 1.6, 4)}), poses = [
			[0.0, {mao = Vector3(-0.22, 5.0, 0.75), cabo = Vector3(-0.05, 0.4, -0.9), gume = Vector3(0, 0.9, 0.4), dobra = Vector3(-10, 0, 0), corpo = Vector3(0, -0.1, 0.45)}],
			[0.12, {mao = Vector3(-0.22, 5.05, 0.7)}],
			[0.24, {mao = Vector3(-0.2, 4.2, 1.95), cabo = Vector3(0, 0.75, 0.65), gume = Vector3(0, -0.65, 0.75), dobra = Vector3(14, 0, 0)}, "bate"],
			[0.33, {mao = Vector3(-0.15, 2.05, 2.1), cabo = Vector3(0, -0.3, 0.95), gume = Vector3(0, -0.95, -0.3), dobra = Vector3(40, 0, 0), corpo = Vector3(0, -0.42, 0.62)}, "reto"],
			[0.50, {}],
			[0.68, {mao = Vector3(-0.4, 2.7, 1.75), cabo = Vector3(-0.1, 0.35, 0.9), gume = Vector3(0, -0.9, 0.35), dobra = Vector3(20, -6, 0), corpo = Vector3(0, -0.2, 0.55)}],
			[0.86, {mao = Vector3(-0.35, 4.3, 1.35), cabo = Vector3(-0.1, 0.95, 0.0), gume = Vector3(0, 0, 1), dobra = Vector3(0, -4, 0)}],
			[1.0, {mao = Vector3(-0.22, 5.0, 0.75), cabo = Vector3(-0.05, 0.4, -0.9), gume = Vector3(0, 0.9, 0.4), dobra = Vector3(-10, 0, 0), corpo = Vector3(0, -0.1, 0.45)}]]},
		# O machado de cabeça no chão, a mão no fim do cabo; a outra enxuga a testa.
		Suor = {dura = 3.8, base = {mao = Vector3(0.95, 2.62, 0.75), cabo = Vector3(0.05, -1, 0.12), gume = Vector3(0, 0, 1), cotovelo_e = Vector3(0.9, 0.1, -0.5), cotovelo_d = Vector3(-0.9, -0.1, 0.3),
			corpo = Vector3(0.1, -0.05, 0.1), pe_e = Vector3(0.5, 0.054, -0.1), pe_d = Vector3(-0.5, 0.054, 0.25)}, poses = [
			[0.0, {livre = Vector3(-0.9, 2.3, 0.45), dedos = Vector3(0.2, -0.9, 0.3), dobra = Vector3(14, 6, 0), olha = Vector3(0, 1.8, 4)}],
			[0.10, {dobra = Vector3(17, 6, 0)}], [0.18, {dobra = Vector3(13, 6, 0)}],
			[0.32, {livre = Vector3(0.18, 4.78, 0.98), dedos = Vector3(1, 0.1, -0.1), dobra = Vector3(0, 0, 0), olha = Vector3(0.3, 4.6, 4)}],
			[0.48, {livre = Vector3(-0.55, 4.82, 0.9), olha = Vector3(-0.2, 4.8, 4)}], [0.58, {livre = Vector3(0.1, 4.74, 1.0)}], [0.68, {livre = Vector3(-0.6, 4.7, 0.85)}],
			[0.76, {livre = Vector3(-1.45, 3.2, 1.1), dedos = Vector3(-0.5, -0.7, 0.4), olha = Vector3(-0.6, 3.4, 4)}, "bate"],
			[1.0, {livre = Vector3(-0.9, 2.3, 0.45), dedos = Vector3(0.2, -0.9, 0.3), dobra = Vector3(14, 6, 0), olha = Vector3(0, 1.8, 4)}]]},
		Picareta = {dura = 2.0, base = golpe.merged({olha = Vector3(0, 1.8, 3.5), corpo = Vector3(0, -0.12, 0.2), pe_e = Vector3(0.62, 0.054, 0.7), pe_d = Vector3(-0.68, 0.054, -0.4)}), poses = [
			[0.0, {mao = Vector3(-0.25, 4.95, 0.35), cabo = Vector3(-0.05, 0.6, -0.8), gume = Vector3(0, 0.8, 0.6), dobra = Vector3(-10, 0, 0)}],
			[0.14, {mao = Vector3(-0.25, 5.0, 0.3)}],
			[0.26, {mao = Vector3(-0.22, 4.4, 1.45), cabo = Vector3(0, 0.85, 0.5), gume = Vector3(0, -0.5, 0.85), dobra = Vector3(10, 0, 0)}, "bate"],
			[0.36, {mao = Vector3(-0.18, 2.75, 1.55), cabo = Vector3(0, 0.05, 1), gume = Vector3(0, -1, 0.05), dobra = Vector3(32, 0, 0), corpo = Vector3(0, -0.35, 0.25)}, "reto"],
			[0.48, {}],
			# Arranca a ponta antes de levantar de novo.
			[0.58, {mao = Vector3(-0.18, 2.95, 1.25), cabo = Vector3(0, 0.3, 0.95), gume = Vector3(0, -0.95, 0.3), dobra = Vector3(24, 0, 0)}, "bate"],
			[0.82, {mao = Vector3(-0.4, 4.2, 1.0), cabo = Vector3(-0.1, 0.98, 0.1), gume = Vector3(0, -0.1, 1), dobra = Vector3(2, -4, 0), corpo = Vector3(0, -0.12, 0.2)}],
			[1.0, {mao = Vector3(-0.25, 4.95, 0.35), cabo = Vector3(-0.05, 0.6, -0.8), gume = Vector3(0, 0.8, 0.6), dobra = Vector3(-10, 0, 0)}]]},
		# Na pedreira, contra o corte em pé: a ponta entra de frente e não de cima.
		Picareta_Na_Parede = {dura = 1.9, base = golpe.merged({pega_em = -0.62, olha = Vector3(0, 2.6, 4), corpo = Vector3(0, -0.12, 0.0), pe_e = Vector3(0.62, 0.054, 0.55), pe_d = Vector3(-0.68, 0.054, -0.55)}), poses = [
			[0.0, {mao = Vector3(-0.5, 3.3, 0.3), cabo = Vector3(-0.15, 0.75, -0.65), gume = Vector3(0, 0.65, 0.75), dobra = Vector3(-8, -14, 0), corpo = Vector3(0, -0.1, -0.15)}],
			[0.14, {mao = Vector3(-0.5, 3.35, 0.25)}],
			[0.27, {mao = Vector3(-0.42, 2.9, 0.45), cabo = Vector3(-0.05, 1, 0.0), gume = Vector3(0, 0, 1), dobra = Vector3(4, -4, 0)}, "bate"],
			[0.36, {mao = Vector3(-0.25, 2.15, 0.78), cabo = Vector3(0, 0.78, 0.6), gume = Vector3(0, -0.6, 0.78), dobra = Vector3(25, 6, 0), corpo = Vector3(0, -0.3, 0.05)}, "reto"],
			[0.50, {}],
			[0.60, {mao = Vector3(-0.3, 2.4, 0.55), cabo = Vector3(0, 0.9, 0.4), gume = Vector3(0, -0.4, 0.9), dobra = Vector3(14, 0, 0)}, "bate"],
			[1.0, {mao = Vector3(-0.5, 3.3, 0.3), cabo = Vector3(-0.15, 0.75, -0.65), gume = Vector3(0, 0.65, 0.75), dobra = Vector3(-8, -14, 0), corpo = Vector3(0, -0.1, -0.15)}]]},
		# A esquerda firma a talhadeira na rocha, a direita bate nela.
		Talhadeira = {dura = 2.2, base = {livre = Vector3(-0.05, 3.1, 1.62), dedos = Vector3(-0.7, 0.1, 0.6), olha = Vector3(-0.15, 3.0, 2.2), dobra = Vector3(9, 0, 0), pe_e = Vector3(0.5, 0.054, 0.45), pe_d = Vector3(-0.55, 0.054, -0.4), corpo = Vector3(0, -0.08, 0.05)}, poses = bater([
			{mao = Vector3(-0.95, 2.45, 0.45), cabo = Vector3(0.05, 0.95, -0.35), gume = Vector3(0.1, 0.35, 0.95), dobra = Vector3(3, -14, 0)},
			{mao = Vector3(-0.42, 2.2, 0.88), cabo = Vector3(0.16, 0.98, 0.08), gume = Vector3(0, -0.08, 1), dobra = Vector3(12, 4, 0)}],
			[0.2, 0.42, 0.64], {mao = Vector3(-0.85, 2.3, 0.75), cabo = Vector3(0, 0.9, 0.3), olha = Vector3(-0.1, 2.9, 1.8)}, 0.82)},
		# A marreta dá a volta inteira: bate, desce pelo lado, sobe por trás e cai de novo.
		Marreta = {dura = 2.2, base = golpe.merged({olha = Vector3(0, 1.9, 3.5), corpo = Vector3(0, -0.15, 0.2), pe_e = Vector3(0.62, 0.054, 0.7), pe_d = Vector3(-0.72, 0.054, -0.4)}), poses = [
			[0.0, {mao = Vector3(-0.12, 2.75, 1.6), cabo = Vector3(0.05, 0.05, 1), gume = Vector3(0.1, -1, 0.05), dobra = Vector3(30, 8, 0), corpo = Vector3(0, -0.32, 0.25)}],
			[0.13, {}],
			[0.30, {mao = Vector3(-0.78, 2.05, 1.1), cabo = Vector3(-0.35, -0.55, 0.75), gume = Vector3(-0.1, -0.8, -0.6), dobra = Vector3(20, -18, 0), bacia = Vector3(0, -8, 0)}],
			[0.44, {mao = Vector3(-1.2, 2.2, 0.25), cabo = Vector3(-0.55, -0.45, -0.7), gume = Vector3(-0.3, 0.75, -0.55), dobra = Vector3(8, -36, 0), bacia = Vector3(0, -16, 0), corpo = Vector3(0, -0.18, 0.12)}],
			[0.62, {mao = Vector3(-1.05, 3.8, 0.0), cabo = Vector3(-0.45, 0.6, -0.65), gume = Vector3(0.1, 0.75, 0.6), dobra = Vector3(-4, -30, 0)}],
			[0.76, {mao = Vector3(-0.5, 4.85, 0.7), cabo = Vector3(-0.2, 0.9, -0.1), gume = Vector3(0, 0.1, 1), dobra = Vector3(-2, -12, 0), bacia = Vector3.ZERO, corpo = Vector3(0, -0.12, 0.2)}],
			[0.88, {mao = Vector3(-0.12, 2.75, 1.6), cabo = Vector3(0.05, 0.05, 1), gume = Vector3(0.1, -1, 0.05), dobra = Vector3(30, 8, 0), corpo = Vector3(0, -0.32, 0.25)}, "bate"], [1.0, {}]]},
		# A ponta calçada debaixo da pedra; o peso do corpo empurra o cabo pra baixo.
		Alavanca = {dura = 2.8, base = golpe.merged({olha = Vector3(0, 1.0, 3.2), pega_em = -0.95, gume = Vector3(0, 1, 0), pe_e = Vector3(0.6, 0.054, 0.2), pe_d = Vector3(-0.6, 0.054, -0.7)}), poses = [
			[0.0, empurrar(3.2, 1.0, Vector3(8, 0, 0), Vector3(0, -0.16, 0.05))],
			[0.16, empurrar(2.55, 1.02, Vector3(26, 0, 0), Vector3(0, -0.3, 0.1)), "bate"], [0.26, empurrar(2.75, 1.02, Vector3(22, 0, 0), Vector3(0, -0.22, 0.1))],
			[0.36, empurrar(2.45, 1.02, Vector3(29, 0, 0), Vector3(0, -0.34, 0.1)), "bate"], [0.46, empurrar(2.7, 1.02, Vector3(22, 0, 0), Vector3(0, -0.22, 0.1))],
			[0.62, empurrar(1.75, 0.95, Vector3(44, 0, 0), Vector3(0, -0.62, 0.05)), "bate"], [0.76, {}],
			[1.0, empurrar(3.2, 1.0, Vector3(8, 0, 0), Vector3(0, -0.16, 0.05))]]},
		# O pilão da estrada: sobe com as duas mãos e soca o chão.
		Soquete = {dura = 1.5, base = {pega = 1.0, pega_em = -0.75, cabo = Vector3(0, -1, 0.08), gume = Vector3(0, 0, 1), olha = Vector3(0, 0.3, 2.0), pe_e = Vector3(0.62, 0.054, 0.1), pe_d = Vector3(-0.62, 0.054, -0.1)}, poses = [
			[0.0, {mao = Vector3(-0.1, 3.0, 1.35), dobra = Vector3(4, 0, 0)}], [0.12, {mao = Vector3(-0.1, 3.05, 1.35)}],
			[0.30, {mao = Vector3(-0.1, 1.98, 1.35), dobra = Vector3(26, 0, 0), corpo = Vector3(0, -0.28, 0)}, "bate"], [0.42, {mao = Vector3(-0.1, 1.98, 1.35)}],
			[1.0, {mao = Vector3(-0.1, 3.0, 1.35), dobra = Vector3(4, 0, 0), corpo = Vector3.ZERO}]]},
		# A esquerda junta um punhado, a foice corta rente da direita pra esquerda, e o punhado vai pro lado.
		Foice = {dura = 2.4, base = {corpo = Vector3(0, -0.5, -0.1), dobra = Vector3(50, -10, 0), olha = Vector3(0, 0.8, 2.6), pe_e = Vector3(0.62, 0.054, 0.5), pe_d = Vector3(-0.62, 0.054, -0.35), ponta_d = Vector3(0, -28, 0),
			gume = Vector3(1, 0, 0.2), dedos = Vector3(-0.3, -0.6, 0.7), cotovelo_e = Vector3(0.9, -0.1, 0.1), cotovelo_d = Vector3(-0.9, 0.1, -0.2)}, poses = [
			[0.0, {mao = Vector3(-1.55, 1.75, 1.2), cabo = Vector3(-0.5, -0.05, 0.85), livre = Vector3(0.75, 1.75, 1.75)}],
			[0.18, {mao = Vector3(-1.6, 1.6, 1.15), livre = Vector3(0.2, 1.65, 2.1)}],
			[0.40, {mao = Vector3(-0.25, 1.2, 1.75), cabo = Vector3(0.75, -0.05, 0.65), gume = Vector3(0.65, 0, -0.75), dobra = Vector3(54, 14, 0)}, "bate"],
			[0.50, {mao = Vector3(-0.1, 1.25, 1.6)}],
			[0.72, {mao = Vector3(-0.75, 1.75, 1.35), cabo = Vector3(0.1, 0.2, 0.95), gume = Vector3(1, 0, 0), livre = Vector3(1.35, 1.9, 1.0), dedos = Vector3(0.4, -0.7, 0.5), dobra = Vector3(38, 22, 0), corpo = Vector3(0, -0.35, -0.05)}],
			[1.0, {mao = Vector3(-1.55, 1.75, 1.2), cabo = Vector3(-0.5, -0.05, 0.85), gume = Vector3(1, 0, 0.2), livre = Vector3(0.75, 1.75, 1.75), dedos = Vector3(-0.3, -0.6, 0.7), dobra = Vector3(50, -10, 0), corpo = Vector3(0, -0.5, -0.1)}]]},
		Enxada = {dura = 2.2, base = golpe.merged({olha = Vector3(0, 0.5, 3.2), corpo = Vector3(0, -0.14, 0.1), pe_e = Vector3(0.6, 0.054, 0.6), pe_d = Vector3(-0.66, 0.054, -0.45)}), poses = [
			[0.0, {mao = Vector3(-0.35, 3.75, 1.15), cabo = Vector3(-0.05, 0.75, 0.65), gume = Vector3(0, -0.6, 0.75), dobra = Vector3(4, -6, 0)}],
			[0.10, {mao = Vector3(-0.35, 3.8, 1.1)}],
			[0.30, {mao = Vector3(-0.22, 1.95, 1.5), cabo = Vector3(0, -0.72, 0.7), gume = Vector3(0, -0.7, -0.72), dobra = Vector3(38, 0, 0), corpo = Vector3(0, -0.36, 0.12)}, "bate"],
			[0.38, {}],
			# Puxa a terra pra perto dele.
			[0.62, {mao = Vector3(-0.3, 2.15, 0.95), cabo = Vector3(0, -0.8, 0.6), dobra = Vector3(26, -4, 0), corpo = Vector3(0, -0.22, -0.02)}],
			[1.0, {mao = Vector3(-0.35, 3.75, 1.15), cabo = Vector3(-0.05, 0.75, 0.65), gume = Vector3(0, -0.6, 0.75), dobra = Vector3(4, -6, 0), corpo = Vector3(0, -0.14, 0.1)}]]},
		# A sacola no braço esquerdo; a direita pega um punhado e espalha num arco.
		Semear = {dura = 2.7, base = {mao = Vector3(0.62, 2.62, 0.95), cabo = Vector3(0, 1, 0), gume = Vector3(0.3, 0, 1), pe_e = Vector3(0.5, 0.054, 0.55), pe_d = Vector3(-0.5, 0.054, -0.4), ponta_d = Vector3(8, -18, 0),
			cotovelo_e = Vector3(0.8, -0.6, -0.4), olha = Vector3(-0.6, 0.8, 4)}, poses = [
			[0.0, {livre = Vector3(0.42, 2.6, 1.15), dedos = Vector3(0.35, -0.8, 0.35), dobra = Vector3(10, 16, 0), olha = Vector3(0.6, 1.6, 2)}],
			[0.14, {livre = Vector3(0.45, 2.45, 1.1)}], [0.26, {livre = Vector3(0.15, 2.95, 1.35), dedos = Vector3(0.5, 0.0, 0.8), olha = Vector3(-0.4, 0.8, 4)}],
			[0.46, {livre = Vector3(-1.35, 2.75, 1.65), dedos = Vector3(-0.6, 0.05, 0.8), dobra = Vector3(14, -18, 0), corpo = Vector3(0, -0.1, 0.18), olha = Vector3(-1.6, 0.6, 4)}, "bate"],
			[0.58, {livre = Vector3(-1.95, 2.85, 0.75), dedos = Vector3(-0.9, 0.0, 0.3), dobra = Vector3(8, -28, 0)}, "volta"],
			[0.66, {}], [1.0, {livre = Vector3(0.42, 2.6, 1.15), dedos = Vector3(0.35, -0.8, 0.35), dobra = Vector3(10, 16, 0), corpo = Vector3.ZERO, olha = Vector3(0.6, 1.6, 2)}]]},
		# O feixe de pé na frente dele: passa o cordão em volta e aperta.
		Amarrar = {dura = 3.0, base = joelhos.merged({mao = Vector3(0.2, 1.05, 1.42), cabo = Vector3(0.05, 1, 0), gume = Vector3(0, 0, 1), cotovelo_e = Vector3(0.9, -0.2, 0), dobra = Vector3(26, 0, 0), olha = Vector3(0, 0.9, 1.7)}), poses = [
			[0.0, {livre = Vector3(-0.42, 1.25, 1.25), dedos = Vector3(0.6, -0.1, 0.7)}],
			[0.22, {livre = Vector3(-0.38, 1.2, 1.85), dedos = Vector3(0.95, 0, 0.25), dobra = Vector3(32, 10, 0)}],
			[0.40, {livre = Vector3(0.12, 1.2, 1.98), dedos = Vector3(1, 0, -0.1), dobra = Vector3(34, 16, 0)}],
			[0.56, {livre = Vector3(-0.45, 1.35, 1.3), dedos = Vector3(0.6, -0.1, 0.7), dobra = Vector3(26, 0, 0)}],
			[0.66, {livre = Vector3(-0.95, 1.95, 0.95), dedos = Vector3(0.6, -0.3, 0.6), dobra = Vector3(18, -10, 0)}, "bate"], [0.74, {livre = Vector3(-0.8, 1.8, 1.0)}], [0.82, {livre = Vector3(-0.98, 2.0, 0.92)}, "bate"],
			[1.0, {livre = Vector3(-0.42, 1.25, 1.25), dedos = Vector3(0.6, -0.1, 0.7), dobra = Vector3(26, 0, 0)}]]},
		# A fruta: a direita alcança, puxa e põe no cesto da esquerda.
		Fruta_Do_Alto = {dura = 2.8, base = {mao = Vector3(0.6, 2.85, 0.95), cabo = Vector3(0, 1, 0), gume = Vector3(0, 0, 1), cotovelo_e = Vector3(0.8, -0.7, -0.3)}, poses = [
			[0.0, {livre = Vector3(-0.35, 5.35, 0.95), dedos = Vector3(0, 1, 0.2), dobra = Vector3(-8, -6, 4), olha = Vector3(-0.3, 6.4, 2.2), corpo = Vector3(0, 0.12, 0.1), ponta_e = Vector3(24, 14, 0), ponta_d = Vector3(24, -14, 0), pe_e = Vector3(0.45, 0.16, -0.1), pe_d = Vector3(-0.45, 0.16, -0.1)}],
			[0.14, {livre = Vector3(-0.45, 5.42, 1.0)}],
			[0.24, {livre = Vector3(-0.35, 4.95, 0.9), corpo = Vector3(0, 0, 0.05), ponta_e = Vector3(0, 14, 0), ponta_d = Vector3(0, -14, 0), pe_e = Vector3(0.45, 0.054, -0.1), pe_d = Vector3(-0.45, 0.054, -0.1)}, "bate"],
			[0.46, {livre = Vector3(0.36, 2.95, 1.1), dedos = Vector3(0.4, -0.75, 0.3), dobra = Vector3(10, 10, 0), olha = Vector3(0.6, 1.8, 1.8)}],
			[0.58, {livre = Vector3(0.38, 2.85, 1.08)}],
			[0.80, {livre = Vector3(-0.6, 4.6, 1.3), dedos = Vector3(0, 0.8, 0.6), dobra = Vector3(-4, -4, 2), olha = Vector3(-0.3, 6.4, 2.2)}],
			[1.0, {livre = Vector3(-0.35, 5.35, 0.95), dedos = Vector3(0, 1, 0.2), dobra = Vector3(-8, -6, 4), corpo = Vector3(0, 0.12, 0.1), ponta_e = Vector3(24, 14, 0), ponta_d = Vector3(24, -14, 0), pe_e = Vector3(0.45, 0.16, -0.1), pe_d = Vector3(-0.45, 0.16, -0.1)}]]},
		Fruta_Do_Galho = {dura = 2.4, base = {mao = Vector3(0.6, 2.85, 0.95), cabo = Vector3(0, 1, 0), gume = Vector3(0, 0, 1), cotovelo_e = Vector3(0.8, -0.7, -0.3), pe_e = Vector3(0.5, 0.054, 0.4), pe_d = Vector3(-0.5, 0.054, -0.35)}, poses = [
			[0.0, {livre = Vector3(-0.75, 4.35, 1.75), dedos = Vector3(0, 0.4, 0.9), dobra = Vector3(8, 8, 0), olha = Vector3(-0.7, 4.7, 2.4), corpo = Vector3(0, -0.02, 0.15)}],
			[0.12, {livre = Vector3(-0.8, 4.4, 1.7)}], [0.22, {livre = Vector3(-0.7, 4.0, 1.45), corpo = Vector3(0, -0.04, 0.02)}, "bate"],
			[0.44, {livre = Vector3(0.36, 2.95, 1.1), dedos = Vector3(0.4, -0.75, 0.3), dobra = Vector3(12, 12, 0), olha = Vector3(0.6, 1.8, 1.8)}],
			[0.54, {livre = Vector3(0.38, 2.85, 1.08)}],
			[1.0, {livre = Vector3(-0.75, 4.35, 1.75), dedos = Vector3(0, 0.4, 0.9), dobra = Vector3(8, 8, 0), olha = Vector3(-0.7, 4.7, 2.4), corpo = Vector3(0, -0.02, 0.15)}]]},
		# Do monte pro colo: de joelhos, uma mão de cada vez, ou de uma vez com as duas.
		Catar = {dura = 2.0, base = joelhos.merged({solta = 1.0, dobra = Vector3(36, 0, 0)}), poses = [
			[0.0, {mao = Vector3(-0.5, 0.75, 1.6), dedos_d = Vector3(0.2, -0.7, 0.6), livre = Vector3(0.55, 1.5, 1.0), dedos = Vector3(-0.5, -0.4, 0.6)}],
			[0.10, {}],
			[0.40, {mao = Vector3(-0.35, 1.7, 1.0), dedos_d = Vector3(0.6, -0.1, 0.6), livre = Vector3(0.4, 0.75, 1.7), dedos = Vector3(-0.2, -0.7, 0.6), dobra = Vector3(38, -8, 0)}],
			[0.52, {}],
			[0.86, {mao = Vector3(-0.5, 0.75, 1.6), dedos_d = Vector3(0.2, -0.7, 0.6), livre = Vector3(0.45, 1.7, 1.0), dedos = Vector3(-0.6, -0.1, 0.6), dobra = Vector3(38, 8, 0)}], [1.0, {}]]},
		Erguer = {dura = 2.0, base = {solta = 1.0, pe_e = Vector3(0.68, 0.054, 0.1), pe_d = Vector3(-0.68, 0.054, -0.1), ponta_e = Vector3(0, 24, 0), ponta_d = Vector3(0, -24, 0), joelho_e = Vector3(0.6, 0, 1), joelho_d = Vector3(-0.6, 0, 1),
			dedos = Vector3(-0.5, -0.5, 0.7), dedos_d = Vector3(0.5, -0.5, 0.7), cotovelo_e = Vector3(0.9, -0.3, -0.3), cotovelo_d = Vector3(-0.9, -0.3, -0.3)}, poses = [
			[0.0, {mao = Vector3(-0.42, 0.85, 1.5), livre = Vector3(0.42, 0.85, 1.5), corpo = Vector3(0, -0.95, -0.25), dobra = Vector3(48, 0, 0), olha = Vector3(0, 0.6, 2)}],
			[0.24, {mao = Vector3(-0.38, 0.8, 1.45), livre = Vector3(0.38, 0.8, 1.45)}],
			[0.62, {mao = Vector3(-0.4, 2.35, 1.25), livre = Vector3(0.4, 2.35, 1.25), dedos = Vector3(-0.6, 0.0, 0.7), dedos_d = Vector3(0.6, 0.0, 0.7), corpo = Vector3(0, -0.06, 0), dobra = Vector3(2, 0, 0), olha = Vector3(0, 2.6, 4)}],
			[0.76, {}], [1.0, {mao = Vector3(-0.42, 0.85, 1.5), livre = Vector3(0.42, 0.85, 1.5), dedos = Vector3(-0.5, -0.5, 0.7), dedos_d = Vector3(0.5, -0.5, 0.7), corpo = Vector3(0, -0.95, -0.25), dobra = Vector3(48, 0, 0), olha = Vector3(0, 0.6, 2)}]]},
		# De joelhos, as mãos juntas na altura do peito; de vez em quando se curva.
		Reza_De_Joelhos = {dura = 6.0, base = {solta = 1.0, corpo = Vector3(0, -1.2, 0.1), pe_e = Vector3(0.38, 0.55, -1.05), pe_d = Vector3(-0.38, 0.55, -1.05), ponta_e = Vector3(68, 0, 0), ponta_d = Vector3(68, 0, 0), joelho_e = Vector3(0.1, -1, 0.7), joelho_d = Vector3(-0.1, -1, 0.7),
			polegar_d = Vector3(0.05, 0.45, -0.9), polegar_e = Vector3(-0.05, 0.45, -0.9), dedos_d = Vector3(0.1, 1, 0.3), dedos = Vector3(-0.1, 1, 0.3), cotovelo_e = Vector3(0.6, -1, -0.1), cotovelo_d = Vector3(-0.6, -1, -0.1)}, poses = [
			[0.0, {mao = Vector3(-0.1, 2.45, 0.98), livre = Vector3(0.1, 2.45, 0.98), dobra = Vector3(8, 0, 0), olha = Vector3(0, 1.4, 3)}],
			[0.24, {mao = Vector3(-0.1, 2.5, 0.96), livre = Vector3(0.1, 2.5, 0.96), dobra = Vector3(5, 0, 0)}],
			[0.48, {mao = Vector3(-0.1, 1.95, 1.3), livre = Vector3(0.1, 1.95, 1.3), dobra = Vector3(34, 0, 0), olha = Vector3(0, 0.2, 2.2)}],
			[0.64, {}], [0.88, {mao = Vector3(-0.1, 2.45, 0.98), livre = Vector3(0.1, 2.45, 0.98), dobra = Vector3(8, 0, 0), olha = Vector3(0, 1.4, 3)}], [1.0, {}]]},
		Reza_Ao_Ceu = {dura = 6.4, base = {solta = 1.0, pe_e = Vector3(0.5, 0.054, 0.0), pe_d = Vector3(-0.5, 0.054, -0.15), cotovelo_e = Vector3(1, -0.5, 0.1), cotovelo_d = Vector3(-1, -0.5, 0.1)}, poses = [
			[0.0, {mao = Vector3(-1.05, 5.15, 0.55), livre = Vector3(1.05, 5.15, 0.55), dedos_d = Vector3(-0.3, 1, 0.2), dedos = Vector3(0.3, 1, 0.2), dobra = Vector3(-10, 0, 0), olha = Vector3(0, 7.5, 3.5)}],
			[0.16, {mao = Vector3(-1.2, 5.05, 0.6), livre = Vector3(0.95, 5.25, 0.5), dobra = Vector3(-10, 0, 3)}],
			[0.34, {mao = Vector3(-0.95, 5.25, 0.5), livre = Vector3(1.2, 5.05, 0.6), dobra = Vector3(-10, 0, -3)}],
			[0.46, {mao = Vector3(-1.05, 5.15, 0.55), livre = Vector3(1.05, 5.15, 0.55), dobra = Vector3(-10, 0, 0)}],
			[0.64, {mao = Vector3(-0.3, 3.25, 0.82), livre = Vector3(0.3, 3.25, 0.82), dedos_d = Vector3(0.6, 0.6, -0.1), dedos = Vector3(-0.6, 0.6, -0.1), dobra = Vector3(16, 0, 0), olha = Vector3(0, 1.0, 3)}],
			[0.78, {}], [1.0, {mao = Vector3(-1.05, 5.15, 0.55), livre = Vector3(1.05, 5.15, 0.55), dedos_d = Vector3(-0.3, 1, 0.2), dedos = Vector3(0.3, 1, 0.2), dobra = Vector3(-10, 0, 0), olha = Vector3(0, 7.5, 3.5)}]]},
		# Metade fala com as mãos, metade escuta com a mão na cintura e concorda.
		Conversar = {dura = 6.0, base = {solta = 1.0, olha = Vector3(0, 4.7, 4), dobra = Vector3(3, 0, 0), pe_e = Vector3(0.48, 0.054, 0.1), pe_d = Vector3(-0.48, 0.054, -0.2), cotovelo_d = Vector3(-0.8, -0.7, -0.2)}, poses = [
			[0.0, {mao = Vector3(-0.65, 2.75, 1.3), dedos_d = Vector3(0.1, 0.35, 0.9), livre = Vector3(0.6, 2.7, 1.25), dedos = Vector3(0.0, 0.2, 1)}],
			[0.09, {mao = Vector3(-1.1, 3.3, 1.2), dedos_d = Vector3(-0.4, 0.7, 0.6), livre = Vector3(0.75, 2.5, 1.1), dobra = Vector3(5, -8, 0)}],
			[0.18, {mao = Vector3(-0.6, 2.8, 1.45), dedos_d = Vector3(0.2, 0.0, 1), livre = Vector3(0.5, 2.85, 1.4), dobra = Vector3(6, 4, 0)}],
			[0.27, {mao = Vector3(-1.05, 3.05, 1.2), dedos_d = Vector3(-0.5, 0.5, 0.7), livre = Vector3(1.05, 3.05, 1.2), dedos = Vector3(0.5, 0.5, 0.7), dobra = Vector3(-2, 0, 0)}],
			[0.36, {mao = Vector3(-0.7, 3.5, 1.25), dedos_d = Vector3(0.0, 0.9, 0.4), livre = Vector3(0.7, 2.4, 0.9), dedos = Vector3(0, 0, 1), dobra = Vector3(4, 6, 0)}],
			[0.46, {mao = Vector3(-0.72, 2.45, 0.42), dedos_d = Vector3(0.7, -0.3, 0.5), livre = Vector3(0.72, 1.98, 0.25), dedos = Vector3(0, -1, 0.15), dobra = Vector3(-2, -4, 0), corpo = Vector3(-0.1, 0, 0), cotovelo_d = Vector3(-1, -0.2, -0.5)}],
			[0.56, {olha = Vector3(0, 3.6, 4)}], [0.61, {olha = Vector3(0, 4.8, 4)}], [0.66, {olha = Vector3(0, 3.7, 4)}], [0.72, {olha = Vector3(0, 4.7, 4)}],
			[0.84, {olha = Vector3(0.6, 4.7, 4), dobra = Vector3(-3, 3, 0)}], [0.90, {olha = Vector3(0, 4.7, 4)}],
			[1.0, {mao = Vector3(-0.65, 2.75, 1.3), dedos_d = Vector3(0.1, 0.35, 0.9), livre = Vector3(0.6, 2.7, 1.25), dedos = Vector3(0.0, 0.2, 1), dobra = Vector3(3, 0, 0), corpo = Vector3.ZERO, cotovelo_d = Vector3(-0.8, -0.7, -0.2)}]]},
		Espreguicar = {dura = 4.2, base = {solta = 1.0, dedos_d = Vector3(0, -1, 0.1), cotovelo_e = Vector3(1, -0.3, 0.1), cotovelo_d = Vector3(-1, -0.3, 0.1)}, poses = [
			[0.0, {mao = Vector3(-0.75, 1.95, 0.2), livre = Vector3(0.75, 1.95, 0.2)}],
			[0.20, {mao = Vector3(-1.5, 4.1, 0.75), livre = Vector3(1.5, 4.1, 0.75), dedos_d = Vector3(-0.2, 1, 0.1), dedos = Vector3(0.2, 1, 0.1)}],
			[0.38, {mao = Vector3(-0.6, 5.5, 0.05), livre = Vector3(0.6, 5.5, 0.05), dobra = Vector3(-16, 0, 0), olha = Vector3(0, 7.5, 3), corpo = Vector3(0, 0.12, 0.1), ponta_e = Vector3(24, 14, 0), ponta_d = Vector3(24, -14, 0), pe_e = Vector3(0.45, 0.16, -0.1), pe_d = Vector3(-0.45, 0.16, -0.1)}],
			[0.50, {mao = Vector3(-0.8, 5.4, 0.0), livre = Vector3(0.45, 5.5, 0.05), dobra = Vector3(-16, 0, 7)}], [0.60, {mao = Vector3(-0.45, 5.5, 0.05), livre = Vector3(0.8, 5.4, 0.0), dobra = Vector3(-15, 0, -7)}],
			[0.76, {mao = Vector3(-1.75, 3.4, -0.2), livre = Vector3(1.75, 3.4, -0.2), dedos_d = Vector3(-1, -0.2, -0.1), dedos = Vector3(1, -0.2, -0.1), dobra = Vector3(-6, 0, 0), corpo = Vector3.ZERO, olha = Vector3(0, 4.2, 4), ponta_e = Vector3(0, 14, 0), ponta_d = Vector3(0, -14, 0), pe_e = Vector3(0.45, 0.054, -0.1), pe_d = Vector3(-0.45, 0.054, -0.1)}],
			[1.0, {mao = Vector3(-0.75, 1.95, 0.2), livre = Vector3(0.75, 1.95, 0.2), dedos_d = Vector3(0, -1, 0.1), dedos = Vector3(0, -1, 0.1), dobra = Vector3.ZERO, olha = Vector3(0, 3.5, 4)}]]},
		# No chão, as mãos apoiadas atrás e um joelho em pé; olha em volta.
		Sentar = {dura = 7.0, base = {solta = 1.0, corpo = Vector3(0, -1.72, -0.35), dobra = Vector3(-22, 0, 0), pe_e = Vector3(0.5, 0.054, 0.95), pe_d = Vector3(-0.42, 0.1, 1.45), ponta_d = Vector3(-38, -16, 0), joelho_e = Vector3(0.3, 1, 0.3), joelho_d = Vector3(-0.35, 1, 0.1),
			mao = Vector3(-0.95, 0.2, -1.45), livre = Vector3(0.95, 0.2, -1.45), dedos_d = Vector3(-0.6, -0.3, -0.7), dedos = Vector3(0.6, -0.3, -0.7), cotovelo_e = Vector3(0.5, 0, -1), cotovelo_d = Vector3(-0.5, 0, -1)}, poses = [
			[0.0, {olha = Vector3(0, 3.2, 4)}], [0.18, {olha = Vector3(1.8, 3.4, 4)}], [0.40, {dobra = Vector3(-20, 4, 0)}], [0.55, {olha = Vector3(-1.6, 3.8, 4), dobra = Vector3(-22, -4, 0)}], [0.78, {}], [1.0, {olha = Vector3(0, 3.2, 4), dobra = Vector3(-22, 0, 0)}]]},
		Acenar = {dura = 2.4, base = {solta = 1.0, livre = Vector3(0.78, 2.05, 0.25), dobra = Vector3(-2, 0, 3), olha = Vector3(0, 4.9, 4), cotovelo_d = Vector3(-1, -0.6, 0.2)}, poses = [
			[0.0, {mao = Vector3(-1.45, 5.0, 0.55), dedos_d = Vector3(-0.35, 1, 0.1)}], [0.17, {mao = Vector3(-0.85, 5.2, 0.6), dedos_d = Vector3(0.35, 1, 0.1)}], [0.34, {mao = Vector3(-1.45, 5.0, 0.55), dedos_d = Vector3(-0.35, 1, 0.1)}],
			[0.51, {mao = Vector3(-0.85, 5.2, 0.6), dedos_d = Vector3(0.35, 1, 0.1)}], [0.68, {mao = Vector3(-1.45, 5.0, 0.55), dedos_d = Vector3(-0.35, 1, 0.1), dobra = Vector3(0, 0, -2)}], [0.84, {mao = Vector3(-0.85, 5.2, 0.6), dedos_d = Vector3(0.35, 1, 0.1)}], [1.0, {mao = Vector3(-1.45, 5.0, 0.55), dedos_d = Vector3(-0.35, 1, 0.1), dobra = Vector3(-2, 0, 3)}]]},
		# Os três da creche. Pular: agacha, sobe com os joelhos dobrados e cai macio.
		Pular = {dura = 1.1, base = {solta = 1.0, olha = Vector3(0, 4.6, 4), dedos_d = Vector3(-0.3, -0.6, 0.5), dedos = Vector3(0.3, -0.6, 0.5)}, poses = [
			[0.0, {mao = Vector3(-1.0, 2.1, -0.2), livre = Vector3(1.0, 2.1, -0.2), corpo = Vector3(0, -0.45, 0), dobra = Vector3(14, 0, 0)}],
			[0.12, {mao = Vector3(-1.05, 2.0, -0.35), livre = Vector3(1.05, 2.0, -0.35), corpo = Vector3(0, -0.6, 0), dobra = Vector3(18, 0, 0)}],
			[0.42, {mao = Vector3(-1.35, 5.5, 0.4), livre = Vector3(1.35, 5.5, 0.4), dedos_d = Vector3(-0.3, 1, 0.1), dedos = Vector3(0.3, 1, 0.1), corpo = Vector3(0, 1.0, 0), dobra = Vector3(-4, 0, 0),
				pe_e = Vector3(0.5, 1.25, -0.35), pe_d = Vector3(-0.5, 1.25, -0.35), ponta_e = Vector3(30, 14, 0), ponta_d = Vector3(30, -14, 0)}],
			[0.72, {mao = Vector3(-1.4, 3.4, 0.3), livre = Vector3(1.4, 3.4, 0.3), dedos_d = Vector3(-0.8, -0.3, 0.2), dedos = Vector3(0.8, -0.3, 0.2), corpo = Vector3(0, -0.1, 0), dobra = Vector3(4, 0, 0),
				pe_e = Vector3(0.45, 0.054, -0.1), pe_d = Vector3(-0.45, 0.054, -0.1), ponta_e = Vector3(0, 14, 0), ponta_d = Vector3(0, -14, 0)}, "bate"],
			[1.0, {mao = Vector3(-1.0, 2.1, -0.2), livre = Vector3(1.0, 2.1, -0.2), dedos_d = Vector3(-0.3, -0.6, 0.5), dedos = Vector3(0.3, -0.6, 0.5), corpo = Vector3(0, -0.45, 0), dobra = Vector3(14, 0, 0)}]]},
		# Balança o quadril de um lado pro outro, com um braço no alto de cada vez.
		Dancar = {dura = 1.8, base = {solta = 1.0, olha = Vector3(0, 4.7, 4), pe_e = Vector3(0.55, 0.054, 0.0), pe_d = Vector3(-0.55, 0.054, 0.0), cotovelo_e = Vector3(1, -0.3, 0.1), cotovelo_d = Vector3(-1, -0.3, 0.1)}, poses = [
			[0.0, {mao = Vector3(-1.3, 5.2, 0.4), livre = Vector3(1.15, 2.5, 0.7), dedos_d = Vector3(-0.2, 1, 0.2), dedos = Vector3(0.7, 0.2, 0.5), corpo = Vector3(0.32, -0.12, 0), dobra = Vector3(0, 8, -9), bacia = Vector3(0, -8, 6), pe_d = Vector3(-0.55, 0.3, 0.0), ponta_d = Vector3(28, -14, 0)}],
			[0.25, {mao = Vector3(-1.35, 3.9, 0.8), livre = Vector3(1.35, 3.9, 0.8), corpo = Vector3(0, -0.32, 0), dobra = Vector3(4, 0, 0), bacia = Vector3.ZERO, pe_d = Vector3(-0.55, 0.054, 0.0), ponta_d = Vector3(0, -14, 0)}],
			[0.5, {mao = Vector3(-1.15, 2.5, 0.7), livre = Vector3(1.3, 5.2, 0.4), dedos_d = Vector3(-0.7, 0.2, 0.5), dedos = Vector3(0.2, 1, 0.2), corpo = Vector3(-0.32, -0.12, 0), dobra = Vector3(0, -8, 9), bacia = Vector3(0, 8, -6), pe_e = Vector3(0.55, 0.3, 0.0), ponta_e = Vector3(28, 14, 0)}],
			[0.75, {mao = Vector3(-1.35, 3.9, 0.8), livre = Vector3(1.35, 3.9, 0.8), corpo = Vector3(0, -0.32, 0), dobra = Vector3(4, 0, 0), bacia = Vector3.ZERO, pe_e = Vector3(0.55, 0.054, 0.0), ponta_e = Vector3(0, 14, 0)}],
			[1.0, {mao = Vector3(-1.3, 5.2, 0.4), livre = Vector3(1.15, 2.5, 0.7), dedos_d = Vector3(-0.2, 1, 0.2), dedos = Vector3(0.7, 0.2, 0.5), corpo = Vector3(0.32, -0.12, 0), dobra = Vector3(0, 8, -9), bacia = Vector3(0, -8, 6), pe_d = Vector3(-0.55, 0.3, 0.0), ponta_d = Vector3(28, -14, 0)}]]},
		# Mostra uma coisa, depois outra, e olha pra cada uma.
		Apontar = {dura = 3.2, base = {solta = 1.0, livre = Vector3(0.85, 2.6, 0.75), dedos = Vector3(-0.3, 0.2, 0.9), cotovelo_d = Vector3(-0.9, -0.6, 0.1)}, poses = [
			[0.0, {mao = Vector3(-0.55, 3.7, 1.75), dedos_d = Vector3(0, 0.05, 1), dobra = Vector3(8, 6, 0), olha = Vector3(-0.3, 3.4, 4)}], [0.10, {mao = Vector3(-0.55, 3.75, 1.85)}, "bate"], [0.28, {}],
			[0.42, {mao = Vector3(-0.05, 3.1, 1.75), dedos_d = Vector3(0.15, -0.25, 1), dobra = Vector3(14, 12, 0), olha = Vector3(0.6, 2.4, 4)}, "bate"], [0.60, {}],
			[0.74, {mao = Vector3(-0.95, 4.3, 1.55), dedos_d = Vector3(-0.15, 0.3, 1), dobra = Vector3(2, -6, 0), olha = Vector3(-1.0, 4.6, 4)}, "bate"], [0.90, {}],
			[1.0, {mao = Vector3(-0.55, 3.7, 1.75), dedos_d = Vector3(0, 0.05, 1), dobra = Vector3(8, 6, 0), olha = Vector3(-0.3, 3.4, 4)}]]},
		# O recado na Árvore dos Desejos: as duas mãos no alto, dando o nó.
		Pendurar = {dura = 3.0, base = {solta = 1.0, olha = Vector3(0, 6, 2.4), dobra = Vector3(-6, 0, 0), dedos = Vector3(-0.3, 1, 0.2), dedos_d = Vector3(0.3, 1, 0.2)}, poses = [
			[0.0, {mao = Vector3(-0.3, 5.05, 1.0), livre = Vector3(0.3, 5.05, 1.0)}], [0.22, {mao = Vector3(-0.1, 5.2, 0.95), livre = Vector3(0.12, 4.95, 1.05)}], [0.42, {mao = Vector3(-0.12, 4.95, 1.05), livre = Vector3(0.1, 5.2, 0.95)}],
			[0.60, {mao = Vector3(-0.45, 5.0, 1.0), livre = Vector3(0.45, 5.0, 1.0)}, "bate"], [0.70, {mao = Vector3(-0.2, 5.0, 1.0), livre = Vector3(0.2, 5.0, 1.0)}], [0.80, {mao = Vector3(-0.45, 5.0, 1.0), livre = Vector3(0.45, 5.0, 1.0)}, "bate"], [1.0, {mao = Vector3(-0.3, 5.05, 1.0), livre = Vector3(0.3, 5.05, 1.0)}]]},
	}

# Marteladas: sobe e bate em cada um dos `golpes`, e no fim ajeita o prego.
static func bater(p: Array, golpes: Array, ajeita: Dictionary, quando: float) -> Array:
	var poses := [[0.0, p[0]]]
	var antes := 0.0
	for g in golpes:
		if antes > 0.0:
			poses.append([lerpf(antes, g, 0.55), p[0]])
		poses.append([g, p[1], "bate"])
		poses.append([g + 0.025, {}])
		antes = g + 0.025
	poses.append([quando, ajeita])
	poses.append([1.0, p[0]])
	# As poses do golpe não falam da mão livre nem do olhar: na volta, eles são os do começo.
	return poses

static func empurrar(altura: float, longe: float, dobra: Vector3, corpo: Vector3) -> Dictionary:
	var mao := Vector3(-0.28, altura, longe)
	return {mao = mao, cabo = Vector3(0, 0.62, 2.75) - mao, dobra = dobra, corpo = corpo + Vector3(0, 0, -0.35)}

# --- A conta do corpo ------------------------------------------------------------------------------

const ESCALA := 100.0
const AMOSTRAS := 20.0
const TRILHAS := ["Body", "Abdomen", "Torso", "Neck", "Head", "UpperArm.L", "LowerArm.L", "Palm.L", "UpperArm.R", "LowerArm.R", "Palm.R",
	"UpperLeg.L", "LowerLeg.L", "UpperLeg.R", "LowerLeg.R", "Foot.L", "Foot.R"]
const DIRECOES := ["cabo", "gume", "dedos", "dedos_d", "joelho_e", "joelho_d", "cotovelo_e", "cotovelo_d"]

static var no_modelo := Transform3D()
static var ossos: Skeleton3D
# De cada osso, em relação ao pai: o descanso da pose em pé.
static var giro := {}
static var lugar := {}
# Pose em pé pronta, no modelo.
static var pe_rot := {}
static var pe_pos := {}
# Empunhadura: o meio da mão fechada, os dedos e o polegar, no espaço da palma.
static var pega := {}
static var rot := {}
static var pos := {}
# Quanto as mãos e os pés ficaram longe de onde deviam, por gesto. A suíte confere.
static var sobra := {}

static func criar(player: AnimationPlayer) -> void:
	var biblioteca := player.get_animation_library("")
	if biblioteca.has_animation("Suor"):
		return
	medir(player)
	var lista := desenhos()
	lista.Suor_Da_Picareta = lista.Suor
	for nome in lista:
		biblioteca.add_animation(nome, clipe(nome, lista[nome], player))
	for jeito in COM_CARGA:
		for nome in COM_CARGA[jeito]:
			biblioteca.add_animation(COM_CARGA[jeito][nome], clipe_com_carga(COM_CARGA[jeito][nome], player.get_animation(nome), BRACOS_NA_CARGA[jeito]))
	# O punho direito não tem trilha nos clipes de fábrica: sem isto ele ficava torto depois do primeiro gesto.
	for nome in player.get_animation_list():
		var c := player.get_animation(nome)
		for osso in ["Palm.R", "Palm.L"]:
			var caminho := NodePath("%s:%s" % [player.get_node(player.root_node).get_path_to(ossos), osso])
			if c.find_track(caminho, Animation.TYPE_ROTATION_3D) < 0:
				c.rotation_track_insert_key(nova_trilha(c, caminho, Animation.TYPE_ROTATION_3D), 0.0, ossos.get_bone_rest(ossos.find_bone(osso)).basis.get_rotation_quaternion())
	ossos = null

static func medir(player: AnimationPlayer) -> void:
	ossos = player.get_node(player.root_node).find_children("*", "Skeleton3D", true, false)[0]
	no_modelo = Transform3D()
	var no: Node = ossos
	while no != player.get_parent():
		if no is Node3D:
			no_modelo = no.transform * no_modelo
		no = no.get_parent()
	var idle := player.get_animation("Man_Idle")
	for i in ossos.get_bone_count():
		var nome := ossos.get_bone_name(i)
		giro[nome] = ossos.get_bone_rest(i).basis.get_rotation_quaternion()
		lugar[nome] = ossos.get_bone_rest(i).origin * ESCALA
	for t in idle.get_track_count():
		var nome := idle.track_get_path(t).get_concatenated_subnames()
		if idle.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			giro[nome] = idle.rotation_track_interpolate(t, 0.0)
		elif idle.track_get_type(t) == Animation.TYPE_POSITION_3D:
			lugar[nome] = idle.position_track_interpolate(t, 0.0) * ESCALA
	var raiz := no_modelo.basis.orthonormalized().get_rotation_quaternion()
	rot = {"": raiz}
	pos = {"": Vector3.ZERO}
	for i in ossos.get_bone_count():
		seguir(ossos.get_bone_name(i))
	pe_rot = rot.duplicate()
	pe_pos = pos.duplicate()
	var skin: Skin = (ossos.get_node("BaseHuman") as MeshInstance3D).skin
	for i in skin.get_bind_count():
		var nome := String(skin.get_bind_name(i))
		if nome in ["Palm.L", "Palm.R"]:
			var lado := 1.0 if nome == "Palm.L" else -1.0
			var b := skin.get_bind_pose(i)
			pega[nome] = {meio = b * Vector3(0.872 * lado, 0.044, 0.488) * ESCALA, dedos = (b.basis * Vector3(lado, 0, 0)).normalized(),
				polegar = (b.basis * Vector3(0, -1, 0)).normalized(), palma = (b.basis * Vector3(0, 0, -1)).normalized()}

static func pai(nome: String) -> String:
	var i := ossos.get_bone_parent(ossos.find_bone(nome))
	return ossos.get_bone_name(i) if i >= 0 else ""

static func seguir(nome: String) -> void:
	var p := pai(nome)
	rot[nome] = rot[p] * giro[nome]
	pos[nome] = pos[p] + rot[p] * lugar[nome]

static func torcer(graus: Vector3) -> Quaternion:
	return Quaternion(Vector3.UP, deg_to_rad(graus.y)) * Quaternion(Vector3.RIGHT, deg_to_rad(graus.x)) * Quaternion(Vector3.BACK, deg_to_rad(graus.z))

static func arco(a: Vector3, b: Vector3) -> Quaternion:
	return Quaternion(a.normalized(), b.normalized()) if a.normalized().dot(b.normalized()) > -0.9999 else Quaternion(Vector3.RIGHT, PI)

# Onde dobra: o cotovelo ou o joelho, a `a` do começo e a `b` do fim, pro lado de `polo`.
static func dobra(de: Vector3, ate: Vector3, a: float, b: float, polo: Vector3) -> Vector3:
	var d := clampf(de.distance_to(ate), absf(a - b) + 0.01, a + b - 0.004)
	var eixo := de.direction_to(ate)
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var lado := (polo - eixo * polo.dot(eixo)).normalized()
	return de + eixo * x + lado * sqrt(maxf(0.0, a * a - x * x))

static func ao_redor(q: Quaternion, eixo: Vector3) -> float:
	var v := Vector3(q.x, q.y, q.z).dot(eixo)
	return wrapf(2.0 * atan2(v, q.w), -PI, PI)

# Um braço até a mão. `polegar`: pra onde o cabo corre dentro da mão; sem ele, `dedos` manda.
static func braco(s: String, meio: Vector3, polegar: Vector3, dedos: Vector3, polo: Vector3) -> float:
	var cima := "UpperArm" + s
	var ante := "LowerArm" + s
	var palma := "Palm" + s
	seguir(cima)
	var ombro: Vector3 = pos[cima]
	var a: float = lugar[ante].length()
	var b: float = lugar[palma].length()
	var g: Dictionary = pega[palma]
	var tronco: Quaternion = rot["Torso"] * (pe_rot["Torso"] as Quaternion).inverse()
	# Referência: o braço esticado pra frente, no meio do que ele alcança, pra manga não torcer.
	var frente := Quaternion(Vector3.RIGHT, deg_to_rad(-80.0))
	var braco_ref: Quaternion = tronco * frente * pe_rot[cima]
	var rumo_ref: Vector3 = braco_ref * lugar[ante]
	var punho := meio - (meio - ombro).normalized() * 0.4
	var mao := Quaternion()
	var cotovelo := Vector3.ZERO
	for volta in 6:
		var alcance := a + b - 0.01
		if ombro.distance_to(punho) > alcance:
			punho = ombro + ombro.direction_to(punho) * alcance
		cotovelo = dobra(ombro, punho, a, b, polo)
		var rumo := cotovelo.direction_to(punho)
		# A mão cede até onde o punho dobra: os dedos seguem o antebraço, girando em volta do cabo.
		var x: Vector3
		var y: Vector3
		if polegar != Vector3.ZERO:
			y = polegar.normalized()
			x = (rumo - y * rumo.dot(y))
			x = x.normalized() if x.length() > 0.08 else (dedos - y * dedos.dot(y)).normalized()
		else:
			x = dedos.normalized()
			# Mão livre: a palma fica do lado que torce menos o punho.
			var solta: Quaternion = arco(rumo_ref, cotovelo - ombro) * braco_ref * giro[ante]
			solta = arco(solta * lugar[palma], rumo) * solta * giro[palma]
			y = solta * g.polegar
			y = (y - x * y.dot(x)).normalized()
		var de := Basis(g.dedos, g.polegar, g.dedos.cross(g.polegar)).orthonormalized()
		mao = (Basis(x, y, x.cross(y)) * de.transposed()).orthonormalized().get_rotation_quaternion()
		punho = meio - mao * g.meio
	rot[cima] = arco(rumo_ref, cotovelo - ombro) * braco_ref
	var chega := cotovelo + cotovelo.direction_to(punho) * b
	rot[ante] = rot[cima] * giro[ante]
	rot[ante] = arco(rot[ante] * lugar[palma], chega - cotovelo) * rot[ante]
	# Metade do giro do punho vai pro antebraço, um pouco pro braço: a pele não estrangula.
	var eixo := cotovelo.direction_to(chega)
	var falta := ao_redor(mao * (rot[ante] * giro[palma]).inverse(), eixo)
	rot[ante] = Quaternion(eixo, falta * 0.5) * rot[ante]
	pos[ante] = cotovelo
	pos[palma] = chega
	rot[palma] = mao
	return chega.distance_to(punho)

static func perna(s: String, tornozelo: Vector3, ponta: Vector3, polo: Vector3) -> float:
	var coxa := "UpperLeg" + s
	var canela := "LowerLeg" + s
	var pe := "Foot" + s
	seguir(coxa)
	var a: float = lugar[canela].length()
	# O pé não é filho da canela: o fim dela é onde ele está na pose em pé.
	var fim: Vector3 = (pe_rot[canela] as Quaternion).inverse() * (pe_pos[pe] - pe_pos[canela])
	var joelho := dobra(pos[coxa], tornozelo, a, fim.length(), polo)
	rot[coxa] = arco(rot[coxa] * lugar[canela], joelho - pos[coxa]) * rot[coxa]
	rot[canela] = rot[coxa] * giro[canela]
	var chega := joelho + joelho.direction_to(tornozelo) * fim.length()
	rot[canela] = arco(rot[canela] * fim, chega - joelho) * rot[canela]
	pos[canela] = joelho
	pos[pe] = tornozelo
	rot[pe] = torcer(ponta) * pe_reto(pe)
	return chega.distance_to(tornozelo)

# O pé da pose em pé, com a ponta virada bem pra frente.
static func pe_reto(pe: String) -> Quaternion:
	var q: Quaternion = pe_rot[pe]
	var ponta := q * Vector3(0, 1, 0)
	return Quaternion(Vector3.UP, -atan2(ponta.x, ponta.z)) * q

# O corpo inteiro numa pose. Devolve a maior distância entre o pedido e o alcançado.
static func posar(pose: Dictionary, esquerda := false) -> float:
	var p := pose.duplicate()
	for k in ["mao", "livre", "corpo", "pe_e", "pe_d", "olha"]:
		p[k] += Vector3(0, 0, p.passo)
	rot = pe_rot.duplicate()
	pos = pe_pos.duplicate()
	pos["Body"] = pe_pos["Body"] + p.corpo
	rot["Body"] = torcer(p.bacia + p.dobra * Vector3(0.3, 0.0, 0.3)) * pe_rot["Body"]
	seguir("Hips")
	seguir("Abdomen")
	rot["Abdomen"] = torcer(p.dobra * Vector3(0.35, 0.4, 0.35)) * rot["Abdomen"]
	seguir("Torso")
	rot["Torso"] = torcer(p.dobra * Vector3(0.35, 0.6, 0.35)) * rot["Torso"]
	seguir("Neck")
	seguir("Head")
	var rosto: Vector3 = (rot["Head"] as Quaternion) * (pe_rot["Head"] as Quaternion).inverse() * Vector3(0, 0, 1)
	var vira := arco(rosto, p.olha - pos["Head"] - Vector3.UP * 0.6).normalized()
	var eixo := vira.get_axis().normalized()
	var angulo := minf(vira.get_angle(), deg_to_rad(55.0)) * 0.85
	if angulo > 0.01:
		rot["Neck"] = Quaternion(eixo, angulo * 0.4) * rot["Neck"]
		seguir("Head")
		rot["Head"] = Quaternion(eixo, angulo * 0.6) * rot["Head"]
	seguir("Shoulder.L")
	seguir("Shoulder.R")
	var cabo: Vector3 = p.cabo.normalized()
	var principal := ".L" if esquerda else ".R"
	var outra := ".R" if esquerda else ".L"
	var vazia: bool = p.solta > 0.5
	var erro := braco(principal, p.mao, p.polegar_d if vazia else cabo, p.dedos_d if vazia else p.dedos, p["cotovelo_e" if esquerda else "cotovelo_d"])
	var g: Dictionary = pega["Palm" + principal]
	# A ferramenta vai com a mão, mesmo se o braço não chegou.
	var centro: Vector3 = pos["Palm" + principal] + rot["Palm" + principal] * g.meio
	var gume: Vector3 = (p.gume - cabo * p.gume.dot(cabo)).normalized()
	rot["ferramenta"] = Basis(cabo.cross(gume), cabo, gume).get_rotation_quaternion()
	pos["ferramenta"] = centro
	var alvo: Vector3 = (p.livre as Vector3).lerp(centro + cabo * p.pega_em, p.pega)
	erro = maxf(erro, braco(outra, alvo, cabo if p.pega > 0.5 else p.polegar_e, p.dedos, p["cotovelo_d" if esquerda else "cotovelo_e"]))
	erro = maxf(erro, perna(".L", p.pe_e, p.ponta_e, p.joelho_e))
	return maxf(erro, perna(".R", p.pe_d, p.ponta_d, p.joelho_d))

static func misturar(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var c := {}
	for k in a:
		if k in DIRECOES:
			var x: Vector3 = a[k].normalized()
			var y: Vector3 = b[k].normalized()
			c[k] = x.slerp(y, t) if absf(x.dot(y)) < 0.9999 else y
		else:
			c[k] = lerp(a[k], b[k], t)
	return c

static func nova_trilha(c: Animation, caminho: NodePath, tipo: int) -> int:
	var t := c.add_track(tipo)
	c.track_set_path(t, caminho)
	return t

static func clipe(nome: String, desenho: Dictionary, player: AnimationPlayer) -> Animation:
	var c := Animation.new()
	c.length = desenho.dura
	c.loop_mode = Animation.LOOP_LINEAR
	var rota := String(player.get_node(player.root_node).get_path_to(ossos))
	var esquerda: bool = GESTOS[nome].get("esquerda", false)
	var palma := "Palm.L" if esquerda else "Palm.R"
	var giros := {}
	for osso in TRILHAS:
		giros[osso] = nova_trilha(c, NodePath(rota + ":" + osso), Animation.TYPE_ROTATION_3D)
	if GESTOS[nome].has("ferramenta"):
		giros["ferramenta"] = nova_trilha(c, NodePath(rota + ":" + osso_da_ferramenta(nome)), Animation.TYPE_ROTATION_3D)
	var lugares := {}
	for osso in ["Body", "Foot.L", "Foot.R"]:
		lugares[osso] = nova_trilha(c, NodePath(rota + ":" + osso), Animation.TYPE_POSITION_3D)
	# O ombro fica onde a pose em pé deixou e a empunhadura é fixa na palma (`empunhar`): menos trilha, menos conta por quadro.
	# Cada pose leva o que a anterior tinha.
	var poses := []
	var atual := EM_PE.merged(desenho.get("base", {}), true)
	for item in desenho.poses:
		atual = atual.merged(item[1], true)
		poses.append([item[0], atual, item[2] if item.size() > 2 else ""])
	poses[-1][1] = poses[0][1]
	var n := ceili(c.length * AMOSTRAS)
	var i := 0
	var pior := 0.0
	var antes := {}
	for k in n + 1:
		var t := float(k) / n
		while i < poses.size() - 2 and t > poses[i + 1][0]:
			i += 1
		var f := clampf(inverse_lerp(poses[i][0], poses[i + 1][0], t), 0.0, 1.0)
		match poses[i + 1][2]:
			"bate": f = f * f
			"volta": f = 1.0 - (1.0 - f) * (1.0 - f)
			"reto": pass
			_: f = f * f * (3.0 - 2.0 * f)
		pior = maxf(pior, posar(misturar(poses[i][1], poses[i + 1][1], f), esquerda))
		for osso in giros:
			var acima: String = palma if osso == "ferramenta" else pai(osso)
			var q: Quaternion = ((rot[acima] as Quaternion).inverse() * rot[osso]).normalized()
			if antes.has(osso) and q.dot(antes[osso]) < 0.0:
				q = -q
			antes[osso] = q
			c.rotation_track_insert_key(giros[osso], t * c.length, q)
		for osso in lugares:
			var acima := pai(osso)
			c.position_track_insert_key(lugares[osso], t * c.length, (rot[acima] as Quaternion).inverse() * (pos[osso] - pos[acima]) / ESCALA)
	sobra[nome] = pior
	return c

# Os braços na carga: por mão, onde ela fica e pra onde vão os dedos (ou o polegar). `dobra` é o tronco. A carga não balança
# com o passo e as mãos também não, então uma não larga a outra.
const BRACOS_NA_CARGA := {
	ombro = {dobra = Vector3(2, 0, 5), R = {mao = Vector3(-1.02, 4.62, 1.05), dedos = Vector3(-0.2, 0.55, -0.7), cotovelo = Vector3(-0.7, -0.9, 0.5)}},
	colo = {dobra = Vector3(-3, 0, 0), R = {mao = Vector3(-0.6, 2.36, 1.05), dedos = Vector3(0.75, 0.1, 0.55), cotovelo = Vector3(-0.8, -0.5, -0.6)},
		L = {mao = Vector3(0.6, 2.36, 1.05), dedos = Vector3(-0.75, 0.1, 0.55), cotovelo = Vector3(0.8, -0.5, -0.6)}},
	costas = {dobra = Vector3(15, 0, 0), R = {mao = Vector3(-0.42, 3.5, 1.0), polegar = Vector3(-0.1, 0.9, -0.5), cotovelo = Vector3(-0.6, -1, 0.1)},
		L = {mao = Vector3(0.42, 3.5, 1.0), polegar = Vector3(0.1, 0.9, -0.5), cotovelo = Vector3(0.6, -1, 0.1)}},
}

# O clipe de fábrica (andar, correr, esperar) com as pernas dele e os braços na carga.
static func clipe_com_carga(nome: String, base: Animation, bracos: Dictionary) -> Animation:
	var c: Animation = base.duplicate(true)
	c.loop_mode = Animation.LOOP_LINEAR
	var trilhas := {}
	var lugares := {}
	for t in c.get_track_count():
		(trilhas if c.track_get_type(t) == Animation.TYPE_ROTATION_3D else lugares)[c.track_get_path(t).get_concatenated_subnames()] = t
	var refaz := ["Abdomen", "Torso", "Neck"]
	for lado in ["L", "R"]:
		if bracos.has(lado):
			refaz.append_array(["UpperArm." + lado, "LowerArm." + lado, "Palm." + lado])
	var rota := String(c.track_get_path(0)).get_slice(":", 0)
	var novas := {}
	for osso in refaz:
		novas[osso] = nova_trilha(c, NodePath(rota + ":" + osso), Animation.TYPE_ROTATION_3D)
	var n := ceili(c.length * AMOSTRAS)
	var antes := {}
	var pior := 0.0
	for k in n + 1:
		var t := c.length * k / n
		rot = {"": pe_rot[""]}
		pos = {"": Vector3.ZERO}
		for i in ossos.get_bone_count():
			var osso := ossos.get_bone_name(i)
			var acima := pai(osso)
			var q: Quaternion = base.rotation_track_interpolate(trilhas[osso], t) if trilhas.has(osso) else ossos.get_bone_rest(i).basis.get_rotation_quaternion()
			var p: Vector3 = base.position_track_interpolate(lugares[osso], t) * ESCALA if lugares.has(osso) else lugar[osso]
			rot[osso] = rot[acima] * q
			pos[osso] = pos[acima] + rot[acima] * p
			if osso == "Abdomen" or osso == "Torso":
				rot[osso] = torcer(bracos.dobra * 0.5) * rot[osso]
			elif osso == "Neck":
				# A cabeça continua olhando em frente.
				rot[osso] = torcer(-bracos.dobra * 0.8) * rot[osso]
		for lado in ["L", "R"]:
			if bracos.has(lado):
				var b: Dictionary = bracos[lado]
				pior = maxf(pior, braco("." + lado, b.mao, b.get("polegar", Vector3.ZERO), b.get("dedos", Vector3(0, 0, 1)), b.cotovelo))
		for osso in refaz:
			var q: Quaternion = ((rot[pai(osso)] as Quaternion).inverse() * rot[osso]).normalized()
			if antes.has(osso) and q.dot(antes[osso]) < 0.0:
				q = -q
			antes[osso] = q
			c.rotation_track_insert_key(novas[osso], t, q)
	# As trilhas de fábrica dos ossos refeitos saem.
	for t in range(base.get_track_count() - 1, -1, -1):
		if c.track_get_type(t) == Animation.TYPE_ROTATION_3D and c.track_get_path(t).get_concatenated_subnames() in refaz:
			c.remove_track(t)
	sobra[nome] = pior
	return c

# --- As ferramentas --------------------------------------------------------------------------------
#
# O cabo corre em y, com a mão principal no zero e a cabeça pra cima; ela bate pra z. Uma malha por ferramenta, dividida por
# todos, com a cor no vértice e um material só.
const MADEIRA := "a87a4c"
const MADEIRA_CLARA := "cda673"
const MADEIRA_ESCURA := "86603e"
const FERRO := "969ca4"
const ACO := "d6dbe0"
const PALHA := "c9a344"
const ESPIGA := "e3c25a"
const PANO := "dcc39a"
const PANO_ESCURO := "94764f"
const FRUTA := "c8402f"

static var malhas := {}
static var material: StandardMaterial3D

class Molde:
	var pontos := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()

	func face(p: Array, cor: Color) -> void:
		var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		for i in range(1, p.size() - 1):
			for q in [p[0], p[i], p[i + 1]]:
				pontos.append(q)
				normais.append(n)
				cores.append(cor)

	# Peça de seção chata ou redonda entre dois pontos. `raios`: meia largura e meia espessura em cada ponta.
	func vara(a: Vector3, b: Vector3, raio_a: Vector2, raio_b: Vector2, cor: String, lados := 6, de_lado := Vector3.RIGHT) -> void:
		var tinta := Color(cor).srgb_to_linear()
		var eixo := (b - a).normalized()
		var x := (de_lado - eixo * de_lado.dot(eixo)).normalized()
		var z := x.cross(eixo)
		var meio := PI / lados if lados == 4 else 0.0
		var k := sqrt(2.0) if lados == 4 else 1.0
		var baixo := []
		var cima := []
		for i in lados:
			var d := Vector2.from_angle(TAU * i / lados + meio) * k
			baixo.append(a + x * d.x * raio_a.x + z * d.y * raio_a.y)
			cima.append(b + x * d.x * raio_b.x + z * d.y * raio_b.y)
		for i in lados:
			var j := (i + 1) % lados
			# Uma aresta mais clara que a outra: a peça não fica chapada.
			face([baixo[i], cima[i], cima[j], baixo[j]], tinta * (0.86 + 0.2 * float(i % 2)))
		cima.reverse()
		face(cima, tinta * 1.1)
		face(baixo, tinta * 0.75)

	# Chapa recortada no plano do golpe (y, z), com a meia espessura de cada ponto.
	func chapa(p: Array, cor: String, fio := {}) -> void:
		var tinta := Color(cor).srgb_to_linear()
		var claro := Color(ACO).srgb_to_linear()
		var direita := []
		var esquerda := []
		for q in p:
			direita.append(Vector3(q[2], q[0], q[1]))
			esquerda.append(Vector3(-q[2], q[0], q[1]))
		for i in p.size():
			var j := (i + 1) % p.size()
			face([direita[i], esquerda[i], esquerda[j], direita[j]], claro if fio.has(i) else tinta * 0.85)
		esquerda.reverse()
		face(direita, tinta)
		face(esquerda, tinta)

	func caixa(meio: Vector3, tamanho: Vector3, cor: String) -> void:
		vara(meio - Vector3(0, tamanho.y / 2, 0), meio + Vector3(0, tamanho.y / 2, 0), Vector2(tamanho.x, tamanho.z) / 2, Vector2(tamanho.x, tamanho.z) / 2, cor, 4)

static func molde(nome: String) -> Molde:
	var m := Molde.new()
	match nome:
		"martelo":
			m.vara(Vector3(0, -0.3, 0), Vector3(0, 1.1, 0), Vector2(0.075, 0.09), Vector2(0.06, 0.075), MADEIRA_CLARA)
			m.vara(Vector3(0, 1.0, -0.28), Vector3(0, 1.0, 0.36), Vector2(0.15, 0.15), Vector2(0.19, 0.19), FERRO, 6)
		"serrote":
			m.chapa([[0.12, 0.30, 0.02], [0.16, -0.20, 0.02], [2.0, 0.06, 0.02], [2.0, 0.24, 0.02]], ACO)
			m.chapa([[-0.24, 0.24, 0.075], [-0.20, -0.22, 0.075], [0.22, -0.26, 0.075], [0.26, 0.26, 0.075]], MADEIRA)
		"tabua":
			m.vara(Vector3(0, -1.5, 0.1), Vector3(0, 2.8, 0.1), Vector2(0.30, 0.075), Vector2(0.30, 0.075), MADEIRA_CLARA, 4)
		"machado":
			m.vara(Vector3(0, -1.15, 0), Vector3(0, 1.85, 0), Vector2(0.075, 0.1), Vector2(0.065, 0.085), MADEIRA)
			m.chapa([[1.42, -0.20, 0.13], [1.76, -0.20, 0.13], [1.80, 0.16, 0.11], [2.06, 0.62, 0.015], [1.20, 0.62, 0.015], [1.40, 0.16, 0.11]], FERRO, {3: true})
		"picareta":
			m.vara(Vector3(0, -1.15, 0), Vector3(0, 1.85, 0), Vector2(0.08, 0.1), Vector2(0.075, 0.095), MADEIRA)
			m.vara(Vector3(0, 1.68, 0), Vector3(0, 1.38, 1.18), Vector2(0.13, 0.15), Vector2(0.03, 0.03), FERRO, 4)
			m.vara(Vector3(0, 1.68, 0), Vector3(0, 1.46, -1.0), Vector2(0.13, 0.15), Vector2(0.12, 0.035), FERRO, 4)
		"marreta":
			m.vara(Vector3(0, -1.15, 0), Vector3(0, 1.7, 0), Vector2(0.08, 0.1), Vector2(0.075, 0.095), MADEIRA)
			m.vara(Vector3(0, 1.55, -0.48), Vector3(0, 1.55, 0.48), Vector2(0.28, 0.28), Vector2(0.28, 0.28), FERRO, 8)
		"alavanca":
			m.vara(Vector3(0, -1.35, 0), Vector3(0, 2.75, 0), Vector2(0.085, 0.085), Vector2(0.095, 0.095), FERRO)
			m.vara(Vector3(0, 2.7, 0), Vector3(0, 3.2, -0.12), Vector2(0.11, 0.10), Vector2(0.15, 0.03), FERRO, 4)
		"soquete":
			m.vara(Vector3(0, -1.1, 0), Vector3(0, 1.3, 0), Vector2(0.085, 0.085), Vector2(0.095, 0.095), MADEIRA_CLARA)
			m.vara(Vector3(0, 1.2, 0), Vector3(0, 1.85, 0), Vector2(0.34, 0.34), Vector2(0.38, 0.38), MADEIRA_ESCURA, 8)
		"foice":
			m.vara(Vector3(0, -0.35, 0), Vector3(0, 0.42, 0), Vector2(0.075, 0.09), Vector2(0.065, 0.08), MADEIRA)
			# A lâmina em meia-lua, com o fio por dentro.
			var meia_lua := []
			for i in 7:
				var a := lerpf(-0.35, 2.75, i / 6.0)
				meia_lua.append([0.98 - cos(a) * 0.62, sin(a) * 0.78 - 0.02 + 0.25 * i / 6.0, 0.03])
			for i in range(6, -1, -1):
				var a := lerpf(-0.35, 2.75, i / 6.0)
				var largo := 0.16 * sin(PI * clampf(i / 6.0, 0.12, 0.98)) + 0.02
				meia_lua.append([0.98 - cos(a) * (0.62 - largo), sin(a) * (0.78 - largo) - 0.02 + 0.25 * i / 6.0, 0.01])
			for i in 6:
				m.chapa([meia_lua[i], meia_lua[i + 1], meia_lua[12 - i], meia_lua[13 - i]], FERRO, {2: true})
		"enxada":
			m.vara(Vector3(0, -1.2, 0), Vector3(0, 2.5, 0), Vector2(0.075, 0.09), Vector2(0.07, 0.085), MADEIRA)
			m.vara(Vector3(0, 2.38, -0.12), Vector3(0, 2.38, 0.16), Vector2(0.13, 0.13), Vector2(0.13, 0.13), FERRO, 6)
			m.vara(Vector3(0, 2.38, 0.1), Vector3(0, 2.12, 0.78), Vector2(0.22, 0.05), Vector2(0.36, 0.02), FERRO, 4)
		"sementes":
			# Uma cuia larga de sementes, segura pela borda.
			m.vara(Vector3(0.1, -0.72, 0.1), Vector3(0.1, -0.1, 0.1), Vector2(0.36, 0.36), Vector2(0.66, 0.6), PANO, 9)
			m.vara(Vector3(0.1, -0.11, 0.1), Vector3(0.1, 0.0, 0.1), Vector2(0.7, 0.64), Vector2(0.7, 0.64), PANO_ESCURO, 9)
			m.vara(Vector3(0.1, -0.05, 0.1), Vector3(0.1, 0.07, 0.1), Vector2(0.6, 0.54), Vector2(0.2, 0.18), ESPIGA, 9)
		"feixe":
			m.vara(Vector3(0, -1.0, 0), Vector3(0, 0.0, 0), Vector2(0.46, 0.46), Vector2(0.24, 0.24), PALHA, 7)
			m.vara(Vector3(0, -0.02, 0), Vector3(0, 0.16, 0), Vector2(0.27, 0.27), Vector2(0.27, 0.27), MADEIRA_ESCURA, 7)
			m.vara(Vector3(0, 0.14, 0), Vector3(0, 0.95, 0), Vector2(0.24, 0.24), Vector2(0.5, 0.5), PALHA, 7)
			for i in 7:
				var fora := Vector3(cos(TAU * i / 7), 0, sin(TAU * i / 7))
				m.vara(fora * 0.32 + Vector3(0, 0.85, 0), fora * 0.62 + Vector3(0, 1.4, 0), Vector2(0.12, 0.12), Vector2(0.03, 0.03), ESPIGA, 4)
			m.vara(Vector3(0, 0.9, 0), Vector3(0, 1.5, 0), Vector2(0.16, 0.16), Vector2(0.03, 0.03), ESPIGA, 4)
		"cesto":
			# Pendurado na mão pela alça.
			m.vara(Vector3(0, -1.0, 0), Vector3(0, -0.45, 0), Vector2(0.34, 0.34), Vector2(0.5, 0.5), PALHA, 8)
			m.vara(Vector3(0, -0.47, 0), Vector3(0, -0.36, 0), Vector2(0.54, 0.54), Vector2(0.54, 0.54), MADEIRA_ESCURA, 8)
			for lado in [-1.0, 1.0]:
				m.vara(Vector3(0, -0.42, 0.48 * lado), Vector3(0, -0.08, 0.36 * lado), Vector2(0.05, 0.05), Vector2(0.05, 0.05), MADEIRA_ESCURA, 4)
				m.vara(Vector3(0, -0.08, 0.36 * lado), Vector3(0, 0.03, 0.0), Vector2(0.05, 0.05), Vector2(0.05, 0.05), MADEIRA_ESCURA, 4)
			for q in [Vector3(0.18, -0.34, 0.14), Vector3(-0.2, -0.34, 0.08), Vector3(0.02, -0.32, -0.22)]:
				m.vara(q - Vector3(0, 0.14, 0), q + Vector3(0, 0.12, 0), Vector2(0.19, 0.19), Vector2(0.12, 0.12), FRUTA, 6)
		"tabua_no_chao":
			m.caixa(Vector3(-0.1, 0.46, 1.62), Vector3(3.3, 0.14, 0.62), MADEIRA_CLARA)
			for x in [-1.25, 1.05]:
				m.caixa(Vector3(x, 0.195, 1.62), Vector3(0.26, 0.39, 0.85), MADEIRA_ESCURA)
		"armacao":
			m.caixa(Vector3(0.05, 2.72, 1.86), Vector3(2.9, 0.2, 0.34), MADEIRA_CLARA)
			for x in [-1.1, 1.2]:
				m.caixa(Vector3(x, 1.31, 1.86), Vector3(0.24, 2.62, 0.24), MADEIRA)
		"talhadeira":
			m.vara(Vector3(-0.25, 3.16, 1.36), Vector3(-0.25, 3.16, 2.2), Vector2(0.075, 0.075), Vector2(0.07, 0.07), FERRO, 6)
			m.vara(Vector3(-0.25, 3.16, 2.2), Vector3(-0.25, 3.16, 2.5), Vector2(0.09, 0.07), Vector2(0.13, 0.015), ACO, 4)
		"cavalete":
			m.caixa(Vector3(0.15, 1.88, 1.86), Vector3(3.5, 0.13, 0.62), MADEIRA_CLARA)
			for x in [-1.0, 1.25]:
				m.caixa(Vector3(x, 1.74, 1.86), Vector3(0.2, 0.16, 0.9), MADEIRA)
				for z in [-1.0, 1.0]:
					m.vara(Vector3(x, 0, 1.86 + 0.55 * z), Vector3(x, 1.7, 1.86 + 0.22 * z), Vector2(0.08, 0.08), Vector2(0.08, 0.08), MADEIRA_ESCURA, 4)
	return m

# As pedras vão num saco, com a boca amarrada que vira a corda por cima dos ombros.
static func molde_do_saco(onde: String) -> Molde:
	var m := Molde.new()
	var c: Vector3 = {costas = Vector3(0, 2.7, -1.12), chao = Vector3(-2.1, 0.72, -0.2)}[onde]
	var a := [[-0.72, 0.42], [-0.5, 0.7], [0.0, 0.82], [0.45, 0.62], [0.72, 0.24]]
	for i in 4:
		m.vara(c + Vector3(0, a[i][0], 0), c + Vector3(0, a[i + 1][0], 0), Vector2(a[i][1], a[i][1] * 0.8), Vector2(a[i + 1][1], a[i + 1][1] * 0.8), PANO, 8)
	m.vara(c + Vector3(0, 0.7, 0), c + Vector3(0, 0.82, 0), Vector2(0.26, 0.22), Vector2(0.26, 0.22), PANO_ESCURO, 8)
	m.vara(c + Vector3(0, 0.82, 0), c + Vector3(0, 1.1, 0), Vector2(0.18, 0.15), Vector2(0.34, 0.26), PANO, 8)
	if onde == "costas":
		alcas(m, c + Vector3(0, 0.75, 0.1))
	return m

# Duas cordas da carga até as mãos, por cima dos ombros.
static func alcas(m: Molde, de: Vector3) -> void:
	for lado in [-1.0, 1.0]:
		var ponto := de
		for q in [Vector3(0.40 * lado, 3.88, 0.12), Vector3(0.44 * lado, 3.92, 0.5), Vector3(0.42 * lado, 3.3, 1.04)]:
			m.vara(ponto, q, Vector2(0.055, 0.055), Vector2(0.055, 0.055), PANO_ESCURO, 4)
			ponto = q

static func malha(nome: String) -> ArrayMesh:
	if not malhas.has(nome):
		malhas[nome] = malha_do_molde(molde(nome))
	return malhas[nome]

static func malha_do_molde(m: Molde) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = m.pontos
	a[Mesh.ARRAY_NORMAL] = m.normais
	a[Mesh.ARRAY_COLOR] = m.cores
	if material == null:
		material = StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		# O mesmo grão da roupa e dos chapéus, sem precisar de UV.
		material.albedo_texture = preload("res://aparencia.gd").trama()
		material.uv1_triplanar = true
		material.uv1_scale = Vector3(1.2, 0.35, 1.2)
		material.roughness = 0.8
		material.metallic_specular = 0.25
	var nova := ArrayMesh.new()
	nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	nova.surface_set_material(0, material)
	return nova

# Todas de uma vez, na tela de carregamento.
static func preparar() -> void:
	for gesto in GESTOS.values():
		for peca in ["ferramenta", "apoio"]:
			if gesto.has(peca):
				malha(gesto[peca])
	for tipo in JEITOS:
		for jeito in JEITOS[tipo]:
			for itens in range(1, 5):
				for onde in [jeito, "costas", "chao"]:
					malha_da_carga(tipo, itens, onde, jeito)
