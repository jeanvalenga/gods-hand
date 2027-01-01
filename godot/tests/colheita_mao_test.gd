extends SceneTree

# Colheita com a mão (25 dez): o gesto (clique curto copia, arrasto copia, segurar colhe), os 15 s por campo, a safra
# dividida com os agricultores, o celeiro (inteiro, em parte, cheio), o alinhamento só na crise, o chão, a água, o
# prédio e a obra, o save com trigo na mão e partidas sorteadas somando todo o trigo da ilha a cada passo.
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Campos = preload("res://campos.gd")
const DT := 0.1
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://alcance.gd").livre = true # Aqui se constrói e se pega em qualquer canto da ilha.
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func testar() -> void:
	var casos := {contas = testar_contas, gesto = testar_gesto, junto = testar_junto, celeiro = testar_celeiro, crise = testar_crise,
		chao = testar_chao, tempo = testar_tempo, martelo = testar_martelo, save = testar_save, sorteio = testar_sorteio}
	var pedidos := OS.get_cmdline_user_args()
	for nome in casos:
		if pedidos.is_empty() or nome in pedidos:
			await casos[nome].call()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

var base := 1
func ilha(agricultores := 0):
	if OS.has_environment("BASE"):
		base = int(OS.get_environment("BASE"))
	seed(base)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.celeiros.consumindo = false
	# Aqui a conta é do trigo: sem frutas (mata_test).
	v.mata.frutas.clear()
	# O Tutu arremessa gente, e isso mexe no alinhamento.
	v.tutu.espera = 9999.0
	# E ceifaria o campo do teste (ajuda_tutu_test cuida disso).
	v.tutu.ajuda.sem_ceifar = INF
	Pronta.estoque(v).madeira = 100
	Pronta.estoque(v).pedra = 50
	for i in range(v.rotinas.moradores.size(), 10):
		var casa = v.rotinas.casa_com_vaga()
		if casa:
			var m = v.rotinas.nascer(casa)
			v.acomodar(m.corpo, m.corpo.position)
	for i in v.rotinas.moradores.size():
		v.oficios.dar(v.rotinas.moradores[i], "agricultor" if i < agricultores else "")
	return v

func fechar(v) -> void:
	v.queue_free()
	await process_frame

func obra(v, tipo: String, de := 14, ate := 110, pronta := true) -> Node3D:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(de, ate, 3):
		for i in 24:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.valido:
				c.confirmar()
				c.cancelar()
				var o: Dictionary = c.obras.back()
				if pronta:
					o.entregue = o.custo.duplicate()
					c.trabalhar(o, o.total)
					v.campos.atualizar(0.0)
				return o.modelo
	c.cancelar()
	return null

func campo(v, estagio := Campos.DOURADO, de := 14) -> RefCounted:
	var c = v.campos.de(obra(v, "Campo", de))
	v.campos.mudar(c, estagio)
	return c

# Todo o trigo da ilha: em pé, na mão e em pilhas, em feixes, nas costas e nos celeiros.
func trigo(v) -> int:
	var soma: int = v.celeiros.total() + em_pilhas(v)
	for c in v.campos.lista:
		soma += c.feixes
		if c.estagio == Campos.DOURADO:
			soma += Campos.comida_da_safra(c.area()) - c.ceifado
	for m in v.rotinas.moradores:
		soma += m.trigo
	return soma

func em_pilhas(v) -> int:
	return v.lenha.pilhas.values().reduce(func(a, s): return a + (s.quantidade if s.tipo == "trigo" else 0), 0)

func no_chao(v) -> Array:
	return v.lenha.pilhas.keys().filter(func(n): return v.lenha.pilhas[n].tipo == "trigo" and n != v.segurado)

func passos(v, segundos: float, dt := DT) -> void:
	for i in roundi(segundos / dt):
		v._physics_process(dt)

# Câmera em cima do ponto, e o mouse nele.
func olhar(v, p: Vector3, longe := 40.0) -> Vector2:
	v.destino_da_camera = null
	v.alvo = p
	v.distancia = longe
	v.inclinacao = 1.35
	v.atualizar_camera()
	return v.camera.unproject_position(p)

func botao(v, onde: Vector2, apertado: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = apertado
	e.position = onde
	v.eventos.append(e)
	v._physics_process(0.0166)

func mexer(v, onde: Vector2, apertado := true) -> void:
	var e := InputEventMouseMotion.new()
	e.position = onde
	e.relative = onde - v.cursor
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if apertado else 0
	v.eventos.append(e)
	v._physics_process(0.0166)

func meio(c) -> Vector3:
	return Vector3(c.centro.x, c.no.position.y, c.centro.y)

# Ninguém em cima do campo, senão o clique pega a pessoa.
func afastar(v) -> void:
	for m in v.rotinas.moradores:
		m.esperar()
		m.corpo.position = v.solo_em(v.oficios.marco.position + Vector3(3, 0, 0))
		m.disponivel_em = INF

# Quem passeia por ali seria pego no lugar do trigo.
func livrar(v, p: Vector3) -> void:
	for m in v.rotinas.moradores:
		if m.corpo.position.distance_to(p) < 6.0:
			m.esperar()
			m.corpo.position = v.solo_em(v.oficios.marco.position + Vector3(3, 0, 0))
	if v.tutu.corpo.position.distance_to(p) < 8.0:
		v.tutu.corpo.position = v.solo_em(v.oficios.marco.position - Vector3(3, 0, 0))

func colher_tudo(v, c, segundos := 16.0) -> void:
	livrar(v, meio(c))
	var tela := olhar(v, meio(c))
	botao(v, tela, true)
	passos(v, segundos)
	botao(v, tela, false)

func largar_em(v, p: Vector3) -> void:
	var tela := olhar(v, p)
	mexer(v, tela, false)
	passos(v, 0.3)
	botao(v, tela, true)
	botao(v, tela, false)
	passos(v, 1.5)

func testar_contas() -> void:
	var v = await ilha()
	var c = campo(v)
	conferir(Campos.comida_da_safra(c.area()) == Campos.SAFRA_NA_MAO, "Na mão cabe uma safra do campo construído (%d)" % Campos.SAFRA_NA_MAO)
	var tempo := 0.0
	var soma := 0
	while c.estagio == Campos.DOURADO and tempo < 60.0:
		soma += v.campos.ceifar_com_a_mao(c, 1.0 / 60.0, 35 - soma)
		tempo += 1.0 / 60.0
	conferir(soma == 35 and absf(tempo - 15.0) < 0.1 and c.feixes == 0, "Um campo inteiro em 15 s, tudo na mão (%.2f s)" % tempo)
	conferir(c.estagio == Campos.PREPARO and c.trabalho == 0.0, "Ceifado, espera os agricultores prepararem a terra")
	v.campos.mudar(c, Campos.DOURADO)
	conferir(v.campos.ceifar_com_a_mao(c, 60.0, 7) == 7 and c.ceifado == 7 and c.estagio == Campos.DOURADO, "Mão quase cheia para na unidade certa")
	conferir(v.campos.ceifar_com_a_mao(c, 1.0, 0) == 0 and v.campos.ceifar_com_a_mao(c, 0.0, 9) == 0, "Mão cheia ou jogo parado: não colhe")
	for estagio in [Campos.BROTO, Campos.VERDE, Campos.PREPARO]:
		v.campos.mudar(c, estagio)
		conferir(v.campos.ceifar_com_a_mao(c, 5.0, 35) == 0 and c.trabalho == 0.0, "Fora do dourado a mão não colhe (%d)" % estagio)
	await fechar(v)

func testar_gesto() -> void:
	var v = await ilha()
	afastar(v)
	var c = campo(v)
	var k = v.construcao
	var antes := trigo(v)
	var tela := olhar(v, meio(c))
	# Clique curto copia e deixa o molde na mão.
	botao(v, tela, true)
	conferir(v.toque.ativo and v.toque.colhe and not v.colheita.ativa, "Apertou no dourado: ainda pode ser cópia ou colheita")
	passos(v, 0.1, 0.0166)
	botao(v, tela, false)
	passos(v, 0.6)
	conferir(k.tipo == "Campo" and k.molde.visible and v.segurado == null and c.trabalho == 0.0, "Clique curto copia o campo")
	v.cancelar()
	# Arrastar puxa o mapa, como em qualquer lugar (28 dez).
	var antes_do_mapa: Vector3 = v.alvo
	botao(v, tela, true)
	mexer(v, tela + Vector2(12, 0))
	mexer(v, tela + Vector2(60, 0))
	passos(v, 1.0)
	conferir(k.tipo == "" and v.ancora != null and v.alvo.distance_to(antes_do_mapa) > 0.5 and not v.colheita.ativa and c.trabalho == 0.0, "Arrastar puxa o mapa: não copia nem colhe")
	botao(v, tela + Vector2(60, 0), false)
	conferir(k.tipo == "" and v.ancora == null, "Soltou o arrasto: nada na mão")
	tela = olhar(v, meio(c))
	# Tremida pequena não vira arrasto. Segurar colhe.
	botao(v, tela, true)
	mexer(v, tela + Vector2(5, 0))
	passos(v, 0.4, 0.0166)
	conferir(v.colheita.ativa and k.tipo == "", "Segurar 0,3 s com a mão quase parada começa a colher")
	passos(v, 4.0)
	var no_meio: int = v.colheita.na_mao()
	conferir(no_meio >= 8 and no_meio <= 11 and v.segurado != null and v.na_mao, "Em 4 s, uns 10 na mão (%d)" % no_meio)
	conferir(tr("TRIGO_NA_MAO") % [no_meio, 35] in k.aviso.text, "O texto diz quanto tem na mão (%s)" % k.aviso.text)
	# Passear rápido pelo campo colhendo não conta como chacoalhar.
	for i in 12:
		mexer(v, tela + Vector2(160 * (1 if i % 2 else -1), 0))
	conferir(v.colheita.ativa and v.segurado != null, "Varrer o campo colhendo não solta o trigo")
	mexer(v, tela)
	botao(v, tela, false)
	no_meio = v.colheita.na_mao()
	passos(v, 3.0)
	conferir(v.colheita.na_mao() == no_meio and v.na_mao and c.estagio == Campos.DOURADO and c.ceifado == no_meio, "Soltou o botão: o colhido fica na mão e o resto fica no campo (%d)" % no_meio)
	conferir(trigo(v) == antes, "Nada se perdeu")
	# Continua no mesmo campo até acabar.
	botao(v, tela, true)
	passos(v, 20.0)
	conferir(v.colheita.na_mao() == 35 and c.estagio == Campos.PREPARO, "Segurar de novo termina o campo (%d)" % v.colheita.na_mao())
	botao(v, tela, false)
	conferir(v.colheita.na_mao() == 35, "Soltar o botão no fim não larga o trigo")
	# Mão cheia num campo maduro: segurar não colhe nem larga; o clique curto larga.
	v.campos.mudar(c, Campos.DOURADO)
	botao(v, tela, true)
	passos(v, 2.0)
	botao(v, tela, false)
	conferir(v.colheita.na_mao() == 35 and c.trabalho == 0.0, "Mão cheia: segurar não mexe no campo nem larga")
	botao(v, tela, true)
	botao(v, tela, false)
	passos(v, 1.5)
	conferir(v.segurado == null and no_chao(v).size() == 1 and em_pilhas(v) == 35, "Clique curto larga uma pilha no chão")
	# Pegar a pilha de novo e soltar com Esc.
	botao(v, tela, true)
	botao(v, tela, false)
	conferir(v.colheita.na_mao() == 35, "A pilha volta pra mão com um clique")
	v.cancelar()
	passos(v, 1.5)
	conferir(v.segurado == null and em_pilhas(v) == 35, "Esc larga a pilha no chão, sem perder")
	# Perder o foco no meio: para de colher e fica com o que tem.
	v.lenha.pilhas[no_chao(v)[0]].quantidade = 0
	v.lenha.atualizar(no_chao(v)[0])
	botao(v, tela, true)
	passos(v, 3.0)
	v.foco(false)
	var tinha: int = v.colheita.na_mao()
	passos(v, 2.0)
	conferir(tinha > 0 and v.colheita.na_mao() == tinha and not v.colheita.ativa, "Trocar de janela para a colheita e mantém o trigo na mão")
	v.foco(true)
	v.cancelar()
	passos(v, 1.5)
	# Campo que não está maduro segue como antes: 0,3 s parado mostra o molde, clique curto não faz nada.
	for estagio in [Campos.VERDE, Campos.PREPARO]:
		var outro = campo(v, estagio, 40)
		tela = olhar(v, meio(outro))
		botao(v, tela, true)
		botao(v, tela, false)
		conferir(k.tipo == "", "Clique curto no campo %d: nada, como antes" % estagio)
		botao(v, tela, true)
		passos(v, 1.0)
		conferir(k.tipo == "Campo" and k.molde.visible and not v.colheita.ativa, "Segurar no campo %d copia, como antes" % estagio)
		botao(v, tela, false)
		v.cancelar()
	await fechar(v)

func testar_junto() -> void:
	var v = await ilha(6)
	var c = campo(v)
	var antes := trigo(v)
	for i in 3000:
		v._physics_process(DT)
		if c.ceifado > 4 and v.campos.trabalhadores(c) > 0:
			break
	conferir(c.ceifado > 4 and c.estagio == Campos.DOURADO, "Agricultores já ceifando")
	var tela := olhar(v, meio(c))
	v.colheita.comecar()
	v.cursor = tela
	var erros := 0
	for i in 400:
		v._physics_process(DT)
		erros += int(trigo(v) != antes)
		if c.estagio != Campos.DOURADO:
			break
	conferir(erros == 0 and c.estagio == Campos.PREPARO, "Mão e agricultores no mesmo campo: a soma é sempre a mesma")
	conferir(v.colheita.na_mao() > 15 and v.colheita.na_mao() < 35, "Cada um ficou com uma parte (mão %d)" % v.colheita.na_mao())
	v.colheita.parar()
	passos(v, 200.0)
	conferir(c.estagio in [Campos.PREPARO, Campos.BROTO] and (c.trabalho > 0.0 or c.estagio == Campos.BROTO), "Os agricultores cuidam do replantio sozinhos")
	await fechar(v)

func testar_celeiro() -> void:
	var v = await ilha()
	afastar(v)
	var c = campo(v)
	var antes := trigo(v)
	colher_tudo(v, c)
	var celeiro: Node3D = Pronta.celeiro(v)
	var s = v.celeiros.saldo(celeiro)
	s.quantidade = 480
	antes += 420
	var tela := olhar(v, celeiro.position)
	mexer(v, tela, false)
	passos(v, 0.5)
	conferir(tr("TRIGO_GUARDAR") in v.construcao.aviso.text, "Em cima do celeiro, o texto diz pra soltar (%s)" % v.construcao.aviso.text)
	largar_em(v, celeiro.position)
	conferir(s.quantidade == 500 and v.colheita.na_mao() == 15 and v.na_mao, "Guarda 20 e o que não coube fica na mão (%d)" % v.colheita.na_mao())
	conferir(is_equal_approx(v.segurado.get_meta("peso_lenha"), 0.5 * 15 / 35) and v.segurado.mesh == v.lenha.modelo_trigo(5), "O feixe na mão diminuiu junto")
	conferir(tr("TRIGO_CELEIRO_CHEIO") in v.construcao.aviso.text, "E o texto avisa que encheu")
	largar_em(v, celeiro.position)
	conferir(v.colheita.na_mao() == 15 and trigo(v) == antes, "Celeiro cheio: continua tudo na mão")
	s.quantidade = 5
	antes -= 495
	largar_em(v, celeiro.position)
	conferir(s.quantidade == 20 and v.segurado == null and no_chao(v).is_empty() and trigo(v) == antes, "Com vaga, guarda o resto e a mão fica livre")
	conferir(v.deus.repetidos.get("colheita", 0.0) == 0.0, "Sem crise, o alinhamento não muda")
	# Mirando o telhado com a câmera baixa: o ponto do chão fica lá atrás, mas quem está na mira é o celeiro.
	v.campos.mudar(c, Campos.DOURADO)
	colher_tudo(v, c)
	olhar(v, celeiro.position, 18.0)
	v.inclinacao = 0.35
	v.atualizar_camera()
	tela = v.camera.unproject_position(celeiro.position + Vector3.UP * 1.6)
	mexer(v, tela, false)
	passos(v, 0.3)
	botao(v, tela, true)
	botao(v, tela, false)
	conferir(s.quantidade == 55 and v.segurado == null, "Clicar no telhado também guarda (%d)" % s.quantidade)
	# Clique demorado no telhado com um campo maduro atrás: guarda, não começa a colher (revisão separada).
	v.campos.mudar(c, Campos.DOURADO)
	colher_tudo(v, c)
	v.campos.mudar(c, Campos.DOURADO)
	s.quantidade = 20
	var rumo: Vector3 = meio(c) - celeiro.position
	olhar(v, celeiro.position, 18.0)
	v.giro = atan2(-rumo.x, -rumo.z)
	var guardou := 0
	var atras := 0
	var olhadas := 0
	for inclinacao in [0.2, 0.3, 0.4, 0.5, 0.6, 0.7]:
		v.inclinacao = inclinacao
		v.atualizar_camera()
		tela = v.camera.unproject_position(celeiro.position + Vector3.UP * 2.0)
		mexer(v, tela, false)
		# Rente demais, atrás do telhado só tem céu.
		if v.chao_do_quadro == null:
			continue
		olhadas += 1
		atras += int(v.colheita.maduro(v.chao_do_quadro) != null)
		s.quantidade = 500
		botao(v, tela, true)
		passos(v, 0.4, 0.0166)
		s.quantidade = 20
		botao(v, tela, false)
		guardou += int(s.quantidade == 55 and v.segurado == null)
		if v.segurado == null:
			v.colheita.pegar(v.solo_em(meio(c)), 35)
	conferir(atras > 0 and olhadas >= 5 and guardou == olhadas, "Clique demorado no telhado guarda, com campo atrás ou não (%d de %d, %d com campo atrás)" % [guardou, olhadas, atras])
	# Arremessado, cai dentro do alcance do celeiro e entra; o que não cabe fica ao lado, fora do lote.
	v.campos.mudar(c, Campos.DOURADO)
	colher_tudo(v, c)
	s.quantidade = 490
	v.segurado.position = celeiro.position + Vector3(0, 5, 0)
	v.iniciar_queda(Vector3(0.1, 0, 0))
	passos(v, 3.0)
	var pilha: Node3D = no_chao(v)[0] if not no_chao(v).is_empty() else null
	conferir(s.quantidade == 500 and em_pilhas(v) == 25 and pilha != null and v.predio_embaixo(v.rotinas.plano(pilha.position)) == null, "Jogado no celeiro: guarda 10 e os 25 ficam ao lado dele")
	await fechar(v)

func testar_crise() -> void:
	var v = await ilha()
	afastar(v)
	var c = campo(v)
	var s = v.celeiros.saldo(Pronta.celeiro(v))
	# Fora da crise, nada.
	colher_tudo(v, c)
	largar_em(v, Pronta.celeiro(v).position)
	conferir(s.quantidade == 95 and v.deus.alinhamento == 0, "Fora da crise: guardou 35 e o alinhamento não mudou")
	# Crise: uma safra completa vale +0,2.
	v.campos.mudar(c, Campos.DOURADO)
	colher_tudo(v, c)
	s.quantidade = 0
	v.celeiros.crise = true
	conferir(v.deus.alinhamento == 0, "Colher não conta, só entregar")
	largar_em(v, Pronta.celeiro(v).position)
	conferir(v.deus.alinhamento == 20 and v.deus.texto_alinhamento() == "+0,2%", "Safra completa na crise: +0,2 (%s)" % v.deus.texto_alinhamento())
	# Em partes: proporcional, e entregar de um em um não rende mais.
	v.deus.alinhamento = 0
	v.deus.repetidos.clear()
	v.campos.mudar(c, Campos.DOURADO)
	colher_tudo(v, c, 8.0)
	var levou: int = v.colheita.na_mao()
	largar_em(v, Pronta.celeiro(v).position)
	conferir(levou > 10 and levou < 25 and absi(v.deus.alinhamento - roundi(20.0 * levou / 35)) <= 1, "Meia safra vale metade (%d de trigo, %d)" % [levou, v.deus.alinhamento])
	v.deus.alinhamento = 0
	v.deus.repetidos.clear()
	v.deus.fracoes.clear()
	for i in 35:
		v.deus.agir_em_parte("colheita", 1.0 / 35)
	conferir(v.deus.alinhamento >= 17 and v.deus.alinhamento <= 20, "35 entregas de 1 não passam de uma safra (%d)" % v.deus.alinhamento)
	# A mesma pilha, largada e pega de novo, não rende nada; só o que entra no celeiro.
	v.deus.alinhamento = 0
	v.deus.repetidos.clear()
	v.deus.fracoes.clear()
	v.campos.mudar(c, Campos.DOURADO)
	colher_tudo(v, c)
	var chao: Vector3 = v.solo_em(meio(c))
	for i in 3:
		largar_em(v, chao)
		livrar(v, no_chao(v)[0].position)
		var tela := olhar(v, no_chao(v)[0].position)
		botao(v, tela, true)
		botao(v, tela, false)
	conferir(v.colheita.na_mao() == 35 and v.deus.alinhamento == 0, "Largar e pegar a pilha não rende alinhamento")
	s.quantidade = 490
	largar_em(v, Pronta.celeiro(v).position)
	var parte: int = v.deus.alinhamento
	largar_em(v, Pronta.celeiro(v).position)
	conferir(v.colheita.na_mao() == 25 and parte in [5, 6] and v.deus.alinhamento == parte, "Só o que coube conta, uma vez (%d)" % parte)
	# Entregue pelo agricultor não conta.
	largar_em(v, chao)
	s.quantidade = 0
	for m in v.rotinas.moradores.slice(0, 3):
		m.disponivel_em = 0.0
		v.oficios.dar(m, "agricultor")
	v.campos.mudar(c, Campos.BROTO)
	v.ciclo.hora = v.ciclo.INICIO
	passos(v, 150.0)
	conferir(s.quantidade == 25 and v.deus.alinhamento == parte, "Pilha levada pelos agricultores: vai pro celeiro sem mexer no alinhamento (%d)" % s.quantidade)
	await fechar(v)

func testar_chao() -> void:
	var v = await ilha(4)
	var c = campo(v)
	for m in v.rotinas.moradores:
		m.disponivel_em = INF
	var antes := trigo(v)
	v.colheita.pegar(v.solo_em(meio(c)), 35)
	antes += 35
	# Na água some, como a madeira.
	var pilha: Node3D = v.segurado
	v.largar_deitada()
	passos(v, 1.5)
	conferir(em_pilhas(v) == 35 and trigo(v) == antes and pilha.position.distance_to(meio(c)) < 3.0, "Solta no campo: pilha no lugar")
	# Agricultores buscam, em três viagens de até 12, antes de voltar pro campo.
	for m in v.rotinas.moradores:
		m.disponivel_em = 0.0
	var erros := 0
	var juntos := 0
	for i in 1500:
		v._physics_process(DT)
		erros += int(trigo(v) != antes)
		juntos = maxi(juntos, v.rotinas.moradores.filter(func(m): return m.fonte == pilha).size())
		if em_pilhas(v) == 0:
			break
	conferir(em_pilhas(v) == 0 and erros == 0 and juntos >= 2, "Os agricultores dividem a pilha, uma carga cada, sem perder nada (%d pilha, %d erros, %d juntos)" % [em_pilhas(v), erros, juntos])
	passos(v, 120.0)
	conferir(v.celeiros.total() >= 60 + 35, "E ela chega no celeiro (%d)" % v.celeiros.total())
	# Pegar a pilha da mão de quem vinha buscar solta a reserva.
	for m in v.rotinas.moradores:
		m.esperar()
		m.disponivel_em = INF
		m.trigo = 0
	pilha = v.lenha.criar(v.solo_em(meio(c)), 20, false, "trigo")
	var m0 = v.rotinas.moradores[0]
	v.lenha.atribuir(m0, pilha, 12)
	m0.estado = "buscar"
	v.lenha.cancelar(pilha)
	conferir(v.lenha.pilhas[pilha].reservado == 0 and m0.fonte == null, "A mão pega a pilha e a reserva cai")
	# Em cima de casa: fica ao lado. Junta com outra pilha de trigo encostada, até 35.
	var casa: Node3D = v.get_node("Casa3")
	v.lenha.soltar(pilha, v.solo_em(casa.position))
	conferir(v.predio_embaixo(v.rotinas.plano(pilha.position)) == null, "Solta em cima da casa: vai pro chão do lado")
	var outra: MeshInstance3D = v.lenha.criar(v.solo_em(casa.position), 25, false, "trigo")
	v.lenha.soltar(outra, v.solo_em(casa.position))
	conferir(v.lenha.pilhas[pilha].quantidade == 35 and v.lenha.pilhas[outra].quantidade == 10, "Junta na pilha encostada até uma safra e o resto fica em outra")
	# Em cima do armazém: não vira madeira nem entra nele.
	var estoque: Dictionary = Pronta.estoque(v).duplicate()
	v.lenha.soltar(outra, v.solo_em(Pronta.armazem(v).position))
	conferir(Pronta.estoque(v) == estoque and v.lenha.pilhas.has(outra) and v.lenha.pilhas[outra].quantidade == 10, "Solta no armazém: continua trigo, no chão")
	# Em cima de uma obra: vai inteira pro lado.
	var n: Node3D = obra(v, "Casa", 20, 110, false)
	var o: Dictionary = v.construcao.obras.back()
	v.colheita.pegar(v.solo_em(n.position), 18)
	var na_mao: Node3D = v.segurado
	largar_em(v, n.position)
	conferir(v.segurado == null and not o.lote.has_point(v.rotinas.plano(na_mao.position)) and v.lenha.pilhas[na_mao].quantidade == 18 and o.entregue == {madeira = 0, pedra = 0}, "Solta numa obra: fica ao lado, inteira")
	# Arremessada: voa e pousa em terra sem perder.
	var soma := em_pilhas(v)
	v.colheita.pegar(v.solo_em(meio(c)), 30)
	v.iniciar_queda(Vector3(14, 9, 0))
	passos(v, 5.0)
	conferir(em_pilhas(v) == soma + 30, "Arremessada, pousa inteira")
	v.colheita.pegar(v.solo_em(meio(c)), 5)
	v.segurado.position = Vector3(400, 5, 400)
	v.iniciar_queda(Vector3.ZERO)
	passos(v, 3.0)
	conferir(em_pilhas(v) == soma + 30, "Na água some, como a madeira e a pedra")
	await fechar(v)

func testar_tempo() -> void:
	var v = await ilha()
	afastar(v)
	var c = campo(v)
	var tela := olhar(v, meio(c))
	botao(v, tela, true)
	passos(v, 3.0)
	var antes: int = v.colheita.na_mao()
	# Pausa: passos de tempo zero.
	for i in 60:
		v._physics_process(0.0)
	conferir(v.colheita.na_mao() == antes and v.colheita.ativa, "Em pausa não colhe, e continua quando o jogo volta")
	# De noite também.
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 10.0
	passos(v, 20.0)
	conferir(v.ciclo.noite() and v.colheita.na_mao() == 35, "De noite a mão também colhe")
	botao(v, tela, false)
	# O campo cresce e muda de estágio com a mão em cima: só passa a colher quando fica dourado.
	v.cancelar()
	passos(v, 1.5)
	v.lenha.pilhas[no_chao(v)[0]].quantidade = 0
	v.lenha.atualizar(no_chao(v)[0])
	v.campos.mudar(c, Campos.VERDE)
	c.tempo = 179.0
	v.colheita.comecar()
	v.cursor = tela
	passos(v, 0.5)
	conferir(v.colheita.na_mao() == 0 and c.estagio == Campos.VERDE, "Verde: nada")
	passos(v, 4.0)
	conferir(v.colheita.na_mao() > 4 and c.estagio == Campos.DOURADO, "Ficou dourado embaixo da mão: colhe")
	await fechar(v)

func testar_martelo() -> void:
	var v = await ilha()
	afastar(v)
	var c = campo(v)
	var tela := olhar(v, meio(c))
	botao(v, tela, true)
	passos(v, 5.0)
	var levou: int = v.colheita.na_mao()
	c.feixes = 6
	v.construcao.demolicao.demolir(v.construcao.demolicao.alvo_em(c.no.position))
	passos(v, 3.0)
	conferir(levou > 8 and v.colheita.na_mao() == levou and v.celeiros.total() == 66 and v.campos.lista.is_empty(), "Campo demolido no meio: o que está na mão fica, os feixes vão pro celeiro")
	botao(v, tela, false)
	largar_em(v, Pronta.celeiro(v).position)
	conferir(v.celeiros.total() == 66 + levou, "E dá pra guardar normalmente")
	await fechar(v)

func gravar_e_ler(v) -> Dictionary:
	var caminho := "user://teste-colheita-%d.save" % Time.get_ticks_usec()
	Arquivo.gravar(caminho, Arquivo.capturar(v))
	var lido := Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	return lido

func reabrir(v):
	var lido := gravar_e_ler(v)
	if lido.is_empty():
		return null
	var w = await ilha()
	Pronta.restaurar(w, lido)
	w.celeiros.consumindo = false
	w.campos.atualizar(0.0)
	return w

func testar_save() -> void:
	var v = await ilha(4)
	afastar(v)
	var c = campo(v)
	var tela := olhar(v, meio(c))
	botao(v, tela, true)
	passos(v, 6.0)
	var soma := trigo(v)
	var levou: int = v.colheita.na_mao()
	var w = await reabrir(v)
	conferir(w != null and trigo(w) == soma and em_pilhas(w) == levou and w.segurado == null, "Fechar com trigo na mão: ele volta numa pilha no campo (%d)" % levou)
	conferir(w.campos.lista[0].contem(w.rotinas.plano(no_chao(w)[0].position)) and w.campos.lista[0].ceifado == c.ceifado, "No lugar de onde saiu, com o corte no mesmo ponto")
	await fechar(w)
	# Com gente indo buscar, voltando com ele nas costas e a pilha no ar.
	botao(v, tela, false)
	largar_em(v, v.solo_em(meio(c)))
	for m in v.rotinas.moradores:
		m.disponivel_em = 0.0
	var pilha: Node3D = no_chao(v)[0]
	for i in 400:
		v._physics_process(DT)
		if v.rotinas.moradores.any(func(m): return m.fonte == pilha and m.estado == "buscar"):
			break
	soma = trigo(v)
	var indo: int = v.rotinas.moradores.filter(func(m): return m.fonte == pilha).size()
	w = await reabrir(v)
	conferir(w != null and indo > 0 and trigo(w) == soma and w.rotinas.moradores.filter(func(m): return m.fonte != null and m.saldo.tipo == "trigo").size() == indo, "Salvo com %d indo buscar: continuam indo" % indo)
	for i in 3000:
		w._physics_process(DT)
		if em_pilhas(w) == 0 and w.rotinas.moradores.all(func(m): return m.trigo == 0):
			break
	conferir(em_pilhas(w) == 0 and trigo(w) == soma, "E terminam a entrega sem perder nem duplicar")
	await fechar(w)
	# Saves ruins são recusados; sem trigo, o save é igual ao de antes.
	var lido := gravar_e_ler(v)
	for mal in [0, 36, 2.5]:
		var ruim := lido.duplicate(true)
		for item in ruim.cidades[0].pilhas:
			item.quantidade = mal
		conferir(not valido(ruim), "Pilha de trigo com %s é recusada" % mal)
	var tipo_ruim := lido.duplicate(true)
	tipo_ruim.cidades[0].pilhas[0].tipo = "ouro"
	conferir(not valido(tipo_ruim), "Pilha de material que não existe é recusada")
	await fechar(v)

func valido(d: Dictionary) -> bool:
	var caminho := "user://teste-colheita-v-%d.save" % Time.get_ticks_usec()
	Arquivo.gravar(caminho, d)
	var lido := Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	return not lido.is_empty()

# Partidas sorteadas: colher, soltar em todo lugar, arremessar, demolir, chover, anoitecer, salvar e abrir, com
# agricultores trabalhando. A cada passo, todo o trigo da ilha é somado.
func testar_sorteio() -> void:
	var sementes := range(1, 7)
	if OS.has_environment("SEMENTE"):
		sementes = [int(OS.get_environment("SEMENTE"))]
	for semente in sementes:
		var v = await ilha(5)
		seed(semente)
		for i in 3:
			campo(v, [Campos.DOURADO, Campos.VERDE, Campos.PREPARO][i], 14 + 20 * i)
		v.ciclo.hora = v.ciclo.INICIO
		var erros := []
		var feito := {}
		var esperado := trigo(v)
		var estagios := {}
		for c in v.campos.lista:
			estagios[c] = c.estagio
		for i in 6000:
			var acao := ""
			if i % 25 == 0:
				var campos: Array = v.campos.lista
				var c = campos.pick_random() if not campos.is_empty() else null
				match randi() % 13:
					0, 1, 2, 3:
						var maduros: Array = campos.filter(func(x): return x.estagio == Campos.DOURADO)
						if not maduros.is_empty() and (v.segurado == null or v.colheita.tem_trigo()) and v.construcao.tipo == "":
							var alvo = maduros.pick_random()
							v.eventos.clear()
							v.colheita.comecar()
							v.cursor = olhar(v, meio(alvo))
							acao = "colher"
					4:
						v.colheita.parar()
						acao = "parar"
					5, 6:
						if v.colheita.tem_trigo():
							v.colheita.parar()
							var de_pe: Array = v.construcao.prontos.keys()
							var onde: Vector3 = [Pronta.celeiro(v).position, Pronta.armazem(v).position, de_pe.pick_random().position, v.centro_da_praca() + Vector3(randf_range(-30, 30), 0, randf_range(-30, 30))].pick_random()
							var solo = v.solo_em(onde)
							if solo != null and solo.y > 1.0:
								v.historico.clear()
								v.largar(solo)
								acao = "largar"
					7:
						if v.colheita.tem_trigo():
							v.colheita.parar()
							v.iniciar_queda(Vector3(randf_range(-9, 9), 6, randf_range(-9, 9)))
							acao = "arremessar"
					8:
						if v.segurado == null and not no_chao(v).is_empty():
							var n: Node3D = no_chao(v).pick_random()
							if n not in v.voos:
								v.lenha.cancelar(n)
								v.origem = n.position
								v.pose_original = n.transform
								v.pego_no_ar = false
								v.segurado = n
								v.na_mao = true
								acao = "pegar"
					9:
						if c != null and randf() < 0.3 and campos.size() > 1:
							esperado -= (Campos.comida_da_safra(c.area()) - c.ceifado) if c.estagio == Campos.DOURADO else 0
							estagios.erase(c)
							v.construcao.demolicao.demolir(v.construcao.demolicao.alvo_em(c.no.position))
							# Feixes que não couberam em celeiro nenhum se perdem, como antes.
							if trigo(v) < esperado and v.celeiros.saldo(Pronta.celeiro(v)).vagas() == 0:
								esperado = trigo(v)
							acao = "demolir"
					10:
						if c != null:
							v.campos.chover(meio(c), [])
							acao = "chover"
					11:
						v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 10.0 if randf() < 0.3 else v.ciclo.INICIO
						acao = "hora"
					12:
						# Esvazia ou enche o celeiro.
						var s = v.celeiros.saldo(Pronta.celeiro(v))
						var novo := randi_range(0, 500 - s.a_caminho)
						esperado += novo - s.quantidade
						s.quantidade = novo
						acao = "celeiro"
				if acao != "":
					feito[acao] = feito.get(acao, 0) + 1
			v._physics_process(DT if i % 40 else 0.0)
			for c in v.campos.lista:
				if c.estagio == Campos.DOURADO and estagios.get(c, -1) != Campos.DOURADO:
					esperado += Campos.comida_da_safra(c.area())
				estagios[c] = c.estagio
			if trigo(v) != esperado:
				erros.append([i, acao, trigo(v) - esperado])
				esperado = trigo(v)
			if v.lenha.pilhas.keys().any(func(n): return v.lenha.pilhas[n].quantidade < 1 or v.lenha.pilhas[n].reservado > v.lenha.pilhas[n].quantidade or not v.caixas.has(n)):
				erros.append([i, acao, "pilha"])
			if i % 1500 == 1499:
				var w = await reabrir(v)
				if w == null or trigo(w) != esperado:
					erros.append([i, "save", trigo(w) - esperado if w else "não abriu"])
					break
				await fechar(v)
				v = w
				feito["save"] = feito.get("save", 0) + 1
				estagios.clear()
				for c in v.campos.lista:
					estagios[c] = c.estagio
		conferir(erros.is_empty(), "Semente %d: trigo sempre fecha %s %s" % [semente, str(feito), str(erros.slice(0, 5))])
		await fechar(v)
