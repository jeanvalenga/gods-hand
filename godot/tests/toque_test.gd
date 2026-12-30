extends SceneTree

# O clique nos prédios com a mão vazia (Jean e GPTÉCO, 28 dez): curto numa obra mostra os botões dela (Melhorar é do cinzel desde 29 dez), segurar parado copia, mexer antes
# arrasta o mapa, Esc e perder o foco cancelam. Quem tem clique próprio (estrada, gente, árvore, mural) não muda.
# Rodar: godot --headless --path godot --script res://tests/toque_test.gd
const Pronta = preload("res://vila_pronta.gd")
const Opcoes = preload("res://opcoes.gd")
const DT := 1.0 / 60
var sucesso := true
var v
var c

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	Pronta.com_ruas = true
	testar.call_deferred()

func botao(p: Vector2, desce: bool, qual := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = qual
	e.pressed = desce
	e.position = p
	v.eventos.append(e)
	passar(DT)

func mexer(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = p - v.cursor
	e.position = p
	v.eventos.append(e)
	passar(DT)

func passar(segundos: float) -> void:
	for i in maxi(1, roundi(segundos / DT)):
		v._physics_process(DT)

func esc() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.pressed = true
	v._unhandled_input(e)

# Onde clicar num prédio, com a câmera em cima dele e sem gente no caminho.
func mirar(n: Node3D, alto := 1.0) -> Vector2:
	v.alvo = n.global_position
	v.distancia = 24.0
	v.inclinacao = 0.9
	v.giro = 0.4
	v.atualizar_camera()
	for m in v.rotinas.moradores:
		if m.corpo.position.distance_to(n.global_position) < 12.0:
			m.esperar()
			m.corpo.hide()
	return v.camera.unproject_position(n.global_position + Vector3.UP * alto)

func apagada(n: Node3D) -> bool:
	return n.find_children("*", "MeshInstance3D", true, false).all(func(x): return x.material_overlay != v.toque.ouro)

func limpo() -> bool:
	return c.tipo == "" and v.segurado == null and v.ancora == null and not v.toque.ativo

func testar() -> void:
	seed(3)
	root.size = Vector2i(1440, 810)
	Opcoes.caminho = "user://teste-toque.cfg"
	Opcoes.valores = {}
	v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	for i in 4:
		await physics_frame
	v.rotinas.preparar_mapa()
	c = v.construcao
	var no_alto: Control = v.botoes_da_obra.caixa
	v.tutu.corpo.position = v.solo_em(v.tutu.corpo.position + Vector3(60, 0, 0))
	v.deus.conhecimentos.append("popular")
	var casa: Node3D = c.casas_em_ordem()[2]
	var p := mirar(casa)
	mexer(p)
	passar(1.0)
	conferir(not no_alto.visible and not "elhor" in c.aviso.text, "Passar a mão na casa não fala de melhorar (%s)" % c.aviso.text)
	# Clique curto.
	botao(p, true)
	passar(0.2)
	conferir(v.toque.ativo and c.tipo == "" and v.ancora == null, "Apertou: ainda não é nada")
	botao(p, false)
	conferir(limpo() and not no_alto.visible and c.obras.is_empty(), "Clique curto numa casa pronta não faz nada")
	c.reformar(casa, "popular")
	botao(p, true)
	botao(p, false)
	conferir(limpo() and no_alto.visible and is_same(v.botoes_da_obra.obra, c.reforma_de(casa)), "Em reforma, mostra os botões dela")
	var onde := no_alto.position
	v.giro += 0.5
	v.alvo += Vector3(3, 0, 0)
	v.atualizar_camera()
	mexer(p + Vector2(200, 60))
	passar(3.0)
	conferir(no_alto.visible and no_alto.position != onde, "Eles ficam, e seguem a casa com a câmera girando")
	esc()
	conferir(not no_alto.visible and limpo(), "Esc tira os botões")
	p = mirar(casa)
	botao(p, true)
	botao(p, false)
	var vazio: Vector2 = v.camera.unproject_position(v.solo_em(casa.global_position + casa.global_basis.z.normalized() * -7.0))
	botao(vazio, true)
	botao(vazio, false)
	conferir(not no_alto.visible and limpo(), "Clicar fora também")
	c.parar_reforma(c.reforma_de(casa))
	# Segurar.
	p = mirar(casa)
	botao(p, true)
	passar(0.06)
	conferir(apagada(casa) and v.mao.agarra == 0.0, "Clique curto não pisca")
	passar(0.15)
	var meio_aperto: float = v.mao.agarra
	var meia_luz: float = v.toque.ouro.albedo_color.a
	passar(0.14)
	conferir(c.tipo == "" and meio_aperto > 0.0 and v.mao.agarra > meio_aperto and meia_luz > 0.0 and v.toque.ouro.albedo_color.a > meia_luz, "0,35 s ainda não copia: a mão vai fechando e a casa dourando")
	conferir(c.casas_em_ordem().all(func(o): return o == casa or apagada(o)), "Só a casa debaixo da mão acende")
	passar(0.1)
	conferir(c.tipo == "Casa" and c.molde.visible and v.toque.brilhando.size() > 0 and v.toque.partes.size() > 0, "0,4 s parado copia, e o molde se solta da casa")
	botao(p, false)
	conferir(c.tipo == "Casa" and c.obras.is_empty(), "Soltar deixa o molde na mão, sem construir")
	passar(0.4)
	conferir(apagada(casa) and v.toque.partes.size() > 0 and c.tinta.albedo_color == v.toque.MOLDE, "O brilho apaga, e o molde espera dourado na mão")
	mexer(p + Vector2(90, 40))
	passar(0.4)
	conferir(c.tinta.albedo_color != v.toque.MOLDE and v.toque.partes.is_empty() and c.molde.get_child(0).position.is_equal_approx(c.fichas["Casa"].criar_modelo.call().get_child(0).position), "Mexeu a mão, ele desce pro chão")
	esc()
	# Tremida e arrasto.
	botao(p, true)
	mexer(p + Vector2(5, 3))
	passar(0.45)
	conferir(c.tipo == "Casa", "Tremer até 7 px não atrapalha")
	v.cancelar()
	p = mirar(casa)
	var antes: Vector3 = v.alvo
	botao(p, true)
	mexer(p + Vector2(9, 0))
	mexer(p + Vector2(120, 40))
	passar(0.6)
	conferir(c.tipo == "" and v.ancora != null and v.alvo.distance_to(antes) > 1.0, "Arrastar em cima da casa puxa o mapa")
	botao(p + Vector2(120, 40), false)
	conferir(limpo() and not no_alto.visible, "Soltou o arrasto: nada na mão e nenhum botão")
	# Esc e foco.
	p = mirar(casa)
	botao(p, true)
	passar(0.2)
	esc()
	passar(0.5)
	botao(p, false)
	conferir(limpo() and not no_alto.visible and apagada(casa) and v.mao.agarra == 0.0, "Esc no meio cancela, apaga e abre a mão")
	botao(p, true)
	passar(0.3)
	botao(p, false)
	passar(0.3)
	conferir(limpo() and apagada(casa) and v.mao.agarra == 0.0, "Soltou antes: a mão abre e o brilho some")
	esc()
	botao(p, true)
	passar(0.2)
	v.foco(false)
	v.foco(true)
	passar(0.5)
	conferir(limpo(), "Perder o foco também")
	botao(p, false)
	# Sem melhoria pra fazer, prédio único e obra.
	v.deus.conhecimentos.clear()
	botao(p, true)
	botao(p, false)
	conferir(limpo() and not no_alto.visible, "Sem nada aprendido, o clique curto não faz nada")
	v.deus.conhecimentos.append("popular")
	var poco: Node3D = v.poco
	p = mirar(poco, 0.6)
	botao(p, true)
	passar(0.6)
	conferir(c.tipo == "" and apagada(poco) and v.mao.agarra == 0.0 and c.aviso.text == tr(c.SO_UM["Poço"]), "Prédio único não se copia, e diz por quê (%s)" % c.aviso.text)
	mexer(p + Vector2(40, 0))
	conferir(v.ancora != null, "Mas ainda dá pra arrastar o mapa por ele")
	botao(p + Vector2(40, 0), false)
	c.selecionar("Santuário")
	for k in 400:
		var q: Vector2 = v.cidade.praca.centro + Vector2.from_angle(k * 2.4) * (16.0 + k * 0.05)
		c.atualizar(v.solo_em(Vector3(q.x, 0, q.y)))
		if c.local_livre:
			break
	c.confirmar()
	var obra: Dictionary = c.obras.back()
	p = v.camera.unproject_position(obra.alvo)
	mirar(obra.modelo)
	p = v.camera.unproject_position(obra.alvo)
	botao(p, true)
	conferir(v.toque.ativo and c.tipo == "", "Obra: o clique também espera")
	passar(0.45)
	conferir(c.tipo == "Santuário" and is_equal_approx(c.angulo, obra.modelo.rotation.y), "Segurar copia a obra, no mesmo giro")
	v.cancelar()
	botao(p, true)
	passar(0.25)
	conferir(not apagada(obra.modelo), "A obra também acende")
	v.construcao.demolicao.demolir({predio = obra.modelo, obra = obra})
	passar(0.6)
	conferir(limpo(), "Se a obra some no meio do clique, nada acontece")
	# Quem tem clique próprio.
	var rua: Dictionary = c.vias.filter(func(r): return r.pronta)[-1]
	var meio: Vector3 = v.solo_em(Vector3(rua.b.x, 0, rua.b.y))
	v.alvo = meio
	v.atualizar_camera()
	p = v.camera.unproject_position(meio)
	botao(p, true)
	conferir(c.tipo == "Estrada" and not v.toque.ativo, "Na ponta da rua o clique puxa a estrada na hora")
	v.cancelar()
	var m = v.rotinas.moradores[0]
	m.esperar()
	m.corpo.position = v.solo_em(v.centro_da_praca() + Vector3(0, 0, 14))
	m.corpo.show()
	v.alvo = m.corpo.position
	v.atualizar_camera()
	p = v.camera.unproject_position(m.corpo.position + Vector3.UP * 0.5)
	botao(p, true)
	conferir(v.segurado == m.corpo, "Aldeão se pega na hora")
	v.cancelar(true)
	p = mirar(v.oficios.marco, 0.7)
	botao(p, true)
	conferir(v.oficios.painel.aberto() and not v.toque.ativo, "O mural abre no clique")
	botao(p, false)
	v.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Opcoes.caminho))
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)
