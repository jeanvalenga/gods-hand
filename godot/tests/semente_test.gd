extends SceneTree

# godot --headless --path . --script res://tests/semente_test.gd -- [casos]
# Plantar a semente (ideia 25, rodada 4): o mundo parado, a região, a prévia, o clique e a praça nascendo em qualquer ponto
# dela, igual ao que o save abre. Ilha nova: a região dela tem de passar em `terreno` antes de entrar no jogo.
const Arquivo = preload("res://arquivo.gd")
const Avora = preload("res://avora.gd")
const Pronta = preload("res://vila_pronta.gd")
const Praca = preload("res://praca.gd")
const Semente = preload("res://semente.gd")
const Chao = preload("res://chao.gd")
const DT := 1.0 / 60.0
var sucesso := true
var jogo
# O meio, a beira em oito rumos e quatro pontos no caminho.
var pontos := [Vector2.ZERO]

func _initialize() -> void:
	for k in 8:
		pontos.append(Vector2.from_angle(TAU * k / 8) * 11.0)
	for k in 4:
		pontos.append(Vector2.from_angle(TAU * (k + 0.5) / 4) * 6.0)
	testar.call_deferred()

func conferir(ok: bool, nome: String) -> void:
	print(nome, " ", ok)
	sucesso = sucesso and ok

func testar() -> void:
	seed(26)
	Avora.agrupar_passos = false
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["parado", "roda", "regiao", "clique", "nascer", "pular", "largar", "menu", "terreno", "plantada", "girar", "puxar", "igual_ao_save", "ladeira", "ruas", "rua_de_graca", "disputa", "ruas_curtas"]:
		if pedidos.is_empty() or caso in pedidos:
			await call(caso)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func nova(caminho := ""):
	jogo = preload("res://partida.tscn").instantiate()
	jogo.caminho = caminho if caminho else "user://semente-%d.save" % Time.get_ticks_usec()
	root.add_child(jogo)
	jogo.set_physics_process(false)
	await physics_frame
	await physics_frame
	jogo.abrir()
	jogo.comecar()
	var v = jogo.vila
	v.set_physics_process(false)
	v.som.button_pressed = true
	return v

func fechar() -> void:
	if FileAccess.file_exists(jogo.caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(jogo.caminho))
	jogo.free()

func plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func andar(v, segundos: float, passo := DT) -> void:
	for i in int(segundos / passo):
		v._physics_process(passo)

func tecla(v, qual: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = qual
	e.pressed = true
	v._unhandled_input(e)

func botao(v, onde: Vector2, apertado: bool, qual := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = qual
	e.pressed = apertado
	e.position = onde
	v._unhandled_input(e)

func mexer(v, onde: Vector2, mascara := 0, quanto := Vector2.ZERO) -> void:
	var e := InputEventMouseMotion.new()
	e.position = onde
	e.relative = quanto
	e.button_mask = mascara
	v._unhandled_input(e)

func na_tela(v, p: Vector2) -> Vector2:
	return v.camera.unproject_position(v.solo_em(Vector3(p.x, 0, p.y)))

# --- Esperando -----------------------------------------------------------------------------------------

func foto(v) -> Array:
	return [v.ciclo.hora, v.ciclo.simulado, v.ciclo.dias, v.rotinas.fe, v.rotinas.relogio, v.deus.alinhamento, v.construcao.obras.size(),
		v.lenha.pilhas.size(), v.rotinas.reservas.values(), v.rotinas.moradores.map(func(m): return [m.corpo.position, m.estado, m.cansaco if "cansaco" in m else 0, v.familias.idade(m)]),
		v.tutu.corpo.position, v.essencia.v.deus.dados()]

func parado() -> void:
	var v = await nova()
	conferir(v.esperando and v.montada and not v.desejos.colocada and v.calcada == null, "Partida nova espera a semente, sem praça nem árvore")
	conferir(v.lenha.pilhas.is_empty() and v.rotinas.moradores.size() == 16, "Sem pilhas ainda, com os 16 moradores")
	andar(v, 1)
	var antes := foto(v)
	# Um dia inteiro de relógio de verdade, tentando de tudo.
	for k in 40:
		andar(v, 30, 0.1)
		for qual in [KEY_SPACE, KEY_EQUAL, KEY_B, KEY_M, KEY_L, KEY_V, KEY_2, KEY_3, KEY_4, KEY_ESCAPE]:
			tecla(v, qual)
		if jogo.menu.visible:
			jogo.menu.fechar()
			v.set_physics_process(false)
	conferir(foto(v) == antes, "Vinte minutos de espera e nada andou: hora, fome, fé, idade, gente e Tutu")
	conferir(v.esperando and v.segurado == v.semente.no and is_instance_valid(v.semente.no), "A semente continua na mão")
	conferir(v.ritmo == 1 and not v.livro.aberto() and not v.construcao.catalogo.aberto() and v.construcao.tipo == "", "Nenhum atalho da vila vale antes de plantar")
	conferir(not v.get_node("BarraPrincipal").visible and not v.relogio.visible and v.construcao.aviso.visible, "Barra e relógio escondidos, com o recado do que fazer")
	jogo.atualizar_hud()
	conferir(jogo.meta.visible and jogo.meta.text == tr("OBJ_PLANTAR"), "No canto, só a dica de plantar")
	jogo.salvar()
	for i in 2000:
		jogo._physics_process(DT)
	conferir(not FileAccess.file_exists(jogo.caminho) and not jogo.salvar_espaco(1) and not jogo.progresso_sem_salvar(), "Nada é gravado antes de plantar")
	v.semente.plantar(Praca.REGIAO.centro)
	jogo.atualizar_hud()
	conferir(jogo.meta.visible and jogo.meta.text == tr("OBJ_ESTRADA"), "Plantou, a dica passa a ser a da estrada, que não está no menu")
	conferir(not v.esperando and FileAccess.file_exists(jogo.caminho) and not Arquivo.ler(jogo.caminho).is_empty(), "Plantou, gravou na hora")
	conferir(v.get_node("BarraPrincipal").visible and v.relogio.visible and v.segurado == null, "A barra e o relógio voltam, e a mão fica livre")
	conferir(v._physics_process(0.1) == null and v.paisagem.material_chao.get_shader_parameter("aureola").w == 0.0 and v.paisagem.material_grama.get_shader_parameter("previa").z == 0.0, "A auréola e a prévia somem")
	andar(v, 60, 0.1)
	conferir(v.ciclo.simulado > 59.0 and v.rotinas.moradores.any(func(m): return m.estado != "espera"), "Dali em diante o mundo anda")
	# A dica da estrada sai com a primeira que ele puxa, ou no fim do primeiro dia.
	var c = v.construcao
	conferir(v.dica_do_comeco() != "", "A dica fica enquanto ele não puxa nenhuma")
	var agora: float = v.ciclo.simulado
	v.ciclo.simulado = v.desejos.DIA
	conferir(v.dica_do_comeco() == "", "Passado o primeiro dia, não")
	v.ciclo.simulado = agora
	Pronta.rua(v, 0.8, 14.0)
	conferir(c.historico.size() == 5 and v.dica_do_comeco() == "", "Puxou uma, some")
	fechar()

func roda() -> void:
	var v = await nova()
	var gente: Array = v.rotinas.moradores.map(func(m): return plano(m.corpo.position))
	var r: Dictionary = Praca.REGIAO
	conferir(gente.all(func(p): return p.distance_to(r.centro) > r.raio + 1.0 and p.distance_to(r.centro) < r.raio + 4.0), "Todos em volta, do lado de fora da auréola")
	conferir(v.rotinas.moradores.all(func(m): return m.player.current_animation == "Man_Sitting" and absf(m.corpo.position.y - v.solo_em(m.corpo.position).y) < 0.02), "Sentados no chão")
	var juntos := INF
	var fonte := INF
	var fontes: Array = v.rotinas.reservas.keys().map(func(n): return plano(n.position))
	for i in gente.size():
		for j in i:
			juntos = minf(juntos, gente[i].distance_to(gente[j]))
		for f in fontes:
			fonte = minf(fonte, gente[i].distance_to(f))
	var gato := plano(v.tutu.corpo.position)
	var do_gato: float = (gente + fontes).map(func(p): return p.distance_to(gato)).min()
	print("  mais juntos ", snappedf(juntos, 0.01), "  da árvore ", snappedf(fonte, 0.01), "  do Tutu ", snappedf(do_gato, 0.01))
	conferir(juntos > 1.5 and fonte > 1.7 and do_gato > 2.5, "Ninguém em cima do outro, de árvore, de pedra nem do Tutu")
	conferir(v.fixos[v.indice_tutu].has_point(gato), "O lugar do Tutu na grade é onde ele está")
	fechar()

# --- Onde pode --------------------------------------------------------------------------------------------

func regiao() -> void:
	var r: Dictionary = Praca.REGIAO
	var certo := true
	for x in range(-24, 25):
		for z in range(-24, 25):
			var d := Vector2(x, z)
			certo = certo and (Semente.recusa(r.centro + d) == "") == (d.length() + Praca.RAIO_DA_NOVA <= r.raio + 0.001)
	conferir(certo, "Verde onde a praça cabe inteira na auréola, vermelho no resto")
	conferir(Semente.recusa(r.centro + Vector2(14, 0)) == "SEMENTE_FORA" and tr("SEMENTE_FORA") != "SEMENTE_FORA" and tr("SEMENTE_CHAO") != "SEMENTE_CHAO", "Com o motivo escrito")

func clique() -> void:
	var v = await nova()
	andar(v, 0.2)
	var c: Vector2 = Praca.REGIAO.centro
	# Fora: recusa e segue esperando.
	var fora := na_tela(v, c + Vector2(15, 6))
	mexer(v, fora)
	andar(v, 0.1)
	conferir(v.semente.motivo == "SEMENTE_FORA" and v.semente.previa.visible and v.construcao.aviso.text == tr("SEMENTE_FORA"), "Fora da auréola a prévia recusa e diz por quê")
	botao(v, fora, true)
	botao(v, fora, false)
	andar(v, 0.1)
	conferir(v.esperando, "Clique fora não planta")
	# Arrastar puxa o mapa.
	var dentro := na_tela(v, c + Vector2(4, -3))
	var alvo: Vector3 = v.alvo
	botao(v, dentro, true)
	for k in 6:
		mexer(v, dentro + Vector2(12, 6) * k, MOUSE_BUTTON_MASK_LEFT, Vector2(12, 6))
	botao(v, dentro + Vector2(60, 30), false)
	andar(v, 0.1)
	conferir(v.esperando and v.alvo.distance_to(alvo) > 1.0 and v.ancora == null, "Arrastar puxa o mapa e não planta")
	# Soltar longe sem movimento no meio (a mão passou por cima de um botão) também não.
	botao(v, dentro, true)
	botao(v, dentro + Vector2(60, 30), false)
	andar(v, 0.1)
	conferir(v.esperando and v.ancora == null, "Soltar longe de onde apertou não planta")
	# Girar, aproximar, perder o foco, cancelar: nada solta a semente.
	var giro: float = v.giro
	mexer(v, dentro, MOUSE_BUTTON_MASK_RIGHT, Vector2(40, 0))
	botao(v, dentro, true, MOUSE_BUTTON_WHEEL_UP)
	botao(v, dentro, true)
	andar(v, 0.05)
	v.foco(false)
	v.foco(true)
	botao(v, dentro, false)
	v.cancelar()
	v.cancelar(true)
	andar(v, 0.1)
	conferir(v.esperando and v.segurado == v.semente.no and not is_equal_approx(v.giro, giro), "Girar, aproximar, perder o foco e cancelar não plantam nem soltam")
	tecla(v, KEY_1)
	var onde := c + Vector2(4, -3)
	var na_mira := na_tela(v, onde)
	mexer(v, na_mira)
	andar(v, 0.1)
	conferir(v.semente.motivo == "" and v.construcao.aviso.text == tr("SEMENTE_PLANTE"), "Dentro, a prévia aceita")
	botao(v, na_mira, true)
	botao(v, na_mira + Vector2(2, 1), false)
	andar(v, 0.1)
	conferir(not v.esperando and v.cidade.praca.centro.distance_to(onde) < 0.4, "Um clique planta onde a mão está")
	conferir(v.desejos.colocada and plano(v.desejos.no.position).is_equal_approx(v.cidade.praca.centro), "A árvore nasce no meio da praça")
	fechar()

# --- O começo da ilha (rodada 5) ---------------------------------------------------------------------------

# Clica no ponto e devolve com a cena no primeiro passo.
func clicar_em(v, onde: Vector2) -> void:
	andar(v, 0.1)
	var ali := na_tela(v, onde)
	mexer(v, ali)
	botao(v, ali, true)
	botao(v, ali, false)
	andar(v, DT)

# O que iria pro save, fora a câmera e o relógio do jogo aberto, que seguem.
func gravaria(v) -> String:
	var d: Dictionary = Arquivo.capturar(v)
	d.erase("camera")
	d.erase("tempo")
	return var_to_str(d)

func no_lugar(v) -> bool:
	var limpa = preload("res://arvore_desejos.gd").criar()
	preload("res://arvore_desejos.gd").tirar_base(limpa)
	# As peças que o Eclipse e a Aurora põem vêm depois das do modelo.
	var certo: bool = limpa.get_children().all(func(n): return "Desejo" in n.name or v.desejos.no.get_child(n.get_index()).transform.is_equal_approx(n.transform))
	limpa.free()
	var materiais: Dictionary = preload("res://arvore_desejos.gd").materiais
	return certo and v.lenha.pilhas.keys().all(func(n): return n.visible and n.scale == Vector3.ONE) \
		and materiais.tronco.get_shader_parameter("raizes") == 1000.0 and materiais.folhas.get_shader_parameter("queda") == 0.0 \
		and v.calcada.get_node("Piso").material_override.get_shader_parameter("nasce") in [null, 1000.0] \
		and (v.paisagem.material_chao.get_shader_parameter("aureola") == null or v.paisagem.material_chao.get_shader_parameter("aureola").w == 0.0)

func nascer() -> void:
	var v = await nova()
	# A mão leva um instante pra fechar na semente.
	andar(v, 0.6)
	clicar_em(v, Praca.REGIAO.centro + Vector2(4, -3))
	conferir(v.nascendo and not v.esperando and v.desejos.colocada and v.segurado == null, "O clique funda a vila e o começo da ilha aparece por cima")
	conferir(Arquivo.praca_de(Arquivo.ler(jogo.caminho)).get("centro") == v.cidade.praca.centro, "A partida já está gravada")
	# clicar_em move e clica no mesmo passo.
	var caiu_de: float = plano(v.semente.cena.de).distance_to(Praca.REGIAO.centro + Vector2(4, -3))
	conferir(caiu_de < 1.0, "A semente cai de onde a mão clicou, mesmo movendo e clicando no mesmo passo (%.1f m)" % caiu_de)
	var antes := foto(v)
	var guardado := gravaria(v)
	var fila: int = v.get_child_count()
	andar(v, 2.0)
	conferir(v.nascendo and not v.get_node("BarraPrincipal").visible and not v.relogio.visible, "Durante a cena a barra e o relógio esperam")
	conferir(foto(v) == antes and gravaria(v) == guardado, "Nada anda, e gravar no meio dá o mesmo save")
	for qual in [KEY_SPACE, KEY_EQUAL, KEY_B, KEY_M, KEY_L, KEY_2, KEY_4]:
		tecla(v, qual)
	conferir(v.nascendo and v.ritmo == 1 and not v.livro.aberto() and v.construcao.tipo == "", "Nenhum atalho da vila vale no meio")
	# Pausa: a cena para onde está.
	var t: float = v.semente.cena.t
	tecla(v, KEY_ESCAPE)
	conferir(jogo.menu.visible and paused, "Esc abre o menu")
	jogo.menu.salvar(1)
	conferir(not Arquivo.ler(jogo.caminho_do_espaco(1)).is_empty(), "E dá pra salvar num espaço")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(jogo.caminho_do_espaco(1)))
	jogo.menu.hide()
	jogo.fechar_menu()
	v.set_physics_process(false)
	conferir(v.nascendo and v.semente.cena.t == t, "Fechou, continua de onde parou")
	# Fora da janela a cena segue e o clique não conta.
	v.foco(false)
	andar(v, 0.5)
	v.foco(true)
	# Até onde a frente das pedras chega antes de a cena acabar, contra o que o sombreador pede pra pedra mais longe.
	var frente := 0.0
	while v.nascendo and v.semente.cena.t < 6.5:
		frente = v.calcada.get_node("Soltas").material_override.get_shader_parameter("nasce")
		andar(v, DT)
	var pede := 0.0
	for nome in ["Piso", "Soltas"]:
		var malha: Mesh = v.calcada.get_node(nome).mesh
		for s in malha.get_surface_count():
			var pe: PackedFloat32Array = malha.surface_get_arrays(s)[Mesh.ARRAY_CUSTOM0]
			for i in range(0, pe.size(), 3):
				pede = maxf(pede, Vector2(pe[i], pe[i + 2]).length() + pe[i + 1] * 0.9 + 1.2)
	conferir(pede > 12.0 and frente < 100.0 and frente > pede, "Todas as pedras chegam ao tamanho certo antes do fim (frente %.1f, a última pede %.1f)" % [frente, pede])
	conferir(not v.nascendo and v.semente.cena == null and no_lugar(v), "Acaba sozinha com tudo no lugar")
	conferir(v.get_node("BarraPrincipal").visible and v.relogio.visible, "A barra e o relógio voltam")
	andar(v, 1.5)
	conferir(v.ciclo.simulado > 1.0, "E o mundo anda")
	await process_frame
	conferir(v.get_child_count() <= fila, "As cópias e a semente saem da ilha")
	fechar()

func pular() -> void:
	var v = await nova()
	var onde: Vector2 = Praca.REGIAO.centro + Vector2(-5, 4)
	clicar_em(v, onde)
	var ali := na_tela(v, onde)
	botao(v, ali, true)
	botao(v, ali, false)
	andar(v, 0.1)
	conferir(v.nascendo, "O segundo clique de um clique duplo não pula")
	for corte in [0.3, 1.0]:
		andar(v, corte)
	# Em 3x a cena anda no tempo de verdade.
	var t: float = v.semente.cena.t
	Engine.time_scale = 3.0
	v._physics_process(DT * 3.0)
	Engine.time_scale = 1.0
	conferir(absf(v.semente.cena.t - t - DT) < 0.0001, "A cena não depende da velocidade")
	var pilha: Node3D = v.lenha.pilhas.keys()[0]
	var em_cima: Vector2 = v.camera.unproject_position(pilha.position + Vector3.UP * 0.3)
	var alvo: Vector3 = v.alvo
	mexer(v, em_cima)
	botao(v, em_cima, true)
	andar(v, DT)
	conferir(not v.nascendo and no_lugar(v), "Um clique pula, com tudo no lugar")
	mexer(v, em_cima + Vector2(40, 0), MOUSE_BUTTON_MASK_LEFT, Vector2(40, 0))
	botao(v, em_cima + Vector2(40, 0), false)
	andar(v, 0.3)
	conferir(v.segurado == null and v.ancora == null and v.alvo.distance_to(alvo) < 0.5 and v.construcao.tipo == "", "O clique que pulou não pega nada nem puxa o mapa")
	mexer(v, em_cima)
	andar(v, 0.05)
	botao(v, em_cima, true)
	andar(v, 0.05)
	conferir(v.segurado != null or v.ancora != null, "O próximo clique já é do jogo")
	# O que se grava depois de pular abre na mesma vila (GPTÉCO, 27 dez).
	v.cancelar()
	var caminho := "user://semente-pulou-%d.save" % Time.get_ticks_usec()
	conferir(Arquivo.gravar(caminho, Arquivo.capturar(v)) and not Arquivo.ler(caminho).is_empty(), "Grava depois de pular")
	var antes := retrato(v)
	fechar()
	v = await nova(caminho)
	v.rotinas.preparar_mapa()
	conferir(not v.esperando and not v.nascendo and no_lugar(v) and retrato(v) == antes, "E abre igual, sem repetir o começo")
	fechar()

# --- Puxar estrada da praça (Jean, 27 dez: a praça nova não tem rua, e só o último metro soltava) ----------------------

# O que o clique naquele ponto faz, com a mão vazia, arrastando 8 m pra fora. `da_frente`: a câmera do lado da mão, pra
# copa não ficar na frente da beira.
func clique_na_beira(v, q: Vector2, da_frente := true) -> Dictionary:
	var c = v.construcao
	var P = v.cidade.praca
	if da_frente:
		v.giro = Vector2.DOWN.angle_to(P.centro.direction_to(q)) * -1.0
		v.atualizar_camera()
	var a := na_tela(v, q)
	mexer(v, a)
	for i in 12:
		v._physics_process(DT)
	var acesa: float = c.beira_acesa
	botao(v, a, true)
	andar(v, DT)
	var d := {acesa = acesa, estrada = c.tipo == "Estrada", mapa = v.ancora != null, pega = v.segurado, verde = false, motivo = "", inicio = c.inicio}
	if d.estrada:
		var b := na_tela(v, P.centro + P.centro.direction_to(q) * (P.raio + 8.0))
		mexer(v, b, MOUSE_BUTTON_MASK_LEFT, b - a)
		andar(v, DT)
		d.verde = c.local_livre
		d.motivo = c.motivo
		d.inicio = c.inicio
		botao(v, b, false)
	else:
		botao(v, a, false)
	andar(v, DT)
	if v.segurado:
		v.segurado.transform = v.pose_original
		v.segurado = null
		v.na_mao = false
	v.tutu.fechar()
	v.cancelar()
	return d

func puxar() -> void:
	# A beira inteira, sem as quatro ruas do começo no caminho.
	Semente.com_ruas = false
	var v = await nova()
	clicar_em(v, Praca.REGIAO.centro + Vector2(4, -3))
	Semente.com_ruas = true
	while v.nascendo:
		v._physics_process(DT)
	var c = v.construcao
	var P = v.cidade.praca
	v.destino_da_camera = null
	v.alvo = v.centro_da_praca()
	v.inclinacao = 1.0
	v.distancia = 60.0
	v.atualizar_camera()
	# Ninguém passeando: quem cruza a frente do dedo é pego no lugar da beira.
	for m in v.rotinas.moradores:
		m.esperar()
		m.tempo = 9999.0
		m.corpo.position = v.solo_em(Vector3(P.centro.x + 30.0, 0, P.centro.y))
	var rumos := range(24).map(func(k): return Vector2.from_angle(TAU * k / 24.0 + 0.03))
	# As pilhas do começo, as pedras da ilha e o Tutu, no caminho da estrada até 9 m da beira.
	var no_caminho: Array = v.lenha.pilhas.keys() + v.caixas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb")) + [v.tutu.corpo]
	var ocupado: Callable = func(d: Vector2, folga: float): return no_caminho.any(func(n):
		return plano(n.position).distance_to(Geometry2D.get_closest_point_to_segment(plano(n.position), P.centro, P.centro + d * (P.raio + 9.0))) < folga + (2.5 if n == v.tutu.corpo else 0.0))
	var sai := true
	var na_beira := true
	var acende := true
	var quantas := 0
	for longe in [-2.9, -2.0, -0.5, 0.0, 0.7, 1.4]:
		for d: Vector2 in rumos:
			var q: Vector2 = P.centro + d * (P.raio + longe)
			if ocupado.call(d, 3.5):
				continue
			var r := clique_na_beira(v, q)
			if r.pega != null or (not r.estrada and not r.mapa):
				continue
			quantas += 1
			sai = sai and r.estrada and r.verde
			na_beira = na_beira and r.inicio != null and absf(r.inicio.distance_to(P.centro) - (P.raio - 0.5)) < 0.05 and P.centro.direction_to(r.inicio).dot(d) > 0.999
			acende = acende and r.acesa == 1.0
	conferir(quantas > 80 and sai, "Logo que a praça nasce, o arrasto solta estrada verde de 2,9 m dentro a 1,4 m fora da beira (%d cliques)" % quantas)
	conferir(na_beira, "Ela sai sempre da beira, no rumo da mão")
	conferir(acende, "E a beira acende antes do clique")
	var do_mapa := true
	for longe in [-4.5, -3.3, 1.8, 3.5]:
		for d: Vector2 in rumos:
			var q: Vector2 = P.centro + d * (P.raio + longe)
			var r := clique_na_beira(v, q)
			do_mapa = do_mapa and not r.estrada and r.acesa == 0.0 and (r.mapa or r.pega != null or ocupado.call(d, 3.5))
	conferir(do_mapa, "No meio da praça e na grama o arrasto segue puxando o mapa, com a beira apagada")
	# Um clique sem arrastar não deixa nada na mão.
	var folga: Callable = func(d: Vector2) -> float: return no_caminho.map(func(n): return plano(n.position).distance_to(P.centro + d * P.raio)).min()
	var livre: Vector2 = rumos.reduce(func(a, b): return b if folga.call(b) > folga.call(a) else a)
	var ali := na_tela(v, P.centro + livre * (P.raio - 2.0))
	mexer(v, ali)
	botao(v, ali, true)
	botao(v, ali, false)
	andar(v, 0.1)
	conferir(c.tipo == "" and v.ancora == null, "Clique parado na beira não faz nada")
	# Aldeão, pilha e casa na beira vêm antes.
	var m = v.rotinas.moradores[0]
	var onde: Vector2 = P.centro + livre * (P.raio - 1.0)
	m.corpo.position = v.solo_em(Vector3(onde.x, 0, onde.y))
	conferir(clique_na_beira(v, onde).pega == m.corpo, "Aldeão em cima da beira é pego")
	m.corpo.position = v.solo_em(Vector3(P.centro.x + 40.0, 0, P.centro.y))
	var pilha: Node3D = v.lenha.pilhas.keys()[0]
	var antes: Vector3 = pilha.position
	pilha.position = v.solo_em(Vector3(onde.x, 0, onde.y))
	conferir(clique_na_beira(v, onde).pega == pilha, "Pilha também")
	pilha.position = antes
	# A copa entre a câmera e a beira: ali se vê a árvore, e o arrasto é do mapa.
	v.inclinacao = 0.63
	v.giro = 0.0
	v.atualizar_camera()
	var atras := clique_na_beira(v, P.centro + Vector2(0, -(P.raio - 1.0)), false)
	conferir(not atras.estrada and atras.acesa == 0.0, "Atrás da copa não puxa")
	# Uma rua já feita atrás da copa (GPTÉCO, 27 dez): com a câmera baixa, o clique nela também é do mapa.
	var linha := PackedVector2Array()
	for passo in 12:
		linha.append(P.centro + Vector2(0, -(P.raio - 0.5 + passo)))
	c.restaurar({tipo = "Estrada", piso = "ladrilho", transform = Transform3D(), lote = Rect2(), pontos = linha, feitos = [99.0, 99.0, 99.0], pagos = [true, true, true]})
	var nova_rua: Dictionary = c.historico.back()
	var onde_passa: Vector2 = P.centro + Vector2(0, -(P.raio + 4.0))
	v.inclinacao = 0.45
	v.atualizar_camera()
	conferir(v.desejos.na_frente(v.solo_em(Vector3(onde_passa.x, 0, onde_passa.y))) and c.saida_do_arrasto(onde_passa) != null, "Uma rua pronta passa atrás da copa")
	atras = clique_na_beira(v, onde_passa, false)
	conferir(not atras.estrada and atras.mapa, "Clicar na copa com a rua atrás puxa o mapa, não a estrada")
	v.inclinacao = 1.3
	v.atualizar_camera()
	conferir(clique_na_beira(v, onde_passa, false).estrada, "De cima, sem a copa na frente, a mesma rua puxa")
	c.demolicao.tirar_estrada(nova_rua)
	# De mais longe, pra mão não passar por cima dos botões embaixo da tela.
	v.inclinacao = 1.0
	v.distancia = 100.0
	v.atualizar_camera()
	# Botão Estrada: qualquer ponto da praça serve, até o meio, e a estrada começa onde a mão sai dela.
	var botao_ok := true
	var no_rumo := true
	for k in 12:
		var sai_por: Vector2 = Vector2.from_angle(TAU * k / 12.0 + 0.1)
		if ocupado.call(sai_por, 5.0):
			continue
		for de: Vector2 in [P.centro, P.centro - sai_por * 5.0, P.centro + sai_por.orthogonal() * 4.0, P.centro + sai_por * (P.raio - 1.5)]:
			c.selecionar("Estrada")
			mexer(v, na_tela(v, de))
			andar(v, DT)
			botao_ok = botao_ok and c.tinta.albedo_color.g > c.tinta.albedo_color.r
			botao(v, na_tela(v, de), true)
			botao(v, na_tela(v, de), false)
			for passo in 7:
				mexer(v, na_tela(v, de.lerp(P.centro + sai_por * (P.raio + 9.0), (passo + 1) / 7.0)))
				andar(v, DT)
			botao_ok = botao_ok and c.local_livre
			no_rumo = no_rumo and P.centro.direction_to(c.trilha[0]).dot(sai_por) > 0.85 and c.fim.distance_to(P.centro + sai_por * (P.raio + 9.0)) < 1.6
			v.cancelar()
	conferir(botao_ok and no_rumo, "Pelo botão Estrada ela sai clicando em qualquer ponto da praça, até no meio")
	# Construída de verdade; na boca dela, o meio da praça continua do mapa.
	c.selecionar("Estrada")
	for q: Vector2 in [P.centro + livre * 3.0, P.centro + livre * (P.raio + 12.0)]:
		mexer(v, na_tela(v, q))
		andar(v, DT)
		botao(v, na_tela(v, q), true)
		botao(v, na_tela(v, q), false)
		andar(v, DT)
	v.cancelar()
	conferir(c.obras.size() == 1 and c.ligado(c.obras[0].trilha[0]) and c.na_praca(c.obras[0].trilha[0]), "O segundo clique constrói, ligada na praça")
	var na_boca := clique_na_beira(v, P.centro + livre * (P.raio - 2.5))
	conferir(not na_boca.estrada and na_boca.acesa == 0.0, "Na frente da boca de uma rua a beira não acende nem puxa outra por cima")
	var na_rua = c.saida_do_arrasto(P.centro + livre * (P.raio + 1.2))
	conferir(na_rua != null and na_rua.via != null, "Clicar na rua, colada na praça, puxa dela")
	# As contas da borda.
	var certo := true
	for forma in [P, Praca.redonda(Vector2(20.4, -31.2), 8.5, 0.9)]:
		for i in 300:
			var q: Vector2 = forma.centro + Vector2.from_angle(i * 2.4) * (i * 0.06)
			var ate: Vector2 = forma.centro + Vector2.from_angle(i * 1.7) * 25.0
			certo = certo and forma.dentro(forma.borda(q), 0.49) and not forma.dentro(forma.borda(q), 0.51)
			var s: Vector2 = forma.saida(q, ate)
			certo = certo and forma.dentro(s, 0.49) and not forma.dentro(s, 0.51)
	conferir(certo, "A saída fica sempre a meio metro da beira, em qualquer praça")
	fechar()

# Sair no meio: a ilha seguinte não herda a árvore pela metade.
func largar() -> void:
	var v = await nova()
	clicar_em(v, Praca.REGIAO.centro)
	andar(v, 1.0)
	conferir(preload("res://arvore_desejos.gd").materiais.folhas.get_shader_parameter("queda") > 0.5, "No meio, sem folhas ainda")
	var caminho: String = jogo.caminho
	jogo.salvar()
	conferir(jogo.carregar(caminho), "Carrega com a cena no meio")
	jogo.set_physics_process(false)
	await physics_frame
	await physics_frame
	jogo.abrir()
	v = jogo.vila
	v.set_physics_process(false)
	andar(v, 0.2)
	conferir(not v.nascendo and not v.esperando and no_lugar(v) and v.lenha.pilhas.size() == v.KIT.size(), "O save abre direto na vila, sem repetir a cena")
	fechar()

func menu() -> void:
	var v = await nova()
	andar(v, 0.2)
	jogo.abrir_menu()
	conferir(jogo.menu.visible and v.esperando, "O menu de pausa abre com a semente na mão")
	jogo.menu.salvar(1)
	conferir(jogo.menu.aviso.text == tr("SEM_NADA_PRA_SALVAR"), "Salvar avisa que falta plantar")
	jogo.menu.hide()
	jogo.fechar_menu()
	v.set_physics_process(false)
	andar(v, 0.2)
	conferir(v.esperando and v.semente.no.visible == (v.semente.ponto != null), "Fechou, continua esperando")
	# Clique e Esc antes do próximo passo (GPTÉCO, 27 dez): o clique não pode esperar o menu fechar.
	var dentro := na_tela(v, Praca.REGIAO.centro + Vector2(3, 2))
	for solta in [true, false]:
		botao(v, dentro, true)
		if solta:
			botao(v, dentro, false)
		else:
			# Apertou, puxou e o menu abriu: o soltar se perde na pausa.
			mexer(v, dentro + Vector2(30, 10), MOUSE_BUTTON_MASK_LEFT, Vector2(30, 10))
		tecla(v, KEY_ESCAPE)
		conferir(jogo.menu.visible, "Esc abre o menu com o clique ainda por ler")
		jogo.menu.hide()
		jogo.fechar_menu()
		v.set_physics_process(false)
		var alvo: Vector3 = v.alvo
		andar(v, 0.1)
		mexer(v, dentro + Vector2(90, 40), 0, Vector2(60, 30))
		andar(v, 0.1)
		conferir(v.esperando and v.ancora == null and v.semente.apertou == null and v.alvo.is_equal_approx(alvo), "Clique e Esc não plantam" if solta else "Esc no meio do arrasto: a câmera não anda sem botão")
	# Uma partida de verdade carregada por cima da espera, e de volta ao menu.
	v.semente.plantar(Praca.REGIAO.centro + Vector2(5, 5))
	var guardado: String = jogo.caminho + ".outro"
	conferir(Arquivo.gravar(guardado, Arquivo.capturar(v)), "Grava")
	fechar()
	v = await nova()
	conferir(v.esperando and jogo.carregar(guardado), "Carrega um save com a semente ainda na mão")
	jogo.set_physics_process(false)
	await physics_frame
	await physics_frame
	jogo.abrir()
	v = jogo.vila
	v.set_physics_process(false)
	conferir(not v.esperando and v.desejos.colocada and v.cidade.praca.centro.is_equal_approx(Praca.REGIAO.centro + Vector2(5, 5)), "O save abre com a praça dele")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(guardado))
	fechar()

# --- Plantada em cada ponto -------------------------------------------------------------------------------

# O teste de toda ilha: qualquer ponto da região tem chão firme, saída a pé, madeira e pedra perto e terreno pra crescer.
func terreno() -> void:
	var altura := Callable(Chao, "altura_de_fabrica")
	var pior := 0.0
	var encosta := 0.0
	var cabe := true
	for x in range(-11, 12):
		for z in range(-11, 12):
			if Vector2(x, z).length() > 11.0:
				continue
			var c: Vector2 = Praca.REGIAO.centro + Vector2(x, z)
			cabe = cabe and Praca.cabe(c, Praca.RAIO_DA_NOVA, altura)
			var e := Vector2(INF, -INF)
			for k in 60:
				var q := c + Vector2.from_angle(TAU * k / 12) * (1 + k / 12) * 1.8
				e = Vector2(minf(e.x, altura.call(q.x, q.y)), maxf(e.y, altura.call(q.x, q.y)))
			pior = maxf(pior, e.y - e.x)
			encosta = maxf(encosta, mais_ingreme(c, altura))
	print("  no pior ponto: desnível da praça ", snappedf(pior, 0.01), " m, encosta em volta ", snappedf(encosta, 0.1), "°")
	conferir(encosta < 16.0, "Chão manso em volta: a borda aplainada não passa dos 25° da estrada (caso `ladeira`)")
	conferir(cabe, "A praça cabe em toda a região, de metro em metro")
	for d: Vector2 in pontos:
		var v = await nova()
		v.semente.plantar(Praca.REGIAO.centro + d)
		v._physics_process(0.1)
		var c: Vector2 = v.cidade.praca.centro
		var r = v.rotinas
		var madeira := 0
		var pedra := 0
		var perto_m := INF
		var perto_p := INF
		for n in r.reservas:
			var longe := plano(n.position).distance_to(c)
			if n.scene_file_path.ends_with("/pedra.glb"):
				pedra += int(longe < 60.0)
				perto_p = minf(perto_p, longe)
			else:
				madeira += int(longe < 45.0)
				perto_m = minf(perto_m, longe)
		var bom := 0
		var total := 0
		for x in range(-40, 41, 4):
			for z in range(-40, 41, 4):
				var q := c + Vector2(x, z)
				if Vector2(x, z).length() > 40.0 or v.cidade.praca.dentro(q, -4.0):
					continue
				total += 1
				var alturas := PackedFloat32Array()
				for k in 9:
					alturas.append(v.relevo.altura_em(q.x + (k % 3 - 1) * 2.5, q.y + (k / 3 - 1) * 2.5))
				var medida: Dictionary = Chao.classificar(alturas, 5.0)
				bom += int(medida.faixa != "ingreme" and medida.altura > 1.9)
		# A pé, até a beira em 12 rumos e até as fontes mais perto.
		var saidas := 0
		for k in 12:
			var q := c + Vector2.from_angle(TAU * k / 12) * 36.0
			var fim: Vector2i = r.perto(q)
			saidas += int(not r.mapa.get_id_path(r.perto(c + Vector2.from_angle(TAU * k / 12) * 7.0), fim).is_empty())
		print("  ", d.round(), "  árvores em 45 m ", madeira, " (", snappedf(perto_m, 0.1), ")  pedras em 60 m ", pedra, " (", snappedf(perto_p, 0.1), ")  chão bom ", 100 * bom / total, "%  saídas ", saidas)
		conferir(madeira >= 8 and pedra >= 2 and bom * 2 > total and saidas >= 10, "Terreno pra vila crescer")
		fechar()

func plantada() -> void:
	for d: Vector2 in pontos:
		var v = await nova()
		var onde: Vector2 = Praca.REGIAO.centro + d
		v.semente.plantar(onde)
		var p = v.cidade.praca
		var ok: bool = p.centro.is_equal_approx(onde) and v.construcao.praca == p and v.fixos.size() == 2
		conferir(ok and is_equal_approx(v.calcada.position.y, v.altura_da_vila) and absf(v.relevo.altura_em(onde.x, onde.y) - v.altura_da_vila) < 0.02, "%s: praça no lugar e no chão" % d.round())
		var pilhas: Array = v.lenha.pilhas.keys()
		var quanto := {}
		for n in pilhas:
			quanto[v.lenha.pilhas[n].tipo] = quanto.get(v.lenha.pilhas[n].tipo, 0) + v.lenha.pilhas[n].quantidade
		var margens: Array = pilhas.map(func(n): return p.margem(plano(n.position)))
		conferir(pilhas.size() == 8 and quanto == {madeira = 60, pedra = 16, trigo = 100} and margens.min() > 1.5 and margens.max() < 5.0, "  O kit inteiro, colado na praça")
		var fontes: Array = v.rotinas.reservas.keys()
		conferir(fontes.all(func(n): return p.margem(plano(n.position)) > 1.4 and pilhas.all(func(k): return plano(k.position).distance_to(plano(n.position)) > 1.5)), "  Nenhuma árvore ou pedra na praça nem nas pilhas")
		v._physics_process(0.1)
		var r = v.rotinas
		conferir(r.moradores.all(func(m): return r.ligado_a_praca(plano(m.corpo.position)) or not r.calcular_rota(m.corpo.position, Vector3(onde.x, 0, onde.y + 7.0), "voltar", 0.0).is_empty()), "  Todo mundo chega na praça a pé")
		fechar()

# A praça e a árvore ficam retas pra câmera, no começo e girando com a semente na mão; plantou, ficam.
func girar() -> void:
	for k in 12:
		var quanto := TAU * (k + 1) / 12 * (1 if k % 2 else -1)
		var onde: Vector2 = Praca.REGIAO.centro + pontos[(k * 5) % pontos.size()]
		var v = await nova()
		var antes: float = v.giro
		v.semente.mirar(v.solo_em(Vector3(onde.x, 0, onde.y)))
		conferir(de_frente(v, v.semente.previa), "Sem girar a câmera, a prévia já está de frente") if k == 0 else null
		# Com o botão direito, aos poucos: a prévia segue em todo passo.
		var segue := true
		while absf(v.giro - antes) < absf(quanto) - 0.001:
			mexer(v, Vector2(700, 400), MOUSE_BUTTON_MASK_RIGHT, Vector2(-clampf(antes + quanto - v.giro, -0.4, 0.4) / 0.008, 0))
			v.semente.passo(DT)
			v.semente.mirar(v.solo_em(Vector3(onde.x, 0, onde.y)))
			segue = segue and de_frente(v, v.semente.previa)
		v.semente.plantar(onde)
		var p = v.cidade.praca
		var certo: bool = de_frente(v, v.calcada) and de_frente(v, v.desejos.no) and is_equal_approx(v.calcada.rotation.y, p.giro) and is_equal_approx(v.desejos.no.rotation.y, p.giro) and v.construcao.praca == p
		conferir(segue and certo and v.semente.motivo == "", "%d° em %s: a prévia segue, e a praça e a árvore nascem de frente" % [roundi(rad_to_deg(quanto)), onde.round()])
		var pilhas: Array = v.lenha.pilhas.keys()
		var margens: Array = pilhas.map(func(n): return p.margem(plano(n.position)))
		var de_gente: float = pilhas.map(func(n): return v.rotinas.moradores.map(func(m): return plano(m.corpo.position).distance_to(plano(n.position))).min()).min()
		var do_gato: float = pilhas.map(func(n): return plano(v.tutu.corpo.position).distance_to(plano(n.position))).min()
		var entre := INF
		for i in pilhas.size():
			for j in i:
				entre = minf(entre, plano(pilhas[i].position).distance_to(plano(pilhas[j].position)))
		var fontes: Array = v.rotinas.reservas.keys()
		var das_fontes: float = pilhas.map(func(n): return fontes.map(func(f): return plano(f.position).distance_to(plano(n.position))).min()).min()
		print("  margem ", snappedf(margens.min(), 0.1), " a ", snappedf(margens.max(), 0.1), "  gente ", snappedf(de_gente, 0.1), "  Tutu ", snappedf(do_gato, 0.1), "  entre ", snappedf(entre, 0.1), "  fontes ", snappedf(das_fontes, 0.1))
		conferir(pilhas.size() == 8 and margens.min() > 1.5 and margens.max() < 8.0 and entre > 1.5 and de_gente > 0.9 and do_gato > 1.9 and das_fontes > 1.4, "  O kit cabe sem cair em cima de ninguém")
		v._physics_process(0.1)
		var r = v.rotinas
		conferir(r.moradores.all(func(m): return r.ligado_a_praca(plano(m.corpo.position)) or not r.calcular_rota(m.corpo.position, Vector3(onde.x, 0, onde.y + 7.0), "voltar", 0.0).is_empty()), "  Todo mundo chega na praça a pé")
		v.giro += 1.0
		v._physics_process(0.1)
		conferir(certo and is_equal_approx(v.calcada.rotation.y, p.giro) and is_equal_approx(v.desejos.no.rotation.y, p.giro) and absf(angle_difference(p.giro, v.giro - 1.0)) < 0.001, "  Girar a câmera depois não mexe em nada")
		v.vista(1)
		var no_meio: Vector3 = v.camera.global_position - v.centro_da_praca()
		conferir(de_frente(v, v.desejos.no) and absf(angle_difference(atan2(no_meio.x, no_meio.z), p.giro)) < 0.001, "  A vista 1 olha bem de frente, com a praça no meio")
		fechar()

# A frente do modelo (+Z, a do medalhão) aponta pro lado em que a câmera está?
func de_frente(v, no: Node3D) -> bool:
	var frente: Vector3 = no.global_basis.z
	var olhar: Vector3 = v.camera.global_basis.z
	return absf(angle_difference(atan2(frente.x, frente.z), atan2(olhar.x, olhar.z))) < 0.001

# Plantar na ilha montada tem de dar o mesmo que abrir um save com a praça ali.
func igual_ao_save() -> void:
	for d: Vector2 in [Vector2.ZERO, Vector2(11, 0), Vector2(-7, -8)]:
		var v = await nova()
		v.giro += d.x * 0.2
		v.semente.plantar(Praca.REGIAO.centro + d)
		v.rotinas.preparar_mapa()
		var caminho := "user://semente-igual-%d.save" % Time.get_ticks_usec()
		conferir(Arquivo.gravar(caminho, Arquivo.capturar(v)) and not Arquivo.ler(caminho).is_empty(), "%s: grava e lê" % d)
		var antes := retrato(v)
		fechar()
		v = await nova(caminho)
		v.rotinas.preparar_mapa()
		var depois := retrato(v)
		for chave in antes:
			conferir(antes[chave] == depois[chave], "  %s igual ao save aberto" % chave)
		fechar()

func retrato(v) -> Dictionary:
	var r = v.rotinas
	var grade := PackedFloat32Array()
	var gato := PackedByteArray()
	var grama := PackedByteArray()
	for x in range(-60, 73):
		for z in range(-42, 91):
			var id := Vector2i(x, z)
			grade.append(-1.0 if r.mapa.is_point_solid(id) else r.mapa.get_point_weight_scale(id))
			gato.append(int(v.tutu.mapa.is_point_solid(id)))
			grama.append(int(v.paisagem.tem_grama(Vector2(id))))
	return {
		praca = v.cidade.praca.dados(), altura = v.altura_da_vila, calcada = [v.calcada.position, v.calcada.rotation], arvore = [v.desejos.no.position, v.desejos.no.rotation],
		lotes = v.fixos.map(func(f): return [f.position.snapped(Vector2.ONE * 0.001), f.size.snapped(Vector2.ONE * 0.001)]),
		grade = grade, grade_do_tutu = gato, celulas = r.celulas_praca, assentos = r.assentos_da_praca(), grama = grama, chao = v.relevo.salvar().alturas,
		ruas = v.construcao.historico.map(func(o): return [o.trilha, o.piso, o.feitos, o.pagos, v.construcao.obras.has(o)]), patio = v.patio_da_vila(), kit = v.lenha.pilhas.keys().map(func(n): return [n.position.snapped(Vector3.ONE * 0.01), v.lenha.pilhas[n].quantidade, n.get_meta("kit", false)]),
	}

# A ilha 1 é plana na região inteira. O corte redondo é pras próximas: num chão torto, a praça fica plana e a borda sobe
# menos que os 25° que a estrada aceita.
func ladeira() -> void:
	var altura := Callable(Chao, "altura_de_fabrica")
	var achou := Vector2.INF
	var maior := 0.0
	# O lugar mais torto em que a praça ainda cabe, fora de penhasco e de água.
	for x in range(-90, 91, 3):
		for z in range(-90, 91, 3):
			var c := Vector2(x, z)
			if not Praca.cabe(c, Praca.RAIO_DA_NOVA, altura):
				continue
			var e := Vector2(INF, -INF)
			for k in 60:
				var y: float = altura.call(c.x + cos(TAU * k / 12) * 1.8 * (1 + k / 12), c.y + sin(TAU * k / 12) * 1.8 * (1 + k / 12))
				e = Vector2(minf(e.x, y), maxf(e.y, y))
			if e.y - e.x > maior and mais_ingreme(c, altura) < 16.0:
				maior = e.y - e.x
				achou = c
	var v = await nova()
	v.semente.plantar(achou)
	var p = v.cidade.praca
	var plana := 0.0
	for k in 72:
		for i in 19:
			var q: Vector2 = achou + Vector2.from_angle(TAU * k / 72) * i * 0.5
			plana = maxf(plana, absf(v.relevo.altura_em(q.x, q.y) - v.altura_da_vila))
	var sobe := mais_ingreme(achou, v.relevo.altura_em)
	print("  em ", achou, ": desnível de ", snappedf(maior, 0.01), " m; borda até ", snappedf(sobe, 0.1), "° (antes, ", snappedf(mais_ingreme(achou, altura), 0.1), "°)")
	conferir(plana < 0.02, "A praça fica plana")
	conferir(maior > 0.8 and sobe < 25.0, "Num chão torto, a estrada ainda sobe a borda")
	conferir(p.nivel() == v.altura_da_vila, "A altura sai do lugar, sem ir no save")
	fechar()

# --- As quatro ruas do começo (Jean, 30 dez) ---------------------------------------------------------------

func rumo_da_rua(v, o: Dictionary) -> float:
	return rad_to_deg(v.cidade.praca.plano(o.trilha[-1]).angle())

func ruas() -> void:
	var v = await nova()
	v.giro += 0.7
	andar(v, 0.6)
	clicar_em(v, Praca.REGIAO.centro + Vector2(3, 2))
	var c = v.construcao
	var p = v.cidade.praca
	var lista: Array = c.historico.duplicate()
	var faixas: Array = lista.map(func(o): return o.modelo.get_child(0))
	andar(v, 1.0)
	conferir(faixas.all(func(f): return not f.visible), "No começo da cena as ruas ainda não aparecem")
	while v.semente.cena != null and v.semente.cena.t < 4.8:
		andar(v, DT)
	conferir(faixas.all(func(f): return f.visible and f.position.y < -0.01), "Com as pedras na beira, elas saem do chão")
	while v.nascendo:
		andar(v, DT)
	conferir(faixas.all(func(f): return f.visible and f.position.y == 0.0), "E no fim estão no lugar")
	conferir(lista.size() == 4 and c.obras.is_empty() and lista.all(func(o): return o.piso == "ladrilho" and o.vias.all(func(g): return g.all(func(r): return r.pronta))), "Quatro ruas de ladrilho, prontas")
	var rumos: Array = lista.map(func(o): return roundi(rumo_da_rua(v, o) + 360.0) % 360)
	rumos.sort()
	conferir(rumos == [0, 90, 180, 270] and lista.all(func(o): return absf(angle_difference(deg_to_rad(snappedf(rumo_da_rua(v, o), 90.0)), deg_to_rad(rumo_da_rua(v, o)))) < 0.001), "Uma pra cada lado, retas com a praça girada")
	conferir(lista.all(func(o): return is_equal_approx(p.margem(o.trilha[-1]), 12.0)), "Com 12 m cada, no chão manso")
	conferir(v.lenha.pilhas.values().reduce(func(t, n): return t + n.quantidade, 0) == 176, "De graça: o kit continua inteiro")
	var longe := func(n): return lista.map(func(o): return c.distancia_da_trilha(plano(n.position), o.trilha)).min()
	conferir(v.rotinas.reservas.keys().all(func(n): return longe.call(n) > 2.0) and v.lenha.pilhas.keys().all(func(n): return longe.call(n) > 1.9), "Nenhuma árvore, pedra ou pilha em cima delas")
	# Uma casa encosta nelas como em qualquer rua.
	v.rotinas.preparar_mapa()
	var ao_lado: Vector2 = p.mundo(Vector2(p.raio + 8.0, 4.2))
	c.selecionar("Casa")
	v.cursor = Vector2(-1, -1)
	c.atualizar(v.solo_em(Vector3(ao_lado.x, 0, ao_lado.y)))
	conferir(c.local_livre, "Dá pra pôr uma casa na beira dela")
	c.confirmar()
	var casa: Dictionary = c.historico.back()
	conferir(casa.tipo == "Casa" and not c.sem_rua(casa.modelo), "E a casa fica ligada na rua")
	c.demolicao.demolir_obra(casa, {madeira = 0, pedra = 0})
	# E puxa outra da ponta.
	conferir(c.ponta_perto(lista[0].trilha[-1]) != null, "A ponta aceita outra estrada")
	# Demolir não devolve nada: nem inteira, nem um pedaço.
	var pilhas: int = v.lenha.pilhas.size()
	conferir(c.demolicao.recuperavel({trecho = true, pedacos = [{obra = lista[0], de = 2.0, ate = 6.5}]}) == {madeira = 0, pedra = 0}, "  Nem de um pedaço")
	for o: Dictionary in lista:
		var tudo := [{obra = o, de = 0.0, ate = c.comprimento_da_trilha(o.trilha)}]
		var volta: Dictionary = c.demolicao.recuperavel({trecho = true, pedacos = tudo})
		conferir(volta == {madeira = 0, pedra = 0}, "  Nada volta")
		c.demolicao.demolir_pedacos(tudo, volta)
	conferir(c.historico.filter(func(o): return o.tipo == "Estrada").is_empty() and c.vias.is_empty() and v.lenha.pilhas.size() == pilhas, "O martelo leva as quatro, sem sobrar material no chão")
	fechar()

# Rua de graça não dá pedra de presente (Jean, 1 jan): nem inteira, nem cortada no meio, nem depois de emendar outra nela, nem
# depois do save. A emendada, que é paga, segue devolvendo a pedra entregue e ainda não assentada, e só ela.
func rua_de_graca() -> void:
	var v = await nova()
	v.semente.plantar(Praca.REGIAO.centro)
	var gratis: Array = v.construcao.historico.duplicate()
	var havia := pedra_da_ilha(v)
	conferir(demolir_rua(v, gratis[0], 4.0, 8.0) == 0 and v.construcao.historico.size() == 5, "Cortada no meio, sobram duas pontas e nenhuma pedra")
	# Uma emendada na ponta e outra de lado, cada uma com duas pedras entregues e nada assentado.
	var ponta := emendar(v, gratis[1].trilha[-1], gratis[1].trilha[0].direction_to(gratis[1].trilha[-1]))
	var lado := emendar(v, gratis[2].trilha[7], gratis[2].trilha[0].direction_to(gratis[2].trilha[-1]).orthogonal())
	conferir([ponta, lado].all(func(o): return o.cobra.count(true) >= 3 and o.pagos.count(true) == 2), "As emendadas são cobradas")
	conferir(demolir_rua(v, gratis[1], 4.0, 8.0) == 0, "Cortada no meio com outra emendada na ponta, nada")
	# Uma nova por cima de uma de graça: sem a de baixo, os trechos dela passam a ser cobrados, mas ninguém pagou ainda.
	var em_cima := emendar(v, gratis[3].trilha[0], gratis[3].trilha[0].direction_to(gratis[3].trilha[-1]), 0)
	conferir(em_cima.cobra.count(false) >= 2 and demolir_rua(v, gratis[3]) == 0 and em_cima.cobra.count(false) == 0 and demolir_rua(v, em_cima) == 0, "Por baixo de outra, nada; e nem a de cima, que não recebeu pedra")
	conferir(pedra_da_ilha(v) == havia, "A ilha continua com a mesma pedra (%d)" % havia)
	var caminho := "user://semente-graca-%d.save" % Time.get_ticks_usec()
	conferir(Arquivo.gravar(caminho, Arquivo.capturar(v)) and not Arquivo.ler(caminho).is_empty(), "Grava e lê")
	var quantas: int = v.construcao.historico.size()
	fechar()
	v = await nova(caminho)
	var c = v.construcao
	conferir(c.historico.size() == quantas and c.obras.size() == 2 and pedra_da_ilha(v) == havia, "Depois do save, as mesmas ruas e a mesma pedra")
	var prontas: Array = c.historico.filter(func(o): return o not in c.obras)
	var inteira: Dictionary = prontas.filter(func(o): return c.comprimento_da_trilha(o.trilha) > 11.0)[0]
	conferir(demolir_rua(v, inteira, 4.0, 8.0) == 0, "Cortada depois do save, com outra emendada de lado, nada")
	for o: Dictionary in c.historico.filter(func(x): return x not in c.obras):
		conferir(demolir_rua(v, o) == 0, "  O que sobrou da de graça, nada")
	conferir(pedra_da_ilha(v) == havia, "E nenhuma pedra a mais no chão")
	for o: Dictionary in c.obras.duplicate():
		conferir(demolir_rua(v, o) == 2, "  A emendada devolve as duas pedras dela")
	conferir(pedra_da_ilha(v) == havia + 4 and c.historico.is_empty(), "Só voltaram as pedras pagas (%d, eram %d)" % [pedra_da_ilha(v), havia])
	fechar()

# Guardada e em pilhas.
func pedra_da_ilha(v) -> int:
	return v.armazens.total("pedra")

# O que o martelo diz que volta; o que cai no chão quem confere é pedra_da_ilha.
func demolir_rua(v, o: Dictionary, de := 0.0, ate := INF) -> int:
	return v.construcao.demolicao.demolir({obra = o, trecho = 0, pedacos = [{obra = o, de = de, ate = ate}]}).get("pedra", -1)

# Uma rua em obra saindo dali, com tantos trechos já pagos.
func emendar(v, de: Vector2, rumo: Vector2, pagas := 2) -> Dictionary:
	var c = v.construcao
	var traco := PackedVector2Array()
	for k in 20:
		traco.append(de + rumo * k)
	c.restaurar({tipo = "Estrada", piso = "ladrilho", transform = Transform3D(), lote = Rect2(), pontos = traco, feitos = [0.0, 0.0, 0.0, 0.0], pagos = range(4).map(func(k): return k < pagas)})
	return c.historico.back()

# As três regras de 1 jan juntas, na partida nova: a dica da estrada, prédio na frente da rua na hora da pedra e obra nova no
# caminho de quem leva. Nenhuma pedra some, nasce ou vai parar no chão.
func disputa() -> void:
	seed(7)
	var v = await nova()
	v.semente.plantar(Praca.REGIAO.centro)
	v.celeiros.consumindo = false
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	v.deus.tutu.passado = "madeira"
	v.mata.frutas.clear()
	# Só seis pedras, das pilhas do começo: dá pro prédio (4) e sobram 2 pra rua, que pede mais.
	var fica := 6
	for n in v.lenha.pilhas.keys():
		var s = v.lenha.pilhas[n]
		if s.tipo == "pedra":
			s.quantidade = mini(s.quantidade, fica)
			fica -= s.quantidade
	for n in v.rotinas.reservas:
		v.rotinas.reservas[n] = 0
	var c = v.construcao
	var gente: Array = v.rotinas.moradores
	for m in gente:
		if not m.idoso and m.corpo.visible:
			v.oficios.dar(m, "construtor")
	conferir(v.dica_do_comeco() == tr("OBJ_ESTRADA"), "A dica da estrada está no canto")
	var predio := perto_de(v, "Santuário", v.construcao.praca.centro, 22.0)
	conferir(not predio.is_empty() and v.dica_do_comeco() == tr("OBJ_ESTRADA"), "Pôr um prédio não some com a dica")
	var gratis: Dictionary = c.historico.filter(func(o): return o.tipo == "Estrada")[0]
	var rua := emendar(v, gratis.trilha[-1], gratis.trilha[0].direction_to(gratis.trilha[-1]), 0)
	conferir(v.dica_do_comeco() == "", "Puxar a rua some com ela")
	var havia := pedra_toda(v)
	var visto := {desviou = {}, pilhas = 0, conta = [], rua_antes = false}
	for i in int(240.0 / DT):
		var levam: Array = [] if i % 10 else gente.filter(func(m): return m.estado == "canteiro" and not m.caminho.is_empty() and plano(m.corpo.position).distance_to(m.caminho[-1]) > 7.0 and m.frete.get("tipo", m.material) == "pedra" and (m.madeira > 0 or m.frete.get("retirado", false)))
		for m in levam:
			var pra_rua: bool = m.trecho >= 0
			if visto.desviou.has(pra_rua):
				continue
			var antes: int = v.lenha.pilhas.values().filter(func(s): return s.tipo == "pedra").size()
			var tem: int = m.madeira + m.frete.get("qtd", 0)
			for adiante in [4.0, 7.0, 10.0, 13.0]:
				if m.cortada:
					break
				var casa := perto_de(v, "Casa", v.rotinas.ponto_adiante(m.caminho, plano(m.corpo.position), adiante), 0.0)
				if not casa.is_empty() and not m.cortada:
					c.demolicao.demolir({obra = casa})
			if not m.cortada:
				continue
			for k in 30:
				v._physics_process(DT)
			visto.desviou[pra_rua] = [tem == m.madeira + m.frete.get("qtd", 0), m.estado == "canteiro", v.lenha.pilhas.values().filter(func(s): return s.tipo == "pedra").size() <= antes]
			break
		v._physics_process(DT)
		# Estoque, caminho e entrega: a parte do prédio nunca vai pra rua.
		if v.armazens.total("pedra") + predio.entregue.pedra + gente.reduce(func(a, m): return a + (m.frete.qtd if is_same(m.obra, predio) and m.frete.get("retirado", false) and m.frete.tipo == "pedra" else 0), 0) < predio.custo.pedra:
			visto.rua_antes = true
		if i % 30 == 0 and pedra_toda(v) != havia:
			visto.conta.append([i, pedra_toda(v)])
	print("desvios (true = ia pra rua): ", visto.desviou, ", prédio ", predio.entregue, ", rua ", rua.pagos)
	conferir(visto.desviou.size() == 2 and visto.desviou.values().all(func(a): return a == [true, true, true]), "Casa na frente de quem leva pedra, pra rua e pro prédio: dá a volta com a mesma carga e nada no chão")
	conferir(predio.entregue.pedra == predio.custo.pedra and rua.pagos.count(true) == 6 - predio.custo.pedra and not visto.rua_antes, "O prédio recebe a dele sem a rua passar na frente, e ela fica com o que sobra")
	conferir(visto.conta.is_empty(), "A conta da pedra fecha o tempo todo (%d) %s" % [havia, visto.conta.slice(0, 3)])
	fechar()

func perto_de(v, tipo: String, q: Vector2, de: float) -> Dictionary:
	var c = v.construcao
	c.cancelar()
	c.selecionar(tipo)
	var achou := {}
	for raio in range(0, 12):
		for k in 24:
			var p := q + Vector2.from_angle(TAU * k / 24) * (de + raio * (1.0 if de > 0.0 else 0.2))
			var solo = v.solo_em(Vector3(p.x, 0, p.y))
			if solo == null or not achou.is_empty():
				continue
			c.atualizar(solo)
			if c.local_livre:
				c.confirmar()
				achou = c.obras.back()
	c.cancelar()
	return achou

# Guardada, em pilhas, nas costas, e já posta em prédio ou em trecho cobrado.
func pedra_toda(v) -> int:
	var soma := pedra_da_ilha(v)
	for m in v.rotinas.moradores:
		soma += (m.carga if m.tipo == "pedra" else 0) + (m.madeira if m.material == "pedra" else 0)
		if m.frete.get("retirado", false) and m.frete.tipo == "pedra":
			soma += m.frete.qtd
	for o in v.construcao.historico:
		if o.tipo == "Estrada":
			soma += range(o.pagos.size()).filter(func(k): return o.pagos[k] and o.cobra[k]).size()
		elif o.has("entregue"):
			soma += o.entregue.get("pedra", 0)
	return soma

# Perto da água e de ladeira a rua encurta, e some quando não cabem uns 4 m.
func ruas_curtas() -> void:
	var altura := Callable(Chao, "altura_de_fabrica")
	var v = await nova()
	v.semente.plantar(Praca.REGIAO.centro)
	var c = v.construcao
	var inteiras := 0
	var curtas := 0
	var nenhuma := 0
	var ruins := 0
	for x in range(-90, 91, 15):
		for z in range(-90, 91, 15):
			if not Praca.cabe(Vector2(x, z), Praca.RAIO_DA_NOVA, altura) or v.cidade.praca.centro.distance_to(Vector2(x, z)) < 45.0:
				continue
			v.cidade.praca.centro = Vector2(x, z)
			v.cidade.influencia.mudou()
			for k in 4:
				var rua: PackedVector2Array = v.semente.rua_que_cabe(TAU * k / 4)
				if rua.is_empty():
					nenhuma += 1
					continue
				inteiras += int(rua.size() == 13)
				curtas += int(rua.size() < 13)
				ruins += int(rua.size() < 5 or Array(rua).any(func(q): return v.relevo.altura_em(q.x, q.y) < 0.8))
				for i in range(4, rua.size()):
					ruins += int(absf(v.relevo.altura_em(rua[i].x, rua[i].y) - v.relevo.altura_em(rua[i - 3].x, rua[i - 3].y)) > 1.5)
	print("  inteiras ", inteiras, "  curtas ", curtas, "  sem rua ", nenhuma)
	conferir(inteiras > 0 and curtas + nenhuma > 0 and ruins == 0, "Na beira da ilha ela para antes da água e da ladeira")
	fechar()

# A subida mais forte em volta da praça, na média de 3 m, como a estrada mede.
func mais_ingreme(c: Vector2, altura: Callable) -> float:
	var pior := 0.0
	for k in 36:
		var u := Vector2.from_angle(TAU * k / 36)
		for i in range(9, 17):
			var a := c + u * i
			var b := c + u * (i + 3)
			pior = maxf(pior, absf(altura.call(b.x, b.y) - altura.call(a.x, a.y)) / 3.0)
	return rad_to_deg(atan(pior))
