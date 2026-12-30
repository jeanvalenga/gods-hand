extends SceneTree

# Fase 3 · Rodada 3D: plantio, colheita e entrega. A safra inteira com aldeões livres (ceifa, feixes,
# entrega na porta do celeiro, preparo e novo broto) sem perder nem criar comida, as vagas por campo e
# o teto da vila, a noite, celeiros cheios, celeiro com a porta fechada por casas (lição da estrada
# travada: ninguém fica parado com trigo nas costas), save no meio da colheita e da entrega, martelo no
# campo e no celeiro de destino.
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Campos = preload("res://campos.gd")
const Celeiros = preload("res://celeiros.gd")
const DT := 0.1
var sucesso := true
# Maior tempo que alguém ficou parado, à vista, com trigo nas costas.
var parado := {}
var pior_parado := 0.0

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://alcance.gd").livre = true # Aqui se constrói e se pega em qualquer canto da ilha.
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func ilha():
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	# Aqui cada feixe é contado: a vila não come (o consumo tem a suíte dele, consumo_test).
	v.celeiros.consumindo = false
	# Nem o Tutu ajuda na ceifa (ajuda_tutu_test).
	v.tutu.ajuda.sem_ceifar = INF
	Pronta.estoque(v).madeira = 100
	Pronta.estoque(v).pedra = 50
	for i in range(v.rotinas.moradores.size(), 16):
		var casa = v.rotinas.casa_com_vaga()
		if casa == null:
			break
		var m = v.rotinas.nascer(casa)
		v.acomodar(m.corpo, m.corpo.position)
	# 4A: só agricultor trabalha no campo.
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "agricultor")
	parado.clear()
	pior_parado = 0.0
	return v

func obra(v, tipo: String, de := 14, ate := 110) -> Node3D:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(de, ate, 3):
		for i in 24:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.valido:
				c.confirmar()
				var o: Dictionary = c.obras.back()
				o.entregue = o.custo.duplicate()
				c.trabalhar(o, o.total)
				v.campos.atualizar(0.0)
				return o.modelo
	c.cancelar()
	return null

func campo(v, estagio: int, de := 14) -> RefCounted:
	var c = v.campos.de(obra(v, "Campo", de))
	v.campos.mudar(c, estagio)
	return c

# Toda a comida que já saiu do pé: celeiros, feixes e costas.
func comida(v) -> int:
	var soma: int = v.celeiros.total()
	for c in v.campos.lista:
		soma += c.feixes
	for m in v.rotinas.moradores:
		soma += m.trigo
	return soma

func passo(v, dt := DT) -> void:
	v._physics_process(dt)
	for m in v.rotinas.moradores:
		var p: Vector2 = v.rotinas.plano(m.corpo.position)
		var antes = parado.get(m)
		if m.trigo <= 0 or not m.corpo.visible or m.estado == "praca" or antes == null or antes[0].distance_to(p) > 0.3:
			parado[m] = [p, 0.0]
		else:
			antes[1] += dt
			pior_parado = maxf(pior_parado, antes[1])

func ate(v, segundos: float, pronto: Callable) -> float:
	for i in roundi(segundos / DT):
		if pronto.call():
			return i * DT
		passo(v)
	return segundos if pronto.call() else INF

func carregando(v) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.trigo > 0)

func fechar(v, lote: Rect2) -> void:
	v.fixos.append(lote)
	v.rotinas.bloquear(lote)
	v.celeiros.acessos.clear()

func abrir_de_novo(v, lote: Rect2) -> void:
	v.fixos.erase(lote)
	v.rotinas.liberar_lote(lote)
	v.celeiros.acessos.clear()

func testar() -> void:
	var casos := {ciclo=testar_ciclo, equipes=testar_equipes, folga=testar_folga, noite=testar_noite, cheio=testar_cheio, cercado=testar_cercado, apertado=testar_apertado, save=testar_save, martelo=testar_martelo}
	var pedidos := OS.get_cmdline_user_args()
	for nome in casos:
		if pedidos.is_empty() or nome in pedidos:
			await casos[nome].call()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func testar_ciclo() -> void:
	var v = await ilha()
	var c = campo(v, Campos.DOURADO)
	var safra: int = Campos.comida_da_safra(c.area())
	var no_mapa: float = c.centro.distance_to(v.rotinas.plano(Pronta.celeiro(v).position))
	var maximo := 0
	var repetida := false
	var certo := true
	var t := 0.0
	var primeira := INF
	var colhido := INF
	var tudo := INF
	var plantado := INF
	var faixas := false
	var perto := INF
	while t < 900.0 and plantado == INF:
		passo(v)
		t += DT
		var equipe: Array = v.rotinas.moradores.filter(func(m): return m.campo == c)
		maximo = maxi(maximo, equipe.size())
		for m in equipe:
			repetida = repetida or equipe.any(func(k): return k != m and k.vaga == m.vaga)
			for k in equipe:
				if k != m and k.estado == "lavrar" and m.estado == "lavrar":
					perto = minf(perto, k.corpo.position.distance_to(m.corpo.position))
		certo = certo and comida(v) == 60 + (c.ceifado if c.estagio == Campos.DOURADO else safra)
		if c.estagio == Campos.DOURADO and c.trabalho > 60 and not faixas:
			var total: int = c.plantas.multimesh.instance_count
			faixas = c.plantas.multimesh.visible_instance_count + c.restolho.multimesh.visible_instance_count == total and c.restolho.visible and c.restolho.multimesh.visible_instance_count > 0
			var texto: String = v.campos.texto(c)
			conferir(tr("CAMPO_COLHENDO") % floori(100 * c.trabalho / Campos.trabalho_total(c)) in texto, "Painel mostra a colheita andando (%s)" % texto)
		if primeira == INF and v.celeiros.total() > 60:
			primeira = t
		if colhido == INF and c.estagio == Campos.PREPARO:
			colhido = t
		if tudo == INF and v.celeiros.total() == 60 + safra:
			tudo = t
		if c.estagio == Campos.BROTO:
			plantado = t
	print("Celeiro a %.0f m do campo: primeira entrega %.0f s, colhido %.0f s, tudo guardado %.0f s, plantado %.0f s" % [no_mapa, primeira, colhido, tudo, plantado])
	conferir(primeira < 180.0, "Primeira entrega em menos de 3 min")
	conferir(plantado < 420.0, "Colheita, entrega e plantio em menos de 7 min com quatro aldeões")
	conferir(certo, "Nenhuma comida perdida nem criada em nenhum passo")
	conferir(maximo == 4 and not repetida, "Quatro aldeões no campo, cada um na sua vaga")
	conferir(perto > 1.0, "Trabalhando lado a lado sem se encostar (mais perto: %.1f m)" % perto)
	conferir(faixas, "A ceifa abre faixas de restolho no lugar do trigo")
	ate(v, 90.0, func(): return v.celeiros.total() == 60 + safra)
	conferir(v.celeiros.total() == 60 + safra and c.feixes == 0, "A safra inteira (%d) chega ao celeiro" % safra)
	ate(v, 20.0, func(): return v.campos.trabalhadores(c) == 0)
	conferir(v.rotinas.moradores.all(func(m): return m.campo == null), "Com o broto crescendo, os aldeões ficam livres")
	conferir(pior_parado < 3.0, "Ninguém fica parado com trigo nas costas (%.1f s)" % pior_parado)
	v.queue_free()
	await process_frame

func testar_equipes() -> void:
	var v = await ilha()
	for i in 4:
		campo(v, Campos.PREPARO, 14 + i * 12)
	conferir(v.campos.lista.size() == 4, "Quatro campos esperando plantio")
	var maximo := 0
	var primeiros_ok := true
	for i in 2000:
		# O serviço não acaba, para dar tempo de quem estava rezando chegar.
		for c in v.campos.lista:
			c.trabalho = minf(c.trabalho, 1.0)
		passo(v)
		var por_campo: Array = v.campos.lista.map(func(c): return v.campos.trabalhadores(c))
		maximo = maxi(maximo, por_campo.reduce(func(a, b): return a + b, 0))
		if por_campo.max() - por_campo.min() > 1:
			primeiros_ok = false
		if maximo == 16:
			break
	# 4A: caiu o teto de 40% da vila; quem limita são os agricultores e as vagas de cada campo.
	conferir(maximo == 16, "16 agricultores e 4 campos de 4 vagas: 16 nos campos (%d)" % maximo)
	conferir(primeiros_ok, "Cada campo ganha o primeiro antes de algum ganhar o segundo, e a equipe antes da folga")
	v.queue_free()
	await process_frame

# A terceira e a quarta vaga são folga: todo campo com serviço e caminho completa os dois dele antes (GPTÉCO e Jean, 25 dez).
func so_agricultores(v, quantos: int, campo_deles = null) -> void:
	for i in v.rotinas.moradores.size():
		var m = v.rotinas.moradores[i]
		v.oficios.dar(m, "agricultor" if i < quantos else "", campo_deles)
		m.esperar()
		m.tempo = 0.0

func quantos_em(v) -> Array:
	return v.campos.lista.map(func(c): return v.campos.trabalhadores(c))

func testar_folga() -> void:
	var v = await ilha()
	var a = campo(v, Campos.PREPARO)
	var b = campo(v, Campos.PREPARO, 26)
	# Cinco soltos no mesmo campo: os dois que sobram dele completam o outro antes de alguém virar folga.
	so_agricultores(v, 5, a)
	var furou := false
	for i in 2000:
		# O serviço não acaba, para dar tempo de quem estava rezando chegar.
		a.trabalho = minf(a.trabalho, 1.0)
		b.trabalho = minf(b.trabalho, 1.0)
		passo(v)
		var n := quantos_em(v)
		furou = furou or (n[0] > 2 and n[1] < 2)
		if n[0] + n[1] == 5:
			break
	conferir(not furou and quantos_em(v) == [3, 2], "Cinco que preferem o mesmo campo: 2 e 2, e só então o terceiro (%s)" % str(quantos_em(v)))
	# Oito soltos no mesmo campo: a equipe dos dois primeiro, depois a folga, e cabem quatro em cada.
	so_agricultores(v, 8, a)
	furou = false
	for i in 3000:
		a.trabalho = minf(a.trabalho, 1.0)
		b.trabalho = minf(b.trabalho, 1.0)
		passo(v)
		var n := quantos_em(v)
		furou = furou or (n[0] > 2 and n[1] < 2)
		if n[0] + n[1] == 8:
			break
	conferir(not furou and quantos_em(v) == [4, 4], "Oito que preferem o mesmo campo: 2 e 2 antes da folga, e fecham em 4 e 4 (%s)" % str(quantos_em(v)))
	# Três num campo, e outro amadurece depois: quem é folga vai pra lá ao entregar.
	v.campos.mudar(b, Campos.BROTO)
	v.campos.mudar(a, Campos.DOURADO)
	so_agricultores(v, 3, a)
	# Quem saiu pra rezar ou passear termina antes de vir: com 60 s, dependia do sorteio.
	var t := ate(v, 150.0, func(): return quantos_em(v) == [3, 0])
	conferir(t < 150.0, "Só um campo pede gente: os três vão pra ele")
	v.campos.mudar(b, Campos.DOURADO)
	t = ate(v, 200.0, func(): return quantos_em(v)[1] == 1)
	conferir(t < 200.0 and quantos_em(v)[0] <= 2 and a.estagio == Campos.DOURADO, "O outro amadureceu: a folga vai pra ele ao entregar (%.0f s, %s)" % [t, str(quantos_em(v))])
	# Campo em que ninguém chega não segura a folga dos outros.
	v.campos.mudar(a, Campos.PREPARO)
	v.campos.mudar(b, Campos.PREPARO)
	var lote := Rect2(b.centro - Vector2.ONE * 9.0, Vector2.ONE * 18.0)
	fechar(v, lote)
	b.conferido_em = -INF
	so_agricultores(v, 3)
	t = ate(v, 150.0, func(): return quantos_em(v) == [3, 0])
	conferir(t < 150.0 and not b.alcancavel, "Campo sem caminho não segura os outros: os três ficam no que dá (%s)" % str(quantos_em(v)))
	conferir(v.campos.andando(a) and v.campos.com_problema() == b, "O problema é o campo sem caminho")
	v.queue_free()
	await process_frame

func testar_noite() -> void:
	var v = await ilha()
	var c = campo(v, Campos.DOURADO, 40)
	ate(v, 400.0, func(): return not carregando(v).is_empty() and v.rotinas.moradores.any(func(m): return m.estado == "lavrar"))
	conferir(not carregando(v).is_empty(), "Um levando trigo e outro ceifando")
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 1.0
	passo(v)
	passo(v)
	conferir(v.rotinas.noite and not v.rotinas.moradores.any(func(m): return m.estado == "lavrar"), "Anoiteceu: quem ceifava para")
	var trabalho: float = c.trabalho
	var soma := comida(v)
	var t := ate(v, 200.0, func(): return carregando(v).is_empty())
	conferir(t < 200.0 and v.celeiros.total() > 60, "Quem levava trigo termina a entrega de noite")
	ate(v, 40.0, func(): return false)
	conferir(v.rotinas.noite and c.trabalho == trabalho and v.campos.trabalhadores(c) == 0 and comida(v) == soma, "De noite ninguém volta pro campo e nada se perde")
	v.ciclo.hora = 1.0
	t = ate(v, 120.0, func(): return c.trabalho > trabalho)
	conferir(t < 120.0, "De manhã a colheita continua de onde parou")
	v.queue_free()
	await process_frame

func testar_cheio() -> void:
	var v = await ilha()
	var c = campo(v, Campos.DOURADO)
	var safra: int = Campos.comida_da_safra(c.area())
	var s = v.celeiros.saldo(Pronta.celeiro(v))
	s.quantidade = 500
	var t := ate(v, 400.0, func(): return c.estagio == Campos.PREPARO)
	conferir(t < 400.0 and c.feixes == safra and carregando(v).is_empty(), "Celeiro cheio: a safra inteira fica em feixes no campo")
	conferir(c.montes.multimesh.visible_instance_count == ceili(safra / 3.0), "Um feixe em pé a cada 3 de comida (%d)" % c.montes.multimesh.visible_instance_count)
	conferir(tr("CAMPO_SEM_CELEIRO") in v.campos.texto(c), "Painel avisa que os celeiros estão cheios (%s)" % v.campos.texto(c))
	t = ate(v, 300.0, func(): return c.estagio == Campos.BROTO)
	conferir(t < 300.0, "O campo é plantado de novo mesmo com os feixes esperando")
	v.campos.mudar(c, Campos.DOURADO)
	ate(v, 60.0, func(): return false)
	conferir(c.trabalho == 0.0 and v.campos.trabalhadores(c) == 0, "Com uma safra parada no campo, a próxima espera em pé e ninguém fica preso ali")
	s.quantidade = 100
	t = ate(v, 400.0, func(): return s.quantidade >= 100 + safra)
	conferir(t < 400.0, "Abriu espaço: os feixes vão pro celeiro")
	conferir(pior_parado < 3.0, "Ninguém parado com trigo (%.1f s)" % pior_parado)
	# Espaço menor que a carga: leva o que cabe e o resto continua no campo.
	c.feixes = 20
	s.quantidade = 495 - v.rotinas.moradores.reduce(func(a, m): return a + m.trigo, 0)
	for m in v.rotinas.moradores:
		m.trigo = 0
		m.esperar()
	s.quantidade = 495
	v.campos.mudar(c, Campos.BROTO)
	ate(v, 200.0, func(): return s.quantidade == 500)
	conferir(s.quantidade == 500 and comida(v) == 515, "Só cabem 5: leva 5 e os outros 15 ficam no campo (%d)" % c.feixes)
	v.queue_free()
	await process_frame

# Campo cercado: não gasta rotas impossíveis, avisa no painel e volta a chamar quando abre.
func testar_cercado() -> void:
	var v = await ilha()
	var c = campo(v, Campos.DOURADO, 20)
	var muros := []
	var fora: float = c.meia.x * 1.5 + 2.0
	for lado in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		var meio: Vector2 = c.centro + lado * fora
		var tamanho := Vector2(1.0, 2 * fora + 2) if lado.x != 0 else Vector2(2 * fora + 2, 1.0)
		muros.append(Rect2(meio - tamanho * 0.5, tamanho))
	for muro in muros:
		fechar(v, muro)
	ate(v, 30.0, func(): return false)
	conferir(not c.alcancavel and v.campos.trabalhadores(c) == 0 and c.trabalho == 0.0 and not v.rotinas.tentativas.has(c.no.get_instance_id()), "Campo cercado não chama ninguém nem tenta rotas")
	conferir(tr("CAMPO_SEM_CAMINHO") in v.campos.texto(c), "Painel avisa que ninguém chega ao campo")
	for muro in muros:
		abrir_de_novo(v, muro)
	var t := ate(v, 90.0, func(): return c.trabalho > 0.0)
	conferir(t < 90.0, "Abriu passagem: a colheita começa")
	v.queue_free()
	await process_frame

# Cidade apertada: o ponto em frente à porta fica bloqueado ou vira uma ilhota sem saída.
func testar_apertado() -> void:
	var v = await ilha()
	var r = v.rotinas
	var n: Node3D = Pronta.celeiro(v)
	var livre: Vector2i = v.celeiros.acesso(n)
	var porta: Vector2 = v.construcao.ponto_de_entrega(n)
	conferir(livre != Celeiros.SEM_ACESSO and r.celula_acessivel(livre) and Vector2(livre).distance_to(porta) < 2.0, "Celeiro inicial: entrega numa célula livre ao lado da porta (%.2f m do ponto)" % Vector2(livre).distance_to(porta))
	# Um celeiro construído em cada um de 8 giros: sempre há ponto alcançável, perto da porta.
	var c = v.construcao
	var pior := 0.0
	var giros := 0
	for k in 8:
		c.selecionar("Celeiro")
		c.giro_manual = true
		c.angulo = TAU * k / 8 + 0.3
		var posto = null
		for raio in range(20, 90, 4):
			for i in 24:
				var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
				if p == null:
					continue
				c.atualizar(p)
				if c.valido:
					c.confirmar()
					posto = c.obras.back()
					break
			if posto != null:
				break
		if posto == null:
			c.cancelar()
			continue
		posto.entregue = posto.custo.duplicate()
		c.trabalhar(posto, posto.total)
		var a: Vector2i = v.celeiros.acesso(posto.modelo)
		if a != Celeiros.SEM_ACESSO:
			giros += 1
			pior = maxf(pior, Vector2(a).distance_to(c.ponto_de_entrega(posto.modelo)))
		# Direto nele: alvo_em mira pela câmera, e uma casa na frente seria demolida no lugar.
		c.demolicao.demolir({predio=posto.modelo, obra=c.demolicao.obra_de(posto.modelo)})
	conferir(giros >= 6 and pior < 2.5, "Celeiro em %d giros: ponto alcançável a até %.2f m da porta" % [giros, pior])
	# Ilhota na porta: células livres em volta do ponto, cercadas dos quatro lados.
	var campo_perto = campo(v, Campos.DOURADO, 20)
	var ilhota := Rect2(Vector2(livre) - Vector2.ONE * 0.6, Vector2.ONE * 1.2)
	var muros := []
	for lado in [Rect2(ilhota.position + Vector2(-1.6, -1.6), Vector2(4.4, 0.8)), Rect2(ilhota.position + Vector2(-1.6, 2.0), Vector2(4.4, 0.8)),
			Rect2(ilhota.position + Vector2(-1.6, -1.6), Vector2(0.8, 4.4)), Rect2(ilhota.position + Vector2(2.0, -1.6), Vector2(0.8, 4.4))]:
		muros.append(lado)
		fechar(v, lado)
	# Ilhota vira bolsão: conta como ocupada (rotinas.refazer_bolsoes).
	conferir(r.bolsoes.has(livre), "Cenário: a célula da porta virou uma ilhota sem saída")
	var outra: Vector2i = v.celeiros.acesso(n)
	conferir(outra != Celeiros.SEM_ACESSO and outra != livre and r.celula_acessivel(outra), "O celeiro usa outro ponto alcançável em volta")
	var t := ate(v, 400.0, func(): return v.celeiros.total() > 60)
	conferir(t < 400.0, "O trigo chega ao celeiro com a porta fechada")
	# Agora o celeiro inteiro cercado, com alguém no meio da entrega.
	t = ate(v, 300.0, func(): return carregando(v).any(func(m): return m.estado == "levar_trigo"))
	conferir(t < 300.0, "Alguém levando trigo")
	var antes := comida(v)
	var guardado: int = v.celeiros.total()
	# Até 8 m o celeiro ainda recebe de quem para do lado de fora do cerco.
	var volta: Rect2 = v.celeiros.lote_de(n).grow(10.0)
	fechar(v, volta)
	pior_parado = 0.0
	parado.clear()
	conferir(v.celeiros.acesso(n) == Celeiros.SEM_ACESSO and not v.celeiros.aceita(1), "Cenário: celeiro sem acesso nenhum")
	t = ate(v, 120.0, func(): return carregando(v).is_empty())
	conferir(t < 120.0 and v.celeiros.total() == guardado, "Quem levava trigo devolve ao campo")
	conferir(pior_parado < 7.0, "Sem acesso, ninguém fica parado com o trigo (%.1f s)" % pior_parado)
	conferir(tr("CAMPO_SEM_ACESSO") in v.campos.texto(campo_perto), "Painel avisa que o celeiro está sem acesso")
	ate(v, 60.0, func(): return false)
	conferir(comida(v) >= antes and carregando(v).is_empty(), "Os feixes esperam no campo, sem ninguém preso")
	abrir_de_novo(v, volta)
	t = ate(v, 300.0, func(): return v.celeiros.total() > guardado)
	conferir(t < 300.0, "Abriu caminho: a entrega volta sozinha")
	# Sem celeiro e sem campo para devolver: leva pra casa, não fica na rua.
	t = ate(v, 400.0, func(): return carregando(v).any(func(m): return m.estado == "levar_trigo"))
	if t == INF:
		var solto = r.moradores.filter(func(m): return m.estado in ["livre", "espera", "passear"])[0]
		solto.esperar()
		solto.trigo = 5
	fechar(v, volta)
	v.campos.remover(campo_perto.no)
	pior_parado = 0.0
	parado.clear()
	var com_trigo: Array = carregando(v)
	t = ate(v, 200.0, func(): return com_trigo.all(func(m): return m.estado == "em_casa"))
	conferir(not com_trigo.is_empty() and t < 200.0 and com_trigo.all(func(m): return m.trigo > 0), "Sem celeiro nem campo: vai pra casa com o trigo")
	abrir_de_novo(v, volta)
	guardado = v.celeiros.total()
	t = ate(v, 200.0, func(): return carregando(v).is_empty())
	conferir(t < 200.0 and v.celeiros.total() > guardado, "Com o caminho aberto, sai de casa e entrega")
	v.queue_free()
	await process_frame

func testar_save() -> void:
	var v = await ilha()
	var c = campo(v, Campos.DOURADO, 40)
	var preparo = campo(v, Campos.PREPARO, 60)
	ate(v, 400.0, func(): return not carregando(v).is_empty() and c.trabalho > 100 and preparo.trabalho > 5)
	c.feixes += 4
	var soma := comida(v)
	var levando := carregando(v).size()
	conferir(levando > 0 and c.estagio == Campos.DOURADO, "Save no meio da colheita, com %d levando trigo" % levando)
	var dados := Arquivo.capturar(v)
	var caminho := "user://teste-plantio-%d.save" % Time.get_ticks_usec()
	conferir(Arquivo.gravar(caminho, dados), "Gravação")
	var lido := Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	conferir(not lido.is_empty(), "O save abre")
	var w = await ilha()
	Pronta.restaurar(w, lido)
	w.campos.atualizar(0.0)
	w.campos.atualizar(0.0)
	var d = w.campos.lista[0]
	var e = w.campos.lista[1]
	conferir(comida(w) == soma, "Mesma comida somando celeiro, feixes e costas (%d)" % soma)
	conferir(carregando(w).size() == levando and carregando(w)[0].pacote.visible, "Quem levava trigo volta com ele nas costas")
	conferir(is_equal_approx(d.trabalho, c.trabalho) and d.ceifado == c.ceifado and d.feixes == c.feixes and is_equal_approx(e.trabalho, preparo.trabalho) and e.estagio == Campos.PREPARO, "Colheita e preparo voltam no mesmo ponto")
	conferir(d.restolho.multimesh.visible_instance_count == c.restolho.multimesh.visible_instance_count, "Restolho igual ao carregar")
	var safra: int = Campos.comida_da_safra(d.area())
	var total: int = soma + safra - d.ceifado
	ate(w, 600.0, func(): return w.celeiros.total() == total)
	conferir(w.celeiros.total() == total, "Depois de carregar, a safra termina sem perder nem duplicar (%d)" % w.celeiros.total())
	# Saves de antes da 3D: sem trabalho nem feixes.
	var antigo: Dictionary = lido.duplicate(true)
	for o in antigo.cidades[0].obras:
		if o.has("campo"):
			o.campo = {estagio = Campos.DOURADO, tempo = 0.0, chuva = false}
	for p in antigo.cidades[0].pessoas:
		p.erase("trigo")
	conferir(valida(antigo), "Save de antes da 3D continua abrindo")
	for mal in [["feixes", -1], ["feixes", 2.5], ["trabalho", INF], ["trabalho", -1.0], ["estagio", 4]]:
		var ruim: Dictionary = lido.duplicate(true)
		for o in ruim.cidades[0].obras:
			if o.has("campo"):
				o.campo[mal[0]] = mal[1]
		conferir(not valida(ruim), "Save com %s = %s é recusado" % mal)
	for mal in [0, 13, "9"]:
		var ruim: Dictionary = lido.duplicate(true)
		ruim.cidades[0].pessoas[0].trigo = mal
		conferir(not valida(ruim), "Save com trigo nas costas = %s é recusado" % [mal])
	v.queue_free()
	w.queue_free()
	await process_frame

func valida(d: Dictionary) -> bool:
	var caminho := "user://teste-plantio-v-%d.save" % Time.get_ticks_usec()
	Arquivo.gravar(caminho, d)
	var lido := Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	return not lido.is_empty()

func testar_martelo() -> void:
	var v = await ilha()
	var c = v.construcao
	var alvo = campo(v, Campos.DOURADO, 40)
	# Celeiro de destino demolido no meio da entrega.
	v.celeiros.saldo(Pronta.celeiro(v)).quantidade = 500
	var novo := obra(v, "Celeiro", 14)
	ate(v, 500.0, func(): return carregando(v).any(func(m): return m.estado == "levar_trigo"))
	var levava: Array = carregando(v)
	conferir(not levava.is_empty(), "Trigo a caminho do celeiro novo")
	conferir(tr("SALDO_A_CAMINHO") % levava.reduce(func(a, m): return a + m.trigo, 0) in dica_de(v, novo), "A dica do celeiro mostra o que vem a caminho")
	v.celeiros.saldo(Pronta.celeiro(v)).quantidade = 150
	var soma := comida(v)
	c.demolicao.demolir(c.demolicao.alvo_em(novo.position))
	conferir(levava.all(func(m): return m.estado == "levar_trigo" and m.entrega == v.celeiros.saldo(Pronta.celeiro(v))), "Destino demolido: a entrega segue pro outro celeiro")
	ate(v, 200.0, func(): return levava.all(func(m): return m.trigo == 0))
	conferir(comida(v) >= soma and v.celeiros.total() > 150, "Nada se perde no desvio")
	# Campo demolido com feixes e gente trabalhando.
	ate(v, 300.0, func(): return alvo.feixes > 0 and v.rotinas.moradores.any(func(m): return m.campo == alvo and m.estado == "lavrar"))
	soma = comida(v)
	var martelo: Dictionary = c.demolicao.alvo_em(alvo.no.position)
	conferir("\n".join(c.demolicao.resumo(martelo)).contains(tr("DEMOLIR_FEIXES") % [alvo.feixes, 0]), "A dica do martelo diz pra onde vão os feixes")
	c.demolicao.demolir(martelo)
	passo(v)
	conferir(comida(v) == soma and v.rotinas.moradores.all(func(m): return m.campo == null), "Campo demolido: feixes vão pro celeiro e os aldeões ficam livres")
	v.queue_free()
	await process_frame

func dica_de(v, n: Node3D) -> String:
	for i in 40:
		var texto: String = v.celeiros.dica(n, Vector2.ZERO, 0.1)
		if not texto.is_empty():
			return texto
	return ""
