extends Node3D

# Varredura, rodada 4 · A placa de vídeo prepara cada tipo de desenho na primeira vez que ele aparece, e o
# jogo engasgava no primeiro molde, na primeira obra, na primeira noite, na primeira chuva e na primeira bola
# de fogo. Atrás da tela de carregamento, um pedacinho de cada um é desenhado na frente da câmera por
# QUADROS quadros. `guardados` segura os materiais: sem ninguém usando, a preparação seria jogada fora.
const QUADROS := 3
const Particulas = preload("res://particulas.gd")
static var feito := false
static var guardados := []
var faltam := QUADROS

static func em(vila: Node3D) -> Node3D:
	feito = true
	var n: Node3D = new()
	n.name = "Aquecimento"
	n.montar(vila)
	return n

func montar(vila: Node3D) -> void:
	vila.camera.add_child(self)
	position = Vector3(0, 0, -6)
	var c = vila.construcao
	var ceu = vila.ceu
	var efeitos = vila.milagres.efeitos
	var clarao: StandardMaterial3D = Particulas.tinta_efeito("ffffff")
	clarao.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var guia: StandardMaterial3D = Particulas.tinta_efeito("ffffff")
	guia.no_depth_test = true
	var materiais := [c.tinta, c.cauda.material_override, guia, clarao, c.ladrilho_da_praca(), c.pedras_da_beira(), c.terra_batida(), c.terra_da_beira(), c.luz_da_terra(), vila.milagres.plasma,
		vila.milagres.mira.material_override, vila.milagres.cura.material(), preload("res://canteiro.gd").material_de_corte(guia),
		ceu.brilho_templo, ceu.material_mancha, ceu.material_lua, vila.recanto.material_luz]
	materiais.append_array(vila.milagres.gravidade.visual.materiais())
	# Os modelos das melhorias já ficam prontos aqui: montar a malha na primeira reforma daria um tranco.
	var construcoes := preload("res://construcoes_modelo.gd")
	for nome in construcoes.MELHORADOS:
		construcoes.malhas(nome)
	# O modo Melhorias inteiro: as cascas do contorno, as prévias, a onda e o cinzel.
	var contorno := preload("res://contorno.gd")
	contorno.preparar(c)
	var onda := ShaderMaterial.new()
	onda.shader = preload("res://cinzel.gd").ONDA
	materiais.append(onda)
	vila.mao.mostrar_cinzel(true)
	for parte: MeshInstance3D in vila.mao.cinzel.find_children("*", "MeshInstance3D", true, false):
		materiais.append(parte.get_active_material(0))
	vila.mao.mostrar_cinzel(false)
	for nome in construcoes.MELHORADOS:
		var previa: Node3D = preload("res://previa_melhoria.gd").criar(nome)
		previa.scale = Vector3.ONE * 0.002
		previa.show()
		add_child(previa)
	var oficina := preload("res://oficina_modelo.gd")
	oficina.preparar()
	materiais.append_array([oficina.material_luz, oficina.Construcoes.tinta("vento")])
	for modelo in [preload("res://catalogo.gd").criar_totem(), preload("res://catalogo.gd").criar_campo()]:
		for parte: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
			for i in parte.mesh.get_surface_count():
				materiais.append(parte.get_active_material(i))
		modelo.free()
	# Mesmo abrindo um save: dá para começar outra partida pelo menu, e o preparo só roda uma vez por sessão.
	var semente := preload("res://semente.gd")
	materiais.append(preload("res://praca_modelo.gd").material(false))
	for codigo in [semente.PREVIA, semente.Ruas.PREVIA, semente.CASCA, semente.FOLHA, semente.CLARAO]:
		materiais.append(semente.material_de(codigo))
	var caixa := BoxMesh.new()
	caixa.size = Vector3.ONE * 0.02
	for material in materiais:
		var parte := MeshInstance3D.new()
		parte.mesh = caixa
		parte.material_override = material
		add_child(parte)
	# Os que são desenhados em lote passam por outro caminho na placa.
	for material in [ceu.material_estrelas, ceu.material_janela, vila.auras.material_override, contorno.tinta()]:
		var lote := MultiMesh.new()
		lote.transform_format = MultiMesh.TRANSFORM_3D
		lote.use_custom_data = true
		lote.use_colors = material == ceu.material_janela
		lote.mesh = caixa
		lote.instance_count = 1
		lote.set_instance_transform(0, Transform3D.IDENTITY)
		lote.set_instance_custom_data(0, Color.WHITE)
		var parte := MultiMeshInstance3D.new()
		parte.multimesh = lote
		parte.material_override = material
		parte.custom_aabb = AABB(Vector3.ONE * -1, Vector3.ONE * 2)
		add_child(parte)
	for caso in [["85d5ff", -30.0], ["ff6418", 3.0], ["5d5753", 2.0]]:
		var p: CPUParticles3D = efeitos.particulas(caso[0], 0.1, caso[1])
		p.preprocess = 0.3
		p.scale = Vector3.ONE * 0.02
		materiais.append(p.mesh.material)
		add_child(p)
	var nuvem = preload("res://nuvem.gd").new()
	nuvem.scale = Vector3.ONE * 0.01
	add_child(nuvem)
	vila.Aparencia.preparar_corpos()
	vila.Aparencia.Gestos.preparar()
	# A árvore entra inteira e pequenina: folhas, flores da festa, fagulhas, chamas e medalhas de uma vez.
	var arvore: Node3D = preload("res://arvore_desejos.gd").criar()
	preload("res://arvore_eclipse.gd").vestir(arvore)
	preload("res://arvore_aurora.gd").vestir(arvore)
	arvore.scale = Vector3.ONE * 0.002
	for n in arvore.find_children("*", "GeometryInstance3D", true, false):
		n.visible = true
		n.visibility_range_begin = 0.0
		n.visibility_range_end = 0.0
	add_child(arvore)
	# O cursor pergunta o que tapa a mão pelos triângulos: a busca de cada desenho fica pronta aqui, e não na primeira vez
	# que a mão passa por ele (o templo leva uns 20 ms).
	var ponteiro := preload("res://ponteiro.gd")
	ponteiro.preparar(arvore)
	ponteiro.preparar(vila.tutu.corpo)
	for ficha in c.fichas.values():
		var modelo: Node3D = ficha.criar_modelo.call()
		ponteiro.preparar(modelo)
		modelo.free()
	for nome in construcoes.MELHORADOS:
		for malha in construcoes.malhas(nome).values():
			malha.generate_triangle_mesh()
	guardados = materiais

func _process(_dt: float) -> void:
	faltam -= 1
	if faltam <= 0:
		queue_free()
