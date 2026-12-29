extends "res://tests/tutu_coco_test.gd"

# Rodada 5 do Tutu (ideia 34, 29 dez): chuva e fogo dele. O cartão no Livro, o fôlego, regar, apagar incêndio, brincar com a chama,
# o fogo perigoso com as travas, o tapa que cancela e o save. Nada disso anda a barra, a fé ou os marcos do jogador.
# godot --headless --path godot --script res://tests/tutu_milagres_test.gd [-- nome do caso ...]
const Magia = preload("res://tutu_milagres.gd")

func executar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["os_dois_sexos", "gravida_no_voo", "no_livro", "gosto", "rega", "rega_mudas", "rega_a_toa", "acode", "fogo_longe", "um_por_dia", "brinca", "sem_canto", "perigo_arvore", "perigo_gente", "travas_do_fogo", "distancia", "tapa_cancela", "para_tudo", "milagre_e_save", "solto_varios_dias"]:
		if pedidos.is_empty() or caso in pedidos:
			seed(59)
			print("--- ", caso)
			await call(caso)
	if falhas == 0:
		print("TUDO OK")
	quit(mini(falhas, 1))

func sabendo(v) -> void:
	for c in ["tutu_chuva", "tutu_fogo"]:
		if c not in v.deus.conhecimentos:
			v.deus.conhecimentos.append(c)
	v.ciclo.hora = 200.0
	v.animo.ligado = true

func jogador(v) -> Array:
	v.essencia.conferir()
	# A fé sobe sozinha devagar; um milagre pago tiraria 40.
	return [v.deus.alinhamento, v.rotinas.fe > 15.0, v.deus.essencia, v.deus.ajuda, v.animo.medo, v.deus.marcos.duplicate(true), v.cidade.plantadas, v.deus.lancados.duplicate()]

func ensinado(v) -> void:
	v.animo.protecao = 0.0
	v.deus.tutu.acoes.fogo = {vontade = 0.75, rumo = 1, feitas = 0}

# Uma árvore só, a `d` dele; as outras fora do alcance.
func uma_arvore(v, d := 20.0) -> Node3D:
	for n in v.rotinas.reservas:
		n.position = Vector3(600, 1, 600)
	v.mata.mudas.clear()
	return arvore(v, 8, d)

# Longe da vila, num lugar vazio de verdade.
func so_ele(v) -> void:
	juntar_gente(v, 0)
	for n in v.rotinas.reservas:
		n.position = Vector3(600, 1, 600)
	v.mata.mudas.clear()

# ------------------------------------------------------------------------------------------------------

# Os dois achados do GPTÉCO na rodada 4.
func os_dois_sexos() -> void:
	var v = await ilha(12)
	vila_grande(v, 24)
	var t = v.tutu
	var gente: Array = v.rotinas.moradores
	var m = juntar_gente(v, 1)[0]
	m.mulher = false
	var mulheres := gente.filter(func(x): return x.mulher)
	for x in mulheres.slice(4):
		x.mulher = false
	conferir(t.alvo_de("comer_gente") == m.corpo, "Quatro mulheres e muito homem: um homem pode")
	mulheres[0].mulher = false
	conferir(t.alvo_de("comer_gente") == null, "Três mulheres: nem homem")
	m.idoso = true
	conferir(t.alvo_de("comer_gente") == null, "Nem idoso")
	mulheres[0].mulher = true
	conferir(t.alvo_de("comer_gente") == m.corpo, "Com quatro de novo, o idoso pode")
	conferir(pegar_gente(v), "Pega")
	mulheres[1].idoso = true
	passar(v, 5.0)
	conferir(m in gente and t.carga == null and v.deus.tutu.acoes.comer_gente.feitas == 0, "Faltou mulher enquanto ele segurava: desce vivo")
	await fim(v)

func gravida_no_voo() -> void:
	var v = await ilha(12)
	var t = v.tutu
	v.animo.ligado = true
	var gente := juntar_gente(v, 2, 12.0)
	coco_no_chao(v, 6.0)
	conferir(fazer(v, "jogar_coco") and andar(v, 40.0, func(): return not t.coco.voo.is_empty()), "Joga")
	var m = t.vida.morador(t.coco.voo.alvo)
	m.mulher = true
	m.gravida_ate = INF
	passar(v, 1.0)
	conferir(m.estado != "caido" and v.animo.medo_tutu == 0.0 and arrumado(v) and t.coco.melados.is_empty(), "Engravidou com ele no ar: só suja o chão")
	conferir(gente.size() == 2, "Ninguém se perde")
	await fim(v)

func no_livro() -> void:
	var v = await ilha()
	var e = v.essencia
	var h = v.deus.tutu
	v.deus.essencia = 100
	conferir(not e.aparece("tutu_chuva") and not e.aprender("tutu_chuva") and not e.aprender("tutu_fogo"), "Antes do primeiro milagre, não dá")
	v.livro.conferir()
	conferir(not v.livro.cartoes.tutu_chuva.linha.visible and not v.livro.cartoes.tutu_fogo.linha.visible and v.livro.cartoes.tutu_coletor.linha.visible, "E o cartão nem aparece")
	v.milagres.chover(v.centro_da_praca())
	conferir(not e.aparece("tutu_chuva"), "Chuva refeita ao abrir o save não conta")
	v.rotinas.fe = 100.0
	e.recados.clear()
	v.milagres.gastar("Chuva")
	conferir(v.rotinas.fe == 60.0 and e.aparece("tutu_chuva") and not e.aparece("tutu_fogo") and e.recados.any(func(r): return r.contains(tr("TUTU_CHUVA"))), "Lançou a chuva: só a página da chuva, com um recado")
	var recados: int = e.recados.size()
	v.milagres.gastar("Chuva")
	conferir(e.recados.size() == recados and v.deus.lancados == ["Chuva"], "Um recado só")
	v.livro.conferir()
	conferir(v.livro.cartoes.tutu_chuva.linha.visible and not v.livro.cartoes.tutu_fogo.linha.visible, "O cartão também")
	v.livrinho.conferir()
	conferir(not v.livrinho.linhas.chuva.linha.visible, "Fora do livrinho até aprender")
	var antes: int = v.deus.essencia
	conferir(e.aprender("tutu_chuva") and antes - v.deus.essencia == 10 and not e.aprender("tutu_chuva"), "Custa 10")
	v.rotinas.fe = 100.0
	v.milagres.lancar(v.milagres.bola_de_fogo(v.centro_da_praca()))
	antes = v.deus.essencia
	conferir(e.aprender("tutu_fogo") and antes - v.deus.essencia == 10, "O fogo também")
	v.livrinho.conferir()
	conferir(v.livrinho.linhas.chuva.linha.visible and v.livrinho.linhas.fogo.nome.text == tr("LIVRINHO_NAO_SEI"), "Entram no livrinho como ???")
	h.fez("fogo")
	v.livrinho.conferir()
	conferir(v.livrinho.linhas.fogo.nome.text == "Mexer com fogo" and v.livrinho.linhas.fogo.palavra.text == tr("LIVRINHO_AS_VEZES"), "Fez: aparece")
	await fim(v)

func gosto() -> void:
	var h := Habitos.new()
	conferir(h.vontade("chuva") == 0.5 and h.vontade("fogo") == 0.15 and not h.existe("fogo", []) and h.existe("fogo", ["tutu_fogo"]), "Começa em 0,50 e 0,15, só depois do Livro")
	var carinhos := 0
	while h.vontade("fogo") < Magia.PERIGO:
		h.ensinar("fogo", true)
		carinhos += 1
	conferir(carinhos == 3, "Três carinhos pra ficar perigoso (%d)" % carinhos)
	h.ensinar("fogo", false)
	conferir(h.vontade("fogo") < Magia.PERIGO, "Um tapa já tira o perigo")
	var tapas := 1
	while h.vontade("fogo") > 0.0:
		h.ensinar("fogo", false)
		tapas += 1
	h.ensinar("fogo", true)
	h.fez("fogo")
	conferir(h.vontade("fogo") == 0.0, "Tapa leva a zero, e zero é definitivo (%d)" % tapas)
	h.ensinar("chuva", true)
	conferir(h.vontade("chuva") == 0.65 and h.vontade("madeira") == 0.5, "A chuva não é da família ajudar")

func rega() -> void:
	var v = await ilha()
	sabendo(v)
	var t = v.tutu
	var c = campo(v)
	so_ele(v)
	v.campos.mudar(c, v.campos.DOURADO)
	conferir(t.alvo_de("chuva") == null, "Campo dourado não precisa de chuva")
	v.campos.mudar(c, v.campos.BROTO)
	c.tempo = 10.0
	var antes := jogador(v)
	conferir(t.alvo_de("chuva") == c.no and fazer(v, "chuva") and t.ato_aberto() == "", "Campo crescendo: vai")
	conferir(andar(v, 40.0, func(): return t.milagre.fase == "chamando") and t.ato_aberto() == "chuva" and t.animacao.pose == "chamar_chuva", "Chega perto, ergue as patas, e já dá pra ensinar")
	conferir(t.corpo.position.distance_to(Vector3(c.centro.x, t.corpo.position.y, c.centro.y)) > 8.0, "De fora da chuva")
	conferir(andar(v, 5.0, func(): return v.milagres.chuvas.size() == 1) and not t.milagre.ativo() and t.vida.fazendo == "pensar", "Chove, e ele olha pra mão")
	conferir(andar(v, 3.0, func(): return c.estagio == v.campos.VERDE), "O trigo pula um estágio")
	passar(v, 9.0)
	conferir(v.milagres.chuvas.is_empty() and jogador(v) == antes, "Fé, barra, Essência, ajuda e marcos do jogador não andam: %s" % [jogador(v)])
	conferir(v.deus.tutu.acoes.chuva.feitas == 1 and v.deus.tutu.vivido > 0.0 and t.milagre.descanso > 1100.0, "Conta pra ele, e gasta o fôlego")
	await fim(v)

func rega_mudas() -> void:
	var v = await ilha()
	sabendo(v)
	var t = v.tutu
	so_ele(v)
	conferir(t.alvo_de("chuva") == null, "Sem campo nem muda, não chove")
	var n: Node3D = v.mata.criar("pinheiro", perto_dele(v, 18.0), 100.0)
	conferir(t.alvo_de("chuva") == n and fazer(v, "chuva") and andar(v, 40.0, func(): return v.milagres.chuvas.size() == 1), "Muda também serve")
	var antes: float = v.mata.mudas[n]
	passar(v, 9.5)
	conferir(v.mata.mudas[n] - antes > 170.0, "E cresce uns 3 min (%.0f)" % (v.mata.mudas[n] - antes))
	await fim(v)

# GPTÉCO, rodada 5: colheu, demoliu ou já choveu enquanto ele chamava, e ele larga sem gastar o fôlego.
func rega_a_toa() -> void:
	for como in ["colhido", "demolido", "molhado", "muda", "nada"]:
		var v = await ilha()
		sabendo(v)
		var t = v.tutu
		var c = null
		if como != "muda":
			c = campo(v)
			v.campos.mudar(c, v.campos.BROTO)
			c.tempo = 10.0
		so_ele(v)
		var n: Node3D = v.mata.criar("pinheiro", perto_dele(v, 18.0), 100.0) if c == null else null
		conferir(fazer(v, "chuva") and andar(v, 40.0, func(): return t.milagre.fase == "chamando"), "Vai chamar: %s" % como)
		match como:
			"colhido":
				v.campos.mudar(c, v.campos.PREPARO)
			"demolido":
				v.campos.remover(c.no)
			"molhado":
				v.milagres.chover(Vector3(c.centro.x, 1, c.centro.y))
			"muda":
				v.mata.mudas.erase(n)
		andar(v, 5.0, func(): return not t.milagre.ativo())
		var choveu: bool = v.milagres.chuvas.size() > (1 if como == "molhado" else 0)
		if como == "nada":
			conferir(choveu and t.milagre.descanso > 1100.0, "Sem mudar nada, chove")
		else:
			conferir(not choveu and t.milagre.descanso == 0.0 and v.deus.tutu.acoes.chuva.feitas == 0 and t.animacao.pose == "", "Não chove nem gasta o fôlego: %s" % como)
		await fim(v)

# Explosão que não pega em nada, com outro incêndio longe: não é com ele.
func fogo_longe() -> void:
	var v = await ilha(12)
	sabendo(v)
	var t = v.tutu
	juntar_gente(v, 0)
	var n := uma_arvore(v, 30.0)
	v.deus.tutu.acoes.chuva.vontade = 1.0
	t.vida.largar()
	v.milagres.incendiar(n, 60.0)
	var p: Vector3 = v.solo_em(n.position.lerp(t.corpo.position, 0.6))
	v.milagres.explodir(p)
	conferir(v.milagres.incendios.size() == 1 and not t.milagre.ativo() and t.milagre.descanso == 0.0, "Estourou no vazio: não chama a chuva")
	t.acordar(0.0)
	t.recente = 0.0
	t.milagre.socorrer(n.position)
	conferir(t.milagre.fase == "acudindo", "Onde queima, chama")
	await fim(v)

func acode() -> void:
	var v = await ilha(12)
	sabendo(v)
	var t = v.tutu
	var n := uma_arvore(v, 18.0)
	v.deus.tutu.acoes.chuva.vontade = 1.0
	t.vida.largar()
	v.deus.tutu.mandado = true
	v.milagres.explodir(n.position)
	var barra: int = v.deus.alinhamento
	conferir(n in v.milagres.incendios and t.milagre.fase == "acudindo" and t.ato_aberto() == "chuva", "Pegou fogo por perto: chama a chuva na hora")
	passar(v, 5.0)
	conferir(is_instance_valid(n) and n in v.rotinas.reservas and v.milagres.incendios.is_empty(), "A árvore se salva")
	conferir(v.deus.alinhamento == barra, "O fogo é do jogador, a chuva não")
	passar(v, 9.0)
	# Sem fôlego, longe, ocupado, sem vontade ou só ajudando: não acode.
	for como in ["folego", "longe", "ocupado", "zero", "ajudando", "noite", "nao_sabe"]:
		t.acordar(0.0)
		t.recente = 0.0
		t.milagre.descanso = 100.0 if como == "folego" else 0.0
		v.deus.tutu.acoes.chuva.vontade = 0.0 if como == "zero" else 1.0
		v.deus.tutu.ajudando = como == "ajudando"
		v.rotinas.noite = como == "noite"
		t.seguir = 5.0 if como == "ocupado" else 0.0
		v.deus.conhecimentos.assign([] if como == "nao_sabe" else ["tutu_chuva"])
		n.position = t.corpo.position + Vector3(60 if como == "longe" else 12, 0, 0)
		v.milagres.incendiar(n, 3.0)
		t.milagre.socorrer(n.position)
		conferir(not t.milagre.ativo(), "Não acode: %s" % como)
		v.milagres.apagar(n)
	await fim(v)

func um_por_dia() -> void:
	var v = await ilha()
	sabendo(v)
	var t = v.tutu
	var c = campo(v)
	v.campos.mudar(c, v.campos.BROTO)
	t.milagre.descanso = 5.0
	conferir(t.alvo_de("chuva") == null and t.alvo_de("fogo") == null, "Sem fôlego, nenhum dos dois")
	t.milagre.descanso = 0.0
	conferir(t.alvo_de("chuva") != null and t.alvo_de("fogo") != null, "Com fôlego, os dois")
	v.deus.tutu.ajudando = true
	conferir(t.alvo_de("chuva") == null and t.alvo_de("fogo") == null, "Só ajudando, não")
	v.deus.tutu.ajudando = false
	v.rotinas.noite = true
	conferir(t.alvo_de("chuva") == null and t.alvo_de("fogo") == null, "De noite, não")
	v.rotinas.noite = false
	v.deus.conhecimentos.clear()
	conferir(t.alvo_de("chuva") == null and t.alvo_de("fogo") == null, "Sem aprender no Livro, não")
	await fim(v)

func brinca() -> void:
	var v = await ilha()
	sabendo(v)
	var t = v.tutu
	so_ele(v)
	var arvores: int = v.mata.arvores().size()
	var antes := jogador(v)
	conferir(fazer(v, "fogo") and t.milagre.fase == "indo" and t.milagre.chama == null, "Procura um canto longe de tudo")
	conferir(andar(v, 46.0, func(): return t.milagre.fase == "brincando"), "Chega")
	conferir(t.milagre.isolado(v.rotinas.plano(t.corpo.position)) and t.milagre.chama != null and t.ato_aberto() == "fogo", "A mais de 20 m de tudo, acende na pata")
	t.atualizar_painel()
	conferir(t.estado.text.contains(tr("TUTU_COM_FOGO")), "O cartão: %s" % t.estado.text)
	var no = t.milagre.chama
	conferir(andar(v, 7.0, func(): return not t.milagre.ativo()) and v.deus.tutu.acoes.fogo.feitas == 1 and no.is_queued_for_deletion(), "Brinca e apaga")
	passar(v, 3.0)
	conferir(v.milagres.incendios.is_empty() and v.voos.is_empty() and v.mata.arvores().size() == arvores and v.animo.medo_tutu == 0.0, "Nada queima, ninguém se assusta")
	conferir(jogador(v) == antes and v.deus.tutu.vivido < 0.0 and t.milagre.descanso > 1100.0, "Nada pro jogador; pesa nele e gasta o fôlego")
	t.ensinar(true)
	conferir(absf(v.deus.tutu.vontade("fogo") - 0.405) < 0.01 and v.deus.alinhamento == 0, "Carinho aqui ensina, e não é bondade")
	await fim(v)

func sem_canto() -> void:
	var v = await ilha(12)
	sabendo(v)
	var t = v.tutu
	so_ele(v)
	fazer(v, "fogo")
	conferir(t.milagre.fase == "indo", "Sai")
	# Alguém foi atrás dele.
	var m = v.rotinas.moradores[0]
	andar(v, 46.0, func():
		m.corpo.position = t.corpo.position + Vector3(8, 0, 0)
		return not t.milagre.ativo())
	conferir(v.deus.tutu.acoes.fogo.feitas == 0 and t.milagre.chama == null and t.milagre.descanso == 0.0, "Tem gente por perto: nem acende")
	await fim(v)

func perigo_arvore() -> void:
	var v = await ilha(12)
	sabendo(v)
	ensinado(v)
	var t = v.tutu
	juntar_gente(v, 0)
	var n := uma_arvore(v, 26.0)
	var visto = v.rotinas.moradores[0]
	visto.corpo.position = v.solo_em(n.position + Vector3(12, 0, 0))
	var antes := jogador(v)
	conferir(t.alvo_de("fogo") == n and fazer(v, "fogo") and t.milagre.fase == "cacando", "Ensinado três vezes: vai atrás da árvore")
	conferir(andar(v, 40.0, func(): return t.milagre.fase == "mirando") and t.ato_aberto() == "fogo", "Para a uma distância e acende")
	passar(v, 3.5)
	conferir(t.milagre.fase == "mirando" and v.milagres.incendios.is_empty(), "Segura uns 4 s: dá tempo do tapa")
	conferir(andar(v, 1.5, func(): return not v.voos.is_empty()) and v.voos.keys()[0].has_meta("do_tutu"), "Joga")
	conferir(andar(v, 2.0, func(): return n in v.milagres.incendios), "Acerta")
	conferir(v.animo.medo_tutu > 20.0 and jogador(v) == antes, "Medo do Tutu, com quem viu; nada do jogador (%.0f)" % v.animo.medo_tutu)
	passar(v, 6.0)
	conferir(not is_instance_valid(n) or n not in v.rotinas.reservas, "Queima")
	conferir(v.deus.tutu.acoes.fogo.feitas == 1 and t.milagre.descanso > 1100.0 and v.voos.is_empty(), "Uma vez só")
	await fim(v)

func perigo_gente() -> void:
	var v = await ilha(12)
	sabendo(v)
	ensinado(v)
	var t = v.tutu
	so_ele(v)
	var gente := juntar_gente(v, 4, 22.0)
	var m = gente[0]
	for i in 3:
		gente[i + 1].corpo.position = v.solo_em(m.corpo.position + Vector3(1.2 * (i - 1), 0, 1.0))
	v.familias.definir(gente[1], true, 100.0)
	gente[2].mulher = true
	gente[2].gravida_ate = INF
	var total: int = v.rotinas.moradores.size()
	var antes := jogador(v)
	conferir(t.alvo_de("fogo") in [m.corpo, gente[3].corpo], "Mira num adulto")
	fazer(v, "fogo")
	conferir(andar(v, 60.0, func(): return gente.any(func(x): return x.estado == "em_chamas")), "Joga, e quem estava ali sai correndo em chamas")
	conferir(gente[1].estado != "em_chamas" and gente[2].estado != "em_chamas", "Nunca criança nem grávida")
	passar(v, 14.0)
	conferir(v.rotinas.moradores.size() == total and gente.all(func(x): return x.estado != "em_chamas"), "Ninguém morre")
	conferir(v.animo.medo_tutu > 15.0 and jogador(v) == antes, "A vila tem medo dele, e nada pro jogador")
	await fim(v)

func travas_do_fogo() -> void:
	var v = await ilha(12)
	sabendo(v)
	ensinado(v)
	var t = v.tutu
	juntar_gente(v, 0)
	var n := uma_arvore(v, 26.0)
	conferir(t.milagre.perigoso() and t.alvo_de("fogo") == n, "Perigoso")
	v.animo.protecao = 10.0
	conferir(not t.milagre.perigoso() and t.alvo_de("fogo") == t.corpo, "Na proteção do começo, só brinca")
	v.animo.protecao = 0.0
	v.deus.tutu.acoes.fogo.rumo = 0
	conferir(not t.milagre.perigoso(), "Chegou lá só repetindo: só brinca")
	v.deus.tutu.acoes.fogo.rumo = 1
	var outra: Node3D = v.rotinas.reservas.keys().filter(func(x): return x != n and v.mata.e_arvore(x))[0]
	v.milagres.incendiar(outra, 60.0)
	conferir(t.alvo_de("fogo") == null, "Com outro fogo aceso, nem brinca")
	v.milagres.apagar(outra)
	for como in ["protecao", "fogo", "arvore", "longe"]:
		t.acordar(0.0)
		t.recente = 0.0
		t.milagre.descanso = 0.0
		v.animo.protecao = 0.0
		conferir(fazer(v, "fogo") and andar(v, 60.0, func(): return t.milagre.fase == "mirando"), "Mira")
		match como:
			"protecao":
				v.animo.protecao = 100.0
			"fogo":
				v.milagres.incendiar(outra, 60.0)
			"arvore":
				v.voos[n] = Vector3.ZERO
			"longe":
				n.position += (n.position - t.corpo.position).normalized() * 12.0
		andar(v, 5.0, func(): return not t.milagre.ativo())
		conferir(v.voos.keys().all(func(x): return x in v.caixas) and t.milagre.chama == null and t.milagre.descanso == 0.0 and v.deus.tutu.acoes.fogo.feitas == 0, "Mudou na hora de lançar (%s): a chama apaga" % como)
		v.milagres.apagar(outra)
		v.voos.clear()
		n.position = perto_dele(v, 26.0)
		n.rotation = Vector3.ZERO
	await fim(v)

# De perto demais ele recua; o arremesso acerta de qualquer distância de jogar.
func distancia() -> void:
	var v = await ilha(12)
	sabendo(v)
	ensinado(v)
	var t = v.tutu
	juntar_gente(v, 0)
	for d in [4.0, 9.0, 14.0, 30.0, 40.0]:
		var n := uma_arvore(v, 10.0)
		n.position = v.solo_em(t.corpo.position + (n.position - t.corpo.position).normalized() * d)
		t.acordar(0.0)
		t.recente = 0.0
		t.milagre.descanso = 0.0
		var saiu := fazer(v, "fogo")
		var pegou := andar(v, 60.0, func(): return n in v.milagres.incendios)
		conferir(saiu and pegou, "Árvore a %.0f m: %s" % [d, t.milagre.fase])
		passar(v, 6.0)
	await fim(v)

func tapa_cancela() -> void:
	var v = await ilha(12)
	sabendo(v)
	ensinado(v)
	var t = v.tutu
	juntar_gente(v, 0)
	var n := uma_arvore(v, 26.0)
	conferir(fazer(v, "fogo") and andar(v, 40.0, func(): return t.milagre.fase == "mirando"), "Mirando")
	passar(v, 1.0)
	var barra: int = v.deus.alinhamento
	t.ensinar(false)
	conferir(not t.milagre.ativo() and t.milagre.chama == null and v.deus.tutu.acoes.fogo.rumo == -1 and v.deus.tutu.vontade("fogo") < 0.6, "Tapa cancela e ensina")
	passar(v, 5.0)
	conferir(v.milagres.incendios.is_empty() and is_instance_valid(n) and v.deus.alinhamento == barra and v.deus.tutu.acoes.fogo.feitas == 0, "Nada queima, e o tapa não pesa no jogador")
	ensinado(v)
	fazer(v, "fogo")
	andar(v, 40.0, func(): return t.milagre.fase == "mirando")
	t.ensinar(true)
	conferir(t.milagre.fase == "mirando" and v.deus.alinhamento == barra and andar(v, 6.0, func(): return not v.voos.is_empty()), "Carinho não para, e não é bondade")
	await fim(v)

func para_tudo() -> void:
	var v = await ilha(12)
	sabendo(v)
	var t = v.tutu
	var c = campo(v)
	juntar_gente(v, 0)
	var n := uma_arvore(v, 26.0)
	for par in [["chuva", "indo"], ["chuva", "chamando"], ["fogo", "cacando"], ["fogo", "mirando"]]:
		for como in ["tapa", "chamar", "mandar", "obra", "noite"]:
			t.seguir = 0.0
			v.deus.tutu._init()
			v.deus.tutu.ajudando = false
			t.humor.festa = 0
			ensinado(v)
			v.rotinas.noite = false
			v.ciclo.hora = 200.0
			v.campos.mudar(c, v.campos.BROTO)
			c.tempo = 0.0
			passar(v, 0.7)
			t.acordar(0.0)
			t.recente = 0.0
			t.acabou_ha_pouco = 0.0
			t.milagre.descanso = 0.0
			n.position = perto_dele(v, 26.0)
			if not fazer(v, par[0]) or not andar(v, 40.0, func(): return t.milagre.fase == par[1]):
				conferir(false, "%s: não chegou em %s (%s)" % [par[0], par[1], t.milagre.fase])
				continue
			match como:
				"tapa":
					t.ensinar(false)
				"chamar":
					t.chamar_tutu()
				"mandar":
					t.humor.mandar()
				"obra":
					t.desocupar(true)
				"noite":
					v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 5.0
					passar(v, 0.2)
			if t.milagre.ativo() or t.milagre.chama != null or t.milagre.descanso > 0.0 or not v.milagres.chuvas.is_empty() or not v.voos.is_empty() or t.animacao.pose == "chamar_chuva":
				conferir(false, "%s em %s com %s deixou coisa solta" % [par[0], par[1], como])
	conferir(true, "Tudo o que interrompe para o milagre e guarda o fôlego")
	await fim(v)

func milagre_e_save() -> void:
	var v = await ilha(12)
	sabendo(v)
	ensinado(v)
	v.deus.lancados.assign(["Chuva"])
	v.tutu.milagre.descanso = 777.0
	v = await reabrir(v)
	conferir(absf(v.tutu.milagre.descanso - 777.0) < 0.1 and v.deus.lancados == ["Chuva"] and v.essencia.aparece("tutu_fogo") and v.essencia.sabe("tutu_chuva"), "Fôlego, páginas e conhecimentos voltam")
	v.deus.conhecimentos.erase("tutu_fogo")
	conferir(not v.essencia.aparece("tutu_fogo"), "Sem lançar o fogo, sem página")
	v.deus.conhecimentos.append("tutu_fogo")
	# Mirando: esquece, com o fôlego inteiro. No ar: cai, e continua sendo dele.
	juntar_gente(v, 0)
	var n := uma_arvore(v, 26.0)
	v.tutu.milagre.descanso = 0.0
	v.animo.ligado = true
	conferir(fazer(v, "fogo") and andar(v, 40.0, func(): return v.tutu.milagre.fase == "mirando"), "Mirando")
	v = await reabrir(v)
	conferir(not v.tutu.milagre.ativo() and v.tutu.milagre.descanso == 0.0 and v.voos.is_empty(), "Salvo mirando: esquece")
	juntar_gente(v, 0)
	n = uma_arvore(v, 26.0)
	conferir(fazer(v, "fogo") and andar(v, 60.0, func(): return not v.voos.is_empty()), "Jogou")
	var onde := n.position
	v = await reabrir(v)
	v.animo.ligado = true
	var antes := jogador(v)
	n = v.rotinas.reservas.keys().filter(func(x): return x.position.distance_to(onde) < 0.5)[0]
	conferir(v.voos.size() == 1 and v.tutu.milagre.descanso > 1190.0, "No ar, com o fôlego gasto")
	conferir(andar(v, 2.0, func(): return n in v.milagres.incendios) and jogador(v) == antes, "Cai onde ia cair, e a barra do jogador não anda")
	passar(v, 6.0)
	# Chovendo a chuva dele: também não conta depois de abrir.
	var c = campo(v)
	v.campos.mudar(c, v.campos.BROTO)
	v.milagres.chover(v.solo_em(Vector3(c.centro.x, 0, c.centro.y)), true)
	v = await reabrir(v)
	antes = jogador(v)
	passar(v, 9.5)
	conferir(v.milagres.chuvas.is_empty() and v.campos.lista[0].estagio == v.campos.VERDE and jogador(v) == antes, "Chuva dele salva no meio: rega, e nada pro jogador (%d chuvas, estágio %d, %s, era %s)" % [v.milagres.chuvas.size(), v.campos.lista[0].estagio, jogador(v), antes])
	conferir(Magia.valido(0.0) and Magia.valido(1200.0) and not Magia.valido(-1.0) and not Magia.valido(NAN) and not Magia.valido(1201.0) and not Magia.valido(3) and not Magia.valido("dia"), "Recusa fôlego impossível")
	var d: Dictionary = v.deus.dados()
	conferir(v.deus.valido(d) and not v.deus.valido(d.merged({lancados = 3}, true)) and not v.deus.valido(d.merged({lancados = [3]}, true)), "E lista de milagres torta")
	d.erase("lancados")
	conferir(v.deus.valido(d), "Save sem ela abre")
	await fim(v)

func solto_varios_dias() -> void:
	var v = await ilha(12)
	vila_grande(v, 40)
	sabendo(v)
	ensinado(v)
	v.campos.mudar(campo(v), v.campos.BROTO)
	var t = v.tutu
	var h = v.deus.tutu
	for a in ["chuva", "fogo"]:
		h.acoes[a].vontade = 0.9
	h.acoes.comer_gente.vontade = 0.0
	t.espera = 5.0
	t.passeio = 2.0
	for m in v.rotinas.moradores:
		m.disponivel_em = 0.0
		var q: Vector2i = v.rotinas.perto(v.cidade.praca.centro + Vector2.from_angle(m.id * 2.4) * (8.0 + m.id % 9))
		m.corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
	var preso := 0.0
	var pior := 0.0
	var vezes := []
	var feitas := 0
	for i in 36000:
		v._physics_process(DT)
		preso = preso + DT if t.milagre.ativo() else 0.0
		pior = maxf(pior, preso)
		if h.acoes.chuva.feitas + h.acoes.fogo.feitas > feitas:
			feitas = h.acoes.chuva.feitas + h.acoes.fogo.feitas
			vezes.append(i * DT)
		if i % 6000 == 0:
			await process_frame
	conferir(feitas >= 2 and range(1, vezes.size()).all(func(i): return vezes[i] - vezes[i - 1] >= 1199.0), "Um por dia, dos dois juntos: %s, chuva %d e fogo %d" % [vezes, h.acoes.chuva.feitas, h.acoes.fogo.feitas])
	conferir(pior < 60.0 and v.rotinas.moradores.size() >= 40, "Nunca fica preso (%.0f s), e ninguém morre" % pior)
	await fim(v)
