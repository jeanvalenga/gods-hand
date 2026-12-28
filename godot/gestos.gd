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
# ferramentas entram sozinhos.

# O que cada gesto segura. `apoio` é o que fica parado no chão, na frente. `esquerda`: a ferramenta vai na outra mão.
const GESTOS := {
	Martelo_Joelhos = {ferramenta = "martelo", apoio = "tabua_no_chao"},
	Martelo_Em_Pe = {ferramenta = "martelo", apoio = "armacao"},
	Serrote = {ferramenta = "serrote", apoio = "cavalete"},
	Tabua = {ferramenta = "tabua"},
	Conferir = {ferramenta = "martelo"},
	Machado_De_Lado = {ferramenta = "machado"},
	Machado_De_Cima = {ferramenta = "machado"},
	Suor = {ferramenta = "machado", esquerda = true},
	Picareta = {ferramenta = "picareta"},
	Marreta = {ferramenta = "marreta"},
	Alavanca = {ferramenta = "alavanca"},
	Soquete = {ferramenta = "soquete"},
}
# Serviço → gesto → peso no sorteio. O último de cada um é pausa: nunca é o primeiro gesto de quem chega.
const SERVICOS := {
	obra = {Martelo_Joelhos = 3, Martelo_Em_Pe = 3, Serrote = 3, Tabua = 3, Conferir = 1},
	estrada = {Martelo_Joelhos = 3, Soquete = 3, Conferir = 1},
	arvore = {Machado_De_Lado = 3, Machado_De_Cima = 3, Suor = 1},
	tora = {Machado_De_Cima = 4, Suor = 1},
	pedra = {Picareta = 3, Marreta = 3, Alavanca = 2},
}
const PAUSAS := ["Conferir", "Suor"]
const PALMA := "Man_Clapping"
# Quantas voltas do clipe antes de trocar de gesto.
const VOLTAS := Vector2i(2, 4)

# --- Quem faz o quê --------------------------------------------------------------------------------

# Sorteio próprio, só do desenho: não gasta número do sorteio da simulação.
static var sorte := RandomNumberGenerator.new()

# "" é o serviço que ainda usa a palma: fruta e o que já está em pilha.
static func servico(m) -> String:
	if m.estado == "construir":
		return "estrada" if m.obra.tipo == "Estrada" else "obra"
	var lenha = m.sono.v.lenha
	if m.fonte in lenha.pilhas or m.tipo == "fruta" and m.fonte in m.sono.v.mata.frutas:
		return ""
	return "tora" if m.fonte in lenha.caidas else "pedra" if m.tipo == "pedra" else "arvore"

# Chamado a cada passo de quem está trabalhando parado. Troca de gesto no fim de umas voltas do clipe.
static func trabalhar(m, dt: float, ritmo: float) -> void:
	m.gesto_resta -= dt * ritmo
	# Quase todo passo é este: no meio do gesto, só o ritmo pode mudar.
	if m.armado and m.gesto_resta > 0.0:
		if m.player.speed_scale != ritmo:
			m.player.speed_scale = ritmo
		return
	var qual := servico(m)
	var atual: String = m.player.current_animation
	if qual == "":
		# Quem cortou a tora termina o gesto juntando a lenha que saiu dela.
		m.animar(atual if GESTOS.has(atual) else PALMA, ritmo)
		return
	var novo := sortear(qual, atual)
	m.animar(novo, ritmo)
	var volta: float = m.player.current_animation_length
	# Dois que chegam juntos não batem juntos: cada um entra num ponto do gesto.
	if novo != atual:
		m.player.seek(sorte.randf() * volta)
	m.gesto_resta = volta * sorte.randi_range(VOLTAS.x, VOLTAS.y) * (0.5 if novo in PAUSAS else 1.0)

# Os dois últimos sorteados de cada serviço saem da roda enquanto sobrar outro: a equipe da mesma obra não repete.
static var recentes := {}

static func sortear(qual: String, atual: String) -> String:
	var opcoes: Dictionary = SERVICOS[qual]
	var chegando := not opcoes.has(atual)
	var ultimos: Array = recentes.get_or_add(qual, [])
	var roda: Array = opcoes.keys().filter(func(nome): return nome != atual and not (chegando and nome in PAUSAS))
	for nome in ultimos:
		if roda.size() > 1:
			roda.erase(nome)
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

# --- A ferramenta na mão ---------------------------------------------------------------------------

# Chamado por Morador.animar sempre que o clipe muda: a ferramenta é a do clipe, e some com ele.
static func equipar(m, nome: String) -> void:
	var gesto: Dictionary = GESTOS.get(nome, {})
	m.armado = not gesto.is_empty()
	if m.ferramenta == null:
		if gesto.is_empty():
			return
		m.ferramenta = criar_encaixe(m.postura.ossos)
	var encaixe: BoneAttachment3D = m.ferramenta
	encaixe.visible = m.armado
	encaixe.get_meta("apoio").visible = gesto.has("apoio")
	if gesto.is_empty():
		return
	var osso := empunhar(m.postura.ossos, nome)
	if encaixe.bone_idx != osso:
		encaixe.bone_idx = osso
	(encaixe.get_child(0) as MeshInstance3D).mesh = malha(gesto.ferramenta)
	if gesto.has("apoio"):
		(encaixe.get_meta("apoio") as MeshInstance3D).mesh = malha(gesto.apoio)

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
const EM_PE := {
	mao = Vector3(-0.8, 2.2, 0.4), cabo = Vector3(0, 0, 1), gume = Vector3(0, -1, 0),
	livre = Vector3(0.75, 1.95, 0.2), dedos = Vector3(0, -1, 0.1), pega = 0.0, pega_em = -0.9,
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
const DIRECOES := ["cabo", "gume", "dedos", "joelho_e", "joelho_d", "cotovelo_e", "cotovelo_d"]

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
	for nome in lista:
		biblioteca.add_animation(nome, clipe(nome, lista[nome], player))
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
	var erro := braco(principal, p.mao, cabo, p.dedos, p["cotovelo_e" if esquerda else "cotovelo_d"])
	var g: Dictionary = pega["Palm" + principal]
	# A ferramenta vai com a mão, mesmo se o braço não chegou.
	var centro: Vector3 = pos["Palm" + principal] + rot["Palm" + principal] * g.meio
	var gume: Vector3 = (p.gume - cabo * p.gume.dot(cabo)).normalized()
	rot["ferramenta"] = Basis(cabo.cross(gume), cabo, gume).get_rotation_quaternion()
	pos["ferramenta"] = centro
	var alvo: Vector3 = (p.livre as Vector3).lerp(centro + cabo * p.pega_em, p.pega)
	erro = maxf(erro, braco(outra, alvo, cabo if p.pega > 0.5 else Vector3.ZERO, p.dedos, p["cotovelo_d" if esquerda else "cotovelo_e"]))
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
	var ferramenta := osso_da_ferramenta(nome)
	var giros := {}
	for osso in TRILHAS:
		giros[osso] = nova_trilha(c, NodePath(rota + ":" + osso), Animation.TYPE_ROTATION_3D)
	giros["ferramenta"] = nova_trilha(c, NodePath(rota + ":" + ferramenta), Animation.TYPE_ROTATION_3D)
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

# --- As ferramentas --------------------------------------------------------------------------------
#
# O cabo corre em y, com a mão principal no zero e a cabeça pra cima; ela bate pra z. Uma malha por ferramenta, dividida por
# todos, com a cor no vértice e um material só.
const MADEIRA := "a87a4c"
const MADEIRA_CLARA := "cda673"
const MADEIRA_ESCURA := "86603e"
const FERRO := "969ca4"
const ACO := "d6dbe0"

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
		"tabua_no_chao":
			m.caixa(Vector3(-0.1, 0.46, 1.62), Vector3(3.3, 0.14, 0.62), MADEIRA_CLARA)
			for x in [-1.25, 1.05]:
				m.caixa(Vector3(x, 0.195, 1.62), Vector3(0.26, 0.39, 0.85), MADEIRA_ESCURA)
		"armacao":
			m.caixa(Vector3(0.05, 2.72, 1.86), Vector3(2.9, 0.2, 0.34), MADEIRA_CLARA)
			for x in [-1.1, 1.2]:
				m.caixa(Vector3(x, 1.31, 1.86), Vector3(0.24, 2.62, 0.24), MADEIRA)
		"cavalete":
			m.caixa(Vector3(0.15, 1.88, 1.86), Vector3(3.5, 0.13, 0.62), MADEIRA_CLARA)
			for x in [-1.0, 1.25]:
				m.caixa(Vector3(x, 1.74, 1.86), Vector3(0.2, 0.16, 0.9), MADEIRA)
				for z in [-1.0, 1.0]:
					m.vara(Vector3(x, 0, 1.86 + 0.55 * z), Vector3(x, 1.7, 1.86 + 0.22 * z), Vector2(0.08, 0.08), Vector2(0.08, 0.08), MADEIRA_ESCURA, 4)
	return m

static func malha(nome: String) -> ArrayMesh:
	if not malhas.has(nome):
		var m := molde(nome)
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
		malhas[nome] = nova
	return malhas[nome]

# Todas de uma vez, na tela de carregamento.
static func preparar() -> void:
	for gesto in GESTOS.values():
		malha(gesto.ferramenta)
		if gesto.has("apoio"):
			malha(gesto.apoio)
