extends SceneTree

# Só a consulta ao mapa é controlada. A seleção, o descanso e as
# interrupções usam as rotinas reais, inclusive o limite de tentativas.
class RotinasTeste extends "res://rotinas.gd":
	var consultas: Array[Vector3] = []
	var bloquear_ate := 0
	var travado: Morador

	func calcular_rota(origem: Vector3, local: Vector3, estado: String, minimo: float) -> PackedVector2Array:
		if estado == "buscar":
			consultas.append(origem)
			if consultas.size() <= bloquear_ate:
				return PackedVector2Array()
			return PackedVector2Array([plano(local)])
		return super.calcular_rota(origem, local, estado, minimo)

	func andar(m: Morador, dt: float) -> void:
		if m != travado:
			super.andar(m, dt)

func _initialize() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func testar() -> void:
	seed(731)
	var v = preload("res://avora.tscn").instantiate()
	v.script_rotinas = RotinasTeste
	root.add_child(v)
	v.set_physics_process(false)
	await physics_frame
	await physics_frame
	var r: RotinasTeste = v.rotinas
	r.preparar_mapa()
	var arvore: Node3D = r.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("pedra.glb"))[0]
	r.reservas.clear()
	v.mata.frutas.clear()
	var casas = v.construcao.casas_em_ordem()
	for i in range(3, 40):
		r.nascer(casas[i % casas.size()])
	var m = r.moradores[0]
	m.estado = "livre"
	m.corpo.position = r.frente_da_casa(m)
	for outro in r.moradores.slice(1):
		outro.tempo = 100
	for i in 50:
		r.atualizar(0.1)
		if m.estado == "em_casa":
			break
	var ok: bool = m.sem_tarefa and not m.corpo.visible and m.tempo >= r.DESCANSO_EM_CASA.x and m.tempo <= r.DESCANSO_EM_CASA.y
	print("Sem fonte: descanso em casa ", ok)
	for outro in r.moradores.slice(1, 14):
		outro.estado = "rezar"
		outro.alvo = v.desejos.no.position
	for i in 220:
		r.atualizar(0.1)
		# R4: pode sair para o tempo livre (passeio), nunca para ficar livre ou esperando à toa.
		ok = ok and (m.estado == "em_casa" and not m.corpo.visible or m.estado in ["sair", "passear", "passeio_pausa", "voltar", "entrar"])
	print("Sem tarefa ou vaga de oração, continua em casa ou passeia ", ok)
	for outro in r.moradores:
		outro.corpo.position = outro.casa.global_position
		outro.oficio = "lenhador"
		outro.estado = "em_casa"
		outro.corpo.hide()
		outro.sem_tarefa = true
		outro.tempo = 20
	arvore.position = r.frente_da_casa(m) + Vector3(0,0,10)
	r.reservas[arvore] = 12
	r.bloquear_ate = 9
	for i in 3:
		r.atualizar(0.25)
		ok = ok and r.consultas.size() == (i+1)*3
	for i in 16:
		r.atualizar(0.25)
	ok = ok and r.consultas.size() == 9 and r.moradores.all(func(a): return not a.corpo.visible)
	ok = ok and r.tentativas[arvore.get_instance_id()].falharam.is_empty()
	print("Três trios e pausa sem acordar ninguém ",ok)
	for i in 4:
		r.atualizar(0.25)
	var ativos := r.moradores.filter(func(a): return a.corpo.visible)
	ok = ok and ativos.size() == 1 and ativos[0].fonte == arvore and r.consultas.size() == 12
	print("Uma árvore, um morador ",ok)
	if not ativos.is_empty():
		r.travado = ativos[0]
		for i in 23:
			r.atualizar(0.25)
		var substitutos := r.moradores.filter(func(a): return a.fonte == arvore)
		ok = ok and r.travado.fonte == null and substitutos.size() == 1
		print("Trava libera a reserva para outro ", ok)
		if not substitutos.is_empty():
			v.segurado = substitutos[0].corpo
			r.atualizar(0.1)
			ok = ok and substitutos[0].fonte == null
			v.segurado = null
	# Mais de cinco segundos andando sem perder a reserva.
	m.esperar()
	m.corpo.position = Vector3(6,14,24)
	r.iniciar_rota(m,PackedVector2Array([Vector2(6,24),Vector2(6,34)]),Vector3(6,14,34),"buscar")
	for i in 60:
		m.corpo.position.z += 0.1
		if i == 1:
			m.caminho.remove_at(0)
		ok = ok and not r.expirou(m,0.1)
	print("Prazo acompanha o avanço ",ok)
	# A ordem de registro não pode decidir a reserva. O quarto mais
	# próximo só é avaliado se os três primeiros falharem.
	var grupo := r.moradores.slice(0, 5)
	for i in grupo.size():
		var candidato = grupo[i]
		candidato.esperar()
		candidato.disponivel_em = 0
		candidato.corpo.position = arvore.position + Vector3.RIGHT * (5-i)
	r.consultas.clear()
	r.bloquear_ate = 3
	r.orcamento = 4
	var primeiro = r.reservar(grupo,arvore,arvore.position,"buscar")
	ok = ok and primeiro == null and r.consultas.size() == 3 and r.consultas[0] == grupo[4].corpo.position
	r.relogio += r.INTERVALO
	var esperado = grupo[1]
	var proximo = r.reservar(grupo,arvore,arvore.position,"buscar")
	ok = ok and proximo == esperado and r.consultas.size() == 5
	print("Mais perto disponível no segundo grupo ",ok)
	v.free()
	if ok:
		print("TUDO OK")
	else:
		push_error("Falha nas reservas")
	quit(0 if ok else 1)
