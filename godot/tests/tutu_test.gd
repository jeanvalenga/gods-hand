extends SceneTree

# O Tutu solto (ideia 34, 29 dez): vontade de cada ação, lição, zero definitivo, à toa no sorteio, índole, medo dele separado
# do medo do deus, vida à toa, brincar, quem foge dele, a cena de quem está largando um hábito, livrinho e save.
# Rodar: godot --headless --path godot --script res://tests/tutu_test.gd [-- nome do caso]
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Habitos = preload("res://tutu_habitos.gd")
const Deus = preload("res://deus.gd")
const Animo = preload("res://animo.gd")
const DT := 1.0 / 20
const CASOS := ["vontade", "sorteio", "indole", "dados", "licao", "salvar_gente", "medo", "a_toa", "brincar", "fogem", "desiste", "livrinho", "save"]
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	testar.call_deferred()

func testar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in CASOS:
		if pedidos.is_empty() or caso in pedidos:
			print("--- ", caso)
			await call(caso)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func ilha(gente := 12):
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.celeiros.consumindo = false
	while v.rotinas.moradores.size() < gente:
		v.rotinas.nascer(v.rotinas.casa_com_vaga())
	v.ciclo.hora = 200.0
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	return v

func fim(v) -> void:
	v.queue_free()
	await process_frame

func so_tutu(v, segundos: float) -> void:
	for i in roundi(segundos / DT):
		v.tutu.atualizar(DT, null)

# `quantos` moradores em volta do Tutu, parados num passeio; o resto, longe.
func em_volta(v, quantos: int, raio := 4.0) -> Array:
	var p: Vector2 = v.rotinas.plano(v.tutu.corpo.position)
	var lista := []
	for i in v.rotinas.moradores.size():
		var m = v.rotinas.moradores[i]
		m.esperar()
		m.estado = "passeio_pausa"
		m.tempo = 60.0
		var q: Vector2 = p + (Vector2.from_angle(TAU * i / quantos) * raio if i < quantos else Vector2(60, 60))
		var c: Vector2i = v.rotinas.perto(q)
		m.corpo.position = v.solo_em(Vector3(c.x, 0, c.y)) if i < quantos else Vector3(500, 1, 500)
		if i < quantos:
			lista.append(m)
	return lista

# --- Só os números ----------------------------------------------------------------------------------

func vontade() -> void:
	for a in Habitos.ACOES:
		var h := Habitos.new()
		var tapas := 0
		while h.vontade(a) > 0.0 and tapas < 50:
			h.comecou(a)
			h.fez(a)
			h.ensinar(a, false)
			tapas += 1
		conferir(tapas == 4, "%s: quatro tapas, um por ato, zeram (%d)" % [a, tapas])
		for i in 30:
			h.ensinar(a, true)
			h.fez(a)
		conferir(h.vontade(a) == 0.0, "%s: zero é definitivo, nem carinho nem repetir traz de volta" % a)
	var g := Habitos.new()
	var antes := g.vontade("jogar_gente")
	g.fez("jogar_gente")
	conferir(g.vontade("jogar_gente") > antes and g.vontade("jogar_gente") - antes < 0.01, "Cada ato sobe bem pouquinho")
	for i in 2000:
		g.fez("jogar_gente")
	conferir(g.vontade("jogar_gente") > 0.95 and g.vontade("jogar_gente") <= 1.0, "Sem ninguém corrigir, sobe sem teto (%.2f)" % g.vontade("jogar_gente"))
	g = Habitos.new()
	g.ensinar("madeira", true)
	conferir(is_equal_approx(g.vontade("madeira"), 0.65), "Carinho sobe bem mais")
	for i in 40:
		g.ensinar("madeira", true)
	conferir(g.vontade("madeira") <= 1.0, "Carinho nunca passa de 1")

func sorteio() -> void:
	seed(3)
	var h := Habitos.new()
	# As do cocô só entram com cocô no chão, e comer gente e os milagres uma vez por dia: aqui é a hora comum.
	var todas := Habitos.ACOES.keys().filter(func(a): return not a in ["enterrar", "comer_coco", "jogar_coco", "comer_gente", "chuva", "fogo", "coco_na_porta"] and Habitos.ACOES[a].tipo != "brinquedo")
	var conta := {"": 0}
	for a in todas:
		conta[a] = 0
	var seguidas := 0
	var anterior := ""
	for i in 4000:
		var a := h.sortear(todas)
		conta[a] += 1
		seguidas += int(a != "" and anterior != "" and Habitos.ajuda(a) and Habitos.ajuda(anterior))
		anterior = a
	conferir(conta[""] > 600 and conta.brincar > 500 and conta.jogar_gente > 500 and conta.values().all(func(n): return n > 80), "À toa está sempre no sorteio, e todas saem: %s" % [conta])
	conferir(seguidas == 0, "Nunca duas ajudas seguidas")
	h.acoes.jogar_gente.vontade = 0.0
	conferir(range(2000).all(func(_i): return h.sortear(todas) != "jogar_gente"), "No zero, nunca mais sai")
	h.acoes.madeira.vontade = 0.05
	var so_ela := range(2000).filter(func(_i): return h.sortear(["madeira"]) == "madeira").size()
	conferir(so_ela > 100 and so_ela < 500, "Vontade baixa sozinha não vira certeza: %d de 2000" % so_ela)
	conferir(h.sortear([]) == "", "Sem nada pra fazer, fica à toa")
	# O tipo primeiro. De nascença ou ensinado, com as ações de hoje cada uma pesa a vontade dela, como antes dos tipos.
	h = Habitos.new()
	conferir(h.ACOES.values().all(func(f): return f.tipo == "ajudar" or h.TIPOS.has(f.tipo)), "Toda ação tem tipo com teto")
	var no_sorteio := Habitos.ACOES.keys().filter(func(a): return a != "coco_na_porta" and Habitos.ACOES[a].tipo != "brinquedo")
	for vez in 40:
		if vez > 0:
			h.ensinar(no_sorteio.pick_random(), randf() < 0.5)
		for tipo in h.TIPOS:
			var dele := {}
			for a in no_sorteio:
				if h.ACOES[a].tipo == tipo and h.vontade(a) > 0.0 and randf() < 0.8:
					dele[a] = h.vontade(a)
			if not dele.is_empty() and absf(h.peso_do_tipo(tipo, dele) - dele.values().reduce(func(x, y): return x + y)) > 0.0001:
				conferir(false, "%s com %s pesa %.3f" % [tipo, dele, h.peso_do_tipo(tipo, dele)])
	conferir(true, "O teto não muda o ritmo de hoje")
	# E segura quando o tipo crescer: dez iguais não pesam dez vezes.
	conferir(Habitos.no_teto(3.5, 0.0, 0.39) == 0.39 and is_equal_approx(Habitos.no_teto(3.9, 0.4, 0.39), 0.79), "Tipo cheio fica no teto; o que ele aprendeu a gostar passa")

func indole() -> void:
	var h := Habitos.new()
	conferir(h.indole == 0.0 and h.alvo_da_indole() == 0.0, "Nasce no meio")
	for i in 4:
		h.ensinar("jogar_gente", true)
		h.fez("jogar_gente")
	conferir(h.alvo_da_indole() < -0.3, "Ensinado a jogar gente: vai pro mal (%.2f)" % h.alvo_da_indole())
	h.atualizar(60.0)
	conferir(is_equal_approx(h.indole, -0.05), "E muda devagar")
	var b := Habitos.new()
	for i in 4:
		b.ensinar("jogar_gente", false)
		b.ensinar("madeira", true)
		b.fez("madeira")
	conferir(b.alvo_da_indole() > 0.3, "Ensinado a ajudar: vai pro bem (%.2f)" % b.alvo_da_indole())
	for i in 500:
		b.fez("jogar_gente")
	conferir(b.vivido == -Habitos.VIVIDO_ATE and absf(b.alvo_da_indole()) <= 1.0, "O que ele viveu tem limite")

func dados() -> void:
	var d = Deus.new()
	d.tutu.ensinar("jogar_gente", false)
	d.tutu.fez("madeira")
	d.tutu.comecou("brincar")
	d.tutu.passado = "madeira"
	var salvo: Dictionary = bytes_to_var(var_to_bytes(d.dados()))
	var e = Deus.new()
	e.carregar(salvo)
	conferir(Deus.valido(salvo) and e.tutu.dados() == d.tutu.dados(), "O que ele aprendeu volta igual do save")
	for ruim in [3, {}, {acoes = 1}, {indole = 2.0}, {indole = NAN}, {vivido = 0.9}, {ultimo = 3}, {passado = 1}, {ensinado = 1}, {acoes = {"madeira": {vontade = 1.5, rumo = 0, feitas = 0}}},
			{acoes = {"madeira": {vontade = 0.5, rumo = 2, feitas = 0}}}, {acoes = {"madeira": {vontade = 0.5, rumo = 0, feitas = -1}}}, {acoes = {"madeira": 1}}]:
		var torto := salvo.duplicate(true)
		torto.tutu = salvo.tutu.merged(ruim, true) if ruim is Dictionary and not ruim.is_empty() else ruim
		conferir(not Deus.valido(torto), "Recusa Tutu %s" % [ruim])
	var outro := salvo.duplicate(true)
	outro.tutu.acoes = {"cozinhar": {vontade = 0.5, rumo = 0, feitas = 2}, "madeira": outro.tutu.acoes.madeira}
	outro.tutu.ultimo = "cozinhar"
	e.carregar(outro)
	conferir(Deus.valido(outro) and not e.tutu.acoes.has("cozinhar") and e.tutu.ultimo == "" and is_equal_approx(e.tutu.vontade("brincar"), 0.5), "Ação que não existe não estraga; a que faltava nasce de novo")
	salvo.erase("tutu")
	e.carregar(salvo)
	conferir(Deus.valido(salvo) and is_equal_approx(e.tutu.vontade("jogar_gente"), 0.35), "Save sem nada do Tutu abre com ele de nascença")

# --- No jogo ----------------------------------------------------------------------------------------

func licao() -> void:
	var v = await ilha()
	var t = v.tutu
	var h = v.deus.tutu
	t.vida.comecar("lamber")
	t.animacao.atualizar(1.0, 0.0, false)
	conferir(t.animacao.peso == 1.0, "Lambendo antes da troca")
	t.comer()
	t.animacao.atualizar(0.35, 0.0, false)
	conferir(t.animacao.peso == 0.0 and t.animacao.gesto == "comer" and t.animacao.tronco.position.y > 0.8, "Comer não herda a pose de lamber")
	t.ensinar(true)
	conferir(h.acoes.values().all(func(x): return x.rumo == 0) and v.deus.alinhamento == 15, "Carinho à toa não ensina nada; é só carinho")
	var bar: int = v.deus.alinhamento
	t.ensinar(false)
	conferir(h.acoes.values().all(func(x): return x.rumo == 0) and v.deus.alinhamento == bar, "Tapa à toa não ensina e não deixa o jogador cruel")
	h.comecou("madeira")
	t.terminou("madeira")
	t.atualizar_painel()
	conferir(t.recente == t.JANELA and t.vida.fazendo == "pensar" and t.estado.text.contains("Trouxe madeira"), "Acabou o ato: senta, olha pra mão e a mensagem aparece")
	t.ensinar(true)
	var v1: float = h.vontade("madeira")
	conferir(v1 > 0.6 and t.recente == 0.0, "Carinho logo depois ensina")
	t.atualizar_painel()
	conferir(t.estado.text.contains("Entendeu: pode trazer madeira"), "E ele diz o que entendeu (%s)" % t.estado.text)
	t.ensinar(true)
	t.ensinar(false)
	conferir(is_equal_approx(h.vontade("madeira"), v1), "Uma lição por ato")
	h.comecou("madeira")
	t.terminou("madeira")
	t.vida.largar()
	so_tutu(v, t.JANELA + 0.5)
	v1 = h.vontade("madeira")
	t.ensinar(false)
	conferir(is_equal_approx(h.vontade("madeira"), v1), "Passou o tempo: não ensina mais")
	h.acoes.jogar_gente.vontade = 0.06
	h.comecou("jogar_gente")
	t.terminou("jogar_gente")
	t.ensinar(false)
	t.atualizar_painel()
	conferir(h.vontade("jogar_gente") == 0.0 and t.estado.text.contains("Nunca mais vai jogar gente"), "O tapa que zera avisa (%s)" % t.estado.text)
	await fim(v)

func salvar_gente() -> void:
	var v = await ilha()
	var t = v.tutu
	var h = v.deus.tutu
	var m = em_volta(v, 3)[0]
	t.vitima = m.corpo
	for i in 200:
		t.atualizar(DT, null)
		if t.carga:
			break
	conferir(t.carga == m.corpo and h.ultimo == "jogar_gente" and t.ato_aberto() == "jogar_gente", "Pegou alguém: já dá pra ensinar")
	t.ensinar(false)
	var parado: bool = t.carga == null and v.voos.get(m.corpo, Vector3.ONE) == Vector3.ZERO
	conferir(parado and h.acoes.jogar_gente.rumo == -1 and h.acoes.jogar_gente.feitas == 0, "Tapa na hora: solta sem jogar")
	conferir(v.animo.medo_tutu == 0.0, "E ninguém se assusta")
	# Carinho repetido em cima da mesma maldade (GPTÉCO, 29 dez), com a pessoa nas patas e depois de jogar.
	v.atualizar_voos(DT)
	var barra: int = v.deus.alinhamento
	var outra = em_volta(v, 3)[1]
	h.comecou("jogar_gente")
	t.carga = outra.corpo
	t.segurar = 5.0
	for i in 3:
		t.ensinar(true)
	var nas_patas: bool = v.deus.alinhamento == barra
	h.comecou("jogar_gente")
	t.segurar = 0.0
	t.atualizar(DT, null)
	for i in 3:
		t.ensinar(true)
	conferir(nas_patas and v.deus.alinhamento == barra, "Nenhum carinho em cima da maldade vira bondade do jogador")
	so_tutu(v, t.JANELA + 1.0)
	t.ensinar(true)
	conferir(v.deus.alinhamento > barra, "Passado o ato, carinho volta a ser só carinho")
	h.comecou("jogar_gente")
	t.carga = em_volta(v, 3)[2].corpo
	t.segurar = 5.0
	t.ensinar(true)
	var gosto: float = h.vontade("jogar_gente")
	t.ensinar(false)
	conferir(t.carga == null and h.vontade("jogar_gente") == gosto, "Tapa depois da lição ainda salva a pessoa, sem outra lição")
	for i in 200:
		v.atualizar_voos(DT)
	conferir(m in v.rotinas.moradores and is_instance_valid(m.corpo), "Quem foi salvo continua vivo")
	# Tapa carregando madeira: larga o tronco.
	var n: Node3D = v.rotinas.reservas.keys().filter(func(x): return v.arvores.usa_corpo(x))[0]
	t.arvore = n
	t.corpo.position = n.position + Vector3(0.5, 0, 0)
	so_tutu(v, 1.0)
	conferir(t.carga == n and t.ato_aberto() == "madeira", "Com o tronco também")
	t.ensinar(true)
	conferir(t.carga == n and t.ato_aberto() == "", "Carinho no meio ensina e ele segue levando")
	for i in 4000:
		t.atualizar(DT, null)
		if t.carga == null:
			break
	conferir(h.acoes.madeira.feitas == 1 and t.recente == 0.0, "A mesma viagem não vale outra lição")
	await fim(v)

func medo() -> void:
	var v = await ilha()
	var a = v.animo
	a.bem = 80.0
	var perto := em_volta(v, 2, 3.0)
	var m = perto[0]
	perto[1].corpo.position = Vector3(500, 1, 500)
	conferir(a.assustar_do_tutu("arremesso", m.corpo) == 0.0, "Só a vítima viu: não assusta ninguém")
	perto[1].corpo.position = m.corpo.position + Vector3(2, 0, 0)
	conferir(a.assustar_do_tutu("arremesso", m.corpo) == 16.0 and a.medo == 0.0 and a.medo_tutu == 16.0, "Com testemunha, o medo dele sobe e o do deus fica")
	conferir(a.assustar_do_tutu("arremesso", m.corpo) < 16.0, "Repetir assusta menos")
	conferir(is_equal_approx(a.medo_total(), a.medo_tutu) and a.felicidade() < a.felicidade_do_deus() and a.felicidade_do_deus() == 80.0, "Tira felicidade da vila, mas não da conta do jogador")
	a.medo_tutu = 90.0
	a.bem = 60.0
	a.protecao = 0.0
	a.fazer_contas()
	conferir(a.ritmo <= 1.0 and a.ritmo_da_obra <= 1.0 and a.ritmo_da_fe <= 1.0, "Medo dele não rende trabalho, obra nem fé")
	conferir(a.susto_em(v.mao.ponto) == 0.0, "Ninguém treme da mão por causa dele")
	# A mesma vila com e sem medo do Tutu, com e sem medo do deus: a barra tem de terminar igual (GPTÉCO, 29 dez).
	for caso in [[90.0, 0.0], [72.0, 0.0], [85.0, 30.0], [40.0, 80.0]]:
		var finais := []
		for do_tutu in [0.0, 90.0]:
			a.medo = caso[1]
			a.medo_tutu = do_tutu
			a.protecao = 600.0
			v.cidade.vida = 0.0
			v.deus.alinhamento = 0
			a.falta = 0.0
			for i in 300:
				a.bem = caso[0]
				a.atualizar(1.0)
			finais.append([v.deus.alinhamento, v.cidade.vida, a.medo, a.protecao])
		conferir(finais[0] == finais[1] and finais[0][0] != 0, "Felicidade %d, medo do deus %d: barra igual com e sem medo do Tutu %s" % [caso[0], caso[1], finais[1]])
	a.medo_tutu = 90.0
	for i in 60:
		a.atualizar(1.0)
	conferir(a.medo_tutu < 87.0 and a.medo_tutu > 85.0, "Some 4 por minuto (%.1f)" % a.medo_tutu)
	var salvo: Dictionary = bytes_to_var(var_to_bytes(a.dados()))
	var b = Animo.new(v)
	b.carregar(salvo)
	conferir(Animo.valido(salvo) and b.medo_tutu == a.medo_tutu and b.vezes_tutu == a.vezes_tutu, "Volta igual do save")
	for ruim in [{medo_tutu = -1.0}, {medo_tutu = NAN}, {medo_tutu = 3}, {medo_tutu = 101.0}, {vezes_tutu = 2}, {vezes_tutu = {"xis": 1.0}}, {vezes_tutu = {"arremesso": -1.0}}]:
		conferir(not Animo.valido(salvo.merged(ruim, true)), "Recusa %s" % ruim)
	a.medo_tutu = 0.0
	a.vezes_tutu = {}
	conferir(not a.dados().has("medo_tutu"), "Sem medo dele, o save é o de antes")
	await fim(v)

func a_toa() -> void:
	var v = await ilha()
	var t = v.tutu
	t.passeio = 0.5
	var visto := {}
	var longe := Rect2(v.rotinas.plano(t.corpo.position), Vector2.ZERO)
	var dentro := 0
	for i in roundi(900.0 / DT):
		if i % 2 == 0:
			v.rotinas.atualizar(DT * 2)
		t.atualizar(DT, null)
		var o_que: String = t.vida.fazendo
		if o_que == "" and not t.caminho.is_empty():
			o_que = "anda"
		visto[o_que] = visto.get(o_que, 0) + 1
		var p: Vector2 = v.rotinas.plano(t.corpo.position)
		longe = longe.expand(p)
		for k in v.fixos.size():
			if k != v.indice_tutu and v.tampa(v.fixos[k], 0.5, p):
				dentro += 1
	print("  em 15 min: ", visto, " área ", longe.size)
	conferir(["sentar", "lamber", "cheirar", "deitar", "assistir"].filter(func(x): return visto.has(x)).size() >= 4, "Faz de tudo um pouco")
	conferir(visto.get("anda", 0) < 0.7 * 900.0 / DT, "Não passa a vida andando")
	conferir(longe.size.length() > 40.0, "Anda pela vila toda")
	conferir(dentro == 0, "Sem atravessar prédio")
	# Os 15 minutos podem acabar com ele no meio de uma pose: levanta antes.
	t.chamar_tutu()
	so_tutu(v, 1.2)
	# Qualquer outra coisa vem primeiro.
	for o_que in ["sentar", "deitar", "cheirar", "espreguicar", "lamber", "assistir"]:
		# Sem ato pela metade nem hora de sortear outro caindo no meio da pose.
		t.chamar_tutu()
		t.seguir = 0.0
		t.espera = 9999.0
		t.vida.comecar(o_que)
		so_tutu(v, 1.5)
		var na_pose: bool = t.animacao.peso > 0.9 and t.caminho.is_empty()
		t.chamar_tutu()
		so_tutu(v, 1.2)
		conferir(na_pose and t.vida.fazendo == "" and t.animacao.peso == 0.0, "Chamado no meio de %s: levanta" % o_que)
	t.seguir = 0.0
	t.animacao.posar("brincar", true)
	t.animacao.posar("sentar")
	conferir(t.animacao.mostrada == "brincar", "De uma pose pra outra, fica em pé antes")
	for i in 60:
		t.animacao.atualizar(DT, 0.0, false)
	conferir(t.animacao.mostrada == "sentar" and t.animacao.peso == 1.0, "E chega na outra")
	await fim(v)

func brincar() -> void:
	var v = await ilha()
	var t = v.tutu
	var h = v.deus.tutu
	v.animo.medo_tutu = 5.0
	em_volta(v, 5)
	t.vida.ir_ate("brincar", t.vida.companheiro())
	for i in 400:
		t.atualizar(DT, null)
		if t.vida.brincando():
			break
	conferir(t.vida.brincando() and t.vida.turma.size() >= 2 and t.vida.turma.size() <= t.vida.TURMA, "Junta gente pra brincar (%d)" % t.vida.turma.size())
	conferir(t.vida.turma.all(func(m): return m.player.current_animation in t.vida.GESTOS_DA_BRINCADEIRA and m.disponivel_em > v.rotinas.relogio), "Todo mundo com gesto, e nenhuma tarefa pega ninguém no meio")
	conferir(t.ato_aberto() == "brincar", "Dá pra ensinar durante")
	t.ensinar(true)
	conferir(t.vida.brincando() and h.acoes.brincar.rumo == 1, "Carinho não acaba com a brincadeira")
	var turma: Array = t.vida.turma.duplicate()
	for i in 400:
		v.rotinas.atualizar(DT)
		t.atualizar(DT, null)
		if not t.vida.brincando():
			break
	conferir(h.acoes.brincar.feitas == 1 and is_equal_approx(v.animo.medo_tutu, 2.0), "Acabou: conta uma vez e alivia o medo dele")
	conferir(t.recente == 0.0, "Já tinha valido lição")
	for i in 80:
		v.rotinas.atualizar(DT)
	conferir(turma.all(func(m): return m.estado != "passeio_pausa" or m.player.current_animation not in ["Pular", "Dancar"]), "E cada um segue a vida")
	# Tapa no meio acaba.
	em_volta(v, 4)
	t.vida.ir_ate("brincar", t.vida.companheiro())
	for i in 400:
		t.atualizar(DT, null)
		if t.vida.brincando():
			break
	var na_roda: Array = t.vida.turma.duplicate()
	t.ensinar(false)
	conferir(na_roda.size() > 0 and na_roda.all(func(m): return m.disponivel_em <= v.rotinas.relogio), "Quem brincava já pode pegar tarefa")
	conferir(not t.vida.brincando() and h.acoes.brincar.feitas == 1, "Tapa acaba com a brincadeira e não conta como feita")
	v.rotinas.noite = true
	conferir(t.vida.companheiro() == null, "De noite não chama ninguém")
	await fim(v)

func fogem() -> void:
	var v = await ilha()
	var t = v.tutu
	var h = v.deus.tutu
	v.animo.medo_tutu = 30.0
	em_volta(v, 4, 5.0)
	var feliz: float = v.animo.bem
	t.vida.ir_ate("brincar", t.vida.companheiro())
	var triste := false
	for i in 300:
		t.atualizar(DT, null)
		if t.vida.fazendo == "triste":
			triste = true
			break
	conferir(triste and h.acoes.brincar.feitas == 0 and t.ato_aberto() == "", "Com medo, ninguém brinca: só a cena triste")
	conferir(v.rotinas.moradores.any(func(m): return m.estado == "fugir"), "E saem de perto")
	conferir(v.animo.bem == feliz and v.animo.medo_tutu > 29.0, "Sem perder nada além disso")
	so_tutu(v, 8.0)
	conferir(t.vida.fazendo == "", "Passa sozinho")
	# Quem está à toa se afasta quando ele chega perto; sem medo, ninguém liga.
	for medo_dele in [0.0, 30.0]:
		v.animo.medo_tutu = medo_dele
		var perto := em_volta(v, 3, 2.6)
		for m in perto:
			m.corre_em = 0.0
		t.vida.olhada = 0.0
		so_tutu(v, 0.3)
		conferir((perto.filter(func(m): return m.estado == "fugir").size() > 0) == (medo_dele > 0.0), "Medo %d: %s" % [medo_dele, "se afastam" if medo_dele > 0.0 else "ficam"])
	await fim(v)

func desiste() -> void:
	var v = await ilha()
	var t = v.tutu
	var h = v.deus.tutu
	em_volta(v, 4, 7.0)
	h.acoes.jogar_gente = {vontade = 0.1, rumo = -1, feitas = 3}
	conferir(h.largando("jogar_gente") and not h.largando("madeira"), "Levou tapa e está baixo: tá largando")
	var vezes := range(1000).filter(func(_i): return h.hesita("jogar_gente")).size()
	conferir(vezes > 400 and vezes < 600, "Metade das vezes ele vai e desiste (%d de 1000)" % vezes)
	h.acoes.brincar.vontade = 0.0
	h.acoes.madeira.vontade = 0.0
	var cena := false
	for i in 60:
		t.decidir()
		if t.vida.fazendo == "desistir":
			cena = true
			break
		t.vitima = null
	conferir(cena and t.vitima == null, "A cena sai do sorteio")
	var fases := {}
	for i in 600:
		t.atualizar(DT, null)
		fases[t.vida.fase] = true
		if t.vida.fazendo == "":
			break
	conferir(fases.has("nele") and fases.has("mao") and t.carga == null, "Chega perto, olha, olha pra mão e vai embora %s" % [fases.keys()])
	conferir(h.acoes.jogar_gente.feitas == 3 and t.ato_aberto() == "", "Não fez nada, então não há o que ensinar")
	await fim(v)

func livrinho() -> void:
	var v = await ilha()
	var h = v.deus.tutu
	var l = v.livrinho
	v.definir_ritmo(2)
	l.abrir()
	conferir(l.aberto() and v.lendo_livro() and v.ritmo == 0, "Abre e para o jogo")
	conferir(l.linhas.keys() == Habitos.ACOES.keys() and l.linhas.values().all(func(x): return x.nome.text == "???" and not x.barra.visible and not x.nunca.visible), "Nunca fez nada: tudo ???")
	l.fechar()
	conferir(not v.lendo_livro() and v.ritmo == 2, "Fecha e o jogo volta na mesma velocidade")
	h.acoes.madeira = {vontade = 0.8, rumo = 1, feitas = 2}
	h.acoes.jogar_gente = {vontade = 0.12, rumo = -1, feitas = 2}
	l.abrir()
	var mostra := func(a): return ["barra", "nunca"].filter(func(x): return l.linhas[a][x].visible)
	conferir(l.linhas.madeira.nome.text == "Trazer madeira ou pedra" and mostra.call("madeira") == ["barra"] and mostra.call("jogar_gente") == ["barra"], "O que ele já fez: nome e barrinha")
	conferir(l.linhas.brincar.nome.text == "???" and mostra.call("brincar") == [], "O que ele não fez continua ???, sem barrinha")
	h.acoes.jogar_gente.vontade = 0.0
	l.conferir()
	conferir(mostra.call("jogar_gente") == ["nunca"] and l.linhas.jogar_gente.nunca.text == "nunca mais", "Zerou: nunca mais no lugar da barrinha")
	var textos := FileAccess.get_file_as_string("res://ui/textos.csv").to_lower()
	conferir(not textos.is_empty() and Array(textos.split("
")).all(func(x): return not x.get_slice(",", 1).contains("livrinho") and not x.contains("no livrinho")), "O jogador só lê Aprendizados")
	conferir(l.linhas.values().all(func(x): return not RegEx.create_from_string("[0-9%]").search(x.nome.text)), "Sem número nenhum")
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_ESCAPE
	tecla.pressed = true
	v._unhandled_input(tecla)
	conferir(not l.aberto(), "Esc fecha")
	v.tutu.abrir()
	v.tutu.botoes.TUTU_LIVRINHO.pressed.emit()
	conferir(l.aberto() and v.tutu.menu.visible, "O botão do cartão dele abre, e o cartão espera")
	await fim(v)

func save() -> void:
	var caminho := "user://tutu-%d.save" % Time.get_ticks_usec()
	var j = await abrir(caminho)
	j.comecar()
	var v = j.vila
	v.set_physics_process(false)
	v.rotinas.preparar_mapa()
	var h = v.deus.tutu
	h.comecou("jogar_gente")
	v.tutu.terminou("jogar_gente")
	h.indole = -0.2
	v.tutu.sem_buscar = 219.5
	v.animo.medo_tutu = 12.0
	v.animo.vezes_tutu = {"arremesso": 1.0}
	var antes: Dictionary = h.dados()
	j.salvar()
	j.free()
	j = await abrir(caminho)
	v = j.vila
	v.set_physics_process(false)
	conferir(v.tutu.sem_buscar > 219.0 and v.tutu.sem_buscar <= 219.5, "Pausa de busca volta pelo tempo restante")
	conferir(v.deus.tutu.dados().acoes == antes.acoes and v.deus.tutu.ultimo == "jogar_gente" and is_equal_approx(v.deus.tutu.indole, -0.2), "O Tutu volta com o que aprendeu")
	conferir(v.animo.medo_tutu > 11.5 and v.tutu.recente > 10.0, "O medo dele e a hora de ensinar também")
	v.tutu.ensinar(false)
	conferir(v.deus.tutu.acoes.jogar_gente.rumo == -1, "Dá pra ensinar depois de abrir")
	var torto: Dictionary = Arquivo.ler(caminho)
	torto.deus.tutu.acoes.madeira.vontade = 7.0
	var a := FileAccess.open(caminho, FileAccess.READ)
	conferir(not Deus.valido(torto.deus) and a != null, "Hábito impossível: o save é recusado")
	a.close()
	j.free()
	DirAccess.remove_absolute(caminho)

func abrir(caminho: String):
	var j = preload("res://partida.tscn").instantiate()
	j.caminho = caminho
	root.add_child(j)
	for i in 10:
		await physics_frame
		if j.carregado:
			break
	return j
