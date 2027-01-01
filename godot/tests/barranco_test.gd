extends SceneTree

# Ninguém escala barranco (Jean, 28 dez): dá a volta, prefere o plano, a rua sempre passa e ninguém fica preso.
# godot --headless --path godot --script res://tests/barranco_test.gd [-- nome do caso ...]
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const DT := 0.1
var falhas := 0

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	executar.call_deferred()

func conferir(ok: bool, nome: String) -> void:
	print(nome, " ", ok)
	falhas += int(not ok)

func executar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["volta", "cercado", "encosta", "ladeira", "rua", "chao_novo"]:
		if pedidos.is_empty() or caso in pedidos:
			seed(43)
			await call(caso)
	if falhas == 0:
		print("TUDO OK")
	quit(mini(falhas, 1))

func ilha(gente := 6, dados := {}):
	var v = load("res://avora.tscn").instantiate()
	if not dados.is_empty():
		v.praca_salva = Arquivo.praca_de(dados)
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	if dados.is_empty():
		while v.rotinas.moradores.size() < gente:
			var m = v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
			v.acomodar(m.corpo, m.corpo.position)
	else:
		conferir(Arquivo.restaurar(v, dados), "A ilha volta")
	sem_fontes(v)
	v.celeiros.consumindo = false
	v.animo.ligado = false
	return v

# Só o material do estoque: a conta fica exata.
func sem_fontes(v) -> void:
	v.mata.frutas.clear()
	# Quem já corta uma árvore que cresceu agora larga antes de ela zerar.
	for m in v.rotinas.moradores:
		if v.rotinas.reservas.get(m.fonte, 0) > 0:
			m.esperar()
	for n in v.rotinas.reservas:
		v.rotinas.reservas[n] = 0

func fim(v) -> void:
	v.queue_free()
	await process_frame

func andar(v, segundos: float, pronto := Callable()) -> bool:
	for i in roundi(segundos / DT):
		if pronto.is_valid() and pronto.call():
			return true
		v._physics_process(DT)
	return pronto.is_valid() and pronto.call()

# Muda a altura do chão onde `quanto` (ponto -> metros) não é zero.
func mexer(v, quanto: Callable) -> void:
	var r = v.relevo
	var mexidos := {}
	for i in r.vertices.size():
		var h: float = quanto.call(Vector2(r.vertices[i].x, r.vertices[i].z))
		if h != 0.0:
			r.vertices[i].y += h
			mexidos[i] = absf(h)
			r.mudados[i] = true
	r.reconstruir(mexidos)

# Um pedaço liso e vazio, longe da vila: devolve o meio dele.
const LIVRE := 24.0
func terreno(v) -> Vector2:
	for raio in range(40, 100, 6):
		for i in 16:
			var p: Vector2 = v.cidade.praca.lugar(TAU * i / 16, raio)
			var bom := true
			for x in range(-int(LIVRE), int(LIVRE) + 1, 4):
				for z in range(-int(LIVRE), int(LIVRE) + 1, 4):
					bom = bom and v.relevo.altura_em(p.x + x, p.y + z) > 2.5 and v.fixos.all(func(f): return not f.grow(2.0).has_point(p + Vector2(x, z)))
			if bom:
				var h: float = v.relevo.altura_em(p.x, p.y)
				mexer(v, func(q):
					return h - v.relevo.altura_em(q.x, q.y) if (q - p).abs().max(Vector2.ZERO).length() < LIVRE * 1.5 and maxf(absf(q.x - p.x), absf(q.y - p.y)) < LIVRE else 0.0)
				for n in v.rotinas.reservas.keys():
					if v.rotinas.plano(n.position).distance_to(p) < LIVRE * 1.5:
						v.remover_arvore(n)
				return p
	return Vector2.INF

# Metros da rota, já suavizada, em cima de barranco, e o tamanho dela.
func pisa(v, de: Vector2, ate: Vector2, estado := "retirar") -> Vector2:
	var r = v.rotinas
	var rota: PackedVector2Array = r.calcular_rota(Vector3(de.x, 0, de.y), Vector3(ate.x, 0, ate.y), estado, 0.0)
	if rota.is_empty():
		return Vector2(INF, INF)
	rota = r.suavizar(rota, de)
	var barranco := 0.0
	var a := de
	for q in rota:
		for k in ceili(a.distance_to(q) / 0.1):
			var p := a.move_toward(q, k * 0.1)
			barranco += 0.1 * int(v.relevo.rampa_em(p.x, p.y) >= r.RAMPA_BARRANCO)
		a = q
	return Vector2(barranco, r.comprimento_da_rota(rota, de))

func muro(p: Vector2, meio: float, giro := 0.0) -> Callable:
	return func(q: Vector2) -> float:
		var l := (q - p).rotated(giro)
		return 4.0 if absf(l.x) < meio and absf(l.y) < 1.8 else 0.0

func obra(v, tipo := "Casa", de := 14) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(de, 110, 3):
		for i in 24:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.local_livre:
				c.confirmar()
				return c.obras.back()
	c.cancelar()
	return {}

# --- Casos ---------------------------------------------------------------------------------------------

func volta() -> void:
	for giro in [0.0, 0.4, PI / 4, 1.2]:
		var v = await ilha()
		var p := terreno(v)
		var frente := Vector2(0, 8).rotated(-giro)
		var livre := pisa(v, p + frente, p - frente)
		mexer(v, muro(p, 12.0, giro))
		var com := pisa(v, p + frente, p - frente)
		conferir(livre.x == 0.0 and livre.y < 20.0 and com.x < 1.6 and com.y > 25.0, "Muro a %.1f: era reto (%.0f m), agora dá a volta (%.0f m, %.1f no barranco)" % [giro, livre.y, com.y, com.x])
		var m = v.rotinas.moradores[0]
		m.esperar()
		m.corpo.position = v.solo_em(Vector3(p.x + frente.x, 0, p.y + frente.y))
		m.disponivel_em = INF
		v.rotinas.ir(m, v.solo_em(Vector3(p.x - frente.x, 0, p.y - frente.y)), "desocupar")
		var alto := 0.0
		andar(v, 60.0, func():
			alto = maxf(alto, m.corpo.position.y - v.relevo.altura_em(p.x + frente.x, p.y + frente.y))
			return m.caminho.is_empty())
		conferir(v.rotinas.plano(m.corpo.position).distance_to(p - frente) < 2.0 and alto < 1.0, "Andando de verdade também: chegou e subiu no máximo %.1f m" % alto)
		await fim(v)

# Um pedaço todo cercado: quem está dentro sai, quem está fora entra, e a árvore de dentro é cortada.
func cercado() -> void:
	var v = await ilha()
	var p := terreno(v)
	mexer(v, func(q): return 4.0 if absf(q.distance_to(p) - 9.0) < 1.8 else 0.0)
	var sai := pisa(v, p, p + Vector2(20, 0))
	var entra := pisa(v, p + Vector2(20, 0), p, "buscar")
	conferir(is_finite(sai.y) and sai.y < 40.0 and is_finite(entra.y), "Cercado sai (%.0f m) e entra (%.0f m)" % [sai.y, entra.y])
	var m = v.rotinas.moradores[0]
	for outro in v.rotinas.moradores:
		outro.esperar()
		outro.disponivel_em = INF
	m.corpo.position = v.solo_em(Vector3(p.x, 0, p.y))
	conferir(v.rotinas.ir(m, v.solo_em(Vector3(p.x + 20, 0, p.y)), "desocupar") and andar(v, 60.0, func(): return m.caminho.is_empty()) and v.rotinas.plano(m.corpo.position).distance_to(p + Vector2(20, 0)) < 2.0, "E chega lá embaixo")
	await fim(v)

# Obra encostada no barranco e coisa em cima dele: dá pra chegar.
func encosta() -> void:
	var v = await ilha()
	var p := terreno(v)
	mexer(v, func(q): return 0.0 if absf(q.x - p.x) > 22.0 or absf(q.y - p.y) > 22.0 else maxf(0.0, (q.y - p.y) * 1.2))
	var r = v.rotinas
	conferir(r.barranco(Vector2i(p + Vector2(0, 10))) and not r.barranco(Vector2i(p - Vector2(0, 10))), "A encosta é barranco, o chão embaixo não")
	conferir(is_finite(pisa(v, p - Vector2(0, 10), p + Vector2(0, 11), "buscar").y), "A árvore no meio dela tem acesso")
	var e: Vector2i = r.perto(p + Vector2(0, 1))
	conferir(not r.barranco(e), "No pé dela, a pessoa para no chão plano")
	conferir(not r.livre_para_passeio(p + Vector2(0, 11)), "Ninguém passeia nela")
	await fim(v)

# Subida leve passa, mas o plano ao lado vale mais que cortar por ela.
func ladeira() -> void:
	var v = await ilha()
	var p := terreno(v)
	var r = v.rotinas
	# Um morro comprido de uns 31 graus: por cima são 24 m, em volta uns 28.
	mexer(v, func(q): return maxf(0.0, 5.0 - 0.6 * absf(q.y - p.y)) if absf(q.x - p.x) < 4.0 else 0.0)
	var id := Vector2i((p + Vector2(0, 4)).round())
	conferir(not r.barranco(id) and r.mapa.get_point_weight_scale(id) > r.CUSTO_GRAMA, "Ladeira passa, mas custa mais (%.2f)" % r.mapa.get_point_weight_scale(id))
	var rota: PackedVector2Array = r.calcular_rota(Vector3(p.x, 0, p.y - 12), Vector3(p.x, 0, p.y + 12), "retirar", 0.0)
	var topo := 0.0
	for q in rota:
		topo = maxf(topo, v.relevo.altura_em(q.x, q.y) - v.relevo.altura_em(p.x, p.y - 12))
	conferir(topo < 2.0, "Prefere contornar o morro (subiu %.1f de 5 m)" % topo)
	conferir(pisa(v, p - Vector2(0, 12), p).y < 14.0, "Quem vai pro alto sobe reto")
	await fim(v)

func rua() -> void:
	var v = await ilha()
	var praca = v.cidade.praca
	Pronta.rua(v, 0.0, 30.0)
	var r = v.rotinas
	var de: Vector2 = praca.lugar(0.0, praca.raio + 3)
	var ate: Vector2 = praca.lugar(0.0, praca.raio + 26)
	var meio: Vector2 = praca.lugar(0.0, praca.raio + 14)
	var antes := pisa(v, de, ate)
	mexer(v, func(q): return 4.0 if absf((q - meio).dot(de.direction_to(ate))) < 1.8 and (q - meio).length() < 14.0 else 0.0)
	var depois := pisa(v, de, ate)
	conferir(not r.barranco(Vector2i(meio.round())) and absf(depois.y - antes.y) < 1.0, "Na rua passa mesmo na ladeira forte (%.0f m, era %.0f)" % [depois.y, antes.y])
	# Tirada a rua, o mesmo lugar volta a ser barranco.
	var o: Dictionary = v.construcao.historico.back()
	v.construcao.demolicao.demolir({obra = o, trecho = 0, pedacos = [{obra = o, de = 0.0, ate = v.construcao.comprimento_da_trilha(o.trilha)}]})
	var sem := pisa(v, de, ate)
	conferir(sem.y > antes.y + 5.0 and sem.x < 0.8, "Sem a rua, dá a volta (%.0f m)" % sem.y)
	await fim(v)

# Prédio aplaina o chão: a grade muda na hora, igual a medir a ilha inteira de novo.
func chao_novo() -> void:
	var v = await ilha()
	var r = v.rotinas
	Pronta.guardar(v, 100, 50)
	var mudou := 0
	# Num chão ondulado, pra todo lote ter o que aplainar.
	mexer(v, func(q): return 0.45 * sin(q.x * 0.9))
	for tipo in ["Campo", "Casa", "Campo", "Armazém", "Campo", "Templo"]:
		var antes: Dictionary = r.ladeiras.duplicate()
		obra(v, tipo, 34)
		mudou += int(r.ladeiras != antes)
	var agora: Dictionary = r.ladeiras.duplicate()
	var pesos := []
	for id in agora:
		pesos.append(r.mapa.get_point_weight_scale(id))
	r.preparar_mapa()
	var difere := 0
	for id in r.ladeiras.keys() + agora.keys():
		difere += int(not is_equal_approx(r.ladeiras.get(id, 0.0), agora.get(id, 0.0)))
	conferir(mudou > 0 and difere == 0, "As ladeiras acompanham as obras (%d mudaram o chão, %d células diferentes)" % [mudou, difere])
	conferir(range(pesos.size()).all(func(i): return is_equal_approx(pesos[i], r.mapa.get_point_weight_scale(agora.keys()[i]))), "E os custos também")
	await fim(v)
