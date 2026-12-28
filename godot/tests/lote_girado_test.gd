extends SceneTree

# Prédio em qualquer ângulo (Jean, 28 dez): "Muito perto de uma construção" só quando está mesmo, a obra e o prédio valem pela
# forma de verdade (quadrado girado; o templo, círculo), ninguém fica preso entre dois, e o save abre igual.
# Rodar: godot --headless --path godot --script res://tests/lote_girado_test.gd [-- nome do caso]
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const DT := 1.0 / 60
const TIPOS := ["Casa", "Santuário", "Totem", "Armazém", "Celeiro", "Creche", "Pedreira", "Casa de Ofícios", "Templo", "Campo"]
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://animo.gd").ligado = false
	testar.call_deferred()

func ilha(de_pe := true):
	preload("res://avora.gd").pronta = Pronta if de_pe else null
	Pronta.com_ruas = false
	seed(5)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	for i in 4:
		await physics_frame
	v.rotinas.preparar_mapa()
	v.celeiros.consumindo = false
	v.tutu.espera = 9999.0
	for saber in v.essencia.CONHECIMENTOS:
		v.deus.conhecimentos.append(saber)
	while v.rotinas.moradores.size() < 16:
		v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
	return v

func plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

# Os cantos do lote, ou 32 pontos da beira do redondo.
func beira(centro: Vector2, giro: float, ficha) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	var r: float = ficha.raio_mundo()
	if ficha.redondo:
		for k in 32:
			pontos.append(centro + Vector2.from_angle(TAU * k / 32) * r)
	else:
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			pontos.append(centro + (q * r).rotated(-giro))
	return pontos

# Distância entre as duas formas, medida nos polígonos, sem as contas do jogo. Zero se elas se cruzam.
func vao(a: PackedVector2Array, b: PackedVector2Array) -> float:
	if not Geometry2D.intersect_polygons(a, b).is_empty():
		return 0.0
	var menor := INF
	for par in [[a, b], [b, a]]:
		for p in par[0]:
			for i in par[1].size():
				menor = minf(menor, p.distance_to(Geometry2D.get_closest_point_to_segment(p, par[1][i], par[1][(i + 1) % par[1].size()])))
	return menor

func por(v, tipo: String, q: Vector2, giro: float) -> bool:
	var c = v.construcao
	var p = v.solo_em(Vector3(q.x, 0, q.y))
	if p == null:
		return false
	c.selecionar(tipo)
	c.giro_manual = true
	c.angulo = giro
	c.atualizar(p)
	return c.local_livre

func erguer(v) -> void:
	var o: Dictionary = v.construcao.obras.back()
	o.vazio = true
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)

# --- Casos ---------------------------------------------------------------------------------------------

# Os dois prints do Jean: a casa do outro lado da rua do templo torto, e a creche com o templo torto do outro lado.
func prints() -> void:
	var v = await ilha()
	var c = v.construcao
	var lugar := Vector2.INF
	for k in 900:
		var q: Vector2 = v.cidade.praca.centro + Vector2.from_angle(k * 2.4) * (26.0 + k * 0.04)
		if por(v, "Templo", q, PI / 4) and por(v, "Creche", q + Vector2(0, 9.5), 0.0) and por(v, "Casa", q + Vector2(8.3, 0), 0.0):
			lugar = q
			break
	conferir(lugar.is_finite(), "Achou um lugar plano")
	por(v, "Templo", lugar, PI / 4)
	c.confirmar()
	erguer(v)
	conferir(por(v, "Casa", lugar + Vector2(8.3, 0), 0.0), "Casa a 1 m do templo torto (%s)" % c.motivo_predio)
	conferir(por(v, "Creche", lugar + Vector2(0, 9.5), 0.0), "Creche a 0,7 m dele (%s)" % c.motivo_predio)
	conferir(not por(v, "Casa", lugar + Vector2(7.6, 0), 0.0) and c.motivo_predio == tr("MOTIVO_PREDIO"), "Colada nele, continua vermelho")
	c.cancelar()
	v.queue_free()
	await process_frame

# Cidade sorteada em ângulos quaisquer: o jogo só reclama de construção quando o vão de verdade é menor que a folga.
func sorteio() -> void:
	var v = await ilha()
	var c = v.construcao
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 28
	var conta := {tentativas = 0, postos = 0, a_toa = 0, encostados = 0, menor_vao = INF}
	for k in 2600:
		var tipo: String = TIPOS[sorte.randi() % TIPOS.size()]
		var ficha = c.fichas[tipo]
		if ficha.unico and c.ja_tem(tipo):
			continue
		var q: Vector2 = v.cidade.praca.centro + Vector2.from_angle(sorte.randf() * TAU) * sorte.randf_range(10.0, 34.0)
		var giro := sorte.randf() * TAU
		conta.tentativas += 1
		var coube := por(v, tipo, q, giro)
		var centro := plano(c.molde.position)
		var minha := beira(centro, c.molde.rotation.y, ficha)
		var perto := INF
		for n in c.prontos.keys() + c.obras.map(func(o): return o.modelo):
			var dele = c.ficha_de(n) if n in c.prontos else null
			if dele == null or dele == c.fichas.Campo or n.position.distance_to(c.molde.position) > 20.0:
				continue
			perto = minf(perto, vao(minha, beira(plano(n.position), n.rotation.y, dele)))
		if coube:
			conta.menor_vao = minf(conta.menor_vao, perto)
			conta.encostados += int(perto < 0.45)
			c.confirmar()
			erguer(v)
			conta.postos += 1
		elif c.motivo_predio == tr("MOTIVO_PREDIO"):
			conta.a_toa += int(perto > 0.72)
		c.cancelar()
	conferir(conta.postos > 40 and conta.a_toa == 0 and conta.encostados == 0, "Reclama só quando está perto de verdade %s" % conta)
	# Todo lote de `fixos` tem dono: nenhum fantasma deixado pra trás.
	conferir(range(v.fixos.size()).all(func(i): return i == v.indice_tutu or v.desejos.lote_aberto(v.fixos[i]) or not c.dono_do_lote(v.fixos[i]).is_empty()), "Todo lote marcado tem um prédio")
	alcance(v, "Com %d prédios tortos" % c.prontos.size())
	# Demolir metade devolve o chão.
	var saem: Array = c.prontos.keys().filter(func(n): return n.get_index() % 2 == 0)
	for n in saem:
		c.demolicao.demolir({predio = n, obra = c.demolicao.obra_de(n)})
	v.rotinas.atualizar(0.1)
	conferir(range(v.fixos.size()).all(func(i): return i == v.indice_tutu or v.desejos.lote_aberto(v.fixos[i]) or not c.dono_do_lote(v.fixos[i]).is_empty()), "Demolidos %d, sem lote sobrando" % saem.size())
	igual_a_refazer(v, "Depois de demolir")
	alcance(v, "Depois de demolir")
	await salvar(v)
	v.queue_free()
	await process_frame

# Da porta de cada casa, do ponto de entrega e de cada morador há caminho até a praça.
func alcance(v, quando: String) -> void:
	var r = v.rotinas
	var c = v.construcao
	var praca: Vector2i = r.perto(v.cidade.praca.centro, 0)
	var presos := []
	for n: Node3D in c.prontos:
		if c.ficha_de(n).mira_no_chao:
			continue
		var de: Vector2 = c.ponto_de_entrega(n)
		var celula: Vector2i = r.perto(de, 0)
		if r.mapa.get_id_path(celula, praca).is_empty() or Vector2(celula).distance_to(de) > 3.0:
			presos.append([c.prontos[n], de.round()])
	conferir(presos.is_empty(), "%s, toda porta tem caminho até a praça %s" % [quando, presos])

# A grade mexida aos poucos é a mesma de abrir o save.
func igual_a_refazer(v, quando: String) -> void:
	var r = v.rotinas
	var foto := func() -> PackedByteArray:
		var bits := PackedByteArray()
		for x in range(-60, 61):
			for z in range(-60, 61):
				bits.append(int(r.mapa.is_point_solid(Vector2i(x, z))))
		return bits
	var antes: PackedByteArray = foto.call()
	r.preparar_mapa()
	conferir(antes == foto.call(), "%s, a grade é a mesma de abrir o save" % quando)

func salvar(v) -> void:
	var c = v.construcao
	var antes: Array = c.prontos.keys().map(func(n): return [c.prontos[n], n.position.snappedf(0.01), Vector2.from_angle(n.rotation.y).snappedf(0.01)])
	var caminho := "user://lote-girado.save"
	var dados: Dictionary = Arquivo.capturar(v)
	Arquivo.gravar(caminho, dados)
	var lido: Dictionary = Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	conferir(not lido.is_empty(), "O save com os ângulos abre")
	var outra = preload("res://avora.tscn").instantiate()
	outra.praca_salva = lido.cidades[0].praca
	root.add_child(outra)
	outra.set_physics_process(false)
	outra.som.button_pressed = true
	outra.set_meta("aberta", true)
	for i in 4:
		await physics_frame
	Pronta.restaurar(outra, lido)
	var d = outra.construcao
	var depois: Array = d.prontos.keys().map(func(n): return [d.prontos[n], n.position.snappedf(0.01), Vector2.from_angle(n.rotation.y).snappedf(0.01)])
	conferir(antes.size() == depois.size() and antes.all(func(x): return x in depois), "Todos no mesmo lugar e no mesmo ângulo (%d)" % depois.size())
	outra.queue_free()
	await process_frame

# Roda, toque e segurar, no Campo também.
func giro() -> void:
	var v = await ilha()
	var c = v.construcao
	var tecla := func(codigo: Key, desce: bool) -> void:
		var e := InputEventKey.new()
		e.keycode = codigo
		e.pressed = desce
		v._unhandled_input(e)
	var passar := func(segundos: float) -> void:
		for i in roundi(segundos / DT):
			v._physics_process(DT)
	var longe: Vector3 = v.solo_em(v.centro_da_praca() + Vector3(24, 0, 9))
	v.alvo = longe
	v.atualizar_camera()
	v.cursor = v.camera.unproject_position(longe)
	for tipo in ["Casa", "Templo", "Campo"]:
		c.selecionar(tipo)
		passar.call(0.1)
		var antes: float = c.molde.rotation.y
		for i in 3:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_WHEEL_UP
			e.pressed = true
			e.position = v.cursor
			v.eventos.append(e)
		passar.call(0.05)
		conferir(absf(angle_difference(antes, c.molde.rotation.y) - deg_to_rad(15)) < 0.001, "%s: três passos da roda, 15 graus" % tipo)
		antes = c.molde.rotation.y
		tecla.call(KEY_Q, true)
		passar.call(0.1)
		tecla.call(KEY_Q, false)
		passar.call(0.05)
		conferir(absf(angle_difference(antes, c.molde.rotation.y) - PI / 4) < 0.001, "Um toque no Q, 45")
		antes = c.molde.rotation.y
		tecla.call(KEY_E, true)
		passar.call(1.2)
		var no_meio: float = c.molde.rotation.y
		tecla.call(KEY_E, false)
		passar.call(0.3)
		conferir(absf(angle_difference(antes, no_meio) + deg_to_rad(80)) < 0.04 and is_equal_approx(no_meio, c.molde.rotation.y), "Segurar o E gira liso e para onde soltou (%.1f)" % rad_to_deg(angle_difference(antes, no_meio)))
		tecla.call(KEY_R, true)
		v.foco(false)
		v.foco(true)
		passar.call(0.5)
		conferir(is_equal_approx(no_meio, c.molde.rotation.y), "Perder o foco com a tecla apertada para o giro")
		c.cancelar()
	c.selecionar("Casa")
	conferir(not c.giro_manual and c.tecla_do_giro == 0, "O próximo molde volta a virar sozinho pra rua")
	c.cancelar()
	v.queue_free()
	await process_frame

func testar() -> void:
	root.size = Vector2i(1440, 810)
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["giro", "prints", "sorteio"]:
		if pedidos.is_empty() or caso in pedidos:
			print("--- ", caso)
			await call(caso)
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)
