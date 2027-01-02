extends SceneTree

# Prédio na frente do portão da creche ou da boca da Pedreira: entrar e sair sem cortar a quina dele.
# Rodar: godot --headless --path godot --script res://tests/quina_test.gd [-- creche | pedreira]
const Pronta = preload("res://vila_pronta.gd")
const Oficios = preload("res://oficios.gd")
const Creche = preload("res://creche_modelo.gd")
const Pedreira = preload("res://pedreira_modelo.gd")
const DT := 0.1
# Vão mínimo que o molde deixa entre dois prédios.
const VAO := 0.55
# O corpo passa rente, sem entrar na parede. Andando, a curva suave do passo pode comer uns centímetros.
const PERTO := 0.13
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	preload("res://animo.gd").ligado = false
	testar.call_deferred()

func ilha():
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.construcao.fichas["Casa"].vagas = 30
	v.celeiros.consumindo = false
	v.mata.frutas.clear()
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	v.ciclo.hora = 120.0
	while v.rotinas.moradores.size() < 8:
		var m = v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
		v.acomodar(m.corpo, m.corpo.position)
	Pronta.estoque(v).madeira = 60
	Pronta.estoque(v).pedra = 0
	for conhecimento in ["creche", "pedreira"]:
		if conhecimento not in v.deus.conhecimentos:
			v.deus.conhecimentos.append(conhecimento)
	return v

func erguer(v, tipo: String, p: Vector3, giro: float) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	c.angulo = giro
	c.giro_manual = true
	c.atualizar(p)
	if not c.local_livre:
		c.cancelar()
		return {}
	c.confirmar()
	c.cancelar()
	var o: Dictionary = c.obras.back()
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total)
	return o

func cabe(v, tipo: String, p: Vector3, giro: float) -> bool:
	var c = v.construcao
	c.selecionar(tipo)
	c.angulo = giro
	c.giro_manual = true
	c.atualizar(p)
	var livre: bool = c.local_livre
	c.cancelar()
	return livre

# O prédio e, na frente da boca dele, o outro: `lado` metros pro lado e `vao` metros de distância.
func par(v, tipo: String, da_frente: String, boca: float, lado: float, vao: float, giro := 0.0) -> Array:
	var meio: Vector3 = v.construcao.casas_em_ordem()[0].position
	var passo: float = boca + v.construcao.fichas[da_frente].raio_mundo() + vao
	for raio in range(8, 60, 2):
		for i in 24:
			var p = v.solo_em(meio + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			var q = v.solo_em(p + Vector3(lado, 0, passo).rotated(Vector3.UP, giro))
			if q == null or not cabe(v, da_frente, q, giro) or not cabe(v, tipo, p, giro):
				continue
			var o := erguer(v, tipo, p, giro)
			var outro := erguer(v, da_frente, q, giro)
			return [o.modelo, outro.modelo] if not o.is_empty() and not outro.is_empty() else []
	return []

# Quantos metros do ponto estão dentro das paredes do prédio (negativo: fora).
func dentro_de(v, n: Node3D, p: Vector3) -> float:
	var l := Vector2(p.x - n.position.x, p.z - n.position.z).rotated(n.rotation.y).abs()
	return v.construcao.ficha_de(n).raio_mundo() - maxf(l.x, l.y)

func rodar(tipo: String, da_frente: String, boca: float, lado: float, vao: float) -> void:
	var caso := "%s com %s a %.2f m, %+.1f pro lado" % [tipo, da_frente, vao, lado]
	var v = await ilha()
	var dois := par(v, tipo, da_frente, boca, lado, vao)
	if dois.is_empty():
		conferir(false, caso + ": não achou lugar")
	else:
		var n: Node3D = dois[0]
		var gente := []
		if tipo == "Creche":
			var casa: Node3D = v.construcao.casas_em_ordem()[0]
			for i in 6:
				var m = v.familias.nascer(casa, [] as Array[int], null, v.centro_da_praca())
				v.familias.definir(m, m.mulher, 100.0)
				m.tempo = 0.0
				gente.append(m)
		else:
			for i in 4:
				v.oficios.dar(v.rotinas.moradores[i], Oficios.PEDREIRO, null, n)
				gente.append(v.rotinas.moradores[i])
		var fundo := [-INF, -INF]
		var entraram := {}
		var sairam := {}
		for i in 3000:
			v._physics_process(DT)
			for m in v.rotinas.moradores:
				var k := 1 if entraram.has(m) else 0
				if m.corpo.visible and v.creches.dentro(m.corpo.position) == null and v.pedreiras.dentro(m.corpo.position) == null and (m.estado in ["ir_creche", "patio_creche", "encostar", "buscar", "entregar", "voltar"]):
					fundo[k] = maxf(fundo[k], dentro_de(v, dois[1], m.corpo.position))
				if m in gente:
					if m.estado == "creche" or (m.estado == "trabalhar" and m.fonte == n):
						entraram[m] = true
						if tipo == "Pedreira":
							m.tempo = minf(m.tempo, 2.0)
					elif entraram.has(m) and v.creches.dentro(m.corpo.position) == null and v.pedreiras.dentro(m.corpo.position) == null:
						var l: Vector3 = n.to_local(m.corpo.position)
						if m.estado == "em_casa" or Vector2(l.x, l.z).length() > boca + 5.0:
							sairam[m] = true
			if tipo == "Creche" and entraram.size() == gente.size() and not v.ciclo.noite():
				v.ciclo.hora = 905.0 # De noite, todas voltam.
			if sairam.size() == gente.size():
				break
		conferir(entraram.size() == gente.size() and sairam.size() == gente.size(), "%s: entraram %d e saíram %d de %d" % [caso, entraram.size(), sairam.size(), gente.size()])
		conferir(fundo.max() < 0.05, "%s: na quina, %.2f na entrada e %.2f na saída" % [caso, fundo[0], fundo[1]])
	v.queue_free()
	await process_frame

# No papel: do chão livre ao lugar de cada um e de volta pra casa, com o vizinho torto e em vários encaixes na grade.
func fundo_da_linha(v, n: Node3D, de: Vector2, rota: PackedVector2Array) -> float:
	var fundo := -INF
	for ate in rota:
		var passos := maxi(1, ceili(de.distance_to(ate) / 0.05))
		for k in passos + 1:
			var q: Vector2 = de.lerp(ate, float(k) / passos)
			fundo = maxf(fundo, dentro_de(v, n, Vector3(q.x, n.position.y, q.y)))
		de = ate
	return fundo

func papel(tipo: String, da_frente: String, boca: float) -> void:
	var piores := [-INF, -INF]
	var vistos := 0
	var longe := 0.0
	for giro in [0.0, 0.8, 1.9]:
		for lado in [-1.6, -0.7, 0.0, 0.5, 1.2]:
			for vao in [VAO, 1.1]:
				var v = await ilha()
				var dois := par(v, tipo, da_frente, boca, lado, vao, giro)
				if not dois.is_empty():
					vistos += 1
					var n: Node3D = dois[0]
					var r = v.rotinas
					var m = r.moradores[0]
					for posto in 4:
						m.posto = posto
						var de: Vector3
						if tipo == "Creche":
							m.cuida = n
							de = v.creches.acesso(n)
							m.corpo.position = de
							v.creches.entrar_no_patio(m)
						else:
							m.fonte = n
							de = v.pedreiras.acesso(n, posto)
							m.corpo.position = de
							v.pedreiras.encostar(m)
						var ida: PackedVector2Array = m.caminho.duplicate()
						var fundo := fundo_da_linha(v, dois[1], r.plano(de), ida)
						m.corpo.position = Vector3(ida[-1].x, n.position.y, ida[-1].y)
						m.fonte = null
						m.cuida = null
						r.ir(m, r.frente_da_casa(m), "voltar")
						var volta := fundo_da_linha(v, dois[1], ida[-1], m.caminho)
						longe = maxf(longe, r.plano(de).distance_to(r.plano(n.position)))
						if maxf(fundo, volta) > -PERTO:
							print("  giro %.2f lado %.1f vão %.2f posto %d: %.2f e %.2f" % [giro, lado, vao, posto, fundo, volta])
						piores = [maxf(piores[0], fundo), maxf(piores[1], volta)]
				v.queue_free()
				await process_frame
	conferir(vistos > 20 and piores.max() < -PERTO, "%s no papel, %d encaixes: %.2f na entrada e %.2f na saída" % [tipo, vistos, piores[0], piores[1]])

func testar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in [["creche", "Creche", "Casa", Creche.BOCA], ["pedreira", "Pedreira", "Celeiro", Pedreira.BOCA]]:
		if not pedidos.is_empty() and caso[0] not in pedidos:
			continue
		await papel(caso[1], caso[2], caso[3])
		for lado in [-1.0, 0.0, 1.0]:
			await rodar(caso[1], caso[2], caso[3], lado, VAO)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
