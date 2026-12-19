extends Node3D

# Camadas em espaço 3D. A altura separa a base carregada do topo iluminado.
# Cada entrada guarda o centro local e o diâmetro em metros.
const FLOCOS := [
	Vector4(-4.6, 0, -1.6, 11), Vector4(3.8, 0, -3.2, 11.8),
	Vector4(-2.5, 0, 3.8, 11.2), Vector4(4.6, 0, 2.6, 10.6),
	Vector4(-7.1, 0.4, 1.4, 7), Vector4(7.5, 0.6, -0.8, 7.3),
	Vector4(-4.3, 1.6, -3.1, 9.8), Vector4(2.5, 1.8, 3.4, 10),
	Vector4(4.6, 2.2, -2.2, 8.5), Vector4(-3.7, 2.4, 2.1, 8.4),
	Vector4(0.3, 1.7, 0.2, 14.5), Vector4(-1.5, 3.8, -1.8, 8.3)
]
const DURACAO := 9.0
const COR_BASE := Color("8496af")
static var textura: ImageTexture
var flocos: Array[Sprite3D] = []

# Uma única textura para todas as chuvas. Ruído próprio para não afetar
# o sorteio dos brotos, das flores nem das rotinas dos moradores.
static func criar_textura() -> ImageTexture:
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.036
	ruido.fractal_octaves = 4
	var imagem := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var uv := (Vector2(x, y) - Vector2(63.5, 63.5)) / 64.0
			var n := ruido.get_noise_2d(x, y)
			var raio := uv.length()
			var alfa := (1.0 - smoothstep(0.34, 0.98, raio + n * 0.26)) * (1.0 - smoothstep(0.82, 1.0, raio))
			var luz := clampf(0.5 - uv.y * 0.66 - uv.x * 0.18 + n * 0.38, 0, 1)
			var cor := Color("465572").lerp(Color("eaf4ff"), luz)
			cor.a = alfa
			imagem.set_pixel(x, y, cor)
	imagem.generate_mipmaps()
	return ImageTexture.create_from_image(imagem)

func _init() -> void:
	if textura == null:
		textura = criar_textura()
	for i in FLOCOS.size():
		var f := Sprite3D.new()
		f.texture = textura
		f.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.flip_h = i % 2 == 0
		f.modulate = COR_BASE.lerp(Color.WHITE, FLOCOS[i].y / 3.8)
		flocos.append(f)
		add_child(f)
	atualizar(DURACAO)

func atualizar(restante: float) -> void:
	var t := DURACAO - restante
	for i in flocos.size():
		var f := flocos[i]
		var p: Vector4 = FLOCOS[i]
		var fase := t * 0.85 + i * 2.4
		var atraso := 0.025 * i
		var volume := smoothstep(atraso, atraso + 0.55, t) * smoothstep(atraso, atraso + 0.82, restante)
		f.position = Vector3(p.x + 0.42 * sin(fase), p.y + 0.17 * cos(fase), p.z + 0.32 * cos(fase * 0.8))
		f.scale = Vector3(1, 0.51 + 0.028 * p.y, 1) * (p.w / (128 * f.pixel_size)) * (0.72 + volume * 0.28)
		f.modulate.a = volume * 0.92
