extends SceneTree

# Item 13 · Construir em desnível: faixas (leve aplaina, médio corta e ganha base de pedra, íngreme recusa),
# colisão junto com a malha, save que refaz o chão e a base, e demolição levando a base junto.
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Chao = preload("res://chao.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://alcance.gd").livre = true # Aqui se constrói e se pega em qualquer canto da ilha.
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
	Pronta.estoque(v).madeira = 200
	Pronta.estoque(v).pedra = 100
	return v

# Alturas do chão no lote do molde (mesma grade da validação).
func alturas(v, centro: Vector2, giro: float, meio: float) -> PackedFloat32Array:
	var lista := PackedFloat32Array()
	for x in range(-3, 4):
		for z in range(-3, 4):
			var q := centro + (Vector2(x, z) * meio / 3).rotated(-giro)
			var s = v.solo_em(Vector3(q.x, 0, q.y))
			lista.append(s.y if s != null else -100.0)
	return lista

# Primeiro lugar em volta da vila onde a casa cai na faixa pedida.
func procurar(v, faixa: String) -> Variant:
	var c = v.construcao
	c.selecionar("Casa")
	for raio in range(12, 90, 3):
		for i in 36:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 36) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if faixa == "ingreme":
				if c.motivo_predio == tr("MOTIVO_INCLINADO"):
					return p
				continue
			if not c.valido:
				continue
			var medio: bool = c.corte_pendente.get("medio", false)
			var antes := alturas(v, c.corte_pendente.centro, c.corte_pendente.giro, c.corte_pendente.meio)
			var desnivel := 0.0
			for a in antes:
				desnivel = maxf(desnivel, absf(a - c.corte_pendente.altura))
			if faixa == "medio" and medio:
				return p
			if faixa == "leve" and not medio and desnivel > 0.15:
				return p
	c.cancelar()
	return null

func testar() -> void:
	var v = await ilha()
	var c = v.construcao
	conferir(v.relevo.pronto, "Chão da ilha na grade")
	# Faixas pela razão desnível/largura.
	conferir(Chao.classificar(PackedFloat32Array([5.0, 5.2, 5.4]), 2.6).faixa == "leve", "Leve")
	conferir(Chao.classificar(PackedFloat32Array([5.0, 5.7, 6.4]), 2.6).faixa == "medio", "Médio")
	conferir(Chao.classificar(PackedFloat32Array([5.0, 6.0, 7.2]), 2.6).faixa == "ingreme", "Íngreme")

	# Leve: tudo plano na altura média, prédio nessa altura, colisão igual à malha.
	var p = procurar(v, "leve")
	conferir(p != null, "Achou desnível leve")
	if p != null:
		var corte: Dictionary = c.corte_pendente.duplicate()
		var t0 := Time.get_ticks_msec()
		c.confirmar()
		print("Aplainar ms ", Time.get_ticks_msec() - t0)
		var o: Dictionary = c.obras.back()
		var depois := alturas(v, corte.centro, corte.giro, corte.meio)
		var plano := true
		for a in depois:
			plano = plano and absf(a - corte.altura) < 0.05
		conferir(plano, "Leve: lote plano na altura média")
		conferir(absf(o.modelo.position.y - corte.altura) < 0.01, "Leve: prédio na altura do chão")
		conferir(not o.has("base_no"), "Leve: sem base de pedra")
		conferir(v.relevo.cortes.size() == 1, "Leve: corte registrado")

	# Médio: o alto é cortado, nada sobe acima do piso, base de pedra até abaixo do chão mais baixo.
	p = procurar(v, "medio")
	conferir(p != null, "Achou desnível médio")
	var medio_obra := {}
	if p != null:
		var corte: Dictionary = c.corte_pendente.duplicate()
		var antes := alturas(v, corte.centro, corte.giro, corte.meio)
		var menor := INF
		for a in antes:
			menor = minf(menor, a)
		var t1 := Time.get_ticks_msec()
		c.confirmar()
		print("Aplainar de novo ms ", Time.get_ticks_msec() - t1)
		medio_obra = c.obras.back()
		var depois := alturas(v, corte.centro, corte.giro, corte.meio)
		var abaixo := true
		for a in depois:
			abaixo = abaixo and a <= corte.altura + 0.05
		conferir(abaixo, "Médio: nada acima do piso no lote")
		conferir(is_instance_valid(medio_obra.get("base_no")), "Médio: base de pedra")
		if is_instance_valid(medio_obra.get("base_no")):
			var base: MeshInstance3D = medio_obra.base_no
			var fundo: float = base.position.y - (base.mesh as BoxMesh).size.y * 0.5
			conferir(fundo < menor, "Médio: base desce abaixo do chão mais baixo")
			var topo: float = base.position.y + (base.mesh as BoxMesh).size.y * 0.5
			conferir(absf(topo - corte.altura) < 0.05, "Médio: topo da base no piso")

	# Íngreme: recusa com o motivo.
	conferir(procurar(v, "ingreme") != null, "Íngreme recusado com aviso")
	c.cancelar()

	# Save: o chão aplainado e a base voltam iguais.
	var cortes: Array = v.relevo.salvar().cortes
	var amostras := []
	for corte in cortes:
		amostras.append(alturas(v, corte.centro, corte.giro, corte.meio))
	var dados := Arquivo.capturar(v)
	var caminho := "user://teste-chao-%d.save" % Time.get_ticks_usec()
	conferir(Arquivo.gravar(caminho, dados), "Gravação")
	var lido := Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	conferir(not lido.is_empty(), "Save aceito")
	var w = await ilha()
	Pronta.restaurar(w, lido)
	await physics_frame
	var iguais: bool = w.relevo.cortes.size() == cortes.size()
	for k in cortes.size():
		var corte: Dictionary = cortes[k]
		var agora := alturas(w, corte.centro, corte.giro, corte.meio)
		for j in agora.size():
			iguais = iguais and absf(agora[j] - amostras[k][j]) < 0.02
	conferir(iguais, "Save: chão aplainado igual")
	# Revisão separada: o chão inteiro (borda e vizinhos) volta igual, não só o miolo dos lotes.
	var todos: bool = v.relevo.vertices.size() == w.relevo.vertices.size()
	var diferentes := 0
	for i in v.relevo.vertices.size():
		if absf(v.relevo.vertices[i].y - w.relevo.vertices[i].y) > 0.001:
			diferentes += 1
	conferir(todos and diferentes == 0, "Save: todos os vértices do chão iguais (%d diferentes)" % diferentes)
	var raio := true
	for k in 50:
		var q := Vector3(randf_range(-60, 60), 0, randf_range(-60, 60)) + Vector3(6, 0, 24)
		var a = v.solo_em(q)
		var b = w.solo_em(q)
		raio = raio and (a == null) == (b == null) and (a == null or absf(a.y - b.y) < 0.01)
	conferir(raio, "Save: colisão do chão igual")
	var bases := 0
	for o in w.construcao.historico:
		if is_instance_valid(o.get("base_no")):
			bases += 1
	conferir(bases == (1 if not medio_obra.is_empty() else 0), "Save: base de pedra refeita")
	# Demolir o prédio com base: a base afunda junto.
	if not medio_obra.is_empty():
		var alvo: Dictionary = c.demolicao.alvo_em(medio_obra.modelo.position + Vector3.UP * 0.5)
		if not alvo.is_empty():
			c.demolicao.demolir(alvo)
			conferir(medio_obra.base_no in c.demolicao.afundando, "Demolir: base afunda junto")
		else:
			conferir(false, "Demolir: obra com base encontrada")
	await testar_vizinhos_na_ladeira()
	await testar_aterro()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

# Jean, 22 dez: numa ladeira, a casa ao lado da rua levantava o chão embaixo dela e o mato engolia a rua; o
# mesmo com a laje da obra do vizinho. O chão de quem já está lá não muda; a casa nova sobe e ganha base.
func rua_coberta(v, rua: Dictionary) -> int:
	var faixa: MeshInstance3D = rua.modelo.get_child(0)
	var cobertos := 0
	for k in rua.superficies:
		if k < 0:
			continue
		var vs: PackedVector3Array = faixa.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
		for i in range(0, vs.size() - 2, 3):
			var p: Vector3 = faixa.global_transform * ((vs[i] + vs[i + 1] + vs[i + 2]) / 3.0)
			cobertos += int(v.solo_em(p).y > p.y)
	return cobertos

func laje_coberta(v, o: Dictionary) -> bool:
	var laje: MeshInstance3D = o.canteiro.laje
	for x in range(-5, 6):
		for z in range(-5, 6):
			var p: Vector3 = laje.global_transform * Vector3(x * 0.098, 0.5, z * 0.098)
			if v.solo_em(p).y > p.y + 0.001:
				return true
	return false

func testar_vizinhos_na_ladeira() -> void:
	seed(9)
	var v = await ilha()
	Pronta.estoque(v).madeira = 9999
	Pronta.estoque(v).pedra = 999
	var c = v.construcao
	var ruas := []
	var casas := []
	for tentativa in 400:
		if ruas.size() >= 6:
			break
		var a := Vector2(randf_range(-70, 80), randf_range(-60, 90))
		var b := a + Vector2.from_angle(randf() * TAU) * 20
		var sa = v.solo_em(Vector3(a.x, 0, a.y))
		var sb = v.solo_em(Vector3(b.x, 0, b.y))
		if sa == null or sb == null or absf(sa.y - sb.y) < 1.5:
			continue
		c.selecionar("Estrada")
		c.inicio = a
		c.fim = b
		c.trilha = PackedVector2Array([a, b])
		if not c.desenhar_faixa() or c.superficies.has(-1):
			c.cancelar()
			continue
		c.instalar()
		c.cancelar()
		ruas.append(c.obras.back())
		var de_lado := (b - a).normalized().orthogonal() * 3.4
		for lado in [-1, 1]:
			for j in 5:
				var q: Vector2 = a.lerp(b, (j + 0.5) / 5) + de_lado * lado
				var s = v.solo_em(Vector3(q.x, 0, q.y))
				if s == null:
					continue
				c.selecionar("Casa")
				c.atualizar(s)
				if c.local_livre:
					c.confirmar()
					casas.append(c.obras.back())
				c.cancelar()
	var cobertos := 0
	for rua in ruas:
		cobertos += rua_coberta(v, rua)
	conferir(ruas.size() >= 6 and casas.size() >= 25 and cobertos == 0, "Casas dos dois lados na ladeira não enterram a rua (%d ruas, %d casas, %d pedaços cobertos)" % [ruas.size(), casas.size(), cobertos])
	conferir(not casas.any(func(o): return laje_coberta(v, o)), "Nenhuma laje de obra coberta pelo chão")
	# Prédio no ar: o vão embaixo tem terra com grama ou, na ladeira de verdade, base de pedra.
	conferir(casas.all(func(o): return o.has("base") or o.has("aterro") or v.relevo.extremos(Vector2(o.modelo.position.x, o.modelo.position.z), o.modelo.rotation.y, c.fichas.Casa.raio_mundo()).x > o.modelo.position.y - 0.021), "Vão embaixo da casa ganha terra ou base de pedra")
	conferir(casas.any(func(o): return o.has("base")) and casas.any(func(o): return o.has("aterro")), "Nas ladeiras há dos dois")
	# Save em que a rua já tinha sido engolida: ao carregar ela é refeita por cima do chão.
	for i in v.relevo.vertices.size():
		var p: Vector3 = v.relevo.vertices[i]
		if Vector2(p.x, p.z).distance_to(ruas[0].trilha[0].lerp(ruas[0].trilha[-1], 0.5)) < 4.0:
			v.relevo.vertices[i].y += 0.5
	var salvo := Arquivo.capturar(v)
	v.queue_free()
	var w = await ilha()
	Pronta.restaurar(w, salvo)
	await physics_frame
	var enterrados := 0
	var voltaram: Array = w.construcao.historico.filter(func(o): return o.tipo == "Estrada")
	for rua in voltaram:
		enterrados += rua_coberta(w, rua)
	conferir(voltaram.size() == ruas.size() and enterrados == 0, "Save com a rua engolida: volta por cima do chão (%d ruas, %d pedaços cobertos)" % [voltaram.size(), enterrados])
	w.queue_free()

# Jean, 30 dez: casa quase sem desnível ao lado da rua ganhava uma laje de pedra. Ela fica na altura do chão da rua, e o vão
# que sobra vira terra com grama, que não passa por cima da rua nem do vizinho.
func maior_diferenca(a: PackedVector3Array, b: PackedVector3Array) -> float:
	var maior := 0.0 if a.size() == b.size() else INF
	for i in mini(a.size(), b.size()):
		maior = maxf(maior, a[i].distance_to(b[i]))
	return maior

# Pontos em que a terra de `a` sobe por cima de uma rua ou de um lote que não é o dela.
func invadidos(v, a) -> int:
	var c = v.construcao
	var quantos := 0
	for x in range(ceili(a.caixa.position.x / 0.15), floori(a.caixa.end.x / 0.15)):
		for z in range(ceili(a.caixa.position.y / 0.15), floori(a.caixa.end.y / 0.15)):
			var q := Vector2(x, z) * 0.15
			if a.altura_em(q) < v.relevo.altura_em(q.x, q.y) + 0.005:
				continue
			if c.vias.any(func(r): return q.distance_to(Geometry2D.get_closest_point_to_segment(q, r.a, r.b)) < r.raio):
				quantos += 1
			for f in v.fixos:
				if f != v.fixos[v.indice_tutu] and f.get_center().distance_to(a.centro) > 0.05 and c.no_lote(f, q):
					quantos += 1
	return quantos

func testar_aterro() -> void:
	seed(9)
	var v = await ilha()
	Pronta.estoque(v).madeira = 9999
	Pronta.estoque(v).pedra = 9999
	var c = v.construcao
	var leves := []
	var girados := 0
	var ruas := 0
	# Rua em cruz: há prédio com rua de um lado só, de dois (na esquina) e girado a dedo.
	for tentativa in 400:
		if ruas >= 5:
			break
		var a := Vector2(randf_range(-60, 70), randf_range(-50, 80))
		var rumo := Vector2.from_angle(randf() * TAU)
		var tracos := [[a, a + rumo * 24], [a + rumo * 12, a + rumo * 12 + rumo.orthogonal() * 16]]
		if not por_rua(v, tracos[0]):
			continue
		por_rua(v, tracos[1])
		ruas += 1
		for lugar in [[6.0, 3.6, "Casa"], [9.4, 3.6, "Casa"], [9.4, -3.6, "Casa"], [16.5, 4.9, "Armazém"], [18.0, -5.0, "Armazém"]]:
			var q: Vector2 = a + rumo * lugar[0] + rumo.orthogonal() * lugar[1]
			var s = v.solo_em(Vector3(q.x, 0, q.y))
			if s == null:
				continue
			c.selecionar(lugar[2])
			if ruas % 2 == 0:
				c.girar(1.0, 0.6)
			c.atualizar(s)
			if c.local_livre and not c.corte_pendente.medio:
				girados += int(ruas % 2 == 0)
				c.confirmar()
				leves.append(c.obras.back())
			c.cancelar()
	var com_terra := leves.filter(func(o): return o.has("aterro"))
	print("  ", leves.size(), " prédios, ", com_terra.size(), " com terra, ", girados, " girados")
	conferir(leves.size() >= 12 and com_terra.size() >= 6 and girados >= 3 and not leves.any(func(o): return o.has("base")), "Perto da rua, desnível leve não ganha pedra")
	var alto := true
	for o in leves:
		var e: Vector2 = v.relevo.extremos(Vector2(o.modelo.position.x, o.modelo.position.z), o.modelo.rotation.y, c.fichas[o.tipo].raio_mundo())
		alto = alto and e.y < o.modelo.position.y + 0.03 and (o.has("aterro") or e.x > o.modelo.position.y - 0.021)
	conferir(alto, "Nada fura o piso, e todo vão tem terra")
	# O sinal do quadro sai antes do _process que redesenha.
	await process_frame
	await process_frame
	conferir(com_terra.all(func(o): return invadidos(v, o.aterro) == 0), "A terra não sobe na rua nem no vizinho")
	var desenho := true
	for o in com_terra:
		for p: Vector3 in o.aterro.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			desenho = desenho and absf(p.y - o.aterro.altura_em(Vector2(p.x, p.z))) < 0.05
	conferir(desenho, "O desenho segue a altura")
	# Pés: na beira do lote, na altura do piso; longe, no chão da ilha.
	var o: Dictionary = com_terra[0]
	var centro := Vector2(o.modelo.position.x, o.modelo.position.z)
	var longe := Vector3(centro.x + 40, 0, centro.y)
	conferir(absf(v.relevo.pisar_em(Vector3(centro.x, 0, centro.y)).y - o.modelo.position.y) < 0.03 and v.relevo.pisar_em(longe) == v.solo_em(longe), "Quem anda pisa na terra")
	# Save: a terra sai da altura do prédio e do chão, então volta igual sem gravar nada.
	var salvo := Arquivo.capturar(v)
	var w = await ilha()
	Pronta.restaurar(w, salvo)
	await process_frame
	await process_frame
	var iguais := 0
	for k in c.historico.size():
		var um: Dictionary = c.historico[k]
		var outro: Dictionary = w.construcao.historico[k]
		if um.has("aterro"):
			iguais += int(outro.has("aterro") and maior_diferenca(um.aterro.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], outro.aterro.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]) < 0.002)
	conferir(iguais >= com_terra.size() and iguais == c.historico.filter(func(x): return x.has("aterro")).size(), "Save: a mesma terra (%d)" % iguais)
	w.queue_free()
	# Um vizinho, rua ou lote novo ao lado: a terra recua.
	var aterro = o.aterro
	var fora := Vector2(0, 1).rotated(-o.modelo.rotation.y) * -1.0
	var via := {a = centro + fora * (aterro.meio + 1.0) + fora.orthogonal() * 4, b = centro + fora * (aterro.meio + 1.0) - fora.orthogonal() * 4, raio = 0.63, pronta = false, nivel = 0, primeira = false, ultima = false}
	c.registrar_via(via)
	conferir(aterro.velho and invadidos(v, aterro) == 0, "Rua nova do lado: a terra recua")
	c.vias.erase(via)
	c.indexar_via(via, true)
	await process_frame
	# Demolir leva a terra junto.
	c.demolicao.demolir(c.demolicao.alvo_em(o.modelo.position + Vector3.UP * 0.5))
	conferir(v.relevo.aterros.values().all(func(l): return aterro not in l) and v.relevo.pisar_em(Vector3(centro.x, 0, centro.y)) == v.solo_em(Vector3(centro.x, 0, centro.y)), "Demolir: a terra some junto")
	v.queue_free()

func por_rua(v, t: Array) -> bool:
	var c = v.construcao
	if v.solo_em(Vector3(t[0].x, 0, t[0].y)) == null or v.solo_em(Vector3(t[1].x, 0, t[1].y)) == null:
		return false
	c.selecionar("Estrada")
	c.inicio = t[0]
	c.fim = t[1]
	c.trilha = PackedVector2Array(t)
	var ok: bool = c.desenhar_faixa() and not c.superficies.has(-1)
	if ok:
		c.instalar()
		Pronta.terminar_rua(v, c.obras.back())
	c.cancelar()
	return ok
