extends SceneTree

# Jean, 1 jan: pôr uma obra não faz ninguém parar nem largar a carga. Caminho livre, a pessoa nem percebe; tapado, dá a
# volta pro mesmo destino; sem volta nenhuma, solta a reserva, segura a carga e procura outro destino.
# Rodar: godot --headless --path godot --script res://tests/desvio_test.gd
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const PASSO := 1.0 / 60
const MEIO := Vector2(34, 37)
var sucesso := true
var casos := 0

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://alcance.gd").livre = true
	preload("res://avora.gd").pronta = Pronta
	testar.call_deferred()

func ilha(gente := 6):
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	Pronta.estoque(v).madeira = 60
	Pronta.estoque(v).pedra = 30
	v.ciclo.hora = 200.0
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	while v.rotinas.moradores.size() < gente:
		v.rotinas.registrar(v.criar_aldeao(chao(v, v.construcao.praca.centro + Vector2.from_angle(v.rotinas.moradores.size()) * 3)), null)
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor")
		parar(m)
	for n: Node3D in v.caixas.keys():
		if n.scene_file_path != v.ALDEAO.resource_path and plano(n.position).distance_to(MEIO) < 26:
			v.remover_arvore(n)
	return v

func soltar(v) -> void:
	casos += 1
	v.queue_free()
	await process_frame

# Fora da conta: não recebe serviço nem anda.
func parar(m) -> void:
	m.esperar()
	m.tempo = 99999.0

func chao(v, q: Vector2):
	return v.solo_em(Vector3(q.x, 0, q.y))

func plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func erguer(v, tipo: String, q: Vector2, giro := 0.0) -> Dictionary:
	var c = v.construcao
	c.cancelar()
	c.selecionar(tipo)
	c.giro_manual = true
	c.angulo = giro
	c.atualizar(chao(v, q))
	if not c.local_livre:
		conferir(false, "%s devia caber em %s: %s" % [tipo, q, c.aviso.text])
		return {}
	c.confirmar()
	return c.obras.back()

func cercar(v, q: Vector2, raio: float) -> void:
	for lado: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var meia := Vector2(0.6, raio + 0.6) if lado.y == 0 else Vector2(raio + 0.6, 0.6)
		var lote := Rect2(q + lado * raio - meia, meia * 2.0)
		v.fixos.append(lote)
		v.rotinas.bloquear(lote)

func dentro(v, o: Dictionary, m, folga := 0.0) -> bool:
	return v.construcao.no_lote_girado(o.modelo, v.construcao.fichas[o.tipo], plano(m.corpo.position), folga)

func andar(v, segundos: float, pronto := Callable()) -> bool:
	for i in ceili(segundos / PASSO):
		v._physics_process(PASSO)
		if i % 60 == 0:
			await process_frame
		if pronto.is_valid() and pronto.call():
			return true
	return false

func testar() -> void:
	for caso in [ao_lado_da_rua, no_meio_do_caminho, saindo_de_casa, destino_cercado, cercado_de_noite, multidao]:
		await caso.call()
	conferir(casos == 6, "Os seis casos foram até o fim")
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func frete(v, m, obra: Dictionary, tipo: String, qtd: int, retirado := true) -> void:
	var n: Node3D = Pronta.armazem(v)
	m.obra = obra
	m.frete = {n = n, saldo = v.armazens.saldo(n, tipo), tipo = tipo, qtd = qtd, retirado = retirado, destino = v.rotinas.posto_de_obra(obra, 0)}
	if not retirado:
		m.frete.saldo.reservar(m.get_instance_id(), qtd)

# Gente na rua, uma casa encostada nela: nada muda, nem o rumo.
func ao_lado_da_rua() -> void:
	var v = await ilha()
	var r = v.rotinas
	Pronta.rua(v)
	var via: Dictionary = v.construcao.vias.back()
	var eixo: Vector2 = via.a.direction_to(via.b)
	var falhas := []
	for k in 3:
		var m = r.moradores[k]
		var obra := {alvo = chao(v, via.b), tipo = "Casa", modelo = Node3D.new(), entregue = {madeira = 0, pedra = 0}, custo = {madeira = 9, pedra = 0}}
		m.corpo.position = chao(v, via.a + eixo * 0.5)
		m.corpo.rotation.y = atan2(eixo.x, eixo.y)
		m.obra = obra
		m.frete = {n = Pronta.armazem(v), saldo = Pronta.estoque(v), tipo = ["madeira", "pedra", "madeira"][k], qtd = 3, retirado = true, destino = obra.alvo}
		r.iniciar_rota(m, r.calcular_rota(m.corpo.position, obra.alvo, "canteiro", 0.0), obra.alvo, "canteiro")
		for i in 30:
			r.andar(m, PASSO)
		var antes := [m.caminho.duplicate(), m.estado, m.frete.duplicate(), m.velocidade, m.corpo.position]
		var raio: float = v.construcao.fichas["Casa"].raio_mundo()
		var lado: float = via.raio + raio + 0.1
		var q: Vector2 = via.a.lerp(via.b, 0.55) + eixo.orthogonal() * lado * (1.0 if k % 2 == 0 else -1.0)
		for n: Node3D in v.caixas.keys():
			if n.scene_file_path != v.ALDEAO.resource_path and plano(n.position).distance_to(q) < 6:
				v.remover_arvore(n)
		var casa := Node3D.new()
		casa.position = chao(v, q)
		casa.rotation.y = -eixo.angle()
		v.add_child(casa)
		var lote: Rect2 = v.projecao(casa.transform * AABB(Vector3(-raio, 0, -raio), Vector3(2 * raio, 4, 2 * raio)))
		v.fixos.append(lote)
		v.construcao.obras.append({tipo = "Casa", modelo = casa, lote = lote, feito = 1.0, total = 9.0})
		r.bloquear(lote)
		v.construcao.obras.pop_back()
		if antes != [m.caminho, m.estado, m.frete, m.velocidade, m.corpo.position]:
			falhas.append([k, m.estado, m.frete])
		if r.get("desvios") != null and not r.desvios.is_empty():
			falhas.append([k, "na fila de desvio à toa"])
		r.liberar_lote(v.fixos.pop_back())
		casa.queue_free()
		obra.modelo.free()
		m.frete = {}
		parar(m)
	print("fora do esperado: ", falhas)
	conferir(falhas.is_empty(), "Obra encostada na rua: quem passa nela não para, não larga nada e não muda de rumo")
	await soltar(v)

# A casa cai bem no meio da rota de cada tipo de viagem.
func no_meio_do_caminho() -> void:
	var falhas := []
	for caso in ["madeira", "pedra", "busca", "corte", "armazém", "trigo", "passeio"]:
		var v = await ilha()
		var r = v.rotinas
		var m = r.moradores[0]
		var de := MEIO + Vector2(-9, 0.5)
		var ate := MEIO + Vector2(9, 0)
		var obra := {}
		m.corpo.position = chao(v, de)
		match caso:
			"madeira", "pedra":
				obra = erguer(v, "Casa", MEIO + Vector2(11, 0))
				obra.vazio = true
				frete(v, m, obra, caso, 3)
				r.ir(m, m.frete.destino, "canteiro")
			"busca":
				# Do lado de lá, indo buscar no armazém: a madeira segue reservada pra ele.
				obra = erguer(v, "Casa", MEIO + Vector2(11, 0))
				obra.vazio = true
				m.corpo.position = chao(v, ate + Vector2(-3, 0))
				frete(v, m, obra, "madeira", 3, false)
				r.ir(m, m.frete.n.position, "retirar")
			"corte":
				m.tipo = "madeira"
				m.fonte = r.reservas.keys().filter(func(n): return v.mata.e_arvore(n))[0]
				m.fonte.position = chao(v, ate)
				m.meta_corte = 2
				r.ir(m, m.fonte.position, "buscar", 1.0)
			"armazém":
				m.corpo.position = chao(v, ate)
				m.tipo = "madeira"
				m.carga = 4
				v.armazens.despachar(m)
			"trigo":
				m.corpo.position = chao(v, ate)
				m.trigo = 9
				v.celeiros.despachar(m)
			"passeio":
				m.disponivel_em = INF
				r.ir(m, chao(v, ate), "passear")
		if m.caminho.is_empty():
			falhas.append([caso, "sem rota no começo"])
			await soltar(v)
			casos -= 1
			continue
		for i in 20:
			v._physics_process(PASSO)
		var meio: Vector2 = r.ponto_adiante(m.caminho, plano(m.corpo.position), 6.0)
		var fim: Vector2 = m.caminho[-1]
		var antes := [m.estado, m.alvo, m.obra, m.frete.duplicate(), m.carga, m.trigo, m.fonte, m.entrega]
		var saldo = m.frete.get("saldo")
		var pilhas: int = v.lenha.pilhas.size()
		var nova := erguer(v, "Casa", meio, 0.4)
		nova.vazio = true
		var visto := {parou = 0.0, entrou = false, pulo = 0.0, p = m.corpo.position}
		var chegou: bool = await andar(v, 40.0, func() -> bool:
			visto.entrou = visto.entrou or dentro(v, nova, m)
			visto.pulo = maxf(visto.pulo, visto.p.distance_to(m.corpo.position))
			if visto.p.is_equal_approx(m.corpo.position) and not m.girar_antes:
				visto.parou += PASSO
			visto.p = m.corpo.position
			if m.estado != antes[0] or m.caminho.is_empty():
				return true
			if [m.estado, m.alvo, m.obra, m.frete, m.carga, m.trigo, m.fonte, m.entrega] != antes:
				visto.mudou = [m.estado, m.frete, m.carga]
			if saldo != null and not m.frete.retirado and saldo.reservas.get(m.get_instance_id(), 0) != 3:
				visto.reserva = saldo.reservas
			return false)
		if not chegou or plano(m.corpo.position).distance_to(fim) > 1.5:
			falhas.append([caso, "não chegou ao destino", m.estado, plano(m.corpo.position), fim])
		if visto.parou > 0.1 or visto.entrou or visto.pulo > 0.2 or visto.has("mudou") or visto.has("reserva"):
			falhas.append([caso, visto])
		if v.lenha.pilhas.size() > pilhas:
			falhas.append([caso, "pilha no chão"])
		await soltar(v)
		casos -= 1
	print("fora do esperado: ", falhas)
	conferir(falhas.is_empty(), "Obra no meio do caminho: dá a volta com a mesma carga, tarefa e reserva, e chega")
	casos += 1

func saindo_de_casa() -> void:
	var v = await ilha()
	var r = v.rotinas
	var m = r.moradores[0]
	var obra := erguer(v, "Casa", MEIO + Vector2(8, 0))
	obra.vazio = true
	m.corpo.position = m.pouso.global_position
	var destino: Vector3 = r.posto_de_obra(obra, 0)
	m.obra = obra
	frete(v, m, obra, "madeira", 3)
	m.frete.destino = destino
	r.sair_para(m, r.calcular_rota(r.frente_da_casa(m), destino, "canteiro", 0.0), destino, "canteiro")
	var rota: PackedVector2Array = m.depois_de_sair.caminho
	var nova := erguer(v, "Casa", rota[-7] - Vector2(1, 0), 0.3)
	nova.vazio = true
	var tinha: int = obra.entregue.madeira
	var visto := {entrou = false}
	var chegou: bool = await andar(v, 90.0, func() -> bool:
		visto.entrou = visto.entrou or dentro(v, nova, m)
		return m.frete.is_empty() or m.estado not in ["sair", "canteiro"])
	conferir(chegou and not visto.entrou and obra.entregue.madeira >= tinha + 3, "Saindo de casa com a rota já escolhida: dá a volta e entrega")
	await soltar(v)

func destino_cercado() -> void:
	var v = await ilha()
	var r = v.rotinas
	var falhas := []
	for caso in ["madeira", "pedra", "busca"]:
		var q := MEIO + Vector2(0, {madeira = -9, pedra = 0, busca = 9}[caso])
		var obra := erguer(v, "Casa", q)
		obra.vazio = true
		var m = r.moradores[0]
		m.corpo.position = chao(v, q + Vector2(-11, 0))
		frete(v, m, obra, "pedra" if caso == "pedra" else "madeira", 3, caso != "busca")
		var saldo = m.frete.saldo
		var antes: int = saldo.quantidade
		r.ir(m, m.frete.destino, "canteiro" if caso != "busca" else "retirar")
		var pilhas: int = v.lenha.pilhas.size()
		cercar(v, q, 6.0)
		v._physics_process(PASSO)
		if caso == "busca":
			if saldo.reservas.has(m.get_instance_id()) or not m.frete.is_empty():
				falhas.append([caso, "reserva presa", saldo.reservas])
		else:
			if not m.obra.is_empty() or m.carga != 3 or m.estado != "entregar" or m.tipo != caso:
				falhas.append([caso, "devia levar a outro lugar", m.estado, m.carga, m.frete])
			var guardou: bool = await andar(v, 90.0, func() -> bool: return m.carga == 0)
			if not guardou or saldo.quantidade != antes + 3:
				falhas.append([caso, "não guardou", antes, saldo.quantidade])
		if v.lenha.pilhas.size() != pilhas:
			falhas.append([caso, "pilha no chão"])
		parar(m)
		v.construcao.demolicao.demolir_obra(obra, {})
	print("fora do esperado: ", falhas)
	conferir(falhas.is_empty(), "Destino cercado: solta a reserva na hora e leva a carga pro armazém")
	await soltar(v)

func cercado_de_noite() -> void:
	var v = await ilha()
	var r = v.rotinas
	var obra := erguer(v, "Casa", MEIO)
	obra.vazio = true
	var m = r.moradores[0]
	m.corpo.position = chao(v, MEIO + Vector2(-11, 0))
	# Nem pra erguer: o reprodutor só termina a entrega.
	v.oficios.dar(m, "reprodutor")
	m.tempo = 0.0
	frete(v, m, obra, "madeira", 3)
	r.ir(m, m.frete.destino, "canteiro")
	cercar(v, plano(Pronta.armazem(v).position), 7.0)
	var pilhas: int = v.lenha.pilhas.size()
	cercar(v, MEIO, 6.0)
	# Abastecida: as obras também não querem a carga dele.
	obra.entregue = obra.custo.duplicate()
	await andar(v, 8.0)
	conferir(m.carga == 3 and m.sem_vaga and v.lenha.pilhas.size() == pilhas, "Sem destino nenhum, de dia: fica com a carga na mão")
	r.noite = true
	for i in 600:
		r.atualizar(PASSO)
	var no_chao := 0
	for n in v.lenha.pilhas:
		no_chao += v.lenha.pilhas[n].quantidade
	conferir(m.carga == 0 and v.lenha.pilhas.size() == pilhas + 1 and no_chao >= 3, "E de noite põe em pilha, como com tudo cheio")
	await soltar(v)

# A vila inteira na rua, cruzando o mesmo lugar: ninguém larga nada e as buscas se espalham pelos passos.
func multidao() -> void:
	var v = await ilha(160)
	var r = v.rotinas
	var obra := erguer(v, "Casa", MEIO + Vector2(12, 0))
	obra.vazio = true
	for i in r.moradores.size():
		var m = r.moradores[i]
		m.corpo.position = chao(v, MEIO + Vector2(-5 - 0.5 * (i / 16), (i % 16) * 0.3 - 2.4))
		frete(v, m, obra, "madeira", 2)
		r.ir(m, m.frete.destino, "canteiro")
	var pilhas: int = v.lenha.pilhas.size()
	var nova := erguer(v, "Casa", MEIO, 0.5)
	nova.vazio = true
	var fila: int = r.desvios.size() if r.get("desvios") != null else -1
	# Salvar no meio: nenhuma rota guardada passa por dentro da obra.
	var salvo: Dictionary = Arquivo.capturar(v)
	var ficha = v.construcao.fichas["Casa"]
	var atravessa: int = salvo.cidades[0].pessoas.filter(func(p):
		var de := plano(p.corpo.pose.origin)
		for ate in p.frete.caminho if p.has("frete") else PackedVector2Array():
			for k in 41:
				if v.construcao.no_lote_girado(nova.modelo, ficha, de.lerp(ate, k / 40.0), 0.0):
					return true
			de = ate
		return false).size()
	print("na fila: ", fila, ", rotas guardadas atravessando: ", atravessa)
	var visto := {entrou = 0, parados = 0, pior = 0.0}
	await andar(v, 12.0, func() -> bool:
		visto.entrou = maxi(visto.entrou, r.moradores.filter(func(m): return dentro(v, nova, m)).size())
		visto.parados = maxi(visto.parados, r.moradores.filter(func(m): return m.estado == "espera" and not m.frete.is_empty()).size())
		return false)
	var levam: int = r.moradores.reduce(func(a, m): return a + m.frete.get("qtd", 0) + m.carga, 0) + obra.entregue.madeira
	print("madeira: ", levam, ", dentro da obra: ", visto.entrou)
	conferir(levam == 320 and v.lenha.pilhas.size() == pilhas and visto.entrou == 0, "Multidão: ninguém larga a carga nem atravessa a obra")
	conferir(atravessa == 0, "Salvar logo depois não guarda rota atravessando a obra")
	await soltar(v)
