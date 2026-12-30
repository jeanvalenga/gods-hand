extends SceneTree

# Jean, 25 dez (print): o molde da estrada saía com faixas vermelhas num gramado quase plano. O chão aplainado
# das casas deixa barrancos de 1 ou 2 m de comprido, e a inclinação era medida ponto a ponto (0,65 m). Agora vale a
# média de uns 3 m, com um limite à parte para degrau.
# Rodar: godot --headless --path godot --fixed-fps 60 --script res://tests/inclinacao_test.gd

const Pronta = preload("res://vila_pronta.gd")
const Construcao = preload("res://construcao.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://alcance.gd").livre = true # Aqui se constrói e se pega em qualquer canto da ilha.
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func alt(v, q: Vector2) -> float:
	var s = v.solo_em(Vector3(q.x, 0, q.y))
	return s.y if s != null else INF

func graus(desnivel: float, distancia: float) -> float:
	return rad_to_deg(atan(absf(desnivel) / distancia))

# Estrada reta de mentira, com a altura dada em cada ponto. Devolve os intervalos recusados.
func perfil(altura: Callable, comprimento := 12.0) -> Array:
	var lista := Construcao.amostras(PackedVector2Array([Vector2.ZERO, Vector2(comprimento, 0)]))
	var rampas := Construcao.rampas_do_eixo(lista, lista.map(func(a): return altura.call(a[0].x)), comprimento / (lista.size() - 1))
	return range(rampas.size()).filter(func(i): return rampas[i])

func contas() -> void:
	var subida := func(angulo): return func(x): return x * tan(deg_to_rad(angulo))
	conferir(perfil(subida.call(24.9)).is_empty() and perfil(subida.call(-24.9)).is_empty(), "Ladeira de 24,9° passa, subindo e descendo")
	conferir(perfil(subida.call(25.2)).size() == 18 and perfil(subida.call(-25.2)).size() == 18, "Ladeira de 25,2° fica toda vermelha")
	conferir(not perfil(subida.call(25.2), 3.0).is_empty() and perfil(subida.call(24.9), 3.0).is_empty(), "Estrada mínima, de 3 m, segue o mesmo limite")
	# Barranco de 35° com 0,93 m de altura, em qualquer lugar da estrada, inclusive nas pontas.
	var barranco := func(comeco: float, angulo: float, largura: float): return func(x): return clampf(x - comeco, 0.0, largura) * tan(deg_to_rad(angulo))
	var baixos := range(25).filter(func(k): return not perfil(barranco.call(k * 0.5 - 1.0, 35.0, 1.33)).is_empty())
	conferir(baixos.is_empty(), "Barranco baixo (35°, 0,9 m) passa no meio e nas pontas")
	var altos := range(2, 20).filter(func(k): return perfil(barranco.call(k * 0.5, 35.0, 3.3)).is_empty())
	conferir(altos.is_empty(), "O mesmo barranco com 2,3 m de altura não passa")
	var degraus := range(2, 20).filter(func(k): return perfil(barranco.call(k * 0.5, 60.0, 0.67)).is_empty())
	conferir(degraus.is_empty(), "Degrau curto e alto (1,2 m) não passa")
	var murada := perfil(barranco.call(4.0, 45.0, 4.0))
	conferir(murada.size() == 6 and murada[0] == 7 and murada[-1] == 12, "Só a parte íngreme é pintada, não o plano em volta %s" % [murada])
	conferir(perfil(func(x): return INF if x > 5.0 and x < 6.0 else 0.0).is_empty(), "Buraco sem chão não vira ladeira")

func ilha():
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	Pronta.estoque(v).madeira = 5000
	Pronta.estoque(v).pedra = 5000
	return v

# O que a regra tem de dizer, medido de novo no chão, sem usar as contas do jogo.
func medir(v, trilha: PackedVector2Array) -> Dictionary:
	var c = v.construcao
	var lista: Array = c.amostras(trilha)
	var passo: float = c.comprimento_da_trilha(trilha) / (lista.size() - 1)
	var m := {ponto_a_ponto = false, recusa = false}
	for i in lista.size():
		var q: Vector2 = lista[i][0]
		var lado: Vector2 = lista[i][1].orthogonal()
		if i > 0:
			var curto := graus(alt(v, q) - alt(v, lista[i-1][0]), q.distance_to(lista[i-1][0]))
			m.ponto_a_ponto = m.ponto_a_ponto or curto > 25.0
			m.recusa = m.recusa or curto > 40.0
		var vao := mini(roundi(3.0 / passo), lista.size() - 1)
		if i >= vao:
			m.recusa = m.recusa or graus(alt(v, q) - alt(v, lista[i-vao][0]), passo * vao) > 25.0
		var beiras := graus(alt(v, q + lado * c.MEIA_LARGURA) - alt(v, q - lado * c.MEIA_LARGURA), 2 * c.MEIA_LARGURA)
		if beiras > 25.0:
			m.ponto_a_ponto = true
			m.recusa = m.recusa or beiras > 40.0 or graus(alt(v, q + lado * 1.5) - alt(v, q - lado * 1.5), 3.0) > 25.0
	return m

# Menor e maior distância da faixa até o chão, nos cantos, no meio e nas arestas de cada triângulo.
func folga(v, malha: Mesh) -> Vector2:
	var r := Vector2(INF, -INF)
	for s in malha.get_surface_count():
		var dados := malha.surface_get_arrays(s)
		var vs: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
		var ix = dados[Mesh.ARRAY_INDEX]
		var com_indice: bool = ix != null and not ix.is_empty()
		for t in range(0, ix.size() if com_indice else vs.size(), 3):
			var p := []
			for k in 3:
				p.append(vs[ix[t + k]] if com_indice else vs[t + k])
			for peso in [Vector2.ZERO, Vector2(1, 1) / 3, Vector2(0.5, 0.5), Vector2(0.5, 0), Vector2(0, 0.5)]:
				var q: Vector3 = p[0] * (1 - peso.x - peso.y) + p[1] * peso.x + p[2] * peso.y
				var h := q.y - alt(v, Vector2(q.x, q.z))
				if is_finite(h):
					r = Vector2(minf(r.x, h), maxf(r.y, h))
	return r

func puxar(v, a: Vector2, caminho: Array) -> void:
	var c = v.construcao
	c.cancelar()
	c.selecionar("Estrada")
	var ponta = c.ponta_perto(a)
	c.inicio = ponta.ponto if ponta != null else a
	c.direcao_inicial = ponta.direcao if ponta != null else Vector2.ZERO
	c.trilha = PackedVector2Array([c.inicio])
	for q: Vector2 in caminho:
		c.atualizar(v.solo_em(Vector3(q.x, 0, q.y)))

func espalhar_casas(v, quantas: int) -> Array:
	var c = v.construcao
	var casas := []
	for k in 1500:
		var q: Vector2 = c.praca.centro + Vector2.from_angle(randf() * TAU) * randf_range(15, 70)
		c.cancelar()
		c.selecionar("Casa")
		c.sem_ima = true
		c.atualizar(v.solo_em(Vector3(q.x, 0, q.y)))
		if c.local_livre:
			c.confirmar()
			casas.append(Vector2(c.obras.back().modelo.position.x, c.obras.back().modelo.position.z))
		if casas.size() == quantas:
			break
	c.sem_ima = false
	c.cancelar()
	return casas

func testar() -> void:
	seed(7)
	contas()
	var v = await ilha()
	var c = v.construcao
	var casas := espalhar_casas(v, 60)
	conferir(casas.size() == 60 and not v.relevo.cortes.is_empty(), "60 casas em volta da vila, com o chão aplainado")
	await physics_frame
	await physics_frame
	# 1. Retas e curvas em volta das casas: o molde diz o que a medida no chão diz.
	c.selecionar("Estrada")
	var liberadas := []
	var numeros := {linhas = 0, ponto_a_ponto = 0, recusadas = 0}
	var errados := []
	var piores := Vector2(INF, -INF)
	for k in 2500:
		var a: Vector2 = casas[randi() % casas.size()] + Vector2.from_angle(randf() * TAU) * randf_range(1.5, 8)
		var u := Vector2.from_angle(randf() * TAU)
		var comprimento: float = [3.2, 6.0, 9.0, 14.0][k % 4]
		var trilha := PackedVector2Array([a, a + u * comprimento])
		if k % 3 == 0:
			trilha.append(trilha[1] + u.rotated(randf_range(-0.8, 0.8)) * 4.0)
		c.trilha = trilha
		c.inicio = a
		c.fim = trilha[-1]
		var pontos: Array = c.amostras(trilha)
		if pontos.any(func(p): c.direcao_atual = p[1]; return alt(v, p[0]) < 1.5 or not is_finite(alt(v, p[0])) or not c.livre(p[0], c.MEIA_LARGURA, true)):
			continue
		var ok: bool = c.desenhar_faixa()
		if not ok and c.motivo != tr("AVISO_INCLINACAO"):
			continue
		var m := medir(v, trilha)
		numeros.linhas += 1
		numeros.ponto_a_ponto += int(m.ponto_a_ponto)
		numeros.recusadas += int(not ok)
		if ok == m.recusa or (c.ruim.mesh != null) == ok:
			errados.append([a, trilha, ok, m])
		if ok and m.ponto_a_ponto:
			liberadas.append(trilha)
			var f := folga(v, c.molde.get_child(0).mesh)
			piores = Vector2(minf(piores.x, f.x), maxf(piores.y, f.y))
	print(numeros, " liberadas ", liberadas.size(), " errados ", errados.slice(0, 5))
	conferir(errados.is_empty() and numeros.linhas > 300, "Vermelho só onde a média de 3 m passa de 25° ou há degrau")
	conferir(liberadas.size() > 30 and numeros.recusadas > 20, "Barranco baixo passa e ladeira de verdade continua recusada")
	print("faixa até o chão: ", piores)
	conferir(piores.x > -0.01 and piores.y < 0.35, "A estrada que passou a caber não fica enterrada nem no ar")
	# 2. Um barranco feito sob medida saindo da rua: baixo passa, alto não, e o clique concorda com o molde.
	v.free()
	v = await ilha()
	c = v.construcao
	var pronta: Dictionary = Pronta.rua(v)
	var rua := {a = pronta.trilha[0], b = pronta.trilha[-1]}
	var eixo: Vector2 = rua.a.direction_to(rua.b)
	var fora := Vector2.ZERO
	var saida := Vector2.ZERO
	for k in range(6, int(rua.a.distance_to(rua.b)) - 5):
		for lado in [-1.0, 1.0]:
			saida = rua.a + eixo * k
			fora = eixo.orthogonal() * lado
			puxar(v, saida, [saida + fora * 3, saida + fora * 18])
			var perfis: Array = c.amostras(c.trilha).map(func(p): return alt(v, p[0]))
			if c.local_livre and perfis.max() - perfis.min() < 1.2:
				break
			fora = Vector2.ZERO
		if fora != Vector2.ZERO:
			break
	conferir(fora != Vector2.ZERO, "Achou gramado quase plano ao lado da rua")
	var respostas := []
	var meio: Vector2 = saida + fora * 18
	var natural := alt(v, saida + fora * 10)
	for fundo in [0.4, 0.8, 1.0, 2.0, 3.0]:
		v.relevo.aplainar({centro = meio, giro = -fora.angle(), meio = 4.0, altura = natural - fundo, medio = false})
		await physics_frame
		await physics_frame
		puxar(v, saida, [saida + fora * 3, saida + fora * 10, saida + fora * 17])
		var trilha: PackedVector2Array = c.trilha.duplicate()
		var antes: int = c.obras.size()
		respostas.append([fundo, c.local_livre, medir(v, trilha).ponto_a_ponto])
		if not c.local_livre:
			c.confirmar()
			conferir(c.obras.size() == antes and c.motivo == tr("AVISO_INCLINACAO"), "Barranco de %.1f m: vermelho e o clique não constrói" % fundo)
		c.cancelar()
	print("barranco [altura, passa agora, vermelho antes]: ", respostas)
	conferir(respostas[0][1] and respostas[1][1] and not respostas[3][1] and not respostas[4][1], "Barranco baixo passa, alto não")
	conferir(respostas.any(func(r): return r[1] and r[2]), "Um deles era o vermelho do print")
	# 3. O do print, ligado na rua e com curva no fim: constrói, os aldeões terminam e andam nele.
	v.free()
	v = await ilha()
	c = v.construcao
	Pronta.rua(v)
	v.relevo.aplainar({centro = meio, giro = -fora.angle(), meio = 4.0, altura = natural - 1.2, medio = false})
	await physics_frame
	await physics_frame
	puxar(v, saida, [saida + fora * 3, saida + fora * 10, saida + fora * 14, saida + fora * 17 + eixo * 3])
	conferir(c.local_livre and c.juncoes.size() == 1 and medir(v, c.trilha).ponto_a_ponto, "Ligada na rua, com barranco no meio e curva na ponta %s" % c.motivo)
	c.confirmar()
	c.cancelar()
	var obra: Dictionary = c.obras.back()
	# Antes de a vila andar: tirar a fruta com alguém já colhendo dá erro, e com ela eles param no caminho.
	v.mata.frutas.clear()
	v.set_physics_process(true)
	var passos := 0
	while obra in c.obras and passos < 60 * 150:
		await physics_frame
		passos += 1
	conferir(obra.tipo == "Estrada" and obra not in c.obras, "Aldeões terminam a estrada (%d s)" % (passos / 60))
	var f := folga(v, obra.modelo.get_child(0).mesh)
	conferir(f.x > -0.01 and f.y < 0.35, "Pronta, assenta no chão (%.2f a %.2f m)" % [f.x, f.y])
	# Ninguém corre do Tutu no meio da ida.
	v.tutu.por_em(saida - fora * 40, 0.0)
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	# Ida de ponta a ponta: a rota existe e alguém chega de verdade, passando pelo barranco.
	var m = v.rotinas.moradores.filter(func(x): return not x.crianca)[0]
	var ponta: Vector2 = obra.trilha[-1]
	var topo: Vector2 = saida + fora * 3
	m.corpo.position = v.solo_em(Vector3(topo.x, 0, topo.y))
	conferir(v.rotinas.ir(m, v.solo_em(Vector3(ponta.x, 0, ponta.y)), "passear"), "Há caminho até o fim da estrada")
	var longe := 0.0
	passos = 0
	while Vector2(m.corpo.position.x, m.corpo.position.z).distance_to(ponta) > 1.5 and passos < 60 * 40:
		await physics_frame
		passos += 1
		var p2 := Vector2(m.corpo.position.x, m.corpo.position.z)
		longe = maxf(longe, c.distancia_da_trilha(p2, obra.trilha))
	conferir(passos < 60 * 40 and longe < 1.5, "Aldeão anda por ela até o fim (%d s, no máximo %.1f m do eixo)" % [passos / 60, longe])
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
