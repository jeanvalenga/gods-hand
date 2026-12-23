extends RefCounted

static func tinta_efeito(cor: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(cor)
	return mat

func particulas(cor: String, raio: float, velocidade: float) -> CPUParticles3D:
	var gotas := CPUParticles3D.new()
	var chuva := velocidade < 0
	gotas.amount = 220 if chuva else 36
	gotas.lifetime = 0.75
	gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	gotas.emission_box_extents = Vector3(raio,0.1,raio)
	gotas.direction = Vector3.UP * signf(velocidade)
	gotas.spread = 0 if chuva else 20
	gotas.initial_velocity_min = absf(velocidade)
	gotas.initial_velocity_max = absf(velocidade) * 1.2
	gotas.gravity = Vector3.ZERO
	if chuva:
		var disco := PackedVector3Array()
		for i in gotas.amount:
			var p := Vector2.from_angle(i * 2.39996) * raio * sqrt((i + 0.5) / gotas.amount)
			disco.append(Vector3(p.x, 0, p.y))
		gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		gotas.emission_points = disco
		gotas.direction = Vector3(0.075,-1,0.025).normalized()
		gotas.spread = 2
		gotas.angle_min = -7
		gotas.angle_max = -2
		gotas.scale_amount_min = 0.7
		gotas.scale_amount_max = 1.25
		gotas.lifetime = 0.81
		gotas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var gota := QuadMesh.new()
		gota.size = Vector2(0.12,1.36)
		var tinta := tinta_efeito(cor)
		tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tinta.albedo_texture = textura_suave(false)
		tinta.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		tinta.billboard_keep_scale = true
		tinta.vertex_color_use_as_albedo = true
		gota.material = tinta
		gotas.mesh = gota
		var brilho := Gradient.new()
		brilho.offsets = PackedFloat32Array([0,0.10,0.88,1])
		brilho.colors = PackedColorArray([Color.TRANSPARENT,Color("ffffffcc"),Color("ffffffaa"),Color.TRANSPARENT])
		gotas.color_ramp = brilho
	else:
		var chama := cor.begins_with("ff")
		var quad := QuadMesh.new()
		quad.size = Vector2(0.87,1.36)
		var mat := tinta_efeito(cor)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if chama else BaseMaterial3D.BLEND_MODE_MIX
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.vertex_color_use_as_albedo = true
		mat.albedo_texture = textura_suave(chama)
		quad.material = mat
		gotas.mesh = quad
		gotas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gotas.scale_amount_min = 0.58
		gotas.scale_amount_max = 1.35
		gotas.randomness = 0.35
		var rampa := Gradient.new()
		rampa.offsets = PackedFloat32Array([0,0.18,0.6,1])
		rampa.colors = PackedColorArray([Color("ffffff00"),Color("ffffffff" if chama else "ffffff88"),Color("ffab6399" if chama else "ffffff55"),Color("ffffff00")])
		gotas.color_ramp = rampa
	return gotas

# Duas texturas pequenas, compartilhadas por todas as partículas da ilha.
var texturas := {}
func textura_suave(chama: bool) -> Texture2D:
	if not texturas.has(chama):
		var imagem := Image.create(48,48,false,Image.FORMAT_RGBA8)
		for y in 48:
			for x in 48:
				var p := Vector2(x,y) / 47.0 * 2.0 - Vector2.ONE
				if chama:
					p.x = (p.x + 0.10 * sin(p.y * 5.0)) / (0.74 + 0.24 * p.y)
				var alfa := 1.0 - smoothstep(0.06,0.98,p.length())
				imagem.set_pixel(x,y,Color(1,1,1,alfa))
		imagem.generate_mipmaps()
		texturas[chama] = ImageTexture.create_from_image(imagem)
	return texturas[chama]
