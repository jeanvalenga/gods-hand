extends SceneTree

# Casas numa rua com curva (relato do Jean, 26 dez): o mesmo vão da reta entre as quinas mais próximas, dos dois lados,
# com a porta pra rua, e o molde sem ficar pulando. Rua reta é da ima_test.

const Pronta = preload("res://vila_pronta.gd")
const Fileira = preload("res://fileira.gd")
var sucesso := true
var v
var c
var hm: float
var vao_da_reta: float

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func testar() -> void:
	v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	Pronta.estoque(v).madeira = 500
	c = v.construcao
	hm = c.fichas["Casa"].raio_mundo()
	vao_da_reta = c.ESPACO_ENTRE_CASAS - 2 * hm
	na_ilha()
	no_papel()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func porta_de(giro: float) -> Vector2:
	return Vector2(sin(giro), cos(giro))

# De um rumo, uma reta, a curva de raio `raio` até girar `angulo`, e outra reta. Passo de 1 m, como a mão desenha.
func curva(de: Vector2, rumo: float, raio: float, angulo: float, reta: int) -> PackedVector2Array:
	var pontos := PackedVector2Array([de])
	var d := Vector2.from_angle(rumo)
	for i in reta:
		pontos.append(pontos[-1] + d)
	for i in roundi(absf(angulo) * raio):
		d = d.rotated(signf(angulo) / raio)
		pontos.append(pontos[-1] + d)
	for i in reta:
		pontos.append(pontos[-1] + d)
	return pontos

# O mouse ao lado da rua, na linha das casas.
func ao_lado(pontos: PackedVector2Array, i: int, lado: float) -> Vector2:
	return pontos[i] + (pontos[i + 1] - pontos[i - 1]).normalized().orthogonal() * lado * (c.MEIA_LARGURA + c.AFASTAMENTO_DA_RUA + hm)

# --- Na ilha, com molde, clique e chão de verdade --------------------------------------------------

func fazer_rua(pontos: PackedVector2Array) -> void:
	var n := maxi(1, ceili(c.comprimento_da_trilha(pontos) / c.TRECHO - 0.001))
	var feitos := []
	var pagos := []
	for k in n:
		feitos.append(c.TRABALHO_TRECHO)
		pagos.append(true)
	c.restaurar({tipo = "Estrada", piso = "ladrilho", transform = Transform3D(), lote = Rect2(), feito = 0.0, feitos = feitos, pagos = pagos, pontos = pontos.duplicate()})
	c.atualizar_caminhos()

func gramado(pontos: PackedVector2Array) -> bool:
	var alturas := []
	for i in range(1, pontos.size() - 1):
		for lado in [-1.0, 0.0, 1.0]:
			for longe in [1.0, 1.7]:
				var q: Vector2 = pontos[i].lerp(ao_lado(pontos, i, lado), longe) if lado != 0.0 else pontos[i]
				var solo = v.solo_em(Vector3(q.x, 0, q.y))
				if solo == null or solo.y < 1.5 or c.na_praca(q, -2.0) or v.fixos.any(func(f): return f.grow(1.5).has_point(q)) or c.na_rua(q):
					return false
				alturas.append(solo.y)
				if v.caixas.keys().any(func(n): return n.scene_file_path.ends_with("/pedra.glb") and c.plano3(n.position).distance_to(q) < 3.0):
					return false
	return alturas.max() - alturas.min() < 3.0

func na_ilha() -> void:
	var pontos := PackedVector2Array()
	for k in 4000:
		var tenta := curva(Vector2(6, 24) + Vector2.from_angle(k * 2.4) * (14.0 + k * 0.02), k * 0.7, 6.0, PI / 2, 6)
		if gramado(tenta):
			pontos = tenta
			break
	if pontos.is_empty():
		conferir(false, "Gramado pra curva")
		return
	fazer_rua(pontos)
	for lado in [1.0, -1.0]:
		var casas := []
		var bem := true
		for i in range(1, pontos.size() - 1):
			c.selecionar("Casa")
			var mouse := ao_lado(pontos, i, lado)
			c.atualizar(v.solo_em(Vector3(mouse.x, 0, mouse.y)))
			if not c.local_livre:
				continue
			c.confirmar()
			var modelo: Node3D = c.obras.back().modelo
			casas.append(modelo)
			var centro: Vector2 = c.plano3(modelo.position)
			var beira: float = Fileira.distancia(centro, pontos) - c.MEIA_LARGURA - hm
			bem = bem and absf(beira - c.AFASTAMENTO_DA_RUA) < 0.25 and (Fileira.desvio_de(pontos, centro) > 0.0) == (lado > 0.0)
			bem = bem and Fileira.distancia(centro + porta_de(modelo.rotation.y) * (hm + c.AFASTAMENTO_DA_RUA + c.MEIA_LARGURA), pontos) < 0.4
		c.cancelar()
		var vaos := medir(casas.map(func(m): return [c.plano3(m.position), m.rotation.y]))
		print("Na ilha, lado %d: %d casas, vãos %s" % [lado, casas.size(), vaos])
		conferir(casas.size() >= 3 and bem and vaos.all(func(x): return absf(x - vao_da_reta) < 0.03), "Curva na ilha: vão da reta, porta pra rua e a mesma distância dela")
		# Ninguém fica sem caminho entre casas giradas.
		conferir(casas.all(func(m): return v.rotinas.celula_acessivel(v.rotinas.perto(c.ponto_de_entrega(m)))), "Toda porta da curva tem caminho até a praça")
		# Em cima de uma casa, vermelho; com Shift, solta.
		c.selecionar("Casa")
		c.atualizar(casas[1].position)
		conferir(not c.local_livre, "Molde em cima de uma casa da curva é recusado")
		c.sem_ima = true
		var solto := ao_lado(pontos, 9, lado) + Vector2(0.4, 0.3)
		c.atualizar(v.solo_em(Vector3(solto.x, 0, solto.y)))
		conferir(c.plano3(c.molde.position).distance_to(solto) < 0.05, "Shift solta na curva")
		c.sem_ima = false
		c.cancelar()

func medir(casas: Array) -> Array:
	return range(1, casas.size()).map(func(i): return snappedf(Fileira.vao(casas[i][0], porta_de(casas[i][1]), hm, casas[i - 1][0], porta_de(casas[i - 1][1]), hm), 0.01))

# --- No papel: só a conta, longe da ilha -----------------------------------------------------------

func limpar() -> void:
	for via in c.vias.duplicate():
		c.vias.erase(via)
		c.indexar_via(via, true)
	c.prontos.clear()
	c.obras.clear()
	v.fixos.clear()
	v.fixos.append(Rect2())
	v.indice_tutu = 0

func rua(pontos: PackedVector2Array) -> void:
	var total: float = c.comprimento_da_trilha(pontos)
	var n := maxi(1, ceili(total / c.TRECHO - 0.001))
	for k in n:
		for p in c.simplificar(c.parte_da_trilha(pontos, k * c.TRECHO, minf((k + 1) * c.TRECHO, total))):
			c.registrar_via({a = p[0], b = p[1], raio = c.MEIA_LARGURA, pronta = true, primeira = false, ultima = false})

func por(lugar: Array) -> void:
	var no := Node3D.new()
	v.add_child(no)
	no.position = Vector3(lugar[0].x, 0, lugar[0].y)
	no.rotation.y = lugar[1]
	c.prontos[no] = "Casa"
	v.fixos.append(Rect2(lugar[0], Vector2.ZERO).grow(hm * (absf(cos(lugar[1])) + absf(sin(lugar[1])))))

func no_papel() -> void:
	c.tipo = "Casa"
	var o := Vector2(500, 500)
	var ruas := {
		"raio 4": curva(o, 0.3, 4.0, PI / 2, 12), "raio 6": curva(o, 1.3, 6.0, -PI / 2, 12), "raio 10": curva(o, 2.0, 10.0, PI / 2, 12),
		"raio 25": curva(o, 0.0, 25.0, -1.5, 8), "volta quase inteira": curva(o, 0.9, 7.0, 4.5, 8), "quina de 90°": curva(o, 0.3, 0.64, PI / 2, 14),
	}
	var esse := curva(o, 0.4, 5.0, 1.2, 6)
	esse.append_array(curva(esse[-1], 1.6, 5.0, -1.6, 6).slice(1))
	ruas["esse"] = esse
	var zigue := PackedVector2Array([o])
	for k in 5:
		for i in 7:
			zigue.append(zigue[-1] + Vector2.from_angle(PI / 3 if k % 2 else 0.0))
	ruas["zigue-zague"] = zigue
	for nome in ruas:
		var pontos: PackedVector2Array = ruas[nome]
		limpar()
		rua(pontos)
		var bem := true
		var texto := ""
		for lado in [1.0, -1.0]:
			var casas := []
			for i in range(1, pontos.size() - 1):
				c.fileira.esquecer()
				var r = c.ima_da_rua(ao_lado(pontos, i, lado), hm, true)
				if r == null or r[3] or not c.cabe_na_rua(r[0], r[1], hm, r[2]):
					continue
				por(r)
				casas.append(r)
				bem = bem and (Fileira.desvio_de(pontos, r[0]) > 0.0) == (lado > 0.0)
			# Com todas postas: nenhuma perto demais de outra, nem de volta na dobra. As do lado, no vão certo.
			for i in casas.size():
				for j in i:
					bem = bem and Fileira.vao(casas[i][0], porta_de(casas[i][1]), hm, casas[j][0], porta_de(casas[j][1]), hm) >= 0.5
			var vaos := medir(casas)
			texto += " %d casas" % casas.size()
			bem = bem and casas.size() >= 3 and vaos.all(func(x): return x > vao_da_reta - 0.03) and vaos.filter(func(x): return x < vao_da_reta + 0.03).size() >= vaos.size() - 1
			if not bem:
				texto += " " + str(vaos)
		conferir(bem, "Vão da reta em " + nome + " (" + texto.strip_edges() + ")")
	# O molde não treme: com o mouse tremendo 2 cm numa linha reta qualquer, ele não vai e volta entre dois lugares.
	for nome in ["raio 4", "raio 6", "raio 10", "raio 25"]:
		limpar()
		var pontos: PackedVector2Array = ruas[nome]
		rua(pontos)
		var meio := pontos[pontos.size() / 2]
		por(c.ima_da_rua(ao_lado(pontos, pontos.size() / 2, 1.0), hm, true))
		seed(7)
		var vaivem := 0
		var solavanco := 0.0
		for vez in 25:
			c.fileira.esquecer()
			var de := meio + Vector2.from_angle(randf() * TAU) * randf_range(3, 9)
			var ate := meio + Vector2.from_angle(randf() * TAU) * randf_range(3, 9)
			var antes := [null, null]
			for i in 200:
				var r = c.ima_da_rua(de.lerp(ate, i / 200.0) + Vector2.from_angle(i * 2.4) * 0.02, hm, true)
				if r != null and antes[0] != null and antes[1] != null and r[0].distance_to(antes[0][0]) > 0.5 and r[0].distance_to(antes[1][0]) < 0.3:
					vaivem += 1
				antes = [r, antes[0]]
		conferir(vaivem == 0, "Molde firme em %s (%d idas e vindas)" % [nome, vaivem])
	# Reta na diagonal: a caixa alinhada ao mundo encostava na da vizinha e o lugar certo ficava vermelho.
	limpar()
	rua(PackedVector2Array([o, o + Vector2.from_angle(PI / 4) * 30]))
	var normal := Vector2.from_angle(PI / 4).orthogonal()
	var um = c.ima_da_rua(o + Vector2.from_angle(PI / 4) * 12 + normal * 3, hm, true)
	por(um)
	var dois = c.ima_da_rua(o + Vector2.from_angle(PI / 4) * 18.4 + normal * 3, hm, true)
	conferir(absf(um[0].distance_to(dois[0]) - c.ESPACO_ENTRE_CASAS) < 0.001 and c.cabe_na_rua(dois[0], dois[1], hm, dois[2]), "Reta a 45°: a segunda casa cabe no lugar do ímã")
