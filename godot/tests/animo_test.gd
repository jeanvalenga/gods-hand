extends SceneTree

# godot --headless --fixed-fps 60 --path . --script res://tests/animo_test.gd
# Regras da simulação da ideia 29: felicidade, medo e os dois caminhos da casa.
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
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
	var v = await ilha()
	var a = v.animo
	efeitos(v, a)
	contas(v, a)
	medo(v, a)
	await pedra(v, a)
	reforma(v, a)
	await salvar(v, a)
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
	por(a, 100, 100)
	conferir(perto(a.ritmo_da_fe, 1.15), "A fé dos dois não se soma")
	a.bem = 80.0
	var antes: float = a.entre_filhos(240, 360)
	a.medo = 100.0
	conferir(perto(a.entre_filhos(240, 360), antes) and perto(a.felicidade(), 50.0), "O medo tira 30 de felicidade e nada dos nascimentos")

func contas(v, a) -> void:
	por(a, 50, 0)
	for m in v.rotinas.moradores:
		m.cansaco = 0.0
		m.sono_em = v.ciclo.simulado
	v.celeiros.saldo(v.celeiros.locais.keys()[0]).quantidade = 200
	conferir(perto(a.media(), 60.0), "Vila bem cuidada em casa inicial: 60 (%.0f)" % a.media())
	a.falta = 0.0
	a.atualizar(1.0)
	conferir(a.bem > 50.0 and a.bem < 50.2, "Muda devagar, sem salto")
	v.rotinas.moradores[0].casa = null
	conferir(perto(a.media(), 60.0 - 20.0 / 16), "Um sem cama pesa só a parte dele")
	v.rotinas.moradores[0].casa = v.rotinas.moradores[1].casa
	v.celeiros.saldo(v.celeiros.locais.keys()[0]).quantidade = 0
	conferir(perto(a.media(), 35.0), "Sem comida: 35")
	v.celeiros.saldo(v.celeiros.locais.keys()[0]).quantidade = 200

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
	conferir(v.deus.alinhamento == alin, "Medo não mexe no alinhamento")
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

func reforma(v, a) -> void:
	var c = v.construcao
	var casas: Array = c.casas_em_ordem()
	var cabem: int = c.capacidade()
	var moram: int = v.rotinas.ocupacao(casas[0])
	c.reformar(casas[0], "popular")
	var o: Dictionary = c.obras.back()
	conferir(o.has("reforma") and v.rotinas.vagas_de(casas[0]) == 5 and v.rotinas.ocupacao(casas[0]) == moram, "Em reforma, segue com 5 vagas e com os moradores dentro")
	c.trabalhar(o, 100.0)
	conferir(o.feito == 0.0, "Sem material não anda")
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total)
	conferir(o not in c.obras and v.rotinas.vagas_de(casas[0]) == 8 and c.capacidade() == cabem + 3, "Popular: 8 vagas")
	c.reformar(casas[0], "confortavel")
	conferir(c.obras.is_empty(), "Um caminho por casa")
	c.reformar(casas[1], "confortavel")
	o = c.obras.back()
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total)
	conferir(v.rotinas.vagas_de(casas[1]) == 5 and perto(c.conforto_de(casas[1]), 15) and perto(c.conforto_de(casas[0]), -10), "Confortável: 5 vagas e +15; popular: -10")
	c.reformar(casas[2], "popular")
	v.construcao.demolicao.demolir({predio = casas[2], obra = v.construcao.demolicao.obra_de(casas[2])})
	conferir(c.obras.is_empty() and casas[2] not in c.prontos, "Demolir no meio da reforma leva a obra junto")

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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	w.queue_free()
	await process_frame
