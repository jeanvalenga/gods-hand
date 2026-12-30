extends RefCounted

# Só os desenhos são agrupados. A raiz original segue selecionável, com lote e colisões próprios.
const SETOR := 32.0
var fontes := {}
var grupos := {}

class Grupo:
	var no := MultiMeshInstance3D.new()
	var itens := {}
	var mudou := false

	func _init(vila: Node3D, malha: Mesh) -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = malha
		no.multimesh = mm
		vila.add_child(no)

	func enviar() -> void:
		if not mudou:
			return
		mudou = false
		var mm := no.multimesh
		var n := itens.size()
		if n < 2:
			mm.visible_instance_count = 0
			for parte in itens:
				parte.show()
			return
		if n > mm.instance_count:
			mm.instance_count = nearest_po2(n)
		mm.visible_instance_count = n
		var i := 0
		for parte in itens:
			parte.hide()
			mm.set_instance_transform(i, itens[parte])
			i += 1

class Fonte:
	var parte: MeshInstance3D
	var grupo: Grupo
	var pose: Transform3D

	func retirar() -> void:
		if grupo:
			grupo.itens.erase(parte)
			grupo.mudou = true
			grupo = null
			if is_instance_valid(parte):
				parte.show()

func esquecer(objeto: Node3D) -> void:
	if fontes.has(objeto):
		fontes[objeto].retirar()
		fontes.erase(objeto)

func registrar(objeto: Node3D) -> void:
	var partes := objeto.find_children("*", "MeshInstance3D", true, false)
	if partes.size() != 1:
		return
	var f := Fonte.new()
	f.parte = partes[0]
	fontes[objeto] = f
	objeto.tree_exiting.connect(esquecer.bind(objeto), CONNECT_ONE_SHOT)

func atualizar(vila) -> void:
	for objeto: Node3D in fontes:
		var f: Fonte = fontes[objeto]
		if not is_instance_valid(f.parte):
			# Troca de modelo da casa (V).
			f.retirar()
			var partes := objeto.find_children("*", "MeshInstance3D", true, false)
			if partes.size() != 1:
				continue
			f.parte = partes[0]
		if not objeto.visible or objeto == vila.iluminado or objeto == vila.segurado or objeto == vila.tutu.carga \
				or objeto in vila.voos or objeto in vila.milagres.incendios or objeto == vila.construcao.cinzel.previa.predio \
				or f.parte.material_overlay or f.parte.material_override:
			f.retirar()
			continue
		var pose := f.parte.global_transform
		if f.grupo and f.pose == pose:
			continue
		f.retirar()
		f.pose = pose
		var setor := Vector2i(floori(pose.origin.x / SETOR), floori(pose.origin.z / SETOR))
		var setores: Dictionary = grupos.get_or_add(f.parte.mesh, {})
		if not setores.has(setor):
			setores[setor] = Grupo.new(vila, f.parte.mesh)
		f.grupo = setores[setor]
		f.grupo.itens[f.parte] = vila.global_transform.affine_inverse() * pose
		f.grupo.mudou = true
	for setores in grupos.values():
		for grupo in setores.values():
			grupo.enviar()

# Uma obra ainda precisa de uma superfície por trecho. Pronta, toda a rua usa o mesmo ladrilho.
static func unir_estrada(faixa: MeshInstance3D, piso: Material) -> void:
	if faixa.mesh.get_surface_count() <= 1:
		return
	var todas := SurfaceTool.new()
	for i in faixa.mesh.get_surface_count():
		todas.append_from(faixa.mesh, i, Transform3D.IDENTITY)
	faixa.mesh = todas.commit()
	faixa.set_surface_override_material(0, piso)
