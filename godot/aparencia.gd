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
