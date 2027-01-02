extends "res://tests/gravidade_test.gd"

# Vida, Gravidade e os consertos do pátio juntos (2 jan): ferido, morte e esfera na creche e na Pedreira com um prédio colado na
# frente, fruta puxada, viúvos por dano que se juntam com as crianças e o save com tudo acontecendo.
# godot --headless --path godot --script res://tests/vida_no_patio_test.gd [-- juntar_caso]
const Creche = preload("res://creche_modelo.gd")
const Pedreira = preload("res://pedreira_modelo.gd")
const DAQUI := ["juntar_feridos", "juntar_mortes", "juntar_esfera", "juntar_fruta", "juntar_viuvos", "juntar_save"]
const TIPOS := {Creche = ["Casa", Creche.BOCA], Pedreira = ["Celeiro", Pedreira.BOCA]}

func erguer_em(v, tipo: String, p: Vector3) -> Node3D:
	var c = v.construcao
	c.selecionar(tipo)
	c.angulo = 0.0
	c.giro_manual = true
	c.atualizar(p)
	if c.local_livre:
		c.confirmar()
		c.cancelar()
		var o: Dictionary = c.obras.back()
		o.entregue = o.custo.duplicate()
		c.trabalhar(o, o.total)
		return o.modelo
	c.cancelar()
	return null

func cabe(v, tipo: String, p: Vector3) -> bool:
	var c = v.construcao
	c.selecionar(tipo)
	c.angulo = 0.0
	c.giro_manual = true
	c.atualizar(p)
	var livre: bool = c.local_livre
	c.cancelar()
	return livre

# O prédio com outro a 55 cm da boca, 1 m pro lado: só se entra dando a volta na quina.
func par(v, tipo: String) -> Array:
	var outro: String = TIPOS[tipo][0]
	var passo: float = TIPOS[tipo][1] + v.construcao.fichas[outro].raio_mundo() + 0.55
	var meio: Vector3 = v.construcao.casas_em_ordem()[0].position
	for raio in range(8, 60, 2):
		for i in 24:
			var p = v.solo_em(meio + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			var q = v.solo_em(p + Vector3(1.0, 0, passo)) if p != null else null
			if q != null and cabe(v, outro, q) and cabe(v, tipo, p):
				return [erguer_em(v, tipo, p), erguer_em(v, outro, q)]
	return []

# A vila com o prédio e quem vai usar: 4 mineiros, ou 5 crianças e quem cuida.
func cena(tipo: String) -> Dictionary:
	preload("res://alcance.gd").livre = true
	var v = await ilha(10)
	v.construcao.fichas["Casa"].vagas = 30
	v.ciclo.hora = 120.0
	v.rotinas.fe = 500.0
	for conhecimento in ["creche", "pedreira"]:
		if conhecimento not in v.deus.conhecimentos:
			v.deus.conhecimentos.append(conhecimento)
	Pronta.estoque(v).madeira = 60
	Pronta.estoque(v).pedra = 0
	var dois := par(v, tipo)
	conferir(dois.size() == 2 and dois[0] != null and dois[1] != null, "%s com vizinho colado" % tipo)
	var turma := []
	if tipo == "Creche":
		for i in 5:
			var m = v.familias.nascer(v.construcao.casas_em_ordem()[0], [] as Array[int], null, v.centro_da_praca())
			v.familias.definir(m, m.mulher, 100.0)
			m.tempo = 0.0
			turma.append(m)
	else:
		for i in 4:
			v.oficios.dar(v.rotinas.moradores[i], Oficios.PEDREIRO, null, dois[0])
			turma.append(v.rotinas.moradores[i])
	return {v = v, n = dois[0], frente = dois[1], turma = turma}

func la_dentro(m) -> bool:
	return m.estado == "creche" or (m.estado == "trabalhar" and m.fonte != null and m.pedreira == m.fonte)

func no_patio(v, m) -> bool:
	return m.corpo.visible and (v.creches.dentro(m.corpo.position) != null or v.pedreiras.dentro(m.corpo.position) != null)

func na_parede(v, n: Node3D, p: Vector3) -> float:
	var l := Vector2(p.x - n.position.x, p.z - n.position.z).rotated(n.rotation.y).abs()
	return v.construcao.ficha_de(n).raio_mundo() - maxf(l.x, l.y)

# Anda até `pronto`, medindo o quanto alguém entra na parede do vizinho.
func ate(c: Dictionary, segundos: float, pronto: Callable) -> bool:
	var v = c.v
	for i in roundi(segundos / DT):
		v._physics_process(DT)
		for m in v.rotinas.moradores:
			if m.corpo.visible and m.estado in ["ir_creche", "patio_creche", "encostar", "buscar", "entregar", "voltar"] and not no_patio(v, m):
				c.fundo = maxf(c.get("fundo", -INF), na_parede(v, c.frente, m.corpo.position))
		if pronto.call():
			return true
	return false

# Mancando todos, um deles exausto: entram, trabalham, saem e chegam em casa pela volta da quina.
func juntar_feridos() -> void:
	for tipo in TIPOS:
		var c := await cena(tipo)
		var v = c.v
		for m in v.rotinas.moradores:
			deixar_com(v, m, 0.3)
		var entraram := {}
		await process_frame
		var foi := ate(c, 300.0, func():
			for m in c.turma:
				if la_dentro(m):
					entraram[m] = true
			return entraram.size() == c.turma.size())
		conferir(foi and entraram.keys().all(func(m): return m.vital.manco), "%s: os %d entram mancando" % [tipo, c.turma.size()])
		var exausto = c.turma[0]
		exausto.cansaco = v.sono.EXAUSTO
		exausto.sono_em = v.sono.agora()
		conferir(ate(c, 120.0, func(): return exausto.dormindo), "%s: o exausto sai mancando e dorme de dia (%s)" % [tipo, exausto.estado])
		v.ciclo.hora = 905.0
		var dormiram := ate(c, 300.0, func(): return c.turma.all(func(m): return m.estado == "em_casa" or m.dormindo))
		conferir(dormiram, "%s: e de noite todos dormem (%s)" % [tipo, ", ".join(c.turma.map(func(m): return m.estado))])
		conferir(c.fundo < 0.05, "%s: sem cortar a quina (%.2f)" % [tipo, c.fundo])
		await fim(v)
		casos -= 1
	casos += 1

func vagas_certas(v, n: Node3D) -> bool:
	if n in v.pedreiras.locais:
		var donos: Array = v.pedreiras.fixos(n).map(func(m): return m.corte)
		return donos.size() == v.pedreiras.fixos(n).size() and donos.all(func(k): return donos.count(k) == 1) and v.pedreiras.fixos(n).all(func(m): return m in v.rotinas.moradores)
	var quem = v.creches.cuidador(n)
	return quem == null or (quem in v.rotinas.moradores and quem.cuida == n)

# Morre um entrando, um lá dentro e um saindo. Ninguém fica preso e a vaga é de outro.
func juntar_mortes() -> void:
	for tipo in TIPOS:
		for fase in ["entrando", "dentro", "saindo"]:
			var c := await cena(tipo)
			var v = c.v
			var alvo := {}
			var quer := {entrando = ["patio_creche", "encostar"], dentro = ["creche", "trabalhar"], saindo = ["voltar", "entregar", "sair", "passear"]}
			var ja := {}
			ate(c, 400.0, func():
				for m in v.rotinas.moradores:
					if m in c.turma or m.cuida != null:
						if la_dentro(m):
							ja[m] = true
						if m.estado in quer[fase] and no_patio(v, m) and (fase != "saindo" or ja.has(m)):
							alvo.m = m
							return true
				if fase == "saindo" and tipo == "Creche" and ja.size() >= c.turma.size():
					v.ciclo.hora = 905.0
				return false)
			if not alvo.has("m"):
				conferir(false, "%s %s: não achou ninguém no pátio" % [tipo, fase])
				await fim(v)
				continue
			var pedra: int = no_chao(v, "pedra") + Pronta.estoque(v).pedra
			var levava: int = alvo.m.carga if alvo.m.tipo == "pedra" else 0
			v.vida.ferir(alvo.m, 999.0, "pedra")
			conferir(not vivo(v, alvo.m) and reservas_de_gente_morta(v) == 0 and vagas_certas(v, c.n), "%s, morre %s: sai da conta, sem vaga presa" % [tipo, fase])
			conferir(no_chao(v, "pedra") + Pronta.estoque(v).pedra == pedra + levava, "%s %s: a carga (%d) fica no chão" % [tipo, fase, levava])
			if tipo == "Creche" and fase != "saindo":
				# Morre quem cuida também: outro assume, e as crianças que sobraram voltam.
				var quem = v.creches.cuidador(c.n)
				if quem != null:
					v.vida.ferir(quem, 999.0, "fogo")
				var resta: Array = c.turma.filter(func(m): return vivo(v, m))
				conferir(ate(c, 300.0, func(): return v.creches.aberta(c.n) and resta.all(la_dentro)), "Outro assume e as crianças voltam")
			elif tipo == "Pedreira":
				conferir(ate(c, 200.0, func(): return v.pedreiras.equipe(c.n).any(la_dentro)), "A Pedreira segue trabalhando")
			v.ciclo.hora = 905.0
			conferir(ate(c, 300.0, func(): return v.rotinas.moradores.all(func(m): return m.estado == "em_casa" or m.dormindo)), "%s %s: ninguém preso de noite" % [tipo, fase])
			await fim(v)
			casos -= 1
	casos += 1

# A esfera em cima do pátio: leva adulto, nunca criança; solto, ele volta ao serviço sem vaga repetida.
func juntar_esfera() -> void:
	for tipo in TIPOS:
		var c := await cena(tipo)
		var v = c.v
		conferir(ate(c, 300.0, func(): return c.turma.all(la_dentro) and (tipo != "Creche" or v.creches.aberta(c.n))), "%s: todos lá dentro" % tipo)
		var antes: int = v.rotinas.moradores.size()
		var onde: Vector3 = v.solo_em(c.n.position)
		# Só gente: sem pilha por perto.
		for n in v.lenha.pilhas.keys():
			if n.position.distance_to(onde) < 12.0:
				v.lenha.pilhas[n].quantidade = 0
				v.lenha.atualizar(n)
		for n in v.rotinas.reservas.keys():
			if n.position.distance_to(onde) < 12.0:
				v.remover_arvore(n)
		abrir(v, onde)
		segurar(v, 2.0)
		v.rotinas.atualizar(PASSO)
		var subiram: Array = g(v).itens.map(func(i): return i.m)
		conferir(not subiram.is_empty() and subiram.all(func(m): return m != null and not m.crianca and m.estado == "suspenso"), "%s: sobem %d adultos do pátio, nenhuma criança" % [tipo, subiram.size()])
		if tipo == "Creche":
			conferir(v.creches.cuidador(c.n) not in subiram, "Quem cuidava largou o posto")
		largar(v, onde)
		segurar(v, 4.0)
		conferir(g(v).descendo.is_empty() and v.voos.is_empty() and subiram.all(func(m): return v.vida.inteiro(m)), "%s: soltos parados no pátio, sem se machucar" % tipo)
		conferir(ate(c, 400.0, func(): return c.turma.all(func(m): return m.estado in ["creche", "trabalhar", "buscar", "entregar", "encostar", "patio_creche", "ir_creche"]) and vagas_certas(v, c.n) and (tipo != "Creche" or v.creches.aberta(c.n))), "%s: e a vida segue (%s)" % [tipo, ", ".join(c.turma.map(func(m): return m.estado))])
		conferir(v.rotinas.moradores.size() == antes, "Ninguém some")
		v.ciclo.hora = 905.0
		conferir(ate(c, 300.0, func(): return v.rotinas.moradores.all(func(m): return m.estado == "em_casa" or m.dormindo)), "%s: ninguém preso de noite (%s)" % [tipo, v.rotinas.moradores.filter(func(m): return m.estado != "em_casa" and not m.dormindo).map(func(m): return m.estado)])
		await fim(v)
		casos -= 1
	casos += 1

func frutas_no_chao(v) -> int:
	return v.lenha.pilhas.keys().reduce(func(s, n): return s + (v.lenha.pilhas[n].quantidade if n.get_meta("fruta", false) else 0), 0)

# Um pedaço de uma pilha de fruta: continua fruta no chão, no save e guardada no primeiro celeiro.
func juntar_fruta() -> void:
	var v = await limpo()
	v.lenha.criar(em(v, 1), 16, false, "trigo", false, true)
	v.lenha.criar(em(v, 2), 16, false, "trigo", false, true)
	var antes := frutas_no_chao(v)
	abrir(v, em(v))
	segurar(v, 1.5)
	conferir(g(v).carga() == 20 and frutas_no_chao(v) == antes, "Puxa 20 e continua tudo fruta (%d)" % frutas_no_chao(v))
	var w = await abrir_outra(v)
	conferir(frutas_no_chao(w) == antes, "E no save aberto também (%d)" % frutas_no_chao(w))
	w.queue_free()
	largar(v, em(v, 3))
	segurar(v, 5.0)
	conferir(frutas_no_chao(v) == antes and v.voos.is_empty(), "Solta no chão, também")
	var n: Node3D = v.celeiros.locais.keys()[0]
	v.celeiros.saldo(n).quantidade = 20
	var tinha := tudo(v)[2] as int
	abrir(v, em(v))
	segurar(v, 1.5)
	segurar(v, 0.5, n.position)
	largar(v, n.position)
	segurar(v, 6.0)
	conferir(tudo(v)[2] + v.celeiros.saldo(n).quantidade == tinha + 20, "No celeiro, nem a mais nem a menos")
	conferir("colheita" not in v.essencia.cumpridos(), "E fruta não conta como colheita")
	await fim(v)

# Dois casais com filhos: morre um de cada, de dano. Os que ficam, depois do luto, juntam as duas famílias.
func juntar_viuvos() -> void:
	var v = await ilha(4)
	var f = v.familias
	v.construcao.fichas["Casa"].vagas = 4
	var casas: Array = v.construcao.casas_em_ordem()
	for casa in casas.slice(2):
		v.construcao.demolicao.demolir({predio = casa, obra = v.construcao.demolicao.obra_de(casa)})
	var p: Array = v.rotinas.moradores.duplicate()
	for i in 4:
		f.definir(p[i], i % 2 == 1, 1500.0)
		p[i].crianca = false
		p[i].par = null
		p[i].filho = false
		p[i].casa = v.construcao.ponto_de_uso(casas[i / 2], "entrada")
		p[i].esperar()
	f.formar(p[0], p[1])
	f.formar(p[2], p[3])
	var filhos := []
	for k in 2:
		var m = v.rotinas.registrar(v.criar_aldeao(v.centro_da_praca() + Vector3(5, 0, 5)), null)
		f.definir(m, true, 0.0)
		m.crianca = true
		m.casa = v.construcao.ponto_de_uso(casas[k], "entrada")
		m.pais = [p[k * 2].id, p[k * 2 + 1].id] as Array[int]
		m.nasceu = v.ciclo.simulado
		filhos.append(m)
	# Um dormindo em casa e um na rua.
	v.vida.ferir(p[1], 999.0, "fogo")
	v.vida.ferir(p[2], 999.0, "arremesso")
	conferir(p[0].par == null and p[3].par == null and p[0].luto_ate > 0.0 and v.rotinas.moradores.size() == 4, "Dois viúvos, cada um com a criança dele")
	for m in [p[0], p[3]]:
		m.luto_ate = 0.0
	v.oficios.dar(p[3], "reprodutor")
	f.formar(p[0], p[3])
	v.ciclo.hora = 120.0
	var bom := true
	var foi := false
	for i in 900:
		v.rotinas.atualizar(0.1)
		f.conferir()
		var lares: Dictionary = f.censo()
		bom = bom and lares.values().all(func(l): return l.criancas.is_empty() or not l.adultos.is_empty())
		if f.juntos(p[0]):
			foi = true
			break
	conferir(foi and filhos.all(func(m): return m.casa == p[0].casa) and bom, "Juntam as famílias e nenhuma criança fica sozinha")
	await fim(v)

func conta(v) -> Dictionary:
	var gente := {}
	for m in v.rotinas.moradores:
		gente[m.id] = snappedf(m.vital.parte, 0.0001)
	return {tudo = tudo(v), gente = gente, guardado = [Pronta.estoque(v).madeira, Pronta.estoque(v).pedra, v.celeiros.total()], nevoas = v.milagres.cura.nevoas.size()}

func carregam(v, tipo: String) -> int:
	return v.rotinas.moradores.reduce(func(s, m): return s + (m.trigo if tipo == "trigo" else m.carga if m.tipo == tipo else 0), 0)

# Mineiros cortando e mancando, um em chamas, a névoa aberta em cima e a esfera cheia: fecha e abre com a mesma gente, vida e material.
func juntar_save() -> void:
	for com_gente in [false, true]:
		var c := await cena("Pedreira")
		var v = c.v
		ate(c, 300.0, func(): return c.turma.all(la_dentro))
		for m in c.turma:
			v.vida.ferir(m, 70.0, "pedra")
		var fogo = v.rotinas.moradores[8]
		por_em(v, fogo, AQUI + Vector2(20, 0))
		bola(v, fogo, 1.0)
		esvaziar(v)
		v.lenha.criar(em(v, 1), 16, false, "pedra")
		v.lenha.criar(em(v, -1), 9, false, "trigo", false, true)
		if com_gente:
			abrir(v, v.solo_em(c.n.position))
		else:
			abrir(v, em(v))
		v.milagres.cura.abrir(c.n.position)
		segurar(v, 1.5)
		v.rotinas.atualizar(PASSO)
		conferir(g(v).aberta and g(v).com_gente() == com_gente and not g(v).itens.is_empty() and v.milagres.cura.nevoas.size() == 1 and v.vida.feridos.size() >= 5, "Dano, névoa, fogo e esfera com %s ao mesmo tempo" % ("gente" if com_gente else "recurso"))
		var antes := conta(v)
		var w = await abrir_outra(v)
		var depois := conta(w)
		for chave in antes:
			conferir(antes[chave] == depois[chave], "Save: %s iguais%s" % [chave, "" if antes[chave] == depois[chave] else " %s e %s" % [antes[chave], depois[chave]]])
		conferir(w.voos.is_empty() and not g(w).aberta, "Sem nada no ar")
		# Segue jogando: ninguém some, ninguém preso, e de noite todos dormem.
		w.construcao.fichas["Casa"].vagas = 30
		andar(w, 60.0)
		conferir(w.rotinas.moradores.size() == v.rotinas.moradores.size(), "Um minuto depois, a mesma gente")
		w.ciclo.hora = 905.0
		var dorme := false
		for i in 3000:
			w._physics_process(DT)
			if w.rotinas.moradores.all(func(m): return m.estado == "em_casa" or m.dormindo):
				dorme = true
				break
		conferir(dorme, "E todos dormem de noite (%s)" % [w.rotinas.moradores.filter(func(m): return m.estado != "em_casa" and not m.dormindo).map(func(m): return m.estado)])
		w.queue_free()
		await fim(v)
		casos -= 1
	casos += 1

func executar() -> void:
	var pedido := OS.get_cmdline_user_args()
	for caso in DAQUI:
		if pedido.is_empty() or caso in pedido:
			print("--- ", caso)
			await call(caso)
	conferir(casos == DAQUI.size() or not pedido.is_empty(), "Todos os casos foram até o fim (%d)" % casos)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
