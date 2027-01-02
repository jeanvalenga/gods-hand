extends Node

const HUD = preload("res://hud.gd")

const Arquivo = preload("res://arquivo.gd")
const Opcoes = preload("res://opcoes.gd")
const MenuPausa = preload("res://ui/menu_pausa.gd")
const Aquecimento = preload("res://aquecimento.gd")
const Construcoes = preload("res://construcoes_modelo.gd")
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
# R12 · Menu inicial: Continuar (o salvamento automático já carregado ao fundo), Novo jogo,
# Carregar, Opções e Sair. Sem save, o botão principal já é o Novo jogo.
var jogar := Button.new()
var zerar := Button.new()
var carregar_botao := Button.new()
var opcoes_botao := Button.new()
var sair_botao := Button.new()
var painel_inicial := PanelContainer.new()
var meta := Label.new()
var atalhos := Label.new()
var direita := VBoxContainer.new()
var erro := Label.new()
var aviso_antigo := Label.new()
var menu: Control
# O menu guarda os dados validados até a nova ilha estar pronta.
var dados_pendentes := {}
var tempo_salvo := 0.0
# A ilha não montou ou o save não abriu inteiro: avisa na tela, para tudo e não grava nada.
var cena_da_ilha := "res://avora.tscn"
var falha := ""
var falhou: bool:
	get:
		return falha != ""

func _ready() -> void:
	# M8: o menu e a tela inicial seguem com o jogo pausado; a vila é pausável.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if teste_madeira:
		caminho += ".teste"
	Opcoes.carregar()
	montar_vila()
	var camada := CanvasLayer.new()
	add_child(camada)
	# U2: a dica do começo e os atalhos no alto à direita, abaixo do som e do menu.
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
	add_child(preload("res://ponteiro.gd").new(self))
	if falhou:
		mostrar_falha()

func montar_vila() -> void:
	falha = ""
	# Carrega na hora, sem preload: se faltar um arquivo, só a ilha falha e esta tela ainda abre.
	var cena := load(cena_da_ilha) as PackedScene
	vila = cena.instantiate() if cena and not falta_arquivo(cena_da_ilha) and not Construcoes.falta() else Node3D.new()
	passos_sem_chao = 0
	if not "montada" in vila:
		add_child(vila)
		return falhar("FALHA_ILHA")
	var dados := dados_pendentes if not dados_pendentes.is_empty() else Arquivo.ler(caminho)
	vila.praca_salva = Arquivo.praca_de(dados)
	# Sem save, a partida nova espera o jogador plantar a semente. Nada é gravado antes disso.
	vila.esperando = dados.is_empty()
	vila.plantou.connect(salvar_ja)
	vila.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(vila)
	move_child(vila, 0)
	if not vila.montada:
		return falhar("FALHA_ILHA")
	vila.pedir_menu.connect(abrir_menu)
	pausar(true)

# Uma cena abre mesmo sem um dos modelos dela (o nó só não aparece). Confere cada um; o que já abriu está na
# memória, então não custa nada. Revisão do GPTÉCO, 23 dez: sem ilha.glb a tela ficava em "Carregando".
static func falta_arquivo(cena: String) -> bool:
	for d in ResourceLoader.get_dependencies(cena):
		var arquivo := d.get_slice("::", d.get_slice_count("::") - 1)
		if load(arquivo) == null or (arquivo.ends_with(".tscn") and falta_arquivo(arquivo)):
			return true
	return false

# A ilha antiga sai com tudo que é dela. Os figurantes da tela inicial são filhos dela: guardar a lista
# fechava o jogo ao carregar pelo menu principal (revisão do GPTÉCO, 23 dez).
func descartar_ilha() -> void:
	tirar_figurantes()
	remove_child(vila)
	vila.queue_free()
	iniciado = false
	carregado = false

func falhar(motivo: String) -> void:
	falha = motivo
	iniciado = false
	push_error("Partida: %s" % motivo)
	vila.process_mode = Node.PROCESS_MODE_DISABLED
	vila.hide()
	tela.show()
	for n in vila.get_children():
		if n is Control:
			n.hide()
	if menu:
		mostrar_falha()

# Quem baixa o jogo pelo atalho abre logo depois do pull, e arquivo novo (imagem, modelo, som) precisa ser
# importado uma vez. Faz isso sozinho e reabre; se já tentou, fica o aviso.
func mostrar_falha() -> void:
	direita.hide()
	resumo.text = tr(falha)
	resumo.show()
	sair_botao.show()
	if falha != "FALHA_ILHA" or not OS.has_feature("editor") or DisplayServer.get_name() == "headless" or "--importado" in OS.get_cmdline_user_args():
		return
	resumo.text = tr("PREPARANDO_ARQUIVOS")
	sair_botao.hide()
	for i in 3:
		await get_tree().process_frame
	OS.execute(OS.get_executable_path(), importar_arquivos())
	OS.set_restart_on_exit(true, argumentos_para_reabrir())
	get_tree().quit()

static func importar_arquivos() -> PackedStringArray:
	return ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--import"]

static func argumentos_para_reabrir() -> PackedStringArray:
	return PackedStringArray(["--path", ProjectSettings.globalize_path("res://"), "--"]) + OS.get_cmdline_user_args() + PackedStringArray(["--importado"])

func abrir_menu() -> void:
	if not iniciado or tela.visible or menu.visible:
		return
	vila.fechar_livros()
	vila.botoes_da_obra.esconder()
	vila.cancelar(true)
	vila.suspender_ritmo(true)
	vila.set_physics_process(false)
	vila.set_process_unhandled_input(false)
	get_tree().paused = true
	menu.abrir()

func fechar_menu() -> void:
	get_tree().paused = false
	if not tela.visible:
		vila.suspender_ritmo(false)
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
	if vila.esperando:
		return false
	var ok := Arquivo.gravar(caminho_do_espaco(espaco), dados_da_partida())
	if ok:
		tempo_salvo = vila.tempo
	return ok

func progresso_sem_salvar() -> bool:
	return iniciado and not vila.esperando and vila.tempo - tempo_salvo > 0.5

# Carregar troca a ilha inteira por uma nova, lida do arquivo escolhido, e continua o jogo.
func carregar(arquivo: String) -> bool:
	dados_pendentes = Arquivo.ler(arquivo)
	if dados_pendentes.is_empty():
		return false
	descartar_ilha()
	resumo.text = tr("CARREGANDO")
	resumo.show()
	painel_inicial.show()
	for b in [jogar, zerar, carregar_botao, opcoes_botao, sair_botao]:
		b.hide()
	get_tree().paused = false
	montar_vila()
	return true

# Menu principal pelo menu de pausa: grava o automático e troca a ilha por uma nova, aberta do
# automático, parada na tela inicial (Continuar, Novo jogo, Carregar, Opções e Sair).
func voltar_ao_menu() -> void:
	salvar()
	menu.hide()
	descartar_ilha()
	dados_pendentes = {}
	titulo.text = tr("JOGO_TITULO")
	titulo.theme_type_variation = "TituloGrande"
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resumo.text = tr("CARREGANDO")
	resumo.show()
	painel_inicial.show()
	for b in [jogar, zerar, carregar_botao, opcoes_botao, sair_botao]:
		b.hide()
	get_tree().paused = false
	montar_vila()

func montar_abertura() -> void:
	tela.color = HUD.cor("Veu")
	tela.color.a = 1.0
	var centro := CenterContainer.new()
	tela.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.add_child(painel_inicial)
	painel_inicial.theme_type_variation = "Janela"
	var coluna := VBoxContainer.new()
	painel_inicial.add_child(coluna)
	coluna.custom_minimum_size.x = 400
	coluna.add_theme_constant_override("separation", 16)
	var ilha := Label.new()
	ilha.text = tr("ILHA_TITULO")
	ilha.theme_type_variation = "Subtitulo"
	var acoes := VBoxContainer.new()
	acoes.add_theme_constant_override("separation", 10)
	acoes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	acoes.custom_minimum_size.x = 320
	# Aviso de que os saves de outra versão da ilha não abrem.
	aviso_antigo.text = tr("SAVE_ANTIGO")
	aviso_antigo.theme_type_variation = "TextoPequeno"
	aviso_antigo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso_antigo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso_antigo.name = "AvisoSaveAntigo"
	aviso_antigo.hide()
	for item in [ilha, titulo, resumo, acoes, aviso_antigo]:
		coluna.add_child(item)
	for texto in [ilha, titulo, resumo]:
		texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.text = tr("JOGO_TITULO")
	titulo.theme_type_variation = "TituloGrande"
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resumo.text = tr("CARREGANDO")
	resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Créditos discretos no rodapé, fora da janela.
	tela.add_child(credito)
	credito.text = tr("CREDITO_MODELO") + "   •   " + tr("CREDITO_FONTES")
	credito.theme_type_variation = "TextoPequeno"
	credito.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credito.modulate.a = 0.7
	credito.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	credito.grow_horizontal = Control.GROW_DIRECTION_BOTH
	credito.grow_vertical = Control.GROW_DIRECTION_BEGIN
	credito.position.y -= 14
	for par in [[jogar, comecar, "BotaoPrincipal"], [zerar, reiniciar, ""], [carregar_botao, abrir_pagina.bind("carregar"), ""],
			[opcoes_botao, abrir_pagina.bind("opcoes"), ""], [sair_botao, func(): get_tree().quit(), "BotaoPerigo"]]:
		var b: Button = par[0]
		acoes.add_child(b)
		b.hide()
		b.custom_minimum_size.y = 58 if b == jogar else 46
		b.theme_type_variation = par[2]
		b.pressed.connect(par[1])
	carregar_botao.text = tr("CARREGAR")
	opcoes_botao.text = tr("OPCOES")
	sair_botao.text = tr("SAIR")
	carregar_botao.name = "Carregar"
	opcoes_botao.name = "Opcoes"
	sair_botao.name = "Sair"

# Carregar e Opções do menu inicial usam as páginas do menu de pausa. Voltar traz de volta aqui.
func abrir_pagina(nome: String) -> void:
	painel_inicial.hide()
	menu.show()
	menu.mostrar(nome)

func voltar_ao_inicio() -> void:
	menu.hide()
	painel_inicial.show()
	(carregar_botao if menu.pagina == "carregar" else opcoes_botao).grab_focus.call_deferred()

func mostrar_botoes_iniciais(com_save: bool) -> void:
	jogar.text = tr("CONTINUAR" if com_save else "NOVO_JOGO")
	zerar.text = tr("NOVO_JOGO")
	zerar.theme_type_variation = ""
	zerar.visible = com_save
	for b in [jogar, carregar_botao, opcoes_botao, sair_botao]:
		b.show()
	carregar_botao.disabled = not tem_save_para_carregar()
	aviso_antigo.visible = tem_save_antigo() and not com_save
	credito.show()
	jogar.grab_focus()

func tem_save_antigo() -> bool:
	if Arquivo.antigo(caminho):
		return true
	for i in range(1, MenuPausa.ESPACOS + 1):
		if Arquivo.antigo(caminho_do_espaco(i)):
			return true
	return false

func tem_save_para_carregar() -> bool:
	if not Arquivo.ler(caminho).is_empty():
		return true
	for i in range(1, MenuPausa.ESPACOS + 1):
		if not Arquivo.ler(caminho_do_espaco(i)).is_empty():
			return true
	return false

func pausar(sim: bool) -> void:
	if sim:
		vila.fechar_livros()
	vila.suspender_ritmo(sim)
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

const VEU := 0.23
const ESPERA_DO_CHAO := 120
var passos_sem_chao := 0
const MARCA_DO_PREPARO := "user://preparando-desenhos"
var aquecimento: Node3D

# Uma vez por jogo aberto: a placa prepara molde, obra, noite e milagres antes de a tela inicial aparecer.
# Devolve se já pode seguir.
func aquecer() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	if not Aquecimento.feito:
		# Se a placa cair no meio do preparo, a marca fica e a próxima abertura vai sem ele.
		if FileAccess.file_exists(MARCA_DO_PREPARO):
			Aquecimento.feito = true
			return true
		FileAccess.open(MARCA_DO_PREPARO, FileAccess.WRITE)
		aquecimento = Aquecimento.em(vila)
	if is_instance_valid(aquecimento):
		return false
	if not Aquecimento.guardados.is_empty() and FileAccess.file_exists(MARCA_DO_PREPARO):
		DirAccess.remove_absolute(MARCA_DO_PREPARO)
	return true

func abrir() -> void:
	var d := Arquivo.ler(caminho) if dados_pendentes.is_empty() else dados_pendentes
	if not d.is_empty():
		if not Arquivo.restaurar(vila,d):
			# O arquivo continua como estava. Dá para carregar outro ou começar de novo.
			var era_espaco := not dados_pendentes.is_empty()
			dados_pendentes = {}
			falhar("FALHA_SAVE")
			mostrar_botoes_iniciais(true)
			jogar.hide()
			# Quem falhou foi um dos espaços: o automático pode estar bom, então nada de jogo novo por cima.
			zerar.visible = not era_espaco
			return
		# Cópia do que abriu, antes de o automático gravar por cima.
		if dados_pendentes.is_empty():
			DirAccess.copy_absolute(caminho, caminho + ".bak")
	else:
		if FileAccess.file_exists(caminho):
			# Estragado ou de uma versão antiga: guarda antes de a partida nova gravar por cima.
			falta_guardar = caminho + (".antigo" if Arquivo.antigo(caminho) else ".invalido")
			guardar_velho()
		vila.espalhar_pedras()
		if vila.pronta:
			vila.realocar_fontes()
			vila.pronta.povoar(vila)
		else:
			vila.povoar()
		if teste_madeira:
			vila.armazens.madeira_de_teste = 999
		# 4B: 8 homens e 8 mulheres adultos. 4A e 4C: 3 agricultores, 3 lenhadores, 3 construtores, 2 reprodutores, 1 pedreiro e 4 livres.
		vila.familias.repartir()
		vila.oficios.repartir()
		if vila.esperando:
			vila.semente.comecar()
			if vila.plantar_em != null:
				vila.semente.plantar(vila.plantar_em)
	# Só um aviso curto quando o save não abriu; o objetivo fica no painel de missões.
	resumo.text = tr("SAVE_INVALIDO") if d.is_empty() and FileAccess.file_exists(caminho) and not Arquivo.antigo(caminho) else ""
	resumo.visible = not resumo.text.is_empty()
	mostrar_botoes_iniciais(not d.is_empty())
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
	if vila.esperando:
		# Ainda sem praça: a ilha vista de longe, com a gente sentada em volta do lugar.
		relogio_menu += dt
		var meio: Vector3 = vila.centro_da_praca()
		vila.camera.look_at_from_position(meio + Vector3(52, 30, 17).rotated(Vector3.UP, relogio_menu * 0.045), meio)
		return
	if passeio.is_empty():
		for i in 5:
			var pessoa: Node3D = vila.ALDEAO.instantiate()
			vila.add_child(pessoa)
			vila.Aparencia.aplicar(pessoa, 13 + i)
			vila.Aparencia.vestir_corpo(pessoa, i % 2 == 1)
			pessoa.scale *= vila.Escala.ALDEAO
			var player: AnimationPlayer = pessoa.get_node("AnimationPlayer")
			player.get_animation("Man_Walk").loop_mode = Animation.LOOP_LINEAR
			player.play("Man_Walk")
			player.seek(i * 0.17)
			passeio.append(pessoa)
	relogio_menu += dt
	var centro: Vector2 = vila.cidade.praca.centro
	var foco := Vector3(centro.x, vila.centro_da_praca().y + 2, centro.y)
	vila.camera.look_at_from_position(foco + Vector3(34,23,11).rotated(Vector3.UP, relogio_menu * 0.045), foco)
	for i in passeio.size():
		var pessoa := passeio[i]
		var raio: float = vila.cidade.praca.roda(i % 2)
		var sentido := 1 if i % 2 else -1
		# Escala B: passada menor, mesma cadência.
		var angulo: float = i * TAU / passeio.size() + sentido * relogio_menu * 1.7 * vila.Escala.ALDEAO / raio
		var pos := centro + Vector2.from_angle(angulo) * raio
		var solo = vila.solo_em(Vector3(pos.x,0,pos.y))
		if solo != null:
			pessoa.position = solo
			pessoa.rotation.y = -angulo + (PI if sentido < 0 else 0.0)

func tirar_figurantes() -> void:
	for i in passeio.size():
		if is_instance_valid(passeio[i]):
			passeio[i].free()
	passeio.clear()

func comecar() -> void:
	if not passeio.is_empty() or vila.esperando:
		tirar_figurantes()
		vila.atualizar_camera()
	iniciado = true
	pausar(false)

func reiniciar() -> void:
	if zerar.text == tr("NOVO_JOGO"):
		zerar.text = tr("CONFIRMAR_APAGAR")
		zerar.theme_type_variation = "BotaoPerigo"
		return
	# O save antigo vira .bak em vez de sumir.
	if FileAccess.file_exists(caminho) and DirAccess.rename_absolute(caminho, caminho + ".bak") != OK:
		zerar.text = tr("FALHA_APAGAR")
		return
	iniciado = false
	get_tree().reload_current_scene()

func salvar_ja() -> void:
	intervalo = 0.0
	salvar()
	atualizar_hud()

# Pra onde vai o arquivo velho que ainda não foi copiado. Enquanto a cópia não sai, nada grava por cima dele.
var falta_guardar := ""
func guardar_velho() -> bool:
	if falta_guardar != "" and DirAccess.copy_absolute(caminho, falta_guardar) == OK:
		falta_guardar = ""
	return falta_guardar == ""

func salvar() -> void:
	if not iniciado or falhou or vila.esperando:
		return
	var gravou := guardar_velho() and Arquivo.gravar(caminho, dados_da_partida())
	if gravou:
		tempo_salvo = vila.tempo
	erro.text = "" if gravou else tr("FALHA_SALVAR")
	erro.visible = not erro.text.is_empty()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED]:
		salvar()

func _physics_process(dt: float) -> void:
	if falhou:
		return
	if not carregado:
		if vila.solo_em(vila.centro_da_praca()) == null:
			# A física responde em um ou dois passos. Sem chão depois de tantos, a ilha veio quebrada.
			passos_sem_chao += 1
			if passos_sem_chao > ESPERA_DO_CHAO:
				falhar("FALHA_ILHA")
			return
		if not aquecer():
			return
		abrir()
		# A tela de carregamento é fechada; depois dela o véu deixa ver a ilha.
		tela.color.a = VEU
		return
	if tela.visible and not iniciado:
		mostrar_praca(dt)
		return
	if tela.visible or menu.visible:
		return
	# Os textos do alto: quatro vezes por segundo bastam, e na hora quando nasce alguém. Conta passos, não
	# tempo, para continuar valendo na pausa.
	passos_do_hud += 1
	if passos_do_hud >= 15 or vila.rotinas.nasceu_alguem:
		passos_do_hud = 0
		vila.rotinas.nasceu_alguem = false
		atualizar_hud()
	# 3A: o salvamento automático conta tempo real (em 3× não salva três vezes mais; em pausa salva igual).
	intervalo += dt / Engine.time_scale if Engine.time_scale > 0.0 else 1.0 / Engine.physics_ticks_per_second
	if intervalo + 0.000001 >= 15:
		intervalo = 0
		salvar()

var passos_do_hud := 0

# Vitória da Alpha (Jean, 25 dez): 40 moradores e pelo menos 80% deles com casa.
const CIDADE_MORADORES := 40
const CIDADE_COM_CASA := 80

# Em porcentagem, pra baixo: 79,9% ainda mostra 79.
func com_casa() -> int:
	var p: int = vila.rotinas.moradores.size()
	return 100 * (p - vila.rotinas.sem_casa().size()) / maxi(1, p)

func virou_cidade() -> bool:
	return vila.rotinas.moradores.size() >= CIDADE_MORADORES and com_casa() >= CIDADE_COM_CASA

func atualizar_hud() -> void:
	var r = vila.rotinas
	var p: int = r.moradores.size()
	while nivel < 2 and (p >= 25 if nivel == 0 else virou_cidade()):
		nivel += 1
		vila.som.tocar("vitoria")
		r.fe += 30
		if nivel == 2:
			# Antes da pausa e do save: a Essência da vitória entra na hora, não só ao continuar (GPTÉCO, 26 dez).
			vila.essencia.conferir()
			pausar(true)
			credito.hide()

			# Na vitória o título usa o tamanho de título de janela, para caber numa linha só.
			titulo.theme_type_variation = "Titulo"
			titulo.autowrap_mode = TextServer.AUTOWRAP_OFF
			titulo.text = tr("VITORIA_TITULO")
			resumo.text = tr("VITORIA_RESUMO") % [p,vila.deus.texto_alinhamento()] + "\n" + tr("TEMPO_DE_JOGO") % maxi(1,roundi(vila.ciclo.simulado/60))
			resumo.show()
			for b in [zerar, carregar_botao, opcoes_botao, sair_botao]:
				b.hide()
			jogar.text = tr("CONTINUAR_JOGANDO")
			jogar.grab_focus()
			salvar()
	r.porte = tr(["META_ALDEIA","META_VILA","META_CIDADE"][nivel]) % ([p, CIDADE_MORADORES, com_casa(), CIDADE_COM_CASA] if nivel == 1 else p)
	meta.text = vila.dica_do_comeco()
	meta.visible = meta.text != ""
	# Os atalhos são da vila: com a semente na mão nenhum deles vale.
	atalhos.visible = not vila.esperando and not vila.nascendo
	r.atualizar_painel()
