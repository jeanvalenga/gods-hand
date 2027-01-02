extends SceneTree

# godot --headless --path . --script res://tests/desenho_das_ruas_test.gd -- [casos]
# Escolher o desenho das ruas ao plantar (Jean, 1 jan): Círculo, Cruz e Livre, a prévia igual ao que nasce, os cortes, a rua de
# graça pra puxar e o save.
const Arquivo = preload("res://arquivo.gd")
const Avora = preload("res://avora.gd")
const Praca = preload("res://praca.gd")
const Ruas = preload("res://desenho_das_ruas.gd")
const Influencia = preload("res://influencia.gd")
const DT := 1.0 / 60.0
const MEIO: Vector2 = Praca.REGIAO.centro
# Fora da região de plantar, onde a água e a ladeira cortam: as ruas têm de sair certas em qualquer ilha.
const LONGE := [Vector2(-40, 35), Vector2(-100, 40), Vector2(-5, -60), Vector2(10, -10), Vector2(-75, -75), Vector2(50, 15), Vector2(-15, -55), Vector2(25, -15), Vector2(-30, 50), Vector2(-15, -6)]
var sucesso := true
var jogo

func _initialize() -> void:
	testar.call_deferred()

func conferir(ok: bool, nome: String) -> void:
	print(nome, " ", ok)
	sucesso = sucesso and ok

func testar() -> void:
	seed(26)
	Avora.agrupar_passos = false
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["botoes", "desenhos", "previa", "cortes", "em_volta", "fontes", "de_graca", "obra", "demolir", "save", "conta"]:
		if pedidos.is_empty() or caso in pedidos:
			await call(caso)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func nova(caminho := ""):
	jogo = preload("res://partida.tscn").instantiate()
	jogo.caminho = caminho if caminho else "user://desenho-%d.save" % Time.get_ticks_usec()
	root.add_child(jogo)
	jogo.set_physics_process(false)
	await physics_frame
	await physics_frame
	jogo.abrir()
	jogo.comecar()
	var v = jogo.vila
	v.set_physics_process(false)
	v.som.button_pressed = true
	return v

func plantada(qual: String, onde := MEIO):
	var v = await nova()
	v.semente.ruas.escolher(qual)
	v.semente.plantar(onde)
	return v

func fechar() -> void:
	if FileAccess.file_exists(jogo.caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(jogo.caminho))
	jogo.free()

func andar(v, segundos: float) -> void:
	for i in int(segundos / DT):
		v._physics_process(DT)

func estradas(v) -> Array:
	return v.construcao.historico.filter(func(o): return o.tipo == "Estrada")

func metros(v) -> float:
	return estradas(v).reduce(func(t, o): return t + v.construcao.comprimento_da_trilha(o.trilha), 0.0)

func raio_de(v, p: Vector2) -> float:
	return p.distance_to(v.cidade.praca.centro)

func clicar_em(v, onde: Vector2) -> void:
	var tela: Vector2 = v.camera.unproject_position(v.solo_em(Vector3(onde.x, 0, onde.y)))
	for apertado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = apertado
		e.position = tela
		v._unhandled_input(e)
	v._physics_process(DT)

# --- Escolher ----------------------------------------------------------------------------------------

func botoes() -> void:
	var v = await nova()
	andar(v, 0.2)
	var ruas = v.semente.ruas
	var lista: Array = ruas.botoes.get_children()
	conferir(lista.map(func(b): return b.text) == ["Círculo", "Cruz", "Livre"] and lista.all(func(b): return b.is_visible_in_tree() and b.icon != null), "Três botões com ícone enquanto a semente está na mão")
	conferir(lista[0].button_pressed and not lista[1].button_pressed and ruas.escolhido == "circulo", "Círculo já vem escolhido")
	conferir(ruas.dica("cruz") == "Quatro ruas até a borda, e mais %d m de rua de graça." % Ruas.DESENHOS.cruz.gratis and ruas.dica("livre") == "Só a praça, e %d m de rua de graça pra puxar onde quiser." % Ruas.DESENHOS.livre.gratis, "As dicas leem os metros da ficha")
	conferir(lista.all(func(b): return b.tooltip_text == ruas.dica(b.name) and "%" not in b.tooltip_text), "E aparecem com o mouse em cima")
	await process_frame
	var aviso: Rect2 = v.construcao.aviso.get_global_rect()
	var caixa: Rect2 = ruas.botoes.get_global_rect()
	conferir(caixa.position.y >= aviso.end.y and caixa.end.y <= root.get_visible_rect().size.y and absf(caixa.get_center().x - root.get_visible_rect().size.x / 2) < 2.0, "Embaixo do recado, no meio e dentro da tela %s %s" % [aviso, caixa])
	lista[1].button_pressed = true
	lista[1].pressed.emit()
	conferir(ruas.escolhido == "cruz" and v.esperando and not lista[0].button_pressed, "Clicar na Cruz troca o desenho e não planta")
	clicar_em(v, MEIO)
	conferir(v.nascendo and v.cidade.ruas.desenho == "cruz" and estradas(v).size() == 4, "Clicar no chão planta com ele, sem confirmar")
	await process_frame
	conferir(v.get_node_or_null("DesenhoDasRuas") == null, "E os botões somem")
	fechar()
	v = await nova()
	conferir(v.semente.ruas.escolhido == "circulo", "Ilha nova volta pro Círculo")
	fechar()

# --- O que nasce -------------------------------------------------------------------------------------

func desenhos() -> void:
	var v = await plantada("livre")
	conferir(estradas(v).is_empty() and v.construcao.vias.is_empty() and v.cidade.ruas == {desenho = "livre", gratis = float(Ruas.DESENHOS.livre.gratis), comeco = 0}, "Livre: nenhuma rua")
	conferir(v.dica_do_comeco() == tr("OBJ_ESTRADA"), "  E a dica de puxar estrada no canto")
	fechar()
	v = await plantada("cruz")
	var c = v.construcao
	var lista := estradas(v)
	conferir(lista.size() == 4 and lista.all(func(o): return is_equal_approx(raio_de(v, o.trilha[-1]), Influencia.DA_PRACA)), "Cruz: quatro saídas até a borda da área")
	conferir(v.cidade.ruas.gratis == Ruas.DESENHOS.cruz.gratis and v.dica_do_comeco() == tr("OBJ_ESTRADA"), "  Com a rua de graça dela e a dica no canto")
	fechar()
	v = await nova()
	var antes := Time.get_ticks_usec()
	v.semente.plantar(MEIO)
	print("  plantar o Círculo: ", (Time.get_ticks_usec() - antes) / 1000, " ms")
	c = v.construcao
	lista = estradas(v)
	var saidas: Array = lista.filter(func(o): return raio_de(v, o.trilha[0]) < Praca.RAIO_DA_NOVA)
	var anel: Array = lista.filter(func(o): return o not in saidas)
	conferir(saidas.size() == 4 and saidas.all(func(o): return is_equal_approx(raio_de(v, o.trilha[-1]), Ruas.ANEL)), "Círculo: as quatro saídas param no anel")
	conferir(anel.size() == 4 and anel.all(func(o): return Array(o.trilha).all(func(q): return absf(raio_de(v, q) - Ruas.ANEL) < 0.01)), "  E o anel é inteiro")
	conferir(absf(anel.reduce(func(t, o): return t + c.comprimento_da_trilha(o.trilha), 0.0) - TAU * Ruas.ANEL) < 0.2, "  Sem buraco e sem sobra (%.1f m)" % metros(v))
	conferir(v.cidade.ruas.gratis == 0.0 and v.dica_do_comeco() == tr("OBJ_ESTRADA"), "  Sem rua de graça pra puxar")
	conferir(c.obras.is_empty() and lista.all(func(o): return o.piso == "ladrilho" and o.vias.all(func(g): return g.all(func(r): return r.pronta))), "  Tudo de ladrilho e pronto")
	v.rotinas.preparar_mapa()
	conferir(na_rede(v) == lista.size(), "  Tudo ligado na praça")
	# A peça que fecha o canto: do lado de dentro da curva ela não fechava, e ficava um vão de grama.
	var fecham := 0
	for o in saidas:
		c.redesenhar_estrada(o)
		fecham += c.ultimas_pecas.filter(func(p): return not Geometry2D.triangulate_polygon(p.forma).is_empty()).size()
	conferir(fecham == 8, "  Cada saída encosta na praça e no anel, sem vão (%d de 8)" % fecham)
	fechar()

# Quantas ruas a praça alcança, de uma pra outra.
func na_rede(v) -> int:
	var falta := estradas(v)
	var achou: Array = falta.filter(func(o): return raio_de(v, o.trilha[0]) < Praca.RAIO_DA_NOVA)
	var i := 0
	while i < achou.size():
		for o in falta:
			if not achou.any(func(x): return is_same(x, o)) and (encosta(v, o, achou[i]) or encosta(v, achou[i], o)):
				achou.append(o)
		i += 1
	return achou.size()

func encosta(v, a: Dictionary, b: Dictionary) -> bool:
	return [a.trilha[0], a.trilha[-1]].any(func(q): return v.construcao.distancia_da_trilha(q, b.trilha) < 0.1)

# --- A prévia ----------------------------------------------------------------------------------------

func previa() -> void:
	var v = await nova()
	var ruas = v.semente.ruas
	# Com a câmera girada: a praça e as ruas giram juntas.
	for caso in [["circulo", 0.0], ["circulo", 0.9], ["cruz", -2.1], ["livre", 0.4]]:
		v.giro = caso[1]
		ruas.escolher(caso[0])
		v.semente.mirar(v.solo_em(Vector3(MEIO.x + 2, 0, MEIO.y - 1)))
		var faixa: Node3D = v.semente.previa.get_node("Ruas")
		var t: Dictionary = ruas.tracado(MEIO + Vector2(2, -1), v.semente.giro_da_praca())
		var pior := 0.0
		# Cada metro que a malha mostra está em cima de uma rua do traçado.
		var traços: Array = ruas.trilhas(t)
		for q in mostrados(v, faixa):
			pior = maxf(pior, traços.map(func(x): return v.construcao.distancia_da_trilha(q, x)).min())
		var soma: float = traços.reduce(func(s, x): return s + v.construcao.comprimento_da_trilha(x), 0.0)
		conferir(pior < 0.02 and absf(comprimento_mostrado(ruas) - soma) < 5.0, "%s a %.1f: a prévia mostra os mesmos %d m que nascem (até %.3f m fora)" % [caso[0], caso[1], soma, pior])
	# Parada não refaz nada; andando no chão manso, refaz a conta e não a imagem.
	v.giro = 0.3
	ruas.escolher("circulo")
	v.semente.mirar(v.solo_em(Vector3(MEIO.x, 0, MEIO.y)))
	var antes := [ruas.contas, ruas.trocas]
	for i in 60:
		v.semente.mirar(v.solo_em(Vector3(MEIO.x, 0, MEIO.y)))
	conferir([ruas.contas, ruas.trocas] == antes, "Parada, nenhuma conta")
	var t0 := Time.get_ticks_usec()
	for i in 200:
		ruas.mirar(MEIO + Vector2.from_angle(i) * (0.5 + 0.05 * i), 0.3)
	var cada := (Time.get_ticks_usec() - t0) / 200.0 / 1000.0
	print("  cada vez que anda: %.2f ms" % cada)
	conferir(ruas.contas == antes[0] + 200 and ruas.trocas == antes[1] and cada < 4.0, "Andando no chão manso, a conta é curta e a imagem é a mesma")
	# Lugar proibido: tudo vermelho.
	v.semente.mirar(v.solo_em(Vector3(MEIO.x + 15, 0, MEIO.y)))
	conferir(v.semente.motivo == "SEMENTE_FORA" and v.semente.tintas.all(func(m): return m.get_shader_parameter("cor") == v.semente.VERMELHO), "Fora da auréola, a prévia inteira fica vermelha")
	fechar()

# Os cantos da malha que aparecem, no mundo.
func mostrados(v, faixa: Node3D) -> Array:
	var partes: Array = faixa.mesh.surface_get_arrays(0)
	var lista := []
	for i in range(0, partes[Mesh.ARRAY_VERTEX].size(), 3):
		var qual := int(partes[Mesh.ARRAY_TEX_UV2][i].x)
		if qual >= 0 and v.semente.ruas.mostra[qual] and absf(partes[Mesh.ARRAY_TEX_UV][i].y) < 0.01:
			var p: Vector3 = v.semente.previa.transform * partes[Mesh.ARRAY_VERTEX][i]
			lista.append(Vector2(p.x, p.z))
	return lista

func comprimento_mostrado(ruas) -> float:
	return ruas.mostra.slice(0, 4 * ruas.BRACO + ruas.VOLTA).count(255)

# --- Água e ladeira ----------------------------------------------------------------------------------

# O que nasce passa na regra da estrada de verdade, não entra na água, não sobra solto e é igual à prévia.
func cortes() -> void:
	var total := {inteiras = 0, curtas = 0, sem = 0, aneis_abertos = 0, aneis = 0}
	for onde in LONGE:
		for qual in ["circulo", "cruz"]:
			var v = await nova()
			v.giro = onde.x * 0.1
			var ruas = v.semente.ruas
			ruas.escolher(qual)
			ruas.mirar(onde, v.semente.giro_da_praca())
			var visto: PackedByteArray = ruas.mostra
			v.semente.plantar(onde)
			var t: Dictionary = ruas.tracado(onde, v.cidade.praca.giro)
			conferir(ruas.o_que_mostra(t) == visto and ruas.trilhas(t).size() == estradas(v).size(), "%s em %s: nasceu o que a prévia mostrava" % [qual, onde])
			var cheia: int = (int(Ruas.ANEL) if qual == "circulo" else int(Influencia.DA_PRACA)) - int(Praca.RAIO_DA_NOVA)
			for m in t.bracos:
				total.inteiras += int(m == cheia)
				total.curtas += int(m > 0 and m < cheia)
				total.sem += int(m == 0)
			if qual == "circulo":
				total.aneis += 1
				total.aneis_abertos += int(0 in t.anel)
			var ruins := recusadas(v)
			conferir(ruins.is_empty(), "  A estrada aceita todas %s" % [ruins])
			conferir(na_rede(v) == estradas(v).size(), "  Nenhum pedaço solto")
			conferir(estradas(v).all(func(o): return Array(o.trilha).all(func(q): return v.relevo.altura_em(q.x, q.y) >= 0.8) and v.construcao.comprimento_da_trilha(o.trilha) >= Ruas.MENOR - 0.1), "  Nenhuma na água nem curta demais")
			fechar()
	print("  ", total)
	conferir(total.inteiras > 0 and total.curtas > 0 and total.aneis_abertos > 0, "Os lugares têm rua inteira, rua cortada e anel aberto")
	# Na região de plantar de hoje o chão é manso: nada é cortado.
	var v = await nova()
	var mansas := true
	for k in 12:
		for r in [0.0, 6.0, 11.0]:
			var t: Dictionary = v.semente.ruas.tracado(MEIO + Vector2.from_angle(TAU * k / 12) * r, 0.2 * k)
			mansas = mansas and 0 not in t.anel and t.bracos.min() == int(Ruas.ANEL - Praca.RAIO_DA_NOVA)
	print("  na região de plantar, tudo inteiro: ", mansas)
	fechar()

# As que construcao.desenhar_faixa recusa, cada uma com só as que vieram antes dela no chão.
func recusadas(v) -> Array:
	var c = v.construcao
	var todas: Array = c.vias
	var antes: Array[Dictionary] = []
	var ruins := []
	for o in estradas(v):
		c.selecionar("Estrada")
		c.trilha = o.trilha.duplicate()
		c.inicio = c.trilha[0]
		c.fim = c.trilha[-1]
		c.vias = antes.duplicate()
		if not c.desenhar_faixa():
			ruins.append([c.motivo, o.trilha[0], o.trilha[-1]])
		for grupo in o.vias:
			antes.append_array(grupo)
	c.cancelar()
	c.vias = todas
	return ruins

# --- Cabe prédio do lado de fora do anel -------------------------------------------------------------

func em_volta() -> void:
	var v = await plantada("circulo")
	limpar_fontes(v)
	var c = v.construcao
	for tipo in ["Casa", "Armazém", "Celeiro", "Santuário", "Templo"]:
		var cabem := 0
		var dentro := {}
		for k in 24:
			var fora := Vector2.from_angle(TAU * (k + 0.5) / 24)
			var hm: float = c.fichas[tipo].raio_mundo()
			c.selecionar(tipo)
			v.cursor = Vector2(-1, -1)
			# Encostado no anel, um fio além da beira dele; e em qualquer lugar entre ele e a praça.
			cabem += int([0.2, 0.3, 0.4, 0.5, 0.6].any(func(folga): return cabe_em(v, MEIO + fora * (Ruas.ANEL + Ruas.MEIA + folga + hm), 1.0)))
			if range(7).any(func(i): return cabe_em(v, MEIO + fora * (Praca.RAIO_DA_NOVA + 1.0 + hm + i), -1.0)):
				dentro[floori(v.cidade.praca.plano(MEIO + fora).angle() / (PI * 0.5))] = true
			c.cancelar()
		conferir(cabem >= (24 if tipo != "Templo" else 20), "%s: cabe do lado de fora do anel (%d de 24)" % [tipo, cabem])
		# O kit do começo ocupa um deles, e o templo não cabe junto.
		conferir(dentro.size() >= (4 if tipo != "Templo" else 3), "  E em %d dos 4 pedaços de dentro" % dentro.size())
	# Uma fileira de casas de verdade, uma do lado da outra.
	var casas := 0
	for k in 10:
		var p: Vector2 = MEIO + Vector2.from_angle(0.9 + k * 4.2 / Ruas.ANEL) * (Ruas.ANEL + 2.3)
		c.selecionar("Casa")
		v.cursor = Vector2(-1, -1)
		c.atualizar(v.solo_em(Vector3(p.x, 0, p.y)))
		if c.local_livre:
			c.confirmar()
			casas += int(not c.sem_rua(c.historico.back().modelo))
		c.cancelar()
	conferir(casas >= 6, "Uma fileira de casas por fora, todas ligadas no anel (%d)" % casas)
	fechar()

func cabe_em(v, p: Vector2, lado: float) -> bool:
	v.construcao.atualizar(v.solo_em(Vector3(p.x, 0, p.y)))
	return v.construcao.local_livre and signf(raio_de(v, Vector2(v.construcao.molde.position.x, v.construcao.molde.position.z)) - Ruas.ANEL) == lado

func limpar_fontes(v) -> void:
	for n in v.rotinas.reservas.keys():
		v.remover_arvore(n)

# --- Árvore e pedra saem do caminho ------------------------------------------------------------------

func fontes() -> void:
	for onde in [MEIO, MEIO + Vector2(8, -8), MEIO + Vector2(-9, 5)]:
		var v = await nova()
		var havia: int = v.rotinas.reservas.size()
		v.semente.plantar(onde)
		var lista := estradas(v)
		var longe := func(n): return lista.map(func(o): return v.construcao.distancia_da_trilha(Vector2(n.position.x, n.position.z), o.trilha)).min()
		conferir(v.rotinas.reservas.size() == havia and v.rotinas.reservas.keys().all(func(n): return longe.call(n) > 2.0) and v.lenha.pilhas.keys().all(func(n): return longe.call(n) > 1.5), "Árvore, pedra e pilha fora das ruas, e nenhuma a menos")
		fechar()

# --- Puxar de graça ----------------------------------------------------------------------------------

# Puxa uma rua como o jogador: começa num ponto e confirma noutro.
func puxar(v, de: Vector2, ate: Vector2) -> Dictionary:
	var c = v.construcao
	traçar(v, de, ate)
	if not c.local_livre:
		print("  recusada: ", c.motivo)
		c.cancelar()
		return {}
	c.confirmar()
	c.cancelar()
	return c.historico.back()

func traçar(v, de: Vector2, ate: Vector2) -> void:
	var c = v.construcao
	c.cancelar()
	c.selecionar("Estrada")
	c.inicio = de
	v.cursor = Vector2(-1, -1)
	c.trilha = PackedVector2Array([de])
	for k in 8:
		c.atualizar(v.solo_em(Vector3(lerpf(de.x, ate.x, (k + 1) / 8.0), 0, lerpf(de.y, ate.y, (k + 1) / 8.0))))

func resta(v) -> float:
	return v.construcao.resta_de_graca()

func da_praca(v, rumo: float, r: float) -> Vector2:
	return v.cidade.praca.lugar(rumo, r)

func de_graca() -> void:
	var v = await plantada("livre")
	limpar_fontes(v)
	var c = v.construcao
	var total: float = Ruas.DESENHOS.livre.gratis
	traçar(v, da_praca(v, 0.0, 8.5), da_praca(v, 0.0, 29.0))
	conferir(c.local_livre and c.custo == Vector2i.ZERO and resta(v) == total, "Com a rua na mão, custa nada e ainda não gastou")
	conferir(("depois restam %d m" % roundi(total - 20.0)) in c.aviso.text and "De graça" in c.aviso.text, "O recado diz quanto vai restar: " + c.aviso.text)
	c.cancelar()
	conferir(resta(v) == total, "Desistir não gasta")
	var a := puxar(v, da_praca(v, 0.0, 8.5), da_praca(v, 0.0, 29.0))
	conferir(total - resta(v) == 20.0 and true in a.gratis and a.gratis == a.cobra, "Puxar 20 m pra fora da praça gasta 20 (restam %.1f)" % resta(v))
	# Junta as outras até quase acabar.
	for k in [1, 2, 3]:
		puxar(v, da_praca(v, PI * 0.5 * k, 8.5), da_praca(v, PI * 0.5 * k, 29.0))
	var sobra := resta(v)
	conferir(sobra > 15.0 and sobra < 25.0, "Quatro de 20 m: restam %.1f" % sobra)
	# A que passa do fim: metade de graça, metade paga, do começo pra ponta.
	v.cidade.ruas.gratis = 12.0
	var de: Vector2 = da_praca(v, 0.0, 20.0)
	var lado: Vector2 = (da_praca(v, PI * 0.5, 9.0) - v.cidade.praca.centro).normalized()
	traçar(v, de, de + lado * 22.0)
	conferir("os primeiros 12 de graça" in c.aviso.text and "restam 0 m" in c.aviso.text and c.custo.y == c.cobra.count(true) - c.gratis.count(true) and c.custo.y > 0, "Passando do que resta, o recado conta a pedra: " + c.aviso.text)
	c.cancelar()
	var meia := puxar(v, de, de + lado * 22.0)
	conferir(resta(v) == 0.0 and meia.gratis.find(true) < meia.gratis.find(false) and meia.gratis.rfind(true) < meia.gratis.size() - 1 and meia.gratis.count(true) == 3, "Os três primeiros trechos de graça e o resto pago %s" % [meia.gratis])
	# Acabou: a seguinte é de pedra, com o recado de sempre.
	traçar(v, de, de - lado * 14.0)
	conferir(c.custo.y == c.cobra.count(true) and c.gratis.count(true) == 0 and "graça" not in c.aviso.text, "Acabou, paga pedra normal: " + c.aviso.text)
	c.cancelar()
	fechar()
	v = await plantada("circulo")
	c = v.construcao
	traçar(v, da_praca(v, 0.0, 18.0), da_praca(v, 0.0, 18.0) + (da_praca(v, PI * 0.5, 9.0) - v.cidade.praca.centro).normalized() * 10.0)
	conferir(c.custo.y > 0 and "graça" not in c.aviso.text, "No Círculo, nada de graça pra puxar")
	fechar()

# Sem uma pedra na ilha, os aldeões fazem a rua de graça e param na parte paga.
func obra() -> void:
	var v = await plantada("livre")
	limpar_fontes(v)
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	v.celeiros.consumindo = false
	for n in v.lenha.pilhas.keys():
		if v.lenha.pilhas[n].tipo == "pedra":
			v.lenha.pilhas.erase(n)
			v.caixas.erase(n)
			n.free()
	conferir(v.armazens.total("pedra") == 0, "Ilha sem pedra")
	v.cidade.ruas.gratis = 10.0
	var o := puxar(v, da_praca(v, 0.0, 8.5), da_praca(v, 0.0, 28.0))
	var c = v.construcao
	conferir(not c.trecho_precisa_material(o, 0) and c.trecho_precisa_material(o, o.trechos - 1), "O de graça não pede pedra, o pago pede")
	for m in v.rotinas.moradores:
		if not m.idoso and not m.crianca:
			v.oficios.dar(m, "construtor")
	andar(v, 90.0)
	var feitos: Array = range(o.trechos).map(func(k): return o.feitos[k] >= c.TRABALHO_TRECHO)
	conferir(feitos == o.gratis, "Só os de graça ficaram prontos %s %s" % [feitos, o.gratis])
	v.lenha.criar(v.patio_da_vila(), 8, false, "pedra")
	andar(v, 90.0)
	conferir(o not in c.obras and v.armazens.total("pedra") == 8 - o.gratis.count(false), "Chegou pedra, o resto sai e só o pago gasta (%d)" % v.armazens.total("pedra"))
	fechar()

# --- Demolir -----------------------------------------------------------------------------------------

func demolir_rua(v, o: Dictionary, de := 0.0, ate := INF) -> int:
	return v.construcao.demolicao.demolir({obra = o, trecho = 0, pedacos = [{obra = o, de = de, ate = ate}]}).get("pedra", -1)

func pagar(v, o: Dictionary) -> void:
	for k in o.trechos:
		v.construcao.pagar_trecho(o, k)

# Cortada, emendada e inteira: a de graça nunca devolve pedra nem metro; a metade paga devolve só a parte dela.
func demolir() -> void:
	for guardar in [false, true]:
		var v = await plantada("livre")
		limpar_fontes(v)
		v.cidade.ruas.gratis = 40.0
		var de_graca := puxar(v, da_praca(v, 0.0, 8.5), da_praca(v, 0.0, 29.0))
		var lado: Vector2 = (da_praca(v, PI * 0.5, 9.0) - v.cidade.praca.centro).normalized()
		v.cidade.ruas.gratis = 9.0
		var meia := puxar(v, da_praca(v, 0.0, 22.0), da_praca(v, 0.0, 22.0) + lado * 20.0)
		pagar(v, de_graca)
		pagar(v, meia)
		conferir(de_graca.gratis == de_graca.cobra and meia.gratis.count(true) == 2 and meia.gratis.count(false) >= 2, "Uma de graça e uma metade paga, com a pedra entregue")
		var pagas: int = range(meia.trechos).filter(func(k): return meia.cobra[k] and not meia.gratis[k]).size()
		var onde := [de_graca.trilha[0], meia.trilha[-1]]
		if guardar:
			conferir(Arquivo.gravar(jogo.caminho, Arquivo.capturar(v)) and not Arquivo.ler(jogo.caminho).is_empty(), "Depois do save")
			var caminho: String = jogo.caminho
			var guardado := FileAccess.get_file_as_bytes(caminho)
			fechar()
			var f := FileAccess.open(caminho, FileAccess.WRITE)
			f.store_buffer(guardado)
			f.close()
			v = await nova(caminho)
			de_graca = estradas(v).filter(func(o): return o.trilha[0].distance_to(onde[0]) < 0.1)[0]
			meia = estradas(v).filter(func(o): return o.trilha[-1].distance_to(onde[1]) < 0.1)[0]
			conferir(de_graca.gratis.count(true) >= 4 and meia.gratis.count(true) == 2 and meia.pagos.all(func(p): return p), "  Os trechos de graça voltam marcados")
		var havia: int = v.armazens.total("pedra")
		v.cidade.ruas.gratis = 3.0
		conferir(demolir_rua(v, de_graca, 7.0, 11.0) == 0, "Cortada no meio, a de graça devolve zero")
		for o in estradas(v).filter(func(x): return x != meia):
			conferir(true in o.gratis and demolir_rua(v, o) == 0, "  E cada pedaço dela também")
		conferir(v.armazens.total("pedra") == havia, "  Nenhuma pedra no chão")
		# A metade de graça da outra, cortada fora: zero. O que sobra é pago e volta.
		conferir(demolir_rua(v, meia, 0.0, 6.0) == 0, "Tirar só a parte de graça da metade paga devolve zero")
		var volta := 0
		for o in estradas(v):
			volta += demolir_rua(v, o)
		conferir(volta == pagas and v.armazens.total("pedra") == havia + pagas, "E o resto devolve as %d pagas (%d)" % [pagas, volta])
		conferir(resta(v) == 3.0, "Demolir não devolve metro de graça")
		fechar()
	# As do começo, nos dois desenhos.
	for qual in ["circulo", "cruz"]:
		var v = await plantada(qual)
		var havia: int = v.armazens.total("pedra")
		var soma := demolir_rua(v, estradas(v)[0], 6.0, 12.0)
		for o in estradas(v):
			soma += demolir_rua(v, o)
		conferir(soma == 0 and v.armazens.total("pedra") == havia and v.construcao.vias.is_empty() and resta(v) == Ruas.DESENHOS[qual].gratis, "%s: demolir tudo não devolve pedra nem metro" % qual)
		fechar()

# --- Save --------------------------------------------------------------------------------------------

func save() -> void:
	for qual in Ruas.DESENHOS:
		var v = await plantada(qual)
		limpar_fontes(v)
		if qual != "circulo":
			puxar(v, da_praca(v, 0.8 + PI, 8.5), da_praca(v, 0.8 + PI, 22.0))
		var guarda: Dictionary = v.cidade.ruas.duplicate()
		var tracos := estradas(v).map(func(o): return [o.trilha, o.gratis, o.cobra, o.feitos])
		var caminho := "user://desenho-save-%d.save" % Time.get_ticks_usec()
		conferir(Arquivo.gravar(caminho, Arquivo.capturar(v)) and not Arquivo.ler(caminho).is_empty(), "%s: grava e lê" % qual)
		var d: Dictionary = Arquivo.ler(caminho)
		fechar()
		v = await nova(caminho)
		conferir(v.cidade.ruas == guarda and guarda.desenho == qual and not v.esperando, "  Volta o desenho e os %.1f m que restam" % guarda.gratis)
		conferir(estradas(v).map(func(o): return [o.trilha, o.gratis, o.cobra, o.feitos]) == tracos, "  E as mesmas ruas, trecho por trecho")
		if qual == "cruz":
			for estrago in [func(c): c.ruas.gratis = -4.0, func(c): c.ruas.gratis = NAN, func(c): c.ruas.desenho = "espiral", func(c): c.ruas = 3, func(c): c.obras.back().gratis = [true], func(c): c.obras.back().gratis = [1, 2, 3, 4]]:
				var ruim: Dictionary = d.duplicate(true)
				estrago.call(ruim.cidades[0])
				Arquivo.gravar(caminho + "x", ruim)
				conferir(Arquivo.ler(caminho + "x").is_empty(), "  Save estragado é recusado")
			DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho + "x"))
		fechar()

# --- A conta, trecho por trecho ------------------------------------------------------------------------

func conta() -> void:
	var v = await plantada("livre")
	var c = v.construcao
	c.cobra = [true, false, true, true, true]
	c.metros_novos = [4.5, 0.2, 5.0, 5.0, 3.0]
	for caso in [[0.0, [false, false, false, false, false], 0.0], [3.0, [true, false, false, false, false], 3.0],
			[5.0, [true, false, true, false, false], 5.0], [10.0, [true, false, true, true, false], 10.0], [100.0, [true, false, true, true, true], 18.0]]:
		v.cidade.ruas.gratis = caso[0]
		c.contar_de_graca()
		conferir(c.gratis == caso[1] and is_equal_approx(c.gasta_de_graca, caso[2]), "Com %.1f m: %s, gasta %.1f" % [caso[0], c.gratis, c.gasta_de_graca])
	c.cancelar()
	fechar()
