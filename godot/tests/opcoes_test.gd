extends SceneTree

# Varredura, rodada 4 · qualidade gráfica, molde parado, save do chão e preparo dos desenhos.
const Opcoes = preload("res://opcoes.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	sucesso = sucesso and ok
	print(caso, " ", ok)

func _initialize() -> void:
	preload("res://avora.gd").mapa_de_partida = 4 # a vila que nasce pronta; começar do zero é da comeco_test
	testar.call_deferred()

func testar() -> void:
	Opcoes.caminho = "user://teste-opcoes-video-%d.cfg" % Time.get_ticks_usec()
	Opcoes.valores = {}
	var v = preload("res://avora.tscn").instantiate()
	v.mapa = 2
	root.add_child(v)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.realocar_fontes()
	var sol: DirectionalLight3D = v.get_node("Sol")
	v.camera.position = Vector3(5, 26, 50)
	v.paisagem._process(0.0)
	var setores_na_alta: int = v.paisagem.setores.size()
	conferir(root.msaa_3d == Viewport.MSAA_4X and sol.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS and v.paisagem.alcance == 80.0, "Sem mexer em nada, a qualidade é a alta, como antes")
	Opcoes.definir("graficos", 0)
	v.paisagem._process(0.0)
	conferir(root.msaa_3d == Viewport.MSAA_DISABLED and sol.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL and v.paisagem.setores.size() < setores_na_alta, "Baixa vale na hora (grama em %d setores, eram %d)" % [v.paisagem.setores.size(), setores_na_alta])
	conferir(v.rotinas.moradores.all(func(m): return m.corpo.visible), "Nenhum aldeão some na baixa")
	Opcoes.valores = {}
	conferir(Opcoes.valor("graficos") == 0, "A escolha fica guardada")
	Opcoes.valores.graficos = 9
	conferir(Opcoes.graficos().nome == "GRAFICOS_ALTA", "Valor fora da lista cai na alta")
	Opcoes.definir("graficos", 2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Opcoes.caminho))
	# Molde com a mão parada.
	var c = v.construcao
	c.selecionar("Casa")
	var lugar: Vector3 = v.solo_em(Vector3(5, 0, 50))
	for i in 2:
		if v.molde_mudou(lugar):
			c.atualizar(lugar)
			v.texto_do_molde = c.aviso.text
	var refeitos := range(50).filter(func(_i): return v.molde_mudou(lugar)).size()
	conferir(refeitos <= 1, "Mão parada não refaz o molde (%d de 50)" % refeitos)
	c.aviso.text = "outro aviso"
	conferir(v.molde_mudou(lugar), "Outro aviso no lugar da dica, refaz na hora")
	c.aviso.text = v.texto_do_molde
	conferir(v.molde_mudou(lugar + Vector3(0.1, 0, 0)) and not v.molde_mudou(lugar + Vector3(0.1, 0, 0)), "Mexeu, refaz na hora")
	c.angulo = 0.3
	conferir(v.molde_mudou(lugar + Vector3(0.1, 0, 0)), "Girou, refaz na hora")
	var obras: int = c.obras.size()
	c.selecionar("Casa")
	for x in range(-20, 40, 4):
		c.atualizar(v.solo_em(Vector3(x, 0, 45)))
		if c.local_livre:
			break
	for i in 2:
		if v.molde_mudou(lugar):
			c.atualizar(lugar)
			v.texto_do_molde = c.aviso.text
	c.confirmar()
	conferir(c.obras.size() == obras + 1 and v.molde_mudou(lugar), "Obra nova, refaz na hora (não dá para pôr duas no mesmo lugar)")
	c.cancelar()
	# O save do chão olha só os vértices mexidos: tem de dar o mesmo que olhar todos.
	var r = v.relevo
	r.aplainar({centro = Vector2(-30, 60), giro = 0.4, meio = 3.0, altura = r.altura_em(-30, 60) + 0.6, medio = false})
	var todos := range(r.vertices.size()).filter(func(i): return r.vertices[i].y != r.originais[i])
	var salvo: Dictionary = r.salvar()
	conferir(not todos.is_empty() and Array(salvo.vertices) == todos, "Save do chão com todos os %d vértices mexidos" % todos.size())
	var t := Time.get_ticks_usec()
	for i in 20:
		r.salvar()
	print("Save do chão em %.2f ms" % ((Time.get_ticks_usec() - t) / 20000.0))
	# Preparo dos desenhos na tela de carregamento.
	var Aquecimento = preload("res://aquecimento.gd")
	var n: Node3D = Aquecimento.em(v)
	conferir(n.get_child_count() > 18 and Aquecimento.guardados.all(func(m): return m is Material), "Preparo com %d desenhos" % n.get_child_count())
	for i in 5:
		await process_frame
	conferir(not is_instance_valid(n) and v.camera.get_child_count() == 0, "O preparo sai de cena sem deixar nada")
	v.free()
	if sucesso:
		print("TUDO OK")
	else:
		push_error("Falha na suíte de opções")
	quit(0 if sucesso else 1)
