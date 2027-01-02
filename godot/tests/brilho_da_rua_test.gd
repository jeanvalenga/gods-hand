extends "res://tests/rua_no_lote_test.gd"

# Jean, 28 dez: o brilho de puxar estrada, que só existia na beira da praça, em qualquer rua, pronta ou em obra, de terra
# ou de ladrilho, e só onde o clique puxaria mesmo.
# Rodar: godot --headless --path godot --script res://tests/brilho_da_rua_test.gd

func apontar(v, p: Vector2) -> void:
	v.alvo = chao(v, p)
	v.distancia = 22.0
	v.inclinacao = 1.0
	v.atualizar_camera()
	v.cursor = v.camera.unproject_position(chao(v, p))
	for i in 14:
		v._physics_process(1.0 / 60)

func aceso() -> bool:
	return c.beira_acesa > 0.0 or (c.rua_forca > 0.0 and not c.ruas_acesas.is_empty())

func faixa_de(o: Dictionary) -> MeshInstance3D:
	return o.modelo.get_child(0)

func coberta(o: Dictionary) -> bool:
	return faixa_de(o).material_overlay == c.brilho_da_rua

func obra_de_rua(pontos: Array, piso: String, trechos_prontos: int) -> void:
	var o := rua(pontos)
	c.demolicao.tirar_estrada(o)
	var feitos := []
	var pagos := []
	for k in o.trechos:
		feitos.append(c.TRABALHO_TRECHO if k < trechos_prontos else 0.0)
		pagos.append(k < trechos_prontos)
	c.restaurar({tipo = "Estrada", piso = piso, transform = Transform3D(), lote = Rect2(), feito = 0.0, feitos = feitos, pagos = pagos, pontos = o.trilha})

func testar() -> void:
	# A terra guardada também acende.
	preload("res://construcao.gd").TERRA_LIGADA = true
	var v = await ilha(6)
	limpar(v)
	v.som.button_pressed = true
	v.set_process(false)
	for m in r.moradores:
		m.corpo.position = chao(v, c.cidade(0, 0))
	# A pilha do pátio debaixo da palma ganharia da rua (pegada.gd).
	for n in v.lenha.pilhas:
		n.position = chao(v, c.cidade(-40, 0))
	var linhas := {terra_pronta = -10.0, terra_em_obra = -16.0, ladrilho_pronto = -22.0, ladrilho_em_obra = -28.0}
	obra_de_rua([Vector2(8, -10), Vector2(30, -10)], "terra", 99)
	obra_de_rua([Vector2(8, -16), Vector2(30, -16)], "terra", 0)
	obra_de_rua([Vector2(8, -22), Vector2(30, -22)], "ladrilho", 99)
	obra_de_rua([Vector2(8, -28), Vector2(30, -28)], "ladrilho", 2)
	predio(v, "Casa", Vector2(20, -13))
	for nome in linhas:
		apontar(v, c.cidade(14, linhas[nome]))
		var forca: float = c.rua_forca
		var embaixo: Dictionary = c.estrada_em(c.cidade(14, linhas[nome]))
		var sobe: bool = c.ruas_acesas.size() == 1 and is_same(c.ruas_acesas[0], embaixo) and coberta(embaixo) == ("terra" in nome)
		conferir(sobe and forca == 1.0, "Acende a rua debaixo da mão: %s" % nome)
	apontar(v, c.cidade(14, -10))
	var antiga: MeshInstance3D = faixa_de(c.ruas_acesas[0])
	apontar(v, c.cidade(14, -33))
	conferir(not aceso() and antiga.material_overlay == null, "Na grama, apaga")
	# Em todo canto da cena, aceso é o mesmo que o clique puxar.
	var difere := []
	var conta := {aceso = 0, apagado = 0}
	for x in range(6, 33, 2):
		for y in range(-31, -7):
			var p: Vector2 = c.cidade(x, y + 0.3)
			apontar(v, p)
			var luz := aceso()
			v.mouse(botao(v, true))
			var puxou: bool = c.tipo == "Estrada" and c.inicio != null
			v.mouse(botao(v, false))
			c.cancelar()
			v.toque.largar()
			v.ancora = null
			v.oficios.painel.fechar()
			conta.aceso += int(luz)
			conta.apagado += int(not luz)
			if luz != puxou:
				difere.append([x, y, luz, puxou])
	conferir(difere.is_empty() and conta.aceso > 40 and conta.apagado > 40, "Aceso é onde o clique puxa: %s, diferentes %d %s" % [conta, difere.size(), difere.slice(0, 6)])
	# Com alguém ou alguma coisa na mão, menu aberto ou martelo, não acende.
	apontar(v, c.cidade(14, -10))
	var faixa := faixa_de(c.ruas_acesas[0])
	c.selecionar(c.MARTELO)
	apontar(v, c.cidade(14, -10))
	conferir(not aceso() and faixa.material_overlay != c.brilho_da_rua, "Com o martelo na mão, não")
	c.cancelar()
	# A rua acesa some: nada quebra.
	apontar(v, c.cidade(14, -10))
	c.demolicao.tirar_estrada(c.estrada_em(c.cidade(14, -10)))
	await process_frame
	apontar(v, c.cidade(14, -10))
	conferir(not aceso(), "Demolida, apaga")
	await fim(v)
	await na_emenda()
	if sucesso and casos == 2:
		print("TUDO OK")
	quit(0 if sucesso else 1)

# Jean, 29 dez (print): numa emenda de terra só uma das ruas acendia, cortada bem ali, e o começo da estrada nova saltava
# pra emenda, até 3 m atrás da mão. Rua reta até a quina, outra chegando nela e um toco passando.
func na_emenda() -> void:
	var v = await ilha(6)
	limpar(v)
	v.set_process(false)
	for m in r.moradores:
		m.corpo.position = chao(v, c.cidade(0, 0))
	obra_de_rua([Vector2(20, -30), Vector2(20, -16)], "terra", 99)
	obra_de_rua([Vector2(8, -16), Vector2(20, -16)], "terra", 99)
	obra_de_rua([Vector2(20, -16), Vector2(26, -16)], "terra", 0)
	obra_de_rua([Vector2(8, -8), Vector2(30, -8)], "terra", 99)
	var ruas: Array = c.historico.slice(-4)
	var tres := ruas.slice(0, 3)
	var emenda: Vector2 = c.cidade(20, -16)
	var longe := []
	for passo in range(-28, 29):
		var x := 20.0 + passo * 0.2
		var mao: Vector2 = c.cidade(x, -16.25)
		apontar(v, mao)
		var ponto: Vector2 = c.rua_puxada
		v.mouse(botao(v, true))
		var puxou: bool = c.inicio != null and c.inicio.is_equal_approx(ponto)
		v.mouse(botao(v, false))
		c.cancelar()
		# De bem perto vale a emenda; na ponta solta do toco, a ponta dele.
		var folga: float = 1.05 if mao.distance_to(emenda) <= 1.0 else (3.05 if mao.distance_to(c.cidade(26, -16)) <= 3.0 else 0.3)
		if not aceso() or not puxou or ponto.distance_to(mao) > folga:
			longe.append([x, ponto.distance_to(mao), puxou])
	conferir(longe.is_empty(), "Em volta da emenda, o começo é embaixo da mão: %s" % [longe.slice(0, 5)])
	apontar(v, c.cidade(22.3, -16.2))
	conferir(tres.all(coberta) and c.ruas_acesas.size() == 3 and not coberta(ruas[3]), "As três ruas da emenda acendem, a de longe não")
	var dobro := em_dobro(tres, emenda)
	conferir(dobro < 0.01, "Onde elas se encontram a luz não soma (%.2f m² em dobro)" % dobro)
	# Trocando de piso, a camada vai só nos trechos ainda de terra: o ladrilho acende sozinho.
	c.trocar(ruas[1])
	c.cancelar()
	Pronta.estoque(v).pedra = 100
	c.pagar_trecho(ruas[1], ruas[1].trechos - 1)
	c.avancar_trecho(ruas[1], ruas[1].trechos - 1, c.TRABALHO_TRECHO * 0.5, true)
	apontar(v, c.cidade(18, -16))
	var certos: bool = ruas[1].pisos.all(func(m): return (m.next_pass == c.brilho_da_rua) == (m.get_meta("piso") == "terra"))
	conferir(certos and not coberta(ruas[1]) and ruas[1].pisos.map(func(m): return m.get_meta("piso")) == ["terra", "terra", "ladrilho"], "Na troca de piso, só os trechos de terra")
	# Overlay de outra coisa fica como está.
	var outra := StandardMaterial3D.new()
	faixa_de(ruas[2]).material_overlay = outra
	apontar(v, c.cidade(22.3, -16.2))
	apontar(v, c.cidade(14, -22))
	conferir(not aceso() and not ruas.any(coberta) and ruas[1].pisos.all(func(m): return m.next_pass == null) and faixa_de(ruas[2]).material_overlay == outra, "Fora dali todas apagam, e a cor de outra coisa fica")
	await fim(v)

# Área em volta da emenda onde duas faixas acesas ficam na mesma altura. Um nível acima (ALTURA_NIVEL) já tapa a de baixo,
# com a luz dela junto.
func em_dobro(ruas: Array, centro: Vector2) -> float:
	var faixas := ruas.map(func(o):
		var f := faixa_de(o)
		var pontos := Array(f.mesh.get_faces()).map(func(p): return f.global_transform * p)
		return range(0, pontos.size(), 3).map(func(i): return pontos.slice(i, i + 3)).filter(func(t): return t.any(func(p): return c.plano3(p).distance_to(centro) < 4.0)))
	var area := 0.0
	for i in range(-30, 31):
		for k in range(-30, 31):
			var q := centro + Vector2(i, k) * 0.1 + Vector2(0.013, 0.027)
			var alturas := []
			for lista in faixas:
				for t in lista:
					var bate = Geometry3D.ray_intersects_triangle(Vector3(q.x, 200, q.y), Vector3.DOWN, t[0], t[1], t[2])
					if bate != null:
						alturas.append(bate.y)
						break
			alturas.sort()
			if alturas.size() > 1 and alturas[-1] - alturas[-2] < c.ALTURA_NIVEL * 0.5:
				area += 0.01
	return area

func botao(v, desce: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = desce
	e.position = v.cursor
	return e
