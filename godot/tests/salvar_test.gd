extends SceneTree

# Salvar e carregar no meio das coisas (checklist de 21 dez, itens 7, 15, 18, 21, 59 e 79).
# Cada caso grava o save num arquivo de verdade, lê de volta numa ilha nova e confere que nada
# some, nada duplica e nada fica travado depois de carregar.
# Rodar: godot --headless --path godot --script res://tests/salvar_test.gd

const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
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
	return v

# Grava num arquivo, lê, abre numa ilha nova e descarta a antiga.
func recarregar(v):
	var caminho := "user://teste-salvar-%d.save" % Time.get_ticks_usec()
	var gravou: bool = Arquivo.gravar(caminho, Arquivo.capturar(v))
	var lido := Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	v.queue_free()
	if not gravou or lido.is_empty():
		conferir(false, "Gravação e leitura do save")
		return null
	var nova = await ilha()
	Pronta.restaurar(nova, lido)
	return nova

func iniciar(v, tipo := "Casa") -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	for x in range(-30, 31, 6):
		for z in range(-30, 31, 6):
			var p = v.solo_em(Vector3(x, 0, z))
			c.atualizar(p)
			if c.local_livre:
				c.confirmar()
				return c.obras.back()
	c.cancelar()
	return {}

func livres(v) -> void:
	for m in v.rotinas.moradores:
		m.esperar()
		m.estado = "livre"
		m.tempo = 20

# Nenhuma reserva nem entrega pendente em armazéns e pilhas.
func zerou(v) -> bool:
	for local in v.armazens.locais.values():
		for saldo in local.values():
			if saldo.reservado or saldo.a_caminho:
				return false
	for saldo in v.lenha.pilhas.values():
		if saldo.reservado:
			return false
	return true

func pilhas(v, tipo: String) -> int:
	var soma := 0
	for n in v.lenha.pilhas:
		if v.lenha.pilhas[n].tipo == tipo:
			soma += v.lenha.pilhas[n].quantidade
	return soma

# Toda a madeira (ou pedra) da ilha fora das árvores e das pedras soltas: armazéns, pilhas, mão dos aldeões e obras.
func madeira_total(v) -> int:
	return material_total(v, "madeira")

func material_total(v, tipo: String) -> int:
	var soma: int = v.armazens.total(tipo)
	for m in v.rotinas.moradores:
		if m.madeira > 0 and m.material == tipo:
			soma += m.madeira
		if m.tipo == tipo or m.carga == 0:
			soma += m.carga
		if m.frete.get("retirado", false) and m.frete.tipo == tipo:
			soma += m.frete.qtd
	for o in v.construcao.obras:
		if o.has("entregue"):
			soma += o.entregue.get(tipo, 0)
	return soma

func ninguem_preso(v) -> bool:
	return v.rotinas.moradores.all(func(m): return m.obra.is_empty() and m.frete.is_empty() and m.madeira == 0 and m.carga == 0)

func segurar(v, n: Node3D) -> void:
	v.lenha.cancelar(n)
	v.segurado = n
	v.origem = n.position
	v.pose_original = n.transform
	v.na_mao = true
	v.historico.clear()

func testar() -> void:
	seed(2112)
	await testar_mao_e_aldeao()
	await testar_armazem_pela_metade()
	await testar_estrada_no_meio()
	await testar_patio_no_caminho()
	await testar_tronco_rolando()
	await testar_chuva()
	await testar_falha_ao_abrir()
	await testar_carregar_pelo_menu()
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)

# Item 7: aldeão a caminho com madeira reservada, a mão entrega o resto. Salvar e carregar
# antes da retirada e com a madeira na mão do aldeão. A obra termina e o lote fica limpo.
func testar_mao_e_aldeao() -> void:
	var v = await ilha()
	var r = v.rotinas
	for n in r.reservas:
		r.reservas[n] = 0
	Pronta.guardar(r.vila, 4, 0)
	var o := iniciar(v)
	if o.is_empty():
		conferir(false, "7 · Lote da casa")
		v.queue_free()
		return
	var custo: int = o.custo.madeira
	livres(v)
	r.atualizar(0.3)
	conferir(v.armazens.saldo(Pronta.armazem(v), "madeira").reservado == 4, "7 · Aldeão reserva 4 madeiras pra obra")
	# Item 12 (21 dez): a mão passa à frente de frete só reservado. Por isso a mão entra
	# depois da retirada; antes dela, salvar e carregar só com a reserva.
	var pilha = v.lenha.criar(v.solo_em(Pronta.armazem(v).position + Vector3(6, 0, 6)), 7)
	var total := madeira_total(v)
	v = await recarregar(v)
	if v == null:
		return
	r = v.rotinas
	o = v.construcao.obras[0]
	conferir(o.entregue.madeira == 0 and v.armazens.saldo(Pronta.armazem(v), "madeira").reservado == 4 and pilhas(v, "madeira") == 7 and madeira_total(v) == total,
		"7 · Carregar com o aldeão indo buscar: contador, canteiro e reserva batem")
	var retirou := false
	for i in 2000:
		r.atualizar(0.1)
		if r.moradores.any(func(m): return m.frete.get("retirado", false)):
			retirou = true
			break
	conferir(retirou and Pronta.estoque(r.vila).madeira == 0, "7 · Aldeão retira a madeira")
	pilha = v.lenha.pilhas.keys().filter(func(n): return v.lenha.pilhas[n].tipo == "madeira")[0]
	segurar(v, pilha)
	v.largar(o.alvo)
	var na_mao: int = 7 - (custo - 4)
	var fora: bool = not o.lote.has_point(Vector2(pilha.position.x, pilha.position.z))
	conferir(o.entregue.madeira == custo - 4 and v.mao_vazia() and fora and v.lenha.pilhas[pilha].quantidade == na_mao,
		"7 · Obra aceita só o que falta (%d) e a sobra fica ao lado (%d)" % [custo - 4, na_mao])
	var entregue: int = o.entregue.madeira
	v = await recarregar(v)
	if v == null:
		return
	r = v.rotinas
	o = v.construcao.obras[0]
	var carregando: Array = r.moradores.filter(func(m): return m.frete.get("retirado", false))
	conferir(carregando.size() == 1 and carregando[0].frete.qtd == 4 and o.entregue.madeira == entregue and madeira_total(v) == total,
		"7 · Carregar com a madeira na mão do aldeão: nada some nem duplica")
	for i in 3000:
		r.atualizar(0.1)
		if o not in v.construcao.obras:
			break
	# Mais um pouco: a equipe solta a obra e a sobra solta da mão pode ir pro depósito.
	# Rodada D: a sobra agora fica numa pilha ao lado da obra e alguém leva ao depósito (demora mais).
	for i in 1500:
		r.atualizar(0.1)
		if ninguem_preso(v) and v.lenha.pilhas.values().all(func(s): return not s.reservado):
			break
	await process_frame
	var no_lote: bool = v.lenha.pilhas.keys().any(func(n): return o.lote.grow(0.5).has_point(Vector2(n.position.x, n.position.z)))
	conferir(o not in v.construcao.obras and o.entregue.madeira == custo and madeira_total(v) == total - custo,
		"7 · Obra termina com exatamente %d madeiras" % custo)
	conferir(not no_lote and not is_instance_valid(o.canteiro) and zerou(v) and ninguem_preso(v), "7 · Lote limpo e ninguém travado")
	v.queue_free()

# Item 15: obra de armazém pela metade, salvar e carregar, depois o martelo.
func testar_armazem_pela_metade() -> void:
	var v = await ilha()
	var r = v.rotinas
	var c = v.construcao
	for n in r.reservas:
		r.reservas[n] = 0
	Pronta.guardar(r.vila, 0, 0)
	var o := iniciar(v, "Armazém")
	if o.is_empty():
		conferir(false, "15 · Lote do armazém")
		v.queue_free()
		return
	o.entregue = o.custo.duplicate()
	c.conferir(o)
	c.trabalhar(o, o.total * 0.5)
	var canteiro: Dictionary = o.canteiro.quantidade.duplicate()
	var feito: float = o.feito
	v = await recarregar(v)
	if v == null:
		return
	r = v.rotinas
	c = v.construcao
	o = c.obras[0]
	conferir(o.canteiro.quantidade == canteiro and is_equal_approx(o.feito, feito) and o.entregue == o.custo,
		"15 · Armazém pela metade volta com as mesmas pilhas %s" % str(canteiro))
	var esperado := {}
	for tipo in ["madeira", "pedra"]:
		esperado[tipo] = canteiro[tipo] + floori((o.custo[tipo] - canteiro[tipo]) * 0.75)
	var antes := {madeira=pilhas(v, "madeira"), pedra=pilhas(v, "pedra")}
	v.camera.position = o.modelo.position + Vector3(0, 15, 1)
	var alvo: Dictionary = c.demolicao.alvo_em(o.modelo.position + Vector3.UP * 0.5)
	conferir(alvo.get("obra") == o and c.demolicao.recuperavel(alvo) == esperado, "15 · Martelo promete o que está no lote + 75%% do usado %s" % str(esperado))
	c.demolicao.demolir(alvo)
	var sobra := {madeira=pilhas(v, "madeira") - antes.madeira, pedra=pilhas(v, "pedra") - antes.pedra}
	conferir(o not in c.obras and sobra == esperado, "15 · Demolir deixa %s no chão" % str(sobra))
	var estoque: Dictionary = Pronta.estoque(r.vila).duplicate()
	for i in 6000:
		r.atualizar(0.1)
		if v.lenha.pilhas.is_empty() and ninguem_preso(v):
			break
	conferir(v.lenha.pilhas.is_empty() and ninguem_preso(v) and Pronta.estoque(r.vila).madeira == estoque.madeira + esperado.madeira and Pronta.estoque(r.vila).pedra == estoque.pedra + esperado.pedra
		and zerou(v), "15 · Aldeões recolhem a sobra pro depósito sem perder nem duplicar")
	v.queue_free()

# Item 18 com estrada: salvar com o aldeão indo buscar pedra e com a pedra na mão.
func testar_estrada_no_meio() -> void:
	var v = await ilha()
	var r = v.rotinas
	var c = v.construcao
	for n in r.reservas:
		r.reservas[n] = 0
	var rua := estrada_nova(v)
	if rua.is_empty():
		conferir(false, "18 · Estrada em obra")
		v.queue_free()
		return
	var cobrados: int = rua.cobra.count(true)
	Pronta.guardar(r.vila, 0, cobrados)
	livres(v)
	var reservou := false
	for i in 200:
		r.atualizar(0.1)
		if v.armazens.saldo(Pronta.armazem(v), "pedra").reservado > 0 and not r.moradores.any(func(m): return m.frete.get("retirado", false)):
			reservou = true
			break
	conferir(cobrados > 0 and reservou, "18 · Estrada com %d trechos pagos: aldeão vai buscar" % cobrados)
	var reservado: int = v.armazens.saldo(Pronta.armazem(v), "pedra").reservado
	var total := material_total(v, "pedra")
	v = await recarregar(v)
	if v == null:
		return
	r = v.rotinas
	c = v.construcao
	rua = c.obras.filter(func(o): return o.tipo == "Estrada")[0]
	conferir(v.armazens.saldo(Pronta.armazem(v), "pedra").reservado == reservado and material_total(v, "pedra") == total, "18 · Estrada: carregar indo buscar mantém a reserva")
	var carregou := false
	for i in 3000:
		r.atualizar(0.1)
		if r.moradores.any(func(m): return m.madeira > 0 or m.frete.get("retirado", false)):
			carregou = true
			break
	conferir(carregou, "18 · Estrada: aldeão com pedra na mão")
	total = material_total(v, "pedra")
	var pagos: Array = rua.pagos.duplicate()
	v = await recarregar(v)
	if v == null:
		return
	r = v.rotinas
	c = v.construcao
	rua = c.obras.filter(func(o): return o.tipo == "Estrada")[0]
	conferir(material_total(v, "pedra") == total and rua.pagos == pagos, "18 · Estrada: carregar com a pedra na mão, nada some nem duplica")
	for i in 6000:
		r.atualizar(0.1)
		if rua not in c.obras:
			break
	conferir(rua not in c.obras and rua.feitos.all(func(f): return f >= c.TRABALHO_TRECHO - 0.0001) and Pronta.estoque(r.vila).pedra == 0
		and pilhas(v, "pedra") == 0, "18 · Estrada termina gastando exatamente %d pedras" % cobrados)
	conferir(zerou(v) and ninguem_preso(v), "18 · Estrada: ninguém fica travado")
	v.queue_free()

# Estrada nova em obra (nada pago), em terreno livre perto da rua principal.
func estrada_nova(v) -> Dictionary:
	var c = v.construcao
	for u in [36, -36, 20, -20, 12, -12]:
		for lado in [-1, 1]:
			var a: Vector2 = c.cidade(u, lado * 3.0)
			var b: Vector2 = c.cidade(u, lado * 18.0)
			var livre := true
			for i in 16:
				var q := a.lerp(b, i / 15.0)
				var solo = v.solo_em(Vector3(q.x, 0, q.y))
				if solo == null or solo.y < 1.5 or v.fixos.any(func(f): return f.grow(1.5).has_point(q)):
					livre = false
					break
			if not livre:
				continue
			c.restaurar({tipo = "Estrada", piso = "ladrilho", transform=Transform3D(), lote=Rect2(), feito=0.0, feitos=[0.0, 0.0, 0.0],
				pagos=[false, false, false], pontos=PackedVector2Array([a, b])})
			c.atualizar_caminhos()
			var o: Dictionary = c.historico.back()
			if o in c.obras:
				return o
	return {}

# Item 21: armazéns cheios, aldeão levando madeira pro pátio. Salvar no caminho: chega uma vez só.
func testar_patio_no_caminho() -> void:
	var v = await ilha()
	var r = v.rotinas
	var a = v.armazens
	for n in r.reservas:
		r.reservas[n] = 0
	var saldo = a.saldo(Pronta.armazem(a.v), "madeira")
	saldo.quantidade = saldo.limite
	var m = r.moradores[0]
	m.esperar()
	m.tipo = "madeira"
	m.carga = 4
	r.mostrar_pacote(m)
	r.decidir(m)
	for i in 10:
		r.atualizar_morador(m, 0.05, 1)
	var cheio: int = saldo.quantidade
	conferir(m.carga == 4 and m.estado == "entregar" and v.lenha.pilhas.is_empty(), "21 · Tudo cheio: aldeão a caminho do pátio")
	var total := madeira_total(v)
	v = await recarregar(v)
	if v == null:
		return
	r = v.rotinas
	a = v.armazens
	m = r.moradores[0]
	conferir(m.carga == 4 and m.estado == "entregar" and madeira_total(v) == total, "21 · Carregar com a carga no caminho do pátio")
	for i in 4000:
		r.atualizar_morador(m, 0.05, 1)
		if m.carga == 0:
			break
	conferir(m.carga == 0 and pilhas(v, "madeira") == 4 and a.saldo(Pronta.armazem(a.v), "madeira").quantidade == cheio and madeira_total(v) == total
		and a.saldo(Pronta.armazem(a.v), "madeira").a_caminho == 0, "21 · Carga chega no pátio uma vez só")
	v.queue_free()

# Item 59: tronco rolando na encosta, salvar, carregar e pegar de novo com a mão.
func testar_tronco_rolando() -> void:
	var v = await ilha()
	var r = v.rotinas
	var arvore: Node3D = r.reservas.keys().filter(func(n): return v.arvores.usa_corpo(n) and n != v.tutu.carga)[0]
	var madeira: int = r.reservas[arvore]
	var alto: Vector3 = v.solo_em(Vector3(40, 0, 104))
	arvore.position = alto + Vector3.UP * 2
	arvore.rotation = Vector3.ZERO
	v.voos[arvore] = Vector3(0, 0, 3)
	for i in 40:
		await physics_frame
		v.atualizar_voos(1.0 / 60)
	var onde: Vector3 = arvore.position
	conferir(arvore in v.voos, "59 · Tronco ainda rolando na hora de salvar")
	v = await recarregar(v)
	if v == null:
		return
	r = v.rotinas
	var achado: Node3D = null
	for n in r.reservas:
		if n.position.distance_to(onde) < 0.05:
			achado = n
	conferir(achado != null and achado in v.voos and r.reservas[achado] == madeira, "59 · Volta rolando no mesmo lugar com a mesma madeira")
	if achado == null:
		v.queue_free()
		return
	for i in 3:
		await physics_frame
		v.atualizar_voos(1.0 / 60)
	v.vista(1)
	v.alvo = achado.to_global(v.caixas[achado].get_center())
	v.distancia = 15
	v.atualizar_camera()
	var evento := InputEventMouseButton.new()
	evento.position = v.camera.unproject_position(v.alvo)
	evento.button_index = MOUSE_BUTTON_LEFT
	for pressionado in [true, false]:
		evento.pressed = pressionado
		v._unhandled_input(evento)
		v._physics_process(0)
	conferir(v.segurado == achado and v.na_mao and achado not in v.voos, "59 · Depois de carregar, a mão pega o tronco de novo")
	v.cancelar()
	for i in 900:
		if achado not in v.voos:
			break
		if v.arvores.usa_corpo(achado):
			await physics_frame
		v.atualizar_voos(1.0 / 60)
	conferir(achado not in v.voos and achado in r.reservas and r.reservas[achado] == madeira, "59 · Solto de novo, para e continua sendo a mesma árvore")
	v.queue_free()

# Item 79: salvar no meio da chuva. Ela continua e não passa dos limites de árvores e flores.
func testar_chuva() -> void:
	var v = await ilha()
	var magia = v.milagres
	var r = v.rotinas
	var ponto = null
	for x in range(-60, 61, 10):
		var p = v.solo_em(Vector3(x, 0, 80))
		if p != null and p.y > 1.5:
			ponto = p
			break
	if ponto == null:
		conferir(false, "79 · Lugar pra chover")
		v.queue_free()
		return
	var arvores: int = r.reservas.size()
	magia.chover(ponto)
	var limite: int = magia.chuvas[0].limite
	for i in 40:
		magia.atualizar(0.1)
	var chuva: Dictionary = magia.chuvas[0]
	var antes := {tempo=chuva.tempo, total=chuva.total, total_flores=chuva.total_flores}
	conferir(chuva.total > 0 or chuva.total_flores > 0, "79 · Chuva já brotando na hora de salvar")
	v = await recarregar(v)
	if v == null:
		return
	magia = v.milagres
	r = v.rotinas
	conferir(magia.chuvas.size() == 1 and is_equal_approx(magia.chuvas[0].tempo, antes.tempo) and magia.chuvas[0].total == antes.total
		and magia.chuvas[0].total_flores == antes.total_flores, "79 · Chuva volta no mesmo ponto: %s" % str(antes))
	var flores: int = 0
	for i in 200:
		if magia.chuvas.is_empty():
			break
		flores = magia.chuvas[0].total_flores
		magia.atualizar(0.1)
	var novas: int = r.reservas.size() - arvores
	conferir(magia.chuvas.is_empty() and novas <= limite and novas >= antes.total, "79 · Chuva termina com %d árvores novas (limite %d)" % [novas, limite])
	conferir(flores <= magia.MAX_FLORES_POR_CHUVA, "79 · Flores sem passar do limite (%d de %d)" % [flores, magia.MAX_FLORES_POR_CHUVA])
	v.queue_free()

# 23 dez: no PC com Radeon a ilha não montou (faltava um arquivo importado) e a tela ficou em "Carregando a
# ilha". Agora a partida avisa, para tudo e nunca grava por cima do save. Os erros no log aqui são de propósito.
func testar_falha_ao_abrir() -> void:
	var caminho := "user://teste-falha-%d.save" % Time.get_ticks_usec()
	var v = await ilha()
	var dados := Arquivo.capturar(v)
	v.queue_free()
	Arquivo.gravar(caminho, dados)
	var antes := FileAccess.get_file_as_bytes(caminho)
	conferir(not Arquivo.gravar(caminho, {}) and FileAccess.get_file_as_bytes(caminho) == antes, "Captura vazia não substitui o save")
	var sem_ilha = await partida_com_falha(caminho, "res://nao_existe.tscn")
	conferir(sem_ilha.falhou and sem_ilha.resumo.visible and sem_ilha.resumo.text == tr("FALHA_ILHA") and not sem_ilha.jogar.visible and not sem_ilha.zerar.visible, "Ilha que não monta: avisa e só deixa sair")
	sem_ilha.iniciado = true
	sem_ilha.salvar()
	sem_ilha._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	conferir(FileAccess.get_file_as_bytes(caminho) == antes, "Ilha que não monta: o save fica como estava")
	sem_ilha.iniciado = false
	sem_ilha.free()
	# Revisão do GPTÉCO (23 dez): um modelo que ainda não foi importado some da cena sem derrubar a ilha.
	for modelo in ["ilha", "tutu", "mao"]:
		var cena := "user://teste-sem-%s.tscn" % modelo
		var texto := FileAccess.get_file_as_string("res://avora.tscn")
		conferir("modelos/%s.glb" % modelo in texto, "Cenário: a cena usa %s.glb" % modelo)
		FileAccess.open(cena, FileAccess.WRITE).store_string(texto.replace("modelos/%s.glb" % modelo, "modelos/nao_existe.glb"))
		var quebrada = await partida_com_falha(caminho, cena)
		conferir(quebrada.falhou and quebrada.resumo.text == tr("FALHA_ILHA") and not quebrada.jogar.visible, "Sem %s.glb: avisa em vez de ficar carregando" % modelo)
		quebrada.free()
		DirAccess.remove_absolute(cena)
	for invalida in [null, [0, 1, 2, 3, 4], [Vector3.INF, 1, 2, 3, 4], [Vector3.ZERO, 1, INF, 3, 4], [Vector3.ZERO, 1, 2, "3", 4], [Vector3.ZERO, 1, 2, 3, NAN], [Vector3.ZERO, 1, 2, 3, 4, 5]]:
		dados.camera = invalida
		Arquivo.gravar(caminho, dados)
		conferir(Arquivo.ler(caminho).is_empty(), "Recusa câmera inválida %s" % str(invalida))
	dados.camera = [Vector3.ZERO]
	Arquivo.gravar(caminho, dados)
	antes = FileAccess.get_file_as_bytes(caminho)
	conferir(Arquivo.ler(caminho).is_empty(), "Recusa câmera incompleta antes de restaurar")
	var pela_metade = await partida_com_falha(caminho, "res://avora.tscn")
	pela_metade._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	conferir(pela_metade.resumo.text == tr("SAVE_INVALIDO") and pela_metade.jogar.text == tr("NOVO_JOGO") and not pela_metade.zerar.visible and FileAccess.get_file_as_bytes(caminho) == antes, "Save que não abre inteiro: avisa, não oferece continuar e não grava por cima")
	pela_metade.free()
	DirAccess.remove_absolute(caminho + ".invalido")
	DirAccess.remove_absolute(caminho)

func partida_com_falha(caminho: String, cena: String):
	var jogo = preload("res://partida.tscn").instantiate()
	jogo.caminho = caminho
	jogo.cena_da_ilha = cena
	root.add_child(jogo)
	for i in 10:
		await physics_frame
	return jogo

# Revisão do GPTÉCO (23 dez): voltar ao menu, esperar os figurantes andarem na praça e carregar fechava o jogo.
func testar_carregar_pelo_menu() -> void:
	var caminho := "user://teste-menu-%d.save" % Time.get_ticks_usec()
	var jogo = await partida_com_falha(caminho, "res://avora.tscn")
	jogo.vila.som.button_pressed = true
	jogo.comecar()
	conferir(jogo.salvar_espaco(1), "Partida salva no espaço 1")
	for volta in 2:
		jogo.voltar_ao_menu()
		for i in 30:
			await physics_frame
		var figurantes: Array = jogo.passeio.duplicate()
		conferir(figurantes.size() == 5 and figurantes.all(func(n): return n.is_inside_tree()), "Menu principal com os figurantes na praça")
		conferir(jogo.carregar(jogo.caminho_do_espaco(1)), "Carregar pelo menu principal")
		for i in 30:
			await physics_frame
		conferir(jogo.iniciado and not jogo.falhou and jogo.passeio.is_empty() and not jogo.tela.visible, "A partida carregada segue, sem figurante")
	# Pelo menu de novo, agora Continuar.
	jogo.voltar_ao_menu()
	for i in 30:
		await physics_frame
	jogo.comecar()
	await physics_frame
	conferir(jogo.iniciado and jogo.passeio.is_empty(), "Continuar pelo menu principal")
	for arquivo in [caminho, caminho + ".bak", jogo.caminho_do_espaco(1)]:
		DirAccess.remove_absolute(arquivo)
	jogo.free()
