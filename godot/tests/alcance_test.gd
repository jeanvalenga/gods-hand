extends SceneTree

# A área de influência da mão (Jean e GPTÉCO, 29 dez): o tamanho e as ligações dela, o que a mão não faz fora, o que
# continua livre, a mão cheia parando na borda, a área que encolhe e volta, o save e o desenho da borda.
# Rodar: godot --headless --path godot --script res://tests/alcance_test.gd -- [casos]
const Pronta = preload("res://vila_pronta.gd")
const Opcoes = preload("res://opcoes.gd")
const Arquivo = preload("res://arquivo.gd")
const Influencia = preload("res://influencia.gd")
const Avora = preload("res://avora.gd")
const DT := 1.0 / 60
var sucesso := true
var v
var c
var meio: Vector2

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	testar.call_deferred()

func testar() -> void:
	seed(7)
	root.size = Vector2i(1440, 810)
	Opcoes.caminho = "user://teste-alcance.cfg"
	Opcoes.valores = {}
	Avora.plantar_em = preload("res://praca.gd").REGIAO.centro
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["tamanhos", "ligacao", "pegar", "borda", "encolhe", "obras", "copia", "milagres", "livres", "trigo", "plantar", "folga", "save", "desenho", "ganho"]:
		if pedidos.is_empty() or caso in pedidos:
			await abrir()
			await call(caso)
			v.free()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func abrir() -> void:
	v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.set_process(false)
	v.som.button_pressed = true
	for i in 3:
		await physics_frame
	v.rotinas.preparar_mapa()
	c = v.construcao
	meio = v.cidade.praca.centro
	v.tutu.corpo.position = v.solo_em(v.tutu.corpo.position + Vector3(0, 0, -20))
	for acao in v.deus.tutu.acoes:
		v.deus.tutu.acoes[acao].vontade = 0.0

func botao(p: Vector2, desce: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = desce
	e.position = p
	v.eventos.append(e)
	passar(DT)

func mexer(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = p - v.cursor
	e.position = p
	v.eventos.append(e)
	passar(DT)

func passar(segundos: float) -> void:
	for i in maxi(1, roundi(segundos / DT)):
		v._physics_process(DT)

func chao(p: Vector2) -> Vector3:
	return v.solo_em(Vector3(p.x, 0, p.y))

# A câmera de cima de um ponto; devolve onde ele fica na tela.
func olhar(p: Vector2, dist := 60.0) -> void:
	v.alvo = chao(p)
	v.distancia = dist
	v.inclinacao = 1.2
	v.giro = 0.4
	v.atualizar_camera()

func tela(p: Vector2, alto := 0.0) -> Vector2:
	return v.camera.unproject_position(chao(p) + Vector3.UP * alto)

func por(tipo: String, longe: float, rumo := 0.0) -> Node3D:
	return Pronta.por(v, tipo, meio + Vector2.from_angle(rumo) * longe)

func derrubar(n: Node3D) -> void:
	c.demolicao.demolir({predio = n, obra = c.demolicao.obra_de(n)})

func alcanca(longe: float, rumo := 0.0) -> bool:
	return v.alcance.tem(meio + Vector2.from_angle(rumo) * longe)

# Uma árvore sozinha naquele lugar, sem gente nem outra fonte por perto.
func arvore_em(p: Vector2) -> Node3D:
	var n: Node3D
	for f in v.rotinas.reservas.keys():
		if v.rotinas.plano(f.position).distance_to(p) < 14.0:
			v.remover_arvore(f)
		elif n == null and f.scene_file_path.ends_with("/pinheiro.glb"):
			n = f
	n.position = chao(p)
	return n

func limpo() -> bool:
	return v.segurado == null and v.ancora == null and c.tipo == "" and not v.toque.ativo

# --- A área ------------------------------------------------------------------------------------------

func tamanhos() -> void:
	conferir(alcanca(31.9) and not alcanca(32.1) and v.cidade.area().circulos.size() == 1, "Só a praça: 32 m em volta dela")
	for tipo in ["Campo", "Poço", "Mural"]:
		por(tipo, 25.0)
	Pronta.rua(v, 0.0, 70.0)
	conferir(not alcanca(32.1) and not alcanca(52.0), "Campo, poço, mural e estrada não empurram a borda")
	for caso in [["Casa", 14.0], ["Armazém", 14.0], ["Creche", 14.0], ["Santuário", 20.0], ["Totem", 20.0], ["Templo", 24.0]]:
		var n := por(caso[0], 27.0, 1.0)
		conferir(alcanca(27.0 + caso[1] - 0.1, 1.0) and not alcanca(27.0 + caso[1] + 0.1, 1.0), "%s: %d m" % caso)
		derrubar(n)
		conferir(not alcanca(32.1, 1.0), "%s demolido: a borda volta" % caso[0])
	var casa := por("Casa", 27.0, 2.0)
	v.deus.conhecimentos.append("popular")
	c.reformar(casa, "popular")
	conferir(alcanca(40.9, 2.0), "Casa em reforma continua valendo")
	c.por_nivel(casa, "popular")
	conferir(alcanca(40.9, 2.0) and not alcanca(41.1, 2.0), "O nível não muda o raio")
	c.selecionar("Casa")
	c.atualizar(chao(meio + Vector2.from_angle(3.0) * 29.0))
	c.confirmar()
	conferir(c.obras.any(func(o): return o.tipo == "Casa" and not o.has("reforma")) and not alcanca(33.0, 3.0), "Obra inacabada não empurra a borda")
	v.cancelar()

func ligacao() -> void:
	var a := por("Casa", 27.0)
	var b := por("Casa", 53.0)
	var longe := por("Casa", 79.0)
	conferir(alcanca(92.0), "Três casas em fila levam a borda até a última")
	derrubar(a)
	conferir(not alcanca(53.0) and not alcanca(79.0) and alcanca(31.0) and b in c.prontos and longe in c.prontos, "Sem a do meio, as de fora se soltam e seguem de pé")
	por("Casa", 37.0)
	conferir(alcanca(53.0) and alcanca(92.0), "Religou: tudo volta sozinho")
	var perto := Influencia.new()
	perto.circulos.assign([Vector3(0, 0, 18), Vector3(20, 0, 18)])
	conferir(perto.tem(Vector2(10, 15.9)) and perto.tem(Vector2(10, 14.9)) and not perto.tem(Vector2(10, 19)) and not perto.tem(Vector2(-18.2, 0)), "A junção enche só o canto")

# --- A mão -------------------------------------------------------------------------------------------

func pegar() -> void:
	var fora := meio + Vector2(47, 0)
	var n := arvore_em(fora)
	olhar(fora)
	var p := tela(fora, 2.0)
	mexer(p)
	conferir(v.iluminado == n and not n.find_children("*", "MeshInstance3D", true, false).any(func(x): return x.material_overlay == v.brilho), "Fora: a árvore não acende")
	botao(p, true)
	conferir(v.segurado == null and v.ancora != null and v.alcance.recado() == "", "Apertar numa árvore de fora não pega")
	botao(p, false)
	conferir(limpo() and v.alcance.recado() != "" and c.aviso.text == tr("ALCANCE_FORA"), "Soltou no lugar: um recado curto")
	passar(2.0)
	conferir(v.alcance.recado() == "" and c.aviso.text != tr("ALCANCE_FORA"), "Que some sozinho")
	var antes: Vector3 = v.alvo
	botao(p, true)
	mexer(p + Vector2(60, 0))
	botao(p + Vector2(60, 0), false)
	conferir(v.alvo.distance_to(antes) > 1.0 and v.alcance.recado() == "" and v.segurado == null, "Arrastar dali puxa o mapa, sem recado")
	var pessoa: Node3D = v.rotinas.moradores[0].corpo
	pessoa.position = chao(fora + Vector2(8, 0))
	olhar(fora + Vector2(8, 0), 30.0)
	p = tela(fora + Vector2(8, 0), 1.0)
	botao(p, true)
	conferir(v.segurado == null, "Gente de fora também não")
	botao(p, false)
	por("Casa", 37.0)
	n.position = chao(fora)
	olhar(fora)
	p = tela(fora, 2.0)
	botao(p, true)
	conferir(v.segurado == n, "A vila cresceu pra lá: agora pega")
	botao(p, false)

func borda() -> void:
	var dentro := meio + Vector2(22, 0)
	var n := arvore_em(dentro)
	olhar(dentro + Vector2(10, 0), 70.0)
	botao(tela(dentro, 2.0), true)
	botao(tela(dentro, 2.0), false)
	conferir(v.segurado == n, "Pegou")
	mexer(tela(meio + Vector2(62, 0)))
	passar(1.0)
	var onde: Vector2 = v.rotinas.plano(v.mao.ponto)
	conferir(absf(onde.distance_to(meio) - 37.0) < 0.6 and absf(onde.y - meio.y) < 1.0, "A mão cheia para 5 m depois da linha (%.1f m)" % onde.distance_to(meio))
	conferir(v.rotinas.plano(n.position).distance_to(meio) < 37.5, "E a árvore com ela")
	botao(tela(meio + Vector2(62, 0)), true)
	botao(tela(meio + Vector2(62, 0)), false)
	passar(1.5)
	conferir(v.segurado == null and v.rotinas.plano(n.position).distance_to(meio) < 40.0, "Solta parada, cai ali (%.1f m)" % v.rotinas.plano(n.position).distance_to(meio))
	# Arremesso: o gesto do mouse passa da borda e vale inteiro.
	var pessoa: Node3D = v.rotinas.moradores[0].corpo
	pessoa.position = chao(dentro)
	botao(tela(dentro, 1.0), true)
	botao(tela(dentro, 1.0), false)
	conferir(v.segurado == pessoa, "Pegou uma pessoa")
	mexer(tela(meio + Vector2(38, 0)))
	botao(tela(meio + Vector2(38, 0)), true)
	for k in 5:
		mexer(tela(meio + Vector2(40 + 4 * k, 0)))
	botao(tela(meio + Vector2(60, 0)), false)
	conferir(pessoa in v.voos and v.voos[pessoa].x > 20.0, "Dá pra arremessar pra fora")
	passar(4.0)
	conferir(v.rotinas.plano(pessoa.position).distance_to(meio) > 42.0, "E ela cai lá fora (%.1f m)" % v.rotinas.plano(pessoa.position).distance_to(meio))

func encolhe() -> void:
	var casa := por("Casa", 27.0)
	var ali := meio + Vector2(43, 0)
	var n := arvore_em(ali)
	olhar(ali)
	botao(tela(ali, 2.0), true)
	botao(tela(ali, 2.0), false)
	mexer(tela(ali + Vector2(2, 0)))
	passar(0.8)
	conferir(v.segurado == n and v.rotinas.plano(v.mao.ponto).distance_to(meio) > 43.0, "A mão está na ponta da área")
	derrubar(casa)
	passar(1.0)
	conferir(v.segurado == n and v.rotinas.plano(v.mao.ponto).distance_to(meio) < 37.5 and v.rotinas.plano(n.position).distance_to(meio) < 38.0, "A área encolheu: a mão volta com a carga")
	mexer(tela(meio + Vector2(29, 0)))
	botao(tela(meio + Vector2(29, 0)), true)
	botao(tela(meio + Vector2(29, 0)), false)
	passar(1.5)
	conferir(v.segurado == null and n in v.rotinas.reservas, "E ainda dá pra soltar")

# --- Construir e copiar --------------------------------------------------------------------------------

func obras() -> void:
	var rumo := -1.0
	for k in 60:
		var r := TAU * k / 60
		if [27.0, 35.0].all(func(d): return serve("Casa", d, r)):
			rumo = r
			break
	conferir(rumo >= 0.0, "Achou um rumo bom pra casa")
	c.selecionar("Casa")
	for r in v.rotinas.reservas.keys():
		if v.rotinas.plano(r.position).distance_to(meio) > 40.0:
			v.remover_arvore(r)
	c.atualizar(chao(meio + Vector2.from_angle(rumo) * 31.5))
	conferir(c.local_livre, "Casa com o centro dentro vale, mesmo passando da borda")
	c.atualizar(chao(meio + Vector2.from_angle(rumo) * 34.0))
	conferir(not c.local_livre and c.motivo_predio == tr("ALCANCE_OBRA"), "Com o centro fora, vermelha e com o motivo")
	c.cancelar()
	c.selecionar("Campo")
	c.atualizar(chao(meio + Vector2.from_angle(rumo) * 42.0))
	conferir(not c.local_livre and c.motivo_predio == tr("ALCANCE_OBRA"), "Campo todo fora também")
	c.cancelar()
	c.selecionar("Estrada")
	c.inicio = c.encaixe(v.cidade.praca.lugar(0.0, 9.0))
	var para := Vector2(v.cidade.praca.lugar(0.0, 9.0) - meio).normalized()
	for d in range(12, 90, 2):
		c.atualizar(chao(meio + para * d))
	var ponta: Vector2 = c.trilha[c.trilha.size() - 1]
	conferir(ponta.distance_to(meio) < 32.5 and ponta.distance_to(meio) > 27.0 and c.trava == tr("ALCANCE_OBRA"), "A estrada para na borda (%.1f m)" % ponta.distance_to(meio))
	c.cancelar()
	c.selecionar("Estrada")
	olhar(meio + Vector2(42, 0))
	botao(tela(meio + Vector2(42, 0)), true)
	botao(tela(meio + Vector2(42, 0)), false)
	conferir(c.tipo == "Estrada" and c.inicio == null and v.alcance.recado() != "", "Estrada nem começa lá fora")
	v.cancelar()

func serve(tipo: String, longe: float, rumo: float) -> bool:
	Avora.pronta = null
	preload("res://alcance.gd").livre = true
	c.selecionar(tipo)
	c.atualizar(chao(meio + Vector2.from_angle(rumo) * longe))
	var ok: bool = c.local_livre
	c.cancelar()
	preload("res://alcance.gd").livre = false
	return ok

func copia() -> void:
	v.deus.conhecimentos.append("popular")
	var ponte := por("Casa", 27.0)
	var casa := por("Casa", 53.0)
	derrubar(ponte)
	c.demolicao.terminar(c.demolicao.afundando.duplicate())
	for m in v.rotinas.moradores:
		m.esperar()
		m.corpo.position = v.centro_da_praca()
	var ali: Vector2 = v.rotinas.plano(casa.position)
	arvore_em(ali + Vector2(0, 40))
	olhar(ali, 30.0)
	var p: Vector2 = v.camera.unproject_position(casa.global_position + Vector3.UP)
	botao(p, true)
	passar(0.2)
	conferir(v.toque.ativo and v.toque.aperto() == 0.0, "Segurando casa de fora, a mão não fecha nela")
	passar(0.4)
	conferir(c.tipo == "" and v.alcance.recado() != "", "E não copia: só o recado")
	botao(p, false)
	conferir(limpo(), "Nada fica na mão")
	passar(2.0)
	botao(p, true)
	botao(p, false)
	conferir(limpo() and v.alcance.recado() == "", "Clique curto não pede nada, nem recado")
	v.cancelar()
	Opcoes.definir("confirmar_demolicao", false)
	c.selecionar(c.MARTELO)
	mexer(p)
	botao(p, true)
	botao(p, false)
	conferir(casa not in c.prontos, "O martelo alcança em qualquer lugar")
	Opcoes.definir("confirmar_demolicao", true)
	v.cancelar()
	var rua := Pronta.rua(v, 0.0, 70.0)
	var ponta: Vector2 = rua.trilha[37]
	olhar(ponta, 30.0)
	mexer(tela(ponta))
	passar(0.3)
	conferir(ponta.distance_to(meio) > 37.0 and v.construcao.rua_forca == 0.0, "Rua de fora não acende")
	botao(tela(ponta), true)
	conferir(c.tipo == "" and v.ancora != null, "Nem se puxa estrada dela: o arrasto é do mapa")
	botao(tela(ponta), false)

# --- Milagres ------------------------------------------------------------------------------------------

func milagres() -> void:
	v.deus.fe = 500.0
	olhar(meio + Vector2(42, 0), 70.0)
	v.milagres.escolha = "Chuva"
	var p := tela(meio + Vector2(57, 0))
	mexer(p)
	conferir(absf(v.rotinas.plano(v.milagres.mira.position).distance_to(meio) - 37.0) < 0.6, "A mira da chuva para 5 m depois da linha")
	botao(p, true)
	botao(p, false)
	conferir(v.milagres.chuvas.size() == 1 and absf(v.rotinas.plano(v.milagres.chuvas[0].centro).distance_to(meio) - 37.0) < 0.6, "E a chuva cai ali")
	var fogueira := arvore_em(meio + Vector2(42, 0))
	v.milagres.incendiar(fogueira, 60.0)
	passar(4.0)
	conferir(fogueira not in v.milagres.incendios, "Molhando um pouco além dela")
	var alvos := arvore_em(meio + Vector2(48, 0))
	var medo: Dictionary = v.deus.repetidos.duplicate()
	v.milagres.escolha = "Fogo"
	var de := tela(meio + Vector2(32, 0))
	mexer(de)
	botao(de, true)
	conferir(v.segurado == v.milagres.bola and v.milagres.bola != null, "Bola na mão")
	for k in 6:
		mexer(tela(meio + Vector2(33 + 3 * k, 0)))
	var fe: float = v.deus.fe
	var bola: Node3D = v.milagres.bola
	botao(tela(meio + Vector2(50, 0)), false)
	conferir(bola in v.voos and v.deus.fe < fe - 30.0, "Lançada pra fora: voa e paga a fé")
	var pior := 0.0
	for i in 200:
		if bola not in v.voos:
			break
		pior = maxf(pior, v.rotinas.plano(bola.position).distance_to(meio))
		passar(DT)
	conferir(bola not in v.voos and pior < 40.0 and v.milagres.incendios.is_empty() and v.deus.repetidos == medo, "Passou da folga e se apagou, sem queimar nem pesar (%.1f m)" % pior)
	conferir(is_instance_valid(alvos) and alvos in v.rotinas.reservas, "A árvore de fora está inteira")
	# A do Tutu não tem borda.
	var dele: Node3D = v.milagres.bola_de_fogo(chao(meio + Vector2(48, 0)) + Vector3.UP * 5)
	dele.set_meta("do_tutu", true)
	v.voos[dele] = Vector3.ZERO
	passar(1.5)
	conferir(not v.milagres.incendios.is_empty(), "O fogo do Tutu continua valendo lá fora")

# --- O que continua livre ------------------------------------------------------------------------------

func livres() -> void:
	var fora := meio + Vector2(0, -75)
	arvore_em(fora)
	v.remover_arvore(v.rotinas.reservas.keys().filter(func(n): return v.rotinas.plano(n.position).distance_to(fora) < 2.0)[0])
	v.tutu.corpo.position = chao(fora)
	olhar(fora, 30.0)
	var p := tela(fora, 3.0)
	botao(p, true)
	conferir(v.tutu.menu.visible and v.segurado == null, "O Tutu se alcança em qualquer lugar")
	botao(p, false)
	v.tutu.menu.hide()
	var n := arvore_em(meio + Vector2(-62, 0))
	var m = v.rotinas.moradores[0]
	conferir(v.rotinas.reservas.has(n) and v.lenha.rendimento(n) > 0 and m != null, "Fonte de fora segue valendo pros aldeões")

func trigo() -> void:
	# Quase todo pra fora: só a beira de dentro encosta na área.
	var rumo := 0.5
	var lado := Vector2.from_angle(rumo)
	var campo := Pronta.por(v, "Campo", meio + lado * 36.0, -rumo)
	var f = v.campos.de(campo)
	f.estagio = v.campos.DOURADO
	var fora := meio + lado * 38.5
	arvore_em(meio + lado * 57.0)
	olhar(meio + lado * 36.0, 30.0)
	for m in v.rotinas.moradores:
		m.corpo.position = v.centro_da_praca()
	conferir(not v.cidade.area().tem(f.centro) and v.alcance.tem_campo(f) and v.alcance.tem_o(campo), "Campo com só a beira dentro vale inteiro")
	botao(tela(fora), true)
	passar(0.6)
	conferir(v.colheita.ativa and v.alcance.recado() == "", "A parte de fora se colhe")
	passar(2.0)
	conferir(v.colheita.na_mao() > 0 and v.rotinas.plano(v.mao.ponto).distance_to(fora) < 1.5, "E vem pra mão, que fica em cima do trigo")
	botao(tela(fora), false)
	mexer(tela(meio + lado * 50.0))
	passar(0.8)
	var onde: Vector2 = v.rotinas.plano(v.mao.ponto)
	conferir(f.distancia(onde) < 0.3 and onde.distance_to(meio) > 36.0, "Com trigo a mão para na beira do campo (%.1f m)" % onde.distance_to(meio))
	v.cancelar()
	v.segurado = null
	v.na_mao = false
	v.colheita.parar()
	# Inteiro lá fora (a cidade encolheu): travado como antes.
	var longe := Pronta.por(v, "Campo", meio + Vector2(0, -52), 0.3)
	var g = v.campos.de(longe)
	g.estagio = v.campos.DOURADO
	var ali: Vector2 = g.centro
	olhar(ali, 30.0)
	botao(tela(ali), true)
	passar(0.6)
	conferir(not v.colheita.ativa and v.segurado == null and v.alcance.recado() != "", "Campo inteiro fora não se colhe")
	botao(tela(ali), false)

# 5 m além da linha pra mão (Jean, 30 dez), e construção com até 3/4 do lote pra fora.
func folga() -> void:
	for d in [36.5, 38.0]:
		var ali: Vector2 = meio + Vector2(d, 0)
		var n := arvore_em(ali)
		olhar(ali)
		mexer(tela(ali, 2.0))
		var pega: bool = d < 37.0
		conferir(v.iluminado == n and v.alcance.tem_o(n) == pega and n.find_children("*", "MeshInstance3D", true, false).any(func(x): return x.material_overlay == v.brilho) == pega, "A %.1f m, %s" % [d, "acende" if pega else "não acende"])
		botao(tela(ali, 2.0), true)
		botao(tela(ali, 2.0), false)
		conferir((v.segurado == n) == pega and (v.alcance.recado() == "") == pega, "E %s" % ("pega" if pega else "só dá o recado"))
		if pega:
			mexer(tela(meio + Vector2(36, 1)))
			passar(0.5)
			botao(tela(meio + Vector2(36, 1)), true)
			botao(tela(meio + Vector2(36, 1)), false)
			passar(1.5)
			conferir(v.segurado == null and v.rotinas.plano(n.position).distance_to(meio) > 34.0 and v.alcance.tem_o(n), "Solta lá fora, fica lá, e dá pra pegar de novo")
		passar(2.0)
	# Campo todo fora da linha, mas ao alcance da mão: não se planta ali, e o que já está de pé se colhe.
	var hm: float = c.fichas["Campo"].raio_mundo()
	var campo := Pronta.por(v, "Campo", meio + Vector2(0, -32.0 - hm * 1.5), 0.0)
	var f = v.campos.de(campo)
	conferir(f.distancia(meio) > 32.5 and f.distancia(meio) < 36.5 and v.alcance.tem_campo(f) and v.alcance.tem_o(campo) and not v.alcance.tem_lote(f.centro, f.giro, f.meia), "Campo a um passo da linha: a mão alcança, plantar não")
	# O quanto do lote: a mesma resposta de uma conta bem mais fina, girado, no canto entre dois círculos e no redondo.
	var duas := Influencia.new()
	duas.circulos.assign([Vector3(0, 0, 14), Vector3(20, 0, 14)])
	var pior := 0.0
	for i in 200:
		var p := Vector2(randf_range(-20, 40), randf_range(-20, 20))
		var giro := randf() * TAU
		var redondo := i % 2 == 0
		var dentro := 0
		var todos := 0
		for x in 40:
			for z in 40:
				var q := Vector2(x + 0.5, z + 0.5) / 20.0 - Vector2.ONE
				if not redondo or q.length() <= 1.0:
					todos += 1
					dentro += int(Influencia.distancia(duas.circulos, p + (q * 3.0).rotated(-giro)) <= 0.0)
		pior = maxf(pior, absf(duas.quanto(p, giro, 3.0, redondo) - float(dentro) / todos))
	conferir(pior < 0.06, "O quanto do lote está dentro sai certo (erro de até %.0f%%)" % (pior * 100))
	# De verdade, com o molde de cada tipo.
	for r in v.rotinas.reservas.keys():
		if v.rotinas.plano(r.position).distance_to(meio) > 14.0:
			v.remover_arvore(r)
	for tipo in ["Casa", "Armazém", "Templo"]:
		var meio_lote: float = c.fichas[tipo].raio_mundo()
		var certos := 0
		var vistos := 0
		for k in 24:
			var lado := Vector2.from_angle(TAU * k / 24)
			for quanto_fora in [0.3, 0.9]:
				var d: float = 32.0 + meio_lote * quanto_fora
				if not serve(tipo, d, TAU * k / 24):
					continue
				c.selecionar(tipo)
				c.angulo = TAU * k / 7
				c.atualizar(chao(meio + lado * d))
				if c.local_livre or c.motivo_predio == tr("ALCANCE_OBRA"):
					vistos += 1
					certos += int(c.local_livre == (quanto_fora < 0.5))
				c.cancelar()
		conferir(vistos > 12 and certos == vistos, "%s: um pouco mais da metade pra fora vale, quase toda não (%d de %d)" % [tipo, certos, vistos])
	var t := Time.get_ticks_usec()
	for i in 200:
		v.alcance.tem_predio(meio + Vector2(33.5, 0), 0.3, 2.6, false)
	print("Custo da pergunta do prédio: %.3f ms" % ((Time.get_ticks_usec() - t) / 2e5))

func plantar() -> void:
	var area: RefCounted = v.cidade.area()
	var hm: float = c.fichas["Campo"].raio_mundo()
	var meia := Vector2.ONE * hm
	conferir(area.toca(meio + Vector2(32.0 + hm - 0.2, 0), 0.0, meia), "Um tiquinho dentro vale")
	conferir(not area.toca(meio + Vector2(32.0 + hm + 0.01, 0), 0.0, meia), "Encostado por fora, não")
	var quina := hm * sqrt(2.0)
	conferir(area.toca(meio + Vector2(32.0 + quina - 0.2, 0), PI / 4, meia) and not area.toca(meio + Vector2(32.0 + quina - 0.2, 0), 0.0, meia), "Girado, vale a quina dele")
	conferir(not area.toca(meio + Vector2.ONE.normalized() * (32.0 + hm + 0.4), PI / 4, meia), "E a caixa de fora dele não engana")
	# No canto cheio entre dois círculos vale a mesma luz do chão: a conta bate com a de olhar ponto por ponto.
	var duas := Influencia.new()
	duas.circulos.assign([Vector3(0, 0, 14), Vector3(20, 0, 14)])
	var erros := 0
	for i in 400:
		var p := Vector2(randf_range(-30, 50), randf_range(-30, 30))
		var giro := randf() * TAU
		var perto := INF
		for x in 21:
			for z in 21:
				perto = minf(perto, Influencia.distancia(duas.circulos, p + (Vector2(x, z) / 10.0 - Vector2.ONE).rotated(-giro) * hm))
		if absf(perto) > 0.4 and duas.toca(p, giro, meia) != (perto < 0.0):
			erros += 1
	conferir(erros == 0, "Bate com a borda desenhada em 400 lugares (%d erros)" % erros)
	# De verdade, com o molde: verde com um pedaço dentro, vermelho todo fora.
	var rumo := -1.0
	for r in v.rotinas.reservas.keys():
		if v.rotinas.plano(r.position).distance_to(meio) > 14.0:
			v.remover_arvore(r)
	for k in 60:
		if [32.0, 36.0, 40.0, 46.0].all(func(d): return serve("Campo", d, TAU * k / 60)):
			rumo = TAU * k / 60
			break
	conferir(rumo >= 0.0, "Achou um rumo bom pro campo")
	var lado := Vector2.from_angle(rumo)
	c.selecionar("Campo")
	c.angulo = -rumo
	c.atualizar(chao(meio + lado * (32.0 + hm - 0.6)))
	conferir(c.local_livre, "Molde com a beira dentro: verde (%s)" % c.motivo_predio)
	c.atualizar(chao(meio + lado * (32.0 + hm + 0.8)))
	conferir(not c.local_livre and c.motivo_predio == tr("ALCANCE_OBRA"), "Todo fora: vermelho com o motivo")
	c.atualizar(chao(meio + lado * (32.0 + hm - 0.6)))
	c.confirmar()
	conferir(c.obras.any(func(o): return o.tipo == "Campo"), "E dá pra plantar ali")
	v.cancelar()
	var obra: Dictionary = c.obras.filter(func(o): return o.tipo == "Campo")[0]
	conferir(v.alcance.tem_o(obra.modelo), "Em obra já dá pra copiar")
	# O seguinte, colado nele pra fora, não pega carona: campo não empurra a borda.
	c.selecionar("Campo")
	c.angulo = -rumo
	c.atualizar(chao(v.rotinas.plano(obra.modelo.position) + lado * (2.0 * hm + 0.2)))
	conferir(not c.local_livre, "O próximo da fila, todo fora, não vale")
	c.atualizar(chao(v.rotinas.plano(obra.modelo.position) + lado.orthogonal() * (2.0 * hm + 0.2)))
	conferir(c.local_livre == area.toca(v.rotinas.plano(c.molde.position), c.molde.rotation.y, meia), "O do lado segue a mesma conta (%s)" % c.local_livre)
	v.cancelar()
	var t := Time.get_ticks_usec()
	for i in 200:
		area.toca(meio + Vector2(32.0 + hm + 1.0, 0), 0.3, meia)
	print("Custo da pergunta do lote: %.3f ms" % ((Time.get_ticks_usec() - t) / 2e5))

func save() -> void:
	por("Casa", 27.0)
	por("Santuário", 57.0)
	por("Casa", 80.0, 0.2)
	var lista: Array = v.cidade.area().circulos.duplicate()
	var dados: Dictionary = Arquivo.capturar(v)
	conferir(not dados.is_empty() and not str(dados.cidades[0].keys()).contains("influencia"), "Nada da área vai no save")
	var outra: Node3D = preload("res://avora.tscn").instantiate()
	outra.praca_salva = dados.cidades[0].praca
	root.add_child(outra)
	outra.set_physics_process(false)
	outra.set_process(false)
	for i in 3:
		await physics_frame
	conferir(Arquivo.restaurar(outra, dados), "O save abre")
	var de_volta: Array = outra.cidade.area().circulos
	conferir(de_volta.size() == lista.size() and range(lista.size()).all(func(i): return de_volta[i].distance_to(lista[i]) < 0.05), "E a área é a mesma")
	outra.free()

# --- O desenho -------------------------------------------------------------------------------------------

func quadros(n: int) -> void:
	for i in n:
		passar(DT)
		v.alcance.desenhar()

func valor(campo: PackedFloat32Array, p: Vector2) -> float:
	var q: Vector2 = ((p - Vector2.ONE * v.alcance.inicio()) / v.alcance.passo()).round()
	return campo[int(q.y) * v.alcance.LADO + int(q.x)]

func desenho() -> void:
	var a = v.alcance
	olhar(meio, 60.0)
	mexer(tela(meio + Vector2(10, 0)))
	for i in 400:
		quadros(1)
		if not a.agora.is_empty():
			break
	conferir(not a.agora.is_empty() and a.andou < 0.2 and a.dito.area_liga == 1.0, "Partida nova: a borda nasce na praça e se abre")
	quadros(220)
	conferir(a.andou == 1.0 and a.perto == 0.0 and a.forca == 0.0 and a.onda.w == 0.0 and v.paisagem.material_chao.get_shader_parameter("area_fio") == a.DE_DIA, "Aberta e com a mão no meio, fica só o fio leve")
	conferir(absf(valor(a.agora, meio) + 32.0) < 3.6 and absf(valor(a.agora, meio + Vector2(57, 0)) - 25.0) < 3.6, "A imagem bate com a conta")
	mexer(tela(meio + Vector2(20, 0)))
	olhar(meio + Vector2(25, 0), 40.0)
	mexer(tela(meio + Vector2(25, 0)))
	quadros(30)
	conferir(a.perto == 1.0 and a.forca == 0.0, "Mão vazia perto da borda: acende em volta dela")
	olhar(meio, 60.0)
	mexer(tela(meio + Vector2(5, 0)))
	quadros(40)
	conferir(a.perto == 0.0, "Saiu de perto, volta pro fio leve")
	v.ceu.escuro = 1.0
	a.desenhar()
	conferir(v.paisagem.material_chao.get_shader_parameter("area_fio") == a.DE_NOITE, "De noite, mais fraco ainda")
	v.ceu.escuro = 0.0
	a.desenhar()
	var sabe: Dictionary = a.dito.duplicate()
	quadros(30)
	conferir(sabe.keys().filter(func(k): return k != "area_cor" and sabe[k] != a.dito[k]).is_empty(), "Parada, não manda nada pro shader")
	c.selecionar("Casa")
	quadros(20)
	conferir(a.forca == 1.0, "Com construção na mão, a volta inteira")
	v.cancelar()
	quadros(30)
	var antes: PackedFloat32Array = a.agora.duplicate()
	var no_centro := por("Casa", 15.0)
	quadros(30)
	conferir(a.agora == antes and a.andou == 1.0, "Casa no meio da vila não mexe na borda")
	var curta := por("Casa", 27.0, PI)
	a.refazer()
	conferir(not a.conta.is_empty(), "Ampliação agendada")
	derrubar(curta)
	a.refazer()
	a.adiantar(1000000)
	conferir(a.agora == antes and a.desenhados == v.cidade.area().circulos, "Demolir antes de acabar a textura descarta a expansão")
	var casa := por("Casa", 27.0)
	for i in 400:
		quadros(1)
		if a.andou < 1.0:
			break
	conferir(a.andou < 0.1 and a.onda.w == 1.0 and valor(a.antes, meio + Vector2(36, 0)) > 3.0 and valor(a.agora, meio + Vector2(36, 0)) < -3.0, "Obra pronta: a borda sai de onde estava")
	quadros(60)
	conferir(a.andou > 0.4 and a.andou < 0.6, "E leva uns 2 s")
	quadros(110)
	conferir(a.andou == 1.0 and a.onda.w == 0.0, "Depois volta pro fio leve")
	c.selecionar(c.MARTELO)
	quadros(20)
	conferir(a.forca == 0.0 and a.perda == 0.0, "Só o martelo não acende nada")
	olhar(meio + Vector2(27, 0), 40.0)
	mexer(tela(meio + Vector2(27, 0), 1.0))
	quadros(80)
	conferir(c.demolicao.alvo.get("predio") == casa and a.perdeu and a.perda == 1.0 and a.forca == 1.0, "Martelo na casa da ponta: mostra o que some")
	olhar(meio + Vector2(15, 0), 40.0)
	mexer(tela(meio + Vector2(15, 0), 1.0))
	quadros(40)
	conferir(c.demolicao.alvo.get("predio") == no_centro and not a.perdeu and a.perda == 0.0, "Na do meio, nada some")
	v.cancelar()
	# Custo de um quadro com a vila grande e a borda acesa.
	for k in 70:
		por("Casa", 22.0 + 9.0 * (k % 5), TAU * k / 70)
	v.milagres.escolha = "Chuva"
	quadros(10)
	var pior := 0
	var total := 0
	for i in 300:
		var t := Time.get_ticks_usec()
		a.desenhar()
		t = Time.get_ticks_usec() - t
		v.tempo += DT
		pior = maxi(pior, t)
		total += t
	print("Custo com %d círculos: %.2f ms por quadro, pior %.2f" % [v.cidade.area().circulos.size(), total / 300.0 / 1000.0, pior / 1000.0])
	conferir(total / 300.0 < 2500.0, "Cabe no quadro")

# A prévia do território com o prédio na mão: a mesma conta da regra, com as soltas que ele religa.
func ganho() -> void:
	var a = v.alcance
	var rumo := -1.0
	for k in 60:
		if [17.5, 27.0, 31.0].all(func(d): return serve("Casa", d, TAU * k / 60)):
			rumo = TAU * k / 60
			break
	conferir(rumo >= 0.0, "Achou um rumo bom pra casa")
	for r in v.rotinas.reservas.keys():
		if v.rotinas.plano(r.position).distance_to(meio) > 14.0:
			v.remover_arvore(r)
	olhar(meio, 60.0)
	mexer(tela(meio + Vector2(5, 0)))
	quadros(400)
	var lado := Vector2.from_angle(rumo)
	var na_mao := func(tipo: String, longe: float, n := 20) -> void:
		if c.tipo != tipo:
			c.selecionar(tipo)
		for i in n:
			v.tempo += DT
			c.atualizar(chao(meio + lado * longe))
			a.desenhar()
	na_mao.call("Casa", 31.0)
	conferir(c.local_livre and a.ganha == 1.0 and a.novo.z == 14.0 and Vector2(a.novo.x, a.novo.y).distance_to(v.rotinas.plano(c.molde.position)) < 0.01 and a.religa.is_empty(), "Casa na beira: mostra o círculo dela")
	conferir(v.paisagem.material_chao.get_shader_parameter("area_novo").w == 1.0, "E a luz recebe")
	na_mao.call("Casa", 17.5)
	conferir(c.local_livre and a.ganha == 0.0, "No meio da vila, nada a ganhar")
	na_mao.call("Casa", 31.0)
	na_mao.call("Casa", 35.0)
	conferir(not c.local_livre and a.ganha == 0.0, "Vermelha, some")
	na_mao.call("Campo", 27.0)
	conferir(a.ganha == 0.0, "Campo não mostra nada")
	na_mao.call("Casa", 31.0)
	v.cancelar()
	quadros(20)
	conferir(a.ganha == 0.0, "Cancelou, some")
	var ilha := por("Casa", 57.0, rumo)
	por("Casa", 84.0, rumo)
	conferir(v.cidade.area().soltas.size() == 2, "Duas casas soltas lá fora")
	na_mao.call("Casa", 31.0, 60)
	conferir(a.religa.size() == 2 and a.religou == 1.0 and a.ganha == 1.0, "A casa no meio mostra também as duas que ela religa")
	# O martelo usa a mesma imagem: na volta, a das soltas tem de ser refeita.
	v.cancelar()
	var ponta := por("Casa", 27.0, rumo + PI)
	quadros(200)
	na_mao.call("Casa", 31.0, 60)
	v.cancelar()
	quadros(40)
	c.selecionar(c.MARTELO)
	olhar(v.rotinas.plano(ponta.position), 40.0)
	mexer(tela(v.rotinas.plano(ponta.position), 1.0))
	quadros(80)
	conferir(a.medido == ponta and a.perdeu, "O martelo mostra a perda da casa da ponta")
	v.cancelar()
	olhar(meio, 60.0)
	mexer(tela(meio + Vector2(5, 0)))
	quadros(40)
	# Sem tela a imagem não dá pra ler de volta: vale ver a conta dela acontecer de novo.
	var refeita := false
	for i in 60:
		na_mao.call("Casa", 31.0, 1)
		refeita = refeita or (a.religa.is_empty() and not a.conta.is_empty())
	conferir(refeita and a.religa.size() == 2 and a.religou == 1.0, "Depois do martelo, a prévia refaz a imagem e volta")
	var refeitas := 0
	for i in 40:
		na_mao.call("Casa", 30.0 + 0.04 * i, 1)
		refeitas += 0 if a.conta.is_empty() else 1
	conferir(refeitas == 0, "Mexer o molde não refaz a imagem")
	na_mao.call("Casa", 31.0)
	var previa: Array = a.desenhados + [a.novo] + a.religa
	var campo: PackedFloat32Array = a.agora
	conferir(not v.cidade.area().tem(v.rotinas.plano(ilha.position)), "A prévia não muda a regra")
	var no: Vector3 = c.molde.position
	v.cancelar()
	Pronta.por(v, "Casa", v.rotinas.plano(no))
	var depois: Array = v.cidade.area().circulos.duplicate()
	previa.sort()
	depois.sort()
	conferir(previa.size() == depois.size() and range(previa.size()).all(func(i): return previa[i].distance_to(depois[i]) < 0.05), "Construída, a área é a da prévia")
	conferir(campo == a.agora, "E a imagem da área não foi mexida pela prévia")
	quadros(200)
	# Custo com a vila grande e as casas soltas que couberem em terra.
	for k in 70:
		por("Casa", 22.0 + 9.0 * (k % 3), TAU * k / 70)
	for k in 90:
		var p := meio + Vector2.from_angle(TAU * k / 90) * 125.0
		if v.solo_em(Vector3(p.x, 0, p.y)) != null:
			por("Casa", 125.0, TAU * k / 90)
	quadros(300)
	na_mao.call("Casa", 31.0, 30)
	var t := Time.get_ticks_usec()
	for i in 1000:
		v.cidade.area().ganho(Vector3(meio.x + 31.0, meio.y, 14.0))
	print("Custo da pergunta com %d círculos e %d soltas: %.3f ms" % [v.cidade.area().circulos.size(), v.cidade.area().soltas.size(), (Time.get_ticks_usec() - t) / 1e6])
	v.cancelar()
