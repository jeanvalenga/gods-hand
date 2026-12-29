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
	return c.beira_acesa > 0.0 or (c.rua_forca > 0.0 and c.rua_acesa != null)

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
	var v = await ilha(6)
	limpar(v)
	v.som.button_pressed = true
	v.set_process(false)
	for m in r.moradores:
		m.corpo.position = chao(v, c.cidade(0, 0))
	var linhas := {terra_pronta = -10.0, terra_em_obra = -16.0, ladrilho_pronto = -22.0, ladrilho_em_obra = -28.0}
	obra_de_rua([Vector2(8, -10), Vector2(30, -10)], "terra", 99)
	obra_de_rua([Vector2(8, -16), Vector2(30, -16)], "terra", 0)
	obra_de_rua([Vector2(8, -22), Vector2(30, -22)], "ladrilho", 99)
	obra_de_rua([Vector2(8, -28), Vector2(30, -28)], "ladrilho", 2)
	predio(v, "Casa", Vector2(20, -13))
	for nome in linhas:
		apontar(v, c.cidade(14, linhas[nome]))
		var forca: float = c.rua_forca
		var sobe: bool = c.rua_acesa != null and (c.rua_acesa.material_overlay == c.brilho_da_rua) == ("terra" in nome)
		conferir(sobe and forca == 1.0 and c.rua_acesa.get_parent() == c.estrada_em(c.cidade(14, linhas[nome])).modelo, "Acende a rua debaixo da mão: %s" % nome)
	var antiga: MeshInstance3D = c.rua_acesa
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
	var faixa: MeshInstance3D = c.rua_acesa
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
	if sucesso and casos == 1:
		print("TUDO OK")
	quit(0 if sucesso else 1)

func botao(v, desce: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = desce
	e.position = v.cursor
	return e
