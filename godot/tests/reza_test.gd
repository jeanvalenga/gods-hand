extends SceneTree

# Reza no templo (Jean, 30 dez): roda de 18 na varanda, entre as colunas; quem não cabe entra pela porta; a mesma fé; quem está lá
# sai pelos degraus ou pela porta na demolição, à noite e na troca de ofício; na ladeira, pé no degrau; save.
# Rodar: godot --headless --path godot --script res://tests/reza_test.gd [-- nome do caso]
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Rezas = preload("res://rezas.gd")
const CAMINHO := "user://teste-reza.save"
const DT := 0.1
# No plano do modelo: a parede, e as colunas com a base.
const PAREDE := 4.35
const COLUNAS := [20.4, 69.6, 110.4, 159.6, 200.4, 249.6, 290.4, 339.6]
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	testar.call_deferred()

func ilha(gente := 40, desvio := 0.0):
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	await physics_frame
	v.celeiros.consumindo = false
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	if gente > 3:
		Pronta.por(v, "Templo", v.cidade.praca.lugar(0.0, v.cidade.praca.raio + 14.0), desvio)
	v.rotinas.preparar_mapa()
	while v.rotinas.moradores.size() < gente:
		v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "")
	v.ciclo.hora = v.ciclo.INICIO
	return v

func fim(v) -> void:
	v.queue_free()
	await process_frame

func andar(v, segundos: float, pronto := Callable()) -> bool:
	for i in roundi(segundos / DT):
		v._physics_process(DT)
		if pronto.is_valid() and pronto.call():
			return true
	return false

func chamar(v) -> void:
	var i := 0
	for m in v.rotinas.moradores:
		m.esperar()
		var q: Vector2i = v.rotinas.perto(v.rotinas.plano(v.templo.position) + Vector2.from_angle(i * 2.4) * (9.0 + i % 4))
		m.corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
		v.rotinas.rezar_perto(m)
		i += 1

# Segura a reza até todos chegarem.
func todos_rezando(v) -> bool:
	return andar(v, 120.0, func():
		for m in v.rotinas.moradores:
			if m.estado == "rezar":
				m.tempo = 10.0
		return v.rotinas.moradores.all(func(m): return m.estado == "rezar"))

func no_modelo(v, m) -> Vector2:
	var q: Vector3 = v.templo.to_local(m.corpo.position)
	return Vector2(q.x, q.z)

# Dentro da parede ou de uma coluna, com meio corpo de folga.
func bate(q: Vector2) -> bool:
	return q.length() < PAREDE + 0.1 or COLUNAS.any(func(a): return q.distance_to(Vector2.from_angle(deg_to_rad(a)) * 5.5) < 0.85)

func testar_roda() -> void:
	for desvio in [0.0, 1.1]:
		var v = await ilha(40, desvio)
		var ms: Array = v.rotinas.moradores
		chamar(v)
		var furou := {}
		conferir(andar(v, 120.0, func():
			for m in ms:
				if m.estado == "rezar":
					m.tempo = 10.0
				if m.corpo.visible and m.roda != Rezas.DENTRO and no_modelo(v, m).length() < 6.6 and bate(no_modelo(v, m)):
					furou[m] = no_modelo(v, m)
			return ms.all(func(m): return m.estado == "rezar")), "Quarenta rezando")
		conferir(furou.is_empty(), "Ninguém passa por dentro de coluna nem de parede %s" % [furou.values()])
		var roda: Array = ms.filter(func(m): return m.roda != Rezas.DENTRO)
		var dentro: Array = ms.filter(func(m): return m.roda == Rezas.DENTRO)
		conferir(roda.size() == 18 and dentro.size() == 22, "Dezoito na roda e o resto dentro (%d e %d)" % [roda.size(), dentro.size()])
		conferir(roda.all(func(m): return m.corpo.visible and m.brilho.emitting) and dentro.all(func(m): return not m.corpo.visible), "Os de fora aparecem, os de dentro não")
		var colados := 0
		for a in roda:
			for b in roda:
				if a != b and a.corpo.position.distance_to(b.corpo.position) < 0.95:
					colados += 1
		conferir(colados == 0, "Ninguém em cima de ninguém")
		var centro: Vector3 = v.templo.position
		andar(v, 1.0)
		conferir(roda.all(func(m):
			var rumo: Vector2 = v.rotinas.plano(centro - m.corpo.position).normalized()
			return Vector2(sin(m.corpo.rotation.y), cos(m.corpo.rotation.y)).dot(rumo) > 0.95), "Todos de frente pro templo")
		var piso: float = centro.y + Rezas.PISO * v.templo.scale.y
		conferir(roda.all(func(m): return absf(m.corpo.position.y - piso) < 0.03), "Em pé no piso da varanda")
		# A mesma fé, dentro ou fora.
		var rende := func(m) -> float:
			var antes: float = v.rotinas.fe
			m.tempo = 50.0
			v.rotinas.atualizar_morador(m, 1.0, 0.0)
			return v.rotinas.fe - antes
		v.rotinas.fe = 0.0
		var fora: float = rende.call(roda[0])
		conferir(fora > 0.2 and is_equal_approx(fora, rende.call(dentro[0])), "A fé é a mesma (%.2f)" % fora)
		# Acabou: descem reto, e os de dentro saem pela porta.
		for m in ms:
			m.tempo = 0.1
		var pela_porta := {}
		furou.clear()
		andar(v, 30.0, func():
			for m in ms:
				var q := no_modelo(v, m)
				if m in dentro and m.corpo.visible and m.estado != "rezar" and q.length() < 6.5:
					pela_porta[m] = pela_porta.get(m, true) and absf(q.x) < 0.9 and q.y > 0.0
				if m.corpo.visible and q.length() < 6.6 and m.estado != "rezar" and m not in dentro and bate(q):
					furou[m] = q
			return false)
		conferir(pela_porta.size() == dentro.size() and pela_porta.values().all(func(x): return x), "Os de dentro saem pela porta (%d)" % pela_porta.size())
		conferir(furou.is_empty(), "Os da roda descem sem atravessar nada %s" % [furou.values()])
		await fim(v)

func testar_saidas() -> void:
	var v = await ilha()
	var ms: Array = v.rotinas.moradores
	chamar(v)
	conferir(todos_rezando(v), "Todos rezando")
	# Mudou de ofício no meio: larga a reza e sai de lá.
	var a = ms.filter(func(m): return m.roda == Rezas.DENTRO)[0]
	var b = ms.filter(func(m): return m.roda != Rezas.DENTRO)[0]
	for m in [a, b]:
		v.oficios.trocar(m, "construtor")
	andar(v, 0.2)
	conferir([a, b].all(func(m): return m.estado != "rezar" and m.corpo.visible and m.roda == Rezas.SEM), "Mudou de ofício: para de rezar e aparece")
	conferir(andar(v, 30.0, func(): return [a, b].all(func(m): return not v.rezas.dentro(m.corpo.position))), "E sai do templo")
	# Anoiteceu.
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 1.0
	v.rotinas.noite = true
	conferir(andar(v, 90.0, func(): return ms.all(func(m): return m.estado in ["em_casa", "praca"])), "Anoiteceu: todos vão dormir")
	v.ciclo.hora = v.ciclo.INICIO
	v.rotinas.noite = false
	# Demolido com a roda cheia e gente dentro.
	v.oficios.dar(a, "")
	v.oficios.dar(b, "")
	chamar(v)
	conferir(todos_rezando(v), "Cheio de novo")
	var o: Dictionary = v.construcao.historico.filter(func(x): return x.modelo == v.templo)[0]
	var centro: Vector3 = v.templo.position
	v.construcao.demolicao.demolir({predio = v.templo, obra = o})
	conferir(v.templo == null and ms.all(func(m): return m.corpo.visible and m.estado != "rezar" and m.roda == Rezas.SEM), "Demoliu: todo mundo aparece")
	var juntos := 0
	for x in ms:
		for y in ms:
			if x != y and x.corpo.position.distance_to(y.corpo.position) < 0.4:
				juntos += 1
	conferir(juntos == 0, "Sem um em cima do outro")
	conferir(andar(v, 60.0, func(): return ms.all(func(m): return v.solo_em(m.corpo.position) != null and (m.estado == "em_casa" or absf(m.corpo.position.y - v.relevo.pisar_em(m.corpo.position).y) < 0.3))) and v.relevo.patios.is_empty(), "No chão da ilha, sem ninguém no ar")
	andar(v, 20.0)
	conferir(ms.any(func(m): return m.corpo.position.distance_to(centro) > 12.0), "E a vida segue")
	await fim(v)

# Um celeiro colado: os lugares daquele lado ficam de fora, e ninguém atravessa o vizinho.
func testar_leque() -> void:
	var v = await ilha(55)
	var n: Node3D = v.templo
	var r = v.rotinas
	var p: Vector2 = v.rezas.no_mundo(n, Vector2(0, 10))
	Pronta.por(v, "Celeiro", p)
	r.preparar_mapa()
	var dentro: Array = r.moradores.slice(0, 35)
	for m in dentro:
		m.estado = "rezar"
		m.roda = Rezas.DENTRO
		m.corpo.hide()
	v.construcao.demolicao.demolir({predio = n, obra = v.construcao.demolicao.obra_de(n)})
	var usados: Array[Vector2] = []
	for m in dentro:
		var q: Vector2 = r.plano(m.corpo.position)
		conferir(m.corpo.visible and m.corpo.position.y >= 1.0 and v.relevo.rampa_em(q.x, q.y) <= r.RAMPA_LADEIRA and not v.fixos.any(func(l): return l.has_point(q)) and not usados.any(func(a): return a.distance_to(q) < 0.5), "Sai no chão livre, mesmo com o celeiro na frente")
		usados.append(q)
	await fim(v)

func testar_vizinho() -> void:
	var v = await ilha()
	var ms: Array = v.rotinas.moradores
	var lado: Vector3 = v.templo.global_transform.basis.x.normalized()
	var p: Vector2 = v.rotinas.plano(v.templo.position + lado * (v.construcao.fichas["Templo"].raio_mundo() + v.construcao.fichas["Celeiro"].raio_mundo() + 0.6))
	var vizinho: Node3D = Pronta.por(v, "Celeiro", p)
	vizinho.rotation.y = v.templo.rotation.y
	v.rotinas.preparar_mapa()
	chamar(v)
	conferir(todos_rezando(v), "Com um prédio colado, todos rezam")
	var roda: int = ms.filter(func(m): return m.roda != Rezas.DENTRO).size()
	conferir(roda >= 12 and roda < 18, "A roda perde os lugares daquele lado (%d)" % roda)
	for m in ms:
		m.tempo = 0.1
	conferir(andar(v, 40.0, func(): return ms.all(func(m): return not v.rezas.dentro(m.corpo.position))), "E todos saem")
	await fim(v)

func testar_ladeira() -> void:
	var v = await ilha()
	var n: Node3D = v.templo
	# O chão da ilha um metro abaixo do templo: os degraus continuam sendo o chão de quem sobe.
	n.position.y += 0.6
	v.rezas.registrar(n)
	var ms: Array = v.rotinas.moradores
	chamar(v)
	conferir(todos_rezando(v), "Templo na base de pedra: todos rezam")
	var piso: float = n.position.y + Rezas.PISO * n.scale.y
	conferir(ms.filter(func(m): return m.corpo.visible).all(func(m): return absf(m.corpo.position.y - piso) < 0.03), "No piso, sem afundar")
	await fim(v)

func testar_save() -> void:
	var v = await ilha()
	chamar(v)
	conferir(todos_rezando(v), "Todos rezando")
	var d: Dictionary = Arquivo.ler(CAMINHO) if Arquivo.gravar(CAMINHO, Arquivo.capturar(v)) else {}
	var w = await ilha(3)
	conferir(Pronta.restaurar(w, d) and w.templo != null, "Salva no meio da reza e abre")
	conferir(w.rotinas.moradores.all(func(m): return m.corpo.visible or m.estado == "em_casa"), "Ninguém some")
	conferir(andar(w, 40.0, func(): return w.rotinas.moradores.all(func(m): return m.estado != "espera")), "E seguem a vida")
	conferir(andar(w, 200.0, func(): return w.rotinas.moradores.any(func(m): return m.estado == "rezar" and m.corpo.visible)), "Voltam a rezar na varanda")
	await fim(w)
	await fim(v)

func testar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["leque", "roda", "saidas", "vizinho", "ladeira", "save"]:
		if pedidos.is_empty() or caso in pedidos:
			print("--- ", caso)
			await call("testar_" + caso)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
