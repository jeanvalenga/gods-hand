extends Node3D

# Somente a representação do material e dos estágios (2.2.5). A obra continua dona dos valores.
const Catalogo = preload("res://catalogo.gd")
const CORTE = preload("res://obra_corte.gdshader")
const COR_LAJE = Color("8f7f6c")
const COR_ANDAIME = Color("8a6a45")
const POSTE = 0.09
const CANTOS := [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
var quantidade := {}
var proximo_consumo := INF
# O entregue na última conferência (construcao.conferir).
var chegou := -1
var montes := {}

# Um material de corte por material original, compartilhado por todas as obras.
static var cortes := {}
static var caixa_unitaria: BoxMesh
static var disco_unitario: CylinderMesh
static var tinta_laje: StandardMaterial3D
static var tinta_andaime: StandardMaterial3D
var modelo: Node3D
var partes: Array[MeshInstance3D] = []
# Superfícies trocadas: [parte, índice, material de antes].
var trocas := []
var base := 0.0
var topo := 0.0
var corte := INF
var estagio := -1
var laje: MeshInstance3D
var andaime: Node3D

func _init(vila: Node3D, obra: Dictionary, ficha: Catalogo.Ficha) -> void:
	var raio := ficha.raio_mundo()
	name = "Canteiro"
	position = obra.alvo
	rotation.y = obra.modelo.rotation.y
	for tipo in obra.custo:
		if obra.custo[tipo] <= 0:
			continue
		var monte := MeshInstance3D.new()
		monte.name = tipo
		monte.visible = false
		add_child(monte)
		montes[tipo] = monte
		# Prolongar a direção oposta ao posto até a borda do lote girado.
		var posto: Vector3 = vila.rotinas.posto_de_obra(obra,2 if tipo == "madeira" else 1)
		var direcao := basis.inverse() * (position - posto)
		monte.position = direcao * (raio / maxf(absf(direcao.x),absf(direcao.z)))
		var solo = vila.solo_em(transform * monte.position)
		if solo != null:
			monte.position.y = solo.y - position.y
		monte.scale = Vector3.ONE * minf(1.0, raio * 0.65)
	montar_estagios(vila, obra.modelo, ficha)

# O modelo fica na escala do catálogo e só aparece do chão até a altura do andamento.
func montar_estagios(vila: Node3D, n: Node3D, ficha: Catalogo.Ficha) -> void:
	# Escala B: o canteiro fica no mundo (sem a escala do prédio); medidas em metros do mundo.
	var raio := ficha.raio_mundo()
	modelo = n
	var caixa := caixa_de(n)
	for parte: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if parte.mesh == null:
			continue
		partes.append(parte)
		for i in parte.mesh.get_surface_count():
			var antes := parte.get_surface_override_material(i)
			trocas.append([parte, i, antes])
			parte.set_surface_override_material(i, material_de_corte(parte.get_active_material(i)))
	base = caixa.position.y
	topo = caixa.end.y
	preparar_tintas()
	# Laje do tamanho da planta do prédio, sem passar do lote. Medir a planta já girada, antes de entrar na árvore.
	var lado := Vector2(minf(caixa.size.x + 0.3, raio * 2), minf(caixa.size.z + 0.3, raio * 2))
	var centro := Vector2(caixa.get_center().x, caixa.get_center().z)
	centro = centro.clamp(-Vector2.ONE * raio + lado * 0.5, Vector2.ONE * raio - lado * 0.5)
	laje = MeshInstance3D.new()
	laje.name = "Laje"
	laje.mesh = disco_unitario if ficha.redondo else caixa_unitaria
	laje.material_override = tinta_laje
	if ficha.cor_da_laje != COR_LAJE:
		# 3C: o campo em obra é terra arada, não laje.
		var terra := StandardMaterial3D.new()
		terra.albedo_color = ficha.cor_da_laje
		terra.roughness = 1.0
		laje.material_override = terra
	laje.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var minimo := INF
	var maximo := -INF
	# A planta inteira, não só os cantos: o chão pode ser mais alto no meio de um lado.
	for i in 49:
		var local: Vector2 = centro + Vector2(i % 7 - 3, i / 7 - 3) / 3.0 * lado * 0.5
		var solo = vila.solo_em(transform * Vector3(local.x, 0, local.y))
		if solo != null:
			minimo = minf(minimo, solo.y)
			maximo = maxf(maximo, solo.y)
	# Sem chão embaixo, vale a altura do próprio canteiro.
	var alto := (maximo if maximo != -INF else position.y) + 0.08
	var fundo := (minimo if minimo != INF else position.y) - 0.10
	laje.scale = Vector3(lado.x, alto - fundo, lado.y)
	laje.position = Vector3(centro.x, (alto + fundo) * 0.5 - position.y, centro.y)
	add_child(laje)
	# Andaime: postes finos nos cantos (e no meio dos lados compridos), um pouco acima das paredes.
	var pontos := CANTOS.duplicate()
	if ficha.redondo:
		# Em volta do prédio, sem passar do lote.
		pontos = range(8).map(func(k): return Vector2.from_angle(TAU * (k + 0.5) / 8))
	elif maxf(lado.x, lado.y) > 5.0:
		pontos += [Vector2(0, -1), Vector2(0, 1)] if lado.x > lado.y else [Vector2(-1, 0), Vector2(1, 0)]
	andaime = postes(centro, lado, base + (topo - base) * ficha.altura(Catalogo.FIM_DAS_PAREDES) + 0.6, pontos)
	andaime.visible = false
	add_child(andaime)

# A caixa do modelo em metros do mundo, sem o giro dele.
static func caixa_de(n: Node3D) -> AABB:
	var caixa := AABB()
	var primeira := true
	for parte: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		# O estoque na frente do armazém não é o prédio.
		if parte.mesh == null or parte.has_meta("estoque"):
			continue
		var local := parte.transform
		var pai := parte.get_parent()
		while pai != n:
			local = pai.transform * local
			pai = pai.get_parent()
		local = Transform3D(Basis.from_scale(n.scale), Vector3.ZERO) * local
		caixa = local * parte.get_aabb() if primeira else caixa.merge(local * parte.get_aabb())
		primeira = false
	return caixa

static func preparar_tintas() -> void:
	if caixa_unitaria != null:
		return
	caixa_unitaria = BoxMesh.new()
	disco_unitario = CylinderMesh.new()
	disco_unitario.top_radius = 0.5
	disco_unitario.bottom_radius = 0.5
	disco_unitario.height = 1.0
	tinta_laje = StandardMaterial3D.new()
	tinta_laje.albedo_color = COR_LAJE
	tinta_laje.roughness = 1.0
	tinta_andaime = StandardMaterial3D.new()
	tinta_andaime.albedo_color = COR_ANDAIME
	tinta_andaime.roughness = 0.9

static func postes(centro: Vector2, lado: Vector2, altura: float, pontos: Array) -> Node3D:
	var andaime_novo := Node3D.new()
	andaime_novo.name = "Andaime"
	var meio := lado * 0.5 + Vector2.ONE * 0.12
	for p in pontos:
		var poste := MeshInstance3D.new()
		poste.mesh = caixa_unitaria
		poste.material_override = tinta_andaime
		poste.scale = Vector3(POSTE, altura + 0.3, POSTE)
		poste.position = Vector3(centro.x + p.x * meio.x, (altura - 0.3) * 0.5, centro.y + p.y * meio.y)
		andaime_novo.add_child(poste)
	return andaime_novo

# Os mesmos postes em volta de uma casa pronta em reforma: nos cantos e no meio dos fundos (a porta é no +Z).
# Fica fora do nó da casa: não entra na colisão, no clique nem no realce dela.
static func andaime_da_reforma(casa: Node3D, ficha: Catalogo.Ficha) -> Node3D:
	preparar_tintas()
	var caixa := caixa_de(casa)
	var meio := caixa.get_center()
	var novo := postes(Vector2(meio.x, meio.z), Vector2(caixa.size.x, caixa.size.z),
		caixa.position.y + caixa.size.y * ficha.altura(Catalogo.FIM_DAS_PAREDES) + 0.6, CANTOS + [Vector2(0, -1)])
	novo.position = casa.position
	novo.rotation.y = casa.rotation.y
	return novo

# Mesma cor, textura e acabamento do material do modelo, com o corte de altura.
static func material_de_corte(original: Material) -> Material:
	# O que balança no prédio pronto (construcoes_modelo.gd) fica parado na obra.
	if original != null and original.has_meta("parado"):
		original = original.get_meta("parado")
	if not original is BaseMaterial3D:
		return original
	var m := original as BaseMaterial3D
	var chave := [m.albedo_color, m.albedo_texture, m.vertex_color_use_as_albedo, m.roughness, m.metallic_specular, m.uv1_scale, m.uv1_offset, m.emission_enabled]
	if not cortes.has(chave):
		var novo := ShaderMaterial.new()
		novo.shader = CORTE
		novo.set_shader_parameter("cor", Color(0, 0, 0, 0) if m.emission_enabled else m.albedo_color)
		if m.albedo_texture:
			novo.set_shader_parameter("textura", m.albedo_texture)
		novo.set_shader_parameter("cor_do_vertice", m.vertex_color_use_as_albedo)
		novo.set_shader_parameter("aspereza", m.roughness)
		novo.set_shader_parameter("especular", m.metallic_specular)
		novo.set_shader_parameter("escala_uv", Vector2(m.uv1_scale.x, m.uv1_scale.y))
		novo.set_shader_parameter("deslocamento_uv", Vector2(m.uv1_offset.x, m.uv1_offset.y))
		cortes[chave] = novo
	return cortes[chave]

# Altura do corte e andaime conforme o andamento. Só mexe no que mudou.
func avancar(ficha: Catalogo.Ficha, progresso: float) -> void:
	var novo := snappedf(modelo.global_position.y + base + (topo - base) * ficha.altura(progresso), 0.005)
	if novo != corte:
		corte = novo
		for parte in partes:
			parte.set_instance_shader_parameter("corte", corte)
	var e := Catalogo.Ficha.estagio(progresso)
	if e != estagio:
		estagio = e
		andaime.visible = e != Catalogo.FUNDACAO and ficha.andaime

# Prédio pronto: volta o material original. Laje e andaime saem com o canteiro.
func concluir() -> void:
	for t in trocas:
		if is_instance_valid(t[0]):
			t[0].set_surface_override_material(t[1], t[2])
	trocas.clear()
	partes.clear()

# Compila o shader de corte antes da primeira obra: um ponto quase invisível na frente da câmera por dois quadros.
static func aquecer(camera: Camera3D) -> void:
	if camera == null or not camera.is_inside_tree():
		return
	var ponto := MeshInstance3D.new()
	ponto.name = "AquecerCorte"
	var malha := QuadMesh.new()
	malha.size = Vector2.ONE * 0.001
	ponto.mesh = malha
	var base_casa := StandardMaterial3D.new()
	base_casa.vertex_color_use_as_albedo = true
	ponto.material_override = material_de_corte(base_casa)
	ponto.position = Vector3(0, 0, -0.5)
	camera.add_child(ponto)
	ponto.set_instance_shader_parameter("corte", -100000.0)
	var arvore := camera.get_tree()
	await arvore.process_frame
	await arvore.process_frame
	await arvore.process_frame
	if is_instance_valid(ponto):
		ponto.queue_free()

static func consumido(o: Dictionary, tipo: String) -> int:
	# A folga é do arredondamento: parada no fim do material, a obra gastou a última unidade inteira.
	return floori(o.custo[tipo] * o.feito / o.total + 0.0001)

static func restante(o: Dictionary, tipo: String) -> int:
	return maxi(0, o.entregue[tipo] - consumido(o,tipo))

# Chamado na entrega, na restauração ou ao cruzar o próximo consumo inteiro.
func atualizar(o: Dictionary, lenha) -> void:
	proximo_consumo = INF
	for tipo in montes:
		var custo: int = o.custo[tipo]
		var usado := consumido(o,tipo)
		if usado < custo:
			proximo_consumo = minf(proximo_consumo, (usado + 1 - 0.0001) * o.total / custo)
		var qtd := restante(o,tipo)
		if quantidade.get(tipo,-1) == qtd:
			continue
		quantidade[tipo] = qtd
		var monte: MeshInstance3D = montes[tipo]
		monte.visible = qtd > 0
		if qtd > 0:
			var nivel := clampi(ceili(4.0*qtd/custo),1,4)
			monte.mesh = lenha.modelo(nivel) if tipo == "madeira" else lenha.modelo_pedra(nivel)
