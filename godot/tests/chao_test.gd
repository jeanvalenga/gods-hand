extends SceneTree

# Item 13 · Construir em desnível: faixas (leve aplaina, médio corta e ganha base de pedra, íngreme recusa),
# colisão junto com a malha, save que refaz o chão e a base, e demolição levando a base junto.
const Arquivo = preload("res://arquivo.gd")
const Chao = preload("res://chao.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").mapa_de_partida = 4 # a vila que nasce pronta; começar do zero é da comeco_test
	testar.call_deferred()

func ilha():
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.cidade.estoque.madeira = 200
	v.cidade.estoque.pedra = 100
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
			var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 36) * raio)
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
	Arquivo.restaurar(w, lido)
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
	# Save sem o campo abre com o chão original.
	var sem := lido.duplicate(true)
	sem.erase("chao")
	var x = await ilha()
	Arquivo.restaurar(x, sem)
	conferir(x.relevo.cortes.is_empty(), "Save antigo: chão original")

	# Demolir o prédio com base: a base afunda junto.
	if not medio_obra.is_empty():
		var alvo: Dictionary = c.demolicao.alvo_em(medio_obra.modelo.position + Vector3.UP * 0.5)
		if not alvo.is_empty():
			c.demolicao.demolir(alvo)
			conferir(medio_obra.base_no in c.demolicao.afundando, "Demolir: base afunda junto")
		else:
			conferir(false, "Demolir: obra com base encontrada")
	await testar_vizinhos_na_ladeira()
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
	v.cidade.estoque.madeira = 9999
	v.cidade.estoque.pedra = 999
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
	# Prédio no ar: o vão embaixo tem base de pedra.
	conferir(casas.all(func(o): return o.has("base") or v.relevo.extremos(Vector2(o.modelo.position.x, o.modelo.position.z), o.modelo.rotation.y, c.fichas.Casa.raio_mundo()).x > o.modelo.position.y - 0.11), "Vão embaixo da casa ganha base de pedra")
	# Save em que a rua já tinha sido engolida: ao carregar ela é refeita por cima do chão.
	for i in v.relevo.vertices.size():
		var p: Vector3 = v.relevo.vertices[i]
		if Vector2(p.x, p.z).distance_to(ruas[0].trilha[0].lerp(ruas[0].trilha[-1], 0.5)) < 4.0:
			v.relevo.vertices[i].y += 0.5
	var salvo := Arquivo.capturar(v)
	v.queue_free()
	var w = await ilha()
	Arquivo.restaurar(w, salvo)
	await physics_frame
	var enterrados := 0
	var voltaram: Array = w.construcao.historico.filter(func(o): return o.tipo == "Estrada")
	for rua in voltaram:
		enterrados += rua_coberta(w, rua)
	conferir(voltaram.size() == ruas.size() and enterrados == 0, "Save com a rua engolida: volta por cima do chão (%d ruas, %d pedaços cobertos)" % [voltaram.size(), enterrados])
	w.queue_free()
