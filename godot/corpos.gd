extends RefCounted

# 4F, parte 2 · Os quatro modelos da vila (homem, mulher, criança e velho), feitos em código no esqueleto de
# sempre (aldeao.glb continua dono dos ossos e das animações). Cada corpo é uma malha com UMA superfície: a cor de
# cada pessoa vem de uma paletinha de 8 pontos (aparencia.gd, `tinta`), UV.x diz a parte e a cor do vértice dá a
# sombra das dobras e as peças de cor fixa (couro, linho, olhos).
#
# Trocar pela arte final: devolver em `malha()` outra malha com os ossos da mesma ordem e o mesmo UV.x.
#
# Medidas no espaço da malha importada: x de lado, y para as costas (o rosto olha pra -y), z para cima; 1 = 2,6 no
# corpo. Os braços ficam abertos na pose de descanso.
enum {CAMISA, PELE, CABELO, CALCA, FIXO}
const PONTOS_DA_PALETA := 8

const COURO = "7a5236"
const COURO_ESCURO = "4a3322"
const LINHO = "d9ccb0"
const METAL = "b99a55"

# Erro de desenho em que cada nível mais simples entra, na mesma régua dos modelos importados: em 1080p, por volta
# de 11 m e de 32 m.
const ERRO_MEDIO := 0.00034
const ERRO_LONGE := 0.00095

const CABECA_DE_CRIANCA := 1.2
const CABECA_DE_ADULTO := 1.04
const DESCE := 0.022
const PESCOCO := Vector3(0, 0.05, 0.704)

# Cabeça: altura, meio (y), raio de lado, raio de frente e fundo.
const CABECA = [[0.690, 0.030, 0.040, 0.050], [0.704, 0.012, 0.052, 0.074], [0.728, 0.012, 0.078, 0.092], [0.765, 0.022, 0.099, 0.110],
	[0.805, 0.034, 0.112, 0.124], [0.845, 0.042, 0.118, 0.133], [0.885, 0.047, 0.121, 0.139], [0.930, 0.052, 0.113, 0.132],
	[0.968, 0.057, 0.087, 0.104], [0.992, 0.060, 0.048, 0.058], [1.000, 0.062, 0.0, 0.0]]

var ossos: Dictionary
var pontos := PackedVector3Array()
var normais := PackedVector3Array()
var cores := PackedColorArray()
var uvs := PackedVector2Array()
var trama := PackedVector2Array()
var quais := PackedInt32Array()
var pesos := PackedFloat32Array()
# Índices de perto, do meio e de longe, sobre os mesmos vértices.
var niveis := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
# Barriga de 0 a 1: empurra a frente do vestido.
var barriga := 0.0
# No lote de longe saem as peças que não aparecem: avesso do pano, polegar, gola e as pernas debaixo do vestido.
var longe := false
var rosto_fino := 1.0
# Peças sem o grão do pano (olhos).
var liso := false
var tamanho_da_cabeca := CABECA_DE_ADULTO

# --- O que cada corpo tem --------------------------------------------------------------------------

# tipo: "homem", "mulher", "menino", "menina", "velho", "velha". corte: 0 ou 1 (barba, penteado).
static func malha(bones: Dictionary, tipo: String, corte := 0, estagio := 0) -> ArrayMesh:
	return montar(bones, tipo, corte, estagio).fechar()

static func montar(bones: Dictionary, tipo: String, corte := 0, estagio := 0, no_lote := false) -> RefCounted:
	var c = new()
	c.longe = no_lote
	c.ossos = bones
	c.barriga = [0.0, 0.4, 0.72, 1.0][estagio]
	match tipo:
		"homem": c.homem(corte)
		"mulher": c.mulher(corte, estagio)
		"menino": c.menino()
		"menina": c.menina()
		"velho": c.velho()
		"velha": c.velha()
	return c

func homem(corte: int) -> void:
	pernas(CALCA, true)
	tunica(-0.30, 1.0)
	cinto(0.075, COURO)
	gola()
	bracos(0.43, 1.0)
	cabeca()
	cabelo_curto()
	if corte == 1:
		barba(0.655, 1.0)

func velho() -> void:
	pernas(CALCA, true)
	tunica(-0.35, 1.0)
	cinto(0.05, COURO)
	gola()
	bracos(0.70, 0.92)
	cabeca(true, 1.0, true)
	coroa()
	barba(0.545, 0.94)
	sobrancelhas(1.5)

func mulher(corte: int, estagio: int) -> void:
	rosto_fino = 0.95
	pernas(FIXO, false)
	vestido(-0.74, 1.0, true)
	tira(estagio)
	bracos(0.66, 0.86)
	cabeca()
	if corte == 1:
		cabelo_preso()
	else:
		cabelo_trancado()

func velha() -> void:
	rosto_fino = 0.95
	pernas(FIXO, false)
	vestido(-0.78, 1.04)
	bracos(0.70, 0.86)
	cabeca(true)
	cabelo_preso()
	xale()

func menino() -> void:
	tamanho_da_cabeca = CABECA_DE_CRIANCA
	pernas_curtas()
	tunica(-0.22, 0.95)
	cinto(0.06, COURO)
	gola()
	bracos(0.42, 1.0)
	cabeca(false, 1.25)
	cabelo_curto(1.35)

func menina() -> void:
	tamanho_da_cabeca = CABECA_DE_CRIANCA
	rosto_fino = 0.98
	pernas_curtas(true)
	vestido(-0.52, 0.95)
	cinto(0.10, LINHO)
	bracos(0.42, 0.95)
	cabeca(false, 1.25)
	cabelo_de_menina()

# --- Peças -----------------------------------------------------------------------------------------

func tom(cor: String, sombra := 1.0) -> Color:
	return Color(cor).srgb_to_linear() * Color(sombra, sombra, sombra)

static func cinza(v: float) -> Color:
	return Color(v, v, v)

# Peso das pernas na barra: cada lado acompanha a perna dele.
func de_saia(perna: float, raio: float) -> Callable:
	return func(p: Vector3) -> Dictionary:
		var lado := clampf(p.x / raio, -1.0, 1.0)
		return {"Hips": 1.0 - perna, "UpperLeg.L": perna * (0.5 + 0.5 * lado), "UpperLeg.R": perna * (0.5 - 0.5 * lado)}

# Mais embaixo a barra segue também a canela, pra não atravessar o joelho no passo largo.
func de_barra(perna: float, canela: float, raio: float) -> Callable:
	return func(p: Vector3) -> Dictionary:
		var lado := clampf(p.x / raio, -1.0, 1.0)
		var e := 0.5 + 0.5 * lado
		return {"UpperLeg.L": perna * e, "UpperLeg.R": perna * (1.0 - e), "LowerLeg.L": canela * e, "LowerLeg.R": canela * (1.0 - e)}

func tunica(barra: float, largura: float) -> void:
	var a := largura
	var aneis := [
		anel(0.628, 0.062, 0.066, 0.060, {"Torso": 0.6, "Neck": 0.4}, cinza(0.72), 1),
		anel(0.604, 0.052, 0.118, 0.078, {"Torso": 1.0}, cinza(0.95), 0),
		anel(0.566, 0.042, 0.168 * a, 0.092, {"Torso": 1.0}, cinza(1.0), 2),
		anel(0.470, 0.030, 0.172 * a, 0.116, {"Torso": 1.0}, cinza(1.0), 0 if longe else 1),
		anel(0.340, 0.024, 0.164 * a, 0.118, {"Torso": 0.75, "Abdomen": 0.25}, cinza(0.97), 0),
		anel(0.200, 0.020, 0.150 * a, 0.110, {"Torso": 0.3, "Abdomen": 0.7}, cinza(0.9), 0),
		anel(0.095, 0.016, 0.146 * a, 0.108, {"Abdomen": 0.8, "Hips": 0.2}, cinza(0.72), 2),
		anel(0.040, 0.014, 0.156 * a, 0.118, {"Abdomen": 0.4, "Hips": 0.6}, cinza(0.8), 0),
		anel(-0.090, 0.012, 0.190 * a, 0.146, de_saia(0.25, 0.18), cinza(0.95), 1),
		anel(barra + 0.03, 0.004, 0.204 * a, 0.166, de_saia(0.85, 0.2), cinza(1.0), 0, 0.05),
		anel(barra, 0.004, 0.208 * a, 0.170, de_saia(0.9, 0.2), cinza(0.7), 2, 0.06),
		anel(barra + 0.012, 0.004, 0.19 * a, 0.152, de_saia(0.9, 0.2), cinza(0.3), 1, 0.06),
		# Fecha por dentro: sentado ou caído, não dá pra ver através do pano.
		anel(barra + 0.09, 0.004, 0.02, 0.02, {"Hips": 1.0}, cinza(0.2), 1),
	]
	tubo(aneis.slice(0, -2) if longe else aneis, 14, CAMISA)

# Com avental, a frente da saia é outra peça, um pouco mais pra fora, e o vestido só continua por trás dela.
func vestido(barra: float, largura: float, avental := false) -> void:
	var a := largura
	var meio := lerpf(-0.10, barra, 0.5)
	var corpete := [
		anel(0.622, 0.062, 0.064, 0.058, {"Torso": 0.6, "Neck": 0.4}, cinza(0.7), 1),
		anel(0.600, 0.052, 0.104, 0.072, {"Torso": 1.0}, cinza(0.95), 0),
		anel(0.560, 0.042, 0.146 * a, 0.088, {"Torso": 1.0}, cinza(1.0), 2),
		anel(0.440, 0.018, 0.150 * a, 0.122, {"Torso": 1.0}, cinza(1.0), 0 if longe else 1),
		anel(0.330, 0.022, 0.136 * a, 0.108, {"Torso": 0.75, "Abdomen": 0.25}, cinza(0.88), 0),
		anel(0.190, 0.022, 0.120 * a, 0.094, {"Torso": 0.3, "Abdomen": 0.7}, cinza(0.8), 2)]
	var saia := [
		[0.190, 0.022, 0.120, 0.094, {"Torso": 0.3, "Abdomen": 0.7}, 0.8, 2, 0.0],
		[0.080, 0.020, 0.140, 0.112, {"Abdomen": 0.8, "Hips": 0.2}, 0.92, 1, 0.0],
		[-0.060, 0.020, 0.178, 0.146, de_saia(0.15, 0.18), 1.0, 1, 0.02],
		[meio, 0.012, 0.214, 0.182, de_saia(0.78, 0.21), 1.0, 1, 0.05],
		[barra + 0.10, 0.010, 0.242, 0.210, de_barra(0.6, 0.4, 0.25), 0.95, 2 if avental else 0, 0.07],
		[barra, 0.010, 0.254, 0.222, de_barra(0.5, 0.5, 0.25), 0.62, 2, 0.08],
		[barra + 0.015, 0.010, 0.232, 0.2, de_barra(0.5, 0.5, 0.25), 0.55, 1, 0.08],
		# O fundo é pano, não um buraco: sentada no chão, é ele que aparece entre os joelhos.
		[barra + 0.07, 0.0, 0.001, 0.001, de_barra(0.5, 0.5, 0.25), 0.62, 1, 0.0]]
	if barriga > 0.0:
		# Mais anéis onde a barriga cresce, pra ela sair redonda.
		saia.insert(3, [-0.180, 0.018, 0.190, 0.157, de_saia(0.35, 0.19), 0.94, 1, 0.03])
		saia.insert(1, [0.135, 0.021, 0.128, 0.101, {"Torso": 0.1, "Abdomen": 0.9}, 0.96, 0, 0.0])
	var fazer := func(lista: Array, tinta: Color, sobra: float) -> Array:
		return lista.map(func(r): return anel(r[0], r[1], r[2] * a + sobra, r[3] + sobra, r[4], tinta * cinza(r[5]), r[6], r[7]))
	const N := 18
	if longe:
		saia = saia.slice(0, -2)
	if not avental:
		tubo(corpete + fazer.call(saia.slice(1), Color.WHITE, 0.0), N, CAMISA)
		return
	var coluna := TAU / N
	tubo(corpete, N, CAMISA)
	tubo(fazer.call(saia, Color.WHITE, 0.0), N - 3, CAMISA, Vector2(2 * coluna, TAU - 2 * coluna))
	tubo(fazer.call(saia.slice(-2 if longe else -4), Color.WHITE, 0.0), 7, CAMISA, Vector2(-3 * coluna, 3 * coluna))
	var linho := saia.slice(0, -1 if longe else -3)
	linho[-1] = linho[-1].duplicate()
	linho[-1][5] = 0.72
	tubo(fazer.call(linho, Color(LINHO).srgb_to_linear(), 0.009), 7, FIXO, Vector2(-3 * coluna, 3 * coluna))

# A tira do avental dá a volta na cintura; na gravidez ela sobe pra cima da barriga.
func tira(estagio: int) -> void:
	var cor := tom(LINHO, 0.86)
	if estagio < 2:
		faixa(0.208, 0.168, 0.130, 0.105, 0.022, cor, {"Torso": 0.3, "Abdomen": 0.7}, 1)
	else:
		faixa(0.268, 0.232, 0.141, 0.115, 0.022, cor, {"Torso": 0.5, "Abdomen": 0.5}, 1)

func cinto(altura: float, cor: String) -> void:
	var c := Color(cor).srgb_to_linear()
	faixa(altura + 0.024, altura - 0.024, 0.158, 0.120, 0.015, c, {"Abdomen": 0.65, "Hips": 0.35}, 1)
	if cor == COURO:
		disco(Vector3(0, 0.015 - 0.128, altura), Vector3(0.024, 0, 0), Vector3(0, 0, 0.022), 4, FIXO, tom(METAL), {"Abdomen": 0.65, "Hips": 0.35}, 0)

func faixa(cima: float, baixo: float, rx: float, ry: float, y: float, cor: Color, peso, nivel: int) -> void:
	if longe:
		tubo([anel(cima, y, rx, ry, peso, cor, 2), anel(baixo, y, rx + 0.004, ry + 0.004, peso, cor * cinza(0.85), 2)], 12, FIXO)
		return
	tubo([anel(cima + 0.004, y, rx - 0.012, ry - 0.012, peso, cor * cinza(0.5), nivel), anel(cima, y, rx, ry, peso, cor, 0),
		anel(baixo, y, rx + 0.004, ry + 0.004, peso, cor * cinza(0.85), nivel), anel(baixo - 0.004, y, rx - 0.012, ry - 0.012, peso, cor * cinza(0.4), 0)], 16, FIXO, Vector2.ZERO, nivel)

func gola() -> void:
	if longe:
		return
	# O corte em V da túnica: linho aparecendo no peito.
	var f := tom(LINHO, 0.8)
	var i := pontos.size()
	for p in [Vector3(-0.036, -0.010, 0.624), Vector3(0.036, -0.010, 0.624), Vector3(0, -0.076, 0.515)]:
		vertice(p + Vector3(0, -0.006, 0), Vector3(0, -0.85, 0.5).normalized(), f, FIXO, {"Torso": 1.0})
	triangulo(0, i, i + 1, i + 2, Vector3(0, -1, 0))

func xale() -> void:
	var peso := func(p: Vector3) -> Dictionary:
		var braco := clampf((absf(p.x) - 0.12) / 0.16, 0.0, 0.55)
		return {"Torso": 1.0 - braco, ("UpperArm.L" if p.x > 0 else "UpperArm.R"): braco}
	# Duas pontas: na frente, onde amarra, e nas costas.
	var aneis := []
	for r in [[0.655, 0.066, 0.072, 0.072, 0.7, 1, 0.0], [0.632, 0.056, 0.140, 0.098, 1.0, 1, 0.0], [0.594, 0.046, 0.206, 0.118, 1.0, 2, 0.0],
			[0.510, 0.034, 0.240, 0.146, 0.95, 1, 0.02], [0.450, 0.032, 0.246, 0.152, 0.75, 2, 0.05], [0.460, 0.032, 0.215, 0.130, 0.35, 0, 0.05]]:
		aneis.append(anel(r[0], r[1], r[2], r[3], peso, cinza(r[4] * 1.5), r[5], r[6], r[6]))
	tubo(aneis, 16, CALCA)
	disco(Vector3(0, -0.112, 0.47), Vector3(0.022, 0, 0), Vector3(0, 0.004, 0.024), 6, CALCA, cinza(1.1), {"Torso": 1.0}, 0)

func pernas(parte: int, calca: bool) -> void:
	if longe and not calca:
		return
	for lado in [1.0, -1.0]:
		var s := ".L" if lado > 0 else ".R"
		var x: float = 0.108 * lado
		var coxa := "UpperLeg" + s
		var canela := "LowerLeg" + s
		var cor := cinza(1.0) if calca else tom(LINHO, 0.75)
		if calca:
			tubo([
				anel(-0.12, 0.012, 0.058, 0.076, {"Hips": 0.4, coxa: 0.6}, cor * cinza(0.6), 1, 0, 0, x * 0.82),
				anel(-0.25, -0.004, 0.073, 0.084, {coxa: 1.0}, cor * cinza(0.85), 2, 0, 0, x * 0.94),
				anel(-0.38, -0.022, 0.070, 0.078, {coxa: 0.75, canela: 0.25}, cor, 0, 0, 0, x * 1.05),
				anel(-0.46, -0.024, 0.066, 0.074, {coxa: 0.25, canela: 0.75}, cor, 1, 0, 0, x * 1.06),
				anel(-0.575, -0.006, 0.064, 0.072, {canela: 1.0}, cor * cinza(0.9), 1, 0, 0, x * 1.07),
				anel(-0.635, 0.002, 0.050, 0.056, {canela: 1.0}, cor * cinza(0.5), 2, 0, 0, x * 1.07),
			], 8, parte)
		else:
			# Só o que aparece debaixo do vestido: meia de linho.
			tubo([anel(-0.52, -0.016, 0.050, 0.056, {canela: 1.0}, cor * cinza(0.5), 1, 0, 0, x * 1.06),
				anel(-0.80, 0.026, 0.040, 0.044, {canela: 1.0}, cor * cinza(0.8), 1, 0, 0, x * 1.07)], 8, FIXO)
		sapato(lado, -0.60 if calca else -0.79)

func pernas_curtas(menina := false) -> void:
	for lado in [1.0, -1.0]:
		var s := ".L" if lado > 0 else ".R"
		var x: float = 0.108 * lado
		var coxa := "UpperLeg" + s
		var canela := "LowerLeg" + s
		if not menina:
			tubo([
				anel(-0.10, 0.012, 0.060, 0.076, {"Hips": 0.5, coxa: 0.5}, cinza(0.6), 1, 0, 0, x * 0.82),
				anel(-0.25, -0.004, 0.078, 0.088, {coxa: 1.0}, cinza(0.9), 1, 0, 0, x * 0.96),
				anel(-0.41, -0.024, 0.084, 0.092, {coxa: 0.6, canela: 0.4}, cinza(1.0), 2, 0, 0, x * 1.05),
				anel(-0.50, -0.020, 0.080, 0.088, {coxa: 0.15, canela: 0.85}, cinza(0.75), 2, 0, 0, x * 1.06),
				anel(-0.49, -0.020, 0.062, 0.068, {coxa: 0.15, canela: 0.85}, cinza(0.35), 0, 0, 0, x * 1.06),
			], 12, CALCA)
		tubo([anel(-0.40, -0.028, 0.060, 0.064, {coxa: 0.4, canela: 0.6}, cinza(0.75), 1, 0, 0, x * 1.06),
			anel(-0.58, -0.004, 0.058, 0.064, {canela: 1.0}, cinza(1.0), 1, 0, 0, x * 1.07),
			anel(-0.80, 0.028, 0.042, 0.046, {canela: 1.0}, cinza(0.85), 1, 0, 0, x * 1.07)], 8, PELE)
		sapato(lado, -0.79)

# Bota de couro, do cano à sola. O cano segue a canela e o pé segue o osso dele.
func sapato(lado: float, cano: float) -> void:
	var s := ".L" if lado > 0 else ".R"
	var canela := "LowerLeg" + s
	var pe := "Foot" + s
	var x := 0.117 * lado
	var c := tom(COURO)
	var alto := cano < -0.7
	var r := 0.052 if alto else 0.072
	var aneis := [anel(cano - 0.004, lerpf(-0.004, 0.026, float(alto)), r - 0.016, r * 1.08 - 0.016, {canela: 1.0}, c * cinza(0.4), 0, 0, 0, x),
		anel(cano, lerpf(-0.004, 0.026, float(alto)), r, r * 1.08, {canela: 1.0}, c * cinza(1.15), 1, 0, 0, x)]
	if not alto:
		aneis.append(anel(cano - 0.035, 0.004, r - 0.004, r * 1.04, {canela: 1.0}, c * cinza(0.8), 0, 0, 0, x))
		aneis.append(anel(-0.76, 0.024, 0.050, 0.056, {canela: 1.0}, c, 0, 0, 0, x))
	aneis.append(anel(-0.85, 0.034, 0.047, 0.056, {canela: 0.5, pe: 0.5}, c * cinza(0.9), 2, 0, 0, x))
	aneis.append(anel(-0.895, 0.034, 0.045, 0.052, {pe: 1.0}, c * cinza(0.8), 1, 0, 0, x))
	tubo(aneis, 8, FIXO)
	# O pé, do calcanhar à ponta, com a sola reta no chão.
	var corte := []
	for a in [[0.096, 0.020, 0.030, 0], [0.080, 0.042, 0.066, 1], [0.030, 0.049, 0.088, 0], [-0.060, 0.054, 0.070, 2], [-0.155, 0.046, 0.040, 1], [-0.180, 0.020, 0.022, 0]]:
		corte.append([Vector3(x, a[0], -0.934 + a[2] * 0.5), Vector3(a[1], 0, 0), Vector3(0, 0, a[2] * 0.5), {pe: 1.0}, c, a[3], 0.0, 0.0])
	var i := pontos.size()
	tubo(corte, 8, FIXO, Vector2.ZERO, 0, true, 0.55)
	for k in range(i, pontos.size()):
		if pontos[k].z < -0.92:
			cores[k] = tom(COURO_ESCURO, 0.7)

# manga: até onde vai o pano; daí em diante, pele. grossura: 1 = homem adulto.
func bracos(manga: float, grossura: float) -> void:
	for lado in [1.0, -1.0]:
		var s := ".L" if lado > 0 else ".R"
		var braco := "UpperArm" + s
		var ante := "LowerArm" + s
		var palma := "Palm" + s
		var g := grossura
		var aneis := [
			ao_lado(lado, 0.085, 0.530, 0.062, 0.060, {"Torso": 1.0}, cinza(0.6), 1),
			ao_lado(lado, 0.150, 0.532, 0.064 * lerpf(1.0, g, 0.5), 0.060, {"Torso": 0.55, braco: 0.45}, cinza(0.95), 0),
			ao_lado(lado, 0.205, 0.534, 0.064 * g, 0.062 * g, {"Torso": 0.12, braco: 0.88}, cinza(1.0), 2),
			ao_lado(lado, 0.320, 0.526, 0.060 * g, 0.060 * g, {braco: 1.0}, cinza(0.97), 0)]
		if manga > 0.5:
			aneis.append_array([
				ao_lado(lado, 0.425, 0.518, 0.056 * g, 0.057 * g, {braco: 0.8, ante: 0.2}, cinza(0.9), 0),
				ao_lado(lado, 0.490, 0.517, 0.056 * g, 0.056 * g, {braco: 0.2, ante: 0.8}, cinza(0.9), 1),
				ao_lado(lado, manga - 0.03, 0.525, 0.058 * g, 0.058 * g, {ante: 1.0}, cinza(1.0), 0)])
		var aba := {braco: 1.0} if manga < 0.5 else {ante: 1.0}
		aneis.append_array([ao_lado(lado, manga, 0.52, 0.064 * g, 0.064 * g, aba, cinza(0.72), 2),
			ao_lado(lado, manga - 0.008, 0.52, 0.046 * g, 0.046 * g, aba, cinza(0.35), 0)])
		tubo(aneis, 8, CAMISA)
		# Antebraço e mão, com os dedos um pouco dobrados. A mão inteira segue a palma.
		var m := lerpf(1.0, g, 0.7)
		var pele := []
		if manga < 0.5:
			pele.append_array([ao_lado(lado, 0.39, 0.519, 0.044 * g, 0.045 * g, {braco: 0.9, ante: 0.1}, cinza(0.6), 1),
				ao_lado(lado, 0.464, 0.517, 0.045 * g, 0.045 * g, {braco: 0.5, ante: 0.5}, cinza(0.95), 0),
				ao_lado(lado, 0.54, 0.520, 0.046 * g, 0.046 * g, {ante: 1.0}, cinza(1.0), 2)])
		else:
			pele.append(ao_lado(lado, manga - 0.03, 0.526, 0.034 * g, 0.034 * g, {ante: 1.0}, cinza(0.6), 1))
		pele.append_array([ao_lado(lado, 0.745, 0.531, 0.033 * m, 0.028 * m, {ante: 0.5, palma: 0.5}, cinza(0.95), 1),
			ao_lado(lado, 0.795, 0.530, 0.047 * m, 0.026 * m, {palma: 1.0}, cinza(1.0), 0),
			ao_lado(lado, 0.860, 0.524, 0.052 * m, 0.026 * m, {palma: 1.0}, cinza(1.0), 2),
			ao_lado(lado, 0.925, 0.508, 0.046 * m, 0.022 * m, {palma: 1.0}, cinza(0.94), 0),
			ao_lado(lado, 0.975, 0.482, 0.034 * m, 0.018 * m, {palma: 1.0}, cinza(0.88), 1),
			ao_lado(lado, 0.990, 0.466, 0.012 * m, 0.008 * m, {palma: 1.0}, cinza(0.85), 0)])
		tubo(pele, 8, PELE, Vector2.ZERO, 0, true)
		if longe:
			continue
		var dedo := []
		for d in [[Vector3(0.785, 0.030, 0.526), 0.018, 0], [Vector3(0.830, -0.012, 0.518), 0.018, 0], [Vector3(0.875, -0.040, 0.505), 0.014, 0], [Vector3(0.892, -0.048, 0.498), 0.004, 0]]:
			dedo.append([Vector3(d[0].x * lado, d[0].y, d[0].z), Vector3(0.7 * lado, 0.7, 0) * d[1] * m, Vector3(0, 0, 1) * d[1] * m, {palma: 1.0}, cinza(0.95), d[2], 0.0, 0.0])
		tubo(dedo, 6, PELE, Vector2.ZERO, 0, true)

func ao_lado(lado: float, x: float, z: float, ry: float, rz: float, peso, cor: Color, nivel: int) -> Array:
	return [Vector3(x * lado, lerpf(0.039, 0.06, clampf((x - 0.18) / 0.28, 0.0, 1.0)), z), Vector3(0, ry, 0), Vector3(0, 0, rz), peso, cor, nivel, 0.0, 0.0]

# --- Cabeça ----------------------------------------------------------------------------------------

func medida(z: float) -> Array:
	for i in CABECA.size() - 1:
		if z <= CABECA[i + 1][0]:
			var t := clampf(inverse_lerp(CABECA[i][0], CABECA[i + 1][0], z), 0.0, 1.0)
			var saida := []
			for j in 4:
				saida.append(lerpf(CABECA[i][j], CABECA[i + 1][j], t))
			# O queixo da mulher é mais fino.
			saida[2] *= lerpf(rosto_fino * rosto_fino, 1.0, smoothstep(0.72, 0.86, z))
			return saida
	return CABECA[-1]

# Ponto da pele do rosto. angulo 0 = nariz, positivo pra esquerda dele (+x), PI = nuca.
func no_rosto(angulo: float, z: float, folga := 0.0) -> Vector3:
	var m := medida(z)
	return Vector3(sin(angulo) * (m[2] + folga), m[1] - cos(angulo) * (m[3] + folga), z)

func na_frente(x: float, z: float, folga := 0.0) -> Vector3:
	var m := medida(z)
	return Vector3(x, m[1] - (m[3] + folga) * sqrt(maxf(0.0, 1.0 - pow(x / (m[2] + folga), 2))), z)

func cabeca(idade := false, olhos := 1.0, careca := false) -> void:
	var so := {"Head": 1.0}
	tubo([anel(0.735, 0.060, 0.060, 0.062, {"Head": 0.8, "Neck": 0.2}, cinza(0.55), 1), anel(0.665, 0.064, 0.054, 0.056, {"Neck": 0.8, "Torso": 0.2}, cinza(0.7), 0),
		anel(0.590, 0.058, 0.064, 0.060, {"Torso": 1.0}, cinza(0.85), 1)], 10, PELE)
	var aneis := []
	# Debaixo do cabelo, a cabeça acaba na testa; só o careca tem o alto.
	for i in (CABECA.size() - 1 if careca else 8):
		var z: float = CABECA[i][0]
		var m := medida(z)
		var claro := 0.72 if i < 2 else 0.93 if i == 2 else 1.0
		aneis.append(anel(z, m[1], m[2], m[3], so, cinza(claro), [1, 0, 1, 0, 2, 0, 1, 2, 2, 1][i]))
	tubo(aneis, 12, PELE, Vector2.ZERO, 0, true)
	# Nariz.
	var ponta := 0.042 if olhos == 1.0 else 0.026
	if idade:
		ponta = 0.050
	var i := pontos.size()
	var topo := na_frente(0, 0.858)
	var base := na_frente(0, 0.792)
	for p in [topo, base + Vector3(-0.021, 0.003, 0.006), base + Vector3(0, -ponta, 0.014), base + Vector3(0.021, 0.003, 0.006), base + Vector3(0, 0.002, -0.006)]:
		vertice(p, Vector3((p.x) * 28.0, -1.0, 0.15 if p != base + Vector3(0, 0.002, -0.006) else -1.0).normalized(), cinza(0.72) if p.z < 0.79 else cinza(1.0), PELE, so)
	for t in [[0, 1, 2], [0, 2, 3], [1, 4, 2], [2, 4, 3]]:
		triangulo(0, i + t[0], i + t[1], i + t[2], Vector3(0, -1, -0.2) if t[1] == 4 else Vector3([-1, 1][int(t[2] == 3)], -1, 0))
	# Olhos, boca e, em quem não é velho, sobrancelhas da cor do cabelo.
	liso = true
	for lado in [1.0, -1.0]:
		var z := 0.838
		var x: float = 0.043 * lado
		var de_lado: Vector3 = (na_frente(x + 0.01, z) - na_frente(x - 0.01, z)).normalized()
		disco(na_frente(x, z, 0.0025), de_lado * 0.020 * olhos, Vector3(0, 0, 0.0100 * olhos), 8, FIXO, tom("efe8dc"), so, 0)
		disco(na_frente(x * 0.96, z - 0.0005, 0.0045), de_lado * 0.0105 * olhos, Vector3(0, 0, 0.0115 * olhos), 6, FIXO, tom("2a1c14"), so, 1)
		# Orelha.
		var o := no_rosto(lado * 1.62, 0.838)
		tubo([[o + Vector3(-0.012 * lado, 0, 0), Vector3(0, 0.016, 0), Vector3(0, 0, 0.026), so, cinza(0.7), 0, 0.0, 0.0],
			[o + Vector3(0.014 * lado, 0.010, 0.004), Vector3(0, 0.020, 0), Vector3(0, 0, 0.032), so, cinza(0.95), 0, 0.0, 0.0],
			[o + Vector3(0.018 * lado, 0.008, 0.002), Vector3(0, 0.008, 0), Vector3(0, 0, 0.014), so, cinza(0.75), 0, 0.0, 0.0]], 6, PELE, Vector2.ZERO, 0, true)
	var labio := na_frente(0, 0.757, 0.002)
	disco(labio, Vector3(0.027, 0, 0), Vector3(0, 0, 0.0055), 6, PELE, Color(0.62, 0.36, 0.33), so, 0)
	liso = false
	if not idade:
		sobrancelhas(1.0)

func sobrancelhas(grossura: float) -> void:
	for lado in [1.0, -1.0]:
		var i := pontos.size()
		for p in [[0.018, 0.866, 1.0], [0.044, 0.876, 1.0], [0.070, 0.866, 0.4]]:
			for k in [1.0, -1.0]:
				vertice(na_frente(p[0] * lado, p[1] + k * 0.0055 * p[2] * grossura, 0.004 + 0.004 * (grossura - 1.0)), Vector3(0.3 * lado, -1, 0.2).normalized(), cinza(0.85), CABELO, {"Head": 1.0})
		for k in 2:
			var a := i + 2 * k
			triangulo(0, a, a + 1, a + 2, Vector3(0, -1, 0))
			triangulo(0, a + 2, a + 1, a + 3, Vector3(0, -1, 0))

# Casca de cabelo colada na cabeça: cada coluna desce do alto até a linha `beira(angulo)`.
func casca(beira: Callable, folga: float, linhas := 5, alto := 0.998, tinta := cinza(1.0), colunas := 14) -> void:
	var aneis := []
	for k in linhas + 1:
		var t := float(k) / linhas
		var fila := []
		for i in colunas:
			var angulo := TAU * i / colunas
			var z := lerpf(alto, beira.call(angulo), minf(1.0, t * 1.08))
			# Mechas: a sobra de volume muda de coluna em coluna e some na beira, que encosta na pele.
			var f := folga * (1.0 + 0.22 * sin(angulo * 5.0 + t * 2.0)) * (1.0 if k < linhas else -0.15)
			if t == 0.0:
				fila.append(Vector3(0, 0.062, 1.0 + folga))
			else:
				var p := no_rosto(angulo, z, f)
				p.z += f * clampf((z - 0.90) * 9.0, 0.0, 1.0)
				fila.append(p)
		var claro := lerpf(1.12, 0.8, t)
		aneis.append({pontos = fila, peso = {"Head": 1.0}, cor = tinta * cinza(claro), nivel = [2, 0 if longe else 1, 2, 0, 1, 2][k] if linhas == 5 else (2 if k in [0, linhas] else 0)})
	tubo(aneis, colunas, CABELO)

static func beira(frente: float, lado: float, nuca: float) -> Callable:
	return func(angulo: float) -> float:
		var a := absf(wrapf(angulo, -PI, PI))
		if a < 0.95:
			return frente
		if a < 1.45:
			return lerpf(frente, lado, (a - 0.95) / 0.5)
		return lerpf(lado, nuca, smoothstep(1.45, 2.4, a))

func cabelo_curto(volume := 1.0) -> void:
	casca(beira(0.912, 0.842, 0.752), 0.017 * volume)

# Careca no alto, cabelo só em volta, de orelha a orelha por trás.
func coroa() -> void:
	var aneis := []
	for r in [[0.905, 0.000, 0.8, 1], [0.890, 0.016, 1.05, 0], [0.835, 0.024, 1.1, 2], [0.775, 0.020, 0.95, 0], [0.735, -0.002, 0.6, 1]]:
		var fila := []
		for i in 11:
			var angulo := lerpf(1.35, TAU - 1.35, i / 10.0)
			fila.append(no_rosto(angulo, r[0] + (0.02 if i in [0, 10] and r[0] < 0.8 else 0.0), r[1] * (1.0 + 0.2 * sin(angulo * 7.0))))
		aneis.append({pontos = fila, peso = {"Head": 1.0}, cor = cinza(r[2]), nivel = r[3]})
	tubo(aneis, 11, CABELO, Vector2(1.35, TAU - 1.35))

# Barba da costeleta ao queixo, descendo até `ponta`.
func barba(ponta: float, _largura: float) -> void:
	var aneis := []
	var comprida := ponta < 0.6
	for r in [[0.0, -0.002, 0.9, 1], [0.25, 0.013, 1.05, 0], [0.6, 0.017, 1.0, 2], [1.0, 0.012, 0.85, 1]]:
		var fila := []
		for i in 11:
			var angulo := lerpf(-1.5, 1.5, i / 10.0)
			var a := absf(angulo)
			# Em cima, a linha passa por baixo da boca e sobe até a costeleta.
			var cima := lerpf(0.744, 0.850, smoothstep(0.35, 1.45, a))
			var z := lerpf(cima, 0.704 + 0.05 * smoothstep(0.7, 1.5, a), r[0])
			fila.append(no_rosto(angulo, z, r[1] * (1.0 + 0.15 * sin(angulo * 9.0))))
		aneis.append({pontos = fila, peso = {"Head": 1.0}, cor = cinza(r[2]), nivel = r[3]})
	# Do queixo pra baixo ela fecha em ponta.
	for t in ([0.5, 1.0] if comprida else [1.0]):
		var fila := []
		var z := lerpf(0.704, ponta, t)
		for i in 11:
			var angulo := lerpf(-1.5, 1.5, i / 10.0)
			var raio := lerpf(0.060, 0.012, t * t) if comprida else 0.034
			var folga: float = 0.05 * smoothstep(0.7, 1.5, absf(angulo)) * (1.0 - t * 0.5)
			fila.append(Vector3(sin(angulo) * raio * 1.05, -0.040 - cos(angulo) * raio - (0.010 * t if comprida else 0.0), z + folga))
		aneis.append({pontos = fila, peso = {"Head": 1.0}, cor = cinza(0.9 if t < 1.0 else 0.75), nivel = 2 if t == 1.0 else 0})
	tubo(aneis, 11, CABELO, Vector2(-1.5, 1.5))
	# Bigode.
	for lado in [1.0, -1.0]:
		var i := pontos.size()
		for p in [[0.002, 0.779, 0.011], [0.030, 0.772, 0.010], [0.056, 0.752, 0.003]]:
			for k in [1.0, -1.0]:
				vertice(na_frente(p[0] * lado, p[1] + k * p[2], 0.010 if k > 0 else 0.013), Vector3(0.3 * lado, -1, 0.3 * k).normalized(), cinza(1.0 if k > 0 else 0.8), CABELO, {"Head": 1.0})
		for k in 2:
			var a := i + 2 * k
			triangulo(0, a, a + 1, a + 2, Vector3(0, -1, 0))
			triangulo(0, a + 2, a + 1, a + 3, Vector3(0, -1, 0))

# Repartido no meio, cobrindo as orelhas, com a trança caindo nas costas.
func cabelo_trancado() -> void:
	casca(beira(0.918, 0.775, 0.700), 0.022)
	var aneis := []
	var alturas := [0.775, 0.745, 0.705, 0.665, 0.625, 0.585, 0.545, 0.505, 0.465, 0.430, 0.395, 0.355]
	for k in alturas.size():
		var z: float = alturas[k]
		var gomo := k % 2 == 1
		var fim := k >= alturas.size() - 2
		var r := 0.012 if k == alturas.size() - 1 else 0.026 if fim else 0.044 if gomo else 0.031
		var segue := clampf((z - 0.50) / 0.25, 0.0, 1.0)
		var atras := lerpf(0.165, 0.180, clampf((0.77 - z) / 0.1, 0.0, 1.0)) if z > 0.6 else lerpf(0.180, 0.172, (0.6 - z) / 0.25)
		aneis.append(anel(z, atras, r * 1.15, r * 0.85, {"Head": segue, "Torso": 1.0 - segue}, cinza(1.08 if gomo else 0.6), 2 if k in [0, 11] else 1 if k in [5] else 0))
	tubo(aneis, 8, CABELO, Vector2.ZERO, 0, true)
	faixa_da_ponta(0.405, 0.176)

func faixa_da_ponta(z: float, y: float) -> void:
	tubo([anel(z + 0.012, y, 0.034, 0.027, {"Torso": 1.0}, tom("9a3b34"), 0), anel(z - 0.012, y, 0.034, 0.027, {"Torso": 1.0}, tom("9a3b34", 0.7), 0)], 8, FIXO)

# Preso num coque atrás.
func cabelo_preso() -> void:
	casca(beira(0.915, 0.800, 0.745), 0.020)
	var aneis := []
	for r in [[0.150, 0.030, 0.6, 1], [0.178, 0.056, 0.95, 0], [0.212, 0.060, 1.1, 2], [0.240, 0.044, 1.0, 0], [0.256, 0.014, 0.8, 1]]:
		aneis.append([Vector3(0, r[0], 0.862 + (r[0] - 0.15) * 0.25), Vector3(r[1] * 1.1, 0, 0), Vector3(0, 0, r[1]), {"Head": 1.0}, cinza(r[2]), r[3], 0.05, 0.0])
	tubo(aneis, 10, CABELO, Vector2.ZERO, 0, true)

# Duas marias-chiquinhas.
func cabelo_de_menina() -> void:
	casca(beira(0.905, 0.800, 0.745), 0.021)
	for lado in [1.0, -1.0]:
		var aneis := []
		for r in [[0.105, 0.075, 0.862, 0.018, 0.6, 1], [0.142, 0.085, 0.866, 0.034, 1.0, 0], [0.172, 0.092, 0.832, 0.043, 1.1, 2], [0.182, 0.094, 0.776, 0.038, 1.0, 0], [0.176, 0.092, 0.716, 0.010, 0.75, 1]]:
			var deitado: bool = r[2] > 0.85
			aneis.append([Vector3(r[0] * lado, r[1], r[2]), Vector3(0, r[3], 0), (Vector3(0.35 * lado, 0, 0.93) if deitado else Vector3(-0.95 * lado, 0, 0.25)) * r[3], {"Head": 1.0}, cinza(r[4]), r[5], 0.0, 0.0])
		tubo(aneis, 8, CABELO, Vector2.ZERO, 0, true)

# --- Costura ---------------------------------------------------------------------------------------

# Anel deitado. dobras: ondulação do pano. bico: quanto a frente e as costas descem (xale).
func anel(z: float, y: float, rx: float, ry: float, peso, cor: Color, nivel: int, dobras := 0.0, bico := 0.0, x := 0.0) -> Array:
	return [Vector3(x, y, z), Vector3(rx, 0, 0), Vector3(0, ry, 0), peso, cor, nivel, dobras, bico]

func vertice(p: Vector3, normal: Vector3, cor: Color, parte: int, peso: Dictionary) -> void:
	pontos.append(p)
	normais.append(normal)
	cores.append(Color(cor.r, cor.g, cor.b))
	uvs.append(Vector2((parte + 0.5) / PONTOS_DA_PALETA, 0.5))
	trama.append(Vector2.ZERO if parte == PELE or liso else Vector2(p.x - p.y, p.z) * 5.0)
	var lista := peso.keys()
	for j in 4:
		quais.append(ossos[lista[j]] if j < lista.size() else 0)
		pesos.append(peso[lista[j]] if j < lista.size() else 0.0)

# Os índices de cada triângulo saem com a face virada pra `fora`. nivel: até qual desenho ele aparece.
func triangulo(nivel: int, a: int, b: int, c: int, fora: Vector3) -> void:
	var virado := (pontos[c] - pontos[a]).cross(pontos[b] - pontos[a]).dot(fora) < 0.0
	for k in nivel + 1:
		niveis[k].append_array([a, c, b] if virado else [a, b, c])

func disco(centro: Vector3, u: Vector3, w: Vector3, n: int, parte: int, cor: Color, peso: Dictionary, nivel: int) -> void:
	var i := pontos.size()
	var normal := u.cross(w).normalized()
	if normal.y > 0:
		normal = -normal
	for k in n:
		var a := TAU * (k + 0.5) / n
		vertice(centro + u * cos(a) + w * sin(a), normal, cor, parte, peso)
	for k in range(1, n - 1):
		triangulo(nivel, i, i + k, i + k + 1, normal)

# Liga os anéis numa superfície lisa. De longe usa os mesmos vértices, pulando colunas e anéis (nivel do anel).
# arco: pedaço aberto da volta (0 = frente); tudo zero, volta inteira. ate: maior nível em que a peça aparece menos 1.
func tubo(aneis: Array, n: int, parte: int, arco := Vector2.ZERO, _ate := 0, tampar := false, quadrado := 0.0) -> void:
	var inicio := pontos.size()
	var comeco := niveis.map(func(x): return x.size())
	var aberto := arco != Vector2.ZERO
	var centros := PackedVector3Array()
	for r in aneis:
		var centro := Vector3.ZERO
		for i in n:
			var p: Vector3
			var cor: Color
			var peso
			if r is Dictionary:
				p = r.pontos[i]
				cor = r.cor
				peso = r.peso
			else:
				# Ângulo 0 = frente (-y), positivo pra +x.
				var angulo := lerpf(arco.x, arco.y, float(i) / (n - 1)) if aberto else TAU * i / n
				var s := sin(angulo)
				var c := cos(angulo)
				if quadrado > 0.0:
					s = signf(s) * pow(absf(s), 1.0 - quadrado * 0.6)
					c = signf(c) * pow(absf(c), 1.0 - quadrado * 0.6)
				var onda := cos(angulo * 8.0)
				var f: float = 1.0 + r[6] * onda * 0.6
				p = r[0] + (r[1] * s - r[2] * c) * f
				cor = r[4] * cinza(1.0 - 2.2 * r[6] * (0.5 - 0.5 * onda)) if r[6] > 0.0 else r[4]
				if r[7] > 0.0:
					p.z -= 2.6 * r[7] * pow(absf(c), 6.0)
				peso = r[3]
			centro += p / n
			vertice(p, Vector3.ZERO, cor, parte, peso.call(p) if peso is Callable else peso)
		centros.append(centro)
	for nivel in 3:
		var fica := []
		for k in aneis.size():
			var ate: int = aneis[k].nivel if aneis[k] is Dictionary else aneis[k][5]
			# Longe usa os mesmos anéis do meio, com menos colunas: pular mais anéis abria buracos no pescoço e nos ombros.
			if ate >= mini(nivel, 1):
				fica.append(k)
		if fica.size() < 2:
			continue
		var passo: int = [1, 1 if n <= 8 else 2, 3 if n % 3 == 0 and n > 12 else 2][nivel]
		var colunas := []
		for i in range(0, n, passo):
			colunas.append(i)
		if aberto and colunas[-1] != n - 1:
			colunas.append(n - 1)
		var voltas := colunas.size() - 1 if aberto else colunas.size()
		for f in fica.size() - 1:
			for j in voltas:
				var a: int = inicio + fica[f] * n + colunas[j]
				var b: int = inicio + fica[f] * n + colunas[(j + 1) % colunas.size()]
				var d: int = (fica[f + 1] - fica[f]) * n
				ligar(nivel, a, b, b + d, a + d)
		if tampar and not longe:
			for ponta in [fica[0], fica[-1]]:
				for j in range(1, colunas.size() - 1):
					var o: int = inicio + ponta * n
					var v := j if ponta == fica[0] else j + 1
					niveis[nivel].append_array([o + colunas[0], o + colunas[v], o + colunas[2 * j + 1 - v]])
	virar_pra_fora(comeco, inicio, n, centros)

# A ordem dos anéis tanto faz: a peça inteira é virada se o lado de fora ficou pra dentro. As faixas que só fecham a
# peça (um anel bem menor que o outro) não votam.
func virar_pra_fora(comeco: Array, inicio: int, n: int, centros: PackedVector3Array) -> void:
	var soma := 0.0
	var indices: PackedInt32Array = niveis[0]
	var raios := []
	for k in centros.size():
		var raio := 0.0
		for i in n:
			raio += pontos[inicio + k * n + i].distance_to(centros[k]) / n
		raios.append(raio)
	for t in range(comeco[0], indices.size(), 3):
		var a := pontos[indices[t]]
		var r1: float = raios[(indices[t] - inicio) / n]
		var r2: float = raios[(maxi(indices[t + 1], indices[t + 2]) - inicio) / n]
		if minf(r1, r2) < maxf(r1, r2) * 0.5:
			continue
		soma += (pontos[indices[t + 2]] - a).cross(pontos[indices[t + 1]] - a).dot(a - centros[(indices[t] - inicio) / n])
	if soma >= 0.0:
		return
	for nivel in 3:
		for t in range(comeco[nivel], niveis[nivel].size(), 3):
			var troca: int = niveis[nivel][t + 1]
			niveis[nivel][t + 1] = niveis[nivel][t + 2]
			niveis[nivel][t + 2] = troca

func ligar(nivel: int, a: int, b: int, c: int, d: int) -> void:
	# Pula o triângulo sem área (anel que fecha num ponto).
	if pontos[a] != pontos[b]:
		niveis[nivel].append_array([a, d, b])
	if pontos[c] != pontos[d]:
		niveis[nivel].append_array([b, d, c])

func fechar() -> ArrayMesh:
	for i in pontos.size():
		for j in 4:
			if quais[4 * i + j] == ossos["Head"] and pesos[4 * i + j] > 0.0:
				var maior := PESCOCO + (pontos[i] - PESCOCO) * tamanho_da_cabeca - Vector3(0, 0, DESCE)
				pontos[i] = pontos[i].lerp(maior, pesos[4 * i + j])
				break
	if barriga > 0.0:
		for i in pontos.size():
			var p := pontos[i]
			var parte := int(uvs[i].x * PONTOS_DA_PALETA)
			if (parte == CAMISA or parte == FIXO) and absf(p.x) < 0.27 and p.z > -0.5 and p.z < 0.45 and (p.y < 0.06):
				var alto := exp(-pow((p.z - 0.075) / (0.15 if p.z > 0.075 else 0.19), 2))
				var frente := smoothstep(0.06, -0.10, p.y)
				p.y -= barriga * 0.17 * alto * frente
				p.x *= 1.0 + barriga * 0.16 * alto
				pontos[i] = p
	var indices: PackedInt32Array = niveis[0]
	var soma := PackedVector3Array()
	soma.resize(pontos.size())
	for t in range(0, indices.size(), 3):
		var a := pontos[indices[t]]
		var normal := (pontos[indices[t + 2]] - a).cross(pontos[indices[t + 1]] - a)
		for j in 3:
			soma[indices[t + j]] += normal
	for i in soma.size():
		if normais[i] == Vector3.ZERO:
			normais[i] = soma[i].normalized() if soma[i] != Vector3.ZERO else Vector3(0, 0, 1)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pontos
	a[Mesh.ARRAY_NORMAL] = normais
	a[Mesh.ARRAY_COLOR] = cores
	a[Mesh.ARRAY_TEX_UV] = uvs
	a[Mesh.ARRAY_TEX_UV2] = trama
	a[Mesh.ARRAY_BONES] = quais
	a[Mesh.ARRAY_WEIGHTS] = pesos
	a[Mesh.ARRAY_INDEX] = niveis[0]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {ERRO_MEDIO: niveis[1], ERRO_LONGE: niveis[2]})
	return m

# O corpo mais simples, só com os vértices que ele usa, pro lote de longe (multidao.gd).
static func de_longe(bones: Dictionary, tipo: String) -> Array:
	var c = montar(bones, tipo, 0, 0, true)
	var a: Array = c.fechar().surface_get_arrays(0)
	var novo := {}
	var saida := []
	saida.resize(Mesh.ARRAY_MAX)
	for t in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
		saida[t] = PackedVector3Array()
	saida[Mesh.ARRAY_COLOR] = PackedColorArray()
	saida[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
	saida[Mesh.ARRAY_BONES] = PackedFloat32Array()
	saida[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array()
	saida[Mesh.ARRAY_INDEX] = PackedInt32Array()
	for i in c.niveis[2]:
		if not novo.has(i):
			novo[i] = novo.size()
			for t in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
				saida[t].append(a[t][i])
			for j in 4:
				saida[Mesh.ARRAY_BONES].append(a[Mesh.ARRAY_BONES][4 * i + j])
				saida[Mesh.ARRAY_WEIGHTS].append(a[Mesh.ARRAY_WEIGHTS][4 * i + j])
		saida[Mesh.ARRAY_INDEX].append(novo[i])
	return saida
