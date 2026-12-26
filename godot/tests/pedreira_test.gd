extends SceneTree

# Pedreira (Jean, 26 dez): do Livro ao molde, quatro vagas, pedra sem fim e mais devagar que a solta, noite, armazém cheio,
# martelo e save.
# Rodar: godot --headless --path godot --script res://tests/pedreira_test.gd [-- nome do caso]
const Arquivo = preload("res://arquivo.gd")
const Oficios = preload("res://oficios.gd")
const Catalogo = preload("res://catalogo.gd")
const CAMINHO := "user://teste-pedreira.save"
const TIPO := "Pedreira"
const DT := 0.1
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	testar.call_deferred()

func ilha(gente := 8):
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	v.mapa = 3
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.celeiros.consumindo = false
	v.cidade.estoque.madeira = 60
	v.cidade.estoque.pedra = 0
	v.tutu.espera = 9999.0
	while v.rotinas.moradores.size() < gente:
		var m = v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
		v.acomodar(m.corpo, m.corpo.position)
	return v

func fim(v) -> void:
	v.queue_free()
	await process_frame

func andar(v, segundos: float, pronto := Callable()) -> bool:
	for i in roundi(segundos / DT):
		v._physics_process(DT)
		if pronto.is_valid() and pronto.call():
			return true
	return false

func parados(v) -> void:
	for m in v.rotinas.moradores:
		m.esperar()
		m.estado = "livre"
		m.tempo = 0.0
		m.disponivel_em = 0.0
		m.corpo.show()
	v.rotinas.proxima_rodada = 0.0

func pedreira(v, pronta := true) -> Dictionary:
	var c = v.construcao
	if "pedreira" not in v.deus.conhecimentos:
		v.deus.conhecimentos.append("pedreira")
	c.selecionar(TIPO)
	for raio in range(14, 110, 3):
		for i in 24:
			var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.local_livre:
				c.confirmar()
				c.cancelar()
				var o: Dictionary = c.obras.back()
				if pronta:
					o.entregue = o.custo.duplicate()
					c.trabalhar(o, o.total)
				return o
	c.cancelar()
	return {}

# Sem as pedras soltas, só resta a pedreira.
func sem_soltas(v) -> void:
	for n in v.rotinas.reservas.keys():
		if n.scene_file_path.ends_with("/pedra.glb"):
			v.remover_arvore(n)

func gravar_e_ler(d: Dictionary) -> Dictionary:
	return Arquivo.ler(CAMINHO) if Arquivo.gravar(CAMINHO, d) else {}

func testar_livro() -> void:
	var v = await ilha()
	conferir(not TIPO in v.construcao.catalogo.itens(), "Sem aprender, não aparece no menu")
	v.deus.essencia = 30
	conferir(v.essencia.aprender("pedreira") and v.deus.essencia == 0 and TIPO in v.construcao.catalogo.itens(), "30 de Essência ensina")
	var ficha = Catalogo.predios()[TIPO]
	conferir(ficha.custo == Vector2i(20, 0), "Custa só madeira: vila sem pedra nenhuma consegue erguer")
	var um := pedreira(v)
	var duas := pedreira(v)
	conferir(not um.is_empty() and not duas.is_empty() and v.pedreiras.locais.size() == 2 and v.pedreiras.locais[um.modelo].recurso == "pedra", "Cabe mais de uma por cidade, cada uma com o seu recurso")
	var malha: ArrayMesh = um.modelo.get_node("Predio").mesh
	var caixa := malha.get_aabb()
	var triangulos := 0
	for i in malha.get_surface_count():
		triangulos += malha.surface_get_array_index_len(i) / 3
	conferir(malha == duas.modelo.get_node("Predio").mesh and triangulos < 12000 and malha.get_surface_count() <= 5, "Uma malha dividida, %d superfícies e %d triângulos" % [malha.get_surface_count(), triangulos])
	conferir(maxf(maxf(-caixa.position.x, caixa.end.x), maxf(-caixa.position.z, caixa.end.z)) <= ficha.raio_mundo() + 0.15, "Dentro do lote %s" % caixa)
	await fim(v)

func testar_trabalho() -> void:
	var v = await ilha()
	var o := pedreira(v)
	var n: Node3D = o.modelo
	var onde: Vector3 = v.solo_em(n.position)
	conferir(v.oficios.lugar_de(onde).get("pedreira") == n and v.oficios.lugar_de(onde).oficio == Oficios.PEDREIRO, "Em cima dela: pedreiro")
	var ms: Array = v.rotinas.moradores
	for i in 5:
		v.oficios.soltar(ms[i].corpo, onde)
	conferir(range(5).all(func(i): return ms[i].oficio == Oficios.PEDREIRO and ms[i].pedreira == n), "Soltos nela, viram pedreiros dela")
	parados(v)
	conferir(andar(v, 60.0, func(): return v.pedreiras.equipe(n).filter(func(m): return m.estado == "trabalhar").size() == 4), "Quatro trabalham ao mesmo tempo")
	var postos: Array = v.pedreiras.equipe(n).map(func(m): return m.posto)
	postos.sort()
	conferir(postos == [0, 1, 2, 3] and v.pedreiras.equipe(n).all(func(m): return m.oficio == Oficios.PEDREIRO), "Um em cada lugar, e o quinto vai pras pedras soltas")
	var longe := 0.0
	for m in v.pedreiras.equipe(n):
		longe = maxf(longe, v.rotinas.plano(m.corpo.position).distance_to(v.rotinas.plano(v.pedreiras.posto(n, m.posto))))
	conferir(longe < 0.3, "Perto da rocha (até %.1f m)" % longe)
	conferir(v.pedreiras.dica(n, Vector2.ZERO, 9.0) + v.pedreiras.dica(n, Vector2.ZERO, 9.0) != "", "A dica conta quantos trabalham")
	# Trocou de ofício no meio: larga a vaga.
	var m = v.pedreiras.equipe(n)[0]
	v.oficios.dar(m, Oficios.LENHADOR)
	conferir(m.pedreira == null and andar(v, 5.0, func(): return m.fonte != n), "Trocou de ofício, larga a pedreira")
	await fim(v)

# Celeiros colados de verdade, com o vão mínimo do molde e as frentes alinhadas: as quatro vagas continuam valendo.
func colada(v, lados: Array) -> Dictionary:
	var c = v.construcao
	var raio: float = c.fichas["Celeiro"].raio_mundo()
	var passo: float = 2.7 + raio + 0.55
	if "pedreira" not in v.deus.conhecimentos:
		v.deus.conhecimentos.append("pedreira")
	v.cidade.estoque.madeira = 100
	for d in range(16, 110, 2):
		for i in 24:
			var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * d)
			if p == null:
				continue
			var lugares := [[TIPO, p]]
			for lado in lados:
				lugares.append(["Celeiro", v.solo_em(p + Vector3(lado * passo, 0, 2.7 - raio))])
			if lugares.all(func(l):
				if l[1] == null:
					return false
				c.selecionar(l[0])
				c.angulo = 0.0
				c.giro_manual = true
				c.atualizar(l[1])
				return c.local_livre):
				var feitas := []
				for l in lugares:
					c.selecionar(l[0])
					c.angulo = 0.0
					c.giro_manual = true
					c.atualizar(l[1])
					if not c.local_livre:
						break
					c.confirmar()
					var o: Dictionary = c.obras.back()
					o.entregue = o.custo.duplicate()
					c.trabalhar(o, o.total)
					feitas.append(o)
				c.cancelar()
				return feitas[0] if feitas.size() == lugares.size() else {}
	c.cancelar()
	return {}

func testar_vizinhos() -> void:
	for lados in [[-1], [1], [-1, 1]]:
		var v = await ilha()
		var o := colada(v, lados)
		conferir(not o.is_empty(), "Achou lugar pra celeiro colado em %s" % [lados])
		if not o.is_empty():
			var n: Node3D = o.modelo
			for i in 4:
				v.oficios.dar(v.rotinas.moradores[i], Oficios.PEDREIRO, null, n)
			parados(v)
			conferir(andar(v, 90.0, func(): return v.pedreiras.equipe(n).filter(func(m): return m.estado == "trabalhar").size() == 4), "Quatro trabalham")
		await fim(v)

func testar_sem_fim() -> void:
	var v = await ilha()
	var o := pedreira(v)
	sem_soltas(v)
	for i in 4:
		v.oficios.dar(v.rotinas.moradores[i], Oficios.PEDREIRO)
	parados(v)
	conferir(andar(v, 600.0, func(): return v.cidade.estoque.pedra >= 6), "Sem pedra solta, o pedreiro vai pra pedreira sozinho e entrega (%d)" % v.cidade.estoque.pedra)
	conferir(v.rotinas.moradores.slice(4).all(func(m): return m.fonte != o.modelo), "Livre não trabalha nela")
	# Faltam dois pra encher: entram dois, e só.
	v.cidade.estoque.pedra = 48
	parados(v)
	for m in v.rotinas.moradores:
		m.carga = 0
	v.lenha.pilhas.clear()
	andar(v, 400.0)
	conferir(v.cidade.estoque.pedra == 50, "Enche até a última vaga (%d)" % v.cidade.estoque.pedra)
	conferir(v.pedreiras.equipe(o.modelo).is_empty(), "Armazém cheio: ninguém quebra à toa")
	conferir(v.lenha.pilhas.is_empty() and v.rotinas.moradores.slice(0, 4).all(func(m): return m.carga == 0), "Nem larga pilha no chão")
	# Cheio, o pedreiro ajuda como livre: uma obra que só falta trabalho ganha ajudante.
	var casa := {}
	v.construcao.selecionar("Casa")
	for i in 24 * 12:
		var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * (14 + 3 * (i / 24)))
		if p != null and casa.is_empty():
			v.construcao.atualizar(p)
			if v.construcao.local_livre:
				v.construcao.confirmar()
				casa = v.construcao.obras.back()
				casa.entregue = casa.custo.duplicate()
	v.construcao.cancelar()
	for m in v.rotinas.moradores.slice(4):
		v.oficios.dar(m, Oficios.AGRICULTOR)
	parados(v)
	for m in v.rotinas.moradores.slice(4):
		m.disponivel_em = INF
	conferir(not casa.is_empty() and andar(v, 60.0, func(): return v.rotinas.moradores.slice(0, 4).any(func(m): return m.estado == "construir")), "E ajuda na obra como um livre")
	for m in v.rotinas.moradores.slice(4):
		m.disponivel_em = 0.0
	v.construcao.trabalhar(casa, casa.total)
	v.cidade.estoque.pedra = 0
	parados(v)
	andar(v, 40.0)
	v.ciclo.hora = 900.0
	v.rotinas.noite = true
	conferir(not v.pedreiras.equipe(o.modelo).is_empty(), "Havia gente trabalhando")
	for i in 3:
		v.rotinas.noite = true
		v.rotinas.atualizar(DT)
	conferir(v.pedreiras.equipe(o.modelo).all(func(m): return m.estado != "trabalhar"), "Anoiteceu, larga na hora")
	for i in 600:
		v.rotinas.noite = true
		v.rotinas.atualizar(DT)
	conferir(v.pedreiras.equipe(o.modelo).is_empty(), "De noite para")
	await fim(v)

func testar_demolir() -> void:
	var v = await ilha()
	var o := pedreira(v)
	sem_soltas(v)
	for i in 4:
		v.oficios.dar(v.rotinas.moradores[i], Oficios.PEDREIRO, null, o.modelo)
	parados(v)
	andar(v, 220.0, func(): return v.rotinas.moradores.slice(0, 4).any(func(m): return m.carga > 0))
	var levavam: int = v.rotinas.moradores.slice(0, 4).reduce(func(s, m): return s + m.carga, 0)
	conferir(levavam > 0, "Já tinham pedra nas costas (%d)" % levavam)
	v.construcao.demolicao.demolir({predio = o.modelo, obra = o})
	conferir(v.pedreiras.locais.is_empty() and v.rotinas.moradores.all(func(m): return m.pedreira == null and m.fonte != o.modelo), "O martelo solta todo mundo")
	andar(v, 120.0)
	conferir(v.cidade.estoque.pedra >= levavam and v.rotinas.moradores[0].oficio == Oficios.PEDREIRO, "A pedra que levavam chega no armazém, e o ofício fica (%d)" % v.cidade.estoque.pedra)
	await fim(v)

func testar_save() -> void:
	var v = await ilha()
	var em_obra := pedreira(v, false)
	var o := pedreira(v)
	for i in 3:
		v.oficios.dar(v.rotinas.moradores[i], Oficios.PEDREIRO, null, o.modelo)
	parados(v)
	andar(v, 60.0)
	var d := gravar_e_ler(Arquivo.capturar(v))
	conferir(not d.is_empty() and d.versao == 3 and not em_obra.is_empty(), "Grava com gente trabalhando, na mesma versão")
	var w = await ilha(3)
	conferir(Arquivo.restaurar(w, d) and w.pedreiras.locais.size() == 1 and w.construcao.obras.size() == 1, "Volta a pronta e a que estava em obra")
	var dela: Node3D = w.pedreiras.locais.keys()[0]
	conferir(range(3).all(func(i): return w.rotinas.moradores[i].pedreira == dela) and dela.position.is_equal_approx(o.modelo.position), "Cada um lembra da dele")
	var vistos := {}
	conferir(andar(w, 200.0, func():
		for m in w.pedreiras.equipe(dela):
			if m.estado == "trabalhar":
				vistos[m] = true
		return vistos.size() == 3), "E volta a trabalhar nela")
	await fim(w)
	for ruim in [-1, 99, "a", 1.0]:
		d = Arquivo.capturar(v)
		Arquivo.cidade_do_jogador(d).pessoas[0].pedreira = ruim
		conferir(gravar_e_ler(d).is_empty(), "Recusa pedreira %s" % [ruim])
	# Aponta pra uma obra que não é pedreira pronta: abre e ignora.
	d = Arquivo.capturar(v)
	Arquivo.cidade_do_jogador(d).pessoas[0].pedreira = 0
	d = gravar_e_ler(d)
	w = await ilha(3)
	conferir(Arquivo.restaurar(w, d) and w.rotinas.moradores[0].pedreira == null, "Pedreira ainda em obra não conta")
	await fim(w)
	await fim(v)

func testar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["livro", "trabalho", "vizinhos", "sem_fim", "demolir", "save"]:
		if pedidos.is_empty() or caso in pedidos:
			print("--- ", caso)
			await call("testar_" + caso)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
