extends SceneTree

# Item 25 (21 dez): aldeão que desliza com a pose parada. Monitor automático: numa partida nova,
# ninguém visível pode se deslocar por 10 quadros seguidos sem a animação avançar nem a perna mexer.
# Rodar também com outros ritmos de quadro (ex.: --fixed-fps 30 e 144), que mudam quantos
# passos de física cabem em cada quadro.
# godot --headless --fixed-fps 60 --path godot --script res://tests/animacao_test.gd
const QUADROS := 4000
const LIMITE := 10

func _initialize() -> void:
	testar.call_deferred()

func testar() -> void:
	seed(7)
	var j = preload("res://partida.tscn").instantiate()
	j.caminho = "user://animacao-%d.save" % Time.get_ticks_usec()
	root.add_child(j)
	await physics_frame
	await physics_frame
	var v = j.vila
	j.abrir()
	j.comecar()
	var r = v.rotinas
	r.preparar_mapa()
	var anterior := {}
	var seguidos := {}
	var andando := 0
	var falhas: Array[String] = []
	for f in QUADROS:
		await process_frame
		for m in r.moradores:
			var corpo: Node3D = m.corpo
			var player: AnimationPlayer = m.player
			var rig: Skeleton3D = m.postura.ossos
			var perna := rig.find_bone("UpperLeg.L")
			var estado := [corpo.position, player.current_animation_position if player.is_playing() else -INF, rig.get_bone_global_pose(perna).basis]
			var a = anterior.get(m)
			anterior[m] = estado
			if a == null or not corpo.visible or m.em_lote:
				seguidos[m] = 0
				continue
			var mov := Vector2(estado[0].x - a[0].x, estado[0].z - a[0].z).length()
			if mov <= 0.005:
				seguidos[m] = 0
				continue
			andando += 1
			var parado: bool = is_inf(estado[1]) or absf(estado[1] - a[1]) < 1e-6 or (estado[2] as Basis).is_equal_approx(a[2])
			seguidos[m] = seguidos.get(m, 0) + 1 if parado else 0
			if seguidos[m] == LIMITE and falhas.size() < 10:
				falhas.append("quadro %d estado %s animação %s ritmo %.2f ativo %s modo %d" % [f, m.estado, player.current_animation, player.speed_scale, player.active, player.callback_mode_process])
	for linha in falhas:
		print("  DESLIZANDO ", linha)
	var ok := andando > 1000 and falhas.is_empty()
	print("Quadros andando ", andando, " deslizes ", falhas.size())
	print("TUDO OK" if ok else "FALHOU")
	j.queue_free()
	quit(0 if ok else 1)
