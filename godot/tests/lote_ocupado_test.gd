extends SceneTree

# Jean, 23 dez: dá pra pôr construção em cima de gente e do Tutu. O molde fica verde, quem está no lugar sai
# pela borda mais perto, a obra só começa com o lote vazio e, passado o prazo, o jogo põe quem sobrou do
# lado de fora. Ninguém fica preso, nem perde a carga, nem ao salvar no meio.
# Rodar: godot --headless --path godot --script res://tests/lote_ocupado_test.gd
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const PASSO := 1.0 / 60
var sucesso := true
var casos := 0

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
	Pronta.estoque(v).madeira = 100
	Pronta.estoque(v).pedra = 100
	v.ciclo.hora = 200.0
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	# Gente bastante pra encher um lote e ainda sobrar construtor.
	while v.rotinas.moradores.size() < 14:
		v.rotinas.registrar(v.criar_aldeao(chao(v, v.construcao.praca.centro + Vector2.from_angle(v.rotinas.moradores.size()) * 3)), null)
	v.rotinas.realojar()
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor")
	return v

func chao(v, q: Vector2):
	return v.solo_em(Vector3(q.x, 0, q.y))

func plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func limpar_perto(v, meio: Vector2) -> void:
	for n: Node3D in v.caixas.keys():
		if n.scene_file_path != v.ALDEAO.resource_path and plano(n.position).distance_to(meio) < 16:
			v.remover_arvore(n)

func molde(v, tipo: String, q: Vector2, giro: float) -> void:
	var c = v.construcao
	c.cancelar()
	c.selecionar(tipo)
	c.giro_manual = true
	c.angulo = giro
	c.atualizar(chao(v, q))

func dentro(v, o: Dictionary, n: Node3D, folga := 0.0) -> bool:
	return v.construcao.no_lote_girado(o.modelo, v.construcao.fichas[o.tipo], plano(n.position), folga)

# Fora do lote e com caminho até a praça.
func solto(v, o: Dictionary, m) -> bool:
	var a: Vector2i = v.rotinas.perto(plano(m.corpo.position))
	return not dentro(v, o, m.corpo) and Vector2(a).distance_to(plano(m.corpo.position)) < 2.5 and v.rotinas.celula_acessivel(a)

func andar(v, segundos: float, cada := Callable()) -> void:
	for i in ceili(segundos / PASSO):
		v._physics_process(PASSO)
		if not v.voos.is_empty():
			await physics_frame
		elif i % 60 == 0:
			await process_frame
		if cada.is_valid() and cada.call():
			return

func testar() -> void:
	await testar_estados()
	await testar_tutu()
	await testar_mao()
	await testar_bolsao()
	await testar_save()
	await testar_noite()
	await testar_colhendo()
	await testar_quina()
	await testar_frete()
	# Um erro de script no meio pula o resto do caso: sem o fim dos nove, não vale.
	conferir(casos == 9, "Os nove casos foram até o fim")
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

# Todo prédio, girado, com gente em todo tipo de situação em cima.
func testar_estados() -> void:
	var falhas := []
	var tipos := ["Casa", "Armazém", "Celeiro", "Santuário"]
	for k in tipos.size():
		var v = await ilha()
		var c = v.construcao
		var r = v.rotinas
		var meio := Vector2(34, 37)
		var giro: float = [0.0, 0.4, PI / 4, 1.1][k]
		limpar_perto(v, meio)
		var ms: Array = r.moradores.slice(0, 9)
		var raio: float = c.fichas[tipos[k]].raio_mundo()
		for i in ms.size():
			var q := meio + (Vector2(i % 3 - 1, i / 3 - 1) * raio * 0.8).rotated(-giro)
			ms[i].esperar()
			ms[i].corpo.position = chao(v, q)
			ms[i].tempo = 30.0
		ms[0].estado = "livre"
		ms[1].carga = 3
		ms[1].tipo = "madeira"
		ms[2].trigo = 9
		ms[3].estado = "praca"
		ms[4].estado = "rezar"
		r.cair(ms[5], 5.0)
		ms[5].estado = "caido"
		ms[5].chao_queda = ms[5].corpo.position
		ms[6].estado = "passeio_pausa"
		r.cambalear(ms[7], Vector3(1, 0, 0))
		ms[8].madeira = 2
		molde(v, tipos[k], meio, giro)
		if not c.local_livre:
			falhas.append([tipos[k], "molde vermelho", c.aviso.text])
			continue
		c.confirmar()
		var o: Dictionary = c.obras.back()
		o.entregue = o.custo.duplicate()
		var visto := {cedo = false, saiu_em = -1.0, t = 0.0, maior_pulo = 0.0}
		var antes := ms.map(func(m): return m.corpo.position)
		await andar(v, 20.0, func() -> bool:
			visto.t += PASSO
			for i in ms.size():
				visto.maior_pulo = maxf(visto.maior_pulo, plano(antes[i]).distance_to(plano(ms[i].corpo.position)))
				antes[i] = ms[i].corpo.position
			var ocupado: bool = ms.any(func(m): return dentro(v, o, m.corpo))
			if ocupado and (o.feito > 0 or r.moradores.any(func(m): return m.obra == o)):
				visto.cedo = true
			if not ocupado and visto.saiu_em < 0:
				visto.saiu_em = visto.t
			return visto.saiu_em >= 0)
		if visto.cedo or visto.saiu_em < 0 or visto.saiu_em > 10.0:
			falhas.append([tipos[k], "não esvaziou direito", visto])
		if visto.maior_pulo > 0.2:
			falhas.append([tipos[k], "alguém pulou em vez de andar", visto.maior_pulo])
		var carregado: int = ms[1].carga + ms[8].madeira
		if carregado != 5 or ms[2].trigo + v.celeiros.total() < 9:
			falhas.append([tipos[k], "perdeu a carga", ms[1].carga, ms[8].madeira, ms[2].trigo])
		for m in ms:
			if not solto(v, o, m):
				falhas.append([tipos[k], "preso", m.estado, m.corpo.position])
		var pronta := {ok = false}
		await andar(v, 150.0, func() -> bool:
			pronta.ok = o not in c.obras
			return pronta.ok)
		if not pronta.ok:
			falhas.append([tipos[k], "a obra não terminou", o.feito])
		if r.moradores.any(func(m): return m.corpo.visible and m.estado not in ["entrar", "sair"] and dentro(v, o, m.corpo, -0.2)):
			falhas.append([tipos[k], "alguém dentro do prédio pronto"])
		print(tipos[k], ": lote vazio em %.1f s" % visto.saiu_em)
		v.queue_free()
		await process_frame
	print("fora do esperado: ", falhas)
	casos += 1
	conferir(falhas.is_empty(), "Construir em cima de gente: verde, todos saem andando com a carga, a obra espera e termina")

func testar_tutu() -> void:
	var v = await ilha()
	var c = v.construcao
	var r = v.rotinas
	var meio := Vector2(34, 37)
	limpar_perto(v, meio)
	var por := func(q: Vector2) -> void:
		v.tutu.parar()
		v.tutu.corpo.position = chao(v, q)
		v.fixos[v.indice_tutu] = Rect2(q, Vector2.ZERO).grow(v.tutu.RAIO)
		r.mover_tutu(v.fixos[v.indice_tutu])
	por.call(meio)
	molde(v, "Casa", meio, 0.6)
	conferir(c.local_livre, "Tutu em cima não deixa o molde vermelho")
	c.confirmar()
	var o: Dictionary = c.obras.back()
	var t := {saiu = false}
	await andar(v, 10.0, func() -> bool:
		t.saiu = not dentro(v, o, v.tutu.corpo, v.tutu.RAIO)
		return t.saiu)
	conferir(t.saiu, "O Tutu sai andando do lote")
	await andar(v, 1.0)
	conferir(o.get("vazio", false), "A obra libera depois que ele sai")
	conferir(v.tutu.ir(v.cidade.praca.lugar(0.0, 14.0)) and not v.tutu.caminho.is_empty(), "E ele continua com caminho pela vila")
	# Preso em cima (o teste segura ele ali): o prazo resolve.
	var outro := meio + Vector2(0, 9)
	limpar_perto(v, outro)
	por.call(outro)
	molde(v, "Casa", outro, 0.2)
	conferir(c.local_livre, "Segundo lugar com o Tutu também fica verde")
	c.confirmar()
	o = c.obras.back()
	var preso := func() -> bool:
		if o.get("vazio", false):
			return true
		if dentro(v, o, v.tutu.corpo, v.tutu.RAIO):
			por.call(outro)
		return false
	await andar(v, 6.0, preso)
	conferir(dentro(v, o, v.tutu.corpo) and not o.get("vazio", false) and o.feito == 0.0, "Sem conseguir sair ele fica, e a obra espera")
	await andar(v, r.PRAZO_PARA_SAIR, preso)
	conferir(not dentro(v, o, v.tutu.corpo, v.tutu.RAIO) and o.get("vazio", false), "Passado o prazo, o jogo põe o Tutu do lado de fora")
	# Copiar e estrada também passam por cima de gente.
	var gente = r.moradores[0]
	var terceiro := meio + Vector2(9, 0)
	limpar_perto(v, terceiro)
	gente.esperar()
	gente.tempo = 60.0
	gente.corpo.position = chao(v, terceiro)
	c.cancelar()
	c.copiar(chao(v, outro))
	c.pendente = false
	c.atualizar(chao(v, terceiro))
	conferir(c.tipo == "Casa" and c.local_livre, "Casa copiada em cima de gente fica verde")
	c.cancelar()
	Pronta.rua(v)
	var ponta: Dictionary = c.vias.back()
	var eixo: Vector2 = ponta.a.direction_to(ponta.b)
	limpar_perto(v, ponta.b + eixo * 6)
	gente.corpo.position = chao(v, ponta.b + eixo * 4)
	c.selecionar("Estrada")
	c.inicio = ponta.b
	c.direcao_inicial = eixo
	c.trilha = PackedVector2Array([ponta.b])
	c.atualizar(chao(v, ponta.b + eixo * 5))
	c.atualizar(chao(v, ponta.b + eixo * 10))
	conferir(c.local_livre, "Estrada em cima de gente fica verde")
	c.cancelar()
	casos += 1
	v.queue_free()
	await process_frame

# Aldeão na mão enquanto a obra existe: solto em cima dela, não fica lá dentro nem trava a obra.
func testar_mao() -> void:
	var v = await ilha()
	var c = v.construcao
	var r = v.rotinas
	var meio := Vector2(34, 37)
	limpar_perto(v, meio)
	molde(v, "Casa", meio, 0.6)
	c.confirmar()
	var o: Dictionary = c.obras.back()
	var m = r.moradores[0]
	m.esperar()
	m.corpo.position = chao(v, meio)
	v.segurado = m.corpo
	await andar(v, 1.0)
	conferir(v.segurado == m.corpo and m.estado == "suspenso" and o.get("vazio", false), "Na mão, em cima do lote: ninguém mexe nele e a obra não espera por ele")
	v.segurado = null
	o.vazio = false
	o.erase("esvaziar_desde")
	await andar(v, 8.0)
	conferir(solto(v, o, m), "Solto dentro do lote, sai e não fica preso")
	casos += 1
	v.queue_free()
	await process_frame

# A borda mais perto dá pra um vão sem saída entre casas: ele sai pra onde tem caminho.
func testar_bolsao() -> void:
	var v = await ilha()
	var c = v.construcao
	var r = v.rotinas
	var meio := Vector2(34, 37)
	limpar_perto(v, meio)
	var d: float = 2 * c.fichas["Casa"].raio_mundo() + 1.7
	var feitas := 0
	# Um anel de casas; a última, no meio dele, em cima de quem ficou cercado.
	for x in range(-1, 2):
		for z in range(-1, 2):
			if x == 0 and z == 0:
				continue
			molde(v, "Casa", meio + Vector2(x, z) * d, 0.0)
			if c.local_livre:
				c.confirmar()
				feitas += 1
	var ms: Array = r.moradores.slice(0, 4)
	for i in 4:
		ms[i].esperar()
		ms[i].tempo = 60.0
		ms[i].corpo.position = chao(v, meio + Vector2.from_angle(TAU * i / 4) * 0.8)
	molde(v, "Casa", meio, 0.0)
	conferir(feitas == 8 and c.local_livre, "Casa no meio do anel, em cima de quatro pessoas")
	if c.local_livre:
		c.confirmar()
	var o: Dictionary = c.obras.back()
	await andar(v, 16.0)
	conferir(o.get("vazio", false) and ms.all(func(m): return solto(v, o, m)), "Cercados por casas, os quatro saem pra onde tem caminho")
	conferir(ms.all(func(m): return not c.obras.any(func(k): return k.tipo == "Casa" and dentro(v, k, m.corpo))), "Nenhum parado dentro do lote de outra casa")
	casos += 1
	v.queue_free()
	await process_frame

func testar_save() -> void:
	var v = await ilha()
	var c = v.construcao
	var meio := Vector2(34, 37)
	limpar_perto(v, meio)
	for i in 5:
		var m = v.rotinas.moradores[i]
		m.esperar()
		m.tempo = 60.0
		m.corpo.position = chao(v, meio + Vector2.from_angle(i) * 0.6)
	v.rotinas.moradores[1].carga = 3
	v.rotinas.moradores[1].tipo = "madeira"
	molde(v, "Casa", meio, 0.6)
	c.confirmar()
	await andar(v, 0.7)
	var o: Dictionary = c.obras.back()
	var no_lote := range(5).filter(func(i): return dentro(v, o, v.rotinas.moradores[i].corpo))
	conferir(no_lote.size() >= 3, "Salvando no meio da saída, com gente ainda no lote")
	var caminho := "user://teste_lote_ocupado.save"
	conferir(Arquivo.gravar(caminho, Arquivo.capturar(v)), "Grava")
	v.queue_free()
	await process_frame
	v = await ilha()
	conferir(Pronta.restaurar(v, Arquivo.ler(caminho)), "Carrega")
	DirAccess.remove_absolute(caminho)
	v.tutu.espera = 9999.0
	c = v.construcao
	o = c.obras.back()
	var ms: Array = v.rotinas.moradores.slice(0, 5)
	conferir(ms.any(func(m): return dentro(v, o, m.corpo)), "Voltam dentro do lote")
	conferir(ms[1].carga == 3, "Com a carga")
	await andar(v, 14.0)
	conferir(ms.all(func(m): return solto(v, o, m)), "Depois de carregar, todos saem")
	var fim := {ok = false}
	await andar(v, 200.0, func() -> bool:
		fim.ok = o not in c.obras
		return fim.ok)
	conferir(fim.ok, "E a casa fica pronta")
	casos += 1
	v.queue_free()
	await process_frame

# De noite: quem dorme numa casa colada não é acordado; quem está no lote sai; a obra espera o dia.
func testar_noite() -> void:
	var v = await ilha()
	var c = v.construcao
	var r = v.rotinas
	var casa: Node3D = c.casas_em_ordem()[0]
	var dorme = r.moradores.filter(func(m): return m.casa and m.casa.get_parent() == casa)[0]
	v.ciclo.hora = 950.0
	r.noite = true
	dorme.esperar()
	dorme.corpo.position = dorme.casa.global_position
	dorme.estado = "em_casa"
	dorme.sem_tarefa = true
	dorme.tempo = 60.0
	dorme.corpo.hide()
	var meio := Vector2(34, 37)
	limpar_perto(v, meio)
	var m = r.moradores.filter(func(k): return k != dorme)[0]
	m.esperar()
	m.estado = "praca"
	m.sem_tarefa = true
	m.tempo = 60.0
	m.corpo.position = chao(v, meio)
	molde(v, "Casa", meio, 0.6)
	conferir(c.local_livre, "De noite, em cima de quem está sentado: verde")
	c.confirmar()
	var o: Dictionary = c.obras.back()
	o.entregue = o.custo.duplicate()
	await andar(v, 12.0)
	conferir(solto(v, o, m) and o.feito == 0.0, "Ele levanta e sai; a obra espera o dia")
	conferir(dorme.estado == "em_casa" and not dorme.corpo.visible, "Quem dorme em casa continua dormindo")
	casos += 1
	v.queue_free()
	await process_frame

# Casa girada colada num campo: a caixa reta dela passa por cima da quina do campo, mas quem colhe ali não
# está no lugar da casa e continua o serviço.
func testar_colhendo() -> void:
	var v = await ilha()
	var c = v.construcao
	var meio := Vector2(34, 37)
	var giro := PI / 4
	limpar_perto(v, meio)
	limpar_perto(v, meio + Vector2(6, 6))
	molde(v, "Campo", meio, giro)
	c.confirmar()
	var o: Dictionary = c.obras.back()
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total)
	v.campos.atualizar(0.0)
	var campo = v.campos.de(o.modelo)
	v.campos.mudar(campo, preload("res://campos.gd").DOURADO)
	var hm: float = c.fichas["Casa"].raio_mundo()
	var casa := meio + Vector2(campo.meia.x + hm + 0.3, 0).rotated(-giro)
	var m = v.rotinas.moradores[0]
	m.esperar()
	m.campo = campo
	# Na quina da caixa reta da casa que cai dentro do campo.
	m.corpo.position = chao(v, casa + (meio - casa).normalized() * (hm + 0.9))
	m.estado = "lavrar"
	molde(v, "Casa", casa, giro)
	conferir(c.local_livre and campo.contem(plano(m.corpo.position)), "Casa colada no campo, com gente colhendo do lado: verde")
	c.confirmar()
	v.rotinas.esvaziar_lotes()
	conferir(m.campo == campo and m.estado in ["lavrar", "lavoura"] and c.obras.back().get("vazio", false), "Quem colhe do lado não é interrompido, e a obra não espera por ele")
	casos += 1
	v.queue_free()
	await process_frame

# Revisão: em prédio girado, a célula livre rente à quina contava como lote e a obra nunca começava.
func testar_quina() -> void:
	var v = await ilha()
	var c = v.construcao
	var r = v.rotinas
	var presas := []
	for k in 16:
		var giro := PI / 4 if k < 8 else 0.2 + k * 0.17
		var hm: float = c.fichas["Casa"].raio_mundo()
		# A quina do lote girado encostada numa célula inteira da grade, em posições diferentes.
		var celula := Vector2(34, 37)
		var centro := celula - Vector2(hm + 0.27, hm + 0.27).rotated(-giro) + Vector2.from_angle(k) * 0.04
		limpar_perto(v, centro)
		for i in 3:
			var m = r.moradores[i]
			m.esperar()
			m.tempo = 60.0
			m.corpo.position = chao(v, celula + Vector2.from_angle(TAU * i / 3) * 0.1)
		v.tutu.parar()
		v.tutu.saindo = false
		var q := centro + Vector2(hm + 0.8, -hm - 0.8).rotated(-giro)
		v.tutu.corpo.position = chao(v, q)
		v.fixos[v.indice_tutu] = Rect2(q, Vector2.ZERO).grow(v.tutu.RAIO)
		r.mover_tutu(v.fixos[v.indice_tutu])
		molde(v, "Casa", centro, giro)
		if not c.local_livre:
			presas.append([k, c.aviso.text])
			continue
		c.confirmar()
		var o: Dictionary = c.obras.back()
		await andar(v, 6.0, func() -> bool: return o.get("vazio", false))
		if not o.get("vazio", false):
			presas.append([k, giro, "não esvaziou"])
		c.demolicao.demolir_obra(o, {})
		await andar(v, 0.2)
	print("travadas: ", presas)
	conferir(presas.is_empty(), "Gente e Tutu rentes à quina de prédio girado: a obra sempre começa")
	casos += 1
	v.queue_free()
	await process_frame

# Revisão: quem levava material de outra obra largava a pilha embaixo do prédio novo, sem acesso.
func testar_frete() -> void:
	var v = await ilha()
	var c = v.construcao
	var r = v.rotinas
	var falhas := []
	var tipos := ["Casa", "Armazém", "Celeiro", "Santuário"]
	limpar_perto(v, Vector2(24, 48))
	molde(v, "Casa", Vector2(24, 48), 0.0)
	c.confirmar()
	var outra: Dictionary = c.obras.back()
	for k in tipos.size():
		var meio := Vector2(36, 34)
		limpar_perto(v, meio)
		var m = r.moradores[k]
		m.esperar()
		m.corpo.position = chao(v, meio + Vector2(0.4, 0.2))
		m.obra = outra
		m.frete = {n = Pronta.armazem(v), saldo = v.armazens.saldo(Pronta.armazem(v), "madeira"), tipo = "madeira", qtd = 4, retirado = true, destino = outra.alvo}
		# Com rota (cai no `desviar`) e parado (cai no `esvaziar_lotes`).
		if k % 2 == 0:
			r.ir(m, outra.alvo, "canteiro")
		else:
			m.estado = "construir"
		var antes: Array = v.lenha.pilhas.keys()
		molde(v, tipos[k], meio, 0.5)
		if not c.local_livre:
			falhas.append([tipos[k], c.aviso.text])
			continue
		c.confirmar()
		var o: Dictionary = c.obras.back()
		r.esvaziar_lotes()
		var outra_pilha: bool = v.lenha.pilhas.keys().any(func(n): return n not in antes)
		# Com rota, sai com a mesma tarefa. Parado, sem rota, a madeira da obra vira carga dele.
		if outra_pilha or m.frete.get("qtd", 0) + m.carga != 4 or (k % 2 == 0 and m.obra != outra):
			falhas.append([tipos[k], "material", m.frete, m.carga])
		var saiu := {ok = false}
		await andar(v, 10.0, func() -> bool:
			saiu.ok = not dentro(v, o, m.corpo)
			return saiu.ok)
		if not saiu.ok or m.frete.get("qtd", 0) + m.carga != 4:
			falhas.append([tipos[k], "não saiu com a carga", m.estado, m.frete, m.carga])
		c.demolicao.demolir_obra(o, {})
		await andar(v, 3.0)
	print("fora do esperado: ", falhas)
	conferir(falhas.is_empty(), "Quem levava material sai do lote com ele na mão")
	casos += 1
	v.queue_free()
	await process_frame
