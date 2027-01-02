extends RefCounted

const Escala = preload("res://escala.gd")
const Oficios = preload("res://oficios.gd")
const Sono = preload("res://sono.gd")
const Velhice = preload("res://velhice.gd")
const HUD = preload("res://hud.gd")
const Gestos = preload("res://gestos.gd")

class Morador:
	const INDO_DORMIR := ["voltar", "entrar", "em_casa", "sair", "espera", "livre"]
	var corpo: Node3D
	# Entrada da casa onde mora (R13). Nulo: sem casa, descansa na praça.
	var casa: Node3D
	# Entrada da casa em que dorme hoje, se já escolheu (camas.gd), e a porta que vale agora.
	var cama: Node3D
	var sem_cama := false
	var pouso: Node3D:
		get:
			return null if sem_cama else (cama if cama != null else casa)
	# 4A: "" (livre), "agricultor", "lenhador", "construtor", "pedreiro" ou "reprodutor" (oficios.gd). `tipo` é só o material da tarefa atual.
	var oficio := ""
	var campo_preferido: RefCounted
	# Pedreira em que o mineiro tem vaga fixa, e o lugar dele no corte (pedreiras.gd).
	var pedreira: Node3D
	var corte := -1
	# Creche em que a criança tem vaga (o lugar do pátio é o `posto`) e quando tentar ir de novo se não achou caminho. Na mãe,
	# se o último parto já teve o desconto (creches.gd).
	var creche: Node3D
	var creche_em := 0.0
	# O adulto que cuida das crianças nesta creche.
	var cuida: Node3D
	var sem_cuidar_dia := -1
	var descontou := false
	# 4B (familias.gd): data de nascimento no tempo da simulação; criança não trabalha. `filho`: cresceu na casa onde
	# mora e se muda quando houver outra. `tamanho` é o do corpo em relação ao adulto.
	var mulher := false
	var nasceu := 0.0
	var crianca := false
	var filho := false
	var tamanho := 1.0
	# 4C (familias.gd): número de cada pessoa e os dos pais (vazio: fundador), o par (referência fraca: some com ele) e as
	# datas da gravidez, da próxima gravidez possível e do fim do luto. -1: não há.
	var id := 0
	var pais: Array[int] = []
	var _par: WeakRef
	var par: Morador:
		get:
			return _par.get_ref() if _par else null
		set(n):
			_par = weakref(n) if n else null
	var gravida_ate := -1.0
	var pai_do_bebe := 0
	var pronto_em := 0.0
	# Tamanho inteiro da espera que acaba em `pronto_em` (conta em dobro com o casal separado) e quantos filhos ela teve.
	var espera := 0.0
	var filhos := 0
	var luto_ate := -1.0
	# 4E (sono.gd): segundos acordado no instante `sono_em`, se dorme agora e até onde esta cama descansa. `vigor` é o
	# ritmo que o cansaço deixa (1: descansado). `exausto`: precisa dormir, mesmo de dia.
	var sono: RefCounted
	var cansaco := 0.0
	var sono_em := 0.0
	var dormindo := false
	var piso_do_sono := 0.0
	var vigor := 1.0
	var exausto := false
	# 4F (velhice.gd): idade em que envelhece e em que morre, em segundos. `partindo`: chegou a hora, só vai pra casa.
	var idoso := false
	var velhice_com := INF
	var morte_com := INF
	var partindo := false
	var divida_turno := 0.0
	var repouso_turno: bool:
		get:
			return divida_turno > 0.0 and not sono.v.rotinas.noite
	var recolhido: bool:
		get:
			return exausto or partindo or repouso_turno
	var correndo := false
	# Acabou de ser solto num lugar de trabalho: começa logo, sem descanso nem reza antes.
	var recem := false
	var obra_pedida := {}
	# Desde quando está no ofício, e até quando o automático não mexe nele porque foi o jogador que pôs (automatico.gd).
	var oficio_desde := -INF
	var da_mao_ate := 0.0
	# Livre trazendo trigo na crise de comida (campos.socorrer).
	var socorro := false
	var tipo: String
	var entrega: RefCounted:
		set(n):
			if entrega:
				entrega.entradas.erase(get_instance_id())
			entrega = n
	var saldo: RefCounted
	var fonte: Node3D:
		set(n):
			if saldo and n != fonte:
				saldo.reservas.erase(get_instance_id())
				saldo = null
			if n == null:
				meta_corte = 0
			fonte = n
	var alvo: Vector3
	var caminho := PackedVector2Array()
	# Uma obra nova entrou na frente da rota, e ele está na fila pra dar a volta (desviar).
	var cortada := false
	var velocidade := 0.0
	var fase_passo := 0.0
	var postura := preload("res://animacao_aldeao.gd").new()
	var direcao_final := INF
	var estado := "espera":
		set(n):
			# 4E: quem dormia acorda ao mudar de estado, com o que já descansou.
			if dormindo and n != estado:
				sono.acordar(self)
			# A cama da noite é dele até sair pra outra coisa.
			if n not in ["voltar", "praca"]:
				sem_cama = false
			if cama != null and n not in INDO_DORMIR:
				cama = null
			if roda != -1 and n not in ["templo", "subir", "rezar"]:
				roda = -1
			estado = n
	var tempo := 0.0
	var carga := 0
	var meta_corte := 0
	var pacote := Node3D.new()
	var viagens := 0
	var obra: Dictionary = {}
	var frete := {}
	var suprimentos: RefCounted
	var posto := 0
	# Quantos blocos esta ida à Pedreira traz (pedreiras.convocar).
	var blocos := 1
	var trecho := -1
	# O que ele leva pra estrada: madeira na de terra, pedra na de ladrilho (`material`).
	var madeira := 0
	var material := "madeira"
	# 3D: campo em que trabalha (e a vaga dele), o último posto e a comida em trigo nas costas.
	var campo: RefCounted
	var vaga := 0
	var posto_no_campo := Vector2.INF
	var trigo := 0
	# Veio da pilha do kit: guardar não conta como colheita, e no chão volta a ser kit.
	var trigo_do_kit := false
	# É fruta o que ele leva em `trigo` (mata.gd): só o desenho muda, e não conta como colheita de trigo.
	var fruta := false
	var ja_rezou := false
	var sem_tarefa := false
	var disponivel_em := 0.0
	var sem_progresso := 0.0
	var retomando := false
	var pontos_restantes := 0
	var distancia_restante := INF
	var brilho: CPUParticles3D
	# Queda depois de arremessado (B5): chão sob os pés, deslize, giro que falta e etapa.
	var chao_queda := Vector3.ZERO
	var deslize := Vector2.ZERO
	var tempo_etapa := 0.0
	var etapa := ""
	# Repique curto no impacto, já caído: velocidade vertical e altura sobre o chão.
	var repique := 0.0
	var altura_repique := 0.0
	# R3: quando a volta para casa falhou (a rota não chega à frente da porta). Evita insistir a cada 2 s.
	var casa_falhou_em := -INF
	# Item 27: cambaleio depois de uma pedrada fraca (tempo que falta, rumo do tranco e a animação de antes).
	# Item 5: carregando, sem vaga nos armazéns nem no pátio. Pode ser chamado pra uma obra.
	var sem_vaga := false
	var cambaleio := 0.0
	# Quando pode correr da mão de novo (animo.gd).
	var corre_em := 0.0
	var tranco := Vector2.ZERO
	var anim_antes := ""
	var ritmo_antes := 1.0
	# Rota que começa depois de sair pela porta (tarefa ou oração escolhida com ele dentro de casa).
	var depois_de_sair := {}
	# R4 · Tempo livre: pontos do passeio que faltam (ruas e praça perto de casa).
	var passeio: Array[Vector3] = []
	# Tempo que falta simular quando ele é atualizado em ritmo mais lento (longe da câmera).
	var dt_pendente := 0.0
	# Desempenho 3: animação longe da câmera avança em ritmo próprio; escondido em casa, parada.
	var player: AnimationPlayer
	var anim_pendente := 0.0
	var em_lote := false
	# Apenas para o desenho distante. O corpo mantém a posição da simulação.
	var intervalo_visual := 0.0
	var restante_visual := 0.0
	var pose_visual := Transform3D.IDENTITY
	var destino_visual := Transform3D.IDENTITY
	var estilo: int
	var cores: int
	# R6 · Movimento natural: quanto a curva à frente pede de giro (a cabeça e o tronco antecipam),
	# e se precisa girar no lugar antes de sair (meia-volta com passinhos).
	var antecipa := 0.0
	var girar_antes := false
	# Começo do trecho atual da rota (o ponto já passado), para seguir a linha e não cortar demais.
	var ultimo_ponto := Vector2.INF
	# Pegando fogo (B5.1): chamas no corpo e se corre para a água.
	var chamas: Node3D
	var para_agua := false
	# A vida dele (vida.gd).
	var vital := preload("res://vida.gd").Vital.new()

	# Gestos do trabalho (gestos.gd): o que ele tem na mão e quanto falta pra trocar de gesto. Só desenho.
	var ferramenta: BoneAttachment3D
	var armado := false
	var gesto_resta := 0.0
	var sombra := true
	# O que leva e como (ombro, colo ou costas).
	var carregando := false
	var jeito := ""
	var leva_tipo := ""
	var leva_itens := 0
	# O desenho fora do lugar: virado pra quem conversa com ele ou mais perto do tronco. A simulação não vê nada disto.
	var figura: Node3D
	var fora_do_lugar := false
	var giro_visual := 0.0
	var giro_alvo := 0.0
	var avanco := 0.0
	var avanco_alvo := 0.0
	var lado := 0.0
	var lado_alvo := 0.0
	# O lugar dele na roda da varanda do templo, ou dentro (rezas.gd).
	var roda := -1
	var conversa_com: Morador
	var golpe_antes := 0.0
	var desvio := Transform3D.IDENTITY

	func animar(nome: String, ritmo := 1.0) -> void:
		var andando := nome in ["Man_Walk", "Man_Run"]
		if carregando:
			nome = Gestos.COM_CARGA[jeito].get(nome, nome)
		player.speed_scale = ritmo
		if player.current_animation != nome and player.has_animation(nome):
			var devagar: bool = Gestos.GESTOS.get(nome, {}).has("baixo") or Gestos.GESTOS.get(player.current_animation, {}).has("baixo")
			Gestos.equipar(self, nome)
			# Desempenho (20 dez): a animação é um recurso compartilhado por todos os aldeões. Mudar
			# loop_mode avisa todos os AnimationPlayer (≈0,35 ms por chamada com 1.500); só muda se precisar.
			var animacao := player.get_animation(nome)
			var repeticao := Animation.LOOP_NONE if nome == "Man_Death" else Animation.LOOP_LINEAR
			if animacao.loop_mode != repeticao:
				animacao.loop_mode = repeticao
			player.play(nome, 0.4 if devagar else 0.14 if andando else 0.2)
			if andando:
				player.seek(fase_passo * player.current_animation_length)
			if carregando:
				Gestos.arrumar(self)

	func virar(frente: Vector2, dt: float) -> void:
		if not frente.is_zero_approx():
			direcao_final = atan2(frente.x, frente.y)
		if is_finite(direcao_final):
			corpo.rotation.y = rotate_toward(corpo.rotation.y, direcao_final, 8.0 * dt)
			if absf(angle_difference(corpo.rotation.y, direcao_final)) < 0.001:
				direcao_final = INF

	# O material nas costas, do corte ou da estrada.
	func leva() -> String:
		return tipo if carga > 0 else material

	func esperar() -> void:
		cambaleio = 0.0
		cortada = false
		if not frete.is_empty():
			suprimentos.interromper(self)
		entrega = null
		campo = null
		socorro = false
		if chamas:
			chamas.queue_free()
			chamas = null
		velocidade = 0.0
		direcao_final = INF
		# Item 23: o corpo deitado acompanha a encosta; ao retomar qualquer rotina, fica em pé.
		corpo.rotation.x = 0.0
		corpo.rotation.z = 0.0
		depois_de_sair = {}
		passeio.clear()
		girar_antes = false
		antecipa = 0.0
		ultimo_ponto = Vector2.INF
		estado = "espera"
		sem_tarefa = false
		corpo.show()
		brilho.emitting = false
		tempo = 0.2 if recem else randf_range(1, 5)
		caminho.clear()
		fonte = null
		obra = {}
		trecho = -1
		animar("Man_Idle")

var turno: RefCounted
var vila: Node3D
# T1: moradores e estoque são da cidade; a fé é do deus.
var moradores: Array[Morador]:
	get:
		return vila.cidade.moradores
	set(valor):
		vila.cidade.moradores = valor
var reservas: Dictionary[Node3D, int] = {}
var fe: float:
	get:
		return vila.deus.fe
	set(valor):
		vila.deus.fe = valor
var mapa := AStarGrid2D.new()
# A grade de emergência mantém as distâncias originais, mesmo depois de abrir uma rua.
var emergencia := AStarGrid2D.new()
# O custo da grama preserva a preferência de trajeto mesmo com o novo ritmo.
# O ladrilho leva a diferença de passo dos dois pisos (1,2 / 1,4). Abaixo de 1 a estimativa do A* passa do custo em até 17%:
# só pode errar entre caminhos quase iguais. Subir a terra, a praça e a grama no lugar dele mudava os empates na grama
# inteira, e as obras demoravam 1% a mais mesmo sem ladrilho nenhum.
const PESO_DO_PISO := {"praca": 1.0, "terra": 1.0, "ladrilho": 0.86}
const CUSTO_GRAMA := 1.6
# Grama colada num prédio torto, dentro da caixa dele e fora da parede. Fica aberta pra ninguém se prender, mas o
# aldeão só corta pelo quintal dos outros quando a rua dá uma volta grande.
const CUSTO_QUINTAL := 9.0
var quintais := {}
# Barranco (Jean, 28 dez: tinha aldeão escalando a parede ao lado do campo). Daqui pra cima, que é onde a grama vira rocha
# no desenho, ninguém sobe: dá a volta. Não fecha a célula: custa tanto que só passa por ali quem não tem outro caminho,
# então nada fica sem acesso e quem está num pedaço cercado ainda desce. Entre LADEIRA e BARRANCO passa, mas prefere o plano.
# Rua é sempre rua.
const BARRANCO := 40.0
const LADEIRA := 20.0
const CUSTO_BARRANCO := 100.0
const CUSTO_LADEIRA := 2.5
static var RAMPA_BARRANCO := tan(deg_to_rad(BARRANCO))
static var RAMPA_LADEIRA := tan(deg_to_rad(LADEIRA))
# Célula -> quanto custa andar nela, só das inclinadas.
var ladeiras := {}

func barranco(id: Vector2i) -> bool:
	return ladeiras.get(id, 0.0) >= CUSTO_BARRANCO and not celulas_rede.has(id)

# O custo do chão fora da rua.
func custo_do_chao(id: Vector2i) -> float:
	return maxf(ladeiras.get(id, CUSTO_GRAMA), CUSTO_QUINTAL if quintais.has(id) else CUSTO_GRAMA)

func medir_ladeira(id: Vector2i) -> void:
	var rampa: float = vila.relevo.rampa_em(id.x, id.y)
	if rampa <= RAMPA_LADEIRA:
		ladeiras.erase(id)
	elif rampa >= RAMPA_BARRANCO:
		ladeiras[id] = CUSTO_BARRANCO
	else:
		ladeiras[id] = CUSTO_GRAMA * lerpf(1.0, CUSTO_LADEIRA, inverse_lerp(LADEIRA, BARRANCO, rad_to_deg(atan(rampa))))

# Parede fina na diagonal da grade: entre duas células de barranco que só se tocam pela quina dava pra passar. A mais
# inclinada das outras duas fecha a quina.
func fechar_quinas(area: Rect2i) -> void:
	var novas := []
	for x in range(area.position.x, area.end.x):
		for z in range(area.position.y, area.end.y):
			var id := Vector2i(x, z)
			if ladeiras.get(id, 0.0) < CUSTO_BARRANCO:
				continue
			for d in [Vector2i(1, 1), Vector2i(-1, 1)]:
				if ladeiras.get(id + d, 0.0) < CUSTO_BARRANCO:
					continue
				var a := id + Vector2i(d.x, 0)
				var b := id + Vector2i(0, d.y)
				if ladeiras.get(a, 0.0) < CUSTO_BARRANCO and ladeiras.get(b, 0.0) < CUSTO_BARRANCO:
					novas.append(a if vila.relevo.rampa_em(a.x, a.y) > vila.relevo.rampa_em(b.x, b.y) else b)
	for id in novas:
		ladeiras[id] = CUSTO_BARRANCO

func pesar(id: Vector2i) -> void:
	if not mapa.is_in_boundsv(id):
		return
	emergencia.set_point_weight_scale(id, CUSTO_BARRANCO if ladeiras.get(id, 0.0) >= CUSTO_BARRANCO else 1.0)
	if not celulas_rede.has(id):
		mapa.set_point_weight_scale(id, custo_do_chao(id))

# Um prédio aplainou o chão em volta (chao.gd): as células dali são medidas de novo.
func chao_mudou(area: Rect2) -> void:
	if mapa.region.size == Vector2i.ZERO:
		return
	var onde := Rect2i(Rect2(area.position.floor(), area.size.ceil() + Vector2.ONE)).intersection(mapa.region)
	for x in range(onde.position.x, onde.end.x):
		for z in range(onde.position.y, onde.end.y):
			medir_ladeira(Vector2i(x, z))
	fechar_quinas(onde.grow(1))
	for x in range(onde.position.x - 1, onde.end.x + 1):
		for z in range(onde.position.y - 1, onde.end.y + 1):
			pesar(Vector2i(x, z))

# Quanto se anda mais depressa em cada chão (construcao.piso_em).
const RITMO_DO_PISO := {"": 1.0, "praca": 1.25, "terra": 1.2, "ladrilho": 1.4}
# Rotas por atividade (Jean 20 dez): todo aldeão no campo precisa de motivo para estar lá.
# A grade `rede` só tem abertas as células de rua pronta, praça e caminho da porta (o resto é sólido).
# Passear anda só nela. Voltar, trabalhar e rezar vão pela rua até perto do destino, se o desvio
# não for grande. Coletar vai direto (pode sair da rua). Fugir usa a grade de emergência.
# O custo da grama no `mapa` continua o mesmo para todos.
var rede := AStarGrid2D.new()
var celulas_rede := {}
# Vias (ruas e caminhos da porta) que cobrem cada célula da rede, para conferir a faixa de verdade.
var vias_da_celula := {}
var celulas_praca: Array[Vector2i] = []
# Células ligadas à praça. Recalculadas só quando a rede muda.
var conectados := {}
var rede_suja := true
# A rede abre pelo menos esta distância do eixo: com 1 m de grade, a faixa fica ligada até nas diagonais e curvas.
const RAIO_MINIMO_REDE := 0.75
const VAI_DIRETO := ["buscar"]
const ALCANCE_DA_REDE := 12
const DESVIO_ACEITO := 1.4
const DESVIO_FOLGA := 6.0
var temporarios: Array[Vector2i] = []
# U2: o que é da cidade fica no alto à esquerda; o que é do deus, no alto ao centro.
var painel := Label.new()
# 3B: com o mouse em cima do painel da cidade, adultos, crianças e vagas livres logo abaixo dele.
var detalhe := Label.new()
# Aviso logo abaixo do painel da cidade: campo parado ou crescimento. O de comida saiu da tela (Jean, 25 dez).
var aviso := Label.new()
# 4B: recado curto da vila (alguém cresceu), no mesmo canto. Dá lugar ao detalhe da cidade.
var recado := Label.new()
var porte := ""
var deus := PanelContainer.new()
var fe_texto := Label.new()
# A fé e, ao lado, a Essência, que abre o Livro da Criação (ui/livro.gd).
var linha_do_deus := HBoxContainer.new()
# O número do alinhamento, no fim da barra.
var linha_do_alinhamento: HBoxContainer
var alinhamento_texto := Label.new()
var barra_alinhamento := ProgressBar.new()

func _init(cena: Node3D) -> void:
	vila = cena
	turno = preload("res://turno.gd").new(cena)
	var lista: Array[Morador] = []
	vila.cidade.moradores = lista
	HUD.legenda(painel, "CaixaHUDOuro")
	painel.name = "Cidade"
	painel.grow_horizontal = Control.GROW_DIRECTION_END
	painel.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	painel.position = Vector2(18, 16)
	vila.add_child(painel)
	HUD.legenda(detalhe, "CaixaHUDOuro")
	detalhe.grow_horizontal = Control.GROW_DIRECTION_END
	detalhe.name = "DetalheCidade"
	detalhe.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	detalhe.hide()
	vila.add_child(detalhe)
	HUD.legenda(aviso, "CaixaRecusa")
	aviso.name = "AvisoDaVila"
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	aviso.grow_horizontal = Control.GROW_DIRECTION_END
	aviso.hide()
	# 4D: clicar no aviso de campo parado leva a câmera ao campo com problema ou à praça.
	aviso.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	aviso.gui_input.connect(func(evento: InputEvent):
		if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
			aviso.accept_event()
			vila.levar_camera(vila.celeiros.lugar_do_problema()))
	vila.add_child(aviso)
	HUD.legenda(recado, "CaixaHUDOuro")
	recado.name = "RecadoDaVila"
	recado.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	recado.grow_horizontal = Control.GROW_DIRECTION_END
	recado.hide()
	vila.add_child(recado)
	montar_deus()
	var casas: Array = vila.construcao.casas_em_ordem()
	for objeto: Node3D in vila.caixas:
		if objeto.scene_file_path != vila.ALDEAO.resource_path:
			reservas[objeto] = 20 if objeto.scene_file_path.ends_with("/pedra.glb") else vila.mata.adulta(objeto)
			continue
		registrar(objeto, vila.construcao.ponto_de_uso(casas[moradores.size()], "entrada") if moradores.size() < casas.size() else null)

# Um adulto novo na casa (começo da partida e testes). Quem nasce na vila é criança: familias.nascer.
func nascer(casa: Node3D) -> Morador:
	var entrada := vila.construcao.ponto_de_uso(casa, "entrada") as Node3D
	var ponto = vila.relevo.pisar_em(entrada.global_position)
	return registrar(vila.criar_aldeao(ponto if ponto != null else entrada.global_position), entrada)

# A grade desvia do retângulo que envolve a casa. Em casas giradas a
# porta fica dentro desse retângulo. Só o morador faz o trecho final.
func frente_da_casa(m: Morador) -> Vector3:
	if m.pouso == null:
		return lugar_na_praca(m)
	var porta := m.pouso.global_position
	var centro: Vector3 = m.pouso.get_parent().global_position
	var frente := (porta - centro).slide(Vector3.UP).normalized()
	# R3: se a frente estiver tomada, tentar na diagonal e de lado antes de desistir na própria porta.
	for angulo in [0.0, PI / 4, -PI / 4, PI / 2, -PI / 2]:
		var direcao := frente.rotated(Vector3.UP, angulo)
		for distancia in [1.7, 1.2, 0.7]:
			var ponto := porta + direcao * float(distancia)
			if vila.fixos.any(func(lote): return vila.construcao.no_lote(lote, plano(ponto))):
				continue
			var solo = vila.solo_em(ponto)
			if solo != null:
				return solo
	return porta

# Vai pra cama: de noite, a que escolher agora. Falso: sem caminho.
func voltar(m: Morador) -> bool:
	vila.camas.escolher(m)
	if ir(m, frente_da_casa(m), "voltar"):
		return true
	return m.cama != null and vila.camas.outra_rota(m)

func atravessar_porta(m: Morador, entrando: bool) -> void:
	m.estado = "entrar" if entrando else "sair"
	m.alvo = m.pouso.global_position if entrando else frente_da_casa(m)
	m.caminho = PackedVector2Array([plano(m.alvo)])
	m.ultimo_ponto = plano(m.corpo.position)
	m.corpo.show()
	m.animar("Man_Walk")

# Linha reta até a frente da porta sem encostar na caixa girada de nenhum outro prédio.
func passa_entre_casas(m: Morador, q: Vector2) -> bool:
	var frente := plano(frente_da_casa(m))
	var tamanho := q.distance_to(frente)
	if tamanho > 10.0:
		return false
	var caminho := Rect2(q, Vector2.ZERO).expand(frente).grow(0.2)
	for lote: Rect2 in vila.fixos:
		if not lote.intersects(caminho):
			continue
		for i in ceili(tamanho / 0.2) + 1:
			var p := q.move_toward(frente, i * 0.2)
			if vila.bate_no_lote(lote, Rect2(p - Vector2.ONE * 0.15, Vector2.ONE * 0.3), true):
				return false
	return true

# R3: sai pela porta e só então segue para o destino escolhido com ele dentro de casa.
func sair_para(m: Morador, caminho: PackedVector2Array, local: Vector3, estado: String) -> void:
	m.sem_tarefa = false
	atravessar_porta(m, false)
	m.depois_de_sair = {caminho=caminho, alvo=local, estado=estado}

# R4 · Tempo livre. De dia, o aldeão sem tarefa passa a maior parte do tempo andando pela cidade
# (ruas, praça e perto do templo), com pausas, e a casa é um descanso curto (Jean 19 dez). As rotas
# são decididas só quando ele acorda ou termina uma pausa. Uma tarefa ou obra o chama no meio do passeio.
# Quando houver dia e noite, basta ligar `noite`: ninguém começa passeio e quem passeia volta para casa.
# Item 32a (Jean 21 dez): o passeio também vai longe, pra qualquer canto da vila e dos arredores,
# contanto que prefira ruas e calçadas no caminho. Parte dos passeios usa a rede inteira ligada à
# praça (até PASSEIO_LONGE) e parte inclui um ponto na grama dos arredores, fora de água, lotes e ruas.
const PASSEIO_RAIO := 25.0
const PASSEIO_LONGE := 90.0
const CHANCE_LONGE := 0.45
const CHANCE_ARREDORES := 0.35
# Arredores: da metade do raio da vila até ARREDORES_ALEM além dela, nunca mais que ARREDORES_MAXIMO do centro.
const ARREDORES_ALEM := 25.0
const ARREDORES_MAXIMO := 75.0
# Até onde procura a rua mais perto de um ponto fora dela, e o desvio aceito para ir pela rua.
const ALCANCE_PASSEIO := 30
const DESVIO_PASSEIO := 1.6
const FOLGA_PASSEIO := 10.0
const CHANCE_PASSEIO := 0.8
const PONTOS_POR_PASSEIO := Vector2i(3, 5)
const PAUSA_NO_PASSEIO := Vector2(2, 5)
const DESCANSO_EM_CASA := Vector2(4, 8)
var noite := false

# Válvula de segurança (Jean 19 dez): se o jogo pesar, menos ociosos passeiam ao mesmo tempo.
# Com mais de MINIMO_PARA_ESPACAR moradores e quadro acima de VALVULA_ALTO_MS por VALVULA_SEGUNDOS seguidos: o limite cai a VALVULA_QUEDA de quem
# passeia, nunca abaixo de VALVULA_MINIMO, e os que sobram voltam para casa, primeiro os mais longe da
# câmera. Abaixo de VALVULA_BOM_MS, o limite sobe VALVULA_SUBIDA a cada VALVULA_SEGUNDOS_SUBIDA.
# Só mexe em quem está passeando: tarefa, obra, entrega e reza nunca são interrompidas.
const SEM_LIMITE := 1000000
const VALVULA_ALTO_MS := 33.0
const VALVULA_BOM_MS := 25.0
const VALVULA_SEGUNDOS := 3.0
const VALVULA_MINIMO := 10
const VALVULA_QUEDA := 0.75
const VALVULA_SUBIDA := 1.1
const VALVULA_SEGUNDOS_SUBIDA := 5.0
var limite_passeio := SEM_LIMITE
var passeando := 0
var valvula_alto := 0.0
var valvula_subida := 0.0
var valvula_relogio := 0.0
# Só os testes forçam o tempo de quadro.
var quadro_forcado := -1.0

func tempo_de_quadro_ms() -> float:
	return quadro_forcado if quadro_forcado >= 0 else 1000.0 / maxf(1.0, Engine.get_frames_per_second())

# Passeando, ou saindo de casa para passear (conta para a válvula desde a porta).
func em_passeio(m: Morador) -> bool:
	return m.estado in ["passear", "passeio_pausa"] or (m.estado == "sair" and m.depois_de_sair.get("estado", "") == "passear")

func tempo_livre_permitido() -> bool:
	return not noite and passeando < limite_passeio

func atualizar_valvula(dt: float) -> void:
	valvula_relogio += dt
	if valvula_relogio < 1.0:
		return
	var segundos := valvula_relogio
	valvula_relogio = 0.0
	if noite:
		mandar_para_casa(passeando)
		return
	# Cidade pequena: os passeios não pesam; a válvula só age acima de MINIMO_PARA_ESPACAR moradores.
	if moradores.size() <= MINIMO_PARA_ESPACAR:
		limite_passeio = SEM_LIMITE
		valvula_alto = 0.0
		return
	var ms := tempo_de_quadro_ms()
	# Com FPS travado nas opções (ex.: 30 = 33,3 ms), o quadro nunca fica abaixo do piso; mede a folga em cima dele.
	var piso := 1000.0 / Engine.max_fps if Engine.max_fps > 0 else 0.0
	var alto := maxf(VALVULA_ALTO_MS, piso * 1.15)
	var bom := maxf(VALVULA_BOM_MS, piso * 1.08)
	valvula_alto = valvula_alto + segundos if ms > alto else 0.0
	valvula_subida = valvula_subida + segundos if ms < bom and limite_passeio < SEM_LIMITE else 0.0
	if valvula_alto >= VALVULA_SEGUNDOS:
		valvula_alto = 0.0
		limite_passeio = maxi(VALVULA_MINIMO, floori(mini(limite_passeio, passeando) * VALVULA_QUEDA))
		mandar_para_casa(passeando - limite_passeio)
	elif valvula_subida >= VALVULA_SEGUNDOS_SUBIDA:
		valvula_subida = 0.0
		limite_passeio = ceili(limite_passeio * VALVULA_SUBIDA) + 1
		if limite_passeio > moradores.size():
			limite_passeio = SEM_LIMITE

func mandar_para_casa(quantos: int) -> void:
	if quantos <= 0:
		return
	var olho: Vector3 = vila.camera.position
	var lista := moradores.filter(em_passeio)
	lista.sort_custom(func(a, b): return a.corpo.position.distance_squared_to(olho) > b.corpo.position.distance_squared_to(olho))
	for m in lista.slice(0, quantos):
		m.passeio.clear()
		if m.estado == "sair":
			# Ainda está entre a porta e a rua. Volta pelo mesmo vão.
			m.depois_de_sair = {}
			atravessar_porta(m,true)
		elif not voltar(m):
			m.esperar()
		m.sem_tarefa = true
		passeando -= 1

# Uma escolha por via (a mesma via aparece em vários setores), sorteadas e conferidas só até `limite`
# pontos: na vila grande, o custo não cresce com o número de ruas. Praça e templo entram como as outras;
# no passeio longe, cada um tem também uma chance fixa de vir entre os primeiros, para não sumirem.
func pontos_de_passeio(origem: Vector2, raio := PASSEIO_RAIO, limite := 8) -> Array[Vector2]:
	var c = vila.construcao
	var lista: Array[Vector2] = []
	atualizar_rede()
	var setor := Vector2i((origem / c.SETOR_VIA).floor())
	var alcance := ceili(raio / c.SETOR_VIA)
	var unicas := {}
	for dx in range(-alcance, alcance + 1):
		for dz in range(-alcance, alcance + 1):
			for r in c.setores_vias.get(setor + Vector2i(dx, dz), []):
				if r.pronta:
					unicas[r] = true
	var candidatos: Array = unicas.keys()
	candidatos.append("praca")
	candidatos.append("arvore")
	if vila.templo:
		candidatos.append("templo")
	candidatos.shuffle()
	if raio > PASSEIO_RAIO:
		for especial in ["praca", "arvore", "templo"]:
			if especial in candidatos and randf() < 0.4:
				candidatos.erase(especial)
				candidatos.push_front(especial)
	for candidato in candidatos:
		if lista.size() >= limite:
			break
		var q = ponto_de_passeio(candidato, origem, raio)
		if q != null:
			lista.append(q)
	return lista

func ponto_de_passeio(candidato: Variant, origem: Vector2, raio: float) -> Variant:
	var c = vila.construcao
	if candidato is String and candidato == "praca":
		var praca: Vector2 = c.praca.sorteio(1.0)
		# Ponto da praça dentro do templo ou de outra construção não serve de destino.
		if praca.distance_to(origem) <= raio and ligado_a_praca(praca) and not vila.fixos.any(func(f: Rect2): return f.grow(1.0).has_point(praca) and vila.tampa(f, 1.0, praca)):
			return praca
		return null
	if candidato is String:
		# Perto da árvore ou do templo, só o ponto da rede mais próximo (nada de grama em volta).
		var marco: Node3D = vila.templo if candidato == "templo" else vila.desejos.no
		if marco == vila.desejos.no and not vila.desejos.colocada:
			return null
		var ali := perto(plano(marco.position), 0.0, rede, 8)
		# Dá a volta na praça inteira: sem isso a vila toda parava na mesma célula.
		if marco == vila.desejos.no:
			ali = perto(plano(marco.position) + Vector2.from_angle(randf() * TAU) * randf_range(5.0, 7.5), 0.0, rede, 3)
		if rede.is_in_boundsv(ali) and conectados.has(ali) and Vector2(ali).distance_to(origem) <= raio:
			return Vector2(ali)
		return null
	# Ponto sorteado numa via: perto de origem, ligado à praça (estrada isolada nunca vira destino)
	# e fora de prédios (o poço no cruzamento, por exemplo). Duas tentativas por via.
	for tentativa in 2:
		var q: Vector2 = candidato.a.lerp(candidato.b, randf())
		if q.distance_to(origem) <= raio and ligado_a_praca(q) and not vila.fixos.any(func(f: Rect2): return f.grow(1.0).has_point(q)):
			return q
	return null

# Raio da vila: até a ponta de rua pronta ou o prédio mais longe do centro da praça.
func raio_da_vila() -> float:
	var c = vila.construcao
	var raio := 20.0
	for via in c.vias:
		if via.pronta:
			raio = maxf(raio, maxf(c.praca.centro.distance_to(via.a), c.praca.centro.distance_to(via.b)))
	for i in vila.fixos.size():
		if i != vila.indice_tutu:
			raio = maxf(raio, c.praca.centro.distance_to(vila.fixos[i].get_center()))
	return raio

# Um ponto na grama dos arredores: chão firme longe da água, fora de lotes, ruas, obras, árvores e pedras.
func ponto_nos_arredores(origem: Vector2) -> Variant:
	var c = vila.construcao
	var vila_raio := raio_da_vila()
	var fora := minf(vila_raio + ARREDORES_ALEM, ARREDORES_MAXIMO)
	var dentro := minf(vila_raio * 0.5, fora - 5.0)
	atualizar_rede()
	if relogio - sem_rota_desde > 120.0:
		sem_rota.clear()
		sem_rota_desde = relogio
	for tentativa in 12:
		# Raio pela raiz: pontos espalhados por igual na área, não amontoados perto do centro.
		var distancia := sqrt(randf_range(dentro * dentro, fora * fora))
		var q: Vector2 = c.praca.centro + Vector2.RIGHT.rotated(randf() * TAU) * distancia
		if q.distance_to(origem) <= PASSEIO_LONGE and not sem_rota.has(Vector2i((q / 4.0).floor())) and livre_para_passeio(q):
			return q
	return null

# Pedaços de grama (4 m) onde a rota falhou (bolsão fechado por lotes, outra ilha). Não volta a
# sortear ali por 2 minutos: uma rota impossível custa caro, porque a busca varre toda a área aberta.
var sem_rota := {}
var sem_rota_desde := 0.0

func anotar_sem_rota(q: Vector2) -> void:
	if not vila.construcao.ligado(q):
		sem_rota[Vector2i((q / 4.0).floor())] = true

func livre_para_passeio(q: Vector2) -> bool:
	var celula := Vector2i(q.round())
	# Três metros de folga das células bloqueadas: água, borda da ilha, lotes e o Tutu.
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var p := celula + Vector2i(dx, dz)
			if not mapa.is_in_boundsv(p) or mapa.is_point_solid(p):
				return false
	if barranco(celula) or vila.construcao.ligado(q, true) or vila.fixos.any(func(f: Rect2): return f.grow(2.0).has_point(q)):
		return false
	# Colado na rua vira ponto da rua (a rota para nela): o ponto de grama fica a mais de 4 m da rede.
	if conectados.has(perto(q, 0.0, rede, 5)):
		return false
	if not parada_livre(q):
		return false
	var solo = vila.solo_em(Vector3(q.x, 0, q.y))
	return solo != null and solo.y >= 1.0

# Revisão do GPT (22 dez): a rota termina na célula da grade (o ponto arredondado), não no ponto sorteado.
# A parada vale se o ponto e a célula onde ele para ficam a 1,8 m de árvores e pedras e fora de lotes.
# Conferido no sorteio, antes de cada trecho e de novo na chegada (a pedra pode ter caído ali no meio).
const FOLGA_PARADA := 1.8
func parada_livre(q: Vector2) -> bool:
	var celula := perto(q)
	var onde: Array[Vector2] = [q]
	if mapa.is_in_boundsv(celula):
		onde.append(Vector2(celula))
	var folga2 := FOLGA_PARADA * FOLGA_PARADA
	for n in reservas:
		if not is_instance_valid(n):
			continue
		var fonte := Vector2(n.position.x, n.position.z)
		for p in onde:
			if fonte.distance_squared_to(p) < folga2:
				return false
	for p in onde:
		for f in vila.fixos:
			if f.has_point(p) and vila.tampa(f, 0.0, p):
				return false
	return true

func iniciar_passeio(m: Morador) -> bool:
	var em_casa := m.estado == "em_casa"
	var inicio := frente_da_casa(m) if em_casa else m.corpo.position
	if not tempo_livre_permitido():
		return false
	# Perto (ruas até 25 m), longe (a rede inteira) e, às vezes, um ponto na grama dos arredores.
	var pontos := pontos_de_passeio(plano(inicio), PASSEIO_LONGE if not m.crianca and randf() < CHANCE_LONGE else PASSEIO_RAIO)
	var quantos := randi_range(PONTOS_POR_PASSEIO.x, PONTOS_POR_PASSEIO.y)
	if not m.crianca and randf() < CHANCE_ARREDORES:
		var fora = ponto_nos_arredores(plano(inicio))
		# Nunca por último quando há ponto de rua depois: a volta para casa começa na rua, não na grama.
		if fora != null:
			pontos.insert(randi_range(0, maxi(0, mini(pontos.size(), quantos - 1) - 1)), fora)
	# De vez em quando, o passeio passa no recanto do Tutu.
	var visita = vila.recanto.visita(plano(inicio))
	if visita != null:
		pontos.insert(randi_range(0, mini(1, pontos.size())), visita)
	var destinos: Array[Vector3] = []
	for q in pontos.slice(0, quantos):
		var solo = vila.solo_em(Vector3(q.x, 0, q.y))
		if solo != null and parada_livre(q):
			destinos.append(solo)
	if destinos.is_empty():
		return false
	# Se o primeiro destino não tem rota, tenta o seguinte antes de desistir do passeio.
	var primeiro: Vector3 = destinos.pop_front()
	var rota := calcular_rota(inicio, primeiro, "passear", 0.0)
	if rota.is_empty() and not destinos.is_empty():
		anotar_sem_rota(plano(primeiro))
		primeiro = destinos.pop_front()
		rota = calcular_rota(inicio, primeiro, "passear", 0.0)
	if rota.is_empty():
		anotar_sem_rota(plano(primeiro))
		return false
	if em_casa:
		sair_para(m, rota, primeiro, "passear")
	else:
		iniciar_rota(m, rota, primeiro, "passear")
	m.sem_tarefa = true
	m.passeio = destinos
	passeando += 1
	return true

func continuar_passeio(m: Morador) -> void:
	if noite:
		m.passeio.clear()
	while not m.passeio.is_empty():
		var proximo: Vector3 = m.passeio.pop_front()
		if not parada_livre(plano(proximo)):
			continue
		if ir(m, proximo, "passear"):
			return
		anotar_sem_rota(plano(proximo))
	var ocioso := m.sem_tarefa
	if not voltar(m):
		m.esperar()
		m.casa_falhou_em = relogio
	m.sem_tarefa = ocioso

# 4B: casa nova não faz aparecer gente. Vai pra ela quem está sem casa; depois, quem quer sair da casa dos pais ou
# de uma casa cheia de adultos (familias.mudar_alguem). Se não, fica vazia.
func ocupar_casa(_casa: Node3D) -> void:
	realojar()
	if not noite:
		vila.familias.mudar_alguem()

# R13 · Moradia. Cada aldeão tem uma casa fixa (m.casa é a entrada dela) e cada casa abriga até
# `vagas` moradores (5). De dia só os moradores entram; de noite, também quem escolheu a cama dali (camas.gd).
# Quem fica sem vaga (casa perdida) fica sem casa: descansa sentado na praça, aparece
# no painel e ganha casa sozinho quando surgir vaga, a mais perto de onde estiver.
# Os refugiados do planejamento chegam por este mesmo caminho.
const REALOJAR_A_CADA := 3.0
var proximo_realojamento := 0.0
var sem_teto := 0
var lugares_na_praca := {}

func vagas_de(predio: Node3D) -> int:
	return vila.construcao.vagas_de(predio)

# Quantas camas estão tomadas em cada casa, com a guardada pro bebê de quem está grávida.
func ocupacoes() -> Dictionary:
	var contagem := {}
	for m in moradores:
		if m.casa:
			var predio := m.casa.get_parent()
			contagem[predio] = contagem.get(predio, 0) + 1 + int(m.gravida_ate >= 0.0)
	return contagem

func ocupacao(predio: Node3D) -> int:
	return moradores.filter(func(m): return m.casa and m.casa.get_parent() == predio).size()

func moradores_da_casa(predio: Node3D) -> Array[Morador]:
	return moradores.filter(func(m): return m.casa and m.casa.get_parent() == predio)

func sem_casa() -> Array[Morador]:
	return moradores.filter(func(m): return m.casa == null)

# Casa com vaga: a mais perto de `perto`, ou uma qualquer (nascimento) se não houver ponto.
func casa_com_vaga(perto := Vector3.INF, contagem: Dictionary = ocupacoes(), camas := 1) -> Node3D:
	var livres: Array[Node3D] = []
	for predio in vila.construcao.casas_em_ordem():
		if contagem.get(predio, 0) + camas <= vagas_de(predio):
			livres.append(predio)
	if livres.is_empty():
		return null
	if not perto.is_finite():
		return livres.pick_random()
	var melhor: Node3D
	var menor := INF
	for predio in livres:
		var d := plano(predio.global_position).distance_squared_to(plano(perto))
		if d < menor:
			menor = d
			melhor = predio
	return melhor

# Nasceu alguém neste passo: a partida atualiza os textos na hora. Quem decide quem nasce é familias.gd (4C).
var nasceu_alguem := false

func dar_casa(m: Morador, predio: Node3D) -> void:
	m.casa = vila.construcao.ponto_de_uso(predio, "entrada")
	m.filho = false
	lugares_na_praca.erase(m)
	# Sentado na praça ou ainda a caminho dela: segue já para a casa nova.
	if m.estado in ["praca", "voltar"] and m.cama == null:
		var ocioso := m.sem_tarefa
		if not voltar(m):
			m.esperar()
		m.sem_tarefa = ocioso

# Os adultos primeiro; a criança vai para onde houver um (4B).
func realojar() -> void:
	var contagem := ocupacoes()
	var fila := sem_casa()
	for m in fila:
		if m.crianca:
			continue
		# Grávida precisa de duas camas, se houver.
		var camas := 1 + int(m.gravida_ate >= 0.0)
		var predio := casa_com_vaga(m.corpo.position, contagem, camas)
		if predio == null and camas > 1:
			predio = casa_com_vaga(m.corpo.position, contagem)
		if predio == null:
			return
		contagem[predio] = contagem.get(predio, 0) + camas
		dar_casa(m, predio)
	# Sem vaga nenhuma, não procura criança por criança: com muitas sem casa, isso pesava a cada 3 s.
	var lares: Dictionary = vila.familias.censo()
	var ha_vaga := func(): return lares.keys().any(func(predio): return vila.familias.cabe(predio, lares[predio]))
	if not ha_vaga.call():
		return
	for m in fila:
		if m.crianca:
			var predio: Node3D = vila.familias.vaga_de_crianca(m.corpo.position, lares, m)
			if predio != null and vila.familias.abrir_com_adulto(predio, lares):
				dar_casa(m, predio)
				lares = vila.familias.censo()
				if not ha_vaga.call():
					return

# Casa perdida (destruída ou removida): quem morava lá fica sem casa. Quem estava dentro sai pela porta.
func perder_casa(predio: Node3D) -> void:
	for m in moradores_da_casa(predio):
		tirar_de_casa(m)
	vila.camas.despejar(predio)

func tirar_de_casa(m: Morador) -> void:
	# Dormindo fora: a casa muda e o sono continua.
	if m.pouso != m.casa:
		m.casa = null
		return
	var porta := frente_da_casa(m)
	m.casa = null
	m.cama = null
	if m.estado in ["em_casa", "entrar"]:
		m.corpo.position = porta
		m.corpo.show()
		m.esperar()
		m.animar("Man_Idle")

# Assentos dos sem-teto na praça, os de fora primeiro, a 1,6 m um do outro (praca.assentos).
var assentos: Array[Vector2] = []
const PASSO_ASSENTO := 1.6
func assentos_da_praca() -> Array[Vector2]:
	if assentos.is_empty():
		assentos = vila.cidade.praca.assentos(PASSO_ASSENTO)
	return assentos

# Folga de um assento até as construções.
const FOLGA_DO_ASSENTO := 1.2 * Escala.ALDEAO

# Lugar fixo de cada sem-teto na praça, em fileiras longe do poço e das construções.
func lugar_na_praca(m: Morador) -> Vector3:
	var c = vila.construcao
	if m in lugares_na_praca:
		# Lugar em volta da praça é grama: se depois virou lote ou rua, escolhe outro.
		var guardado: Vector2 = plano(lugares_na_praca[m])
		if c.na_praca(guardado) or lugar_em_volta_livre(guardado, FOLGA_DO_ASSENTO):
			return lugares_na_praca[m]
		lugares_na_praca.erase(m)
	var usados: Array[Vector2] = []
	for outro in lugares_na_praca.keys():
		if outro in moradores and outro.pouso == null:
			usados.append(plano(lugares_na_praca[outro]))
		else:
			lugares_na_praca.erase(outro)
	var folga := FOLGA_DO_ASSENTO
	for uv in assentos_da_praca():
		var q: Vector2 = c.cidade(uv.x, uv.y)
		if vila.fixos.any(func(f: Rect2): return f.grow(folga).has_point(q) and vila.tampa(f, folga, q)):
			continue
		if usados.any(func(u: Vector2): return u.distance_to(q) < 1.5):
			continue
		var solo = vila.solo_em(Vector3(q.x, 0, q.y))
		if solo != null:
			lugares_na_praca[m] = solo
			return solo
	# Revisão do GPT (22 dez): acabaram os assentos . Os de fora sentam na grama em volta
	# da praça, em anéis cada vez mais largos, em vez de todos no mesmo ponto do centro.
	var fora = lugar_em_volta_da_praca(usados, folga)
	if fora != null:
		lugares_na_praca[m] = fora
		return fora
	var centro = vila.solo_em(Vector3(c.praca.centro.x, 0, c.praca.centro.y))
	return centro if centro != null else m.corpo.position

const ANEIS_EM_VOLTA := 12
func lugar_em_volta_da_praca(usados: Array[Vector2], folga: float) -> Variant:
	var fontes: Array = reservas.keys().filter(func(n): return is_instance_valid(n)).map(func(n: Node3D): return plano(n.position))
	for anel in ANEIS_EM_VOLTA:
		for q: Vector2 in vila.cidade.praca.volta(1.0 + anel * PASSO_ASSENTO, PASSO_ASSENTO):
			if not lugar_em_volta_livre(q, folga):
				continue
			if usados.any(func(u: Vector2): return u.distance_to(q) < 1.5) or fontes.any(func(f: Vector2): return f.distance_to(q) < 1.5):
				continue
			var solo = vila.solo_em(Vector3(q.x, 0, q.y))
			if solo != null and solo.y >= 0.8:
				return solo
	return null

func lugar_em_volta_livre(q: Vector2, folga: float) -> bool:
	var celula := Vector2i(q.round())
	# Antes de a grade existir (montagem da partida) vale só o resto.
	if mapa.region.has_area() and (not mapa.is_in_boundsv(celula) or mapa.is_point_solid(celula)):
		return false
	return not vila.construcao.ligado(q, true) and not vila.fixos.any(func(f: Rect2): return f.grow(folga).has_point(q))

func descansar_na_praca(m: Morador) -> void:
	var ocioso := m.sem_tarefa
	m.esperar()
	m.sem_tarefa = ocioso
	m.estado = "praca"
	m.sem_cama = m.casa != null
	m.tempo = randf_range(DESCANSO_EM_CASA.x, DESCANSO_EM_CASA.y) if ocioso else 0.5
	var centro: Vector2 = vila.cidade.praca.centro - plano(m.corpo.position)
	if not centro.is_zero_approx():
		m.direcao_final = atan2(centro.x, centro.y)
	m.animar("Man_Sitting")

func texto_ocupacao(predio: Node3D) -> String:
	var gente := moradores_da_casa(predio)
	var criancas := gente.filter(func(m): return m.crianca).size()
	var texto: String = tr("CASA_OCUPACAO") % [vila.construcao.nome_do_predio(predio), gente.size(), vagas_de(predio)]
	if not gente.is_empty() and vila.lareira.fria(predio):
		texto += tr("CASA_SEM_LENHA")
	if vila.tutu.coco.tira(predio) > 0.0:
		texto += tr("CASA_COCO_NA_PORTA")
	if criancas > 0:
		texto += tr("CASA_UMA_CRIANCA") if criancas == 1 else tr("CASA_CRIANCAS") % criancas
	# 4C: onde há um casal com reprodutor e o bebê que vem.
	for m in gente:
		if m.gravida_ate >= 0.0:
			return texto + tr("CASA_BEBE") % vila.familias.minutos_ate_nascer(m)
	if gente.any(func(m): return vila.familias.juntos(m) and vila.familias.com_reprodutor(m)):
		texto += tr("CASA_CASAL")
	return texto

func registrar(objeto: Node3D, entrada: Node3D, tipo := "") -> Morador:
	var m := Morador.new()
	m.suprimentos = vila.suprimentos
	m.sono = vila.sono
	m.sono_em = vila.ciclo.simulado
	m.corpo = objeto
	m.cores = objeto.get_meta("cores", 0)
	m.estilo = objeto.get_meta("estilo", 0)
	m.player = objeto.get_node("AnimationPlayer")
	# Distribui as fases sem alterar a sequência aleatória da simulação.
	m.fase_passo = fposmod(moradores.size() * 0.618034, 1.0)
	m.postura.preparar(objeto, m.fase_passo)
	m.brilho = CPUParticles3D.new()
	m.brilho.emitting = false
	m.brilho.position = Vector3.UP * 6
	m.brilho.amount = 5
	m.brilho.lifetime = 1.8
	m.brilho.direction = Vector3.UP
	m.brilho.gravity = Vector3.ZERO
	m.brilho.initial_velocity_min = 1.5
	m.brilho.initial_velocity_max = 2
	m.brilho.mesh = luz_da_reza()
	m.brilho.scale_amount_min = 0.09
	m.brilho.scale_amount_max = 0.16
	m.corpo.add_child(m.brilho)
	m.casa = entrada
	m.tipo = tipo if not tipo.is_empty() else "madeira"
	m.tempo = (moradores.size() % 3) * 0.5 + 0.3
	m.figura = objeto.get_node("RootNode")
	m.pacote.hide()
	m.corpo.add_child(m.pacote)
	# 4B: adulto, homem e mulher alternados; quem sabe melhor (partida nova, save, bebê) define de novo.
	vila.familias.numerar(m)
	vila.familias.definir(m, moradores.size() % 2 == 1, vila.familias.anos_de_adulto(moradores.size()))
	moradores.append(m)
	vila.cidade.pico_populacao = maxi(vila.cidade.pico_populacao, moradores.size())
	return m

# A luz da reza, dividida por todos os aldeões.
static var malhas_leves := {}

static func luz_da_reza() -> SphereMesh:
	if not malhas_leves.has("luz"):
		var luz := SphereMesh.new()
		luz.radial_segments = 8
		luz.rings = 4
		luz.material = preload("res://particulas.gd").tinta_efeito("ffe39a")
		malhas_leves.luz = luz
	return malhas_leves.luz

func preparar_mapa() -> void:
	mapa.region = Rect2i(-150, -150, 301, 301)
	mapa.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	mapa.update()
	emergencia.region = mapa.region
	emergencia.diagonal_mode = mapa.diagonal_mode
	emergencia.update()
	rede.region = mapa.region
	rede.diagonal_mode = mapa.diagonal_mode
	rede.update()
	rede.fill_solid_region(rede.region, true)
	celulas_rede.clear()
	vias_da_celula.clear()
	rede_suja = true
	# Custo de cada célula para escolher o trajeto.
	# Pesos >= 1 preservam a estimativa de distância do A*.
	mapa.fill_weight_scale_region(mapa.region, CUSTO_GRAMA)
	quintais.clear()
	ladeiras.clear()
	for x in range(-150, 151):
		for z in range(-150, 151):
			var id := Vector2i(x, z)
			medir_ladeira(id)
	fechar_quinas(mapa.region)
	for id in ladeiras:
		pesar(id)
	var c = vila.construcao
	celulas_praca = c.praca.celulas()
	for ponto in celulas_praca:
		mapa.set_point_weight_scale(ponto, PESO_DO_PISO.praca)
		abrir_rede(ponto)
	for via in c.vias:
		if via.pronta:
			marcar_via(via)
	var gato: AStarGrid2D = vila.tutu.mapa
	gato.region = mapa.region
	gato.diagonal_mode = mapa.diagonal_mode
	gato.update()
	for x in range(-150, 151):
		for z in range(-150, 151):
			if vila.relevo.altura_em(x, z) < 0.8:
				mapa.set_point_solid(Vector2i(x,z))
				emergencia.set_point_solid(Vector2i(x,z))
				rede.set_point_solid(Vector2i(x,z))
				gato.set_point_solid(Vector2i(x,z))
	for i in vila.fixos.size():
		if i != vila.indice_tutu:
			marcar(vila.fixos[i])
	mover_tutu(vila.fixos[vila.indice_tutu])
	# R17: caminhos da porta já feitos entram na grade; os que faltam são feitos agora (precisa do chão).
	for caminho in vila.construcao.caminhos.values():
		marcar_via(caminho.via)
	vila.construcao.atualizar_caminhos()
	bolsoes.clear()
	refazer_bolsoes(vila.fixos)

# Jean, 22 dez: uma obra que ninguém construía e aldeões travados ao lado dela. Casas em volta fechavam um
# pedacinho de chão sem saída, e o posto da obra, a porta de casa ou o próprio aldeão ficavam lá dentro.
# Esses bolsões contam como ocupados: `perto` passa a dar sempre uma célula com caminho até o resto da ilha,
# e quem estiver num deles sai em linha reta até ela.
const BOLSAO_ATE := 400
var bolsoes := {}

func refazer_bolsoes(lotes: Array) -> void:
	if mapa.region.size == Vector2i.ZERO:
		return
	# Mudou a passagem por lote ou rua. A próxima matrícula precisa da rota atual.
	vila.creches.caminhos.clear()
	var sementes := bolsoes.keys()
	bolsoes.clear()
	# O lugar do Tutu conta como livre: ele sai dali. As células dele voltam a ficar ocupadas no fim.
	for id in sementes + temporarios:
		mapa.set_point_solid(id, false)
	for id in sementes:
		if celulas_rede.has(id):
			abrir_rede(id)
	for lote: Rect2 in lotes:
		var volta := lote.grow(FOLGA_LOTE + 1.5)
		for x in range(ceili(volta.position.x), floori(volta.end.x) + 1):
			for z in range(ceili(volta.position.y), floori(volta.end.y) + 1):
				sementes.append(Vector2i(x, z))
	var abertas := {}
	for semente: Vector2i in sementes:
		if abertas.has(semente) or not mapa.is_in_boundsv(semente) or mapa.is_point_solid(semente):
			continue
		# Vai abrindo até achar chão que já se sabe aberto ou passar do tamanho de um bolsão.
		var vistas := {semente: true}
		var fila: Array[Vector2i] = [semente]
		var i := 0
		var aberto := false
		while i < fila.size() and not aberto:
			for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				var q: Vector2i = fila[i] + d
				if vistas.has(q) or not mapa.is_in_boundsv(q) or mapa.is_point_solid(q):
					continue
				if abertas.has(q) or fila.size() > BOLSAO_ATE:
					aberto = true
					break
				vistas[q] = true
				fila.append(q)
			i += 1
		if aberto:
			abertas.merge(vistas)
		else:
			for q in fila:
				bolsoes[q] = true
				mapa.set_point_solid(q)
				rede.set_point_solid(q)
				rede_suja = true
	for id in temporarios:
		mapa.set_point_solid(id)
		rede.set_point_solid(id)

# O lote de `fixos` é uma caixa reta no mundo, e a de um prédio girado passa bem dele. Pra quem anda, o prédio fecha a forma
# de verdade (quadrado girado, ou círculo no templo) com a folga do corpo; em célula de rua pronta, sem folga nenhuma, a
# mesma conta que deixa construir a rua ali (Jean, 26 dez: a rua ao lado do templo ficava cortada). Desde 28 dez os
# prédios também se encostam pela forma de verdade, então a caixa de um pode cobrir a porta do vizinho.
func rua_pronta(id: Vector2i) -> bool:
	for via in vias_da_celula.get(id, []):
		if via.get("pronta", false):
			return true
	return false

# [prédio, ficha] de quem tem o lote girado, ou vazio: aí vale a caixa. Uma vez por lote, antes de olhar as células.
func forma_do_lote(lote: Rect2) -> Array:
	if vila.lote_aberto(lote):
		return []
	var dono: Array = vila.construcao.dono_do_lote(lote)
	# Caixa maior que a do prédio girado não é a dele: fecha inteira.
	return [] if dono.is_empty() or lote.size.x > dono[1].raio_mundo() * 2.0 * sqrt(2.0) + 0.1 else dono

func fecha(lote: Rect2, p: Vector2, forma: Array) -> bool:
	if not vila.tampa(lote, FOLGA_LOTE, p):
		return false
	return forma.is_empty() or vila.construcao.no_lote_girado(forma[0], forma[1], p, 0.0 if rua_pronta(Vector2i(p.round())) else FOLGA_LOTE)

# Célula ocupada pelo Tutu que mudou enquanto ele estava lá -> fechada ou não quando ele sair.
var embaixo_do_tutu := {}

# A rua ficou pronta ou saiu: as células dela dentro da caixa de um prédio abrem ou voltam a fechar.
func conferir_lotes_da_via(ids: Array[Vector2i], faixa: Rect2) -> void:
	if ids.is_empty():
		return
	var perto_daqui: Array = vila.fixos.filter(func(f: Rect2): return f != vila.fixos[vila.indice_tutu] and f.grow(FOLGA_LOTE).intersects(faixa, true))
	if perto_daqui.is_empty():
		return
	var mudou := false
	var formas := perto_daqui.map(func(f): return [f, forma_do_lote(f)])
	for id in ids:
		var p := Vector2(id)
		if bolsoes.has(id) or vila.relevo.altura_em(p.x, p.y) < 0.8 or not perto_daqui.any(func(f): return cobre(f.grow(FOLGA_LOTE), p)):
			continue
		var fechada: bool = formas.any(func(f): return fecha(f[0], p, f[1]))
		if id in temporarios:
			# O Tutu está em cima: fica pra quando ele sair (mover_tutu).
			embaixo_do_tutu[id] = fechada
			continue
		if fechada == mapa.is_point_solid(id):
			continue
		mudou = true
		mapa.set_point_solid(id, fechada)
		emergencia.set_point_solid(id, fechada)
		rede.set_point_solid(id, fechada or id not in celulas_rede)
	if mudou:
		rede_suja = true
		refazer_bolsoes([faixa])

# Um trecho concluído muda só as células da sua faixa. Não libera água, nem o que é do prédio.
func marcar_via(via: Dictionary, remover := false) -> void:
	if mapa.region.size == Vector2i.ZERO:
		return
	var a: Vector2 = via.a
	var b: Vector2 = via.b
	var raio_rede := maxf(via.raio, RAIO_MINIMO_REDE)
	var faixa := Rect2(a, Vector2.ZERO).expand(b).grow(raio_rede)
	var ids: Array[Vector2i] = []
	for x in range(ceili(faixa.position.x), floori(faixa.end.x) + 1):
		for z in range(ceili(faixa.position.y), floori(faixa.end.y) + 1):
			var p := Vector2(x, z)
			var distancia := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
			if mapa.is_in_bounds(x, z) and distancia <= raio_rede:
				var id := Vector2i(x,z)
				ids.append(id)
				if remover:
					remover_cobertura(id,via)
					continue
				var lista: Array = vias_da_celula.get_or_add(id, [])
				if via not in lista:
					lista.append(via)
				aplicar_peso(id,distancia,via)
				abrir_rede(id)
	if via.get("pronta", false):
		conferir_lotes_da_via(ids, faixa)

# O caminho da porta (sem `piso`) é de terra, e o trecho em troca também, até ficar pronto.
func aplicar_peso(id: Vector2i, distancia: float, via: Dictionary) -> void:
	if distancia <= via.raio:
		var piso: String = "terra" if via.get("sobre_terra", false) else via.get("piso", "terra")
		var peso: float = PESO_DO_PISO[piso] * (1.0 + 0.48 * minf(distancia, 1.0))
		mapa.set_point_weight_scale(id, minf(peso, mapa.get_point_weight_scale(id)))

# Uma junção pode pertencer à praça, a outras ruas e ao caminho de uma porta.
func remover_cobertura(id: Vector2i, via: Dictionary) -> void:
	var lista: Array = vias_da_celula.get(id,[])
	lista.erase(via)
	if lista.is_empty():
		vias_da_celula.erase(id)
	var praca := id in celulas_praca
	mapa.set_point_weight_scale(id,PESO_DO_PISO.praca if praca else custo_do_chao(id))
	if lista.is_empty() and not praca:
		celulas_rede.erase(id)
		rede.set_point_solid(id)
		rede.set_point_weight_scale(id,1.0)
		rede_suja = true
		return
	var p := Vector2(id)
	for outra in lista:
		aplicar_peso(id,p.distance_to(Geometry2D.get_closest_point_to_segment(p,outra.a,outra.b)),outra)
	abrir_rede(id)

# A margem do Tutu é maior. Verificar apenas os vizinhos que tocam a área
# removida e conservar a água e a ocupação temporária do próprio Tutu.
func cobre(area: Rect2, p: Vector2) -> bool:
	return p.x >= area.position.x and p.x <= area.end.x and p.y >= area.position.y and p.y <= area.end.y

func liberar_lote(lote: Rect2) -> void:
	if mapa.region.size == Vector2i.ZERO:
		return
	var area := lote.grow(vila.tutu.RAIO)
	var vizinhos: Array[Rect2] = []
	for i in vila.fixos.size():
		if i != vila.indice_tutu and area.intersects(vila.fixos[i].grow(vila.tutu.RAIO),true):
			vizinhos.append(vila.fixos[i])
	var formas := vizinhos.map(forma_do_lote)
	var pessoas := lote.grow(FOLGA_LOTE)
	var gato: Rect2 = vila.fixos[vila.indice_tutu].grow(FOLGA_LOTE)
	for x in range(ceili(area.position.x),floori(area.end.x)+1):
		for z in range(ceili(area.position.y),floori(area.end.y)+1):
			var id := Vector2i(x,z)
			if not mapa.is_in_boundsv(id):
				continue
			var p := Vector2(id)
			var solo = vila.solo_em(Vector3(x,0,z))
			var fixo: bool = solo == null or solo.y < 0.8
			var largo := fixo
			for i in vizinhos.size():
				fixo = fixo or fecha(vizinhos[i], p, formas[i])
				largo = largo or vila.tampa(vizinhos[i], vila.tutu.RAIO, p)
			vila.tutu.mapa.set_point_solid(id,largo)
			if not cobre(pessoas,p):
				continue
			marcar_quintal(id, range(vizinhos.size()).any(func(i): return not formas[i].is_empty() and cobre(vizinhos[i].grow(FOLGA_LOTE), p) and not fecha(vizinhos[i], p, formas[i])))
			var ocupado := not fixo and cobre(gato,p)
			if ocupado and id not in temporarios:
				temporarios.append(id)
			if id in temporarios:
				embaixo_do_tutu[id] = fixo
			mapa.set_point_solid(id,fixo or ocupado)
			emergencia.set_point_solid(id,fixo or ocupado)
			rede.set_point_solid(id,fixo or ocupado or id not in celulas_rede)
	rede_suja = true
	refazer_bolsoes([lote])

# Desmarcar somente as células que o gato ocupou sobre terreno livre.
func mover_tutu(lote: Rect2) -> void:
	for p in temporarios:
		if embaixo_do_tutu.get(p, false):
			continue
		emergencia.set_point_solid(p, false)
		if bolsoes.has(p):
			continue
		mapa.set_point_solid(p, false)
		if celulas_rede.has(p):
			rede.set_point_solid(p, false)
	temporarios.clear()
	embaixo_do_tutu.clear()
	var margem := lote.grow(FOLGA_LOTE)
	for x in range(ceili(margem.position.x), floori(margem.end.x)+1):
		for z in range(ceili(margem.position.y), floori(margem.end.y)+1):
			var p := Vector2i(x,z)
			if mapa.is_in_boundsv(p) and not mapa.is_point_solid(p):
				temporarios.append(p)
				mapa.set_point_solid(p)
				emergencia.set_point_solid(p)
				rede.set_point_solid(p)

# Folga do corpo do aldeão em volta de lotes e do Tutu na grade; encolhe com ele (escala B).
const FOLGA_LOTE := 0.65 * Escala.ALDEAO

func marcar(lote: Rect2) -> void:
	vila.tutu.bloquear(lote)
	var margem := lote.grow(FOLGA_LOTE)
	var forma := forma_do_lote(lote)
	for x in range(ceili(margem.position.x), floori(margem.end.x)+1):
		for z in range(ceili(margem.position.y), floori(margem.end.y)+1):
			if not fecha(lote, Vector2(x, z), forma):
				if not forma.is_empty():
					marcar_quintal(Vector2i(x, z), true)
				continue
			temporarios.erase(Vector2i(x,z))
			bolsoes.erase(Vector2i(x,z))
			mapa.set_point_solid(Vector2i(x,z))
			emergencia.set_point_solid(Vector2i(x,z))
			if rede.is_in_bounds(x, z):
				rede.set_point_solid(Vector2i(x,z))
				rede_suja = true

func marcar_quintal(id: Vector2i, sim: bool) -> void:
	if sim == quintais.has(id) or not mapa.is_in_boundsv(id):
		return
	if sim:
		quintais[id] = true
	else:
		quintais.erase(id)
	if not celulas_rede.has(id):
		mapa.set_point_weight_scale(id, custo_do_chao(id))

func bloquear(lote: Rect2) -> void:
	if mapa.region.size == Vector2i.ZERO:
		return
	marcar(lote)
	refazer_bolsoes([lote])
	vila.recanto.soltar_preso()
	# Jean, 1 jan: obra nova não faz ninguém parar nem largar a carga. Caminho livre, a pessoa nem percebe; tapado, dá a volta.
	var forma := forma_do_lote(lote)
	for m in moradores:
		if m.cortada or m.estado in PASSO_CURTO:
			continue
		var saindo := m.estado == "sair"
		if tapa(lote, forma, plano(frente_da_casa(m) if saindo else m.corpo.position), m.depois_de_sair.get("caminho", PackedVector2Array()) if saindo else m.caminho):
			m.cortada = true
			desvios.append(m)
	# Quem está mais perto da obra primeiro: os outros ainda têm chão até ela.
	desvios.assign(desvios.filter(func(m): return m.cortada and is_instance_valid(m.corpo)))
	if desvios.size() > DESVIOS_POR_PASSO:
		var meio := lote.get_center()
		desvios.sort_custom(func(a, b): return plano(a.corpo.position).distance_squared_to(meio) < plano(b.corpo.position).distance_squared_to(meio))

# Entrando pela porta, no pátio, nos degraus ou já saindo do lote: poucos passos, que nenhuma obra nova atravessa.
const PASSO_CURTO := ["entrar", "encostar", "patio_creche", "subir", "desocupar"]
# Cada volta é uma busca de caminho. Com a vila inteira na rua, espalha por vários passos.
const DESVIOS_POR_PASSO := 4
var desvios: Array[Morador] = []

# Algum trecho da rota passa pelo prédio? Pela forma de verdade dele, com a mesma folga da grade: a rua ao lado não conta.
func tapa(lote: Rect2, forma: Array, de: Vector2, rota: PackedVector2Array) -> bool:
	var area := lote.grow(FOLGA_LOTE)
	for ate in rota:
		if area.intersects(Rect2(de, Vector2.ZERO).expand(ate), true):
			var passos := ceili(de.distance_to(ate) / 0.25)
			for k in passos + 1:
				if fecha(lote, de.lerp(ate, float(k) / maxi(1, passos)), forma):
					return true
		de = ate
	return false

func dar_a_volta(quantos: int) -> void:
	while quantos > 0 and not desvios.is_empty():
		var m: Morador = desvios.pop_front()
		if m.cortada and m in moradores:
			m.cortada = false
			desviar(m)
			quantos -= 1

# O fim da rota continua valendo. Se a obra o cobriu, vale outro ponto do mesmo destino, sem ficar bem mais longe dele.
func outra_volta(de: Vector3, rota: PackedVector2Array, alvo: Vector3, estado: String) -> PackedVector2Array:
	if rota.is_empty():
		return rota
	var fim := rota[-1]
	if not mapa.is_point_solid(Vector2i(fim.round())):
		return calcular_rota(de, Vector3(fim.x, 0, fim.y), estado, 0.0)
	var nova := calcular_rota(de, alvo, estado, 1.0 if estado == "buscar" else 0.0)
	if nova.is_empty() or nova[-1].distance_to(plano(alvo)) > fim.distance_to(plano(alvo)) + 2.5:
		return PackedVector2Array()
	return nova

# Mesmo destino, com a mesma carga, tarefa e reserva.
func desviar(m: Morador) -> void:
	if m.estado == "sair":
		var depois := m.depois_de_sair
		if depois.is_empty():
			return
		var volta := outra_volta(frente_da_casa(m), depois.caminho, depois.alvo, depois.estado)
		if not volta.is_empty():
			depois.caminho = volta
			return
		guardar_na_mao(m)
		m.esperar()
		atravessar_porta(m, false)
		return
	if m.caminho.is_empty():
		return
	var nova := outra_volta(m.corpo.position, m.caminho, m.alvo, m.estado)
	if not nova.is_empty():
		var corria := m.correndo
		iniciar_rota(m, nova, m.alvo, m.estado)
		m.correndo = corria
		return
	if m.estado == "passear":
		continuar_passeio(m)
		return
	if m.estado == "voltar" and voltar(m):
		return
	# Nenhum caminho: solta a reserva na hora, e a carga procura outro destino.
	guardar_na_mao(m)
	m.esperar()
	m.tempo = 0.0
	if m.carga > 0 or m.madeira > 0 or m.trigo > 0:
		decidir(m)
		# Sem destino nenhum, fica à vista das obras, e de noite faz a pilha, como com tudo cheio.
		if m.estado == "espera" and m.trigo == 0:
			m.sem_vaga = true

# O material que ia pra obra passa a ser carga dele, em vez de virar pilha no chão ao largar a tarefa.
func guardar_na_mao(m: Morador) -> void:
	if not m.frete.get("retirado", false):
		return
	if m.carga <= 0 and m.madeira <= 0:
		m.tipo = m.frete.tipo
		m.carga = m.frete.qtd
	elif m.leva() != m.frete.tipo:
		return
	elif m.carga > 0:
		m.carga += m.frete.qtd
	else:
		m.madeira += m.frete.qtd
	m.frete = {}
	mostrar_pacote(m)

# Jean, 23 dez: dá pra pôr construção em cima de gente. A grade fecha na hora (ninguém novo entra) e quem
# ficou dentro do lote sai em linha reta pela borda mais perto; a obra só chama construtores com o lote
# vazio. Passado PRAZO_PARA_SAIR, quem sobrou é posto do lado de fora. Nada vai pro save: ao carregar, a
# obra sem nenhum trabalho feito confere o lote de novo. O campo não entra: ele nunca fecha a passagem.
const PRAZO_PARA_SAIR := 12.0

func esperando_sair(obra: Dictionary) -> bool:
	return obra.tipo != "Estrada" and obra.tipo != vila.campos.TIPO and obra.feito <= 0.0 and not obra.get("vazio", false)

# Distância reta até o quadrado girado. Somar a folga em cada eixo fazia a quina passar da área que a grade
# fecha: uma célula livre ali contava como dentro do lote, e a obra girada podia nunca começar (revisão).
func no_lote_da_obra(obra: Dictionary, p: Vector2, folga: float) -> bool:
	var ficha = vila.construcao.fichas[obra.tipo]
	var meio: float = ficha.raio_mundo()
	if ficha.redondo:
		return p.distance_to(plano(obra.modelo.position)) <= meio + folga
	var fora: Vector2 = (p - plano(obra.modelo.position)).rotated(obra.modelo.rotation.y).abs() - Vector2.ONE * meio
	return fora.max(Vector2.ZERO).length() <= folga

func esvaziar_lotes() -> void:
	if mapa.region.size == Vector2i.ZERO:
		return
	for obra in vila.construcao.obras:
		if not esperando_sair(obra):
			continue
		var venceu: bool = relogio - obra.get_or_add("esvaziar_desde", relogio) > PRAZO_PARA_SAIR
		var ocupado := false
		for m in moradores:
			# Dentro de casa, entrando nela, na mão, com o Tutu ou no ar: não está no chão do lote.
			if m.estado in ["em_casa", "entrar"] or m.corpo == vila.segurado or m.corpo == vila.tutu.carga or m.corpo in vila.voos:
				continue
			# Na rua ao lado vale a mesma conta da grade: só está no lote quem está dentro dele.
			var aqui := plano(m.corpo.position)
			if not no_lote_da_obra(obra, aqui, 0.0 if rua_pronta(Vector2i(aqui.round())) else FOLGA_LOTE):
				continue
			ocupado = true
			# Caído, cambaleando, pegando fogo, fugindo ou já de saída: termina primeiro (tudo isso acaba sozinho).
			if m.estado in ["caido", "em_chamas", "fugir", "suspenso"] or m.cambaleio > 0 or (m.estado in ["desocupar", "sair"] and not venceu):
				continue
			# Com destino, vai embora sozinho: a rota dele já foi refeita a partir daqui (desviar).
			if not m.caminho.is_empty() and not venceu:
				continue
			var fora := perto(plano(m.corpo.position), 0.0, mapa, 60)
			if not mapa.is_in_boundsv(fora):
				fora = perto(vila.cidade.praca.centro)
			var solo = vila.solo_em(Vector3(fora.x, 0, fora.y)) if mapa.is_in_boundsv(fora) else null
			if solo == null:
				continue
			guardar_na_mao(m)
			m.esperar()
			if venceu:
				m.corpo.position = solo
				m.tempo = 0.0
			else:
				iniciar_rota(m, PackedVector2Array([Vector2(fora)]), solo, "desocupar")
		var gato = vila.tutu
		if no_lote_da_obra(obra, plano(gato.corpo.position), gato.RAIO):
			ocupado = true
			gato.desocupar(venceu)
		obra.vazio = not ocupado

# Uma tentativa por tarefa a cada rodada. Após três trios sem rota,
# preservar a fila e dar tempo para o mapa mudar antes de tentar de novo.
const INTERVALO := 0.25
const PAUSA := 5.0
const MAX_TRIOS := 3
var relogio := 0.0
var proxima_rodada := 0.0
var tentativas := {}
var orcamento := 0
var primeiro_tipo := "madeira"

func reservar(livres: Array[Morador], tarefa: Node3D, alvo: Vector3, estado: String) -> Morador:
	var chave := tarefa.get_instance_id()
	var fila: Dictionary = tentativas.get(chave, {depois=0.0, falharam=[], rodadas=0})
	if fila.depois > relogio or orcamento <= 0:
		return null
	# Desempenho (20 dez): só os três mais perto importam por rodada; guardá-los numa passada
	# em vez de ordenar todos os livres (com 1.500 aldeões a ordenação levava ~20 ms).
	var candidatos: Array[Morador] = []
	var distancias: Array[float] = []
	var total := 0
	var ja_falharam := 0
	var destino := plano(alvo)
	for m in livres:
		var d := plano(m.corpo.position).distance_squared_to(destino)
		if estado not in ["buscar","retirar","madeira_obra"] and d >= 140*140:
			continue
		if m in fila.falharam:
			ja_falharam += 1
			continue
		total += 1
		if candidatos.size() == 3 and d >= distancias[2]:
			continue
		var k := candidatos.size()
		while k > 0 and distancias[k - 1] > d:
			k -= 1
		candidatos.insert(k, m)
		distancias.insert(k, d)
		if candidatos.size() > 3:
			candidatos.pop_back()
			distancias.pop_back()
	# 3ª revisão do GPT da Rodada D: ninguém nem pôde ser testado (todos longe demais).
	# Sem rota calculada não há custo a poupar, então a obra não entra em pausa e um parado ainda pode ir.
	if total == 0 and ja_falharam == 0:
		return null
	var escolhido: Morador
	var melhor := INF
	var caminho := PackedVector2Array()
	for i in candidatos.size():
		var m := candidatos[i]
		var origem := frente_da_casa(m) if m.estado == "em_casa" else m.corpo.position
		var rota := calcular_rota(origem, alvo, estado, 1.0 if estado == "buscar" else 0.0)
		if rota.is_empty():
			fila.falharam.append(m)
			continue
		var comprimento := plano(origem).distance_to(rota[0])
		for j in range(1, rota.size()):
			comprimento += rota[j-1].distance_to(rota[j])
		if comprimento < melhor:
			melhor = comprimento
			escolhido = m
			caminho = rota
	orcamento -= 1
	if escolhido:
		escolhido.sem_tarefa = false
		escolhido.passeio.clear()
		tentativas.erase(chave)
		livres.erase(escolhido)
		if escolhido.estado == "em_casa":
			sair_para(escolhido, caminho, alvo, estado)
		else:
			iniciar_rota(escolhido, caminho, alvo, estado)
		return escolhido
	fila.rodadas += 1
	fila.depois = relogio + INTERVALO
	if total <= 3 or fila.rodadas >= MAX_TRIOS:
		fila.depois = relogio + PAUSA
		fila.rodadas = 0
		fila.falharam.clear()
	tentativas[chave] = fila
	return null

func construtor(m: Morador) -> bool:
	return m.oficio == Oficios.CONSTRUTOR

# Agricultor e mineiro à toa: levam o material, não erguem nem ocupam vaga de quem ergue.
func so_carrega(m: Morador) -> bool:
	return m.oficio in Oficios.SO_CARREGAM

# Metros que faltam pra uma carga estar chegando: por tão pouco o construtor espera na obra, em vez de ir e voltar.
const CARGA_PERTO := 7.0

func mais_perto(gente: Array[Morador], p: Vector3) -> float:
	var menor := INF
	for m in gente:
		menor = minf(menor, plano(m.corpo.position).distance_to(plano(p)))
	return menor

# Antes de buscar material: um construtor em cada obra que já dá pra erguer e não tem nenhum nela.
func erguer_com_o_que_tem(livres: Array[Morador], so: Dictionary) -> void:
	var c = vila.construcao
	for obra in c.em_ordem():
		if livres.is_empty() or orcamento <= 0:
			return
		if (not so.is_empty() and obra != so) or obra.tipo == "Estrada" or not c.tem_servico(obra) or esperando_sair(obra):
			continue
		var equipe := moradores.filter(func(m): return m.obra == obra)
		if equipe.any(func(m): return construtor(m) and m.frete.is_empty()):
			continue
		var vaga := 0
		while equipe.any(func(m): return m.posto == vaga):
			vaga += 1
		var escolhido := reservar(livres, obra.modelo, posto_de_obra(obra, vaga), "canteiro")
		if escolhido:
			escolhido.obra = obra
			escolhido.posto = vaga

# so: só essa obra (o parado testado pra uma obra sem ninguém não vai completar outra).
# ajuda (4A): quem chama não é construtor. Leva o material que falta e, numa obra sem construtor, um só
# trabalha, a 40% (Oficios.RITMO_DO_AJUDANTE). Construtor que chega manda o ajudante embora.
# levam (28 dez): quem chama só carrega (so_carrega). Até tantos quanto os construtores da ficha, além da equipe.
func convocar_obras(livres: Array[Morador], so := {}, ajuda := false, levam := false) -> void:
	var c = vila.construcao
	var logistica = vila.suprimentos
	if not ajuda:
		erguer_com_o_que_tem(livres, so)
	# O que falta aos prédios mais antigos e ninguém foi buscar ainda: com pouca pedra, o mais novo só leva o que sobra
	# disso. Sem essa conta, a equipe cheia do primeiro deixava a pedra seguinte cair na reforma de baixo, e todas ficavam
	# abertas pela metade (Jean, 28 dez).
	var devido := {madeira = 0, pedra = 0}
	# Ordem de confirmação. Cada vaga reserva no máximo uma carga real.
	for obra in c.em_ordem():
		if livres.is_empty() or orcamento <= 0:
			break
		if (not so.is_empty() and obra != so) or esperando_sair(obra):
			continue
		var estrada: bool = obra.tipo == "Estrada"
		if levam and not estrada and obra.entregue == obra.custo:
			continue
		var equipe := moradores.filter(func(m): return m.obra == obra)
		var limite: int = EQUIPE_ESTRADA if estrada else c.fichas[obra.tipo].construtores
		if ajuda and estrada and not levam:
			limite = 1
		var conta := func(m): return construtor(m) if not ajuda else so_carrega(m) == levam
		while equipe.filter(conta).size() < limite and not livres.is_empty() and orcamento > 0:
			var vaga := 0
			var destino: Vector3
			var pedido := {}
			if estrada:
				var achado := trecho_pra_levar(obra, equipe) if levam else trecho_com_acesso(obra, equipe.map(func(m): return m.trecho), equipe.is_empty())
				vaga = achado[0]
				if vaga < 0:
					break
				destino = achado[1]
				if c.trecho_precisa_material(obra, vaga):
					pedido = logistica.pedido_estrada(obra,equipe,destino,devido)
					if pedido.is_empty():
						if equipe.is_empty() and not obra.parada:
							obra.parada = true
							c.conferir(obra)
						break
					if obra.parada:
						# Achou material de novo: o aviso some na hora, sem esperar o trecho ser pago.
						obra.parada = false
						c.conferir(obra)
			else:
				while equipe.any(func(m): return m.posto == vaga):
					vaga += 1
				destino = posto_de_obra(obra,vaga)
				if obra.entregue != obra.custo:
					for tipo in logistica.na_ordem(obra,equipe):
						var falta: int = logistica.falta(obra,tipo,equipe)
						if falta > 0 and devido[tipo] > 0:
							falta = mini(falta, vila.armazens.total(tipo, true) - devido[tipo])
						if falta > 0 and logistica.pode_usar(obra,tipo):
							pedido = logistica.fonte(destino,tipo,falta)
							if not pedido.is_empty():
								break
					if pedido.is_empty():
						# Não há mais o que buscar. O livre ergue sozinho o que o material der; o construtor vai se já
						# der pra trabalhar ou se a carga chegar mais ou menos junto com ele. Senão fica pra outra obra.
						if levam:
							break
						if c.tem_servico(obra):
							if ajuda and equipe.any(func(m): return not so_carrega(m)):
								break
						elif ajuda or logistica.proxima_carga(equipe) > mais_perto(livres, destino) + CARGA_PERTO:
							break
				elif ajuda and equipe.any(func(m): return not so_carrega(m)):
					break
			var estado := "canteiro"
			if not pedido.is_empty():
				estado = "madeira_obra" if estrada else "retirar"
				destino = pedido.n.position
			var escolhido := reservar(livres, obra.modelo, destino, estado)
			if not escolhido:
				break
			escolhido.obra = obra
			equipe.append(escolhido)
			if not pedido.is_empty():
				logistica.reservar(escolhido,pedido)
			if estrada:
				escolhido.trecho = vaga
			else:
				escolhido.posto = vaga
		# Prédio parado, sem ninguém nele (sem acesso, ou longe de todos), não segura o material dos outros.
		if so.is_empty() and not estrada and not equipe.is_empty():
			for tipo in devido:
				devido[tipo] += logistica.falta(obra, tipo, equipe)

# A mesma conta de convocar_obras, pra quem emenda um trecho de estrada no outro sem passar pela fila.
func devido_antes_de(obra: Dictionary) -> Dictionary:
	var devido := {madeira = 0, pedra = 0}
	for outra in vila.construcao.em_ordem():
		if is_same(outra, obra):
			break
		if outra.tipo != "Estrada" and outra.entregue != outra.custo:
			var equipe := moradores.filter(func(m): return m.obra == outra)
			if not equipe.is_empty():
				for tipo in devido:
					devido[tipo] += vila.suprimentos.falta(outra, tipo, equipe)
	return devido

# O campo chamou e não há agricultor à toa que baste: quem só ia buscar material pra uma obra larga, os mais perto do campo
# primeiro. Quem já o tem nas costas entrega antes.
func devolver_ao_campo(a_toa: int) -> void:
	var faltam: int = vila.campos.faltam - a_toa
	if faltam <= 0:
		return
	var indo := []
	for m in moradores:
		if m.oficio == Oficios.AGRICULTOR and not m.frete.is_empty() and not m.frete.retirado and m.estado != "sair":
			var p := plano(m.corpo.position)
			indo.append([vila.campos.pedindo.map(func(c): return p.distance_squared_to(c.centro)).min(), m])
	indo.sort_custom(func(a, b): return a[0] < b[0])
	for par in indo.slice(0, faltam):
		par[1].recem = true
		par[1].esperar()

# Item 5: o carregador parado (sem vaga) vira um frete já retirado dessa obra, com a carga que leva.
# Vale também pra sobra de estrada (m.madeira) parada (revisão do GPT da Rodada D).
func levar_carga_parada(obra: Dictionary, equipe: Array, vaga: int, destino: Vector3) -> bool:
	for m in moradores:
		var leva: int = m.carga if m.carga > 0 else m.madeira
		if not m.sem_vaga or leva <= 0 or m.estado != "espera" or not m.obra.is_empty() or not m.frete.is_empty():
			continue
		var tipo: String = m.leva()
		var falta: int = vila.suprimentos.falta(obra,tipo,equipe)
		if falta <= 0:
			continue
		var qtd := mini(leva,falta)
		if not ir(m,destino,"canteiro"):
			continue
		m.sem_vaga = false
		if m.carga > 0:
			m.carga -= qtd
		else:
			m.madeira -= qtd
		m.frete = {tipo=tipo,qtd=qtd,retirado=true,destino=destino}
		m.obra = obra
		m.posto = vaga
		equipe.append(m)
		mostrar_pacote(m)
		orcamento -= 1
		return true
	return false

# Revisão do GPT da Rodada D: os parados com carga são chamados pras obras mesmo quando ninguém
# está livre (antes só numa rodada com alguém livre, e a obra podia ficar parada pra sempre).
func chamar_parados() -> void:
	if not moradores.any(func(m): return m.sem_vaga and m.estado == "espera" and (m.carga > 0 or m.madeira > 0)):
		return
	var c = vila.construcao
	for obra in c.em_ordem():
		if orcamento <= 0:
			return
		if obra.tipo == "Estrada" or obra.entregue == obra.custo or esperando_sair(obra):
			continue
		var equipe := moradores.filter(func(m): return m.obra == obra)
		while equipe.size() < c.fichas[obra.tipo].construtores and orcamento > 0:
			var vaga := 0
			while equipe.any(func(m): return m.posto == vaga):
				vaga += 1
			if not levar_carga_parada(obra,equipe,vaga,posto_de_obra(obra,vaga)):
				break

# 2ª revisão do GPT da Rodada D: obra sem ninguém (estrada, prédio já abastecido ou que precisa de
# outro material) e nenhum aldeão livre. O carregador parado mais perto tenta a obra como se estivesse
# livre; só se uma obra o aceitar ele larga a carga numa pilha perto (nada se perde; ela volta pro
# armazém quando abrir vaga). Se nenhuma aceitar, continua parado com a carga. Um por obra por rodada.
func liberar_parados_para_obras() -> void:
	var parados := moradores.filter(func(m): return m.sem_vaga and m.oficio != Oficios.REPRODUTOR and not m.idoso and m.estado == "espera" and m.obra.is_empty() and m.frete.is_empty() and (m.carga > 0 or m.madeira > 0))
	if parados.is_empty():
		return
	var c = vila.construcao
	for obra in c.em_ordem():
		if parados.is_empty() or orcamento <= 0:
			break
		if obra not in c.obras or moradores.any(func(m): return m.obra == obra):
			continue
		if obra.tipo == "Estrada":
			if c.trecho_livre(obra, []) < 0:
				continue
		elif obra.feito >= obra.total:
			continue
		# 3ª revisão do GPT: ele só sai da lista quando a obra aceita; recusado, segue pras próximas obras.
		# O mais perto numa passada (ordenar a lista toda por obra custava ~16 ms com 300 parados).
		var alvo_obra := plano(obra.alvo)
		var m: Morador = parados[0]
		var menor := INF
		for p in parados:
			var d := plano(p.corpo.position).distance_squared_to(alvo_obra)
			if d < menor:
				menor = d
				m = p
		# Estrada: o material que ele já segura serve pro trecho; vai direto, sem largar nada.
		var usa: String = c.material_da_estrada(obra) if obra.tipo == "Estrada" else ""
		if usa != "" and ((m.madeira > 0 and m.material == usa) or (m.carga > 0 and m.tipo == usa and (m.madeira == 0 or m.material == usa))):
			var antes := [m.carga, m.madeira, m.material]
			if m.tipo == usa:
				m.madeira += m.carga
				m.carga = 0
			m.material = usa
			m.estado = "livre"
			if pegar_trecho(m, obra):
				parados.erase(m)
				m.sem_vaga = false
				orcamento -= 1
				if m.carga > 0:
					largar_carga(m, true)
				mostrar_pacote(m)
				continue
			m.carga = antes[0]
			m.madeira = antes[1]
			m.material = antes[2]
			m.estado = "espera"
			mostrar_pacote(m)
			continue
		m.estado = "livre"
		var teste: Array[Morador] = [m]
		convocar_obras(teste, obra, not construtor(m), so_carrega(m))
		if m.obra.is_empty():
			# A obra não aceitou (rota em pausa, material que não existe...): não larga nada.
			m.estado = "espera"
			continue
		parados.erase(m)
		m.sem_vaga = false
		largar_carga(m)

# A carga vai pra uma pilha solta do mesmo material a até 2 m, se couber; senão pra um lugar livre
# perto (fora de rua, lote e água, como o pátio), e só em último caso aos pés dele.
func largar_carga(m: Morador, so_carga := false) -> void:
	var cargas := {}
	if m.carga > 0:
		cargas[m.tipo] = cargas.get(m.tipo, 0) + m.carga
	if m.madeira > 0 and not so_carga:
		cargas[m.material] = cargas.get(m.material, 0) + m.madeira
		m.madeira = 0
	m.carga = 0
	var lenha = vila.lenha
	for tipo in cargas:
		var qtd: int = cargas[tipo]
		for n in lenha.pilhas:
			if qtd <= 0:
				break
			if lenha.pilhas[n].tipo == tipo and n != vila.segurado and n not in vila.voos and plano(n.position).distance_to(plano(m.corpo.position)) <= 2.0:
				qtd = lenha.pilhas[n].receber(qtd)
				lenha.atualizar(n)
		if qtd > 0:
			var onde: Vector3 = chao_perto(m.corpo.position)
			if not onde.is_finite():
				onde = lenha.lugar_no_patio(m.corpo.position)
			if not onde.is_finite():
				var solo = vila.solo_em(m.corpo.position)
				onde = solo if solo != null else m.corpo.position
			lenha.criar(onde, qtd, false, tipo)
	mostrar_pacote(m)

# Chão livre a 1–4 m (fora de rua, lote e água, sem outra pilha), pra pilha ficar aos pés dele.
func chao_perto(centro: Vector3) -> Vector3:
	for raio in [1.0, 2.0, 3.0, 4.0]:
		for i in 8:
			var p: Vector3 = centro + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0) * raio
			var solo = vila.solo_em(p)
			if solo != null and solo.y > 1.9 and vila.construcao.lugar_de_arvore(plano(p)) and not vila.ocupado_lenha(solo):
				return solo
	return Vector3.INF

# 4A: o corte é do lenhador. Quem não é corta raramente: um por vez na vila, com este descanso (segundos).
const DESCANSO_DO_CORTE_RARO := 90.0
var proximo_corte_raro := DESCANSO_DO_CORTE_RARO
# A pedra solta, igual (28 dez): sem isso a vila sem mineiro juntava mais pedra do que com ele. Pedra pra obra não entra aqui.
var proxima_pedra_rara := DESCANSO_DO_CORTE_RARO
# Segundos abaixado plantando.
const PLANTAR := 2.4

# Item 24: segundos de chão até a árvore solta virar serviço de corte.
const CAIDA_VIRA_SERVICO := 20.0

# O que uma rodada de distribuição vai gastando: espaço nos armazéns e fontes já com alguém.
var espaco_madeira := 0
var espaco_pedra := 0
var ocupadas := {}
# Sobrou serviço que esta rodada não alcançou: ninguém sai para passear antes da próxima.
var falta_tentar := false

func distribuir() -> void:
	proxima_rodada = relogio + INTERVALO
	esvaziar_lotes()
	orcamento = 4
	falta_tentar = false
	ocupadas.clear()
	espaco_madeira = vila.armazens.espaco("madeira",false)
	espaco_pedra = vila.armazens.espaco("pedra")
	vila.suprimentos.guardar_pra_prioridade()
	var livres: Array[Morador] = []
	var corte_raro := relogio >= proximo_corte_raro
	for m in moradores:
		# A meta já inclui as unidades cortadas durante esta viagem.
		if m.tipo == "madeira":
			espaco_madeira -= maxi(m.carga, m.meta_corte)
			if m.fonte and not m.saldo:
				if m.fonte in vila.lenha.caidas:
					espaco_madeira -= mini(vila.lenha.CARGA, vila.lenha.rendimento(m.fonte))
				elif m.oficio != Oficios.LENHADOR:
					corte_raro = false
			elif m.saldo and m.saldo.tipo == "madeira":
				espaco_madeira -= m.saldo.reservas.get(m.get_instance_id(), 0)
		elif m.saldo and m.saldo.tipo == "pedra":
			espaco_pedra -= m.saldo.reservas.get(m.get_instance_id(),0)
		elif m.tipo == "fruta" and m.fonte:
			ocupadas[m.fonte] = true
		elif m.fonte:
			espaco_pedra -= m.blocos if m.fonte in vila.pedreiras.locais else CARGA_DE_PEDRA
		elif m.carga > 0 and vila.armazens.locais.is_empty():
			# Com armazém, quem já vem com a pedra tem vaga reservada nele. No monte da vila não há reserva.
			espaco_pedra -= m.carga
		if not m.obra.is_empty() or m.campo or m.trigo > 0 or m.recolhido or ((m.carga or m.madeira) and not m.fonte):
			continue
		if m.fonte:
			ocupadas[m.fonte] = true
		elif m.disponivel_em <= relogio and (m.estado in ["livre", "passear", "passeio_pausa"] or (m.estado in ["em_casa", "praca"] and m.sem_tarefa)):
			livres.append(m)
	for chave in tentativas.keys():
		if not is_instance_id_valid(chave) or relogio > tentativas[chave].depois + 30:
			tentativas.erase(chave)
	vila.campos.conferir_gente()
	if not noite:
		vila.camas.de_noite = false
	else:
		vila.camas.anoitecer()
		turno.convocar(livres)
		# 3A (Jean e GPTÉCO, 22 dez): de noite ninguém pega tarefa nova (obra, corte, coleta).
		# Quem já leva uma carga termina a entrega antes; quem está livre vai pra casa ou pra praça.
		# Revisão 3A: carregador parado sem vaga em armazém larga a carga numa pilha ao lado
		# (nada se perde; volta pro armazém de dia) e vai dormir.
		for m in moradores:
			if m.sem_vaga and m.estado == "espera" and (m.carga > 0 or m.madeira > 0):
				largar_carga(m)
				m.sem_vaga = false
				m.estado = "livre"
				livres.append(m)
		for m in livres:
			if m.estado == "livre" and m.obra.is_empty():
				m.sem_tarefa = true
				if not voltar(m):
					m.esperar()
					m.tempo = PAUSA
		return
	vila.pedreiras.preencher()
	devolver_ao_campo(livres.filter(func(m): return m.oficio == Oficios.AGRICULTOR).size())
	chamar_parados()
	vila.creches.levar(livres)
	# 4B: criança não trabalha. Quem está à toa vai brincar perto de casa. 4C: o reprodutor também só passeia.
	var rodinha := 3
	for i in range(livres.size() - 1, -1, -1):
		var m := livres[i]
		if m.cuida != null:
			livres.remove_at(i)
			continue
		if m.crianca or m.oficio == Oficios.REPRODUTOR:
			livres.remove_at(i)
			if m.estado == "livre" and rodinha > 0:
				rodinha -= 1
				brincar(m)
	if livres.is_empty():
		liberar_parados_para_obras()
		return
	# 4A: primeiro cada um no seu ofício. Quem fica sem serviço ajuda junto com os livres.
	var equipes := {}
	for oficio in [Oficios.LIVRE] + Oficios.TODOS:
		var grupo: Array[Morador] = []
		equipes[oficio] = grupo
	for m in livres:
		equipes[m.oficio].append(m)
	vila.campos.recolher_pilhas(equipes[Oficios.AGRICULTOR])
	vila.campos.convocar(equipes[Oficios.AGRICULTOR])
	vila.campos.recolher_pilhas(equipes[Oficios.AGRICULTOR], true)
	for m in equipes[Oficios.CONSTRUTOR].duplicate():
		# Solto em cima de uma obra: vai pra ela, se ainda couber.
		if not m.obra_pedida.is_empty():
			if m.obra_pedida in vila.construcao.obras:
				var ele: Array[Morador] = [m]
				convocar_obras(ele, m.obra_pedida)
				if ele.is_empty():
					equipes[Oficios.CONSTRUTOR].erase(m)
			m.obra_pedida = {}
	convocar_obras(equipes[Oficios.CONSTRUTOR])
	if not equipes[Oficios.LENHADOR].is_empty():
		buscar_troncos(equipes[Oficios.LENHADOR], false)
		cortar_arvores(equipes[Oficios.LENHADOR], 1000)
	quebrar_pedra(equipes[Oficios.PEDREIRO])
	# 4F: o idoso à toa só junta pilha solta e traz o trigo de socorro.
	var ajudantes: Array[Morador] = []
	var idosos: Array[Morador] = []
	for oficio in equipes:
		for m in equipes[oficio]:
			(idosos if m.idoso else ajudantes).append(m)
	vila.campos.socorrer(ajudantes)
	vila.campos.socorrer(idosos)
	# Quem só carrega vai primeiro: sobra o livre, que também ergue.
	var levam: Array[Morador] = ajudantes.filter(so_carrega)
	var erguem: Array[Morador] = ajudantes.filter(func(m): return not so_carrega(m))
	convocar_obras(levam, {}, true, true)
	convocar_obras(erguem, {}, true)
	ajudantes = levam + erguem
	# 3ª revisão do GPT: obra que continuou sem equipe (o livre está longe e não alcança) chama um parado.
	liberar_parados_para_obras()
	if ajudantes.is_empty() and idosos.is_empty():
		return
	buscar_troncos(ajudantes, true)
	# Alternar para que a fila de madeira nunca monopolize as buscas.
	var tipos := ["madeira", "pedra"]
	if primeiro_tipo == "pedra":
		tipos.reverse()
	primeiro_tipo = tipos[1]
	for tipo in tipos:
		recolher_pilhas(ajudantes, tipo)
		recolher_pilhas(idosos, tipo)
	if relogio >= proxima_pedra_rara and falta_pedreiro() and not moradores.any(func(m): return m.oficio != Oficios.PEDREIRO and m.tipo == "pedra" and m.fonte in reservas) and buscar_pedra(ajudantes, 1) > 0:
		proxima_pedra_rara = relogio + DESCANSO_DO_CORTE_RARO
	if corte_raro and cortar_arvores(ajudantes, 1) > 0:
		proximo_corte_raro = relogio + DESCANSO_DO_CORTE_RARO
	colher_frutas(ajudantes + idosos)
	if falta_tentar:
		return
	var voltas := 6
	for m in ajudantes + idosos:
		if m.estado != "livre" or voltas <= 0:
			continue
		voltas -= 1
		if relogio - m.casa_falhou_em <= 60:
			iniciar_passeio(m)
			continue
		m.sem_tarefa = true
		if not voltar(m):
			m.esperar()
			m.tempo = PAUSA

# As frutas são serviço de quem está à toa, novo ou velho: depois de tudo, e só com lugar pra guardar.
func colher_frutas(gente: Array) -> void:
	var livres: Array[Morador] = []
	livres.assign(gente.filter(func(m): return m.oficio == Oficios.LIVRE and m.estado != "sair" and m.fonte == null and m.obra.is_empty() and m.campo == null))
	if livres.is_empty() or not vila.celeiros.aceita(vila.mata.FRUTAS):
		return
	for n in vila.mata.maduras():
		if livres.is_empty() or orcamento <= 0:
			return
		if barranco(Vector2i(plano(n.position).round())):
			continue
		var m := reservar(livres, n, n.position, "buscar")
		if m:
			m.tipo = "fruta"
			m.fonte = n
			ocupadas[n] = true

# Uma frutífera por vez, emendando nas de perto enquanto cabe nas costas.
func apanhar(m: Morador) -> void:
	var colhido: int = vila.mata.colher(m.fonte)
	if colhido > 0:
		m.trigo += colhido
		m.trigo_do_kit = false
		m.fruta = true
		mostrar_pacote(m)
	var outra: Node3D = vila.mata.proxima(m) if not noite and m.oficio == Oficios.LIVRE and not m.recolhido and m.trigo + vila.mata.FRUTAS <= vila.campos.CARGA and vila.celeiros.aceita(m.trigo + vila.mata.FRUTAS) else null
	if outra != null and ir(m, outra.position, "buscar", 1.0):
		m.fonte = outra
		return
	m.esperar()
	decidir(m)

func brincar(m: Morador) -> void:
	if iniciar_passeio(m):
		return
	m.sem_tarefa = true
	if not voltar(m):
		m.esperar()
		m.tempo = PAUSA

const CARGA_DE_PEDRA := 3

func fonte_ocupada(n: Node3D) -> bool:
	return n in ocupadas or n == vila.segurado or n == vila.tutu.carga or n == vila.tutu.arvore or (n in reservas and n == vila.tutu.ajuda.tarefa.get("fonte")) or n in vila.voos or n in vila.milagres.incendios

# Troncos no chão. Todos para o lenhador; para os outros, só o que fecha uma rua (desobstruir não é corte).
# Itens 5 e 24: só vira serviço com espaço pra guardar a madeira e depois de um tempo no chão (até lá é
# só obstáculo, os aldeões desviam).
func buscar_troncos(gente: Array[Morador], so_na_rua: bool) -> void:
	var lenha = vila.lenha
	if gente.is_empty() or espaco_madeira <= 0 or lenha.caidas.is_empty():
		return
	var centro: Vector3 = vila.patio_da_vila()
	var fila := []
	for n in lenha.caidas:
		var rua: bool = lenha.na_rua(n)
		if (rua or not so_na_rua) and not fonte_ocupada(n) and relogio - n.get_meta("caiu_em", -INF) >= CAIDA_VIRA_SERVICO:
			fila.append([not rua, n.position.distance_squared_to(centro), n])
	fila.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	for item in fila:
		if gente.is_empty() or espaco_madeira <= 0:
			return
		if orcamento <= 0:
			falta_tentar = true
			return
		var n: Node3D = item[2]
		var coletor := reservar(gente, n, n.position, "buscar")
		if coletor:
			coletor.tipo = "madeira"
			ocupadas[n] = true
			espaco_madeira -= mini(lenha.CARGA, lenha.rendimento(n))
			lenha.atribuir(coletor, n)

# Pilhas soltas, as do pátio primeiro (item 5: abriu vaga, elas voltam pro armazém). Cheio, ninguém junta.
func recolher_pilhas(gente: Array[Morador], tipo: String) -> void:
	var lenha = vila.lenha
	var espaco := espaco_madeira if tipo == "madeira" else espaco_pedra
	# Sem armazém não há pra onde levar: a pilha já está onde o construtor busca.
	if gente.is_empty() or espaco <= 0 or lenha.pilhas.is_empty() or vila.armazens.locais.is_empty():
		return
	var centro: Vector3 = vila.patio_da_vila()
	var fila := []
	for n in lenha.pilhas:
		if lenha.pilhas[n].tipo == tipo and lenha.pilhas[n].reservado < lenha.pilhas[n].quantidade and not fonte_ocupada(n):
			fila.append([0 if n.get_meta("patio", false) else (1 if lenha.na_rua(n) else 2), n.position.distance_squared_to(centro), n])
	fila.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	for item in fila:
		if gente.is_empty() or espaco <= 0:
			break
		if orcamento <= 0:
			falta_tentar = true
			break
		var n: Node3D = item[2]
		var coletor := reservar(gente, n, n.position, "buscar")
		if coletor:
			coletor.tipo = tipo
			lenha.atribuir(coletor, n, mini(CARGA_DE_PEDRA if tipo == "pedra" else lenha.CARGA, espaco))
			espaco -= coletor.saldo.reservas[coletor.get_instance_id()]
	if tipo == "madeira":
		espaco_madeira = espaco
	else:
		espaco_pedra = espaco

func fontes_livres(pedra: bool) -> Array[Node3D]:
	var lista: Array[Node3D] = []
	for n in reservas:
		if reservas[n] <= 0 or n.scene_file_path.ends_with("/pedra.glb") != pedra or n in vila.lenha.caidas or fonte_ocupada(n):
			continue
		var chave := n.get_instance_id()
		if tentativas.has(chave) and tentativas[chave].depois > relogio:
			continue
		lista.append(n)
	return lista

# Árvore ou pedra na encosta de rocha só quando não há outra: a subida conta como estes metros a mais.
const LONGE_NA_ENCOSTA := 200.0

# De cada fonte até o armazém que deve receber a carga: o mais perto dela com vaga, ou o mais perto se nenhum tem.
func voltas_das_fontes(fontes: Array[Node3D], tipo: String) -> Dictionary:
	var locais: Array = vila.armazens.locais.keys()
	var com_vaga := locais.filter(func(n): return vila.armazens.saldo(n, tipo).vagas() > 0)
	var destinos := PackedVector2Array((locais if com_vaga.is_empty() else com_vaga).map(func(n): return plano(n.position)))
	var voltas := {}
	for n in fontes:
		var p := plano(n.position)
		var menor := INF
		for q in destinos:
			menor = minf(menor, p.distance_squared_to(q))
		voltas[n] = (sqrt(menor) if menor < INF else 0.0) + (LONGE_NA_ENCOSTA if barranco(Vector2i(p.round())) else 0.0)
	return voltas

# A volta até o armazém pesa o dobro da ida: com peso igual, toda árvore no caminho entre a pessoa e o armazém empata,
# e quem está longe ainda corta a de longe.
const PESO_DA_VOLTA := 2.0

# A fonte de menor viagem pro primeiro da fila: dele até ela e dela até o armazém, pra as de perto da vila saírem antes
# (Jean, 25 dez). Só pela ida, quem já estava longe emendava uma árvore longe na outra. O trio mais perto dela compara
# as rotas (reservar).
func ir_a_fonte(gente: Array[Morador], fontes: Array[Node3D], voltas: Dictionary) -> Array:
	var p := plano(gente[0].corpo.position)
	var alvo: Node3D
	var menor := INF
	for n in fontes:
		var d: float = p.distance_to(plano(n.position)) + PESO_DA_VOLTA * voltas[n]
		if d < menor:
			menor = d
			alvo = n
	fontes.erase(alvo)
	var escolhido := reservar(gente, alvo, alvo.position, "buscar")
	if escolhido:
		escolhido.fonte = alvo
		ocupadas[alvo] = true
	elif tentativas.get(alvo.get_instance_id(), {rodadas = 0}).rodadas > 0:
		falta_tentar = true
	return [escolhido, alvo]

# O serviço do mineiro (Jean, 31 dez): quem tem vaga na pedreira só trabalha nela. Os de fora juntam as pilhas e quebram as
# pedras soltas da ilha; sem nenhuma, ajudam numa vaga sem dono.
func quebrar_pedra(gente: Array[Morador]) -> void:
	var fixos: Array[Morador] = gente.filter(func(m): return m.pedreira != null)
	var fora: Array[Morador] = gente.filter(func(m): return m.pedreira == null)
	vila.pedreiras.convocar(fixos)
	recolher_pilhas(fora, "pedra")
	buscar_pedra(fora)
	vila.pedreiras.convocar(fora, true)
	gente.assign(fixos + fora)

# O livre só busca pedra quando falta pedreiro: a vila não tem nenhum, ou os que tem não dão conta do que as obras ainda
# esperam e da reserva. Sem a reserva, dar o ofício ao primeiro deixaria a vila com menos pedra do que antes.
const RESERVA_DE_PEDRA := 12

func falta_pedreiro() -> bool:
	if not moradores.any(func(m): return m.oficio == Oficios.PEDREIRO):
		return true
	var pedem := RESERVA_DE_PEDRA
	for obra in vila.construcao.obras:
		if obra.has("custo"):
			pedem += obra.custo.get("pedra", 0) - obra.entregue.get("pedra", 0)
		elif vila.construcao.material_da_estrada(obra) == "pedra":
			for k in obra.trechos:
				pedem += int(vila.construcao.trecho_precisa_material(obra, k))
	for m in moradores:
		if m.frete.get("retirado", false) and m.frete.tipo == "pedra":
			pedem -= m.frete.qtd
		elif m.trecho >= 0 and m.material == "pedra":
			pedem -= m.madeira
	return pedem > vila.armazens.total("pedra")

func buscar_pedra(gente: Array[Morador], maximo := 1000) -> int:
	if gente.is_empty() or espaco_pedra <= 0:
		return 0
	var fontes := fontes_livres(true)
	var voltas := voltas_das_fontes(fontes, "pedra")
	var foram := 0
	while foram < maximo and not gente.is_empty() and espaco_pedra > 0 and not fontes.is_empty():
		if orcamento <= 0:
			falta_tentar = true
			return foram
		var m: Morador = ir_a_fonte(gente, fontes, voltas)[0]
		if m:
			m.tipo = "pedra"
			espaco_pedra -= CARGA_DE_PEDRA
			foram += 1
	return foram

# Árvores em pé. Devolve quantos foram cortar.
func cortar_arvores(gente: Array[Morador], maximo: int) -> int:
	if gente.is_empty() or espaco_madeira <= 0:
		return 0
	var fontes: Array[Node3D] = vila.mata.pra_cortar(fontes_livres(false))
	var voltas := voltas_das_fontes(fontes, "madeira")
	var foram := 0
	while not gente.is_empty() and espaco_madeira > 0 and foram < maximo and not fontes.is_empty():
		if orcamento <= 0:
			falta_tentar = true
			break
		var ida := ir_a_fonte(gente, fontes, voltas)
		var m: Morador = ida[0]
		if m:
			m.tipo = "madeira"
			m.meta_corte = mini(mini(espaco_madeira, vila.lenha.CARGA), vila.lenha.rendimento(ida[1]))
			espaco_madeira -= m.meta_corte
			foram += 1
	return foram

func plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

# Procurar um ponto acessível na borda do destino, nunca no interior do lote. Barranco só quando não há chão bom a
# FORA_DO_BARRANCO metros: a árvore no meio da encosta continua com acesso.
const FORA_DO_BARRANCO := 2
func perto(p: Vector2, minimo := 0.0, grade: AStarGrid2D = mapa, alcance := 16) -> Vector2i:
	var no_barranco = null
	for raio in range(alcance):
		if no_barranco != null and raio > FORA_DO_BARRANCO:
			return no_barranco
		for i in maxi(1, raio * 8):
			var q := Vector2i((p + Vector2.RIGHT.rotated(TAU*i/maxi(1, raio*8))*raio).round())
			if grade.is_in_boundsv(q) and not grade.is_point_solid(q) and p.distance_to(q) >= minimo:
				if not barranco(q):
					return q
				if no_barranco == null:
					no_barranco = q
	return no_barranco if no_barranco != null else Vector2i(999,999)

func ir(m: Morador, local: Vector3, estado: String, minimo := 0.0) -> bool:
	var caminho := calcular_rota(m.corpo.position, local, estado, minimo)
	if caminho.is_empty():
		return false
	iniciar_rota(m, caminho, local, estado)
	return true

# Quem está num pátio (pedreira ou creche) parte da boca dele; quem está na varanda do templo, do pé dos degraus.
func origem_da_rota(p: Vector3) -> Vector3:
	return vila.rezas.origem(vila.creches.origem(vila.pedreiras.origem(p)))

func calcular_rota(origem: Vector3, local: Vector3, estado: String, minimo: float) -> PackedVector2Array:
	var a := perto(plano(origem_da_rota(origem)))
	var b := perto(plano(local), minimo)
	if estado == "buscar" and Vector2(b).distance_to(plano(local)) > 2.5:
		return PackedVector2Array()
	if not mapa.is_in_boundsv(a) or not mapa.is_in_boundsv(b):
		return PackedVector2Array()
	if estado in ["fugir", "em_chamas"]:
		return emergencia.get_point_path(a, b)
	if estado == "passear":
		return rota_de_passeio(a, b)
	var direta := mapa.get_point_path(a, b)
	if estado in VAI_DIRETO or direta.size() < 8:
		return direta
	var pela_rua := rota_pela_rede(a, b, false)
	var de := plano(origem)
	if not pela_rua.is_empty() and comprimento_da_rota(pela_rua, de) <= comprimento_da_rota(direta, de) * DESVIO_ACEITO + DESVIO_FOLGA:
		return pela_rua
	return direta

# Passeio: destino na rede ligada à praça vai só pela rede. Destino nos arredores (ou quem começa
# longe da rua) vai pela rua até perto dele quando o desvio é aceitável, e pela grama no resto.
func rota_de_passeio(a: Vector2i, b: Vector2i) -> PackedVector2Array:
	atualizar_rede()
	if not vila.recanto.dentro(Vector2(b)) and conectados.has(perto(Vector2(b), 0.0, rede, 3)):
		var so_rua := rota_pela_rede(a, b, true)
		if not so_rua.is_empty():
			return so_rua
	var direta := mapa.get_point_path(a, b)
	if direta.size() < 8:
		return direta
	var pela_rua := rota_pela_rede(a, b, false, ALCANCE_PASSEIO)
	var de := Vector2(a)
	if not pela_rua.is_empty() and comprimento_da_rota(pela_rua, de) <= comprimento_da_rota(direta, de) * DESVIO_PASSEIO + FOLGA_PASSEIO:
		return pela_rua
	return direta

func comprimento_da_rota(rota: PackedVector2Array, de: Vector2) -> float:
	var total := 0.0
	for q in rota:
		total += de.distance_to(q)
		de = q
	return total

# Chega à rede pelo caminho mais curto, anda nela e (fora do passeio) sai perto do destino.
# Passeio: o destino já é um ponto da rede ligada à praça; sem rota pela rede, não vai.
func rota_pela_rede(a: Vector2i, b: Vector2i, so_rede: bool, alcance := ALCANCE_DA_REDE) -> PackedVector2Array:
	atualizar_rede()
	var vazio := PackedVector2Array()
	var ea := perto(Vector2(a), 0.0, rede, 16 if so_rede else alcance)
	var eb := perto(Vector2(b), 0.0, rede, 3 if so_rede else alcance)
	if not rede.is_in_boundsv(ea) or not rede.is_in_boundsv(eb) or ea == eb:
		return vazio
	if so_rede and not conectados.has(eb):
		return vazio
	var meio := rede.get_point_path(ea, eb)
	if meio.is_empty():
		return vazio
	var rota := PackedVector2Array()
	if ea != a:
		var ida := mapa.get_point_path(a, ea)
		if ida.is_empty():
			return vazio
		rota.append_array(ida.slice(0, ida.size() - 1))
	rota.append_array(meio)
	if eb != b and not so_rede:
		var fim := mapa.get_point_path(eb, b)
		if fim.is_empty():
			return vazio
		rota.append_array(fim.slice(1))
	return rota

func abrir_rede(p: Vector2i) -> void:
	celulas_rede[p] = true
	# Passeios e trechos pela rede usam a mesma preferência pelo centro da rua.
	rede.set_point_weight_scale(p, 30.0 if p in vila.lenha.bloqueios else mapa.get_point_weight_scale(p))
	if not mapa.is_point_solid(p):
		rede.set_point_solid(p, false)
	rede_suja = true

# Inundação a partir da praça (vizinhos dos 4 lados: é o mesmo que a grade alcança com as diagonais).
func atualizar_rede() -> void:
	if not rede_suja or rede.region.size == Vector2i.ZERO:
		return
	rede_suja = false
	conectados.clear()
	var fila: Array[Vector2i] = []
	for p in celulas_praca:
		if not rede.is_point_solid(p):
			conectados[p] = true
			fila.append(p)
	var i := 0
	while i < fila.size():
		var p := fila[i]
		i += 1
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = p + d
			if not conectados.has(q) and celulas_rede.has(q) and not rede.is_point_solid(q):
				conectados[q] = true
				fila.append(q)

func ligado_a_praca(q: Vector2) -> bool:
	var celula := Vector2i(q.round())
	if conectados.has(celula):
		return true
	var vizinha := perto(q, 0.0, rede, 3)
	return conectados.has(vizinha)

# Dentro da faixa de verdade (rua pronta, praça ou caminho da porta), não só numa célula tocada.
func pisa_na_rede(s: Vector2, folga := 0.0) -> bool:
	if vila.construcao.na_praca(s):
		return true
	for via in vias_da_celula.get(Vector2i(s.round()), []):
		if s.distance_to(Geometry2D.get_closest_point_to_segment(s, via.a, via.b)) <= via.raio - folga:
			return true
	return false

# R6: a grade dá rotas em 8 direções, em zigue-zague. Ao começar uma rota, os pontos intermediários
# que se enxergam em linha reta saem (uma vez por rota, não a cada quadro). A linha só vale se
# passar longe de células bloqueadas e dos lotes, então desvios e portas continuam iguais.
const OLHAR_ADIANTE := 6

func suavizar(caminho: PackedVector2Array, origem: Vector2, grade: AStarGrid2D = mapa) -> PackedVector2Array:
	if caminho.size() < 3:
		return caminho
	if grade != mapa:
		return encurtar(caminho, origem, grade, PackedByteArray())
	var ruas := PackedByteArray()
	ruas.resize(caminho.size())
	var puxado := caminho.duplicate()
	for i in caminho.size():
		var id := Vector2i(caminho[i].round())
		if celulas_rede.has(id):
			ruas[i] = 1
			puxado[i] = dentro_da_faixa(id)
	# O fim da rota é de quem pediu: porta, posto, banco.
	puxado[-1] = caminho[-1]
	# Quem já está na beira da rua não volta até o meio da célula dele antes de seguir.
	if ruas[0] == 0 and ruas[1] == 1 and linha_livre(origem, puxado[1], grade):
		puxado.remove_at(0)
		ruas.remove_at(0)
	# Segunda passada: com poucos pontos, a mesma conta enxerga a rua reta inteira.
	var curto := encurtar(puxado, origem, grade, ruas)
	if curto.size() < 3:
		return curto
	return esticar(encurtar(curto, origem, grade, na_rede(curto)), origem, grade)

func na_faixa(p: Vector2) -> bool:
	return celulas_rede.has(Vector2i(p.round())) or pisa_na_rede(p)

func na_rede(pontos: PackedVector2Array) -> PackedByteArray:
	var ruas := PackedByteArray()
	ruas.resize(pontos.size())
	for i in pontos.size():
		ruas[i] = int(na_faixa(pontos[i]))
	return ruas

# Puxa cada curva suave do meio da rua pra perto da reta entre a anterior e a seguinte, como um barbante esticado. Esquina
# fechada fica no meio da faixa: rente à quina de dentro, o corpo cortaria pela grama ao virar.
const CURVA_SUAVE := PI / 4
# O corpo vira em arco e passa uns centímetros por dentro da rota.
const FOLGA_AO_VIRAR := 0.15
func esticar(caminho: PackedVector2Array, origem: Vector2, grade: AStarGrid2D) -> PackedVector2Array:
	for i in caminho.size() - 1:
		var antes := origem if i == 0 else caminho[i - 1]
		var depois := caminho[i + 1]
		if not na_faixa(caminho[i]) or not na_faixa(antes) or not na_faixa(depois):
			continue
		if absf((caminho[i] - antes).angle_to(depois - caminho[i])) > CURVA_SUAVE:
			continue
		var reta := Geometry2D.get_closest_point_to_segment(caminho[i], antes, depois)
		for quanto in [0.75, 0.4]:
			var q: Vector2 = caminho[i].lerp(reta, quanto)
			if pisa_na_rede(q) and linha_livre(antes, q, grade, FOLGA_AO_VIRAR) and linha_livre(q, depois, grade, FOLGA_AO_VIRAR):
				caminho[i] = q
				break
	return caminho

# Jean, 28 dez: numa rua torta em relação à grade, os aldeões iam em zigue-zague. A rede abre células um pouco pra
# fora da faixa (RAIO_MINIMO_REDE) e, de uma delas, nenhuma linha reta "anda só na rua". O ponto vai pra dentro da faixa.
const FOLGA_DA_FAIXA := 0.35

func dentro_da_faixa(id: Vector2i) -> Vector2:
	var p := Vector2(id)
	if vila.construcao.na_praca(p):
		return p
	var melhor := p
	var sobra := INF
	for via in vias_da_celula.get(id, []):
		var eixo := Geometry2D.get_closest_point_to_segment(p, via.a, via.b)
		var falta: float = p.distance_to(eixo) - maxf(via.raio - FOLGA_DA_FAIXA, 0.0)
		if falta <= 0.0:
			return p
		if falta < sobra:
			sobra = falta
			melhor = p.move_toward(eixo, falta)
	return melhor

func encurtar(caminho: PackedVector2Array, origem: Vector2, grade: AStarGrid2D, ruas: PackedByteArray) -> PackedVector2Array:
	var saida := PackedVector2Array()
	var de := origem
	var i := 0
	while i < caminho.size():
		# Do mais longe para o mais perto: em campo aberto, um teste só por trecho.
		var melhor := i
		var limite := mini(caminho.size() - 1, i + OLHAR_ADIANTE)
		# Preservar a entrada e a saída da rua ao retirar o zigue-zague.
		if not ruas.is_empty():
			for k in range(i + 1, limite + 1):
				if ruas[k] != ruas[i]:
					limite = k - 1
					break
		for j in range(limite, i, -1):
			if linha_livre(de, caminho[j], grade):
				melhor = j
				break
		saida.append(caminho[melhor])
		de = caminho[melhor]
		i = melhor + 1
	return saida

# A grade já tem os lotes com FOLGA_LOTE de margem. Exigir chão livre dos dois lados de cada amostra mantém a linha
# longe deles, sem consultar os lotes um por um, e ainda deixa passar reto entre dois prédios tortos.
const VAO_DO_ALDEAO := 0.45

func linha_livre(a: Vector2, b: Vector2, grade: AStarGrid2D = mapa, folga := 0.0) -> bool:
	# Um trecho que começa e termina na rede não pode cortar pela grama: cada amostra fica dentro da faixa.
	var pela_rua := grade == mapa and na_faixa(a) and na_faixa(b)
	var passos := ceili(a.distance_to(b) / 0.4)
	var lado := a.direction_to(b).orthogonal() * VAO_DO_ALDEAO
	if not grade.is_in_boundsv(Vector2i((a + lado).round())) or not grade.is_in_boundsv(Vector2i((b + lado).round())) or not grade.is_in_boundsv(Vector2i((a - lado).round())) or not grade.is_in_boundsv(Vector2i((b - lado).round())):
		return false
	# Só corta por barranco quem já está nele ou vai pra ele.
	var evita := grade != rede and not barranco(Vector2i(a.round())) and not barranco(Vector2i(b.round()))
	for k in range(1, passos):
		var s := a.lerp(b, float(k) / passos)
		if pela_rua:
			if not pisa_na_rede(s, folga) or grade.is_point_solid(Vector2i(s.round())):
				return false
			# A rua já passa por fora dos lotes: ali não precisa de vão dos lados. Na praça precisa (totem, bancos).
			if not vila.construcao.na_praca(s):
				continue
		if grade.is_point_solid(Vector2i((s + lado).round())) or grade.is_point_solid(Vector2i((s - lado).round())):
			return false
		if evita and (barranco(Vector2i((s + lado).round())) or barranco(Vector2i((s - lado).round()))):
			return false
	return true

func iniciar_rota(m: Morador, caminho: PackedVector2Array, local: Vector3, estado: String) -> void:
	var p := plano(m.corpo.position)
	# Todo mundo, perto ou longe da câmera: quem saía de longe chegava à vista andando de célula em célula (28 dez).
	if estado != "em_chamas":
		caminho = suavizar(caminho, plano(origem_da_rota(m.corpo.position)), emergencia if estado == "fugir" else mapa)
	if not caminho.is_empty():
		caminho = vila.pedreiras.sair_do_patio(m.corpo.position) + vila.creches.sair_do_patio(m.corpo.position) + vila.rezas.descer(m.corpo.position) + caminho
	# Meia-volta: se a rota começa para trás, gira no lugar com passinhos antes de andar.
	if not caminho.is_empty() and p.distance_to(caminho[0]) > 0.3 and estado not in ["fugir", "em_chamas"]:
		var rumo := p.direction_to(caminho[0])
		m.girar_antes = absf(angle_difference(m.corpo.rotation.y, atan2(rumo.x, rumo.y))) > 2.0
	m.caminho = caminho
	m.cortada = false
	m.ultimo_ponto = p
	m.estado = estado
	m.alvo = local
	m.correndo = m.crianca and estado == "passear" and randf() < CHANCE_DE_CORRER
	m.sem_progresso = 0
	m.retomando = false
	m.pontos_restantes = caminho.size()
	m.distancia_restante = INF
	m.animar("Man_Run" if estado in ["fugir", "em_chamas"] else "Man_Walk")

# Fé por segundo de quem está rezando (Jean, 25 dez: o templo, que agora é construído, passou a ser o que mais rende).
const FE_NO_TEMPLO := 0.30
# Equilíbrio aprovado pelo Jean em 27 dez (ideias/26): cada reza rende inteiro até VILA_INTEIRA moradores e depois cai com
# a raiz do tamanho da vila. A vila maior sempre junta mais fé que a menor, só que cada vez menos por pessoa.
const VILA_INTEIRA := 40.0
# Sem rezar, a vila junta devagar e só até FE_PARADA_ATE (dois milagres): cobre o começo e quem perdeu o templo.
const FE_PARADA := 0.5 / 60.0
const FE_PARADA_GENTE := 16
const FE_PARADA_ATE := 80.0
# Quanto cabe guardado. Missão e porte da vila entram inteiros, e quem já tem mais não perde nada.
const FE_SEM_TEMPLO := 120.0
const FE_COM_TEMPLO := 400.0
const FE_POR_SANTUARIO := 100.0

func rendimento_da_reza() -> float:
	return minf(1.0, sqrt(VILA_INTEIRA / maxf(1.0, moradores.size())))

func limite_de_fe() -> float:
	var predios: Array = vila.construcao.prontos.values()
	return (FE_COM_TEMPLO if vila.templo != null else FE_SEM_TEMPLO) + FE_POR_SANTUARIO * (predios.count("Santuário") + predios.count("Totem"))

func juntar_fe(quanto: float, ate: float) -> void:
	fe = maxf(fe, minf(fe + quanto, ate))

# Há onde rezar? Na Árvore dos Desejos ninguém reza.
func tem_oracao() -> bool:
	return vila.templo != null

func lugar_de_oracao(p: Vector3) -> bool:
	return tem_oracao() and vila.templo.position == p

# Quem tem trabalho (ou cuida da creche) não larga ele pra rezar (Jean, 29 dez): gastava de 12 a 25% do dia nisso. Rezam os livres, os idosos
# sem ofício e os reprodutores.
func reza(m: Morador) -> bool:
	return not m.crianca and m.cuida == null and m.oficio in [Oficios.LIVRE, Oficios.REPRODUTOR]

func rezar_perto(m: Morador) -> bool:
	if not reza(m) or not tem_oracao():
		return false
	var de := frente_da_casa(m) if m.estado == "em_casa" else m.corpo.position
	var local: Vector3 = vila.rezas.destino(m, de)
	var rota := calcular_rota(de, local, "templo", 0.0)
	if rota.is_empty():
		return false
	if m.estado == "em_casa":
		sair_para(m, rota, vila.templo.position, "templo")
	else:
		iniciar_rota(m, rota, vila.templo.position, "templo")
	return true

# `do_tutu`: o fogo dele nunca pega em criança nem em grávida; elas só olham.
func assustar(centro: Vector2, do_tutu := false) -> void:
	# B5.1: quem leva o fogo em cheio sai correndo pegando fogo. Quem está perto para e olha, sem fugir.
	var olhar_para := centro
	var perto := moradores.filter(func(m): return m.corpo.visible and centro.distance_to(plano(m.corpo.position)) < 11 \
		and m.corpo != vila.tutu.carga and m.corpo != vila.segurado and m.corpo not in vila.voos)
	for m in perto:
		var longe := centro.distance_to(plano(m.corpo.position))
		if longe < vila.vida.RAIO_DO_FOGO and not (do_tutu and (m.crianca or m.gravida_ate >= 0.0)):
			# Caído, a bola machuca e ele segue no chão. Já em chamas, a correria e a queimadura recomeçam.
			if m.estado == "em_chamas":
				m.tempo = randf_range(4, 6)
			elif m.estado != "caido":
				pegar_fogo(m)
			olhar_para = plano(m.corpo.position)
			vila.vida.levar_fogo(m, longe, do_tutu, m.estado == "em_chamas")
	for m in perto:
		if m.estado in ["em_chamas", "caido"] or m.vital.morto:
			continue
		m.esperar()
		m.estado = "olhar"
		m.tempo = randf_range(2, 3.5)
		var frente := olhar_para - plano(m.corpo.position)
		if frente.length() > 0.1:
			m.corpo.rotation.y = atan2(frente.x, frente.y)

# Pânico de 4 a 6 s. Com poço ou água a até 14 m, corre para lá e apaga ao chegar.
func pegar_fogo(m: Morador) -> void:
	m.esperar()
	m.chamas = vila.milagres.chamas_de_pessoa(m.corpo)
	m.estado = "em_chamas"
	m.tempo = randf_range(4, 6)
	m.para_agua = false
	var agua = agua_perto(m.corpo.position)
	if agua != null and ir(m, agua, "em_chamas"):
		m.para_agua = true
	else:
		correr_em_panico(m)

# Medo alto (animo.gd): quem está à toa corre uns passos pra longe da mão. Quem trabalha só treme (animacao_aldeao.gd). `mao` é
# o ponto de onde ele foge: também serve pro Tutu, com medo dele (tutu_vida.gd).
const PARADO_A_TOA := ["espera", "livre", "passear", "passeio_pausa", "ir_creche", "creche"]
func correr_da_mao(m: Morador, mao: Vector2) -> bool:
	if m.estado not in PARADO_A_TOA or m.fonte or m.campo or not m.obra.is_empty() or m.carga > 0 or m.madeira > 0 or m.trigo > 0 \
			or m.dormindo or m.gravida_ate >= 0.0 or m.cambaleio > 0 or m.corpo == vila.segurado or m.corpo == vila.tutu.carga or m.corpo in vila.voos:
		return false
	var p := plano(m.corpo.position)
	var longe := mao.direction_to(p) if mao.distance_to(p) > 0.05 else Vector2.RIGHT.rotated(randf() * TAU)
	for desvio in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var q := p + longe.rotated(desvio) * randf_range(5.0, 7.0)
		var solo = vila.solo_em(Vector3(q.x, 0, q.y))
		if solo == null or solo.y < 0.8:
			continue
		var caminho := calcular_rota(m.corpo.position, solo, "fugir", 0.0)
		if caminho.is_empty():
			continue
		m.esperar()
		iniciar_rota(m, caminho, solo, "fugir")
		m.tempo = 3.0
		return true
	return false

func agua_perto(origem: Vector3) -> Variant:
	var p := plano(origem)
	var melhor = null
	var menor := 14.0
	var poco: Node3D = vila.poco
	if poco and p.distance_to(plano(poco.position)) < menor:
		menor = p.distance_to(plano(poco.position))
		melhor = poco.position
	# A água mais perto, procurada uma vez só, ao pegar fogo.
	for i in 12:
		var direcao := Vector2.RIGHT.rotated(TAU * i / 12)
		var seco := p
		for passo in range(2, 15, 2):
			var q := p + direcao * passo
			if passo >= menor:
				break
			var solo = vila.solo_em(Vector3(q.x, 0, q.y))
			if solo == null or solo.y < 0.8:
				menor = passo
				var chao = vila.solo_em(Vector3(seco.x, 0, seco.y))
				melhor = chao if chao != null else Vector3(seco.x, 0, seco.y)
				break
			seco = q
	return melhor

func correr_em_panico(m: Morador) -> void:
	for tentativa in 6:
		var destino := plano(m.corpo.position) + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(6, 10)
		var solo = vila.solo_em(Vector3(destino.x, 0, destino.y))
		if solo != null and solo.y >= 0.8 and ir(m, solo, "em_chamas"):
			return
	# Sem rota agora: corre no lugar e tenta de novo daqui a pouco, sem procurar a cada quadro.
	m.estado = "em_chamas"
	m.sem_progresso = 0.5
	m.animar("Man_Run", 1.3)

func apagar_fogo(m: Morador) -> void:
	if m.estado != "em_chamas":
		return
	vila.milagres.fumacinha(m.corpo)
	m.esperar()
	m.tempo = randf_range(0.5, 1.5)

func atualizar_chamas(m: Morador, dt: float) -> void:
	m.tempo -= dt
	if m.tempo <= 0:
		apagar_fogo(m)
		return
	if not m.caminho.is_empty():
		andar(m, dt)
	elif m.para_agua:
		apagar_fogo(m)
	else:
		m.sem_progresso -= dt
		if m.sem_progresso <= 0:
			correr_em_panico(m)

# B5 · Arremessado pela mão ou pelo Tutu: cai, desliza conforme a força, para e levanta.
# Só os aldeões caídos gastam um raio por quadro, e só enquanto deslizam.
const QUEDA_MINIMA := 9.0
const ATRITO_QUEDA := 5.0

func derrubar(m: Morador, impacto: Vector3) -> bool:
	var h := Vector2(impacto.x, impacto.z)
	var forca := maxf(h.length(), -impacto.y)
	if forca < QUEDA_MINIMA:
		return false
	m.esperar()
	m.estado = "caido"
	# Item 23: a queda sempre começa em cima da superfície, mesmo se o voo terminou dentro dela.
	var superficie = vila.relevo.pisar_em(m.corpo.position)
	m.chao_queda = superficie if superficie != null and superficie.y > m.corpo.position.y - 3.0 else m.corpo.position
	var frente := h.normalized() if h.length() > 0.5 else Vector2(sin(m.corpo.rotation.y), cos(m.corpo.rotation.y))
	m.corpo.rotation = Vector3(0, atan2(frente.x, frente.y), 0)
	# A queda vira o corpo para o lado do tranco. A caixa dele gira junto e pode passar a encostar num lote
	# que não encostava (casas coladas na rua, item 1): acomoda de novo. Vale pra mão, Tutu e pedra.
	# Só lotes: a pedra que acabou de acertar ele ainda está ali e não conta.
	var corpo_aqui: Rect2 = vila.area(m.corpo, m.corpo.position)
	if vila.fixos.any(func(f: Rect2): return vila.bate_no_lote(f, corpo_aqui, true)):
		vila.acomodar(m.corpo, m.corpo.position)
		m.chao_queda = m.corpo.position
	m.deslize = frente * minf(h.length() * 0.22, 4.0)
	m.repique = minf(2.8, -impacto.y * 0.19) if impacto.y < -6 else 0.0
	m.altura_repique = 0.0
	cair(m, forca)
	m.tempo = forca
	return true

# Item 27: pedrada fraca. O corpo balança pro lado do tranco e volta, parado no lugar (sem andar sem
# a animação), e depois ele segue o que fazia.
const CAMBALEIO := 0.7
func cambalear(m: Morador, impacto: Vector3) -> void:
	if m.cambaleio > 0 or m.estado in ["caido", "suspenso", "em_chamas"]:
		return
	m.cambaleio = CAMBALEIO
	m.velocidade = 0.0
	m.tranco = Vector2(impacto.x, impacto.z).normalized()
	if m.tranco.is_zero_approx():
		m.tranco = Vector2(sin(m.corpo.rotation.y), cos(m.corpo.rotation.y))
	m.anim_antes = m.player.current_animation
	m.ritmo_antes = m.player.speed_scale
	m.animar("Man_Idle")

func atualizar_cambaleio(m: Morador, dt: float) -> void:
	m.cambaleio -= dt
	var c := m.corpo
	if m.cambaleio <= 0:
		m.cambaleio = 0.0
		c.rotation.x = 0.0
		c.rotation.z = 0.0
		# Andando, o próximo passo já volta a animação de andar.
		if m.caminho.is_empty() and m.anim_antes != "":
			m.animar(m.anim_antes, m.ritmo_antes)
		return
	var t := 1.0 - m.cambaleio / CAMBALEIO
	var angulo := 0.32 * sin(t * PI * 2.5) * (1.0 - t)
	# Tranco no espaço do corpo: para a frente inclina em x, para o lado em z.
	var frente := Vector2(sin(c.rotation.y), cos(c.rotation.y))
	var direita := Vector2(cos(c.rotation.y), -sin(c.rotation.y))
	c.rotation.x = angulo * m.tranco.dot(frente)
	c.rotation.z = -angulo * m.tranco.dot(direita)

func cair(m: Morador, forca: float) -> void:
	m.etapa = "cair"
	m.corpo.rotation.x = 0
	m.animar("Man_Death", 1.2)
	var player: AnimationPlayer = m.corpo.get_node("AnimationPlayer")
	player.seek(1.15, true)
	# Meio segundo até deitar e um descanso no chão que cresce com o tranco.
	m.tempo_etapa = 0.45 + clampf(0.5 + forca * 0.012, 0.5, 1.3)

func atualizar_queda(m: Morador, dt: float) -> void:
	if m.deslize != Vector2.ZERO:
		var alvo := plano(m.chao_queda) + m.deslize * dt
		var solo = vila.relevo.pisar_em(Vector3(alvo.x, 0, alvo.y))
		# O deslize para antes de o corpo em pé (a área dele, como no pouso) encostar num lote. Com o centro só,
		# ele parava com a beira dentro do lote de uma casa colada na rua (item 1).
		var em_pe := Transform3D(Basis(Vector3.UP, m.corpo.rotation.y).scaled(m.corpo.scale), Vector3(alvo.x, 0, alvo.y))
		var corpo_la: Rect2 = vila.projecao(em_pe * vila.caixas.get(m.corpo, AABB()))
		if solo == null or solo.y < 0.8 or solo.y - m.chao_queda.y > 0.5 or vila.fixos.any(func(f: Rect2): return f.intersects(corpo_la) and (not vila.lote_aberto(f) or vila.bate_no_lote(f, corpo_la, true))):
			m.deslize = Vector2.ZERO
		else:
			m.chao_queda = solo
			m.deslize = m.deslize.move_toward(Vector2.ZERO, ATRITO_QUEDA * dt)
	var c := m.corpo
	match m.etapa:
		"cair":
			m.tempo_etapa -= dt
			if m.tempo_etapa <= 0:
				m.etapa = "levantar"
				m.tempo_etapa = 0.8
				var player: AnimationPlayer = c.get_node("AnimationPlayer")
				player.speed_scale = 1
				player.play("Man_Standing", 0.45)
		"levantar":
			m.tempo_etapa -= dt
			if m.tempo_etapa <= 0:
				m.esperar()
				return
	if m.repique > 0 or m.altura_repique > 0:
		m.altura_repique += m.repique * dt
		m.repique -= 30 * dt
		if m.altura_repique <= 0:
			m.altura_repique = 0.0
			m.repique = 0.0
	# A animação deita o esqueleto. A raiz só acompanha o relevo e o repique.
	c.position = m.chao_queda + Vector3.UP * (m.altura_repique + deitar_na_encosta(m, dt))

# Item 23 (21 dez): deitado, o corpo (uns 4,3 unidades do modelo, da raiz à cabeça, para a frente)
# inclina com o declive e sobe o que precisar para nada entrar no morro. Ao levantar, volta aos poucos.
const CORPO_DEITADO := 4.3
func deitar_na_encosta(m: Morador, dt: float) -> float:
	var c := m.corpo
	var peso := 1.0 if m.etapa == "cair" else clampf(m.tempo_etapa / 0.8, 0.0, 1.0)
	var alvo := Vector3(0, c.rotation.y, 0)
	var erguer := 0.0
	if peso > 0:
		var comp := CORPO_DEITADO * c.scale.z
		var frente := Vector3(sin(c.rotation.y), 0, cos(c.rotation.y))
		var lado := Vector3(cos(c.rotation.y), 0, -sin(c.rotation.y))
		var base := m.chao_queda
		var cabeca = vila.relevo.pisar_em(base + frente * comp)
		var meio = vila.relevo.pisar_em(base + frente * comp * 0.5)
		var direita = vila.relevo.pisar_em(base + frente * comp * 0.5 + lado * 0.5)
		var esquerda = vila.relevo.pisar_em(base + frente * comp * 0.5 - lado * 0.5)
		var h_cabeca: float = cabeca.y if cabeca != null else base.y
		var inclinacao := clampf(atan2(h_cabeca - base.y, comp), -0.9, 0.9)
		var rolagem := 0.0
		if direita != null and esquerda != null:
			rolagem = clampf(atan2(direita.y - esquerda.y, 1.0), -0.6, 0.6)
		# No plano, quase sem declive, o corpo fica exatamente como antes (sem tremer).
		if absf(inclinacao) < 0.1:
			inclinacao = 0.0
		if absf(rolagem) < 0.1:
			rolagem = 0.0
		alvo.x = -inclinacao * peso
		alvo.z = rolagem * peso
		# O corpo segue a reta da raiz à cabeça; uma lombada no meio empurra para cima.
		var reta := (base.y + h_cabeca) * 0.5
		var h_meio: float = meio.y if meio != null else reta
		if direita != null and esquerda != null:
			h_meio = maxf(h_meio, (direita.y + esquerda.y) * 0.5)
		erguer = maxf(0.0, h_meio - reta) * peso
	var suave := 1.0 - exp(-14.0 * dt)
	c.rotation.x = lerp_angle(c.rotation.x, alvo.x, suave)
	c.rotation.z = lerp_angle(c.rotation.z, alvo.z, suave)
	return erguer


# Avançar a partir da projeção sem percorrer a rota quando o alvo ainda está no trecho.
func alvo_na_rota(m: Morador, base: Vector2, alcance: float) -> Vector2:
	var fim := m.caminho[0]
	if base.distance_to(fim) >= alcance:
		return base.move_toward(fim, alcance)
	if m.caminho.size() == 1:
		return fim
	return ponto_adiante(m.caminho, base, alcance)

# Ponto à distância `alcance` ao longo da rota, a partir de p. Se a rota acaba antes, o fim dela.
func ponto_adiante(caminho: PackedVector2Array, p: Vector2, alcance: float) -> Vector2:
	var de := p
	for ponto in caminho:
		var trecho := de.distance_to(ponto)
		if trecho >= alcance:
			return de.move_toward(ponto, alcance)
		alcance -= trecho
		de = ponto
	return de

func posto_de_obra(obra: Dictionary, i: int) -> Vector3:
	var raio: float = vila.construcao.fichas[obra.tipo].raio_mundo() * sqrt(2.0) + 0.9 * Escala.ALDEAO
	var n := maxi(3, vila.construcao.fichas[obra.tipo].construtores)
	# Quem passa da equipe (carregadores, 4A) fica entre dois postos.
	var angulo: float = obra.modelo.rotation.y + TAU*(i + (0.5 if i >= n else 0.0))/n + 0.4
	return obra.alvo + Vector3(sin(angulo),0,cos(angulo))*raio

# Estrada: cada aldeão fica ao lado do seu trecho, alternando o lado da rua.
# Revisão do GPTÉCO (22 dez, save do Jean): o posto ao lado do trecho caiu numa ilhota cercada por quatro
# casas. O perto() achava uma célula livre ali, mas sem rota pra lugar nenhum, e a obra mostrava "Falta
# madeira" pra sempre. Agora vale o primeiro com acesso entre o lado de costume, o lado oposto e o meio do
# trecho (todos perto o bastante pra trabalhar). Sem nenhum, devolve null: o trecho fica "Sem acesso".
# Guardado por alguns segundos por trecho (casa nova pode fechar ou abrir o acesso).
const RECONFERIR_POSTO := 8.0

func posto_de_trecho(obra: Dictionary, k: int) -> Variant:
	var guardados: Dictionary = obra.get_or_add("postos", {})
	var guardado = guardados.get(k)
	if guardado != null and relogio - guardado[1] < RECONFERIR_POSTO:
		return guardado[0]
	var c = vila.construcao
	var comprimento: float = c.comprimento_da_trilha(obra.trilha)
	var ponto: Array = c.ponto_da_trilha(obra.trilha, c.meio_do_trecho(obra, k, comprimento)/maxf(comprimento,0.001))
	var lado := 1.8 if k % 2 == 0 else -1.8
	var achado = null
	for desvio in [lado, -lado, 0.0]:
		var p: Vector2 = ponto[0] + ponto[1].orthogonal() * desvio
		if posto_acessivel(p):
			achado = Vector3(p.x,0,p.y)
			break
	guardados[k] = [achado, relogio]
	return achado

# A célula livre mais perto do ponto fica a até 3 m dele (o mesmo limite de suprimentos.fonte) e tem
# rota até a praça, que liga a vila inteira.
func posto_acessivel(p: Vector2) -> bool:
	var a := perto(p)
	return mapa.is_in_boundsv(a) and Vector2(a).distance_to(p) <= 3 and celula_acessivel(a)

func celula_acessivel(a: Vector2i) -> bool:
	var praca := perto(vila.cidade.praca.centro)
	return mapa.is_in_boundsv(praca) and not mapa.get_id_path(a, praca).is_empty()

# Primeiro trecho por terminar, sem ninguém e com posto acessível: [trecho, posto]. Se sobraram trechos e
# nenhum tem acesso, a obra mostra "Sem acesso" (só quando não há equipe nela).
func trecho_com_acesso(obra: Dictionary, ocupados: Array, sem_equipe: bool) -> Array:
	var c = vila.construcao
	var bloqueados := 0
	for k in obra.trechos:
		if obra.feitos[k] >= c.TRABALHO_TRECHO - 0.0001 or k in ocupados:
			continue
		var posto = posto_de_trecho(obra, k)
		if posto != null:
			if obra.get("sem_acesso", false):
				obra.sem_acesso = false
				obra.parada = false
				c.conferir(obra)
			return [k, posto]
		bloqueados += 1
	if bloqueados > 0 and sem_equipe and not obra.get("sem_acesso", false):
		obra.sem_acesso = true
		obra.parada = true
		c.conferir(obra)
	return [-1, null]

# Pra quem só carrega: o primeiro trecho sem material que os outros já não vão servir com o que levam: [trecho, posto].
func trecho_pra_levar(obra: Dictionary, outros: Array) -> Array:
	var servidos := 0
	for m in outros:
		servidos += m.madeira + m.frete.get("qtd", 0)
	for k in obra.trechos:
		if not vila.construcao.trecho_precisa_material(obra, k):
			continue
		servidos -= 1
		if servidos >= 0 or outros.any(func(m): return m.trecho == k):
			continue
		var posto = posto_de_trecho(obra, k)
		if posto != null:
			return [k, posto]
	return [-1, null]

# Com o material nas costas, segue pro próximo trecho que precisa dele.
func levar_a_trecho(m: Morador, obra: Dictionary) -> bool:
	if m.madeira < 1:
		return false
	var achado := trecho_pra_levar(obra, moradores.filter(func(outro): return outro != m and outro.obra == obra))
	if achado[0] < 0 or not ir(m, achado[1], "canteiro"):
		return false
	m.obra = obra
	m.trecho = achado[0]
	return true

const EQUIPE_ESTRADA = 3
# Item 18: cada construtor a mais rende menos que o anterior (1º 100%, 2º +80%, 3º +60%, 4º +40%).
# Números provisórios; os finais saem no balanceamento da Alpha junto com o ritmo (item 16).
const GANHO_POR_CONSTRUTOR := [1.0, 0.8, 0.6, 0.4]

# Parte de cada um: o rendimento da equipe que está construindo agora dividido por quantos são.
# Contado uma vez por passo do relógio para cada obra.
func ritmo_da_equipe(obra: Dictionary) -> float:
	if obra.get("ritmo_em", -1.0) != relogio:
		var n := 0
		var equipe := []
		obra.ajudante = 0
		for outro in moradores:
			if outro.obra == obra:
				equipe.append(outro)
				if outro.estado == "construir":
					if construtor(outro):
						n += 1
					elif obra.ajudante == 0 and not so_carrega(outro):
						obra.ajudante = outro.get_instance_id()
		obra.no_posto = n
		obra.carga_longe = vila.suprimentos.proxima_carga(equipe) > CARGA_PERTO * 1.5
		n = maxi(n, 1)
		var soma := 0.0
		for i in n:
			soma += GANHO_POR_CONSTRUTOR[mini(i, GANHO_POR_CONSTRUTOR.size() - 1)]
		obra.ritmo_em = relogio
		obra.ritmo = soma / n
	return obra.ritmo

# Pega o primeiro trecho livre da estrada. Se ele precisa de madeira e o aldeão não tem, passa no armazém antes.
# 4A: o ajudante sai quando a obra já tem quem construa; quem só carrega, sempre.
func dispensado(m: Morador, obra: Dictionary) -> bool:
	if m.idoso or so_carrega(m):
		return true
	return moradores.any(func(outro): return outro != m and outro.obra == obra and outro.estado == "construir")

func pegar_trecho(m: Morador, obra: Dictionary) -> bool:
	var c = vila.construcao
	if plano(m.corpo.position).distance_to(plano(obra.alvo)) >= 140:
		return false
	if m.idoso:
		return false
	if so_carrega(m):
		return levar_a_trecho(m, obra)
	var equipe := moradores.filter(func(outro): return outro != m and outro.obra == obra)
	var erguem := equipe.filter(func(outro): return not so_carrega(outro)).size()
	if erguem >= EQUIPE_ESTRADA or (not construtor(m) and erguem > 0):
		return false
	var achado := trecho_com_acesso(obra, equipe.map(func(outro): return outro.trecho), equipe.is_empty())
	var k: int = achado[0]
	if k < 0:
		return false
	if c.trecho_precisa_material(obra, k) and m.madeira < 1:
		var pedido: Dictionary = vila.suprimentos.pedido_estrada(obra,equipe,achado[1],devido_antes_de(obra))
		if pedido.is_empty():
			if equipe.is_empty():
				obra.parada = true
				c.conferir(obra)
			return false
		# Rota do próprio aldeão até a madeira falhou: problema dele, não falta de madeira.
		if not ir(m,pedido.n.position,"madeira_obra"):
			return false
		vila.suprimentos.reservar(m,pedido)
	elif not ir(m, achado[1], "canteiro"):
		return false
	m.obra = obra
	m.trecho = k
	return true

func mostrar_pacote(m: Morador) -> void:
	var itens := m.carga if m.carga > 0 else m.madeira
	var tipo := m.leva()
	if m.frete.get("retirado",false):
		itens = m.frete.qtd
		tipo = m.frete.tipo
	if m.trigo > 0:
		var campos := preload("res://campos.gd")
		itens = ceili(float(m.trigo) / campos.POR_FEIXE)
		tipo = "fruta" if m.fruta else "trigo"
	Gestos.carregar(m, tipo, itens)

# Trabalho na estrada: só no trecho dele. Terminou, segue pro próximo livre.
func construir_estrada(m: Morador, dt: float) -> void:
	var c = vila.construcao
	var obra := m.obra
	var k := m.trecho
	if not obra.pagos[k]:
		if c.trecho_precisa_material(obra, k):
			if m.madeira < 1:
				m.esperar()
				return
			m.madeira -= 1
			mostrar_pacote(m)
		c.pagar_trecho(obra, k)
	if so_carrega(m):
		m.trecho = -1
		if not levar_a_trecho(m, obra):
			m.esperar()
		return
	Gestos.trabalhar(m, dt, folego(m))
	var taxa := folego_na_obra(m) * (1.0 if construtor(m) else Oficios.RITMO_DO_AJUDANTE)
	var avanco: float = c.trabalhar_trecho(obra, k, dt * taxa, m.corpo.position)
	if noite:
		turno.registrar(m, avanco / taxa)
	if avanco <= 0.0 and obra.feitos[k] < c.TRABALHO_TRECHO:
		# Ficou longe do trecho (desvio no caminho): chega mais perto.
		if not ir(m, c.alvo_do_trecho(obra, k), "canteiro") or m.caminho.size() <= 1:
			m.esperar()
		return
	if obra.feitos[k] < c.TRABALHO_TRECHO:
		return
	if obra not in c.obras:
		m.esperar()
		return
	m.trecho = -1
	if not pegar_trecho(m, obra):
		m.esperar()

func oracao_cheia() -> bool:
	var vagas := ceili(moradores.size() * 0.28)
	for outro in moradores:
		if outro.estado in ["templo", "subir", "rezar"]:
			vagas -= 1
			if vagas <= 0:
				return true
	return false

func decidir(m: Morador) -> void:
	if m.trigo > 0:
		vila.celeiros.despachar(m)
		return
	if m.recolhido:
		# 4E: solto num trabalho ou no fim de uma viagem, primeiro dorme. 4F: ou vai pra casa morrer.
		m.recem = false
		vila.sono.recolher(m)
		return
	if m.carga > 0:
		vila.armazens.despachar(m)
		return
	if m.madeira > 0:
		# Sobrou material da estrada: devolve no armazém.
		vila.armazens.despachar(m)
		return
	if m.recem:
		m.recem = false
		m.estado = "livre"
		return
	# A primeira reza da vila sai na hora, sem esperar o sorteio.
	if not noite and reza(m) and tem_oracao() and not oracao_cheia() and (randf() < 0.22 or m.viagens >= 2 or not moradores.any(func(o): return o.ja_rezou)):
		if rezar_perto(m):
			m.ja_rezou = true
			m.viagens = 0
			return
	m.estado = "livre"

# Cada ponto vencido renova o prazo. Uma viagem longa pode levar quanto
# precisar, mas quem não avança perde a vaga para outro morador.
func expirou(m: Morador, dt: float) -> bool:
	var distancia := INF if m.caminho.is_empty() else plano(m.corpo.position).distance_to(m.caminho[0])
	if m.caminho.size() < m.pontos_restantes or distancia < m.distancia_restante - 0.05:
		m.pontos_restantes = m.caminho.size()
		m.distancia_restante = distancia
		m.sem_progresso = 0
	else:
		# Com fome ou mancando o passo é mais curto: o prazo estica junto.
		m.sem_progresso += dt * folego(m) * (vila.vida.PASSO_MANCO if m.vital.manco else 1.0)
	# Uma curva muito fechada pode fazer o alvo voltar ao próprio aldeão.
	# Refazer uma vez até o destino já reservado, sem renovar o prazo.
	if m.sem_progresso >= 1.5 and not m.retomando and not m.caminho.is_empty() and m.estado not in ["entrar", "sair", "encostar", "patio_creche", "subir"] and not vila.rezas.dentro(m.corpo.position) and vila.pedreiras.dentro(m.corpo.position) == null and vila.creches.dentro(m.corpo.position) == null:
		m.retomando = true
		var fim := Vector2i(m.caminho[-1].round())
		var de := perto(plano(m.corpo.position))
		if mapa.is_in_boundsv(de) and mapa.is_in_boundsv(fim):
			var nova := rota_de_passeio(de, fim) if m.estado == "passear" else mapa.get_point_path(de, fim)
			if not nova.is_empty():
				m.caminho = nova
				m.pontos_restantes = nova.size()
				m.distancia_restante = plano(m.corpo.position).distance_to(nova[0])
				m.girar_antes = false
	if m.sem_progresso < PAUSA:
		return false
	m.esperar()
	m.disponivel_em = relogio + PAUSA
	return true

# Escala B: o passo encolhe junto com o aldeão (mesma cadência, passada menor).
func velocidade_alvo(estado: String, piso: String) -> float:
	return velocidade_base(estado, piso) * Escala.ALDEAO

# 4D: quanto a pessoa rende com a fome da vila, andando e trabalhando (celeiros.ritmo). O agricultor plantando,
# colhendo ou entregando não perde nada: é ele quem tira a vila da fome. O livre que traz os 4 de socorro também não.
var ritmo_da_vila := 1.0
# 4E: o cansaço da própria pessoa (sono.gd) vale pra todos. 4F: a idade também. Os três juntos nunca passam de 40%.
# Felicidade e medo (animo.gd) entram no `animo` e também não furam o piso.
func folego(m: Morador, animo: float = vila.animo.ritmo) -> float:
	var proprio := m.vigor * Velhice.RITMO if m.idoso else m.vigor
	if ritmo_da_vila >= 1.0 or m.socorro or (m.oficio == Oficios.AGRICULTOR and (m.campo != null or m.trigo > 0 or (m.saldo != null and m.saldo.tipo == "trigo"))):
		return proprio * animo
	return maxf(Sono.PISO, ritmo_da_vila * proprio * animo)

# Erguendo (a obra, não o caminho até ela), o bônus é o da obra no lugar do comum.
func folego_na_obra(m: Morador) -> float:
	return folego(m, vila.animo.ritmo_da_obra) * vila.vizinhanca.trabalho(m.corpo.position)

# Ir rezar usa o ritmo normal, sem bônus próprio (Jean, 21 dez: antes passava do limite da corrida na rua).
func velocidade_base(estado: String, piso: String) -> float:
	match estado:
		"fugir":
			return 5.0
		"em_chamas":
			return 5.5
	var ritmo := 1.7 if estado == "passear" else 1.9
	return ritmo * RITMO_DO_PISO[piso]

# 4B: a criança anda um pouco mais devagar e, brincando, corre em metade dos trechos.
const PASSO_DE_CRIANCA := 0.85
const CORRIDA_DE_CRIANCA := 3.2 * Escala.ALDEAO
const CHANCE_DE_CORRER := 0.5

func andar(m: Morador, dt: float) -> void:
	var p := plano(m.corpo.position)
	if not vila.lenha.bloqueios.is_empty():
		vila.lenha.contornar(m,p)
		if m.caminho.is_empty():
			return
	var velocidade := velocidade_alvo(m.estado, vila.construcao.piso_em(p))
	if m.crianca:
		velocidade = CORRIDA_DE_CRIANCA if m.correndo else velocidade * PASSO_DE_CRIANCA
	# Fugir do perigo e correr em chamas não ficam lentos.
	if m.estado not in ["fugir", "em_chamas"]:
		velocidade *= folego(m)
		# Muito ferido, manca: só o passo encurta, o serviço rende igual (vida.gd).
		if m.vital.manco:
			velocidade *= vila.vida.PASSO_MANCO
	var correr := velocidade > 3 * Escala.ALDEAO
	# Em cidade grande, quem está longe da câmera segue a rota ponto a ponto (mais barato e não se vê).
	var distancia_olho := m.corpo.position.distance_squared_to(vila.camera.position)
	var detalhe := moradores.size() <= MINIMO_PARA_ESPACAR or distancia_olho < DISTANCIA_LONGE * DISTANCIA_LONGE
	var exato := m.estado == "em_chamas" or not detalhe or m.retomando
	# R6 · Meia-volta: gira no lugar com passinhos, sem andar, até estar de frente para a rota.
	if m.girar_antes and not exato:
		var rumo := p.direction_to(m.caminho[0])
		var angulo := atan2(rumo.x, rumo.y)
		m.corpo.rotation.y = rotate_toward(m.corpo.rotation.y, angulo, 4.5 * dt)
		m.animar("Man_Walk", 0.45)
		m.velocidade = 0.0
		if absf(angle_difference(m.corpo.rotation.y, angulo)) < 0.35:
			m.girar_antes = false
		return
	# R6 · Curvas: o aldeão mira um ponto um pouco adiante na rota (sem recalculá-la), então
	# contorna as esquinas em arco. Os pontos já passados saem quando ele chega perto deles.
	var adiante := clampf(0.6 + m.velocidade * 0.35, 0.6, 1.5)
	if not is_finite(m.ultimo_ponto.x):
		m.ultimo_ponto = p
	# Passou do ponto quando a projeção no trecho atual chega ao fim dele. O centímetro de folga é da esquina reta fora da grade:
	# quem corta a curva fica bem na linha do ponto, e sem ela o arredondamento o deixava parado no destino (creche nova, 31 dez).
	while not exato and m.caminho.size() > 1:
		var trecho: Vector2 = m.caminho[0] - m.ultimo_ponto
		if trecho.length_squared() > 0.0001 and (p - m.ultimo_ponto).dot(trecho) < trecho.length() * (trecho.length() - 0.01):
			break
		m.ultimo_ponto = m.caminho[0]
		m.caminho.remove_at(0)
	# O passo e o olhar partem da mesma projeção. Mais longe, nem é preciso projetar.
	var fim := m.caminho[0]
	var base := p
	if not exato or distancia_olho < 32.0 * 32.0:
		base = Geometry2D.get_closest_point_to_segment(p, m.ultimo_ponto, fim)
	# Em uma dobra que volta sobre si mesma, mirar além da esquina anula o passo.
	if not exato and m.caminho.size() > 1 and base.distance_squared_to(fim) < adiante * adiante:
		if (fim - m.ultimo_ponto).dot(m.caminho[1] - fim) < 0:
			exato = true
	var proximo := fim if exato else alvo_na_rota(m, base, adiante)
	var distancia := p.distance_to(fim)
	# Frear só no destino e antes de curva fechada; arrancar devagar e ganhar ritmo.
	var aceleracao := (18.0 if correr else lerpf(3.5, 7.0, clampf(m.velocidade / velocidade, 0, 1))) * Escala.ALDEAO
	if m.caminho.size() == 1:
		velocidade = minf(velocidade, sqrt(2.0 * maxf(aceleracao, 7.0 * Escala.ALDEAO) * distancia))
	elif not exato and distancia < 2.5:
		var curva := absf(p.direction_to(m.caminho[0]).angle_to(m.caminho[0].direction_to(m.caminho[1])))
		var perto_da_curva := 1.0 - distancia / 2.5
		velocidade *= lerpf(1.0, 0.55, clampf(curva / 2.2, 0, 1) * perto_da_curva)
	m.velocidade = move_toward(m.velocidade, velocidade, (aceleracao if m.velocidade < velocidade else 9.0 * Escala.ALDEAO) * dt)
	velocidade = m.velocidade
	# Cabeça e tronco antecipam a curva: olham para um ponto 2,5 m adiante na rota.
	# Só perto da câmera, onde a camada procedural do corpo está ativa (32 m).
	m.antecipa = 0.0
	if distancia_olho < 32.0 * 32.0:
		var longe_adiante := alvo_na_rota(m, base, 2.5)
		if not longe_adiante.is_equal_approx(p):
			m.antecipa = angle_difference(m.corpo.rotation.y, atan2(longe_adiante.x - p.x, longe_adiante.y - p.y))
	var q := p.move_toward(proximo, velocidade * dt)
	if m.caminho.size() == 1 and distancia <= velocidade * dt:
		q = m.caminho[0]
	if m.estado == "em_chamas" and distancia > velocidade * dt:
		# Zigue-zague de pânico em volta da rota, sem sair dela.
		var fase := relogio * 9.0 + float(m.corpo.get_instance_id() % 7)
		q = p + p.direction_to(m.caminho[0]).rotated(sin(fase) * 0.6) * velocidade * dt
	var solo = vila.relevo.pisar_em(Vector3(q.x, 0, q.y))
	if solo == null:
		m.esperar()
		return
	m.corpo.position = solo
	if p != q:
		m.virar(q - p, dt)
		# O último passo até cada ponto pode ser menor que a velocidade nominal.
		var ritmo := p.distance_to(q) / dt
		m.animar("Man_Run" if correr else "Man_Walk", ritmo / ((4.5 if correr else 1.7) * Escala.ALDEAO * m.tamanho))
	if not q.is_equal_approx(m.caminho[0]):
		return
	m.ultimo_ponto = m.caminho[0]
	m.caminho.remove_at(0)
	if not m.caminho.is_empty():
		return
	m.velocidade = 0.0
	var frente := plano(m.alvo) - q
	if not frente.is_zero_approx():
		m.direcao_final = atan2(frente.x, frente.y)
	match m.estado:
		"canteiro":
			if not m.frete.is_empty():
				vila.suprimentos.entregar(m)
				if m.obra.is_empty():
					return
			if m.trecho < 0 and not construtor(m) and dispensado(m, m.obra):
				m.esperar()
				return
			frente = plano(m.obra.alvo if m.trecho < 0 else vila.construcao.alvo_do_trecho(m.obra, m.trecho)) - q
			m.direcao_final = atan2(frente.x,frente.y)
			m.estado = "construir"
			if m.trecho >= 0 or vila.construcao.tem_servico(m.obra):
				Gestos.trabalhar(m, 0.0, folego(m))
			else:
				m.animar("Man_Idle")
		"buscar" when m.fonte in vila.pedreiras.locais:
			vila.pedreiras.encostar(m)
		"encostar":
			vila.pedreiras.comecar(m)
		"ir_creche", "patio_creche":
			vila.creches.chegar(m)
		"buscar":
			m.estado = "trabalhar"
			m.tempo = 2
			Gestos.trabalhar(m, 0.0, folego(m))
		"madeira_obra", "retirar":
			vila.suprimentos.retirar(m)
		"entregar":
			vila.armazens.chegada(m)
		"lavoura":
			vila.campos.comecar(m)
		"levar_trigo":
			vila.celeiros.chegada(m)
		"devolver_trigo":
			vila.campos.devolver(m)
		"passear":
			# Caiu uma pedra ou árvore no ponto durante a caminhada: não para em cima dela, segue o passeio.
			if not parada_livre(q):
				continuar_passeio(m)
				return
			m.estado = "passeio_pausa"
			m.tempo = randf_range(PAUSA_NO_PASSEIO.x, PAUSA_NO_PASSEIO.y)
			if vila.recanto.dentro(q):
				# Visita ao Tutu: fica um pouco mais, olhando pra ele.
				m.tempo *= 2.0
				var rumo: Vector2 = vila.recanto.olhar_da_visita(q)
				m.corpo.rotation.y = atan2(rumo.x, rumo.y)
			# 4B: criança pula na parada. Só de perto: o desenho de longe não tem essa animação.
			var pula: bool = m.crianca and distancia_olho < 32.0 * 32.0 and randf() < 0.5
			m.animar("Man_Jump" if pula else "Man_Idle")
			if not pula:
				Gestos.folga(vila, m)
		"templo", "subir" when noite or m.recolhido:
			# 4E: chegou de noite. Vai pra casa em vez de rezar.
			if not voltar(m):
				m.esperar()
		"templo", "subir" when not lugar_de_oracao(m.alvo):
			# Demoliram enquanto ele vinha.
			m.esperar()
		"templo", "subir":
			vila.rezas.chegar(m)
		"voltar" when m.pouso == null:
			# R13: sem casa, descansa no seu lugar da praça (ou onde a rota terminou, se não chegar lá).
			var lugar := lugar_na_praca(m)
			if q.distance_to(plano(lugar)) <= 2.5 or not ir(m, lugar, "voltar"):
				descansar_na_praca(m)
		"voltar":
			# A grade pode terminar longe da porta quando há um obstáculo.
			# Nunca cortar caminho pela parede ou atravessar um lote vizinho.
			var porta := plano(m.pouso.global_position)
			var normal_porta := porta - plano(m.pouso.get_parent().global_position)
			if q.distance_to(porta) <= 2.5 and (q - porta).dot(normal_porta) >= 0:
				atravessar_porta(m, true)
			elif noite or passa_entre_casas(m, q):
				# A porta dá para um bolsão. Entre as casas de verdade (giradas) sobra vão que a grade não vê;
				# de noite ele entra de qualquer jeito, em vez de dormir em pé na rua.
				atravessar_porta(m, true)
				m.caminho.insert(0, plano(frente_da_casa(m)))
			elif m.recolhido:
				# De dia, exausto: dorme ali mesmo, em vez de cortar a casa do vizinho.
				descansar_na_praca(m)
				m.sem_tarefa = true
			else:
				# R3: não dá para chegar à porta por aqui. Não insiste por 60 s; nesse tempo passeia pela
				# cidade em vez de ficar parado na rua.
				m.esperar()
				m.casa_falhou_em = relogio
				iniciar_passeio(m)
		"entrar":
			var ocioso := m.sem_tarefa
			m.esperar()
			m.sem_tarefa = ocioso
			if ocioso:
				m.tempo = randf_range(DESCANSO_EM_CASA.x, DESCANSO_EM_CASA.y)
			m.estado = "em_casa"
			vila.lareira.receber_visita(m)
			m.corpo.hide()
		"sair":
			var depois: Dictionary = m.depois_de_sair
			if depois.is_empty():
				m.esperar()
				m.tempo = 0
			else:
				# A tarefa (fonte, obra, trecho) continua reservada para ele.
				m.depois_de_sair = {}
				m.velocidade = 0.0
				iniciar_rota(m, depois.caminho, depois.alvo, depois.estado)
		"fugir":
			m.esperar()
		"desocupar":
			m.esperar()
			m.tempo = 0.0
		"em_chamas":
			if m.para_agua:
				apagar_fogo(m)

func atualizar(dt: float) -> void:
	if dt <= 0:
		return
	if mapa.region.size == Vector2i.ZERO:
		# A colisão da ilha pode entrar no mundo físico só no segundo quadro.
		if vila.solo_em(vila.centro_da_praca()) == null:
			return
		preparar_mapa()
	relogio += dt
	turno.atualizar()
	passo += 1
	ritmo_da_vila = vila.celeiros.ritmo()
	dar_a_volta(DESVIOS_POR_PASSO)
	var olho: Vector3 = vila.camera.position
	# Planos da tela da câmera (só em cidade grande, para a IA espaçada de quem está fora dela).
	var tela: Array = vila.camera.get_frustum() if moradores.size() > MINIMO_PARA_ESPACAR else []
	var espacar := moradores.size() > MINIMO_PARA_ESPACAR
	var contagem := 0
	var sem := 0
	var i := 0
	var na_vila := 0
	for m in moradores:
		i += 1
		if m.divida_turno > 0.0 and not noite:
			vila.sono.pagar_turno(m, dt)
		if m.casa == null:
			sem += 1
		# Desempenho: longe da câmera, cada aldeão é atualizado a cada RITMO_LONGE passos com o tempo
		# acumulado, em turmas alternadas. Perto, em perigo ou na mão, todo passo.
		m.dt_pendente += dt
		var vez := (i + passo) % RITMO_LONGE == 0
		var distancia2 := m.corpo.position.distance_squared_to(olho)
		detalhar_animacao(m, dt, distancia2, espacar, vez)
		# A fé parada conta todo passo, mesmo quando o morador é simulado mais devagar.
		if not (m.corpo == vila.segurado or m.corpo == vila.tutu.carga or m.corpo in vila.voos):
			na_vila += 1
		# Desempenho (20 dez): fora da tela ou muito longe, a IA e o passo do aldeão rodam a cada
		# RITMO_FORA passos (o tempo acumulado não se perde). A animação segue o ritmo de antes.
		var fora := espacar and (distancia2 > DISTANCIA_MUITO_LONGE * DISTANCIA_MUITO_LONGE or not perto_da_tela(tela, m.corpo.position + Vector3.UP))
		var vez_ia := (i + passo) % (RITMO_FORA if fora else RITMO_LONGE) == 0
		if espacar and not vez_ia and longe_do_olhar(m, distancia2, fora):
			if em_passeio(m):
				contagem += 1
			continue
		var dt_m := m.dt_pendente
		m.dt_pendente = 0.0
		m.intervalo_visual = dt_m if dt_m > dt else 0.0
		atualizar_morador(m, dt_m, distancia2)
		# Contar depois de atualizar: quem começou um passeio agora já entra na conta da válvula.
		if em_passeio(m):
			contagem += 1
	juntar_fe(dt * FE_PARADA * mini(na_vila, FE_PARADA_GENTE), FE_PARADA_ATE)
	if vila.vizinhanca.devocao > 0.0:
		juntar_fe(dt * vila.vizinhanca.devocao, limite_de_fe())
	passeando = contagem
	sem_teto = sem
	if sem_teto > 0 and relogio >= proximo_realojamento:
		proximo_realojamento = relogio + REALOJAR_A_CADA
		realojar()
	atualizar_valvula(dt)
	vila.familias.atualizar(dt)
	vila.oficios.automatico.atualizar(dt)
	vila.sono.atualizar(dt)
	vila.desejos.atualizar(dt)
	vila.vida.atualizar(dt)
	if relogio >= proxima_rodada:
		distribuir()

# Só vale para cidades grandes; até aqui todos são simulados a cada passo.
const MINIMO_PARA_ESPACAR := 60
const RITMO_LONGE := 3
const RITMO_FORA := 6
const DISTANCIA_MUITO_LONGE := 90.0
# Folga em volta da tela: quem está quase entrando nela já volta ao ritmo normal e chega sem
# o tempo acumulado, para não dar um salto ao aparecer quando a câmera gira.
const MARGEM_DA_TELA := 8.0

func perto_da_tela(planos: Array, p: Vector3) -> bool:
	for plano_da_tela in planos:
		if (plano_da_tela as Plane).distance_to(p) > MARGEM_DA_TELA:
			return false
	return true
const DISTANCIA_LONGE := 45.0
var passo := 0

const ANIMACAO_LONGE := 40.0

func detalhar_animacao(m: Morador, dt: float, distancia2: float, espacar: bool, vez: bool) -> void:
	var p := m.player
	if m.em_lote and m.corpo.visible:
		# Item 25 (21 dez): quem saiu de casa (corpo escondido, player desligado) e entrou direto
		# no lote voltava aqui sem religar o player. Com active=false o seek() da multidão não
		# avança o tempo e o aldeão desliza congelado no quadro zero. No lote o player fica em
		# modo manual: ligado só guarda o tempo, sem tocar no esqueleto (que está desligado).
		if not p.active:
			p.active = true
		return
	if not espacar:
		if not p.active or p.callback_mode_process != AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE:
			p.active = true
			p.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
		return
	var visivel := m.corpo.visible
	if p.active != visivel:
		p.active = visivel
	if not visivel:
		return
	var longe: bool = distancia2 > ANIMACAO_LONGE * ANIMACAO_LONGE and m.corpo != vila.iluminado
	var modo := AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if longe or m.em_lote else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	if p.callback_mode_process != modo:
		p.callback_mode_process = modo
		m.anim_pendente = 0.0
	if longe and not m.em_lote:
		m.anim_pendente += dt
		if vez:
			p.advance(m.anim_pendente)
			m.anim_pendente = 0.0

func longe_do_olhar(m: Morador, distancia2: float, fora := false) -> bool:
	if m.estado in ["suspenso", "caido", "em_chamas", "fugir", "olhar"] or m.corpo in vila.voos:
		return false
	if m.corpo == vila.segurado or m.corpo == vila.tutu.carga or m.corpo == vila.iluminado:
		return false
	return fora or distancia2 > DISTANCIA_LONGE * DISTANCIA_LONGE

func atualizar_morador(m: Morador, dt: float, distancia2: float) -> void:
	if m.fora_do_lugar:
		Gestos.acomodar(m, dt)
	m.postura.atualizar(vila, m, dt, relogio, distancia2)
	if m.corpo == vila.segurado or m.corpo == vila.tutu.carga or m.corpo in vila.voos:
		if m.corpo == vila.segurado and m.cuida != null:
			vila.creches.retirar(m)
		if m.estado != "suspenso":
			m.esperar()
			m.estado = "suspenso"
			m.animar("Man_Jump")
		return
	if m.estado == "suspenso":
		m.esperar()
	if m.fonte and (m.fonte == vila.tutu.carga or m.fonte == vila.segurado or m.fonte in vila.voos or (m.fonte not in vila.pedreiras.locais and m.fonte.position != m.depois_de_sair.get("alvo", m.alvo))):
		m.esperar()
	# O jogador ou o Tutu podem lotar o depósito durante o trajeto.
	if m.meta_corte > 0 and vila.lenha.cheia():
		if m.estado == "sair":
			m.fonte = null
			m.depois_de_sair = {}
		else:
			m.esperar()
			if m.carga > 0:
				decidir(m)
		return
	if m.estado == "caido":
		atualizar_queda(m, dt)
		return
	if m.cambaleio > 0:
		atualizar_cambaleio(m, dt)
		return
	if m.estado == "em_chamas":
		atualizar_chamas(m, dt)
		return
	if m.estado == "fugir":
		m.tempo -= dt
		if m.tempo <= 0:
			m.esperar()
		else:
			andar(m,dt)
		return
	if not m.obra.is_empty() and m.obra not in vila.construcao.obras:
		m.esperar()
	# 3D: o campo foi demolido. Quem já leva trigo termina a entrega.
	if m.campo and m.campo not in vila.campos.lista:
		if m.trigo > 0:
			m.campo = null
		else:
			m.esperar()
	if m.estado in ["ir_creche", "patio_creche"] and vila.creches.deve_voltar(m):
		vila.creches.pra_casa(m)
		return
	if not m.caminho.is_empty() and m.estado != "entrar" and expirou(m, dt):
		return
	if not m.caminho.is_empty():
		andar(m, dt)
		return
	if is_finite(m.direcao_final):
		m.virar(Vector2.ZERO, dt)
	if m.estado == "lavrar":
		vila.campos.lavrar(m, dt)
		return
	if m.estado == "creche":
		vila.creches.brincar(m, dt)
		return
	if m.estado == "construir" and noite and not turno.admitir(m):
		# 3A: a obra espera o dia. A equipe solta a vaga e vai dormir; o andamento fica na obra.
		m.esperar()
		return
	if m.estado == "construir" and m.obra.tipo == "Estrada":
		construir_estrada(m, dt)
		return
	if m.estado == "construir":
		var ritmo := ritmo_da_equipe(m.obra)
		var servico: bool = vila.construcao.tem_servico(m.obra)
		if not construtor(m):
			ritmo = Oficios.RITMO_DO_AJUDANTE
			# Um só, enquanto houver material ali. Vale também pra quem deixou de ser construtor no meio da obra.
			if m.obra.no_posto > 0 or m.obra.ajudante != m.get_instance_id() or not servico or so_carrega(m):
				m.esperar()
				return
		elif not servico:
			# O material acabou antes da obra. Com a próxima carga chegando, espera; senão volta logo pra fila, que o
			# manda pra outra obra ou buscar o que falta.
			if m.obra.carga_longe:
				m.recem = true
				m.esperar()
			else:
				m.animar("Man_Idle")
			return
		Gestos.trabalhar(m, dt, folego(m))
		var taxa := ritmo * folego_na_obra(m)
		if noite:
			turno.registrar(m, minf(dt, (vila.construcao.coberto(m.obra) - m.obra.feito) / taxa))
		vila.construcao.trabalhar(m.obra, dt * taxa)
		if m.obra.feito >= m.obra.total or m.obra.get("parada", false):
			m.esperar()
		return
	if m.estado == "rezar":
		if not lugar_de_oracao(m.alvo):
			m.esperar()
			return
		juntar_fe(minf(dt, m.tempo) * FE_NO_TEMPLO * rendimento_da_reza() * vila.animo.ritmo_da_fe, limite_de_fe())
	# A fome atrasa o corte e a coleta; descanso, reza e pausa duram o mesmo.
	if m.estado == "trabalhar":
		var ritmo: float = folego(m) * vila.vizinhanca.trabalho(m.corpo.position)
		m.tempo -= dt * ritmo
		Gestos.trabalhar(m, dt, ritmo)
		if m.fonte in vila.pedreiras.locais:
			vila.pedreiras.bater(m, distancia2)
			# O bloco da pedreira demora: anoiteceu, larga na hora, como a obra.
			if noite:
				m.tempo = 0.0
	else:
		m.tempo -= dt
		if m.estado == "plantar":
			Gestos.trabalhar(m, dt, 1.0)
		elif m.armado and m.estado == "passeio_pausa":
			Gestos.folgar(m, dt)
	if m.tempo > 0:
		return
	match m.estado:
		"em_casa":
			# R3: só sai de casa com um destino. Carga para entregar, uma oração, ou uma tarefa que
			# a distribuição der (ela já o tira pela frente da casa). Sem isso, descansa mais um pouco.
			if m.recolhido and m.trigo > 0 and not noite and vila.celeiros.tem_destino(frente_da_casa(m), m.trigo):
				# Abriu lugar no celeiro: entrega antes de voltar pra cama.
				atravessar_porta(m, false)
			elif m.recolhido:
				# 4E: dorme até descansar, de dia também.
				m.sem_tarefa = true
				m.tempo = randf_range(DESCANSO_EM_CASA.x, DESCANSO_EM_CASA.y)
			elif m.carga > 0 or m.madeira > 0:
				atravessar_porta(m, false)
			elif m.trigo > 0:
				# 3D: trouxe o trigo pra casa porque nenhum celeiro o aceitava. Só sai com lugar pra ele.
				if not vila.celeiros.tem_destino(frente_da_casa(m)):
					m.tempo = 2.0 * PAUSA
				else:
					atravessar_porta(m, false)
			elif noite:
				# 3A: de noite fica em casa dormindo.
				m.sem_tarefa = true
				m.tempo = randf_range(DESCANSO_EM_CASA.x, DESCANSO_EM_CASA.y)
			elif randf() < 0.22 and reza(m) and not oracao_cheia() and rezar_perto(m):
				m.ja_rezou = true
				m.viagens = 0
			elif randf() < CHANCE_PASSEIO and iniciar_passeio(m):
				pass
			else:
				m.sem_tarefa = true
				m.tempo = randf_range(DESCANSO_EM_CASA.x, DESCANSO_EM_CASA.y)
		"praca":
			# Como em casa: só levanta com destino. A carga vai para o depósito.
			if m.recolhido and not (m.trigo > 0 and not noite and vila.celeiros.tem_destino(m.corpo.position, m.trigo)):
				m.sem_tarefa = true
				m.tempo = randf_range(DESCANSO_EM_CASA.x, DESCANSO_EM_CASA.y)
			elif m.carga > 0 or m.madeira > 0:
				m.esperar()
				decidir(m)
			elif m.trigo > 0:
				if not vila.celeiros.tem_destino(m.corpo.position):
					m.tempo = 2.0 * PAUSA
				else:
					m.esperar()
					decidir(m)
			elif noite:
				m.sem_tarefa = true
				m.tempo = randf_range(DESCANSO_EM_CASA.x, DESCANSO_EM_CASA.y)
			elif randf() < 0.22 and reza(m) and not oracao_cheia() and rezar_perto(m):
				m.ja_rezou = true
				m.viagens = 0
			elif randf() < CHANCE_PASSEIO and iniciar_passeio(m):
				pass
			else:
				m.sem_tarefa = true
				m.tempo = randf_range(DESCANSO_EM_CASA.x, DESCANSO_EM_CASA.y)
		"passeio_pausa":
			# 3D: passeando com trigo porque nada o aceitava (nem a porta de casa abria caminho).
			if m.trigo > 0 and vila.celeiros.aceita(1):
				m.esperar()
				decidir(m)
			else:
				continuar_passeio(m)
		"espera":
			m.tempo = 2
			decidir(m)
		"trabalhar":
			if noite and m.fonte not in vila.lenha.caidas and m.fonte not in vila.lenha.pilhas:
				# 3A: anoiteceu no corte ou na coleta. Leva o que já tem e vai dormir.
				m.fonte = null
				m.esperar()
				decidir(m)
				return
			if m.tipo == "fruta" and m.fonte in vila.mata.frutas:
				apanhar(m)
				return
			if m.fonte in vila.lenha.caidas:
				vila.lenha.cortar(m)
				return
			if m.fonte in vila.lenha.pilhas:
				vila.lenha.recolher(m)
				return
			if m.fonte in vila.pedreiras.locais:
				vila.pedreiras.bloco(m)
				return
			reservas[m.fonte] -= 1
			m.carga += 1
			mostrar_pacote(m)
			m.tempo = 2
			var fonte: Node3D = m.fonte
			var acabou: bool = reservas[fonte] == 0
			if acabou or m.carga >= (CARGA_DE_PEDRA if m.tipo == "pedra" else m.meta_corte):
				m.fonte = null
				if acabou:
					# O lenhador planta outra onde derrubou uma adulta (mata.replantar) e se abaixa um pouco ali.
					var replanta: bool = m.oficio == Oficios.LENHADOR and vila.mata.e_arvore(fonte) and fonte not in vila.mata.mudas
					vila.esgotar(fonte)
					if replanta and vila.mata.replantar(vila.mata.tipo(fonte), fonte.position):
						m.estado = "plantar"
						m.tempo = PLANTAR
						return
				m.esperar()
				decidir(m)
		"plantar":
			m.esperar()
			decidir(m)
		"rezar":
			m.esperar()
			voltar(m)
		"olhar":
			m.esperar()

func montar_deus() -> void:
	deus.name = "Deus"
	deus.theme_type_variation = "CaixaHUD"
	deus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vila.add_child(deus)
	HUD.canto(deus, Control.PRESET_CENTER_TOP, Vector2(-28, 16))
	deus.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deus.add_child(coluna)
	fe_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linha_do_deus.add_theme_constant_override("separation", 12)
	linha_do_deus.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_do_deus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(linha_do_deus)
	linha_do_deus.add_child(fe_texto)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	# Só pra dica: o clique passa pro mundo.
	linha.mouse_filter = Control.MOUSE_FILTER_PASS
	linha_do_alinhamento = linha
	coluna.add_child(linha)
	for texto in ["CRUEL", "BONDOSO"]:
		var nome := Label.new()
		nome.text = tr(texto)
		nome.theme_type_variation = "TextoPequeno"
		nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(nome)
		if texto == "CRUEL":
			barra_alinhamento.min_value = -100
			barra_alinhamento.max_value = 100
			barra_alinhamento.step = 0.01
			barra_alinhamento.show_percentage = false
			barra_alinhamento.custom_minimum_size = Vector2(150, 12)
			barra_alinhamento.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			barra_alinhamento.mouse_filter = Control.MOUSE_FILTER_IGNORE
			barra_alinhamento.theme_type_variation = "BarraAlinhamento"
			barra_alinhamento.draw.connect(desenhar_marca)
			linha.add_child(barra_alinhamento)
	alinhamento_texto.name = "Alinhamento"
	alinhamento_texto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(alinhamento_texto)

func texto_populacao() -> String:
	var n: Dictionary = vila.familias.contar()
	var vagas: int = maxi(0, vila.construcao.capacidade() - moradores.filter(func(m): return m.casa != null).size() - vila.familias.gravidas())
	var texto: String = tr("PAINEL_POPULACAO") % [moradores.size() - n.criancas - n.idosos, n.criancas, vagas]
	return texto + (tr("PAINEL_IDOSOS") % n.idosos if n.idosos > 0 else "")

func mostrar_detalhe(cursor: Vector2) -> void:
	var em_cima := painel.visible and painel.get_global_rect().has_point(cursor)
	if em_cima:
		var n: Dictionary = vila.oficios.contar()
		detalhe.text = texto_populacao() + "\n" + tr("PAINEL_OFICIOS") % [n[Oficios.AGRICULTOR], n[Oficios.LENHADOR], n[Oficios.CONSTRUTOR], n[Oficios.PEDREIRO], n[Oficios.REPRODUTOR], n[Oficios.LIVRE]] + "\n" + vila.celeiros.texto_da_cobertura()
		var acima: Label = aviso if aviso.visible else painel
		detalhe.position = acima.position + Vector2(0, acima.get_combined_minimum_size().y + 6)
	detalhe.visible = em_cima
	recado.visible = not em_cima and not vila.familias.recado.is_empty()

# Um aviso só por vez: campo parado, depois crescimento. De comida e de casa quem fala é a Árvore dos Desejos.
func mostrar_aviso() -> void:
	# 4A: trigo pronto (ou campo por plantar) sem agricultor. 4F: com a vila vazia, só o aviso de que ela esvaziou.
	var campo_parado: String = "" if moradores.is_empty() else vila.campos.aviso_de_gente()
	# 4C: a vila vai parar de crescer e por quê.
	var crescer: String = vila.familias.aviso if campo_parado == "" else ""
	aviso.visible = campo_parado != "" or crescer != ""
	if not aviso.visible:
		return
	aviso.text = campo_parado if campo_parado != "" else tr(crescer)
	aviso.theme_type_variation = "CaixaAviso"
	# O aviso de crescimento não tem lugar para mostrar: o clique passa por ele.
	# Arrastando ou girando a câmera, ele também não segura o mouse.
	aviso.mouse_filter = Control.MOUSE_FILTER_STOP if crescer == "" and Input.get_mouse_button_mask() == 0 else Control.MOUSE_FILTER_IGNORE
	aviso.tooltip_text = tr("DICA_VER_PROBLEMA") if crescer == "" else ""
	aviso.position = painel.position + Vector2(0, painel.get_combined_minimum_size().y + 6)
	aviso.reset_size()

# 4B: some sozinho depois de uns segundos.
func mostrar_recado() -> void:
	var f = vila.familias
	if vila.tempo >= f.recado_ate:
		f.recado = ""
		if not f.recados.is_empty():
			f.mostrar(f.recados.pop_front())
	if f.recado.is_empty():
		recado.hide()
		return
	recado.text = f.recado
	var acima: Label = aviso if aviso.visible else painel
	recado.position = acima.position + Vector2(0, acima.get_combined_minimum_size().y + 6)
	recado.reset_size()

func desenhar_marca() -> void:
	var b := barra_alinhamento
	var x := b.size.x * b.ratio
	b.draw_rect(Rect2(x-4,-4,8,b.size.y+8), HUD.cor("Sepia"))
	b.draw_rect(Rect2(x-2,-2,4,b.size.y+4), HUD.cor("OuroClaro"))

# "31/100  +12": guardado, quanto cabe e, quando há, o que está no chão.
func texto_do_estoque(guardado: int, limite: int, no_chao: int) -> String:
	return tr("PAINEL_ESTOQUE") % [guardado, limite] + (tr("PAINEL_NO_CHAO") % no_chao if no_chao > 0 else "")

# Com armazém ou celeiro pronto, duas linhas: numa só, os limites e o +12 entrariam por baixo da caixa da fé.
func texto_da_cidade() -> String:
	var a = vila.armazens
	var c = vila.celeiros
	var tem_armazem: bool = not a.locais.is_empty()
	var tem_celeiro: bool = not c.locais.is_empty()
	var material := func(tipo: String) -> String:
		return texto_do_estoque(a.guardado(tipo), a.limite(tipo), vila.lenha.no_chao(tipo)) if tem_armazem else str(a.total(tipo))
	var comida: String = texto_do_estoque(c.guardado(), c.limite(), vila.lenha.no_chao("trigo")) if tem_celeiro else str(c.total())
	return tr("PAINEL_MATERIAIS") % [material.call("madeira"), material.call("pedra")] + ("\n" if tem_armazem or tem_celeiro else "    ") \
		+ tr("PAINEL_CIDADE") % [comida, moradores.size(), vila.construcao.capacidade()]

func atualizar_painel() -> void:
	var em_oracao := 0
	for m in moradores:
		if m.estado == "rezar":
			em_oracao += 1
	var cidade := texto_da_cidade()
	if sem_teto > 0:
		cidade += "\n" + tr("PAINEL_SEM_CASA") % sem_teto
	painel.text = cidade if porte.is_empty() else porte + "\n" + cidade
	mostrar_aviso()
	mostrar_recado()
	fe_texto.text = tr("PAINEL_DEUS") % [floori(fe), roundi(limite_de_fe()), em_oracao]
	alinhamento_texto.text = vila.deus.texto_alinhamento()
	barra_alinhamento.value = vila.deus.porcento()
	linha_do_alinhamento.tooltip_text = tr(vila.deus.como_vive(vila.animo.felicidade_do_deus(), vila.animo.medo, moradores.size()))
