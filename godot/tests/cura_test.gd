extends "res://tests/vida_test.gd"

# Milagre da Cura (Jean, 2 jan 2027): fé de cada milagre, área, quanto cura e quem, duas névoas, alinhamento, sinal, desenho,
# Tutu se recuperando, save no meio e 300 moradores.
# godot --headless --path godot --script res://tests/cura_test.gd [-- curar_caso]
const Cura = preload("res://cura.gd")
const DA_CURA := ["curar_custo", "curar_clique", "curar_alcance", "curar_quanto", "curar_trabalhando", "curar_duas_nevoas", "curar_alinhamento",
	"curar_inimigo", "curar_sinal", "curar_morto", "curar_tutu_deitado", "curar_tutu_no_caminho", "curar_tutu_na_arvore", "curar_desenho", "curar_mao",
	"curar_save", "curar_save_estragado", "curar_trezentos"]

func clique(v, onde: Vector2, apertou: bool, chao: Variant) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = apertou
	e.position = onde
	v.milagres.mouse(e, chao)

func botao_de(v, nome: String) -> Vector2:
	return v.milagres.barra.get_node(nome).get_global_rect().get_center()

func escolher(v, nome: String) -> void:
	clique(v, botao_de(v, nome), true, null)
	clique(v, botao_de(v, nome), false, null)

func lancar_em(v, chao: Vector3) -> void:
	clique(v, Vector2(720, 300), true, chao)
	clique(v, Vector2(720, 300), false, chao)

# Só a névoa: a cura natural e o resto da vila ficam parados.
func nevoa(v, segundos: float) -> void:
	for i in roundi(segundos / PASSO):
		v.milagres.atualizar(PASSO)

func lugar(v, x: float, z := 75.0) -> Vector3:
	return v.solo_em(Vector3(x, 0, z))

func curar_custo() -> void:
	var v = await ilha()
	var m = v.milagres
	conferir(m.CUSTO == {"Chuva": 40, "Fogo": 40, "Cura": 60, "Gravidade": 100}, "Chuva e Fogo 40, Cura 60, Gravidade 100")
	for nome in m.CUSTO:
		conferir(m.barra.get_node(nome).text.contains(str(m.CUSTO[nome])), "%s mostra %d" % [nome, m.CUSTO[nome]])
	v.rotinas.fe = 59.9
	m.mirar(null)
	conferir(m.barra.get_node("Cura").disabled and not m.barra.get_node("Chuva").disabled and not m.barra.get_node("Fogo").disabled, "Com 59,9 só a Cura fica apagada")
	escolher(v, "Cura")
	conferir(m.escolha == "" and v.construcao.aviso.text.contains("Falta"), "Clicar explica que falta fé")
	v.construcao.aviso.text = ""
	v.rotinas.fe = 45.0
	v.cursor = botao_de(v, "Cura")
	m.mirar(null)
	conferir(v.construcao.aviso.text.contains("Falta fé: 15"), "E a dica conta o que falta pra ela (%s)" % v.construcao.aviso.text)
	v.cursor = Vector2(720, 300)
	m.mirar(null)
	v.rotinas.fe = 60.0
	escolher(v, "Cura")
	conferir(m.escolha == "Cura", "Com 60 escolhe")
	m.cancelar()
	conferir(v.rotinas.fe == 60.0 and m.cura.nevoas.is_empty(), "Cancelar não gasta")
	v.rotinas.fe = 200.0
	escolher(v, "Chuva")
	lancar_em(v, lugar(v, 40))
	conferir(v.rotinas.fe == 160.0 and m.chuvas.size() == 1, "A chuva segue em 40")
	escolher(v, "Fogo")
	clique(v, Vector2(720, 300), true, lugar(v, 40))
	m.lancar(v.segurado)
	conferir(v.rotinas.fe == 120.0, "O fogo também")
	await fim(v)

func curar_clique() -> void:
	var v = await ilha()
	var m = v.milagres
	v.rotinas.fe = 100.0
	var onde: Vector3 = v.alcance.prender(lugar(v, 42))
	escolher(v, "Cura")
	m.mirar(onde)
	conferir(m.mira.visible and perto(m.mira.scale.x * m.RODA, 8.0), "A roda mostra os 8 m")
	lancar_em(v, onde)
	conferir(v.rotinas.fe == 40.0 and m.cura.nevoas.size() == 1 and m.cura.nevoas[0].centro.distance_to(onde) < 0.01 and m.escolha == "", "Nasce onde clicou e custa 60, uma vez")
	nevoa(v, 5.0)
	conferir(m.cura.nevoas.size() == 1 and m.cura.nevoas[0].no.position.distance_to(onde) < 0.01, "Fica parada")
	nevoa(v, 4.9)
	var ainda: bool = m.cura.nevoas.size() == 1
	nevoa(v, 0.2)
	conferir(ainda and m.cura.nevoas.is_empty(), "Dura 10 s")
	conferir("Cura" in v.deus.lancados and not v.essencia.CONHECIMENTOS.values().any(func(c): return c.get("milagre", "") == "Cura"), "E o Tutu não aprende")
	escolher(v, "Chuva")
	m.mirar(onde)
	conferir(m.mira.visible and perto(m.mira.scale.x, 1.0), "A roda da chuva segue com 10 m")
	await fim(v)

func curar_alcance() -> void:
	var v = await ilha()
	var antes: bool = v.alcance.livre
	v.alcance.livre = false
	var longe := lugar(v, 42)
	for x in range(42, 110, 4):
		var p = v.solo_em(Vector3(x, 0, 75))
		if p != null:
			longe = p
	v.rotinas.fe = 100.0
	escolher(v, "Cura")
	var preso: Vector3 = v.alcance.prender(longe)
	lancar_em(v, longe)
	var n: Dictionary = v.milagres.cura.nevoas[0]
	conferir(preso.distance_to(longe) > 1.0 and n.centro.distance_to(preso) < 0.01 and v.alcance.alcanca(v.rotinas.plano(n.centro), 0.05), "Fora da área, cai no fim da folga, como a chuva")
	v.alcance.livre = antes
	await fim(v)

func curar_quanto() -> void:
	var v = await ilha()
	var t := tres_idades(v)
	var centro := lugar(v, 54)
	por_em(v, t.idoso, Vector2(54, 75))
	por_em(v, t.crianca, Vector2(54 + 7.8, 75))
	por_em(v, t.adulto, Vector2(54 + 8.2, 75))
	v.tutu.corpo.position = lugar(v, 54, 79)
	for quem in [t.idoso, t.crianca, t.adulto, v.tutu]:
		deixar_com(v, quem, 0.2)
		quem.vital.calma = 0.0
	v.milagres.cura.abrir(centro)
	nevoa(v, 1.0)
	conferir(perto(v.vida.parte(t.idoso), 0.25, 0.001) and perto(v.vida.parte(t.crianca), 0.25, 0.001), "5% por segundo, desde o começo, até a beira, mesmo logo depois do dano")
	nevoa(v, 10.0)
	conferir(perto(v.vida.parte(t.idoso), 0.7, 0.001) and perto(v.vida.pontos(t.crianca), 42.0, 0.1), "Metade da vida máxima em 10 s (idoso %.0f de 80, criança %.0f de 60)" % [v.vida.pontos(t.idoso), v.vida.pontos(t.crianca)])
	conferir(perto(v.vida.parte(v.tutu), 0.7, 0.001), "O Tutu também (%.0f de 800)" % v.vida.pontos(v.tutu))
	conferir(perto(v.vida.parte(t.adulto), 0.2, 0.0001), "A 8,2 m, nada")
	deixar_com(v, t.idoso, 0.9)
	v.milagres.cura.abrir(centro)
	nevoa(v, 5.0)
	conferir(v.vida.inteiro(t.idoso), "Não passa de 100%")
	# Velocidade alta: passos grandes curam o mesmo.
	nevoa(v, 6.0)
	deixar_com(v, t.idoso, 0.2)
	v.milagres.cura.abrir(centro)
	for i in 40:
		v.milagres.atualizar(0.3)
	conferir(perto(v.vida.parte(t.idoso), 0.7, 0.001), "Com passo grande dá o mesmo (%.3f)" % v.vida.parte(t.idoso))
	# Entrou no meio, só cura o que ficou.
	deixar_com(v, t.adulto, 0.2)
	v.milagres.cura.abrir(centro)
	nevoa(v, 6.0)
	por_em(v, t.adulto, Vector2(54, 75))
	nevoa(v, 6.0)
	conferir(perto(v.vida.parte(t.adulto), 0.4, 0.004), "Quem entra aos 6 s ganha só 4 s")
	await fim(v)

func curar_trabalhando() -> void:
	var v = await ilha()
	var m = adulto(v)
	deixar_com(v, m, 0.3)
	m.estado = "trabalhar"
	v.milagres.cura.abrir(m.corpo.position)
	nevoa(v, 2.0)
	conferir(perto(v.vida.parte(m), 0.4, 0.001) and m.estado == "trabalhar" and not m.vital.manco, "Cura quem trabalha, sem tirar do serviço, e para de mancar")
	nevoa(v, 9.0)
	# Dentro de casa, dormindo, e pendurado na mão: a área conta do mesmo jeito.
	for estado in ["em_casa", "suspenso"]:
		deixar_com(v, m, 0.3)
		m.estado = estado
		m.corpo.visible = estado != "em_casa"
		v.milagres.cura.abrir(m.corpo.position)
		nevoa(v, 2.0)
		conferir(perto(v.vida.parte(m), 0.4, 0.001), "Também cura: %s" % estado)
		nevoa(v, 9.0)
	await fim(v)

func curar_duas_nevoas() -> void:
	var v = await ilha()
	var m = tres_idades(v).adulto
	por_em(v, m, Vector2(54, 75))
	deixar_com(v, m, 0.1)
	v.milagres.cura.abrir(lugar(v, 54))
	v.milagres.cura.abrir(lugar(v, 57))
	nevoa(v, 4.0)
	conferir(perto(v.vida.parte(m), 0.3, 0.001), "Duas em cima da mesma pessoa curam como uma (%.2f)" % v.vida.parte(m))
	conferir(v.deus.alinhamento == 30, "E só a que curou puxa pro bem")
	nevoa(v, 7.0)
	v.milagres.cura.abrir(lugar(v, 54))
	nevoa(v, 5.0)
	v.milagres.cura.abrir(lugar(v, 54))
	deixar_com(v, m, 0.1)
	nevoa(v, 8.0)
	conferir(perto(v.vida.parte(m), 0.5, 0.004), "Emendadas, a segunda continua de onde a primeira parou (%.2f)" % v.vida.parte(m))
	await fim(v)

func curar_alinhamento() -> void:
	var v = await ilha()
	var m = tres_idades(v).adulto
	por_em(v, m, Vector2(54, 75))
	var onde := lugar(v, 54)
	v.milagres.cura.abrir(onde)
	nevoa(v, 11.0)
	conferir(v.deus.alinhamento == 0 and v.milagres.cura.curando.is_empty(), "Todo mundo inteiro: não conta")
	v.vida.ferir(m, 90.0, "pedra")
	v.milagres.cura.abrir(onde + Vector3(20, 0, 0))
	nevoa(v, 11.0)
	conferir(v.deus.alinhamento == 0, "Ferido fora da área: também não")
	v.milagres.cura.abrir(onde)
	nevoa(v, 11.0)
	conferir(v.deus.alinhamento == v.deus.ATOS.chuva and v.deus.ATOS.cura == v.deus.ATOS.chuva, "Curou alguém: o mesmo que a chuva útil, uma vez")
	v.vida.ferir(m, 50.0, "pedra")
	v.milagres.cura.abrir(onde)
	nevoa(v, 11.0)
	conferir(v.deus.alinhamento == 30 + 21, "Repetir vale cada vez menos, como a chuva (%d)" % v.deus.alinhamento)
	conferir(v.deus.agir("chuva") == 30, "Sem gastar o contador da chuva")
	await fim(v)

class ComInimigo extends "res://vida.gd":
	var outro = null
	func tipo(quem) -> String:
		return "inimigo" if quem == outro else super(quem)

func curar_inimigo() -> void:
	var v = await ilha()
	var t := tres_idades(v)
	v.vida = ComInimigo.new(v)
	v.vida.outro = t.adulto
	for m in [t.adulto, t.idoso]:
		por_em(v, m, Vector2(54, 75))
		deixar_com(v, m, 0.2)
	v.milagres.cura.abrir(lugar(v, 54))
	nevoa(v, 2.0)
	conferir(t.adulto.vital.parte == 0.2 and perto(t.idoso.vital.parte, 0.3, 0.001) and not v.milagres.cura.curando.has(t.adulto), "Inimigo dentro da névoa não cura nem ganha sinal")
	await fim(v)

func curar_sinal() -> void:
	var v = await ilha()
	var t := tres_idades(v)
	var b = v.barras_de_vida
	var c = v.milagres.cura
	for m in [t.adulto, t.idoso, t.crianca]:
		por_em(v, m, Vector2(54, 75))
	deixar_com(v, t.adulto, 0.5)
	deixar_com(v, t.idoso, 0.95)
	c.abrir(lugar(v, 54))
	nevoa(v, 0.5)
	b.atualizar(v)
	conferir(c.curando.keys().size() == 2 and b.sinais.has(t.adulto) and b.sinais.has(t.idoso) and not b.sinais.has(t.crianca), "Sinal só em quem está recuperando")
	conferir(b.quais.is_empty(), "E sem abrir a barra de quem não está no vermelho")
	nevoa(v, 1.0)
	conferir(not c.curando.has(t.idoso) and c.curando.has(t.adulto), "Completou: o sinal some")
	por_em(v, t.adulto, Vector2(70, 75))
	nevoa(v, PASSO)
	conferir(c.curando.is_empty(), "Saiu: some")
	por_em(v, t.adulto, Vector2(54, 75))
	v.vida.levar_fogo(t.adulto, 2.9)
	nevoa(v, PASSO)
	conferir(c.curando.is_empty(), "Em chamas não tem sinal")
	t.adulto.vital.queima = 0.0
	nevoa(v, PASSO)
	conferir(c.curando.has(t.adulto), "Apagou: volta")
	nevoa(v, 10.0)
	b.atualizar(v)
	conferir(c.curando.is_empty() and b.sinais.is_empty(), "Acabou a névoa: some")
	var arte: Texture2D = Barras.sinal()
	conferir(arte != null and arte.get_size() == Vector2.ONE * (Barras.SINAL + Barras.MARGEM * 2.0) * 4.0, "A arte do sinal, com a borda (%s)" % arte.get_size())
	await process_frame
	await process_frame
	await fim(v)

func curar_morto() -> void:
	var v = await ilha()
	var m = tres_idades(v).adulto
	por_em(v, m, Vector2(54, 75))
	v.vida.ferir(m, 999.0, "pedra")
	v.milagres.cura.abrir(lugar(v, 54))
	nevoa(v, 3.0)
	conferir(not vivo(v, m) and m.vital.parte == 0.0 and v.deus.alinhamento == 0, "Morto não volta")
	await fim(v)

# A névoa em cima dele, no passo do Tutu.
func tutu_na_nevoa(v, segundos: float, pronto := Callable()) -> float:
	for i in roundi(segundos / PASSO):
		if pronto.is_valid() and pronto.call():
			return i * PASSO
		v.milagres.atualizar(PASSO)
		v.tutu.atualizar(PASSO, null)
		v.vida.atualizar(PASSO)
	return segundos

func volta_a_agir(v, nome: String) -> void:
	tutu_na_nevoa(v, 5.0)
	var t = v.tutu
	conferir(v.vida.inteiro(t) and not v.vida.recuperando and v.recanto.fazendo != v.recanto.DORMIR and t.vida.fazendo != "deitar", "%s: levantou com 100%% e está livre" % nome)
	conferir(t.ir(v.rotinas.plano(t.corpo.position) + Vector2(6, 0)) or t.ir(v.rotinas.plano(t.corpo.position) + Vector2(0, 8)), "%s: volta a andar" % nome)

func curar_tutu_deitado() -> void:
	var v = await ilha()
	com_recanto(v)
	var t = v.tutu
	t.por_em(Vector2(60, 75), 0.0)
	v.vida.ferir(t, 900.0, "pedra")
	so_tutu(v, 90.0, func(): return v.vida.deitado)
	conferir(v.recanto.dormindo(), "Deitado no Recanto")
	var antes: float = t.vital.parte
	v.milagres.cura.abrir(t.corpo.position)
	tutu_na_nevoa(v, 10.0)
	conferir(perto(t.vital.parte - antes, 0.5 + 0.05, 0.01) and v.vida.recuperando and v.deus.alinhamento == 30, "Uma névoa dá metade, somada ao descanso (%.2f), e ele segue deitado até 100%%" % t.vital.parte)
	v.milagres.cura.abrir(t.corpo.position)
	tutu_na_nevoa(v, 10.0, func(): return v.vida.inteiro(t))
	volta_a_agir(v, "No Recanto")
	await fim(v)

func curar_tutu_no_caminho() -> void:
	var v = await ilha()
	com_recanto(v)
	var t = v.tutu
	t.por_em(Vector2(60, 75), 0.0)
	v.vida.ferir(t, 900.0, "pedra")
	so_tutu(v, 0.5)
	conferir(v.vida.recuperando and not v.vida.deitado and not t.caminho.is_empty(), "Zerado, andando pro Recanto")
	t.vital.parte = 0.99
	v.milagres.cura.abrir(t.corpo.position)
	tutu_na_nevoa(v, 2.0, func(): return not v.vida.recuperando)
	volta_a_agir(v, "No caminho")
	await fim(v)

func curar_tutu_na_arvore() -> void:
	var v = await ilha()
	var t = v.tutu
	t.por_em(Vector2(60, 75), 0.0)
	v.vida.ferir(t, 900.0, "pedra")
	so_tutu(v, 90.0, func(): return v.vida.deitado)
	conferir(t.vida.fazendo == "deitar", "Sem Recanto, deitado ao pé da Árvore")
	for i in 2:
		v.milagres.cura.abrir(t.corpo.position)
		tutu_na_nevoa(v, 10.0)
	volta_a_agir(v, "Na Árvore")
	await fim(v)

func curar_desenho() -> void:
	var v = await ilha()
	var c = v.milagres.cura
	# Uma ladeira: o canto mais inclinado perto da vila.
	var onde := lugar(v, 54)
	var maior := 0.0
	for x in range(-80, 90, 6):
		for z in range(-80, 90, 6):
			var h: float = v.relevo.altura_em(x, z)
			var outro: float = v.relevo.altura_em(x + 6, z)
			if h > 2.0 and outro > 2.0 and absf(h - outro) > maior:
				maior = absf(h - outro)
				onde = Vector3(x, h, z)
	c.abrir(onde)
	var n: Dictionary = c.nevoas[0]
	conferir(n.no is MeshInstance3D and n.no.mesh.get_surface_count() == 1 and n.no.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Uma malha só, sem sombra")
	var pontos: PackedVector3Array = n.no.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var pior := Vector2(INF, -INF)
	var beira := 0.0
	for p in pontos:
		var q: Vector3 = onde + p
		var acima: float = q.y - maxf(0.0, v.relevo.altura_em(q.x, q.z))
		pior = Vector2(minf(pior.x, acima), maxf(pior.y, acima))
		beira = maxf(beira, Vector2(p.x, p.z).length())
	var alto: float = Barras.CABECA * adulto(v).corpo.scale.y
	conferir(maior > 1.0 and pior.x > 0.09 and pior.y < 0.415 and pior.y < alto * 0.5 and perto(beira, 8.0), "Na ladeira (%.1f m em 6) fica entre %.2f e %.2f m do chão, abaixo da cintura (%.2f), e vai até 8 m" % [maior, pior.x, pior.y, alto * 0.5])
	var idade := func() -> float: return n.material.get_shader_parameter("idade")
	conferir(perto(idade.call(), 0.0) and n.broto.position.y > Cura.NO_CHAO + 0.5, "Começa com o broto no alto")
	nevoa(v, 1.0)
	conferir(perto(idade.call(), 1.0) and perto(n.broto.position.y, Cura.NO_CHAO), "Em 1 s ele pousou")
	nevoa(v, 8.5)
	var luz: float = n.broto.get_child(1).mesh.material.albedo_color.a
	conferir(perto(idade.call(), 9.5) and perto(luz, 0.5, 0.02), "Aos 9,5 s está sumindo (%.2f)" % luz)
	v.milagres.atualizar(0.0)
	conferir(perto(idade.call(), 9.5), "Em pausa não anda")
	conferir(c.cores() == Cura.CORES.equilibrio, "Equilíbrio")
	v.deus.alinhamento = 10000
	conferir(c.cores()[0].is_equal_approx(Cura.CORES.aurora[0]) and c.cores()[1].is_equal_approx(Cura.CORES.aurora[1]), "Aurora")
	v.deus.alinhamento = -10000
	nevoa(v, PASSO)
	conferir(c.cores()[0].is_equal_approx(Cura.CORES.eclipse[0]) and n.material.get_shader_parameter("cor_fio").is_equal_approx(Cura.CORES.eclipse[1]), "Eclipse, e a névoa no chão acompanha")
	for nome in ["cura/Cura.svg", "cura/Sinal.svg", "cura/Nevoa.png", "milagres/Chuva.svg", "milagres/Fogo.svg", "milagres/Gravidade.svg"]:
		conferir(Cura.arte(nome) != null and Cura.arte(nome).get_width() > 0, "Arte %s" % nome)
	await fim(v)

func curar_mao() -> void:
	var v = await ilha()
	var c = v.milagres.cura
	v.rotinas.fe = 100.0
	var onde := lugar(v, 42)
	v.cursor = v.camera.unproject_position(onde)
	escolher(v, "Cura")
	for i in 40:
		v._physics_process(1.0 / 60)
	conferir(c.na_mao.visible and c.na_mao.position.distance_to(v.mao.ponto) < 1.0 and c.na_mao.position.y < v.mao.ponto.y and c.na_mao.position.y > onde.y, "O broto de luz fica por baixo da ponta dos dedos, acima do chão")
	conferir(v.mao.mao.global_basis.y.normalized().y > 0.8 and v.mao.curvas.x > 0.3, "Palma pra baixo, dedos curvos")
	v.milagres.cancelar()
	v._physics_process(1.0 / 60)
	conferir(not c.na_mao.visible, "Cancelou: some")
	await fim(v)

func curar_save() -> void:
	var v = await ilha()
	var t := tres_idades(v)
	por_em(v, t.adulto, Vector2(54, 75))
	deixar_com(v, t.adulto, 0.2)
	v.rotinas.fe = 77.0
	conferir(not Arquivo.capturar(v).has("nevoas"), "Sem névoa, nada no save")
	v.milagres.cura.abrir(lugar(v, 54))
	nevoa(v, 4.0)
	v.milagres.cura.abrir(lugar(v, 20))
	nevoa(v, 1.0)
	var w = await abrir_outra(v)
	var c = w.milagres.cura
	var m = w.rotinas.moradores.filter(func(q): return q.id == t.adulto.id)[0]
	conferir(c.nevoas.size() == 2 and perto(c.nevoas[0].tempo, 5.0) and perto(c.nevoas[1].tempo, 9.0) and c.nevoas[0].util and not c.nevoas[1].util, "As duas voltam com o que faltava")
	conferir(perto(c.nevoas[0].material.get_shader_parameter("idade"), 5.0) and c.nevoas[0].centro.distance_to(v.milagres.cura.nevoas[0].centro) < 0.01, "No mesmo lugar e na mesma fase")
	var de_antes: int = w.deus.alinhamento
	nevoa(w, 6.0)
	conferir(perto(w.vida.parte(m), 0.7, 0.004) and w.deus.alinhamento == de_antes and perto(w.rotinas.fe, 77.0, 0.5), "Cura o que faltava (%.2f), sem puxar pro bem nem cobrar de novo" % w.vida.parte(m))
	w.queue_free()
	await fim(v)

func curar_save_estragado() -> void:
	var v = await ilha()
	v.milagres.cura.abrir(lugar(v, 54))
	var d := Arquivo.capturar(v)
	var caminho := "user://cura-ruim-%d.save" % Time.get_ticks_usec()
	var bom := {centro = Vector3(1, 2, 3), tempo = 5.0, util = false}
	for ruim in [3, [4], [{}], [bom.merged({tempo = 11.0}, true)], [bom.merged({tempo = 0.0}, true)], [bom.merged({tempo = NAN}, true)], [bom.merged({util = 1}, true)], [bom.merged({centro = Vector3(NAN, 0, 0)}, true)]]:
		var copia := d.duplicate(true)
		copia.nevoas = ruim
		Arquivo.gravar(caminho, copia)
		conferir(Arquivo.ler(caminho).is_empty(), "Recusa %s" % [ruim])
	await fim(v)

func curar_trezentos() -> void:
	var v = await ilha()
	var centro := lugar(v, 54)
	while v.rotinas.moradores.size() < 300:
		v.rotinas.registrar(v.criar_aldeao(centro), null)
	for m in v.rotinas.moradores:
		por_em(v, m, Vector2(54, 75) + Vector2.from_angle(randf() * TAU) * randf() * 7.0)
		deixar_com(v, m, 0.3)
	var antes := Time.get_ticks_usec()
	v.milagres.cura.abrir(centro)
	var nascer := (Time.get_ticks_usec() - antes) / 1000.0
	antes = Time.get_ticks_usec()
	for i in 100:
		v.milagres.cura.atualizar(PASSO)
	var passo := (Time.get_ticks_usec() - antes) / 100000.0
	print("Nascer a névoa: %.2f ms; 300 feridos dentro dela: %.3f ms por passo" % [nascer, passo])
	conferir(v.milagres.cura.curando.size() == 300 and passo < 1.5 and nascer < 30.0, "300 feridos na mesma névoa não pesam")
	await fim(v)

func executar() -> void:
	var pedido := OS.get_cmdline_user_args()
	for caso in DA_CURA:
		if pedido.is_empty() or caso in pedido:
			await call(caso)
	conferir(casos == DA_CURA.size() or not pedido.is_empty(), "Todos os casos foram até o fim (%d)" % casos)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
