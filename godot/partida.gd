extends Node

const HUD = preload("res://hud.gd")

const Arquivo = preload("res://arquivo.gd")
const Opcoes = preload("res://opcoes.gd")
const MenuPausa = preload("res://ui/menu_pausa.gd")
var teste_madeira := OS.is_debug_build() and OS.get_cmdline_user_args().has("--madeira-999")
var caminho := "user://avora.save"
var vila: Node3D
var iniciado := false
var carregado := false
# T1: o porte e o próximo nascimento são da cidade do jogador.
var nivel: int:
	get:
		return vila.cidade.nivel
	set(valor):
		vila.cidade.nivel = valor
var nascimento: float:
	get:
		return vila.cidade.nascimento
	set(valor):
		vila.cidade.nascimento = valor
var intervalo := 0.0
var tela := ColorRect.new()
var titulo := Label.new()
var resumo := Label.new()
var credito := Label.new()
var jogar := Button.new()
var zerar := Button.new()
var meta := Label.new()
var atalhos := Label.new()
var direita := VBoxContainer.new()
var erro := Label.new()
var menu: Control
# O menu guarda os dados validados até a nova ilha estar pronta.
var dados_pendentes := {}
var tempo_salvo := 0.0

func _ready() -> void:
	# M8: o menu e a tela inicial seguem com o jogo pausado; a vila é pausável.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if teste_madeira:
		caminho += ".teste"
	Opcoes.carregar()
	montar_vila()
	get_window().focus_exited.connect(perdeu_foco)
	var camada := CanvasLayer.new()
	add_child(camada)
	# U2: missões e atalhos no alto à direita, abaixo do som e do menu.
	direita.name = "Direita"
	direita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	direita.add_theme_constant_override("separation", 8)
	camada.add_child(direita)
	HUD.canto(direita, Control.PRESET_TOP_RIGHT, Vector2(-18, 72))
	direita.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	direita.add_child(meta)
	HUD.legenda(meta)
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	meta.size_flags_horizontal = Control.SIZE_SHRINK_END
	direita.add_child(atalhos)
	atalhos.name = "Atalhos"
	atalhos.text = tr("ATALHOS")
	HUD.legenda(atalhos, "CaixaHUDBruma")
	atalhos.size_flags_horizontal = Control.SIZE_SHRINK_END
	camada.add_child(erro)
	HUD.legenda(erro, "CaixaRecusa")
	HUD.canto(erro, Control.PRESET_CENTER_TOP, Vector2(0, 198))
	erro.hide()
	camada.add_child(tela)
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	montar_abertura()
	menu = MenuPausa.new(self)
	camada.add_child(menu)

func montar_vila() -> void:
	vila = preload("res://avora.tscn").instantiate()
	vila.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(vila)
	move_child(vila, 0)
	vila.pedir_menu.connect(abrir_menu)
	pausar(true)

# Trocar de janela salva e pausa com o menu aberto.
func perdeu_foco() -> void:
	salvar()
	abrir_menu()

func abrir_menu() -> void:
	if not iniciado or tela.visible or menu.visible:
		return
	vila.cancelar(true)
	vila.set_physics_process(false)
	vila.set_process_unhandled_input(false)
	get_tree().paused = true
	menu.abrir()

func fechar_menu() -> void:
	get_tree().paused = false
	if not tela.visible:
		vila.set_physics_process(true)
		vila.set_process_unhandled_input(true)

func _unhandled_input(event: InputEvent) -> void:
	if menu.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		menu.voltar()

func caminho_do_espaco(espaco: int) -> String:
	return "%s-espaco-%d.save" % [caminho.trim_suffix(".save"), espaco]

func dados_da_partida() -> Dictionary:
	return Arquivo.capturar(vila)

func salvar_espaco(espaco: int) -> bool:
	var ok := Arquivo.gravar(caminho_do_espaco(espaco), dados_da_partida())
	if ok:
		tempo_salvo = vila.tempo
	return ok

func progresso_sem_salvar() -> bool:
	return iniciado and vila.tempo - tempo_salvo > 0.5

# Carregar troca a ilha inteira por uma nova, lida do arquivo escolhido, e continua o jogo.
func carregar(arquivo: String) -> bool:
	dados_pendentes = Arquivo.ler(arquivo)
	if dados_pendentes.is_empty():
		return false
	var antiga := vila
	remove_child(antiga)
	antiga.queue_free()
	iniciado = false
	carregado = false
	resumo.text = tr("CARREGANDO")
	get_tree().paused = false
	montar_vila()
	return true

func montar_abertura() -> void:
	tela.color = HUD.cor("Veu")
	tela.color.a = 0.23
	var centro := CenterContainer.new()
	tela.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var painel := PanelContainer.new()
	centro.add_child(painel)
	painel.theme_type_variation = "Janela"
	var coluna := VBoxContainer.new()
	painel.add_child(coluna)
	coluna.custom_minimum_size.x = 470
	coluna.add_theme_constant_override("separation", 20)
	var ilha := Label.new()
	ilha.text = tr("ILHA_TITULO")
	ilha.theme_type_variation = "Subtitulo"
	var acoes := VBoxContainer.new()
	acoes.add_theme_constant_override("separation", 10)
	acoes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	acoes.custom_minimum_size.x = 340
	for item in [ilha, titulo, resumo, acoes, credito]:
		coluna.add_child(item)
	for texto in [ilha, titulo, resumo, credito]:
		texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.text = tr("JOGO_TITULO")
	titulo.theme_type_variation = "TituloGrande"
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resumo.text = tr("CARREGANDO")
	resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credito.text = tr("CREDITO_MODELO") + "\n" + tr("CREDITO_FONTES")
	credito.theme_type_variation = "TextoPequeno"
	for b in [jogar, zerar]:
		acoes.add_child(b)
		b.hide()
		var principal: bool = b == jogar
		b.custom_minimum_size.y = 58 if principal else 46
		b.theme_type_variation = "BotaoPrincipal" if principal else "BotaoPerigo"
	jogar.pressed.connect(comecar)
	zerar.pressed.connect(reiniciar)

func pausar(sim: bool) -> void:
	vila.set_physics_process(not sim)
	vila.set_process_unhandled_input(not sim)
	for n in vila.get_children():
		if n is Control:
			n.modulate.a = 0.0 if sim else 1.0
	direita.visible = not sim
	erro.visible = not sim and not erro.text.is_empty()
	tela.visible = sim
	vila.get_node("Mao").visible = not sim
	if sim:
		vila.cancelar()

func abrir() -> void:
	var d := Arquivo.ler(caminho) if dados_pendentes.is_empty() else dados_pendentes
	var aviso := ""
	if not d.is_empty():
		Arquivo.restaurar(vila,d)
		aviso = tr("SAVE_CARREGADO") + "\n\n"
	else:
		vila.realocar_fontes()
		if teste_madeira:
			vila.rotinas.estoque.madeira = 999
		var casas: Array = vila.construcao.casas_em_ordem()
		for i in range(vila.rotinas.moradores.size(),16):
			var m = vila.rotinas.nascer(casas[i % casas.size()])
			vila.acomodar(m.corpo,m.corpo.position)
	if d.is_empty() and FileAccess.file_exists(caminho):
		aviso = tr("SAVE_INVALIDO") + "\n\n"
	resumo.text = aviso + tr("OBJETIVO_JOGO") + "\n" + tr("CASA_ABRIGA")
	jogar.text = tr("COMECAR" if d.is_empty() else "CONTINUAR")
	jogar.show()
	jogar.grab_focus()
	zerar.visible = not d.is_empty()
	zerar.text = tr("COMECAR_DO_ZERO")
	carregado = true
	tempo_salvo = vila.tempo
	atualizar_hud()
	if not dados_pendentes.is_empty():
		dados_pendentes = {}
		comecar()

# Figurantes só na abertura. Não gastar estoques, movimentar moradores do
# save nem manter uma segunda ilha enquanto o jogador escolhe a partida.
var passeio: Array[Node3D] = []
var relogio_menu := 0.0

func mostrar_praca(dt: float) -> void:
	if passeio.is_empty():
		for i in 5:
			var pessoa: Node3D = vila.ALDEAO.instantiate()
			vila.add_child(pessoa)
			vila.Aparencia.aplicar(pessoa, 13 + i)
			var player: AnimationPlayer = pessoa.get_node("AnimationPlayer")
			player.get_animation("Man_Walk").loop_mode = Animation.LOOP_LINEAR
			player.play("Man_Walk")
			player.seek(i * 0.17)
			passeio.append(pessoa)
	relogio_menu += dt
	var centro: Vector2 = vila.construcao.CENTRO + Vector2(0,-3).rotated(-0.55)
	var foco := Vector3(centro.x, vila.get_node("Templo").position.y + 2, centro.y)
	vila.camera.look_at_from_position(foco + Vector3(34,23,11).rotated(Vector3.UP, relogio_menu * 0.045), foco)
	for i in passeio.size():
		var pessoa := passeio[i]
		var raio := 12.5 + (i % 2)
		var sentido := 1 if i % 2 else -1
		var angulo := i * TAU / passeio.size() + sentido * relogio_menu * 1.7 / raio
		var pos := centro + Vector2.from_angle(angulo) * raio
		var solo = vila.solo_em(Vector3(pos.x,0,pos.y))
		if solo != null:
			pessoa.position = solo
			pessoa.rotation.y = -angulo + (PI if sentido < 0 else 0.0)

func comecar() -> void:
	if not passeio.is_empty():
		for pessoa in passeio:
			pessoa.free()
		passeio.clear()
		vila.atualizar_camera()
	iniciado = true
	pausar(false)

func reiniciar() -> void:
	if zerar.text == tr("COMECAR_DO_ZERO"):
		zerar.text = tr("CONFIRMAR_APAGAR")
		return
	if DirAccess.remove_absolute(caminho) != OK:
		zerar.text = tr("FALHA_APAGAR")
		return
	iniciado = false
	get_tree().reload_current_scene()

func salvar() -> void:
	if not iniciado:
		return
	var gravou := Arquivo.gravar(caminho, dados_da_partida())
	if gravou:
		tempo_salvo = vila.tempo
	erro.text = "" if gravou else tr("FALHA_SALVAR")
	erro.visible = not erro.text.is_empty()
	erro.visible = not erro.text.is_empty()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED]:
		salvar()

func _physics_process(dt: float) -> void:
	if not carregado:
		if vila.solo_em(vila.get_node("Templo").position) != null:
			abrir()
		return
	if tela.visible and not iniciado:
		mostrar_praca(dt)
		return
	if tela.visible or menu.visible:
		return
	nascimento -= dt
	if nascimento <= 0:
		nascimento = randf_range(8,13)
		var casas: Array = []
		for n in vila.construcao.prontos:
			if vila.construcao.ficha_de(n).vagas > 0:
				casas.append(n)
		var p: int = vila.rotinas.moradores.size()
		if p >= 2 and p < vila.construcao.capacidade():
			vila.rotinas.nascer(casas.pick_random())
	atualizar_hud()
	intervalo += dt
	if intervalo + 0.000001 >= 15:
		intervalo = 0
		salvar()

func atualizar_hud() -> void:
	var r = vila.rotinas
	var p: int = r.moradores.size()
	while nivel < 2 and p >= [25,40][nivel]:
		nivel += 1
		vila.som.tocar("vitoria")
		r.fe += 30
		if nivel == 1:
			vila.missao("Vila")
		if nivel == 2:
			pausar(true)
			credito.hide()

			# Na vitória o título usa o tamanho de título de janela, para caber numa linha só.
			titulo.theme_type_variation = "Titulo"
			titulo.autowrap_mode = TextServer.AUTOWRAP_OFF
			titulo.text = tr("VITORIA_TITULO")
			resumo.text = tr("VITORIA_RESUMO") % [p,vila.milagres.alinhamento] + "\n" + tr("TEMPO_DE_JOGO") % maxi(1,roundi(vila.tempo/60))
			zerar.hide()
			jogar.text = tr("CONTINUAR_JOGANDO")
			jogar.grab_focus()
			salvar()
	r.porte = tr(["META_ALDEIA","META_VILA","META_CIDADE"][nivel]) % p
	meta.text = vila.objetivos()
	r.atualizar_painel()
