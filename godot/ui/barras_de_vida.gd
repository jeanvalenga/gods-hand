extends Node2D

# A barra de vida em cima da cabeça (vida.gd), com a arte do GPTÉCO em ui/vida: moldura fixa e um enchimento por cor, todos
# do mesmo tamanho. Aparece por 4 s depois de um dano, com a mão em cima e sempre que a vida está abaixo de 40%.
# Só percorre os feridos; com todo mundo inteiro e a mão longe, não desenha nem redesenha nada.
const Cura = preload("res://cura.gd")
const PASTA := "res://ui/vida/%s-%s.svg"
# Tamanho da barra e a parte que enche, em pixels da tela de 1440 x 810. A textura é maior, pra seguir nítida numa tela maior.
const MEDIDAS := {
	aldeao = {tamanho = Vector2(40, 10), util = Vector2(3, 34)},
	tutu = {tamanho = Vector2(56, 12), util = Vector2(4, 48)},
}
const NITIDEZ := 3.0
# Acima da cabeça, em metros. A caixa do aldeão sobra em cima: vale a altura do corpo, no espaço do modelo.
const FOLGA := 0.1
# O sinal de quem está sendo curado (cura.gd): ao lado da barra ou, sem ela, no lugar dela. Com a borda e o halo.
const SINAL := 16.0
const MARGEM := 4.0
const CABECA := 4.5

static var artes := {}
var v
var quais := []
var apontado = null
var sob_a_mao: Node3D
var sinais := {}

func _init() -> void:
	name = "BarrasDeVida"
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func atualizar(vila) -> void:
	v = vila
	var antes := quais.size()
	quais.clear()
	var fraca: float = v.vida.FRACA
	for quem in v.vida.feridos:
		var c = quem.vital
		if c.parte < fraca or c.mostra > 0.0:
			quais.append(quem)
	var mao = na_mao()
	if mao != null and mao not in quais:
		quais.append(mao)
	antes += sinais.size()
	sinais = v.milagres.cura.curando.duplicate()
	if antes > 0 or not quais.is_empty() or not sinais.is_empty():
		queue_redraw()

# Quem está debaixo da mão livre: o aldeão aceso ou o Tutu. A procura só roda quando a mão troca de aldeão.
func na_mao() -> Variant:
	if v.iluminado != sob_a_mao:
		sob_a_mao = v.iluminado
		apontado = v.tutu.vida.morador(sob_a_mao) if is_instance_valid(sob_a_mao) and v.e_aldeao(sob_a_mao) else null
	if apontado != null:
		return apontado
	if v.chao_do_quadro != null and v.mao_vazia() and v.construcao.tipo == "" and v.milagres.escolha == "" and v.tutu.apontado(v.chao_do_quadro):
		return v.tutu
	return null

# Verde de 70% pra cima, âmbar até 40%, vermelho abaixo.
static func cor(vida, parte: float) -> String:
	return "grave" if parte < vida.FRACA else "media" if parte < vida.MEDIA else "cheia"

# Quantos pixels da barra enchem: pelo menos um enquanto houver vida.
static func cheio(qual: String, parte: float) -> float:
	return 0.0 if parte <= 0.0 else maxf(1.0, roundf(MEDIDAS[qual].util.y * parte))

# No projeto, o desenho sai do próprio SVG: o jogo abre logo depois do pull, sem importar. No executável, da importação.
static func arte(qual: String, pedaco: String) -> Texture2D:
	var guardadas: Dictionary = artes.get_or_add(qual, {})
	if not guardadas.has(pedaco):
		var caminho := PASTA % [qual, pedaco]
		var svg := FileAccess.get_file_as_string(caminho) if FileAccess.file_exists(caminho) else ""
		if svg != "":
			var imagem := Image.new()
			imagem.load_svg_from_string(svg, NITIDEZ)
			imagem.generate_mipmaps()
			guardadas[pedaco] = ImageTexture.create_from_image(imagem)
		else:
			guardadas[pedaco] = load(caminho)
	return guardadas[pedaco]

func topo(quem) -> Vector3:
	var corpo: Node3D = quem.corpo
	var alto: float = v.tutu.limites().end.y if quem == v.tutu else CABECA
	return corpo.global_position + Vector3.UP * (alto * corpo.scale.y + FOLGA)

# O sinal pronto pra desenhar: a estrela entre as folhas em marfim, com borda escura e um halo suave, tudo numa imagem só.
static var pronto: Texture2D
static func sinal() -> Texture2D:
	if pronto == null:
		var folha: Image = Cura.arte("cura/Sinal.svg").get_image()
		folha.clear_mipmaps()
		folha.convert(Image.FORMAT_RGBA8)
		var k := folha.get_width() / SINAL
		var canto := Vector2i.ONE * roundi(MARGEM * k)
		var tudo := Rect2i(Vector2i.ZERO, folha.get_size())
		var imagem := Image.create(folha.get_width() + canto.x * 2, folha.get_height() + canto.y * 2, false, Image.FORMAT_RGBA8)
		var tinta := Image.create(tudo.size.x, tudo.size.y, false, Image.FORMAT_RGBA8)
		for anel in [[3.2, Color(Cura.BORDA, 0.10)], [2.0, Color(Cura.BORDA, 0.18)], [0.9, Cura.BORDA]]:
			tinta.fill(anel[1])
			for g in 16:
				imagem.blend_rect_mask(tinta, folha, tudo, canto + Vector2i((Vector2.from_angle(TAU * g / 16.0) * anel[0] * k).round()))
		tinta.fill(Cura.SINAL)
		imagem.blend_rect_mask(tinta, folha, tudo, canto)
		imagem.generate_mipmaps()
		pronto = ImageTexture.create_from_image(imagem)
	return pronto

func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var tela := get_viewport_rect().grow(40)
	# Desempenho: com a vila toda ferida são centenas de barras por quadro. O que é igual em todas sai do laço.
	var moldura := arte("aldeao", "moldura")
	var grande: Vector2 = MEDIDAS.aldeao.tamanho
	var miolo: Vector2 = MEDIDAS.aldeao.util
	var meio := Vector2(grande.x * 0.5, grande.y)
	for quem in quais:
		if quem == v.tutu:
			var canto: Variant = canto_da_barra(cam, tela, quem)
			if canto != null:
				barra(quem, canto)
			continue
		var corpo = quem.corpo
		if not is_instance_valid(corpo) or not corpo.visible:
			continue
		var p: Vector3 = corpo.global_position
		p.y += CABECA * corpo.scale.y + FOLGA
		if cam.is_position_behind(p):
			continue
		var ponto := (cam.unproject_position(p) - meio).round()
		if not tela.has_point(ponto):
			continue
		draw_texture_rect(moldura, Rect2(ponto, grande), false)
		var parte: float = quem.vital.parte
		if parte > 0.0:
			var ate := Vector2(miolo.x + maxf(1.0, roundf(miolo.y * parte)), grande.y)
			var enche := arte("aldeao", cor(v.vida, parte))
			draw_texture_rect_region(enche, Rect2(ponto, ate), Rect2(Vector2.ZERO, ate / grande * enche.get_size()))
	for quem in sinais:
		var canto: Variant = canto_da_barra(cam, tela, quem)
		if canto == null:
			continue
		var tamanho: Vector2 = MEDIDAS[qual(quem)].tamanho
		var onde: Vector2 = canto + Vector2((tamanho.x - SINAL) * 0.5, tamanho.y - SINAL)
		if quem in quais:
			onde = canto + Vector2(tamanho.x + 2.0, (tamanho.y - SINAL) * 0.5)
		draw_texture_rect(sinal(), Rect2(onde - Vector2.ONE * MARGEM, Vector2.ONE * (SINAL + MARGEM * 2.0)), false)

func qual(quem) -> String:
	return "tutu" if quem == v.tutu else "aldeao"

# Onde a barra começa na tela, ou nulo se a pessoa não está à vista.
func canto_da_barra(cam: Camera3D, tela: Rect2, quem) -> Variant:
	if not is_instance_valid(quem.corpo) or not quem.corpo.visible:
		return null
	var p := topo(quem)
	if cam.is_position_behind(p):
		return null
	var tamanho: Vector2 = MEDIDAS[qual(quem)].tamanho
	var canto := (cam.unproject_position(p) - Vector2(tamanho.x * 0.5, tamanho.y)).round()
	return canto if tela.has_point(canto) else null

func barra(quem, canto: Vector2) -> void:
	var nome := qual(quem)
	var tamanho: Vector2 = MEDIDAS[nome].tamanho
	draw_texture_rect(arte(nome, "moldura"), Rect2(canto, tamanho), false)
	var largo := cheio(nome, quem.vital.parte)
	if largo > 0.0:
		var ate := Vector2(MEDIDAS[nome].util.x + largo, tamanho.y)
		var enche := arte(nome, cor(v.vida, quem.vital.parte))
		draw_texture_rect_region(enche, Rect2(canto, ate), Rect2(Vector2.ZERO, ate / tamanho * enche.get_size()))
