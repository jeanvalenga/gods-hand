extends SceneTree

# godot --headless --path . --script res://tests/barra_estoque_test.gd [-- nome do caso]
# A barra de cima: guardado/limite de madeira, pedra e comida, e à parte o que está no chão.
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const CAMINHO := "user://barra_estoque.save"
var falhas := 0

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	executar.call_deferred()

func conferir(ok: bool, nome: String) -> void:
	print(nome, " ", ok)
	falhas += int(not ok)

func executar() -> void:
	seed(2701)
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["sem_predio", "armazem", "dois", "nivel_2", "celeiro", "save", "tela"]:
		if pedidos.is_empty() or caso in pedidos:
			await call(caso)
	if falhas == 0:
		print("TUDO OK")
	quit(mini(falhas, 1))

func ilha(dados := {}):
	var v = load("res://avora.tscn").instantiate()
	if not dados.is_empty():
		v.praca_salva = Arquivo.praca_de(dados)
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	if dados.is_empty():
		Pronta.povoar(v)
	else:
		conferir(Arquivo.restaurar(v, dados), "A ilha volta")
	v.celeiros.consumindo = false
	return v

func fim(v) -> void:
	v.queue_free()
	await process_frame

# A barra com madeira, pedra e comida escritas como no jogo; gente e vagas saem da vila.
func barra(v, madeira: String, pedra: String, comida: String, caso: String) -> void:
	v.rotinas.atualizar_painel()
	var junta := "\n" if "/" in madeira + comida else "    "
	var certo := "Madeira  %s    Pedra  %s%sComida  %s    População  %d/%d" % [madeira, pedra, junta, comida, v.rotinas.moradores.size(), v.construcao.capacidade()]
	conferir(v.rotinas.painel.text == certo, "%s: %s" % [caso, v.rotinas.painel.text.replace("\n", " | ")])

func pilha(v, tipo: String, qtd: int, kit := false) -> Node3D:
	return v.lenha.criar(v.lenha.lugar_no_patio(Pronta.armazem(v).position if not v.armazens.locais.is_empty() else v.centro_da_praca(), 10), qtd, false, tipo, kit)

func demolir(v, n: Node3D) -> void:
	var d = v.construcao.demolicao
	d.demolir({predio = n, obra = d.obra_de(n)})

func soltos(v, tipo: String) -> int:
	return v.lenha.pilhas.values().filter(func(s): return s.tipo == tipo).reduce(func(a, s): return a + s.quantidade, 0)

func mais_um(v, tipo: String, rumo: float) -> Node3D:
	return Pronta.por(v, tipo, v.cidade.praca.lugar(rumo, v.cidade.praca.raio + 22.0))

# --- Casos ---------------------------------------------------------------------------------------------

func sem_predio() -> void:
	var v = await ilha()
	for n in v.lenha.pilhas.keys():
		v.lenha.pilhas.erase(n)
		n.queue_free()
	var celeiro := Pronta.celeiro(v)
	v.celeiros.saldo(celeiro).quantidade = 0
	demolir(v, Pronta.armazem(v))
	var madeira: int = soltos(v, "madeira")
	var pedra: int = soltos(v, "pedra")
	conferir(madeira > 0 and pedra > 0, "O armazém demolido deixou material no chão")
	barra(v, str(madeira), str(pedra), "0/500", "Sem armazém, só o número; o celeiro segue com o limite")
	demolir(v, celeiro)
	pilha(v, "trigo", 20)
	barra(v, str(soltos(v, "madeira")), str(soltos(v, "pedra")), "20", "Sem celeiro também, tudo como era")
	conferir(v.celeiros.capacidade() == 500 and v.celeiros.limite() == 0, "O celeiro fingido das contas do pedido não entra na barra")
	await fim(v)

func armazem() -> void:
	var v = await ilha()
	var a = v.armazens
	Pronta.guardar(v, 31, 39)
	barra(v, "31/100", "39/50", "60/500", "Um armazém, nada no chão")
	pilha(v, "madeira", 12)
	barra(v, "31/100  +12", "39/50", "60/500", "Com uma pilha de madeira")
	conferir(a.total("madeira") == 43 and a.total("pedra") == 39, "O total que os outros sistemas usam segue somando o chão")
	var outra := pilha(v, "pedra", 5)
	pilha(v, "madeira", 16)
	barra(v, "31/100  +28", "39/50  +5", "60/500", "Três pilhas: cada material com o seu")
	v.lenha.pilhas.erase(outra)
	outra.queue_free()
	barra(v, "31/100  +28", "39/50", "60/500", "Sumiu do chão, some o +")
	# Quem vem entregar e o que está reservado não mexem no guardado nem no limite.
	a.saldo(Pronta.armazem(v), "madeira").reservar(1, 10)
	a.saldo(Pronta.armazem(v), "madeira").reservar_entrada(2, 4)
	barra(v, "31/100  +28", "39/50", "60/500", "Reserva e entrega a caminho não contam")
	await fim(v)

func dois() -> void:
	var v = await ilha()
	Pronta.guardar(v, 100, 50)
	var novo := mais_um(v, "Armazém", 1.9)
	barra(v, "100/200", "50/100", "60/500", "O segundo armazém soma o limite")
	v.armazens.receber(novo, "madeira", 20)
	v.armazens.receber(novo, "pedra", 7)
	barra(v, "120/200", "57/100", "60/500", "E o que entra nele")
	demolir(v, novo)
	barra(v, "100/100  +%d" % soltos(v, "madeira"), "50/50  +%d" % soltos(v, "pedra"), "60/500", "Demolido, o limite cai e o dele vai pro chão")
	conferir(soltos(v, "madeira") >= 20 and soltos(v, "pedra") >= 7, "Sem perder nada do que estava lá")
	await fim(v)

func nivel_2() -> void:
	var v = await ilha()
	v.deus.conhecimentos.append("armazem_2")
	Pronta.guardar(v, 90, 40)
	mais_um(v, "Armazém", 1.9)
	v.construcao.reformar(Pronta.armazem(v), "armazem_2")
	var o: Dictionary = v.construcao.reforma_de(Pronta.armazem(v))
	barra(v, "90/200", "40/100", "60/500", "Durante a melhoria ainda vale o limite de antes")
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	barra(v, "90/350", "40/200", "60/500", "Nível 2 pronto: 250 e 150, mais os 100 e 50 do outro")
	await fim(v)

func celeiro() -> void:
	var v = await ilha()
	var c = v.celeiros
	Pronta.guardar(v, 4, 2)
	c.saldo(Pronta.celeiro(v)).quantidade = 81
	barra(v, "4/100", "2/50", "81/500", "Celeiro sem trigo no chão")
	pilha(v, "trigo", 12)
	barra(v, "4/100", "2/50", "81/500  +12", "Com trigo no chão")
	pilha(v, "trigo", 9, true)
	barra(v, "4/100", "2/50", "81/500  +21", "E com o do kit do começo")
	conferir(c.total() == 90, "A conta da fome segue sem o trigo que ainda falta entregar")
	c.saldo(mais_um(v, "Celeiro", 1.9)).receber(100)
	barra(v, "4/100", "2/50", "181/1000  +21", "Dois celeiros")
	await fim(v)

func save() -> void:
	var v = await ilha()
	Pronta.guardar(v, 77, 33)
	v.armazens.receber(mais_um(v, "Armazém", 1.9), "madeira", 8)
	pilha(v, "madeira", 12)
	pilha(v, "trigo", 15)
	barra(v, "85/200  +12", "33/100", "60/500  +15", "Antes de salvar")
	var antes: String = v.rotinas.painel.text
	conferir(Arquivo.gravar(CAMINHO, Arquivo.capturar(v)), "Grava")
	await fim(v)
	var dados := Arquivo.ler(CAMINHO)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	conferir(not dados.is_empty(), "O save abre")
	v = await ilha(dados)
	v.rotinas.atualizar_painel()
	conferir(v.rotinas.painel.text == antes, "Aberto, a barra é a mesma: %s" % v.rotinas.painel.text.replace("\n", " | "))
	await fim(v)

# Números grandes em tudo, na partida inteira: a caixa não sai da tela nem encosta na da fé, e o aviso e o detalhe
# ficam embaixo dela.
func tela() -> void:
	var jogo = load("res://partida.tscn").instantiate()
	jogo.caminho = "user://barra_estoque_tela.save"
	root.add_child(jogo)
	for i in 10:
		await physics_frame
	jogo.comecar()
	var v = jogo.vila
	var r = v.rotinas
	v.set_physics_process(false)
	numeros_grandes(v)
	var original := root.size
	for tamanho in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1280, 960)]:
		root.size = tamanho
		await process_frame
		await process_frame
		r.atualizar_painel()
		r.mostrar_detalhe(r.painel.get_global_rect().get_center())
		await process_frame
		var area: Rect2 = r.painel.get_global_rect()
		conferir(root.get_visible_rect().encloses(area) and area.end.x + 12 <= r.deus.get_global_rect().position.x,
			"%s: cabe, a %d da caixa da fé" % [tamanho, r.deus.get_global_rect().position.x - area.end.x])
		conferir(r.detalhe.visible and r.detalhe.get_global_rect().position.y >= area.end.y, "E o detalhe fica embaixo")
	barra_grande(r)
	root.size = original
	jogo.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://barra_estoque_tela.save"))

static func numeros_grandes(v) -> void:
	var s: Dictionary = v.armazens.locais[Pronta.armazem(v)]
	for tipo in ["madeira", "pedra"]:
		s[tipo].limite = 1500
		s[tipo].quantidade = 1250
	var c = v.celeiros.saldo(Pronta.celeiro(v))
	c.limite = 5000
	c.quantidade = 4500
	for tipo in ["madeira", "pedra", "trigo"]:
		var n: Node3D = v.lenha.criar(v.lenha.lugar_no_patio(Pronta.armazem(v).position, 10), 1, false, tipo)
		v.lenha.pilhas[n].quantidade = 300 - (v.lenha.no_chao(tipo) - 1)
	v.rotinas.fe = 999
	v.deus.alinhamento = -9990

func barra_grande(r) -> void:
	var texto: String = r.painel.text
	conferir("Madeira  1250/1500  +300    Pedra  1250/1500  +300" in texto and "Comida  4500/5000  +300" in texto, "Os números grandes inteiros: %s" % texto.replace("\n", " | "))
