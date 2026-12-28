extends SceneTree

var falhas := 0

func _initialize() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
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
	# 4A: o chapéu vem do ofício.
	v.oficios.repartir()
	var m = r.moradores.back()
	var pos: Vector3 = m.corpo.position
	conferir(m.pacote.get_child_count() == 0, "Sem malhas de carga antes da coleta")
	m.carga = 1
	r.mostrar_pacote(m)
	var n_itens: int = m.pacote.get_child_count()
	r.mostrar_pacote(m)
	conferir(n_itens > 0 and n_itens == m.pacote.get_child_count() and m.pacote.get_child(0).visible, "Carga criada uma única vez")
	m.carga = 0
	r.mostrar_pacote(m)
	var giro: Vector3 = m.corpo.rotation
	m.corpo.position = Vector3(0, 120, 0)
	v.camera.position = Vector3(0, 120, 8)
	var acerta := true
	for i in 8:
		m.corpo.rotation = Vector3(i * 0.4, i * 0.7, i * 0.3)
		var canto: Vector3 = m.corpo.to_global(Vector3(1.28, 5.48, 1.28))
		acerta = acerta and v.escolher(canto.lerp(v.camera.position, -1.0)) == m.corpo
	conferir(acerta, "Ponta da caixa de seleção com o aldeão girando")
	m.corpo.rotation = giro
	m.corpo.position = pos
	v.camera.position = pos + Vector3.UP * 100
	grupo.atualizar(v, 0.1)
	conferir(contar(v) == 100 and grupo.malhas.size() == 5 and not m.postura.ossos.visible, "100 moradores e cinco estilos distantes, o pedreiro também")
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
	r.detalhar_animacao(m, 0.016, 95.0 * 95.0, true, false)
	conferir(not r.longe_do_olhar(m, 95.0 * 95.0) and m.player.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE, "A mão recupera o ritmo individual à distância")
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
	conferir(not m.em_lote and m.postura.ossos.visible and m.postura.ossos.can_process() and m.corpo.position == pos, "Aproximar sem deslocar")
	# Item 25 (21 dez): em casa o player fica desligado; ao sair já longe, o aldeão entrava direto no
	# lote e ninguém religava o player, então o tempo da animação ficava parado no quadro zero.
	# As duas ordens possíveis no jogo: multidão (_process) antes ou depois da rotina (física).
	v.camera.position = pos + Vector3.UP * 100
	var d2: float = m.corpo.position.distance_squared_to(v.camera.position)
	for multidao_primeiro in [true, false]:
		m.corpo.hide()
		r.detalhar_animacao(m, 0.1, d2, true, true)
		grupo.atualizar(v, 0.1)
		conferir(not m.player.active and not m.em_lote, "Em casa o player fica desligado")
		m.corpo.show()
		if multidao_primeiro:
			grupo.atualizar(v, 0.1)
		var inicio: float = m.player.current_animation_position
		var anda := true
		for k in 6:
			var antes_k: float = m.player.current_animation_position
			r.detalhar_animacao(m, 0.1, d2, true, true)
			grupo.atualizar(v, 0.1)
			anda = anda and m.player.current_animation_position != antes_k
		conferir(m.em_lote and m.player.active and anda and m.player.current_animation_position != inicio,
			"Saiu de casa direto pro lote e a animação anda (multidão %s)" % ("antes" if multidao_primeiro else "depois"))
	# Regra de segurança: no lote o tempo da animação sempre anda, mesmo que algo desligue o player.
	m.player.active = false
	var parado: float = m.player.current_animation_position
	grupo.atualizar(v, 0.1)
	conferir(m.em_lote and m.player.active and m.player.current_animation_position != parado, "No lote o player nunca fica desligado")
	v.camera.position = pos + Vector3.UP * 10
	grupo.atualizar(v, 0.1)
	testar_zoom(v, m, poses)
	testar_meia_precisao(grupo)
	var cenario = v.cenario
	cenario.atualizar(v)
	var recurso: Node3D
	for fonte in r.reservas:
		if cenario.fontes.has(fonte) and not cenario.fontes[fonte].parte.visible:
			recurso = fonte
			break
	conferir(recurso != null, "Recursos repetidos em lote")
	if recurso:
		var f = cenario.fontes[recurso]
		var grupo_original = f.grupo
		var n: int = grupo_original.itens.size()
		v.destacar(recurso)
		cenario.atualizar(v)
		conferir(f.parte.visible and grupo_original.itens.size() == n-1, "Brilho sem cópia imóvel")
		v.destacar(null)
		v.voos[recurso] = Vector3.UP
		cenario.atualizar(v)
		conferir(f.parte.visible and f.grupo == null, "Recurso no ar fora do lote")
		v.voos.erase(recurso)
		cenario.atualizar(v)
		conferir(not f.parte.visible and grupo_original.itens.size() == n, "Pousou sem duplicar")
		v.remover_arvore(recurso)
		await process_frame
		cenario.atualizar(v)
		conferir(grupo_original.itens.size() == n-1, "Recurso removido sai do lote")
	var casa = casas.front()
	casa.get_node("Visual").trocar(preload("res://modelos/casa_b.glb"))
	cenario.atualizar(v)
	conferir(is_instance_valid(cenario.fontes[casa].parte), "Troca do visual da casa")
	v.free()
	if not falhas:
		print("TUDO OK")
	quit(int(falhas != 0))

# Mesma caminhada a 24 fps, com a IA avançando uma vez a cada três ou seis quadros.
func testar_zoom(v, m, poses: Image) -> void:
	var grupo = v.multidao
	var inicio: Transform3D = m.corpo.transform
	var dt := 1.0 / 24
	var passo := 1.7 * dt
	var ciclo := true
	for trecho: Vector2i in grupo.clipes.values():
		for x in poses.get_width():
			ciclo = ciclo and poses.get_pixel(x, trecho.x) == poses.get_pixel(x, trecho.x + trecho.y)
	conferir(ciclo, "Cada animação fecha na primeira pose do próprio ciclo")
	m.animar("Man_Walk")
	m.carga = 1
	v.rotinas.mostrar_pacote(m)
	for periodo in [3, 6]:
		v.camera.position = inicio.origin + Vector3.UP * (55 if periodo == 3 else 95)
		grupo.atualizar(v, dt)
		var suave := true
		var carga := true
		for i in 48:
			if i % periodo == 0:
				m.intervalo_visual = dt * periodo
				m.corpo.position.x += passo * periodo
			var real: Transform3D = m.corpo.transform
			var antes: Transform3D = m.pose_visual
			grupo.atualizar(v, dt)
			suave = suave and m.em_lote and m.corpo.transform == real and absf(m.pose_visual.origin.x - antes.origin.x - passo) < 0.0001
			carga = carga and m.pacote.global_position.distance_to(m.pose_visual.origin) < 0.0001
		conferir(suave and carga, "Passos uniformes e carga acompanha a cada %d quadros" % periodo)
	m.corpo.position.x += 5
	grupo.atualizar(v, dt)
	conferir(m.pose_visual == m.corpo.transform, "Mudança brusca de posição não atravessa o mapa")
	m.corpo.position.x += 0.2
	grupo.atualizar(v, dt)
	v.camera.position = m.corpo.position + Vector3.UP * 10
	grupo.atualizar(v, dt)
	conferir(not m.em_lote and m.restante_visual == 0 and m.pacote.transform == Transform3D.IDENTITY, "Zoom próximo restaura a carga e descarta o trecho anterior")
	m.corpo.transform = inicio
	m.carga = 0
	v.rotinas.mostrar_pacote(m)

# O Compatibility manda o INSTANCE_CUSTOM em meia precisão. Decodificar como o shader faz,
# depois de passar cada canal por 16 bits, para todas as cores sorteáveis e quadros dos clipes.
func meia(x: float) -> float:
	var b := PackedByteArray()
	b.resize(2)
	b.encode_half(0, x)
	return b.decode_half(0)

func testar_meia_precisao(grupo) -> void:
	var Aparencia = preload("res://aparencia.gd")
	var maximo := 0
	var partes: Array = Aparencia.CORES.keys()
	for k in partes.size():
		maximo |= (Aparencia.CORES[partes[k]].size() - 1) << (3 * k)
	var cores_ok := true
	var canal_unico_falha := false
	for cores in maximo + 1:
		# O clipe vai junto das primeiras cores e do corpo (gestos do trabalho): 31 e o último são os piores casos.
		for clipe in [0, 31, grupo.MAX_CLIPES - 1]:
			var c: Color = grupo.dados(0.0, cores, true, clipe)
			var junto := int(meia(c.g) + 0.5)
			cores_ok = cores_ok and ((junto & 63) | (int(meia(c.b) + 0.5) << 6)) == cores and (junto >> 6) | (int(meia(c.a) + 0.5) >> 1) << 5 == clipe and int(meia(c.a) + 0.5) & 1 == 1
		canal_unico_falha = canal_unico_falha or int(meia(cores) + 0.5) != cores
	conferir(cores_ok and canal_unico_falha, "Cores do lote resistem à meia precisão (até %d; num canal só falhavam)" % maximo)
	var quadros_ok := true
	for trecho: Vector2i in grupo.clipes.values():
		for i in 400:
			# Contado do começo do clipe.
			var q: float = meia(grupo.dados(trecho.y * i / 400.0, 0).r)
			quadros_ok = quadros_ok and q >= 0.0 and q <= trecho.y and absf(q - trecho.y * i / 400.0) <= 0.13
	conferir(quadros_ok, "Quadro fracionário fica no próprio clipe em meia precisão")
