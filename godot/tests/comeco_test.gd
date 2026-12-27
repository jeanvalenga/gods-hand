extends SceneTree

# godot --headless --path . --script res://tests/comeco_test.gd -- [casos]
# Começar do zero (ideia 25, rodada 3; mapa 5): nada pronto, o kit, a vila sem armazém e sem celeiro, a comida no chão,
# poço e mural do jogador, a carência da árvore, o marco das casas, o Lume e o save antes e depois do primeiro armazém e
# do primeiro celeiro. O caso `noite`, só pelo nome, mede a primeira noite. O ritmo até 40 moradores é da equilibrio_test.
const Arquivo = preload("res://arquivo.gd")
const Avora = preload("res://avora.gd")
const DT := 0.1
var sucesso := true

func _initialize() -> void:
	testar.call_deferred()

func conferir(ok: bool, nome: String) -> void:
	print(nome, " ", ok)
	sucesso = sucesso and ok

func testar() -> void:
	seed(25)
	Avora.agrupar_passos = false
	# Aqui a semente já vem plantada no meio da região; plantar é da semente_test.
	Avora.plantar_em = preload("res://praca.gd").REGIAO.centro
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["nada_pronto", "mapas_de_antes", "sem_armazem", "sem_celeiro", "kit_fica", "com_celeiro", "comida_do_chao", "na_mao", "gravidez", "carencia", "poco_e_mural", "fe", "lume", "essencia", "sem_mistura", "demolidos", "saves", "save_torto"]:
		if pedidos.is_empty() or caso in pedidos:
			await call(caso)
	if "noite" in pedidos:
		await noite()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

# Uma partida nova de verdade, já começada, andando só quando a suíte manda.
var jogo
func nova(mapa := 5):
	Avora.mapa_de_partida = mapa
	jogo = preload("res://partida.tscn").instantiate()
	jogo.caminho = "user://comeco-%d.save" % Time.get_ticks_usec()
	root.add_child(jogo)
	jogo.set_physics_process(false)
	await physics_frame
	await physics_frame
	jogo.abrir()
	jogo.comecar()
	var v = jogo.vila
	v.set_physics_process(false)
	v.som.button_pressed = true
	v.rotinas.preparar_mapa()
	Avora.mapa_de_partida = Avora.MAPA_ATUAL
	return v

func fechar() -> void:
	jogo.free()

func andar(v, segundos: float, ate := Callable()) -> float:
	for i in int(segundos / DT):
		if ate.is_valid() and ate.call():
			return i * DT
		v._physics_process(DT)
	return segundos

func soma(v, tipo: String, serve := Callable()) -> int:
	var total := 0
	for n in v.lenha.pilhas:
		if v.lenha.pilhas[n].tipo == tipo and (not serve.is_valid() or serve.call(n)):
			total += v.lenha.pilhas[n].quantidade
	return total

func gastar(v, tipo: String) -> void:
	for n in v.lenha.pilhas.keys():
		if v.lenha.pilhas[n].tipo == tipo:
			v.lenha.cancelar(n)
			v.lenha.pilhas[n].quantidade = 0
			v.lenha.atualizar(n)

# Põe uma construção no primeiro lugar livre em volta de `perto`.
func por(v, tipo: String, perto = null) -> Dictionary:
	var c = v.construcao
	var meio: Vector3 = perto if perto != null else v.centro_da_praca()
	c.selecionar(tipo)
	for raio in range(12, 60, 3):
		for k in 24:
			var solo = v.solo_em(meio + Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 24) * raio)
			if solo == null:
				continue
			c.atualizar(solo)
			if c.local_livre:
				c.confirmar()
				return c.obras.back()
	c.cancelar()
	return {}

func pronta(v, tipo: String, perto = null) -> Node3D:
	var o := por(v, tipo, perto)
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	return o.modelo

func dar_a_todos(v, oficio: String) -> void:
	for m in v.rotinas.moradores:
		v.oficios.dar(m, oficio)

func plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

# --- O que aparece -------------------------------------------------------------------------------------

func nada_pronto() -> void:
	var v = await nova()
	var c = v.construcao
	conferir(v.mapa == 5 and v.montada and v.do_zero(), "Partida nova monta no mapa 5")
	conferir(c.prontos.is_empty() and c.obras.is_empty() and c.vias.is_empty() and c.capacidade() == 0, "Nenhum prédio, obra ou rua")
	conferir(["Casa1", "Casa7", "Deposito", "Poco", "Celeiro", "Marco", "Templo"].all(func(n): return not v.has_node(n)), "Nada da vila antiga na cena")
	conferir(v.armazens.locais.is_empty() and v.celeiros.locais.is_empty() and v.oficios.marco == null and v.poco == null, "Sem armazém, celeiro, mural nem poço")
	conferir(v.fixos.size() == 2, "Só a árvore e o Tutu ocupam o chão (%d)" % v.fixos.size())
	conferir(soma(v, "madeira") == 60 and soma(v, "pedra") == 16 and soma(v, "trigo") == 100 and v.lenha.pilhas.size() == 8, "Kit de 60 madeiras, 16 pedras e 100 de comida, em 8 pilhas")
	conferir(v.lenha.pilhas.keys().all(func(n): return v.celeiros.do_kit(n) == (v.lenha.pilhas[n].tipo == "trigo")), "Só a comida leva a marca do kit")
	var p = v.cidade.praca
	print("  distância da praça: ", v.lenha.pilhas.keys().map(func(n): return snappedf(p.margem(plano(n.position)), 0.1)))
	conferir(v.lenha.pilhas.keys().all(func(n): return p.margem(plano(n.position)) > 1.5 and p.margem(plano(n.position)) < 5.0), "As pilhas ficam na grama, coladas na praça")
	conferir(v.armazens.total("madeira") == 60 and v.armazens.total("pedra") == 16 and v.celeiros.total() == 100, "O painel conta as pilhas")
	var n: Dictionary = v.oficios.contar()
	conferir(v.rotinas.moradores.size() == 16 and n[""] == 4 and n.agricultor == 3 and n.lenhador == 3 and n.construtor == 3 and n.pedreiro == 1 and n.reprodutor == 2, "16 moradores: 12 com ofício, 1 deles pedreiro, e 4 livres")
	var pedreiro = v.rotinas.moradores.filter(func(m): return m.oficio == "pedreiro")[0]
	conferir(pedreiro.estilo == 4 and pedreiro.corpo.find_child("Chapeu", true, false) != null, "Ele já começa de lenço")
	conferir(v.essencia.cumpridos().is_empty() and v.cidade.automatico.is_empty() and v.familias.aviso == "", "Pedreiro no começo não paga marco, não libera o automático nem dá aviso")
	conferir(v.rotinas.moradores.all(func(m): return m.casa == null and p.distancia(plano(m.corpo.position)) < 16.0), "Todos sem casa, em volta da praça")
	conferir(v.familias.contar().mulheres == 8, "Metade mulheres")
	var pedras: Array = v.rotinas.reservas.keys().filter(func(f): return f.scene_file_path.ends_with("/pedra.glb"))
	conferir(pedras.size() == 12 and pedras.all(func(f): return plano(f.position).distance_to(p.centro) >= 25.0), "As 12 pedras soltas pela ilha (%d)" % pedras.size())
	for i in range(1, 5):
		v.vista(i)
	conferir(v.camera.position.is_finite(), "As quatro vistas funcionam sem nada construído")
	conferir(v.celeiros.alerta() != "acabou" and v.celeiros.lugar_do_problema() == v.centro_da_praca(), "Sem mural, o aviso leva à praça")
	# Um minuto inteiro com todo mundo solto, de fogo a passeio.
	v.rotinas.pegar_fogo(v.rotinas.moradores[0])
	andar(v, 60)
	conferir(v.rotinas.moradores.size() == 16, "Um minuto sem nada construído")
	fechar()

func mapas_de_antes() -> void:
	for mapa in [1, 2, 3, 4]:
		var v = preload("res://avora.tscn").instantiate()
		v.mapa = mapa
		root.add_child(v)
		v.set_physics_process(false)
		await physics_frame
		await physics_frame
		var c = v.construcao
		conferir(not v.do_zero() and c.casas_em_ordem().size() == 7 and v.armazens.inicial == v.get_node("Deposito") and v.celeiros.total() == 60 and v.armazens.total("madeira") == 4 \
			and v.poco == v.get_node("Poco") and v.oficios.marco != null and not c.fichas.has("Poço") and not c.fichas.has("Mural"), "Mapa %d: tudo pronto como antes, sem poço nem mural no menu" % mapa)
		v.lenha.criar(v.centro_da_praca() + Vector3(12, 0, 0), 10, false, "trigo")
		v.lenha.criar(v.centro_da_praca() + Vector3(14, 0, 0), 10)
		conferir(v.celeiros.total() == 60 and v.armazens.total("madeira") == 4 and not v.desejos.em_carencia() and v.lista_do_lume() == v.LUME and v.essencia.casas_do_marco() == 5, "Mapa %d: pilha no chão não conta, e as regras são as de sempre" % mapa)
		v.free()

# --- Sem armazém ---------------------------------------------------------------------------------------

func sem_armazem() -> void:
	for tipo in ["madeira", "pedra"]:
		var v = await nova()
		gastar(v, "madeira")
		gastar(v, "pedra")
		conferir(v.armazens.total("madeira") == 0 and v.armazens.total("pedra") == 0, "Kit gasto inteiro sem armazém")
		dar_a_todos(v, "lenhador" if tipo == "madeira" else "pedreiro")
		var levou := andar(v, 420, func(): return soma(v, tipo) >= 32)
		conferir(soma(v, tipo) >= 32, "Sem armazém, %s vira pilha no chão (32 em %d s)" % [tipo, levou])
		var monte: Vector3 = v.patio_da_vila()
		conferir(v.lenha.pilhas.keys().filter(func(n): return v.lenha.pilhas[n].tipo == tipo).all(func(n): return n.position.distance_to(monte) < 12.0), "As pilhas ficam juntas, perto da praça")
		var antes := soma(v, tipo)
		andar(v, 120)
		conferir(soma(v, tipo) == antes and v.lenha.pilhas.values().filter(func(s): return s.tipo == tipo).size() == 2, "Duas pilhas cheias: ninguém junta mais (%d)" % soma(v, tipo))
		conferir(v.rotinas.moradores.filter(func(m): return m.carga > 0).size() <= 2, "E ninguém fica plantado com carga nas costas")
		fechar()
	# Com a madeira toda gasta, a vila sozinha levanta o primeiro armazém, e as pilhas entram nele.
	var v = await nova()
	gastar(v, "madeira")
	gastar(v, "pedra")
	por(v, "Armazém")
	var levou := andar(v, 780, func(): return not v.armazens.locais.is_empty())
	conferir(v.armazens.locais.size() == 1, "Sem madeira nem pedra, o armazém sai do mesmo jeito (%.1f min)" % (levou / 60))
	conferir(v.armazens.inicial == null and v.cidade.estoque == {"madeira": 0, "pedra": 0}, "Ele é um armazém comum, com o estoque dele")
	var local: Node3D = v.armazens.locais.keys()[0]
	v.lenha.criar(v.lenha.lugar_no_patio(v.patio_da_vila(), 2), 12)
	andar(v, 240, func(): return v.armazens.saldo(local, "madeira").quantidade >= 12)
	conferir(v.armazens.saldo(local, "madeira").quantidade >= 12, "Os livres levam a pilha pra dentro")
	# O único armazém demolido devolve tudo ao chão, e a vila volta a juntar no monte.
	var guardado: int = v.armazens.total("madeira")
	v.construcao.demolicao.demolir({predio = local, obra = v.construcao.demolicao.obra_de(local)})
	conferir(v.armazens.locais.is_empty() and v.armazens.total("madeira") == guardado + 5, "Armazém demolido: o estoque volta em pilhas")
	andar(v, 60)
	fechar()

# --- Sem celeiro ---------------------------------------------------------------------------------------

func campo_maduro(v) -> RefCounted:
	var campo = v.campos.de(pronta(v, "Campo"))
	v.campos.mudar(campo, v.campos.DOURADO)
	return campo

func do_kit(v) -> int:
	return soma(v, "trigo", v.celeiros.do_kit)

func sem_celeiro() -> void:
	var v = await nova()
	v.celeiros.consumindo = false
	dar_a_todos(v, "agricultor")
	var campo = campo_maduro(v)
	var safra: int = v.campos.comida_da_safra(campo.area())
	conferir(v.campos.tem_trabalho(campo) and v.celeiros.aceita(1), "Sem celeiro o campo maduro chama gente")
	var levou := andar(v, 300, func(): return soma(v, "trigo") - do_kit(v) >= safra)
	conferir(soma(v, "trigo") - do_kit(v) == safra and do_kit(v) == 100, "A safra inteira (%d) vira pilha no chão em %d s, sem encostar na do kit" % [safra, levou])
	conferir(v.celeiros.total() == 100 + safra, "E conta como comida")
	conferir(v.essencia.cumpridos().has("colheita"), "Vale o marco da primeira colheita")
	var pilhas: Array = v.lenha.pilhas.keys().filter(func(n): return v.lenha.pilhas[n].tipo == "trigo" and not v.celeiros.do_kit(n))
	conferir(pilhas.size() <= 2 and pilhas.all(func(n): return campo.distancia(plano(n.position)) < 12.0 and not campo.contem(plano(n.position), 0.5)), "Do lado do campo, fora dele (%d pilhas)" % pilhas.size())
	# Três pilhas cheias: o resto da safra espera no campo, sem ninguém preso com trigo.
	for i in 3:
		v.campos.mudar(campo, v.campos.DOURADO)
		andar(v, 260)
	conferir(soma(v, "trigo") - do_kit(v) == v.celeiros.NO_CHAO and campo.feixes > 0, "O chão guarda até %d; o resto fica no campo (%d)" % [v.celeiros.NO_CHAO, campo.feixes])
	conferir(v.rotinas.moradores.all(func(m): return m.trigo == 0), "Ninguém parado com trigo nas costas")
	# Campo demolido sem celeiro: nada se perde.
	var antes: int = soma(v, "trigo") + campo.feixes
	v.construcao.demolicao.demolir({predio = campo.no, obra = v.construcao.demolicao.obra_de(campo.no)})
	conferir(soma(v, "trigo") == antes, "Demolir o campo sem celeiro põe os feixes no chão")
	fechar()

func kit_fica() -> void:
	var v = await nova()
	v.celeiros.consumindo = false
	andar(v, 900)
	conferir(soma(v, "madeira") >= 60 and soma(v, "pedra") >= 16 and do_kit(v) == 100, "15 min sem ninguém usar: o kit continua inteiro (%d, %d, %d)" % [soma(v, "madeira"), soma(v, "pedra"), do_kit(v)])
	fechar()

func com_celeiro() -> void:
	var v = await nova()
	v.celeiros.consumindo = false
	var solta: Node3D = v.lenha.criar(v.lenha.lugar_no_patio(v.patio_da_vila(), 2), 20, false, "trigo")
	conferir(v.celeiros.total() == 120, "Sem celeiro, a pilha colhida também vale")
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "reprodutor")
	var celeiro := pronta(v, "Celeiro")
	conferir(v.celeiros.total() == 100 and v.celeiros.saldo(celeiro).quantidade == 0 and v.celeiros.vale(solta) == false, "Com ele pronto, só a do kit vale no chão")
	andar(v, 30)
	conferir(v.celeiros.total() == 100 and soma(v, "trigo") == 120, "Sem agricultor, a colhida fica lá sem alimentar ninguém")
	var feitos: Array = v.essencia.cumpridos().duplicate()
	for i in 6:
		v.oficios.dar(v.rotinas.moradores[i], "agricultor")
	gastar_so(v, solta)
	andar(v, 420, func(): return v.celeiros.saldo(celeiro).quantidade >= 100)
	conferir(v.celeiros.saldo(celeiro).quantidade == 100 and soma(v, "trigo") == 0, "Os agricultores levam a do kit pra dentro")
	conferir(v.essencia.cumpridos() == feitos and "colheita" not in feitos, "Guardar o kit não é a primeira colheita")
	# A mão também não ganha nada com ela.
	var dada: Node3D = v.lenha.criar(v.centro_da_praca() + Vector3(20, 0, 0), 30, false, "trigo", true)
	v.celeiros.saldo(celeiro).quantidade = 0
	v.celeiros.crise = true
	var bondade: float = v.deus.alinhamento
	v.colheita.entregar(dada, celeiro)
	conferir(v.deus.alinhamento == bondade and "colheita" not in v.essencia.cumpridos() and v.celeiros.saldo(celeiro).quantidade == 30, "Kit guardado pela mão: sem bondade e sem marco")
	fechar()

func gastar_so(v, n: Node3D) -> void:
	v.lenha.pilhas[n].quantidade = 0
	v.lenha.atualizar(n)

func comida_do_chao() -> void:
	var v = await nova()
	var solta: Node3D = v.lenha.criar(v.lenha.lugar_no_patio(v.patio_da_vila(), 2), 9, false, "trigo")
	andar(v, 62)
	conferir(v.lenha.pilhas[solta].quantidade == 5 and do_kit(v) == 100, "A vila come 4 por minuto, da colhida primeiro")
	andar(v, 122)
	conferir(solta not in v.lenha.pilhas and do_kit(v) == 97 and v.celeiros.fome == 0.0 and not v.celeiros.crise, "Acabou a colhida, come do kit, sem fome")
	conferir(not v.desejos.quer("comida") and v.celeiros.comida_de_volta(), "Comida no chão: a árvore não quer comida")
	# Uma reserva maior que a pilha não abriria no save: quem vinha buscar desiste.
	v.celeiros.consumindo = false
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "agricultor")
	pronta(v, "Celeiro")
	andar(v, 30, func(): return v.lenha.pilhas.values().any(func(s): return s.tipo == "trigo" and s.reservado > 0))
	var com_reserva: Node3D = v.lenha.pilhas.keys().filter(func(n): return v.lenha.pilhas[n].tipo == "trigo" and v.lenha.pilhas[n].reservado > 0)[0]
	conferir(v.lenha.pilhas[com_reserva].reservado > 0, "Um agricultor vem buscar a do kit")
	v.celeiros.comer_do_chao(v.celeiros.no_chao() - 2)
	conferir(v.lenha.pilhas.values().all(func(s): return s.reservado <= s.quantidade), "A vila comeu antes: nenhuma reserva passa da pilha")
	v.celeiros.comer_do_chao(50)
	conferir(v.celeiros.total() == 0 and soma(v, "trigo") == 0, "Come até o fim")
	andar(v, 20)
	conferir(v.rotinas.moradores.all(func(m): return m.fonte == null or is_instance_valid(m.fonte)), "Ninguém fica atrás de pilha que sumiu")
	v.celeiros.consumindo = true
	andar(v, 6)
	conferir(v.celeiros.crise and v.desejos.comida_zerou(v.desejos.lista["comida"]), "Kit comido e nada plantado: começa a crise")
	fechar()

func na_mao() -> void:
	var v = await nova()
	var kit: Array = v.lenha.pilhas.keys().filter(v.celeiros.do_kit)
	for n in kit.slice(1):
		gastar_so(v, n)
	var n: Node3D = kit[0]
	v.lenha.pilhas[n].quantidade = 3
	v.lenha.atualizar(n)
	v.segurado = n
	v.na_mao = true
	v.pose_original = n.transform
	v.origem = n.position
	conferir(v.celeiros.total() == 3, "Na mão ela ainda conta")
	andar(v, 31)
	conferir(v.lenha.pilhas[n].quantidade == 1 and v.segurado == n and not v.celeiros.crise, "E a vila come dela")
	andar(v, 31)
	conferir(v.segurado == null and not v.na_mao and v.celeiros.total() == 0 and v.celeiros.crise, "Acabou na mão: a mão fica vazia e a crise começa")
	# Com a do kit na mão não se colhe: o trigo novo viraria comida de chão.
	var campo = campo_maduro(v)
	var outra: Node3D = v.lenha.criar(v.centro_da_praca(), 10, false, "trigo", true)
	v.segurado = outra
	v.na_mao = true
	v.apertou_em = v.tempo - 1.0
	v.pos_pressao = v.cursor
	v.colheita.conferir_gesto(campo.no.position)
	conferir(not v.colheita.ativa, "Segurando a do kit, a mão não colhe")
	outra.set_meta("kit", false)
	v.colheita.conferir_gesto(campo.no.position)
	conferir(v.colheita.ativa, "Segurando a colhida, colhe")
	v.colheita.parar()
	v.segurado = null
	fechar()

func gravidez() -> void:
	var v = await nova()
	andar(v, 420, func(): return v.familias.gravidas() > 0)
	conferir(v.familias.gravidas() > 0 and v.celeiros.locais.is_empty(), "Com a comida no chão, a vila engravida sem celeiro")
	fechar()
	v = await nova()
	gastar(v, "trigo")
	andar(v, 420, func(): return v.familias.gravidas() > 0)
	conferir(v.familias.gravidas() == 0, "Sem comida nenhuma, não")
	fechar()

# --- Árvore, poço, mural, Lume e Essência -----------------------------------------------------------------

func carencia() -> void:
	var v = await nova()
	v.celeiros.consumindo = false
	var d = v.desejos
	conferir(d.em_carencia() and d.quer("moradia"), "Todo mundo na rua, e a árvore espera")
	for i in 200:
		d.conferir(5.0)
	conferir(not d.algum() and d.lista.values().all(func(x): return x.ignorado == 0.0 and not x.cuidando), "No primeiro dia nenhum pedido nem relógio de ignorado")
	var bondade: float = v.deus.alinhamento
	v.celeiros.crise = true
	gastar(v, "trigo")
	for i in 5:
		d.conferir(5.0)
	conferir(d.lista["comida"].ativo and d.lista["comida"].ignorado == 0.0 and v.deus.alinhamento == bondade, "Comida em zero aparece mesmo assim, sem cobrar")
	v.ciclo.simulado = 1200.0
	for i in 5:
		d.conferir(5.0)
	conferir(not d.em_carencia() and d.lista["moradia"].ativo and d.lista["moradia"].ignorado > 0.0 and d.lista["moradia"].ignorado <= 15.0, "Passou um dia: pede casa, e o relógio começa ali (%d s)" % d.lista["moradia"].ignorado)
	fechar()

func poco_e_mural() -> void:
	var v = await nova()
	var c = v.construcao
	for nome in ["Poço", "Mural"]:
		conferir(nome in c.catalogo.itens() and c.fichas[nome].custo == Vector2i.ZERO and c.fichas[nome].aba == "Vila" and c.fichas[nome].unico, "%s: no menu, de graça, na aba Vila" % nome)
		conferir(tr(c.fichas[nome].descricao) != c.fichas[nome].descricao, "%s tem descrição" % nome)
	var mural := por(v, "Mural")
	var poco := por(v, "Poço")
	conferir(c.ja_tem("Mural") and por(v, "Mural").is_empty(), "Um de cada por vila")
	andar(v, 240, func(): return c.obras.is_empty())
	conferir(c.obras.is_empty() and v.oficios.marco == mural.modelo and v.poco == poco.modelo, "Os construtores fazem os dois sem material nenhum")
	conferir(v.essencia.cumpridos().is_empty(), "E não pagam Essência")
	conferir(v.oficios.clicar(v.oficios.marco.position) and v.oficios.painel.aberto(), "Clicar no mural abre o painel")
	conferir(v.rotinas.agua_perto(v.poco.position + Vector3(4, 0, 0)).distance_to(v.poco.position) < 0.1, "Quem pega fogo corre pro poço")
	conferir(v.celeiros.lugar_do_problema() == v.oficios.marco.position, "O aviso de comida leva ao mural")
	for o in [mural, poco]:
		c.demolicao.demolir({predio = o.modelo, obra = o})
	conferir(v.oficios.marco == null and v.poco == null and not v.oficios.painel.aberto() and not c.ja_tem("Mural"), "Demolidos: o painel fecha e dá pra pôr outros")
	andar(v, 5)
	fechar()

# A fé nova (ideia 26) num começo sem templo, santuário nem totem.
func fe() -> void:
	var v = await nova()
	var r = v.rotinas
	v.celeiros.consumindo = false
	var inicio: float = r.fe
	conferir(r.limite_de_fe() == 120.0 and not r.tem_oracao(), "Sem templo, guarda até 120, e ninguém tem onde rezar")
	var levou := andar(v, 900, func(): return r.fe >= 40.0)
	print("  fé no começo %.0f; paga o primeiro milagre (40) em %.1f min" % [inicio, levou / 60])
	conferir(r.fe >= 40.0 and levou <= 330.0, "Parada, a vila junta o primeiro milagre")
	andar(v, 600)
	conferir(is_equal_approx(r.fe, 80.0), "E para em 80 (%.1f)" % r.fe)
	pronta(v, "Casa")
	conferir(r.fe > 80.0, "A missão entra inteira, por cima do limite de parada (%.0f)" % r.fe)
	pronta(v, "Santuário")
	conferir(r.limite_de_fe() == 220.0 and r.tem_oracao(), "O primeiro santuário abre a oração e sobe o limite pra 220")
	r.fe = 80.0
	andar(v, 420)
	conferir(r.fe > 80.0, "E rezando passa de 80 (%.0f)" % r.fe)
	fechar()

func lume() -> void:
	var v = await nova()
	conferir(tr("OBJ_CASA") in v.objetivos(), "O Lume começa pela casa")
	pronta(v, "Armazém")
	conferir(v.lume == 0, "Armazém antes da casa não pula a casa")
	var antes: float = v.deus.alinhamento
	pronta(v, "Casa")
	conferir(v.lume == 2 and tr("OBJ_CELEIRO") in v.objetivos(), "Casa pronta: o armazém já de pé vale na hora")
	var com_a_casa: float = v.deus.alinhamento
	pronta(v, "Celeiro")
	conferir(v.lume == 3 and tr("OBJ_MADEIRA") in v.objetivos() and "0/5" in v.objetivos(), "Depois do celeiro vêm as 5 árvores")
	conferir(v.deus.alinhamento == com_a_casa and com_a_casa > antes, "Armazém e celeiro não mexem no alinhamento")
	fechar()

func essencia() -> void:
	var v = await nova()
	conferir("12" in v.essencia.nome("casas"), "O marco pede 12 casas")
	for i in 5:
		pronta(v, "Casa")
	v.essencia.conferir()
	conferir(v.essencia.cumpridos() == ["predio"], "Cinco casas só pagam o primeiro prédio")
	for i in 7:
		pronta(v, "Casa")
	v.essencia.conferir()
	conferir("casas" in v.essencia.cumpridos(), "Doze pagam o marco")
	conferir(v.oficios.onde_trabalha("lenhador") == v.centro_do_estoque(), "O painel da Casa de Ofícios acha o centro sem depósito")
	fechar()

# --- Save ------------------------------------------------------------------------------------------------

func retrato(v) -> Dictionary:
	var pilhas := []
	for n in v.lenha.pilhas:
		var s = v.lenha.pilhas[n]
		pilhas.append([s.tipo, s.quantidade, s.reservado, n.position.snappedf(0.001), v.celeiros.do_kit(n), n.get_meta("patio")])
	return {pilhas = pilhas, comida = v.celeiros.total(), madeira = v.armazens.total("madeira"), pedra = v.armazens.total("pedra"),
		armazens = v.armazens.locais.keys().map(func(n): return v.armazens.dados(n).values().map(func(s): return s.quantidade)),
		celeiros = v.celeiros.locais.values().map(func(s): return s.quantidade),
		obras = v.construcao.historico.map(func(o): return [o.tipo, o.feito, o in v.construcao.obras]),
		gente = v.rotinas.moradores.map(func(m): return [m.oficio, m.carga, m.madeira, m.trigo, m.trigo_do_kit, m.casa != null]),
		marco = v.oficios.marco.position if v.oficios.marco else null, poco = v.poco.position if v.poco else null, lume = v.lume, essencia = v.deus.essencia}

# Grava, abre numa ilha nova, compara e deixa andar dois minutos.
func ida_e_volta(v, quando: String) -> void:
	var caminho := "user://comeco-volta.save"
	var d := Arquivo.capturar(v)
	Arquivo.gravar(caminho, d)
	var lido := Arquivo.ler(caminho)
	conferir(not lido.is_empty() and lido.mapa == 5 and not lido.cidades[0].has("armazem_inicial") and not lido.cidades[0].has("celeiro_inicial") and not lido.cidades[0].has("marco"), "%s: o save abre" % quando)
	if lido.is_empty():
		return
	var w = preload("res://avora.tscn").instantiate()
	w.mapa = Arquivo.mapa_de(lido)
	w.praca_salva = Arquivo.praca_de(lido)
	root.add_child(w)
	w.set_physics_process(false)
	w.som.button_pressed = true
	await physics_frame
	await physics_frame
	w.rotinas.preparar_mapa()
	conferir(Arquivo.restaurar(w, lido), "%s: restaura até o fim" % quando)
	var antes := retrato(v)
	var depois := retrato(w)
	for chave in antes:
		if antes[chave] != depois[chave]:
			conferir(false, "%s: %s mudou de %s pra %s" % [quando, chave, antes[chave], depois[chave]])
	conferir(antes == depois, "%s: tudo volta igual" % quando)
	for i in 1200:
		w._physics_process(DT)
	conferir(w.rotinas.moradores.size() >= v.rotinas.moradores.size(), "%s: a vila segue depois de abrir" % quando)
	conferir(not Arquivo.capturar(w).is_empty(), "%s: grava de novo" % quando)
	w.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))

func saves() -> void:
	var v = await nova()
	await ida_e_volta(v, "No primeiro segundo")
	por(v, "Armazém")
	por(v, "Mural")
	por(v, "Poço")
	andar(v, 90, func(): return v.rotinas.moradores.any(func(m): return m.frete.get("retirado", false)))
	await ida_e_volta(v, "Com material a caminho do primeiro armazém")
	andar(v, 420, func(): return not v.armazens.locais.is_empty())
	conferir(v.armazens.locais.size() == 1, "Primeiro armazém pronto")
	await ida_e_volta(v, "Logo depois do primeiro armazém")
	andar(v, 90)
	await ida_e_volta(v, "Com as pilhas entrando nele")
	fechar()
	v = await nova()
	dar_a_todos(v, "agricultor")
	var campo = campo_maduro(v)
	andar(v, 240, func(): return v.rotinas.moradores.any(func(m): return m.trigo > 0))
	await ida_e_volta(v, "Com trigo nas costas e sem celeiro")
	andar(v, 120)
	conferir(soma(v, "trigo") > do_kit(v), "Há trigo colhido no chão")
	await ida_e_volta(v, "Antes do primeiro celeiro")
	pronta(v, "Celeiro")
	await ida_e_volta(v, "Logo depois do primeiro celeiro")
	andar(v, 120, func(): return v.rotinas.moradores.any(func(m): return m.trigo_do_kit and m.trigo > 0))
	conferir(v.rotinas.moradores.any(func(m): return m.trigo_do_kit and m.trigo > 0), "Um agricultor leva a comida do kit")
	await ida_e_volta(v, "Com o kit nas costas")
	conferir(campo != null, "Campo de pé")
	fechar()
	# Cortando e carregando sem armazém.
	v = await nova()
	gastar(v, "madeira")
	dar_a_todos(v, "lenhador")
	andar(v, 200, func(): return v.rotinas.moradores.any(func(m): return m.estado == "entregar"))
	await ida_e_volta(v, "Com madeira a caminho do monte")
	fechar()

func save_torto() -> void:
	const Praca = preload("res://praca.gd")
	const Chao = preload("res://chao.gd")
	var v = await nova()
	var d := Arquivo.capturar(v)
	var caminho := "user://comeco-torto.save"
	var recusou := func(muda: Callable) -> bool:
		var e: Dictionary = d.duplicate(true)
		muda.call(e.cidades[0])
		Arquivo.gravar(caminho, e)
		return Arquivo.ler(caminho).is_empty()
	conferir(not recusou.call(func(_c): pass), "O save certo abre")
	conferir(recusou.call(func(c): c.pilhas[0].kit = true), "Madeira marcada como kit de comida: não abre")
	conferir(recusou.call(func(c): c.pilhas[7].kit = 1), "Marca que não é sim ou não: não abre")
	conferir(["armazem_inicial", "celeiro_inicial", "marco"].all(func(chave): return recusou.call(func(c): c[chave] = Vector3.ZERO if chave == "marco" else {comida = 0, pose = Transform3D.IDENTITY, madeira = 0, pedra = 0})), "Prédio de fábrica num save do zero: não abre")
	pronta(v, "Mural")
	var trocado := Arquivo.capturar(v)
	trocado.mapa = 4
	Arquivo.gravar(caminho, trocado)
	conferir(Arquivo.ler(caminho).is_empty(), "Mural num save de mapa antigo: não abre")
	conferir(recusou.call(func(c): c.praca.centro = Vector2(149, 0)), "Praça em (149, 0), sem terreno: não abre")
	conferir(recusou.call(func(c): c.praca.centro = Vector2(-60, 90)) == not Praca.cabe(Vector2(-60, 90), 9.0, Chao.altura_de_fabrica), "Noutro ponto, abre se a praça couber no chão")
	# A altura de fábrica é a do chão da ilha montada.
	var pior := 0.0
	for i in 200:
		var q: Vector2 = v.cidade.praca.centro + Vector2.from_angle(i * 2.4) * (12.0 + i * 0.2)
		if not v.relevo.mudados.is_empty():
			break
		pior = maxf(pior, absf(Chao.altura_de_fabrica(q.x, q.y) - v.relevo.altura_em(q.x, q.y)))
	conferir(pior < 0.35, "A altura de fábrica bate com o chão (%.2f m)" % pior)
	var cabem := 0
	for i in 40:
		cabem += int(Praca.cabe(v.cidade.praca.centro + Vector2.from_angle(i * 2.4) * sqrt(i / 40.0) * 11.0, 9.0, Chao.altura_de_fabrica))
	conferir(cabem == 40, "A praça cabe em toda a região de 40 m da rodada 4 (%d de 40)" % cabem)
	conferir(not Praca.cabe(Vector2(149, 0), 9.0, Chao.altura_de_fabrica) and not Praca.cabe(Vector2(900, 0), 9.0, Chao.altura_de_fabrica), "No mar e fora da ilha, não")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	fechar()

# Revisão da rodada: soltar trigo em cima de uma obra juntava com a pilha do lado sem olhar a marca do kit.
func sem_mistura() -> void:
	for do_kit in [true, false]:
		var v = await nova()
		v.celeiros.consumindo = false
		for n in v.lenha.pilhas.keys():
			if v.lenha.pilhas[n].tipo == "trigo":
				gastar_so(v, n)
		var o := por(v, "Casa")
		var beira: Vector2 = o.lote.get_center() + Vector2(o.lote.size.x / 2 + 1.0, 0)
		var outra: Node3D = v.lenha.criar(Vector3(beira.x, o.alvo.y, beira.y), 5, false, "trigo", not do_kit)
		var igual: Node3D = v.lenha.criar(Vector3(beira.x, o.alvo.y, beira.y + 1.0), 5, false, "trigo", do_kit)
		var n: Node3D = v.lenha.criar(o.alvo, 34, false, "trigo", do_kit)
		v.segurado = n
		v.na_mao = true
		v.suprimentos.largar_ao_lado(o, n, v.rotinas.plano(v.centro_da_praca()))
		conferir(v.lenha.pilhas[outra].quantidade == 5 and v.lenha.pilhas[igual].quantidade > 5 and soma(v, "trigo") == 44 and soma(v, "trigo", v.celeiros.do_kit) == (39 if do_kit else 5), "Trigo %s solto na obra só junta com o igual" % ("do kit" if do_kit else "colhido"))
		v.segurado = null
		v.na_mao = false
		fechar()

func demolidos() -> void:
	# O último celeiro devolve a comida ao chão, já como colhida; com outro de pé, vale a regra de sempre.
	var v = await nova()
	v.celeiros.consumindo = false
	var celeiro := pronta(v, "Celeiro")
	v.celeiros.saldo(celeiro).quantidade = 65
	var alvo := {predio = celeiro, obra = v.construcao.demolicao.obra_de(celeiro)}
	conferir(Array(v.construcao.demolicao.resumo(alvo)).any(func(l): return "65" in l and "chão" in l), "O martelo diz que a comida fica no chão")
	v.construcao.demolicao.demolir(alvo)
	conferir(v.celeiros.locais.is_empty() and v.celeiros.total() == 165 and do_kit(v) == 100, "Último celeiro demolido: os 65 viram pilha colhida")
	await ida_e_volta(v, "Sem o celeiro de novo")
	fechar()
	# Pilhas que sobraram de um armazém longe não tomam a vaga do monte da vila.
	v = await nova()
	gastar(v, "madeira")
	gastar(v, "pedra")
	var longe: Vector3 = v.patio_da_vila() + Vector3(30, 0, 0)
	for i in 2:
		for tipo in ["madeira", "pedra"]:
			v.lenha.criar(longe + Vector3(0, 0, i * 3 + (8 if tipo == "pedra" else 0)), 1, true, tipo)
	conferir(v.lenha.cabe_no_patio(null, "madeira") == 32 and v.lenha.cabe_no_patio(null, "pedra") == 32, "Pilha de pátio longe não trava o corte nem a pedra")
	fechar()

# --- A primeira noite --------------------------------------------------------------------------------------

# Só mede e imprime: JEITO = hoje (mapa 4), rapido (o jogador da equilibrio_test), calmo (uma obra por vez, sem
# designar ninguém) ou parado (não mexe em nada). SEMENTE muda a partida.
func noite() -> void:
	var jeito := OS.get_environment("JEITO") if OS.get_environment("JEITO") != "" else "rapido"
	seed(int(OS.get_environment("SEMENTE")) if OS.get_environment("SEMENTE") != "" else 17)
	var v = await nova(4 if jeito == "hoje" else 5)
	var equilibrio = load("res://tests/equilibrio_test.gd")
	var primeira := {}
	var instantes := {900.0: "anoitece", 1200.0: "amanhece", 1440.0: "manhã seguinte", 2100.0: "2ª noite", 2400.0: "2º amanhecer"}
	var andou: float = v.ciclo.hora
	for i in 24000:
		if i % 10 == 0:
			if jeito in ["hoje", "rapido"]:
				equilibrio.jogador(v, v.rotinas.moradores.size())
			elif jeito == "calmo" and v.construcao.obras.is_empty():
				for tipo in ["Casa", "Armazém", "Campo", "Celeiro", "Casa", "Casa", "Casa", "Casa", "Casa", "Casa", "Campo", "Casa"].slice(v.construcao.historico.size()).slice(0, 1):
					equilibrio.construir(v, tipo)
		v._physics_process(DT)
		andou += DT
		for o in v.construcao.prontos.values():
			if o not in primeira:
				primeira[o] = snappedf((andou - 130.0) / 60, 0.1)
		for quando in instantes.keys():
			if andou >= quando:
				var r = v.rotinas
				var sono: Array = r.moradores.map(func(m): return v.sono.cansaco(m))
				var ritmo: float = r.moradores.reduce(func(t, m): return t + r.folego(m), 0.0) / r.moradores.size()
				print("%s/%s %.1f min: %d moradores, %d sem casa, %d cansados, %d exaustos, ritmo %d%%, comida %d, madeira %d, casas %d, alinhamento %.1f, desejos %s" % [jeito, instantes[quando], (andou - 130.0) / 60, r.moradores.size(),
					r.moradores.filter(func(m): return m.casa == null).size(), sono.filter(func(s): return s >= 1200).size(), sono.filter(func(s): return s >= 1650).size(), roundi(ritmo * 100), v.celeiros.total(), v.armazens.total("madeira"),
					v.construcao.prontos.values().count("Casa"), v.deus.alinhamento, v.desejos.lista.keys().filter(func(d): return v.desejos.lista[d].ativo)])
				instantes.erase(quando)
		if instantes.is_empty():
			break
	print("%s: primeiro de cada, em min: %s" % [jeito, primeira])
	fechar()
