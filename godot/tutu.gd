extends RefCounted

# O Tutu solto (ideia 34, Jean e GPTÉCO, 29 dez): vive à toa pela vila (tutu_vida.gd) e, de vez em quando, sorteia um ato pela
# vontade de cada um (tutu_habitos.gd, que mora no deus). Carinho ou tapa durante o ato, ou logo depois, é a lição daquele ato.
const HUD = preload("res://hud.gd")

const Escala = preload("res://escala.gd")
# Escala B: o Tutu encolhe; a passada e o alcance encolhem junto (mesma cadência).
const RAIO := 1.5 * Escala.TUTU

var vila: Node3D
var corpo: Node3D
var animacao: RefCounted
var mapa := AStarGrid2D.new()
var caminho := PackedVector2Array()
var destino := Vector2.INF
var replanejar := 0.0
var seguir := 0.0
var espera := 24.0
var passeio := 3.0
var vida: RefCounted
var ajuda: RefCounted
var humor: RefCounted
var coletor: RefCounted
var brincadeira: RefCounted
var coco: RefCounted
var fome: RefCounted
var soneca: RefCounted
var milagre: RefCounted
# A vida dele (vida.gd).
var vital := preload("res://vida.gd").Vital.new()
# Quanto ele fica à toa entre um ato e outro.
const ENTRE_ATOS := Vector2(50, 90)
# Segundos que ainda dá pra ensinar o ato que acabou.
const JANELA := 14.0
var recente := 0.0
# O que ele entendeu da última lição, um instante no cartão.
const RESPOSTA := 5.0
var resposta := ""
var respondendo := 0.0
var vitima: Node3D
# O que ele vai fazer com ela: "jogar_gente" ou "comer_gente".
var intencao := "jogar_gente"
# Quanto ele segura a pessoa antes de jogar: o tempo de um tapa salvar.
const SEGURA := 2.0
var segurar := 0.0
var arvore: Node3D
# Trava contra repetição (23 dez): segundos sem buscar madeira depois de não conseguir entregar, e há
# quanto tempo ele leva o mesmo tronco (a ilha inteira dá uns 20 s).
const ALCANCE_DA_BUSCA := 45.0
const PAUSA_SEM_ENTREGA := 90.0
const LEVAR_NO_MAXIMO := 90.0
# Levando a árvore inteira (Jean e GPTÉCO, 27 dez), ele descansa entre uma e outra. Eram 220 s, com um sorteio a cada 20: agora
# o sorteio já espaça, e com 220 ensinar ele a trazer madeira quase não mudava nada (medido em 29 dez).
static var PAUSA_DEPOIS_DE_AJUDAR := 110.0
# Mandado só ajudar (tutu_humor.gd), ele volta antes.
static var PAUSA_AJUDANDO := 40.0
var sem_buscar := 0.0
var levando := 0.0
var armazem: Node3D
var carga: Node3D:
	set(valor):
		if valor != carga:
			liberar_entrega()
			levando = 0.0
		carga = valor
# O cartão fixo dele, embaixo à direita (Jean e GPTÉCO, 29 dez). `menu` são os botões, à vista só com o cartão aberto.
var menu := VBoxContainer.new()
var botoes := {}
var linha := HBoxContainer.new()
var x := Button.new()
var estado := Label.new()
var rosto := TextureRect.new()
var modo := Button.new()
var barra: ProgressBar
var cartao := PanelContainer.new()
var chamar := Button.new()

func _init(cena: Node3D) -> void:
	vila = cena
	corpo = vila.get_node("Tutu")
	animacao = preload("res://animacao_tutu.gd").new(corpo)
	vida = preload("res://tutu_vida.gd").new(vila)
	ajuda = preload("res://tutu_ajuda.gd").new(vila)
	humor = preload("res://tutu_humor.gd").new(vila)
	coletor = preload("res://tutu_coletor.gd").new(vila)
	brincadeira = preload("res://tutu_brincadeira.gd").new(vila)
	coco = preload("res://tutu_coco.gd").new(vila)
	fome = preload("res://tutu_fome.gd").new(vila)
	soneca = preload("res://tutu_soneca.gd").new(vila)
	milagre = preload("res://tutu_milagres.gd").new(vila)
	# U2: a barra do alinhamento é do deus (alto ao centro). O cartão do Tutu fica embaixo à direita,
	# acima dos milagres, e cresce para cima quando mostra o que o Tutu está fazendo.
	barra = vila.rotinas.barra_alinhamento
	var painel := VBoxContainer.new()
	cartao.name = "CartaoTutu"
	cartao.gui_input.connect(no_cartao)
	cartao.mouse_entered.connect(cartao.queue_redraw)
	cartao.mouse_exited.connect(cartao.queue_redraw)
	cartao.theme_type_variation = "CaixaHUD"
	vila.add_child(cartao)
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_theme_constant_override("separation", 12)
	cartao.add_child(painel)
	montar_botoes(painel)
	estado.name = "Estado"
	estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A carinha da alegria e o que ele está fazendo, sem número nenhum.
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 8)
	painel.add_child(linha)
	rosto.name = "Alegria"
	rosto.texture = AtlasTexture.new()
	rosto.texture.atlas = preload("res://carinhas.gd").ATLAS
	rosto.custom_minimum_size = Vector2(26, 26)
	rosto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rosto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rosto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(rosto)
	linha.add_child(estado)
	x.name = "X"
	x.text = "✕"
	x.tooltip_text = tr("LIVRO_FECHAR")
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(fechar)
	linha.add_child(x)
	# 3C.1: o Chamar Tutu vai pra barra principal (avora.gd).
	chamar.name = "ChamarTutu"
	chamar.text = tr("CHAMAR_TUTU")
	chamar.focus_mode = Control.FOCUS_NONE
	chamar.pressed.connect(chamar_tutu)
	painel.add_child(chamar)
	cartao.hide()
	HUD.canto(cartao, Control.PRESET_BOTTOM_RIGHT, Vector2(-18, -96))
	cartao.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cartao.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cartao.minimum_size_changed.connect(encolher_cartao)
	contorno.draw_center = false
	contorno.set_corner_radius_all(14)
	contorno.set_expand_margin_all(2)
	for no in [cartao, botoes.TUTU_CARINHO, botoes.TUTU_TAPA]:
		no.draw.connect(contornar.bind(no))
	fechar()

# Carinho e Tapa grandes e separados em cima, o resto embaixo. A linha do cartão fechado fica no mesmo lugar e os botões
# abrem acima dela: um clique duplo abre e fecha, sem acertar botão nenhum.
func montar_botoes(painel: Control) -> void:
	menu.name = "Botoes"
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_theme_constant_override("separation", 10)
	painel.add_child(menu)
	for fila in [["TUTU_CARINHO", "TUTU_TAPA"], ["TUTU_SEGUIR", "TUTU_SO_AJUDAR", "TUTU_LIVRINHO"]]:
		var caixa := HBoxContainer.new()
		caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa.add_theme_constant_override("separation", 18 if fila.size() == 2 else 8)
		menu.add_child(caixa)
		for texto in fila:
			var botao := modo if texto == "TUTU_SO_AJUDAR" else Button.new()
			botao.name = texto
			botao.text = tr(texto)
			botao.focus_mode = Control.FOCUS_NONE
			botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			caixa.add_child(botao)
			botoes[texto] = botao
	for texto in TECLAS:
		botoes[texto].custom_minimum_size.y = 56
		var tecla := Label.new()
		tecla.name = "Tecla"
		tecla.text = "[%s]" % OS.get_keycode_string(TECLAS[texto])
		tecla.theme_type_variation = "TeclaNoBotao"
		tecla.mouse_filter = Control.MOUSE_FILTER_IGNORE
		botoes[texto].add_child(tecla)
		tecla.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
		botoes[texto].pressed.connect(ensinar.bind(texto == "TUTU_CARINHO"))
	botoes.TUTU_TAPA.theme_type_variation = "BotaoPerigo"
	botoes.TUTU_SEGUIR.pressed.connect(chamar_tutu)
	modo.pressed.connect(func():
		humor.alternar()
		atualizar_painel())
	botoes.TUTU_LIVRINHO.pressed.connect(func(): vila.livrinho.abrir())

const TECLAS := {TUTU_CARINHO = KEY_C, TUTU_TAPA = KEY_T}
# Aberto, uma largura só, em que cabe o texto mais comprido: os botões não andam enquanto ele muda de serviço.
const LARGURA_ABERTO := 470.0

func abrir() -> void:
	menu.show()
	x.show()
	cartao.custom_minimum_size.x = LARGURA_ABERTO
	cartao.tooltip_text = ""
	if pode_olhar():
		olhadinha = OLHADINHA
	atualizar_painel()

func fechar() -> void:
	menu.hide()
	x.hide()
	cartao.custom_minimum_size.x = 0
	cartao.tooltip_text = tr("TUTU_DICA_CARTAO")

func alternar() -> void:
	vila.som.tocar("girar")
	if menu.visible:
		fechar()
	else:
		abrir()

# Clique no cartão. Aberto, só a linha de baixo fecha: errar um botão por pouco não custa o cartão.
func no_cartao(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		cartao.accept_event()
		if not menu.visible or event.position.y > linha.get_global_rect().position.y - cartao.global_position.y - 4:
			alternar()

# Um gesto que começou no mundo (arrastar o mapa, girar a câmera, puxar uma árvore) passa por cima do cartão sem parar nele.
var passando := false
func deixar_passar(event: InputEventMouseButton) -> void:
	if event.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		return
	var fora: bool = event.pressed and not cartao.get_global_rect().has_point(event.position)
	# Com dois botões apertados, soltar um não acaba o gesto do outro.
	var arrasta: bool = not event.pressed and passando and event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE) != 0
	passando = fora or arrasta
	cartao.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if passando else Control.MOUSE_BEHAVIOR_INHERITED

# --- Hora de ensinar -------------------------------------------------------------------------------------
# Contorno dourado em Carinho e Tapa, e mais fino no cartão fechado, que vai apagando com a janela da lição. Só depois do
# ato: antes e durante, nada avisa que ele está aprontando (regra do Jean).
var contorno := StyleBoxFlat.new()
var brilho := 0.0
func hora_de_ensinar() -> float:
	return 0.0 if em_ato() or ato_aberto() == "" else recente / JANELA

func acender(forca: float) -> void:
	if absf(forca - brilho) < 0.01 and (forca > 0.0) == (brilho > 0.0):
		return
	brilho = forca
	cartao.queue_redraw()
	for texto in TECLAS:
		botoes[texto].queue_redraw()

func contornar(no: Control) -> void:
	var no_cartao_todo := no == cartao
	if brilho > 0.0 and not (no_cartao_todo and menu.visible):
		contorno.border_color = Color(HUD.cor("Ouro"), lerpf(0.15, 1.0, brilho))
		contorno.set_border_width_all(2 if no_cartao_todo else 4)
	elif no_cartao_todo and not menu.visible and Rect2(Vector2.ZERO, cartao.size).has_point(cartao.get_local_mouse_position()):
		contorno.border_color = HUD.cor("Espuma")
		contorno.set_border_width_all(2)
	else:
		return
	no.draw_style_box(contorno, Rect2(Vector2.ZERO, no.size))

# --- Teclas C e T ----------------------------------------------------------------------------------------
const RECADO_POR := 3.0
var recado_ate := -1.0

# Ensinar pela tecla só vale com ele na tela: ninguém ensina o que não viu (Jean, 29 dez).
func pela_tecla(carinho: bool) -> void:
	var c = vila.construcao
	if vila.ritmo == 0 or c.catalogo.aberto() or c.demolicao.painel.visible or vila.oficios.painel.aberto() or vila.oficios.gestao.aberto() or vila.lendo_livro():
		return
	if not na_tela():
		recado_ate = vila.tempo + RECADO_POR
		vila.som.tocar("cancelar")
		return
	recado_ate = -1.0
	ensinar(carinho)

# Nem fora do quadro, nem atrás da árvore, de um prédio, do morro ou do próprio cartão.
func na_tela() -> bool:
	var camera: Camera3D = vila.camera
	var olho := camera.global_position
	var caixa := limites()
	var tela := vila.get_viewport().get_visible_rect()
	var espaco: PhysicsDirectSpaceState3D = vila.get_world_3d().direct_space_state
	var pontos: Array[Vector3] = []
	for q in PONTOS_DELE:
		var p := corpo.to_global(caixa.position + caixa.size * q)
		if camera.is_position_behind(p):
			continue
		var onde := camera.unproject_position(p)
		if tela.has_point(onde) and not cartao.get_global_rect().has_point(onde) and espaco.intersect_ray(PhysicsRayQueryParameters3D.create(olho, p, 2)).is_empty():
			pontos.append(p)
	return pontos.size() >= A_VISTA and Ponteiro.sem_tampas(vila, olho, corpo.to_global(caixa.get_center()), pontos, carga, true).size() >= A_VISTA

const Ponteiro = preload("res://ponteiro.gd")
# Do pé à cabeça e um pouco pros lados, em partes da caixa dele. Um ponto só é uma orelha saindo de trás da copa.
const A_VISTA := 2
const PONTOS_DELE := [Vector3(0.5, 0.15, 0.5), Vector3(0.5, 0.4, 0.5), Vector3(0.5, 0.65, 0.5), Vector3(0.5, 0.88, 0.5), Vector3(0.25, 0.5, 0.5), Vector3(0.75, 0.5, 0.5)]

func recado() -> String:
	return tr("TUTU_FORA_DA_TELA") if vila.tempo < recado_ate and not na_tela() else ""

# Encolhe de volta ao tamanho mínimo sem sair do canto de baixo à direita.
func encolher_cartao() -> void:
	var minimo := cartao.get_combined_minimum_size()
	cartao.offset_left = cartao.offset_right - minimo.x
	cartao.offset_top = cartao.offset_bottom - minimo.y

func apontado(chao: Vector3) -> bool:
	return limites().intersects_segment(corpo.to_local(vila.camera.position), corpo.to_local(chao)) != null

func clicar(chao: Vector3, objeto: Node3D) -> bool:
	var olho: Vector3 = vila.camera.position
	var ponto = limites().intersects_segment(corpo.to_local(olho), corpo.to_local(chao))
	if ponto == null or vila.construcao.atras_de_predio(corpo.to_global(ponto)):
		return false
	if objeto:
		var outro = vila.caixas[objeto].intersects_segment(objeto.to_local(olho), objeto.to_local(chao))
		# O aceso pela palma, e não pelo dedo, também ganha: o clique pega o que acendeu.
		if outro == null or olho.distance_to(objeto.to_global(outro)) < olho.distance_to(corpo.to_global(ponto)):
			return false
	alternar()
	return true

# O botão diz o que o clique vai fazer. Depois da birra ele demora a obedecer de novo.
func conferir_modo() -> void:
	var h = vila.deus.tutu
	modo.text = tr("TUTU_DEIXAR_LIVRE" if h.ajudando else "TUTU_SO_AJUDAR")
	modo.disabled = h.emburrado or vila.vida.recuperando
	modo.tooltip_text = tr("TUTU_NAO_OBEDECE" if h.emburrado else "TUTU_DICA_LIVRE" if h.ajudando else "TUTU_DICA_AJUDAR")

# Caixa dele no espaço do corpo: em pé, a do modelo; dormindo no recanto, baixa e larga.
const LIMITES_DEITADO := AABB(Vector3(-2.2, 0, -2.0), Vector3(5.0, 2.7, 4.2))
func limites() -> AABB:
	return LIMITES_DEITADO if animacao.deitado() else vila.limites_tutu

# O ato a que um carinho ou tapa se refere agora: o que ele está fazendo ou o que acabou há pouco, já ensinado ou não.
var acabou_ha_pouco := 0.0
func ato_de_agora() -> String:
	return "" if not em_ato() and maxf(recente, acabou_ha_pouco) <= 0.0 else vila.deus.tutu.ultimo

func em_ato() -> bool:
	return carga != null or vida.brincando() or ajuda.erguendo() or ajuda.ceifando() or coco.em_ato() or milagre.em_ato() or vila.recanto.brincando() or brincadeira.ativa()

# O mesmo, só se ainda dá pra ensinar: uma lição por ato, e nenhuma enquanto ele só ajuda.
func ato_aberto() -> String:
	var h = vila.deus.tutu
	return "" if h.ensinado or h.ajudando or h.mandado else ato_de_agora()

# Fora de um ato, carinho e tapa não ensinam nada: só mudam o humor dele. O tapa nunca pesa no jogador, e carinho em cima de
# uma maldade não é bondade.
func ensinar(carinho: bool) -> void:
	# Com algo na mão (ou puxando o mapa) a lição vale, mas a mão fica onde está: ela não leva a árvore pra cima dele.
	if vila.mao_vazia():
		vila.mao.ensinar(carinho)
	var h = vila.deus.tutu
	var ato := ato_de_agora()
	var qual := ato_aberto()
	if carinho and (ato == "" or h.ACOES[ato].lado >= 0.0):
		vila.deus.agir("carinho")
	if carinho:
		h.afagado()
	else:
		h.alegrar(-h.BATIDA)
	barra.value = vila.deus.porcento()
	if qual != "":
		h.ensinar(qual, carinho, vila.deus.conhecimentos)
		vila.essencia.acontecer("tutu")
		recente = 0
		resposta = tr("TUTU_GOSTOU" if carinho else "TUTU_NUNCA_MAIS" if h.vontade(qual) <= 0.0 else "TUTU_ENTENDEU") % tr(h.ACOES[qual].nome)
		respondendo = RESPOSTA
	if not carinho and ajuda.ocupado():
		ajuda.desistir()
	elif not carinho and carga:
		# Tapa no meio do ato larga o que ele tem nas patas, mesmo que o ato já tenha valido a lição.
		if carga in vila.rotinas.reservas:
			largar_tronco()
		else:
			soltar()
	vila.som.tocar("carinho" if carinho else "tapa")
	reagir(carinho)
	# Na hora, até com o jogo parado: a lição foi dada e o contorno some.
	atualizar_painel()

# Acabou um ato. Senta e olha pra mão, esperando o que o jogador acha.
var trouxe_pedra := false

func terminou(qual: String) -> void:
	trouxe_pedra = qual == "pedra"
	vila.deus.tutu.fez(ajuda.habito(qual))
	if vila.deus.tutu.ajudando:
		humor.acabou_servico()
		return
	if vila.deus.tutu.mandado:
		# Solto no meio de um serviço por ordem: terminou, e não há o que ensinar.
		return
	abrir_janela()
	vida.comecar("pensar")

# Dali em diante ainda dá pra ensinar por um tempo.
func abrir_janela() -> void:
	if not vila.deus.tutu.ensinado:
		recente = JANELA
	acabou_ha_pouco = JANELA

# Tira ele do que estiver fazendo à toa ou no recanto, e segura a volta pro feno.
# Se recuperando (vida.gd), só obra em cima (`mesmo_ferido`) tira ele da cama.
func acordar(segundos: float, mesmo_ferido := false) -> void:
	if vila.vida.recuperando and not mesmo_ferido:
		return
	vida.largar()
	brincadeira.largar()
	coco.largar()
	milagre.largar()
	vila.recanto.acordar(segundos)

func reagir(carinho: bool) -> void:
	if vila.vida.recuperando:
		return
	# Carinho não acaba com a brincadeira, com o que ele faz com o cocô nem com o milagre.
	if not (carinho and (vida.brincando() or vila.recanto.brincando() or brincadeira.ativa() or coco.ativo() or milagre.ativo())):
		acordar(vila.recanto.AFAGO if carinho else vila.recanto.SUSTO)
	animacao.reagir("carinho" if carinho else "tapa")

# Deixa cair o que tem nas patas, sem jogar.
func soltar() -> void:
	vila.voos[carga] = Vector3.ZERO
	carga.set_meta("do_tutu", true)
	carga = null

# Ganhou um galho pra roer.
func comer() -> void:
	acordar(vila.recanto.AFAGO)
	if not vila.vida.recuperando:
		animacao.reagir("comer")

func chamar_tutu() -> void:
	if vila.deus.tutu.birra or vila.vida.recuperando:
		# De birra ou se recuperando ele não vem.
		return
	acordar(vila.recanto.CHAMADO)
	ajuda.desistir()
	if carga:
		soltar()
	arvore = null
	vitima = null
	seguir = 18
	parar()

func liberar_entrega() -> void:
	if armazem:
		vila.armazens.saldo(armazem,"madeira").entradas.erase(get_instance_id())
		armazem = null

func reservar_entrega(n: Node3D, qtd: int, rota: PackedVector2Array) -> void:
	liberar_entrega()
	armazem = n
	vila.armazens.saldo(n,"madeira").reservar_entrada(get_instance_id(),qtd)
	destino = vila.rotinas.plano(n.position)
	caminho = rota

# Revisão do GPTÉCO (22 dez): o Tutu segue a regra dos armazéns (item 5). Só leva pra um armazém com
# vaga ou com espaço no pátio (até 2 pilhas); sem lugar nenhum, não arranca árvore e larga o tronco
# que estiver levando, com a madeira que sobrou, pros aldeões pegarem depois.
# 23 dez (print e save do Jean): o lugar é pra carga inteira. Com 1 vaga ele trazia 4, largava o resto do
# lado do armazém e pegava de novo, sem fim.
# Jean, 23 dez ("Parar no 100"): só sai atrás de madeira com vaga em armazém. O pátio (com_patio) fica só
# pra carga que já está com ele quando perde o destino.
func onde_guardar(qtd: int, com_patio := false) -> Dictionary:
	var locais = vila.armazens
	# Vaga de armazém primeiro; se a carga não couber num só, o resto segue pro próximo.
	if locais.vagas("madeira") >= qtd:
		var viagem: Dictionary = locais.rota(corpo.position, "madeira", true)
		if not viagem.is_empty() and viagem.saldo.vagas() > 0:
			return viagem
	if not com_patio:
		return {}
	# Depois, um armazém onde caiba tudo contando o pátio.
	var patio: Dictionary = locais.rota(corpo.position, "madeira", true, qtd)
	if patio.is_empty() or not vila.lenha.cabe_tudo(patio.local, "madeira", qtd):
		return {}
	return patio

func tem_lugar(qtd := 1) -> bool:
	return vila.armazens.vagas("madeira") >= qtd

# Larga o tronco aqui, com a madeira que ele ainda tem, e volta a brincar. Trava contra repetição: não
# conseguiu entregar, fica um tempo sem buscar madeira.
func largar_tronco() -> void:
	vila.voos[carga] = Vector3.ZERO
	carga.set_meta("do_tutu", true)
	carga = null
	sem_buscar = PAUSA_SEM_ENTREGA
	parar()

func levar_madeira(p: Vector2, dt := 0.0) -> void:
	var qtd: int = vila.lenha.rendimento(carga)
	if not armazem:
		# Perdeu o destino (ou carregou um save): procura outro lugar antes de largar o tronco.
		var viagem := onde_guardar(qtd, true)
		if viagem.is_empty():
			largar_tronco()
			return
		reservar_entrega(viagem.local,qtd,vila.rotinas.suavizar(viagem.caminho,p,mapa))
	if coletor.jogar(armazem, dt):
		if carga == null:
			sem_buscar = PAUSA_AJUDANDO if vila.deus.tutu.ajudando else PAUSA_DEPOIS_DE_AJUDAR
			terminou("madeira")
		return
	if not caminho.is_empty() and p.distance_to(destino) >= 8:
		return
	var n := armazem
	liberar_entrega()
	var sobra: int = vila.armazens.receber(n,"madeira",qtd)
	if sobra > 0:
		vila.rotinas.reservas[carga] = sobra
		var outra := onde_guardar(sobra, true)
		if not outra.is_empty() and outra.local != n:
			reservar_entrega(outra.local,sobra,outra.caminho)
			return
		sobra = vila.lenha.excedente(sobra,n,"madeira")
		if sobra > 0:
			# Sem vaga nem pátio: nada de pilha nova; o tronco fica aqui com o que sobrou.
			vila.rotinas.reservas[carga] = sobra
			vila.som.tocar("entrega")
			largar_tronco()
			return
	vila.remover_arvore(carga)
	carga = null
	sem_buscar = PAUSA_AJUDANDO if vila.deus.tutu.ajudando else PAUSA_DEPOIS_DE_AJUDAR
	vila.som.tocar("entrega")
	terminou("madeira")

func parar() -> void:
	liberar_entrega()
	caminho.clear()
	destino = Vector2.INF

func bloquear(lote: Rect2) -> void:
	var margem := lote.grow(RAIO)
	var inicio := Vector2i(margem.position.ceil())
	var fim := Vector2i(margem.end.floor())
	var area := Rect2i(inicio, fim - inicio + Vector2i.ONE).intersection(mapa.region)
	if vila.lote_aberto(lote):
		for x in range(area.position.x, area.end.x):
			for z in range(area.position.y, area.end.y):
				if vila.tampa(lote, RAIO, Vector2(x, z)):
					mapa.set_point_solid(Vector2i(x, z))
	else:
		mapa.fill_solid_region(area)
	parar()

# Puseram uma obra em cima dele: sai em linha reta até o chão livre mais perto com caminho até a praça (a
# folga dele é larga, e o mais perto de todos pode ser um vão entre casas). `ja`: o prazo venceu.
var saindo := false

func desocupar(ja: bool) -> void:
	if saindo and not ja and not caminho.is_empty():
		return
	var r = vila.rotinas
	var p: Vector2 = r.plano(corpo.position)
	var praca: Vector2i = r.perto(vila.cidade.praca.centro, 0, mapa)
	var fora := Vector2i(999, 999)
	var minimo := 0.0
	for vez in 8:
		var q: Vector2i = r.perto(p, minimo, mapa, 60)
		if not mapa.is_in_boundsv(q):
			break
		if vez == 0:
			fora = q
		if mapa.is_in_boundsv(praca) and not mapa.get_id_path(q, praca).is_empty():
			fora = q
			break
		minimo = p.distance_to(q) + 1.0
	if not mapa.is_in_boundsv(fora):
		fora = praca
	if not mapa.is_in_boundsv(fora):
		return
	acordar(vila.recanto.CHAMADO, true)
	if not ajuda.levando():
		ajuda.desistir()
	parar()
	arvore = null
	vitima = null
	if not ja:
		saindo = true
		caminho = PackedVector2Array([Vector2(fora)])
		destino = Vector2(fora)
		return
	saindo = false
	por_em(Vector2(fora), corpo.rotation.y)

# Põe ele nesse ponto do chão, com o lugar dele na grade junto.
func por_em(q: Vector2, giro: float) -> void:
	var solo = vila.relevo.pisar_em(Vector3(q.x, 0, q.y))
	if solo == null:
		return
	corpo.position = solo
	corpo.rotation.y = giro
	var area := Rect2(q, Vector2.ZERO).grow(RAIO)
	vila.fixos[vila.indice_tutu] = area
	vila.rotinas.mover_tutu(area)

func ir(p: Vector2) -> bool:
	if destino.distance_to(p) < 1:
		return true
	var r = vila.rotinas
	# Terminar o passo atual quando o cursor muda, sem voltar à célula anterior.
	var inicio: Vector2 = r.plano(corpo.position) if caminho.is_empty() else caminho[0]
	var a: Vector2i = r.perto(inicio, 0, mapa)
	var b: Vector2i = r.perto(p, 0, mapa)
	parar()
	if not mapa.is_in_boundsv(a) or not mapa.is_in_boundsv(b):
		return false
	caminho = mapa.get_point_path(a, b)
	if caminho.is_empty():
		return false
	if caminho[0].is_equal_approx(r.plano(corpo.position)):
		caminho.remove_at(0)
	# R6: a rota em linha reta onde dá, como a dos aldeões.
	caminho = r.suavizar(caminho, r.plano(corpo.position), mapa)
	destino = p
	return true

# Muda ele deixa crescer.
func disponivel(n: Node3D) -> bool:
	return (is_instance_valid(n) and n not in vila.mata.mudas and vila.rotinas.reservas.get(n,0) > 0
		and not n.scene_file_path.ends_with("/pedra.glb")
		and (n not in vila.lenha.caidas or not vila.rotinas.moradores.any(func(m): return m.fonte == n))
		and n != vila.segurado and n not in vila.voos and n not in vila.milagres.incendios)

var sem_rota := {}

func buscar() -> void:
	for id in sem_rota.keys():
		if vila.rotinas.relogio >= sem_rota[id]:
			sem_rota.erase(id)
	arvore = null
	var r = vila.rotinas
	var menor := INF
	var vagas: int = vila.armazens.vagas("madeira")
	for n in r.reservas:
		# Só a que cabe inteira. Como o lenhador, frutífera só quando não há outra por perto.
		if disponivel(n) and not sem_rota.has(n.get_instance_id()) and r.reservas[n] <= vagas:
			var d: float = r.plano(n.position).distance_to(r.plano(corpo.position))
			if d >= ALCANCE_DA_BUSCA:
				continue
			if n in vila.mata.frutas:
				d += ALCANCE_DA_BUSCA
			if d < menor:
				arvore = n
				menor = d

# Hora de sortear o que fazer. À toa também sai. `so`: só entre estes atos (o cocô que ele acabou de fazer).
func decidir(so := []) -> void:
	espera = randf_range(ENTRE_ATOS.x, ENTRE_ATOS.y)
	var h = vila.deus.tutu
	var alvos := {}
	for a in h.ACOES:
		var alvo := alvo_de(a) if h.vontade(a) > 0.0 and (so.is_empty() or a in so) else null
		if alvo:
			alvos[a] = alvo
	arvore = null
	vitima = null
	var qual: String = h.sortear(alvos.keys())
	if alvos.has("comer_gente") and fome.primeira_vez():
		qual = "comer_gente"
		h.passado = qual
	if qual == "":
		return
	comecar_ato(qual, alvos[qual])

func comecar_ato(qual: String, alvo: Node3D) -> void:
	vila.deus.tutu.mandado = vila.deus.tutu.ajudando
	if not vila.deus.tutu.ajudando and vila.deus.tutu.hesita(ajuda.habito(qual)):
		vida.ir_ate("desistir", alvo)
		return
	match qual:
		"madeira":
			if ajuda.planos.get("pedra", {}).get("fonte") == alvo:
				ajuda.comecar("pedra")
			else:
				arvore = alvo
		"jogar_gente", "comer_gente":
			vitima = alvo
			intencao = qual
		"brincar":
			vida.ir_ate("brincar", alvo)
		"enterrar", "comer_coco", "jogar_coco":
			coco.comecar(qual)
		"chuva", "fogo":
			milagre.comecar(qual)
		_:
			ajuda.comecar(qual)

# Livre pra atender um chamado: nem num ato, nem numa cena, nem dormindo, nem de birra.
func a_toa() -> bool:
	if vila.vida.recuperando or vila.recanto.brincando() or vila.recanto.jeito != "":
		return false
	return carga == null and not vila.deus.tutu.birra and not brincadeira.ativa() and not coco.ativo() and not milagre.ativo() and seguir <= 0.0 and not saindo and not ajuda.ocupado() and not is_instance_valid(arvore) and not is_instance_valid(vitima) \
		and not vida.em_cena() and not dormindo()

func dormindo() -> bool:
	return vila.recanto.dormindo() or vida.dormindo()

# Em quê ou em quem ele faria isso agora. Nulo: não dá.
func alvo_de(a: String) -> Node3D:
	match a:
		"madeira":
			if vila.rotinas.noite or vila.deus.tutu.vontade(a) <= 0.0:
				return null
			var pedra: Node3D = ajuda.procurar("pedra")
			if sem_buscar > 0:
				return pedra
			buscar()
			var tronco := arvore
			arvore = null
			return pedra if tronco == null or (pedra != null and ajuda.precisa_de_pedra()) else tronco
		"jogar_gente":
			return mais_perto_na_rua()
		"comer_gente":
			return fome.procurar()
		"enterrar", "comer_coco", "jogar_coco":
			return coco.procurar(a)
		"chuva", "fogo":
			return milagre.procurar(a)
		"brincar":
			return vida.companheiro()
		"coco_na_porta", "brinquedo_carinho", "brinquedo_bater", "brinquedo_jogar":
			# Têm hora própria.
			return null
	return ajuda.procurar(a)

# Dá pra ele pegar ou acertar esta pessoa agora. Quem reza está na varanda do templo, onde ele não sobe.
func na_rua(m) -> bool:
	return m.corpo != vila.segurado and m.corpo != carga and m.corpo not in vila.voos and m.estado in ["livre","espera","passear","passeio_pausa","buscar","voltar","templo"]

func mais_perto_na_rua(serve := Callable()) -> Node3D:
	var perto: Node3D = null
	var distancia := 45.0
	for m in vila.rotinas.moradores:
		var d := corpo.position.distance_to(m.corpo.position)
		if d < distancia and na_rua(m) and (not serve.is_valid() or serve.call(m)):
			distancia = d
			perto = m.corpo
	return perto

# Com alguém nas patas pra comer, e não pra jogar.
func vai_comer() -> bool:
	return carga != null and carga not in vila.rotinas.reservas and carga not in vila.lenha.pilhas and vila.deus.tutu.ultimo == "comer_gente"

# Passou o tempo do tapa. Se nesse meio tempo ela engravidou, ou a vila encolheu, desce viva.
func comer_alguem() -> void:
	var m = vida.morador(carga)
	if not fome.pode(m):
		soltar()
		return
	carga = null
	fome.engolir(m)
	terminou("comer_gente")

func atualizar(dt: float, chao: Variant) -> void:
	if dt <= 0 or mapa.region.size == Vector2i.ZERO:
		return
	vila.recanto.mexer_brinquedos(dt)
	humor.passar(dt)
	fome.passar(dt)
	coco.passar(dt)
	soneca.passar(dt)
	milagre.passar(dt)
	var r = vila.rotinas
	var p: Vector2 = r.plano(corpo.position)
	var velocidade := 3.2
	recente = maxf(0, recente - dt)
	acabou_ha_pouco = maxf(0, acabou_ha_pouco - dt)
	sem_buscar = maxf(0, sem_buscar - dt)
	olhadinha = maxf(0, olhadinha - dt) if pode_olhar() else 0.0
	replanejar -= dt
	if saindo and caminho.is_empty():
		saindo = false
		parar()
	respondendo -= dt
	vida.espantar(dt)
	ajuda.vigiar(dt)
	# Qualquer outra coisa pra fazer tira ele do recanto e do que estiver fazendo à toa.
	if saindo or seguir > 0 or carga or is_instance_valid(vitima) or ajuda.ocupado():
		vida.largar()
		brincadeira.largar()
		coco.largar()
		milagre.largar()
		vila.recanto.largar()
	if saindo:
		velocidade = 4.8
	elif vila.vida.recuperando:
		velocidade = vila.vida.cuidar_tutu(dt)
	elif seguir > 0:
		velocidade = 7.5
		seguir = maxf(0, seguir - dt)
		if seguir == 0 or (chao != null and p.distance_to(r.plano(chao)) < 3.2):
			parar()
			passeio = 3
		elif chao != null and chao.y > 1 and replanejar <= 0:
			replanejar = 0.15
			ir(r.plano(chao))
	elif ajuda.ocupado():
		velocidade = ajuda.velocidade()
		if humor.pesar(dt):
			velocidade = 0.0
		else:
			ajuda.cuidar(dt)
	elif carga and carga not in r.reservas:
		segurar -= dt
		if segurar <= 0 and vai_comer():
			comer_alguem()
		elif segurar <= 0:
			vila.voos[carga] = Vector3(randf_range(-4,4),9,13).rotated(Vector3.UP,corpo.rotation.y)
			carga.set_meta("do_tutu", true)
			vila.animo.assustar_do_tutu("arremesso_crianca" if vila.rotinas.moradores.any(func(m): return m.corpo == carga and m.crianca) else "arremesso", carga)
			carga = null
			terminou("jogar_gente")
	elif is_instance_valid(vitima):
		var q: Vector2 = r.plano(vitima.position)
		if not vitima.visible or vitima == vila.segurado or vitima in vila.voos:
			vitima = null
			parar()
		elif p.distance_to(q) < 3.5 * Escala.TUTU:
			if intencao == "comer_gente" and not fome.pode(vida.morador(vitima)):
				vitima = null
				parar()
			else:
				carga = vitima
				vitima = null
				segurar = fome.SEGURA if intencao == "comer_gente" else SEGURA
				vila.deus.tutu.comecou(intencao)
				parar()
		elif replanejar <= 0:
			replanejar = 0.2
			if not ir(q):
				vitima = null
	elif carga and humor.pesar(dt):
		velocidade = 0.0
	elif carga:
		velocidade = 4.0
		levando += dt
		if levando > LEVAR_NO_MAXIMO:
			largar_tronco()
		else:
			levar_madeira(p, dt)
	elif vila.deus.tutu.birra:
		velocidade = humor.no_mato(dt)
	elif brincadeira.cuidar(dt):
		velocidade = brincadeira.velocidade()
	elif coco.cuidar(dt):
		velocidade = coco.velocidade
	elif milagre.cuidar(dt):
		velocidade = milagre.velocidade
	elif not is_instance_valid(arvore) and humor.trabalhar(dt):
		pass
	elif vida.cuidar(dt):
		velocidade = vida.velocidade
		if not vida.em_cena():
			espera -= dt
	elif vila.recanto.cuidar(dt):
		pass
	elif is_instance_valid(arvore):
		velocidade = 4.0
		if not disponivel(arvore):
			arvore = null
			parar()
		elif p.distance_to(r.plano(arvore.position)) < 3.5 * Escala.TUTU:
			# Reserva o lugar no armazém antes de arrancar; sem lugar, deixa a árvore e volta a brincar.
			var viagem := onde_guardar(vila.lenha.rendimento(arvore))
			if viagem.is_empty():
				arvore = null
				parar()
			else:
				vila.lenha.cancelar(arvore)
				carga = arvore
				arvore = null
				parar()
				vila.deus.tutu.comecou("madeira")
				reservar_entrega(viagem.local, vila.lenha.rendimento(carga), r.suavizar(viagem.caminho, p, mapa))
		elif not ir(r.plano(arvore.position)) or caminho.is_empty():
			# Uma árvore isolada não pode ganhar de novo toda vez que ele procura serviço.
			sem_rota[arvore.get_instance_id()] = r.relogio + ajuda.DESCANSO
			arvore = null
			parar()
	else:
		espera -= dt
		velocidade = vida.velocidade
		if espera <= 0 and not vila.deus.tutu.ajudando:
			decidir()
		elif caminho.is_empty():
			if not vida.chegou():
				passeio -= dt
				if passeio <= 0:
					passeio = randf_range(vida.ENTRE_PASSEIOS.x, vida.ENTRE_PASSEIOS.y)
					vida.passear()
	if vila.deus.tutu.ajudando and vila.deus.tutu.fase() > 0:
		velocidade *= humor.LENTO
	humor.mostrar()
	animacao.segura = (coco.na_pata != null and coco.fase != "cavando") or milagre.chama != null
	# Deitado ou agachado, primeiro levanta; só então anda.
	if animacao.peso < 0.35:
		andar(p, velocidade * Escala.TUTU * dt, dt)
	var moveu := not p.is_equal_approx(r.plano(corpo.position))
	animacao.olhar_para(alvo_do_olhar(), dt)
	animacao.atualizar(dt, velocidade if moveu else 0.0, carga != null and not ajuda.ceifando())
	if carga:
		acompanhar_carga()
	brincadeira.acompanhar()
	coco.acompanhar()
	milagre.acompanhar()
	atualizar_painel()

func acompanhar_carga() -> void:
	if ajuda.ceifando():
		# O monte cresce no chão, do lado dele.
		var ao_lado := corpo.to_global(Vector3(2.6, 0, -0.6))
		var solo = vila.solo_em(ao_lado)
		carga.position = solo if solo != null else ao_lado
		return
	carga.position = corpo.to_global(animacao.apoio(ajuda.na_pata()))
	if ajuda.na_pata():
		carga.rotation.y = corpo.rotation.y + PI / 2

# Abriu o cartão: ele olha rápido pra mão, só com a cabeça, e só se não estiver fazendo nada.
const OLHADINHA := 1.5
var olhadinha := 0.0
func pode_olhar() -> bool:
	return a_toa() and not animacao.deitado() and vida.fazendo in ["", "sentar"]

func alvo_do_olhar() -> Vector3:
	var mao: Vector3 = vila.mao.ponto
	if dormindo():
		return Vector3.INF
	if olhadinha > 0:
		return mao
	var dela: Vector3 = brincadeira.olhar() if brincadeira.ativa() else coco.olhar() if coco.ativo() else milagre.olhar() if milagre.ativo() else vida.olhar()
	if dela.is_finite():
		return dela
	if seguir > 0 or corpo.position.distance_squared_to(mao) < 100.0:
		return mao
	# Reaproveita o alvo da tarefa, sem varrer a vila a cada quadro.
	var alvo := vitima if is_instance_valid(vitima) else arvore
	if is_instance_valid(alvo) and corpo.position.distance_squared_to(alvo.position) < 100.0:
		return alvo.position + Vector3.UP
	return Vector3.INF

func andar(p: Vector2, passo: float, dt := 1.0 / 60) -> void:
	if not caminho.is_empty():
		# R6: mira um pouco adiante na rota e vira o corpo aos poucos, em arco nas esquinas.
		var adiante := 1.0
		while caminho.size() > 1 and p.distance_to(caminho[0]) < adiante * 0.5:
			caminho.remove_at(0)
		var alvo: Vector2 = caminho[0] if caminho.size() == 1 else vila.rotinas.ponto_adiante(caminho, p, adiante)
		var q := p.move_toward(alvo, passo)
		if q.is_equal_approx(caminho[0]):
			caminho.remove_at(0)
		if p != q:
			var solo = vila.relevo.pisar_em(Vector3(q.x,0,q.y))
			if solo != null:
				corpo.position = solo
				corpo.rotation.y = rotate_toward(corpo.rotation.y, atan2(q.x-p.x, q.y-p.y), 9.0 * dt)
				var area := Rect2(q,Vector2.ZERO).grow(RAIO)
				vila.fixos[vila.indice_tutu] = area
				vila.rotinas.mover_tutu(area)

const CARREGANDO := {madeira = "TUTU_LEVANDO", pedra = "TUTU_LEVANDO_PEDRA", trigo = "TUTU_LEVANDO_COMIDA"}
func atualizar_painel() -> void:
	barra.value = vila.deus.porcento()
	var acao := ""
	if vila.vida.recuperando:
		acao = tr("TUTU_RECUPERANDO")
	elif seguir > 0:
		acao = tr("TUTU_SEGUINDO") % ceili(seguir)
	elif ajuda.ceifando():
		acao = tr("TUTU_COLHENDO")
	elif coletor.armando > 0.0 and carga:
		acao = tr("TUTU_JOGANDO")
	elif brincadeira.ativa() or vila.recanto.brincando():
		acao = tr("TUTU_COM_BRINQUEDO")
	elif carga:
		acao = tr(CARREGANDO[vila.lenha.pilhas[carga].tipo] if ajuda.na_pata() else "TUTU_LEVANDO" if carga in vila.rotinas.reservas else "TUTU_SEGURANDO")
	elif respondendo > 0:
		acao = resposta
	elif vida.brincando():
		acao = tr("TUTU_BRINCANDO")
	elif ajuda.erguendo():
		acao = tr("TUTU_CONSTRUINDO")
	elif coco.ativo():
		acao = tr(coco.no_cartao())
	elif milagre.em_ato():
		acao = tr(milagre.no_cartao())
	elif soneca.dormindo():
		acao = tr("TUTU_SONECA")
	elif recente > 0 and vila.deus.tutu.ultimo != "":
		acao = tr("TUTU_FEZ_PEDRA" if trouxe_pedra and vila.deus.tutu.ultimo == "madeira" else vila.deus.tutu.ACOES[vila.deus.tutu.ultimo].fez)
	acao = humor.no_cartao(acao)
	estado.text = tr("TUTU_ESTADO") % (tr("TUTU_LIVRE") if acao.is_empty() else acao)
	cartao.visible = not vila.construcao.catalogo.aberto()
	conferir_modo()
	acender(hora_de_ensinar())
	rosto.texture.region = Rect2(humor.carinha() * 128, 0, 128, 128)
