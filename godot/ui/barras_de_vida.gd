extends Node2D

# A barra de vida em cima da cabeça (vida.gd), com a arte do GPTÉCO em ui/vida: moldura fixa e um enchimento por cor, todos
# do mesmo tamanho. Aparece por 4 s depois de um dano, com a mão em cima e sempre que a vida está abaixo de 40%.
# Só percorre os feridos; com todo mundo inteiro e a mão longe, não desenha nem redesenha nada.
const PASTA := "res://ui/vida/%s-%s.svg"
# Tamanho da barra e a parte que enche, em pixels da tela de 1440 x 810. A textura é maior, pra seguir nítida numa tela maior.
const MEDIDAS := {
	aldeao = {tamanho = Vector2(40, 10), util = Vector2(3, 34)},
	tutu = {tamanho = Vector2(56, 12), util = Vector2(4, 48)},
}
const NITIDEZ := 3.0
# Acima da cabeça, em metros. A caixa do aldeão sobra em cima: vale a altura do corpo, no espaço do modelo.
const FOLGA := 0.1
const CABECA := 4.5

static var artes := {}
var v
var quais := []
var apontado = null
var sob_a_mao: Node3D

func _init() -> void:
	name = "BarrasDeVida"
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func atualizar(vila) -> void:
	v = vila
	var antes := quais.size()
	quais.clear()
	for quem in v.vida.feridos:
		if quem.vital.mostra > 0.0 or quem.vital.manco:
			quais.append(quem)
	var mao = na_mao()
	if mao != null and mao not in quais:
		quais.append(mao)
	if antes > 0 or not quais.is_empty():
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
	var caminho := PASTA % [qual, pedaco]
	if not artes.has(caminho):
		var svg := FileAccess.get_file_as_string(caminho) if FileAccess.file_exists(caminho) else ""
		if svg != "":
			var imagem := Image.new()
			imagem.load_svg_from_string(svg, NITIDEZ)
			imagem.generate_mipmaps()
			artes[caminho] = ImageTexture.create_from_image(imagem)
		else:
			artes[caminho] = load(caminho)
	return artes[caminho]

func topo(quem) -> Vector3:
	var corpo: Node3D = quem.corpo
	var alto: float = v.tutu.limites().end.y if quem == v.tutu else CABECA
	return corpo.global_position + Vector3.UP * (alto * corpo.scale.y + FOLGA)

func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var tela := get_viewport_rect().grow(40)
	for quem in quais:
		if not is_instance_valid(quem.corpo) or not quem.corpo.visible:
			continue
		var p := topo(quem)
		if cam.is_position_behind(p):
			continue
		var qual := "tutu" if quem == v.tutu else "aldeao"
		var tamanho: Vector2 = MEDIDAS[qual].tamanho
		var canto := (cam.unproject_position(p) - Vector2(tamanho.x * 0.5, tamanho.y)).round()
		if not tela.has_point(canto):
			continue
		draw_texture_rect(arte(qual, "moldura"), Rect2(canto, tamanho), false)
		var largo := cheio(qual, quem.vital.parte)
		if largo > 0.0:
			var ate := Vector2(MEDIDAS[qual].util.x + largo, tamanho.y)
			var enche := arte(qual, cor(v.vida, quem.vital.parte))
			draw_texture_rect_region(enche, Rect2(canto, ate), Rect2(Vector2.ZERO, ate / tamanho * enche.get_size()))
