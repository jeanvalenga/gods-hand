extends "res://tests/comeco_test.gd"

# godot --headless --path . --script res://tests/piso_test.gd -- [casos]
# Só estrada de ladrilho (Jean, 1 jan): sai da praça e de qualquer rua sem aprender nada, por pedra, e nada põe terra na ilha.
# Os outros casos ligam a terra guardada (construcao.TERRA_LIGADA): o que cada uma gasta e quanto se anda nela, a emenda que
# o ladrilho não faz com ela, a troca por cima da rua pronta e o save.
const LADRILHO := "Estrada de ladrilho"
const Construcao = preload("res://construcao.gd")
var c
var r

func testar() -> void:
	seed(27)
	Avora.agrupar_passos = false
	Avora.plantar_em = preload("res://praca.gd").REGIAO.centro
	# Aqui cada rua é contada.
	preload("res://semente.gd").com_ruas = false
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["so_ladrilho", "so_ladrilho_no_save", "ritmo", "obra_de_terra", "obra_de_ladrilho", "emenda", "puxar", "trocar", "troca_sem_pedra", "troca_no_save", "troca_e_martelo", "saves"]:
		if pedidos.is_empty() or caso in pedidos:
			print("--- ", caso)
			Construcao.TERRA_LIGADA = not caso.begins_with("so_ladrilho")
			await call(caso)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func ilha():
	var v = await nova()
	c = v.construcao
	r = v.rotinas
	c.demolicao.so_pedaco_forcado = false
	for n in v.caixas.duplicate():
		if n in r.reservas:
			v.remover_arvore(n)
	gastar(v, "madeira")
	gastar(v, "pedra")
	return v

func p3(v, p: Vector2) -> Vector3:
	var q: Vector2 = c.cidade(p.x, p.y)
	return v.solo_em(Vector3(q.x, 0, q.y))

func trilha(pontos: Array) -> PackedVector2Array:
	return PackedVector2Array(pontos.map(func(p): return c.cidade(p.x, p.y)))

func rua(pontos: Array, piso := "terra", prontos := 99) -> Dictionary:
	var t := trilha(pontos)
	var feitos := []
	var pagos := []
	for k in maxi(1, ceili(c.comprimento_da_trilha(t) / c.TRECHO - 0.001)):
		feitos.append(c.TRABALHO_TRECHO if k < prontos else 0.0)
		pagos.append(k < prontos)
	c.restaurar({tipo = "Estrada", transform = Transform3D(), lote = Rect2(), feito = 0.0, feitos = feitos, pagos = pagos, pontos = t, piso = piso})
	return c.historico.back()

# Puxa com a ferramenta, sem confirmar.
func puxar_de(v, nome: String, pontos: Array) -> void:
	c.selecionar(nome)
	c.inicio = c.encaixe(c.cidade(pontos[0].x, pontos[0].y))
	c.trilha = PackedVector2Array([c.inicio])
	for i in range(1, pontos.size()):
		c.atualizar(p3(v, pontos[i]))

func clicar(v, p: Vector2) -> void:
	for apertado in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = apertado
		b.position = Vector2(720, 300)
		v.cursor = b.position
		c.mouse(b, p3(v, p))

func material(v, tipo: String, qtd: int) -> void:
	while qtd > 0:
		v.lenha.criar(p3(v, Vector2(-11, -8 + soma(v, tipo) * 0.2)), mini(qtd, 16), false, tipo)
		qtd -= 16

func nas_costas(tipo: String) -> int:
	var total := 0
	for m in r.moradores:
		if m.madeira > 0 and m.material == tipo:
			total += m.madeira
		if m.carga > 0 and m.tipo == tipo:
			total += m.carga
		if m.frete.get("retirado", false) and m.frete.tipo == tipo:
			total += m.frete.qtd
	return total

func tudo(v, tipo: String) -> int:
	return soma(v, tipo) + nas_costas(tipo)

func vertices(o: Dictionary) -> PackedVector3Array:
	var todos := PackedVector3Array()
	var malha: Mesh = o.modelo.get_child(0).mesh
	for k in malha.get_surface_count():
		todos.append_array(malha.surface_get_arrays(k)[Mesh.ARRAY_VERTEX])
	return todos

func pisos(o: Dictionary) -> Array:
	var lista := []
	for k in o.trechos:
		lista.append(c.piso_em(c.ponto_da_trilha(o.trilha, (k + 0.5) * c.TRECHO / maxf(c.comprimento_da_trilha(o.trilha), o.trechos * c.TRECHO))[0]))
	return lista

func so_ladrilho() -> void:
	var v = await ilha()
	conferir(v.deus.conhecimentos.is_empty() and not v.essencia.CONHECIMENTOS.has("ladrilho") and not v.livro.cartoes.has("ladrilho"), "O ladrilho saiu do Livro: ninguém aprende")
	conferir(c.catalogo.itens().all(func(n): return c.fichas.has(n)) and "Caminhos" not in c.catalogo.abas_visiveis(), "E nenhuma estrada está no menu")
	conferir(c.copiar(p3(v, Vector2(8.6, 2.2))) and c.tipo == "Estrada" and c.piso == "ladrilho", "Da praça sai ladrilho")
	c.cancelar()
	# Puxada da praça com a mão vazia, como o jogador faz.
	conferir(c.copiar(p3(v, Vector2(8.6, 0))), "Segura na beira da praça")
	v.cursor += Vector2(80, 0)
	for x in [12, 20, 29]:
		c.atualizar(p3(v, Vector2(x, 0)))
	conferir(c.local_livre and not c.valido and tr("FALTA_PEDRA") % 1 in c.aviso.text and c.aviso.text.begins_with("Estrada   ") and "ladrilho" not in c.aviso.text, "Sem pedra fica verde e avisa, e o nome é só Estrada (%s)" % c.aviso.text)
	c.confirmar()
	c.cancelar()
	var o: Dictionary = c.obras.back()
	conferir(c.copiar(p3(v, Vector2(20, 0))) and c.piso == "ladrilho", "De uma rua em obra também")
	c.cancelar()
	material(v, "pedra", o.trechos + 5)
	construir(v, o)
	conferir(o not in c.obras and o.piso == "ladrilho" and tudo(v, "pedra") == 5 and pisos(o).all(func(x): return x == "ladrilho"), "%d trechos, 1 de pedra cada" % o.trechos)
	conferir(c.nome_da_obra(o) == "Estrada", "O martelo também só diz Estrada")
	conferir(c.copiar(p3(v, Vector2(20, 0))) and c.piso == "ladrilho", "Pronta, sai outra dela")
	c.cancelar()
	# Nem pedindo terra pelo código.
	c.selecionar("Estrada")
	conferir(c.piso == "ladrilho" and c.preco_na_mao() == Vector2i(0, 1) and rua([Vector2(-9, 0), Vector2(-28, 0)], "terra").piso == "ladrilho", "Nada no jogo põe terra na mão nem na ilha")
	c.cancelar()
	conferir(c.vias.all(func(via): return via.piso == "ladrilho"), "Só ladrilho na ilha")
	# Demolir devolve só a pedra entregue e não usada.
	c.demolicao.so_pedaco_forcado = true
	var alvo: Dictionary = c.demolicao.alvo_em(p3(v, Vector2(20, 0)))
	conferir(c.demolicao.recuperavel(alvo) == {madeira = 0, pedra = 0}, "Demolir a pronta não devolve pedra")
	c.demolicao.demolir(alvo)
	conferir(c.piso_em(c.cidade(20, 0)) == "", "E o trecho sai")
	fechar()

# Uma rua pronta e uma em obra, com trecho feito, pago e por fazer.
func so_ladrilho_no_save() -> void:
	var v = await ilha()
	rua([Vector2(9, 0), Vector2(28, 0)], "ladrilho")
	rua([Vector2(20, 0), Vector2(20, 20)], "ladrilho", 2)
	c.pagar_trecho(c.historico[1], 2)
	var foto := func() -> Array:
		return c.historico.map(func(o): return [o.piso, o.feitos.duplicate(), o.pagos.duplicate(), pisos(o), vertices(o), o in c.obras])
	var antes: Array = foto.call()
	v = await recarregar(v)
	conferir(foto.call() == antes and antes[1][5] and not antes[0][5], "Abre igual: a pronta pronta e a em obra em obra")
	var o: Dictionary = c.historico[1]
	material(v, "pedra", 5)
	construir(v, o)
	conferir(o not in c.obras and c.vias.all(func(via): return via.piso == "ladrilho" and via.pronta), "E a obra termina depois de abrir")
	fechar()

func ritmo() -> void:
	var v = await ilha()
	var terra := rua([Vector2(9, 0), Vector2(28, 0)])
	var pedra := rua([Vector2(-9, 0), Vector2(-28, 0)], "ladrilho")
	conferir(pisos(terra).all(func(p): return p == "terra") and pisos(pedra).all(func(p): return p == "ladrilho") and c.piso_em(c.cidade(0, 7)) == "praca" and c.piso_em(c.cidade(20, 8)) == "", "Cada chão diz o que é")
	var passo := func(piso: String) -> float: return r.velocidade_base("buscar", piso) / r.velocidade_base("buscar", "")
	conferir(is_equal_approx(passo.call("terra"), 1.2) and is_equal_approx(passo.call("ladrilho"), 1.4) and r.velocidade_base("fugir", "ladrilho") == 5.0, "Terra +20%, ladrilho +40%, a fuga não muda")
	# Andando de verdade 12 m em cada chão.
	var tempos := []
	var m = r.moradores[0]
	for lado in [[Vector2(12, 0), Vector2(24, 0)], [Vector2(-12, 0), Vector2(-24, 0)], [Vector2(12, 14), Vector2(24, 14)]]:
		m.esperar()
		m.corpo.position = p3(v, lado[0])
		r.iniciar_rota(m, trilha([lado[1]]), p3(v, lado[1]), "passear")
		var t := 0.0
		while m.estado == "passear" and t < 60.0:
			r.andar(m, 0.05)
			t += 0.05
		tempos.append(t)
	conferir(tempos[1] < tempos[0] and tempos[0] < tempos[2] and absf(tempos[2] / tempos[0] - 1.2) < 0.06 and absf(tempos[2] / tempos[1] - 1.4) < 0.08, "12 m: terra %.1f s, ladrilho %.1f s, grama %.1f s" % tempos)
	var peso := func(x: float) -> float: return r.mapa.get_point_weight_scale(Vector2i(c.cidade(x, 0).round()))
	conferir(peso.call(-20) < peso.call(20) and peso.call(20) < r.CUSTO_GRAMA, "O ladrilho pesa menos que a terra, e a terra menos que a grama")
	# Duas voltas do mesmo tamanho entre os mesmos pontos.
	for volta in [["terra", [Vector2(14, -14), Vector2(34, -14)]], ["ladrilho", [Vector2(14, -40), Vector2(34, -40)]], ["terra", [Vector2(14, -40), Vector2(14, -14)]], ["terra", [Vector2(34, -40), Vector2(34, -14)]]]:
		rua(volta[1], volta[0])
	var de := Vector2i(c.cidade(14, -27).round())
	var ate := Vector2i(c.cidade(34, -27).round())
	for ida in [[de, ate], [ate, de]]:
		var rota: PackedVector2Array = r.rota_pela_rede(ida[0], ida[1], false)
		conferir(rota.size() > 20 and Array(rota).any(func(q): return c.piso_em(q) == "ladrilho"), "Entre duas voltas iguais, vai pela de ladrilho")
	fechar()

func construir(v, o: Dictionary, segundos := 400.0) -> float:
	return andar(v, segundos, func(): return o not in c.obras)

func obra_de_terra() -> void:
	var v = await ilha()
	puxar_de(v, "Estrada", [Vector2(9, 0), Vector2(20, 0), Vector2(29, 0)])
	conferir(c.local_livre and not c.valido and tr("FALTA_MADEIRA") % 1 in c.aviso.text, "Sem madeira o molde fica verde e avisa (%s)" % c.aviso.text)
	c.confirmar()
	var o: Dictionary = c.obras.back()
	conferir(c.piso == "terra" and c.tipo == "Estrada" and o.piso == "terra", "A ferramenta continua na mão")
	conferir(not o.modelo.get_child(0).get_node("Beira").visible, "Em obra, sem a beira")
	var cobrados: int = o.cobra.count(true)
	material(v, "madeira", cobrados + 5)
	material(v, "pedra", 6)
	construir(v, o)
	conferir(o not in c.obras and cobrados == 4 and tudo(v, "madeira") == 5 and tudo(v, "pedra") == 6, "%d trechos gastam %d de madeira e nada de pedra" % [o.trechos, cobrados])
	conferir(o.modelo.get_child(0).get_node("Beira").visible, "Pronta, a beira aparece")
	fechar()

func obra_de_ladrilho() -> void:
	var v = await ilha()
	puxar_de(v, LADRILHO, [Vector2(9, 0), Vector2(20, 0), Vector2(29, 0)])
	conferir(c.local_livre and not c.valido and tr("FALTA_PEDRA") % 1 in c.aviso.text, "Sem pedra o molde fica verde e avisa (%s)" % c.aviso.text)
	c.confirmar()
	conferir(c.piso == "ladrilho" and c.tipo == "Estrada", "O ladrilho continua na mão")
	c.cancelar()
	var o: Dictionary = c.obras.back()
	material(v, "madeira", 6)
	andar(v, 20.0)
	conferir(o.parada and o.placa.get_node("FaltaMadeira").text == "FALTA_PEDRA_OBRA" and tudo(v, "madeira") == 6, "Só com madeira ela espera: falta pedra")
	material(v, "pedra", 9)
	var levou := andar(v, 200.0, func(): return r.moradores.any(func(m): return m.trecho >= 0 and m.madeira > 0))
	conferir(levou < 200.0 and nas_costas("pedra") > 0, "O aldeão leva pedra")
	# Salvar com a pedra nas costas.
	var total := tudo(v, "pedra")
	var pagos: int = o.pagos.count(true)
	v = await recarregar(v)
	o = c.obras.filter(func(x): return x.tipo == "Estrada")[0]
	conferir(tudo(v, "pedra") == total and o.pagos.count(true) == pagos and nas_costas("pedra") > 0 and o.piso == "ladrilho", "Abrir com a pedra nas costas: nada some nem vira madeira")
	construir(v, o)
	conferir(o not in c.obras and tudo(v, "pedra") == 5 and tudo(v, "madeira") == 6 and not o.modelo.get_child(0).has_node("Beira") and o.modelo.get_child(0).get_node("BeiraDePedra").visible, "4 trechos gastam 4 de pedra")
	fechar()

func recarregar(v):
	var caminho := "user://piso-%d.save" % Time.get_ticks_usec()
	var gravou: bool = Arquivo.gravar(caminho, Arquivo.capturar(v))
	fechar()
	conferir(gravou and not Arquivo.ler(caminho).is_empty(), "Grava e lê")
	jogo = preload("res://partida.tscn").instantiate()
	jogo.caminho = caminho
	root.add_child(jogo)
	jogo.set_physics_process(false)
	await physics_frame
	await physics_frame
	jogo.abrir()
	jogo.comecar()
	var w = jogo.vila
	w.set_physics_process(false)
	w.rotinas.preparar_mapa()
	c = w.construcao
	r = w.rotinas
	c.demolicao.so_pedaco_forcado = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	return w

func emenda() -> void:
	var v = await ilha()
	rua([Vector2(9, 0), Vector2(28, 0)])
	rua([Vector2(-9, 0), Vector2(-28, 0)], "ladrilho")
	var ver := func(nome: String, pontos: Array) -> Array:
		puxar_de(v, nome, pontos)
		var saiu := [c.local_livre, c.motivo]
		c.cancelar()
		return saiu
	var recusa := tr("MOTIVO_LADRILHO_NA_TERRA")
	conferir(ver.call(LADRILHO, [Vector2(20, 0), Vector2(20, 6), Vector2(20, 14)]) == [false, recusa], "Ladrilho não sai do meio da terra")
	conferir(ver.call(LADRILHO, [Vector2(28, 0), Vector2(34, 0), Vector2(40, 0)]) == [false, recusa], "Nem da ponta dela")
	conferir(ver.call(LADRILHO, [Vector2(20, 14), Vector2(20, 7), Vector2(20, 0)]) == [false, recusa], "Nem chega nela")
	conferir(ver.call(LADRILHO, [Vector2(-20, 0), Vector2(-20, 6), Vector2(-20, 14)])[0] and ver.call(LADRILHO, [Vector2(6.2, 6.2), Vector2(11, 11), Vector2(17, 17)])[0], "Sai de ladrilho e da praça")
	conferir(ver.call("Estrada", [Vector2(-20, 0), Vector2(-20, 6), Vector2(-20, 14)])[0] and ver.call("Estrada", [Vector2(20, 0), Vector2(20, 6), Vector2(20, 14)])[0], "Terra sai de ladrilho e de terra")
	# Do outro lado de um T com a terra, o ladrilho sai do ladrilho.
	rua([Vector2(-20, 0), Vector2(-20, 14)])
	conferir(ver.call(LADRILHO, [Vector2(-20, 0), Vector2(-20, -6), Vector2(-20, -14)])[0], "Em frente à terra que sai dele, o ladrilho pode")
	conferir(ver.call(LADRILHO, [Vector2(-20, 14), Vector2(-20, 20), Vector2(-20, 28)]) == [false, recusa], "Continuar essa terra com ladrilho, não")
	# Terra com um ramo já de ladrilho: do cruzamento, o ladrilho não sai pro outro lado.
	rua([Vector2(20, 0), Vector2(20, -14)], "ladrilho")
	conferir(ver.call(LADRILHO, [Vector2(20, 0), Vector2(20, 6), Vector2(20, 14)]) == [false, recusa], "Nem em frente a um ramo de ladrilho que sai da terra")
	# Sem o motivo, passar por cima no meio continua sendo passar por cima.
	conferir(ver.call(LADRILHO, [Vector2(14, -10), Vector2(14, 0), Vector2(14, 10)])[0] == false, "Atravessar continua recusado")
	fechar()

# Mão vazia: a estrada puxada sai igual à rua de onde vem.
func puxar() -> void:
	var v = await ilha()
	rua([Vector2(9, 0), Vector2(28, 0)])
	rua([Vector2(-9, 0), Vector2(-28, 0)], "ladrilho")
	conferir(c.copiar(p3(v, Vector2(-20, 0))) and c.piso == "ladrilho", "Do ladrilho sai ladrilho")
	c.cancelar()
	conferir(c.copiar(p3(v, Vector2(20, 0))) and c.piso == "terra", "Da terra sai terra")
	c.cancelar()
	conferir(c.copiar(p3(v, Vector2(8.6, 2.2))) and c.piso == "terra", "Da praça sai terra")
	c.cancelar()
	fechar()

# Uma terra em curva, outra saindo do meio dela e outra chegando na ponta.
func bairro() -> Array:
	var curva := []
	for i in 13:
		curva.append(Vector2(9 + i * 1.6, 4.0 * sin(i * 0.3)))
	return [rua(curva), rua([curva[7], curva[7] + Vector2(0, 14)]), rua([Vector2(9 + 12 * 1.6, 14), curva[12]])]

func trocar() -> void:
	var v = await ilha()
	var ruas := bairro()
	var o: Dictionary = ruas[0]
	var antes := vertices(o)
	var outras := [vertices(ruas[1]), vertices(ruas[2])]
	var trecho: Array = o.vias.map(func(g): return g.map(func(via): return [via.a, via.b, via.nivel]))
	var onde := Vector2(9 + 3 * 1.6, 4.0 * sin(0.9))
	c.selecionar(LADRILHO)
	c.atualizar(p3(v, onde))
	var cobrados: int = o.cobra.count(true)
	conferir(is_same(c.troca, o) and c.local_livre and not c.valido and str(cobrados) in c.aviso.text and tr("FALTA_PEDRA") % 1 in c.aviso.text and c.tinta.albedo_color.g > c.tinta.albedo_color.r, "Com o ladrilho em cima da terra, ela acende verde com o preço (%s)" % c.aviso.text)
	conferir(c.molde.get_child(0).mesh == o.modelo.get_child(0).mesh, "O destaque é a estrada inteira")
	clicar(v, onde)
	conferir(o in c.obras and c.piso == "ladrilho" and c.inicio == null, "Um clique manda trocar, com o ladrilho ainda na mão")
	conferir(pisos(o).all(func(p): return p == "terra") and o.vias.all(func(g): return g.all(func(via): return via.pronta)), "Enquanto isso ela continua sendo rua de terra")
	c.atualizar(p3(v, onde))
	conferir(c.troca.is_empty(), "Já mandada, não pede outra vez")
	clicar(v, onde)
	conferir(c.obras.count(o) == 1 and c.inicio == null, "Clique duplo não troca duas vezes nem começa outra")
	v.tempo += 1.0
	clicar(v, onde)
	conferir(c.inicio != null and c.piso == "ladrilho", "Depois disso já dá pra puxar ladrilho dela")
	c.cancelar()
	conferir(c.copiar(p3(v, onde)) and c.piso == "ladrilho", "Com a mão vazia também")
	c.cancelar()
	material(v, "pedra", cobrados + 3)
	material(v, "madeira", 4)
	var meio := andar(v, 300.0, func(): return "ladrilho" in pisos(o))
	conferir(meio < 300.0 and "terra" in pisos(o), "Vira ladrilho trecho por trecho %s" % str(pisos(o)))
	construir(v, o)
	conferir(o not in c.obras and tudo(v, "pedra") == 3 and tudo(v, "madeira") == 4 and cobrados == o.trechos, "Gasta %d de pedra, uma por trecho, e nada de madeira" % cobrados)
	conferir(pisos(o).all(func(p): return p == "ladrilho") and not o.has("sobre_terra"), "Fica toda de ladrilho")
	conferir(vertices(o) == antes and vertices(ruas[1]) == outras[0] and vertices(ruas[2]) == outras[1] and o.vias.map(func(g): return g.map(func(via): return [via.a, via.b, via.nivel])) == trecho, "Traçado, curvas e junções iguais, dela e das vizinhas")
	var faixa: MeshInstance3D = o.modelo.get_child(0)
	conferir(faixa.mesh.get_surface_count() == 1 and faixa.get_surface_override_material(0) == c.ladrilho_da_praca() and not faixa.get_node("Beira").visible and faixa.get_node("BeiraDePedra").visible, "Com o ladrilho da praça, sem a beira de terra e com a de pedra")
	# Agora o ladrilho emenda nela. O Tutu pode ter parado bem ali, e em cima dele a estrada não passa.
	v.fixos[v.indice_tutu] = Rect2(-500, -500, 1, 1)
	puxar_de(v, LADRILHO, [onde, onde + Vector2(0, -6), onde + Vector2(0, -14)])
	conferir(c.local_livre, "Trocada, o ladrilho sai dela (%s)" % c.motivo)
	c.cancelar()
	# Terra ainda em obra: espera.
	var nova_rua := rua([Vector2(-9, 0), Vector2(-24, 0)], "terra", 1)
	c.selecionar(LADRILHO)
	c.atualizar(p3(v, Vector2(-14, 0)))
	conferir(not c.local_livre and tr("MOTIVO_TERRA_EM_OBRA") in c.aviso.text and c.tinta.albedo_color.r > c.tinta.albedo_color.g, "Terra em obra avisa pra esperar")
	clicar(v, Vector2(-14, 0))
	conferir(nova_rua.piso == "terra", "E o clique não troca")
	c.cancelar()
	fechar()

func troca_sem_pedra() -> void:
	var v = await ilha()
	var o: Dictionary = bairro()[0]
	c.trocar(o)
	c.cancelar()
	andar(v, 15.0)
	conferir(o.parada and o.placa.get_node("FaltaMadeira").text == "FALTA_PEDRA_OBRA", "Sem pedra a troca espera e avisa")
	conferir(pisos(o).all(func(p): return p == "terra") and r.falta_pedreiro(), "Todos seguem andando na terra, e falta pedra conta pro pedreiro")
	fechar()

func troca_no_save() -> void:
	var v = await ilha()
	var ruas := bairro()
	c.trocar(ruas[0])
	c.cancelar()
	material(v, "pedra", 3)
	andar(v, 300.0, func(): return ruas[0].feitos.count(c.TRABALHO_TRECHO) >= 2)
	var foto := func() -> Array:
		var o: Dictionary = c.historico[0]
		return [pisos(o), o.feitos.duplicate(), o.pagos.duplicate(), vertices(o), o in c.obras, o.modelo.get_child(0).get_node("Beira").visible, tudo(jogo.vila, "pedra"),
			range(o.trechos).map(func(k): return o.pisos[k].get_meta("piso")), c.vias.map(func(via): return r.mapa.get_point_weight_scale(Vector2i(via.a.round())))]
	var antes: Array = foto.call()
	v = await recarregar(v)
	var depois: Array = foto.call()
	conferir(antes == depois, "Salvar no meio da troca volta igual %s" % str(antes[0]))
	for i in antes.size():
		if antes[i] != depois[i]:
			print("  difere ", i, " ", str(antes[i]).left(200), " / ", str(depois[i]).left(200))
	material(v, "pedra", 10)
	var o: Dictionary = c.historico[0]
	construir(v, o)
	conferir(o not in c.obras and pisos(o).all(func(p): return p == "ladrilho"), "E termina depois de abrir")
	v = await recarregar(v)
	conferir(pisos(c.historico[0]).all(func(p): return p == "ladrilho") and c.historico[1].piso == "terra" and c.obras.is_empty(), "Pronta, cada rua volta com o piso dela")
	fechar()

func troca_e_martelo() -> void:
	var v = await ilha()
	rua([Vector2(9, 0), Vector2(34, 0)])
	var o: Dictionary = c.historico[0]
	c.trocar(o)
	c.cancelar()
	# Dois trechos assentados, um só pago, o resto intocado.
	for k in 2:
		c.pagar_trecho(o, k)
		c.avancar_trecho(o, k, 9.0, false)
	c.pagar_trecho(o, 2)
	c.demolicao.so_pedaco_forcado = true
	var alvo: Dictionary = c.demolicao.alvo_em(p3(v, Vector2(21.5, 0)))
	var volta: Dictionary = c.demolicao.recuperavel(alvo)
	conferir(volta == {madeira = 0, pedra = 1}, "Pedra entregue e não usada volta %s" % volta)
	c.demolicao.demolir(alvo)
	conferir(soma(v, "pedra") == 1 and soma(v, "madeira") == 0, "No chão, como pedra")
	var partes: Array = c.historico.filter(func(x): return x.tipo == "Estrada")
	conferir(partes.size() == 2 and partes[0].piso == "ladrilho" and partes[0] not in c.obras and pisos(partes[0]).all(func(p): return p == "ladrilho"), "O que já era ladrilho fica")
	conferir(partes[1] in c.obras and pisos(partes[1]).all(func(p): return p == "terra"), "O que faltava segue em troca, servindo de rua")
	fechar()

# Campo estranho ou faltando não abre.
func saves() -> void:
	var v = await ilha()
	bairro()
	var d: Dictionary = Arquivo.capturar(v)
	fechar()
	var ler := func(mexer: Callable) -> Dictionary:
		var copia: Dictionary = d.duplicate(true)
		mexer.call(copia.cidades[0])
		Arquivo.gravar("user://piso-x.save", copia)
		return Arquivo.ler("user://piso-x.save")
	conferir(not ler.call(func(_x): pass).is_empty(), "O save novo é válido")
	conferir(ler.call(func(x): x.obras[0].piso = "ouro").is_empty() and ler.call(func(x): x.obras[0].sobre_terra = true).is_empty() and ler.call(func(x): x.pessoas[0].material = "trigo").is_empty(), "Piso, troca ou material estranho: save inválido")
	conferir(ler.call(func(x): x.obras[0].erase("piso")).is_empty() and Arquivo.antigo("user://piso-x.save"), "Estrada sem piso é de versão antiga: não abre")
