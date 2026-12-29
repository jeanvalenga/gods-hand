extends Control

# M8 · Menu de pausa, aberto pelo Esc com a mão vazia ou ao perder o foco da janela.
# Segue o guia de estilo: véu sobre o jogo, janela de 480 px, ornamento do sol, título,
# Continuar (principal), Salvar, Carregar e Opções (secundários) e Sair (perigo) por último.

const HUD = preload("res://hud.gd")
const Opcoes = preload("res://opcoes.gd")
const Arquivo = preload("res://arquivo.gd")
const ESPACOS := 3

var partida: Node
var titulo := Label.new()
var aviso := Label.new()
var paginas := {}
var pagina := ""
var primeiro_botao := {}

func _init(dono: Node) -> void:
	partida = dono
	name = "MenuPausa"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var veu := ColorRect.new()
	veu.color = HUD.cor("Veu")
	veu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veu)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var janela := PanelContainer.new()
	janela.theme_type_variation = "Janela"
	janela.custom_minimum_size.x = 480
	centro.add_child(janela)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	janela.add_child(coluna)
	var ornamento := Control.new()
	ornamento.custom_minimum_size = Vector2(0, 30)
	ornamento.draw.connect(desenhar_ornamento.bind(ornamento))
	coluna.add_child(ornamento)
	titulo.theme_type_variation = "Titulo"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(titulo)
	aviso.theme_type_variation = "TextoPequeno"
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(aviso)
	for nome in ["principal", "salvar", "carregar", "opcoes", "sair", "sobrescrever", "menu_principal"]:
		var lista := VBoxContainer.new()
		lista.add_theme_constant_override("separation", 10)
		lista.hide()
		coluna.add_child(lista)
		paginas[nome] = lista
	montar_principal()
	montar_opcoes()
	montar_sair()
	montar_sobrescrever()
	montar_menu_principal()
	hide()

# Sol entre dois arcos, o símbolo do templo, em Ouro.
func desenhar_ornamento(alvo: Control) -> void:
	var meio := Vector2(alvo.size.x / 2, alvo.size.y / 2 + 2)
	var ouro := HUD.cor("Ouro")
	alvo.draw_circle(meio, 6, ouro)
	for i in 8:
		var direcao := Vector2.RIGHT.rotated(TAU * i / 8)
		alvo.draw_line(meio + direcao * 8, meio + direcao * 11, ouro, 2)
	for lado in [-1, 1]:
		alvo.draw_arc(meio + Vector2(lado * 30, 6), 14, PI, TAU, 16, ouro, 2)

func botao(lista: VBoxContainer, chave: String, acao: Callable, variacao := "") -> Button:
	var b := Button.new()
	b.name = chave
	b.text = tr(chave)
	b.custom_minimum_size.y = 46
	if variacao != "":
		b.theme_type_variation = variacao
	b.pressed.connect(acao)
	lista.add_child(b)
	return b

func montar_principal() -> void:
	var lista: VBoxContainer = paginas.principal
	var continuar := botao(lista, "CONTINUAR", fechar, "BotaoPrincipal")
	continuar.custom_minimum_size.y = 58
	primeiro_botao.principal = continuar
	botao(lista, "SALVAR", mostrar.bind("salvar"))
	botao(lista, "CARREGAR", mostrar.bind("carregar"))
	botao(lista, "OPCOES", mostrar.bind("opcoes"))
	botao(lista, "MENU_PRINCIPAL", mostrar.bind("menu_principal"))
	var espaco := Control.new()
	espaco.custom_minimum_size.y = 14
	lista.add_child(espaco)
	botao(lista, "SAIR", pedir_saida, "BotaoPerigo")

func montar_espacos() -> void:
	for nome in ["salvar", "carregar"]:
		var lista: VBoxContainer = paginas[nome]
		for filho in lista.get_children():
			lista.remove_child(filho)
			filho.queue_free()
		if nome == "carregar":
			var automatico := botao(lista, "SALVAMENTO_AUTOMATICO", carregar.bind(partida.caminho))
			automatico.text = tr("SALVAMENTO_AUTOMATICO") + "\n" + resumo_do_save(partida.caminho)
			automatico.disabled = Arquivo.ler(partida.caminho).is_empty()
			primeiro_botao.carregar = automatico
		for i in range(1, ESPACOS + 1):
			var caminho: String = partida.caminho_do_espaco(i)
			var b := botao(lista, "ESPACO", salvar.bind(i) if nome == "salvar" else carregar.bind(caminho))
			b.name = "Espaco%d" % i
			b.text = tr("ESPACO") % i + "\n" + resumo_do_save(caminho)
			if nome == "carregar":
				b.disabled = Arquivo.ler(caminho).is_empty()
			elif i == 1:
				primeiro_botao.salvar = b
		botao(lista, "VOLTAR", mostrar.bind("principal"))

func resumo_do_save(caminho: String) -> String:
	var d := Arquivo.ler(caminho)
	if d.is_empty():
		return tr("ESPACO_ANTIGO" if Arquivo.antigo(caminho) else "VAZIO")
	var cidade := Arquivo.cidade_do_jogador(d)
	var nivel := tr(["NIVEL_ALDEIA", "NIVEL_VILA", "NIVEL_CIDADE"][clampi(cidade.get("nivel", 0), 0, 2)])
	var quando := Time.get_datetime_dict_from_unix_time(FileAccess.get_modified_time(caminho) + Time.get_time_zone_from_system().bias * 60)
	var data := "%02d/%02d %02d:%02d" % [quando.day, quando.month, quando.hour, quando.minute]
	return tr("RESUMO_SAVE") % [nivel, cidade.pessoas.size(), data]

func linha(lista: Container, chave: String, controle: Control) -> void:
	var caixa := HBoxContainer.new()
	caixa.add_theme_constant_override("separation", 12)
	var nome := Label.new()
	nome.text = tr(chave)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caixa.add_child(nome)
	controle.custom_minimum_size.x = 200
	caixa.add_child(controle)
	lista.add_child(caixa)

func deslizante(chave: String, de: float, ate: float, passo: float) -> HSlider:
	var s := HSlider.new()
	s.name = chave
	s.min_value = de
	s.max_value = ate
	s.step = passo
	s.value = Opcoes.valor(chave)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(v): Opcoes.definir(chave, float(v)))
	return s

func marcar(chave: String) -> CheckBox:
	var c := CheckBox.new()
	c.name = chave
	c.button_pressed = Opcoes.valor(chave)
	c.toggled.connect(func(v): Opcoes.definir(chave, v))
	# A opção pode mudar fora do menu (item 7: "não perguntar de novo" na janela de demolir).
	c.visibility_changed.connect(func(): if c.is_visible_in_tree(): c.set_pressed_no_signal(Opcoes.valor(chave)))
	return c

func escolher(chave: String, opcoes: Array, nomes: Array) -> OptionButton:
	var o := OptionButton.new()
	o.name = chave
	for i in opcoes.size():
		o.add_item(nomes[i])
		if opcoes[i] == Opcoes.valor(chave):
			o.select(i)
	o.item_selected.connect(func(i): Opcoes.definir(chave, opcoes[i]))
	return o

func montar_opcoes() -> void:
	var abas := TabContainer.new()
	abas.name = "Abas"
	abas.custom_minimum_size.y = 200
	paginas.opcoes.add_child(abas)
	var grupos := {}
	for chave in ["ABA_SOM", "ABA_VIDEO", "ABA_IDIOMA", "ABA_JOGO"]:
		var lista := VBoxContainer.new()
		lista.name = tr(chave)
		lista.add_theme_constant_override("separation", 8)
		abas.add_child(lista)
		grupos[chave] = lista
	linha(grupos.ABA_SOM, "SOM_GERAL", deslizante("som_geral", 0, 1, 0.05))
	linha(grupos.ABA_SOM, "SOM_EFEITOS", deslizante("som_efeitos", 0, 1, 0.05))
	linha(grupos.ABA_SOM, "SOM_MUSICA", deslizante("som_musica", 0, 1, 0.05))
	linha(grupos.ABA_VIDEO, "TELA_CHEIA", marcar("tela_cheia"))
	var resolucoes := Opcoes.RESOLUCOES.map(func(r): return "%d × %d" % [r.x, r.y])
	linha(grupos.ABA_VIDEO, "RESOLUCAO", escolher("resolucao", Opcoes.RESOLUCOES, resolucoes))
	var limites := Opcoes.LIMITES_FPS.map(func(f): return tr("SEM_LIMITE") if f == 0 else str(f))
	linha(grupos.ABA_VIDEO, "GRAFICOS", escolher("graficos", range(Opcoes.GRAFICOS.size()), Opcoes.GRAFICOS.map(func(g): return tr(g.nome))))
	linha(grupos.ABA_VIDEO, "LIMITE_FPS", escolher("fps", Opcoes.LIMITES_FPS, limites))
	linha(grupos.ABA_VIDEO, "VSYNC", marcar("vsync"))
	linha(grupos.ABA_IDIOMA, "IDIOMA", escolher("idioma", Opcoes.IDIOMAS, Opcoes.IDIOMAS.map(func(i): return tr(i))))
	linha(grupos.ABA_JOGO, "VELOCIDADE_CAMERA", deslizante("velocidade_camera", 0.5, 2, 0.1))
	linha(grupos.ABA_JOGO, "INVERTER_CAMERA", marcar("inverter_camera"))
	linha(grupos.ABA_JOGO, "CONFIRMAR_DEMOLICAO", marcar("confirmar_demolicao"))
	linha(grupos.ABA_JOGO, "CONFIRMAR_MELHORIA_CASA", marcar("confirmar_melhoria_casa"))
	linha(grupos.ABA_JOGO, "CONFIRMAR_MELHORIA_ARMAZEM", marcar("confirmar_melhoria_armazem"))
	linha(grupos.ABA_JOGO, "CONFIRMAR_MELHORIA_PEDREIRA", marcar("confirmar_melhoria_pedreira"))
	linha(grupos.ABA_JOGO, "SETINHA", marcar("setinha"))
	linha(grupos.ABA_JOGO, "AURAS", escolher("auras", range(Opcoes.AURAS.size()), Opcoes.AURAS.map(func(a): return tr(a))))
	primeiro_botao.opcoes = botao(paginas.opcoes, "VOLTAR", mostrar.bind("principal"))

func montar_sair() -> void:
	var lista: VBoxContainer = paginas.sair
	var texto := Label.new()
	texto.text = tr("SAIR_TEXTO")
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lista.add_child(texto)
	var lado := HBoxContainer.new()
	lado.add_theme_constant_override("separation", 10)
	lista.add_child(lado)
	for par in [["CANCELAR", mostrar.bind("principal"), ""], ["SAIR_CONFIRMA", sair, "BotaoPerigo"]]:
		var b := Button.new()
		b.name = par[0]
		b.text = tr(par[0])
		b.custom_minimum_size.y = 46
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if par[2] != "":
			b.theme_type_variation = par[2]
		b.pressed.connect(par[1])
		lado.add_child(b)
	# Na confirmação, o foco começa no Cancelar.
	primeiro_botao.sair = lado.get_child(0)

# Salvar num espaço que já tem partida pede confirmação, com o foco no Cancelar.
var espaco_a_sobrescrever := 0
var texto_sobrescrever := Label.new()

func montar_sobrescrever() -> void:
	var lista: VBoxContainer = paginas.sobrescrever
	texto_sobrescrever.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_sobrescrever.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lista.add_child(texto_sobrescrever)
	var lado := HBoxContainer.new()
	lado.add_theme_constant_override("separation", 10)
	lista.add_child(lado)
	for par in [["CANCELAR", mostrar.bind("salvar"), ""], ["SOBRESCREVER_CONFIRMA", func(): gravar(espaco_a_sobrescrever), "BotaoPerigo"]]:
		var b := Button.new()
		b.name = par[0]
		b.text = tr(par[0])
		b.custom_minimum_size.y = 46
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if par[2] != "":
			b.theme_type_variation = par[2]
		b.pressed.connect(par[1])
		lado.add_child(b)
	primeiro_botao.sobrescrever = lado.get_child(0)

# Volta à tela inicial (Novo jogo, Carregar...) depois de gravar o salvamento automático.
func montar_menu_principal() -> void:
	var lista: VBoxContainer = paginas.menu_principal
	var texto := Label.new()
	texto.text = tr("MENU_PRINCIPAL_TEXTO")
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lista.add_child(texto)
	var lado := HBoxContainer.new()
	lado.add_theme_constant_override("separation", 10)
	lista.add_child(lado)
	for par in [["CANCELAR", mostrar.bind("principal"), ""], ["MENU_PRINCIPAL_CONFIRMA", func(): partida.voltar_ao_menu(), "BotaoPrincipal"]]:
		var b := Button.new()
		b.name = par[0]
		b.text = tr(par[0])
		b.custom_minimum_size.y = 46
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if par[2] != "":
			b.theme_type_variation = par[2]
		b.pressed.connect(par[1])
		lado.add_child(b)
	primeiro_botao.menu_principal = lado.get_child(0)

func abrir() -> void:
	show()
	mostrar("principal")

func mostrar(nome: String) -> void:
	# R12: aberto pelo menu inicial (sem partida em jogo), o começo do menu é a tela inicial.
	if nome == "principal" and not partida.iniciado:
		partida.voltar_ao_inicio()
		return
	if nome in ["salvar", "carregar"]:
		montar_espacos()
	for chave in paginas:
		paginas[chave].visible = chave == nome
	pagina = nome
	titulo.text = tr({"principal": "PAUSA", "salvar": "SALVAR", "carregar": "CARREGAR", "opcoes": "OPCOES", "sair": "SAIR_SEM_SALVAR", "sobrescrever": "SOBRESCREVER", "menu_principal": "MENU_PRINCIPAL"}[nome])
	aviso.text = ""
	if primeiro_botao.has(nome) and is_instance_valid(primeiro_botao[nome]):
		focar_pagina.call_deferred(nome)

func focar_pagina(nome: String) -> void:
	if visible and pagina == nome:
		primeiro_botao[nome].grab_focus()

# Esc dentro do menu: volta da página para o começo, e do começo fecha.
func voltar() -> void:
	if pagina == "principal":
		fechar()
	elif pagina == "sobrescrever":
		mostrar("salvar")
	elif pagina == "menu_principal":
		mostrar("principal")
	else:
		mostrar("principal")

func fechar() -> void:
	hide()
	partida.fechar_menu()

func salvar(espaco: int) -> void:
	if partida.vila.esperando:
		aviso.text = tr("SEM_NADA_PRA_SALVAR")
		return
	var caminho: String = partida.caminho_do_espaco(espaco)
	# O de uma versão antiga não abre, mas também não some sem perguntar.
	if not Arquivo.ler(caminho).is_empty() or Arquivo.antigo(caminho):
		espaco_a_sobrescrever = espaco
		texto_sobrescrever.text = tr("SOBRESCREVER_TEXTO") % [espaco, resumo_do_save(caminho)]
		mostrar("sobrescrever")
		return
	gravar(espaco)

func gravar(espaco: int) -> void:
	var ok: bool = partida.salvar_espaco(espaco)
	mostrar("salvar")
	aviso.text = tr("SALVO_NO_ESPACO") % espaco if ok else tr("FALHA_SALVAR")

func carregar(caminho: String) -> void:
	if partida.carregar(caminho):
		hide()
	else:
		mostrar("carregar")
		aviso.text = tr("FALHA_CARREGAR")

func pedir_saida() -> void:
	if partida.progresso_sem_salvar():
		mostrar("sair")
	else:
		sair()

func sair() -> void:
	partida.get_tree().quit()
