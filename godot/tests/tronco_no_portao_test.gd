extends SceneTree

# Tronco caído perto do portão da creche: as crianças entram, e de noite voltam pra casa, sem esperar alguém tirar a árvore.
# Rodar: godot --headless --path godot --script res://tests/tronco_no_portao_test.gd
const Pronta = preload("res://vila_pronta.gd")
const Modelo = preload("res://creche_modelo.gd")
const DT := 0.1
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
	v.deus.conhecimentos.append("creche")
	return v

func creche(v) -> Node3D:
	var c = v.construcao
	c.selecionar("Creche")
	c.angulo = 0.0
	c.giro_manual = true
	for raio in range(8, 60, 2):
		for i in 24:
			var p = v.solo_em(c.casas_em_ordem()[0].position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.local_livre:
				c.confirmar()
				c.cancelar()
				var o: Dictionary = c.obras.back()
				o.entregue = o.custo.duplicate()
				c.trabalhar(o, o.total)
				return o.modelo
	c.cancelar()
	return null

# Deitado com o pé em `lado`, `longe` metros na frente do portão, apontando pra `rumo`. Ninguém vem cortar.
func derrubar(v, n: Node3D, lado: float, longe: float, rumo: float) -> Node3D:
	var tronco: Node3D = v.rotinas.reservas.keys().filter(func(a): return not a.scene_file_path.ends_with("/pedra.glb") and v.rotinas.reservas[a] > 3 and a not in v.lenha.caidas)[0]
	var q: Vector3 = n.to_global(Vector3(lado, 0, Modelo.BOCA + longe))
	tronco.position = v.solo_em(q)
	tronco.rotation = Vector3(0, rumo, PI / 2)
	v.lenha.marcar(tronco)
	tronco.set_meta("caiu_em", INF)
	return tronco

func testar() -> void:
	var presos := 0
	var fora := 0
	var vezes := 0
	# O tronco atravessado, de lado, na diagonal e apontando pro portão.
	for caso in [[1.5, 1.0, 0.0], [2.5, 1.0, 0.0], [1.0, 1.5, 0.0], [0.0, 1.0, PI / 2], [0.0, 2.0, -0.7], [-1.0, 1.2, PI], [1.0, 0.8, 0.5], [0.0, 3.5, PI / 2], [2.0, 4.0, 0.0]]:
		var v = await ilha()
		var n := creche(v)
		var casa: Node3D = v.construcao.casas_em_ordem()[0]
		v.rotinas.nascer(casa)
		var gente := []
		for i in 4:
			var m = v.familias.nascer(casa, [] as Array[int], null, v.centro_da_praca())
			v.familias.definir(m, m.mulher, 100.0)
			m.tempo = 0.0
			gente.append(m)
		derrubar(v, n, caso[0], caso[1], caso[2])
		var chegaram := 0
		for i in 1500:
			v._physics_process(DT)
			chegaram = gente.filter(func(m): return m.estado == "creche").size()
			if chegaram == gente.size():
				break
		# E quem já estava lá dentro quando a árvore caiu.
		if chegaram < gente.size():
			for m in gente:
				if m.estado != "creche" and m.creche != null:
					var q: Vector2 = v.creches.no_mundo(n, Modelo.LUGARES[m.posto].onde)
					m.corpo.position = v.relevo.pisar_em(Vector3(q.x, n.position.y, q.y))
					m.corpo.show()
					v.creches.comecar(m)
		v.ciclo.hora = 905.0
		var dormiram := 0
		for i in 1200:
			v._physics_process(DT)
			dormiram = gente.filter(func(m): return m.estado == "em_casa").size()
			if dormiram == gente.size():
				break
		print("  tronco %s: entraram %d, dormiram em casa %d de %d %s" % [caso, chegaram, dormiram, gente.size(), gente.filter(func(m): return m.estado != "em_casa").map(func(m): return [m.estado, n.to_local(m.corpo.position)])])
		vezes += gente.size()
		fora += gente.size() - chegaram
		presos += gente.size() - dormiram
		v.queue_free()
		await process_frame
	conferir(fora == 0, "Entram na creche com o tronco na frente (%d de %d ficaram fora)" % [fora, vezes])
	conferir(presos == 0, "Voltam pra casa de noite (%d de %d ficaram na rua)" % [presos, vezes])
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
