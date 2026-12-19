extends RefCounted

const HUD = preload("res://hud.gd")

const RAIO := 1.5

var vila: Node3D
var corpo: Node3D
var animacao: RefCounted
var mapa := AStarGrid2D.new()
var caminho := PackedVector2Array()
var destino := Vector2.INF
var replanejar := 0.0
var seguir := 0.0
var espera := 24.0
var passeio := 3.0
var bondade := 0.0
var recente := 0.0
var arremessou := false
var vitima: Node3D
var segurar := 0.0
var arvore: Node3D
var carga: Node3D
var menu := HBoxContainer.new()
var estado := Label.new()
var barra := ProgressBar.new()

func _init(cena: Node3D) -> void:
	vila = cena
	corpo = vila.get_node("Tutu")
	animacao = preload("res://animacao_tutu.gd").new(corpo)
	var painel := VBoxContainer.new()
	var cartao := PanelContainer.new()
	cartao.position = Vector2(18, 74)
	cartao.minimum_size_changed.connect(cartao.reset_size)
	cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartao.add_theme_stylebox_override("panel", HUD.caixa("082032ed", "497382"))
	vila.add_child(cartao)
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartao.add_child(painel)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(linha)
	for texto in ["Cruel", "Bondoso"]:
		var nome := Label.new()
		nome.text = texto
		nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(nome)
		if texto == "Cruel":
			barra.min_value = -100
			barra.max_value = 100
			barra.show_percentage = false
			barra.custom_minimum_size = Vector2(180, 12)
			barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var cores := GradientTexture1D.new()
			cores.gradient = Gradient.new()
			cores.gradient.colors = PackedColorArray([Color("cb493a"), Color("44bc87")])
			var fundo := StyleBoxTexture.new()
			fundo.texture = cores
			barra.add_theme_stylebox_override("background", fundo)
			barra.add_theme_stylebox_override("fill", StyleBoxEmpty.new())
			barra.draw.connect(desenhar_marca)
			linha.add_child(barra)
	var chamar := Button.new()
	HUD.botao(chamar)
	chamar.text = "Chamar Tutu"
	chamar.pressed.connect(chamar_tutu)
	linha.add_child(chamar)
	estado.hide()
	estado.add_theme_font_size_override("font_size", 18)
	painel.add_child(estado)
	vila.add_child(menu)
	menu.add_theme_constant_override("separation", 8)
	for texto in ["Carinho", "Tapa", "Seguir"]:
		var botao := Button.new()
		HUD.botao(botao, "ffbca5" if texto == "Tapa" else "ffda87")
		botao.text = texto
		menu.add_child(botao)
		if texto == "Seguir":
			botao.pressed.connect(chamar_tutu)
		else:
			botao.pressed.connect(ensinar.bind(texto == "Carinho"))
	menu.hide()

func desenhar_marca() -> void:
	var x := barra.size.x * barra.ratio
	barra.draw_rect(Rect2(x-4,-4,8,barra.size.y+8), Color("422d23"))
	barra.draw_rect(Rect2(x-2,-2,4,barra.size.y+4), Color("fff4c9"))

func clicar(chao: Vector3, objeto: Node3D) -> bool:
	var olho: Vector3 = vila.camera.position
	var ponto = vila.limites_tutu.intersects_segment(corpo.to_local(olho), corpo.to_local(chao))
	if ponto == null:
		return false
	if objeto:
		var outro = vila.caixas[objeto].intersects_segment(objeto.to_local(olho), objeto.to_local(chao))
		if olho.distance_to(objeto.to_global(outro)) < olho.distance_to(corpo.to_global(ponto)):
			return false
	menu.show()
	menu.reset_size()
	posicionar_menu()
	return true

func posicionar_menu() -> void:
	if not menu.visible:
		return
	var camera: Camera3D = vila.camera
	var caixa: AABB = vila.limites_tutu
	var centro := corpo.to_global(caixa.get_center())
	var tela := menu.get_viewport_rect()
	if camera.is_position_behind(centro):
		menu.hide()
		return
	var ponto := camera.unproject_position(centro)
	if not tela.has_point(ponto):
		menu.hide()
		return
	var altura := Vector3.UP * caixa.size.y * 0.5
	var topo := camera.unproject_position(corpo.to_global(caixa.get_center() + altura))
	var destino := Vector2(ponto.x - menu.size.x / 2, topo.y - menu.size.y - 8)
	if destino.y < 8:
		destino.y = camera.unproject_position(corpo.to_global(caixa.get_center() - altura)).y + 8
	var margem := Vector2(8, 8)
	menu.position = destino.clamp(margem, tela.size - menu.size - margem).round()

func alinhar(valor: int) -> void:
	var magia = vila.milagres
	magia.alinhamento = clampi(magia.alinhamento + valor, -100, 100)
	barra.value = magia.alinhamento

func ensinar(carinho: bool) -> void:
	vila.mao.ensinar(carinho)
	menu.hide()
	var sinal := 1 if carinho else -1
	alinhar(3 * sinal)
	var aprendizado := 0.06
	if recente > 0:
		aprendizado = -0.3 if arremessou else 0.3
		if carinho:
			vila.missao("Arremessar" if arremessou else "Ajudar")
	bondade = clampf(bondade + sinal * aprendizado, -1, 1)
	vila.missao("Carinho" if carinho else "Tapa")
	recente = 0
	vila.som.tocar("carinho" if carinho else "tapa")
	reagir(carinho)

func reagir(carinho: bool) -> void:
	animacao.reagir("carinho" if carinho else "tapa")

func chamar_tutu() -> void:
	menu.hide()
	if carga:
		vila.voos[carga] = Vector3.ZERO
	carga = null
	arvore = null
	vitima = null
	seguir = 18
	parar()

func parar() -> void:
	caminho.clear()
	destino = Vector2.INF

func bloquear(lote: Rect2) -> void:
	var margem := lote.grow(RAIO)
	var inicio := Vector2i(margem.position.ceil())
	var fim := Vector2i(margem.end.floor())
	mapa.fill_solid_region(Rect2i(inicio, fim - inicio + Vector2i.ONE).intersection(mapa.region))
	parar()

func ir(p: Vector2) -> bool:
	if destino.distance_to(p) < 1:
		return true
	var r = vila.rotinas
	# Terminar o passo atual quando o cursor muda, sem voltar à célula anterior.
	var inicio: Vector2 = r.plano(corpo.position) if caminho.is_empty() else caminho[0]
	var a: Vector2i = r.perto(inicio, 0, mapa)
	var b: Vector2i = r.perto(p, 0, mapa)
	parar()
	if not mapa.is_in_boundsv(a) or not mapa.is_in_boundsv(b):
		return false
	caminho = mapa.get_point_path(a, b)
	if caminho.is_empty():
		return false
	if caminho[0].is_equal_approx(r.plano(corpo.position)):
		caminho.remove_at(0)
	destino = p
	return true

func disponivel(n: Node3D) -> bool:
	return (is_instance_valid(n) and vila.rotinas.reservas.get(n,0) > 0
		and not n.scene_file_path.ends_with("/pedra.glb")
		and n != vila.segurado and n not in vila.voos and n not in vila.milagres.incendios)

func buscar() -> void:
	arvore = null
	var r = vila.rotinas
	var menor := 45.0
	for n in r.reservas:
		if disponivel(n):
			var d: float = r.plano(n.position).distance_to(r.plano(corpo.position))
			if d < menor:
				arvore = n
				menor = d

func chance() -> float:
	return clampf(0.5 + bondade * 0.6, 0.05, 0.95)

func escolher_vitima() -> void:
	vitima = null
	var distancia := 45.0
	for m in vila.rotinas.moradores:
		if m.corpo == vila.segurado or m.corpo in vila.voos or m.estado not in ["livre","espera","buscar","voltar","rezar","templo"]:
			continue
		var d := corpo.position.distance_to(m.corpo.position)
		if d < distancia:
			distancia = d
			vitima = m.corpo

func atualizar(dt: float, chao: Variant) -> void:
	if dt <= 0 or mapa.region.size == Vector2i.ZERO:
		return
	var r = vila.rotinas
	var p: Vector2 = r.plano(corpo.position)
	var velocidade := 3.2
	recente = maxf(0, recente - dt)
	replanejar -= dt
	if seguir > 0:
		velocidade = 7.5
		seguir = maxf(0, seguir - dt)
		if seguir == 0 or (chao != null and p.distance_to(r.plano(chao)) < 3.2):
			parar()
			passeio = 3
		elif chao != null and chao.y > 1 and replanejar <= 0:
			replanejar = 0.15
			ir(r.plano(chao))
	elif carga and carga not in r.reservas:
		segurar -= dt
		if segurar <= 0:
			vila.voos[carga] = Vector3(randf_range(-4,4),9,13).rotated(Vector3.UP,corpo.rotation.y)
			carga = null
			recente = 14
			arremessou = true
	elif is_instance_valid(vitima):
		var q: Vector2 = r.plano(vitima.position)
		if not vitima.visible or vitima == vila.segurado or vitima in vila.voos:
			vitima = null
			parar()
		elif p.distance_to(q) < 3.5:
			carga = vitima
			vitima = null
			segurar = 1.3
			parar()
		elif replanejar <= 0:
			replanejar = 0.2
			if not ir(q):
				vitima = null
	elif carga:
		velocidade = 4.8
		var deposito: Vector2 = r.plano(vila.get_node("Deposito").position)
		if p.distance_to(deposito) < 8:
			vila.remover_arvore(carga)
			carga = null
			r.estoque.madeira += 4
			vila.som.tocar("entrega")
			vila.missao("Madeira")
			arremessou = false
			recente = 14
			parar()
		elif not ir(deposito) or caminho.is_empty():
			vila.voos[carga] = Vector3.ZERO
			carga = null
	elif is_instance_valid(arvore):
		velocidade = 4.8
		if not disponivel(arvore):
			arvore = null
			parar()
		elif p.distance_to(r.plano(arvore.position)) < 3.5:
			carga = arvore
			arvore = null
			parar()
		elif not ir(r.plano(arvore.position)) or caminho.is_empty():
			arvore = null
	else:
		espera -= dt
		if espera <= 0:
			espera = randf_range(16,26)
			if randf() < chance():
				buscar()
			else:
				escolher_vitima()
		if caminho.is_empty():
			passeio -= dt
			if passeio <= 0:
				passeio = randf_range(3,8)
				ir(Vector2(6,24) + Vector2.RIGHT.rotated(randf()*TAU)*randf_range(16,34))
	andar(p, velocidade * dt)
	var moveu := not p.is_equal_approx(r.plano(corpo.position))
	animacao.atualizar(dt, velocidade if moveu else 0.0, carga != null)
	if carga:
		carga.position = corpo.to_global(animacao.apoio())
	posicionar_menu()
	atualizar_painel()

func andar(p: Vector2, passo: float) -> void:
	if not caminho.is_empty():
		var q := p.move_toward(caminho[0], passo)
		if q.is_equal_approx(caminho[0]):
			caminho.remove_at(0)
		if p != q:
			var solo = vila.solo_em(Vector3(q.x,0,q.y))
			if solo != null:
				corpo.position = solo
				corpo.rotation.y = atan2(q.x-p.x, q.y-p.y)
				var area := Rect2(q,Vector2.ZERO).grow(RAIO)
				vila.fixos[vila.indice_tutu] = area
				vila.rotinas.mover_tutu(area)

func atualizar_painel() -> void:
	barra.value = vila.milagres.alinhamento
	var acao := ""
	if seguir > 0:
		acao = "Seguindo a mão • %d s" % ceili(seguir)
	elif carga:
		acao = "Levando madeira" if carga in vila.rotinas.reservas else "Segurando aldeão"
	elif recente > 0:
		acao = "Arremessou • Ensine agora!" if arremessou else "+4 madeira • Ensine agora!"
	estado.visible = not acao.is_empty()
	estado.text = tr("Tutu • %s") % acao if estado.visible else ""
