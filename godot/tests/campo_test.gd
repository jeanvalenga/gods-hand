extends SceneTree

# Fase 3 · Rodada 3C: campo de trigo. Contas do painel (comida por safra, vagas, quantos alimenta),
# os três campos do mapa funcionando em estágios diferentes (dourado o mais perto do celeiro), o
# crescimento de 3 + 3 min de dia e de noite (parado em pausa), a chuva adiantando um estágio por
# safra, a obra do campo por 2 madeiras (não bloqueia a passagem pronta, impede casa e estrada em
# cima), o martelo, o save e o save de antes da 3C.
const Arquivo = preload("res://arquivo.gd")
const Campos = preload("res://campos.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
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

func perto_do_celeiro(v) -> Array:
	var c: Node3D = v.celeiros.inicial
	var alvo := Vector2(c.position.x, c.position.z)
	var ordem: Array = v.campos.iniciais.duplicate()
	ordem.sort_custom(func(a, b): return a.distancia(alvo) < b.distancia(alvo))
	return ordem

func testar() -> void:
	testar_contas()
	await testar_iniciais(2)
	await testar_iniciais(1)
	await testar_crescimento()
	await testar_chuva()
	await testar_obra_e_martelo()
	await testar_mira()
	await testar_save()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func testar_contas() -> void:
	# Campo do mapa: 9,6 × 9 m = 86,4 m². Ideia 18: 0,30 por m², uma vaga por 30 m², 2,7 s por m² no
	# preparo e na colheita, 0,25 por morador por minuto.
	var area := 86.4
	conferir(Campos.comida_da_safra(area) == 26, "Campo do mapa rende 26 por safra (planejamento: ~26)")
	conferir(Campos.vagas(area) == 2 and Campos.vagas(10) == 1 and Campos.vagas(400) == 5, "Uma vaga por 30 m², de 1 a 5")
	conferir(Campos.alimenta(area) == 10, "Com a equipe completa, alimenta ≈10 (%d)" % Campos.alimenta(area))
	var c := Campos.Campo.new()
	c.estagio = Campos.BROTO
	c.tempo = 60
	conferir(is_equal_approx(Campos.falta_para_colher(c), 300.0), "Broto com 1 min: faltam 5 min pra colher")
	c.estagio = Campos.DOURADO
	conferir(Campos.falta_para_colher(c) == 0.0, "Dourado: pronto")

func testar_iniciais(mapa: int) -> void:
	var v = await ilha(mapa)
	var antigo: Node3D = v.get_node("Campo")
	conferir(v.campos.lista.size() == 3 and v.campos.iniciais.size() == 3 and not antigo.visible, "Mapa %d: três campos do mapa de verdade, sem o enfeite antigo" % mapa)
	var ordem := perto_do_celeiro(v)
	conferir(ordem[0].estagio == Campos.DOURADO and ordem[1].estagio == Campos.VERDE and ordem[2].estagio == Campos.BROTO, "Mapa %d: dourado o mais perto do celeiro, verde o do meio, broto o mais longe" % mapa)
	conferir(ordem[1].tempo == 0.0 and ordem[2].tempo == 0.0, "Mapa %d: verde e broto no começo do estágio" % mapa)
	var malhas_certas: bool = v.campos.lista.all(func(c): return c.plantas != null and c.plantas.multimesh.mesh == Campos.malha(c.estagio) and c.plantas.multimesh.instance_count > 300)
	conferir(malhas_certas, "Mapa %d: plantas em lote, com a malha do estágio" % mapa)
	# O mesmo retângulo dos campos de antes da 3C (construcao.livre): nada de casa, estrada ou árvore em cima.
	var c = preload("res://construcao.gd")
	var dentro: Vector2 = c.CENTRO + (Campos.DO_MAPA[2] + Vector2(4.6, 4.3)).rotated(-0.55)
	var fora: Vector2 = c.CENTRO + (Campos.DO_MAPA[2] + Vector2(5.0, 0)).rotated(-0.55)
	conferir(not v.construcao.livre(dentro, 0, false) and v.construcao.livre(fora, 0, false) and not v.construcao.lugar_de_arvore(dentro), "Mapa %d: o campo ocupa o mesmo retângulo de antes" % mapa)
	# Passagem: o campo não bloqueia a grade dos aldeões.
	var meio: Vector2 = ordem[0].centro
	conferir(not v.rotinas.mapa.is_point_solid(Vector2i(roundi(meio.x), roundi(meio.y))), "Mapa %d: aldeões passam pelo campo" % mapa)
	conferir(v.construcao.demolicao.alvo_em(Vector3(meio.x, ordem[0].no.position.y, meio.y)).get("recusa") == "NAO_DEMOLIVEL", "Mapa %d: o martelo não tira os campos do mapa" % mapa)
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
	conferir(tr("CAMPO_VERDE") in texto and tr("CAMPO_ALIMENTA") % 10 in texto and tr("CAMPO_TRABALHADORES") % [0, 2] in texto and tr("CAMPO_COLHE_EM") % 3 in texto, "Painel: estágio, colhe em ~3 min, trabalhadores 0/2 e alimenta ≈10 (%s)" % texto)
	conferir(tr("CAMPO_PRONTO") in campos.texto(dourado), "Painel do dourado: pronto pra colher")
	v.queue_free()
	await process_frame

func testar_chuva() -> void:
	var v = await ilha()
	var campos = v.campos
	var ordem := perto_do_celeiro(v)
	var verde = ordem[1]
	var broto = ordem[2]
	broto.tempo = 50.0
	conferir(campos.chover(Vector3(broto.centro.x, 0, broto.centro.y)) == 1, "Chuva em cima do broto adianta só ele")
	conferir(broto.estagio == Campos.VERDE and broto.tempo == 0.0 and broto.chuva, "Broto vira verde no começo do estágio")
	conferir(verde.estagio == Campos.VERDE and not verde.chuva, "O campo longe da chuva não muda")
	conferir(campos.chover(Vector3(broto.centro.x, 0, broto.centro.y)) == 0 and broto.estagio == Campos.VERDE, "Segunda chuva na mesma safra não adianta de novo")
	conferir(tr("CAMPO_CHUVA_USADA") in campos.texto(broto), "Painel avisa que a chuva desta safra já foi")
	# Na beira: a 9 m da borda ainda pega, a 11 m não.
	var lado: Vector2 = verde.centro + Vector2(verde.meia.x + 11.0, 0).rotated(-verde.giro)
	conferir(campos.chover(Vector3(lado.x, 0, lado.y)) == 0, "Chuva a 11 m da borda não pega")
	lado = verde.centro + Vector2(verde.meia.x + 9.0, 0).rotated(-verde.giro)
	conferir(campos.chover(Vector3(lado.x, 0, lado.y)) == 1 and verde.estagio == Campos.DOURADO, "Chuva a 9 m da borda adianta (verde vira dourado)")
	# Nova safra: a chuva vale de novo.
	campos.semear(broto)
	conferir(not broto.chuva and broto.estagio == Campos.BROTO, "Nova safra zera a chuva")
	# Pelo milagre de verdade: as gotas começam e o campo muda.
	v.milagres.chover(Vector3(broto.centro.x, broto.no.position.y, broto.centro.y))
	for i in 40:
		v._physics_process(0.1)
	conferir(broto.estagio == Campos.VERDE and broto.chuva, "Milagre da chuva adianta o campo embaixo")
	v.queue_free()
	await process_frame

func testar_obra_e_martelo() -> void:
	var v = await ilha()
	var c = v.construcao
	conferir(c.preco_base("Campo") == Vector2i(2, 0) and c.botao_de("Campo") != null and c.fichas["Campo"].aba == "Vegetação", "Campo custa 2 madeiras, tem botão e fica na aba Vegetação")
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
	conferir(lote in v.fixos, "Em obra o lote é ocupado")
	c.trabalhar(o, o.total * 0.5)
	v.campos.atualizar(0.0)
	var n: Node3D = o.modelo
	var campo = v.campos.de(n)
	conferir(o not in c.obras and c.prontos.get(n) == "Campo" and campo != null and campo.estagio == Campos.BROTO, "Obra pronta vira campo no começo do broto")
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
	conferir(campo.estagio == Campos.VERDE, "O campo construído cresce")
	# Martelo: sai da lista e devolve metade das 2 madeiras.
	var alvo: Dictionary = c.demolicao.alvo_em(n.position)
	conferir(alvo.get("predio") == n, "O martelo pega o campo construído")
	var volta: Dictionary = c.demolicao.recuperavel(alvo)
	c.demolicao.demolir(alvo)
	conferir(v.campos.de(n) == null and n not in c.prontos and volta.madeira == 1 and v.campos.lista.size() == 3, "Demolir tira o campo e devolve 1 madeira")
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

func testar_save() -> void:
	var v = await ilha()
	var o := obra(v)
	var n := pronta(v, o) if not o.is_empty() else null
	conferir(n != null, "Campo construído pro save")
	var ordem := perto_do_celeiro(v)
	v.campos.atualizar(100.0)
	v.campos.chover(Vector3(ordem[2].centro.x, 0, ordem[2].centro.y))
	var esperado := []
	for c in v.campos.lista:
		esperado.append(Campos.dados(c))
	var caminho := "user://teste-campo-%d.save" % Time.get_ticks_usec()
	conferir(Arquivo.gravar(caminho, Arquivo.capturar(v)), "Gravação")
	var lido := Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	conferir(not lido.is_empty(), "Save com campos abre")
	var w = await ilha()
	Arquivo.restaurar(w, lido)
	w.campos.atualizar(0.0)
	var voltou := []
	for c in w.campos.lista:
		voltou.append(Campos.dados(c))
	conferir(w.campos.lista.size() == 4 and w.construcao.prontos.values().count("Campo") == 1, "Volta com 3 campos do mapa + 1 construído, sem duplicar")
	conferir(str(voltou) == str(esperado), "Estágio, tempo e chuva de cada campo voltam iguais (%s)" % str(voltou))
	conferir(w.campos.lista.all(func(c): return c.plantas and c.plantas.multimesh.mesh == Campos.malha(c.estagio)), "Plantas com a malha certa depois de carregar")
	var novo: Node3D = w.construcao.prontos.keys().filter(func(k): return w.construcao.prontos[k] == "Campo")[0]
	var lote_novo: Rect2 = w.construcao.historico.filter(func(h): return h.modelo == novo)[0].lote
	conferir(not w.fixos.has(lote_novo) and not w.rotinas.mapa.is_point_solid(Vector2i(roundi(lote_novo.get_center().x), roundi(lote_novo.get_center().y))), "Campo carregado não volta a bloquear a passagem")
	# Save de antes da 3C: campos do mapa nos estágios da partida nova.
	var antigo := lido.duplicate(true)
	Arquivo.cidade_do_jogador(antigo).erase("campos_iniciais")
	var x = await ilha()
	x.campos.atualizar(300.0)
	Arquivo.restaurar(x, antigo)
	var ordem_x := perto_do_celeiro(x)
	conferir(ordem_x[0].estagio == Campos.DOURADO and ordem_x[1].estagio == Campos.VERDE and ordem_x[2].estagio == Campos.BROTO and ordem_x[2].tempo == 0.0, "Save de antes da 3C: campos do mapa como na partida nova")
	# Saves estragados não abrem.
	var ruim := lido.duplicate(true)
	Arquivo.cidade_do_jogador(ruim).campos_iniciais[0].estagio = 7
	var caminho_ruim := "user://teste-campo-ruim-%d.save" % Time.get_ticks_usec()
	Arquivo.gravar(caminho_ruim, ruim)
	conferir(Arquivo.ler(caminho_ruim).is_empty(), "Estágio inválido no save não abre")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_ruim))
	for k in [v, w, x]:
		k.queue_free()
	await process_frame
