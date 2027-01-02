extends SceneTree

# Pedreira (Jean, 26 dez): do Livro ao molde, quatro vagas, pedra sem fim e mais devagar que a solta, noite, armazém cheio,
# martelo e save.
# Rodar: godot --headless --path godot --script res://tests/pedreira_test.gd [-- nome do caso]
const Pronta = preload("res://vila_pronta.gd")
const Modelo = preload("res://pedreira_modelo.gd")
const Arquivo = preload("res://arquivo.gd")
const Oficios = preload("res://oficios.gd")
const Catalogo = preload("res://catalogo.gd")
const CAMINHO := "user://teste-pedreira.save"
const TIPO := "Pedreira"
const DT := 0.1
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	testar.call_deferred()

func ilha(gente := 8):
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.celeiros.consumindo = false
	v.mata.frutas.clear()
	Pronta.estoque(v).madeira = 60
	Pronta.estoque(v).pedra = 0
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	while v.rotinas.moradores.size() < gente:
		var m = v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
		v.acomodar(m.corpo, m.corpo.position)
	return v

func fim(v) -> void:
	v.queue_free()
	await process_frame

func andar(v, segundos: float, pronto := Callable()) -> bool:
	for i in roundi(segundos / DT):
		v._physics_process(DT)
		if pronto.is_valid() and pronto.call():
			return true
	return false

func parados(v) -> void:
	for m in v.rotinas.moradores:
		m.esperar()
		m.estado = "livre"
		m.tempo = 0.0
		m.disponivel_em = 0.0
		m.corpo.show()
	v.rotinas.proxima_rodada = 0.0

func pedreira(v, pronta := true, giro = null) -> Dictionary:
	var c = v.construcao
	if "pedreira" not in v.deus.conhecimentos:
		v.deus.conhecimentos.append("pedreira")
	c.selecionar(TIPO)
	if giro != null:
		c.angulo = giro
		c.giro_manual = true
	for raio in range(14, 110, 3):
		for i in 24:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.local_livre:
				c.confirmar()
				c.cancelar()
				var o: Dictionary = c.obras.back()
				if pronta:
					o.entregue = o.custo.duplicate()
					c.trabalhar(o, o.total)
				return o
	c.cancelar()
	return {}

# Sem as pedras soltas, só resta a pedreira.
func sem_soltas(v) -> void:
	for n in v.rotinas.reservas.keys():
		if n.scene_file_path.ends_with("/pedra.glb"):
			v.remover_arvore(n)

func gravar_e_ler(d: Dictionary) -> Dictionary:
	return Arquivo.ler(CAMINHO) if Arquivo.gravar(CAMINHO, d) else {}

func testar_livro() -> void:
	var v = await ilha()
	conferir(not TIPO in v.construcao.catalogo.itens(), "Sem aprender, não aparece no menu")
	v.deus.essencia = 30
	conferir(v.essencia.aprender("pedreira") and v.deus.essencia == 0 and TIPO in v.construcao.catalogo.itens(), "30 de Essência ensina")
	var ficha = Catalogo.predios()[TIPO]
	conferir(ficha.custo == Vector2i(20, 0), "Custa só madeira: vila sem pedra nenhuma consegue erguer")
	var um := pedreira(v)
	conferir(not um.is_empty() and v.pedreiras.locais[um.modelo].recurso == "pedra", "Ergue a pedreira")
	var de_novo := pedreira(v)
	v.construcao.selecionar(TIPO)
	v.construcao.atualizar(v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT * 14))
	conferir(de_novo.is_empty() and v.construcao.motivo_predio == tr("MOTIVO_UMA_PEDREIRA"), "Uma por cidade (%s)" % v.construcao.motivo_predio)
	v.construcao.cancelar()
	conferir(is_equal_approx(ficha.raio_mundo(), Modelo.BOCA), "O lote é o do desenho")
	v.construcao.demolicao.demolir({predio = um.modelo, obra = um})
	conferir(not pedreira(v).is_empty(), "Demolida, dá pra erguer outra")
	await fim(v)

func testar_trabalho() -> void:
	var v = await ilha()
	var o := pedreira(v)
	var n: Node3D = o.modelo
	var onde: Vector3 = v.solo_em(n.position)
	conferir(v.oficios.lugar_de(onde).get("pedreira") == n and v.oficios.lugar_de(onde).oficio == Oficios.PEDREIRO, "Em cima dela: pedreiro")
	var ms: Array = v.rotinas.moradores
	for i in 5:
		v.oficios.soltar(ms[i].corpo, onde)
	conferir(range(5).all(func(i): return ms[i].oficio == Oficios.PEDREIRO and ms[i].pedreira == (n if i < 4 else null)), "Soltos nela, viram pedreiros dela; o quinto não tem vaga")
	parados(v)
	conferir(andar(v, 60.0, func(): return v.pedreiras.equipe(n).filter(func(m): return m.estado == "trabalhar").size() == 4), "Quatro trabalham ao mesmo tempo")
	var postos: Array = v.pedreiras.equipe(n).map(func(m): return m.posto)
	postos.sort()
	conferir(postos == [0, 1, 2, 3] and v.pedreiras.equipe(n).all(func(m): return m.oficio == Oficios.PEDREIRO), "Um em cada lugar, e o quinto vai pras pedras soltas")
	var longe := 0.0
	for m in v.pedreiras.equipe(n):
		longe = maxf(longe, v.rotinas.plano(m.corpo.position).distance_to(v.pedreiras.posto(n, m.posto)))
	conferir(longe < 0.05, "No posto do desenho (até %.2f m)" % longe)
	conferir(v.pedreiras.dica(n, Vector2.ZERO, 9.0) + v.pedreiras.dica(n, Vector2.ZERO, 9.0) != "", "A dica conta quantos trabalham")
	# Trocou de ofício no meio: larga a vaga.
	var m = v.pedreiras.equipe(n)[0]
	v.oficios.dar(m, Oficios.LENHADOR)
	conferir(m.pedreira == null and andar(v, 5.0, func(): return m.fonte != n), "Trocou de ofício, larga a pedreira")
	await fim(v)

# Celeiros colados de verdade, com o vão mínimo do molde e as frentes alinhadas: as quatro vagas continuam valendo.
func colada(v, lados: Array) -> Dictionary:
	var c = v.construcao
	var raio: float = c.fichas["Celeiro"].raio_mundo()
	var passo: float = Modelo.BOCA + raio + 0.55
	if "pedreira" not in v.deus.conhecimentos:
		v.deus.conhecimentos.append("pedreira")
	Pronta.estoque(v).madeira = 100
	for d in range(16, 110, 2):
		for i in 24:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * d)
			if p == null:
				continue
			var lugares := [[TIPO, p]]
			for lado in lados:
				lugares.append(["Celeiro", v.solo_em(p + Vector3(lado * passo, 0, Modelo.BOCA - raio))])
			if lugares.all(func(l):
				if l[1] == null:
					return false
				c.selecionar(l[0])
				c.angulo = 0.0
				c.giro_manual = true
				c.atualizar(l[1])
				return c.local_livre):
				var feitas := []
				for l in lugares:
					c.selecionar(l[0])
					c.angulo = 0.0
					c.giro_manual = true
					c.atualizar(l[1])
					if not c.local_livre:
						break
					c.confirmar()
					var o: Dictionary = c.obras.back()
					o.entregue = o.custo.duplicate()
					c.trabalhar(o, o.total)
					feitas.append(o)
				c.cancelar()
				return feitas[0] if feitas.size() == lugares.size() else {}
	c.cancelar()
	return {}

func testar_vizinhos() -> void:
	for lados in [[-1], [1], [-1, 1]]:
		var v = await ilha()
		var o := colada(v, lados)
		conferir(not o.is_empty(), "Achou lugar pra celeiro colado em %s" % [lados])
		if not o.is_empty():
			var n: Node3D = o.modelo
			for i in 4:
				v.oficios.dar(v.rotinas.moradores[i], Oficios.PEDREIRO, null, n)
			parados(v)
			conferir(andar(v, 90.0, func(): return v.pedreiras.equipe(n).filter(func(m): return m.estado == "trabalhar").size() == 4), "Quatro trabalham")
		await fim(v)

func testar_sem_fim() -> void:
	var v = await ilha()
	var o := pedreira(v)
	sem_soltas(v)
	for i in 4:
		v.oficios.dar(v.rotinas.moradores[i], Oficios.PEDREIRO)
	parados(v)
	conferir(andar(v, 600.0, func(): return Pronta.estoque(v).pedra >= 6), "Sem pedra solta, o pedreiro vai pra pedreira sozinho e entrega (%d)" % Pronta.estoque(v).pedra)
	conferir(v.rotinas.moradores.slice(4).all(func(m): return m.fonte != o.modelo), "Livre não trabalha nela")
	# Faltam dois pra encher: entram dois, e só.
	Pronta.estoque(v).pedra = 48
	parados(v)
	for m in v.rotinas.moradores:
		m.carga = 0
	v.lenha.pilhas.clear()
	andar(v, 400.0)
	conferir(Pronta.estoque(v).pedra == 50, "Enche até a última vaga (%d)" % Pronta.estoque(v).pedra)
	conferir(v.pedreiras.equipe(o.modelo).is_empty(), "Armazém cheio: ninguém quebra à toa")
	conferir(v.lenha.pilhas.values().all(func(p): return p.tipo != "pedra") and v.rotinas.moradores.slice(0, 4).all(func(m): return m.carga == 0 or m.tipo != "pedra"), "Nem larga pilha de pedra no chão")
	# Cheio, o pedreiro leva o material das obras, sem erguer (28 dez).
	var casa := {}
	v.construcao.selecionar("Casa")
	for i in 24 * 12:
		var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * (14 + 3 * (i / 24)))
		if p != null and casa.is_empty():
			v.construcao.atualizar(p)
			if v.construcao.local_livre:
				v.construcao.confirmar()
				casa = v.construcao.obras.back()
	v.construcao.cancelar()
	Pronta.estoque(v).madeira = 40
	for m in v.rotinas.moradores.slice(4):
		v.oficios.dar(m, Oficios.AGRICULTOR)
	parados(v)
	for m in v.rotinas.moradores.slice(4):
		m.disponivel_em = INF
	conferir(not casa.is_empty() and andar(v, 120.0, func(): return casa.entregue == casa.custo) and casa.feito == 0.0, "E leva o material da obra, sem erguer")
	for m in v.rotinas.moradores.slice(4):
		m.disponivel_em = 0.0
	v.ciclo.hora = 500.0
	v.construcao.trabalhar(casa, casa.total)
	Pronta.estoque(v).pedra = 0
	parados(v)
	andar(v, 40.0)
	v.ciclo.hora = 900.0
	v.rotinas.noite = true
	conferir(not v.pedreiras.equipe(o.modelo).is_empty(), "Havia gente trabalhando")
	for i in 3:
		v.rotinas.noite = true
		v.rotinas.atualizar(DT)
	conferir(v.pedreiras.equipe(o.modelo).all(func(m): return m.estado != "trabalhar"), "Anoiteceu, larga na hora")
	for i in 600:
		v.rotinas.noite = true
		v.rotinas.atualizar(DT)
	conferir(v.pedreiras.equipe(o.modelo).is_empty(), "De noite para")
	await fim(v)

func testar_demolir() -> void:
	var v = await ilha()
	var o := pedreira(v)
	sem_soltas(v)
	for i in 4:
		v.oficios.dar(v.rotinas.moradores[i], Oficios.PEDREIRO, null, o.modelo)
	parados(v)
	andar(v, 220.0, func(): return v.rotinas.moradores.slice(0, 4).any(func(m): return m.carga > 0))
	var levavam: int = v.rotinas.moradores.slice(0, 4).reduce(func(s, m): return s + m.carga, 0)
	conferir(levavam > 0, "Já tinham pedra nas costas (%d)" % levavam)
	v.construcao.demolicao.demolir({predio = o.modelo, obra = o})
	conferir(v.pedreiras.locais.is_empty() and v.rotinas.moradores.all(func(m): return m.pedreira == null and m.fonte != o.modelo), "O martelo solta todo mundo")
	andar(v, 120.0)
	conferir(Pronta.estoque(v).pedra >= levavam and v.rotinas.moradores[0].oficio == Oficios.PEDREIRO, "A pedra que levavam chega no armazém, e o ofício fica (%d)" % Pronta.estoque(v).pedra)
	await fim(v)

# Vaga fixa (Jean, 31 dez): pronta, ela se enche sozinha; quem tem vaga só sai mudando de ofício ou morrendo; um fica de fora.
func testar_ordem() -> void:
	var v = await ilha(10)
	var ms: Array = v.rotinas.moradores
	for i in 6:
		v.oficios.dar(ms[i], Oficios.PEDREIRO)
	var o := pedreira(v, false)
	var n: Node3D = o.modelo
	parados(v)
	andar(v, 3.0)
	conferir(v.pedreiras.locais.is_empty() and ms.all(func(m): return m.pedreira == null), "Em obra: ninguém tem vaga")
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	conferir(andar(v, 150.0, func(): return v.pedreiras.equipe(n).filter(func(m): return m.estado == "trabalhar").size() == 4), "Pronta: as quatro vagas se enchem com pedra solta na ilha")
	var donos: Array = v.pedreiras.fixos(n)
	var cortes: Array = donos.map(func(m): return m.corte)
	cortes.sort()
	conferir(cortes == [0, 1, 2, 3] and donos.all(func(m): return m.corte == m.posto), "Cada um com o lugar dele")
	var fora: Array = ms.slice(0, 6).filter(func(m): return m.pedreira == null)
	conferir(fora.size() == 2 and andar(v, 60.0, func(): return fora.all(func(m): return m.fonte != null and m.fonte.scene_file_path.ends_with("/pedra.glb") or m.carga > 0)), "Os outros dois na pedra solta")
	# Uma volta inteira, entrega e tudo: os mesmos quatro, nos mesmos lugares.
	var antes := {}
	for m in donos:
		antes[m] = m.corte
	var trocou := false
	var voltas := {}
	andar(v, 300.0, func():
		for m in v.pedreiras.equipe(n):
			trocou = trocou or m not in antes or m.corte != antes[m] or m.posto != antes[m]
			if m.viagens > 0:
				voltas[m] = true
		return voltas.size() == 4)
	conferir(voltas.size() == 4 and not trocou, "Entregam e voltam sempre pro mesmo lugar")
	# Solto numa pedra da ilha ou no mesmo ofício: a vaga continua dele.
	v.oficios.dar(donos[0], Oficios.PEDREIRO)
	conferir(donos[0].pedreira == n and donos[0].corte == antes[donos[0]], "Solto numa pedra solta, não perde a vaga")
	# Mudou de ofício: um dos dois de fora entra, e o último fica.
	v.oficios.dar(donos[0], Oficios.LENHADOR)
	conferir(donos[0].pedreira == null and donos[0].corte == -1 and andar(v, 10.0, func(): return v.pedreiras.fixos(n).size() == 4), "Mudou de ofício: outro pega a vaga")
	v.velhice.morrer(donos[1])
	andar(v, 10.0)
	conferir(v.pedreiras.fixos(n).size() == 3 and v.rotinas.moradores.filter(func(m): return m.oficio == Oficios.PEDREIRO and m.pedreira == null).size() == 1, "Morreu: a vaga abre, mas o último de fora não entra")
	# Automático e painel tiram de fora primeiro; com um só, sai um da pedreira.
	conferir(v.oficios.candidato(Oficios.CONSTRUTOR, Oficios.PEDREIRO).quem.pedreira == n, "Trocar de ofício pelo painel não leva o último de fora")
	v.oficios.dar(v.rotinas.moradores.filter(func(m): return m.oficio == "")[0], Oficios.PEDREIRO)
	conferir(v.oficios.candidato(Oficios.CONSTRUTOR, Oficios.PEDREIRO).quem.pedreira == null, "Com dois de fora, sai um deles")
	andar(v, 10.0)
	conferir(v.pedreiras.fixos(n).size() == 4, "Chegou mais um mineiro: enche de novo")
	# Demolida e erguida de novo: todos ficam soltos e ela se enche outra vez, com um de fora.
	v.construcao.demolicao.demolir({predio = n, obra = o})
	conferir(v.rotinas.moradores.all(func(m): return m.pedreira == null and m.corte == -1), "Demolida: ninguém tem vaga")
	andar(v, 30.0)
	conferir(v.rotinas.moradores.filter(func(m): return m.oficio == Oficios.PEDREIRO).all(func(m): return m.fonte == null or m.fonte.scene_file_path.ends_with("/pedra.glb")), "Vão todos pra pedra solta")
	Pronta.estoque(v).madeira = 60
	var outra: Node3D = pedreira(v).modelo
	andar(v, 5.0)
	conferir(v.pedreiras.fixos(outra).size() == 4, "Erguida de novo: enche sozinha")
	await fim(v)

# Um mineiro só nunca fica preso na pedreira: pedra solta primeiro; acabou, ajuda nela sem ser dono, e volta quando aparece outra.
func testar_de_fora() -> void:
	var v = await ilha()
	var n: Node3D = pedreira(v).modelo
	var m = v.rotinas.moradores[0]
	v.oficios.dar(m, Oficios.PEDREIRO)
	parados(v)
	conferir(andar(v, 30.0, func(): return m.fonte != null) and m.fonte != n and m.pedreira == null, "Sozinho: fica na pedra solta")
	sem_soltas(v)
	conferir(andar(v, 120.0, func(): return m.fonte == n and m.estado == "trabalhar") and m.pedreira == null, "Acabou a solta: ajuda na pedreira, sem vaga fixa")
	v.oficios.dar(v.rotinas.moradores[1], Oficios.PEDREIRO)
	andar(v, 3.0)
	conferir(m.pedreira == n and m.corte == m.posto and m.estado == "trabalhar", "Chegou outro: quem já cortava fica com a vaga e não perde o bloco")
	# Solto nela com a mão: entra mesmo sendo o último de fora.
	v.oficios.soltar(v.rotinas.moradores[1].corpo, v.solo_em(n.position))
	conferir(v.rotinas.moradores[1].pedreira == n, "Solto nela com a mão, ganha a vaga")
	await fim(v)

# Ninguém atravessa a rocha nem as pilhas, na ida e na volta, com a pedreira em qualquer giro; o bloco pronto sobe na grua.
func testar_patio() -> void:
	for giro in [0.0, 0.7, 2.4, -1.9]:
		var v = await ilha()
		sem_soltas(v)
		var o := pedreira(v, true, giro)
		var n: Node3D = o.modelo
		conferir(absf(angle_difference(n.rotation.y, giro)) < 0.01, "Giro %.1f" % giro)
		for i in 4:
			v.oficios.dar(v.rotinas.moradores[i], Oficios.PEDREIRO, null, n)
		parados(v)
		var batidas := {}
		var dentro := {}
		var subiu := {}
		var entregues := {}
		# O bloco demora; adianta o relógio de quem está cortando.
		andar(v, 150.0, func():
			if n.has_meta("icando"):
				subiu[n] = true
			for m in v.rotinas.moradores.slice(0, 4):
				var l: Vector3 = n.to_local(m.corpo.position)
				if Modelo.solido(n, Vector2(l.x, l.z), 0.1):
					batidas[m] = Vector2(l.x, l.z)
				if m.estado == "trabalhar" and m.fonte == n:
					dentro[m] = true
					m.tempo = minf(m.tempo, 3.0)
				if m.carga > 0 and v.pedreiras.dentro(m.corpo.position) == null:
					entregues[m] = true
			return entregues.size() == 4)
		conferir(dentro.size() == 4 and entregues.size() == 4 and batidas.is_empty(), "Os quatro entram, cortam e saem com o bloco sem atravessar pedra %s" % [batidas.values()])
		conferir(not subiu.is_empty(), "Bloco pronto sobe na grua")
		await fim(v)

# Um dia inteiro com quatro, armazém com espaço: o ritmo que o Jean pediu é uns 45 (1 jan; eram 20).
func testar_dia() -> void:
	var v = await ilha()
	sem_soltas(v)
	var n: Node3D = pedreira(v).modelo
	for i in 4:
		v.oficios.dar(v.rotinas.moradores[i], Oficios.PEDREIRO, null, n)
	parados(v)
	v.ciclo.hora = 0.0
	var tirou := 0
	for i in 12:
		andar(v, 100.0)
		tirou += Pronta.estoque(v).pedra
		Pronta.estoque(v).pedra = 0
	conferir(tirou >= 38 and tirou <= 52, "Num dia, com quatro: %d pedras" % tirou)
	await fim(v)

func testar_save() -> void:
	var v = await ilha()
	sem_soltas(v)
	var em_obra := pedreira(v, false)
	em_obra.entregue = em_obra.custo.duplicate()
	v.construcao.trabalhar(em_obra, em_obra.total * 0.4)
	var d := gravar_e_ler(Arquivo.capturar(v))
	var w = await ilha(3)
	conferir(Pronta.restaurar(w, d) and w.construcao.obras.size() == 1 and is_equal_approx(w.construcao.obras[0].feito, em_obra.feito) and w.pedreiras.locais.is_empty(), "Em obra: volta com o andamento")
	await fim(w)
	v.construcao.trabalhar(em_obra, em_obra.total)
	var n: Node3D = em_obra.modelo
	# Dois soltos nela e um que veio sozinho.
	for i in 3:
		v.oficios.dar(v.rotinas.moradores[i], Oficios.PEDREIRO, null, n if i < 2 else null)
	parados(v)
	conferir(andar(v, 90.0, func(): return v.pedreiras.equipe(n).filter(func(m): return m.estado == "trabalhar").size() == 3), "Três cortando")
	andar(v, 20.0)
	d = gravar_e_ler(Arquivo.capturar(v))
	conferir(not d.is_empty() and d.versao == 3, "Grava com gente trabalhando, na mesma versão")
	w = await ilha(3)
	conferir(Pronta.restaurar(w, d) and w.pedreiras.locais.size() == 1 and w.construcao.obras.is_empty(), "Volta pronta")
	var dela: Node3D = w.pedreiras.locais.keys()[0]
	conferir(range(3).map(func(i): return w.rotinas.moradores[i].pedreira) == [dela, dela, null] and dela.position.is_equal_approx(n.position), "Cada um lembra da dele")
	conferir(range(3).all(func(i):
		var a = v.rotinas.moradores[i]
		var b = w.rotinas.moradores[i]
		return b.estado == "trabalhar" and b.fonte == dela and b.posto == a.posto and is_equal_approx(b.tempo, a.tempo) and a.tempo < v.pedreiras.segundos(n) - 10.0), "Cada um no posto dele, com o bloco pela metade")
	var w_cortes: Array = w.rotinas.moradores.map(func(m): return m.corte)
	andar(w, 1.0)
	conferir(w.pedreiras.equipe(dela).size() == 3 and w.pedreiras.equipe(dela).all(func(m): return m.estado == "trabalhar"), "E seguem cortando")
	conferir(andar(w, 200.0, func(): return Pronta.estoque(w).pedra >= 3), "Os três blocos chegam no armazém")
	await fim(w)
	for i in 2:
		conferir(w_cortes[i] == v.rotinas.moradores[i].corte, "No mesmo lugar fixo")
	d = Arquivo.capturar(v)
	Arquivo.cidade_do_jogador(d).pessoas[0].corte = -1
	conferir(gravar_e_ler(d).is_empty(), "Recusa lugar ruim")
	for ruim in [-1, 99, "a", 1.0]:
		d = Arquivo.capturar(v)
		Arquivo.cidade_do_jogador(d).pessoas[0].pedreira = ruim
		conferir(gravar_e_ler(d).is_empty(), "Recusa pedreira %s" % [ruim])
	for ruim in [{posto = -1}, {posto = "a"}, {tempo = -1.0}, {tempo = 500.0}, {obra = 999}, {obra = 0.5}]:
		d = Arquivo.capturar(v)
		Arquivo.cidade_do_jogador(d).pessoas[0].bloco.merge(ruim, true)
		conferir(gravar_e_ler(d).is_empty(), "Recusa bloco %s" % [ruim])
	# Aponta pra uma obra que não é pedreira pronta: abre e ignora.
	d = Arquivo.capturar(v)
	Arquivo.cidade_do_jogador(d).pessoas[0].pedreira = 0
	Arquivo.cidade_do_jogador(d).pessoas[0].bloco.obra = 0
	d = gravar_e_ler(d)
	w = await ilha(3)
	conferir(Pronta.restaurar(w, d) and w.rotinas.moradores[0].pedreira == null and w.rotinas.moradores[0].fonte == null, "Obra que não é pedreira não conta")
	await fim(w)
	await fim(v)

func testar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["livro", "trabalho", "ordem", "de_fora", "patio", "vizinhos", "sem_fim", "dia", "demolir", "save"]:
		if pedidos.is_empty() or caso in pedidos:
			print("--- ", caso)
			await call("testar_" + caso)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
