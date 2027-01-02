extends SceneTree

# godot --headless --fixed-fps 60 --path . --script res://tests/copia_melhorada_test.gd [-- nome do caso]
# Copiar um prédio melhorado, ou escolher ele no menu, põe na mão o melhorado, que nasce pronto numa obra só: preço, molde, Livro, camas, demolir e save.
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Construcao = preload("res://construcao.gd")
const CAMINHO := "user://copia_melhorada.save"
# Quanto o Jean ouviu que ia custar (28 dez), e o trabalho das duas obras somado.
const PRECO := {popular = Vector2i(17, 0), confortavel = Vector2i(17, 7), armazem_2 = Vector2i(36, 14)}
const TRABALHO := {popular = 75.0, confortavel = 85.0, armazem_2 = 220.0}
var falhas := 0

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	executar.call_deferred()

func conferir(ok: bool, nome: String) -> void:
	print(nome, " ", ok)
	falhas += int(not ok)

func executar() -> void:
	seed(37)
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["preco", "casa", "fontes", "armazem", "gente", "salvar", "estragado", "menu", "menu_no_save"]:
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
	v.tutu.espera = 9999.0
	if dados.is_empty():
		Pronta.povoar(v)
		v.deus.conhecimentos.append_array(PRECO.keys())
	else:
		conferir(Pronta.restaurar(v, dados), "A ilha volta")
	v.mata.frutas.clear()
	v.celeiros.consumindo = false
	return v

func fim(v) -> void:
	v.queue_free()
	await process_frame

func reabrir(v):
	conferir(Arquivo.gravar(CAMINHO, Arquivo.capturar(v)), "Grava")
	await fim(v)
	var dados := Arquivo.ler(CAMINHO)
	conferir(not dados.is_empty(), "E o save abre")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	return await ilha(dados)

func do_tipo(v, nivel: String) -> Node3D:
	var tipo: String = Construcao.MELHORIAS[nivel].tipo
	return v.construcao.prontos.keys().filter(func(n): return v.construcao.prontos[n] == tipo and not n.has_meta("nivel"))[0]

# Um prédio daquele nível já de pé na vila.
func melhorado(v, nivel: String) -> Node3D:
	var n := do_tipo(v, nivel)
	v.construcao.por_nivel(n, nivel)
	return n

func soltar(c) -> void:
	c.copiando = false
	c.pendente = false
	c.botao = 0

func copiar(v, achado: Array) -> bool:
	var ok: bool = v.construcao.copiar_o_que(achado, Vector2.ZERO)
	soltar(v.construcao)
	return ok

# Põe o que está na mão no primeiro lugar que aceitar.
func por(v) -> Dictionary:
	var c = v.construcao
	for x in range(-48, 49, 4):
		for z in range(-48, 49, 4):
			var p = v.solo_em(Vector3(x, 0, z))
			if p == null:
				continue
			c.atualizar(p)
			if c.local_livre:
				c.confirmar()
				return c.obras.back()
	return {}

func terminar(v, o: Dictionary) -> void:
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)

func malhas(n: Node3D) -> Array:
	return n.find_children("*", "MeshInstance3D", true, false).filter(func(p): return not p.has_meta("estoque")).map(func(p): return p.mesh)

func volta_de(v, o: Dictionary) -> Dictionary:
	return v.construcao.demolicao.recuperavel({predio = o.modelo, obra = o})

func andar_ate(v, pronto: Callable, segundos := 600.0) -> bool:
	for i in roundi(segundos * 10):
		if pronto.call():
			return true
		v._physics_process(0.1)
	return pronto.call()

# --- Casos ---------------------------------------------------------------------------------------------

func preco() -> void:
	var v = await ilha()
	var c = v.construcao
	for nivel in Construcao.MELHORIAS:
		var m: Dictionary = Construcao.MELHORIAS[nivel]
		if c.fichas[m.tipo].unico:
			continue # a Pedreira não se copia
		var dois: Vector2i = c.fichas[m.tipo].custo + m.custo
		var direto: Vector2i = c.preco_direto(nivel)
		conferir(PRECO.get(nivel) == direto and direto.x >= dois.x and direto.y >= dois.y and direto != dois, "%s: direto %s, reformando %s" % [nivel, direto, dois])
		var igual: bool = m.custo == {popular = Vector2i(4, 0), confortavel = Vector2i(4, 6), armazem_2 = Vector2i(20, 8)}[nivel]
		conferir(igual, "%s: reformar custa o mesmo de antes" % nivel)
	await fim(v)

func casa() -> void:
	var v = await ilha()
	var c = v.construcao
	Pronta.guardar(v, 100, 50)
	for nivel in ["popular", "confortavel"]:
		var n := melhorado(v, nivel)
		conferir(copiar(v, [n, {}, null]) and c.tipo == "Casa" and c.nivel_na_mao == nivel, "Copiar a %s traz ela" % nivel)
		conferir(malhas(c.molde) == malhas(n), "O molde já tem a cara dela")
		var camas: int = c.capacidade()
		var o := por(v)
		conferir(not o.is_empty() and o.custo == {madeira = PRECO[nivel].x, pedra = PRECO[nivel].y} and o.total == TRABALHO[nivel], "Uma obra só, com o preço e o trabalho das duas %s %s" % [o.get("custo"), o.get("total")])
		conferir(c.nivel_na_mao == "" and c.nome_da_obra(o) == c.nome_da_melhoria(nivel), "A mão fica vazia, e a obra diz o que vai ser")
		conferir(c.capacidade() == camas and o.modelo not in c.casas_em_ordem() and not c.pode_reformar(o.modelo), "Em obra não é casa de ninguém")
		o.entregue = o.custo.duplicate()
		c.trabalhar(o, o.total * 0.5)
		conferir(o in c.obras and c.capacidade() == camas, "Na metade também não")
		c.trabalhar(o, o.total)
		conferir(c.obras.is_empty() and o.modelo.get_meta("nivel", "") == nivel and c.capacidade() == camas + Construcao.MELHORIAS[nivel].vagas and c.conforto_de(o.modelo) == Construcao.MELHORIAS[nivel].conforto,
			"Pronta, já vale as camas e o conforto")
		conferir(malhas(o.modelo) == malhas(n) and c.melhorias_de(o.modelo).is_empty(), "Com o desenho certo, e sem oferecer Melhorar")
		var volta := volta_de(v, o)
		conferir(volta == {madeira = PRECO[nivel].x / 2, pedra = PRECO[nivel].y / 2}, "Demolir devolve metade do que ela custou %s" % volta)
	# Reformada na mão: a conta de antes.
	var velha := do_tipo(v, "popular")
	c.reformar(velha, "popular")
	terminar(v, c.reforma_de(velha))
	conferir(volta_de(v, c.demolicao.obra_de(velha)) == {madeira = 7, pedra = 0}, "A reformada devolve metade das duas, como antes")
	# O que está no texto da mão é o preço cheio.
	copiar(v, [velha, {}, null])
	for x in range(-48, 49, 4):
		if not c.local_livre:
			c.atualizar(v.solo_em(Vector3(x, 0, 24)))
	conferir(c.local_livre and "Casa popular" in c.aviso.text and "17 madeira" in c.aviso.text, "O aviso mostra o nome e o preço: %s" % c.aviso.text)
	c.cancelar()
	await fim(v)

# De onde se copia, e quando a cópia volta a ser a inicial.
func fontes() -> void:
	var v = await ilha()
	var c = v.construcao
	Pronta.guardar(v, 100, 50)
	var n := do_tipo(v, "confortavel")
	conferir(copiar(v, [n, {}, null]) and c.nivel_na_mao == "" and c.preco_na_mao() == c.fichas["Casa"].custo, "Casa inicial copia a inicial")
	c.cancelar()
	c.reformar(n, "confortavel")
	conferir(copiar(v, [n, {}, null]) and c.nivel_na_mao == "confortavel", "Em reforma, copia o que ela vai ser")
	var o := por(v)
	conferir(copiar(v, [null, o, null]) and c.nivel_na_mao == "confortavel", "A obra dela também copia o que vai ser")
	c.selecionar("Casa")
	conferir(c.nivel_na_mao == "" and c.preco_na_mao() == c.fichas["Casa"].custo, "Pelo menu Construir sai a inicial")
	c.cancelar()
	v.deus.conhecimentos.erase("confortavel")
	conferir(copiar(v, [n, {}, null]) and c.nivel_na_mao == "", "Sem saber no Livro, a cópia é da inicial")
	c.cancelar()
	await fim(v)

func armazem() -> void:
	var v = await ilha()
	var c = v.construcao
	Pronta.guardar(v, 100, 50)
	var n := melhorado(v, "armazem_2")
	conferir(copiar(v, [n, {}, null]) and malhas(c.molde) == malhas(n), "Copiar o armazém nível 2 traz ele")
	var o := por(v)
	conferir(o.custo == {madeira = 36, pedra = 14} and o.total == TRABALHO.armazem_2 and o.modelo not in v.armazens.locais, "Uma obra só, 36 e 14")
	terminar(v, o)
	var s: Dictionary = v.armazens.locais[o.modelo]
	conferir([s.madeira.limite, s.pedra.limite, s.madeira.quantidade, s.pedra.quantidade] == [250, 150, 0, 0], "Pronto, guarda 250 e 150, e começa vazio")
	conferir(malhas(o.modelo) == malhas(n) and o.modelo.get_children().filter(func(p): return p.has_meta("estoque")).size() == 4, "Com o desenho e as quatro pilhas")
	conferir(volta_de(v, o) == {madeira = 18, pedra = 7}, "Demolir devolve metade")
	await fim(v)

# Os construtores erguem do começo ao fim, e a família entra só depois.
func gente() -> void:
	var v = await ilha()
	var c = v.construcao
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor")
	Pronta.guardar(v, 60, 30)
	for n in v.rotinas.reservas:
		v.rotinas.reservas[n] = 0
	copiar(v, [melhorado(v, "confortavel"), {}, null])
	var o := por(v)
	var de: Array = v.rotinas.moradores.slice(0, 3)
	for m in de:
		v.rotinas.tirar_de_casa(m)
	var antes := false
	conferir(andar_ate(v, func():
		antes = antes or (o in c.obras and v.rotinas.moradores.any(func(m): return m.casa != null and m.casa.get_parent() == o.modelo))
		return o not in c.obras), "A equipe termina")
	conferir(not antes and v.armazens.total("madeira") == 43 and v.armazens.total("pedra") == 23, "Gastou 17 e 7, e ninguém morou antes (%d e %d)" % [v.armazens.total("madeira"), v.armazens.total("pedra")])
	await fim(v)

func retrato(v) -> Array:
	return v.construcao.historico.filter(func(o): return o.has("nivel")).map(func(o): return [o.tipo, o.nivel, o.custo, o.entregue, o.total, snappedf(o.feito, 0.01), o in v.construcao.obras, o.modelo.get_meta("nivel", ""), v.construcao.vagas_de(o.modelo) if o.modelo in v.construcao.prontos else -1, volta_de(v, o)])

func salvar() -> void:
	var v = await ilha()
	Pronta.guardar(v, 100, 50)
	for nivel in PRECO:
		var n := melhorado(v, nivel)
		for caso in ["nada", "metade", "pronta"]:
			copiar(v, [n, {}, null])
			var o := por(v)
			if o.is_empty():
				conferir(false, "Coube %s %s" % [nivel, caso])
			elif caso == "metade":
				o.entregue = {madeira = 9, pedra = mini(4, o.custo.pedra)}
				v.construcao.trabalhar(o, o.total * 0.2)
			elif caso == "pronta":
				terminar(v, o)
	var antes := retrato(v)
	conferir(antes.size() == 9, "Nove prédios, prontos e em obra")
	v = await reabrir(v)
	conferir(retrato(v) == antes, "Volta igual: preço, trabalho, nível e o que o martelo devolve")
	if retrato(v) != antes:
		print(antes, "\n", retrato(v))
	conferir(v.construcao.obras.all(func(o): return malhas(o.modelo) == preload("res://construcoes_modelo.gd").malhas(o.nivel).values() and o.canteiro.partes.size() == malhas(o.modelo).size()), "As obras voltam com o desenho do nível")
	for o in v.construcao.obras.duplicate():
		terminar(v, o)
	conferir(v.construcao.obras.is_empty() and retrato(v).all(func(r): return r[1] == r[7]), "E terminam no nível certo")
	await fim(v)

func estragado() -> void:
	var boa := {tipo = "Casa", feito = 9.0, total = 85.0, nivel = "confortavel", direto = true}
	conferir(Construcao.nivel_valido(boa), "Obra que nasce melhorada é save bom")
	for troca in [{nivel = "armazem_2"}, {nivel = "castelo"}, {direto = 1}, {direto = false}, {reforma = {nivel = "popular", feito = 0.0, entregue = {madeira = 0, pedra = 0}}}]:
		var ruim := boa.duplicate()
		ruim.merge(troca, true)
		conferir(not Construcao.nivel_valido(ruim), "Estragado não abre: %s" % troca)
	boa.erase("nivel")
	conferir(not Construcao.nivel_valido(boa), "Nem sem o nível")
	conferir(not Construcao.nivel_valido({tipo = "Casa", feito = 9.0, total = 45.0, nivel = "popular"}), "Nem nível em obra comum")

# --- Pelo menu Construir (Jean, 2 jan): igual à cópia ----------------------------------------------------

func pelo_menu(v, nivel: String) -> void:
	var m = v.construcao.catalogo
	m.aba = m.aba_de(nivel)
	m.abrir()
	m.botoes[nivel].pressed.emit()

# O que a mão mostra e o que a obra guarda: tudo que tem de dar igual.
func na_mao(c) -> Array:
	return [c.tipo, c.nivel_na_mao, c.preco_na_mao(), c.copiando, malhas(c.molde)]

func da_obra(c, o: Dictionary) -> Array:
	return [o.tipo, o.get("nivel"), o.custo, o.entregue, o.total, o.feito, o.has("reforma"), c.nome_da_obra(o)]

func do_predio(v, o: Dictionary) -> Array:
	var c = v.construcao
	var n: Node3D = o.modelo
	return [c.prontos[n], n.get_meta("nivel", ""), c.nome_do_predio(n), malhas(n), c.vagas_de(n), c.conforto_de(n), c.melhorias_de(n), v.armazens.locais[n].madeira.limite if n in v.armazens.locais else 0, volta_de(v, o)]

func menu() -> void:
	var v = await ilha()
	var c = v.construcao
	var m = c.catalogo
	Pronta.guardar(v, 100, 50)
	v.deus.conhecimentos.clear()
	conferir(PRECO.keys().all(func(nivel): return nivel not in m.itens()) and m.itens().has("Casa") and m.itens().has("Armazém"), "Sem aprender, só os básicos")
	v.deus.essencia = 500
	for nivel in PRECO:
		var tipo: String = Construcao.MELHORIAS[nivel].tipo
		conferir(v.essencia.aprender(nivel) and nivel in m.itens() and m.aba_de(nivel) == m.aba_de(tipo), "%s: aprendeu, entrou na aba %s" % [nivel, m.aba_de(nivel)])
	conferir(m.itens().slice(m.itens().find("Casa"), m.itens().find("Casa") + 3) == ["Casa", "popular", "confortavel"] and m.itens()[m.itens().find("Armazém") + 1] == "armazem_2", "Logo depois do básico de cada um")
	v.deus.conhecimentos.append_array(["pedreira", "pedreira_2"])
	conferir("Pedreira" in m.itens() and "pedreira_2" not in m.itens(), "A Pedreira nível 2 continua só no cinzel")
	for nivel in PRECO:
		copiar(v, [melhorado(v, nivel), {}, null])
		var mao := na_mao(c)
		var copia := por(v)
		pelo_menu(v, nivel)
		conferir(na_mao(c) == mao and mao[2] == PRECO[nivel], "%s: o molde, o preço e o nível são os da cópia" % nivel)
		var nova := por(v)
		conferir(not nova.is_empty() and da_obra(c, nova) == da_obra(c, copia) and nova.total == TRABALHO[nivel] and c.tipo == "", "A obra também %s" % [nova.get("custo")])
		for o: Dictionary in [copia, nova]:
			o.entregue = o.custo.duplicate()
			c.trabalhar(o, o.total * 0.5)
		var metade := volta_de(v, nova)
		conferir(metade == volta_de(v, copia) and metade.madeira > 0, "Demolir na metade devolve o mesmo %s" % metade)
		for o: Dictionary in [copia, nova]:
			c.trabalhar(o, o.total)
		conferir(c.obras.is_empty() and do_predio(v, nova) == do_predio(v, copia), "E o prédio pronto é o mesmo")
		conferir(volta_de(v, nova) == {madeira = PRECO[nivel].x / 2, pedra = PRECO[nivel].y / 2}, "Demolir pronto devolve metade %s" % volta_de(v, nova))
	# O básico do lado continua o básico.
	pelo_menu(v, "popular")
	m.abrir()
	m.trocar_aba("Moradia")
	m.botoes["Casa"].pressed.emit()
	conferir(c.tipo == "Casa" and c.nivel_na_mao == "" and c.preco_na_mao() == c.fichas["Casa"].custo, "Depois dela, o cartão da casa segue dando a casa comum")
	c.cancelar()
	await fim(v)

func menu_no_save() -> void:
	var v = await ilha()
	Pronta.guardar(v, 100, 50)
	var antes := []
	for nivel in PRECO:
		pelo_menu(v, nivel)
		var o := por(v)
		o.entregue = {madeira = o.custo.madeira / 2, pedra = o.custo.pedra / 2}
		v.construcao.trabalhar(o, o.total * 0.3)
		antes.append(da_obra(v.construcao, o))
	v = await reabrir(v)
	var c = v.construcao
	conferir(c.obras.size() == 3 and c.obras.map(func(o): return da_obra(c, o)) == antes, "As três voltam no meio da obra, com nível, preço e andamento")
	for o: Dictionary in c.obras.duplicate():
		var nivel: String = o.nivel
		terminar(v, o)
		conferir(o.modelo.get_meta("nivel", "") == nivel and volta_de(v, o) == {madeira = PRECO[nivel].x / 2, pedra = PRECO[nivel].y / 2}, "%s: termina melhorada e devolve metade" % nivel)
	await fim(v)
