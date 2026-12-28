extends SceneTree

# Essência v1, Livro da Criação e Casa de Ofícios (26 dez): marcos pagos uma vez só, compra no Livro, construção e painel,
# troca sem ninguém livre, demolir, save e save estragado.
# Rodar: godot --headless --path godot --script res://tests/essencia_test.gd [-- nome do caso]
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Essencia = preload("res://essencia.gd")
const Oficios = preload("res://oficios.gd")
const Catalogo = preload("res://catalogo.gd")
const CAMINHO := "user://teste-essencia.save"
const CASA := "Casa de Ofícios"
const SABER := "casa_de_oficios"
const DT := 0.1
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func ilha(gente := 16):
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	# O que a vila pronta já tem não rende nada aqui: o marco do primeiro prédio começa pago.
	v.deus.marcos[v.essencia.ilha()] = ["predio"]
	v.celeiros.consumindo = false
	Pronta.estoque(v).madeira = 60
	Pronta.estoque(v).pedra = 40
	v.tutu.espera = 9999.0
	povoar(v, gente)
	return v

func povoar(v, gente: int) -> void:
	while v.rotinas.moradores.size() < gente:
		var m = v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
		v.acomodar(m.corpo, m.corpo.position)

func fim(v) -> void:
	v.queue_free()
	await process_frame

func andar(v, segundos: float) -> void:
	for i in roundi(segundos / DT):
		v._physics_process(DT)

func molde(v, tipo: String) -> Variant:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(14, 110, 3):
		for i in 24:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.local_livre:
				return p
	return null

func obra(v, tipo: String, pronta := true) -> Dictionary:
	var c = v.construcao
	if molde(v, tipo) == null:
		c.cancelar()
		return {}
	c.confirmar()
	c.cancelar()
	var o: Dictionary = c.obras.back()
	if pronta:
		o.entregue = o.custo.duplicate()
		c.trabalhar(o, o.total)
		v.campos.atualizar(0.0)
	return o

func demolir(v, o: Dictionary) -> void:
	v.construcao.demolicao.demolir({predio = o.modelo, obra = o})

func tecla(v, codigo: Key) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = codigo
	v._unhandled_input(e)

func clicar(v, ponto: Vector2) -> void:
	for apertado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = apertado
		e.position = ponto
		v.mouse(e)

func todos(v, oficio: String) -> void:
	for m in v.rotinas.moradores:
		v.oficios.dar(m, oficio)

func gravar_e_ler(d: Dictionary) -> Dictionary:
	return Arquivo.ler(CAMINHO) if Arquivo.gravar(CAMINHO, d) else {}

# --- Marcos ------------------------------------------------------------------------------------------

func testar_marcos() -> void:
	conferir(Essencia.MARCOS.values().reduce(func(a, b): return a + b) * Essencia.ESCALA == 100 and Essencia.custo(SABER) == 40, "Os marcos somam 100 e a Casa custa 40")
	var v = await ilha(16)
	var e = v.essencia
	andar(v, 3.0)
	conferir(v.deus.essencia == 0 and e.cumpridos() == ["predio"] and v.rotinas.linha_do_deus.get_node("Essencia").text.contains("0"), "Partida nova: zero, sem vir por tempo")
	# Das sete casas da vila pronta ficam três: o marco pede 40 camas, oito casas de 5.
	conferir(e.CAMAS == 40 and e.nome("casas") == "Camas pra 40 moradores", "O marco pede 40 camas")
	for o in v.construcao.historico.filter(func(o): return o.tipo == "Casa").slice(3):
		demolir(v, o)
	# Campo não é prédio, estrada não é nada.
	obra(v, "Campo")
	e.conferir()
	conferir(e.cumpridos() == ["predio", "campo"] and v.deus.essencia == 5, "Campo pronto paga só o marco do campo")
	var casas := []
	casas.append(obra(v, "Casa", false))
	e.conferir()
	conferir(v.deus.essencia == 5, "Obra riscada não paga")
	v.deus.marcos[e.ilha()].erase("predio")
	casas[0].entregue = casas[0].custo.duplicate()
	v.construcao.trabalhar(casas[0], casas[0].total)
	e.conferir()
	conferir("predio" in e.cumpridos() and v.deus.essencia == 10 and "+5" in e.recados.back(), "Primeiro prédio pronto paga, e o recado diz quanto")
	# Refazer não paga de novo; o marco das casas conta só as de pé ao mesmo tempo.
	demolir(v, casas.pop_back())
	for i in 4:
		casas.append(obra(v, "Casa"))
	e.conferir()
	var quatro: int = v.deus.essencia
	demolir(v, casas.pop_back())
	casas.append(obra(v, "Casa"))
	e.conferir()
	conferir(quatro == 10 and v.deus.essencia == 10, "Demolir e refazer não paga de novo nem engorda a conta das casas")
	casas.append(obra(v, "Casa"))
	e.conferir()
	conferir(v.deus.essencia == 20 and "casas" in e.cumpridos(), "A oitava de pé paga")
	demolir(v, casas.pop_back())
	casas.append(obra(v, "Casa"))
	e.conferir()
	conferir(v.deus.essencia == 20, "E uma vez só")
	# Cama é cama: três populares e quatro comuns dão 44.
	v.deus.marcos[e.ilha()].erase("casas")
	while v.construcao.casas_em_ordem().size() > 7:
		demolir(v, casas.pop_back())
	e.conferir()
	conferir("casas" not in e.cumpridos(), "Sete casas comuns não chegam")
	for casa in v.construcao.casas_em_ordem().slice(0, 3):
		casa.set_meta("nivel", "popular")
	e.conferir()
	conferir("casas" in e.cumpridos() and v.deus.essencia == 30, "Com três populares, sete casas já pagam")
	for casa in v.construcao.casas_em_ordem():
		casa.remove_meta("nivel")
	v.deus.essencia = 20
	# Gente.
	povoar(v, 20)
	e.conferir()
	conferir(v.deus.essencia == 30, "20 moradores")
	for m in v.rotinas.moradores.slice(12):
		v.rotinas.moradores.erase(m)
	e.conferir()
	povoar(v, 25)
	e.conferir()
	conferir(v.deus.essencia == 45, "Cair e voltar não repete os 20; 25 pagam (%d)" % v.deus.essencia)
	povoar(v, 40)
	e.conferir()
	conferir(v.deus.essencia == 60 and "cidade" not in e.cumpridos(), "40 moradores sem virar Cidade: só o dos 30")
	v.cidade.nivel = 2
	e.conferir()
	conferir(v.deus.essencia == 85, "Virar Cidade paga")
	# Colheita pelo agricultor.
	var m = v.rotinas.moradores[0]
	var celeiro: Node3D = Pronta.celeiro(v)
	m.trigo = 6
	m.entrega = v.celeiros.saldo(celeiro)
	v.celeiros.saldo(celeiro).limite = v.celeiros.saldo(celeiro).quantidade
	v.celeiros.chegada(m)
	conferir("colheita" not in e.cumpridos(), "Celeiro cheio: nada entrou, nada paga")
	v.celeiros.saldo(celeiro).limite = 500
	m.trigo = 6
	m.entrega = v.celeiros.saldo(celeiro)
	v.celeiros.chegada(m)
	conferir(v.deus.essencia == 95 and "colheita" in e.cumpridos(), "Primeira entrega de trigo paga")
	var ponto: Vector3 = celeiro.position
	var pilha = v.lenha.criar(ponto + Vector3(3, 0, 3), 5, false, "trigo")
	v.colheita.entregar(pilha, celeiro)
	conferir(v.deus.essencia == 95, "A da mão não paga outra vez")
	# Milagre: o de verdade, com fé, e nunca ao carregar.
	v.milagres.chover(ponto)
	conferir("milagre" not in e.cumpridos(), "Chuva refeita (carregar) não conta como milagre novo")
	v.rotinas.fe = 100.0
	v.milagres.lancar(v.milagres.bola_de_fogo(ponto))
	conferir(v.deus.essencia == 100 and e.cumpridos().size() == Essencia.MARCOS.size(), "Fogo paga o primeiro milagre: a ilha fecha em 100")
	v.milagres.lancar(v.milagres.bola_de_fogo(ponto))
	andar(v, 2.0)
	conferir(v.deus.essencia == 100, "Depois disso, nada mais")
	await fim(v)
	# Colheita com a mão e chuva pelos gestos de verdade.
	v = await ilha(16)
	pilha = v.lenha.criar(Pronta.celeiro(v).position + Vector3(3, 0, 3), 5, false, "trigo")
	v.colheita.entregar(pilha, Pronta.celeiro(v))
	conferir(v.deus.essencia == 10, "Primeira colheita pela mão paga igual")
	v.rotinas.fe = 100.0
	v.milagres.escolha = "Chuva"
	for apertado in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = apertado
		b.position = Vector2(720, 300)
		v.milagres.mouse(b, v.solo_em(v.centro_da_praca()))
	conferir(v.deus.essencia == 15 and v.rotinas.fe == 60.0, "Chuva pelo clique paga o milagre")
	# Bondoso ou cruel, o total é o mesmo: nenhum marco olha o alinhamento.
	v.deus.alinhamento = -9000
	povoar(v, 20)
	v.essencia.conferir()
	conferir(v.deus.essencia == 25, "Cruel recebe igual")
	await fim(v)

func testar_recados() -> void:
	var v = await ilha(16)
	var e = v.essencia
	andar(v, 0.2)
	conferir(not v.livro.recado.visible, "Sem ganho, sem recado")
	v.deus.marcos.clear()
	e.ganhar(["predio", "campo"])
	andar(v, 0.2)
	conferir(v.livro.recado.visible and v.livro.recado.text == e.recados[0] and tr("MARCO_PREDIO") in v.livro.recado.text, "Um marco por recado (%s)" % v.livro.recado.text)
	andar(v, e.RECADO_POR + 0.3)
	conferir(tr("MARCO_CAMPO") in v.livro.recado.text, "Depois o seguinte")
	andar(v, e.RECADO_POR + 0.3)
	conferir(not v.livro.recado.visible, "E some")
	e.ganhar(["gente_20", "gente_25", "gente_30"])
	conferir(e.recados[0] == tr("ESSENCIA_VARIOS") % [3, 40] and e.recados.slice(1) == [tr("ESSENCIA_JA_DA_VARIOS") % 7], "Vários juntos num recado só, e o que já dá pra aprender em outro %s" % [e.recados])
	e.ganhar(["colheita"])
	conferir(e.recados.size() == 3, "O aviso de aprender não se repete")
	v.deus.essencia = 29
	v.deus.conhecimentos.assign(["ladrilho"])
	e.recados.clear()
	e.ganhar(["predio"])
	conferir(e.recados.back() == tr("ESSENCIA_JA_DA") % "Pedreira", "Um só vem com o nome (%s)" % e.recados.back())
	await fim(v)
	# Ilha que ainda não ensinou.
	v = await ilha(25)
	v.deus.aprendendo = true
	v.essencia.conferir()
	andar(v, 0.2)
	v.livro.abrir()
	conferir(v.deus.essencia == 0 and not v.livro.botao.visible and not v.livro.aberto(), "Ilha introdutória sem a mecânica: nada aparece nem conta")
	await fim(v)

# --- Livro --------------------------------------------------------------------------------------------

func testar_livro() -> void:
	var v = await ilha(16)
	var l = v.livro
	var catalogo = v.construcao.catalogo
	var pausas := [0]
	v.pedir_menu.connect(func(): pausas[0] += 1)
	conferir(not CASA in catalogo.itens(), "Sem o conhecimento, a Casa de Ofícios não aparece no menu")
	v.definir_ritmo(2)
	tecla(v, KEY_L)
	conferir(l.aberto() and v.ritmo == 0, "L abre o Livro e pausa")
	var giro: float = v.giro
	tecla(v, KEY_SPACE)
	tecla(v, KEY_B)
	conferir(v.ritmo == 0 and not catalogo.aberto() and v.giro == giro, "Com o Livro aberto as outras teclas não mexem no jogo")
	tecla(v, KEY_ESCAPE)
	conferir(not l.aberto() and v.ritmo == 2 and pausas[0] == 0, "Esc fecha só o Livro e volta a velocidade de antes")
	# GPTÉCO, 26 dez: clicar num aviso e abrir o Livro no meio do deslize deixava a câmera andando atrás dele.
	v.definir_ritmo(1)
	v.levar_camera(v.alvo + Vector3(40, 0, 0))
	andar(v, 0.2)
	l.abrir()
	var parada: Vector3 = v.alvo
	andar(v, 1.0)
	conferir(l.aberto() and v.alvo == parada, "Com o Livro aberto a câmera para de deslizar")
	l.fechar()
	andar(v, 3.0)
	conferir(v.alvo.x > parada.x and v.destino_da_camera == null, "Fechado o Livro, ela termina o caminho")
	v.definir_ritmo(0)
	l.alternar()
	l.alternar()
	conferir(v.ritmo == 0 and not l.aberto(), "Quem estava em pausa continua em pausa")
	v.definir_ritmo(1)
	v.segurado = v.rotinas.moradores[0].corpo
	l.abrir()
	conferir(not l.aberto(), "Com algo na mão não abre")
	v.segurado = null
	v.construcao.catalogo.abrir()
	l.abrir()
	conferir(l.aberto() and not catalogo.aberto(), "Abrir o Livro fecha o menu de construções")
	await process_frame
	await process_frame
	var rolagem: ScrollContainer = l.capa.find_child("Conhecimentos", true, false)
	var alcanca := true
	for c in l.cartoes.values():
		rolagem.ensure_control_visible(c.botao)
		await process_frame
		alcanca = alcanca and rolagem.get_global_rect().encloses(c.botao.get_global_rect())
	rolagem.scroll_vertical = 0
	conferir(alcanca and v.get_viewport().get_visible_rect().encloses(l.capa.get_global_rect()), "O Livro cabe na tela, e rolando se chega em todos os botões (%d de altura)" % l.capa.size.y)
	# Comprar.
	var b: Button = l.cartoes[SABER].botao
	v.deus.essencia = 39
	l.conferir()
	conferir(b.disabled and "1" in b.text and not v.essencia.aprender(SABER) and v.deus.essencia == 39, "Com 39 não dá, e o botão diz quanto falta (%s)" % b.text)
	v.deus.essencia = 45
	l.conferir()
	conferir(not b.disabled and l.saldo.text == "45", "Com 45 dá")
	b.pressed.emit()
	conferir(v.essencia.sabe(SABER) and v.deus.essencia == 5 and b.disabled and b.text == tr("LIVRO_APRENDIDO"), "Aprender gasta 40 e marca como aprendido")
	b.pressed.emit()
	conferir(v.deus.essencia == 5 and v.deus.conhecimentos == [SABER], "Não cobra duas vezes")
	conferir(l.linhas.keys() == Essencia.MARCOS.keys() and l.cartoes.keys() == [SABER, "ladrilho", "pedreira", "creche", "popular", "confortavel", "armazem_2"], "Só o que existe: os nove marcos, a Casa de Ofícios, o ladrilho, a Pedreira e as três melhorias")
	l.fechar()
	conferir(CASA in catalogo.itens() and catalogo.aba_de(CASA) == "Vila" and v.construcao.preco_base(CASA) == Vector2i(14, 8), "Aprendida, entra na aba Vila por 14 e 8")
	await fim(v)

# O botão de teste do Livro (Jean, 28 dez): paga tudo que falta, não cumpre marco nenhum e não existe na versão final.
func testar_encher() -> void:
	var v = await ilha()
	var e = v.essencia
	var antes: Array = e.cumpridos().duplicate()
	v.livro.abrir()
	var botao: Button = v.livro.camada.find_child("EncherEssencia", true, false)
	conferir(botao != null and v.livro.cartoes[SABER].botao.disabled, "Em teste, o Livro tem o botão de encher")
	botao.pressed.emit()
	conferir(v.livro.saldo.text == str(v.deus.essencia) and e.cumpridos() == antes, "Encheu (%d) sem cumprir marco nenhum" % v.deus.essencia)
	for c in v.livro.cartoes:
		v.livro.cartoes[c].botao.pressed.emit()
	conferir(Essencia.CONHECIMENTOS.keys().all(func(c): return e.sabe(c)) and v.deus.essencia == 0, "Dá pra aprender tudo, e não sobra nem falta")
	v.deus.essencia = 30
	botao.pressed.emit()
	conferir(v.deus.essencia == 30, "Com tudo aprendido, não muda")
	v.livro.fechar()
	await fim(v)
	var Livro = preload("res://ui/livro.gd")
	Livro.de_teste = false
	v = await ilha()
	conferir(v.livro.camada.find_child("EncherEssencia", true, false) == null, "Na versão final o botão não existe")
	Livro.de_teste = true
	await fim(v)

# GPTÉCO, 26 dez: a vitória pausava e salvava antes de dar os 25 de Essência da Cidade.
func testar_vitoria() -> void:
	var j = preload("res://partida.tscn").instantiate()
	j.caminho = CAMINHO
	root.add_child(j)
	for i in 30:
		await physics_frame
		if j.carregado:
			break
	j.comecar()
	var v = j.vila
	v.set_physics_process(false)
	v.som.button_pressed = true
	v.cidade.nivel = 1
	v.essencia.conferir()
	var antes: int = v.deus.essencia
	povoar(v, j.CIDADE_MORADORES)
	var casas: Array = v.construcao.casas_em_ordem()
	for i in v.rotinas.moradores.size():
		v.rotinas.moradores[i].casa = casas[i % casas.size()]
	j.atualizar_hud()
	var salvo := Arquivo.ler(CAMINHO)
	conferir(j.nivel == 2 and j.tela.visible and "cidade" in v.essencia.cumpridos() and v.deus.essencia >= antes + 25, "A vitória dá a Essência da Cidade antes de pausar (%d para %d)" % [antes, v.deus.essencia])
	conferir(not salvo.is_empty() and salvo.deus.essencia == v.deus.essencia, "E o save da vitória já leva ela")
	var agora: int = v.deus.essencia
	v.essencia.conferir()
	conferir(v.deus.essencia == agora, "Sem pagar de novo ao continuar")
	j.queue_free()
	await process_frame

# --- Casa de Ofícios -------------------------------------------------------------------------------------

func testar_casa() -> void:
	var v = await ilha(16)
	v.deus.conhecimentos.append(SABER)
	v.oficios.repartir()
	var p = v.oficios.gestao
	conferir(not v.oficios.pode_gerir() and v.oficios.mais(Oficios.AGRICULTOR) == tr("OFICIOS_SEM_CASA"), "Antes da Casa, ofício só na mão")
	v.cidade.nivel = 1
	conferir(not v.oficios.pode_gerir(), "Nem com 25 moradores")
	v.cidade.nivel = 0
	var o := obra(v, CASA, false)
	conferir(v.oficios.casa == null and molde(v, "Casa") != null, "Em obra ainda não vale")
	v.construcao.cancelar()
	v.construcao.selecionar(CASA)
	v.construcao.atualizar(v.solo_em(o.modelo.position + Vector3(12, 0, 0)))
	conferir(not v.construcao.local_livre and v.construcao.motivo_predio == tr("MOTIVO_UMA_CASA_DE_OFICIOS"), "Uma por vila, também com a primeira em obra")
	v.construcao.cancelar()
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	conferir(v.oficios.casa == o.modelo and v.oficios.pode_gerir(), "Pronta, assume o painel")
	conferir(not v.construcao.copiar(o.modelo.position) and v.construcao.tipo == "", "Clicar nela não copia")
	# Clique de verdade, pela câmera. A gente e as árvores saem da frente.
	for m in v.rotinas.moradores:
		m.corpo.hide()
	v.alvo = o.modelo.position
	v.distancia = 14.0
	v.atualizar_camera()
	await physics_frame
	var tela: Vector2 = v.camera.unproject_position(o.modelo.position + Vector3.UP * 0.2)
	clicar(v, tela)
	conferir(p.aberto() and not v.oficios.painel.aberto(), "Clicar no prédio abre o painel dele")
	clicar(v, tela)
	conferir(not p.aberto(), "Clicar de novo fecha")
	var em_volta := 0
	var pega_fora := 0
	for i in 40:
		var fora: Vector3 = v.solo_em(o.modelo.position + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 40.0) * 2.55)
		if v.construcao.mira_no_lote(v.oficios.casa, 2.6, false, fora) == null:
			continue
		em_volta += 1
		var visto := v.camera.unproject_position(fora) as Vector2
		var olho: Vector3 = v.camera.project_ray_origin(visto)
		var ate: Vector3 = fora + (fora - olho).normalized() * 0.3
		var toca: bool = o.modelo.find_children("*", "MeshInstance3D", true, false).any(func(m):
			return not m.mesh.generate_triangle_mesh().intersect_segment(m.to_local(olho), m.to_local(ate)).is_empty())
		if v.oficios.na_casa(fora) != toca:
			pega_fora = 99
		elif not toca:
			pega_fora += 1
	conferir(em_volta > 20 and pega_fora in range(1, 40), "O clique vale no prédio, não no chão encostado (%d de %d livres)" % [pega_fora, em_volta])
	p.abrir()
	v.oficios.painel.abrir()
	conferir(not p.aberto() and v.oficios.painel.aberto(), "Mural e Casa não ficam abertos juntos")
	p.abrir()
	conferir(not v.oficios.painel.aberto() and p.botoes.agricultor.text == "+" and p.botoes[""].disabled, "O + só nos ofícios")
	tecla(v, KEY_ESCAPE)
	conferir(not p.aberto(), "Esc fecha")
	# Livre primeiro.
	p.abrir()
	for i in 4:
		p.apertar(Oficios.AGRICULTOR)
	conferir(v.oficios.contar() == {"": 0, "agricultor": 7, "lenhador": 3, "construtor": 3, "pedreiro": 1, "reprodutor": 2} and p.destino == "", "Os quatro livres viram agricultores")
	# Sem livre: pergunta de onde sai, e só troca o que o jogador apertar.
	p.apertar(Oficios.CONSTRUTOR)
	conferir(p.destino == Oficios.CONSTRUTOR and v.oficios.contar().construtor == 3 and p.recado.text == tr("CASA_NINGUEM_LIVRE") + " " + tr("CASA_DE_ONDE") % "construtor", "Sem livre: pergunta, sem tirar ninguém (%s)" % p.recado.text)
	conferir(p.botoes.construtor.text == tr("CASA_CHEGA") and p.botoes.agricultor.text == tr("CASA_TIRAR") and p.botoes[""].disabled, "Cada ofício com gente oferece tirar um")
	p.apertar(Oficios.AGRICULTOR)
	p.apertar(Oficios.LENHADOR)
	conferir(v.oficios.contar() == {"": 0, "agricultor": 6, "lenhador": 2, "construtor": 5, "pedreiro": 1, "reprodutor": 2} and p.destino == Oficios.CONSTRUTOR, "Troca um de cada e continua até concluir")
	p.apertar(Oficios.CONSTRUTOR)
	conferir(p.destino == "" and p.botoes.construtor.text == "+" and v.oficios.contar().construtor == 5, "Concluir sai da troca sem mexer em ninguém")
	# Fechar no meio esquece a pergunta.
	p.apertar(Oficios.LENHADOR)
	p.fechar()
	p.abrir()
	conferir(p.destino == "", "Reabrir começa do zero")
	# Só uma linha tem gente: sem gente no ofício ele não é oferecido.
	todos(v, Oficios.CONSTRUTOR)
	p.apertar(Oficios.LENHADOR)
	conferir(p.botoes.agricultor.disabled and not p.botoes.construtor.disabled and p.botoes.reprodutor.disabled, "Ofício vazio não oferece tirar")
	p.apertar(Oficios.LENHADOR)
	p.apertar(Oficios.CONSTRUTOR)
	conferir(p.destino == "" and p.recado.text == tr("CASA_NINGUEM"), "Todos no mesmo ofício e mais um nele: não há de onde (%s)" % p.recado.text)
	# Demolir.
	p.abrir()
	demolir(v, o)
	conferir(not p.aberto() and not v.oficios.pode_gerir() and v.essencia.sabe(SABER), "Demolir fecha o painel e mantém o conhecimento")
	var outra := obra(v, CASA)
	conferir(not outra.is_empty() and v.oficios.casa == outra.modelo and v.deus.essencia == 0, "E dá pra construir outra sem pagar Essência")
	await fim(v)

# Quem troca larga o serviço na hora; com carga, termina a entrega. Reprodutor só com par; idoso e quem está na mão, nunca.
func testar_troca() -> void:
	var v = await ilha(16)
	v.deus.conhecimentos.append(SABER)
	obra(v, CASA)
	v.familias.repartir()
	todos(v, Oficios.CONSTRUTOR)
	var o := obra(v, "Armazém", false)
	o.entregue = o.custo.duplicate()
	v.construcao.conferir(o)
	andar(v, 25.0)
	var na_obra: Array = v.rotinas.moradores.filter(func(m): return is_same(m.obra, o) or m.obra == o)
	conferir(not na_obra.is_empty(), "Construtores na obra (%d)" % na_obra.size())
	# Só um disponível: ele está trabalhando.
	var m = na_obra[0]
	for outro in v.rotinas.moradores:
		if outro != m:
			outro.oficio = Oficios.LENHADOR
	conferir(v.oficios.transferir(Oficios.CONSTRUTOR, Oficios.AGRICULTOR) == "" and m.oficio == Oficios.AGRICULTOR and m.obra.is_empty(), "Larga a obra na hora")
	m.madeira = 2
	m.estado = "entregar"
	v.oficios.transferir(Oficios.AGRICULTOR, Oficios.LENHADOR)
	conferir(m.oficio == Oficios.LENHADOR and m.madeira == 2 and m.estado == "entregar", "Com carga, termina a entrega")
	m.madeira = 0
	m.esperar()
	# De mãos vazias antes de quem trabalha.
	todos(v, Oficios.LENHADOR)
	for outro in v.rotinas.moradores.slice(1):
		outro.carga = 1
	v.oficios.transferir(Oficios.LENHADOR, Oficios.CONSTRUTOR)
	conferir(v.rotinas.moradores[0].oficio == Oficios.CONSTRUTOR, "Prefere quem está à toa")
	for outro in v.rotinas.moradores:
		outro.carga = 0
	# Na mão.
	todos(v, Oficios.LENHADOR)
	v.oficios.dar(v.rotinas.moradores[2], Oficios.CONSTRUTOR)
	v.segurado = v.rotinas.moradores[2].corpo
	conferir(v.oficios.transferir(Oficios.CONSTRUTOR, Oficios.AGRICULTOR) == tr("OFICIOS_TROCA_SEM_GENTE") and v.rotinas.moradores[2].oficio == Oficios.CONSTRUTOR, "Quem está na mão não é trocado")
	v.segurado = null
	# Idoso agricultor não sai do campo.
	todos(v, Oficios.CONSTRUTOR)
	var velho = v.rotinas.moradores[3]
	v.oficios.dar(velho, Oficios.AGRICULTOR)
	velho.idoso = true
	conferir(v.oficios.transferir(Oficios.AGRICULTOR, Oficios.LENHADOR) == tr("OFICIOS_TROCA_SEM_GENTE") and velho.oficio == Oficios.AGRICULTOR, "Idoso fica no campo")
	velho.idoso = false
	# Reprodutor sai com par.
	todos(v, Oficios.LENHADOR)
	conferir(v.oficios.transferir(Oficios.LENHADOR, Oficios.REPRODUTOR) == "" and v.rotinas.moradores.filter(func(x): return x.oficio == Oficios.REPRODUTOR).all(func(x): return x.par != null), "Lenhador vira reprodutor já com par")
	for x in v.rotinas.moradores:
		if x.par != null:
			v.familias.perder(x)
		x.mulher = false
		x.luto_ate = -1.0
	todos(v, Oficios.LENHADOR)
	conferir(v.oficios.transferir(Oficios.LENHADOR, Oficios.REPRODUTOR) == tr("OFICIOS_TROCA_SEM_PAR") and v.oficios.contar().reprodutor == 0, "Sem par possível ninguém muda, e o texto diz por quê")
	# Ofício bloqueado não aparece nem entra.
	Oficios.exige[Oficios.REPRODUTOR] = "Segredo"
	v.oficios.gestao.abrir()
	conferir(not v.oficios.gestao.linhas.reprodutor.visible and v.oficios.transferir(Oficios.LENHADOR, Oficios.REPRODUTOR) == tr("OFICIO_NAO_LIBERADO"), "Ofício não liberado fica fora do painel")
	Oficios.exige.clear()
	await fim(v)

# "Livre 1" e o + pedia pra tirar de outro ofício (Jean, 28 dez): o painel diz por que aquele livre não serve.
func testar_porque() -> void:
	var v = await ilha(12)
	var p = v.oficios.gestao
	obra(v, CASA)
	todos(v, Oficios.LENHADOR)
	var gente: Array = v.rotinas.moradores
	for x in gente:
		if x.par != null:
			v.familias.perder(x)
		x.luto_ate = -1.0
		x.pais = [] as Array[int]
	var livre = gente[0]
	livre.oficio = ""
	for x in gente:
		x.mulher = x != livre
	var casos := {
		"MAO": func(): v.segurado = livre.corpo,
		"TUTU": func():
			v.segurado = null
			v.tutu.carga = livre.corpo,
		"AR": func():
			v.tutu.carga = null
			v.voos[livre.corpo] = Vector3.ZERO,
		"CASAL": func():
			v.voos.erase(livre.corpo)
			gente[1].oficio = Oficios.REPRODUTOR
			v.familias.formar(gente[1], livre),
		"LUTO": func():
			v.familias.perder(livre)
			livre.luto_ate = v.familias.agora() + 100.0,
		"ESPERA": func():
			livre.luto_ate = -1.0
			for x in gente.slice(1):
				x.luto_ate = v.familias.agora() + 100.0,
		"PARENTE": func():
			for x in gente.slice(1):
				x.luto_ate = -1.0
				x.pais = [900, 901] as Array[int]
			livre.pais = [900, 901] as Array[int],
		"SOLTEIRO": func():
			for x in gente:
				x.mulher = false,
	}
	for porque in casos:
		casos[porque].call()
		p.abrir()
		p.apertar(Oficios.REPRODUTOR)
		var certo: String = tr("CASA_UM_LIVRE") % tr("CASA_LIVRE_" + porque) + " " + tr("CASA_DE_ONDE") % "reprodutor"
		conferir(tr("CASA_LIVRE_" + porque) != "CASA_LIVRE_" + porque and p.destino == Oficios.REPRODUTOR and p.recado.text == certo, "%s: %s" % [porque, p.recado.text])
		p.fechar()
	gente[2].oficio = ""
	v.segurado = livre.corpo
	p.abrir()
	p.apertar(Oficios.REPRODUTOR)
	conferir(tr("CASA_LIVRE_MAO") + " (1)" in p.recado.text and tr("CASA_LIVRE_SOLTEIRO") + " (1)" in p.recado.text, "Dois livres, um motivo cada: %s" % p.recado.text)
	v.segurado = null
	await fim(v)

# Reprodutor no automático (Jean, 28 dez): só quem forma casal novo, senão o próximo ofício; com pouca comida, espera.
# E um ofício que ainda não existe entra sozinho no painel e na conta, em 0% e só depois de liberado.
func testar_automatico_novo() -> void:
	var v = await ilha(40)
	var a = v.oficios.automatico
	var p = v.oficios.gestao
	obra(v, CASA)
	todos(v, Oficios.LIVRE)
	for x in v.rotinas.moradores:
		if x.par != null:
			v.familias.perder(x)
		x.luto_ate = -1.0
	a.liberar()
	conferir(a.meta(Oficios.REPRODUTOR) == 0, "Começa em 0%")
	a.ligar(true)
	a.mudar(Oficios.REPRODUTOR, 30)
	a.mudar(Oficios.LENHADOR, 10)
	var comida := func(minutos: float) -> void:
		v.celeiros.saldo(Pronta.celeiro(v)).quantidade = ceili(minutos * v.rotinas.moradores.size() * v.campos.CONSUMO_POR_MINUTO)
	comida.call(9.0)
	for i in 10:
		a.atualizar(1.0)
	conferir(a.comida_pouca and v.oficios.contar().reprodutor == 0 and v.oficios.contar().lenhador == 4, "Comida pra %.1f min: nenhum reprodutor, e o resto segue" % v.celeiros.cobertura())
	p.abrir()
	p.mostrar("automatico")
	conferir(p.explica.text == tr("AUTOMATICO_POUCA_COMIDA"), "O painel diz que é a comida")
	comida.call(12.0)
	for i in 10:
		a.atualizar(1.0)
	conferir(a.comida_pouca and v.oficios.contar().reprodutor == 0, "Com 12 min ainda espera: não fica ligando e desligando")
	comida.call(30.0)
	for i in 10:
		a.atualizar(1.0)
	var reps: Array = v.rotinas.moradores.filter(func(m): return m.oficio == Oficios.REPRODUTOR)
	conferir(reps.size() == 12 and reps.all(func(m): return m.par != null and m.par.oficio != Oficios.REPRODUTOR), "Com comida, 30%% e todos com par (%d)" % reps.size())
	p.conferir()
	conferir(p.explica.text == tr("AUTOMATICO_TEXTO"), "E o texto volta")
	# Ninguém pode formar casal: a vaga espera e os livres vão pro que falta em seguida.
	for x in v.rotinas.moradores:
		if x.par != null:
			v.familias.perder(x)
		x.mulher = false
		x.luto_ate = -1.0
	todos(v, Oficios.LIVRE)
	for i in 10:
		a.atualizar(1.0)
	conferir(v.oficios.contar().reprodutor == 0 and v.oficios.contar().lenhador == 4, "Sem par possível, o livre vai pro outro ofício")
	await fim(v)
	# Ofícios de mentira.
	for i in 12:
		var nome := "teste%d" % i
		Oficios.TODOS.append(nome)
		Oficios.NOMES[nome] = "OFICIO_AGRICULTOR"
		Oficios.COR[nome] = "Rosa"
	Oficios.exige.teste0 = "Segredo"
	v = await ilha(20)
	p = v.oficios.gestao
	a = v.oficios.automatico
	obra(v, CASA)
	todos(v, Oficios.LIVRE)
	a.liberar()
	a.ligar(true)
	p.abrir()
	p.mostrar("automatico")
	await process_frame
	await process_frame
	conferir(a.meta("teste1") == 0 and p.partes.teste1.linha.visible and p.partes.teste1.meta.text == "0%" and not p.partes.teste0.linha.visible, "Ofício novo aparece sozinho em 0%; o bloqueado, não")
	var rolagem: ScrollContainer = p.partes.teste1.linha.get_parent().get_parent()
	var tela: Vector2 = root.get_visible_rect().size
	conferir(rolagem.get_v_scroll_bar().max_value > rolagem.size.y + 1.0 and p.caixa.size.y <= tela.y and p.caixa.position.y >= 0.0, "Lista maior que o painel rola (%d de %d, painel %d de %d)" % [rolagem.size.y, rolagem.get_v_scroll_bar().max_value, p.caixa.size.y, tela.y])
	v.deus.conhecimentos.append("Segredo")
	p.conferir()
	conferir(p.partes.teste0.linha.visible and a.meta("teste0") == 0, "Liberado, entra")
	await fim(v)
	Oficios.exige.clear()
	for i in 12:
		var nome := "teste%d" % i
		Oficios.TODOS.erase(nome)
		Oficios.NOMES.erase(nome)
		Oficios.COR.erase(nome)

# Modo automático (Jean, 26 dez): libera com 100 moradores e a Casa de pé, e só dá ofício a quem está livre.
func testar_automatico() -> void:
	var v = await ilha(16)
	var a = v.oficios.automatico
	var p = v.oficios.gestao
	v.deus.conhecimentos.append(SABER)
	v.oficios.repartir()
	while v.rotinas.moradores.size() < 99:
		v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
	var o := obra(v, CASA)
	a.espera = 0.0
	a.atualizar(0.1)
	p.abrir()
	conferir(not a.liberado() and not p.fileira.visible and p.mostrando("oficios"), "Com 99 moradores a aba nem aparece")
	p.fechar()
	var casa = v.oficios.casa
	v.oficios.casa = null
	v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
	a.espera = 0.0
	a.atualizar(0.1)
	conferir(not a.liberado(), "Com 100 e sem a Casa, também não")
	v.oficios.casa = casa
	a.espera = 0.0
	a.atualizar(0.1)
	conferir(a.liberado() and not a.ligado() and v.familias.recado == tr("AUTOMATICO_LIBERADO"), "Com os dois, libera desligado e avisa")
	conferir(v.cidade.automatico.metas == {"agricultor": 0, "lenhador": 0, "construtor": 0, "pedreiro": 0, "reprodutor": 0} and a.sobra() == 100, "Começa com a proporção que a vila tem, de 5 em 5")
	# O resto da conta é com 200, pra dar número redondo.
	while v.rotinas.moradores.size() < 200:
		v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
	v.cidade.automatico = {}
	for m in v.rotinas.moradores.slice(20, 80):
		v.oficios.dar(m, Oficios.AGRICULTOR)
	a.liberar()
	conferir(a.meta(Oficios.AGRICULTOR) == 30, "63 de 200: 30%")
	# Painel.
	p.abrir()
	conferir(p.fileira.visible, "Agora a aba aparece")
	p.abas.automatico.pressed.emit()
	for i in 3:
		p.partes.agricultor.mais.pressed.emit()
		p.partes.lenhador.mais.pressed.emit()
	p.partes.pedreiro.mais.pressed.emit()
	p.partes.construtor.mais.pressed.emit()
	p.partes.construtor.mais.pressed.emit()
	conferir(v.cidade.automatico.metas == {"agricultor": 45, "lenhador": 15, "construtor": 10, "pedreiro": 5, "reprodutor": 0} and p.sobra.text == "25%" and p.partes.agricultor.meta.text == "45%" and p.partes.agricultor.quantos.text == tr("AUTOMATICO_QUANTOS") % [63, 90], "Os botões mudam de 5 em 5 e mostram quantos são (%s)" % p.partes.agricultor.quantos.text)
	for i in 6:
		a.mudar(Oficios.LENHADOR, 5)
	p.conferir()
	conferir(a.meta(Oficios.LENHADOR) == 40 and a.sobra() == 0 and p.partes.construtor.mais.disabled, "Nunca passa de 100%")
	a.mudar(Oficios.LENHADOR, -25)
	a.mudar(Oficios.PEDREIRO, -50)
	conferir(a.meta(Oficios.PEDREIRO) == 0, "Nem fica abaixo de zero")
	a.mudar(Oficios.PEDREIRO, 5)
	await process_frame
	var larga: float = p.caixa.size.x
	p.mostrar("oficios")
	await process_frame
	await process_frame
	conferir(p.caixa.size.x < larga, "Voltar pra aba Ofícios encolhe o painel (%d, %d)" % [larga, p.caixa.size.x])
	p.mostrar("automatico")
	# Desligado não faz nada; ligado, só mexe em livre.
	var antes := {}
	for m in v.rotinas.moradores:
		antes[m] = m.oficio
	for i in 30:
		a.atualizar(1.0)
	conferir(v.rotinas.moradores.all(func(m): return m.oficio == antes[m]), "Desligado, ninguém muda")
	p.chave.pressed.emit()
	conferir(a.ligado() and p.chave.text == tr("AUTOMATICO_DESLIGAR"), "O botão liga")
	a.atualizar(0.0)
	conferir(v.rotinas.moradores.filter(func(m): return m.oficio != antes[m]).size() == a.POR_VEZ, "Poucos por vez")
	for i in 60:
		a.atualizar(1.0)
	var n: Dictionary = v.oficios.contar()
	conferir(n == {"": 48, "agricultor": 90, "lenhador": 30, "construtor": 20, "pedreiro": 10, "reprodutor": 2}, "Chega na proporção: %s" % n)
	conferir(v.rotinas.moradores.all(func(m): return antes[m] == "" or m.oficio == antes[m]), "Quem já tinha ofício continua nele")
	# Acima da meta fica; quem cresce vai pro que falta; reprodutor nunca.
	for m in v.rotinas.moradores.filter(func(x): return x.oficio == Oficios.LENHADOR).slice(0, 5):
		v.oficios.dar(m, Oficios.CONSTRUTOR)
	a.mudar(Oficios.LENHADOR, 10)
	var crianca = v.rotinas.moradores.filter(func(x): return x.oficio == "")[0]
	for m in v.rotinas.moradores.filter(func(x): return x.oficio == ""):
		m.crianca = true
	for i in 5:
		a.atualizar(1.0)
	conferir(v.oficios.contar().lenhador == 25 and v.oficios.contar().construtor == 25, "Sem ninguém livre, espera; dado na mão, fica")
	v.familias.crescer(crianca)
	a.atualizar(1.0)
	conferir(crianca.oficio == Oficios.LENHADOR, "A criança que cresceu assume o que falta (%s)" % crianca.oficio)
	conferir(v.oficios.contar().reprodutor == 2, "Em 0%, nenhum reprodutor novo")
	# Save, também estragado.
	var d := gravar_e_ler(Arquivo.capturar(v))
	conferir(Arquivo.cidade_do_jogador(d).get("automatico") == v.cidade.automatico, "Vai no save")
	var w = await ilha(3)
	Pronta.restaurar(w, d)
	conferir(w.oficios.automatico.ligado() and w.oficios.automatico.meta(Oficios.AGRICULTOR) == 45 and w.oficios.contar().pedreiro == 10, "E volta ligado, com os pedreiros")
	await fim(w)
	for ruim in [3, {ligado = 1, metas = {}}, {ligado = true}, {ligado = true, metas = {"padeiro": 5}}, {ligado = true, metas = {"lenhador": 60, "agricultor": 60}}, {ligado = true, metas = {"lenhador": -5}}, {ligado = true, metas = {"lenhador": 5.0}}]:
		d = Arquivo.capturar(v)
		Arquivo.cidade_do_jogador(d).automatico = ruim
		conferir(gravar_e_ler(d).is_empty(), "Recusa %s" % [ruim])
	# Sem a Casa, para; com outra, continua de onde estava.
	demolir(v, o)
	crianca.oficio = ""
	a.atualizar(1.0)
	conferir(crianca.oficio == "" and a.ligado(), "Sem a Casa ninguém recebe ofício, e a proporção fica guardada")
	await fim(v)

func testar_modelo() -> void:
	var ficha = Catalogo.predios()[CASA]
	var um: Node3D = ficha.criar_modelo.call()
	var dois: Node3D = ficha.criar_modelo.call()
	var malha: ArrayMesh = um.get_node("Predio").mesh
	var triangulos := 0
	for i in malha.get_surface_count():
		triangulos += malha.surface_get_array_index_len(i) / 3
	var caixa := malha.get_aabb()
	conferir(malha == dois.get_node("Predio").mesh and malha.get_surface_count() <= 5 and triangulos < 12000, "Uma malha dividida, %d superfícies e %d triângulos" % [malha.get_surface_count(), triangulos])
	conferir(caixa.position.y > -0.3 and maxf(maxf(-caixa.position.x, caixa.end.x), maxf(-caixa.position.z, caixa.end.z)) <= ficha.raio_mundo(), "Dentro do lote %s" % caixa)
	um.free()
	dois.free()

# --- Save -----------------------------------------------------------------------------------------------

func testar_save() -> void:
	var v = await ilha(16)
	v.deus.conhecimentos.append(SABER)
	v.deus.marcos.clear()
	v.essencia.ganhar(["predio", "colheita"])
	v.oficios.repartir()
	var o := obra(v, CASA)
	var d := gravar_e_ler(Arquivo.capturar(v))
	conferir(not d.is_empty() and d.versao == 3, "Grava e lê, na mesma versão")
	var w = await ilha(3)
	conferir(Pronta.restaurar(w, d) and w.deus.essencia == 15 and w.essencia.cumpridos() == ["predio", "colheita"] and w.deus.conhecimentos == [SABER], "Essência, marcos e conhecimento voltam")
	conferir(w.oficios.casa != null and w.oficios.casa.position.is_equal_approx(o.modelo.position) and w.oficios.pode_gerir(), "A Casa volta valendo")
	w.essencia.conferir()
	conferir(w.deus.essencia == 15, "Abrir não paga de novo")
	await fim(w)
	# Em obra.
	demolir(v, o)
	o = obra(v, CASA, false)
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, 40.0)
	d = gravar_e_ler(Arquivo.capturar(v))
	w = await ilha(3)
	Pronta.restaurar(w, d)
	conferir(w.oficios.casa == null and w.construcao.obras.size() == 1 and is_equal_approx(w.construcao.obras[0].feito, 40.0), "Em obra volta em obra")
	await fim(w)
	# Estragado.
	for ruim in [{essencia = -1}, {essencia = 2.5}, {essencia = "a"}, {conhecimentos = "a"}, {conhecimentos = [3]}, {marcos = []}, {marcos = {avora = 3}}, {marcos = {avora = [1]}}, {marcos = {3: ["predio"]}}]:
		d = Arquivo.capturar(v)
		d.deus.merge(ruim, true)
		conferir(gravar_e_ler(d).is_empty(), "Recusa %s" % ruim)
	# Outra ilha: a Essência e o saber vão junto, os marcos recomeçam.
	v.cidade.id = "brava-1"
	conferir(v.essencia.cumpridos().is_empty() and v.essencia.sabe(SABER), "Ilha nova começa com os marcos por cumprir e o conhecimento aprendido")
	var tinha: int = v.deus.essencia
	v.essencia.conferir()
	conferir(v.deus.essencia > tinha - 1 and v.deus.marcos.avora.size() == 2, "E não apaga os da primeira")
	await fim(v)

func testar() -> void:
	var casos := ["testar_marcos", "testar_recados", "testar_livro", "testar_encher", "testar_vitoria", "testar_casa", "testar_troca", "testar_porque", "testar_automatico_novo", "testar_automatico", "testar_modelo", "testar_save"]
	var pedidos := OS.get_cmdline_user_args()
	for caso in casos:
		if pedidos.is_empty() or caso.trim_prefix("testar_") in pedidos:
			print("--- ", caso)
			await call(caso)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)
