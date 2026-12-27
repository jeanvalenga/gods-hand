extends SceneTree

# Fase 4 · Rodada 4D: a fome. Sem comida a vila fica lenta aos poucos (75% aos 2 min, 40% aos 5 min), menos o
# agricultor no campo; de noite não piora; volta em até 1 min; uma volta a 1× por crise; ninguém morre; vai no save.
const Arquivo = preload("res://arquivo.gd")
const Campos = preload("res://campos.gd")
const Celeiros = preload("res://celeiros.gd")
const Oficios = preload("res://oficios.gd")
const CAMINHO := "user://fome-teste.save"
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").mapa_de_partida = 4 # a vila que nasce pronta; começar do zero é da comeco_test
	testar.call_deferred()

func ilha(gente := 16):
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	v.mapa = 2
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.cidade.estoque.madeira = 100
	v.cidade.estoque.pedra = 50
	while v.rotinas.moradores.size() < gente:
		v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
	v.ciclo.hora = v.ciclo.INICIO
	return v

func comida(v, qtd: int) -> void:
	v.celeiros.saldo(v.celeiros.inicial).quantidade = qtd

func erguer(v, tipo: String) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(14, 110, 3):
		for i in 24:
			var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.valido:
				c.confirmar()
				return c.obras.back()
	c.cancelar()
	return {}

func soltar(lista: Array) -> void:
	for v in lista:
		v.queue_free()
	await process_frame

func perto_de(a: float, b: float, folga := 0.002) -> bool:
	return absf(a - b) <= folga

func testar() -> void:
	await testar_curva()
	await testar_quem_fica_lento()
	await testar_velocidade()
	await testar_familias()
	await testar_save()
	await testar_dia_sem_comida()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func testar_curva() -> void:
	for par in [[0, 1.0], [60, 0.875], [120, 0.75], [210, 0.575], [300, 0.4], [9999, 0.4]]:
		conferir(perto_de(Celeiros.ritmo_com(par[0]), par[1]), "Aos %d s sem comida, ritmo %.3f" % par)
	var v = await ilha()
	var c = v.celeiros
	comida(v, 1)
	c.comer(60.0)
	conferir(c.total() == 0 and c.fome == 0.0 and not c.crise, "Enquanto há comida, sem fome")
	for i in 120:
		c.comer(1.0)
	conferir(perto_de(c.ritmo(), 0.75) and c.crise, "2 min em zero: 75%")
	v.rotinas.atualizar_painel()
	conferir(not v.rotinas.aviso.visible and tr("FOME_RITMO") % 75 in c.texto_da_cobertura(), "Nada na tela; o detalhe do painel diz o ritmo (%s)" % c.texto_da_cobertura())
	c.comer(0.0)
	conferir(perto_de(c.fome, 120.0), "Em pausa a fome não anda")
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 1.0
	for i in 200:
		c.comer(1.0)
	conferir(perto_de(c.fome, 120.0) and c.alerta() == "acabou", "De noite não piora, e o aviso continua")
	v.ciclo.hora = v.ciclo.INICIO
	for i in 400:
		c.comer(1.0)
	conferir(perto_de(c.ritmo(), 0.4) and c.fome == Celeiros.FOME_MAXIMA, "Mais de 5 min: para em 40%")
	comida(v, 9)
	c.comer(1.0)
	conferir(c.ritmo() < 0.45, "Chegou comida: volta aos poucos")
	comida(v, 9)
	for i in 59:
		c.comer(1.0)
	conferir(is_equal_approx(c.ritmo(), 1.0), "Em 1 min com comida, tudo de volta")
	# De noite também se recupera.
	c.fome = 120.0
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 1.0
	comida(v, 50)
	c.comer(24.0)
	conferir(perto_de(c.fome, 0.0), "De noite, com comida, a fome passa")
	# Mecânica que a ilha introdutória pode deixar para depois.
	v.deus.aprendendo = true
	v.ciclo.hora = v.ciclo.INICIO
	comida(v, 0)
	c.comer(200.0)
	conferir(c.fome == 0.0, "Fome ainda não liberada: a vila não fica lenta")
	v.deus.aprendendo = false
	c.consumindo = false
	c.comer(200.0)
	conferir(c.fome == 0.0, "Consumo desligado nos testes: sem fome")
	await soltar([v])

func testar_quem_fica_lento() -> void:
	var v = await ilha()
	var r = v.rotinas
	var campo_ = erguer(v, "Campo")
	campo_.entregue = campo_.custo.duplicate()
	v.construcao.trabalhar(campo_, campo_.total)
	var campo = v.campos.de(campo_.modelo)
	comida(v, 0)
	v.celeiros.fome = Celeiros.FOME_MAXIMA
	r.ritmo_da_vila = v.celeiros.ritmo()
	var m = r.moradores[5]
	v.oficios.dar(m, Oficios.LENHADOR)
	conferir(perto_de(r.folego(m), 0.4), "Lenhador: 40%")
	v.oficios.dar(m, Oficios.AGRICULTOR)
	conferir(perto_de(r.folego(m), 0.4), "Agricultor à toa ou ajudando em obra: 40%")
	m.campo = campo
	conferir(r.folego(m) == 1.0, "Agricultor no campo: ritmo normal")
	m.campo = null
	v.oficios.dar(m, Oficios.CONSTRUTOR)
	m.socorro = true
	conferir(r.folego(m) == 1.0, "Livre trazendo o trigo do socorro: ritmo normal")
	m.socorro = false
	v.oficios.dar(m, Oficios.AGRICULTOR)
	m.trigo = 9
	conferir(r.folego(m) == 1.0, "Agricultor entregando: ritmo normal")
	m.trigo = 0
	# Andando de verdade, em linha: quanto cada um percorre em 6 s.
	var percursos := {}
	for caso in ["fome", "agricultor", "fugir", "sem_fome"]:
		m.esperar()
		v.oficios.dar(m, Oficios.AGRICULTOR if caso == "agricultor" else Oficios.LENHADOR)
		r.ritmo_da_vila = 1.0 if caso == "sem_fome" else 0.4
		var de: Vector2i = r.perto(Vector2(5, 22))
		var ate: Vector2i = r.perto(Vector2(25, 22))
		m.corpo.position = v.solo_em(Vector3(de.x, 0, de.y))
		m.corpo.show()
		r.ir(m, Vector3(ate.x, 0, ate.y), "fugir" if caso == "fugir" else "buscar")
		if caso == "agricultor":
			m.campo = campo
		var andou := 0.0
		for i in 360:
			if m.caminho.is_empty():
				break
			var antes: Vector2 = r.plano(m.corpo.position)
			r.andar(m, 1.0 / 60)
			andou += antes.distance_to(r.plano(m.corpo.position))
		percursos[caso] = andou
	conferir(percursos.fome > 1.0 and percursos.fome < 0.55 * percursos.sem_fome, "Com fome anda bem menos (%s)" % percursos)
	conferir(perto_de(percursos.agricultor, percursos.sem_fome, 0.4) and percursos.fugir > percursos.sem_fome, "Agricultor no campo e quem foge não ficam lentos")
	m.campo = null
	m.esperar()
	# Obra: o mesmo construtor rende 40%.
	var obra := erguer(v, "Casa")
	obra.entregue = obra.custo.duplicate()
	obra.vazio = true
	v.oficios.dar(m, Oficios.CONSTRUTOR)
	var feitos := []
	for ritmo in [1.0, 0.4]:
		m.obra = obra
		m.estado = "construir"
		m.caminho.clear()
		m.direcao_final = INF
		r.ritmo_da_vila = ritmo
		var antes: float = obra.feito
		for i in 20:
			r.relogio += 0.05
			r.atualizar_morador(m, 0.05, 0.0)
		feitos.append(obra.feito - antes)
	conferir(feitos[0] > 0.0 and perto_de(feitos[1] / feitos[0], 0.4, 0.01), "Obra anda a 40%% (%s)" % [feitos])
	m.esperar()
	# Corte e coleta: cada unidade demora mais. Descanso e reza duram o mesmo.
	m.estado = "trabalhar"
	m.tempo = 2.0
	m.fonte = null
	r.ritmo_da_vila = 0.4
	r.atualizar_morador(m, 1.0, 0.0)
	conferir(perto_de(m.tempo, 1.6), "Corte e coleta a 40%")
	m.estado = "passeio_pausa"
	m.tempo = 2.0
	r.atualizar_morador(m, 1.0, 0.0)
	conferir(perto_de(m.tempo, 1.0), "Pausa e descanso no tempo de sempre")
	await soltar([v])

func testar_velocidade() -> void:
	var v = await ilha()
	var c = v.celeiros
	comida(v, 0)
	v.definir_ritmo(3)
	c.comer(1.0)
	conferir(v.ritmo == 1 and c.crise, "Entrou no vermelho em 3×: volta a 1×")
	v.definir_ritmo(3)
	for i in 60:
		c.comer(1.0)
	conferir(v.ritmo == 3, "O jogador acelera de novo e fica")
	comida(v, 9)
	for i in 200:
		c.comer(1.0)
	conferir(c.total() == 0 and v.ritmo == 3 and c.crise, "Uma entrega pequena que acaba é a mesma crise")
	for m in v.rotinas.moradores:
		v.oficios.dar(m, Oficios.AGRICULTOR)
	for k in 2:
		var o := erguer(v, "Campo")
		o.entregue = o.custo.duplicate()
		v.construcao.trabalhar(o, o.total)
	comida(v, 22)
	c.fome = 0.0
	for i in 6:
		c.comer(1.0)
	conferir(c.alerta() == "" and c.crise, "Aviso apagado com 5 min guardados: ainda é a mesma crise")
	comida(v, 500)
	for i in 61:
		c.comer(1.0)
	conferir(not c.crise and v.ritmo == 3, "Celeiro cheio: a crise acabou")
	comida(v, 0)
	c.comer(1.0)
	conferir(v.ritmo == 1 and c.crise, "Outra crise: volta a 1× de novo")
	v.definir_ritmo(1)
	await soltar([v])

# 4C com a fome: gravidez em andamento segue, nova não começa, e nada na tela muda com a criança secreta.
func testar_familias() -> void:
	var v = await ilha()
	var c = v.celeiros
	var f = v.familias
	comida(v, 0)
	c.fome = Celeiros.FOME_MAXIMA
	var mae = v.rotinas.moradores.filter(func(m): return m.mulher)[0]
	mae.gravida_ate = f.agora() + 10.0
	var antes: int = v.rotinas.moradores.size()
	c.consumindo = true
	for i in 200:
		v._physics_process(0.1)
	conferir(v.rotinas.moradores.size() == antes + 1 and c.total() == 0, "Gravidez em andamento termina sem comida, no tempo de sempre")
	for i in 1200:
		v._physics_process(0.1)
	conferir(v.rotinas.moradores.all(func(m): return m.gravida_ate < 0.0), "Nenhuma gravidez nova sem comida")
	conferir(f.aviso == "", "Com a comida em zero, nenhum aviso de crescimento (%s)" % f.aviso)
	# Só homens: sem casal possível. Com e sem criança secreta a caminho, os textos são os mesmos.
	for m in v.rotinas.moradores:
		if not m.crianca:
			m.mulher = false
			m.par = null
	v.rotinas.atualizar_painel()
	var texto: String = v.rotinas.aviso.text
	f.sem_saida_desde = f.agora() - 1000.0
	f.conferir()
	v.rotinas.atualizar_painel()
	conferir(v.rotinas.aviso.text == texto and f.recado == "", "Bloqueio de nascimentos não muda nada na tela")
	await soltar([v])

func testar_save() -> void:
	var v = await ilha()
	var c = v.celeiros
	conferir(not Arquivo.cidade_do_jogador(Arquivo.capturar(v)).has("fome"), "Sem fome, o save não ganha campo")
	comida(v, 0)
	for i in 150:
		c.comer(1.0)
	conferir(Arquivo.gravar(CAMINHO, Arquivo.capturar(v)), "Grava com fome")
	var lido := Arquivo.ler(CAMINHO)
	var w = await ilha(0)
	conferir(not lido.is_empty() and Arquivo.restaurar(w, lido) and perto_de(w.celeiros.fome, 150.0) and w.celeiros.crise, "Carrega com a mesma fome, na mesma crise")
	w.definir_ritmo(3)
	w.celeiros.comer(1.0)
	conferir(w.ritmo == 3, "Continuar a partida não volta a 1× na mesma crise")
	w.definir_ritmo(1)
	Arquivo.cidade_do_jogador(lido).erase("fome")
	conferir(Arquivo.gravar(CAMINHO, lido) and not Arquivo.ler(CAMINHO).is_empty(), "Save de antes da 4D abre")
	conferir(Arquivo.restaurar(w, lido) and w.celeiros.fome == 0.0 and not w.celeiros.crise, "E começa sem fome")
	for ruim in [1, {}, {tempo = -1.0, crise = true}, {tempo = 301.0, crise = true}, {tempo = NAN, crise = true}, {tempo = 10, crise = true}, {tempo = 10.0, crise = 1}]:
		var d := Arquivo.capturar(v)
		Arquivo.cidade_do_jogador(d).fome = ruim
		Arquivo.gravar(CAMINHO, d)
		conferir(Arquivo.ler(CAMINHO).is_empty(), "Recusa %s" % [ruim])
	await soltar([v, w])

# Critério da rodada: um dia inteiro sem comida não mata nem trava; pôr gente no campo recupera a vila.
func testar_dia_sem_comida() -> void:
	var v = await ilha()
	var r = v.rotinas
	var c = v.celeiros
	comida(v, 0)
	for m in r.moradores:
		if m.oficio == Oficios.AGRICULTOR:
			v.oficios.dar(m, Oficios.CONSTRUTOR)
	var casa := erguer(v, "Casa")
	for i in 12000:
		v._physics_process(0.1)
	conferir(r.moradores.size() >= 16 and perto_de(c.ritmo(), 0.4), "Um dia inteiro sem comida: ninguém morre (%d) e a vila está a %d%%" % [r.moradores.size(), roundi(c.ritmo() * 100)])
	conferir(casa not in v.construcao.obras, "Mesmo com fome a casa ficou pronta")
	for k in 3:
		erguer(v, "Campo")
	for m in r.moradores.filter(func(x): return not x.crianca).slice(0, 6):
		v.oficios.dar(m, Oficios.AGRICULTOR)
	var voltou := -1.0
	for i in 12000:
		v._physics_process(0.1)
		if voltou < 0.0 and c.ritmo() >= 1.0:
			voltou = i / 600.0
	conferir(voltou > 0.0 and c.total() > 0 and c.fome < 60.0, "Pondo gente no campo a vila se recupera sozinha (ritmo inteiro em %.1f min, comida %d)" % [voltou, c.total()])
	await soltar([v])
