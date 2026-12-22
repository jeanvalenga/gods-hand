extends RefCounted

# Revisão 3A: cada passo de física vale 1/60 s de simulação em qualquer velocidade (2× e 3× só
# fazem mais passos por segundo real), então a conversão usa 60 e não os passos por segundo do motor.
const PASSOS_POR_SEGUNDO := 60.0

# Item 25 (21 dez): aldeão que desliza com a pose parada. Usado pelo teste headless
# (tests/animacao_test.gd) e pelo diagnóstico no jogo (diagnostico_deslize.gd).
#
# Conta só os quadros em que a física andou (revisão do GPT, 21 dez): o corpo anda no passo
# de física (60 Hz). Acima de 60 fps há quadros sem passo de física, sem deslocamento, que antes
# zeravam a contagem e escondiam o deslize a 144 fps.
#
# Um episódio começa quando o aldeão se desloca LIMITE passos de física seguidos sem a animação
# avançar (ou sem a perna mexer). Passos em que a simulação dele foi pulada não contam. Enquanto o problema continua não gera outro registro; o
# episódio só fecha depois de FIM passos seguidos sem deslizar.
const LIMITE := 10
const FIM := 120
const MOVIMENTO_MINIMO := 0.005

var anterior := {}
var seguidos := {}
var limpos := {}
# Morador -> dados do episódio aberto (quadro em que começou).
var episodios := {}
var ultimo_passo := -1
var passos_andando := 0
# Dos passos andando, quantos foram com o aldeão no lote da multidão (cidade com mais de 60).
var passos_no_lote := 0
var total := 0
# Só conta quem está dentro da visão da câmera (diagnóstico no jogo). O teste olha todos.
var so_na_tela := false

# Chamar uma vez por quadro. Devolve {"novos": [...], "fechados": [...]}, cada item um Dictionary.
func observar(rotinas, camera: Camera3D) -> Dictionary:
	var novos: Array[Dictionary] = []
	var fechados: Array[Dictionary] = []
	var passo := Engine.get_physics_frames()
	if passo == ultimo_passo:
		return {"novos": novos, "fechados": fechados}
	var passos_desde := passo - ultimo_passo if ultimo_passo >= 0 else 1
	ultimo_passo = passo
	var planos: Array = camera.get_frustum() if so_na_tela and camera else []
	var vivos := {}
	for m in rotinas.moradores:
		vivos[m] = true
		var corpo: Node3D = m.corpo
		var player: AnimationPlayer = m.player
		var rig: Skeleton3D = m.postura.ossos
		var perna := rig.find_bone("UpperLeg.L")
		var estado := [corpo.position, player.current_animation_position if player.is_playing() else -INF, rig.get_bone_global_pose(perna).basis]
		var a = anterior.get(m)
		anterior[m] = estado
		var deslizando := false
		# Passo em que a simulação dele foi pulada de propósito (longe ou fora da tela a IA roda a
		# cada 3 ou 6 passos, e o tempo fica em dt_pendente): o corpo não anda, então esse passo
		# não conta nem como deslize nem como limpo. Antes ele zerava a contagem e escondia o
		# congelamento acima de 45 m (revisão do GPT, 21 dez).
		var pulado: bool = m.dt_pendente > 0.0
		var mov := 0.0
		# Com a malha individual escondida no lote (multidão), o esqueleto fica desligado de
		# propósito: ali só o tempo da animação tem que andar (é ele que escolhe o quadro do lote).
		# Antes o monitor pulava quem estava no lote e não via o congelamento do item 25.
		var lote_antes: bool = a != null and a[3]
		estado.append(m.em_lote)
		if a != null and corpo.visible and lote_antes == m.em_lote and (planos.is_empty() or na_tela(planos, corpo.position)):
			mov = Vector2(estado[0].x - a[0].x, estado[0].z - a[0].z).length()
			if mov > MOVIMENTO_MINIMO:
				passos_andando += 1
				if m.em_lote:
					passos_no_lote += 1
				var tempo_parado: bool = is_inf(estado[1]) or absf(estado[1] - a[1]) < 1e-6
				deslizando = tempo_parado or (not m.em_lote and (estado[2] as Basis).is_equal_approx(a[2]))
		if deslizando:
			seguidos[m] = seguidos.get(m, 0) + 1
			limpos[m] = 0
		elif pulado and mov <= MOVIMENTO_MINIMO and seguidos.has(m):
			pass
		else:
			seguidos[m] = 0
			limpos[m] = limpos.get(m, 0) + 1
		if seguidos[m] >= LIMITE and not episodios.has(m):
			total += 1
			var dados := descrever(rotinas, m, camera, mov * PASSOS_POR_SEGUNDO / maxf(passos_desde, 1))
			dados["inicio"] = passo
			episodios[m] = dados
			novos.append(dados)
		elif episodios.has(m) and limpos[m] >= FIM:
			var dados: Dictionary = episodios[m]
			fechados.append({"aldeao": dados["aldeao"], "segundos": float(passo - dados["inicio"] - FIM) / PASSOS_POR_SEGUNDO})
			episodios.erase(m)
	# Aldeão que saiu da lista (morreu ou foi removido) não fica preso nos dicionários.
	for m in anterior.keys():
		if not vivos.has(m):
			anterior.erase(m)
			seguidos.erase(m)
			limpos.erase(m)
			episodios.erase(m)
	return {"novos": novos, "fechados": fechados}

func na_tela(planos: Array, p: Vector3) -> bool:
	for plano in planos:
		if (plano as Plane).distance_to(p) > 0.5:
			return false
	return true

# Tudo o que ajuda a entender o deslize: rotina, distância da câmera, fps, animação, LOD e velocidade.
func descrever(rotinas, m, camera: Camera3D, velocidade_medida: float) -> Dictionary:
	var player: AnimationPlayer = m.player
	var corpo: Node3D = m.corpo
	var distancia := corpo.global_position.distance_to(camera.global_position) if camera else -1.0
	var modos := {AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS: "fisica", AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE: "quadro", AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL: "manual"}
	var malha := ""
	for mi in corpo.find_children("*", "MeshInstance3D", true, false):
		var inst := mi as MeshInstance3D
		malha = "lod_bias %.2f vis %s faixa %.0f-%.0f" % [inst.lod_bias, inst.is_visible_in_tree(), inst.visibility_range_begin, inst.visibility_range_end]
		break
	return {
		"aldeao": rotinas.moradores.find(m),
		"rotina": m.estado,
		"distancia": distancia,
		"fps": Engine.get_frames_per_second(),
		"animacao": player.current_animation,
		"posicao_animacao": player.current_animation_position if player.is_playing() else -1.0,
		"duracao_animacao": player.current_animation_length if player.is_playing() else -1.0,
		"tocando": player.is_playing(),
		"player_ativo": player.active,
		"ritmo": player.speed_scale,
		"modo_player": modos.get(player.callback_mode_process, str(player.callback_mode_process)),
		"anim_pendente": m.anim_pendente,
		"em_lote": m.em_lote,
		"camada_procedural": m.postura.active,
		"influencia": m.postura.influence,
		"velocidade_rotina": m.velocidade,
		"velocidade_medida": velocidade_medida,
		"lod_limite": rotinas.vila.get_viewport().mesh_lod_threshold if rotinas.vila.is_inside_tree() else -1.0,
		"malha": malha,
		"moradores": rotinas.moradores.size(),
	}

static func linha(d: Dictionary) -> String:
	return "aldeao %d | rotina %s | dist %.1f m | %d fps | anim %s %.2f/%.2f tocando %s ativo %s ritmo %.2f modo %s pendente %.3f | lote %s | procedural %s inf %.2f | vel rotina %.2f medida %.2f m/s | lod %.2f %s | moradores %d" % [
		d["aldeao"], d["rotina"], d["distancia"], d["fps"], d["animacao"], d["posicao_animacao"], d["duracao_animacao"],
		d["tocando"], d["player_ativo"], d["ritmo"], d["modo_player"], d["anim_pendente"], d["em_lote"],
		d["camada_procedural"], d["influencia"], d["velocidade_rotina"], d["velocidade_medida"],
		d["lod_limite"], d["malha"], d["moradores"]]
