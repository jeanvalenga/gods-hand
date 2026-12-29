extends SceneTree

# godot --headless --fixed-fps 60 --path . --script res://tests/animo_test.gd
# Regras da simulação da ideia 29: felicidade, medo e os dois caminhos da casa.
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Opcoes = preload("res://opcoes.gd")
var falhas := 0

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	executar.call_deferred()

func conferir(ok: bool, nome: String) -> void:
	print(nome, " ", ok)
	falhas += int(not ok)

func perto(a: float, b: float, folga := 0.001) -> bool:
	return absf(a - b) <= folga

func ilha():
	var v = load("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	while v.rotinas.moradores.size() < 16:
		v.rotinas.nascer(v.rotinas.casa_com_vaga())
	v.familias.repartir()
	for m in v.rotinas.moradores:
		m.corpo.show()
	return v

func executar() -> void:
	seed(29)
	Opcoes.caminho = "user://teste-animo.cfg"
	Opcoes.valores = {}
	var v = await ilha()
	testar_carinhas(v)
	var a = v.animo
	conferir(perto(a.bem, 30) and perto(a.entre_filhos(240, 360), 240), "Começa protegida")
	a.aproximar(90, 21)
	conferir(perto(a.bem, 60.75) and a.protecao == 0, "Muda de ritmo ao cruzar 60")
	a.aproximar(0, 1)
	conferir(perto(a.bem, 58.75) and a.efeito(a.bem) < 0, "Proteção não volta na queda")
	a.protecao = 1.0
	var salvo = a.dados()
	a.carregar(salvo)
	a.atualizar(1.0)
	conferir(a.protecao == 0, "Tempo restante salvo e encerrado")
	var deus = preload("res://deus.gd").new()
	deus.agir("chuva")
	deus.agir("chuva")
	deus.agir_em_parte("colheita", 0.5)
	deus.carregar(deus.dados())
	conferir(perto(deus.ajuda, 0.25), "Chuva repetida e fração de socorro")
	for i in 110:
		deus.ajudar()
	conferir(deus.ajuda == 10, "Teto do benefício")
	efeitos(v, a)
	contas(v, a)
	medo(v, a)
	await pedra(v, a)
	mao(v, a)
	telas(v, a)
	reforma(v, a)
	await salvar(v, a)
	await salvar_reforma()
	if falhas == 0:
		print("TUDO OK")
	quit(mini(falhas, 1))

func por(a, feliz: float, medo_: float) -> void:
	a.medo = medo_
	a.bem = feliz + a.n.tira * medo_ / 100.0
	a.fazer_contas()

func efeitos(v, a) -> void:
	por(a, 60, 0)
	conferir(perto(a.ritmo, 1) and perto(a.ritmo_da_obra, 1) and perto(a.ritmo_da_fe, 1) and perto(a.entre_filhos(240, 360), 240), "No neutro, a vila de hoje, nada muda")
	por(a, 100, 0)
	conferir(perto(a.ritmo, 1.05) and perto(a.ritmo_da_obra, 1.05) and perto(a.ritmo_da_fe, 1.15) and perto(a.entre_filhos(240, 360), 120), "Feliz: 5% de trabalho e obra, 15% de fé, 20% menos de um parto ao outro (600 pra 480 s)")
	por(a, 0, 0)
	conferir(perto(a.ritmo, 0.95) and perto(a.ritmo_da_fe, 0.85) and perto(a.entre_filhos(240, 360), 360), "Infeliz: o contrário")
	por(a, 60, 100)
	conferir(perto(a.ritmo, 1.10) and perto(a.ritmo_da_obra, 1.20) and perto(a.ritmo_da_fe, 1.15), "Com medo: 10% de trabalho, 20% de obra e 15% de fé")
	var m = v.rotinas.moradores[0]
	conferir(perto(v.rotinas.folego_na_obra(m) / v.rotinas.folego(m), 1.2 / 1.1), "Quem constrói recebe só os 20%")
	# Fome, sono e felicidade juntos não furam os 40%.
	var da_vila: float = v.rotinas.ritmo_da_vila
	var oficio: String = m.oficio
	m.oficio = "construtor"
	v.rotinas.ritmo_da_vila = 0.4
	por(a, 0, 0)
	conferir(perto(v.rotinas.folego(m), 0.4) and perto(v.rotinas.folego_na_obra(m), 0.4), "Infeliz e com fome: para nos 40%%, andando e na obra (%.4f)" % v.rotinas.folego(m))
	por(a, 100, 100)
	conferir(v.rotinas.folego_na_obra(m) > 0.4, "O bônus ainda ajuda quem está no piso")
	v.rotinas.ritmo_da_vila = da_vila
	m.oficio = oficio
	por(a, 100, 100)
	conferir(perto(a.ritmo_da_fe, 1.15), "A fé dos dois não se soma")
	a.bem = 80.0
	var antes: float = a.entre_filhos(240, 360)
	a.medo = 100.0
	conferir(perto(a.entre_filhos(240, 360), antes) and perto(a.felicidade(), 50.0), "O medo tira 30 de felicidade e nada dos nascimentos")

func contas(v, a) -> void:
	# Isolar a contribuição da cama mesmo na vila de teste com poço.
	var vizinhanca = v.vizinhanca
	v.vizinhanca = preload("res://vizinhanca.gd").new()
	por(a, 50, 0)
	for m in v.rotinas.moradores:
		m.cansaco = 0.0
		m.sono_em = v.ciclo.simulado
	v.celeiros.saldo(v.celeiros.locais.keys()[0]).quantidade = 200
	conferir(perto(a.media(), 60.0), "Vila bem cuidada em casa inicial: 60 (%.0f)" % a.media())
	a.falta = 1.0
	a.atualizar(1.0)
	conferir(a.bem > 50.0 and a.bem < 50.2, "Muda devagar, sem salto")
	v.rotinas.moradores[0].casa = null
	conferir(perto(a.media(), 60.0 - 20.0 / 16), "Um sem cama pesa só a parte dele")
	v.rotinas.moradores[0].casa = v.rotinas.moradores[1].casa
	v.celeiros.saldo(v.celeiros.locais.keys()[0]).quantidade = 0
	conferir(perto(a.media(), 35.0), "Sem comida: 35")
	v.celeiros.saldo(v.celeiros.locais.keys()[0]).quantidade = 200
	v.vizinhanca = vizinhanca

func medo(v, a) -> void:
	por(a, 60, 0)
	a.vezes.clear()
	var m = v.rotinas.moradores[0]
	m.corpo.show()
	var p: Vector3 = m.corpo.position
	var ganhos := []
	var alin: int = v.deus.alinhamento
	for i in 3:
		ganhos.append(a.assustar("pedra_perto", p))
	conferir(perto(ganhos[0], 10) and perto(ganhos[1], 8.5) and perto(ganhos[2], 7.225), "Repetir assusta menos: %s" % [ganhos])
	conferir(a.assustar("pedra_perto", p + Vector3(0, 0, 500)) == 0.0, "O que ninguém vê não assusta")
	conferir(v.deus.alinhamento == alin, "Assustar, na hora, não mexe no alinhamento")
	a.medo = 100.0
	for i in 1500:
		a.atualizar(1.0)
	conferir(perto(a.medo, 0.0, 0.01) and a.vezes.is_empty(), "Some sozinho em 25 min, e a repetição é esquecida")
	por(a, 60, 0)
	m.corpo.position = v.poco.global_position + Vector3(3, 0, 0)
	var c = v.construcao
	v.construcao.demolicao.demolir({predio = v.poco, obra = v.construcao.demolicao.obra_de(v.poco)})
	conferir(a.medo == 0.0, "Demolir o poço, que é de graça, não assusta")
	var casa: Node3D = c.casas_em_ordem()[6]
	m.corpo.position = casa.global_position + Vector3(5, 0, 0)
	v.construcao.demolicao.demolir({predio = casa, obra = v.construcao.demolicao.obra_de(casa)})
	conferir(perto(a.medo, 12.5), "Demolir uma casa vale pelo custo: %.1f" % a.medo)

	# Totem: o primeiro assusta; derrubar e refazer o mesmo, não.
	por(a, 60, 0)
	for vez in 2:
		c.selecionar("Totem")
		for i in 400:
			var q = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, i * 0.5) * (14 + i * 0.2))
			if q != null:
				c.atualizar(q)
				if c.local_livre:
					break
		c.confirmar()
		var o: Dictionary = c.obras.back()
		m.corpo.position = o.alvo + Vector3(4, 0, 0)
		o.entregue = o.custo.duplicate()
		c.trabalhar(o, o.total)
		conferir(perto(a.medo, 30.0), "Totem %d: medo em %.0f" % [vez + 1, a.medo])
		c.demolicao.demolir({predio = o.modelo, obra = o})
	conferir(perto(a.medo, 30.0), "Derrubar o totem não assusta")

func voar(v, n: Node3D) -> void:
	for i in 900:
		if not is_instance_valid(n) or n not in v.voos:
			return
		await physics_frame
		v.tempo += 1.0 / 60
		v.atualizar_voos(1.0 / 60)
		v.arvores.atualizar(1.0 / 60)

# Com a física de verdade: jogada perto assusta uma vez; solta devagar, não.
func pedra(v, a) -> void:
	por(a, 60, 0)
	a.vezes.clear()
	var n: Node3D = v.rotinas.reservas.keys().filter(func(x): return x.scene_file_path.ends_with("/pedra.glb"))[0]
	var chao: Vector3 = v.solo_em(Vector3(-30, 0, 60))
	for m in v.rotinas.moradores:
		m.corpo.position = chao + Vector3(0, 0, -200)
	var m = v.rotinas.moradores[0]
	m.corpo.position = v.solo_em(chao + Vector3(12, 0, 8))
	v.arvores.esquecer(n)
	n.position = chao + Vector3.UP * 1.2
	v.voos[n] = Vector3.ZERO
	await voar(v, n)
	conferir(a.medo == 0.0, "Pedra solta devagar não assusta")
	v.arvores.esquecer(n)
	n.position = chao + Vector3.UP * 1.5
	v.voos[n] = Vector3(18, 9, 0)
	await voar(v, n)
	conferir(perto(a.medo, 10.0), "Pedra jogada perto assusta uma vez: %.1f" % a.medo)

# Quem está à toa corre da mão; quem trabalha só se encolhe e treme.
func mao(v, a) -> void:
	var r = v.rotinas
	var m = r.moradores.filter(func(x): return not x.crianca and x.gravida_ate < 0.0)[0]
	for x in r.moradores:
		x.esperar()
		x.corre_em = INF if x != m else 0.0
	m.corpo.position = v.solo_em(v.patio_da_vila())
	var onde: Vector3 = m.corpo.position
	v.mao.mao.visible = true
	v.mao.ponto = onde + Vector3(1, 0, 0)
	por(a, 60, 40)
	a.olhada = 0.0
	a.correr_da_mao(0.1)
	conferir(m.estado == "espera" and a.susto_em(onde) > 0.0 and a.susto_em(onde + Vector3(20, 0, 0)) == 0.0, "Com medo 40 treme perto da mão, sem correr")
	por(a, 60, 20)
	conferir(a.susto_em(onde) == 0.0, "Com medo 20 nem liga")
	por(a, 60, 90)
	m.carga = 1
	a.olhada = 0.0
	a.correr_da_mao(0.1)
	conferir(m.estado == "espera", "Quem leva carga fica no serviço")
	m.carga = 0
	v.mao.mao.visible = false
	a.olhada = 0.0
	a.correr_da_mao(0.1)
	conferir(m.estado == "espera" and a.susto_em(onde) == 0.0, "Mão escondida não assusta")
	v.mao.mao.visible = true
	# O alcance é redondo (GPTÉCO, 28 dez): 3,39 m na diagonal são 2,4 em cada eixo.
	v.mao.ponto = onde + Vector3(1, 0, 1).normalized() * 3.39
	a.olhada = 0.0
	a.correr_da_mao(0.1)
	conferir(m.estado == "espera", "A 3,39 m na diagonal não corre")
	v.mao.ponto = onde + Vector3(1, 0, 1).normalized() * 2.4
	a.olhada = 0.0
	a.correr_da_mao(0.1)
	conferir(m.estado == "fugir", "A 2,4 m na diagonal corre")
	m.esperar()
	m.corre_em = 0.0
	m.corpo.position = onde
	v.mao.ponto = onde + Vector3(1, 0, 0)
	a.olhada = 0.0
	a.correr_da_mao(0.1)
	conferir(m.estado == "fugir", "Com medo 90, quem está à toa corre")
	for i in 40:
		r.atualizar_morador(m, 0.1, 100.0)
	conferir(m.estado != "fugir" and m.corpo.position.distance_to(onde) > 3.0 and m.corpo.position.distance_to(v.mao.ponto) > m.corpo.position.distance_to(onde) - 0.5, "Para mais longe dela (%.1f m) e volta à rotina" % m.corpo.position.distance_to(onde))
	v.mao.ponto = m.corpo.position
	m.esperar()
	a.olhada = 0.0
	a.correr_da_mao(0.1)
	conferir(m.estado == "espera", "E não corre outra vez logo em seguida")
	v.mao.mao.visible = false
	for x in r.moradores:
		x.corre_em = 0.0

func telas(v, a) -> void:
	por(a, 47, 62)
	v.oficios.painel.abrir()
	var d: Dictionary = v.oficios.painel.dados
	conferir(d.felicidade.text == "47%" and d.medo.text == "62%" and d.medo.get_parent().tooltip_text != "MURAL_DICA_MEDO", "O mural mostra os dois (%s e %s)" % [d.felicidade.text, d.medo.text])
	por(a, 60, 0)
	var c = v.construcao
	var p = v.melhoria
	var casa: Node3D = c.casas_em_ordem()[4]
	v.alvo = casa.position
	v.atualizar_camera()
	p.abrir_da(casa)
	p.mostrar(casa)
	p.acompanhar(true)
	conferir(not p.aberto() and not p.no_alto.visible, "Sem aprender nenhum caminho no Livro, a casa não oferece Melhorar")
	var vistas := func(): return p.caixa.find_children("Opcao_*", "HBoxContainer", true, false).filter(func(l): return l.visible).map(func(l): return l.name)
	v.deus.conhecimentos.append("confortavel")
	p.abrir_da(casa)
	conferir(p.aberto() and vistas.call() == [&"Opcao_confortavel"], "Com um só aprendido, só ele aparece %s" % [vistas.call()])
	p.escolher("popular")
	conferir(not p.aberto() and c.reforma_de(casa).is_empty(), "E o outro não começa")
	v.deus.conhecimentos.append("popular")
	p.fechar()
	p.acompanhar(true)
	conferir(not p.no_alto.visible, "Sem clicar, o botão Melhorar não aparece")
	p.mostrar(casa)
	p.acompanhar(true)
	conferir(p.no_alto.visible, "O clique curto mostra o botão em cima da casa")
	p.acompanhar(false)
	p.acompanhar(true)
	conferir(not p.no_alto.visible, "Com algo na mão, some na hora e não volta sozinho")
	Opcoes.definir("confirmar_melhoria_casa", false)
	p.mostrar(casa)
	p.no_alto.pressed.emit()
	conferir(p.aberto() and not p.sem_perguntar.visible and c.reforma_de(casa).is_empty(), "Com os dois caminhos aprendidos, sempre pergunta")
	p.fechar()
	v.deus.conhecimentos.erase("popular")
	var outra: Node3D = c.casas_em_ordem()[3]
	Opcoes.definir("confirmar_melhoria_casa", true)
	p.mostrar(outra)
	p.no_alto.pressed.emit()
	conferir(p.aberto() and p.sem_perguntar.visible and not p.sem_perguntar.button_pressed, "Com um só, o painel oferece não perguntar novamente")
	p.sem_perguntar.button_pressed = true
	p.fechar()
	conferir(Opcoes.valor("confirmar_melhoria_casa"), "Fechar sem escolher não muda nada")
	p.mostrar(outra)
	p.no_alto.pressed.emit()
	p.sem_perguntar.button_pressed = true
	p.escolher("confortavel")
	var terceira: Node3D = c.casas_em_ordem()[2]
	conferir(not Opcoes.valor("confirmar_melhoria_casa") and Opcoes.valor("confirmar_melhoria_armazem"), "Marcado: vale só pra casa")
	p.mostrar(terceira)
	p.no_alto.pressed.emit()
	conferir(not p.aberto() and c.reforma_de(terceira).get("reforma") == "confortavel", "Na próxima casa o botão já faz a melhoria")
	for n in [outra, terceira]:
		c.parar_reforma(c.reforma_de(n))
	Opcoes.definir("confirmar_melhoria_casa", true)
	v.deus.conhecimentos.append("popular")
	p.abrir_da(casa)
	conferir(p.aberto() and not v.oficios.painel.aberto() and vistas.call().size() == 2, "O painel abre com os dois caminhos e fecha o mural")
	p.escolher("popular")
	conferir(not p.aberto() and c.reforma_de(casa).get("reforma") == "popular", "Escolher começa a reforma")
	p.abrir_da(casa)
	p.mostrar(casa)
	p.acompanhar(true)
	conferir(not p.aberto() and is_same(p.da_obra, c.reforma_de(casa)) and p.no_alto.text == tr("PRIORIDADE_POR"), "Em reforma, não oferece melhorar de novo: só priorizar")
	p.esconder()
	var o: Dictionary = c.reforma_de(casa)
	o.entregue = o.custo.duplicate()
	c.conferir(o)
	conferir(o.placa.get_node("FaltaMadeira").text == "Virando casa popular", "A placa diz no que ela está virando")
	c.trabalhar(o, o.total)
	conferir(altura(casa) > 3.3 and altura(casa) < 3.6 and v.ceu.janelas_de(v.ceu.modelo_da_casa(casa).mesh) != null, "A casa ganha o modelo da popular (%.2f m), com janela que acende" % altura(casa))
	conferir(v.rotinas.texto_ocupacao(casa).begins_with("Casa popular") and v.rotinas.texto_ocupacao(casa).contains("/8"), "Pronta: %s" % v.rotinas.texto_ocupacao(casa))
	p.abrir_da(casa)
	conferir(not p.aberto(), "Casa melhorada não escolhe de novo")
	p.abrir_da(c.casas_em_ordem()[0])
	p.alvo = null
	p.conferir()
	conferir(not p.aberto(), "Se a casa some, o painel fecha")
	# As contas de reforma() e salvar() partem da casa inicial.
	c.por_nivel(casa, "")
	casa.remove_meta("nivel")

func altura(casa: Node3D) -> float:
	var r := AABB()
	for parte: MeshInstance3D in casa.get_node("Visual").find_children("*", "MeshInstance3D", true, false):
		r = r.merge(casa.global_transform.affine_inverse() * parte.global_transform * parte.mesh.get_aabb())
	return r.end.y * casa.scale.y

func reforma(v, a) -> void:
	var c = v.construcao
	var casas: Array = c.casas_em_ordem()
	var cabem: int = c.capacidade()
	var moram: int = v.rotinas.ocupacao(casas[0])
	c.reformar(casas[0], "popular")
	var o: Dictionary = c.obras.back()
	conferir(o.has("reforma") and v.rotinas.vagas_de(casas[0]) == 5 and v.rotinas.ocupacao(casas[0]) == moram, "Em reforma, segue com 5 vagas e com os moradores dentro")
	conferir(andaimes_certos(v, 1) and o.andaime.get_parent() == v and not o.andaime.find_children("*", "CollisionObject3D", true, false), "Com andaime em volta dela, sem colisão")
	conferir(o.andaime.get_children().all(func(p): return p.position.z < 0 or absf(p.position.x) > 1.0), "E sem poste na frente da porta")
	c.trabalhar(o, 100.0)
	conferir(o.feito == 0.0, "Sem material não anda")
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total)
	conferir(o not in c.obras and v.rotinas.vagas_de(casas[0]) == 8 and c.capacidade() == cabem + 3, "Popular: 8 vagas")
	conferir(andaimes_certos(v, 0), "Pronta, o andaime sai")
	c.reformar(casas[0], "confortavel")
	conferir(c.obras.is_empty(), "Um caminho por casa")
	c.reformar(casas[1], "confortavel")
	o = c.obras.back()
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total)
	conferir(v.rotinas.vagas_de(casas[1]) == 5 and perto(c.conforto_de(casas[1]), 15) and perto(c.conforto_de(casas[0]), -10), "Confortável: 5 vagas e +15; popular: -10")
	var melhor: Dictionary = c.demolicao.recuperavel({predio = casas[1], obra = c.demolicao.obra_de(casas[1])})
	conferir(melhor == {madeira = 7, pedra = 3}, "Demolir a confortável devolve metade da casa e da melhoria %s" % melhor)
	c.reformar(casas[2], "popular")
	v.construcao.demolicao.demolir({predio = casas[2], obra = v.construcao.demolicao.obra_de(casas[2])})
	conferir(c.obras.is_empty() and casas[2] not in c.prontos, "Demolir no meio da reforma leva a obra junto")
	conferir(andaimes_certos(v, 0), "E o andaime também")
	c.reformar(casas[3], "confortavel")
	o = c.obras.back()
	o.entregue = o.custo.duplicate()
	var a_casa := {predio = casas[3], obra = c.demolicao.obra_de(casas[3])}
	var inteira: Dictionary = c.demolicao.recuperavel(a_casa)
	c.trabalhar(o, 20.0)
	var metade: Dictionary = c.demolicao.recuperavel(a_casa)
	c.parar_reforma(o)
	conferir(andaimes_certos(v, 0), "Cancelar tira o andaime")
	var sem: Dictionary = c.demolicao.recuperavel(a_casa)
	conferir([inteira.madeira - sem.madeira, inteira.pedra - sem.pedra] == [4, 6] and [metade.madeira - sem.madeira, metade.pedra - sem.pedra] == [3, 5], "Demolir devolve o material da reforma: tudo antes de começar, 3 e 5 na metade")

func salvar(v, a) -> void:
	por(a, 40, 33)
	a.vezes = {fogo = 1.5}
	v.construcao.reformar(v.construcao.casas_em_ordem()[2], "popular")
	var caminho := "user://animo_test.save"
	Arquivo.gravar(caminho, Arquivo.capturar(v))
	var bem: float = a.bem
	v.queue_free()
	await process_frame
	var dados := Arquivo.ler(caminho)
	conferir(not dados.is_empty(), "O save com reforma no meio abre")
	var w = load("res://avora.tscn").instantiate()
	w.praca_salva = Arquivo.praca_de(dados)
	root.add_child(w)
	w.set_physics_process(false)
	await physics_frame
	await physics_frame
	w.rotinas.preparar_mapa()
	Arquivo.restaurar(w, dados)
	var niveis: Array = w.construcao.casas_em_ordem().map(func(p): return p.get_meta("nivel", ""))
	conferir(perto(w.animo.medo, 33) and perto(w.animo.bem, bem) and perto(w.animo.vezes.fogo, 1.5), "Medo, felicidade e repetição voltam")
	conferir(niveis.count("popular") == 1 and niveis.count("confortavel") == 1, "As casas melhoradas voltam %s" % [niveis])
	conferir(w.construcao.casas_em_ordem().slice(0, 3).map(func(casa): return snappedf(altura(casa), 0.1))[0] > 3.3, "Com o modelo delas")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	w.queue_free()
	await process_frame

# Fecha a ilha e abre de novo pelo arquivo, como o jogo.
func reabrir(v):
	var caminho := "user://animo_reforma.save"
	conferir(Arquivo.gravar(caminho, Arquivo.capturar(v)), "Grava")
	v.queue_free()
	await process_frame
	var dados := Arquivo.ler(caminho)
	conferir(not dados.is_empty(), "E o save abre")
	var w = load("res://avora.tscn").instantiate()
	w.praca_salva = Arquivo.praca_de(dados)
	root.add_child(w)
	w.set_physics_process(false)
	w.som.button_pressed = true
	await physics_frame
	await physics_frame
	w.rotinas.preparar_mapa()
	conferir(Arquivo.restaurar(w, dados), "A ilha volta")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	return w

func reformas(v) -> Array:
	return v.construcao.obras.filter(func(o): return o.has("reforma"))

# Um andaime por reforma, no lugar e no giro da casa dela, e nenhum sobrando.
func andaimes_certos(v, quantos: int) -> bool:
	var na_ilha: Array = v.get_children().filter(func(n): return n.name.begins_with("Andaime") and not n.is_queued_for_deletion())
	return na_ilha.size() == quantos and reformas(v).size() == quantos and reformas(v).all(func(o):
		return o.andaime in na_ilha and o.andaime.global_position.is_equal_approx(o.modelo.global_position) and is_equal_approx(o.andaime.rotation.y, o.modelo.rotation.y))

# Tudo que existe de madeira e pedra: guardado, no chão, nas costas e já entregue pra reforma.
func material(v) -> Array:
	var soma := [v.armazens.total("madeira"), v.armazens.total("pedra")]
	for s in v.lenha.pilhas.values():
		if s.tipo != "trigo":
			soma[int(s.tipo == "pedra")] += s.quantidade
	for m in v.rotinas.moradores:
		if m.frete.get("retirado", false):
			soma[int(m.frete.tipo == "pedra")] += m.frete.qtd
		soma[int(m.material == "pedra")] += m.madeira
	for o in reformas(v):
		soma[0] += o.entregue.madeira
		soma[1] += o.entregue.pedra
	return soma

func reservado(v) -> int:
	return v.armazens.saldo(Pronta.armazem(v), "madeira").reservado + v.armazens.saldo(Pronta.armazem(v), "pedra").reservado

func retrato(v) -> Array:
	var casas: Array = v.construcao.casas_em_ordem()
	return reformas(v).map(func(o): return [casas.find(o.modelo), o.reforma, snappedf(o.feito, 0.01), o.entregue])

func fretes(v, retirado: bool) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.obra.has("reforma") and not m.frete.is_empty() and m.frete.retirado == retirado) \
		.map(func(m): return [m.frete.tipo, m.frete.qtd, v.construcao.casas_em_ordem().find(m.obra.modelo)])

func salvar_reforma() -> void:
	var v = await ilha()
	v.mata.frutas.clear()
	Pronta.guardar(v, 30, 30)
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor" if v.rotinas.moradores.find(m) < 6 else "")
	# Aos 20 de 40 s, com tudo entregue (o caso do GPTÉCO), e outra com parte do material.
	var casas: Array = v.construcao.casas_em_ordem()
	v.construcao.reformar(casas[0], "confortavel")
	v.construcao.obras.back().entregue = {madeira = 4, pedra = 6}
	v.construcao.trabalhar(v.construcao.obras.back(), 20.0)
	v.construcao.reformar(casas[1], "popular")
	v.construcao.obras.back().entregue = {madeira = 1, pedra = 0}
	var antes := retrato(v)
	var havia := material(v)
	v = await reabrir(v)
	conferir(retrato(v) == antes and material(v) == havia, "A reforma volta com o tempo e o material %s %s" % [retrato(v), material(v)])
	conferir(andaimes_certos(v, 2), "Cada casa volta com o seu andaime")
	for o in reformas(v):
		v.construcao.parar_reforma(o)
	# Agora com gente: salva com o material só reservado e depois com ele nas costas.
	v.mata.frutas.clear()
	v.construcao.reformar(v.construcao.casas_em_ordem()[2], "confortavel")
	for retirado in [false, true]:
		var passos := 0
		while fretes(v, retirado).is_empty() and passos < 3000:
			v._physics_process(0.1)
			passos += 1
		antes = [retrato(v), fretes(v, false), fretes(v, true), reservado(v)]
		havia = material(v)
		conferir(not fretes(v, retirado).is_empty(), "Construtor com o material %s" % ("nas costas" if retirado else "reservado"))
		v = await reabrir(v)
		v.mata.frutas.clear()
		conferir([retrato(v), fretes(v, false), fretes(v, true), reservado(v)] == antes and material(v) == havia, "Salvar assim não perde nem dobra nada %s %s" % [antes, havia])
	var passos := 0
	while not reformas(v).is_empty() and passos < 6000:
		v._physics_process(0.1)
		passos += 1
	conferir(v.construcao.casas_em_ordem()[2].get_meta("nivel", "") == "confortavel", "E os construtores terminam a reforma (%d s)" % (passos / 10))
	# Demolir na pausa, com o construtor a caminho: ninguém pode ficar preso a uma reforma que não existe mais.
	v.mata.frutas.clear()
	var a_casa: Node3D = v.construcao.casas_em_ordem()[3]
	v.construcao.reformar(a_casa, "confortavel")
	passos = 0
	while fretes(v, true).is_empty() and passos < 3000:
		v._physics_process(0.1)
		passos += 1
	conferir(not fretes(v, true).is_empty(), "Construtor levando material pra casa que vai cair")
	havia = material(v)
	v.construcao.demolicao.demolir({predio = a_casa, obra = v.construcao.demolicao.obra_de(a_casa)})
	conferir(v.rotinas.moradores.all(func(m): return m.obra.is_empty() or m.obra in v.construcao.obras) and reservado(v) == 0, "Demolida, a equipe larga a reforma e a reserva")
	v = await reabrir(v)
	conferir(reformas(v).is_empty() and material(v)[0] >= havia[0], "O material fica no chão %s %s" % [havia, material(v)])
	# Save estragado não abre.
	var A = preload("res://animo.gd")
	var certo := {medo = 3.0, bem = 60.0, vezes = {fogo = 1.5}, totens = 1}
	conferir(A.valido(certo) and A.valido(v.animo.dados()) and [{medo = NAN}, {medo = 101.0}, {bem = 1e9}, {bem = "a"}, {vezes = {fogo = "a"}}, {vezes = {nada = 1.0}}, {vezes = null}, {totens = -1}].all(func(troca):
		return not A.valido(certo.merged(troca, true))) and not A.valido(null), "Medo e felicidade estragados no save são recusados")
	var boa := {tipo = "Casa", feito = 9.0, total = 9.0, reforma = {nivel = "popular", feito = 3.0, entregue = {madeira = 4, pedra = 0}}}
	var C = preload("res://construcao.gd")
	var ruins := [{nivel = "palacio"}, {feito = 30.0}, {feito = NAN}, {entregue = {madeira = 5, pedra = 0}}, {entregue = {madeira = 1}}].map(func(troca):
		var d := boa.duplicate(true)
		d.reforma.merge(troca, true)
		return d)
	conferir(C.nivel_valido(boa) and ruins.all(func(d): return not C.nivel_valido(d)) and not C.nivel_valido({tipo = "Templo", feito = 1, total = 1, nivel = "popular"}), "Reforma estragada no save é recusada")
	carinha_em_obra(v)
	v.queue_free()
	await process_frame

func testar_carinhas(v) -> void:
	var car = v.carinhas
	conferir([29.4,29.5,49,50,69,70,84,85].map(func(x): return car.humor(x)) == [0,1,1,2,2,3,3,4], "Faixas com arredondamento do mural")
	conferir([-6,-5,-1,0,1,5,6].map(func(x): return car.efeito(x)) == [0,1,1,2,3,3,4], "Diferença do molde")
	v.oficios.painel.alternar()
	car.atualizar(v)
	var ocupadas := {}
	for m in v.rotinas.moradores:
		if m.casa:
			ocupadas[m.casa.get_parent().position] = true
	conferir(car.pontos.size() == ocupadas.size() and car.pontos.has_all(ocupadas.keys()), "Mural só nas casas ocupadas")
	v.oficios.painel.fechar()
	car.atualizar(v)
	conferir(car.pontos.is_empty(), "Fecha sem sobra")

# Com o molde na mão, a casa em obra também mostra a carinha, e a conta segue a obra que nasce, some ou fica pronta.
func carinha_em_obra(v) -> void:
	var c = v.construcao
	var car = v.carinhas
	var z = v.vizinhanca
	var por_casa := func():
		c.selecionar("Casa")
		for i in 400:
			var q = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, i * 0.5) * (14 + i * 0.2))
			if q != null:
				c.atualizar(q)
				if c.local_livre:
					break
		c.confirmar()
		return c.obras.back()
	var segurar := func(o: Dictionary):
		c.selecionar("Totem")
		c.molde.position = o.modelo.position + Vector3(4, 0, 0)
		c.molde.show()
		car.atualizar(v)
	var o: Dictionary = por_casa.call()
	var p: Vector3 = o.modelo.position
	segurar.call(o)
	conferir(car.pontos.get(p) == 0 and p in car.fracas and o.modelo not in z.casas, "A casa em obra reclama do totem, sem entrar no conforto")
	var reformada: Node3D = c.casas_em_ordem()[0]
	c.reformar(reformada, "popular")
	car.atualizar(v)
	conferir(not c.reforma_de(reformada).is_empty() and car.obras == {Casa = [p]}, "Casa em reforma segue como casa pronta")
	# Some com o molde parado na mão.
	c.demolicao.demolir_obra(o, {})
	car.atualizar(v)
	conferir(not car.pontos.has(p) and car.obras.is_empty(), "Obra cancelada: a carinha some")
	c.cancelar()
	car.atualizar(v)
	conferir(car.pontos.is_empty(), "Sem molde, sem carinha")
	o = por_casa.call()
	p = o.modelo.position
	segurar.call(o)
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total)
	car.atualizar(v)
	conferir(car.pontos.get(p) == 0 and car.obras.is_empty(), "Casa pronta: a mesma carinha, já cheia")
	c.cancelar()
	motivo_da_carinha(v)
	o = por_casa.call()
	v.oficios.painel.alternar()
	car.atualizar(v)
	conferir(car.modo == "painel" and not car.pontos.has(o.modelo.position), "O Mural ignora a casa em obra")
	v.oficios.painel.fechar()
	car.atualizar(v)

# Casa na mão: a obra entra na conta como pronta, e cada prédio que pesa mostra a carinha dele.
func motivo_da_carinha(v) -> void:
	var car = v.carinhas
	var c = v.construcao
	var z = v.vizinhanca
	var antes: Array = c.obras.duplicate()
	var locais: Dictionary = z.locais
	z.locais = {}
	c.obras.clear()
	var p := Vector3(400, 0, 400)
	var nos := {}
	var por_em := func(tipo: String, x: float, em_obra: bool) -> Node3D:
		var n := Node3D.new()
		nos[n] = tipo
		n.position = p + Vector3(x, 0, 0)
		if em_obra:
			c.obras.append({tipo = tipo, modelo = n})
		else:
			z.registrar(n, tipo)
		return n
	c.selecionar("Casa")
	c.molde.position = p
	c.molde.show()
	var recanto: Node3D = por_em.call("Recanto do Tutu", 10.0, true)
	car.atualizar(v)
	conferir(car.pontos == {p: 3, recanto.position: 3} and car.fracas.size() == 2 and z.saldo(Vector2(400, 400), false) == 0, "Recanto em obra: a casa vai gostar, e só na prévia")
	c.obras.clear()
	z.registrar(recanto, "Recanto do Tutu")
	car.atualizar(v)
	conferir(car.pontos == {p: 3, recanto.position: 3} and car.fracas.is_empty(), "Recanto pronto: as duas cheias")
	var pedreira: Node3D = por_em.call("Pedreira", -15.0, false)
	por_em.call("Creche", 5.0, false)
	por_em.call("Totem", 19.0, false)
	car.atualizar(v)
	conferir(car.pontos == {p: 1, recanto.position: 3, pedreira.position: 0}, "Pedreira de cara feia; creche e totem longe não entram")
	var perto_: Node3D = por_em.call("Santuário", 8.0, false)
	por_em.call("Santuário", 12.0, false)
	por_em.call("Santuário", 4.0, true)
	car.atualizar(v)
	conferir(car.pontos == {p: 3, recanto.position: 3, pedreira.position: 0, perto_.position: 4} and car.fracas.is_empty(), "Um por tipo, o pronto mais perto; a obra repetida não pesa")
	z.locais = {}
	conferir(z.diferenca(Vector2.ZERO, false, "Santuário", Vector2.ZERO) == 6 and z.diferenca(Vector2.ZERO, false, "Santuário", Vector2.ZERO, {"Santuário": [Vector3(5, 0, 0)]}) == 0, "Outro igual já em obra perto: o segundo não promete nada")
	c.cancelar()
	for n in nos:
		n.free()
	c.obras.assign(antes)
	z.locais = locais
	z.mudou()
	car.atualizar(v)
