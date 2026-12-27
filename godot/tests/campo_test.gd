extends SceneTree

# Fase 3 · Rodada 3C: campo de trigo. Contas do painel (comida por safra, vagas, quantos alimenta),
# os três campos do mapa funcionando em estágios diferentes (dourado o mais perto do celeiro), o
# crescimento de 3 + 3 min de dia e de noite (parado em pausa), a chuva adiantando um estágio por
# milagre, a obra do campo por 2 madeiras (não bloqueia a passagem pronta, impede casa e estrada em
# cima), o martelo, o save e o save de antes da 3C.
const Arquivo = preload("res://arquivo.gd")
const Campos = preload("res://campos.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").mapa_de_partida = 4 # a vila que nasce pronta; começar do zero é da comeco_test
	testar.call_deferred()

func ilha(mapa := 2):
	var v = preload("res://avora.tscn").instantiate()
	v.mapa = mapa
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.cidade.estoque.madeira = 100
	v.cidade.estoque.pedra = 50
	# Primeiros passos: as plantas e a terra no relevo são montadas, um campo por passo.
	for i in 3:
		v.campos.atualizar(0.0)
	return v

# Obra de campo no primeiro lugar válido, em anéis em volta do armazém inicial.
func obra(v, tipo := "Campo", de := 14, ate := 70) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(de, ate, 3):
		for i in 24:
			var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.valido:
				c.confirmar()
				return c.obras.back()
	c.cancelar()
	return {}

func pronta(v, o: Dictionary) -> Node3D:
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	v.campos.atualizar(0.0)
	return o.modelo

# Três campos construídos, em [dourado, verde, broto] (no começo de cada estágio).
func perto_do_celeiro(v) -> Array:
	if v.has_meta("tres_campos"):
		return v.get_meta("tres_campos")
	var lista := []
	var de := 14
	for estagio in [Campos.DOURADO, Campos.VERDE, Campos.BROTO]:
		var o := obra(v, "Campo", de, 120)
		if o.is_empty():
			break
		var n := pronta(v, o)
		var campo = v.campos.de(n)
		v.campos.mudar(campo, estagio)
		campo.tempo = 0.0
		lista.append(campo)
		de += 25
	v.set_meta("tres_campos", lista)
	return lista

func testar() -> void:
	testar_contas()
	await testar_iniciais(2)
	await testar_iniciais(1)
	await testar_crescimento()
	await testar_chuva()
	await testar_obra_e_martelo()
	await testar_mira()
	await testar_colado()
	await testar_canto()
	await testar_colado_em_ladeira()
	await testar_save()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func testar_contas() -> void:
	# Campo do mapa: 9,6 × 9 m = 86,4 m². 0,40 por m² e uma vaga por 21 m² (25 dez), 2,7 s por m² no
	# preparo e na colheita, 0,25 por morador por minuto.
	var area := 86.4
	conferir(Campos.comida_da_safra(area) == 35, "Campo do mapa rende 35 por safra")
	conferir(Campos.vagas(area) == 4 and Campos.vagas(10) == 1 and Campos.vagas(400) == 5, "Uma vaga por 21 m², de 1 a 5")
	conferir(Campos.alimenta(area) == 10, "Com dois agricultores, alimenta ≈10 (%d)" % Campos.alimenta(area))
	var c := Campos.Campo.new()
	c.estagio = Campos.BROTO
	c.tempo = 60
	conferir(is_equal_approx(Campos.falta_para_colher(c), 300.0), "Broto com 1 min: faltam 5 min pra colher")
	c.estagio = Campos.DOURADO
	conferir(Campos.falta_para_colher(c) == 0.0, "Dourado: pronto")

# Jean (22 dez à noite): partida nova sem campos; o enfeite antigo do mapa saiu e o lugar fica livre.
func testar_iniciais(mapa: int) -> void:
	var v = await ilha(mapa)
	conferir(v.campos.lista.is_empty() and not v.has_node("Campo"), "Mapa %d: partida nova sem campos, sem o enfeite antigo" % mapa)
	var c = preload("res://construcao.gd")
	var lugar: Vector2 = c.CENTRO + Campos.DO_MAPA[2].rotated(-0.55)
	conferir(not v.campos.ocupa(lugar), "Mapa %d: o lugar dos campos antigos fica livre" % mapa)
	v.queue_free()
	await process_frame

func testar_crescimento() -> void:
	var v = await ilha()
	var campos = v.campos
	var broto = perto_do_celeiro(v)[2]
	var verde = perto_do_celeiro(v)[1]
	var dourado = perto_do_celeiro(v)[0]
	campos.atualizar(0.0)
	conferir(broto.tempo == 0.0, "Em pausa (passo zero) não cresce")
	# De noite também cresce.
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 10.0
	conferir(v.ciclo.noite(), "É noite")
	for i in 1790:
		v._physics_process(0.1)
	conferir(broto.estagio == Campos.BROTO and broto.tempo > 178.0, "179 s de noite: o broto ainda é broto")
	for i in 20:
		v._physics_process(0.1)
	conferir(broto.estagio == Campos.VERDE and broto.plantas.multimesh.mesh == Campos.malha(Campos.VERDE), "Depois de 3 min (de noite), o broto fica verde")
	conferir(verde.estagio == Campos.DOURADO and verde.plantas.multimesh.mesh == Campos.malha(Campos.DOURADO), "Depois de 3 min, o verde fica dourado")
	campos.atualizar(180.0)
	conferir(broto.estagio == Campos.DOURADO and dourado.estagio == Campos.DOURADO and dourado.tempo == 0.0, "Mais 3 min: tudo dourado, esperando a colheita")
	campos.atualizar(5000.0)
	conferir(dourado.estagio == Campos.DOURADO, "Dourado espera a colheita (3D) sem mudar")
	# Um passo grande pula os dois estágios sem perder tempo.
	campos.semear(broto)
	campos.atualizar(200.0)
	conferir(broto.estagio == Campos.VERDE and is_equal_approx(broto.tempo, 20.0), "Passo de 200 s: verde com 20 s (sobra passa pro estágio seguinte)")
	var texto: String = campos.texto(broto)
	conferir(tr("CAMPO_VERDE") in texto and tr("CAMPO_ALIMENTA") % 10 in texto and tr("CAMPO_TRABALHADORES") % [0, 4] in texto and tr("CAMPO_COLHE_EM") % 3 in texto, "Painel: estágio, colhe em ~3 min, trabalhadores 0/4 e alimenta ≈10 (%s)" % texto)
	conferir(tr("CAMPO_PRONTO") in campos.texto(dourado), "Painel do dourado: pronto pra colher")
	v.queue_free()
	await process_frame

func alturas(c) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	for t in c.poses:
		a.append(t.basis.y.y)
	return a

func testar_chuva() -> void:
	var v = await ilha()
	var campos = v.campos
	var ordem := perto_do_celeiro(v)
	var verde = ordem[1]
	var broto = ordem[2]
	broto.tempo = 50.0
	var em_cima := Vector3(broto.centro.x, 0, broto.centro.y)
	var molhados := []
	var antes: PackedFloat32Array = alturas(broto)
	conferir(campos.chover(em_cima, molhados) == 1, "Chuva em cima do broto adianta só ele")
	conferir(broto.estagio == Campos.VERDE and broto.tempo == 0.0, "Broto vira verde no começo do estágio")
	conferir(verde.estagio == Campos.VERDE and verde not in molhados, "O campo longe da chuva não muda")
	# O trigo sobe à vista: começa na altura do broto e chega à do verde em 1,6 s.
	conferir(broto.crescido == 0.0 and is_equal_approx(broto.altura_antes, 0.2 / 0.55), "O verde começa na altura do broto")
	campos.atualizar(0.8)
	var no_meio: float = broto.crescido
	campos.atualizar(0.9)
	conferir(is_equal_approx(no_meio, 0.5) and broto.crescido == 1.0 and antes.size() == broto.poses.size(), "E cresce em 1,6 s de simulação")
	conferir(campos.chover(em_cima, molhados) == 0 and broto.estagio == Campos.VERDE, "A mesma chuva não adianta duas vezes")
	conferir(campos.chover(em_cima, []) == 1 and broto.estagio == Campos.DOURADO, "Outra chuva na mesma safra adianta de novo")
	conferir(campos.chover(em_cima, []) == 0 and broto.estagio == Campos.DOURADO, "No dourado a chuva não faz nada")
	# Na beira: a 9 m da borda ainda pega, a 11 m não.
	var lado: Vector2 = verde.centro + Vector2(verde.meia.x + 11.0, 0).rotated(-verde.giro)
	conferir(campos.chover(Vector3(lado.x, 0, lado.y), []) == 0, "Chuva a 11 m da borda não pega")
	lado = verde.centro + Vector2(verde.meia.x + 9.0, 0).rotated(-verde.giro)
	conferir(campos.chover(Vector3(lado.x, 0, lado.y), []) == 1 and verde.estagio == Campos.DOURADO, "Chuva a 9 m da borda adianta (verde vira dourado)")
	# Pelo milagre de verdade: do começo ao fim, uma chuva adianta um estágio só; a segunda, outro.
	campos.semear(broto)
	for esperado in [Campos.VERDE, Campos.DOURADO]:
		v.milagres.chover(Vector3(broto.centro.x, broto.no.position.y, broto.centro.y))
		for i in 150:
			v._physics_process(0.1)
		conferir(v.milagres.chuvas.is_empty() and broto.estagio == esperado, "Milagre inteiro: um estágio (%d)" % esperado)
	v.queue_free()
	await process_frame

func testar_obra_e_martelo() -> void:
	var v = await ilha()
	var c = v.construcao
	conferir(c.preco_base("Campo") == Vector2i(2, 0) and "Campo" in c.catalogo.itens() and c.catalogo.aba_de("Campo") == "Vegetação", "Campo custa 2 madeiras e fica no menu, aba Vegetação")
	conferir(c.fichas.values().all(func(f): return f.aba in ["Vila", "Vegetação", "Fé"] and not f.descricao.is_empty()), "Toda ficha tem aba e descrição pro menu de construções (3C.1)")
	var o := obra(v)
	conferir(not o.is_empty(), "Obra do campo posta")
	if o.is_empty():
		v.queue_free()
		await process_frame
		return
	conferir(o.custo == {madeira=2, pedra=0} and o.total <= 30.0, "Obra curta por 2 madeiras")
	conferir(not o.canteiro.andaime.visible, "Sem andaime no começo")
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total * 0.5)
	conferir(not o.canteiro.andaime.visible, "Campo não tem andaime")
	var lote: Rect2 = o.lote
	conferir(lote not in v.fixos and v.campos.ocupa(lote.get_center()) and not v.rotinas.mapa.is_point_solid(Vector2i(roundi(lote.get_center().x), roundi(lote.get_center().y))), "Em obra o campo ocupa o chão sem entrar nos fixos nem bloquear a passagem")
	c.trabalhar(o, o.total * 0.5)
	v.campos.atualizar(0.0)
	var n: Node3D = o.modelo
	var campo = v.campos.de(n)
	conferir(o not in c.obras and c.prontos.get(n) == "Campo" and campo != null and campo.estagio == Campos.VERDE and campo.tempo == 0.0, "Obra pronta vira campo; o primeiro da partida nasce verde (3E)")
	conferir(lote not in v.fixos and not v.rotinas.mapa.is_point_solid(Vector2i(roundi(lote.get_center().x), roundi(lote.get_center().y))), "Pronto, o campo não bloqueia a passagem")
	conferir(absf(campo.area() - 86.49) < 0.1 and Campos.alimenta(campo.area()) == 10, "Do tamanho dos campos do mapa (%.1f m²)" % campo.area())
	conferir(not c.livre(campo.centro, 0, false) and not c.lugar_de_arvore(campo.centro), "Nada de casa, estrada ou árvore em cima do campo")
	# Casa em cima do campo: recusada.
	c.selecionar("Casa")
	c.atualizar(n.position)
	conferir(not c.valido, "Casa em cima do campo é recusada")
	c.cancelar()
	# Estrada atravessando o campo: o meio do campo não é lugar de estrada; ao lado dele, é.
	var ao_lado: Vector2 = campo.centro + Vector2(campo.meia.x + 3.0, 0).rotated(-campo.giro)
	conferir(not c.livre(campo.centro, 0.5, true) and v.campos.ocupa(campo.centro) and not v.campos.ocupa(ao_lado), "Estrada não passa por cima do campo")
	# Chuva e crescimento valem pro construído.
	v.campos.atualizar(180.0)
	conferir(campo.estagio == Campos.DOURADO, "O campo construído cresce")
	# Martelo: sai da lista e devolve metade das 2 madeiras.
	var alvo: Dictionary = c.demolicao.alvo_em(n.position)
	conferir(alvo.get("predio") == n, "O martelo pega o campo construído")
	var volta: Dictionary = c.demolicao.recuperavel(alvo)
	c.demolicao.demolir(alvo)
	conferir(v.campos.de(n) == null and n not in c.prontos and volta.madeira == 1 and v.campos.lista.is_empty(), "Demolir tira o campo e devolve 1 madeira")
	conferir(not v.campos.ocupa(campo.centro), "O lugar do campo fica livre")
	v.queue_free()
	await process_frame

# Revisão do GPTÉCO da 3C: o campo virava uma parede invisível de 4,6 m na mira. Estrada a 2,35 m da
# borda, câmera do lado do campo olhando pra estrada a 31°, 49° e 72°: martelo e cópia pegam a estrada;
# com o mouse no próprio campo (pronto ou em obra), pegam o campo.
func testar_mira() -> void:
	var v = await ilha()
	var c = v.construcao
	var o := obra(v)
	var n := pronta(v, o) if not o.is_empty() else null
	var campo = v.campos.de(n) if n else null
	conferir(campo != null, "Campo pronto pra mira")
	if campo == null:
		v.queue_free()
		await process_frame
		return
	# Estrada paralela a um lado do campo, a 2,35 m da borda (eixo a 2,35 + meia largura), 10 m de comprido.
	var lado := Vector2(1, 0).rotated(-campo.giro)
	var ao_longo := Vector2(0, 1).rotated(-campo.giro)
	var eixo: Vector2 = campo.centro + lado * (campo.meia.x + 2.35 + c.MEIA_LARGURA)
	var a: Vector2 = eixo - ao_longo * 5.0
	var b: Vector2 = eixo + ao_longo * 5.0
	c.restaurar({tipo="Estrada", transform=Transform3D(), lote=Rect2(), feito=3.0, feitos=[1.5, 1.5], pagos=[true, true], pontos=PackedVector2Array([a, b])})
	var rua: Dictionary = c.historico.back()
	var mira = v.solo_em(Vector3(eixo.x, 0, eixo.y))
	var de_frente: Vector2 = (campo.centro - eixo).normalized()
	for graus in [31.0, 49.0, 72.0]:
		v.alvo = mira
		v.giro = atan2(de_frente.x, de_frente.y)
		v.inclinacao = deg_to_rad(graus)
		v.distancia = 30.0
		v.atualizar_camera()
		var alvo: Dictionary = c.demolicao.alvo_em(mira)
		conferir(alvo.get("obra") == rua and alvo.has("trecho"), "Câmera a %d° por cima do campo: o martelo pega a estrada" % graus)
		conferir(c.predio_no_raio(mira) == null, "Câmera a %d°: nenhum prédio na mira (o campo não é parede)" % graus)
		c.copiar(mira)
		conferir(c.tipo == "Estrada", "Câmera a %d°: a cópia pega a estrada" % graus)
		c.cancelar()
	# Mouse no próprio campo: martelo e cópia pegam o campo.
	var dentro = v.solo_em(Vector3(campo.centro.x, 0, campo.centro.y) + Vector3(lado.x, 0, lado.y) * (campo.meia.x - 0.5))
	conferir(c.demolicao.alvo_em(dentro).get("predio") == n, "Mouse dentro do campo: o martelo pega o campo")
	c.copiar(dentro)
	conferir(c.tipo == "Campo", "Mouse dentro do campo: a cópia pega o campo")
	c.cancelar()
	# Em obra: a mira também vai pelo chão.
	var outra := obra(v, "Campo", 30, 80)
	if not outra.is_empty():
		var m: Node3D = outra.modelo
		var perto: Vector2 = Vector2(m.position.x, m.position.z) + Vector2(1, 0).rotated(-m.rotation.y) * (c.fichas["Campo"].raio + 2.0)
		var chao_fora = v.solo_em(Vector3(perto.x, 0, perto.y))
		v.alvo = chao_fora
		v.giro = atan2((Vector2(m.position.x, m.position.z) - perto).normalized().x, (Vector2(m.position.x, m.position.z) - perto).normalized().y)
		v.inclinacao = deg_to_rad(31.0)
		v.atualizar_camera()
		conferir(c.demolicao.alvo_em(chao_fora).get("obra") != outra, "Obra de campo: 2 m fora da borda o martelo não pega a obra")
		conferir(c.demolicao.alvo_em(m.position).get("obra") == outra, "Obra de campo: no meio do lote o martelo pega a obra")
	else:
		conferir(false, "Segunda obra de campo posta")
	v.queue_free()
	await process_frame

# Jean (22 dez): dá pra fazer campo colado em campo, mesmo com o vizinho ainda em obra. O molde gruda
# na borda do vizinho, alinhado; casa continua sem entrar em campo.
func testar_colado() -> void:
	var v = await ilha()
	var c = v.construcao
	var o := obra(v)
	conferir(not o.is_empty(), "Primeiro campo em obra")
	if o.is_empty():
		v.queue_free()
		await process_frame
		return
	var vizinho: Node3D = o.modelo
	var meia: float = c.fichas["Campo"].raio
	var lado := Vector2(1, 0).rotated(-vizinho.rotation.y)
	var ao_longo := Vector2(0, 1).rotated(-vizinho.rotation.y)
	var base := Vector2(vizinho.position.x, vizinho.position.z)
	var colado := {}
	# Tenta os quatro lados: mouse 0,6 m longe da borda e 0,8 m fora da fileira.
	c.selecionar("Campo")
	for direcao in [lado, -lado, ao_longo, -ao_longo]:
		var outra: Vector2 = ao_longo if direcao.abs().is_equal_approx(lado.abs()) else lado
		var mouse: Vector2 = base + direcao * (2 * meia + 0.6) + outra * 0.8
		var solo = v.solo_em(Vector3(mouse.x, 0, mouse.y))
		if solo == null:
			continue
		c.atualizar(solo)
		if c.valido:
			colado = {direcao = direcao, centro = Vector2(c.molde.position.x, c.molde.position.z), giro = c.molde.rotation.y}
			break
	conferir(not colado.is_empty(), "Campo colado no vizinho em obra fica verde")
	if not colado.is_empty():
		# Encostado na borda de um campo (o vizinho em obra ou um do mapa, o mais perto), com o giro dele.
		var encostado := false
		for f in v.campos.todos():
			var q: Vector2 = f.local(colado.centro).abs()
			for e in 2:
				if absf(q[e] - (f.meia[e] + meia)) < 0.01 and q[1 - e] < f.meia[1 - e] + meia:
					encostado = true
		conferir(encostado, "O molde gruda encostado na borda do campo do lado")
		c.confirmar()
		var segunda: Dictionary = c.obras.back()
		conferir(segunda != o and segunda.tipo == "Campo", "Segunda obra posta colada na primeira")
		# Os dois em obra, depois os dois prontos.
		pronta(v, o)
		pronta(v, segunda)
		conferir(v.campos.lista.size() == 2 and v.campos.em_obra.is_empty(), "Os dois ficam prontos, colados")
		# Com o vizinho pronto também encosta: um terceiro do outro lado.
		c.selecionar("Campo")
		var oposto: Vector2 = base - colado.direcao * (2 * meia + 0.4)
		var solo = v.solo_em(Vector3(oposto.x, 0, oposto.y))
		if solo != null:
			c.atualizar(solo)
			conferir(c.valido or c.motivo_predio == tr("MOTIVO_INCLINADO") or c.molde.position.distance_to(Vector3(oposto.x, c.molde.position.y, oposto.y)) > 0.0, "Colado num campo pronto também vale (ou o chão dali é ladeira)")
		c.cancelar()
	# Molde de campo por cima de outro (metade dentro): vermelho.
	c.selecionar("Campo")
	var meio = v.solo_em(Vector3(base.x, 0, base.y) + Vector3(lado.x, 0, lado.y) * meia)
	c.atualizar(meio)
	conferir(not c.valido, "Campo por cima de outro campo é recusado")
	c.cancelar()
	# Casa colada encostando no campo pronto: não entra nem 20 cm.
	c.selecionar("Casa")
	var hm: float = c.fichas["Casa"].raio_mundo()
	var casa_dentro: Vector2 = base - colado.get("direcao", lado) * (meia + hm - 0.2)
	var solo_casa = v.solo_em(Vector3(casa_dentro.x, 0, casa_dentro.y))
	c.giro_manual = true
	c.angulo = vizinho.rotation.y
	c.atualizar(solo_casa)
	conferir(not c.valido and v.campos.invade(Vector2(c.molde.position.x, c.molde.position.z), c.molde.rotation.y, Vector2.ONE * hm), "Casa 20 cm dentro do campo é recusada")
	c.cancelar()
	# Encaixe isolado, com um vizinho só (giro 0,3): perto da fileira alinha, longe da fileira só encosta,
	# longe demais não gruda.
	var so_um = preload("res://campos.gd").new(v)
	var f = preload("res://campos.gd").Campo.new()
	f.centro = Vector2(10, 20)
	f.giro = 0.3
	f.meia = Vector2.ONE * meia
	so_um.lista.append(f)
	var em := func(x: float, z: float) -> Vector2: return f.centro + Vector2(x, z).rotated(-f.giro)
	var e1 = so_um.encaixar(em.call(2 * meia + 0.6, 0.8), Vector2.ONE * meia)
	conferir(e1 != null and e1[0].distance_to(em.call(2 * meia, 0)) < 0.001 and is_equal_approx(e1[1], 0.3), "Encaixe: 0,6 m da borda e 0,8 m fora da fileira → colado e alinhado")
	var e2 = so_um.encaixar(em.call(-0.4, 2 * meia + 1.0), Vector2.ONE * meia)
	conferir(e2 != null and e2[0].distance_to(em.call(0, 2 * meia)) < 0.001, "Encaixe do outro lado do campo também alinha")
	var e3 = so_um.encaixar(em.call(2 * meia + 0.5, 4.0), Vector2.ONE * meia)
	conferir(e3 != null and e3[0].distance_to(em.call(2 * meia, 4.0)) < 0.001, "4 m fora da fileira: encosta e escorrega junto da borda")
	conferir(so_um.encaixar(em.call(2 * meia + 2.0, 0), Vector2.ONE * meia) == null, "2 m da borda: não gruda")
	# Retângulos girados: encostar não é sobrepor; 10 cm dentro é.
	var C = preload("res://campos.gd")
	conferir(not C.sobrepoe(Vector2.ZERO, 0.3, Vector2(2, 2), Vector2(4, 0).rotated(-0.3), 0.3, Vector2(2, 2), 0.05) and C.sobrepoe(Vector2.ZERO, 0.3, Vector2(2, 2), Vector2(3.9, 0).rotated(-0.3), 0.3, Vector2(2, 2), 0.05), "Encostar não sobrepõe; 10 cm dentro sobrepõe")
	v.queue_free()
	await process_frame

# Jean, 23 dez (print e save): o canto livre entre dois campos ficava vermelho com "Local inválido". A
# caixa alinhada ao mundo do campo girado pegava quem trabalha no campo ao lado (e o prédio vizinho).
func testar_canto() -> void:
	var v = await ilha()
	v.cidade.estoque.madeira = 300
	var c = v.construcao
	var hm: float = c.fichas["Campo"].raio_mundo()
	var gente: Array = v.rotinas.moradores.map(func(m): return m.corpo)
	var pedras: Array = v.caixas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb"))
	var pedra: Node3D = pedras[0]
	# Nada mais por perto além do que o caso põe.
	for n: Node3D in v.caixas.keys():
		if n not in gente and n != pedra and Vector2(n.position.x, n.position.z).distance_to(Vector2(34, 37)) < 25:
			v.remover_arvore(n)
	var recusas := []
	var sem_motivo := []
	for giro in [0.0, 0.3, 0.55, PI / 4, 1.0, deg_to_rad(-148.487)]:
		var meio := Vector2(34, 37)
		var em := func(x: float, z: float) -> Vector2: return meio + Vector2(x, z).rotated(-giro)
		var longe = v.solo_em(Vector3(0, 0, 20))
		for n: Node3D in gente + [pedra]:
			n.position = longe
		# O L: dois campos prontos encostados na quina, e o canto livre em (hm, -hm).
		var l := []
		for q in [em.call(-hm, -hm), em.call(-hm, hm)]:
			c.cancelar()
			c.selecionar("Campo")
			c.giro_manual = true
			c.angulo = giro
			c.atualizar(v.solo_em(Vector3(q.x, 0, q.y)))
			if not c.local_livre:
				recusas.append([giro, "L", c.aviso.text])
				continue
			c.confirmar()
			l.append(pronta(v, c.obras.back()))
		if l.size() < 2:
			break
		var canto: Vector2 = em.call(hm, -hm)
		var olhar := func(caso: String, quer: bool, texto := "") -> void:
			c.cancelar()
			c.selecionar("Campo")
			var mouse: Vector2 = em.call(hm + 0.4, -hm + 0.3)
			c.atualizar(v.solo_em(Vector3(mouse.x, 0, mouse.y)))
			if c.local_livre != quer or Vector2(c.molde.position.x, c.molde.position.z).distance_to(canto) > 0.01 or (texto != "" and c.motivo_predio != tr(texto)):
				recusas.append([giro, caso, c.aviso.text])
			if not c.local_livre and c.motivo_predio == "":
				sem_motivo.append([giro, caso])
		olhar.call("canto vazio", true)
		# Gente trabalhando em volta, na beira dos dois vizinhos e em cima do lugar: nada disso atrapalha.
		for k in gente.size():
			var q: Vector2 = em.call(hm, -hm) + Vector2.from_angle(TAU * k / gente.size()) * (hm * 0.5 if k % 4 == 0 else hm * 1.3)
			gente[k].position = v.solo_em(Vector3(q.x, 0, q.y))
		olhar.call("gente em volta e em cima", true)
		# Pedra na quina da caixa reta, fora do campo de verdade: passa. Em cima do lugar: recusa e diz por quê.
		var fora: Vector2 = Vector2(hm, hm) * (absf(cos(giro)) + absf(sin(giro))) * 0.98
		if maxf(absf(fora.rotated(giro).x), absf(fora.rotated(giro).y)) > hm + 0.9:
			pedra.position = v.solo_em(Vector3(canto.x + fora.x, 0, canto.y + fora.y))
			olhar.call("pedra fora do campo", true)
		pedra.position = v.solo_em(Vector3(canto.x, 0, canto.y))
		olhar.call("pedra em cima", false, "MOTIVO_PEDRA_NO_LUGAR")
		pedra.position = longe
		# Casa em obra do outro lado, com o mesmo giro: a 0,7 m passa, 0,3 m pra dentro recusa.
		var raio_casa: float = c.fichas["Casa"].raio_mundo()
		for n: Node3D in gente:
			n.position = longe
		for vao in [0.7, -0.3]:
			c.cancelar()
			c.selecionar("Casa")
			c.giro_manual = true
			c.angulo = giro
			var q: Vector2 = em.call(2 * hm + raio_casa + vao, -hm)
			c.atualizar(v.solo_em(Vector3(q.x, 0, q.y)))
			if not c.local_livre:
				recusas.append([giro, "casa ao lado", c.aviso.text])
				continue
			c.confirmar()
			var casa: Dictionary = c.obras.back()
			olhar.call("casa a %.1f m" % vao, vao > 0, "" if vao > 0 else "MOTIVO_PREDIO")
			c.cancelar()
			c.demolicao.tirar_dos_fixos(casa.lote)
			v.rotinas.liberar_lote(casa.lote)
			c.obras.erase(casa)
			c.historico.erase(casa)
			casa.placa.queue_free()
			casa.canteiro.queue_free()
			casa.modelo.queue_free()
		# Por cima de um dos dois: recusa e diz por quê.
		c.cancelar()
		for n: Node3D in l:
			v.campos.remover(n)
			c.prontos.erase(n)
			n.queue_free()
		for o in c.historico.duplicate():
			if o.modelo in l:
				c.historico.erase(o)
	print("fora do esperado: ", recusas)
	conferir(recusas.is_empty(), "Canto entre dois campos: livre em todo giro, com gente em volta; pedra e casa em cima recusam com o motivo")
	conferir(sem_motivo.is_empty(), "Toda recusa diz o motivo")
	# Varre a ilha: nenhuma recusa de prédio cai no aviso genérico.
	var genericas := 0
	var motivos := {}
	for nome in ["Campo", "Casa"]:
		c.cancelar()
		c.selecionar(nome)
		for x in range(-130, 131, 13):
			for z in range(-130, 131, 13):
				var p = v.solo_em(Vector3(x, 0, z))
				if p == null:
					continue
				c.atualizar(p)
				if not c.local_livre:
					motivos[c.motivo_predio] = motivos.get(c.motivo_predio, 0) + 1
					genericas += int(c.motivo_predio == "" or tr("LOCAL_INVALIDO") in c.aviso.text)
	c.cancelar()
	print(motivos)
	conferir(genericas == 0 and motivos.size() >= 3, "Nenhuma recusa na ilha fica só em Local inválido")
	v.queue_free()
	await process_frame

# Jean (22 dez à noite): dois campos colados numa ladeira deixavam uma faixa de grama em rampa por cima
# da terra de um deles. O colado fica na altura do vizinho: nenhum chão acima da terra nos dois.
func chao_acima_da_terra(v, campo) -> float:
	var pior := 0.0
	for x in range(-8, 9):
		for z in range(-8, 9):
			var q: Vector2 = campo.centro + (Vector2(x, z) * 0.55).rotated(-campo.giro)
			var s2 = v.solo_em(Vector3(q.x, 0, q.y))
			if s2 != null:
				pior = maxf(pior, s2.y - (campo.no.position.y + 0.05))
	return pior

func testar_colado_em_ladeira() -> void:
	var v = await ilha()
	v.cidade.estoque.madeira = 300
	var c = v.construcao
	var pares := 0
	var pior := 0.0
	var mesma_altura := true
	for x in range(-120, 120, 10):
		for z in range(-120, 120, 10):
			if pares >= 3:
				break
			var p = v.solo_em(Vector3(x, 0, z))
			if p == null or p.y < 3:
				continue
			var p2 = v.solo_em(Vector3(x + 9, 0, z))
			var p3 = v.solo_em(Vector3(x, 0, z + 9))
			if p2 == null or p3 == null or maxf(absf(p2.y - p.y), absf(p3.y - p.y)) < 0.7:
				continue
			c.selecionar("Campo")
			c.atualizar(p)
			if not c.valido:
				c.cancelar()
				continue
			c.confirmar()
			var n := pronta(v, c.obras.back())
			var base := Vector2(n.position.x, n.position.z)
			for d in [Vector2(1, 0).rotated(-n.rotation.y), Vector2(-1, 0).rotated(-n.rotation.y)]:
				var m: Vector2 = base + d * (2 * c.fichas["Campo"].raio + 0.5)
				var s2 = v.solo_em(Vector3(m.x, 0, m.y))
				if s2 == null:
					continue
				c.selecionar("Campo")
				c.atualizar(s2)
				if c.valido:
					c.confirmar()
					var outro := pronta(v, c.obras.back())
					mesma_altura = mesma_altura and absf(outro.position.y - n.position.y) < 0.001
					pior = maxf(pior, maxf(chao_acima_da_terra(v, v.campos.de(n)), chao_acima_da_terra(v, v.campos.de(outro))))
					pares += 1
					break
				c.cancelar()
	conferir(pares >= 2 and mesma_altura and pior < 0.03, "Campos colados em ladeira: mesma altura e nenhum chão por cima da terra (%d pares, pior %.2f m)" % [pares, pior])
	v.queue_free()
	await process_frame

func testar_save() -> void:
	var v = await ilha()
	var ordem := perto_do_celeiro(v)
	conferir(ordem.size() == 3, "Três campos construídos pro save")
	v.campos.atualizar(100.0)
	# Salvar no meio da chuva: ao voltar, ela não adianta de novo o campo que já adiantou.
	v.milagres.chover(Vector3(ordem[2].centro.x, ordem[2].no.position.y, ordem[2].centro.y))
	while v.milagres.chuvas[0].campos.is_empty():
		v.milagres.atualizar(0.1)
	var esperado := []
	for c in v.campos.lista:
		esperado.append(Campos.dados(c))
	var caminho := "user://teste-campo-%d.save" % Time.get_ticks_usec()
	var capturado := Arquivo.capturar(v)
	conferir(not Arquivo.cidade_do_jogador(capturado).has("campos_iniciais"), "Save novo não tem mais campos do mapa à parte")
	conferir(Arquivo.gravar(caminho, capturado), "Gravação")
	var lido := Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	conferir(not lido.is_empty(), "Save com campos abre")
	var w = await ilha()
	Arquivo.restaurar(w, lido)
	for i in 3:
		w.campos.atualizar(0.0)
	var voltou := []
	for c in w.campos.lista:
		voltou.append(Campos.dados(c))
	conferir(w.campos.lista.size() == 3 and w.construcao.prontos.values().count("Campo") == 3, "Volta com os 3 campos, sem duplicar")
	var chuva: Dictionary = w.milagres.chuvas[0]
	var molhado = chuva.campos[0] if chuva.campos.size() == 1 else null
	var estagio: int = molhado.estagio if molhado else -1
	while not w.milagres.chuvas.is_empty():
		w.milagres.atualizar(0.1)
	conferir(estagio == Campos.VERDE and molhado.estagio == estagio, "A chuva que voltou do save não adianta o mesmo campo outra vez")
	# Save de antes da 4B.1 no meio da chuva: o campo com a marca antiga também não avança outra vez.
	var velho := capturado.duplicate(true)
	for ch in velho.chuvas:
		ch.erase("campos")
		ch.erase("util")
	for o in Arquivo.cidade_do_jogador(velho).obras:
		if o.has("campo"):
			o.campo.chuva = o.campo.estagio == Campos.VERDE and o.campo.tempo == 0.0
	var antiga = await ilha()
	Arquivo.restaurar(antiga, velho)
	var antes_da_chuva: Array = antiga.campos.lista.map(func(c): return c.estagio)
	while not antiga.milagres.chuvas.is_empty():
		antiga.milagres.atualizar(0.1)
	conferir(antiga.campos.lista.map(func(c): return c.estagio) == antes_da_chuva and antiga.deus.alinhamento == v.deus.alinhamento, "Nem a do save antigo")
	antiga.queue_free()
	conferir(str(voltou) == str(esperado), "Estágio, tempo e chuva de cada campo voltam iguais (%s)" % str(voltou))
	conferir(w.campos.lista.all(func(c): return c.plantas and c.plantas.multimesh.mesh == Campos.malha(c.estagio)), "Plantas com a malha certa depois de carregar")
	var novo: Node3D = w.construcao.prontos.keys().filter(func(k): return w.construcao.prontos[k] == "Campo")[0]
	var lote_novo: Rect2 = w.construcao.historico.filter(func(h): return h.modelo == novo)[0].lote
	conferir(not w.fixos.has(lote_novo) and not w.rotinas.mapa.is_point_solid(Vector2i(roundi(lote_novo.get_center().x), roundi(lote_novo.get_center().y))), "Campo carregado não volta a bloquear a passagem")
	# Save da 3C com os três campos do mapa à parte: viram campos normais, no lugar e no estágio deles,
	# que o martelo tira e a mão copia.
	var da_3c := Arquivo.capturar(await ilha())
	var estados := [{estagio = Campos.DOURADO, tempo = 0.0, chuva = false}, {estagio = Campos.VERDE, tempo = 30.0, chuva = true}, {estagio = Campos.BROTO, tempo = 10.0, chuva = false}]
	Arquivo.cidade_do_jogador(da_3c).campos_iniciais = estados
	var caminho_3c := "user://teste-campo-3c-%d.save" % Time.get_ticks_usec()
	Arquivo.gravar(caminho_3c, da_3c)
	var lido_3c := Arquivo.ler(caminho_3c)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_3c))
	conferir(not lido_3c.is_empty(), "Save da 3C com os campos do mapa abre")
	var x = await ilha()
	Arquivo.restaurar(x, lido_3c)
	for i in 3:
		x.campos.atualizar(0.0)
	var cs = preload("res://construcao.gd")
	var convertidos := []
	for k in 3:
		var lugar: Vector2 = cs.CENTRO + Campos.DO_MAPA[k].rotated(-0.55)
		var achado = null
		for campo in x.campos.lista:
			if campo.centro.distance_to(lugar) < 0.01:
				achado = campo
		convertidos.append(achado)
	conferir(convertidos.all(func(f): return f != null) and x.construcao.prontos.values().count("Campo") == 3, "Os três campos do mapa voltam como campos normais, no mesmo lugar")
	if convertidos.all(func(f): return f != null):
		conferir(range(3).all(func(i): return convertidos[i].estagio == estados[i].estagio and convertidos[i].tempo == estados[i].tempo), "Com o estágio e o tempo do save")
		var alvo: Dictionary = x.construcao.demolicao.alvo_em(convertidos[0].no.position)
		conferir(alvo.get("predio") == convertidos[0].no, "O martelo pega o campo convertido")
		x.construcao.copiar(convertidos[1].no.position)
		conferir(x.construcao.tipo == "Campo", "A mão copia o campo convertido")
		x.construcao.cancelar()
		# O chão embaixo foi aplainado: a terra do campo fica rente ao chão.
		var f = convertidos[2]
		var rente := true
		for canto in [Vector2(-3, -3), Vector2(3, 3), Vector2(3, -3), Vector2(-3, 3)]:
			var q: Vector2 = f.centro + canto.rotated(-f.giro)
			var s2 = x.solo_em(Vector3(q.x, 0, q.y))
			rente = rente and s2 != null and absf(s2.y - f.no.position.y) < 0.05
		conferir(rente, "Chão aplainado embaixo do campo convertido")
		# Salvando de novo, já não tem campos à parte e não duplica.
		var de_novo := Arquivo.capturar(x)
		var y = await ilha()
		Arquivo.restaurar(y, de_novo)
		conferir(not Arquivo.cidade_do_jogador(de_novo).has("campos_iniciais") and y.campos.lista.size() == 3, "Salvando de novo, ficam 3 campos normais")
		y.queue_free()
	# Saves estragados não abrem.
	var ruim := da_3c.duplicate(true)
	Arquivo.cidade_do_jogador(ruim).campos_iniciais[0].estagio = 7
	var caminho_ruim := "user://teste-campo-ruim-%d.save" % Time.get_ticks_usec()
	Arquivo.gravar(caminho_ruim, ruim)
	conferir(Arquivo.ler(caminho_ruim).is_empty(), "Estágio inválido no save não abre")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_ruim))
	for k in [v, w, x]:
		k.queue_free()
	await process_frame
