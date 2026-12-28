extends RefCounted

# Paletas e proporções de villModel e hatSetup no jogo web.
const CORES = {
	"Shirt": ["8a6a45","a8875a","6f7a45","9a4a32","55657a","c9b48a","7a5a6a","4f6a5a"],
	"Skin": ["dba182","c58b63","a86b45","7a4a2a"],
	"Hair": ["2a1a10","5a3a1a","d9b45a","8a2a1a","1a1a1a"],
	"Pants": ["4a3a2a","5a4632","3a3a30","6a5a40","45403a"]
}

const Corpos = preload("res://corpos.gd")
const Gestos = preload("res://gestos.gd")

# 4F: o cabelo do idoso, uma cor fora do sorteio (posição 5 da paleta do cabelo).
const GRISALHO = "b8b3a8"
const COR_GRISALHA := 5

# Um material por combinação de cores, dividido por quem tem a mesma. A imagem de 8 pontos leva a cor de cada parte
# (na ordem de CORES) e branco no resto, que são as peças de cor fixa do corpo (corpos.gd).
static var materiais := {}

static func tinta(cores: int) -> StandardMaterial3D:
	if not materiais.has(cores):
		var imagem := Image.create_empty(Corpos.PONTOS_DA_PALETA, 1, false, Image.FORMAT_RGBA8)
		imagem.fill(Color.WHITE)
		for i in CORES.size():
			imagem.set_pixel(i, 0, Color(cor_da_parte(cores, i)))
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(imagem)
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.85
		material.metallic_specular = 0.15
		material.detail_enabled = true
		material.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
		material.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		material.detail_albedo = trama()
		materiais[cores] = material
	return materiais[cores]

# O grão do tecido: fios cruzados e manchas leves, uma imagem só pra vila toda.
static var fios: ImageTexture

static func trama() -> ImageTexture:
	if fios == null:
		var sorte := RandomNumberGenerator.new()
		sorte.seed = 4
		var manchas := FastNoiseLite.new()
		manchas.seed = 4
		manchas.frequency = 0.05
		var imagem := manchas.get_seamless_image(128, 128)
		imagem.convert(Image.FORMAT_RGB8)
		for y in 128:
			for x in 128:
				var fio := 0.5 + 0.25 * sin(TAU * x / 4.0) + 0.25 * sin(TAU * y / 4.0)
				var v := 0.80 + 0.12 * imagem.get_pixel(x, y).r + 0.10 * fio + sorte.randf_range(-0.05, 0.05)
				imagem.set_pixel(x, y, Color(v, v, v))
		imagem.generate_mipmaps()
		fios = ImageTexture.create_from_image(imagem)
	return fios

static func cor_da_parte(cores: int, i: int) -> String:
	var k := cores >> (3 * i) & 7
	var nome: String = CORES.keys()[i]
	return GRISALHO if nome == "Hair" and k == COR_GRISALHA else CORES[nome][k]

static func corpo_de(corpo: Node3D) -> MeshInstance3D:
	return corpo.get_node("RootNode/HumanArmature/Skeleton3D/BaseHuman")

static func envelhecer(corpo: Node3D) -> void:
	var desvio := 3 * CORES.keys().find("Hair")
	corpo.set_meta("cores", (corpo.get_meta("cores", 0) & ~(7 << desvio)) | (COR_GRISALHA << desvio))
	vestir_corpo(corpo, corpo.get_meta("mulher", false), false, true)

# chapeu: -1 sorteia (figurantes da tela inicial). Na vila, o chapéu é o uniforme do ofício (4A, oficios.gd).
static func aplicar(corpo: Node3D, variante: int, chapeu_fixo := -1) -> void:
	corpo.set_meta("variante", variante)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = variante
	corpo.scale = Vector3.ONE * 0.332 * 1.25 * sorte.randf_range(0.94, 1.06)
	# Na ordem em que as partes vinham no modelo antigo: cada pessoa continua com as cores de sempre.
	var cores := 0
	for nome in ["Shirt", "Skin", "Pants", "Hair"]:
		cores |= sorte.randi_range(0, CORES[nome].size() - 1) << (3 * CORES.keys().find(nome))
	var estilo := sorte.randf()
	corpo.set_meta("cores", cores)
	var player: AnimationPlayer = corpo.get_node("AnimationPlayer")
	aliviar(player)
	vestir_corpo(corpo, false)
	vestir(corpo, chapeu_fixo if chapeu_fixo >= 0 else (1 if estilo < 0.32 else 2 if estilo < 0.52 else 3 if estilo < 0.7 else 0))
	player.get_animation("Man_Idle").loop_mode = Animation.LOOP_LINEAR
	player.play("Man_Idle")
	player.seek(sorte.randf_range(0, 2), true)

# O clipe de sentar é o de uma cadeira, e não há cadeira: na praça e em volta da auréola todo mundo parecia sentado no ar
# (rodada 4 da praça nova). O corpo desce até o chão, os joelhos sobem e os pés vão pra frente. O clipe começa em pé e
# repete a cada 8 s: o começo dele fica com a pose já sentada, senão a pessoa levantava e sentava de novo a cada volta.
const JA_SENTADO := 0.5
const DESCE_SENTADO := 0.96
const COXA := 20.0
const CANELA := -69.0
const PE_SENTADO := Vector3(0.30, 0.054, 1.28)

static func sentar_no_chao(player: AnimationPlayer) -> void:
	var clipe := player.get_animation("Man_Sitting")
	for t in clipe.get_track_count():
		var sentado: Variant = clipe.position_track_interpolate(t, JA_SENTADO) if clipe.track_get_type(t) == Animation.TYPE_POSITION_3D else clipe.rotation_track_interpolate(t, JA_SENTADO)
		for k in clipe.track_get_key_count(t):
			if clipe.track_get_key_time(t, k) < JA_SENTADO:
				clipe.track_set_key_value(t, k, sentado)
	var ossos: Skeleton3D = player.get_node(player.root_node).find_children("*", "Skeleton3D", true, false)[0]
	# As contas são no espaço do modelo (Y pra cima, Z pra frente), nas medidas do glb.
	var no_modelo := Transform3D()
	var no: Node = ossos
	while no != player.get_parent():
		if no is Node3D:
			no_modelo = no.transform * no_modelo
		no = no.get_parent()
	var do_modelo := no_modelo.affine_inverse()
	var raiz := ossos.get_bone_rest(0)
	var trilha := func(osso: String, tipo: int) -> int:
		for t in clipe.get_track_count():
			if clipe.track_get_type(t) == tipo and clipe.track_get_path(t).get_concatenated_subnames() == osso:
				return t
		return -1
	var no_osso := func(d: Vector3) -> Vector3: return raiz.basis.inverse() * (do_modelo.basis * d)
	var corpo: int = trilha.call("Body", Animation.TYPE_POSITION_3D)
	for k in clipe.track_get_key_count(corpo):
		clipe.track_set_key_value(corpo, k, clipe.track_get_key_value(corpo, k) + no_osso.call(Vector3.DOWN * DESCE_SENTADO))
	var eixo := do_modelo.basis.orthonormalized() * Vector3.RIGHT
	var tronco := raiz.basis.get_rotation_quaternion() * (clipe.track_get_key_value(trilha.call("Body", Animation.TYPE_ROTATION_3D), 0) as Quaternion)
	for lado in [".L", ".R"]:
		var coxa: int = trilha.call("UpperLeg" + lado, Animation.TYPE_ROTATION_3D)
		var canela: int = trilha.call("LowerLeg" + lado, Animation.TYPE_ROTATION_3D)
		var coxa_antes: Quaternion = tronco * (clipe.track_get_key_value(coxa, 0) as Quaternion)
		var canela_antes: Quaternion = coxa_antes * (clipe.track_get_key_value(canela, 0) as Quaternion)
		var coxa_nova := Quaternion(eixo, deg_to_rad(-COXA)) * coxa_antes
		var canela_nova := Quaternion(eixo, deg_to_rad(CANELA)) * canela_antes
		for par in [[coxa, tronco.inverse() * coxa_nova], [canela, coxa_nova.inverse() * canela_nova]]:
			while clipe.track_get_key_count(par[0]) > 1:
				clipe.track_remove_key(par[0], 1)
			clipe.track_set_key_value(par[0], 0, par[1])
		var pe: int = trilha.call("Foot" + lado, Animation.TYPE_POSITION_3D)
		clipe.track_set_key_value(pe, 0, no_osso.call(PE_SENTADO * Vector3(1.0 if lado == ".L" else -1.0, 1, 1)))

# As mãos novas são uma peça só, presa na palma: as trilhas dos dedos e dos alvos dos joelhos não mexem em nada, e o
# processador fazia essa conta por pessoa em todo quadro. Os clipes são divididos por todos; sai uma vez só.
const SEM_USO := ["MiddleHand", "Fingers", "Thumb1", "Thumb2", "PoleTarget"]
static var aliviado := false

static func aliviar(player: AnimationPlayer) -> void:
	if aliviado:
		return
	aliviado = true
	sentar_no_chao(player)
	for nome in player.get_animation_list():
		var clipe := player.get_animation(nome)
		for i in range(clipe.get_track_count() - 1, -1, -1):
			if clipe.track_get_path(i).get_concatenated_subnames().get_slice(".", 0) in SEM_USO:
				clipe.remove_track(i)
	Gestos.criar(player)

# --- 4F · Homem, mulher, criança e velho -----------------------------------------------------------

# Uma malha por tipo de corpo, dividida por todos (corpos.gd). Trocar de corpo é só trocar a malha: nenhum nó novo.
static var corpos := {}

# barriga: 0 sem, 1 a 3 os estágios da gravidez.
static func vestir_corpo(corpo: Node3D, mulher: bool, crianca := false, idoso := false, barriga := 0) -> void:
	corpo.set_meta("mulher", mulher)
	var parte := corpo_de(corpo)
	var tipo := ("menina" if mulher else "menino") if crianca else ("velha" if mulher else "velho") if idoso else "mulher" if mulher else "homem"
	# Metade dos homens tem barba e metade das mulheres usa coque; é sempre o mesmo pra mesma pessoa.
	var corte: int = (absi(corpo.get_meta("variante", 0)) >> 3) & 1 if tipo in ["homem", "mulher"] else 0
	var malha := malha_de(parte.skin, tipo, corte, barriga)
	if parte.mesh != malha:
		for i in parte.get_surface_override_material_count():
			parte.set_surface_override_material(i, null)
		parte.mesh = malha
	parte.set_surface_override_material(0, tinta(corpo.get_meta("cores", 0)))

static func malha_de(skin: Skin, tipo: String, corte := 0, barriga := 0) -> ArrayMesh:
	var chave := "%s%d%d" % [tipo, corte, barriga]
	if not corpos.has(chave):
		corpos[chave] = Corpos.malha(ossos_de(skin), tipo, corte, barriga)
	return corpos[chave]

# Todos os corpos de uma vez, atrás da tela de carregamento: cada um leva uns 10 ms, que seriam um tranco no
# primeiro bebê ou na primeira gravidez.
static func preparar_corpos() -> void:
	var modelo: Node3D = preload("res://modelos/aldeao.glb").instantiate()
	var skin := corpo_de(modelo).skin
	for tipo in ["homem", "mulher", "menino", "menina", "velho", "velha"]:
		for corte in (2 if tipo in ["homem", "mulher"] else 1):
			for barriga in (4 if tipo == "mulher" else 1):
				malha_de(skin, tipo, corte, barriga)
	modelo.free()

static func ossos_de(skin: Skin) -> Dictionary:
	var ossos := {}
	for i in skin.get_bind_count():
		ossos[String(skin.get_bind_name(i))] = i
	return ossos

# 0 sem chapéu, 1 palha, 2 boné, 3 gorro, 4 lenço amarrado. Troca o que estava na cabeça.
static func vestir(corpo: Node3D, estilo: int) -> void:
	if corpo.get_meta("estilo", 0) != 0:
		for encaixe in corpo.find_children("Chapeu", "BoneAttachment3D", true, false):
			encaixe.free()
	corpo.set_meta("estilo", estilo)
	if estilo != 0:
		chapeu(corpo, corpo.find_children("*", "Skeleton3D", true, false)[0], estilo)

# Uma malha por peça de chapéu, dividida por todos os aldeões.
static var pecas := {}

static func cilindro(topo: float, base: float, altura: float) -> CylinderMesh:
	var chave := Vector3(topo, base, altura)
	if not pecas.has(chave):
		var malha := CylinderMesh.new()
		malha.radial_segments = 12
		malha.rings = 0
		malha.top_radius = topo
		malha.bottom_radius = base
		malha.height = altura
		pecas[chave] = malha
	return pecas[chave]

static func parte(pai: Node3D, malha: PrimitiveMesh, cor: String, posicao: Vector3) -> void:
	var item := MeshInstance3D.new()
	if malha.material == null:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(cor)
		# A mesma trama da roupa, mais aberta: palha e lã em vez de plástico liso.
		material.albedo_texture = trama()
		material.uv1_scale = Vector3(5, 2, 1)
		material.roughness = 0.85
		material.metallic_specular = 0.15
		malha.material = material
	item.mesh = malha
	item.position = posicao
	pai.add_child(item)

static func chapeu(corpo: Node3D, esqueleto: Skeleton3D, estilo: int) -> void:
	var osso := esqueleto.find_bone("Head")
	var encaixe := BoneAttachment3D.new()
	encaixe.name = "Chapeu"
	esqueleto.add_child(encaixe)
	encaixe.bone_idx = osso
	var topo := Node3D.new()
	encaixe.add_child(topo)
	# Compensa os eixos do osso em repouso sem cancelar o movimento da cabeça.
	topo.basis = (esqueleto.global_basis * esqueleto.get_bone_global_rest(osso).basis).inverse() * corpo.global_basis
	if estilo == 1:
		parte(topo, cilindro(0.82,0.86,0.07), "d8b86a", Vector3(0,0.58,0.04))
		parte(topo, cilindro(0.4,0.46,0.42), "d8b86a", Vector3(0,0.8,0.02))
		parte(topo, cilindro(0.47,0.47,0.1), "8a3a2a", Vector3(0,0.64,0.02))
		return
	if estilo == 4:
		# Lenço do pedreiro: pano justo na cabeça, faixa na testa e o nó atrás com duas pontas.
		if not pecas.has("lenco"):
			pecas.lenco = SphereMesh.new()
			pecas.lenco.is_hemisphere = true
			pecas.lenco.radial_segments = 14
			pecas.lenco.rings = 6
			pecas.lenco.radius = 0.53
			pecas.lenco.height = 0.44
		parte(topo, pecas.lenco, "6d7a8c", Vector3(0,0.50,-0.02))
		topo.get_child(0).scale = Vector3(1,1,1.08)
		parte(topo, cilindro(0.535,0.545,0.13), "4d586a", Vector3(0,0.50,-0.02))
		topo.get_child(1).scale = Vector3(1,1,1.08)
		parte(topo, cilindro(0.09,0.09,0.16), "4d586a", Vector3(0,0.47,-0.62))
		topo.get_child(2).rotation.z = PI / 2
		for lado in [-1.0, 1.0]:
			parte(topo, cilindro(0.05,0.14,0.36), "4d586a", Vector3(0.09 * lado,0.30,-0.66))
			topo.get_child(topo.get_child_count() - 1).rotation = Vector3(-0.25, 0, 0.30 * lado)
		return
	var bone := estilo == 2
	if not pecas.has(bone):
		var nova := SphereMesh.new()
		nova.is_hemisphere = true
		nova.radial_segments = 14
		nova.rings = 6
		nova.radius = 0.5 if bone else 0.52
		nova.height = 0.425 if bone else 0.546
		pecas[bone] = nova
	var copa: SphereMesh = pecas[bone]
	parte(topo, copa, "7a4a2a" if bone else "a8875a", Vector3(0,0.53,0) if bone else Vector3(0,0.46,-0.04))
	topo.get_child(0).scale = Vector3(1,1,1.05) if bone else Vector3(1.05,1,1.1)
	if bone:
		if not pecas.has("aba"):
			pecas.aba = BoxMesh.new()
			pecas.aba.size = Vector3(0.5,0.06,0.3)
		parte(topo, pecas.aba, "7a4a2a", Vector3(0,0.55,0.48))
	else:
		parte(topo, cilindro(0,0.3,0.55), "a8875a", Vector3(0,0.3,-0.48))
		topo.get_child(1).rotation.x = -1.9
