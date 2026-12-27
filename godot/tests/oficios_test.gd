extends SceneTree

# 4A · Ofícios: dar e trocar pela mão, marco e painel, o que cada um faz, ajuda de emergência, avisos, chapéus,
# auras e save. godot --headless --script res://tests/oficios_test.gd
const Arquivo = preload("res://arquivo.gd")
const Oficios = preload("res://oficios.gd")
const Campos = preload("res://campos.gd")
const Opcoes = preload("res://opcoes.gd")
const CAMINHO := "user://teste-oficios.save"
const DT := 0.1
var sucesso := true
var casos := 0

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").mapa_de_partida = 4 # a vila que nasce pronta; começar do zero é da comeco_test
	testar.call_deferred()

func ilha(gente := 16, mapa := 2):
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	v.mapa = mapa
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.celeiros.consumindo = false
	v.cidade.estoque.madeira = 60
	v.cidade.estoque.pedra = 30
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	povoar(v, gente)
	return v

func povoar(v, gente: int) -> void:
	while v.rotinas.moradores.size() < gente:
		var m = v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
		v.acomodar(m.corpo, m.corpo.position)

func fim(v) -> void:
	casos += 1
	v.queue_free()
	await process_frame

# Confirma a obra perto do armazém; pronta = true já entrega construída.
func obra(v, tipo: String, pronta := false, de := 14) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(de, 110, 3):
		for i in 24:
			var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.valido:
				c.confirmar()
				var o: Dictionary = c.obras.back()
				if pronta:
					o.entregue = o.custo.duplicate()
					c.trabalhar(o, o.total)
					v.campos.atualizar(0.0)
				return o
	c.cancelar()
	return {}

func campo(v, estagio: int, de := 14) -> RefCounted:
	var c = v.campos.de(obra(v, "Campo", true, de).modelo)
	v.campos.mudar(c, estagio)
	return c

func chao(v, q: Vector2) -> Vector3:
	return v.solo_em(Vector3(q.x, 0, q.y))

func plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func parados(v) -> void:
	for m in v.rotinas.moradores:
		m.esperar()
		m.estado = "livre"
		m.carga = 0
		m.madeira = 0
		m.corpo.show()
		m.disponivel_em = 0

func todos(v, oficio: String) -> void:
	for m in v.rotinas.moradores:
		v.oficios.dar(m, oficio)

func andar(v, segundos: float, pronto := Callable()) -> bool:
	for i in roundi(segundos / DT):
		if pronto.is_valid() and pronto.call():
			return true
		v._physics_process(DT)
	return pronto.is_valid() and pronto.call()

# O gesto de verdade: pega, passa por estes pontos do chão (um a cada 0,02 s) e larga no último.
func gesto(v, m, pontos: Array) -> void:
	m.corpo.show()
	v.lenha.cancelar(m.corpo)
	v.segurado = m.corpo
	v.origem = m.corpo.position
	v.pose_original = m.corpo.transform
	v.na_mao = true
	v.historico.clear()
	for p: Vector3 in pontos.slice(0, -1):
		v.amostrar(p)
		v.tempo += 0.02
	v.largar(pontos[-1])

func soltar_parado(v, m, p: Vector3) -> void:
	gesto(v, m, [p, p, p])

func arremessar(v, m, p: Vector3) -> void:
	gesto(v, m, [p + Vector3(-4, 0, 0), p + Vector3(-2, 0, 0), p])

# Um ponto do chão do lado de uma árvore em pé, longe de obra e campo.
func mata(v) -> Vector3:
	for a: Node3D in v.rotinas.reservas:
		if a.scene_file_path.ends_with("/pedra.glb"):
			continue
		var p = v.solo_em(a.position + Vector3(1.2, 0, 0))
		if p != null and v.oficios.lugar_de(p).get("oficio") == Oficios.LENHADOR:
			return p
	return Vector3.INF

func testar() -> void:
	await testar_soltar()
	await testar_lugares()
	await testar_painel()
	await testar_mural()
	await testar_liberar()
	await testar_obra()
	await testar_livres()
	await testar_lenhador()
	await testar_pedreiro()
	await testar_agricultor()
	await testar_socorro()
	await testar_avisos()
	await testar_aparencia()
	await testar_auras()
	await testar_save()
	await testar_save_antigo()
	await testar_marco()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	# Um erro de script no meio pula o resto do caso: sem todos os casos, não vale.
	conferir(casos == 19, "Todos os casos foram até o fim (%d)" % casos)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

# --- Dar e tirar -----------------------------------------------------------------------------------

func testar_soltar() -> void:
	var v = await ilha()
	var c := campo(v, Campos.BROTO)
	var o := obra(v, "Casa")
	var bosque := mata(v)
	var marco: Vector3 = v.oficios.marco.position
	conferir(bosque.is_finite() and not o.is_empty(), "Há campo, obra e mata para testar")
	var m = v.rotinas.moradores[0]
	var no_campo := chao(v, c.centro)
	conferir(m.oficio == "", "Quem nasce é livre")
	soltar_parado(v, m, no_campo)
	conferir(m.oficio == Oficios.AGRICULTOR and m.campo_preferido == c and m.corpo in v.voos, "Solto com calma no campo: agricultor, com esse campo de preferência")
	soltar_parado(v, m, bosque)
	conferir(m.oficio == Oficios.LENHADOR and m.campo_preferido == null, "Na mata: lenhador")
	soltar_parado(v, m, o.alvo)
	conferir(m.oficio == Oficios.CONSTRUTOR and m.obra_pedida == o, "Na obra: construtor, pedindo essa obra")
	soltar_parado(v, m, marco + Vector3(0.8, 0, 0))
	conferir(m.oficio == Oficios.CONSTRUTOR and v.oficios.lugar_de(marco).is_empty(), "No mural: mantém o ofício, ninguém volta a livre")
	var livre = v.rotinas.moradores[2]
	for p in [no_campo, bosque, o.alvo]:
		arremessar(v, m, p)
		arremessar(v, livre, p)
	conferir(m.oficio == Oficios.CONSTRUTOR and livre.oficio == "", "Arremessar no campo, na árvore ou na obra não dá nem troca ofício")
	v.oficios.dar(m, Oficios.LENHADOR)
	# Chão qualquer: mantém. O Tutu e o voo também.
	var vazio := chao(v, plano(marco) + Vector2(3.5, 0))
	conferir(v.oficios.lugar_de(vazio).is_empty(), "Praça ao lado do marco não é lugar de ofício")
	soltar_parado(v, m, vazio)
	conferir(m.oficio == Oficios.LENHADOR, "Solto num lugar qualquer: mantém o ofício")
	andar(v, 8.0)
	conferir(m.oficio == Oficios.LENHADOR and m.corpo not in v.voos, "Depois de cair e levantar, o mesmo ofício")
	# Prévia com a mão parada; em movimento, nada.
	v.segurado = m.corpo
	v.historico.clear()
	v.amostrar(no_campo)
	var parada: String = v.oficios.previa(m.corpo, no_campo)
	var no_bosque: String = v.oficios.previa(m.corpo, bosque)
	var na_praca: String = v.oficios.previa(m.corpo, vazio)
	v.tempo += 0.02
	v.amostrar(no_campo + Vector3(3, 0, 0))
	var movendo: String = v.oficios.previa(m.corpo, no_campo)
	v.segurado = null
	v.historico.clear()
	conferir(parada == tr("OFICIO_VIRA_AGRICULTOR") and no_bosque == tr("OFICIO_JA_LENHADOR") and na_praca == tr("OFICIO_LENHADOR") and movendo == "", "A prévia diz o que ele vira, avisa se já é, e some com a mão em movimento")
	# Solto na obra, vai trabalhar nela.
	todos(v, "")
	parados(v)
	soltar_parado(v, m, o.alvo)
	conferir(andar(v, 20.0, func(): return m.obra == o), "Solto na obra, pega essa obra logo depois de levantar")
	# Quem levava carga termina a entrega mesmo mudando de ofício.
	var k = v.rotinas.moradores[1]
	k.esperar()
	k.tipo = "madeira"
	k.carga = 3
	v.oficios.dar(k, Oficios.AGRICULTOR)
	conferir(k.carga == 3, "Trocar de ofício não perde a carga")
	# Ilha que ainda não ensinou os ofícios.
	v.deus.aprendendo = true
	soltar_parado(v, m, no_campo)
	conferir(m.oficio == Oficios.CONSTRUTOR and v.oficios.previa(m.corpo, no_campo) != tr("OFICIO_VIRA_AGRICULTOR") and not v.oficios.clicar(marco), "Mecânica não liberada: soltar não dá ofício e o marco não abre")
	v.deus.conhecimentos.append("oficios")
	soltar_parado(v, m, no_campo)
	conferir(m.oficio == Oficios.AGRICULTOR, "Aprendida, volta a valer")
	await fim(v)

func testar_lugares() -> void:
	var v = await ilha(3)
	var c := campo(v, Campos.BROTO)
	var bosque := mata(v)
	# Uma árvore em pé basta (Jean, 23 dez).
	var arvores: Array = v.rotinas.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb"))
	var q := Vector2.INF
	for x in range(-60, 61, 5):
		for z in range(-60, 61, 5):
			if q == Vector2.INF and v.solo_em(Vector3(x, 0, z)) != null and not v.construcao.ligado(Vector2(x, z), true) and arvores.all(func(a): return plano(a.position).distance_to(Vector2(x, z)) > 9) and c.distancia(Vector2(x, z)) > 12 and not v.fixos.any(func(f): return f.has_point(Vector2(x, z))):
				q = Vector2(x, z)
	conferir(q != Vector2.INF, "Há clareira para testar a mata")
	conferir(v.oficios.lugar_de(chao(v, q)).is_empty(), "Longe de árvore, nada muda")
	var a: Node3D = arvores[0]
	a.position = chao(v, q)
	conferir(v.oficios.lugar_de(a.position).get("oficio") == Oficios.LENHADOR, "Uma árvore só, solto em cima dela: lenhador")
	conferir(v.oficios.lugar_de(chao(v, q + Vector2(2, 0))).get("oficio") == Oficios.LENHADOR, "E encostado nela")
	conferir(v.oficios.lugar_de(chao(v, q + Vector2(4.5, 0))).is_empty() or v.oficios.distancia_da_fonte(chao(v, q + Vector2(4.5, 0)), false) == 0.0, "A 4,5 m, só se a mão aponta pra ela")
	# Apontando a copa, o chão do mouse fica atrás da árvore.
	v.alvo = a.position
	v.atualizar_camera()
	var olho: Vector3 = v.camera.global_position
	var copa: Vector3 = a.to_global(v.caixas[a].get_center())
	var atras: Vector3 = olho + (copa - olho) * ((olho.y - a.position.y) / (olho.y - copa.y))
	conferir(plano(atras).distance_to(q) > 1.0 and v.oficios.distancia_da_fonte(atras, false) == 0.0, "Apontando a copa: lenhador (chão a %.1f m do tronco)" % plano(atras).distance_to(q))
	v.lenha.caidas[a] = 0.0
	conferir(v.oficios.lugar_de(a.position).is_empty(), "Tronco caído não conta")
	v.lenha.caidas.erase(a)
	# Na beira da rua também.
	var rua: Vector2 = v.construcao.cidade(25, 0)
	a.position = chao(v, rua + Vector2(2, 0))
	conferir(v.construcao.ligado(rua, true) and v.oficios.lugar_de(chao(v, rua)).get("oficio") == Oficios.LENHADOR, "Árvore na beira da rua, solto na rua: lenhador")
	# Dois sentidos no mesmo lugar: vale o mais perto do dedo.
	for i in 3:
		arvores[i].position = chao(v, c.centro + Vector2(c.meia.x + 1.5 + i, 0).rotated(-c.giro))
	conferir(v.oficios.lugar_de(chao(v, c.centro)).get("campo") == c, "Dentro do campo, com árvores ao lado: agricultor")
	var beira := chao(v, c.centro + Vector2(c.meia.x + 1.4, 0).rotated(-c.giro))
	conferir(v.oficios.lugar_de(beira).get("oficio") == Oficios.LENHADOR, "Encostado na árvore, fora do campo: lenhador")
	conferir(v.oficios.lugar_de(null).is_empty() and bosque.is_finite(), "Sem chão embaixo (mar), nada muda")
	await fim(v)

# --- Painel ----------------------------------------------------------------------------------------

func testar_painel() -> void:
	var v = await ilha(16)
	var p = v.oficios.painel
	v.oficios.repartir()
	var n: Dictionary = v.oficios.contar()
	conferir(n == {"": 4, "agricultor": 3, "lenhador": 3, "construtor": 3, "pedreiro": 1, "reprodutor": 2}, "Partida nova: 3 de cada, 1 pedreiro, 2 reprodutores e 4 livres %s" % n)
	conferir(not p.aberto() and v.oficios.clicar(v.oficios.marco.position) and p.aberto(), "Clicar no marco abre o painel")
	conferir(p.numeros[""].text == "4" and p.numeros.agricultor.text == "3" and p.numeros.pedreiro.text == "1" and p.caixa.find_children("Mais", "Button", true, false).is_empty() and p.recado.text == tr("OFICIOS_DICA"), "O mural só conta: nenhum botão de dar ofício")
	povoar(v, 25)
	p.conferir()
	conferir(v.oficios.mais(Oficios.AGRICULTOR) == tr("OFICIOS_SEM_CASA") and v.oficios.contar()[""] == 13, "Com 25 também: sem a Casa de Ofícios, só na mão")
	# Com a Casa (a construção de verdade está em essencia_test).
	v.oficios.casa = v.oficios.marco
	p.conferir()
	conferir(p.recado.text == tr("OFICIOS_DICA_COM_CASA"), "O mural aponta a Casa")
	v.oficios.mais(Oficios.AGRICULTOR)
	conferir(v.oficios.contar() == {"": 12, "agricultor": 4, "lenhador": 3, "construtor": 3, "pedreiro": 1, "reprodutor": 2}, "O + tira um livre, de ninguém mais")
	# O + escolhe quem está à toa.
	todos(v, "")
	parados(v)
	for m in v.rotinas.moradores.slice(1):
		m.carga = 1
	v.oficios.mais(Oficios.LENHADOR)
	conferir(v.rotinas.moradores[0].oficio == Oficios.LENHADOR, "O + prefere quem está de mãos vazias")
	todos(v, Oficios.CONSTRUTOR)
	conferir(v.oficios.mais(Oficios.LENHADOR) == tr("OFICIOS_SEM_LIVRE") and v.oficios.contar().construtor == 25, "Sem livre: o + não tira de outro ofício e explica")
	# Na mão, no ar ou com o Tutu ninguém é escolhido.
	todos(v, "")
	for m in v.rotinas.moradores.slice(1):
		v.oficios.dar(m, Oficios.CONSTRUTOR)
	v.segurado = v.rotinas.moradores[0].corpo
	conferir(v.oficios.mais(Oficios.LENHADOR) == tr("OFICIOS_SEM_LIVRE"), "O + não escolhe quem está na mão")
	v.segurado = null
	# Abrir o painel fecha o menu de construções e vice-versa; Esc fecha só ele.
	v.construcao.catalogo.abrir()
	conferir(not p.aberto(), "O menu de construções fecha o painel")
	p.abrir()
	conferir(p.aberto() and not v.construcao.catalogo.aberto(), "O painel fecha o menu de construções")
	var esc := InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	v._unhandled_input(esc)
	conferir(not p.aberto(), "Esc fecha o painel")
	conferir(p.numeros.size() == 6 and v.oficios.gestao.botoes.size() == 6 and Oficios.TODOS == ["agricultor", "lenhador", "construtor", "pedreiro", "reprodutor"], "Só os ofícios que existem aparecem")
	await fim(v)

# 4B.1 · Aba Vila do mural: a gente de verdade, sem linha do que não existe.
func testar_mural() -> void:
	var v = await ilha(16)
	v.oficios.repartir()
	v.familias.repartir()
	for m in v.rotinas.moradores.slice(0, 3):
		v.familias.definir(m, true, 0.0)
		m.oficio = ""
	var p = v.oficios.painel
	v.oficios.clicar(v.oficios.marco.position)
	conferir(p.mostrando("vila") and not p.mostrando("oficios") and p.abas.vila.button_pressed, "O mural abre na aba Vila")
	var g: Dictionary = v.familias.adultos()
	var d: Dictionary = p.dados
	conferir(g.homens + g.mulheres == 13 and d.homens.text == str(g.homens) and d.mulheres.text == str(g.mulheres) and d.criancas.text == "3" and d.idosos.text == "0", "Homens, mulheres e crianças somam a população (%s, %s, %s)" % [d.homens.text, d.mulheres.text, d.criancas.text])
	conferir(d.populacao.text == "16 / %d" % v.construcao.capacidade() and d.livres.text == str(v.oficios.contar()[""]), "População, vagas e adultos sem ofício (%s, %s)" % [d.populacao.text, d.livres.text])
	conferir(d.keys() == ["populacao", "homens", "mulheres", "criancas", "idosos", "livres", "casais", "gravidas", "sem_casa", "alinhamento"], "Nada de felicidade enquanto não existe")
	v.rotinas.sem_teto = 0
	p.conferir()
	var some: bool = not d.sem_casa.get_parent().visible
	v.rotinas.sem_teto = 2
	p.conferir()
	conferir(some and d.sem_casa.get_parent().visible and d.sem_casa.text == "2", "Sem casa só aparece quando há alguém")
	v.rotinas.sem_teto = 0
	p.conferir()
	await process_frame
	var na_vila: Rect2 = p.caixa.get_global_rect()
	p.abas.oficios.pressed.emit()
	await process_frame
	await process_frame
	var nos_oficios: Rect2 = p.caixa.get_global_rect()
	conferir(p.mostrando("oficios") and not p.mostrando("vila") and absf(na_vila.size.y - nos_oficios.size.y) < 24, "A aba Ofícios troca o conteúdo sem o painel pular (%d, %d)" % [na_vila.size.y, nos_oficios.size.y])
	p.fechar()
	p.alternar()
	conferir(p.mostrando("vila"), "Abre de novo na Vila")
	await fim(v)

# Ofício com conhecimento que o jogador não tem: não aparece, nem soltando. Liberou, entra na lista.
func testar_liberar() -> void:
	Oficios.exige[Oficios.LENHADOR] = "Machado"
	var v = await ilha(16)
	var p = v.oficios.painel
	v.oficios.casa = v.oficios.marco
	p.abrir()
	p.mostrar("oficios")
	await process_frame
	var antes: Rect2 = p.caixa.get_global_rect()
	conferir(not p.linhas.lenhador.visible and p.linhas.agricultor.visible and p.linhas.construtor.visible and p.linhas[""].visible, "Ofício não liberado não aparece no painel")
	conferir(v.oficios.lugar_de(mata(v)).is_empty(), "E soltar na árvore não dá o ofício")
	v.oficios.repartir()
	conferir(v.oficios.contar() == {"": 7, "agricultor": 3, "lenhador": 0, "construtor": 3, "pedreiro": 1, "reprodutor": 2}, "A divisão do começo não dá ofício não liberado")
	todos(v, "")
	v.oficios.migrar(3)
	conferir(v.oficios.contar().lenhador == 0 and v.oficios.contar().construtor == 3, "Nem a conversão de save antigo")
	todos(v, "")
	conferir(v.oficios.mais(Oficios.LENHADOR) == tr("OFICIO_NAO_LIBERADO") and v.oficios.contar().lenhador == 0, "Nem o +")
	v.deus.conhecimentos.append("Machado")
	p.conferir()
	await process_frame
	await process_frame
	var depois: Rect2 = p.caixa.get_global_rect()
	conferir(p.linhas.lenhador.visible and depois.size.y > antes.size.y + 30 and absf(depois.get_center().y - antes.get_center().y) < 2, "Liberou: entra na lista e o painel cresce por igual")
	conferir(v.oficios.lugar_de(mata(v)).get("oficio") == Oficios.LENHADOR, "E a mata volta a dar o ofício")
	Oficios.exige.clear()
	await fim(v)

# --- Construtor e ajudantes --------------------------------------------------------------------------

func testar_obra() -> void:
	# Sem construtor: um livre só, a 40%.
	var v = await ilha(12)
	var o := obra(v, "Casa")
	o.entregue = o.custo.duplicate()
	parados(v)
	var maximo := 0
	var chegou: bool = andar(v, 60.0, func(): return v.rotinas.moradores.any(func(m): return m.estado == "construir"))
	var antes: float = o.feito
	for i in 50:
		v._physics_process(DT)
		maximo = maxi(maximo, v.rotinas.moradores.filter(func(m): return m.obra == o).size())
	var ritmo: float = (o.feito - antes) / 5.0
	conferir(chegou and maximo == 1 and is_equal_approx(snappedf(ritmo, 0.01), Oficios.RITMO_DO_AJUDANTE), "Obra sem construtor: um livre, a 40%% (%.2f)" % ritmo)
	# Chegou construtor: assume no ritmo cheio e o ajudante sai.
	for i in 2:
		v.oficios.dar(v.rotinas.moradores.filter(func(m): return m.obra.is_empty() and m.oficio == "")[0], Oficios.CONSTRUTOR)
	var assumiu: bool = andar(v, 60.0, func(): return v.rotinas.moradores.any(func(m): return m.estado == "construir" and m.oficio == Oficios.CONSTRUTOR))
	v._physics_process(DT)
	v._physics_process(DT)
	conferir(assumiu and not v.rotinas.moradores.any(func(m): return m.estado == "construir" and m.oficio != Oficios.CONSTRUTOR), "Com construtor na obra, o ajudante sai")
	conferir(andar(v, 120.0, func(): return o not in v.construcao.obras), "E a obra termina")
	# Livre leva o material; o construtor vai na frente e espera na obra.
	todos(v, "")
	v.oficios.dar(v.rotinas.moradores[0], Oficios.CONSTRUTOR)
	var p := obra(v, "Casa")
	parados(v)
	var livre_levou := false
	for i in 900:
		v._physics_process(DT)
		livre_levou = livre_levou or v.rotinas.moradores.any(func(m): return m.oficio == "" and m.obra == p and not m.frete.is_empty())
		if p not in v.construcao.obras:
			break
	conferir(livre_levou and p not in v.construcao.obras, "Livre leva material e o construtor ergue")
	# Frete perdido com o construtor já esperando: ele mesmo busca.
	var q := obra(v, "Casa")
	todos(v, Oficios.LENHADOR)
	v.oficios.dar(v.rotinas.moradores[0], Oficios.CONSTRUTOR)
	var ele = v.rotinas.moradores[0]
	parados(v)
	ele.obra = q
	ele.posto = 0
	ele.estado = "construir"
	ele.corpo.position = v.solo_em(v.rotinas.posto_de_obra(q, 0))
	v.rotinas.atualizar(DT)
	conferir(ele.obra.is_empty(), "Sem material a caminho, o construtor não fica esperando à toa")
	conferir(andar(v, 200.0, func(): return q not in v.construcao.obras), "E a casa sai mesmo assim")
	# Revisão da 4A: três construtores viram livres no meio da obra. Fica um só, a 40%.
	v.cidade.estoque.madeira = 100
	todos(v, "")
	var t := obra(v, "Santuário")
	t.entregue = t.custo.duplicate()
	for i in 3:
		v.oficios.dar(v.rotinas.moradores[i], Oficios.CONSTRUTOR)
	parados(v)
	andar(v, 60.0, func(): return v.rotinas.moradores.filter(func(m): return m.obra == t and m.estado == "construir").size() == 3)
	todos(v, "")
	andar(v, 0.3)
	antes = t.feito
	andar(v, 2.0)
	ritmo = (t.feito - antes) / 2.0
	conferir(v.rotinas.moradores.filter(func(m): return m.obra == t).size() == 1 and is_equal_approx(snappedf(ritmo, 0.01), Oficios.RITMO_DO_AJUDANTE), "Construtores que viram livres: sobra um, a 40%% (%.2f)" % ritmo)
	# E se esperavam o material, saem da obra e alguém vai buscar.
	var w := obra(v, "Casa")
	parados(v)
	for i in 3:
		var x = v.rotinas.moradores[i]
		x.obra = w
		x.posto = i
		x.estado = "construir"
		x.corpo.position = v.solo_em(v.rotinas.posto_de_obra(w, i))
	conferir(andar(v, 300.0, func(): return w not in v.construcao.obras), "Quem esperava o material e virou livre não prende a obra")
	await fim(v)
	# Agricultor à toa numa estrada: o campo chama e ele larga no fim do trecho.
	v = await ilha(3)
	todos(v, Oficios.LENHADOR)
	var lavrador = v.rotinas.moradores[0]
	v.oficios.dar(lavrador, Oficios.AGRICULTOR)
	var trigo := campo(v, Campos.BROTO)
	var c = v.construcao
	c.selecionar("Estrada")
	for u in [30, -30]:
		for z in [25, 20, 15, -20, -15]:
			if not c.obras.is_empty():
				continue
			c.inicio = c.cidade(u, z)
			c.fim = c.cidade(u + signi(u) * 41, z)
			c.trilha = PackedVector2Array([c.inicio, c.fim])
			if c.desenhar_faixa() and c.superficies.size() >= 6 and not c.superficies.has(-1):
				c.instalar()
	c.cancelar()
	parados(v)
	for i in 2:
		v.rotinas.moradores[i + 1].disponivel_em = INF
	var estrada: Dictionary = c.obras.back()
	var pegou: bool = andar(v, 120.0, func(): return lavrador.obra == estrada and lavrador.estado == "construir")
	v.campos.mudar(trigo, Campos.DOURADO)
	var foi: bool = andar(v, 60.0, func(): return lavrador.campo == trigo)
	conferir(pegou and foi and estrada in c.obras, "Agricultor à toa na estrada: volta pro campo quando o trigo amadurece")
	await fim(v)
	# Vários construtores: até 3 por prédio, os outros não lotam.
	v = await ilha(12)
	todos(v, Oficios.CONSTRUTOR)
	var s := obra(v, "Santuário")
	s.entregue = s.custo.duplicate()
	parados(v)
	maximo = 0
	for i in 600:
		v._physics_process(DT)
		maximo = maxi(maximo, v.rotinas.moradores.filter(func(m): return m.obra == s).size())
	conferir(maximo == 3, "No máximo 3 construtores no prédio (%d)" % maximo)
	await fim(v)

# --- Livre, lenhador, agricultor ---------------------------------------------------------------------

func testar_livres() -> void:
	var v = await ilha(16)
	campo(v, Campos.DOURADO)
	v.cidade.estoque.madeira = 20
	v.cidade.estoque.pedra = 5
	parados(v)
	var cortes := 0
	var juntos := 0
	var cortando := {}
	var pedra := false
	var campo_deles := false
	for i in 2400:
		v._physics_process(DT)
		var agora := 0
		for m in v.rotinas.moradores:
			campo_deles = campo_deles or m.campo != null
			pedra = pedra or (m.tipo == "pedra" and m.fonte != null)
			var corta: bool = m.fonte != null and m.meta_corte > 0
			agora += int(corta)
			if corta and not cortando.get(m, false):
				cortes += 1
			cortando[m] = corta
		juntos = maxi(juntos, agora)
	conferir(pedra and v.cidade.estoque.pedra > 5, "Livre busca pedra (%d)" % v.cidade.estoque.pedra)
	conferir(cortes >= 1 and cortes <= 4 and juntos == 1, "Em 4 min, só livres: poucos cortes (%d), um por vez" % cortes)
	conferir(not campo_deles, "Com comida no celeiro, livre não colhe nem planta")
	# Tronco caído na rua: o livre desobstrui.
	todos(v, "")
	parados(v)
	var tronco: Node3D = v.rotinas.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb") and v.rotinas.reservas[n] > 3 and n not in v.lenha.caidas)[0]
	var rua: Vector2 = v.construcao.cidade(25, 0)
	tronco.position = chao(v, rua)
	tronco.rotation.z = PI / 2
	v.lenha.marcar(tronco)
	v.rotinas.relogio += v.rotinas.CAIDA_VIRA_SERVICO
	conferir(andar(v, 90.0, func(): return v.rotinas.moradores.any(func(m): return m.fonte == tronco)), "Livre tira o tronco que fecha a rua")
	# Pilha no chão: livre recolhe.
	var pilha: Node3D = v.lenha.criar(chao(v, v.construcao.cidade(30, 4)), 4)
	parados(v)
	conferir(andar(v, 120.0, func(): return v.lenha.pilhas.get(pilha) == null or v.lenha.pilhas[pilha].quantidade == 0), "Livre recolhe pilha do chão")
	await fim(v)

func testar_lenhador() -> void:
	var v = await ilha(12)
	v.cidade.estoque.madeira = 0
	v.cidade.estoque.pedra = 5
	for i in 4:
		v.oficios.dar(v.rotinas.moradores[i], Oficios.LENHADOR)
	parados(v)
	var maximo := 0
	for i in 1200:
		v._physics_process(DT)
		maximo = maxi(maximo, v.rotinas.moradores.filter(func(m): return m.oficio == Oficios.LENHADOR and m.fonte != null and m.meta_corte > 0).size())
	conferir(maximo >= 3 and v.cidade.estoque.madeira >= 16, "Lenhadores cortam juntos (%d) e a madeira entra (%d)" % [maximo, v.cidade.estoque.madeira])
	# Armazém cheio: lenhador à toa ajuda como livre.
	todos(v, Oficios.LENHADOR)
	v.cidade.estoque.madeira = 100
	v.cidade.estoque.pedra = 5
	parados(v)
	conferir(andar(v, 40.0, func(): return v.rotinas.moradores.any(func(m): return m.tipo == "pedra" and m.fonte != null)), "Profissional à toa ajuda como livre")
	await fim(v)

# Pedreiro (Jean, 26 dez): solto numa pedra, como o lenhador na árvore. O livre só busca pedra quando falta pedreiro.
func testar_pedreiro() -> void:
	var v = await ilha(12)
	var pedras: Array = v.rotinas.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb"))
	var m = v.rotinas.moradores[0]
	var pedra: Node3D = pedras[0]
	var onde := chao(v, plano(pedra.position))
	conferir(v.oficios.lugar_de(onde).get("oficio") == Oficios.PEDREIRO, "Em cima da pedra: pedreiro")
	v.voos[pedra] = Vector3.ZERO
	conferir(v.oficios.lugar_de(onde).get("oficio") != Oficios.PEDREIRO, "Pedra no ar não conta")
	v.voos.erase(pedra)
	v.segurado = m.corpo
	v.historico.clear()
	v.amostrar(onde)
	m.mulher = true
	var dela: String = v.oficios.previa(m.corpo, onde)
	m.mulher = false
	conferir(v.oficios.previa(m.corpo, onde) == tr("OFICIO_VIRA_PEDREIRO") and dela == tr("OFICIO_VIRA_PEDREIRO_F"), "A prévia diz")
	v.segurado = null
	v.historico.clear()
	arremessar(v, m, onde)
	conferir(m.oficio == "", "Arremessar na pedra não dá ofício")
	soltar_parado(v, m, onde)
	conferir(m.oficio == Oficios.PEDREIRO, "Solto com calma: pedreiro")
	# Só eles quebram pedra; o livre deixa.
	v.cidade.estoque.pedra = v.rotinas.RESERVA_DE_PEDRA
	v.cidade.estoque.madeira = 100
	todos(v, "")
	for i in 2:
		v.oficios.dar(v.rotinas.moradores[i], Oficios.PEDREIRO)
	parados(v)
	var deles := 0
	var outros := 0
	for i in 1200:
		v._physics_process(DT)
		for k in v.rotinas.moradores:
			if k.fonte in v.rotinas.reservas and k.tipo == "pedra":
				if k.oficio == Oficios.PEDREIRO:
					deles += 1
				else:
					outros += 1
	conferir(deles > 0 and outros == 0 and v.cidade.estoque.pedra >= v.rotinas.RESERVA_DE_PEDRA + 6, "Dois pedreiros trazem pedra e os livres não (%d)" % v.cidade.estoque.pedra)
	# Pilha de pedra no chão: também é dele.
	var pilha: Node3D = v.lenha.criar(chao(v, v.construcao.cidade(30, 4)), 3, false, "pedra")
	parados(v)
	conferir(andar(v, 90.0, func(): return v.rotinas.moradores.any(func(k): return k.fonte == pilha and k.oficio == Oficios.PEDREIRO)), "E junta a pilha de pedra")
	# Abaixo da reserva, ou obra pedindo mais pedra do que há: os livres ajudam.
	v.cidade.estoque.pedra = v.rotinas.RESERVA_DE_PEDRA - 1
	conferir(v.rotinas.falta_pedreiro(), "Um pedreiro só não deixa a vila sem pedra: abaixo da reserva, o livre busca")
	v.cidade.estoque.pedra = 20
	obra(v, "Totem")
	v.cidade.estoque.pedra = 0
	parados(v)
	conferir(v.rotinas.falta_pedreiro() and andar(v, 60.0, func(): return v.rotinas.moradores.any(func(k): return k.oficio == "" and k.fonte in v.rotinas.reservas and k.tipo == "pedra")), "Obra sem pedra: o livre também busca")
	v.cidade.estoque.pedra = 50
	conferir(not v.rotinas.falta_pedreiro(), "Com pedra guardada, não")
	v.cidade.estoque.pedra = 14
	v.rotinas.moradores[5].frete = {tipo = "pedra", qtd = 4, retirado = true}
	conferir(not v.rotinas.falta_pedreiro(), "A pedra que já vai pra obra conta")
	v.rotinas.moradores[5].frete = {}
	# Velho larga o ofício.
	v.velhice.envelhecer(m)
	conferir(m.oficio == "" and not v.oficios.pode(m, Oficios.PEDREIRO), "Idoso larga a pedra")
	await fim(v)

func testar_agricultor() -> void:
	var v = await ilha(16)
	var a := campo(v, Campos.DOURADO)
	var b := campo(v, Campos.DOURADO, 20)
	var m = v.rotinas.moradores[0]
	v.oficios.dar(m, Oficios.AGRICULTOR, b)
	parados(v)
	conferir(andar(v, 30.0, func(): return m.campo != null) and m.campo == b, "O agricultor vai primeiro ao campo onde foi solto")
	var so_ele := true
	for i in 1200:
		v._physics_process(DT)
		so_ele = so_ele and v.rotinas.moradores.all(func(x): return x == m or x.campo == null)
	conferir(so_ele and v.celeiros.total() > 60, "Um agricultor: só ele no campo, e o trigo chega (%d)" % v.celeiros.total())
	v.campos.mudar(b, Campos.BROTO)
	andar(v, 150.0, func(): return m.campo == a)
	conferir(m.campo == a, "Com o dele crescendo, atende o outro")
	# Voltou a livre no meio do serviço: larga o campo.
	andar(v, 40.0, func(): return m.estado == "lavrar")
	v.oficios.dar(m, "")
	conferir(m.campo == null, "Virou livre: larga o campo na hora")
	# Demolir o campo dele não deixa ninguém preso.
	v.oficios.dar(m, Oficios.AGRICULTOR, a)
	v.construcao.demolicao.demolir(v.construcao.demolicao.alvo_em(a.no.position))
	conferir(m.campo_preferido == null and m.oficio == Oficios.AGRICULTOR, "Demolir o campo tira a preferência e mantém o ofício")
	await fim(v)

func testar_socorro() -> void:
	var v = await ilha(16)
	var c := campo(v, Campos.DOURADO)
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 0
	parados(v)
	var visto := {maximo = 0}
	var chegou: bool = andar(v, 120.0, func():
		visto.maximo = maxi(visto.maximo, v.rotinas.moradores.filter(func(m): return m.campo != null or m.trigo > 0).size())
		return v.celeiros.total() > 0)
	andar(v, 60.0)
	conferir(chegou and visto.maximo == 1 and v.celeiros.total() == Campos.SOCORRO, "Sem comida e sem agricultor: um livre por vez traz 4 de trigo (%d, %d)" % [v.celeiros.total(), visto.maximo])
	conferir(c.estagio == Campos.DOURADO and v.cidade.socorro == Campos.SOCORRO, "O campo continua esperando agricultor")
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 0
	andar(v, 90.0)
	conferir(v.celeiros.total() == 0, "Zerou de novo na mesma crise: não repete")
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 45
	v._physics_process(DT)
	andar(v, 1.0)
	conferir(v.cidade.socorro == -1, "Com 10 min guardados a crise acabou")
	# Metade da ajuda feita: o save guarda e completa só o que falta.
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 0
	v.cidade.socorro = 3
	parados(v)
	conferir(andar(v, 120.0, func(): return v.celeiros.total() > 0) and v.celeiros.total() == 1, "Com 3 já trazidos, só mais 1")
	# Campo verde ou no restolho não serve.
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 0
	v.cidade.socorro = 0
	c.feixes = 0
	v.campos.mudar(c, Campos.PREPARO)
	parados(v)
	andar(v, 60.0)
	conferir(v.rotinas.moradores.all(func(m): return m.campo == null) and c.estagio == Campos.PREPARO, "Livre não prepara nem planta, nem na crise")
	await fim(v)

func testar_avisos() -> void:
	var v = await ilha(16)
	campo(v, Campos.DOURADO)
	campo(v, Campos.BROTO, 20)
	conferir(v.campos.cabem() == 20 and v.campos.sustentam() == 0, "Dois campos sem agricultor não sustentam ninguém")
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 20
	v.rotinas.atualizar_painel()
	conferir(v.celeiros.alerta() == "pouca" and not v.rotinas.aviso.visible, "Pouca comida: nível amarelo, nada na tela")
	for i in 2:
		v.oficios.dar(v.rotinas.moradores[i], Oficios.AGRICULTOR)
	conferir(v.campos.sustentam() == 12 and v.celeiros.alerta() == "pouca", "Dois agricultores seguram 12 dos 16")
	for i in 4:
		v.oficios.dar(v.rotinas.moradores[i], Oficios.AGRICULTOR)
	conferir(v.campos.sustentam() == 20 and v.celeiros.alerta() == "", "Com quatro, o aviso apaga")
	# Trigo pronto sem ninguém, com comida sobrando.
	todos(v, "")
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 90
	parados(v)
	andar(v, 20.0)
	conferir(v.campos.aviso_de_gente() == "", "Trigo pronto há pouco: ainda não avisa")
	andar(v, 25.0)
	v.rotinas.atualizar_painel()
	conferir(v.campos.aviso_de_gente() == tr("AVISO_SEM_AGRICULTOR") and v.rotinas.aviso.visible and tr("AVISO_SEM_AGRICULTOR") in v.rotinas.aviso.text, "Trigo pronto e ninguém vindo: avisa")
	parados(v)
	v.oficios.dar(v.rotinas.moradores[0], Oficios.AGRICULTOR)
	andar(v, 60.0, func(): return v.rotinas.moradores[0].campo != null)
	v.rotinas.atualizar_painel()
	andar(v, 1.0)
	v.rotinas.atualizar_painel()
	conferir(v.campos.aviso_de_gente() == "" and tr("AVISO_SEM_AGRICULTOR") not in (v.rotinas.aviso.text if v.rotinas.aviso.visible else ""), "Chegou agricultor: o aviso some")
	await fim(v)

# --- Chapéu e aura ----------------------------------------------------------------------------------

func chapeus(corpo: Node3D) -> int:
	return corpo.find_children("Chapeu*", "BoneAttachment3D", true, false).size()

func testar_aparencia() -> void:
	var v = await ilha(4)
	var m = v.rotinas.moradores[0]
	conferir(chapeus(m.corpo) == 0 and m.corpo.get_meta("estilo") == 0, "Livre não usa chapéu")
	var ok := true
	for i in 3:
		for oficio in Oficios.TODOS:
			v.oficios.dar(m, oficio)
			ok = ok and chapeus(m.corpo) == int(Oficios.CHAPEU[oficio] != 0) and m.corpo.get_meta("estilo") == Oficios.CHAPEU[oficio] and m.estilo == Oficios.CHAPEU[oficio]
	v.oficios.dar(m, "")
	conferir(ok and chapeus(m.corpo) == 0, "Cada ofício tem um chapéu só; o livre e o reprodutor tiram o deles")
	await fim(v)

func testar_auras() -> void:
	var v = await ilha(13)
	var auras = v.auras
	Opcoes.valores.auras = 1
	var passar := func():
		for i in 10:
			auras.atualizar(v, 0.1)
	var quantas := func() -> int: return auras.multimesh.visible_instance_count if auras.visible else 0
	v.oficios.painel.abrir()
	v.oficios.painel.mostrar("oficios")
	passar.call()
	conferir(quantas.call() <= 0, "Só livres: nenhuma aura, nem com o painel aberto")
	v.oficios.painel.fechar()
	v.oficios.repartir()
	for m in v.rotinas.moradores:
		m.corpo.show()
	passar.call()
	conferir(not auras.visible and auras.forca == 0.0, "No dia a dia, ninguém mostra aura")
	v.oficios.painel.abrir()
	passar.call()
	conferir(not auras.visible, "Nem com o mural na aba Vila")
	v.oficios.painel.abrir()
	v.oficios.painel.mostrar("oficios")
	passar.call()
	conferir(quantas.call() == 12 and auras.forca == 1.0, "Painel aberto: todos com ofício mostram (%d)" % quantas.call())
	v.oficios.gestao.abrir()
	passar.call()
	conferir(quantas.call() == 12 and auras.forca == 1.0, "E com o painel da Casa de Ofícios também")
	v.oficios.painel.abrir()
	v.oficios.painel.mostrar("oficios")
	var indices := {}
	for i in 12:
		indices[int(auras.dados[i * auras.PASSO + 12])] = true
	conferir(indices.keys().size() == 5 and 0 not in indices, "Uma forma para cada ofício")
	v.rotinas.moradores[0].corpo.hide()
	v.voos[v.rotinas.moradores[1].corpo] = Vector3.ZERO
	passar.call()
	conferir(quantas.call() == 10, "Em casa ou no ar, sem aura")
	v.segurado = v.rotinas.moradores[2].corpo
	passar.call()
	conferir(quantas.call() == 10, "Painel aberto e aldeão na mão: os outros e ele")
	v.oficios.painel.fechar()
	passar.call()
	var dele: Vector3 = v.segurado.position
	conferir(quantas.call() == 1 and is_equal_approx(auras.dados[3], dele.x) and is_equal_approx(auras.dados[11], dele.z), "Só o aldeão na mão: só a dele, nos pés dele")
	v.segurado = v.rotinas.moradores[12].corpo
	passar.call()
	conferir(v.rotinas.moradores[12].oficio == "" and quantas.call() <= 0, "Livre na mão: nenhuma")
	v.segurado = v.get_node("Pedra52") if v.has_node("Pedra52") else null
	v.voos.clear()
	passar.call()
	conferir(not auras.visible, "Pedra na mão ou nada: some tudo")
	v.segurado = null
	var antes := Engine.time_scale
	Engine.time_scale = 0.0
	v.oficios.painel.abrir()
	v.oficios.painel.mostrar("oficios")
	for i in 30:
		auras.atualizar(v, 0.0)
	conferir(auras.forca == 1.0, "Com o jogo pausado também aparece")
	Engine.time_scale = antes
	v.oficios.painel.fechar()
	Opcoes.valores.auras = 0
	passar.call()
	var sempre: float = auras.forca
	Opcoes.valores.auras = 2
	auras.atualizar(v, 0.1)
	conferir(sempre == 1.0 and not auras.visible, "Opção: sempre visível ou desligada")
	Opcoes.valores.auras = 1
	v.oficios.painel.abrir()
	v.oficios.painel.mostrar("oficios")
	passar.call()
	conferir(auras.visible and v.find_children("Auras", "MultiMeshInstance3D", true, false).size() == 1, "Volta a ligar; um lote só para a vila")
	v.oficios.painel.fechar()
	await fim(v)

# --- Save -------------------------------------------------------------------------------------------

func gravar_e_ler(d: Dictionary) -> Dictionary:
	return Arquivo.ler(CAMINHO) if Arquivo.gravar(CAMINHO, d) else {}

func testar_save() -> void:
	var v = await ilha(16)
	campo(v, Campos.BROTO)
	var b := campo(v, Campos.VERDE, 20)
	v.oficios.repartir()
	v.oficios.dar(v.rotinas.moradores[0], Oficios.AGRICULTOR, b)
	v.oficios.dar(v.rotinas.moradores[1], Oficios.PEDREIRO)
	v.cidade.socorro = 2
	v.oficios.mover_marco(v.oficios.marco.position + Vector3(0.7, 0, 0.7))
	var d := gravar_e_ler(Arquivo.capturar(v))
	conferir(not d.is_empty() and d.versao == 3, "Grava e lê, na mesma versão de save")
	var w = await ilha(3)
	conferir(Arquivo.restaurar(w, d), "Restaura")
	var iguais := true
	for i in 16:
		iguais = iguais and w.rotinas.moradores[i].oficio == v.rotinas.moradores[i].oficio and chapeus(w.rotinas.moradores[i].corpo) == chapeus(v.rotinas.moradores[i].corpo)
	conferir(iguais, "Cada um volta com o ofício e o chapéu dele")
	var volta = w.rotinas.moradores[0].campo_preferido
	conferir(volta != null and volta.centro.is_equal_approx(b.centro), "E o agricultor com o campo dele")
	conferir(w.cidade.socorro == 2 and w.oficios.marco.position.is_equal_approx(v.oficios.marco.position), "Ajuda já dada e lugar do marco voltam")
	# Todos livres de propósito não é save antigo.
	todos(v, "")
	d = gravar_e_ler(Arquivo.capturar(v))
	var x = await ilha(3)
	Arquivo.restaurar(x, d)
	conferir(x.oficios.contar()[""] == 16, "Vila toda livre continua livre ao abrir")
	# Valores estragados.
	for ruim in [{oficio = "padeiro"}, {oficio = 3}, {campo_preferido = 999}, {campo_preferido = -1}, {campo_preferido = "a"}]:
		d = Arquivo.capturar(v)
		Arquivo.cidade_do_jogador(d).pessoas[0].merge(ruim, true)
		conferir(gravar_e_ler(d).is_empty(), "Recusa %s" % ruim)
	for ruim in [{marco = 3}, {marco = Vector3(NAN, 0, 0)}, {socorro = 5}, {socorro = -2}, {socorro = 1.0}]:
		d = Arquivo.capturar(v)
		Arquivo.cidade_do_jogador(d).merge(ruim, true)
		conferir(gravar_e_ler(d).is_empty(), "Recusa %s" % ruim)
	w.queue_free()
	x.queue_free()
	await fim(v)

# Como a Fase 3 gravava: sem ofício, sem marco, sem ajuda.
func envelhecer(d: Dictionary) -> Dictionary:
	var c: Dictionary = Arquivo.cidade_do_jogador(d)
	c.erase("marco")
	c.erase("socorro")
	c.erase("familias")
	for p in c.pessoas:
		for chave in ["id", "pais", "par", "gravidez", "pronto", "luto"]:
			p.erase(chave)
		p.erase("oficio")
		p.erase("campo_preferido")
	return d

func testar_save_antigo() -> void:
	var v = await ilha(40)
	for i in 3:
		campo(v, Campos.BROTO, 14 + 6 * i)
	v.rotinas.moradores[30].trigo = 5
	var d := gravar_e_ler(envelhecer(Arquivo.capturar(v)))
	var w = await ilha(3)
	conferir(not d.is_empty() and Arquivo.restaurar(w, d), "Save da Fase 3 abre")
	var n: Dictionary = w.oficios.contar()
	conferir(n == {"": 25, "agricultor": 6, "lenhador": 4, "construtor": 3, "pedreiro": 0, "reprodutor": 2}, "40 com 3 campos: 6 agricultores, 4 lenhadores, 3 construtores, 2 reprodutores e 25 livres %s" % n)
	conferir(w.rotinas.moradores[30].oficio == Oficios.AGRICULTOR and w.rotinas.moradores[30].trigo == 5, "Quem levava trigo fica agricultor, com o trigo")
	conferir(w.oficios.marco.position.is_equal_approx(v.oficios.marco.position), "Marco no lugar de sempre")
	w.queue_free()
	# Vila pequena com campos demais: no máximo um terço planta.
	var x = await ilha(12)
	for i in 5:
		campo(x, Campos.BROTO, 14 + 6 * i)
	d = gravar_e_ler(envelhecer(Arquivo.capturar(x)))
	w = await ilha(3)
	Arquivo.restaurar(w, d)
	conferir(w.oficios.contar() == {"": 1, "agricultor": 4, "lenhador": 2, "construtor": 3, "pedreiro": 0, "reprodutor": 2}, "12 com 5 campos: um terço planta %s" % w.oficios.contar())
	w.queue_free()
	# Lugar do marco ocupado por uma pilha antiga: vai para o ponto livre mais perto.
	var lugar: Vector3 = x.oficios.marco.position
	d = envelhecer(Arquivo.capturar(x))
	x.lenha.criar(lugar, 3)
	d = gravar_e_ler(envelhecer(Arquivo.capturar(x)))
	w = await ilha(3)
	conferir(Arquivo.restaurar(w, d) and w.lenha.pilhas.size() == x.lenha.pilhas.size(), "Abre com pilha no lugar do marco, sem perder a pilha")
	var anda: float = w.oficios.marco.position.distance_to(lugar)
	conferir(anda > 0.8 and anda < 8.0 and w.oficios.lugar_ok(w.oficios.marco.position), "O marco vai para o lado (%.1f m)" % anda)
	x.queue_free()
	w.queue_free()
	await fim(v)

func testar_marco() -> void:
	for mapa in [1, 2]:
		var v = await ilha(3, mapa)
		var p: Vector3 = v.oficios.marco.position
		var livre: bool = v.oficios.lugar_ok(p)
		conferir(livre and v.construcao.na_praca(plano(p), 0.8), "Mapa %d: marco na praça, em lugar livre" % mapa)
		conferir(v.rotinas.mapa.is_point_solid(Vector2i(plano(p).round())) and v.construcao.demolicao.alvo_em(p) == null or v.construcao.demolicao.alvo_em(p) == {}, "Mapa %d: os aldeões desviam e o martelo não pega" % mapa)
		# O modelo usa os materiais do poço e a mão sabe que ele está ali.
		var poco: Mesh = v.get_node("Poco").find_children("*", "MeshInstance3D", true, false)[0].mesh
		var iguais := range(5).all(func(i): return v.oficios.marco.mesh.surface_get_material(i) == poco.surface_get_material(i))
		var extras: Array = v.mao.predios_sem_caixa(v).filter(func(e): return e[0].has_point(plano(p)) and absf(e[1] - p.y - v.oficios.marco.mesh.get_aabb().end.y) < 0.01)
		conferir(iguais and extras.size() == 1, "Mapa %d: mesmo material do poço, e a mão passa por cima" % mapa)
		# Ninguém fica preso em volta: dos quatro lados há caminho até o depósito.
		var lados := 0
		for i in 4:
			var q := p + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4) * 2.0
			lados += int(not v.rotinas.calcular_rota(q, v.get_node("Deposito").position, "entregar", 1.0).is_empty())
		conferir(lados == 4, "Mapa %d: passagem livre dos quatro lados (%d)" % [mapa, lados])
		if mapa == 2:
			await fim(v)
		else:
			v.queue_free()
			await process_frame
