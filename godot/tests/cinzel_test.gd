extends SceneTree

# O modo Melhorias (Jean e GPTÉCO, 29 dez): o botão, o cinzel na mão, quem brilha, o clique que já começa a reforma, a faixa dos
# caminhos, a prévia, a batida, cancelar a reforma sem sumir nem duplicar material, e o save.
# Rodar: godot --headless --path godot --script res://tests/cinzel_test.gd -- [casos]
const Pronta = preload("res://vila_pronta.gd")
const Opcoes = preload("res://opcoes.gd")
const Arquivo = preload("res://arquivo.gd")
const Construcao = preload("res://construcao.gd")
const CAMINHO := "user://cinzel.save"
const DT := 1.0 / 60
const LONGE := Vector2(70, 120)
var sucesso := true
var v
var c
var z

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	testar.call_deferred()

func testar() -> void:
	seed(11)
	root.size = Vector2i(1440, 810)
	Opcoes.caminho = "user://teste-cinzel.cfg"
	Opcoes.valores = {}
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["barra", "brilham", "clique", "arrasto", "faixa", "gesto", "previa", "batida", "cancelar", "cancelar_na_hora", "gato", "salvar", "nova"]:
		if pedidos.is_empty() or caso in pedidos:
			await abrir()
			await call(caso)
			v.free()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func abrir(dados := {}) -> void:
	v = load("res://avora.tscn").instantiate()
	if not dados.is_empty():
		v.praca_salva = Arquivo.praca_de(dados)
	root.add_child(v)
	v.set_physics_process(false)
	v.set_process(false)
	v.som.button_pressed = true
	for i in 3:
		await physics_frame
	v.rotinas.preparar_mapa()
	c = v.construcao
	z = c.cinzel
	v.tutu.espera = 9999.0
	if dados.is_empty():
		Pronta.povoar(v)
		v.tutu.corpo.position = v.solo_em(v.tutu.corpo.position + Vector3(0, 0, -20))
	else:
		conferir(Arquivo.restaurar(v, dados), "A ilha volta")
	v.mata.frutas.clear()
	v.celeiros.consumindo = false

func reabrir() -> void:
	conferir(Arquivo.gravar(CAMINHO, Arquivo.capturar(v)), "Grava")
	v.free()
	var dados := Arquivo.ler(CAMINHO)
	conferir(not dados.is_empty(), "E o save abre")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	await abrir(dados)

func aprender(quais: Array) -> void:
	v.deus.conhecimentos.append_array(quais)
	passar(DT)

func passar(segundos: float) -> void:
	for i in maxi(1, roundi(segundos / DT)):
		v._physics_process(DT)

func botao(p: Vector2, desce: bool, qual := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = qual
	e.pressed = desce
	e.position = p
	v.eventos.append(e)
	passar(DT)

func clicar(p: Vector2, qual := MOUSE_BUTTON_LEFT) -> void:
	botao(p, true, qual)
	botao(p, false, qual)

func mexer(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = p - v.cursor
	e.position = p
	v.eventos.append(e)
	passar(DT)

func tecla(qual: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = qual
	e.pressed = true
	v._unhandled_input(e)
	passar(DT)

func olhar(n: Node3D, distancia := 24.0) -> Vector2:
	v.alvo = n.global_position
	v.distancia = distancia
	v.inclinacao = 0.9
	v.giro = 0.4
	v.atualizar_camera()
	return v.camera.unproject_position(n.global_position + Vector3.UP)

func casas() -> Array:
	return c.casas_em_ordem()

func na_barra(nome: String) -> Button:
	return c.barra.get_node(nome)

func meio_do(b: Control) -> Vector2:
	return b.get_global_rect().get_center()

# Madeira e pedra em todo canto: guardadas, em pilha (a que o Tutu leva é uma), nas costas e já entregues.
func material() -> Array:
	var soma := [0, 0]
	for n in v.armazens.locais:
		soma[0] += v.armazens.saldo(n, "madeira").quantidade
		soma[1] += v.armazens.saldo(n, "pedra").quantidade
	for n in v.lenha.pilhas:
		if v.lenha.pilhas[n].tipo != "trigo":
			soma[int(v.lenha.pilhas[n].tipo == "pedra")] += v.lenha.pilhas[n].quantidade
	for m in v.rotinas.moradores:
		if m.frete.get("retirado", false):
			soma[int(m.frete.tipo == "pedra")] += m.frete.qtd
		if m.carga > 0:
			soma[int(m.tipo == "pedra")] += m.carga
		soma[int(m.material == "pedra")] += m.madeira
	for o in c.obras:
		if o.has("reforma"):
			soma[0] += o.entregue.madeira
			soma[1] += o.entregue.pedra
	return soma

func reservas() -> int:
	var total := 0
	for n in v.armazens.locais:
		for tipo in ["madeira", "pedra"]:
			total += v.armazens.saldo(n, tipo).reservado
	for n in v.lenha.pilhas:
		total += v.lenha.pilhas[n].reservado
	return total

func so_construtores() -> void:
	for n in v.rotinas.reservas:
		v.rotinas.reservas[n] = 0
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor")

# Quem não tem obra corta uma árvore de vez em quando: sem nada pra colher, a conta do material fecha.
func sem_fontes() -> void:
	for m in v.rotinas.moradores:
		if m.estado == "trabalhar":
			m.esperar()
	for n in v.rotinas.reservas:
		v.rotinas.reservas[n] = 0

func andar(pronto: Callable, segundos := 200.0) -> bool:
	for i in roundi(segundos * 10):
		if pronto.call():
			return true
		v._physics_process(0.1)
	return pronto.call()

func desenhadas(n: Node3D) -> bool:
	return n.find_children("*", "GeometryInstance3D", true, false).all(func(p): return p.layers != 0)

# --- Casos ---------------------------------------------------------------------------------------------

func funcao_guardada() -> bool:
	return c.tipo == "" and z.alvo == null and z.previa.predio == null and not z.faixa.aberta()

func barra() -> void:
	var b := na_barra(c.CINZEL)
	passar(DT)
	conferir(not b.visible, "Sem melhoria aprendida não tem botão")
	tecla(KEY_N)
	conferir(c.tipo == "", "Nem tecla")
	aprender(["popular"])
	await process_frame
	conferir(b.visible and b.text == "Melhorias\nCinzel (N)", "Aprendeu a primeira: ele aparece")
	mexer(LONGE)
	clicar(meio_do(b))
	conferir(c.tipo == c.CINZEL and b.button_pressed and v.mao.cinzel.visible, "Clicou: o cinzel na mão")
	conferir(["Cabo", "Aros", "Cristal", "Runa"].all(func(n): return v.mao.cinzel.has_node(n)), "O do GPTÉCO, com as quatro peças")
	clicar(meio_do(b))
	conferir(funcao_guardada() and not b.button_pressed and not v.mao.cinzel.visible, "Clicou de novo: guarda")
	tecla(KEY_N)
	clicar(meio_do(na_barra(c.MARTELO)))
	conferir(c.tipo == c.MARTELO and not v.mao.cinzel.visible and v.mao.martelo.visible and not b.button_pressed, "O martelo toma o lugar dele")
	tecla(KEY_N)
	conferir(c.tipo == c.CINZEL and v.mao.cinzel.visible and not v.mao.martelo.visible, "E ele o do martelo")
	clicar(meio_do(na_barra(c.CONSTRUIR)))
	conferir(c.catalogo.aberto() and c.tipo == "", "Construir também tira")
	c.catalogo.fechar()
	tecla(KEY_N)
	v.rotinas.fe = 100.0
	passar(DT)
	clicar(meio_do(v.milagres.barra.get_node("Chuva")))
	conferir(v.milagres.escolha == "Chuva" and c.tipo == "", "Milagre também")
	tecla(KEY_ESCAPE)
	tecla(KEY_N)
	conferir(v.milagres.escolha == "" and c.tipo == c.CINZEL, "E o contrário")
	tecla(KEY_ESCAPE)
	conferir(funcao_guardada(), "Esc guarda")

func brilham() -> void:
	aprender(["popular"])
	var arm := Pronta.armazem(v)
	mexer(LONGE)
	tecla(KEY_N)
	conferir(c.tipo == c.CINZEL and z.brilham.size() == 7 and arm not in z.brilham, "Só a casa popular aprendida: brilham as 7 casas, e o armazém não")
	passar(0.4)
	conferir(z.contorno.agora.size() == 7 and z.luz == 1.0 and z.contorno.agora.all(func(x): return x[2] == 0.0), "Um contorno suave pra cada")
	v.deus.conhecimentos.append("armazem_2")
	passar(0.4)
	conferir(arm in z.brilham and z.contorno.agora.size() == 8, "Aprendeu o armazém nível 2: ele entra")
	c.por_nivel(casas()[0], "popular")
	c.reformar(casas()[1], "popular")
	passar(0.4)
	conferir(casas()[0] not in z.brilham and casas()[1] not in z.brilham and z.brilham.size() == 6, "No máximo ou em reforma, nada")
	conferir(z.brilham.all(func(n): return not c.melhorias_de(n).is_empty()) and c.prontos.keys().filter(func(n): return not c.melhorias_de(n).is_empty()).size() == 6, "O mesmo que perguntar um por um")
	var Contorno := preload("res://contorno.gd")
	var medidas := func(): return [Contorno.cascas["Casa"].surface_get_array_len(0), Contorno.cascas["Casa"].get_aabb(), Contorno.cascas["Armazém"].get_aabb()]
	var da_ilha: Array = medidas.call()
	Contorno.cascas.clear()
	Contorno.preparar(c)
	conferir(medidas.call() == da_ilha and Contorno.cascas.size() == 7 and Contorno.cascas.values().all(func(m): return m.surface_get_array_index_len(0) <= Contorno.NA_PREVIA * 3), "As cascas feitas no carregamento são as mesmas (%s)" % [da_ilha])
	conferir(z.brilham.all(func(n): return n.find_children("*", "MeshInstance3D", true, false).all(func(p): return p.material_overlay == null)), "E o prédio mesmo não é pintado")
	var p := olhar(casas()[3])
	mexer(p)
	passar(0.3)
	var fortes: Array = z.contorno.agora.filter(func(x): return x[2] > 0.0)
	conferir(z.alvo == casas()[3] and fortes.size() == 1 and fortes[0][2] == 1.0, "Debaixo da mão, um só, mais forte")
	tecla(KEY_ESCAPE)
	passar(0.4)
	conferir(funcao_guardada() and z.contorno.agora.is_empty(), "Guardou, apaga tudo")

func clique() -> void:
	aprender(["popular", "armazem_2"])
	var casa: Node3D = casas()[2]
	var p := olhar(casa)
	mexer(p)
	tecla(KEY_N)
	passar(0.2)
	conferir("Casa popular" in c.aviso.text and "Cabem 8" in c.aviso.text and "Custa 4 madeiras" in c.aviso.text and not "\n" in c.aviso.text, "Uma linha com o que muda e o custo: %s" % c.aviso.text)
	for tipo in ["madeira", "pedra"]:
		v.armazens.saldo(Pronta.armazem(v), tipo).quantidade = 0
	passar(DT)
	conferir(tr("OBRA_AGUARDA") in c.aviso.text, "Sem madeira, ela avisa que a obra espera")
	clicar(p)
	var o: Dictionary = c.reforma_de(casa)
	conferir(o.get("reforma") == "popular" and c.obras.size() == 1 and c.tipo == c.CINZEL, "E um clique começa na hora mesmo assim, com o cinzel ainda na mão")
	clicar(p)
	conferir(c.obras.size() == 1 and z.alvo == null, "Outro clique na mesma casa não faz nada")
	var outra: Node3D = casas()[4]
	p = olhar(outra)
	mexer(p)
	clicar(p)
	conferir(not c.reforma_de(outra).is_empty() and c.obras.size() == 2, "A próxima casa, outro clique")
	var arm := Pronta.armazem(v)
	p = olhar(arm)
	mexer(p)
	passar(DT)
	conferir("Guarda 250 madeiras e 150 pedras" in c.aviso.text and "20 madeiras e 8 pedras" in c.aviso.text, "No armazém: %s" % c.aviso.text)
	clicar(p)
	conferir(c.reforma_de(arm).get("reforma") == "armazem_2", "E ele também, sem trocar nada")
	# Fora da área da mão, como o martelo.
	var longe := Pronta.por(v, "Casa", v.cidade.praca.centro + Vector2(75, 20))
	conferir(not v.alcance.tem_o(longe), "Uma casa fora da área da mão")
	tecla(KEY_N)
	passar(0.3)
	p = olhar(longe)
	mexer(p)
	clicar(p)
	conferir(not c.reforma_de(longe).is_empty(), "Também vale")

func arrasto() -> void:
	aprender(["popular"])
	var casa: Node3D = casas()[2]
	var p := olhar(casa)
	mexer(p)
	tecla(KEY_N)
	passar(0.3)
	var antes: Vector3 = v.alvo
	botao(p, true)
	mexer(p + Vector2(12, 0))
	mexer(p + Vector2(140, 40))
	conferir(v.ancora != null and v.alvo.distance_to(antes) > 1.0 and z.previa.predio == null, "Arrastar em cima da casa puxa o mapa")
	botao(p + Vector2(140, 40), false)
	conferir(v.ancora == null and c.obras.is_empty() and c.tipo == c.CINZEL, "Soltou: nenhuma obra, e o cinzel continua")
	p = olhar(casa)
	mexer(p)
	botao(p, true)
	mexer(p + Vector2(4, 3))
	botao(p + Vector2(4, 3), false)
	conferir(c.obras.size() == 1, "Tremer uns pontos ainda é clique")
	var giro: float = v.giro
	botao(p, true, MOUSE_BUTTON_RIGHT)
	var e := InputEventMouseMotion.new()
	e.button_mask = MOUSE_BUTTON_MASK_RIGHT
	e.relative = Vector2(60, 0)
	e.position = p + Vector2(60, 0)
	v.eventos.append(e)
	passar(DT)
	botao(p + Vector2(60, 0), false, MOUSE_BUTTON_RIGHT)
	conferir(c.tipo == c.CINZEL and v.giro != giro, "Arrastar com o direito gira a câmera e não guarda")
	clicar(p, MOUSE_BUTTON_RIGHT)
	conferir(funcao_guardada(), "Clique parado com o direito guarda")

# Revisão do GPTÉCO, 30 dez: girar e voltar não guarda, e o clique cortado pela troca de janela não puxa o mapa depois.
func gesto() -> void:
	aprender(["popular"])
	var p := olhar(casas()[2])
	mexer(p)
	tecla(KEY_N)
	botao(p, true, MOUSE_BUTTON_RIGHT)
	mexer(p + Vector2(90, 0))
	mexer(p + Vector2(2, 1))
	botao(p + Vector2(2, 1), false, MOUSE_BUTTON_RIGHT)
	conferir(c.tipo == c.CINZEL, "Girou com o direito e soltou no mesmo lugar: o cinzel continua")
	botao(p, true, MOUSE_BUTTON_RIGHT)
	mexer(p + Vector2(4, 2))
	botao(p + Vector2(4, 2), false, MOUSE_BUTTON_RIGHT)
	conferir(funcao_guardada(), "Tremer uns pontos ainda guarda")
	p = olhar(casas()[2])
	mexer(p)
	tecla(KEY_N)
	for qual in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		botao(p, true, qual)
		v.foco(false)
		v.foco(true)
		conferir(not z.pressionado and z.direita == Vector2.INF, "Trocou de janela no meio do clique: ele é esquecido")
		var antes: Vector3 = v.alvo
		mexer(p + Vector2(60, 20))
		conferir(v.ancora == null and v.alvo == antes and c.obras.is_empty() and c.tipo == c.CINZEL, "E mover o mouse depois não puxa o mapa")
		mexer(p)
	clicar(p)
	conferir(c.obras.size() == 1, "O clique seguinte vale normal")

func faixa() -> void:
	aprender(["popular", "armazem_2"])
	mexer(LONGE)
	tecla(KEY_N)
	conferir(not z.faixa.aberta(), "Com um caminho só, sem faixa")
	c.cancelar()
	aprender(["confortavel"])
	tecla(KEY_N)
	await process_frame
	conferir(z.faixa.aberta() and z.faixa.botoes.keys() == [&"popular", &"confortavel"] and z.faixa.botoes.values().all(func(b): return not b.button_pressed), "Com os dois, a faixa aparece e nada vem escolhido")
	conferir(root.get_visible_rect().encloses(z.faixa.caixa.get_global_rect()) and not z.faixa.caixa.get_global_rect().intersects(v.get_node("BarraPrincipal").get_global_rect()) and not z.faixa.caixa.get_global_rect().intersects(c.aviso.get_global_rect()), "Inteira na tela, entre a barra e o aviso")
	var casa: Node3D = casas()[2]
	var p := olhar(casa)
	mexer(p)
	passar(0.3)
	conferir(tr("CINZEL_ESCOLHA") in c.aviso.text and z.previa.predio == null, "Sem escolher: pede a escolha, e sem prévia (%s)" % c.aviso.text)
	clicar(p)
	conferir(c.obras.is_empty() and z.faixa.chamando > 0.0, "O clique não começa nada: só chama atenção pra faixa")
	passar(1.2)
	conferir(z.faixa.chamando == 0.0 and z.faixa.caixa.modulate == Color.WHITE, "E ela sossega")
	z.faixa.botoes.confortavel.pressed.emit()
	passar(0.3)
	conferir(z.faixa.botoes.confortavel.button_pressed and not z.faixa.botoes.popular.button_pressed and z.previa.nivel == "confortavel" and "Casa confortável" in c.aviso.text, "Escolheu: acende e a prévia aparece")
	z.faixa.botoes.popular.pressed.emit()
	passar(0.1)
	conferir(z.previa.nivel == "popular" and z.previa.predio == casa, "Trocou: a prévia troca na mesma casa")
	clicar(p)
	conferir(c.reforma_de(casa).get("reforma") == "popular", "E o clique faz a popular")
	tecla(KEY_ESCAPE)
	tecla(KEY_N)
	conferir(z.faixa.botoes.popular.button_pressed, "Guardou e pegou de novo: continua escolhida")
	conferir(z.escolhida("Armazém") == "armazem_2", "O armazém, que só tem um, não precisa escolher")
	c.cancelar()
	await process_frame
	conferir(c.aviso.offset_bottom == z.faixa.AVISO, "Guardou, o aviso volta pro lugar")

func previa() -> void:
	aprender(["popular", "confortavel", "armazem_2", "pedreira_2"])
	z.caminho = {"Casa": "popular"}
	var ped := Pronta.por(v, "Pedreira", v.cidade.praca.centro + Vector2(40, 12))
	mexer(LONGE)
	tecla(KEY_N)
	for par in [[casas()[2], "popular"], [Pronta.armazem(v), "armazem_2"], [ped, "pedreira_2"]]:
		var n: Node3D = par[0]
		var antes := foto()
		var p := olhar(n, 30.0)
		mexer(p)
		passar(0.3)
		var modelo: Node3D = z.previa.modelos.get(par[1])
		conferir(z.previa.predio == n and modelo != null and modelo.visible and modelo.global_position.is_equal_approx(n.global_position) and not desenhadas(n), "%s: o de hoje se recolhe e o novo aparece no lugar" % par[1])
		conferir(n.visible and n.find_children("*", "MeshInstance3D", true, false).filter(func(x): return not x.has_meta("estoque")).all(func(x): return x.is_visible_in_tree()) and foto() == antes and not n.has_meta("nivel"), "Só o desenho: save, colisão e quem mora iguais")
		mexer(LONGE)
		passar(DT)
		conferir(desenhadas(n) and not modelo.visible and z.previa.predio == null, "Tirou a mão, volta")
	var casa: Node3D = casas()[2]
	var p := olhar(casa)
	for jeito in ["guardar", "salvar", "demolir"]:
		if c.tipo == "":
			tecla(KEY_N)
		mexer(p)
		passar(0.3)
		conferir(z.previa.predio == casa, "Na prévia de novo")
		match jeito:
			"guardar":
				tecla(KEY_M)
				conferir(c.tipo == c.MARTELO and desenhadas(casa), "Pegar o martelo desfaz")
				c.cancelar()
			"salvar":
				await reabrir()
				casa = casas()[2]
				p = olhar(casa)
				conferir(desenhadas(casa) and not casa.has_meta("nivel") and c.obras.is_empty() and z.caminho == {"Casa": "popular"}, "Salvar no meio: abre com a casa de sempre")
			"demolir":
				c.demolicao.demolir({predio = casa, obra = c.demolicao.obra_de(casa)})
				passar(0.3)
				conferir(z.previa.predio != casa and z.alvo != casa, "Demolida, a prévia some junto")
	# Passando de uma casa pra outra, nunca duas recolhidas nem nenhuma prévia no meio.
	c.cancelar()
	tecla(KEY_N)
	var a: Node3D = casas()[0]
	var b: Node3D = casas()[1]
	olhar(a, 60.0)
	mexer(v.camera.unproject_position(a.global_position + Vector3.UP))
	passar(0.3)
	mexer(v.camera.unproject_position(b.global_position + Vector3.UP))
	conferir(z.previa.predio == b and desenhadas(a) and not desenhadas(b), "De uma casa pra outra, a prévia passa no mesmo quadro")
	c.reformar(b, "popular")
	passar(0.3)
	conferir(z.previa.predio == null and desenhadas(b), "Se ela entra em reforma por outro lado, desfaz")

# O que o jogo sabe do mundo, sem o relógio.
func foto() -> Array:
	var d := Arquivo.capturar(v)
	return [d.cidades[0].obras, v.solidos_dos_lotes().size(), hash(v.solidos_dos_lotes().values()), c.capacidade(), v.rotinas.ocupacoes()]

func batida() -> void:
	aprender(["popular"])
	var casa: Node3D = casas()[2]
	var p := olhar(casa)
	mexer(p)
	tecla(KEY_N)
	passar(0.3)
	botao(p, true)
	botao(p, false)
	var o: Dictionary = c.reforma_de(casa)
	conferir(v.mao.golpe > 0.0 and not o.andaime.visible and desenhadas(casa) and z.previa.predio == null, "No clique a mão bate, e a casa de hoje volta")
	passar(0.5)
	var partes: Array = casa.find_children("*", "MeshInstance3D", true, false)
	conferir(o.andaime.visible and o.andaime.scale.y > 0.02 and o.andaime.scale.y < 1.0 and partes[0].material_overlay == z.batidas[0].material, "A onda sobe pela parede e o andaime cresce")
	passar(1.0)
	conferir(z.batidas.is_empty() and o.andaime.scale.y == 1.0 and partes.all(func(x): return x.material_overlay == null), "Acabou, não sobra nada")
	c.cancelar_reforma(o)
	mexer(LONGE)
	mexer(p)
	clicar(p)
	c.cancelar_reforma(c.reforma_de(casa))
	passar(1.0)
	await process_frame
	conferir(z.batidas.is_empty() and casa.find_children("*", "MeshInstance3D", true, false).all(func(x): return x.material_overlay == null) and v.find_children("Andaime*", "", false, false).is_empty(), "Cancelada no meio da onda, também não")

# Cancela em muitos momentos da obra: indo buscar, voltando com a carga, erguendo. O total de material é sempre o mesmo.
func cancelar() -> void:
	aprender(["confortavel", "armazem_2"])
	so_construtores()
	sem_fontes()
	var arm := Pronta.armazem(v)
	Pronta.guardar(v, 90, 45)
	var total := material()
	var vistos := {}
	var certo := true
	for i in 40:
		so_construtores()
		var n: Node3D = arm if i % 4 == 3 else casas()[i % 7]
		c.reformar(n, "armazem_2" if n == arm else "confortavel")
		var o: Dictionary = c.reforma_de(n)
		if i % 5 == 0:
			c.priorizar(o)
		andar(func():
			sem_fontes()
			return false, 2.0 + 2.1 * i)
		if o not in c.obras:
			# Ficou pronta antes: o material virou prédio.
			n.remove_meta("nivel")
			total = material()
			continue
		var equipe: Array = v.rotinas.moradores.filter(func(m): return is_same(m.obra, o))
		for m in equipe:
			vistos["com carga" if m.frete.get("retirado", false) else "indo" if not m.frete.is_empty() else m.estado] = true
		if o.entregue != {madeira = 0, pedra = 0}:
			vistos["com material"] = true
		if o.feito > 0.0:
			vistos["começada"] = true
		var antes := material()
		var nivel_antes: String = n.get_meta("nivel", "")
		c.cancelar_reforma(o)
		var bom: bool = antes == total and material() == total and o not in c.obras and c.prontos.has(n) and n.get_meta("nivel", "") == nivel_antes \
			and v.rotinas.moradores.all(func(m): return m.obra.is_empty() or m.obra in c.obras) and c.da_vez().is_empty()
		if not bom:
			print("  %d: %s, %s, %s" % [i, total, antes, material()])
		certo = certo and bom
		c.cancelar_reforma(o)
		certo = certo and material() == total
		andar(func(): return false, 1.0)
	conferir(certo, "40 reformas canceladas em horas diferentes: nada some, nada dobra, ninguém fica preso")
	conferir(["com carga", "indo", "construir", "com material", "começada"].all(func(x): return x in vistos), "Passou por tudo: %s" % [vistos.keys()])
	andar(func(): return reservas() == 0, 200.0)
	conferir(reservas() == 0, "Nenhuma reserva sobra")
	conferir(v.lenha.pilhas.keys().all(func(x): return v.predio_embaixo(v.rotinas.plano(x.position), 0.0) == null or x.get_meta("patio", false)), "Nenhuma pilha dentro de prédio")

func cancelar_na_hora() -> void:
	aprender(["confortavel"])
	var casa: Node3D = casas()[2]
	c.reformar(casa, "confortavel")
	var o: Dictionary = c.reforma_de(casa)
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total * 0.9)
	var total := material()
	var b = v.botoes_da_obra
	var p := olhar(casa)
	clicar(p)
	conferir(b.caixa.visible and b.cancelar.visible and b.prioridade.visible and b.cancelar.text == "Cancelar reforma" and is_same(b.obra, o), "Clique na reforma: Priorizar e Cancelar reforma, lado a lado")
	await process_frame
	conferir(not b.cancelar.get_global_rect().intersects(b.prioridade.get_global_rect()), "Sem um em cima do outro")
	b.cancelar.pressed.emit()
	conferir(c.obras.is_empty() and not b.caixa.visible and material() == total, "Cancelou com 90%% feito: o material volta inteiro (%s)" % [total])
	var perto: Array = v.lenha.pilhas.keys().filter(func(x): return v.rotinas.plano(x.position).distance_to(v.rotinas.plano(casa.position)) < 8.0)
	conferir(perto.reduce(func(s, x): return s + v.lenha.pilhas[x].quantidade, 0) >= 10, "Em pilhas do lado da casa")
	conferir(not casa.has_meta("nivel") and c.vagas_de(casa) == 5 and not c.melhorias_de(casa).is_empty(), "A casa segue como era, e dá pra melhorar de novo")
	# Obra nova: só a bandeira.
	c.selecionar("Santuário")
	for k in 400:
		var q: Vector2 = v.cidade.praca.centro + Vector2.from_angle(k * 2.4) * (16.0 + k * 0.05)
		c.atualizar(v.solo_em(Vector3(q.x, 0, q.y)))
		if c.local_livre:
			break
	c.confirmar()
	var nova: Dictionary = c.obras.back()
	b.mostrar(nova)
	passar(DT)
	conferir(b.prioridade.visible and not b.cancelar.visible, "Obra nova não tem Cancelar: é do martelo")
	c.cancelar_reforma(nova)
	conferir(nova in c.obras, "Nem por engano")

# O Tutu levando material e erguendo a reforma quando ela é cancelada.
func gato() -> void:
	aprender(["confortavel", "tutu_construtor"] if v.essencia.CONHECIMENTOS.has("tutu_construtor") else ["confortavel"])
	so_construtores()
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "")
	Pronta.guardar(v, 60, 30)
	var t = v.tutu
	for fase in ["levando", "erguendo"]:
		var casa: Node3D = casas()[3 if fase == "levando" else 4]
		c.reformar(casa, "confortavel")
		var o: Dictionary = c.reforma_de(casa)
		t.corpo.position = v.solo_em(casa.position + Vector3(6, 0, 6))
		if fase == "erguendo":
			o.entregue = o.custo.duplicate()
			t.ajuda.tarefa = {acao = "construir", obra = o, tipo = "", qtd = 0, fonte = null, local = null, fase = "erguendo", resta = 60.0}
		else:
			var saldo = v.armazens.saldo(Pronta.armazem(v), "madeira")
			saldo.quantidade -= 4
			var pilha: MeshInstance3D = v.lenha.criar(t.corpo.position, 4)
			t.carga = pilha
			t.ajuda.tarefa = {acao = "obra", obra = o, tipo = "madeira", qtd = 4, fonte = null, local = null, fase = "levando", resta = 60.0}
		var total := material()
		c.cancelar_reforma(o)
		andar(func(): return t.ajuda.tarefa.is_empty() and t.carga == null, 90.0)
		conferir(t.ajuda.tarefa.is_empty() and t.carga == null and material() == total, "Tutu %s: ele larga a obra que fechou, e o material fica (%s)" % [fase, total])

func salvar() -> void:
	aprender(["popular", "confortavel"])
	tecla(KEY_N)
	z.escolher("confortavel")
	so_construtores()
	Pronta.guardar(v, 60, 30)
	c.reformar(casas()[1], "confortavel")
	c.reformar(casas()[2], "popular")
	andar(func(): return c.reforma_de(casas()[1]).get("feito", 1.0) > 3.0)
	var total := material()
	await reabrir()
	conferir(z.caminho == {"Casa": "confortavel"} and c.tipo == "", "O caminho escolhido volta, com a mão vazia")
	tecla(KEY_N)
	conferir(z.faixa.botoes.confortavel.button_pressed, "E a faixa já vem com ele")
	var o: Dictionary = c.reforma_de(casas()[1])
	conferir(o.reforma == "confortavel" and material() == total, "A reforma no meio também")
	c.cancelar_reforma(o)
	conferir(material() == total, "Cancelar depois de abrir devolve tudo")
	await reabrir()
	conferir(c.reforma_de(casas()[1]).is_empty() and not casas()[1].has_meta("nivel") and material() == total, "E salvar depois de cancelar guarda a casa inteira")
	for ruim in [null, 7, {"Casa": "armazem_2"}, {"Casa": 3}, {3: "popular"}, {"Casa": "nada"}]:
		z.carregar(ruim)
		conferir(z.caminho.is_empty(), "Save estragado (%s) só esquece a escolha" % [ruim])

# Regra por dado: uma melhoria que ainda não existe entra sozinha, sem Livro e sem modelo.
func nova() -> void:
	conferir(not z.liberado(), "Nada aprendido")
	Construcao.MELHORIAS["celeiro_2"] = {tipo = "Celeiro", limite = Vector2i(9, 9), custo = Vector2i(3, 2), trabalho = 10.0}
	passar(DT)
	var cel := Pronta.celeiro(v)
	conferir(z.liberado() and na_barra(c.CINZEL).visible, "O botão aparece")
	var p := olhar(cel, 30.0)
	mexer(p)
	tecla(KEY_N)
	passar(0.4)
	conferir(z.brilham.size() == 1 and z.brilham[0] == cel and z.alvo == cel and z.previa.predio == null and desenhadas(cel) and "Custa 3 madeiras e 2 pedras" in c.aviso.text, "O celeiro brilha e diz o custo; sem modelo, sem prévia")
	clicar(p)
	conferir(c.reforma_de(cel).get("reforma") == "celeiro_2", "E o clique começa")
	Construcao.MELHORIAS.erase("celeiro_2")
	c.parar_reforma(c.reforma_de(cel))
