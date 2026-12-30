extends RefCounted

# O contorno turquesa dos prédios que dá pra melhorar (Jean e GPTÉCO, 29 dez), só com o cinzel na mão. Cada desenho de prédio
# ganha uma casca: a malha dele sem quinas soltas e com menos triângulos, que o sombreador engrossa na tela e mostra só por
# trás. Uma casca por desenho, em lote: cem casas custam uma chamada a mais, e o prédio mesmo não é tocado.
const Construcoes = preload("res://construcoes_modelo.gd")
const TINTA := preload("res://contorno.gdshader")
# A casca fica com o primeiro nível simplificado que tem até isto de triângulos (ou o menor deles). A da prévia, uma por vez,
# pode ser mais fiel.
const TRIANGULOS := 1500
const NA_PREVIA := 4000
# Pontos mais perto que isto viram um só (metros).
const JUNTAR := 0.01

# Desenho -> malha. Vale pra sessão toda.
static var cascas := {}
static var material: ShaderMaterial

var vila: Node3D
# Desenho -> MultiMeshInstance3D.
var lotes := {}
# O que está na tela: [[desenho, pose, força]].
var agora := []

func _init(cena: Node3D) -> void:
	vila = cena

static func tinta() -> ShaderMaterial:
	if material == null:
		material = ShaderMaterial.new()
		material.shader = TINTA
		# Depois da prévia (previa_melhoria.gd), que esconde o lado de dentro da casca.
		material.render_priority = 4
		var halo := material.duplicate()
		halo.render_priority = 3
		halo.set_shader_parameter("largura", Vector2(9.0, 15.0))
		halo.set_shader_parameter("cobre", Vector2(0.22, 0.4))
		material.next_pass = halo
	return material

# A pose do desenho em metros do mundo, sem a escala do nó.
static func pose_de(n: Node3D) -> Transform3D:
	return Transform3D(n.global_transform.basis.orthonormalized(), n.global_position)

# `lista`: [[desenho, pose, força]]; a força vai de 0 (suave) a 1 (debaixo da mão). O desenho já tem casca (`casca_de`).
func mostrar(lista: Array, luz: float) -> void:
	tinta().set_shader_parameter("luz", luz)
	tinta().next_pass.set_shader_parameter("luz", luz)
	if lista == agora:
		return
	agora = lista
	var grupos := {}
	for item in lista:
		grupos.get_or_add(item[0], []).append(item)
	for desenho in lotes:
		if not grupos.has(desenho):
			lotes[desenho].multimesh.visible_instance_count = 0
	for desenho in grupos:
		if not lotes.has(desenho):
			lotes[desenho] = lote(cascas[desenho])
		var mm: MultiMesh = lotes[desenho].multimesh
		var deles: Array = grupos[desenho]
		if deles.size() > mm.instance_count:
			mm.instance_count = nearest_po2(deles.size())
		mm.visible_instance_count = deles.size()
		for i in deles.size():
			mm.set_instance_transform(i, deles[i][1])
			mm.set_instance_custom_data(i, Color(deles[i][2], 0, 0, 0))

func lote(malha: Mesh) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malha
	var no := MultiMeshInstance3D.new()
	no.name = "ContornoDasMelhorias"
	no.multimesh = mm
	no.material_override = tinta()
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vila.add_child(no, true)
	return no

# O prédio como está de pé agora, pelo tipo dele: quem tem melhoria pra fazer ainda está no desenho inicial.
static func casca_de(tipo: String, n: Node3D) -> String:
	if not cascas.has(tipo):
		var partes := []
		for parte: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if parte.mesh != null and not parte.has_meta("estoque") and parte.name != &"BrilhoDaNoite":
				var pose := parte.transform
				var pai := parte.get_parent()
				while pai != n:
					pose = pai.transform * pose
					pai = pai.get_parent()
				partes.append([parte.mesh, Transform3D(Basis.from_scale(n.scale), Vector3.ZERO) * pose])
		cascas[tipo] = casca(partes)
	return tipo

# As cascas de tudo que se melhora, atrás da tela de carregamento (aquecimento.gd): cada uma leva uns 10 ms, e na primeira vez que
# o cinzel saísse daria um tranco.
static func preparar(construcao) -> void:
	for nivel in construcao.MELHORIAS:
		var tipo: String = construcao.MELHORIAS[nivel].tipo
		if not cascas.has(tipo):
			var predio: Node3D = construcao.fichas[tipo].criar_modelo.call()
			predio.scale = Vector3.ONE * construcao.fichas[tipo].escala
			# Na árvore: é ao entrar nela que a casa ganha o desenho (visual.gd).
			construcao.vila.add_child(predio)
			casca_de(tipo, predio)
			predio.free()
		if nivel in Construcoes.MELHORADOS:
			casca_do_nivel(nivel)

# O desenho melhorado (construcoes_modelo.MELHORADOS), pra prévia.
static func casca_do_nivel(nivel: String) -> String:
	if not cascas.has(nivel):
		cascas[nivel] = casca(Construcoes.malhas(nivel).values().map(func(m): return [m, Transform3D.IDENTITY]), NA_PREVIA)
	return nivel

static func casca(partes: Array, limite := TRIANGULOS) -> ArrayMesh:
	var numero := {}
	var pontos := PackedVector3Array()
	var normais := PackedVector3Array()
	var indices := PackedInt32Array()
	for par in partes:
		var malha: Mesh = par[0]
		var pose: Transform3D = par[1]
		for s in malha.get_surface_count():
			var dados := malha.surface_get_arrays(s)
			var v: PackedVector3Array = pose * (dados[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var qual := PackedInt32Array()
			for p in v:
				var chave := Vector3i((p / JUNTAR).round())
				if not numero.has(chave):
					numero[chave] = pontos.size()
					pontos.append(p)
					normais.append(Vector3.ZERO)
				qual.append(numero[chave])
			var ordem = dados[Mesh.ARRAY_INDEX]
			if ordem == null or ordem.is_empty():
				ordem = range(v.size())
			for t in range(0, ordem.size() - 2, 3):
				var a := qual[ordem[t]]
				var b := qual[ordem[t + 1]]
				var c := qual[ordem[t + 2]]
				if a == b or b == c or a == c:
					continue
				# No Godot a frente é a face no sentido do relógio.
				var n := (pontos[c] - pontos[a]).cross(pontos[b] - pontos[a])
				normais[a] += n
				normais[b] += n
				normais[c] += n
				indices.append_array([a, b, c])
	for i in normais.size():
		normais[i] = normais[i].normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pontos
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_INDEX] = indices
	var feita := ArrayMesh.new()
	feita.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if indices.size() <= limite * 3:
		return feita
	# Só o recorte importa: sai telha, tábua e moldura que não mudam ele.
	var menor := ImporterMesh.new()
	menor.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	menor.generate_lods(60.0, 0.0, [])
	for i in menor.get_surface_lod_count(0):
		arrays[Mesh.ARRAY_INDEX] = menor.get_surface_lod_indices(0, i)
		if arrays[Mesh.ARRAY_INDEX].size() <= limite * 3:
			break
	feita.clear_surfaces()
	feita.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return feita
