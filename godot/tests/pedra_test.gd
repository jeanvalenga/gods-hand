extends SceneTree

# Varredura, rodada 5 · a pedra com o corpo rígido da árvore: alcance, parada na encosta, casa, aldeão,
# armazém, mar, save no meio do voo, velocidades e muitas de uma vez.
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	sucesso = sucesso and ok
	print(caso, " ", ok)

func _initialize() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func ilha():
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.realocar_fontes()
	return v

func pedras(v) -> Array:
	return v.rotinas.reservas.keys().filter(func(n): return is_instance_valid(n) and n.scene_file_path.ends_with("/pedra.glb") and n in v.caixas)

# Anda até parar; `cada` recebe cada passo. Devolve os passos.
func voar(v, n: Node3D, passos := 900, cada := Callable()) -> int:
	for i in passos:
		if not is_instance_valid(n) or n not in v.voos:
			return i
		await physics_frame
		v.tempo += 1.0 / 60
		v.atualizar_voos(1.0 / 60)
		v.arvores.atualizar(1.0 / 60)
		if cada.is_valid() and is_instance_valid(n):
			cada.call()
	return passos

func meio(v, n: Node3D) -> Vector3:
	return n.to_global(v.caixas[n].get_center())

func jogar(v, n: Node3D, de: Vector3, vel: Vector3) -> void:
	v.arvores.esquecer(n)
	n.position = de
	n.rotation = Vector3.ZERO
	v.voos[n] = vel

func testar() -> void:
	var v = await ilha()
	var r = v.rotinas
	var pedra: Node3D = pedras(v)[0]
	# Solta e arremessada em vários lugares: para, não entra no chão e não desce até o mar.
	var fundo := {pior = 0.0}
	var longe := 0.0
	var pararam := 0
	var lugares := [Vector2(40, 75), Vector2(-30, 60), Vector2(30, -40), Vector2(-50, 20), Vector2(60, 40)]
	for q: Vector2 in lugares:
		var solo: Vector3 = v.solo_em(Vector3(q.x, 0, q.y))
		jogar(v, pedra, solo + Vector3.UP * 1.5, Vector3.ZERO)
		await voar(v, pedra, 900, func():
			var m := meio(v, pedra)
			var chao = v.solo_em(m)
			if chao != null:
				fundo.pior = maxf(fundo.pior, chao.y - m.y))
		if is_instance_valid(pedra) and pedra not in v.voos:
			pararam += 1
			longe = maxf(longe, r.plano(pedra.position).distance_to(q))
	conferir(pararam == lugares.size() and longe < 12.0 and fundo.pior <= 0.0, "Solta: para perto (até %.1f m) sem entrar no chão" % longe)
	var de: Vector3 = v.solo_em(Vector3(-30, 0, 60))
	jogar(v, pedra, de + Vector3.UP * 1.5, Vector3(30, 14, 0))
	var passos: int = await voar(v, pedra)
	var alcance: float = r.plano(pedra.position).distance_to(r.plano(de))
	conferir(alcance > 30.0 and alcance < 60.0 and passos < 600, "Arremesso: %.0f m em %.1f s, parecido com antes" % [alcance, passos / 60.0])
	# Contra uma casa, no arremesso mais forte que a mão dá: não atravessa.
	var casa: Node3D = v.construcao.casas_em_ordem()[0]
	var lote: Rect2
	for f: Rect2 in v.fixos:
		if f.has_point(r.plano(casa.global_position)) and v.solidos_dos_lotes().has(f):
			lote = f
	var s: Dictionary = v.solidos_dos_lotes()[lote]
	var atravessou := 0
	var dentro := {vezes = 0}
	for k in 8:
		var lado := (s.giro.x if k % 2 == 0 else s.giro.z) as Vector3 * (1.0 if k < 4 else -1.0)
		lado = Vector3(lado.x, 0, lado.z).normalized()
		var velocidade := 20.0 if k % 4 < 2 else 82.0
		var solo = v.solo_em(s.centro + lado * 6.0)
		jogar(v, pedra, Vector3(solo.x, solo.y + 1.0, solo.z), -lado * velocidade)
		var passou := {sim = false}
		await voar(v, pedra, 40, func():
			var local: Vector3 = s.inversa * (meio(v, pedra) - s.centro)
			if absf(local.x) < s.meia.x - 0.1 and absf(local.z) < s.meia.z - 0.1 and local.y < s.meia.y - 0.1:
				dentro.vezes += 1
			if (meio(v, pedra) - s.centro).dot(lado) < -s.meia.x and meio(v, pedra).y < s.centro.y + s.meia.y:
				passou.sim = true)
		atravessou += int(passou.sim)
	conferir(atravessou == 0 and dentro.vezes == 0, "Casa: 8 arremessos de até 82 m/s, nenhum atravessa")
	# Rápida contra um aldeão: não pula por cima dele entre um passo e outro.
	var m = r.nascer(casa)
	m.corpo.show()
	var campo: Vector3 = v.solo_em(Vector3(40, 0, 75))
	var acertos := 0
	for velocidade in [12.0, 30.0, 60.0, 82.0]:
		m.esperar()
		m.corpo.position = campo
		v.tempo += 1.0
		var saida: Vector3 = v.solo_em(campo + Vector3(-3.0, 0, 0)) + Vector3.UP * 1.0
		jogar(v, pedra, saida, (campo + Vector3.UP * 0.7 + Vector3.UP * 135.0 / velocidade ** 2 - saida).normalized() * velocidade)
		var caiu := {sim = false}
		await voar(v, pedra, 30, func(): caiu.sim = caiu.sim or m.estado == "caido" or m.cambaleio > 0)
		acertos += int(caiu.sim)
		m.esperar()
	conferir(acertos == 4, "Aldeão: acertado a 12, 30, 60 e 82 m/s (%d de 4)" % acertos)
	m.corpo.position = campo + Vector3(0, 0, 9)
	# Save no meio do voo: velocidade e giro voltam; save antigo, sem giro, também abre.
	jogar(v, pedra, campo + Vector3.UP * 6, Vector3(6, 4, 1))
	await voar(v, pedra, 8)
	var salvo: Dictionary = Arquivo.corpo(v, pedra)
	var onde := pedra.position
	conferir(salvo.has("giro") and salvo.voo is Vector3 and not (salvo.giro as Vector3).is_zero_approx(), "Save guarda velocidade e giro da pedra no ar")
	v.arvores.esquecer(pedra)
	v.voos.erase(pedra)
	Arquivo.posicionar(v, pedra, salvo)
	v.atualizar_voos(1.0 / 60)
	var corpo: RigidBody3D = v.arvores.corpos[pedra].corpo
	conferir(corpo.linear_velocity.is_equal_approx(salvo.voo) and corpo.angular_velocity.is_equal_approx(salvo.giro) and pedra.position.distance_to(onde) < 0.3, "E ela continua o voo de onde estava")
	await voar(v, pedra)
	salvo.erase("giro")
	Arquivo.posicionar(v, pedra, salvo)
	await voar(v, pedra)
	conferir(pedra not in v.voos and pedra not in v.arvores.corpos, "Save antigo, sem giro: cai e para")
	# Armazém: caindo nele, vira pedra guardada.
	var guardada: int = Pronta.estoque(v).pedra
	var deposito: Vector3 = Pronta.armazem(v).position
	jogar(v, pedra, deposito + Vector3.UP * 5, Vector3.ZERO)
	await voar(v, pedra)
	conferir(Pronta.estoque(v).pedra > guardada and (not is_instance_valid(pedra) or pedra.is_queued_for_deletion()), "Armazém recebe a pedra que cai nele")
	# Mar: some, e nenhum corpo sobra.
	pedra = pedras(v)[0]
	jogar(v, pedra, Vector3(190, 6, 0), Vector3(20, 0, 0))
	await voar(v, pedra)
	conferir(not is_instance_valid(pedra) or pedra.is_queued_for_deletion(), "No mar ela some")
	# Água rasa: o fundo não segura a pedra (ela ficava em `reservas` sem ninguém poder buscar).
	var rasas := 0
	var presas := 0
	for k in 60:
		if rasas >= 4 or pedras(v).size() < 4:
			break
		var rumo := Vector2.from_angle(TAU * k / 60)
		var beira = null
		for d in range(40, 200, 2):
			var q := Vector2(5, 22) + rumo * d
			if v.solo_em(Vector3(q.x, 0, q.y)) == null:
				beira = q + rumo * 1.5
				break
		if beira == null:
			continue
		pedra = pedras(v)[0]
		jogar(v, pedra, Vector3(beira.x, 2.0, beira.y), Vector3.ZERO)
		await voar(v, pedra)
		rasas += 1
		if is_instance_valid(pedra) and not pedra.is_queued_for_deletion() and pedra.position.y < 0.0:
			presas += 1
	conferir(rasas > 0 and presas == 0, "Água rasa: nenhuma presa no fundo (%d soltas)" % rasas)
	# Em cima de casa e de outra pedra: acomodada ao lado, apoiada no chão, sem ficar meio enterrada.
	var pior_folga := INF
	for k in 6:
		pedra = pedras(v)[0]
		var alvo: Vector3 = s.centro + Vector3.UP * (s.meia.y + 2.0) if k % 2 == 0 else meio(v, pedras(v)[1]) + Vector3.UP * 2.0
		jogar(v, pedra, alvo, Vector3(k * 0.4 - 1.0, 0, 0.5))
		await voar(v, pedra)
		var baixo := INF
		for ponto: Vector3 in v.arvores.cascos.values()[0]:
			var q := pedra.to_global(ponto)
			var chao = v.solo_em(q)
			if chao != null:
				baixo = minf(baixo, q.y - chao.y)
		pior_folga = minf(pior_folga, baixo)
	conferir(pior_folga > -0.3, "Acomodada ao lado: não fica enterrada (pior %.2f m)" % pior_folga)
	# Armazém confirmado em cima de uma pedra ainda rolando: ela não é empurrada para baixo do chão.
	var sumiram := 0
	for k in 12:
		pedra = pedras(v)[0]
		var solo_do_lote: Vector3 = v.solo_em(campo + Vector3(0, 0, 10))
		var lote_novo := Rect2(solo_do_lote.x - 3.4, solo_do_lote.z - 3.4, 6.8, 6.8)
		jogar(v, pedra, solo_do_lote + Vector3(randf_range(-3, 3), 0.8, randf_range(-3, 3)), Vector3(2, 0, 1))
		await voar(v, pedra, 6)
		v.fixos.append(lote_novo)
		await voar(v, pedra)
		v.fixos.erase(lote_novo)
		sumiram += int(not is_instance_valid(pedra) or pedra.is_queued_for_deletion())
	conferir(sumiram == 0, "Lote novo em cima de pedra rolando: nenhuma some (%d de 12)" % sumiram)
	# Em 3×, mais passos por segundo: mesma física.
	pedra = pedras(v)[0]
	v.set_physics_process(true)
	v.definir_ritmo(3)
	jogar(v, pedra, de + Vector3.UP * 1.5, Vector3(30, 14, 0))
	for i in 900:
		if not is_instance_valid(pedra) or pedra not in v.voos:
			break
		await physics_frame
	v.definir_ritmo(1)
	v.set_physics_process(false)
	var em_3x: float = r.plano(pedra.position).distance_to(r.plano(de))
	conferir(pedra not in v.voos and em_3x > 30.0 and em_3x < 60.0, "Em 3× o alcance é o mesmo (%.0f m)" % em_3x)
	# Oito de uma vez, com o custo do passo.
	var varias := pedras(v).slice(0, 8)
	for i in varias.size():
		jogar(v, varias[i], campo + Vector3(i * 1.6 - 6, 3 + i % 3, i % 2), Vector3(4, 3, -8))
	var pior := 0
	for i in 900:
		if varias.all(func(n): return n not in v.voos):
			break
		await physics_frame
		var t := Time.get_ticks_usec()
		v.atualizar_voos(1.0 / 60)
		v.arvores.atualizar(1.0 / 60)
		pior = maxi(pior, Time.get_ticks_usec() - t)
	conferir(varias.all(func(n): return n not in v.voos) and v.arvores.corpos.is_empty() and v.arvores.obstaculos == null, "%d pedras juntas param e não sobra corpo (pior passo %.1f ms)" % [varias.size(), pior / 1000.0])
	v.free()
	await testar_a_mais()
	if sucesso:
		print("TUDO OK")
	else:
		push_error("Falha na suíte da pedra")
	quit(0 if sucesso else 1)

# Partida nova com o dobro de pedras (Jean, 26 dez): em chão livre, com caminho e longe da praça. Save antigo fica como era.
func testar_a_mais() -> void:
	var v = await ilha()
	v.queue_free()
	await process_frame
	v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	var antigo := Arquivo.capturar(v)
	v.espalhar_pedras()
	var antes := {}
	for n in pedras(v):
		antes[n] = n.position
	v.realocar_fontes()
	var todas := pedras(v)
	var novas := todas.slice(6)
	conferir(todas.size() == 12 and todas.all(func(n): return v.rotinas.reservas[n] == 20), "Partida nova: 12 pedras de 20 (%d)" % todas.size())
	conferir(novas.all(func(n): return n.position == antes[n] and v.chao_de_arvore(n.position, n) and v.rotinas.posto_acessivel(v.rotinas.plano(n.position))), "As novas ficam em chão livre, com caminho")
	conferir(novas.all(func(n): return v.rotinas.plano(n.position).distance_to(v.cidade.praca.centro) >= 38.0 and not v.construcao.ligado(v.rotinas.plano(n.position), true)), "Longe da praça e fora das ruas")
	conferir(novas.all(func(n): return absf(meio(v, n).y - v.solo_em(n.position).y) < 1.0), "Apoiadas no chão")
	var novo := Arquivo.capturar(v)
	Pronta.restaurar(v, antigo)
	conferir(pedras(v).size() == 6, "Save de antes continua com as seis")
	Pronta.restaurar(v, novo)
	conferir(pedras(v).size() == 12, "E o novo volta com as doze")
	v.free()
