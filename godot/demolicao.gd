extends RefCounted

# 2.8 · Demolição e realojamento (Jean 21 dez). O martelo aponta casa, santuário, totem, armazém
# construído, obra em andamento ou um trecho de 5 m de estrada. A construção fica vermelha, a dica mostra
# o que volta e quem perde a casa, e o clique pede confirmação. Sem equipe de demolição: os dados mudam
# na hora da confirmação e o prédio só afunda no chão com poeira. O que sobra fica no lote em pilhas,
# que a mão e os carregadores já pegam. Templo, depósito inicial, poço e as ruas de terra ficam de fora.
#
# Quanto volta, arredondando para baixo: obra sem início 100% do entregue; obra pela metade o entregue
# que sobrou mais 75% do consumido; pronto 50% do custo. Armazém: o estoque também vai para o chão.
# Prédio feito pelo jogador desfaz o alinhamento que deu ao ficar pronto.

const HUD = preload("res://hud.gd")
const Canteiro = preload("res://canteiro.gd")
const DURACAO := 1.5
const VOLTA_OBRA := 0.75
const VOLTA_PRONTO := 0.5
const ESPACO_PILHA := 1.8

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
var confirmando := false
var texto_salvo := ""
var pressionado := false
var pressao := Vector2.ZERO
# Templo e poço não estão entre os prédios. O martelo só avisa que não pode.
var protegidos: Array[Rect2] = []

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
	for nome in ["Templo", "Poco"]:
		var objeto := v.get_node_or_null(nome) as Node3D
		if objeto:
			var limites := AABB(objeto.position, Vector3.ZERO)
			for parte: MeshInstance3D in objeto.find_children("*", "MeshInstance3D"):
				limites = limites.merge(parte.global_transform * parte.get_aabb())
			protegidos.append(v.projecao(limites))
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
		abrir_painel()
	return true

func abrir_painel() -> void:
	confirmando = true
	mudanca.hide()
	titulo.text = tr("DEMOLIR_PERGUNTA") % nome(alvo)
	detalhes.text = "\n".join(resumo(alvo))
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
	fechar_painel()
	marcar({})
	demolir(escolhido)
	# Refazer a estrada passa pelo molde e larga o martelo. Ele continua na mão.
	if martelo and c.tipo != "Demolir":
		c.selecionar("Demolir")

func nome(a: Dictionary) -> String:
	if a.has("trecho"):
		return tr("TRECHO_DE_ESTRADA")
	if a.has("obra") and a.obra in c.obras:
		return tr("OBRA_DE") % tr(a.obra.tipo)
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
		faixa.mesh = malha_do_trecho(novo.obra, novo.trecho)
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
		and a.get("trecho", -1) == b.get("trecho", -1) and a.get("recusa", "") == b.get("recusa", "")

func alvo_valido(a: Dictionary) -> bool:
	if a.has("trecho"):
		return a.obra in c.historico and a.trecho < a.obra.trechos
	if a.has("obra") and a.obra in c.obras:
		return true
	return a.has("predio") and is_instance_valid(a.predio) and a.predio in c.prontos

func malha_do_trecho(o: Dictionary, k: int) -> ArrayMesh:
	var comprimento: float = c.comprimento_da_trilha(o.trilha)
	var pontos: PackedVector2Array = c.parte_da_trilha(o.trilha, k * c.TRECHO, minf((k + 1) * c.TRECHO, comprimento))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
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
	return st.commit()

# --- O que está sob o martelo ------------------------------------------------------------------

func alvo_em(p: Vector3) -> Dictionary:
	var predio: Node3D = c.predio_no_raio(p)
	if predio:
		if predio == v.armazens.inicial:
			return {recusa="NAO_DEMOLIVEL"}
		return {predio=predio, obra=obra_de(predio)}
	var origem: Vector3 = v.camera.position
	for o in c.obras:
		if o.tipo == "Estrada":
			continue
		var h: float = c.fichas[o.tipo].raio
		var n: Node3D = o.modelo
		if AABB(Vector3(-h, 0, -h), Vector3(2 * h, 4.6, 2 * h)).intersects_segment(n.to_local(origem), n.to_local(p)) != null:
			return {predio=n, obra=o}
	var q := Vector2(p.x, p.z)
	for o in c.historico:
		if o.tipo != "Estrada":
			continue
		for k in o.trechos:
			for via in o.vias[k]:
				if q.distance_to(Geometry2D.get_closest_point_to_segment(q, via.a, via.b)) <= via.raio:
					return {obra=o, trecho=k}
	for area in protegidos:
		if area.has_point(q):
			return {recusa="NAO_DEMOLIVEL"}
	return {}

func obra_de(predio: Node3D) -> Dictionary:
	for o in c.historico:
		if o.modelo == predio:
			return o
	return {}

# Lote do prédio no mapa (o mesmo retângulo de vila.fixos).
func lote_de(a: Dictionary) -> Rect2:
	if not a.obra.is_empty():
		return a.obra.lote
	var n: Node3D = a.predio
	var forma := n.get_node("Lote") as CollisionShape3D
	var tamanho := (forma.shape as BoxShape3D).size
	return v.projecao(forma.global_transform * AABB(-tamanho / 2, tamanho))

func tirar_dos_fixos(lote: Rect2) -> void:
	for i in v.fixos.size():
		if i != v.indice_tutu and v.fixos[i].position.is_equal_approx(lote.position) and v.fixos[i].size.is_equal_approx(lote.size):
			v.fixos.remove_at(i)
			if v.indice_tutu > i:
				v.indice_tutu -= 1
			return

# Materiais que voltam ao chão, com o estoque do armazém junto.
func recuperavel(a: Dictionary) -> Dictionary:
	var volta := {madeira=0, pedra=0}
	if a.has("trecho"):
		var o: Dictionary = a.obra
		var k: int = a.trecho
		# A madeira do trecho foi entregue e nada foi feito: volta inteira. Começado ou pronto, 75% ou 50% de 1 é 0.
		if o.cobra[k] and o.pagos[k] and o.feitos[k] <= 0.0:
			volta.madeira = 1
		return volta
	if a.obra in c.obras:
		var o: Dictionary = a.obra
		for tipo in volta:
			volta[tipo] = Canteiro.restante(o, tipo) + floori(Canteiro.consumido(o, tipo) * VOLTA_OBRA)
		return volta
	var custo: Vector2i = c.fichas[c.prontos[a.predio]].custo
	volta.madeira = floori(custo.x * VOLTA_PRONTO)
	volta.pedra = floori(custo.y * VOLTA_PRONTO)
	if a.predio in v.armazens.locais:
		for tipo in volta:
			volta[tipo] += v.armazens.saldo(a.predio, tipo).quantidade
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

# Casas cujo caminho da porta sai deste trecho.
func caminhos_do_trecho(o: Dictionary, k: int) -> int:
	var n := 0
	for predio in c.caminhos:
		if c.caminhos[predio].ligada in o.vias[k]:
			n += 1
	return n

func resumo(a: Dictionary) -> PackedStringArray:
	var linhas := PackedStringArray()
	var volta := recuperavel(a)
	linhas.append(tr("DEMOLIR_VOLTA") % [volta.madeira, volta.pedra] if volta.madeira + volta.pedra > 0 else tr("DEMOLIR_NADA_VOLTA"))
	if a.has("trecho"):
		if a.trecho > 0 and a.trecho < a.obra.trechos - 1:
			linhas.append(tr("DEMOLIR_DIVIDE_RUA"))
		var casas := caminhos_do_trecho(a.obra, a.trecho)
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
	var casa := realojamento(predio)
	if casa.x + casa.y > 0:
		var destinos := PackedStringArray()
		if casa.x > 0:
			destinos.append(tr("DEMOLIR_REALOCADO") if casa.x == 1 else tr("DEMOLIR_REALOCADOS") % casa.x)
		if casa.y > 0:
			destinos.append(tr("DEMOLIR_SEM_CASA_UM") if casa.y == 1 else tr("DEMOLIR_SEM_CASA") % casa.y)
		linhas.append(" • ".join(destinos))
	var ficha = c.fichas[c.prontos[predio]]
	if not a.obra.is_empty() and ficha.alinhamento != 0:
		linhas.append(tr("DEMOLIR_ALINHAMENTO") % -ficha.alinhamento)
	return linhas

# --- Demolir -------------------------------------------------------------------------------------

func demolir(a: Dictionary) -> Dictionary:
	if not alvo_valido(a):
		return {}
	var volta := recuperavel(a)
	if a.has("trecho"):
		demolir_trecho(a.obra, a.trecho, volta)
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
	c.prontos.erase(predio)
	if a.obra.is_empty():
		v.cidade.demolidos.append(String(predio.name))
	else:
		c.historico.erase(a.obra)
		v.tutu.alinhar(-ficha.alinhamento)
	if ficha.permite_oracao:
		for m in r.moradores:
			if m.estado in ["templo", "rezar"] and r.plano(m.alvo).distance_to(r.plano(centro)) < 4.0:
				m.esperar()
	if predio.has_node("Lote"):
		predio.get_node("Lote").disabled = true
	tirar_dos_fixos(lote)
	r.liberar_lote(lote)
	if ficha.vagas > 0:
		r.realojar()
	colocar_pilhas(centro, lote, volta)
	# Item 13: a base de pedra do desnível afunda junto; o chão aplainado fica.
	afundar([predio, a.obra.base_no] if is_instance_valid(a.obra.get("base_no")) else [predio])

func demolir_obra(o: Dictionary, volta: Dictionary) -> void:
	var r = v.rotinas
	for m in r.moradores:
		if m.obra == o:
			m.esperar()
	c.obras.erase(o)
	c.historico.erase(o)
	tirar_dos_fixos(o.lote)
	r.liberar_lote(o.lote)
	c.concluir_limpeza(o.canteiro.laje)
	o.placa.queue_free()
	colocar_pilhas(o.alvo, o.lote, volta)
	afundar([o.modelo, o.canteiro, o.base_no] if is_instance_valid(o.get("base_no")) else [o.modelo, o.canteiro])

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
	for tipo in ["madeira", "pedra"]:
		if n.has_node(tipo):
			n.get_node(tipo).hide()
	for m in entregando:
		m.entrega = null
		if m.carga > 0 or m.madeira > 0:
			locais.despachar(m)
		else:
			m.esperar()

# Um trecho sai e o resto da rua continua: as partes antes e depois viram obras próprias, com o avanço
# e a madeira paga de cada trecho. O save não muda: cada parte é uma estrada como as outras.
func demolir_trecho(o: Dictionary, k: int, volta: Dictionary) -> void:
	var r = v.rotinas
	for m in r.moradores:
		if m.obra == o:
			m.esperar()
	var comprimento: float = c.comprimento_da_trilha(o.trilha)
	var meio: Vector3 = c.alvo_do_trecho(o, k)
	var pose: Transform3D = o.modelo.transform
	c.obras.erase(o)
	c.historico.erase(o)
	c.concluir_limpeza(o.modelo.get_child(0))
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
	for parte in [[0, k], [k + 1, o.trechos]]:
		if parte[0] >= parte[1]:
			continue
		var feitos := []
		var pagos := []
		var feito := 0.0
		for j in range(parte[0], parte[1]):
			feitos.append(o.feitos[j])
			pagos.append(o.pagos[j])
			feito += o.feitos[j]
		c.restaurar({tipo="Estrada", transform=pose, lote=o.lote, feito=feito, feitos=feitos, pagos=pagos,
			pontos=c.parte_da_trilha(o.trilha, parte[0] * c.TRECHO, minf(parte[1] * c.TRECHO, comprimento))})
	c.atualizar_caminhos()
	var solo = v.solo_em(meio)
	if volta.madeira > 0 and solo != null:
		v.lenha.criar(solo, volta.madeira)
	if solo != null:
		poeira(solo, 1.6)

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
	var dentro := lote.grow(-0.5)
	var colunas := maxi(1, floori(dentro.size.x / ESPACO_PILHA) + 1)
	var fileiras := maxi(1, floori(dentro.size.y / ESPACO_PILHA) + 1)
	for i in colunas:
		for j in fileiras:
			lugares.append(dentro.position + Vector2((i + 0.5) * dentro.size.x / colunas, (j + 0.5) * dentro.size.y / fileiras))
	var anel := 1
	while lugares.size() < pedidos.size() and anel < 6:
		var raio := maxf(lote.size.x, lote.size.y) * 0.5 + anel * ESPACO_PILHA
		var quantos := ceili(TAU * raio / ESPACO_PILHA)
		for i in quantos:
			lugares.append(Vector2(centro.x, centro.z) + Vector2.RIGHT.rotated(TAU * i / quantos) * raio)
		anel += 1
	var criadas := []
	var usados := 0
	for pedido in pedidos:
		while usados < lugares.size():
			var q: Vector2 = lugares[usados]
			usados += 1
			var solo = v.solo_em(Vector3(q.x, 0, q.y))
			if solo != null and solo.y >= 0.8:
				criadas.append(v.lenha.criar(solo, pedido[1], false, pedido[0]))
				break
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
		giro.tween_property(no, "position:y", no.position.y - altura - 0.3, DURACAO).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		giro.tween_property(no, "rotation:z", randf_range(-0.08, 0.08), DURACAO)
	giro.chain().tween_callback(terminar.bind(validos))
	poeira(base, 2.4)

func terminar(nos: Array) -> void:
	for no in nos:
		afundando.erase(no)
		if is_instance_valid(no):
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

# --- Save: casas do cenário já demolidas -------------------------------------------------------

# Ao carregar, as casas iniciais demolidas saem da ilha sem pilhas nem animação.
func tirar_do_cenario(nome_do_no: String) -> void:
	var predio := v.get_node_or_null(nome_do_no) as Node3D
	if predio == null or predio not in c.prontos or predio == v.armazens.inicial:
		return
	var lote := lote_de({predio=predio, obra={}})
	c.remover_caminho(predio)
	c.prontos.erase(predio)
	v.cenario.esquecer(predio)
	tirar_dos_fixos(lote)
	v.rotinas.liberar_lote(lote)
	if predio.has_node("Lote"):
		predio.get_node("Lote").disabled = true
	predio.hide()
	predio.queue_free()
