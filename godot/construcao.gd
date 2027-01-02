extends RefCounted

const BARRA_OBRA = preload("res://ui/barra_obra.tscn")
const HUD = preload("res://hud.gd")

const Canteiro = preload("res://canteiro.gd")
const Ladrilho = preload("res://ladrilho.gd")
const Ponteiro = preload("res://ponteiro.gd")
const Catalogo = preload("res://catalogo.gd")
const Escala = preload("res://escala.gd")
var fichas := Catalogo.predios()
const Praca = preload("res://praca.gd")
# A mesma de cidade.praca, guardada com tipo porque na_praca é chamada o tempo todo. A praça não muda com a ilha
# montada: quem trocar uma remonta a ilha.
var praca: Praca
const FOLGA_PRACA = 1.0
# Com a mão vazia, a estrada sai da praça até tantos metros pra dentro e pra fora da beira (Jean, 27 dez: a praça nova não
# tem rua nenhuma pra puxar, e só o último metro soltava).
const PUXA_DE_DENTRO = 3.0
const PUXA_DE_FORA = 1.5
const INCLINACAO_MAXIMA = 25.0
# Jean, 25 dez: a inclinação da estrada é a média de uns 3 m. O chão aplainado das casas deixa barrancos
# baixos de 1 ou 2 m, e medir ponto a ponto pintava faixas vermelhas em gramado quase plano. Num trecho
# curto só o degrau de verdade, acima de INCLINACAO_CURTA, recusa.
const TRECHO_DA_INCLINACAO = 3.0
const INCLINACAO_CURTA = 40.0
const AVISO_INCLINACAO = "AVISO_INCLINACAO"
# Quanto do desenho do piso cabe num metro.
const LADRILHO := 0.25 / Escala.ESTRADA
const OBRA_ESTRADA = Color("8f7f6c")
var calcamento: ShaderMaterial
var beira_de_pedra: ShaderMaterial
var terra: StandardMaterial3D
var vila: Node3D
# T1: vias, prédios prontos e obras são da cidade do jogador.
var vias: Array[Dictionary]:
	get:
		return vila.cidade.vias
	set(valor):
		vila.cidade.vias = valor
var prontos: Dictionary:
	get:
		return vila.cidade.prontos
	set(valor):
		vila.cidade.prontos = valor
var historico: Array[Dictionary]:
	get:
		return vila.cidade.historico
	set(valor):
		vila.cidade.historico = valor
var obras: Array[Dictionary]:
	get:
		return vila.cidade.obras
	set(valor):
		vila.cidade.obras = valor
var tipo := ""
var inicio: Variant
var botao := 0
var pressao: Vector2
var pendente := false
var copiando := false
var comeco := 0.0
var limpar: Array[Node3D] = []
var angulo: Variant
var molde: Node3D
var tinta := StandardMaterial3D.new()
var aviso := Label.new()
var barra := HBoxContainer.new()
var custo: Vector2i
var lote: Rect2
var fim: Vector2
var ultimo_trecho: Variant
var relevo_ok := false
var motivo := ""
# Depois que o jogador gira na mão, o prédio para de virar sozinho para a rua até pegar outro molde.
var giro_manual := false
# Estrada: traçado que segue o mouse, com curva suave. Volta quando o mouse passa de volta por cima.
const PASSO = 1.0
# Posições de través das colunas da faixa (3 m de largura).
# Estradas 2 (Jean 20 dez): estradas construídas 40% mais estreitas que as antigas de 3 m.
# Vale também para as dos saves, que são refeitas pelo traçado ao carregar. Escala B: a Escala.ESTRADA.
const MEIA_LARGURA := 0.9 * Escala.ESTRADA
const COLUNAS: Array[float] = [-MEIA_LARGURA, -MEIA_LARGURA * 0.5, 0.0, MEIA_LARGURA * 0.5, MEIA_LARGURA]
# Ligação no começo ou no fim: até este trecho da estrada nova pode passar sobre a outra.
const MAX_LIGACAO = 5.0
const GIRO_MAX = PI/12
# Item 22 (Jean 21 dez): de 60 para 120 m. Passou disso, o resto até a mão fica vermelho com o motivo.
const MAX_ESTRADA = 120.0
# Assistência de traçado (Jean 20 dez): uma tremida do mouse ou um desnível não entorta a estrada.
# O desvio é medido no plano, do começo da reta atual até o mouse. Até RETA_ATE mantém a reta,
# entre RETA_ATE e CURVA_DESDE suaviza a mudança, acima disso é curva. Perto de 45° ou 90° da
# estrada de origem (até ENCAIXE_ANGULO), encaixa no ângulo. Shift: livre. Ctrl: reta perfeita.
const ENCAIXE_ANGULO = deg_to_rad(3.0)
# Revisão do GPTÉCO (22 dez): saindo da ponta de uma rua, o primeiro passo encaixa em
# 45°/90° com o mouse até 12° fora, e sai em canto (sem o limite de giro); fora disso, curva natural.
const ENCAIXE_SAIDA = deg_to_rad(12.0)
# Recuo da prévia: nos últimos RECUO_PERTO m vale passar o mouse perto; mais atrás, até o traçado
# inteiro, só voltando contra o sentido do traçado (senão uma curva que cruza o próprio traçado apagaria).
const RECUO_PERTO = 6.0
var mouse_anterior := Vector2.INF
# Ímã da rua (Jean, 22 dez): a frente do prédio fica a AFASTAMENTO_DA_RUA da beirada
# e as casas da mesma rua a ESPACO_ENTRE_CASAS de centro a centro. Puxa até
# ALCANCE_DO_IMA m do lugar certo. Shift solta (sem_ima, pros testes).
const AFASTAMENTO_DA_RUA := 0.84
const ESPACO_ENTRE_CASAS := 5.5
const ALCANCE_DO_IMA := 3.0
var sem_ima := false
# Na curva quem acha o lugar é a fileira.
var fileira := preload("res://fileira.gd").new(self)
# Estrada atraída pela entrada de um prédio sem rua: a ponta gruda no ponto de entrega a até isso.
const IMA_DA_ENTRADA := 2.5
# Item 21 (Jean 21 dez): o encaixe mede a distância do mouse à linha reta, não o ângulo, e vale igual
# em rua curta ou comprida. Gruda a até GRUDA m da continuação da rua de origem, de 90° ou de 45°
# dela; depois de grudado, só solta passando de SOLTA m. Sem encaixe, a ponta segue reta até RETA_ATE m
# de desvio e vira curva aos poucos até CURVA_DESDE m.
const GRUDA = 0.8
const SOLTA = 1.6
const GRUDA_ANGULO = deg_to_rad(8.0)
const GRUDA_DESDE = 3.0
const SOLTA_VIRADA = 1.0
var reta_seguida := false
const RETA_ATE = 0.6
const CURVA_DESDE = 1.6
var reta_grudada := Vector2.ZERO
# Paralelismo (Jean 20 dez): com outra estrada perto (de 0,6 m de folga entre as beiras até 15 m de eixo
# a eixo) e quase paralela (até ENCAIXE_PARALELO), a ponta segue a direção dela. A guia pontilhada
# dourada mostra, à frente da ponta, a direção encaixada (rua vizinha ou 45°/90° da rua de origem).
const ENCAIXE_PARALELO = deg_to_rad(5.0)
const PARALELA_LONGE = 15.0
const GUIA_COMPRIMENTO = 12.0
var guia: MeshInstance3D
var guia_feita := []
# Só os testes forçam o modo ("livre", "reta" ou "assistido"); no jogo vem do teclado.
var modo_forcado := ""
var trilha := PackedVector2Array()
var direcao_atual := Vector2.ZERO
var direcao_inicial := Vector2.ZERO
var normal_inicial := Vector2.ZERO
var estrada_copiada := false
# A melhoria com que o prédio na mão já nasce (chave de MELHORIAS), ou "": quem põe é a cópia de um prédio melhorado e o cartão dele no menu.
var nivel_na_mao := ""
# O ponto da praça em que a mão clicou pra puxar a estrada, ou nulo. O começo corre pela beira até a mão sair da praça.
var puxada = null
var ruim := MeshInstance3D.new()
# Item 22: trecho vermelho da ponta do traçado até a mão quando o traçado trava, e o motivo.
var cauda := MeshInstance3D.new()
var trava := ""
# A estrada é feita e cobrada em trechos de 5 m: 1 madeira e 1,5 de trabalho por trecho.
const TRECHO = 5.0
# Quanto do primeiro trecho já não está ali: a parte que sobra de um corte guarda os trechos nos mesmos lugares.
var fase := 0.0
const TRABALHO_TRECHO = 1.5
# Dois pisos (Jean, 27 dez). A obra é a mesma ("Estrada") com o campo `piso`, que também vai em cada via. `material`: o que
# um trecho gasta. Desde 1 jan o jogo só tem a de ladrilho, e a de terra fica guardada atrás de TERRA_LIGADA: desligada,
# nada põe terra na mão nem na ilha, e um save com terra abre com ladrilho. Só as suítes do piso ligam.
static var TERRA_LIGADA := false
const ESTRADA_DE_LADRILHO := "Estrada de ladrilho"
const PISOS := {
	"terra": {nome = "Estrada", material = "madeira"},
	"ladrilho": {nome = ESTRADA_DE_LADRILHO, material = "pedra"},
}
# Piso da estrada que está na mão.
var piso := "ladrilho"
# Estrada de terra embaixo do cursor com o ladrilho na mão: o clique troca o piso dela inteira.
var troca := {}
var trocou_em := -INF
var cobra: Array = []
var superficies: Array = []
var nivel_novo := 0
var custo_trilha := 0
# Os metros fora de rua e praça em cada trecho da faixa e, na rua que o jogador puxa, os trechos que não custam pedra (rua de graça do
# desenho, cidade.ruas) e quantos metros dela eles gastam.
var metros_novos: Array = []
var gratis: Array = []
var gasta_de_graca := 0.0
var juncoes: Array = []
var grude_alvo = null
var grude_arco := 0.0
var valido := false
var local_livre := false
# M2: a grama some sob o molde da estrada. No máximo 10 vezes por segundo enquanto arrasta; a última fica
# pendente até a vez dela.
const INTERVALO_GRAMA := 0.1
var ultima_grama := -INF
var grama_pendente := false
# 2.8 · Martelo (tipo "Demolir"): aponta, mostra o que volta, confirma e afunda o prédio.
const MARTELO := "Demolir"
# Modo Melhorias (tipo "Melhorias"; Jean e GPTÉCO, 29 dez): o cinzel na mão (cinzel.gd).
const CINZEL := "Melhorias"
# O que vai na mão e não é obra: não tem molde, não gira e vale em qualquer lugar da ilha.
const FERRAMENTAS := [MARTELO, CINZEL]
const Chao = preload("res://chao.gd")
# Item 13: corte do chão medido na prévia do prédio, aplicado ao confirmar; base de pedra do desnível médio.
var corte_pendente := {}
var base_pendente := []
var motivo_predio := ""
var demolicao
var cinzel
# 3C.1 · Menu de construções (ui/menu_construcoes.gd), aberto pelo botão Construir ou pela tecla B.
const CONSTRUIR := "Construir"
var catalogo

func cidade(u: float, v: float) -> Vector2:
	return praca.mundo(Vector2(u,v))

func _init(cena: Node3D) -> void:
	vila = cena
	praca = vila.cidade.praca
	Canteiro.aquecer(vila.camera)
	RenderingServer.global_shader_parameter_set("rua_puxada", Vector3.ZERO)
	tinta.cull_mode = BaseMaterial3D.CULL_DISABLED
	tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Trecho da estrada que não pode ser feito aparece em vermelho forte por cima do molde.
	var vermelho := StandardMaterial3D.new()
	vermelho.albedo_color = Color("ff1d12")
	vermelho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vermelho.cull_mode = BaseMaterial3D.CULL_DISABLED
	ruim.material_override = vermelho
	ruim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vila.add_child(ruim)
	cauda.material_override = vermelho
	cauda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vila.add_child(cauda)
	# 3C.1: a barra só tem Construir (abre o menu de construções), Demolir e Melhorias; o avora.gd junta ela aos
	# milagres e ao Chamar Tutu na barra principal, embaixo no centro.
	barra.name = "Obras"
	barra.add_theme_constant_override("separation", 10)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vila.add_child(barra)
	adicionar_botao(CONSTRUIR)
	adicionar_botao(MARTELO)
	adicionar_botao(CINZEL)
	barra.get_node(CINZEL).hide()
	catalogo = preload("res://ui/menu_construcoes.gd").new(vila, self)
	vila.add_child(aviso)
	HUD.legenda(aviso, "CaixaHUDOuro")
	HUD.canto(aviso, Control.PRESET_CENTER_BOTTOM, Vector2(0, -100))
	aviso.grow_vertical = Control.GROW_DIRECTION_BEGIN
	aviso.hide()
	demolicao = preload("res://demolicao.gd").new(vila, self)
	cinzel = preload("res://cinzel.gd").new(vila, self)

func adicionar_botao(nome: String, onde: HBoxContainer = barra) -> void:
	# 3C.1: uma construção nova (a ficha já está em `fichas`) entra no menu, não na barra.
	if nome not in [CONSTRUIR] + FERRAMENTAS:
		if catalogo and catalogo.aberto():
			catalogo.montar()
		return
	var b := Button.new()
	b.name = nome
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(120, 66)
	b.text = tr(nome) + "\n" + tr({CONSTRUIR: "ATALHO_CONSTRUIR", MARTELO: "ATALHO_MARTELO", CINZEL: "ATALHO_CINZEL"}[nome])
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.focus_mode = Control.FOCUS_NONE
	onde.add_child(b)

func sobre_os_botoes(p: Vector2) -> bool:
	var principal: Control = vila.get_node_or_null("BarraPrincipal")
	var onde: Control = principal if principal else barra
	return onde.is_visible_in_tree() and onde.get_global_rect().has_point(p)

# 3C.1 · B e o botão Construir: abre o menu (soltando o que estiver na mão de obra) ou fecha.
func alternar_catalogo() -> void:
	if catalogo.aberto():
		catalogo.fechar()
	else:
		vila.milagres.cancelar()
		cancelar()
		catalogo.abrir()

# Construir fica aceso com o menu aberto ou com uma construção na mão; Demolir e Melhorias, com a ferramenta.
func acender() -> void:
	barra.get_node(CONSTRUIR).button_pressed = (catalogo != null and catalogo.aberto()) or tipo not in [""] + FERRAMENTAS
	for nome in FERRAMENTAS:
		barra.get_node(nome).button_pressed = tipo == nome

func preco_base(nome: String) -> Vector2i:
	if nome in FERRAMENTAS:
		return Vector2i.ZERO
	for p in PISOS:
		if PISOS[p].nome == nome:
			return Vector2i(1, 0) if PISOS[p].material == "madeira" else Vector2i(0, 1)
	return fichas[nome].custo

func nome_na_mao() -> String:
	return PISOS[piso].nome if tipo == "Estrada" else tipo

# Quanto custa por unidade o que está na mão: o prédio inteiro ou um trecho de estrada.
func preco_na_mao() -> Vector2i:
	return preco_base(nome_na_mao()) if nivel_na_mao == "" else preco_direto(nivel_na_mao)

# Erguer já melhorado sai um pouco mais caro que construir o prédio e reformar depois (Jean, 28 dez).
const ACRESCIMO_DIRETO := 1.2
func preco_direto(nivel: String) -> Vector2i:
	var m: Dictionary = MELHORIAS[nivel]
	return Vector2i((Vector2(fichas[m.tipo].custo + m.custo) * ACRESCIMO_DIRETO).round())

func ficha_de(predio: Node3D) -> Catalogo.Ficha:
	return fichas[prontos[predio]]

# --- Melhorias: os dois caminhos da casa (ideia 29) e o armazém nível 2; quem melhora é o cinzel (cinzel.gd) ---
# Melhora o prédio no lugar, uma vez só, com ele funcionando durante a obra. `conforto` entra na felicidade de quem mora
# na casa (animo.gd); `limite` é o que o armazém passa a guardar (madeira, pedra); `postos` e `blocos`,
# quantos cabem na Pedreira e quantos blocos cada um leva por viagem. A que tem a mesma chave em
# essencia.CONHECIMENTOS só aparece depois de aprendida no Livro.
static var MELHORIAS := {
	popular = {tipo = "Casa", vagas = 8, conforto = -10.0, custo = Vector2i(4, 0), trabalho = 30.0},
	confortavel = {tipo = "Casa", vagas = 5, conforto = 15.0, custo = Vector2i(4, 6), trabalho = 40.0},
	armazem_2 = {tipo = "Armazém", limite = Vector2i(250, 150), custo = Vector2i(20, 8), trabalho = 100.0},
	pedreira_2 = {tipo = "Pedreira", postos = 8, blocos = 3, custo = Vector2i(30, 12), trabalho = 120.0},
}

func vagas_de(predio: Node3D) -> int:
	var nivel: String = predio.get_meta("nivel", "")
	return MELHORIAS[nivel].get("vagas", 0) if nivel != "" else ficha_de(predio).vagas

func conforto_de(predio: Node3D) -> float:
	var nivel: String = predio.get_meta("nivel", "")
	return MELHORIAS[nivel].get("conforto", 0.0) if nivel != "" else 0.0

# Só o desenho do nível.
func vestir(predio: Node3D, qual: String, nivel: String) -> void:
	var modelos := preload("res://construcoes_modelo.gd")
	if qual == vila.armazens.TIPO:
		modelos.vestir_armazem(predio, nivel)
	else:
		modelos.vestir_casa(predio, nivel)

# Única porta de entrada do nível de um prédio: no fim da reforma e ao abrir o save.
func por_nivel(predio: Node3D, nivel: String) -> void:
	predio.set_meta("nivel", nivel)
	if predio in vila.armazens.locais:
		vila.armazens.por_nivel(predio, nivel)
	elif predio in vila.pedreiras.locais:
		vila.pedreiras.por_nivel(predio, nivel)
	else:
		preload("res://construcoes_modelo.gd").vestir_casa(predio, nivel)
	# A colisão da pedra e da árvore segue a forma nova.
	vila._solidos_chave = 0

func nome_do_predio(predio: Node3D) -> String:
	return nome_da_melhoria(predio.get_meta("nivel")) if predio.get_meta("nivel", "") != "" else tr(prontos[predio])

func nome_da_obra(obra: Dictionary) -> String:
	return nome_da_melhoria(obra.nivel) if obra.has("nivel") else tr(obra.tipo)

func nome_da_melhoria(nivel: String) -> String:
	return tr("MELHORIA_NOME_%s" % nivel.to_upper())

func pode_reformar(predio: Node3D) -> bool:
	return prontos.has(predio) and not predio.has_meta("nivel") and MELHORIAS.values().any(func(m): return m.tipo == prontos[predio]) \
		and not obras.any(func(o): return o.modelo == predio)

# O que a cópia deste prédio leva: o nível dele ou o que a obra vai dar no fim, se o deus já sabe (o Livro é do deus, e não
# da ilha). "" = a versão inicial.
func nivel_a_copiar(predio: Node3D, obra: Dictionary) -> String:
	var nivel: String = obra.get("nivel", "")
	if predio != null:
		nivel = reforma_de(predio).get("reforma", predio.get_meta("nivel", ""))
	return nivel if nivel == "" or aprendida(nivel) else ""

func aprendida(nivel: String) -> bool:
	return not vila.essencia.CONHECIMENTOS.has(nivel) or vila.essencia.sabe(nivel)

# Os níveis daquele prédio que já dá pra erguer prontos, pela cópia e pelo menu: os aprendidos, fora prédio único (a Pedreira).
func niveis_diretos(nome: String) -> Array:
	return [] if fichas[nome].unico else MELHORIAS.keys().filter(func(nivel): return MELHORIAS[nivel].tipo == nome and aprendida(nivel))

# As melhorias que o jogador já pode escolher pra este prédio.
func melhorias_de(predio: Node3D) -> Array:
	if not pode_reformar(predio):
		return []
	return MELHORIAS.keys().filter(func(nivel): return MELHORIAS[nivel].tipo == prontos[predio] and aprendida(nivel))

# Uma obra à parte, fora do histórico: o prédio continua pronto enquanto os construtores trabalham nele.
func reformar(predio: Node3D, nivel: String) -> void:
	var m: Dictionary = MELHORIAS[nivel]
	if not pode_reformar(predio) or m.tipo != prontos[predio]:
		return
	var de_pe: Dictionary = demolicao.obra_de(predio)
	var obra := {tipo=m.tipo, reforma=nivel, modelo=predio, lote=de_pe.lote, alvo=de_pe.alvo, feito=0.0, total=m.trabalho,
		custo={madeira=m.custo.x, pedra=m.custo.y}, entregue={madeira=0, pedra=0}}
	obra.placa = BARRA_OBRA.instantiate()
	obra.posicao_placa = vila.solo_em(obra.alvo) + Vector3.UP * 2
	obra.placa.hide()
	vila.add_child(obra.placa)
	obra.andaime = Canteiro.andaime_da_reforma(predio, ficha_de(predio))
	vila.add_child(obra.andaime, true)
	obras.append(obra)
	conferir(obra)

# --- Prioridade (Jean e GPTÉCO, 28 dez) ---------------------------------------------------------------
# O jogador escolhe uma obra pra vir antes das outras, também reforma e estrada: ela recebe primeiro o material e a gente
# que ficar livre. Quem já está com uma entrega na mão termina. Pronta ou demolida, volta a ordem normal.
var na_frente := {}
var bandeira: Node3D

func da_vez() -> Dictionary:
	if not na_frente.is_empty() and not obras.any(func(o): return is_same(o, na_frente)):
		priorizar({})
	return na_frente

func priorizar(obra: Dictionary) -> void:
	na_frente = obra
	if is_instance_valid(bandeira):
		bandeira.queue_free()
	bandeira = null
	if obra.is_empty():
		return
	bandeira = preload("res://bandeira.gd").criar()
	vila.add_child(bandeira, true)
	preload("res://bandeira.gd").colocar(self, obra, bandeira)

# Na ordem em que recebem material e gente: a da bandeira, depois a de confirmação.
func em_ordem() -> Array:
	var primeira := da_vez()
	return obras if primeira.is_empty() else [primeira] + obras.filter(func(o): return not is_same(o, primeira))

# A estrada em obra debaixo do ponto, ou vazio.
func estrada_em_obra(q: Vector2) -> Dictionary:
	for o in obras:
		if o.tipo == "Estrada" and distancia_da_trilha(q, o.trilha) <= MEIA_LARGURA:
			return o
	return {}

# Vazio se o prédio não está em reforma.
func reforma_de(predio: Node3D) -> Dictionary:
	for o in obras:
		if o.modelo == predio and o.has("reforma"):
			return o
	return {}

# O nível pronto e a reforma pela metade que o save guarda no prédio: só um dos dois, e só com ele pronto. O que nasce
# melhorado (`direto`) tem o nível desde a fundação.
static func nivel_valido(d: Dictionary) -> bool:
	if d.has("direto") and not (d.direto is bool and d.direto and d.has("nivel")):
		return false
	if not d.has("nivel") and not d.has("reforma"):
		return true
	if (d.feito < d.total and not d.has("direto")) or (d.has("nivel") and d.has("reforma")):
		return false
	if d.has("nivel"):
		# A Pedreira é única: não se copia, então nunca nasce melhorada.
		return MELHORIAS.has(d.nivel) and MELHORIAS[d.nivel].tipo == d.tipo and not (d.has("direto") and MELHORIAS[d.nivel].has("postos"))
	var r = d.reforma
	if not r is Dictionary or not MELHORIAS.has(r.get("nivel")) or MELHORIAS[r.nivel].tipo != d.tipo or typeof(r.get("feito")) not in [TYPE_INT, TYPE_FLOAT] or not r.get("entregue") is Dictionary:
		return false
	var m: Dictionary = MELHORIAS[r.nivel]
	var pedra = r.entregue.get("pedra")
	var madeira = r.entregue.get("madeira")
	return is_finite(r.feito) and r.feito >= 0 and r.feito < m.trabalho and madeira is int and pedra is int \
		and madeira >= 0 and madeira <= m.custo.x and pedra >= 0 and pedra <= m.custo.y

func parar_reforma(obra: Dictionary) -> void:
	obra.placa.queue_free()
	obra.andaime.queue_free()
	obras.erase(obra)

# O jogador desistiu da reforma (Jean e GPTÉCO, 29 dez): tudo que já foi entregue volta em pilhas ao lado do prédio, também o
# que já tinha sido gasto; só o trabalho se perde, e o prédio fica como era. Quem trazia carga larga a dela no chão, quem só
# reservou devolve, e o Tutu vê sozinho que ela fechou (tutu_ajuda.aberta).
func cancelar_reforma(obra: Dictionary) -> void:
	if not obra.has("reforma") or not obras.any(func(o): return is_same(o, obra)):
		return
	for m in vila.rotinas.moradores:
		if is_same(m.obra, obra):
			m.esperar()
	parar_reforma(obra)
	for material in obra.entregue:
		# Do lado que se vê. Sem lugar encostado, vai pro mais perto.
		var resto: int = vila.suprimentos.sobra_ao_lado(obra, material, obra.entregue[material], plano3(vila.camera.position))
		vila.lenha.empilhar(obra.alvo, resto, material)
	vila.som.tocar("demolir")

func ponto_de_uso(predio: Node3D, uso: String) -> Node3D:
	return predio.get_node(ficha_de(predio).pontos[uso]) as Node3D

# O save guarda a casa de cada um por esta ordem, a da cena, mesmo quando as obras terminam fora de ordem.
func casas_em_ordem() -> Array[Node3D]:
	var casas: Array[Node3D] = []
	for n in vila.get_children():
		if n in prontos and ficha_de(n).vagas > 0:
			casas.append(n)
	return casas

# R17 · Caminho da porta (Jean 20 dez). Casa praticamente colada numa rua pronta (a porta a até
# DISTANCIA_PORTA da beira, com a rua à frente dela) ganha sozinha um caminho estreito de terra até a
# rua, rente ao relevo, de graça e sem obra. Os aldeões o preferem como uma rua. Ele é refeito a partir
# da casa e das ruas ao carregar o save, e some com a casa.
const DISTANCIA_PORTA := 2.5
const LARGURA_CAMINHO := 0.7
var caminhos := {}

func atualizar_caminhos() -> void:
	for predio in casas_em_ordem():
		if predio not in caminhos:
			criar_caminho(predio)

func criar_caminho(predio: Node3D) -> bool:
	if predio in caminhos or ficha_de(predio).vagas <= 0:
		return false
	var entrada := ponto_de_uso(predio, "entrada")
	var porta := Vector2(entrada.global_position.x, entrada.global_position.z)
	var centro := Vector2(predio.global_position.x, predio.global_position.z)
	var frente := centro.direction_to(porta)
	var alvo = null
	var ligada: Dictionary
	var menor := INF
	for via in vias:
		if not via.pronta:
			continue
		var q := Geometry2D.get_closest_point_to_segment(porta, via.a, via.b)
		var beira: float = porta.distance_to(q) - via.raio
		if beira > DISTANCIA_PORTA or beira < 0.05 or porta.direction_to(q).dot(frente) < 0.5 or beira >= menor:
			continue
		menor = beira
		ligada = via
		# Termina um pouco para dentro da rua, para emendar sem fresta.
		alvo = q + q.direction_to(porta) * via.raio * 0.5
	if alvo == null:
		return false
	var fim: Vector2 = alvo
	var comprimento := porta.distance_to(fim)
	var passos := maxi(2, ceili(comprimento / 0.25))
	var lado := porta.direction_to(fim).orthogonal() * LARGURA_CAMINHO * 0.5
	# Não passa por outro lote (o da própria casa fica atrás da porta).
	for i in passos + 1:
		var q := porta.lerp(fim, float(i) / passos)
		if vila.fixos.any(func(f: Rect2): return no_lote(f, q) and not no_lote(f, centro)):
			return false
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anterior := []
	for i in passos + 1:
		var meio := porta.lerp(fim, float(i) / passos)
		var linha := []
		for k in [-1.0, 0.0, 1.0]:
			var q: Vector2 = meio + lado * k
			var solo = vila.relevo.pisar_em(Vector3(q.x, 0, q.y))
			if solo == null or solo.y < 0.8:
				return false
			linha.append(solo + Vector3.UP * 0.07)
		if not anterior.is_empty():
			for j in 2:
				for v in [anterior[j], anterior[j + 1], linha[j], linha[j], anterior[j + 1], linha[j + 1]]:
					st.set_normal(Vector3.UP)
					st.set_uv(uv_mundo(plano3(v)))
					st.add_vertex(v)
		anterior = linha
	var malha := MeshInstance3D.new()
	malha.name = "CaminhoDaPorta"
	malha.mesh = st.commit()
	malha.material_override = terra_batida()
	malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vila.add_child(malha)
	if vila.paisagem:
		vila.paisagem.proibir_piso(malha, [0])
	var via := {a=porta, b=fim, raio=0.5}
	caminhos[predio] = {malha=malha, via=via, ligada=ligada}
	vila.rotinas.marcar_via(via)
	return true

func remover_caminho(predio: Node3D) -> void:
	if predio in caminhos:
		vila.rotinas.marcar_via(caminhos[predio].via,true)
		caminhos[predio].malha.queue_free()
		caminhos.erase(predio)

func capacidade() -> int:
	var total := 0
	for predio in prontos:
		total += vagas_de(predio)
	return total

func cancelar() -> void:
	if catalogo:
		catalogo.fechar()
	if demolicao:
		demolicao.desativar()
	if cinzel:
		cinzel.guardar()
	devolver_grama()
	fase = 0.0
	if molde:
		molde.queue_free()
		molde = null
	tipo = ""
	acender()
	inicio = null
	puxada = null
	trilha.clear()
	ruim.mesh = null
	cauda.mesh = null
	trava = ""
	esconder_guia()
	estrada_copiada = false
	gratis = []
	troca = {}
	direcao_inicial = Vector2.ZERO
	normal_inicial = Vector2.ZERO
	grude_alvo = null
	reta_grudada = Vector2.ZERO
	mouse_anterior = Vector2.INF
	ultimo_trecho = null
	angulo = null
	giro_manual = false
	tecla_do_giro = 0
	botao = 0
	pendente = false
	copiando = false
	local_livre = false
	valido = false
	corte_pendente = {}
	base_pendente = []
	motivo_predio = ""
	anel_feito_em = null
	nivel_na_mao = ""
	aviso.text = ""

func selecionar(nome: String, nivel := "") -> void:
	vila.milagres.cancelar()
	cancelar()
	if catalogo:
		catalogo.fechar()
	piso = "terra" if TERRA_LIGADA and nome != ESTRADA_DE_LADRILHO else "ladrilho"
	if nome == ESTRADA_DE_LADRILHO:
		nome = "Estrada"
	tipo = nome
	fileira.esquecer()
	acender()
	if nome == CINZEL:
		cinzel.pegar()
	if nome in FERRAMENTAS:
		return
	if nome == "Estrada":
		molde = Node3D.new()
		molde.add_child(MeshInstance3D.new())
	else:
		molde = fichas[nome].criar_modelo.call()
		if molde.has_node("Lote"):
			molde.get_node("Lote").disabled = true
	vila.add_child(molde)
	# Já na árvore: é ao entrar nela que a cena da casa ganha o desenho inicial (visual.gd).
	nivel_na_mao = nivel
	if nivel != "":
		vestir(molde, nome, nivel)
	for parte in molde.find_children("*","MeshInstance3D",true,false):
		parte.material_override = tinta
		parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	molde.hide()

func esconder_grama() -> void:
	grama_pendente = vila.tempo - ultima_grama < INTERVALO_GRAMA
	if grama_pendente:
		return
	ultima_grama = vila.tempo
	vila.paisagem.esconder_sob(molde.get_child(0), superficies)

func devolver_grama() -> void:
	grama_pendente = false
	if vila.paisagem:
		vila.paisagem.devolver()

# Onde começa a estrada do botão Estrada: na beira da praça, no eixo da rua ou ali mesmo.
func encaixe(p: Vector2) -> Vector2:
	if na_praca(p):
		return praca.borda(p)
	for r in vias:
		var q := Geometry2D.get_closest_point_to_segment(p,r.a,r.b)
		if r.pronta and p.distance_to(q) <= r.raio + 0.3:
			return q
	return praca.borda(p) if na_praca(p, -PUXA_DE_FORA) else p

# Cada setor aponta para as próprias vias da cidade. A conclusão de uma
# obra altera "pronta" no mesmo dicionário, sem reconstruir o índice.
const SETOR_VIA := 8.0
var setores_vias := {}

func registrar_via(via: Dictionary) -> void:
	via.get_or_add("piso", "ladrilho")
	vias.append(via)
	indexar_via(via)

func indexar_via(via: Dictionary, remover := false) -> void:
	fileira.mudou()
	var a: Vector2 = via.a
	var b: Vector2 = via.b
	vila.relevo.mudou_em_volta(Rect2(a, Vector2.ZERO).expand(b).grow(via.raio + 0.5))
	var margem: Vector2 = Vector2.ONE * via.raio
	var inicio := Vector2i(((a.min(b) - margem) / SETOR_VIA).floor())
	var fim := Vector2i(((a.max(b) + margem) / SETOR_VIA).floor())
	for x in range(inicio.x, fim.x + 1):
		for y in range(inicio.y, fim.y + 1):
			var setor := Vector2i(x, y)
			if remover:
				setores_vias[setor].erase(via)
				if setores_vias[setor].is_empty():
					setores_vias.erase(setor)
			else:
				setores_vias.get_or_add(setor,[]).append(via)

func ligado(p: Vector2, incluir_obras := false) -> bool:
	if na_praca(p):
		return true
	var setor := Vector2i((p / SETOR_VIA).floor())
	if not setores_vias.has(setor):
		return false
	for r in setores_vias[setor]:
		if (r.pronta or incluir_obras) and p.distance_to(Geometry2D.get_closest_point_to_segment(p,r.a,r.b)) <= r.raio:
			return true
	return false

# O chão em que se pisa ali: "praca", o piso da rua pronta (o melhor, onde duas se encontram) ou "" fora delas.
# Trecho em troca ainda é terra.
func piso_em(p: Vector2) -> String:
	if na_praca(p):
		return "praca"
	var achado := ""
	for r in setores_vias.get(Vector2i((p / SETOR_VIA).floor()), []):
		if r.pronta and achado != "ladrilho" and p.distance_to(Geometry2D.get_closest_point_to_segment(p, r.a, r.b)) <= r.raio:
			achado = "terra" if r.get("sobre_terra", false) else r.piso
	return achado

# A estrada que aparece embaixo do ponto, ou vazio (na praça também). Onde duas se encontram é a mais
# antiga: as outras são recortadas por ela.
func estrada_em(q: Vector2) -> Dictionary:
	if na_praca(q):
		return {}
	var perto: Array = setores_vias.get(Vector2i((q / SETOR_VIA).floor()), []).filter(func(via):
		return q.distance_to(Geometry2D.get_closest_point_to_segment(q, via.a, via.b)) <= via.raio)
	if perto.is_empty():
		return {}
	for o in historico:
		if o.tipo == "Estrada" and o.vias.any(func(grupo): return grupo.any(func(via): return perto.any(func(r): return is_same(r, via)))):
			return o
	return {}

func terra_sob(q: Vector2) -> Dictionary:
	var o := estrada_em(q)
	return o if not o.is_empty() and o.piso == "terra" else {}

# De onde sai a estrada puxada com a mão vazia: a faixa da beira da praça (`via` nula) ou uma rua. Nulo: o arrasto é da câmera.
# Na boca de uma rua que já encosta na praça vale a ponta dela, só no último metro.
func saida_do_arrasto(q: Vector2) -> Variant:
	if na_praca(q, PUXA_DE_DENTRO):
		return null
	if na_praca(q, -PUXA_DE_FORA) and (na_praca(q) or not na_rua(q)):
		var ali := praca.borda(q)
		if not na_rua(ali):
			return {ponto=ali, direcao=Vector2.ZERO, normal=Vector2.ZERO, via=null}
		if na_praca(q, FOLGA_PRACA):
			return null
	return saida_perto(q)

func origem_do_arrasto(q: Vector2) -> Variant:
	var saida = saida_do_arrasto(q)
	return null if saida == null else saida.ponto

# Estradas 2 (Jean 20 dez): a estrada nova sai de qualquer ponto de uma estrada, pronta ou em obra.
# Perto de uma ponta, vale a ponta (com a direção da rua); no meio, o ponto do eixo embaixo do cursor,
# e a estrada nova sai de través (normal), curvando aos poucos.
# A ponta que já encosta em outra rua é o miolo de uma emenda: com a mão em cima de uma rua ela só vale de bem perto,
# senão o começo saltava até 3 m pra trás da mão (print do Jean, 29 dez). Na boca da praça ela segue valendo.
const PERTO_DA_EMENDA := 1.0
func saida_perto(q: Vector2) -> Variant:
	var ponta = ponta_perto(q)
	if ponta != null:
		ponta.normal = Vector2.ZERO
		if ponta.direcao != Vector2.ZERO or q.distance_to(ponta.ponto) <= PERTO_DA_EMENDA or na_praca(q, -PUXA_DE_FORA):
			return ponta
	var melhor = null
	var menor := INF
	for via in setores_vias.get(Vector2i((q / SETOR_VIA).floor()), []):
		var eixo := Geometry2D.get_closest_point_to_segment(q, via.a, via.b)
		var d := q.distance_to(eixo)
		if d <= via.raio + 0.6 and d < menor:
			menor = d
			melhor = {ponto=eixo, direcao=Vector2.ZERO, normal=via.a.direction_to(via.b).orthogonal(), via=via}
	return melhor if melhor != null else ponta

# R15: ponta de rua mais perto do cursor, pronta ou ainda em obra (a estrada recém-projetada já pode
# ser continuada), com folga de TOLERANCIA_PONTA. Devolve o ponto e a direção que sai da ponta.
const TOLERANCIA_PONTA := 3.0
func ponta_perto(q: Vector2) -> Variant:
	var melhor = null
	var menor := INF
	var setor := Vector2i((q / SETOR_VIA).floor())
	var vistas := {}
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for via in setores_vias.get(setor + Vector2i(dx, dz), []):
				if vistas.has(via):
					continue
				vistas[via] = true
				var limite := maxf(via.raio + 1.0, TOLERANCIA_PONTA)
				for lado in [["primeira", via.a, via.b], ["ultima", via.b, via.a]]:
					if not via.get(lado[0], true):
						continue
					var d := q.distance_to(lado[1])
					if d <= limite and d < menor:
						menor = d
						melhor = {ponto=lado[1], direcao=(lado[2] as Vector2).direction_to(lado[1]), via=via}
	if melhor != null and not ponta_livre(melhor.via, melhor.ponto):
		# Ponta que já encosta em outra rua ou na praça: dá para puxar dali, mas sem seguir a direção.
		melhor.direcao = Vector2.ZERO
	return melhor

func ponta_livre(via: Dictionary, ponto: Vector2) -> bool:
	if na_praca(ponto, -1.6):
		return false
	# O pedaço vizinho da mesma rua encosta na outra ponta deste pedaço; esse não conta.
	var outra_ponta: Vector2 = via.a if ponto == via.b else via.b
	for outra in setores_vias.get(Vector2i((ponto / SETOR_VIA).floor()), []):
		if is_same(outra, via) or outra.a == outra_ponta or outra.b == outra_ponta:
			continue
		if ponto.distance_to(Geometry2D.get_closest_point_to_segment(ponto, outra.a, outra.b)) <= outra.raio + 0.2:
			return false
	return true


var anel_feito_em = null
const ANEL_DENTRO := 0.45
const ANEL_FORA := 0.68

# Anel fino no chão em volta do ponto, cada vértice na altura do relevo (fica por baixo do que está em pé).
func anel_no_chao(centro: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := 20
	var anterior := []
	for i in lados + 1:
		var d := Vector2.RIGHT.rotated(TAU * i / lados)
		var par := []
		for raio in [ANEL_DENTRO, ANEL_FORA]:
			var q: Vector2 = centro + d * raio
			var solo = vila.solo_em(Vector3(q.x, 0, q.y))
			# As pedras da praça nova têm 9 cm: rente ao chão, o anel sumia debaixo delas.
			par.append(Vector3(q.x, (solo.y if solo != null else 0.0) + (0.12 if na_praca(q) else 0.06), q.y))
		if not anterior.is_empty():
			for v3 in [anterior[0], par[0], anterior[1], anterior[1], par[0], par[1]]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v3)
		anterior = par
	return st.commit()

func predio_no_raio(p: Vector3) -> Node3D:
	var perto := INF
	var alvo: Node3D
	for n: Node3D in prontos:
		var h: float = ficha_de(n).raio
		var hit = mira_no_lote(n, h, ficha_de(n).mira_no_chao, p)
		if hit != null:
			var d := n.to_global(hit).distance_to(vila.camera.position)
			if d < perto:
				perto = d
				alvo = n
	# A copa da árvore da praça na frente dele: o mouse está nela (Jean, 30 dez).
	return null if alvo and vila.desejos.distancia_ate(p) < perto else alvo

# Tem prédio desenhado entre a câmera e o ponto? Com a câmera deitada, quem está atrás da casa não é o que o mouse aponta
# (Jean, 30 dez). Vale o que se vê, triângulo por triângulo: pela beira do telhado ainda dá pra pegar.
func atras_de_predio(p: Vector3) -> bool:
	return sem_predio_na_frente([p] as Array[Vector3]).is_empty()

# Destes pontos, todos da mesma coisa, os que a câmera vê sem prédio pronto na frente.
func sem_predio_na_frente(pontos: Array[Vector3]) -> Array[Vector3]:
	var olho: Vector3 = vila.camera.global_position
	for n: Node3D in prontos:
		if pontos.is_empty():
			break
		if ficha_de(n).mira_no_chao or not Ponteiro.na_linha(n.global_position, olho, pontos[0]) or olho.distance_to(n.global_position) > olho.distance_to(pontos[0]) + 4.0:
			continue
		pontos = Ponteiro.sem_tampa(n, olho, pontos)
	return pontos

# Onde o raio da câmera até o ponto do chão `p` acerta o lote do prédio (no espaço do nó), ou null.
# Prédio: caixa do lote do chão até 4,6 m. Campo (mira_no_chao): só o próprio ponto do chão, se cair
# dentro do lote (revisão do GPTÉCO da 3C: o campo virava uma parede invisível de 4,6 m na mira).
func mira_no_lote(n: Node3D, h: float, no_chao: bool, p: Vector3) -> Variant:
	var local := n.to_local(p)
	if no_chao:
		return local if absf(local.x) <= h and absf(local.z) <= h else null
	return caixa_da_mira(h).intersects_segment(n.to_local(vila.camera.position),local)

static func caixa_da_mira(h: float) -> AABB:
	return AABB(Vector3(-h,0,-h),Vector3(2*h,4.6,2*h))

# Obra de prédio (não estrada) com o ponto do chão dentro do lote dela, girado com ela, ou vazio. A caixa alinhada ao
# mundo (o.lote) sobrava até 2 m por cima da rua ao lado de um campo girado, e o clique copiava o campo (Jean, 25 dez).
func obra_no_ponto(p: Vector3) -> Dictionary:
	for o in obras:
		if o.tipo != "Estrada" and mira_no_lote(o.modelo, fichas[o.tipo].raio, true, p) != null:
			return o
	return {}

# O ponto está em cima do calçamento de uma rua, pronta ou em obra?
func na_rua(q: Vector2) -> bool:
	return setores_vias.get(Vector2i((q / SETOR_VIA).floor()), []).any(func(via):
		return q.distance_to(Geometry2D.get_closest_point_to_segment(q, via.a, via.b)) <= via.raio)

# A linha da câmera até o ponto do chão passa pelo que se vê do prédio, e não só pelo ar em cima do lote?
func cobre_a_vista(n: Node3D, p: Vector3) -> bool:
	var olho: Vector3 = vila.camera.global_position
	for parte: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if parte.is_visible_in_tree() and parte.mesh and parte.get_aabb().intersects_segment(parte.to_local(olho), parte.to_local(p)) != null:
			return true
	return false

# O que o clique com a mão vazia acha ali: [prédio ou nulo, obra ou vazio, saída de estrada ou nulo].
func sob_o_clique(p: Vector3) -> Array:
	var alvo := predio_no_raio(p)
	var q := Vector2(p.x,p.z)
	var obra := obra_no_ponto(p) if not alvo else {}
	var saida = saida_do_arrasto(q)
	# Clique em cima do calçamento puxa a estrada, menos quando é o prédio que aparece na frente dela.
	if saida != null and (na_rua(q) or na_praca(q)):
		if na_rua(q):
			obra = {}
		if alvo and (ficha_de(alvo).mira_no_chao or not cobre_a_vista(alvo, p)):
			alvo = null
	# A Árvore dos Desejos na frente da beira: quem clica na copa não está vendo a praça nem a rua ali.
	if saida != null and vila.desejos.na_frente(p):
		saida = null
	return [alvo, obra, saida]

# A beira da praça e as ruas, prontas ou em obra, acendem onde dá pra puxar estrada: com a mão vazia, só onde o clique
# puxaria mesmo; com a estrada na mão, onde o começo vai encaixar.
var beira_acesa := 0.0
# O mesmo nas ruas (Jean, 28 dez): as que passam no alcance do brilho, o ponto dele e o material que vai por cima das de
# terra. `vias_acesas` guarda cada pedaço no alcance com a rua dele ({} se não achou).
const ALCANCE_DO_BRILHO := 5.0
var ruas_acesas: Array[Dictionary] = []
var vias_acesas := []
var rua_forca := 0.0
var rua_puxada := Vector2.ZERO
var brilho_da_rua := ShaderMaterial.new()

func acender_beira(chao: Variant, mao_vazia: bool, dt: float) -> void:
	var ali = null
	var rua = null
	if chao != null:
		var q := Vector2(chao.x, chao.z)
		if tipo == "Estrada":
			if troca.is_empty() and (inicio == null or (puxada != null and trilha.size() <= 1)):
				ali = encaixe(q) if inicio == null else inicio
				if not (na_praca(q, -PUXA_DE_FORA) or puxada != null):
					rua = ali if ligado(ali) else null
					ali = null
		elif mao_vazia and saida_do_arrasto(q) != null and vila.alcance.tem(q) and not vila.tutu.apontado(chao) and not (vila.oficios.liberado() and vila.oficios.no_marco(chao)):
			var achado := sob_o_clique(chao)
			if achado[0] == null and achado[1].is_empty() and achado[2] != null:
				if achado[2].via == null:
					ali = achado[2].ponto
				else:
					rua = achado[2].ponto
	acender_rua(rua, dt)
	if vila.calcada == null:
		return
	var antes := beira_acesa
	beira_acesa = move_toward(beira_acesa, 0.0 if ali == null else 1.0, dt / 0.15)
	if beira_acesa == antes and ali == null:
		return
	var piso_da_praca: ShaderMaterial = vila.calcada.get_node("Piso").material_override
	piso_da_praca.set_shader_parameter("puxar_forca", beira_acesa)
	if ali != null:
		piso_da_praca.set_shader_parameter("puxar", praca.plano(ali))

func acender_rua(ali: Variant, dt: float) -> void:
	if ali == null and rua_forca == 0.0:
		return
	rua_forca = move_toward(rua_forca, 0.0 if ali == null else 1.0, dt / 0.15)
	if ali != null:
		rua_puxada = ali
	var antes := ruas_acesas
	ruas_acesas = ruas_no_brilho() if rua_forca > 0.0 else ([] as Array[Dictionary])
	if rua_forca <= 0.0:
		vias_acesas = []
	for o in antes:
		if not ruas_acesas.any(func(x): return is_same(x, o)):
			iluminar_rua(o, false)
	for o in ruas_acesas:
		iluminar_rua(o, true)
	RenderingServer.global_shader_parameter_set("rua_puxada", Vector3(rua_puxada.x, rua_puxada.y, rua_forca))

# Só a terra precisa da camada por cima; o ladrilho acende no próprio sombreador. Numa troca de piso a malha tem os dois:
# a camada vai só nos trechos ainda de terra, senão o ladrilho somaria duas vezes.
func iluminar_rua(o: Dictionary, acesa: bool) -> void:
	if not is_instance_valid(o.modelo):
		return
	var faixa: MeshInstance3D = o.modelo.get_child(0)
	var camada: Material = luz_da_terra() if acesa and o.piso == "terra" else null
	if faixa.material_overlay != camada and (faixa.material_overlay == null or faixa.material_overlay == brilho_da_rua):
		faixa.material_overlay = camada
	if o.get("sobre_terra", false):
		for m: Material in o.pisos:
			var no_trecho: Material = luz_da_terra() if acesa and m.get_meta("piso") == "terra" else null
			if m.next_pass != no_trecho:
				m.next_pass = no_trecho

func luz_da_terra() -> ShaderMaterial:
	if brilho_da_rua.shader == null:
		brilho_da_rua.shader = preload("res://rua_brilho.gdshader")
		brilho_da_rua.set_shader_parameter("terra", terra_batida().albedo_texture)
		brilho_da_rua.set_shader_parameter("escala", Vector2.ONE * terra_batida().uv1_scale.x)
	return brilho_da_rua

# As ruas que passam no alcance do brilho. A procura pelo histórico só roda quando chega um pedaço de rua ainda apagada.
func ruas_no_brilho() -> Array[Dictionary]:
	var ruas: Array[Dictionary] = []
	var pedacos := []
	var setor := Vector2i((rua_puxada / SETOR_VIA).floor())
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for via in setores_vias.get(setor + Vector2i(dx, dz), []):
				if rua_puxada.distance_to(Geometry2D.get_closest_point_to_segment(rua_puxada, via.a, via.b)) > via.raio + ALCANCE_DO_BRILHO \
						or pedacos.any(func(par): return is_same(par[0], via)):
					continue
				var o := rua_do_pedaco(via, ruas)
				pedacos.append([via, o])
				if not o.is_empty() and not ruas.any(func(x): return is_same(x, o)):
					ruas.append(o)
	vias_acesas = pedacos
	return ruas

func rua_do_pedaco(via: Dictionary, vistas: Array[Dictionary]) -> Dictionary:
	for par in vias_acesas:
		if is_same(par[0], via):
			return par[1]
	for lista: Array[Dictionary] in [vistas, ruas_acesas, historico]:
		for o in lista:
			if o.tipo == "Estrada" and o.vias.any(func(grupo): return grupo.any(func(x): return is_same(x, via))):
				return o
	return {}

func copiar(p: Vector3) -> bool:
	return copiar_o_que(sob_o_clique(p), Vector2(p.x, p.z))

# `achado` vem de `sob_o_clique`. O jogador copia prédio e obra segurando o clique (toque.gd); a estrada, puxando.
func copiar_o_que(achado: Array, q: Vector2) -> bool:
	var alvo: Node3D = achado[0]
	var obra: Dictionary = achado[1]
	# Recanto, templo e Casa de Ofícios são um só: clicar neles não copia nada.
	if (alvo and ficha_de(alvo).unico) or (not obra.is_empty() and fichas[obra.tipo].unico):
		return false
	if alvo:
		selecionar(prontos[alvo], nivel_a_copiar(alvo, {}))
		angulo = alvo.rotation.y
	elif not obra.is_empty():
		# Item 15 (Jean 21 dez): clicar numa obra com a mão vazia copia o tipo e a rotação dela.
		# A cópia começa do zero, sem herdar material.
		selecionar(obra.tipo, nivel_a_copiar(null, obra))
		angulo = obra.modelo.rotation.y
	else:
		var saida = achado[2]
		if saida == null or not vila.alcance.tem(q):
			return false
		# Puxada de uma rua, sai igual a ela (só muda alguma coisa com a terra ligada).
		var de_onde := estrada_em(q)
		var igual: String = "terra" if saida.via == null else (de_onde.piso if not de_onde.is_empty() else saida.via.piso)
		selecionar(ESTRADA_DE_LADRILHO if igual == "ladrilho" else "Estrada")
		inicio = saida.ponto
		puxada = q if saida.via == null else null
		# Puxada da ponta de uma rua: a nova sai na direção dela, sem quina na emenda.
		# Do meio da rua: sai de través, para o lado do mouse.
		direcao_inicial = saida.direcao
		normal_inicial = saida.normal
		estrada_copiada = true
	pressao = vila.cursor
	botao = MOUSE_BUTTON_LEFT
	copiando = true
	pendente = true
	comeco = vila.tempo
	molde.hide()
	return true

# O botão da barra ou a tecla: pega a ferramenta, ou guarda a que já está na mão.
func alternar_ferramenta(nome: String) -> void:
	if tipo == nome:
		cancelar()
	elif nome != CINZEL or cinzel.liberado():
		selecionar(nome)

func mouse(e: InputEventMouseButton, solo: Variant) -> bool:
	var i := e.button_index
	if i == MOUSE_BUTTON_LEFT and e.pressed:
		for b in barra.get_children():
			if b.visible and b.get_global_rect().has_point(e.position):
				if str(b.name) == CONSTRUIR:
					alternar_catalogo()
				else:
					alternar_ferramenta(b.name)
				return true
		# Clicar no mundo com o menu aberto fecha o menu (o clique segue, e copiar do cenário continua).
		if catalogo.aberto():
			catalogo.fechar()
	if tipo == "":
		return false
	if tipo == MARTELO:
		return demolicao.mouse(e, solo)
	if tipo == CINZEL:
		return cinzel.mouse(e, solo)
	if i in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and tipo != "Estrada":
		if e.pressed:
			girar(1 if i == MOUSE_BUTTON_WHEEL_UP else -1, GIRO_DA_RODA)
		return true
	if i == MOUSE_BUTTON_LEFT and e.pressed and botao == 0:
		botao = i
	elif not e.pressed and i == botao:
		if pendente and pressao.distance_to(e.position) < 4:
			# Clique curto numa estrada em obra, sem puxar outra dela: a bandeira.
			var ali := estrada_em_obra(Vector2(solo.x, solo.z)) if solo != null and copiando and tipo == "Estrada" else {}
			cancelar()
			if not ali.is_empty():
				vila.botoes_da_obra.mostrar(ali)
			return true
		var copia := copiando
		pendente = false
		copiando = false
		botao = 0
		# Estrada: um clique começa o traçado, o mouse desenha e outro clique constrói.
		if tipo == "Estrada" and inicio == null:
			# O segundo clique de um clique duplo não começa um traçado em cima da que acabou de mandar trocar.
			if vila.tempo - trocou_em < 0.4 and pressao.distance_to(e.position) < 6:
				return true
			if solo != null and not vila.alcance.tem(Vector2(solo.x,solo.z)):
				vila.alcance.sinal()
				return true
			if solo != null:
				var de_terra := terra_sob(Vector2(solo.x,solo.z)) if piso == "ladrilho" else {}
				if not de_terra.is_empty():
					if de_terra in obras:
						vila.som.tocar("cancelar")
					else:
						trocar(de_terra)
						trocou_em = vila.tempo
						pressao = e.position
					return true
				var onde := Vector2(solo.x,solo.z)
				inicio = encaixe(onde)
				puxada = onde if na_praca(onde, -PUXA_DE_FORA) and inicio.is_equal_approx(praca.borda(onde)) else null
				trilha = PackedVector2Array([inicio])
			atualizar(solo)
			return true
		atualizar(solo)
		# Ao copiar, soltar o botão deixa o molde na mão. Ele só é construído no próximo clique.
		if copia:
			return true
		if local_livre:
			var fechar := estrada_copiada
			confirmar()
			if fechar:
				cancelar()
	return i == MOUSE_BUTTON_LEFT

# O molde gira pra qualquer ângulo (Jean, 28 dez): a roda de 5 em 5 graus, um toque no Q, E ou R (e as setas da tela) pula
# 45, e segurar a tecla gira liso até soltar.
const GIRO_DO_TOQUE := PI / 4
const GIRO_DA_RODA := deg_to_rad(5.0)
const GIRO_LISO := deg_to_rad(80.0)
# Até este tempo, em segundos, é toque.
const TOQUE_DO_GIRO := 0.2
# Tecla do giro apertada agora (0 = nenhuma), pra que lado e desde quando.
var tecla_do_giro := 0
var sentido_do_giro := 0
var giro_desde := 0.0

func girar(sentido: int, quanto := GIRO_DO_TOQUE) -> void:
	vila.som.tocar("girar")
	virar(sentido * quanto)

func virar(quanto: float) -> void:
	# Dois passos da roda no mesmo quadro somam: o molde só vira no próximo `atualizar`.
	angulo = wrapf((angulo if giro_manual else molde.rotation.y) + quanto, -PI, PI)
	giro_manual = true

func apertar_giro(tecla: int, sentido: int) -> void:
	tecla_do_giro = tecla
	sentido_do_giro = sentido
	giro_desde = vila.tempo

func soltar_giro(tecla: int) -> void:
	if tecla != tecla_do_giro:
		return
	tecla_do_giro = 0
	if molde and vila.tempo - giro_desde < TOQUE_DO_GIRO:
		girar(sentido_do_giro)

# A cada quadro, com a tecla ainda apertada.
func girar_liso(real: float) -> void:
	if tecla_do_giro != 0 and molde and vila.tempo - giro_desde >= TOQUE_DO_GIRO:
		virar(sentido_do_giro * GIRO_LISO * real)


func na_praca(p: Vector2, folga := 0.0) -> bool:
	return praca.dentro(p, folga)

# Árvores e pedras ficam na grama: fora da praça, longe das ruas e das construções.
# com_tutu = false: o lugar do Tutu não conta (pilha que já está no chão não some quando ele chega perto).
func lugar_de_arvore(q: Vector2, com_tutu := true) -> bool:
	if na_praca(q, -1.5) or not livre(q, 1.2, false):
		return false
	for r in vias:
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q, r.a, r.b)) < r.raio + 1.5:
			return false
	for i in vila.fixos.size():
		if (com_tutu or i != vila.indice_tutu) and vila.fixos[i].grow(2).has_point(q):
			return false
	return true

func livre(p: Vector2, margem: float, estrada: bool, com_campos := true) -> bool:
	# A estrada pode encostar na borda da praça para ligar nela, mas não entrar.
	if na_praca(p, FOLGA_PRACA if estrada else 0.0):
		return false
	# 3C: campos de trigo, prontos e em obra. O molde de prédio confere os campos pelo retângulo inteiro (campos.invade).
	if com_campos and vila.campos.ocupa(p, margem):
		return false
	if estrada:
		for i in vila.fixos.size():
			var fixo: Rect2 = vila.fixos[i]
			# O Tutu parado não segura a estrada: ela é chão, e ele continua andando por cima.
			if i != vila.indice_tutu and fixo.grow(margem).has_point(p) and encosta_no_lote(fixo, p, margem):
				return false
	for r in vias:
		var distancia := p.distance_to(Geometry2D.get_closest_point_to_segment(p,r.a,r.b))
		if not estrada and distancia < r.raio + 0.15:
			return false
	return true

# Jean, 23 dez: a caixa de `fixos` é alinhada ao mundo. Com o prédio girado, os cantos dela avançam uns
# 0,5 m por cima da grama e da rua ao lado, e a estrada era recusada onde não havia nada. A estrada
# confere o lote quadrado de verdade, girado com o prédio (pronto ou em obra). Árvore
# e Tutu não têm lote girado: vale a caixa.
func encosta_no_lote(fixo: Rect2, p: Vector2, margem: float) -> bool:
	var dono := dono_do_lote(fixo)
	return dono.is_empty() or no_lote_girado(dono[0], dono[1], p, margem)

func no_lote_girado(predio: Node3D, ficha: Catalogo.Ficha, p: Vector2, margem: float) -> bool:
	var local := p - plano3(predio.position)
	if ficha.redondo:
		return local.length() <= ficha.raio_mundo() + margem
	local = local.rotated(predio.rotation.y).abs()
	return maxf(local.x, local.y) <= ficha.raio_mundo() + margem

# O ponto está no lote de verdade de `fixos`, com esta margem em volta?
func no_lote(fixo: Rect2, p: Vector2, margem := 0.0) -> bool:
	return fixo.grow(margem * 1.5).has_point(p) and encosta_no_lote(fixo, p, margem)

# Jean, 28 dez (dois prints): "Muito perto de uma construção" longe de tudo. As caixas alinhadas ao mundo de dois prédios
# girados se tocam bem antes deles, e o templo é redondo. Vale a forma de verdade dos dois lotes, com `folga` entre eles;
# árvore e Tutu, que não têm lote girado, pela caixa.
func lote_encosta(fixo: Rect2, centro: Vector2, giro: float, meio: float, redondo: bool, folga: float) -> bool:
	var dele := fixo.get_center()
	var giro_dele := 0.0
	var meia := fixo.size / 2
	var dono := dono_do_lote(fixo)
	if not dono.is_empty():
		giro_dele = dono[0].rotation.y
		meia = Vector2.ONE * dono[1].raio_mundo()
		if dono[1].redondo:
			return ate_o_quadrado(dele, centro, giro, Vector2.ZERO if redondo else Vector2.ONE * meio) < meia.x + folga + (meio if redondo else 0.0)
	if redondo:
		return ate_o_quadrado(centro, dele, giro_dele, meia) < meio + folga
	return vila.campos.sobrepoe(centro, giro, Vector2.ONE * (meio + folga), dele, giro_dele, meia)

static func ate_o_quadrado(p: Vector2, centro: Vector2, giro: float, meia: Vector2) -> float:
	return ((p - centro).rotated(giro).abs() - meia).max(Vector2.ZERO).length()

# [nó, ficha] do prédio pronto ou em obra dono da caixa de `fixos`, ou vazio.
func dono_do_lote(fixo: Rect2) -> Array:
	var meio := fixo.get_center()
	for predio: Node3D in prontos:
		if is_instance_valid(predio) and plano3(predio.position).distance_to(meio) < 0.05:
			return [predio, ficha_de(predio)]
	for obra in obras:
		if obra.tipo != "Estrada" and plano3(obra.modelo.position).distance_to(meio) < 0.05:
			return [obra.modelo, fichas[obra.tipo]]
	return []

# Construção que é uma só por cidade: já existe, pronta ou em obra?
const TEMPLO := "Templo"
const SO_UM := {TEMPLO: "MOTIVO_UM_TEMPLO", "Recanto do Tutu": "MOTIVO_UM_RECANTO", "Casa de Ofícios": "MOTIVO_UMA_CASA_DE_OFICIOS", "Pedreira": "MOTIVO_UMA_PEDREIRA",
	"Poço": "MOTIVO_UM_POCO", "Mural": "MOTIVO_UM_MURAL"}
func ja_tem(qual: String) -> bool:
	return qual in prontos.values() or obras.any(func(o): return o.tipo == qual)

const FOLGA_ENTRE_LOTES := 0.5
func validar_predio(p: Vector3) -> bool:
	var centro := Vector2(p.x,p.z)
	var rua: Vector2 = praca.centro
	var menor := INF
	for r in vias:
		var q := Geometry2D.get_closest_point_to_segment(centro,r.a,r.b)
		if centro.distance_to(q) < menor:
			rua = q
			menor = centro.distance_to(q)
	molde.position = p
	if fichas[tipo].unico and ja_tem(tipo):
		motivo_predio = tr(SO_UM[tipo])
		return false
	var h: float = fichas[tipo].raio
	# Escala B: h é o raio no espaço do modelo (o transform do molde já encolhe); hm, no mundo.
	var hm: float = fichas[tipo].raio_mundo()
	var frente = null if giro_manual else frente_para_rua(centro, hm)
	if frente != null:
		molde.rotation.y = atan2(frente.x, frente.y)
	else:
		molde.rotation.y = atan2(rua.x-p.x,rua.y-p.z) if angulo == null else angulo
	# Ímã da rua: prédio com frente, perto de uma rua, gruda com a porta pra ela.
	var vizinhas := []
	var apertado := false
	if fichas[tipo].frente and not giro_manual and ima_ligado():
		var ima = ima_da_rua(centro, hm, fichas[tipo].espacar)
		if ima != null:
			var solo = vila.solo_em(Vector3(ima[0].x, 0, ima[0].y))
			if solo != null:
				vizinhas = ima[2]
				apertado = ima[3]
				centro = ima[0]
				p = solo
				molde.position = p
				molde.rotation.y = ima[1]
	# Campo perto de outro campo: gruda na borda dele, alinhado (Jean, 22 dez), e fica na altura dele.
	var altura_do_vizinho = null
	if tipo == vila.campos.TIPO:
		var encaixe = vila.campos.encaixar(centro, Vector2.ONE * hm)
		if encaixe != null:
			var solo = vila.solo_em(Vector3(encaixe[0].x, 0, encaixe[0].y))
			if solo != null:
				centro = encaixe[0]
				p = solo
				molde.position = p
				molde.rotation.y = encaixe[1]
				altura_do_vizinho = encaixe[2]
	lote = vila.projecao(molde.transform * AABB(Vector3(-h,0,-h),Vector3(2*h,4,2*h)))
	# Um quarto do lote dentro da linha já vale. Pro campo basta um pedacinho (Jean, 30 dez).
	if not (vila.alcance.tem_lote(centro, molde.rotation.y, Vector2.ONE * hm) if tipo == vila.campos.TIPO else vila.alcance.tem_predio(centro, molde.rotation.y, hm, fichas[tipo].redondo)):
		motivo_predio = tr("ALCANCE_OBRA")
		return false
	# Na curva, colada na vizinha e sem lugar com o vão certo por perto.
	if apertado:
		motivo_predio = tr("MOTIVO_PREDIO")
		return false
	# `lote` é a caixa alinhada ao mundo; girado, o prédio é menor que ela: ela só separa quem está por perto, e quem
	# decide é a forma de verdade (campo, Jean, 23 dez; o resto, 28 dez).
	var campo: bool = tipo == vila.campos.TIPO
	for i in vila.fixos.size():
		var fixo: Rect2 = vila.fixos[i]
		# Gente e o Tutu não impedem (Jean, 23 dez): quem estiver no lugar sai antes de a obra começar
		# (rotinas.esvaziar_lotes).
		if i != vila.indice_tutu and lote.grow(0.8).intersects(fixo) and lote_encosta(fixo, centro, molde.rotation.y, hm, fichas[tipo].redondo, FOLGA_ENTRE_LOTES) and not longe_da_vizinha(fixo, centro, molde.rotation.y, hm, vizinhas):
			motivo_predio = tr("MOTIVO_PREDIO")
			return false
	# Nenhum prédio entra em campo; campo encosta em campo sem folga (pronto ou em obra).
	if vila.campos.invade(centro, molde.rotation.y, Vector2.ONE * hm):
		motivo_predio = tr("MOTIVO_CAMPO")
		return false
	for n in vila.caixas:
		var onde := Vector2(n.position.x,n.position.z)
		if n == vila.tutu.carga or n in vila.voos or n.scene_file_path == vila.ALDEAO.resource_path or not lote.grow(0.8).has_point(onde):
			continue
		if campo and not vila.campos.no_retangulo(onde, centro, molde.rotation.y, hm + 0.8):
			continue
		if n in vila.lenha.pilhas or n.scene_file_path.ends_with("/pedra.glb"):
			motivo_predio = tr("MOTIVO_PILHA" if n in vila.lenha.pilhas else "MOTIVO_PEDRA_NO_LUGAR")
			return false
		limpar.append(n)
	var alturas := PackedFloat32Array()
	# 3C: o campo é bem maior que uma casa. Com 7 × 7 pontos, uma estrada de 1,3 m passaria entre eles;
	# com 13 × 13 (a cada ~0,8 m) ela sempre cai perto de um ponto.
	var passos := maxi(6, ceili(hm / 0.8)) if hm > 3.0 else 3
	for x in range(-passos,passos+1):
		for z in range(-passos,passos+1):
			var q := centro + (Vector2(x,z)*hm/passos).rotated(-molde.rotation.y)
			var s = vila.solo_em(Vector3(q.x,0,q.y))
			if s == null or s.y < 1.3 or s.y > 40:
				motivo_predio = tr("MOTIVO_ALTO" if s != null and s.y > 40 else "MOTIVO_AGUA")
				return false
			if not livre(q,0,false,false):
				motivo_predio = tr("MOTIVO_RUA")
				return false
			alturas.append(s.y)
	# Item 13: leve aplaina na altura média, médio corta o alto e ganha base de pedra, íngreme recusa.
	var medida: Dictionary = Chao.classificar(alturas, 2.0 * hm)
	if medida.faixa == "ingreme" or (medida.faixa == "medio" and not fichas[tipo].aceita_desnivel_medio):
		motivo_predio = tr("MOTIVO_INCLINADO")
		return false
	# Campo colado: na altura do vizinho (sem isso, o chão entre os dois subia em rampa por cima da terra
	# de um deles). Só se a diferença pra média do lote for pequena; senão, recusa como ladeira.
	if altura_do_vizinho != null:
		if absf(altura_do_vizinho - medida.altura) > maxf(0.25, Chao.LEVE * 2.0 * hm) * 0.5:
			motivo_predio = tr("MOTIVO_INCLINADO")
			return false
		medida.altura = altura_do_vizinho
	# O chão ao lado de rua e de outro prédio não muda. Na casa a base cobre a diferença; no campo os
	# aldeões andam por cima, então ele precisa ficar plano de verdade.
	if tipo == vila.campos.TIPO:
		for k in alturas.size():
			if absf(alturas[k] - medida.altura) > 0.3:
				var q := centro + (Vector2(k / (2 * passos + 1) - passos, k % (2 * passos + 1) - passos) * hm / passos).rotated(-molde.rotation.y)
				if vias.any(func(r): return q.distance_to(Geometry2D.get_closest_point_to_segment(q, r.a, r.b)) < r.raio + vila.relevo.passo) or vila.fixos.any(func(f): return f.grow(vila.relevo.passo).has_point(q)):
					motivo_predio = tr("MOTIVO_INCLINADO")
					return false
	molde.position.y = medida.altura
	corte_pendente = {centro=centro, giro=molde.rotation.y, meio=hm, altura=medida.altura, medio=medida.faixa == "medio"}
	if medida.faixa == "medio":
		corte_pendente.fundo = medida.fundo
	return true

func ima_ligado() -> bool:
	return not sem_ima and not Input.is_key_pressed(KEY_SHIFT)

# As caixas alinhadas ao mundo de duas casas giradas se tocam antes das casas. Pra vizinha da mesma fileira, que o ímã
# espaçou, vale o vão de verdade entre os dois lotes girados.
func longe_da_vizinha(fixo: Rect2, centro: Vector2, giro: float, hm: float, vizinhas: Array) -> bool:
	var meio := fixo.get_center()
	for v in vizinhas:
		if meio.distance_to(v.pos) < 0.05:
			return fileira.vao(centro, Vector2(sin(giro), cos(giro)), hm, v.pos, v.porta, v.meio) >= 0.5
	return false

# A casa cabe aqui, sem encostar em construção, rua, praça ou campo? O chão fica pro validar_predio.
func cabe_na_rua(centro: Vector2, giro: float, hm: float, vizinhas: Array) -> bool:
	var caixa := Rect2(centro, Vector2.ZERO).grow(hm * (absf(cos(giro)) + absf(sin(giro))) + 0.8)
	for i in vila.fixos.size():
		if i != vila.indice_tutu and caixa.intersects(vila.fixos[i]) and lote_encosta(vila.fixos[i], centro, giro, hm, false, FOLGA_ENTRE_LOTES) and not longe_da_vizinha(vila.fixos[i], centro, giro, hm, vizinhas):
			return false
	for x in range(-2, 3):
		for z in range(-2, 3):
			var q := centro + (Vector2(x, z) * hm * 0.5).rotated(-giro)
			if na_praca(q) or setores_vias.get(Vector2i((q / SETOR_VIA).floor()), []).any(func(r): return q.distance_to(Geometry2D.get_closest_point_to_segment(q, r.a, r.b)) < r.raio + 0.15):
				return false
	return not vila.campos.invade(centro, giro, Vector2.ONE * hm)

# Rua mais perto do centro (eixo) e o lugar certo na frente dela: [centro, giro, vizinhas, apertado] ou null se o molde está longe disso. Na casa, se há outra
# casa na mesma rua e do mesmo lado perto de ESPACO_ENTRE_CASAS, acerta o espaçamento com ela. Com uma curva por perto,
# a conta é a da fileira.gd.
func ima_da_rua(centro: Vector2, hm: float, espacar: bool) -> Variant:
	var melhor = null
	var perto := INF
	var em_cima := {}
	for r in vias:
		if r.a.distance_to(r.b) < 0.3:
			continue
		var q := Geometry2D.get_closest_point_to_segment(centro, r.a, r.b)
		var d := centro.distance_to(q)
		var certo: float = r.raio + AFASTAMENTO_DA_RUA + hm
		if absf(d - certo) > ALCANCE_DO_IMA or d >= perto:
			continue
		var eixo: Vector2 = (r.b - r.a).normalized()
		var normal := (centro - q) - eixo * eixo.dot(centro - q)
		# Bem em cima do eixo ou além da ponta, alinhado com ela: sem lado definido, sem ímã.
		if normal.length() < 0.05:
			if em_cima.is_empty() or d < em_cima.d:
				em_cima = {via = r, q = q, d = d, certo = certo}
			continue
		normal = normal.normalized()
		perto = d
		melhor = {q = q, eixo = eixo, normal = normal, certo = certo, via = r}
	if espacar:
		# Numa curva o pedaço ao lado não serve no lugar deste: o molde pularia pra ele.
		var daqui = em_cima if not em_cima.is_empty() and em_cima.d < perto else melhor
		if daqui != null and fileira.curva_perto(daqui.via, daqui.q):
			var lugar = fileira.lugar(daqui.via, centro, hm, daqui.certo)
			if lugar == null:
				fileira.esquecer()
			return lugar
	fileira.esquecer()
	if melhor == null:
		return null
	var vizinhas := []
	var novo: Vector2 = melhor.q + melhor.normal * melhor.certo
	if espacar:
		var vizinho = null
		var menor := INF
		for casa in prontos.keys() + obras.filter(func(o): return o.tipo == tipo).map(func(o): return o.modelo):
			if not is_instance_valid(casa) or (casa in prontos and not ficha_de(casa).espacar):
				continue
			var c2 := Vector2(casa.position.x, casa.position.z)
			var lado: float = (c2 - melhor.q).dot(melhor.normal)
			var ao_longo: float = (c2 - novo).dot(melhor.eixo)
			if absf(lado - melhor.certo) > 0.8 or absf(absf(ao_longo) - ESPACO_ENTRE_CASAS) > ALCANCE_DO_IMA or absf(ao_longo) >= menor:
				continue
			menor = absf(ao_longo)
			vizinhas = [fileira.casa(casa, ficha_de(casa) if casa in prontos else fichas[tipo])]
			vizinho = c2 - melhor.eixo * signf(ao_longo) * ESPACO_ENTRE_CASAS
		if vizinho != null:
			# Na fileira do vizinho, mas na mesma distância da beirada (o vizinho pode estar um pouco fora).
			novo = vizinho + melhor.normal * (melhor.certo - (vizinho - melhor.q).dot(melhor.normal))
	var porta: Vector2 = -melhor.normal
	return [novo, atan2(porta.x, porta.y), vizinhas, false]

# Ponto de entrega na frente da porta (do lado de fora do lote, acessível): a estrada desenhada perto é
# atraída pra ele, e a 3D usa o mesmo pra entregar trigo no celeiro.
func ponto_de_entrega(predio: Node3D) -> Vector2:
	var giro: float = predio.rotation.y
	var frente := Vector2(sin(giro), cos(giro))
	var hm: float = fichas[prontos[predio]].raio_mundo() if predio in prontos else fichas["Casa"].raio_mundo()
	return Vector2(predio.position.x, predio.position.z) + frente * (hm + AFASTAMENTO_DA_RUA)

# Onde a ponta da estrada atraída pela entrada para: na frente da porta, com a beirada da rua a
# AFASTAMENTO_DA_RUA dela (como as casas da fileira) e fora dos lotes vizinhos. Null se não cabe em 3 m.
func entrada_da_rua(predio: Node3D) -> Variant:
	var giro: float = predio.rotation.y
	var frente := Vector2(sin(giro), cos(giro))
	var base := ponto_de_entrega(predio) + frente * MEIA_LARGURA
	for k in 13:
		var q := base + frente * 0.25 * k
		if livre(q, MEIA_LARGURA, true):
			return q
	return null

# Prédio com frente cuja porta não tem rua perto (nem caminho da porta): a estrada é atraída pra ele.
func sem_rua(predio: Node3D) -> bool:
	if predio in caminhos:
		return false
	var e := ponto_de_entrega(predio)
	for r in vias:
		if r.get("pronta", false) and e.distance_to(Geometry2D.get_closest_point_to_segment(e, r.a, r.b)) < r.raio + DISTANCIA_PORTA:
			return false
	return true

# Perto de uma rua ou da praça, a porta fica virada para ela e o prédio alinhado com ela.
# Devolve a direção da porta, ou null se não há rua perto.
func frente_para_rua(centro: Vector2, h: float) -> Variant:
	var melhor = null
	var perto := INF
	for r in vias:
		var q := Geometry2D.get_closest_point_to_segment(centro,r.a,r.b)
		var d := centro.distance_to(q)
		if d > h + r.raio + 4.5 or d >= perto or d < 0.01:
			continue
		var eixo: Vector2 = (r.b - r.a).normalized()
		var lado: Vector2 = (q - centro) - eixo * eixo.dot(q - centro)
		# Na ponta da rua, alinhado com ela, vira para a ponta.
		melhor = (lado if lado.length() > 0.5 else q - centro).normalized()
		perto = d
	var ate_praca := praca.distancia(centro)
	if ate_praca > 0.01 and ate_praca <= h + 4.5 and ate_praca < perto:
		melhor = praca.frente(centro)
	return melhor

func validar_estrada(p: Vector3) -> bool:
	var visual: MeshInstance3D = molde.get_child(0)
	troca = {}
	if inicio == null and piso == "ladrilho":
		troca = terra_sob(Vector2(p.x,p.z))
	if not troca.is_empty():
		return mostrar_troca(visual)
	if inicio == null:
		fim = encaixe(Vector2(p.x,p.z))
		# Item 28: marca de começo pintada no chão (anel fino, meio transparente, rente ao relevo), sem
		# atravessar criatura, casa ou árvore.
		if anel_feito_em != fim or not visual.mesh is ArrayMesh:
			visual.mesh = anel_no_chao(fim)
			anel_feito_em = fim
		visual.position = Vector3.ZERO
		visual.visible = true
		esconder_guia()
		cauda.mesh = null
		trava = ""
		ultimo_trecho = null
		devolver_grama()
		return false
	visual.position = Vector3.ZERO
	visual.visible = true
	# Clicou na praça: enquanto nada foi traçado, o começo é onde a mão deixa a praça.
	if puxada != null and trilha.size() <= 1:
		inicio = praca.saida(puxada, Vector2(p.x,p.z))
	if trilha.is_empty() or trilha[0] != inicio:
		trilha = PackedVector2Array([inicio])
	trava = ""
	seguir_mouse(Vector2(p.x,p.z))
	atualizar_guia()
	fim = trilha[trilha.size()-1]
	desenhar_cauda(Vector2(p.x,p.z))
	var comprimento := comprimento_da_trilha(trilha)
	if comprimento < 0.1:
		devolver_grama()
		visual.mesh = anel_no_chao(inicio) if puxada != null else null
		ruim.mesh = null
		ultimo_trecho = null
		motivo = ""
		return false
	# O relevo e as construções não mudam enquanto o traçado é o mesmo. Objetos e estoque são reavaliados sempre.
	if typeof(ultimo_trecho) != TYPE_PACKED_VECTOR2_ARRAY or ultimo_trecho != trilha:
		ultimo_trecho = trilha.duplicate()
		relevo_ok = desenhar_faixa()
		esconder_grama()
	elif grama_pendente:
		esconder_grama()
	contar_de_graca()
	custo = preco_base(nome_na_mao()) * (custo_trilha - gratis.count(true))
	var ok := relevo_ok
	var pedras := []
	for n in vila.caixas:
		if n == vila.tutu.carga or n in vila.voos or n.scene_file_path == vila.ALDEAO.resource_path:
			continue
		var pos := Vector2(n.position.x,n.position.z)
		if distancia_da_trilha(pos, trilha) < MEIA_LARGURA + 1.2:
			if n in vila.lenha.pilhas or n.scene_file_path.ends_with("/pedra.glb"):
				ok = false
				pedras.append(pos)
			else:
				limpar.append(n)
	if pedras:
		desenhar_faixa(pedras)
		if motivo == "":
			motivo = tr("MOTIVO_PEDRA")
		ultimo_trecho = null
	# A área pode ter encolhido com a estrada na mão.
	if ok and not Array(trilha).all(func(q): return vila.alcance.tem(q, 0.5)):
		ok = false
		motivo = tr("ALCANCE_OBRA")
	if ok and not (ligado(inicio, true) or ligado(fim, true)):
		ok = false
		motivo = tr("MOTIVO_LIGUE")
	return ok

# Rua de graça que ainda resta pra puxar, em metros.
func resta_de_graca() -> float:
	return vila.cidade.ruas.get("gratis", 0.0)

# Do começo da rua pra ponta, os trechos cobrados saem de graça enquanto restar metro; o trecho em que ela acaba ainda sai
# inteiro. Gasta em metros redondos, e assim o recado e o que resta sempre fecham.
func contar_de_graca() -> void:
	gratis = []
	gasta_de_graca = 0.0
	var resta := resta_de_graca()
	for k in cobra.size():
		gratis.append(cobra[k] and resta - gasta_de_graca >= 0.5)
		if gratis[k]:
			gasta_de_graca = minf(resta, gasta_de_graca + metros_novos[k])
	gasta_de_graca = minf(resta, roundf(gasta_de_graca))

# A estrada de terra inteira acende no molde, com o preço de trocar o piso. Em obra ainda não dá.
func mostrar_troca(visual: MeshInstance3D) -> bool:
	var faixa: MeshInstance3D = troca.modelo.get_child(0)
	visual.mesh = faixa.mesh
	visual.position = troca.modelo.position + Vector3.UP * 0.05
	visual.visible = true
	anel_feito_em = null
	esconder_guia()
	cauda.mesh = null
	ruim.mesh = null
	trava = ""
	ultimo_trecho = null
	devolver_grama()
	custo = preco_base(ESTRADA_DE_LADRILHO) * troca.cobra.count(true)
	motivo = tr("MOTIVO_TERRA_EM_OBRA") if troca in obras else ""
	return motivo == ""

# Troca o piso de uma estrada de terra pronta, por cima dela: o traçado, as curvas e as junções são os mesmos, e ela segue
# servindo de rua. Cada trecho vira ladrilho quando os aldeões trazem a pedra e assentam.
func trocar(o: Dictionary) -> void:
	o.piso = "ladrilho"
	o.feito = 0.0
	o.feitos.fill(0.0)
	o.pagos.fill(false)
	o.gratis.fill(false)
	marcar_sobre_terra(o)
	o.parada = false
	o.erase("postos")
	o.alvo = alvo_do_trecho(o, 0)
	o.placa = BARRA_OBRA.instantiate()
	o.posicao_placa = vila.solo_em(o.alvo) + Vector3.UP * 2
	o.placa.hide()
	vila.add_child(o.placa)
	obras.append(o)
	# A malha volta a ter uma superfície por trecho.
	redesenhar_estrada(o)
	conferir(o)
	vila.som.tocar("obra")
	selecionar(ESTRADA_DE_LADRILHO)

func marcar_sobre_terra(o: Dictionary) -> void:
	o.sobre_terra = true
	for k in o.trechos:
		for via in o.vias[k]:
			via.piso = o.piso
			via.pronta = true
			via.sobre_terra = true
			vila.rotinas.marcar_via(via)
		pintar_trecho(o, k)

# O material de cada trecho: escuro enquanto está em obra, clareia até ficar pronto. Na troca, terra até alguém assentar.
func pintar_trecho(o: Dictionary, k: int) -> void:
	var intocado: bool = o.get("sobre_terra", false) and o.feitos[k] <= 0.0
	var qual: String = "terra" if intocado else o.piso
	if o.pisos[k] == null or o.pisos[k].get_meta("piso") != qual:
		o.pisos[k] = material_do_piso(qual).duplicate()
		o.pisos[k].set_meta("piso", qual)
		if o.superficies[k] >= 0 and o.superficies[k] < o.modelo.get_child(0).mesh.get_surface_count():
			o.modelo.get_child(0).set_surface_override_material(o.superficies[k], o.pisos[k])
	var cor := Color.WHITE if intocado else OBRA_ESTRADA.lerp(Color.WHITE, clampf(o.feitos[k] / TRABALHO_TRECHO, 0, 1))
	if o.pisos[k] is ShaderMaterial:
		o.pisos[k].set_shader_parameter("tinta", cor)
	else:
		o.pisos[k].albedo_color = cor

# Item 22: a estrada nunca para em silêncio. Do ponto onde o traçado travou até a mão, uma faixa
# vermelha fina colada no chão; o motivo vai para o aviso. O trecho verde continua valendo.
func desenhar_cauda(mao: Vector2) -> void:
	if trava == "" or fim == null or mao.distance_to(fim) < 1.5:
		trava = ""
		cauda.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a: Vector2 = fim
	var lado := a.direction_to(mao).orthogonal() * MEIA_LARGURA * 0.6
	var passos := clampi(ceili(a.distance_to(mao) / 1.5), 1, 80)
	var antes := []
	for i in passos + 1:
		var c := a.lerp(mao, float(i) / passos)
		var par := []
		for q in [c - lado, c + lado]:
			var s = vila.solo_em(Vector3(q.x, 0, q.y))
			par.append(Vector3(q.x, (s.y if s != null else 0.0) + 0.16, q.y))
		if not antes.is_empty():
			for v in [antes[0], par[0], antes[1], antes[1], par[0], par[1]]:
				st.add_vertex(v)
		antes = par
	st.generate_normals()
	cauda.mesh = st.commit()

func modo_do_tracado() -> String:
	if modo_forcado != "":
		return modo_forcado
	if Input.is_key_pressed(KEY_SHIFT):
		return "livre"
	if Input.is_key_pressed(KEY_CTRL):
		return "reta"
	return "assistido"

# Eixo da rua (ou da praça) de onde a estrada sai: base dos encaixes de 45° e 90°.
func eixo_da_origem() -> Vector2:
	var perto := INF
	var ini: Vector2 = inicio
	var melhor := praca.eixo(ini)
	for r in vias:
		var d := ini.distance_to(Geometry2D.get_closest_point_to_segment(ini, r.a, r.b))
		if d < r.raio + 1.5 and d < perto and r.a.distance_to(r.b) > 0.01:
			perto = d
			melhor = (r.b - r.a).normalized()
	return melhor

func encaixe_angular(mira: Vector2, eixo: Vector2) -> Vector2:
	var k := roundf(eixo.angle_to(mira) / (PI / 4))
	var alvo := eixo.rotated(k * PI / 4)
	return alvo if absf(alvo.angle_to(mira)) <= ENCAIXE_ANGULO else Vector2.ZERO

# Rua vizinha quase paralela à mira, perto da ponta: a direção dela no sentido da mira (ou zero).
# Se houver mais de uma, vale a mais perto. A rua de onde a estrada sai fica de fora (está colada).
func paralela_perto(p: Vector2, mira: Vector2) -> Vector2:
	var melhor := Vector2.ZERO
	var menor := INF
	var setor := Vector2i((p / SETOR_VIA).floor())
	var alcance := ceili(PARALELA_LONGE / SETOR_VIA)
	for dx in range(-alcance, alcance + 1):
		for dz in range(-alcance, alcance + 1):
			for r in setores_vias.get(setor + Vector2i(dx, dz), []):
				var eixo: Vector2 = r.b - r.a
				var tamanho := eixo.length()
				if tamanho < 0.3:
					continue
				eixo /= tamanho
				var a: Vector2 = r.a
				var t := (p - a).dot(eixo)
				if t < -1.5 or t > tamanho + 1.5:
					continue
				var lado := absf(eixo.cross(p - a))
				if lado < r.raio + MEIA_LARGURA + 0.6 or lado > PARALELA_LONGE or lado >= menor:
					continue
				var d := eixo if eixo.dot(mira) >= 0 else -eixo
				if absf(d.angle_to(mira)) <= ENCAIXE_PARALELO:
					menor = lado
					melhor = d
	return melhor

# Item 21: direção de encaixe para o mouse c, com a reta saindo de base. 45°/90°/continuação da rua de
# origem pela distância do mouse à reta (com histerese); senão, paralela a uma rua vizinha.
func encaixe_por_distancia(base: Vector2, c: Vector2, ponta: Vector2, rumo := Vector2.ZERO) -> Vector2:
	var ate := c - base
	# Reta que a estrada já seguia solta com SOLTA; virada de 45°/90° pega no caminho solta antes, senão
	# uma curva (uma volta, um retorno) vira quadrado.
	var solta := SOLTA if reta_seguida else SOLTA_VIRADA
	if reta_grudada != Vector2.ZERO and ate.dot(reta_grudada) > 0.3 and absf(reta_grudada.cross(ate)) <= solta:
		return reta_grudada
	reta_grudada = Vector2.ZERO
	var eixo := eixo_da_origem()
	var menor := GRUDA
	# No meio de uma curva a estrada ainda vem atrás do mouse: só gruda saindo da origem ou depois de
	# GRUDA_DESDE m de reta (a estrada já assentou na direção do mouse).
	if trilha.size() > 1 and base.distance_to(ponta) < GRUDA_DESDE:
		return Vector2.ZERO if base.distance_to(c) <= 0.5 else paralela_perto(ponta, base.direction_to(c))
	# Só com rua ou praça na origem (é dela que saem os 45° e 90°). Com o mouse ainda muito perto da
	# origem qualquer direção cabe na distância: para grudar, até GRUDA_ANGULO da reta.
	for k in (8 if origem_com_eixo() else 0):
		var candidata := eixo.rotated(k * PI / 4)
		var distancia := absf(candidata.cross(ate))
		# Seguir reto na direção em que a estrada já vai: pela distância. Virar para outra (45°, 90°): o mouse
		# também tem de mirar nela (ENCAIXE_ANGULO), senão uma curva que passa perto gruda sem querer.
		var mesma := rumo != Vector2.ZERO and absf(candidata.angle_to(rumo)) < deg_to_rad(1.0)
		var limite := GRUDA_ANGULO if mesma else (ENCAIXE_SAIDA if trilha.size() == 1 and direcao_inicial != Vector2.ZERO else ENCAIXE_ANGULO)
		if ate.dot(candidata) > 0.3 and distancia <= menor and absf(candidata.angle_to(ate)) <= limite:
			menor = distancia
			reta_grudada = candidata
			reta_seguida = mesma
	if reta_grudada != Vector2.ZERO:
		return reta_grudada
	return paralela_perto(ponta, base.direction_to(c)) if base.distance_to(c) > 0.5 else Vector2.ZERO

func origem_com_eixo() -> bool:
	var ini: Vector2 = inicio
	if na_praca(ini, -2.0):
		return true
	for r in vias:
		if ini.distance_to(Geometry2D.get_closest_point_to_segment(ini, r.a, r.b)) < r.raio + 1.5:
			return true
	return false

# 45°/90° da rua de origem primeiro; senão, paralela a uma rua vizinha.
func encaixe_do_tracado(p: Vector2, mira: Vector2) -> Vector2:
	var angular := encaixe_angular(mira, eixo_da_origem())
	return angular if angular != Vector2.ZERO else paralela_perto(p, mira)

# Direção encaixada em que a ponta está agora (zero se não está encaixada ou no modo livre).
func alinhamento_da_ponta() -> Vector2:
	var n := trilha.size()
	if n < 2 or modo_do_tracado() == "livre":
		return Vector2.ZERO
	var d := trilha[n-2].direction_to(trilha[n-1])
	# Prolongar a ponta no próprio eixo não indica uma rua paralela.
	var prolongando := direcao_inicial != Vector2.ZERO and absf(direcao_inicial.angle_to(d)) < deg_to_rad(0.1)
	var e := paralela_perto(trilha[n-1], d) if prolongando else encaixe_do_tracado(trilha[n-1], d)
	return d if e != Vector2.ZERO and absf(e.angle_to(d)) < deg_to_rad(0.1) else Vector2.ZERO

func esconder_guia() -> void:
	if guia:
		guia.hide()
	guia_feita = []

# Traços dourados de 0,6 m, a cada metro, à frente da ponta, rentes ao chão.
func atualizar_guia() -> void:
	var d := alinhamento_da_ponta()
	if d == Vector2.ZERO:
		esconder_guia()
		return
	var ponta := trilha[trilha.size()-1]
	if guia_feita == [ponta, d] and guia and guia.visible:
		return
	guia_feita = [ponta, d]
	if guia == null:
		guia = MeshInstance3D.new()
		var ouro := StandardMaterial3D.new()
		ouro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ouro.albedo_color = Color("ffd76a")
		ouro.no_depth_test = true
		guia.material_override = ouro
		guia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vila.add_child(guia)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lado := d.orthogonal() * 0.08
	var k := 0.6
	while k + 0.6 <= GUIA_COMPRIMENTO:
		var cantos := []
		for q: Vector2 in [ponta + d * k - lado, ponta + d * k + lado, ponta + d * (k + 0.6) + lado, ponta + d * (k + 0.6) - lado]:
			var solo = vila.solo_em(Vector3(q.x, 0, q.y))
			cantos.append(Vector3(q.x, (solo.y if solo != null else 0.0) + 0.12, q.y))
		for v in [cantos[0], cantos[1], cantos[2], cantos[0], cantos[2], cantos[3]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
		k += 1.0
	guia.mesh = st.commit()
	guia.show()

# Começo da reta em que a ponta está: volta enquanto os pedaços seguem a mesma direção.
func comeco_da_reta() -> Vector2:
	var n := trilha.size()
	if n < 2:
		return trilha[0]
	var rumo := trilha[n-2].direction_to(trilha[n-1])
	var j := n - 2
	while j > 0 and absf(trilha[j-1].direction_to(trilha[j]).angle_to(rumo)) < deg_to_rad(0.5):
		j -= 1
	return trilha[j]

# Ctrl: uma reta só, do começo ao mouse (com o encaixe de 45°/90° ou paralelo).
func tracar_reta(c: Vector2) -> void:
	trilha.resize(1)
	var ini: Vector2 = inicio
	var mira := ini.direction_to(c)
	var encaixado := encaixe_por_distancia(ini, c, ini, direcao_inicial)
	var direcao := encaixado if encaixado != Vector2.ZERO else mira
	var alcance := minf((c - ini).dot(direcao), MAX_ESTRADA)
	if (c - ini).dot(direcao) > MAX_ESTRADA + PASSO:
		trava = tr("MOTIVO_COMPRIDA") % int(MAX_ESTRADA)
	var total := 0.0
	while total + PASSO <= alcance:
		var ponta := trilha[trilha.size()-1]
		var novo := ponta + direcao * PASSO
		if na_praca(novo, FOLGA_PRACA):
			return
		if not vila.alcance.tem(novo):
			trava = tr("ALCANCE_OBRA")
			return
		trilha.append(novo)
		total += PASSO
	# Na ponta, gruda numa rua ou na praça perto, se isso não entortar para trás.
	if trilha.size() >= 2:
		var ultimo := trilha[trilha.size()-1]
		var grudado := grudar(ultimo, total)
		if (grudado - trilha[trilha.size()-2]).dot(direcao) > 0.3:
			trilha[trilha.size()-1] = grudado

# Cresce ou recua a ponta do traçado conforme o mouse.
func seguir_mouse(c: Vector2) -> void:
	var modo := modo_do_tracado()
	if modo == "reta":
		tracar_reta(c)
		return
	# Voltar: o mouse passando de volta por cima do traçado apaga até ali. Perto da ponta, basta passar
	# perto; mais atrás, só voltando contra o sentido do traçado (revisão do GPTÉCO, 22 dez).
	var movimento := c - mouse_anterior if mouse_anterior.is_finite() else Vector2.ZERO
	mouse_anterior = c
	var arco := 0.0
	var i := trilha.size() - 1
	while i > 0:
		var a := trilha[i-1]
		var b := trilha[i]
		var q := Geometry2D.get_closest_point_to_segment(c, a, b)
		var voltando := arco <= RECUO_PERTO or (movimento.length() > 0.05 and movimento.normalized().dot(a.direction_to(b)) < -0.5)
		if voltando and c.distance_to(q) <= 1.2 and q.distance_to(b) > 0.3:
			trilha.resize(i)
			if q.distance_to(a) > 0.3:
				trilha.append(q)
			return
		arco += a.distance_to(b)
		i -= 1
	# Seguir: a ponta anda em passos de 1 m na direção do mouse, virando no máximo 15° por passo.
	var total := comprimento_da_trilha(trilha)
	for passo in 120:
		var ponta := trilha[trilha.size()-1]
		var falta := ponta.distance_to(c)
		if falta < PASSO:
			return
		if total + PASSO > MAX_ESTRADA:
			# Só avisa com a mão adiante da ponta; mão para trás é o jogador recuando.
			var sentido := trilha[trilha.size()-2].direction_to(ponta) if trilha.size() >= 2 else ponta.direction_to(c)
			if (c - ponta).dot(sentido) > 0:
				trava = tr("MOTIVO_COMPRIDA") % int(MAX_ESTRADA)
			return
		var direcao := ponta.direction_to(c)
		var saida := direcao_inicial
		if saida == Vector2.ZERO and normal_inicial != Vector2.ZERO:
			saida = normal_inicial if normal_inicial.dot(direcao) >= 0 else -normal_inicial
		var rumo := trilha[trilha.size()-2].direction_to(ponta) if trilha.size() >= 2 else saida
		if modo == "assistido":
			var base := comeco_da_reta()
			var encaixado := encaixe_por_distancia(base, c, ponta, rumo)
			# Item 21: desvio em metros do mouse à reta em que a ponta está.
			var desvio := INF
			if rumo != Vector2.ZERO and (c - base).dot(rumo) > 0:
				desvio = absf(rumo.cross(c - base))
			# O encaixe em 45°/90° vem antes de manter a reta: puxa a reta quase certa para o ângulo exato.
			if encaixado != Vector2.ZERO:
				direcao = encaixado
				if absf(rumo.angle_to(encaixado)) < 0.001 and (c - ponta).dot(encaixado) < PASSO:
					return
			elif desvio <= RETA_ATE:
				direcao = rumo
				# Segue reto até ficar ao lado do mouse, sem passar dele.
				if (c - ponta).dot(rumo) < PASSO:
					return
			elif desvio < CURVA_DESDE:
				direcao = rumo.slerp(direcao, (desvio - RETA_ATE) / (CURVA_DESDE - RETA_ATE))
		# Encaixe de 45°/90° no primeiro passo: sai em canto, sem o limite de giro.
		var canto := modo == "assistido" and trilha.size() == 1 and direcao_inicial != Vector2.ZERO and reta_grudada != Vector2.ZERO and direcao.is_equal_approx(reta_grudada)
		if (trilha.size() >= 2 or saida != Vector2.ZERO) and not canto:
			var antes := rumo
			var giro := antes.angle_to(direcao)
			if absf(giro) > GIRO_MAX:
				direcao = antes.rotated(signf(giro) * GIRO_MAX)
				# Curva fechada demais para alcançar o mouse: espera o mouse abrir mais a curva.
				if (ponta + direcao * PASSO).distance_to(c) >= falta:
					trava = tr("MOTIVO_CURVA")
					return
		var novo := grudar(ponta + direcao * PASSO, total + PASSO)
		# Grudar nunca puxa a ponta para trás.
		if (novo - ponta).dot(direcao) < 0.3:
			novo = ponta + direcao * PASSO
		# Grudou na borda da praça: para ali, não entra nela.
		if na_praca(novo, FOLGA_PRACA):
			return
		if not vila.alcance.tem(novo):
			trava = tr("ALCANCE_OBRA")
			return
		trilha.append(novo)
		total += PASSO

# Chegou perto de uma rua, da praça ou do próprio traçado (longe da ponta): gruda para ligar certinho.
# Rua e o próprio traçado: no meio (a parte em cima vira junção e não é desenhada). Praça: meio metro para dentro da borda.
func grudar(p: Vector2, total: float) -> Vector2:
	if total < 5.0:
		return p
	var melhor := p
	var folga := INF
	var alvo = null
	var repetido := total - grude_arco < 3.0
	for r in vias:
		if repetido and is_same(r, grude_alvo):
			continue
		var q := Geometry2D.get_closest_point_to_segment(p, r.a, r.b)
		var d := p.distance_to(q)
		if d < r.raio + 1.2 and d - r.raio < folga:
			folga = d - r.raio
			alvo = r
			melhor = q
	var ate_praca := praca.distancia(p)
	if not (repetido and is_same("praca", grude_alvo)) and ate_praca > 0.0 and ate_praca < 2.5 and ate_praca < folga:
		folga = ate_praca
		alvo = "praca"
		melhor = praca.encosto(p, 0.5)
	# Jean (22 dez): perto da entrada de um prédio com frente que ainda não tem rua, a ponta gruda no ponto
	# de entrega dele (na frente da porta).
	for predio: Node3D in prontos:
		if not is_instance_valid(predio) or not ficha_de(predio).frente or (repetido and is_same(predio, grude_alvo)):
			continue
		if p.distance_to(ponto_de_entrega(predio)) > IMA_DA_ENTRADA + 4.0:
			continue
		var e = entrada_da_rua(predio) if sem_rua(predio) else null
		if e == null:
			continue
		var d := p.distance_to(e)
		if d < IMA_DA_ENTRADA and d < folga:
			folga = d
			alvo = predio
			melhor = e
	var arco := 0.0
	for i in range(1, trilha.size()):
		var pedaco := trilha[i-1].distance_to(trilha[i])
		if arco + pedaco < total - 5.0 and not (repetido and is_same("propria", grude_alvo)):
			var q := Geometry2D.get_closest_point_to_segment(p, trilha[i-1], trilha[i])
			if p.distance_to(q) < 2.5 and p.distance_to(q) - MEIA_LARGURA < folga:
				folga = p.distance_to(q) - MEIA_LARGURA
				alvo = "propria"
				melhor = q
		arco += pedaco
	if alvo != null:
		grude_alvo = alvo
		grude_arco = total
	return melhor

static func comprimento_da_trilha(pontos: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, pontos.size()):
		total += pontos[i-1].distance_to(pontos[i])
	return total

static func distancia_da_trilha(p: Vector2, pontos: PackedVector2Array) -> float:
	var menor := INF if pontos.size() > 1 else (p.distance_to(pontos[0]) if pontos.size() == 1 else INF)
	for i in range(1, pontos.size()):
		menor = minf(menor, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pontos[i-1], pontos[i])))
	return menor

# Ponto e direção a uma fração do comprimento do traçado.
static func ponto_da_trilha(pontos: PackedVector2Array, fracao: float) -> Array:
	var alvo := comprimento_da_trilha(pontos) * clampf(fracao, 0, 1)
	for i in range(1, pontos.size()):
		var trecho := pontos[i-1].distance_to(pontos[i])
		if alvo <= trecho or i == pontos.size()-1:
			return [pontos[i-1].lerp(pontos[i], clampf(alvo/maxf(trecho,0.001),0,1)), pontos[i-1].direction_to(pontos[i])]
		alvo -= trecho
	return [pontos[0], Vector2.RIGHT]

# Pontos a cada 2/3 m ao longo do traçado, com a direção de cada um.
static func amostras(pontos: PackedVector2Array) -> Array:
	var lista := []
	var comprimento := comprimento_da_trilha(pontos)
	var passos := clampi(ceili(comprimento*1.5),1,int(MAX_ESTRADA*1.5)+1)
	for i in passos+1:
		lista.append(ponto_da_trilha(pontos, float(i)/passos))
	# Direção média dos vizinhos, para a faixa não abrir nem dobrar nas curvas.
	for i in lista.size():
		var a: Vector2 = lista[maxi(i-1,0)][0]
		var b: Vector2 = lista[mini(i+1,lista.size()-1)][0]
		if a.distance_to(b) > 0.001:
			lista[i][1] = a.direction_to(b)
	return lista

static func inclinado(desnivel: float, distancia: float, limite := INCLINACAO_MAXIMA) -> bool:
	return absf(desnivel) > distancia * tan(deg_to_rad(limite)) + 0.00001

# Quais intervalos do eixo são íngremes (o i termina no ponto i). Recusa a média de TRECHO_DA_INCLINACAO acima
# do limite, e pinta nela só os intervalos que passam dele; ou um intervalo que sozinho já é degrau.
# alturas: INF onde não há chão.
static func rampas_do_eixo(lista: Array, alturas: Array, passo: float) -> Array:
	var rampas := []
	rampas.resize(lista.size())
	rampas.fill(false)
	var fortes := []
	var arco := [0.0]
	for i in lista.size():
		if i > 0:
			arco.append(arco[-1] + lista[i-1][0].distance_to(lista[i][0]))
		var tem: bool = i > 0 and is_finite(alturas[i]) and is_finite(alturas[i-1])
		fortes.append(tem and inclinado(alturas[i]-alturas[i-1], arco[i]-arco[i-1]))
		rampas[i] = fortes[i] and inclinado(alturas[i]-alturas[i-1], arco[i]-arco[i-1], INCLINACAO_CURTA)
	var vao := clampi(roundi(TRECHO_DA_INCLINACAO / maxf(passo, 0.001)), 1, maxi(lista.size()-1, 1))
	for i in range(vao, lista.size()):
		var j := i - vao
		if is_finite(alturas[i]) and is_finite(alturas[j]) and inclinado(alturas[i]-alturas[j], arco[i]-arco[j]):
			for k in range(j+1, i+1):
				rampas[k] = rampas[k] or fortes[k]
	return rampas

# O chão entre duas amostras pode passar da faixa, um fio no gramado e mais na crista de um barranco baixo: as duas
# sobem só o que falta para sobrar FOLGA_NA_CRISTA. Pela grade do relevo (altura_em), mais barata que o raio.
const FOLGA_NA_CRISTA := 0.03
func erguer_nas_cristas(pontos: Array) -> void:
	var subir := []
	subir.resize(pontos.size())
	subir.fill(0.0)
	for i in range(1, pontos.size()):
		var a: Array = pontos[i-1].colunas
		var b: Array = pontos[i].colunas
		var falta := 0.0
		# No meio de cada coluna, da diagonal de cada quadro e, de través, entre as colunas.
		for k in COLUNAS.size() * 3 - 2:
			var j := k - COLUNAS.size() * 2 + 1
			var meio: Vector3 = (b[j] + b[j + 1]) / 2 if j >= 0 else (a[(k + 1) / 2] + b[k / 2]) / 2
			falta = maxf(falta, vila.relevo.altura_em(meio.x, meio.z) + FOLGA_NA_CRISTA - meio.y)
		subir[i-1] = maxf(subir[i-1], falta)
		subir[i] = maxf(subir[i], falta)
	for i in pontos.size():
		if subir[i] > 0.0:
			pontos[i].extra += subir[i]
			for k in COLUNAS.size():
				pontos[i].colunas[k].y += subir[i]

# Canto de junção e ponta redonda têm triângulos compridos: onde o chão se afasta do meio de um deles, ele é dividido e
# cada pedaço assenta no chão. Assim nada fura a faixa, e uma camada não encosta na de baixo.
const DESVIO_DO_CHAO := 0.003
func assentar_triangulo(st: SurfaceTool, tri: Array, acima: float, vezes := 2) -> void:
	if vezes > 0:
		var meios := [(tri[0] + tri[1]) / 2, (tri[1] + tri[2]) / 2, (tri[2] + tri[0]) / 2]
		var divide := false
		for q in 3:
			var y: float = vila.relevo.altura_em(meios[q].x, meios[q].z) + acima
			# Fora da ilha não há chão: fica como está, na prévia vermelha.
			if is_finite(y):
				divide = divide or absf(y - meios[q].y) > DESVIO_DO_CHAO
				meios[q].y = y
		if divide:
			for parte in [[tri[0], meios[0], meios[2]], [meios[0], tri[1], meios[1]], [meios[2], meios[1], tri[2]], meios]:
				assentar_triangulo(st, parte, acima, vezes - 1)
			return
	for q: Vector3 in tri:
		st.set_normal(Vector3.UP)
		st.set_uv(uv_mundo(plano3(q)))
		st.add_vertex(q)

# De través a faixa tem 1,3 m: acima do limite, ela só é recusada se a encosta continua dos dois lados
# (a mesma média de 3 m, com o eixo no meio) ou se é degrau.
func tombada(ponto: Dictionary) -> bool:
	var entre: Vector3 = ponto.bordas[1] - ponto.bordas[0]
	var largura := Vector2(entre.x, entre.z).length()
	if not inclinado(entre.y, largura):
		return false
	if inclinado(entre.y, largura, INCLINACAO_CURTA):
		return true
	var lado: Vector2 = ponto.dir.orthogonal() * TRECHO_DA_INCLINACAO * 0.5
	var a = vila.solo_em(Vector3(ponto.c.x-lado.x, 0, ponto.c.y-lado.y))
	var b = vila.solo_em(Vector3(ponto.c.x+lado.x, 0, ponto.c.y+lado.y))
	return a == null or b == null or inclinado(b.y-a.y, TRECHO_DA_INCLINACAO)

# Desenha a faixa do traçado. Devolve se o relevo e as construções deixam fazer, e pinta de vermelho o que não deixa.
# Onde passa por cima de outra rua ou do próprio traçado, não desenha de novo nem cobra: a faixa é recortada na beira.
func desenhar_faixa(pedras := []) -> bool:
	motivo = ""
	var comprimento := comprimento_da_trilha(trilha)
	var ok := comprimento >= 3 and comprimento <= MAX_ESTRADA + 0.01
	if comprimento < 3:
		motivo = tr("MOTIVO_CURTA")
	var lista := amostras(trilha)
	var n := lista.size()
	var passo := comprimento / maxf(n-1, 1)
	# O menor nível que nenhuma rua embaixo dela usa. Somar um a cada emenda subia a rua nova sem fim numa rede
	# grande, e os aldeões andavam com as pernas dentro dela (Jean, 26 dez).
	var niveis := {}
	var cobre := []
	var margens := []
	var causas := []
	var ergue := []
	var bons := []
	var alturas := []
	var solos := []
	var na_terra := false
	for ponto in lista:
		solos.append(vila.solo_em(Vector3(ponto[0].x,0,ponto[0].y)))
	var rampas := rampas_do_eixo(lista, solos.map(func(s): return s.y if s != null else INF), passo)
	for i in n:
		var centro: Vector2 = lista[i][0]
		direcao_atual = lista[i][1]
		# Margem até a borda do que está embaixo (negativa: está em cima): rua, praça ou o próprio traçado.
		var margem := INF
		var causa = null
		var margem_da_terra := INF
		var margem_calcada := INF
		for r in vias:
			var m: float = centro.distance_to(Geometry2D.get_closest_point_to_segment(centro, r.a, r.b)) - r.raio
			if m < 0:
				niveis[r.get("nivel", 0)] = true
			if r.piso == "terra":
				margem_da_terra = minf(margem_da_terra, m)
			else:
				margem_calcada = minf(margem_calcada, m)
			if m < margem:
				margem = m
				causa = r
		var m_praca := praca.margem(centro)
		if margem_da_terra < 0.0 and minf(margem_calcada, m_praca) >= 0.0:
			na_terra = true
		if m_praca < margem:
			margem = m_praca
			causa = "praca"
		var perto_de_si := false
		for j in i:
			if (i-j)*passo > 4.0:
				var d: float = centro.distance_to(lista[j][0])
				if not cobre[j] and d - MEIA_LARGURA < margem:
					margem = d - MEIA_LARGURA
					causa = j
				if d < MEIA_LARGURA + 0.7:
					perto_de_si = true
		cobre.append(margem < 0)
		margens.append(margem)
		causas.append(causa)
		ergue.append(0.05 if perto_de_si else 0.0)
		var bom := livre(centro,MEIA_LARGURA,true)
		if not bom and na_praca(centro, FOLGA_PRACA):
			motivo = tr("MOTIVO_PRACA")
		elif not bom and motivo == "":
			motivo = tr("MOTIVO_CONSTRUCAO")
		if pedras.any(func(q): return q.distance_to(centro) < MEIA_LARGURA + 1.2):
			bom = false
			if motivo == "":
				motivo = tr("MOTIVO_PEDRA")
		var s = solos[i]
		# A inclinação pertence ao intervalo que termina aqui, sem pintar o próximo.
		if rampas[i]:
			ok = false
			if motivo == "":
				motivo = tr(AVISO_INCLINACAO)
		if s == null or s.y < 0.8:
			bom = false
		alturas.append(s.y if s != null else 0.0)
		if not bom and motivo == "":
			motivo = tr("MOTIVO_CHAO")
		ok = ok and bom
		bons.append(bom)
	nivel_novo = 0
	while niveis.has(nivel_novo):
		nivel_novo += 1
	# Estradas 2 (Jean 20 dez): a estrada nova só pode encostar em outra (ou no próprio traçado) na
	# ligação do começo ou do fim, num trecho curto. Passar por cima no meio, de comprido ou de través,
	# deixa a prévia inteira vermelha. Conta como em cima quando as faixas se cobrem pela metade.
	var i0 := 0
	var sobre := false
	while i0 < n:
		if margens[i0] >= MEIA_LARGURA * 0.5:
			i0 += 1
			continue
		var i1 := i0
		while i1 + 1 < n and margens[i1 + 1] < MEIA_LARGURA * 0.5:
			i1 += 1
		# Na ponta, conta só o trecho com o eixo dentro da outra (a aproximação de lado é a curva da ligação).
		var dentro := 0
		for i in range(i0, i1 + 1):
			if margens[i] < 0:
				dentro += 1
		if not (i0 == 0 or i1 == n - 1) or dentro * passo > MAX_LIGACAO:
			sobre = true
		i0 = i1 + 1
	if sobre:
		ok = false
		motivo = tr("MOTIVO_SOBRE")
	# Jean, 27 dez: ladrilho não emenda em estrada de terra; primeiro se troca o piso dela. Terra saindo de ladrilho pode.
	elif piso == "ladrilho" and (na_terra or not terra_sob(trilha[0]).is_empty() or not terra_sob(trilha[-1]).is_empty()):
		ok = false
		motivo = tr("MOTIVO_LADRILHO_NA_TERRA")
	# Pontos da faixa. O encontro com outra rua não ganha peça própria: a faixa nova é recortada
	# rente à beira do que já existe (rua, praça ou o próprio traçado), em T ou em X.
	var pontos := []
	for i in n:
		pontos.append({c=lista[i][0], dir=lista[i][1], arco=i*passo, altura=alturas[i], desenha=not cobre[i], rampa=rampas[i], bom=bons[i], extra=ergue[i], cobre=cobre[i]})
	juncoes = []
	for i in range(1, n):
		if cobre[i] == cobre[i-1]:
			continue
		var causa = causas[i] if cobre[i] else causas[i-1]
		var centro: Vector2
		# Item 3: a praça também ganha a peça de junção (cantos arredondados).
		if causa is String and causa == "praca":
			causa = praca.beira(lista[i][0])
		if causa is Dictionary:
			centro = Geometry2D.get_closest_point_to_segment(lista[i][0], causa.a, causa.b)
		elif causa is int:
			centro = lista[causa][0]
		else:
			continue
		if not juncoes.any(func(j): return j.c.distance_to(centro) < 1.5):
			juncoes.append({c=centro, arco=i*passo, via=causa if causa is Dictionary else null, fora=i-1 if cobre[i] else i})
	# R15: cinco colunas de través, cada uma na altura do chão embaixo dela. Com só as duas bordas,
	# o chão subia no meio da faixa (crista) e ela passava por dentro do relevo, ou ficava no ar numa vala.
	# Fora da ilha (sem chão), a coluna fica na altura do eixo, para a prévia vermelha não mergulhar.
	for ponto in pontos:
		var lado: Vector2 = ponto.dir.orthogonal()
		ponto.colunas = []
		for k in COLUNAS:
			var q: Vector2 = ponto.c + lado*k
			var s = vila.solo_em(Vector3(q.x,0,q.y))
			if s == null or s.y < 0.8:
				ok = false
				ponto.bom = false
			if s == null:
				s = Vector3(q.x, ponto.altura, q.y)
			ponto.colunas.append(s + Vector3.UP*(ALTURA_DA_FAIXA + ALTURA_NIVEL*nivel_novo + ponto.extra))
		ponto.bordas = [ponto.colunas[0], ponto.colunas[-1]]
		if ponto.bom and tombada(ponto):
			ponto.bom = false
			ok = false
			if motivo == "":
				motivo = tr(AVISO_INCLINACAO)
	erguer_nas_cristas(pontos)
	var total_trechos := quantos_trechos(comprimento, fase)
	var faixas := []
	var novo := []
	metros_novos = []
	for k in total_trechos:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		faixas.append(st)
		novo.append(0.0)
		metros_novos.append(0.0)
	var vazias := []
	vazias.resize(total_trechos)
	vazias.fill(true)
	var vermelho := SurfaceTool.new()
	vermelho.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tem_vermelho := false
	var obstaculos := obstaculos_da_faixa(pontos)
	# Junção contínua (Jean 20 dez): cantos arredondados com o ladrilho da rua antiga; a faixa nova
	# é recortada fora deles.
	var pecas := pecas_de_juncao(pontos)
	ultimas_pecas = pecas
	for peca in pecas:
		obstaculos.append({forma=peca.forma, caixa=peca.caixa, arco=-INF})
	for i in range(1, pontos.size()):
		var a: Dictionary = pontos[i-1]
		var b: Dictionary = pontos[i]
		var k := mini(int(((a.arco+b.arco)/2 + fase)/TRECHO), total_trechos-1)
		if a.desenha and b.desenha:
			novo[k] += b.arco - a.arco
		# A beira da outra rua cai no meio do passo.
		metros_novos[k] += (b.arco - a.arco) * (int(a.desenha) + int(b.desenha)) * 0.5
		var vermelha: bool = b.rampa or not a.bom or not b.bom
		tem_vermelho = tem_vermelho or vermelha
		# Só os obstáculos que tocam este pedaço entram no recorte dos seus triângulos.
		var caixa_pedaco := Rect2(plano3(a.bordas[0]), Vector2.ZERO).expand(plano3(a.bordas[1])).expand(plano3(b.bordas[0])).expand(plano3(b.bordas[1])).grow(0.3)
		var perto := obstaculos.filter(func(o): return o.arco <= a.arco - 4.0 and o.caixa.intersects(caixa_pedaco))
		for j in COLUNAS.size() - 1:
			var quadro := [[a,j],[a,j+1],[b,j],[b,j],[a,j+1],[b,j+1]]
			for t in 2:
				var tri := []
				for v in quadro.slice(t*3, t*3+3):
					tri.append({p=v[0].colunas[v[1]], uv=uv_mundo(plano3(v[0].colunas[v[1]]))})
				if recortar_triangulo(faixas[k], tri, perto, a.arco):
					vazias[k] = false
			if vermelha:
				for v in quadro:
					vermelho.add_vertex(v[0].colunas[v[1]] + Vector3.UP*0.03)
	var bordas_redondas := []
	# Item 17: ponta livre (sem rua, praça ou o próprio traçado encostando) ganha acabamento redondo.
	for fim in [0, n - 1]:
		if n < 2 or not pontos[fim].desenha or margens[fim] < 0.3:
			continue
		var ponta: Dictionary = pontos[fim]
		var fora: Vector2 = -ponta.dir if fim == 0 else ponta.dir
		var lado: Vector2 = fora.orthogonal()
		var k := 0 if fim == 0 else total_trechos - 1
		var acima: float = ALTURA_DA_FAIXA + ALTURA_NIVEL * nivel_novo + ponta.extra
		var borda := []
		for passo_canto in 9:
			var q: Vector2 = ponta.c + lado.rotated(PI * passo_canto / 8.0) * MEIA_LARGURA
			var solo = vila.solo_em(Vector3(q.x, 0, q.y))
			borda.append(Vector3(q.x, (solo.y if solo != null else ponta.altura) + acima, q.y))
		bordas_redondas.append(borda)
		var centro_3d := Vector3(ponta.c.x, ponta.colunas[2].y, ponta.c.y)
		for passo_canto in 8:
			assentar_triangulo(faixas[k], [centro_3d, borda[passo_canto], borda[passo_canto + 1]], acima)
		vazias[k] = false
	ultima_faixa = [pontos, obstaculos, pecas, bordas_redondas]
	for peca in pecas:
		var k := clampi(int((peca.arco + fase) / TRECHO), 0, total_trechos - 1)
		var ids := Geometry2D.triangulate_polygon(peca.forma)
		for t in range(0, ids.size(), 3):
			assentar_triangulo(faixas[k], [peca.pontos[ids[t]], peca.pontos[ids[t+1]], peca.pontos[ids[t+2]]], peca.acima)
		vazias[k] = false
	var malha := ArrayMesh.new()
	superficies = []
	cobra = []
	for k in total_trechos:
		superficies.append(-1 if vazias[k] else malha.get_surface_count())
		if not vazias[k]:
			faixas[k].commit(malha)
		cobra.append(novo[k] >= 1.0)
	custo_trilha = cobra.count(true)
	if custo_trilha == 0 and comprimento >= 3:
		ok = false
		motivo = tr("MOTIVO_JA_TEM")
	molde.get_child(0).mesh = malha
	ruim.mesh = vermelho.commit() if tem_vermelho else null
	return ok

# A estrada não acaba numa linha: por fora da faixa vai uma beira rente ao chão, terra que some na grama ou, no ladrilho,
# uma fileira de pedras inteiras. Fica numa malha à parte, que não tira a grama. Não sobe em nada calçado.
const LARGURA_DA_BEIRA := 0.34
# O que a última faixa desenhada deixou pra beira dela, feita só quando a rua fica: o molde não tem beira.
var ultima_faixa := []

func desenhar_beira(qual: String, pontos: Array, obstaculos: Array, pecas: Array, redondas: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tem := false
	# Cada linha: pontos da borda (3D), pra onde é fora e o quanto já andou (o próprio traçado só recorta mais atrás).
	var linhas := []
	for lado in [0, 1]:
		var linha := []
		for ponto in pontos:
			if ponto.desenha:
				linha.append([ponto.bordas[lado], ponto.dir.orthogonal() * (-1.0 if lado == 0 else 1.0), ponto.arco])
			if (not ponto.desenha or ponto == pontos[-1]) and not linha.is_empty():
				linhas.append(linha)
				linha = []
	for borda in redondas:
		var meio := (plano3(borda[0]) + plano3(borda[-1])) * 0.5
		linhas.append(borda.map(func(q): return [q, meio.direction_to(plano3(q)), -INF]))
	for peca in pecas:
		for canto in peca.cantos:
			var linha := []
			for i in canto.linha.size():
				var ao_longo: Vector2 = canto.linha[mini(i + 1, canto.linha.size() - 1)] - canto.linha[maxi(i - 1, 0)]
				var fora := ao_longo.orthogonal().normalized()
				var q: Vector2 = canto.linha[i]
				var solo = vila.solo_em(Vector3(q.x, 0, q.y))
				if solo != null:
					linha.append([solo + Vector3.UP * peca.acima, fora if fora.dot(canto.fora) > 0 else -fora, -INF])
			linhas.append(linha)
	var de_pedra := qual == "ladrilho"
	for linha in linhas:
		var antes := []
		var andou := 0.0
		for item in linha:
			var longe: Vector2 = plano3(item[0]) + item[1] * LARGURA_DA_BEIRA
			var solo = vila.solo_em(Vector3(longe.x, 0, longe.y))
			if not antes.is_empty():
				andou += plano3(item[0]).distance_to(plano3(antes[0].p)) / Ladrilho.LADO
			var agora := [
				{p=item[0], uv=Vector2(andou, 0) if de_pedra else uv_mundo(plano3(item[0])), cor=Color.WHITE},
				{p=Vector3(longe.x, (solo.y if solo != null else item[0].y) + 0.015, longe.y), uv=Vector2(andou, 1) if de_pedra else uv_mundo(longe),
					cor=Color.WHITE if de_pedra else Color(1, 1, 1, 0)}]
			if not antes.is_empty():
				for tri in [[antes[0], antes[1], agora[0]], [agora[0], antes[1], agora[1]]]:
					tem = recortar_triangulo(st, tri, obstaculos, item[2] if item[2] > -INF else 0.0) or tem
			antes = agora
	return st.commit() if tem else null

const BEIRAS := {"terra": "Beira", "ladrilho": "BeiraDePedra"}

# As duas, na troca: a de terra até a pedra assentar, a de pedra dali em diante.
func por_beira(o: Dictionary) -> void:
	for qual: String in (["terra", "ladrilho"] if o.get("sobre_terra", false) else [o.piso]):
		var faixa: Node3D = o.modelo.get_child(0)
		var no := faixa.get_node_or_null(BEIRAS[qual]) as MeshInstance3D
		if no == null:
			no = MeshInstance3D.new()
			no.name = BEIRAS[qual]
			no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			no.material_override = terra_da_beira() if qual == "terra" else pedras_da_beira()
			faixa.add_child(no)
		no.mesh = desenhar_beira.callv([qual] + ultima_faixa)
	mostrar_beira(o)

# Cada uma aparece com a rua dela pronta; a de terra, também durante a troca, até o ladrilho ficar pronto.
func mostrar_beira(o: Dictionary) -> void:
	var faixa: Node3D = o.modelo.get_child(0)
	for qual: String in BEIRAS:
		var no := faixa.get_node_or_null(BEIRAS[qual]) as MeshInstance3D
		if no:
			no.visible = (o.piso == qual and o not in obras) or (qual == "terra" and o.get("sobre_terra", false))
	# A sombra fina da faixa marcava um risco escuro nas falhas da beira.
	var com_beira := BEIRAS.values().any(func(nome): return faixa.has_node(nome) and faixa.get_node(nome).visible)
	faixa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if com_beira else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

# Junção em T contínua (Jean 20 dez). Onde a estrada nova sai de (ou chega em) uma estrada construída,
# dois cantos arredondados ligam a beira da antiga às beiras da nova. Eles usam o ladrilho da antiga
# (mesmo arco e mesma lateral), então a antiga parece abrir para a nova, sem a beira atravessando a
# emenda. Ficam na malha da estrada nova: apagar a nova devolve a antiga inteira.
const RAIO_CANTO := 0.8
# Todo mundo pisa no chão (vila.solo_em), não na faixa: a altura dela é o quanto os pés somem dentro do calçamento
# (Jean, 26 dez). Um pouco menos que os 7 cm do calçamento.
const ALTURA_DA_FAIXA := 0.05
# Item 3: cada nível de rua por cima de outra sobe só um fio (com o ladrilho do mundo não há costura).
const ALTURA_NIVEL := 0.01
var ultimas_pecas: Array = []
const PONTOS_CANTO := 6

func pecas_de_juncao(pontos: Array) -> Array:
	var pecas := []
	for j in juncoes:
		if j.via == null:
			continue
		var fora: Dictionary = pontos[j.fora]
		var d: Vector2 = j.via.a.direction_to(j.via.b)
		var lateral := d.orthogonal()
		var n := lateral if (fora.c - j.c).dot(lateral) >= 0 else -lateral
		var u: Vector2 = fora.dir if fora.dir.dot(n) >= 0 else -fora.dir
		var redonda: bool = j.via.get("praca", false)
		var raio: float = j.via.raio
		var e: Vector2 = j.c + n * raio
		if redonda:
			# A normal é a do ponto em que o eixo cruza o círculo. A da amostra mudava com o sentido do traçado, e quase
			# de raspão a mesma estrada ganhava canto saindo e perdia chegando (GPTÉCO, 26 dez).
			var beirada = praca.cruza(fora.c, u)
			if beirada == null or u.dot(praca.centro.direction_to(beirada)) < 0.08:
				continue
			e = beirada
		elif u.dot(n) < 0.3:
			continue
		else:
			# A nova cruza a beira da antiga no ponto do eixo dela que fica sobre a beira.
			var cruza = Geometry2D.line_intersects_line(fora.c, u, e, d)
			if cruza != null:
				e = cruza
		var m := u.orthogonal()
		var forma := PackedVector2Array()
		var cantos := {}
		for s in [-1.0, 1.0]:
			# Item 3: cada canto usa o pedaço da rua antiga do seu lado, para a peça seguir a rua curva.
			var beira_nova: Vector2 = e + m * s * MEIA_LARGURA
			if redonda:
				cantos[s] = praca.canto(beira_nova, u, m * s, RAIO_CANTO, PONTOS_CANTO)
				continue
			var linha: Vector2 = beira_nova + m * s * RAIO_CANTO
			var via_lado: Dictionary = via_do_lado(j.via, linha)
			var d_lado: Vector2 = via_lado.a.direction_to(via_lado.b)
			var l_lado := d_lado.orthogonal()
			var perto_lado := Geometry2D.get_closest_point_to_segment(linha, via_lado.a, via_lado.b)
			var n_lado := l_lado if l_lado.dot(n) >= 0 else -l_lado
			var beira_antiga: Vector2 = perto_lado + n_lado * float(via_lado.raio)
			# Revisão do GPTÉCO (save do Jean, 22 dez): saindo da ponta de uma rua (canto de 90°), o canto do
			# lado de fora ficava além do fim da rua antiga e fazia um bico de RAIO_CANTO pra fora da
			# lateral. Ali não há beira antiga: esse lado da peça fica reto, rente à beira da nova.
			if not via_lado.get("praca", false) and alem_da_ponta(via_lado, linha):
				cantos[s] = [beira_nova]
				continue
			# Centro do canto: a RAIO_CANTO da beira da antiga e a RAIO_CANTO da beira da nova, por fora.
			var achado = Geometry2D.line_intersects_line(linha, u, beira_antiga + n_lado * RAIO_CANTO, d_lado)
			if achado == null:
				break
			var centro: Vector2 = achado
			var na_antiga: Vector2 = centro - n_lado * RAIO_CANTO
			var na_nova: Vector2 = centro - m * s * RAIO_CANTO
			var arco := []
			var a0 := (na_antiga - centro).angle()
			var a1 := (na_nova - centro).angle()
			var giro := angle_difference(a0, a1)
			for k in PONTOS_CANTO + 1:
				arco.append(centro + Vector2.from_angle(a0 + giro * k / PONTOS_CANTO) * RAIO_CANTO)
			cantos[s] = arco
		if cantos.size() < 2:
			continue
		if redonda:
			# Em diagonal um canto acaba bem antes do outro: a peça segue a beira da nova até os dois ficarem lado a lado.
			var falta: float = (cantos[1.0][-1] - cantos[-1.0][-1]).dot(u)
			if absf(falta) > 0.01:
				var curto: Array = cantos[-1.0 if falta > 0.0 else 1.0]
				for k in range(1, ceili(absf(falta)) + 1):
					curto.append(curto[PONTOS_CANTO] + u * absf(falta) * k / ceili(absf(falta)))
		# Contorno: beira da antiga de um canto ao outro, canto +1, atravessa a nova, canto -1 de volta.
		var direita: Array = cantos[1.0]
		var esquerda: Array = cantos[-1.0]
		# As duas beiras retas levam pontos no meio, para acompanharem o chão como as faixas que encostam nelas.
		var contorno := direita.duplicate()
		for k in range(1, 4):
			contorno.append(direita[-1].lerp(esquerda[-1], k / 4.0))
		var volta := esquerda.duplicate()
		volta.reverse()
		contorno.append_array(volta)
		if redonda:
			contorno.append_array(praca.arco_da_beira(esquerda[0], direita[0]))
		else:
			# Rente à beira dela também na curva: do lado de dentro, a reta entre os dois cantos cortava o próprio contorno, a
			# peça não fechava e ficava um vão de grama (Jean, 1 jan, as saídas no anel).
			for k in range(1, 4):
				var q: Vector2 = esquerda[0].lerp(direita[0], k / 4.0)
				var ali := via_do_lado(j.via, q)
				var no_eixo := Geometry2D.get_closest_point_to_segment(q, ali.a, ali.b)
				contorno.append(no_eixo + no_eixo.direction_to(q) * float(ali.raio))
		for q in contorno:
			forma.append(q)
		if Geometry2D.is_polygon_clockwise(forma):
			forma.reverse()
		# Item 3: canto na altura da rua antiga, um fio acima dela (mesmo ladrilho do mundo, sem costura).
		var acima: float = ALTURA_DA_FAIXA + ALTURA_NIVEL * float(j.via.get("nivel", 0)) + 0.008
		var pontos3 := []
		var uvs := []
		for q in forma:
			var solo = vila.solo_em(Vector3(q.x, 0, q.y))
			var y: float = (solo.y if solo != null else fora.altura) + acima
			pontos3.append(Vector3(q.x, y, q.y))
			uvs.append(uv_mundo(q))
		var caixa := Rect2(forma[0], Vector2.ZERO)
		for q in forma:
			caixa = caixa.expand(q)
		pecas.append({forma=forma, pontos=pontos3, uvs=uvs, caixa=caixa, arco=j.arco, acima=acima,
			cantos=[{linha=direita, fora=n + m}, {linha=esquerda, fora=n - m}].filter(func(canto): return canto.linha.size() > 1)})
	return pecas

# O ponto fica além de uma ponta da via que não emenda em outra (fim de rua).
func alem_da_ponta(via: Dictionary, q: Vector2) -> bool:
	var ab: Vector2 = via.b - via.a
	var t: float = (q - via.a).dot(ab) / maxf(ab.length_squared(), 0.0001)
	if t >= 0.0 and t <= 1.0:
		return false
	var ponta: Vector2 = via.a if t < 0.0 else via.b
	for r in vias:
		if is_same(r, via):
			continue
		if r.a.distance_to(ponta) < 0.05 or r.b.distance_to(ponta) < 0.05:
			return false
	return true

# Revisão do GPTÉCO (save do Jean, 22 dez): a ponta terminou 0,34 m antes da praça, com o acabamento
# redondo, e os lados ficaram sem encostar. Ao confirmar, a ponta que para a menos de ENCOSTO_PRACA
# da beira (vindo na direção dela) entra 0,5 m na praça, como o grude do mouse faz.
const ENCOSTO_PRACA := 1.2

func encostar_na_praca() -> bool:
	var mudou := false
	if trilha.size() < 2:
		return false
	for i in [0, trilha.size() - 1]:
		var p: Vector2 = trilha[i]
		var vizinho: Vector2 = trilha[1] if i == 0 else trilha[trilha.size() - 2]
		var dist := praca.distancia(p)
		if dist < 0.001 or dist > ENCOSTO_PRACA or praca.mira(p, p - vizinho) < 0.5:
			continue
		trilha[i] = praca.encosto(p, 0.5)
		mudou = true
	if mudou:
		inicio = trilha[0]
		fim = trilha[trilha.size() - 1]
	return mudou

# Item 3: pedaço de rua mais perto do ponto entre a via da junção e as vizinhas que emendam nela
# (rua curva: cada canto segue o pedaço do seu lado).
func via_do_lado(via: Dictionary, p: Vector2) -> Dictionary:
	var melhor := via
	var menor := p.distance_to(Geometry2D.get_closest_point_to_segment(p, via.a, via.b))
	if via.get("praca", false):
		return via
	for r in vias:
		if is_same(r, via):
			continue
		if not (r.a.distance_to(via.a) < 0.05 or r.a.distance_to(via.b) < 0.05 or r.b.distance_to(via.a) < 0.05 or r.b.distance_to(via.b) < 0.05):
			continue
		var dist := p.distance_to(Geometry2D.get_closest_point_to_segment(p, r.a, r.b))
		if dist < menor:
			menor = dist
			melhor = r
	return melhor

# Item 3 (Jean 21 dez): o desenho do piso segue a coordenada do mundo, alinhado à praça: ruas que se encontram mostram
# o mesmo desenho, inclusive em curva.
func uv_mundo(q: Vector2) -> Vector2:
	return Vector2(sin(praca.giro) * q.x + cos(praca.giro) * q.y, cos(praca.giro) * q.x - sin(praca.giro) * q.y) * LADRILHO

# Áreas já calçadas perto do traçado: ruas (retângulo por pedaço e disco nas emendas), praça
# e o próprio traçado mais de 4 m para trás. A faixa nova é recortada fora delas.
func obstaculos_da_faixa(pontos: Array) -> Array:
	var lista := []
	if pontos.is_empty():
		return lista
	var area := Rect2(pontos[0].c, Vector2.ZERO)
	for ponto in pontos:
		area = area.expand(ponto.c)
	area = area.grow(4.0)
	var pontas := {}
	for r in vias:
		for q in [r.a, r.b]:
			var chave := Vector2i((q * 20).round())
			pontas[chave] = pontas.get(chave, 0) + 1
	for r in vias:
		var caixa := Rect2(r.a, Vector2.ZERO).expand(r.b).grow(r.raio)
		if not caixa.intersects(area):
			continue
		var lado: Vector2 = r.a.direction_to(r.b).orthogonal() * r.raio
		lista.append({forma=PackedVector2Array([r.a+lado, r.b+lado, r.b-lado, r.a-lado]), caixa=caixa, arco=-INF})
		# Emenda entre dois pedaços: um disco cobre a quina da curva.
		for q in [r.a, r.b]:
			if pontas[Vector2i((q * 20).round())] > 1:
				var disco := PackedVector2Array()
				for i in 12:
					disco.append(q + Vector2.RIGHT.rotated(TAU*i/12) * r.raio / cos(PI/12))
				lista.append({forma=disco, caixa=Rect2(q, Vector2.ZERO).grow(r.raio * 1.04), arco=-INF})
	var calcada := praca.contorno()
	var caixa_praca := Rect2(calcada[0], Vector2.ZERO)
	for q in calcada:
		caixa_praca = caixa_praca.expand(q)
	if caixa_praca.intersects(area):
		lista.append({forma=calcada, caixa=caixa_praca, arco=-INF})
	# O próprio traçado: só o que foi desenhado vale como calçado.
	for j in range(1, pontos.size()):
		var a: Dictionary = pontos[j-1]
		var b: Dictionary = pontos[j]
		if a.cobre or b.cobre:
			continue
		var forma := Geometry2D.convex_hull(PackedVector2Array([plano3(a.bordas[0]), plano3(a.bordas[1]), plano3(b.bordas[1]), plano3(b.bordas[0])]))
		var caixa := Rect2(forma[0], Vector2.ZERO)
		for q in forma:
			caixa = caixa.expand(q)
		lista.append({forma=forma, caixa=caixa, arco=b.arco})
	return lista

static func plano3(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

# Desenha um triângulo da faixa já sem as partes que caem sobre o que está calçado.
# Altura e ladrilho de cada ponto novo vêm do próprio triângulo, então a faixa não dobra nem estica.
func recortar_triangulo(st: SurfaceTool, tri: Array, obstaculos: Array, arco: float) -> bool:
	var forma := PackedVector2Array([plano3(tri[0].p), plano3(tri[1].p), plano3(tri[2].p)])
	var caixa := Rect2(forma[0], Vector2.ZERO).expand(forma[1]).expand(forma[2])
	var partes: Array[PackedVector2Array] = [forma]
	for o in obstaculos:
		if o.arco > arco - 4.0 or not o.caixa.intersects(caixa):
			continue
		var restos: Array[PackedVector2Array] = []
		for parte in partes:
			var corte := Geometry2D.clip_polygons(parte, o.forma)
			# Um buraco no meio do triângulo não acontece com estas larguras. Se acontecer, mantém a parte inteira.
			if corte.size() > 1 and corte.any(func(c): return Geometry2D.is_polygon_clockwise(c) != Geometry2D.is_polygon_clockwise(parte)):
				restos.append(parte)
				continue
			for c in corte:
				restos.append(c)
		partes = restos
		if partes.is_empty():
			return false
	var area_total := (forma[1]-forma[0]).cross(forma[2]-forma[0])
	if absf(area_total) < 0.000001:
		return false
	# Nada recortado: o triângulo entra como está.
	# A ordem segue a da triangulação (sempre no mesmo sentido), para a face continuar para cima.
	if partes.size() == 1 and partes[0] == forma:
		for idx in ([0, 1, 2] if area_total > 0 else [0, 2, 1]):
			st.set_normal(Vector3.UP)
			st.set_uv(tri[idx].uv)
			if tri[idx].has("cor"):
				st.set_color(tri[idx].cor)
			st.add_vertex(tri[idx].p)
		return true
	var desenhou := false
	for parte in partes:
		var indices := Geometry2D.triangulate_polygon(parte)
		for idx in indices:
			var q: Vector2 = parte[idx]
			var w1 := (q-forma[0]).cross(forma[2]-forma[0]) / ((forma[1]-forma[0]).cross(forma[2]-forma[0]))
			var w2 := (forma[1]-forma[0]).cross(q-forma[0]) / area_total
			var w0 := 1.0 - w1 - w2
			st.set_normal(Vector3.UP)
			st.set_uv(tri[0].uv*w0 + tri[1].uv*w1 + tri[2].uv*w2)
			if tri[0].has("cor"):
				st.set_color(tri[0].cor*w0 + tri[1].cor*w1 + tri[2].cor*w2)
			st.add_vertex(tri[0].p*w0 + tri[1].p*w1 + tri[2].p*w2)
			desenhou = true
	return desenhou

func atualizar(p: Variant) -> void:
	if tipo == "":
		return
	if tipo == MARTELO:
		demolicao.apontar(p)
		return
	if tipo == CINZEL:
		cinzel.apontar(p)
		return
	local_livre = false
	valido = false
	if pendente:
		if pressao.distance_to(vila.cursor) < 4.0 and vila.tempo-comeco < 0.3:
			return
		pendente = false
	molde.visible = p != null and not sobre_os_botoes(vila.cursor)
	if not molde.visible:
		cauda.mesh = null
		aviso.text = tr(nome_na_mao()) + "   •   " + tr("ESC_CANCELA")
		return
	limpar.clear()
	motivo_predio = ""
	corte_pendente = {}
	custo = preco_na_mao()
	var na_mao := tr(nome_na_mao()) if nivel_na_mao == "" else nome_da_melhoria(nivel_na_mao)
	var ok := validar_estrada(p) if tipo == "Estrada" else validar_predio(p)
	var armazens = vila.armazens
	# A prévia da estrada informa o material para o primeiro trecho.
	var preciso := custo.min(Vector2i.ONE) if tipo == "Estrada" else custo
	var falta := (preciso-Vector2i(armazens.total("madeira",true),armazens.total("pedra",true))).max(Vector2i.ZERO)
	local_livre = ok
	valido = ok and falta == Vector2i.ZERO
	# Jean, 22 dez: vermelho só quando não dá para construir ali. Sem recurso continua verde, e a dica diz o que falta.
	var rampa_marcada := tipo == "Estrada" and inicio != null and motivo == tr(AVISO_INCLINACAO)
	var ainda_na_praca: bool = tipo == "Estrada" and puxada != null and trilha.size() <= 1
	var ponta_boa: bool = ainda_na_praca or (tipo == "Estrada" and inicio == null and troca.is_empty() and ligado(fim) and not na_praca(fim, FOLGA_PRACA) and vila.alcance.tem(fim))
	tinta.albedo_color = Color("69ff8180") if ok or rampa_marcada or ponta_boa else Color("ff302780")
	var dica := tr("DICA_ESTRADA_COMECAR") if tipo == "Estrada" else tr("DICA_PREDIO")
	if ok and falta != Vector2i.ZERO:
		var itens := PackedStringArray()
		if falta.x > 0:
			itens.append(tr("FALTA_MADEIRA") % falta.x)
		if falta.y > 0:
			itens.append(tr("FALTA_PEDRA") % falta.y)
		dica = tr("OBRA_AGUARDA") + "  •  " + "  •  ".join(itens)
	elif ainda_na_praca:
		dica = tr("DICA_ESTRADA_PUXAR")
	elif not ok and (tipo != "Estrada" or inicio != null or not troca.is_empty()):
		dica = motivo if tipo == "Estrada" and motivo != "" else (motivo_predio if motivo_predio != "" else tr("LOCAL_INVALIDO"))
	elif valido:
		dica = tr("PRECO_PREDIO") % [custo.x,custo.y]
		if corte_pendente.get("medio", false):
			dica += "  •  " + tr("BASE_DE_PEDRA")
	# Enquanto desenha a estrada, mostra sempre o custo e o tamanho.
	if not troca.is_empty() and ok:
		dica = tr("TROCA_ESTRADA") % [custo.y, roundi(comprimento_da_trilha(troca.trilha))] + "   •   " + (tr("CLIQUE_TROCAR") if valido else dica)
	elif tipo == "Estrada" and inicio != null:
		var metros := roundi(comprimento_da_trilha(trilha))
		var tamanho := tr("TAMANHO_ESTRADA" if piso == "terra" else "TAMANHO_LADRILHO") % [custo.x + custo.y, metros]
		if resta_de_graca() > 0.0:
			tamanho = tamanho_de_graca(metros)
		dica = tamanho + "   •   " + (tr("CLIQUE_CONSTRUIR") if valido else dica)
		if trava != "":
			dica = tamanho + "   •   " + trava + ("   •   " + tr("CLIQUE_CONSTRUIR") if valido else "")
	elif tipo == "Estrada" and resta_de_graca() > 0.0:
		dica = tr("RUA_RESTA") % roundi(resta_de_graca()) + "   •   " + dica
	aviso.text = na_mao + "   •   " + dica + "   •   " + tr("ESC_CANCELA")

# O que custa e quanto ainda resta de rua de graça, com esta já descontada.
func tamanho_de_graca(metros: int) -> String:
	if trilha.size() < 2 or gratis.is_empty():
		return tr("RUA_RESTA") % roundi(resta_de_graca())
	var resta := roundi(resta_de_graca() - gasta_de_graca)
	if custo == Vector2i.ZERO:
		return tr("TAMANHO_DE_GRACA") % [roundi(gasta_de_graca), resta]
	return tr("TAMANHO_METADE") % [custo.y, metros, roundi(gasta_de_graca), resta]

func confirmar() -> void:
	vila.toque.assentar()
	if not local_livre:
		return
	for arvore in limpar:
		vila.remover_arvore(arvore)
	limpar.clear()
	if tipo == "Estrada":
		if encostar_na_praca():
			desenhar_faixa()
		# A obra começa pela ponta ligada à vila.
		if not ligado(inicio, true) and ligado(fim, true):
			trilha.reverse()
			inicio = trilha[0]
			fim = trilha[trilha.size()-1]
			desenhar_faixa()
		contar_de_graca()
		if gasta_de_graca > 0.0:
			vila.cidade.ruas.gratis = resta_de_graca() - gasta_de_graca
	instalar()

func instalar() -> void:
	molde.show()
	var obra := {lote=lote, tipo=tipo, modelo=molde, alvo=molde.position, feito=0.0}
	for parte in molde.find_children("*","MeshInstance3D",true,false):
		parte.material_override = null
		parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if tipo == "Estrada":
		obra.piso = piso
		obra.fase = fase
		obra.trilha = trilha.duplicate()
		obra.trechos = cobra.size()
		obra.cobra = cobra.duplicate()
		obra.gratis = gratis.duplicate()
		obra.gratis.resize(obra.trechos)
		for k in range(gratis.size(), obra.trechos):
			obra.gratis[k] = false
		obra.superficies = superficies.duplicate()
		obra.total = obra.trechos * TRABALHO_TRECHO
		obra.pagos = []
		obra.feitos = []
		for k in obra.trechos:
			obra.pagos.append(false)
			obra.feitos.append(0.0)
		obra.parada = false
		obra.alvo = alvo_do_trecho(obra, 0)
		# Cada trecho de 5 m vira vias (pedaços retos) que valem como rua assim que ele fica pronto.
		obra.vias = []
		var comprimento := comprimento_da_trilha(trilha)
		for k in obra.trechos:
			var vias_do_trecho := []
			for pedaco in simplificar(parte_da_trilha(trilha, maxf(0.0, k*TRECHO - fase), minf((k+1)*TRECHO - fase, comprimento))):
				var via := {a=pedaco[0],b=pedaco[1],raio=MEIA_LARGURA,pronta=false,piso=piso,nivel=nivel_novo,primeira=false,ultima=false}
				vias_do_trecho.append(via)
				registrar_via(via)
			obra.vias.append(vias_do_trecho)
		# As emendas entre trechos de 5 m ficam no meio da mesma rua.
		obra.vias.front().front().primeira = true
		obra.vias.back().back().ultima = true
		ruim.mesh = null
		cauda.mesh = null
		trava = ""
		# A grama some do traçado inteiro ao confirmar e não volta: a obra ocupa a faixa.
		vila.paisagem.proibir_piso(molde.get_child(0), obra.superficies)
		obra.pisos = []
		obra.pisos.resize(obra.trechos)
		for k in obra.trechos:
			pintar_trecho(obra, k)
	else:
		var preco := preco_na_mao()
		obra.custo = {madeira=preco.x,pedra=preco.y}
		obra.entregue = {madeira=0,pedra=0}
		obra.total = fichas[tipo].trabalho
		# Uma obra só, com o trabalho das duas. O nível entra quando ela termina (conferir).
		if nivel_na_mao != "":
			obra.nivel = nivel_na_mao
			obra.total += MELHORIAS[nivel_na_mao].trabalho
		# Item 13: o chão é aplainado ao pôr a fundação (no save, refeito pela lista do relevo).
		if not corte_pendente.is_empty():
			vila.relevo.assentar(corte_pendente, tipo != vila.campos.TIPO)
			molde.position.y = corte_pendente.altura
			obra.alvo = molde.position
			vila.relevo.aplainar(corte_pendente)
			if corte_pendente.has("fundo"):
				base_pendente = [corte_pendente.centro, corte_pendente.giro, corte_pendente.meio, corte_pendente.altura, corte_pendente.fundo]
		obra.canteiro = Canteiro.new(vila,obra,fichas[tipo])
		molde.get_parent().add_child(obra.canteiro,true)
		if not base_pendente.is_empty():
			obra.base = base_pendente.duplicate()
			obra.base_no = Chao.criar_base(base_pendente[0], base_pendente[1], base_pendente[2], base_pendente[3], base_pendente[4], fichas[tipo].redondo)
			molde.get_parent().add_child(obra.base_no)
		elif tipo != vila.campos.TIPO:
			# Jean, 30 dez: o vão pequeno embaixo do prédio nivelado é terra com grama, sem pedra. Sai da altura do prédio e do
			# chão, então o save não guarda nada.
			var aterro = vila.relevo.aterrar(plano3(molde.position), molde.rotation.y, fichas[tipo].raio_mundo(), molde.position.y, fichas[tipo].redondo)
			if aterro:
				obra.aterro = aterro
				molde.get_parent().add_child(aterro)
				aterro.desenhar()
		vila.paisagem.proibir_piso(obra.canteiro.laje, [0])
		obra.canteiro.avancar(fichas[tipo], 0.0)
		# Campo em obra ocupa o chão como o pronto: sem fixos e sem bloquear a passagem (outro campo
		# pode encostar e os construtores andam por cima).
		if tipo == vila.campos.TIPO:
			vila.campos.registrar_obra(obra)
	obra.placa = BARRA_OBRA.instantiate()
	obra.posicao_placa = vila.solo_em(obra.alvo) + Vector3.UP * 2
	obra.placa.hide()
	vila.add_child(obra.placa)
	historico.append(obra)
	obras.append(obra)
	# Depois de entrar nas obras: a grade pergunta de quem é o lote (rotinas.fecha).
	if tipo not in ["Estrada", vila.campos.TIPO]:
		vila.fixos.append(lote)
		vila.relevo.mudou_em_volta(lote)
		vila.rotinas.bloquear(lote)
	if tipo == "Estrada":
		por_beira(obra)
	conferir(obra)
	molde = null
	var seguir := nome_na_mao() if tipo == "Estrada" else ""
	cancelar()
	if seguir != "":
		selecionar(seguir)

# Aberto o save, as obras voltam à ordem em que o jogador as confirmou (`salvas` segue o histórico).
func ordenar_obras(salvas: Array) -> void:
	var vez := {}
	for i in mini(salvas.size(), historico.size()):
		vez[historico[i].modelo] = salvas[i].get("vez", salvas.size() + i)
	obras.sort_custom(func(a, b): return vez.get(a.modelo, 0) < vez.get(b.modelo, 0))

# Junta passos quase retos do traçado em trechos maiores (tolerância de 15 cm).
static func simplificar(pontos: PackedVector2Array) -> Array:
	var trechos := []
	var primeiro_ponto := 0
	var i := 2
	while i <= pontos.size():
		var reto := true
		if i < pontos.size():
			for j in range(primeiro_ponto+1, i):
				var q := Geometry2D.get_closest_point_to_segment(pontos[j], pontos[primeiro_ponto], pontos[i])
				if pontos[j].distance_to(q) > 0.15:
					reto = false
					break
		if not reto or i == pontos.size():
			var ate := i-1
			trechos.append([pontos[primeiro_ponto], pontos[ate]])
			primeiro_ponto = ate
		i += 1
	return trechos

# A mesma pedra do calçamento da praça (ladrilho.gd).
func ladrilho_da_praca() -> ShaderMaterial:
	if calcamento == null:
		calcamento = Ladrilho.faixa()
	return calcamento

func pedras_da_beira() -> ShaderMaterial:
	if beira_de_pedra == null:
		beira_de_pedra = Ladrilho.beira()
	return beira_de_pedra

# A terra do GPTÉCO, já com as falhas da beira no alfa (ferramentas/construcoes/chao.py).
func terra_batida() -> StandardMaterial3D:
	if terra == null:
		terra = StandardMaterial3D.new()
		terra.albedo_texture = load("res://modelos/terra.res")
		terra.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		terra.cull_mode = BaseMaterial3D.CULL_DISABLED
		terra.roughness = 1.0
		terra.metallic_specular = 0.08
		terra.uv1_scale = Vector3.ONE * 0.75
	return terra

var beira_da_terra: StandardMaterial3D

# O mesmo chão, com o alfa: a cor do vértice (1 na faixa, 0 por fora) vezes as falhas da textura.
func terra_da_beira() -> StandardMaterial3D:
	if beira_da_terra == null:
		beira_da_terra = terra_batida().duplicate()
		beira_da_terra.vertex_color_use_as_albedo = true
		beira_da_terra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return beira_da_terra

func material_do_piso(qual: String) -> Material:
	return terra_batida() if qual == "terra" else ladrilho_da_praca()

# Pedaço do traçado entre dois comprimentos.
static func parte_da_trilha(pontos: PackedVector2Array, de: float, ate: float) -> PackedVector2Array:
	var parte := PackedVector2Array()
	var arco := 0.0
	for i in range(1, pontos.size()):
		var a := pontos[i-1]
		var b := pontos[i]
		var pedaco := a.distance_to(b)
		if arco + pedaco >= de and arco <= ate and pedaco > 0:
			var t0 := clampf((de-arco)/pedaco, 0, 1)
			var t1 := clampf((ate-arco)/pedaco, 0, 1)
			if parte.is_empty():
				parte.append(a.lerp(b, t0))
			if t1 > t0:
				parte.append(a.lerp(b, t1))
		arco += pedaco
	if parte.size() < 2:
		parte.append(parte[0] if parte.size() else pontos[0])
	return parte

# Projetar após mover a câmera mantém a barra legível em qualquer zoom.
# Item 4 (Jean 21 dez): a placa da obra (barra, estágio, contador e aviso de falta) só aparece com a mão
# em cima da obra: o lote do prédio, ou a faixa da estrada em obra. Fora disso nada fica visível.
func mao_em_cima(obra: Dictionary, chao: Variant) -> bool:
	if chao == null:
		return false
	var q := Vector2(chao.x, chao.z)
	if obra.tipo != "Estrada":
		return no_lote(obra.lote, q)
	var trilha = obra.trilha
	for i in range(1, trilha.size()):
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q, trilha[i - 1], trilha[i])) <= MEIA_LARGURA + 0.8:
			return true
	return false

func posicionar_barras(chao: Variant = null) -> void:
	var ocupadas: Array[Rect2] = []
	for obra in obras:
		var barra: ProgressBar = obra.placa
		var em_cima := mao_em_cima(obra, chao)
		# Estrada comprida: a placa aparece onde a mão está, não só no começo do traçado.
		var ancora: Vector3 = obra.posicao_placa
		if em_cima and obra.tipo == "Estrada":
			ancora = chao + Vector3.UP * 2
		barra.visible = em_cima and vila.camera.is_position_in_frustum(ancora)
		if not barra.visible:
			continue
		var centro: Vector2 = vila.camera.unproject_position(ancora)
		var posicao := (centro - barra.size * 0.5).round()
		var area := Rect2(posicao, barra.size)
		var aviso: Label = barra.get_node("FaltaMadeira")
		if aviso.visible:
			area = area.merge(Rect2(posicao + aviso.position, aviso.size))
		var origem := area.position
		var i := 0
		while i < ocupadas.size():
			if area.intersects(ocupadas[i]):
				area.position.y = ocupadas[i].position.y - area.size.y - 4
				i = 0
			else:
				i += 1
		barra.position = posicao + (area.position - origem)
		ocupadas.append(area)

static func quantos_trechos(comprimento: float, corte: float) -> int:
	return maxi(1, ceili((comprimento + corte) / TRECHO - 0.001))

# Onde fica o meio do trecho, em metros desde o começo da estrada.
func meio_do_trecho(obra: Dictionary, k: int, comprimento: float) -> float:
	return clampf((k + 0.5) * TRECHO - obra.fase, 0.0, comprimento)

func alvo_do_trecho(obra: Dictionary, k: int) -> Vector3:
	var comprimento := comprimento_da_trilha(obra.trilha)
	var meio: Vector2 = ponto_da_trilha(obra.trilha, meio_do_trecho(obra, k, comprimento)/maxf(comprimento,0.001))[0]
	return Vector3(meio.x,0,meio.y)

# Até onde o material que já chegou leva a obra. Os dois se gastam por igual do começo ao fim (canteiro.consumido), então
# manda o que chegou em menor proporção: com metade da madeira e toda a pedra, ela vai até a metade.
func coberto(obra: Dictionary) -> float:
	var parte := 1.0
	for tipo in obra.custo:
		if obra.entregue[tipo] < obra.custo[tipo]:
			parte = minf(parte, float(obra.entregue[tipo]) / obra.custo[tipo])
	return obra.total * parte

# Dá pra trabalhar agora no prédio (ou na reforma) com o que está no canteiro.
func tem_servico(obra: Dictionary) -> bool:
	return obra.feito < coberto(obra)

func trabalhar(obra: Dictionary, dt: float, restaurando := false) -> void:
	# A estrada anda por trecho (trabalhar_trecho).
	if obra.tipo == "Estrada" or (not restaurando and not tem_servico(obra)):
		return
	obra.feito += dt
	# Fecha sem sobra de arredondamento: a um fio do fim do material ninguém mais teria serviço nela.
	if not restaurando and coberto(obra) - obra.feito < 0.001:
		obra.feito = coberto(obra)
	if not obra.has("reforma"):
		obra.canteiro.avancar(fichas[obra.tipo], obra.feito / obra.total)
	conferir(obra, restaurando)

# Atualiza a placa e fecha a obra quando chega em 100%.
func conferir(obra: Dictionary, restaurando := false) -> void:
	if obra not in obras:
		return
	var n: Node3D = obra.modelo
	var progresso := clampf(obra.feito/obra.total,0,1)
	obra.placa.value = progresso
	if obra.has("reforma"):
		if progresso >= 1:
			por_nivel(n, obra.reforma)
			parar_reforma(obra)
			vila.som.tocar("obra")
			demolicao.poeira(n.global_position, 2.0)
			return
		var falta: Label = obra.placa.get_node("FaltaMadeira")
		falta.show()
		falta.text = tr("REFORMA_ANDANDO") % nome_da_melhoria(obra.reforma).to_lower() if obra.entregue == obra.custo \
			else tr("OBRA_CONTADOR") % [obra.entregue.madeira, obra.custo.madeira, obra.entregue.pedra, obra.custo.pedra]
		return
	var aviso: Label = obra.placa.get_node("FaltaMadeira")
	if obra.tipo == "Estrada":
		aviso.visible = obra.parada
		aviso.text = "SEM_ACESSO_OBRA" if obra.get("sem_acesso", false) else ("FALTA_MADEIRA_OBRA" if obra.piso == "terra" else "FALTA_PEDRA_OBRA")
	else:
		# O material chega com a obra já andando: as pilhas do canteiro mudam na entrega e no consumo.
		var chegou: int = obra.entregue.madeira * 1000 + obra.entregue.pedra
		if restaurando or chegou != obra.canteiro.chegou or obra.feito >= obra.canteiro.proximo_consumo:
			obra.canteiro.chegou = chegou
			obra.canteiro.atualizar(obra,vila.lenha)
		# Com o material todo entregue, o aviso mostra o estágio (2.2.5). O texto só é refeito quando muda.
		var estado := Catalogo.Ficha.estagio(progresso)
		if obra.entregue != obra.custo:
			estado = -1 - chegou
		if obra.get("aviso") != estado:
			obra.aviso = estado
			aviso.visible = true
			if estado < 0:
				aviso.text = tr("OBRA_CONTADOR") % [obra.entregue.madeira,obra.custo.madeira,obra.entregue.pedra,obra.custo.pedra]
			else:
				aviso.text = tr(fichas[obra.tipo].nomes_dos_estagios[estado])
	if progresso >= 1:
		if not restaurando:
			vila.som.tocar("obra")
		if obra.tipo != "Estrada":
			obra.canteiro.concluir()
			obra.canteiro.queue_free()
			if n.has_node("Lote"):
				n.get_node("Lote").disabled = false
			# Antes de entrar nos prontos: camas, conforto e marcos do Livro já olham o nível.
			if obra.has("nivel"):
				n.set_meta("nivel", obra.nivel)
			prontos[n] = obra.tipo
			vila.cidade.influencia.mudou()
			vila.vizinhanca.registrar(n, obra.tipo)
			if obra.tipo == "Armazém":
				vila.armazens.registrar(n)
				if obra.has("nivel"):
					vila.armazens.por_nivel(n, obra.nivel)
			elif obra.tipo == "Celeiro":
				vila.celeiros.registrar(n)
			elif obra.tipo == vila.recanto.TIPO:
				vila.recanto.registrar(n, obra.lote)
			elif obra.tipo == vila.oficios.CASA:
				vila.oficios.casa = n
				preload("res://oficina_modelo.gd").acender(n)
			elif obra.tipo == "Mural":
				vila.oficios.por_marco(n)
			elif obra.tipo == "Poço":
				vila.poco = n
			elif obra.tipo == vila.pedreiras.TIPO:
				vila.pedreiras.registrar(n, obra.lote)
			elif obra.tipo == vila.creches.TIPO:
				vila.creches.registrar(n, obra.lote)
			elif obra.tipo == TEMPLO:
				vila.templo = n
				vila.rezas.registrar(n)
				vila.ceu.iluminar_templo(n)
			elif obra.tipo == vila.campos.TIPO:
				# 3C: pronto, o campo começa no broto (nem a obra nem ele bloqueiam a passagem). 3E: o
				# primeiro da partida, já verde.
				vila.campos.tirar_obra(obra)
				var campo = vila.campos.registrar_construido(n)
				if not restaurando:
					vila.campos.adiantar_primeiro(campo)
			if ficha_de(n).vagas > 0:
				vila.cenario.registrar(n)
			if not restaurando:
				if ficha_de(n).vagas > 0:
					vila.rotinas.ocupar_casa(n)
					criar_caminho(n)
				vila.animo.nova_obra(obra.tipo)
				# Só os primeiros santuários e totens de pé mexem no alinhamento.
				if obra.tipo not in ["Santuário", "Totem"] or historico.filter(func(o): return o.tipo == obra.tipo and o.get("alinhou", 0) != 0).size() < vila.deus.PREDIOS_QUE_CONTAM:
					obra.alinhou = vila.deus.agir(ficha_de(n).ato)
				if obra.tipo == "Totem":
					vila.animo.ergueu_totem(obra.alvo)
		else:
			obra.erase("sobre_terra")
			preload("res://cenario_lotes.gd").unir_estrada(n.get_child(0), material_do_piso(obra.piso))
		obra.placa.queue_free()
		obras.erase(obra)
		if obra.tipo == "Estrada":
			mostrar_beira(obra)

const PERTO_DO_TRECHO = 4.5

# Primeiro trecho por terminar que nenhum aldeão pegou (-1 se não sobrou nenhum).
func trecho_livre(obra: Dictionary, ocupados: Array) -> int:
	for k in obra.trechos:
		if obra.feitos[k] < TRABALHO_TRECHO - 0.0001 and k not in ocupados:
			return k
	return -1

func trecho_precisa_material(obra: Dictionary, k: int) -> bool:
	return obra.cobra[k] and not obra.pagos[k] and not obra.gratis[k]

# Madeira na de terra, pedra na de ladrilho.
func material_da_estrada(obra: Dictionary) -> String:
	return PISOS[obra.piso].material

# O material do trecho já foi entregue: ele pode começar.
func pagar_trecho(obra: Dictionary, k: int) -> void:
	obra.pagos[k] = true
	obra.parada = false
	obra.sem_acesso = false
	obra.alvo = alvo_do_trecho(obra, k)
	obra.posicao_placa = vila.solo_em(obra.alvo) + Vector3.UP * 2
	obra.placa.get_node("FaltaMadeira").hide()

# O aldeão só faz o trecho onde está: longe dele, ou sem a madeira paga, não avança nada.
func trabalhar_trecho(obra: Dictionary, k: int, dt: float, onde: Vector3) -> float:
	if obra not in obras or not obra.pagos[k]:
		return 0.0
	var meio := alvo_do_trecho(obra, k)
	if Vector2(onde.x, onde.z).distance_to(Vector2(meio.x, meio.z)) > PERTO_DO_TRECHO:
		return 0.0
	var avanco := avancar_trecho(obra, k, dt, false)
	conferir(obra)
	return avanco

func avancar_trecho(obra: Dictionary, k: int, dt: float, restaurando: bool) -> float:
	var avanco := minf(dt, TRABALHO_TRECHO - obra.feitos[k])
	if avanco <= 0.0:
		return 0.0
	obra.feitos[k] += avanco
	# Fecha o trecho sem deixar sobra de arredondamento: com dt pequeno a soma parava em 99,99%.
	if TRABALHO_TRECHO - obra.feitos[k] < 0.001:
		obra.feitos[k] = TRABALHO_TRECHO
		for via in obra.vias[k]:
			via.pronta = true
			via.erase("sobre_terra")
			vila.rotinas.marcar_via(via)
		if not restaurando:
			atualizar_caminhos()
		var falta := trecho_livre(obra, [])
		if falta >= 0:
			obra.alvo = alvo_do_trecho(obra, falta)
			if not restaurando:
				vila.som.tocar("obra")
	pintar_trecho(obra, k)
	var soma := 0.0
	for f in obra.feitos:
		soma += f
	obra.feito = soma
	return avanco

# Refaz a malha de uma estrada já posta, sem mexer no andamento dela. As que vieram depois não contam, como no dia em que
# ela foi feita e como ao abrir o save: foram recortadas por ela, e se ela também fosse por elas sobraria um buraco.
func redesenhar_estrada(o: Dictionary) -> void:
	var todas := vias
	# Só as estradas construídas antes desta.
	var antes: Array[Dictionary] = []
	for outra in historico:
		if is_same(outra, o):
			break
		for grupo in outra.get("vias", []):
			antes.append_array(grupo)
	selecionar("Estrada")
	trilha = o.trilha.duplicate()
	inicio = trilha[0]
	fim = trilha[trilha.size() - 1]
	fase = o.fase
	vias = antes
	desenhar_faixa()
	vias = todas
	for grupo in o.vias:
		for via in grupo:
			via.nivel = nivel_novo
	o.cobra = cobra.duplicate()
	o.superficies = superficies.duplicate()
	var faixa: MeshInstance3D = o.modelo.get_child(0)
	faixa.mesh = molde.get_child(0).mesh
	for k in o.trechos:
		if o.superficies[k] >= 0:
			faixa.set_surface_override_material(o.superficies[k], o.pisos[k])
	vila.paisagem.proibir_piso(faixa, o.superficies)
	por_beira(o)
	if o not in obras:
		preload("res://cenario_lotes.gd").unir_estrada(faixa, material_do_piso(o.piso))
	cancelar()

func restaurar(d: Dictionary) -> void:
	selecionar(PISOS[d.piso].nome if d.tipo == "Estrada" else d.tipo, d.nivel if d.has("direto") else "")
	molde.transform = d.transform
	lote = d.lote
	# Item 13: o chão já voltou aplainado (arquivo.restaurar); só a base de pedra é refeita.
	corte_pendente = {}
	base_pendente = d.get("base", []) if d.get("base", []) is Array and d.get("base", []).size() == 5 else []
	if tipo == "Estrada":
		fase = d.get("fase", 0.0)
		gratis = d.get("gratis", [])
		trilha = d.pontos
		inicio = trilha[0]
		fim = trilha[trilha.size()-1]
		desenhar_faixa()
	instalar()
	cancelar()
	var obra: Dictionary = historico.back()
	if obra.tipo == "Estrada":
		if d.get("sobre_terra", false):
			marcar_sobre_terra(obra)
			por_beira(obra)
		# Trechos feitos fora de ordem (vários aldeões) voltam cada um no seu lugar.
		for k in mini(obra.trechos, d.feitos.size()):
			if d.feitos[k] > 0 or d.pagos[k]:
				pagar_trecho(obra, k)
				avancar_trecho(obra, k, d.feitos[k], true)
		conferir(obra, true)
	else:
		obra.entregue = d.entregue.duplicate()
		trabalhar(obra, d.feito, true)
		if d.has("nivel") and not d.has("direto"):
			por_nivel(obra.modelo, d.nivel)
		elif d.has("reforma"):
			reformar(obra.modelo, d.reforma.nivel)
			var reforma := reforma_de(obra.modelo)
			reforma.entregue = d.reforma.entregue.duplicate()
			reforma.feito = d.reforma.feito
			conferir(reforma)
		# 4B.1: o que ela deu ao alinhamento, pro martelo desfazer.
		if obra not in obras:
			obra.alinhou = d.get("alinhou", 0)
