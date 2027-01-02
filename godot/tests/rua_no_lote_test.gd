extends "res://tests/oficios_test.gd"

# Jean, 26 dez (print): com uma rua nova do lado, os aldeões iam rezar pela grama. A caixa do lote do templo (reta no
# mundo, com ele girado) fechava a rua em volta dele na grade, e não havia rota por ela.
# Rodar: godot --headless --path godot --script res://tests/rua_no_lote_test.gd
var c
var r
const MINIMO := 8.6 * 0.85
const PERTO_DO_TEMPLO := 9.5

func rua(pontos: Array) -> Dictionary:
	var trilha := PackedVector2Array()
	for p in pontos:
		trilha.append(c.cidade(p.x, p.y))
	var feitos := []
	var pagos := []
	for k in maxi(1, ceili(c.comprimento_da_trilha(trilha) / c.TRECHO - 0.001)):
		feitos.append(c.TRABALHO_TRECHO)
		pagos.append(true)
	c.restaurar({tipo = "Estrada", piso = "ladrilho", transform = Transform3D(), lote = Rect2(), feito = 0.0, feitos = feitos, pagos = pagos, pontos = trilha})
	return c.historico.back()

# Prédio no ponto (u, v) da cidade ou no lugar livre mais perto. Sem o ímã, pra ficar onde a cena pede.
func predio(v, tipo: String, uv: Vector2, pronto := true) -> Dictionary:
	c.selecionar(tipo)
	c.sem_ima = tipo == "Templo"
	for raio in 7:
		for i in maxi(1, raio * 8):
			var q: Vector2 = c.cidade(uv.x, uv.y) + Vector2.RIGHT.rotated(TAU * i / 8) * raio * 0.5
			c.atualizar(chao(v, q))
			if not c.valido:
				continue
			c.confirmar()
			c.sem_ima = false
			var o: Dictionary = c.obras.back()
			if pronto:
				o.entregue = o.custo.duplicate()
				c.trabalhar(o, o.total)
			return o
	c.cancelar()
	c.sem_ima = false
	return {}

# Rua que dá a volta no templo, colada nele: sai da praça e volta pra ela, com as quinas em arco.
func anel() -> Dictionary:
	var quinas := [Vector2(10, -11), Vector2(25.7, -11), Vector2(25.7, -26.6), Vector2(9.5, -26.6), Vector2(9.5, -12)]
	var pontos := [quinas[0]]
	for i in range(1, 4):
		var a: Vector2 = quinas[i] + quinas[i].direction_to(quinas[i - 1]) * 4.0
		var b: Vector2 = quinas[i] + quinas[i].direction_to(quinas[i + 1]) * 4.0
		for k in 7:
			pontos.append(a.lerp(quinas[i], k / 6.0).lerp(quinas[i].lerp(b, k / 6.0), k / 6.0))
	pontos.append(quinas[-1])
	return rua(pontos)

func ligacao() -> Dictionary:
	return rua([Vector2(21.75, -1), Vector2(21.75, -11)])

func limpar(v) -> void:
	c = v.construcao
	r = v.rotinas
	# A rua da vila, que passa ao lado, e o lugar do templo vago.
	Pronta.rua(v)
	for nome in ["Casa4", "Casa5"]:
		var n: Node3D = v.get_node(nome)
		c.demolicao.demolir({predio = n, obra = c.demolicao.obra_de(n)})
	for n in v.caixas.duplicate():
		var p: Vector2 = c.praca.plano(plano(n.position))
		if n in r.reservas and Rect2(6, -36, 34, 42).has_point(p):
			v.remover_arvore(n)

# Metros da rota fora do calçamento.
func fora_da_rua(rota: PackedVector2Array, de: Vector2) -> float:
	var fora := 0.0
	for q in rota:
		var n := maxi(1, ceili(de.distance_to(q) / 0.1))
		for k in n:
			var p := de.lerp(q, (k + 0.5) / n)
			if not c.ligado(p) and (r.vila.templo == null or p.distance_to(plano(r.vila.templo.position)) > PERTO_DO_TEMPLO):
				fora += de.distance_to(q) / n
		de = q
	return fora

# De mais perto da praça ou de mais longe da ligação que isso, o atalho pela grama é mesmo o caminho mais curto. A
# chegada, já do lado do templo, não conta: o lugar de rezar fica na grama.
func vai_pela_rua(v, caso: String) -> void:
	var piores := []
	for u in [18.0, 21.75, 26.0]:
		var de := chao(v, c.cidade(u, 0))
		var rota: PackedVector2Array = r.calcular_rota(de, v.templo.position, "templo", MINIMO)
		piores.append(snappedf(fora_da_rua(r.suavizar(rota, plano(de)), plano(de)), 0.1) if rota.size() else INF)
	conferir(piores.max() < 1.0, "%s: metros na grama %s" % [caso, piores])

func fechadas() -> Dictionary:
	var lista := {}
	for x in range(-60, 100):
		for z in range(-60, 100):
			var id := Vector2i(x, z)
			lista[id] = [r.mapa.is_point_solid(id), r.emergencia.is_point_solid(id), r.rede.is_point_solid(id)]
	return lista

# A grade depois de mexer é a mesma que sai do zero, como ao abrir o save?
func igual_ao_zero(caso: String) -> void:
	var antes := fechadas()
	for g in [r.mapa, r.emergencia, r.rede, r.vila.tutu.mapa]:
		g.region = Rect2i(0, 0, 1, 1)
		g.update()
	r.temporarios.clear()
	r.preparar_mapa()
	var depois := fechadas()
	var outras := antes.keys().filter(func(id): return antes[id] != depois[id])
	conferir(outras.is_empty(), "%s: grade igual à do save, %d diferentes %s" % [caso, outras.size(), outras.slice(0, 4)])

# Ninguém ganha caminho por dentro de prédio.
func dentro_de_predio(v) -> int:
	var n := 0
	for o in c.historico:
		if o.tipo == "Estrada" or o.tipo == "Campo":
			continue
		var meio: float = c.fichas[o.tipo].raio_mundo() - 0.01
		for x in range(-9, 10):
			for z in range(-9, 10):
				var id := Vector2i((plano(o.modelo.position) + Vector2(x, z)).round())
				var local := (Vector2(id) - plano(o.modelo.position)).rotated(o.modelo.rotation.y).abs()
				var fora: float = Vector2(local).length() if c.fichas[o.tipo].redondo else maxf(local.x, local.y)
				n += int(fora <= meio and not r.mapa.is_point_solid(id))
	return n

func testar() -> void:
	# Templo primeiro, ruas depois, como no print.
	var v = await ilha(16)
	limpar(v)
	conferir(not predio(v, "Templo", Vector2(18, -18.8)).is_empty(), "Templo no lugar")
	var volta := anel()
	var liga := ligacao()
	vai_pela_rua(v, "Rua depois do templo")
	conferir(dentro_de_predio(v) == 0, "Nenhum caminho por dentro do templo")
	igual_ao_zero("Rua depois do templo")
	# Casas na beira da rua, depois dela.
	for q in [Vector2(29, -11), Vector2(30.5, -18.5), Vector2(25, -4.5), Vector2(16, -4.5)]:
		predio(v, "Casa", q)
	vai_pela_rua(v, "Com as casas")
	conferir(dentro_de_predio(v) == 0, "Nenhum caminho por dentro das casas")
	igual_ao_zero("Com as casas")
	# Sem a rua, a caixa volta a fechar.
	c.demolicao.tirar_estrada(liga)
	c.demolicao.tirar_estrada(volta)
	igual_ao_zero("Ruas demolidas")
	conferir(not r.mapa.is_point_solid(Vector2i((plano(v.templo.position) + Vector2(8, 8)).round())), "A quina da caixa não fecha a grama")
	await fim(v)
	# Rua primeiro, templo depois.
	v = await ilha(16)
	limpar(v)
	anel()
	ligacao()
	var o := predio(v, "Templo", Vector2(18, -18.8), false)
	conferir(not o.is_empty(), "Templo entre as ruas")
	# Gente parada na rua ao lado, no ponto mais perto do lote, não segura a obra.
	var m = r.moradores[0]
	var na_beira = null
	for id: Vector2i in r.vias_da_celula:
		if r.rua_pronta(id) and not r.mapa.is_point_solid(id) and (na_beira == null or plano(o.alvo).distance_to(id) < plano(o.alvo).distance_to(na_beira)):
			na_beira = Vector2(id)
	if na_beira != null:
		for outro in r.moradores:
			outro.esperar()
			outro.corpo.position = chao(v, c.cidade(0, 0))
		m.corpo.position = chao(v, na_beira)
		v.tutu.corpo.position = chao(v, c.cidade(-8, 0))
		r.esvaziar_lotes()
	conferir(na_beira != null and o.vazio, "Gente na rua ao lado não segura a obra (%s)" % na_beira)
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total)
	vai_pela_rua(v, "Rua antes do templo")
	igual_ao_zero("Rua antes do templo")
	await fim(v)
	if sucesso and casos == 2:
		print("TUDO OK")
	quit(0 if sucesso else 1)
