extends SceneTree

# godot --headless --fixed-fps 60 --path . --script res://tests/fe_test.gd
# Equilíbrio da fé (ideias/26): parada, reza por tamanho de vila, limite guardado e save antigo.
const Pronta = preload("res://vila_pronta.gd")
var falhas := 0

func _initialize() -> void:
	preload("res://animo.gd").ligado = false # Aqui o ritmo é medido: a vila fica no neutro.
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	executar.call_deferred()

func conferir(ok: bool, nome: String) -> void:
	print(nome, " ", ok)
	if not ok:
		falhas += 1

func erguer(v, tipo: String) -> Node3D:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(14, 120, 2):
		for i in 24:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.local_livre:
				c.confirmar()
				var o: Dictionary = c.obras.back()
				o.entregue = o.custo.duplicate()
				c.trabalhar(o, o.total)
				return o.modelo
	return null

# Um segundo de reza de uma pessoa só, com o resto da vila parado.
func reza(v, onde: Node3D) -> float:
	var r = v.rotinas
	for m in r.moradores:
		m.esperar()
		m.tempo = 100.0
	var m = r.moradores[0]
	m.alvo = onde.position
	m.estado = "rezar"
	r.fe = 80.0
	r.atualizar_morador(m, 1.0, 0.0)
	return r.fe - 80.0

# Quem tem trabalho não vai ao templo (Jean, 29 dez): um dia de vila, com gente de todo ofício e um idoso.
func quem_reza(v) -> void:
	var r = v.rotinas
	var oficios := ["", "agricultor", "lenhador", "construtor", "pedreiro", "reprodutor"]
	for i in r.moradores.size():
		r.moradores[i].esperar()
		r.moradores[i].ja_rezou = false
		if not r.moradores[i].crianca:
			v.oficios.dar(r.moradores[i], oficios[i % 6])
	conferir(r.moradores.all(func(m): return r.reza(m) == (not m.crianca and m.oficio in ["", "reprodutor"])), "Rezam livres e reprodutores")
	var viu := {}
	for i in 3000:
		v.tempo += 0.1
		r.atualizar(0.1)
		for m in r.moradores:
			if m.estado in ["templo", "rezar"]:
				viu[m.oficio] = true
	conferir(viu.size() > 0 and viu.keys().all(func(o): return o in ["", "reprodutor"]), "Em 5 min no templo: %s" % [viu.keys()])

func vizinhos() -> void:
	var z = preload("res://vizinhanca.gd").new()
	var casa := Node3D.new()
	var nos := []
	for tipo in ["Santuário", "Santuário", "Santuário", "Poço", "Creche", "Templo"]:
		var n := Node3D.new()
		nos.append(n)
		z.registrar(n, tipo)
	conferir(z.conforto(casa) == 13 and z.diferenca(Vector2.ZERO, false, "Santuário", Vector2.ZERO) == 0, "Sem duplicar e sem creche")
	conferir(z.diferenca(Vector2.ZERO, false, "Recanto do Tutu", Vector2.ZERO) == 2, "Prévia respeita teto")
	conferir(z.saldo(Vector2.ZERO, true) == 15 and is_equal_approx(z.devocao * 60, 2), "Com criança e três santuários")
	for i in 3:
		var n := Node3D.new()
		nos.append(n)
		z.registrar(n, "Totem")
	conferir(z.conforto(casa) == 7 and is_equal_approx(z.devocao * 60, 4), "Fé dos dois primeiros de cada tipo")
	conferir(z.trabalho(Vector3.RIGHT * 18) == 1.1 and z.trabalho(Vector3.RIGHT * 18.1) == 1, "Borda do bônus sem somar")
	for no in nos.slice(6):
		z.remover(no, "Totem")
	conferir(z.conforto(casa) == 13 and is_equal_approx(z.devocao * 60, 2), "Demolir atualiza o conforto e a fé")
	for n in nos:
		n.free()
	casa.free()

func executar() -> void:
	vizinhos()
	seed(5)
	var v = load("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	var r = v.rotinas
	r.preparar_mapa()
	while r.moradores.size() < 16:
		r.nascer(v.construcao.casas_em_ordem()[0])
	# Fé parada: meia por minuto cada um, até 16 pessoas e até 80.
	r.fe = 0.0
	for i in 10:
		r.atualizar(0.1)
	conferir(is_equal_approx(r.fe, 8.0 / 60.0), "Parada: 8 por minuto com 16")
	r.fe = 79.99
	r.atualizar(1.0)
	conferir(is_equal_approx(r.fe, 80.0), "Parada enche até 80")
	r.atualizar(1.0)
	conferir(is_equal_approx(r.fe, 80.0), "E para")
	conferir(r.limite_de_fe() == 120.0, "Sem templo cabem 120")
	var templo := erguer(v, "Templo")
	conferir(templo != null and v.templo == templo and r.limite_de_fe() == 400.0, "Com templo, 400")
	quem_reza(v)
	r.fe = 80.0
	var santuario := erguer(v, "Santuário")
	erguer(v, "Totem")
	conferir(r.limite_de_fe() == 600.0, "Santuário e totem, mais 100 cada")
	conferir(is_equal_approx(reza(v, templo), 0.30), "Vila pequena: reza inteira no templo")
	conferir(is_equal_approx(reza(v, santuario), 0.0), "Santuário sem reza")
	while r.moradores.size() < 160:
		r.nascer(v.construcao.casas_em_ordem()[0])
	conferir(is_equal_approx(reza(v, templo), 0.15), "Com 160, cada reza vale metade")
	r.fe = 0.0
	r.moradores[0].esperar()
	r.moradores[0].tempo = 100.0
	r.atualizar(1.0)
	conferir(is_equal_approx(r.fe, 10.0 / 60.0), "Oito da vila e dois dos prédios")
	r.fe = 599.9
	r.juntar_fe(1.0, r.limite_de_fe())
	conferir(r.fe == 600.0, "A reza para no limite")
	# Save antigo: não perde e não junta.
	v.deus.carregar({fe = 5000.0, alinhamento = 0})
	r.juntar_fe(1.0, r.limite_de_fe())
	r.atualizar(1.0)
	conferir(r.fe == 5000.0, "Save com 5 mil fica com 5 mil")
	r.fe = 610.0
	# Demolir baixa o limite sem tirar fé.
	v.construcao.prontos.erase(santuario)
	conferir(r.limite_de_fe() == 500.0 and r.fe == 610.0, "Sem o santuário o limite cai e a fé fica")
	print("TUDO OK" if falhas == 0 else "FALHAS %d" % falhas)
	quit(falhas)
