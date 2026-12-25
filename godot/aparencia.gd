extends RefCounted

# Paletas e proporções de villModel e hatSetup no jogo web.
const CORES = {
	"Shirt": ["8a6a45","a8875a","6f7a45","9a4a32","55657a","c9b48a","7a5a6a","4f6a5a"],
	"Skin": ["f1c9a5","d9a27a","a86b45","7a4a2a"],
	"Hair": ["2a1a10","5a3a1a","d9b45a","8a2a1a","1a1a1a"],
	"Pants": ["4a3a2a","5a4632","3a3a30","6a5a40","45403a"]
}

# Compartilhar cada combinação de material e cor em vez de duplicá-la por morador.
static var materiais := {}

# 4F: o cabelo do idoso, uma cor fora do sorteio (posição 5 da paleta do cabelo).
const GRISALHO = "d2cec4"
const COR_GRISALHA := 5

static func envelhecer(corpo: Node3D) -> void:
	var parte: MeshInstance3D = corpo.get_node("RootNode/HumanArmature/Skeleton3D/BaseHuman")
	for i in parte.mesh.get_surface_count():
		var base := parte.mesh.surface_get_material(i) as StandardMaterial3D
		if base == null or base.resource_name != "Hair":
			continue
		var tons: Dictionary = materiais.get_or_add(base, {})
		if not tons.has(COR_GRISALHA):
			var material := base.duplicate() as StandardMaterial3D
			material.albedo_color = Color(GRISALHO)
			tons[COR_GRISALHA] = material
		parte.set_surface_override_material(i, tons[COR_GRISALHA])
	var desvio := 3 * CORES.keys().find("Hair")
	corpo.set_meta("cores", (corpo.get_meta("cores", 0) & ~(7 << desvio)) | (COR_GRISALHA << desvio))

# chapeu: -1 sorteia (figurantes da tela inicial). Na vila, o chapéu é o uniforme do ofício (4A, oficios.gd).
static func aplicar(corpo: Node3D, variante: int, chapeu_fixo := -1) -> void:
	corpo.set_meta("variante", variante)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = variante
	corpo.scale = Vector3.ONE * 0.332 * 1.25 * sorte.randf_range(0.94, 1.06)
	var cores := 0
	for parte: MeshInstance3D in corpo.find_children("*", "MeshInstance3D"):
		for i in parte.mesh.get_surface_count():
			var base := parte.mesh.surface_get_material(i) as StandardMaterial3D
			if not base or not CORES.has(base.resource_name):
				continue
			var opcoes: Array = CORES[base.resource_name]
			var indice := sorte.randi_range(0, opcoes.size()-1)
			cores |= indice << (3 * CORES.keys().find(String(base.resource_name)))
			var tons: Dictionary = materiais.get_or_add(base, {})
			if not tons.has(indice):
				var material := base.duplicate() as StandardMaterial3D
				material.albedo_color = Color(opcoes[indice])
				tons[indice] = material
			parte.set_surface_override_material(i, tons[indice])
	var estilo := sorte.randf()
	corpo.set_meta("cores", cores)
	vestir(corpo, chapeu_fixo if chapeu_fixo >= 0 else (1 if estilo < 0.32 else 2 if estilo < 0.52 else 3 if estilo < 0.7 else 0))
	var player: AnimationPlayer = corpo.get_node("AnimationPlayer")
	player.get_animation("Man_Idle").loop_mode = Animation.LOOP_LINEAR
	player.play("Man_Idle")
	player.seek(sorte.randf_range(0, 2), true)

# --- 4B · Mulheres e crianças ----------------------------------------------------------------------

# O mesmo boneco com outra malha: o cabelo comprido entra na parte "Hair" e a saia na "Shirt", com os pesos dos
# ossos de sempre. Nada de nó novo por pessoa: mulher custa o mesmo que homem por quadro. A criança é o corpo menor
# (familias.gd) com a cabeça um pouco maior. Tudo trocável pela arte do Higgsfield.
# As medidas estão no espaço da malha importada: x de lado, y para as costas, z para cima; 1 = 2,6 no corpo.
static var corpos := {}
const CABECA_DE_CRIANCA := 1.28
const PESCOCO := Vector3(0, 0.02, 0.704)

static func vestir_corpo(corpo: Node3D, mulher: bool, crianca := false) -> void:
	var parte: MeshInstance3D = corpo.get_node("RootNode/HumanArmature/Skeleton3D/BaseHuman")
	if not corpos.has(0):
		corpos[0] = parte.mesh
	var chave := int(mulher) + 2 * int(crianca)
	if not corpos.has(chave):
		corpos[chave] = malha_do_corpo(corpos[0], parte.skin, mulher, crianca)
	if parte.mesh == corpos[chave]:
		return
	var tons := []
	for i in parte.mesh.get_surface_count():
		tons.append(parte.get_surface_override_material(i))
	parte.mesh = corpos[chave]
	for i in tons.size():
		parte.set_surface_override_material(i, tons[i])

static func malha_do_corpo(base: ArrayMesh, skin: Skin, mulher: bool, crianca: bool) -> ArrayMesh:
	var ossos := ossos_de(skin)
	var extras := {}
	if mulher:
		# Cada peça em duas versões: a cheia e a simples, que os níveis de longe usam.
		extras = {"Hair": [cabelo_comprido(ossos), cabelo_comprido(ossos, true)], "Shirt": [saia(ossos), saia(ossos, true)]}
	var nova := ArrayMesh.new()
	for s in base.get_surface_count():
		var a := base.surface_get_arrays(s)
		# Sem mapa de relevo: a tangente não faz falta e as peças novas não a têm.
		a[Mesh.ARRAY_TANGENT] = null
		var material := base.surface_get_material(s)
		var lods := {}
		for lod in RenderingServer.mesh_get_surface(base.get_rid(), s).get("lods", []):
			lods[lod.edge_length] = indices_do_lod(lod)
		if extras.has(material.resource_name):
			for simples in (1 if lods.is_empty() else 2):
				var extra: Array = extras[material.resource_name][simples]
				var inicio: int = a[Mesh.ARRAY_VERTEX].size()
				var mais := PackedInt32Array()
				for i in extra[Mesh.ARRAY_INDEX]:
					mais.append(inicio + i)
				for tipo in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
					a[tipo].append_array(extra[tipo])
				if simples == 0:
					a[Mesh.ARRAY_INDEX].append_array(mais)
				else:
					for k in lods:
						lods[k].append_array(mais)
		if crianca:
			var pontos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in pontos.size():
				var peso := 0.0
				for j in 4:
					if a[Mesh.ARRAY_BONES][4 * i + j] == ossos["Head"]:
						peso += a[Mesh.ARRAY_WEIGHTS][4 * i + j]
				pontos[i] = PESCOCO + (pontos[i] - PESCOCO) * lerpf(1.0, CABECA_DE_CRIANCA, peso)
			a[Mesh.ARRAY_VERTEX] = pontos
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
		nova.surface_set_material(s, material)
	return nova

static func indices_do_lod(lod: Dictionary) -> PackedInt32Array:
	var dados: PackedByteArray = lod.index_data
	var indices := PackedInt32Array()
	indices.resize(dados.size() / 2)
	for i in indices.size():
		indices[i] = dados.decode_u16(2 * i)
	return indices

static func ossos_de(skin: Skin) -> Dictionary:
	var ossos := {}
	for i in skin.get_bind_count():
		ossos[String(skin.get_bind_name(i))] = i
	return ossos

# Da testa pra trás, até os ombros. A ponta acompanha o tronco, então não atravessa as costas quando ele se vira.
static func cabelo_comprido(ossos: Dictionary, simples := false) -> Array:
	var aneis := []
	var n := 4 if simples else 7
	# altura, meio (y), raio de lado, raio pra trás, quanto segue a cabeça
	for r in [[0.952, 0.05, 0.045, 0.06, 1.0], [0.915, 0.05, 0.095, 0.115, 1.0], [0.84, 0.055, 0.12, 0.14, 1.0],
			[0.72, 0.06, 0.125, 0.14, 1.0], [0.6, 0.075, 0.13, 0.115, 0.6], [0.48, 0.09, 0.115, 0.085, 0.2]]:
		if simples and r[0] in [0.952, 0.72]:
			continue
		var pontos := []
		for dentro in [false, true]:
			for i in n:
				var angulo := lerpf(-1.95, 1.95, float(n - 1 - i if dentro else i) / (n - 1))
				var sobra := 0.025 if dentro else 0.0
				pontos.append(Vector3(sin(angulo) * (r[2] - sobra), r[1] + cos(angulo) * (r[3] - sobra), r[0]))
		aneis.append({pontos = pontos, pesos = func(_p): return {ossos["Head"]: r[4], ossos["Torso"]: 1.0 - r[4]}})
	return tubo(aneis, true, true)

# Da cintura até abaixo do joelho. Embaixo, cada lado acompanha a perna dele.
static func saia(ossos: Dictionary, simples := false) -> Array:
	var aneis := []
	var n := 7 if simples else 14
	for r in [[0.15, 0.03, 0.15, 0.12, 0.0], [0.06, 0.04, 0.178, 0.155, 0.0], [-0.06, 0.04, 0.188, 0.165, 0.25], [-0.22, 0.03, 0.203, 0.175, 0.7], [-0.43, 0.03, 0.235, 0.195, 0.8]]:
		if simples and r[0] in [0.15, -0.06]:
			continue
		var pontos := []
		for i in n:
			var angulo := TAU * i / n
			pontos.append(Vector3(sin(angulo) * r[2], r[1] + cos(angulo) * r[3], r[0]))
		var pesos := func(p: Vector3):
			var lado := clampf(p.x / r[2], -1.0, 1.0)
			var perna: float = r[4]
			return {ossos["Hips"]: 1.0 - perna, ossos["UpperLeg.L"]: perna * (0.5 + 0.5 * lado), ossos["UpperLeg.R"]: perna * (0.5 - 0.5 * lado)}
		aneis.append({pontos = pontos, pesos = pesos})
	return tubo(aneis, false, false)

# Liga anéis de cima pra baixo. Devolve os arrays de uma malha, com os normais suaves.
static func tubo(aneis: Array, tampa_em_cima: bool, tampa_embaixo: bool) -> Array:
	var vertices := PackedVector3Array()
	var ossos := PackedInt32Array()
	var pesos := PackedFloat32Array()
	var indices := PackedInt32Array()
	var n: int = aneis[0].pontos.size()
	for anel in aneis:
		for p in anel.pontos:
			vertices.append(p)
			var quais: Dictionary = anel.pesos.call(p)
			var lista := quais.keys()
			for j in 4:
				ossos.append(lista[j] if j < lista.size() else 0)
				pesos.append(quais[lista[j]] if j < lista.size() else 0.0)
	for k in aneis.size() - 1:
		for i in n:
			var a := k * n + i
			var b := k * n + (i + 1) % n
			indices.append_array([a, a + n, b, b, a + n, b + n])
	# As tampas ligam a borda de fora à de dentro (o anel do cabelo dá a volta pelos dois lados).
	var ultimo := (aneis.size() - 1) * n
	for i in n / 2 - 1:
		if tampa_em_cima:
			indices.append_array([i, i + 1, n - 1 - i, i + 1, n - 2 - i, n - 1 - i])
		if tampa_embaixo:
			indices.append_array([ultimo + i, ultimo + n - 1 - i, ultimo + i + 1, ultimo + i + 1, ultimo + n - 1 - i, ultimo + n - 2 - i])
	var normais := PackedVector3Array()
	normais.resize(vertices.size())
	for t in range(0, indices.size(), 3):
		var a := vertices[indices[t]]
		var normal := (vertices[indices[t + 2]] - a).cross(vertices[indices[t + 1]] - a)
		for j in 3:
			normais[indices[t + j]] += normal
	for i in normais.size():
		normais[i] = normais[i].normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_BONES] = ossos
	arrays[Mesh.ARRAY_WEIGHTS] = pesos
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays

# 0 sem chapéu, 1 palha, 2 boné, 3 gorro. Troca o que estava na cabeça.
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
	parte(topo, copa, "7a4a2a" if bone else "a8875a", Vector3(0,0.42,0) if bone else Vector3(0,0.36,-0.04))
	topo.get_child(0).scale = Vector3(1,1,1.05) if bone else Vector3(1.05,1,1.1)
	if bone:
		if not pecas.has("aba"):
			pecas.aba = BoxMesh.new()
			pecas.aba.size = Vector3(0.5,0.06,0.3)
		parte(topo, pecas.aba, "7a4a2a", Vector3(0,0.44,0.48))
	else:
		parte(topo, cilindro(0,0.3,0.55), "a8875a", Vector3(0,0.2,-0.48))
		topo.get_child(1).rotation.x = -1.9
