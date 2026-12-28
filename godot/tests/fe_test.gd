extends SceneTree

# godot --headless --fixed-fps 60 --path . --script res://tests/fe_test.gd
# Equilíbrio da fé (ideias/26): parada, reza por tamanho de vila, limite guardado, save antigo e missão.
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

func executar() -> void:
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
	var santuario := erguer(v, "Santuário")
	erguer(v, "Totem")
	conferir(r.limite_de_fe() == 600.0, "Santuário e totem, mais 100 cada")
	conferir(is_equal_approx(reza(v, templo), 0.30), "Vila pequena: reza inteira no templo")
	conferir(is_equal_approx(reza(v, santuario), 0.24), "E no santuário")
	while r.moradores.size() < 160:
		r.nascer(v.construcao.casas_em_ordem()[0])
	conferir(is_equal_approx(reza(v, templo), 0.15), "Com 160, cada reza vale metade")
	r.fe = 0.0
	r.moradores[0].esperar()
	r.moradores[0].tempo = 100.0
	r.atualizar(1.0)
	conferir(is_equal_approx(r.fe, 8.0 / 60.0), "Vila grande não acelera a fé parada")
	r.fe = 599.9
	r.juntar_fe(1.0, r.limite_de_fe())
	conferir(r.fe == 600.0, "A reza para no limite")
	# Save antigo: não perde e não junta; missão entra por cima.
	v.deus.carregar({fe = 5000.0, alinhamento = 0})
	r.juntar_fe(1.0, r.limite_de_fe())
	r.atualizar(1.0)
	conferir(r.fe == 5000.0, "Save com 5 mil fica com 5 mil")
	r.fe = 600.0
	v.missao(v.BRASA[v.brasa])
	conferir(r.fe == 610.0, "Missão entra inteira mesmo no limite")
	# Demolir baixa o limite sem tirar fé.
	v.construcao.prontos.erase(santuario)
	conferir(r.limite_de_fe() == 500.0 and r.fe == 610.0, "Sem o santuário o limite cai e a fé fica")
	print("TUDO OK" if falhas == 0 else "FALHAS %d" % falhas)
	quit(falhas)
