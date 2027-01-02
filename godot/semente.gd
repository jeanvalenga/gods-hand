extends RefCounted

# Plantar a semente da Árvore dos Desejos (ideia 25, rodada 4). Partida nova começa com ela na mão e o mundo parado:
# enquanto `v.esperando`, avora.gd só chama `passo` daqui, e nada da simulação roda. A região é praca.REGIAO, marcada pela
# auréola verde; a prévia do calçamento anda debaixo da mão, verde onde vale e vermelha, com o motivo, onde não dá.
# Clique curto planta (arrastar puxa o mapa) e a praça nasce ali: avora.fundar. Não há save antes de plantar.
const Praca = preload("res://praca.gd")
const PracaModelo = preload("res://praca_modelo.gd")
const Desejos = preload("res://arvore_desejos.gd")
const Nascer = preload("res://nascer.gd")
const Ruas = preload("res://desenho_das_ruas.gd")
const VERDE := Color("5cf06e")
const VERMELHO := Color("ff3b2c")
# Até aqui o clique ainda é clique; mais que isso, puxa o mapa.
const ARRASTO := 7.0
# As ruas de ladrilho que nascem com a praça (desenho_das_ruas.gd). Só as suítes que medem outra rua desligam, e aí também não
# há rua de graça pra puxar.
static var com_ruas := true
# A roda de quem espera: fora da auréola, do lado contrário ao de frente pra câmera.
const RUMO_DA_RODA := 1.3 + PI
# Em grupos, e o Tutu no meio.
const GRUPOS := [3, 4, 2, 0, 4, 3]
const DA_AUREOLA := 1.9
const VIZINHO := 1.75
const ENTRE_GRUPOS := 3.4
const LUGAR_DO_TUTU := 5.0
# A pose de cochilar é a da cama do recanto, e aqui não tem feno embaixo.
const DESCE_O_TUTU := 0.30
# Longe de árvore e pedra: gente e Tutu.
const LONGE_DE_FONTE := [1.8, 4.2]

var v
var no: Node3D
var previa: Node3D
var tintas: Array[ShaderMaterial] = []
var motivo := ""
var ponto: Variant = null
var apertou: Variant = null
var onde_apertou := Vector2.ZERO
var escondidos: Array[Control] = []
var roda: Array[Vector2] = []
var ruas: Ruas
# O começo da ilha sendo mostrado, logo depois de plantar. Nulo no resto do jogo.
var cena: RefCounted

func _init(cena) -> void:
	v = cena
	ruas = Ruas.new(v)

# --- Regras ----------------------------------------------------------------------------------------

# Por que a praça não pode ser aqui; vazio quando pode. A região inteira é testada antes, então o chão só reprova numa
# ilha com a região malfeita.
static func recusa(onde: Vector2) -> String:
	if not Praca.na_regiao(onde):
		return "SEMENTE_FORA"
	if not Praca.cabe(onde, Praca.RAIO_DA_NOVA, load("res://chao.gd").altura_de_fabrica):
		return "SEMENTE_CHAO"
	return ""

# O lugar de cada um que espera; o último é o do Tutu. Anda pelo arco e pula o que tiver árvore ou pedra.
func montar_roda() -> void:
	var fontes := []
	for n in v.get_children():
		if n is Node3D and n.scene_file_path.get_file().get_basename() in v.FONTES:
			fontes.append(Vector2(n.position.x, n.position.z))
	var regiao: Praca = Praca.redonda(Praca.REGIAO.centro, Praca.REGIAO.raio)
	var raio: float = regiao.raio + DA_AUREOLA
	var ao_longo: float = -(VIZINHO * (GRUPOS.reduce(func(t, n): return t + maxi(n - 1, 0), 0)) + ENTRE_GRUPOS * (GRUPOS.size() - 2) + LUGAR_DO_TUTU) * 0.5
	var tutu := Vector2.ZERO
	roda.clear()
	for k in GRUPOS.size():
		for i in maxi(1, GRUPOS[k]):
			var do_tutu: bool = GRUPOS[k] == 0
			# Um pouco pra frente ou pra trás, sempre do mesmo jeito: gente sentada, não fila.
			var longe: float = raio + (1.2 if do_tutu else [0.0, 0.7, 0.25, 0.9][(i + k) % 4])
			ao_longo += (LUGAR_DO_TUTU - ENTRE_GRUPOS) * 0.5 if do_tutu else 0.0
			var p: Vector2 = regiao.lugar(RUMO_DA_RODA + ao_longo / raio, longe)
			while fontes.any(func(f): return f.distance_to(p) < LONGE_DE_FONTE[int(do_tutu)]):
				ao_longo += 0.5
				p = regiao.lugar(RUMO_DA_RODA + ao_longo / raio, longe)
			if do_tutu:
				tutu = p
				ao_longo += (LUGAR_DO_TUTU - ENTRE_GRUPOS) * 0.5
			else:
				roda.append(p)
			ao_longo += ENTRE_GRUPOS if i >= GRUPOS[k] - 1 else VIZINHO
	roda.append(tutu)

func acomodar_tutu() -> void:
	montar_roda()
	var p := roda[-1]
	var gato: Node3D = v.get_node("Tutu")
	gato.position = Vector3(p.x, load("res://chao.gd").altura_de_fabrica(p.x, p.y), p.y)
	gato.rotation.y = rumo_do_meio(p)

static func rumo_do_meio(p: Vector2) -> float:
	var d := p.direction_to(Praca.REGIAO.centro)
	return atan2(d.x, d.y)

# --- Esperando ---------------------------------------------------------------------------------------

# A partida nova já tem a gente dela: cada um senta no seu lugar e a semente vai pra mão.
func comecar() -> void:
	var r = v.rotinas
	for i in r.moradores.size():
		var m = r.moradores[i]
		var p := roda[i % (roda.size() - 1)]
		var solo = v.solo_em(Vector3(p.x, 0, p.y))
		m.corpo.position = solo if solo != null else Vector3(p.x, v.altura_da_vila, p.y)
		m.corpo.rotation.y = rumo_do_meio(p)
		m.animar("Man_Sitting")
	v.tutu.corpo.position.y -= DESCE_O_TUTU
	v.tutu.animacao.posar("cochilar", true)
	v.tutu.animacao.atualizar(0.01, 0.0, false)
	no = modelo()
	v.add_child(no)
	no.position = Vector3(Praca.REGIAO.centro.x, v.altura_da_vila + 3.0, Praca.REGIAO.centro.y)
	no.set_meta("na_palma", true)
	v.segurado = no
	v.origem = no.position
	no.hide()
	montar_marcas()
	for n in v.get_children():
		if n is Control and n.visible and n.name != "Topo" and n != v.construcao.aviso:
			escondidos.append(n)
	escondidos.append(v.relogio)
	for n in escondidos:
		n.hide()
	var botoes := ruas.montar_botoes()
	v.add_child(botoes)
	# Embaixo do recado.
	v.HUD.canto(botoes, Control.PRESET_CENTER_BOTTOM, Vector2(0, -32))
	botoes.grow_horizontal = Control.GROW_DIRECTION_BOTH
	botoes.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.vista(1)

# A praça e a árvore giram com a câmera enquanto a semente está na mão (Jean, 28 dez) e nascem retas pra ela, com o
# medalhão de frente pra quem planta (Jean, 29 dez). Plantou, o giro fica em cidade.praca e não muda mais.
func giro_da_praca() -> float:
	return wrapf(v.giro, -PI, PI)

# Um passo com o mundo parado: câmera, mão, prévia e o céu do começo. `real` é o tempo de verdade.
func passo(real: float) -> void:
	for evento in v.eventos:
		mouse(evento)
	v.eventos.clear()
	if not v.esperando:
		return
	if v.com_foco and v.ancora == null:
		v.camera_pelo_teclado(real)
	v.ceu.atualizar(0.0)
	v.pintar_ceu()
	mirar(v.terreno())
	v.tutu.animacao.atualizar(real, 0.0, false)
	for m in v.rotinas.moradores:
		v.rotinas.detalhar_animacao(m, real, 0.0, false, true)
		m.postura.atualizar(v, m, real, v.tempo, m.corpo.position.distance_squared_to(v.camera.position))
	no.visible = ponto != null
	v.mao.atualizar(v, ponto, real)
	animar(real)

func mouse(evento: InputEventMouse) -> void:
	if not v.com_foco or not v.esperando:
		return
	v.cursor = evento.position
	v.congelado_ate_mexer = false
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed:
			apertou = v.terreno()
			onde_apertou = evento.position
		else:
			var clicou: bool = apertou != null and v.ancora == null and evento.position.distance_to(onde_apertou) <= ARRASTO
			soltar_clique()
			if clicou:
				clicar(v.terreno())
	else:
		if evento is InputEventMouseMotion and apertou != null and v.ancora == null and evento.position.distance_to(onde_apertou) > ARRASTO:
			v.ancora = apertou
		v.camera_pelo_mouse(evento)
	v.atualizar_camera()

func soltar_clique() -> void:
	apertou = null
	v.ancora = null

func mirar(chao: Variant) -> void:
	ponto = chao
	var q := Vector2(chao.x, chao.z) if chao != null else Vector2.INF
	motivo = recusa(q) if chao != null else ""
	previa.visible = chao != null and chao.y > 0.3
	marcar_previa(q if previa.visible else Vector2.ZERO, Praca.RAIO_DA_NOVA if previa.visible else 0.0)
	if previa.visible:
		previa.position = Vector3(q.x, 0.0, q.y)
		previa.rotation.y = giro_da_praca()
		ruas.mirar(q, giro_da_praca())
		for tinta in tintas:
			tinta.set_shader_parameter("cor", VERMELHO if motivo else VERDE)
	v.construcao.aviso.text = v.tr(motivo if motivo else "SEMENTE_PLANTE")
	v.construcao.aviso.show()

func clicar(chao: Variant) -> void:
	if chao == null:
		return
	mirar(chao)
	if motivo:
		v.som.tocar("cancelar")
		return
	# Moveu e clicou no mesmo passo: a semente cai de onde a mão está agora (GPTÉCO, 27 dez).
	v.mao.ponto = Vector3.INF
	v.mao.atualizar(v, ponto, 0.0)
	animar(0.0)
	plantar(Vector2(chao.x, chao.z), true)

# --- Plantar -----------------------------------------------------------------------------------------

# A vila inteira nasce aqui, de uma vez, e já é gravada. Com `cena` (o clique do jogador), o começo da ilha é mostrado por
# cima disso (nascer.gd) e só depois o mundo anda.
func plantar(onde: Vector2, com_cena := false) -> void:
	guardar_marcas()
	v.segurado = null
	v.eventos.clear()
	v.historico.clear()
	v.construcao.aviso.text = ""
	v.construcao.aviso.hide()
	var giro := giro_da_praca() if no else Praca.GIRO
	# Antes de aplainar, pela mesma conta da prévia: nasce o que ela mostrava.
	var tracado := ruas.tracado(onde, giro)
	v.fundar(onde, giro)
	# Antes das fontes: árvore e pedra saem de cima delas.
	if com_ruas:
		abrir_ruas(tracado)
	v.abrindo = true
	v.realocar_fontes()
	v.dar_kit()
	v.abrindo = false
	for m in v.rotinas.moradores:
		m.esperar()
	v.tutu.animacao.posar("")
	v.tutu.corpo.position.y += DESCE_O_TUTU
	v.fixos[v.indice_tutu] = Rect2(v.rotinas.plano(v.tutu.corpo.position), Vector2.ZERO).grow(v.tutu.RAIO)
	if com_cena:
		cena = Nascer.new(v, no)
	else:
		no.queue_free()
		v.som.tocar("vitoria")
		mostrar_tela()
	v.plantou.emit()

# As do começo são ruas de jogador como as outras: ele estende e demole.
func abrir_ruas(tracado: Dictionary) -> void:
	var trilhas := ruas.trilhas(tracado)
	for pontos in trilhas:
		abrir_rua(pontos)
	v.cidade.ruas = {desenho = ruas.escolhido, gratis = float(Ruas.DESENHOS[ruas.escolhido].gratis), comeco = trilhas.size()}

# Uma rua de graça no traçado dado, já pronta. Vem com todo trecho feito, então o martelo não devolve material, nem cortada nem
# depois do save (demolicao.recuperavel).
func abrir_rua(pontos: PackedVector2Array) -> void:
	if pontos.is_empty():
		return
	var c = v.construcao
	var feitos := []
	var pagos := []
	for i in c.quantos_trechos(c.comprimento_da_trilha(pontos), 0.0):
		feitos.append(c.TRABALHO_TRECHO)
		pagos.append(true)
	c.restaurar({tipo = "Estrada", piso = "ladrilho", transform = Transform3D(), lote = Rect2(), pontos = pontos, feitos = feitos, pagos = pagos})

func mostrar_tela() -> void:
	for n in escondidos:
		n.show()
	escondidos.clear()
	cena = null

# --- Marcas no chão ----------------------------------------------------------------------------------

# Prévia: o calçamento de verdade, em luz, assentado no relevo pela mesma imagem de alturas da grama.
const PREVIA := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D alturas : filter_linear, repeat_disable;
uniform vec2 inicio_do_mapa;
uniform float tamanho_do_mapa;
uniform float raio;
uniform vec3 cor : source_color;
uniform bool pedras;
varying vec2 daqui;
void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	daqui = VERTEX.xz;
	VERTEX.y += textureLod(alturas, (p - inicio_do_mapa) / tamanho_do_mapa, 0.0).r + 0.10 - MODEL_MATRIX[3].y;
}
void fragment() {
	float d = length(daqui);
	float beira = smoothstep(raio - 0.9, raio - 0.1, d);
	float claro = pow(dot(COLOR.rgb, vec3(0.34)), 1.4);
	ALBEDO = cor * (pedras ? 0.62 + 0.75 * claro : 0.42) + vec3(0.25) * beira;
	ALPHA = pedras ? 0.58 + 0.30 * beira : 0.55;
}
"""
static var sombras := {}

static func material_de(codigo: String) -> ShaderMaterial:
	if not sombras.has(codigo):
		sombras[codigo] = Shader.new()
		sombras[codigo].code = codigo
	var m := ShaderMaterial.new()
	m.shader = sombras[codigo]
	return m

func montar_marcas() -> void:
	previa = PracaModelo.criar(Praca.RAIO_DA_NOVA)
	previa.name = "PreviaDaPraca"
	previa.get_node("Soltas").free()
	var piso: MeshInstance3D = previa.get_node("Piso")
	piso.material_override = null
	# O relevo levanta os vértices no shader: a caixa da malha parada não serve pra saber se ela está na tela.
	piso.custom_aabb = AABB(Vector3(-10, -60, -10), Vector3(20, 160, 20))
	for k in 2:
		var m := material_de(PREVIA)
		tintas.append(m)
		m.set_shader_parameter("pedras", k == 1)
		m.set_shader_parameter("alturas", v.paisagem.textura_alturas)
		m.set_shader_parameter("inicio_do_mapa", Vector2.ONE * (v.relevo.inicio - v.relevo.passo * 0.5))
		m.set_shader_parameter("tamanho_do_mapa", v.relevo.passo * v.relevo.lado)
		m.set_shader_parameter("raio", Praca.RAIO_DA_NOVA)
		m.set_shader_parameter("cor", VERDE)
		piso.set_surface_override_material(k, m)
	var das_ruas := material_de(Ruas.PREVIA)
	tintas.append(das_ruas)
	for nome in ["alturas", "inicio_do_mapa", "tamanho_do_mapa", "cor"]:
		das_ruas.set_shader_parameter(nome, tintas[0].get_shader_parameter(nome))
	previa.add_child(ruas.montar_previa(das_ruas))
	previa.hide()
	v.add_child(previa)
	acender(1.0)

func acender(forca: float, c: Vector2 = Praca.REGIAO.centro, raio: float = Praca.REGIAO.raio) -> void:
	for m in materiais_do_chao():
		m.set_shader_parameter("aureola", Vector4(c.x, c.y, raio, forca))

func materiais_do_chao() -> Array:
	return [v.paisagem.material_chao, v.paisagem.material_grama, v.paisagem.material_flor, v.paisagem.material_moita]

func marcar_previa(q: Vector2, raio: float) -> void:
	for m in materiais_do_chao().slice(1):
		m.set_shader_parameter("previa", Vector3(q.x, q.y, raio))

func guardar_marcas() -> void:
	acender(0.0)
	marcar_previa(Vector2.ZERO, 0.0)
	previa.queue_free()
	ruas.botoes.queue_free()

# --- A semente ---------------------------------------------------------------------------------------

# A casca do tronco da árvore, com veios de ouro que respiram e um broto: do tamanho de caber na palma da mão.
const ALTURA := 1.35
const GOMOS := 14
const CASCA := """
shader_type spatial;
uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_enable;
void fragment() {
	float g = texture(textura, UV * vec2(2.0, 1.0)).r;
	// Veios em espiral, do pé até a ponta.
	float f = abs(fract(UV.x * 4.0 + UV.y * 0.9 + (g - 0.5) * 0.10) - 0.5);
	float veio = (1.0 - smoothstep(0.03, 0.075, f)) * smoothstep(0.02, 0.2, UV.y) * (1.0 - smoothstep(0.8, 1.0, UV.y));
	vec3 madeira = mix(vec3(0.20, 0.095, 0.045), vec3(0.50, 0.28, 0.13), g);
	ALBEDO = mix(madeira, vec3(0.85, 0.55, 0.16), veio);
	ROUGHNESS = mix(0.75, 0.35, veio);
	METALLIC = veio * 0.6;
	EMISSION = vec3(1.0, 0.62, 0.18) * veio * (0.75 + 0.35 * sin(TIME * 2.1));
}
"""
const FOLHA := """
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float nervura = 1.0 - smoothstep(0.0, 0.10, abs(UV.x - 0.5));
	ALBEDO = mix(vec3(0.16, 0.42, 0.08), vec3(0.46, 0.66, 0.20), max(nervura, UV.y * 0.5));
	EMISSION = ALBEDO * 0.25;
	ROUGHNESS = 0.7;
}
"""
const CLARAO := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float d = clamp(1.0 - length(UV - vec2(0.5)) * 2.0, 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.72, 0.30) * (pow(d, 2.2) * 0.75 + pow(d, 8.0) * 0.6) * (0.92 + 0.08 * sin(TIME * 2.1));
}
"""

static func modelo() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Semente"
	var casca := material_de(CASCA)
	casca.set_shader_parameter("textura", load("res://modelos/arvore_desejos/tex_casca.res"))
	peca(raiz, "Casca", malha_da_semente(), casca)
	for k in 2:
		var folha := peca(raiz, "Folha%d" % k, malha_da_folha(), material_de(FOLHA))
		folha.position.y = ALTURA * 0.97
		folha.rotation.y = 0.5 + PI * k + 0.3 * k
		folha.scale = Vector3.ONE * (1.0 - 0.22 * k)
	var quadro := QuadMesh.new()
	quadro.size = Vector2.ONE * 4.2
	var luz := peca(raiz, "Clarao", quadro, material_de(CLARAO))
	luz.position.y = ALTURA * 0.5
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return raiz

static func peca(raiz: Node3D, nome: String, malha: Mesh, material: Material) -> MeshInstance3D:
	var parte := MeshInstance3D.new()
	parte.name = nome
	parte.mesh = malha
	parte.material_override = material
	raiz.add_child(parte)
	return parte

# Gota de cabeça pra cima, com gomos rasos: raio em cada altura.
static func raio_em(t: float) -> float:
	return 0.50 * pow(sin(PI * pow(t, 0.72)), 0.85) * lerpf(1.0, 0.72, t) + 0.03 * t

static func malha_da_semente() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var aneis := 18
	var lados := 28
	var ponto_em := func(i: int, k: int) -> Vector3:
		var t := float(i) / aneis
		var a := TAU * k / lados
		var gomo := 1.0 + 0.035 * cos(a * GOMOS * 0.5 + t * 2.2)
		return Vector3(cos(a), 0, sin(a)) * raio_em(t) * gomo + Vector3(0.06 * t * t, t * ALTURA, 0)
	for i in aneis:
		for k in lados:
			for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.set_uv(Vector2(float(k + c[1]) / lados, float(i + c[0]) / aneis))
				st.set_smooth_group(0)
				st.add_vertex(ponto_em.call(i + c[0], k + c[1]))
	st.generate_normals()
	st.index()
	return st.commit()

# Folha em arco, larga no meio.
static func malha_da_folha() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passos := 7
	var ponto_em := func(i: int, lado: float) -> Vector3:
		var t := float(i) / passos
		var largo := 0.17 * sin(PI * pow(t, 0.8)) + 0.012
		return Vector3(lado * largo, 0.52 * sin(t * 1.9) - 0.05 * absf(lado) * sin(PI * t), 0.62 * t)
	for i in passos:
		for metade in [-1.0, 1.0]:
			for c in [[0, 0.0], [1, 0.0], [1, metade], [0, 0.0], [1, metade], [0, metade]]:
				st.set_uv(Vector2(0.5 + c[1] * 0.5, float(i + c[0]) / passos))
				st.add_vertex(ponto_em.call(i + c[0], c[1]))
	st.generate_normals()
	return st.commit()

# Gira devagar em cima da palma. De longe ela cresce, senão some atrás dos dedos.
func animar(real: float) -> void:
	no.scale = Vector3.ONE * clampf(v.distancia / 34.0, 1.0, 2.4)
	no.position.y += 0.35 * no.scale.y
	no.rotation.y = fposmod(no.rotation.y + real * 0.5, TAU)
