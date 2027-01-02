extends RefCounted

# O desenho das ruas do começo (Jean, 1 jan): com a semente na mão o jogador escolhe Círculo, Cruz ou Livre, e a praça já
# nasce com as ruas dele. Aqui moram a ficha de cada um, a conta de onde a rua cabe (a mesma pra prévia e pro que nasce), a
# prévia no chão e os três botões. Quem chama é semente.gd; a rua de graça que sobra pra puxar fica em cidade.ruas.
const Praca = preload("res://praca.gd")
const Influencia = preload("res://influencia.gd")
const Escala = preload("res://escala.gd")

# Raio do anel, do meio da praça. Do lado de fora dele ainda cabem casa, armazém e templo com um quarto do lote na área
# inicial (DA_PRACA); a 1 m a mais o templo já não cabe (desenho_das_ruas_test, caso `em_volta`).
const ANEL := 27.0
# Metros de rua que não custam pedra, pra puxar depois de plantar. Só aqui: a dica, a conta e o save leem daqui.
# `ate`: onde as quatro saídas acabam, do meio da praça (0: não tem).
const DESENHOS := {
	circulo = {ate = ANEL, gratis = 0, nome = "RUAS_CIRCULO", dica = "RUAS_CIRCULO_DICA"},
	cruz = {ate = Influencia.DA_PRACA, gratis = 50, nome = "RUAS_CRUZ", dica = "RUAS_CRUZ_DICA"},
	livre = {ate = 0.0, gratis = 100, nome = "RUAS_LIVRE", dica = "RUAS_LIVRE_DICA"},
}
const PADRAO := "circulo"

# Saída ou pedaço de anel menor que isto não nasce.
const MENOR := 4
# A conta anda de metro em metro: 23 por saída, da beira da praça à borda da área, e a volta do anel (múltiplo de 8, pra saída
# cair num ponto e o meio entre duas saídas em outro).
const BRACO := int(Influencia.DA_PRACA - Praca.RAIO_DA_NOVA)
const VOLTA := 8 * int(TAU * ANEL / 8.0 + 0.5)
const MEIA := 0.9 * Escala.ESTRADA
# Um fio mais exigente que construcao.desenhar_faixa (25° na média de 3 m, 40° num passo, chão a 0,8 m): o que passa aqui passa lá.
const CHAO := 0.9
const MEDIA_DE_3 := 3.0 * 0.43
const DEGRAU := 0.75
const DE_LADO := 1.5

var v
# Só os simuladores trocam o que já vem escolhido.
static var ja_vem := PADRAO
var escolhido := ja_vem
# A grade do chão como a ilha veio, e a altura da praça de agora: a borda em volta dela é aplainada ao plantar.
var alturas := PackedFloat32Array()
var centro := Vector2.ZERO
var nivel := 0.0

func _init(vila) -> void:
	v = vila

static func valida(d: Variant) -> bool:
	return d is Dictionary and DESENHOS.has(d.get("desenho")) and d.get("gratis") is float and d.gratis >= 0.0 and d.gratis <= 1000.0 \
		and d.get("comeco") is int and d.comeco >= 0

# --- Onde a rua cabe --------------------------------------------------------------------------------

func altura(x: float, z: float) -> float:
	var r = v.relevo
	var fx: float = (x - r.inicio) / r.passo
	var fz: float = (z - r.inicio) / r.passo
	var c := int(fx)
	var l := int(fz)
	if fx < 0.0 or fz < 0.0 or c >= r.lado - 1 or l >= r.lado - 1:
		return 0.0
	fx -= c
	fz -= l
	var i: int = l * r.lado + c
	# A mesma diagonal dos triângulos (chao.altura_em).
	if fx + fz < 1.0:
		var a := alturas[i]
		return a + fx * (alturas[i + 1] - a) + fz * (alturas[i + r.lado] - a)
	var d := alturas[i + r.lado + 1]
	return d + (1.0 - fx) * (alturas[i + r.lado] - d) + (1.0 - fz) * (alturas[i + 1] - d)

# A altura depois de plantar: plana na praça e, em volta, subindo até o chão de sempre (chao.aplicar).
const PLANO := Praca.RAIO_DA_NOVA + 1.0
const BORDA := 6.0
func plantada(q: Vector2) -> float:
	var y := altura(q.x, q.y)
	var d := q.distance_to(centro)
	return y if d >= PLANO + BORDA else lerpf(nivel, y, smoothstep(PLANO, PLANO + BORDA, d))

func medir_praca(onde: Vector2) -> void:
	if alturas.is_empty():
		alturas = v.paisagem.alturas.get_data().to_float32_array()
	centro = onde
	var soma := altura(onde.x, onde.y)
	for anel in range(1, 6):
		for i in anel * 6:
			var q := onde + Vector2.from_angle(TAU * i / (anel * 6)) * Praca.RAIO_DA_NOVA * anel / 5.0
			soma += altura(q.x, q.y)
	nivel = soma / 91.0

# Uma fila de pontos a 1 m um do outro: 1 em cada pedaço entre dois deles onde a rua cabe. `lados`: a direção de través.
func aceita(pontos: PackedVector2Array, lados: PackedVector2Array) -> PackedByteArray:
	var n := pontos.size()
	var h := PackedFloat32Array()
	var firme := PackedByteArray()
	h.resize(n)
	firme.resize(n)
	for i in n:
		var q := pontos[i]
		var l := lados[i]
		var a := plantada(q - l * DE_LADO)
		var b := plantada(q + l * DE_LADO)
		h[i] = plantada(q)
		var boa := minf(h[i], minf(a, b)) >= CHAO and absf(b - a) <= MEDIA_DE_3
		# Torto de través, mas não a ponto de recusar: confere se não é um degrau bem embaixo dela.
		if boa and absf(b - a) > 0.8:
			boa = absf(plantada(q + l * MEIA) - plantada(q - l * MEIA)) <= 2.0 * MEIA * DEGRAU
		firme[i] = int(boa)
	var passa := PackedByteArray()
	passa.resize(n - 1)
	for i in n - 1:
		passa[i] = int(firme[i] and firme[i + 1] and absf(h[i + 1] - h[i]) <= DEGRAU)
	# Na média de 3 m saem só os metros que sobem demais, como na estrada.
	for i in n - 3:
		if absf(h[i + 3] - h[i]) > MEDIA_DE_3:
			for k in range(i, i + 3):
				if absf(h[k + 1] - h[k]) > MEDIA_DE_3 / 3.0:
					passa[k] = 0
	return passa

# As ruas que nascem com a praça ali: `bracos`, os metros de cada saída, e `anel`, os metros dele que ficam (vazio sem anel).
func tracado(onde: Vector2, giro: float, qual := escolhido) -> Dictionary:
	var ate: int = maxi(0, int(DESENHOS[qual].ate - Praca.RAIO_DA_NOVA))
	var t := {centro = onde, giro = giro, bracos = [0, 0, 0, 0], anel = PackedByteArray()}
	if ate == 0:
		return t
	medir_praca(onde)
	for k in 4:
		var rumo := Vector2.from_angle(TAU * k / 4 - giro)
		var pontos := PackedVector2Array()
		var lados := PackedVector2Array()
		for i in ate + 1:
			pontos.append(onde + rumo * (Praca.RAIO_DA_NOVA + i))
			lados.append(rumo.orthogonal())
		var para := aceita(pontos, lados).find(0)
		var metros := ate if para < 0 else para
		t.bracos[k] = metros if metros >= MENOR else 0
	if qual == "circulo":
		t.anel = anel_que_fica(onde, giro, t.bracos.map(func(m): return m == ate))
	return t

# O anel abre onde a rua não cabe. Só fica o pedaço que alguma saída inteira alcança: nada solto da rede.
func anel_que_fica(onde: Vector2, giro: float, chegam: Array) -> PackedByteArray:
	var pontos := PackedVector2Array()
	var lados := PackedVector2Array()
	# Três metros a mais de cada lado: a média de 3 m dá a volta.
	for i in range(-3, VOLTA + 4):
		var rumo := Vector2.from_angle(TAU * i / VOLTA - giro)
		pontos.append(onde + rumo * ANEL)
		lados.append(rumo)
	var cabe := aceita(pontos, lados).slice(3, 3 + VOLTA)
	for trecho in trechos(cabe):
		var ligado := false
		for k in 4:
			# A saída chega num ponto do pedaço, beirada inclusive.
			ligado = ligado or (chegam[k] and posmod(k * VOLTA / 4 - trecho.x, VOLTA) <= trecho.y)
		if trecho.y < MENOR or not ligado:
			for i in trecho.y:
				cabe[(trecho.x + i) % VOLTA] = 0
	return cabe

# Os pedaços seguidos do anel: [começo, metros]. Inteiro, começa entre duas saídas.
static func trechos(anel: PackedByteArray) -> Array[Vector2i]:
	var lista: Array[Vector2i] = []
	var abre := anel.find(0)
	if abre < 0:
		if not anel.is_empty():
			lista.append(Vector2i(VOLTA / 8, VOLTA))
		return lista
	var i := 1
	while i < VOLTA:
		var metros := 0
		while i + metros < VOLTA and anel[(abre + i + metros) % VOLTA]:
			metros += 1
		if metros > 0:
			lista.append(Vector2i((abre + i) % VOLTA, metros))
		i += metros + 1
	return lista

# Os pontos de cada rua, na ordem em que nascem: primeiro o anel, partido entre as saídas (uma estrada tem no máximo 120 m), e
# depois as saídas, que se ligam nele.
func trilhas(t: Dictionary) -> Array[PackedVector2Array]:
	var lista: Array[PackedVector2Array] = []
	for trecho in trechos(t.anel):
		var pontos := PackedVector2Array()
		for i in trecho.y + 1:
			pontos.append(t.centro + Vector2.from_angle(TAU * (trecho.x + i) / VOLTA - t.giro) * ANEL)
			var no_meio: bool = (trecho.x + i) % (VOLTA / 4) == VOLTA / 8
			if i == trecho.y or (no_meio and i >= MENOR and trecho.y - i >= MENOR):
				lista.append(pontos)
				pontos = PackedVector2Array([pontos[-1]])
	for k in 4:
		if t.bracos[k] > 0:
			var rumo := Vector2.from_angle(TAU * k / 4 - t.giro)
			var pontos := PackedVector2Array([t.centro + rumo * (Praca.RAIO_DA_NOVA - Praca.ENTRA)])
			for i in range(1, t.bracos[k] + 1):
				pontos.append(t.centro + rumo * (Praca.RAIO_DA_NOVA + i))
			lista.append(pontos)
	return lista

# --- Prévia no chão ---------------------------------------------------------------------------------

# Uma malha só com todos os metros que podem existir, no plano da praça: anda e gira com ela. `vale` diz quais aparecem, e só
# muda quando a água ou a ladeira cortam outro pedaço.
const PREVIA := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D alturas : filter_linear, repeat_disable;
uniform sampler2D vale : filter_nearest, repeat_disable;
uniform vec2 inicio_do_mapa;
uniform float tamanho_do_mapa;
uniform vec3 cor : source_color;
uniform vec3 cor_da_linha : source_color;
void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += textureLod(alturas, (p - inicio_do_mapa) / tamanho_do_mapa, 0.0).r + 0.14 - MODEL_MATRIX[3].y;
	// O metro que não vale vira um ponto só.
	if (UV2.x >= 0.0 && texelFetch(vale, ivec2(int(UV2.x + 0.5), 0), 0).r < 0.5) {
		VERTEX = vec3(0.0);
	}
}
void fragment() {
	// UV em metros: x ao longo da rua, y de través. Abaixo de zero em UV2, a linha da área.
	float fiada = abs(fract(UV.x * 1.5) - 0.5) * 2.0;
	float junta = smoothstep(0.80, 0.95, fiada);
	float beira = smoothstep(0.44, 0.52, abs(UV.y));
	bool linha = UV2.x < 0.0;
	ALBEDO = linha ? cor_da_linha : cor * mix(1.0, 0.35, junta * (1.0 - beira)) + vec3(0.30) * beira;
	ALPHA = linha ? 0.75 : mix(0.60, 0.88, beira);
}
"""
var tinta: ShaderMaterial
var vale: ImageTexture
var mostra := PackedByteArray()
var ultimo := []
# Quantas vezes a conta e a imagem foram refeitas (os testes conferem que parado é nenhuma).
var contas := 0
var trocas := 0

# O pedaço da saída por baixo da beira do anel: aparece só se o anel não passa ali.
static func remate(k: int) -> int:
	return 4 * BRACO + VOLTA + k

func montar_previa(material: ShaderMaterial) -> Node3D:
	tinta = material
	mostra.resize(remate(4))
	mostra.fill(0)
	vale = ImageTexture.create_from_image(Image.create_from_data(mostra.size(), 1, false, Image.FORMAT_R8, mostra))
	tinta.set_shader_parameter("vale", vale)
	tinta.set_shader_parameter("cor_da_linha", Color("dcefb8"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var do_anel := int(ANEL - Praca.RAIO_DA_NOVA) - 1
	for k in 4:
		var rumo := Vector2.from_angle(TAU * k / 4)
		for i in BRACO:
			var de := Praca.RAIO_DA_NOVA + i
			if i == do_anel:
				metro(st, rumo * de, rumo * (de + 1.0 - MEIA), rumo.orthogonal(), rumo.orthogonal(), i, i + 1.0 - MEIA, k * BRACO + i)
				metro(st, rumo * (de + 1.0 - MEIA), rumo * (de + 1.0), rumo.orthogonal(), rumo.orthogonal(), i + 1.0 - MEIA, i + 1.0, remate(k))
			else:
				metro(st, rumo * de, rumo * (de + 1.0), rumo.orthogonal(), rumo.orthogonal(), i, i + 1.0, k * BRACO + i)
	for i in VOLTA:
		var a := Vector2.from_angle(TAU * i / VOLTA)
		var b := Vector2.from_angle(TAU * (i + 1) / VOLTA)
		metro(st, a * ANEL, b * ANEL, a, b, i, i + 1.0, 4 * BRACO + i)
	# O pontilhado da área que a praça vai ter.
	for i in 120:
		var a := Vector2.from_angle(TAU * i / 120)
		var b := Vector2.from_angle(TAU * (i + 0.55) / 120)
		metro(st, a * Influencia.DA_PRACA, b * Influencia.DA_PRACA, a, b, 0.0, 0.0, -1, 0.07)
	var faixa := MeshInstance3D.new()
	faixa.name = "Ruas"
	faixa.mesh = st.commit()
	faixa.material_override = tinta
	faixa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# O relevo levanta os vértices no shader, como na praça.
	faixa.custom_aabb = AABB(Vector3(-33, -60, -33), Vector3(66, 160, 66))
	ultimo.clear()
	return faixa

static func metro(st: SurfaceTool, a: Vector2, b: Vector2, lado_a: Vector2, lado_b: Vector2, de: float, ate: float, qual: int, meia := MEIA) -> void:
	for j in 2:
		for c in [[0, j], [1, j], [1, j + 1], [0, j], [1, j + 1], [0, j + 1]]:
			var y: float = (c[1] - 1) * meia
			var q: Vector2 = b + lado_b * y if c[0] else a + lado_a * y
			st.set_uv(Vector2(ate if c[0] else de, y))
			st.set_uv2(Vector2(qual, 0))
			st.add_vertex(Vector3(q.x, 0, q.y))

# Só refaz a conta quando a praça anda, gira ou muda de desenho.
func mirar(onde: Vector2, giro: float) -> void:
	var agora := [onde, giro, escolhido]
	if agora == ultimo:
		return
	ultimo = agora
	contas += 1
	var novo := o_que_mostra(tracado(onde, giro))
	if novo != mostra:
		mostra = novo
		trocas += 1
		vale.update(Image.create_from_data(mostra.size(), 1, false, Image.FORMAT_R8, mostra))

func o_que_mostra(t: Dictionary) -> PackedByteArray:
	var novo := PackedByteArray()
	var do_anel := int(ANEL - Praca.RAIO_DA_NOVA)
	for k in 4:
		for i in BRACO:
			novo.append(255 if i < t.bracos[k] else 0)
	for i in VOLTA:
		novo.append(255 if not t.anel.is_empty() and t.anel[i] else 0)
	for k in 4:
		var i: int = k * VOLTA / 4
		var tem_anel: bool = not t.anel.is_empty() and (t.anel[i] or t.anel[posmod(i - 1, VOLTA)])
		novo.append(255 if t.bracos[k] >= do_anel and not tem_anel else 0)
	return novo

# --- Os três botões ---------------------------------------------------------------------------------

var botoes: HBoxContainer

func montar_botoes() -> HBoxContainer:
	botoes = HBoxContainer.new()
	botoes.name = "DesenhoDasRuas"
	botoes.add_theme_constant_override("separation", 12)
	botoes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grupo := ButtonGroup.new()
	for qual: String in DESENHOS:
		var b := Button.new()
		b.name = qual
		b.text = v.tr(DESENHOS[qual].nome)
		b.tooltip_text = dica(qual)
		b.icon = load("res://modelos/desenho_das_ruas/%s.res" % qual)
		b.expand_icon = true
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = qual == escolhido
		b.theme_type_variation = "AbaCatalogo"
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(140, 52)
		b.pressed.connect(escolher.bind(qual))
		botoes.add_child(b)
	return botoes

func escolher(qual: String) -> void:
	escolhido = qual
	if botoes:
		botoes.get_node(qual).button_pressed = true

func dica(qual: String) -> String:
	var texto: String = v.tr(DESENHOS[qual].dica)
	return texto % DESENHOS[qual].gratis if "%d" in texto else texto
