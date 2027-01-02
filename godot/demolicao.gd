extends RefCounted

# 2.8 · Demolição e realojamento (Jean 21 dez). O martelo aponta casa, santuário, totem, armazém
# construído, obra em andamento ou um trecho de 5 m de estrada. A construção fica vermelha, a dica mostra
# o que volta e quem perde a casa, e o clique pede confirmação. Sem equipe de demolição: os dados mudam
# na hora da confirmação e o prédio só afunda no chão com poeira. O que sobra fica no lote em pilhas,
# que a mão e os carregadores já pegam. Só a Árvore dos Desejos fica de fora.
#
# Quanto volta, arredondando para baixo: obra sem início 100% do entregue; obra pela metade o entregue
# que sobrou mais 75% do consumido; pronto 50% do custo. Armazém: o estoque também vai para o chão.
# Prédio feito pelo jogador desfaz o alinhamento que deu ao ficar pronto.

const HUD = preload("res://hud.gd")
const Canteiro = preload("res://canteiro.gd")
const Opcoes = preload("res://opcoes.gd")
# Item 6: a martelada vem antes de afundar.
const ATRASO_DA_MARTELADA := 0.32
const DURACAO := 1.5
const VOLTA_OBRA := 0.75
const VOLTA_PRONTO := 0.5
const ESPACO_PILHA := 1.8
const MEIA_PILHA := 0.5

var v: Node3D
var c
var alvo := {}
var marcados: Array[MeshInstance3D] = []
var vermelho := StandardMaterial3D.new()
var faixa := MeshInstance3D.new()
var painel := PanelContainer.new()
var titulo := Label.new()
var mudanca := Label.new()
var detalhes := Label.new()
var confirmar_botao := Button.new()
var cancelar_botao := Button.new()
# Item 7: "não perguntar de novo" (fica nas Opções como "Confirmar demolição").
var sem_perguntar := CheckBox.new()
var atraso_afundar := 0.0
var confirmando := false
var texto_salvo := ""
var pressionado := false
var pressao := Vector2.ZERO

func _init(vila: Node3D, construcao) -> void:
	v = vila
	c = construcao
	vermelho.albedo_color = Color(1.0, 0.19, 0.15, 0.55)
	vermelho.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vermelho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vermelho.cull_mode = BaseMaterial3D.CULL_DISABLED
	vermelho.no_depth_test = false
	faixa.material_override = vermelho
	faixa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.add_child(faixa)
	montar_painel()

func montar_painel() -> void:
	painel.name = "ConfirmarDemolicao"
	painel.theme_type_variation = "Janela"
	painel.custom_minimum_size.x = 420
	v.add_child(painel)
	HUD.canto(painel, Control.PRESET_CENTER, Vector2.ZERO)
	painel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	painel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	painel.add_child(coluna)
	titulo.theme_type_variation = "Titulo"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(titulo)
	mudanca.theme_type_variation = "TextoPequeno"
	mudanca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mudanca.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mudanca.text = tr("DEMOLIR_MUDANCA")
	coluna.add_child(mudanca)
	detalhes.theme_type_variation = "TextoPequeno"
	detalhes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detalhes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(detalhes)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 12)
	coluna.add_child(linha)
	for par in [[confirmar_botao, "DEMOLIR_CONFIRMA", "BotaoPerigo"], [cancelar_botao, "CANCELAR", "BotaoFrio"]]:
		var b: Button = par[0]
		b.name = par[1]
		b.text = tr(par[1])
		b.theme_type_variation = par[2]
		b.custom_minimum_size = Vector2(150, 46)
		b.focus_mode = Control.FOCUS_NONE
		linha.add_child(b)
	confirmar_botao.pressed.connect(confirmar)
	cancelar_botao.pressed.connect(fechar_painel)
	sem_perguntar.name = "SemPerguntar"
	sem_perguntar.text = tr("DEMOLIR_SEM_PERGUNTAR")
	sem_perguntar.focus_mode = Control.FOCUS_NONE
	sem_perguntar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	coluna.add_child(sem_perguntar)
	painel.hide()

# --- Modo martelo -------------------------------------------------------------------------------

func desativar() -> void:
	confirmando = false
	pressionado = false
	painel.hide()
	marcar({})

func fechar_painel() -> void:
	confirmando = false
	painel.hide()

func apontar(p: Variant) -> void:
	if confirmando:
		return
	var novo := {} if p == null or c.sobre_os_botoes(v.cursor) else alvo_em(p)
	marcar(novo)
	if novo.is_empty():
		c.aviso.text = tr("Demolir") + "   •   " + tr("DICA_MARTELO") + "   •   " + tr("ESC_CANCELA")
	elif novo.has("recusa"):
		c.aviso.text = tr("Demolir") + "   •   " + tr(novo.recusa) + "   •   " + tr("ESC_CANCELA")
	else:
		# O resumo conta os moradores da cidade inteira: refazer só quando o alvo muda.
		# Uma linha por assunto, para a dica não atravessar a tela.
		if texto_salvo.is_empty():
			var linhas := PackedStringArray([tr("Demolir") + ": " + nome(novo) + "   •   " + tr("CLIQUE_DEMOLIR") + "   •   " + tr("ESC_CANCELA")])
			linhas.append_array(resumo(novo))
			texto_salvo = "\n".join(linhas)
		c.aviso.text = texto_salvo

func mouse(e: InputEventMouseButton, solo: Variant) -> bool:
	if e.button_index != MOUSE_BUTTON_LEFT:
		return false
	if confirmando:
		return true
	if e.pressed:
		pressionado = true
		pressao = e.position
		return true
	if not pressionado:
		return true
	pressionado = false
	if e.position.distance_to(pressao) > 6:
		return true
	apontar(solo)
	if not alvo.is_empty() and not alvo.has("recusa"):
		# Item 7: sem confirmação, o martelo demole direto no clique.
		if not Opcoes.valor("confirmar_demolicao"):
			var escolhido := alvo
			marcar({})
			martelar(escolhido)
			if c.tipo != "Demolir":
				c.selecionar("Demolir")
		else:
			abrir_painel()
	return true

func abrir_painel() -> void:
	confirmando = true
	mudanca.hide()
	titulo.text = tr("DEMOLIR_PERGUNTA") % nome(alvo)
	detalhes.text = "\n".join(resumo(alvo))
	sem_perguntar.button_pressed = false
	c.aviso.text = ""
	painel.show()

func confirmar() -> void:
	if not confirmando or alvo.is_empty():
		fechar_painel()
		return
	if not alvo_valido(alvo):
		desativar()
		return
	# A cidade continua ativa enquanto o jogador decide. Só vale o que ele já viu.
	var pergunta := tr("DEMOLIR_PERGUNTA") % nome(alvo)
	var atual := "\n".join(resumo(alvo))
	if pergunta != titulo.text or atual != detalhes.text:
		titulo.text = pergunta
		detalhes.text = atual
		mudanca.show()
		texto_salvo = ""
		return
	var escolhido := alvo
	var martelo: bool = c.tipo == "Demolir"
	if sem_perguntar.button_pressed:
		Opcoes.definir("confirmar_demolicao", false)
	fechar_painel()
	marcar({})
	martelar(escolhido)
	# Refazer a estrada passa pelo molde e larga o martelo. Ele continua na mão.
	if martelo and c.tipo != "Demolir":
		c.selecionar("Demolir")

func nome(a: Dictionary) -> String:
	if a.has("trecho"):
		return tr("TRECHO_DE_ESTRADA") if a.get("so_pedaco", false) else tr("PARTE_DA_RUA")
	if a.has("obra") and a.obra in c.obras:
		return tr("OBRA_DE") % c.nome_da_obra(a.obra)
	return tr(c.prontos[a.predio])

# Destaque vermelho: o modelo inteiro do prédio ou da obra, ou a faixa do trecho.
func marcar(novo: Dictionary) -> void:
	if mesmo(novo, alvo) and (novo.is_empty() or novo.has("recusa") or alvo_valido(novo)):
		return
	texto_salvo = ""
	for parte in marcados:
		if is_instance_valid(parte) and parte.material_overlay == vermelho:
			parte.material_overlay = null
	marcados.clear()
	faixa.mesh = null
	alvo = novo
	if novo.is_empty() or novo.has("recusa"):
		return
	if novo.has("trecho"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pedaco in novo.pedacos:
			faixa_do_pedaco(st, pedaco.obra, pedaco.de, pedaco.ate)
		faixa.mesh = st.commit()
		return
	var nos: Array = [novo.predio]
	if novo.has("obra") and novo.obra in c.obras:
		nos.append(novo.obra.canteiro)
	for no in nos:
		for parte in no.find_children("*", "MeshInstance3D", true, false):
			parte.material_overlay = vermelho
			marcados.append(parte)

func mesmo(a: Dictionary, b: Dictionary) -> bool:
	return a.get("predio") == b.get("predio") and is_same(a.get("obra"), b.get("obra")) \
		and a.get("trecho", -1) == b.get("trecho", -1) and a.get("recusa", "") == b.get("recusa", "") \
		and a.get("so_pedaco", false) == b.get("so_pedaco", false) and mesmos_pedacos(a.get("pedacos", []), b.get("pedacos", []))

# Revisão do GPTÉCO (Rodada E): os dois lados de um cruzamento podem cair no mesmo trecho de 5 m; o que
# vale é a rua marcada (estrada e limites de cada pedaço).
static func mesmos_pedacos(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if not is_same(a[i].obra, b[i].obra) or absf(a[i].de - b[i].de) > 0.01 or absf(a[i].ate - b[i].ate) > 0.01:
			return false
	return true

func alvo_valido(a: Dictionary) -> bool:
	if a.has("trecho"):
		return a.obra in c.historico and a.trecho < a.obra.trechos and a.pedacos.all(func(p): return p.obra in c.historico)
	if a.has("obra") and a.obra in c.obras:
		return true
	return a.has("predio") and is_instance_valid(a.predio) and a.predio in c.prontos

func faixa_do_pedaco(st: SurfaceTool, o: Dictionary, de: float, ate: float) -> void:
	var comprimento: float = c.comprimento_da_trilha(o.trilha)
	var pontos: PackedVector2Array = c.parte_da_trilha(o.trilha, de, minf(ate, comprimento))
	if pontos.size() < 2:
		return
	var anterior := []
	var passos := maxi(2, ceili(c.comprimento_da_trilha(pontos) / 0.5))
	for i in passos + 1:
		var par: Array = c.ponto_da_trilha(pontos, float(i) / passos)
		var lado: Vector2 = (par[1] as Vector2).orthogonal() * (c.MEIA_LARGURA + 0.15)
		var linha := []
		for sinal in [-1.0, 1.0]:
			var q: Vector2 = par[0] + lado * sinal
			var solo = v.solo_em(Vector3(q.x, 0, q.y))
			linha.append((solo if solo != null else Vector3(q.x, 14.5, q.y)) + Vector3.UP * 0.12)
		if not anterior.is_empty():
			for p in [anterior[0], anterior[1], linha[0], linha[0], anterior[1], linha[1]]:
				st.add_vertex(p)
		anterior = linha

# --- Item 17 · a parte da rua que sai -------------------------------------------------------------

# Só os testes forçam (true: só o pedaço; false: a rua inteira); no jogo vem do Shift.
var so_pedaco_forcado = null
# Ponta que sobra mais curta que isso some junto.
const TOCO := 3.0

func so_pedaco() -> bool:
	return so_pedaco_forcado if so_pedaco_forcado != null else Input.is_key_pressed(KEY_SHIFT)

func estradas() -> Array:
	return c.historico.filter(func(o): return o.tipo == "Estrada" and o.has("trilha"))

static func arco_de(trilha: PackedVector2Array, p: Vector2) -> float:
	var melhor := INF
	var resposta := 0.0
	var arco := 0.0
	for i in range(1, trilha.size()):
		var q := Geometry2D.get_closest_point_to_segment(p, trilha[i - 1], trilha[i])
		if p.distance_to(q) < melhor:
			melhor = p.distance_to(q)
			resposta = arco + trilha[i - 1].distance_to(q)
		arco += trilha[i - 1].distance_to(trilha[i])
	return resposta

# Pontos (arcos) da rua o onde outra estrada encosta: ponta de outra no meio dela, ou nas pontas dela.
func encontros(o: Dictionary) -> Array:
	var lista := []
	var folga: float = c.MEIA_LARGURA + 0.4
	for outra in estradas():
		if is_same(outra, o):
			continue
		for ponta in [outra.trilha[0], outra.trilha[outra.trilha.size() - 1]]:
			if c.distancia_da_trilha(ponta, o.trilha) <= folga:
				lista.append(arco_de(o.trilha, ponta))
	return lista

# Quinas fechadas (arcos) da rua: onde ela vira uns 45° ou mais em 2 m. Curva aberta não corta. Sai só do traçado, então
# é a mesma antes e depois do save.
const QUINA := deg_to_rad(42.0)

func quinas(o: Dictionary) -> Array:
	var lista := []
	var L: float = c.comprimento_da_trilha(o.trilha)
	var onde := func(s: float) -> Vector2: return c.ponto_da_trilha(o.trilha, s / L)[0]
	var forte := 0.0
	var pico := []
	for i in range(ceili(1.5 / 0.25), floori((L - 1.5) / 0.25) + 2):
		var s := i * 0.25
		var giro := 0.0
		if s <= L - 1.5:
			var antes: Vector2 = onde.call(s - 0.5) - onde.call(s - 1.5)
			var depois: Vector2 = onde.call(s + 1.5) - onde.call(s + 0.5)
			giro = absf(antes.angle_to(depois))
		if giro >= QUINA:
			# O meio do pedaço que mais vira.
			if giro > forte + 0.01:
				forte = giro
				pico = [s, s]
			elif giro > forte - 0.01:
				pico[1] = s
		elif not pico.is_empty():
			lista.append((pico[0] + pico[1]) / 2)
			forte = 0.0
			pico = []
	# Quina colada numa ponta não separa: o pedaço dela sumiria junto (TOCO).
	return lista.filter(func(s): return s > TOCO and s < L - TOCO)

# A parte da rua sob o ponto (Jean, 25 dez): cada estrada que ele puxou é uma, cortada nos cruzamentos e nas quinas
# fechadas. Até 24 dez o martelo seguia pela ponta para a estrada que continuava esta, e levava as duas.
func rua_em(o: Dictionary, q: Vector2) -> Array:
	var s0 := arco_de(o.trilha, q)
	var de := 0.0
	var ate: float = c.comprimento_da_trilha(o.trilha)
	# Bem no meio do cruzamento, vale o lado de quem vem do começo da rua: nunca os dois.
	for s in encontros(o) + quinas(o):
		if s < s0 - 0.01:
			de = maxf(de, s)
		elif s > 0.01:
			ate = minf(ate, s)
	return [com_tocos({obra = o, de = de, ate = ate})]

# A ponta que ficaria mais curta que TOCO sai junto, e já aparece no destaque.
func com_tocos(pedaco: Dictionary) -> Dictionary:
	var L: float = c.comprimento_da_trilha(pedaco.obra.trilha)
	if pedaco.de < TOCO:
		pedaco.de = 0.0
	if L - pedaco.ate < TOCO:
		pedaco.ate = L
	return pedaco

# --- O que está sob o martelo ------------------------------------------------------------------

func alvo_em(p: Vector3) -> Dictionary:
	var predio: Node3D = c.predio_no_raio(p)
	if predio:
		return {predio=predio, obra=obra_de(predio)}
	# A copa da árvore da praça tapa a rua e a obra que estão atrás dela.
	var arvore: float = v.desejos.distancia_ate(p)
	for o in c.obras:
		if o.tipo == "Estrada" or arvore < v.camera.position.distance_to(o.modelo.global_position):
			continue
		var h: float = c.fichas[o.tipo].raio
		var n: Node3D = o.modelo
		if c.mira_no_lote(n, h, c.fichas[o.tipo].mira_no_chao, p) != null:
			return {predio=n, obra=o}
	if is_finite(arvore):
		return {recusa="NAO_DEMOLIVEL"}
	var q := Vector2(p.x, p.z)
	for o in c.historico:
		if o.tipo != "Estrada":
			continue
		for k in o.trechos:
			for via in o.vias[k]:
				if q.distance_to(Geometry2D.get_closest_point_to_segment(q, via.a, via.b)) <= via.raio:
					# Item 17: a parte inteira (rua_em); com Shift, só o trecho de 5 m.
					if so_pedaco():
						return {obra=o, trecho=k, so_pedaco=true, pedacos=[com_tocos({obra=o, de=maxf(0.0, k * c.TRECHO - o.fase), ate=minf((k + 1) * c.TRECHO - o.fase, c.comprimento_da_trilha(o.trilha))})]}
					return {obra=o, trecho=k, pedacos=rua_em(o, q)}
	# A árvore da praça é o coração da vila (Jean, 25 dez): nunca cai.
	if v.desejos.colocada and v.desejos.lote().has_point(q):
		return {recusa="NAO_DEMOLIVEL"}
	return {}

func obra_de(predio: Node3D) -> Dictionary:
	for o in c.historico:
		if o.modelo == predio:
			return o
	return {}

# Lote do prédio no mapa (o mesmo retângulo de vila.fixos).
func lote_de(a: Dictionary) -> Rect2:
	return a.obra.lote

func tirar_dos_fixos(lote: Rect2) -> void:
	for i in v.fixos.size():
		if i != v.indice_tutu and v.fixos[i].position.is_equal_approx(lote.position) and v.fixos[i].size.is_equal_approx(lote.size):
			v.fixos.remove_at(i)
			v.relevo.mudou_em_volta(lote)
			if v.indice_tutu > i:
				v.indice_tutu -= 1
			return

# Materiais que voltam ao chão, com o estoque do armazém junto.
func recuperavel(a: Dictionary) -> Dictionary:
	var volta := {madeira=0, pedra=0}
	if a.has("trecho"):
		# O material do trecho foi entregue e nada foi feito: volta inteiro. Começado ou pronto, 75% ou 50% de 1 é 0.
		for pedaco in a.pedacos:
			var o: Dictionary = pedaco.obra
			var comprimento: float = c.comprimento_da_trilha(o.trilha)
			for k in o.trechos:
				var meio_k: float = c.meio_do_trecho(o, k, comprimento)
				if meio_k >= pedaco.de and meio_k <= pedaco.ate and o.cobra[k] and not o.gratis[k] and o.pagos[k] and o.feitos[k] <= 0.0:
					volta[c.material_da_estrada(o)] += 1
		return volta
	if a.obra in c.obras:
		var o: Dictionary = a.obra
		for tipo in volta:
			volta[tipo] = Canteiro.restante(o, tipo) + floori(Canteiro.consumido(o, tipo) * VOLTA_OBRA)
		return volta
	var custo: Vector2i = c.fichas[c.prontos[a.predio]].custo
	if a.obra.has("nivel"):
		custo = c.preco_direto(a.obra.nivel)
	elif a.predio.has_meta("nivel"):
		custo += c.MELHORIAS[a.predio.get_meta("nivel")].custo
	volta.madeira = floori(custo.x * VOLTA_PRONTO)
	volta.pedra = floori(custo.y * VOLTA_PRONTO)
	if a.predio in v.armazens.locais:
		for tipo in volta:
			volta[tipo] += v.armazens.saldo(a.predio, tipo).quantidade
	# E o que já chegou pra uma reforma, pela mesma conta da obra pela metade.
	var reforma: Dictionary = c.reforma_de(a.predio)
	if not reforma.is_empty():
		for tipo in volta:
			volta[tipo] += Canteiro.restante(reforma, tipo) + floori(Canteiro.consumido(reforma, tipo) * VOLTA_OBRA)
	return volta

# Quem mora na casa: quantos ganham outra vaga e quantos ficam sem casa.
func realojamento(predio: Node3D) -> Vector2i:
	var r = v.rotinas
	var moram: int = r.ocupacao(predio)
	if moram == 0:
		return Vector2i.ZERO
	var livres: int = -r.sem_casa().size()
	var contagem: Dictionary = r.ocupacoes()
	for casa in c.casas_em_ordem():
		if casa != predio:
			livres += maxi(0, r.vagas_de(casa) - contagem.get(casa, 0))
	var vao := clampi(livres, 0, moram)
	return Vector2i(vao, moram - vao)

# Item 17: casas cujo caminho sai da rua marcada e que não têm outra rua perto da porta.
func casas_sem_rua(a: Dictionary) -> int:
	var saem := vias_dos_pedacos(a.pedacos)
	var n := 0
	for predio in c.caminhos:
		if not c.caminhos[predio].ligada in saem:
			continue
		var entrada: Node3D = c.ponto_de_uso(predio, "entrada")
		var porta := Vector2(entrada.global_position.x, entrada.global_position.z)
		var outra := false
		for r in c.vias:
			if r in saem or not r.get("pronta", true):
				continue
			if porta.distance_to(Geometry2D.get_closest_point_to_segment(porta, r.a, r.b)) < r.raio + c.DISTANCIA_PORTA + 2.0:
				outra = true
				break
		if not outra:
			n += 1
	return n

# Vias (pedaços retos) dentro dos pedaços marcados.
func vias_dos_pedacos(pedacos: Array) -> Array:
	var lista := []
	for pedaco in pedacos:
		var o: Dictionary = pedaco.obra
		for grupo in o.vias:
			for via in grupo:
				var s := arco_de(o.trilha, (via.a + via.b) * 0.5)
				if s >= pedaco.de - 0.05 and s <= pedaco.ate + 0.05:
					lista.append(via)
	return lista

# O crédito passa inteiro ao próximo pronto, sem repetir o ato nem a ajuda.
func sucessor(obra: Dictionary) -> Dictionary:
	if obra.tipo in ["Santuário", "Totem"] and obra.get("alinhou", 0) != 0:
		for o in c.historico:
			if o.tipo == obra.tipo and o.modelo in c.prontos and o.get("alinhou", 0) == 0:
				return o
	return {}

func resumo(a: Dictionary) -> PackedStringArray:
	var linhas := PackedStringArray()
	var volta := recuperavel(a)
	linhas.append(tr("DEMOLIR_VOLTA") % [volta.madeira, volta.pedra] if volta.madeira + volta.pedra > 0 else tr("DEMOLIR_NADA_VOLTA"))
	if a.has("trecho"):
		if a.pedacos.size() == 1 and a.pedacos[0].de > TOCO and a.pedacos[0].ate < c.comprimento_da_trilha(a.obra.trilha) - TOCO:
			linhas.append(tr("DEMOLIR_DIVIDE_RUA"))
		var casas := casas_sem_rua(a)
		if casas == 1:
			linhas.append(tr("DEMOLIR_SEM_ACESSO_UMA"))
		elif casas > 1:
			linhas.append(tr("DEMOLIR_SEM_ACESSO") % casas)
		return linhas
	if a.obra in c.obras:
		return linhas
	var predio: Node3D = a.predio
	if predio in v.armazens.locais:
		var estoque := Vector2i(v.armazens.saldo(predio, "madeira").quantidade, v.armazens.saldo(predio, "pedra").quantidade)
		if estoque != Vector2i.ZERO:
			linhas.append(tr("DEMOLIR_ESTOQUE") % [estoque.x, estoque.y])
	# 3B: a comida de um celeiro vai para os outros celeiros com vaga; o resto se perde.
	if predio in v.celeiros.locais and v.celeiros.saldo(predio).quantidade > 0:
		var guardada: int = v.celeiros.saldo(predio).quantidade
		if v.celeiros.locais.size() == 1:
			linhas.append(tr("DEMOLIR_COMIDA_NO_CHAO") % guardada)
		else:
			var levada: int = v.celeiros.cabe_nos_outros(predio)
			linhas.append(tr("DEMOLIR_COMIDA") % [levada, guardada - levada])
	# 3D: os feixes ceifados de um campo também vão para os celeiros com espaço.
	var campo = v.campos.de(predio)
	if campo and campo.feixes > 0:
		# Sem celeiro nenhum, eles viram pilha no chão.
		var cabe: int = campo.feixes if v.celeiros.locais.is_empty() else mini(campo.feixes, v.celeiros.locais.values().reduce(func(soma, s): return soma + s.vagas(), 0))
		linhas.append(tr("DEMOLIR_FEIXES") % [cabe, campo.feixes - cabe])
	var casa := realojamento(predio)
	if casa.x + casa.y > 0:
		var destinos := PackedStringArray()
		if casa.x > 0:
			destinos.append(tr("DEMOLIR_REALOCADO") if casa.x == 1 else tr("DEMOLIR_REALOCADOS") % casa.x)
		if casa.y > 0:
			destinos.append(tr("DEMOLIR_SEM_CASA_UM") if casa.y == 1 else tr("DEMOLIR_SEM_CASA") % casa.y)
		linhas.append(" • ".join(destinos))
	var ficha = c.fichas[c.prontos[predio]]
	if a.obra.get("alinhou", 0) != 0 and sucessor(a.obra).is_empty():
		linhas.append(tr("DEMOLIR_ALINHAMENTO") % v.deus.em_porcento(-a.obra.alinhou))
	return linhas

# --- Demolir -------------------------------------------------------------------------------------

# Item 6: a mão dá uma martelada rápida no alvo e então ele afunda (os dados mudam na hora, como antes).
func martelar(a: Dictionary) -> Dictionary:
	if v.mao != null and v.mao.has_method("martelada"):
		v.mao.martelada()
		atraso_afundar = ATRASO_DA_MARTELADA
	var volta := demolir(a)
	atraso_afundar = 0.0
	return volta

func demolir(a: Dictionary) -> Dictionary:
	if not alvo_valido(a):
		return {}
	var volta := recuperavel(a)
	if a.has("trecho"):
		demolir_pedacos(a.pedacos, volta)
	elif a.obra in c.obras:
		demolir_obra(a.obra, volta)
	else:
		demolir_predio(a, volta)
	v.som.tocar("demolir")
	return volta

func demolir_predio(a: Dictionary, volta: Dictionary) -> void:
	var r = v.rotinas
	var predio: Node3D = a.predio
	var ficha = c.fichas[c.prontos[predio]]
	var lote := lote_de(a)
	var centro := predio.global_position
	if ficha.vagas > 0:
		r.perder_casa(predio)
		c.remover_caminho(predio)
	if predio in v.armazens.locais:
		esvaziar_armazem(predio)
	if predio in v.celeiros.locais:
		v.celeiros.esvaziar(predio)
	# 3C: campo de trigo sai da lista (as plantas afundam com ele).
	v.campos.remover(predio)
	v.recanto.remover(predio)
	v.pedreiras.remover(predio)
	v.creches.remover(predio)
	if predio == v.oficios.casa:
		v.oficios.fechar_casa()
	if predio == v.oficios.marco:
		v.oficios.por_marco(null)
	if predio == v.poco:
		v.poco = null
	if predio == v.templo:
		v.rezas.remover(predio)
		v.templo = null
		v.ceu.apagar_templo()
	v.animo.demoliu(c.prontos[predio], centro)
	for o in c.obras.filter(func(x): return x.modelo == predio):
		# Já, e não no próximo passo: na pausa não há passo, e o save sairia com gente presa a uma obra que não existe.
		for m in r.moradores:
			if m.obra == o:
				m.esperar()
		c.parar_reforma(o)
	v.vizinhanca.remover(predio, c.prontos[predio])
	c.prontos.erase(predio)
	v.cidade.influencia.mudou()
	c.historico.erase(a.obra)
	var proximo := sucessor(a.obra)
	if proximo.is_empty():
		v.deus.desfazer(a.obra.get("alinhou", 0))
	else:
		proximo.alinhou = a.obra.alinhou
	if predio.has_node("Lote"):
		predio.get_node("Lote").disabled = true
	tirar_dos_fixos(lote)
	r.liberar_lote(lote)
	if ficha.vagas > 0:
		r.realojar()
	colocar_pilhas(centro, lote, volta)
	# Item 13: a base de pedra do desnível afunda junto; o chão aplainado fica.
	afundar([predio, a.obra.base_no] if is_instance_valid(a.obra.get("base_no")) else [predio])
	baixar_aterro(a.obra)

func demolir_obra(o: Dictionary, volta: Dictionary) -> void:
	var r = v.rotinas
	for m in r.moradores:
		if m.obra == o:
			m.esperar()
	c.obras.erase(o)
	c.historico.erase(o)
	v.campos.tirar_obra(o)
	tirar_dos_fixos(o.lote)
	r.liberar_lote(o.lote)
	o.placa.queue_free()
	colocar_pilhas(o.alvo, o.lote, volta)
	afundar([o.modelo, o.canteiro, o.base_no] if is_instance_valid(o.get("base_no")) else [o.modelo, o.canteiro])
	baixar_aterro(o)

# A terra que cobria o vão embaixo do prédio some no chão com ele, e o terreno fica como estava.
func baixar_aterro(o: Dictionary) -> void:
	var aterro = o.get("aterro")
	if not is_instance_valid(aterro):
		return
	v.relevo.desaterrar(aterro)
	var some := v.create_tween()
	some.tween_property(aterro, "position:y", -1.0, DURACAO).set_delay(atraso_afundar)
	some.tween_callback(aterro.queue_free)

# Quem vinha buscar material desiste; quem vinha entregar segue para outro armazém com vaga.
func esvaziar_armazem(n: Node3D) -> void:
	var locais = v.armazens
	var saldos: Array = locais.locais[n].values()
	var entregando := []
	for m in v.rotinas.moradores:
		if not m.frete.is_empty() and m.frete.get("n") == n and not m.frete.retirado:
			m.esperar()
		elif m.entrega in saldos:
			entregando.append(m)
	if v.tutu.armazem == n:
		v.tutu.liberar_entrega()
	locais.locais.erase(n)
	for pilha in n.get_children():
		if pilha.has_meta("estoque"):
			pilha.hide()
	for m in entregando:
		m.entrega = null
		if m.carga > 0 or m.madeira > 0:
			locais.despachar(m)
		else:
			m.esperar()

# Item 17: tira os pedaços marcados. O resto de cada estrada volta como obra própria (sobra mais curta que
# TOCO some junto), e as estradas que encostavam nos pontos cortados são refeitas, para o cruzamento
# que perdeu um braço virar curva ou reta e a ponta cortada ficar com o acabamento de ponta livre.
func demolir_pedacos(pedacos: Array, volta: Dictionary) -> void:
	var tirados := []
	var partes := []
	var niveis_de_antes := []
	var meio = null
	for pedaco in pedacos:
		var o: Dictionary = pedaco.obra
		if o not in c.historico:
			continue
		var comprimento: float = c.comprimento_da_trilha(o.trilha)
		var de: float = clampf(pedaco.de, 0.0, comprimento)
		var ate: float = clampf(pedaco.ate, 0.0, comprimento)
		var tirado: PackedVector2Array = c.parte_da_trilha(o.trilha, de, ate)
		if meio == null and tirado.size() >= 1:
			var centro: Array = c.ponto_da_trilha(tirado, 0.5)
			meio = v.solo_em(Vector3(centro[0].x, 0, centro[0].y))
		tirados.append(tirado)
		var dados := dados_da_estrada(o)
		# O que sobra fica no lugar dela na ordem de construção: quem veio depois foi recortado por ela.
		var vez: int = c.historico.find(o)
		var nivel := nivel_de(o)
		tirar_estrada(o)
		for parte in [[0.0, de], [ate, comprimento]]:
			if parte[1] - parte[0] < TOCO:
				continue
			volta[c.material_da_estrada(o)] += restaurar_parte(dados, parte[0], parte[1], Vector2(de, ate))
			partes.append(c.historico.pop_back())
			niveis_de_antes.append(nivel)
			c.historico.insert(vez, partes.back())
			vez += 1
	# Jean, 25 dez: o cruzamento ficava com um buraco. Cada estrada é recortada só pelas que vieram antes dela, então
	# quem foi recortado pelo que saiu (encostando pela ponta ou passando direto) é redesenhado, e as partes também.
	# Só a malha muda: progresso, madeira paga, quem trabalha nela e os caminhos das casas ficam como estão.
	# A parte que ficou, mais curta, e a que muda de nível (altura) refazem também as seguintes que encostam nelas, como ao abrir o save.
	var mexidas := tirados.duplicate()
	for o in estradas():
		if o in partes or mexidas.any(func(t): return encosta_na_trilha(o, t)):
			var antes: int = niveis_de_antes[partes.find(o)] if o in partes else nivel_de(o)
			c.redesenhar_estrada(o)
			if o in partes or nivel_de(o) != antes:
				mexidas.append(o.trilha)
	c.atualizar_caminhos()
	if meio != null:
		for tipo in volta:
			if volta[tipo] > 0:
				v.lenha.criar(meio, volta[tipo], false, tipo)
	if meio != null:
		poeira(meio, 1.6)

func nivel_de(o: Dictionary) -> int:
	for grupo in o.vias:
		for via in grupo:
			return via.nivel
	return 0

# A estrada passa perto o bastante do trecho tirado para ter sido recortada por ele, com o canto da junção?
func encosta_na_trilha(o: Dictionary, tirado: PackedVector2Array) -> bool:
	if tirado.size() < 2:
		return false
	var alcance: float = 2.0 * c.MEIA_LARGURA + c.RAIO_CANTO + 1.0
	return c.amostras(o.trilha).any(func(a): return c.distancia_da_trilha(a[0], tirado) <= alcance)

func dados_da_estrada(o: Dictionary) -> Dictionary:
	return {trilha=o.trilha.duplicate(), pose=o.modelo.transform, lote=o.lote, feitos=o.feitos.duplicate(), pagos=o.pagos.duplicate(), gratis=o.gratis.duplicate(), cobra=o.cobra.duplicate(),
		piso=o.piso, fase=o.fase, sobre_terra=o.get("sobre_terra", false)}

func tirar_estrada(o: Dictionary) -> void:
	var r = v.rotinas
	for m in r.moradores:
		if m.obra == o:
			m.esperar()
	c.obras.erase(o)
	c.historico.erase(o)
	var retiradas := []
	for grupo in o.vias:
		for via in grupo:
			if via.pronta:
				retiradas.append(via)
				r.marcar_via(via, true)
			c.vias.erase(via)
			c.indexar_via(via, true)
	for predio in c.caminhos.keys():
		if c.caminhos[predio].ligada in retiradas:
			c.remover_caminho(predio)
	o.modelo.queue_free()
	if is_instance_valid(o.placa):
		o.placa.queue_free()

# Parte [de, até] de uma estrada que saiu volta como obra própria, com os trechos de 5 m nos mesmos lugares: o que estava
# feito continua feito, e o cortado no meio também. O material de um trecho pago e nem começado fica de um lado só: no
# pedaço que sai (e volta ao chão, `recuperavel`) ou na parte que tem o meio dele. Devolve quantos trechos pagos e nem
# começados deixaram de ser cobrados na estrada remedida (a pontinha de 1 m): o material deles também volta ao chão.
func restaurar_parte(dados: Dictionary, de: float, ate: float, saiu: Vector2) -> int:
	var comprimento: float = c.comprimento_da_trilha(dados.trilha)
	var primeiro := floori((de + dados.fase) / c.TRECHO + 0.002)
	var fase := maxf(0.0, de + dados.fase - primeiro * c.TRECHO)
	var feitos := []
	var pagos := []
	var gratis := []
	var cobrava := []
	var feito := 0.0
	for j in c.quantos_trechos(ate - de, fase):
		var k := mini(primeiro + j, dados.feitos.size() - 1)
		var meio: float = c.meio_do_trecho(dados, k, comprimento)
		var daqui: bool = meio >= de and meio <= ate and not (meio >= saiu.x and meio <= saiu.y)
		feitos.append(dados.feitos[k])
		gratis.append(dados.gratis[k])
		cobrava.append(dados.cobra[k])
		pagos.append(dados.pagos[k] and (dados.feitos[k] > 0.0 or daqui))
		feito += feitos.back()
	c.restaurar({tipo="Estrada", transform=dados.pose, lote=dados.lote, feito=feito, feitos=feitos, pagos=pagos, gratis=gratis, fase=fase,
		pontos=c.parte_da_trilha(dados.trilha, de, ate), piso=dados.piso, sobre_terra=dados.sobre_terra})
	var nova: Dictionary = c.historico.back()
	return range(pagos.size()).filter(func(j): return cobrava[j] and pagos[j] and not gratis[j] and feitos[j] <= 0.0 and not nova.cobra[j]).size()

# Pilhas de até 16 dentro do lote: madeira de um lado, pedra do outro. Lote pequeno: em volta dele.
func colocar_pilhas(centro: Vector3, lote: Rect2, volta: Dictionary) -> Array:
	var limite: int = v.lenha.MAX_PILHA
	var pedidos := []
	for tipo in ["madeira", "pedra"]:
		var resto: int = volta.get(tipo, 0)
		while resto > 0:
			pedidos.append([tipo, mini(resto, limite)])
			resto -= limite
	if pedidos.is_empty():
		return []
	var lugares := []
	# Chão firme e fora de todo prédio vizinho: presa dentro de uma casa, ninguém buscava a pilha.
	var por := func(q: Vector2) -> void:
		var solo = v.solo_em(Vector3(q.x, 0, q.y))
		var area := Rect2(q - Vector2.ONE * MEIA_PILHA, Vector2.ONE * MEIA_PILHA * 2.0)
		if solo != null and solo.y >= 0.8 and not v.fixos.any(func(f: Rect2): return v.bate_no_lote(f, area)):
			lugares.append(solo)
	var dentro := lote.grow(-0.5)
	var colunas := maxi(1, floori(dentro.size.x / ESPACO_PILHA) + 1)
	var fileiras := maxi(1, floori(dentro.size.y / ESPACO_PILHA) + 1)
	for i in colunas:
		for j in fileiras:
			por.call(dentro.position + Vector2((i + 0.5) * dentro.size.x / colunas, (j + 0.5) * dentro.size.y / fileiras))
	var anel := 1
	while lugares.size() < pedidos.size() and anel < 12:
		var raio := maxf(lote.size.x, lote.size.y) * 0.5 + anel * ESPACO_PILHA
		var quantos := ceili(TAU * raio / ESPACO_PILHA)
		for i in quantos:
			por.call(Vector2(centro.x, centro.z) + Vector2.RIGHT.rotated(TAU * i / quantos) * raio)
		anel += 1
	var criadas := []
	for i in mini(pedidos.size(), lugares.size()):
		criadas.append(v.lenha.criar(lugares[i], pedidos[i][1], false, pedidos[i][0]))
	return criadas

# --- Animação: afundar no chão com poeira (só visual, nada disso vai para o save) -----------------

var afundando: Array[Node3D] = []

func afundar(nos: Array) -> void:
	var altura := 0.5
	var base := Vector3.ZERO
	var validos: Array[Node3D] = []
	for no in nos:
		if not is_instance_valid(no):
			continue
		validos.append(no)
		v.cenario.esquecer(no)
		for parte: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
			altura = maxf(altura, (parte.global_transform * parte.get_aabb()).end.y - no.global_position.y)
		base = no.global_position
	if validos.is_empty():
		return
	afundando.append_array(validos)
	var giro := v.create_tween().set_parallel()
	for no in validos:
		giro.tween_property(no, "position:y", no.position.y - altura - 0.3, DURACAO).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(atraso_afundar)
		giro.tween_property(no, "rotation:z", randf_range(-0.08, 0.08), DURACAO).set_delay(atraso_afundar)
	giro.chain().tween_callback(terminar.bind(validos))
	poeira(base, 2.4)

func terminar(nos: Array) -> void:
	for no in nos:
		if is_instance_valid(no):
			afundando.erase(no)
			no.queue_free()

func poeira(ponto: Vector3, raio: float) -> void:
	var nuvem := preload("res://particulas.gd").new().particulas("ccab81", raio, 1.4)
	nuvem.amount = 40
	nuvem.lifetime = 0.9
	nuvem.one_shot = true
	nuvem.explosiveness = 0.3
	nuvem.spread = 70
	nuvem.position = ponto + Vector3.UP * 0.2
	nuvem.finished.connect(nuvem.queue_free)
	v.add_child(nuvem)
	nuvem.emitting = true
