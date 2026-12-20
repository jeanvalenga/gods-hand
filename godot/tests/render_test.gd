extends SceneTree

var falhas := 0

func _initialize() -> void:
	testar.call_deferred()

func conferir(ok: bool, nome: String) -> void:
	print(nome, " ", ok)
	if not ok:
		falhas += 1

func contar(v) -> int:
	var n := 0
	for lote in v.multidao.lotes.values():
		n += lote.mm.visible_instance_count
	return n

func testar() -> void:
	seed(42017)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.set_process(false)
	await physics_frame
	await physics_frame
	var r = v.rotinas
	r.preparar_mapa()
	var casas = v.construcao.casas_em_ordem()
	var grupo = v.multidao
	grupo.atualizar(v, 0.1)
	conferir(grupo.lotes.is_empty(), "Vila inicial sem custo de lotes de moradores")
	while r.moradores.size() < 100:
		r.nascer(casas[r.moradores.size() % casas.size()])
	var m = r.moradores.back()
	var pos: Vector3 = m.corpo.position
	v.camera.position = pos + Vector3.UP * 100
	grupo.atualizar(v, 0.1)
	conferir(contar(v) == 100 and grupo.malhas.size() == 4 and not m.postura.ossos.visible, "100 moradores e quatro estilos distantes")
	var poses: Image = grupo.material.get_shader_parameter("poses").get_image()
	var andar: Vector2i = grupo.clipes.Man_Walk
	var diferem := false
	for x in poses.get_width():
		if poses.get_pixel(x, andar.x) != poses.get_pixel(x, andar.x + 3):
			diferem = true
	conferir(diferem and m.corpo.visible and v.caixas.has(m.corpo), "Passo articulado, corpo selecionável")
	m.corpo.hide()
	grupo.atualizar(v, 0.1)
	conferir(contar(v) == 99 and not m.em_lote, "Em casa não aparece no lote")
	m.corpo.show()
	v.destacar(m.corpo)
	grupo.atualizar(v, 0.1)
	conferir(not m.em_lote and m.postura.ossos.visible, "Apontar recupera o modelo com brilho")
	v.destacar(null)
	v.segurado = m.corpo
	grupo.atualizar(v, 0.1)
	conferir(not m.em_lote, "Na mão não entra no lote")
	v.segurado = null
	m.esperar()
	var alvo := Vector2(pos.x + 3, pos.z)
	r.iniciar_rota(m, PackedVector2Array([alvo]), pos + Vector3.RIGHT*3, "buscar")
	grupo.atualizar(v, 0.1)
	var antes: float = m.player.current_animation_position
	grupo.atualizar(v, 0.1)
	conferir(m.em_lote and m.player.current_animation_position != antes and not m.caminho.is_empty(), "Relógio e rota preservados")
	v.camera.position = pos + Vector3.UP * 10
	grupo.atualizar(v, 0.1)
	conferir(not m.em_lote and m.postura.ossos.visible and m.corpo.position == pos, "Aproximar sem deslocar")
	v.free()
	if not falhas:
		print("TUDO OK")
	quit(int(falhas != 0))
