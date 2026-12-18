extends Node

const HUD = preload("res://hud.gd")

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
var credito := Label.new()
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
	HUD.legenda(meta)
	HUD.canto(meta, Control.PRESET_TOP_RIGHT, Vector2(-18, 74))
	meta.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	camada.add_child(erro)
	HUD.legenda(erro, "ffbfaa")
	HUD.canto(erro, Control.PRESET_CENTER_TOP, Vector2(0, 198))
	erro.hide()
	camada.add_child(tela)
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	montar_abertura()

func moldura(fundo: String, borda: String, raio: int) -> StyleBoxFlat:
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(fundo)
	caixa.border_color = Color(borda)
	caixa.set_border_width_all(2)
	caixa.set_corner_radius_all(raio)
	return caixa

func montar_abertura() -> void:
	tela.color = Color("03172580")
	var centro := CenterContainer.new()
	tela.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var painel := PanelContainer.new()
	centro.add_child(painel)
	var fundo := moldura("092638f7", "c59b55", 26)
	fundo.shadow_size = 22
	fundo.shadow_color = Color("00121c80")
	fundo.set_content_margin_all(38)
	painel.add_theme_stylebox_override("panel", fundo)
	var coluna := VBoxContainer.new()
	painel.add_child(coluna)
	coluna.custom_minimum_size.x = 470
	coluna.add_theme_constant_override("separation", 20)
	var ilha := Label.new()
	ilha.text = "✦   I L H A   D E   Á V O R A   ✦"
	ilha.modulate = Color("8fe2cf")
	var acoes := VBoxContainer.new()
	acoes.add_theme_constant_override("separation", 10)
	acoes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	acoes.custom_minimum_size.x = 340
	for item in [ilha, titulo, resumo, acoes, credito]:
		coluna.add_child(item)
	for texto in [ilha, titulo, resumo, credito]:
		texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.text = "God’s Hand"
	titulo.add_theme_font_size_override("font_size", 64)
	titulo.modulate = Color("ffe1a0")
	var fonte := SystemFont.new()
	fonte.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif"])
	fonte.font_weight = 700
	titulo.add_theme_font_override("font", fonte)
	resumo.text = "Carregando a ilha…"
	resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resumo.add_theme_font_size_override("font_size", 19)
	resumo.add_theme_constant_override("line_spacing", 5)
	credito.text = "Modelo dos aldeões por Quaternius (CC0)"
	credito.modulate = Color("b2cbd1")
	credito.add_theme_font_size_override("font_size", 15)
	for b in [jogar, zerar]:
		acoes.add_child(b)
		b.hide()
		var principal: bool = b == jogar
		b.custom_minimum_size.y = 58 if principal else 46
		b.add_theme_font_size_override("font_size", 23 if principal else 17)
		var tinta := Color("102739") if principal else Color("efffff")
		for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(estado, tinta)
		b.add_theme_stylebox_override("normal", moldura("f5bc58", "ffdf93", 12) if principal else moldura("103549", "497382", 12))
		b.add_theme_stylebox_override("hover", moldura("ffdc85", "fff2be", 12) if principal else moldura("215367", "90cfc9", 12))
		b.add_theme_stylebox_override("pressed", moldura("dfa043", "ffd783", 12) if principal else moldura("082032", "90cfc9", 12))
		var foco := moldura("00000000", "fff4ce", 15)
		foco.set_expand_margin_all(4)
		b.add_theme_stylebox_override("focus", foco)
	jogar.pressed.connect(comecar)
	zerar.pressed.connect(reiniciar)

func pausar(sim: bool) -> void:
	vila.set_physics_process(not sim)
	vila.set_process_unhandled_input(not sim)
	for n in vila.get_children():
		if n is Control:
			n.modulate.a = 0.0 if sim else 1.0
	meta.visible = not sim
	erro.visible = not sim and not erro.text.is_empty()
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
		vila.realocar_fontes()
		if teste_madeira:
			vila.rotinas.estoque.madeira = 999
		var casas: Array = vila.construcao.casas_em_ordem()
		for i in range(vila.rotinas.moradores.size(),16):
			var m = vila.rotinas.nascer(casas[i % casas.size()])
			vila.acomodar(m.corpo,m.corpo.position)
	if d.is_empty() and FileAccess.file_exists(caminho):
		aviso = "Arquivo inválido. Uma nova partida substituirá o save.\n\n"
	resumo.text = aviso + "Construa casas e reúna 40 aldeões para transformar Ávora em Cidade.\nCada casa pronta abriga três moradores."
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
			titulo.add_theme_font_size_override("font_size", 42)
			titulo.text = "Ávora virou Cidade!"
			resumo.text = "%d aldeões   •   Alinhamento %+d   •   Tutu ajuda %d%%\nTempo de jogo em minutos: %d" % [
				p,vila.milagres.alinhamento,roundi(vila.tutu.chance()*100),maxi(1,roundi(vila.tempo/60))]
			zerar.hide()
			jogar.text = "Continuar jogando"
			jogar.grab_focus()
			salvar()
	meta.text = ["Aldeia  •  %d de 25 para virar Vila","Vila  •  %d de 40 para virar Cidade","Cidade de Ávora  •  %d aldeões"][nivel] % p
	meta.text = "✦  " + meta.text + "\n" + vila.objetivos()
	r.atualizar_painel()
