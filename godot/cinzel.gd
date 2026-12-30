extends RefCounted

# O modo Melhorias (Jean e GPTÉCO, 29 dez): o botão da barra põe o cinzel na mão, como o martelo, e tudo que dá pra melhorar
# ganha contorno turquesa. Um clique num deles começa a reforma na hora, sem janela, e a ferramenta continua na mão.
# Vale fora da área da mão, e arrastar segue puxando o mapa. Melhoria nova em construcao.MELHORIAS entra sozinha.
# Aqui moram as regras; o contorno é de contorno.gd, a prévia de previa_melhoria.gd e a faixa de ui/faixa_caminhos.gd.
const Contorno = preload("res://contorno.gd")
const ONDA := preload("res://onda_do_cinzel.gdshader")
const COR := "42e0c4"
# Até este tanto de tela (pixels) é clique; daí em diante é arrasto.
const FOLGA := 7.0
# De quanto em quanto tempo a lista do que brilha é refeita (alguém terminou uma reforma, demoliram...).
const REFAZER := 0.25
# A mão parada este instante no prédio mostra a prévia: varrendo o bairro, ele não fica trocando de desenho.
const ESPERA := 0.1
const ACENDER := 0.2
# A batida leva isto até encostar; aí a onda sobe e o andaime cresce.
const BATIDA := 0.24
const SUBIDA := 0.75

var v: Node3D
var c
var contorno
var previa
var faixa
# O caminho que o jogador escolheu pra cada tipo com mais de um aprendido (Casa -> "popular"). Vai no save.
var caminho := {}
# O prédio debaixo da mão, se dá pra melhorar, e desde quando.
var alvo: Node3D
var desde := 0.0
var brilham: Array[Node3D] = []
var refeito := -INF
# Prédio -> força do contorno (0 suave, 1 debaixo da mão).
var forcas := {}
var luz := 0.0
var pressionado := false
var pressao := Vector2.ZERO
var chao := Vector3.ZERO
var direita := Vector2.INF
# As batidas em andamento: {obra, tempo, material, partes, base, alto}.
var batidas := []

func _init(vila: Node3D, construcao) -> void:
	v = vila
	c = construcao
	contorno = Contorno.new(v)
	previa = preload("res://previa_melhoria.gd").new(v)
	faixa = preload("res://ui/faixa_caminhos.gd").new(v, self)

# --- O que dá pra melhorar ---------------------------------------------------------------------------------

# O botão da barra só existe depois da primeira melhoria aprendida.
func liberado() -> bool:
	return c.MELHORIAS.keys().any(c.aprendida)

# Tipo -> as melhorias dele que o deus já sabe.
func aprendidas() -> Dictionary:
	var lista := {}
	for nivel in c.MELHORIAS:
		if c.aprendida(nivel):
			lista.get_or_add(c.MELHORIAS[nivel].tipo, []).append(nivel)
	return lista

# Todos os prédios que brilham: o mesmo que perguntar `melhorias_de` um por um, numa passada só.
func candidatos() -> Array[Node3D]:
	var sabe := aprendidas()
	var em_obra := {}
	for o in c.obras:
		em_obra[o.modelo] = true
	var lista: Array[Node3D] = []
	for n: Node3D in c.prontos:
		if sabe.has(c.prontos[n]) and not n.has_meta("nivel") and not em_obra.has(n):
			lista.append(n)
	return lista

# A melhoria que o clique faz neste tipo: a única que ele tem ou o caminho escolhido na faixa. "" = falta escolher.
func escolhida(tipo: String) -> String:
	var opcoes: Array = aprendidas().get(tipo, [])
	if opcoes.size() == 1:
		return opcoes[0]
	return caminho.get(tipo, "") if caminho.get(tipo, "") in opcoes else ""

func escolher(nivel: String) -> void:
	caminho[c.MELHORIAS[nivel].tipo] = nivel
	desde = -INF
	v.som.tocar("girar")

# --- A ferramenta na mão -----------------------------------------------------------------------------------

func na_mao() -> bool:
	return c.tipo == c.CINZEL

func pegar() -> void:
	refeito = -INF
	faixa.montar()

# Esquece o clique pela metade: guardou a ferramenta, ou a janela perdeu o foco (avora.interromper_gesto).
func soltar() -> void:
	pressionado = false
	direita = Vector2.INF

func guardar() -> void:
	soltar()
	alvo = null
	previa.esconder()
	faixa.fechar()

func apontar(p: Variant) -> void:
	if v.tempo - refeito >= REFAZER:
		refazer()
	# Com o mouse na faixa o último prédio continua na prévia: dá pra trocar de caminho e ver ali mesmo.
	if not faixa.no_mouse():
		mirar(predio_em(p))
	elif alvo != null and alvo not in brilham:
		mirar(null)
	var nivel := escolhida(c.prontos[alvo]) if alvo != null else ""
	if alvo != null and v.tempo - desde >= ESPERA:
		previa.mostrar(alvo, nivel)
	elif alvo == null:
		previa.esconder()
	c.aviso.text = texto(nivel)

func predio_em(p: Variant) -> Node3D:
	if p == null or v.ancora != null or c.sobre_os_botoes(v.cursor) or v.mouse_na_interface():
		return null
	var n: Node3D = c.predio_no_raio(p)
	return n if n in brilham else null

func mirar(n: Node3D) -> void:
	if n == alvo:
		return
	# De um prédio direto pro outro a prévia passa junto; vindo do chão, espera a mão parar.
	desde = v.tempo if previa.predio == null else -INF
	alvo = n

func refazer() -> void:
	refeito = v.tempo
	brilham = candidatos()

func texto(nivel: String) -> String:
	var nome := tr(c.CINZEL)
	if alvo == null:
		return "   •   ".join([nome, tr("CINZEL_DICA" if not brilham.is_empty() else "CINZEL_NADA"), tr("ESC_CANCELA")])
	if nivel == "":
		return "   •   ".join([tr(c.prontos[alvo]), tr("CINZEL_ESCOLHA")])
	var m: Dictionary = c.MELHORIAS[nivel]
	var linha := [c.nome_da_melhoria(nivel), efeito(m), custo(m)]
	if m.custo.x > v.armazens.total("madeira", true) or m.custo.y > v.armazens.total("pedra", true):
		linha.append(tr("OBRA_AGUARDA"))
	return "   •   ".join(linha)

# O que a melhoria muda, numa linha.
func efeito(m: Dictionary) -> String:
	if m.has("limite"):
		return tr("MELHORIA_GUARDA") % [m.limite.x, m.limite.y]
	if m.has("postos"):
		return tr("MELHORIA_POSTOS") % [m.postos, m.blocos]
	return tr("MELHORIA_EFEITO") % [m.vagas, "%+d" % m.conforto]

func custo(m: Dictionary) -> String:
	return tr("MELHORIA_CUSTO") % m.custo.x if m.custo.y == 0 else tr("MELHORIA_CUSTO_PEDRA") % [m.custo.x, m.custo.y]

# --- Mouse -------------------------------------------------------------------------------------------------

func mouse(e: InputEventMouseButton, solo: Variant) -> bool:
	if e.button_index == MOUSE_BUTTON_RIGHT:
		# O botão direito gira a câmera arrastando; só o clique parado guarda a ferramenta.
		if e.pressed:
			direita = e.position
		elif direita.distance_to(e.position) <= FOLGA:
			v.som.tocar("cancelar")
			c.cancelar()
			return true
		return false
	if e.button_index != MOUSE_BUTTON_LEFT:
		return false
	if e.pressed:
		pressionado = solo != null
		pressao = e.position
		if pressionado:
			chao = solo
		return true
	if not pressionado:
		return true
	pressionado = false
	if e.position.distance_to(pressao) <= FOLGA:
		clicar(solo)
	return true

# Mexeu com o botão apertado: vira arrasto do mapa, e o direito já não guarda, nem voltando pra perto de onde apertou.
func mover() -> void:
	if direita.distance_to(v.cursor) > FOLGA:
		direita = Vector2.INF
	if pressionado and pressao.distance_to(v.cursor) > FOLGA:
		pressionado = false
		v.ancora = chao

func clicar(solo: Variant) -> void:
	refazer()
	mirar(predio_em(solo))
	if alvo == null:
		return
	var nivel := escolhida(c.prontos[alvo])
	if nivel == "":
		faixa.chamar()
		v.som.tocar("cancelar")
		return
	bater(alvo, nivel)

# --- A batida ----------------------------------------------------------------------------------------------

# A obra começa já; a batida, a onda e o andaime subindo são só o que se vê dela.
func bater(predio: Node3D, nivel: String) -> void:
	alvo = null
	previa.esconder()
	c.reformar(predio, nivel)
	var obra: Dictionary = c.reforma_de(predio)
	if obra.is_empty():
		return
	refazer()
	v.mao.bater_de_leve()
	v.som.tocar("entrega")
	var tinta := ShaderMaterial.new()
	tinta.shader = ONDA
	var caixa: AABB = preload("res://canteiro.gd").caixa_de(predio)
	batidas.append({obra = obra, predio = predio, tempo = 0.0, material = tinta, partes = [], acesa = false,
		base = predio.global_position.y + caixa.position.y, alto = caixa.size.y})
	obra.andaime.hide()

func andar_batida(b: Dictionary, dt: float) -> bool:
	b.tempo += dt
	var andaime = b.obra.andaime
	if not is_instance_valid(b.predio) or not is_instance_valid(andaime):
		apagar(b)
		return false
	if b.tempo < BATIDA:
		return true
	var t := clampf((b.tempo - BATIDA) / SUBIDA, 0.0, 1.0)
	if not b.acesa:
		b.acesa = true
		acender(b)
	b.material.set_shader_parameter("altura", b.base + lerpf(-0.1, b.alto + 0.5, t))
	b.material.set_shader_parameter("forca", 1.0 - smoothstep(0.75, 1.0, t))
	andaime.show()
	andaime.scale.y = maxf(0.02, smoothstep(0.05, 0.95, t))
	if t < 1.0:
		return true
	apagar(b)
	return false

func acender(b: Dictionary) -> void:
	for parte: MeshInstance3D in b.predio.find_children("*", "MeshInstance3D", true, false):
		if parte.material_overlay == null and not parte.has_meta("estoque"):
			parte.material_overlay = b.material
			b.partes.append(parte)
	var p: CPUParticles3D = v.milagres.efeitos.particulas(COR, 0.9, 1.5)
	p.amount = 14
	p.one_shot = true
	p.explosiveness = 0.6
	p.lifetime = 0.8
	p.spread = 50
	p.mesh.size = Vector2.ONE * 0.22
	p.position = b.predio.global_position + Vector3.UP * b.alto * 0.5
	p.finished.connect(p.queue_free)
	v.add_child(p)
	p.emitting = true

func apagar(b: Dictionary) -> void:
	for parte in b.partes:
		if is_instance_valid(parte) and parte.material_overlay == b.material:
			parte.material_overlay = null
	b.partes.clear()

# --- Uma vez por quadro, no relógio real --------------------------------------------------------------------

func animar(dt: float) -> void:
	c.barra.get_node(c.CINZEL).visible = liberado()
	batidas = batidas.filter(andar_batida.bind(dt))
	faixa.animar(dt)
	luz = move_toward(luz, 1.0 if na_mao() else 0.0, dt / ACENDER)
	if luz <= 0.0:
		if not contorno.agora.is_empty():
			contorno.mostrar([], 0.0)
			forcas.clear()
			brilham.clear()
		return
	var lista := []
	var ficam := {}
	for n in brilham:
		# Demolida, ela fica na cena afundando.
		if not is_instance_valid(n) or not c.prontos.has(n):
			continue
		var forca := move_toward(forcas.get(n, 0.0), 1.0 if n == alvo else 0.0, dt / 0.12)
		if forca > 0.0:
			ficam[n] = forca
		# Na prévia o contorno é o do desenho novo.
		var desenho: String = Contorno.casca_do_nivel(previa.nivel) if n == previa.predio else Contorno.casca_de(c.prontos[n], n)
		lista.append([desenho, Contorno.pose_de(n), forca])
	forcas = ficam
	# De noite a mesma luz ofuscaria.
	contorno.mostrar(lista, luz * lerpf(1.0, 0.8, v.ceu.escuro))

# --- Save --------------------------------------------------------------------------------------------------

func carregar(dados: Variant) -> void:
	caminho = {}
	if dados is Dictionary:
		for tipo in dados:
			if tipo is String and c.MELHORIAS.has(dados[tipo]) and c.MELHORIAS[dados[tipo]].tipo == tipo:
				caminho[tipo] = dados[tipo]
