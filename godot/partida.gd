extends Node

const Arquivo = preload("res://arquivo.gd")
var teste_madeira := OS.is_debug_build() and OS.get_cmdline_user_args().has("--madeira-999")
var caminho := "user://avora.save"
var vila: Node3D
var iniciado := false
var carregado := false
var nivel := 0
var nascimento := 12.0
var intervalo := 0.0
var tela := ColorRect.new()
var titulo := Label.new()
var resumo := Label.new()
var jogar := Button.new()
var zerar := Button.new()
var meta := Label.new()
var erro := Label.new()

func _ready() -> void:
	if teste_madeira:
		caminho += ".teste"
	vila = preload("res://avora.tscn").instantiate()
	add_child(vila)
	pausar(true)
	get_window().focus_exited.connect(salvar)
	var camada := CanvasLayer.new()
	add_child(camada)
	camada.add_child(meta)
	meta.position = Vector2(430, 60)
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta.add_theme_constant_override("outline_size", 5)
	camada.add_child(erro)
	erro.position = Vector2(430, 140)
	erro.add_theme_constant_override("outline_size", 5)
	camada.add_child(tela)
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tela.color = Color("081e30c9")
	var centro := CenterContainer.new()
	tela.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var coluna := VBoxContainer.new()
	centro.add_child(coluna)
	coluna.add_theme_constant_override("separation", 18)
	for item in [titulo,resumo,jogar,zerar]:
		coluna.add_child(item)
	for texto in [titulo,resumo]:
		texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.text = "God’s Hand  •  Ilha de Ávora"
	titulo.add_theme_font_size_override("font_size", 38)
	titulo.modulate = Color("ffdf95")
	resumo.text = "Carregando a ilha…"
	resumo.add_theme_font_size_override("font_size", 19)
	jogar.hide()
	zerar.hide()
	jogar.pressed.connect(comecar)
	zerar.pressed.connect(reiniciar)
	for b in [jogar,zerar]:
		b.custom_minimum_size.y = 46
		b.add_theme_font_size_override("font_size", 20)

func pausar(sim: bool) -> void:
	vila.set_physics_process(not sim)
	vila.set_process_unhandled_input(not sim)
	for n in vila.get_children():
		if n is Control:
			n.modulate.a = 0.0 if sim else 1.0
	meta.visible = not sim
	erro.visible = not sim
	tela.visible = sim
	vila.get_node("Mao").visible = not sim
	if sim:
		vila.cancelar()

func abrir() -> void:
	var d := Arquivo.ler(caminho)
	var aviso := ""
	if not d.is_empty():
		Arquivo.restaurar(vila,d)
		nivel = d.nivel
		nascimento = d.nascimento
		aviso = "Seu jogo salvo foi carregado.\n\n"
	else:
		if teste_madeira:
			vila.rotinas.estoque.madeira = 999
		var casas := Arquivo.casas_em_ordem(vila)
		for i in range(vila.rotinas.moradores.size(),16):
			var m = vila.rotinas.nascer(casas[i % casas.size()])
			vila.acomodar(m.corpo,m.corpo.position)
	if d.is_empty() and FileAccess.file_exists(caminho):
		aviso = "Arquivo inválido. Uma nova partida substituirá o save.\n\n"
	resumo.text = aviso + "Construa casas e reúna 40 aldeões para transformar Ávora em Cidade.\nCada casa pronta abriga três moradores.\n\nModelo dos aldeões por Quaternius (CC0)"
	jogar.text = "Começar" if d.is_empty() else "Continuar"
	jogar.show()
	jogar.grab_focus()
	zerar.visible = not d.is_empty()
	zerar.text = "Começar do zero"
	carregado = true
	atualizar_hud()

func comecar() -> void:
	iniciado = true
	pausar(false)

func reiniciar() -> void:
	if zerar.text == "Começar do zero":
		zerar.text = "Confirmar e apagar partida"
		return
	if DirAccess.remove_absolute(caminho) != OK:
		zerar.text = "Falha ao apagar. Tentar novamente"
		return
	iniciado = false
	get_tree().reload_current_scene()

func salvar() -> void:
	if not iniciado:
		return
	var d := Arquivo.capturar(vila)
	d.nivel = nivel
	d.nascimento = nascimento
	erro.text = "" if Arquivo.gravar(caminho,d) else "Não foi possível salvar a partida."
	erro.visible = not erro.text.is_empty()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED]:
		salvar()

func _physics_process(dt: float) -> void:
	if not carregado:
		if vila.solo_em(vila.get_node("Templo").position) != null:
			abrir()
		return
	if tela.visible:
		return
	nascimento -= dt
	if nascimento <= 0:
		nascimento = randf_range(8,13)
		var casas: Array = []
		for n in vila.construcao.prontos:
			if vila.construcao.prontos[n] == "Casa":
				casas.append(n)
		var p: int = vila.rotinas.moradores.size()
		if p >= 2 and p < casas.size()*3:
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
			titulo.text = "Ávora virou Cidade!"
			resumo.text = "%d aldeões   •   Alinhamento %+d   •   Tutu ajuda %d%%\nTempo de jogo em minutos: %d" % [
				p,vila.milagres.alinhamento,roundi(vila.tutu.chance()*100),maxi(1,roundi(vila.tempo/60))]
			zerar.hide()
			jogar.text = "Continuar jogando"
			jogar.grab_focus()
			salvar()
	meta.text = ["Aldeia  •  %d de 25 para virar Vila","Vila  •  %d de 40 para virar Cidade","Cidade de Ávora  •  %d aldeões"][nivel] % p
	meta.text += "\n" + vila.objetivos()
	r.atualizar_painel()
