extends "res://tests/casais_test.gd"

# Vida de aldeões e Tutu (Jean, 2 jan 2027): cada dano, as duas bolas de fogo, morte com carga e com serviço reservado, cura em
# cada situação, mancar sem largar o serviço, Tutu zerado com e sem Recanto, barra, save no meio de cada estado e 300 moradores.
# godot --headless --path godot --script res://tests/vida_test.gd [-- testar_caso]
const Vida = preload("res://vida.gd")
const Barras = preload("res://ui/barras_de_vida.gd")
const PASSO := 1.0 / 20
const MEUS := ["testar_maximos", "testar_bola_de_fogo", "testar_segunda_bola", "testar_quase_cheio", "testar_queimadura", "testar_pedra", "testar_pedra_voando",
	"testar_arremesso", "testar_do_tutu", "testar_morte_com_carga", "testar_morte_com_reserva", "testar_morte_na_familia", "testar_cura",
	"testar_entre_servicos", "testar_mancar", "testar_tutu_dano", "testar_tutu_com_recanto", "testar_tutu_sem_recanto", "testar_tutu_sem_caminho",
	"testar_tutu_interrompido", "testar_barra", "testar_save_ferido", "testar_save_queimando", "testar_save_do_tutu", "testar_save_estragado", "testar_trezentos"]

func perto(a: float, b: float, folga := 0.01) -> bool:
	return absf(a - b) <= folga

func adulto(v) -> Object:
	return v.rotinas.moradores.filter(func(m): return not m.crianca and not m.idoso and m.gravida_ate < 0.0)[0]

# Uma criança, um idoso e um adulto, longe um do outro, parados e livres, com a vila só deles.
func tres_idades(v) -> Dictionary:
	var g := gente(v, 2, 1)
	v.familias.definir(g[1], false, 120.0)
	v.velhice.sortear(g[0])
	g[0].nasceu = v.ciclo.simulado - (g[0].morte_com - 900.0)
	v.velhice.envelhecer(g[0])
	for i in 3:
		por_em(v, g[i], Vector2(40 + 14 * i, 75))
	return {idoso = g[0], crianca = g[1], adulto = g[2]}

func por_em(v, m, q: Vector2) -> void:
	m.esperar()
	m.corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
	m.corpo.show()
	m.estado = "livre"

func deixar_com(v, quem, parte: float) -> void:
	v.vida.encher(quem)
	quem.vital.parte = parte
	if parte < 1.0:
		v.vida.feridos[quem] = true

# Queima até o fim sem achar água: a correria dura de 4 a 6 s e a dor, no máximo 4.
func queimar_tudo(v, m) -> void:
	m.para_agua = false
	m.caminho.clear()
	m.sem_progresso = 99.0
	for i in 160:
		v.rotinas.atualizar(PASSO)
		m.para_agua = false
		if m.estado != "em_chamas":
			return

func bola(v, m, distancia := 0.0, do_tutu := false) -> void:
	v.milagres.explodir(m.corpo.position + Vector3(distancia, 0, 0), do_tutu)

func vivo(v, m) -> bool:
	return m in v.rotinas.moradores

func testar_maximos() -> void:
	var v = await ilha()
	var t := tres_idades(v)
	conferir(v.vida.pontos(t.crianca) == 60.0 and v.vida.pontos(t.idoso) == 80.0 and v.vida.pontos(t.adulto) == 100.0 and v.vida.pontos(v.tutu) == 800.0, "Criança 60, idoso 80, adulto 100, Tutu 800")
	conferir(v.vida.feridos.is_empty(), "Com todos inteiros, a lista dos feridos é vazia")
	v.vida.ferir(t.crianca, 15.0, "arremesso")
	v.vida.ferir(t.adulto, 50.0, "arremesso")
	t.crianca.nasceu = v.ciclo.simulado - v.familias.INFANCIA - 5.0
	v.familias.conferir()
	conferir(not t.crianca.crianca and perto(v.vida.pontos(t.crianca), 75.0), "Cresceu com 75%% e continua com 75%% (%.0f de 100)" % v.vida.pontos(t.crianca))
	v.velhice.envelhecer(t.adulto)
	conferir(perto(v.vida.pontos(t.adulto), 40.0), "Envelheceu com metade e continua com metade (%.0f de 80)" % v.vida.pontos(t.adulto))
	await fim(v)

func testar_bola_de_fogo() -> void:
	var v = await ilha()
	conferir(perto(Vida.dano_do_fogo(0.0), 60.0) and perto(Vida.dano_do_fogo(1.5), 37.5) and perto(Vida.dano_do_fogo(3.0), 15.0), "60 no centro, 37,5 no meio, 15 na borda")
	var t := tres_idades(v)
	for distancia in [0.0, 1.5, 2.9]:
		deixar_com(v, t.adulto, 1.0)
		por_em(v, t.adulto, Vector2(68, 75))
		bola(v, t.adulto, distancia)
		conferir(perto(v.vida.pontos(t.adulto), 100.0 - Vida.dano_do_fogo(distancia), 0.1) and t.adulto.estado == "em_chamas", "A %.1f m tira %.0f e pega fogo" % [distancia, 100.0 - v.vida.pontos(t.adulto)])
		v.rotinas.apagar_fogo(t.adulto)
	deixar_com(v, t.adulto, 1.0)
	por_em(v, t.adulto, Vector2(68, 75))
	bola(v, t.adulto, 3.2)
	conferir(v.vida.inteiro(t.adulto) and t.adulto.estado == "olhar", "A 3,2 m só olha")
	# Caído, a bola machuca mas ele segue no chão, sem correr.
	v.rotinas.derrubar(t.adulto, Vector3(12, -12, 0))
	bola(v, t.adulto)
	conferir(perto(v.vida.pontos(t.adulto), 40.0) and t.adulto.estado == "caido", "Caído: machuca e continua caído")
	# Na mão e no ar, nada, como antes.
	deixar_com(v, t.adulto, 1.0)
	por_em(v, t.adulto, Vector2(68, 75))
	v.voos[t.adulto.corpo] = Vector3.ZERO
	bola(v, t.adulto)
	v.voos.erase(t.adulto.corpo)
	conferir(v.vida.inteiro(t.adulto), "No ar, nada")
	await fim(v)

func testar_segunda_bola() -> void:
	var v = await ilha()
	var t := tres_idades(v)
	var fica := {crianca = 10.0, idoso = 10.0, adulto = 20.0}
	for quem in fica:
		var m = t[quem]
		bola(v, m)
		queimar_tudo(v, m)
		conferir(vivo(v, m) and perto(v.vida.pontos(m), fica[quem], 0.1), "%s com a vida cheia: uma bola no centro e a queimadura deixam %.0f" % [quem, v.vida.pontos(m)])
		por_em(v, m, v.rotinas.plano(m.corpo.position))
		bola(v, m)
		conferir(not vivo(v, m), "%s: a segunda mata" % quem)
	conferir(v.rotinas.moradores.is_empty() and v.vida.feridos.is_empty(), "Ninguém sobrou, nem na lista dos feridos")
	await fim(v)

# A dúvida da regra 2: a proteção é só de quem está com a vida cheia. Aqui fica o que acontece logo abaixo disso.
func testar_quase_cheio() -> void:
	var v = await ilha()
	for parte in [0.99, 0.9]:
		for quem in ["crianca", "idoso", "adulto"]:
			for distancia in [0.0, 1.5, 2.9]:
				var w = v
				while w.rotinas.moradores.size() < 3:
					w.rotinas.nascer(w.rotinas.casa_com_vaga())
				var m = tres_idades(w)[quem]
				deixar_com(w, m, parte)
				bola(w, m, distancia)
				if vivo(w, m):
					queimar_tudo(w, m)
				var conta: float = Vida.MAXIMO[quem] * parte - Vida.dano_do_fogo(distancia) - Vida.QUEIMADURA * Vida.QUEIMA_POR
				conferir(vivo(w, m) == (conta > 0.001), "A %d%%, %s a %.1f m: %s" % [roundi(parte * 100), quem, distancia, "fica com %.1f" % w.vida.pontos(m) if vivo(w, m) else "morre"])
	await fim(v)

func testar_queimadura() -> void:
	var v = await ilha()
	var m = tres_idades(v).adulto
	bola(v, m, 2.9)
	var antes: float = v.vida.pontos(m)
	queimar_tudo(v, m)
	conferir(perto(antes - v.vida.pontos(m), 20.0, 0.1), "Queimadura inteira: %.1f em 4 s" % (antes - v.vida.pontos(m)))
	# Fogo novo começa de novo, não soma.
	deixar_com(v, m, 1.0)
	por_em(v, m, Vector2(68, 75))
	v.milagres.explodir(m.corpo.position + Vector3(2.9, 0, 0))
	m.para_agua = false
	m.caminho.clear()
	m.sem_progresso = 99.0
	for i in 40:
		v.rotinas.atualizar(PASSO)
	var no_meio: float = v.vida.pontos(m)
	conferir(perto(m.vital.queima, 2.0, 0.06), "Depois de 2 s faltam %.1f" % m.vital.queima)
	v.milagres.explodir(m.corpo.position + Vector3(2.9, 0, 0))
	var bateu: float = no_meio - v.vida.pontos(m)
	conferir(perto(m.vital.queima, 4.0), "Outra bola: a queimadura volta a 4 s, e não a 6")
	antes = v.vida.pontos(m)
	queimar_tudo(v, m)
	conferir(perto(antes - v.vida.pontos(m), 20.0, 0.1) and bateu > 15.0 and bateu < 18.0, "E tira 20, mais os %.1f da bola" % bateu)
	# Água ou chuva apagam, e a dor para junto.
	for como in ["chuva", "agua", "mao"]:
		deixar_com(v, m, 1.0)
		por_em(v, m, Vector2(68, 75))
		bola(v, m, 2.9)
		v.rotinas.atualizar(PASSO)
		match como:
			"chuva":
				v.milagres.chover(m.corpo.position)
				v.milagres.chuvas.back().tempo = 5.0
				v.milagres.atualizar(PASSO)
			"agua":
				m.para_agua = true
				m.caminho.clear()
				v.rotinas.atualizar(PASSO)
			"mao":
				v.segurado = m.corpo
				v.rotinas.atualizar(PASSO)
		antes = v.vida.pontos(m)
		for i in 60:
			v.rotinas.atualizar(PASSO)
		conferir(m.estado != "em_chamas" and perto(v.vida.pontos(m), antes, 0.02) and m.vital.queima == 0.0, "Apagado (%s): para de doer" % como)
		v.segurado = null
	await fim(v)

func testar_pedra() -> void:
	var v = await ilha()
	var m = tres_idades(v).adulto
	v.impacto_de_pedra(m, Vector3(0, 0, 0.5), 1.0)
	conferir(v.vida.inteiro(m), "Raspão: nada")
	v.impacto_de_pedra(m, Vector3(0, 0, 3), 1.0)
	conferir(perto(v.vida.pontos(m), 88.0) and m.cambaleio > 0.0, "Fraca: 12 e cambaleia")
	var tira := []
	for forca in [4.0, 15.0, 30.0, 80.0]:
		deixar_com(v, m, 1.0)
		por_em(v, m, Vector2(68, 75))
		conferir(v.impacto_de_pedra(m, Vector3(0, 0, forca), 1.0) == "queda" and m.estado == "caido", "Força %.0f derruba" % forca)
		tira.append(100.0 - v.vida.pontos(m))
	conferir(perto(tira[0], 12.0) and tira[1] > 18.0 and tira[1] < 22.0 and perto(tira[2], 30.0) and perto(tira[3], 30.0), "Forte: de 12 a 30 pela força, cobrada uma vez só %s" % [tira])
	deixar_com(v, m, 0.1)
	por_em(v, m, Vector2(68, 75))
	v.impacto_de_pedra(m, Vector3(0, 0, 3), 1.0)
	conferir(not vivo(v, m), "Com 10 de vida, até a fraca mata")
	await fim(v)

# Com a pedra de verdade voando, no aldeão e no Tutu.
func testar_pedra_voando() -> void:
	var v = await ilha()
	var m = tres_idades(v).adulto
	var pedra: Node3D = v.rotinas.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb") and v.mao.peso_da_pedra(n, v.caixas[n]) > 0.3)[0]
	await jogar(v, pedra, m.corpo.position, 25.0)
	conferir(m.estado == "caido" and v.vida.pontos(m) <= 88.0 and v.vida.pontos(m) >= 70.0, "No aldeão: cai e perde %.1f" % (100.0 - v.vida.pontos(m)))
	m.esperar()
	por_em(v, m, Vector2(-30, 60))
	var t = v.tutu
	t.por_em(Vector2(68, 75), 0.0)
	var barra: int = v.deus.alinhamento
	var medo: float = v.animo.medo
	await jogar(v, pedra, t.corpo.position, 25.0)
	conferir(v.vida.pontos(t) <= 788.0 and v.vida.pontos(t) >= 770.0, "No Tutu: perde %.1f, uma vez só" % (800.0 - v.vida.pontos(t)))
	conferir(v.deus.alinhamento == barra and v.animo.medo <= medo + 15.0, "Sem mexer no alinhamento")
	deixar_com(v, t, 1.0)
	pedra.set_meta("do_tutu", true)
	await jogar(v, pedra, t.corpo.position, 25.0)
	conferir(v.vida.inteiro(t), "A pedra que ele mesmo largou não machuca ele")
	await fim(v)

func jogar(v, pedra: Node3D, alvo: Vector3, velocidade: float) -> void:
	v.tempo += 1.0
	v.arvores.esquecer(pedra)
	pedra.position = v.solo_em(alvo + Vector3(-5, 0, 0)) + Vector3.UP * 0.9
	v.voos[pedra] = Vector3(velocidade, 2.5, 0)
	for i in 90:
		if pedra not in v.voos:
			return
		await physics_frame
		v.tempo += 1.0 / 60
		v.atualizar_voos(1.0 / 60)
		v.arvores.atualizar(1.0 / 60)
	v.voos.erase(pedra)
	v.arvores.esquecer(pedra)

func testar_arremesso() -> void:
	var v = await ilha()
	var m = tres_idades(v).adulto
	var onde: Vector3 = m.corpo.position
	var tira := []
	for impacto in [Vector3(3, -5, 0), Vector3(5, -9, 0), Vector3(30, -15, 0), Vector3(70, -20, 0), Vector3(82, -25, 0)]:
		deixar_com(v, m, 1.0)
		por_em(v, m, Vector2(68, 75))
		v.pousar(m.corpo, onde, impacto, false, true)
		tira.append(snappedf(100.0 - v.vida.pontos(m), 0.1))
	conferir(tira[0] == 0.0 and m.estado == "caido", "Solto baixo não derruba e não machuca")
	conferir(tira[1] == 5.0 and tira[2] > 15.0 and tira[2] < 20.0 and tira[3] == 40.0 and tira[4] == 40.0, "De 5 a 40 pelo impacto %s" % [tira])
	deixar_com(v, m, 0.3)
	por_em(v, m, Vector2(68, 75))
	v.pousar(m.corpo, onde, Vector3(70, -20, 0), false, true)
	conferir(not vivo(v, m) and is_instance_valid(m.corpo) and m.player.current_animation == "Man_Death", "Arremesso forte mata quem está fraco")
	await fim(v)

func testar_do_tutu() -> void:
	var v = await ilha()
	var t := tres_idades(v)
	var m = t.adulto
	var onde: Vector3 = m.corpo.position
	deixar_com(v, m, 0.05)
	bola(v, m, 0.0, true)
	queimar_tudo(v, m)
	conferir(vivo(v, m) and perto(v.vida.pontos(m), 1.0, 0.01), "Fogo do Tutu, com queimadura: sobra 1")
	por_em(v, m, Vector2(68, 75))
	v.impacto_de_pedra(m, Vector3(0, 0, 50), 1.0, true)
	conferir(vivo(v, m) and m.estado == "caido", "Pedra do Tutu: cai e não morre")
	por_em(v, m, Vector2(68, 75))
	deixar_com(v, m, 0.3)
	m.corpo.set_meta("do_tutu", true)
	v.pousar(m.corpo, onde, Vector3(60, -20, 0), false, true)
	conferir(vivo(v, m) and perto(v.vida.pontos(m), 1.0), "Arremesso do Tutu: sobra 1")
	# A criança e a grávida o fogo dele nem toca, como antes.
	bola(v, t.crianca, 0.0, true)
	conferir(v.vida.inteiro(t.crianca) and t.crianca.estado != "em_chamas", "O fogo dele não pega em criança")
	# Depois do fogo dele, a bola do jogador mata.
	por_em(v, m, Vector2(68, 75))
	bola(v, m)
	conferir(not vivo(v, m), "A bola do jogador mata quem ele deixou com 1")
	conferir(v.vida.ferir(t.idoso, 999.0, "arremesso", true) > 78.0 and vivo(v, t.idoso), "Dano enorme dele: também sobra 1")
	await fim(v)

# --- Morte ------------------------------------------------------------------------------------------

func reservas_de_gente_morta(v) -> int:
	var vivos := {}
	for m in v.rotinas.moradores:
		vivos[m.get_instance_id()] = true
	vivos[v.tutu.get_instance_id()] = true
	vivos[v.tutu.ajuda.get_instance_id()] = true
	var saldos: Array = v.lenha.pilhas.values()
	for local in v.armazens.locais:
		saldos.append_array([v.armazens.saldo(local, "madeira"), v.armazens.saldo(local, "pedra")])
	var n := 0
	for s in saldos:
		for id in s.reservas.keys() + s.entradas.keys():
			n += int(not vivos.has(id))
	return n

func no_chao(v, tipo: String) -> int:
	return v.lenha.pilhas.values().reduce(func(soma, s): return soma + (s.quantidade if s.tipo == tipo else 0), 0)

func testar_morte_com_carga() -> void:
	var v = await ilha()
	var m = tres_idades(v).adulto
	for tipo in ["madeira", "pedra"]:
		m = adulto(v)
		por_em(v, m, Vector2(68, 75))
		m.tipo = tipo
		m.carga = 3
		v.rotinas.mostrar_pacote(m)
		var antes := no_chao(v, tipo)
		var corpo: Node3D = m.corpo
		v.vida.ferir(m, 999.0, "pedra")
		conferir(not vivo(v, m) and no_chao(v, tipo) == antes + 3, "Com 3 de %s nas costas: morre na hora e a carga fica no chão" % tipo)
		conferir(is_instance_valid(corpo) and corpo not in v.caixas and v.vida.feridos.is_empty(), "O corpo cai e sai da conta")
		while v.rotinas.moradores.filter(func(x): return not x.crianca and not x.idoso).is_empty():
			v.rotinas.nascer(v.rotinas.casa_com_vaga())
	m = adulto(v)
	por_em(v, m, Vector2(68, 75))
	m.trigo = 4
	var trigo: int = no_chao(v, "trigo") + v.celeiros.total()
	v.vida.ferir(m, 999.0, "fogo")
	conferir(no_chao(v, "trigo") + v.celeiros.total() >= trigo + 4, "O trigo não se perde")
	await fim(v)

func testar_morte_com_reserva() -> void:
	var v = await ilha()
	var g := gente(v, 8, 8)
	var oficios := [Oficios.LENHADOR, Oficios.LENHADOR, Oficios.CONSTRUTOR, Oficios.CONSTRUTOR, Oficios.AGRICULTOR, Oficios.PEDREIRO]
	for i in oficios.size():
		v.oficios.dar(g[i], oficios[i])
	# Pilhas e obras, pra haver reserva de todo jeito.
	v.ciclo.hora = 200.0
	Pronta.guardar(v, 40, 40)
	for k in 4:
		v.lenha.criar(v.solo_em(Vector3(36 + 3 * k, 0, 70)), 6, false, "madeira" if k % 2 == 0 else "pedra")
	var c = v.construcao
	c.selecionar("Casa")
	for raio in range(18, 70, 3):
		for i in 24:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p != null and c.obras.size() < 2:
				c.atualizar(p)
				if c.valido:
					c.confirmar()
					c.selecionar("Casa")
	c.cancelar()
	var mortes := 0
	var com_reserva := 0
	for vez in 10:
		andar(v, 7.0)
		for m in v.rotinas.moradores.duplicate():
			if m.saldo != null or m.entrega != null or not m.frete.is_empty() or m.fonte != null or not m.obra.is_empty():
				com_reserva += 1
				v.vida.ferir(m, 999.0, "fogo")
				mortes += 1
				break
		conferir(reservas_de_gente_morta(v) == 0 and not v.construcao.obras.any(func(o): return v.rotinas.moradores.filter(func(x): return is_same(x.obra, o)).any(func(x): return x.vital.morto)), "Morte %d no meio do serviço: nenhuma reserva fica presa" % (vez + 1))
	conferir(com_reserva >= 6 and v.rotinas.moradores.size() == 16 - mortes, "Morreram %d com serviço reservado" % com_reserva)
	andar(v, 20.0)
	conferir(reservas_de_gente_morta(v) == 0, "A vila segue sem eles")
	await fim(v)

func testar_morte_na_familia() -> void:
	var v = await ilha()
	var g := gente(v, 3, 3)
	var casa: Node3D = v.construcao.casas_em_ordem()[0]
	for m in [g[0], g[3]]:
		morar(v, m, casa)
	v.familias.formar(g[0], g[3])
	var antes: int = v.rotinas.ocupacao(casa)
	v.vida.ferir(g[0], 999.0, "arremesso")
	conferir(g[3].par == null and g[3].luto_ate > 0.0 and v.rotinas.ocupacao(casa) == antes - 1, "O par fica viúvo e a cama fica livre")
	# No meio do laço dos moradores: três morrem da queimadura no mesmo passo.
	for m in [g[1], g[2], g[4]]:
		por_em(v, m, Vector2(68, 75) + Vector2(3.0 * g.find(m), 0))
		deixar_com(v, m, 0.17)
		bola(v, m, 2.95)
		conferir(not vivo(v, m) or v.vida.pontos(m) < 3.0, "Quase morto pela bola da borda")
	for i in 20:
		v.rotinas.atualizar(PASSO)
	conferir(v.rotinas.moradores == [g[3], g[5]], "Os três morrem queimados e os outros dois seguem")
	await fim(v)

# --- Cura -------------------------------------------------------------------------------------------

func testar_cura() -> void:
	var v = await ilha()
	var m = tres_idades(v).adulto
	var casos_de_cura := {
		"trabalhando": ["trabalhar", false, 0.0], "construindo": ["construir", false, 0.0], "esperando a próxima etapa": ["espera", false, 0.0],
		"olhando": ["olhar", false, 0.0], "à toa": ["livre", false, 0.10], "parado no passeio": ["passeio_pausa", false, 0.10], "acordado em casa": ["em_casa", false, 0.10],
		"dormindo na praça": ["praca", true, 0.25], "dormindo em casa": ["em_casa", true, 0.50]}
	for nome in casos_de_cura:
		var caso: Array = casos_de_cura[nome]
		deixar_com(v, m, 1.0)
		m.caminho.clear()
		v.vida.ferir(m, 60.0, "arremesso")
		m.estado = caso[0]
		m.dormindo = caso[1]
		for i in 19:
			v.vida.atualizar(0.5)
		conferir(perto(m.vital.parte, 0.4, 0.0001), "%s: nada nos primeiros 10 s" % nome)
		v.vida.atualizar(0.5)
		var antes: float = m.vital.parte
		for i in 40:
			v.vida.atualizar(0.5)
		conferir(perto((m.vital.parte - antes) * 100.0, caso[2] * 20.0, 0.01), "%s: %.2f%% por segundo" % [nome, (m.vital.parte - antes) * 5.0])
		m.dormindo = false
	m.estado = "passear"
	m.caminho = PackedVector2Array([Vector2(90, 75)])
	deixar_com(v, m, 0.5)
	for i in 60:
		v.vida.atualizar(0.5)
	conferir(perto(m.vital.parte, 0.5, 0.0001), "Andando: nada")
	# O milagre da cura não espera os 10 s e diz se curou alguém.
	v.vida.ferir(m, 10.0, "pedra")
	conferir(v.vida.curar(m, 0.05) and perto(m.vital.parte, 0.45), "Curar direto vale na hora")
	deixar_com(v, m, 0.98)
	conferir(v.vida.curar(m, 0.05) and v.vida.inteiro(m) and not v.vida.curar(m, 0.05), "Não passa da vida cheia, e inteiro não conta como cura")
	v.vida.atualizar(0.1)
	conferir(v.vida.feridos.is_empty(), "Curado, sai da lista")
	# De noite, na vila andando: quem dorme em casa amanhece inteiro.
	var w = await ilha()
	for x in w.rotinas.moradores:
		w.vida.ferir(x, 35.0, "arremesso")
	w.ciclo.hora = w.ciclo.FIM_ENTARDECER - 20.0
	andar(w, 320.0)
	var curados: int = w.rotinas.moradores.filter(func(x): return x.vital.parte > 0.95).size()
	conferir(w.rotinas.moradores.size() == 16 and curados >= 12, "Uma noite em casa cura 35%% (%d de 16)" % curados)
	w.queue_free()
	await fim(v)

# O lenhador emenda um serviço no outro o dia todo: as pausas entre as etapas não curam.
func testar_entre_servicos() -> void:
	var v = await ilha()
	var g := gente(v, 4, 4)
	v.ciclo.hora = 100.0
	for m in g.slice(0, 3):
		v.oficios.dar(m, Oficios.LENHADOR)
		v.vida.ferir(m, 50.0, "arremesso")
		m.vital.calma = 60.0
	var curou_errado := 0
	var etapas := {}
	for i in 1200:
		var antes: Array = g.slice(0, 3).map(func(m): return m.vital.parte)
		v._physics_process(DT)
		for k in 3:
			var m = g[k]
			etapas[m.estado] = true
			if m.vital.parte > antes[k] and m.estado not in Vida.PARADO and not (m.estado == "livre" and m.vital.livre >= Vida.LIVRE_DESDE):
				curou_errado += 1
	conferir(curou_errado == 0 and etapas.has("trabalhar") and etapas.has("entregar") and etapas.has("espera"), "Dois minutos de serviço sem curar nas pausas (%s)" % ", ".join(etapas.keys()))
	await fim(v)

func testar_mancar() -> void:
	var v = await ilha()
	var m = tres_idades(v).adulto
	var maxima := {}
	for parte in [1.0, 0.4, 0.39]:
		por_em(v, m, Vector2(40, 75))
		deixar_com(v, m, parte)
		m.estado = "passear"
		v.rotinas.iniciar_rota(m, PackedVector2Array([Vector2(60, 75)]), v.solo_em(Vector3(60, 0, 75)), "passear")
		var maior := 0.0
		for i in 60:
			v.rotinas.atualizar_morador(m, PASSO, 100.0)
			maior = maxf(maior, m.velocidade)
		maxima[parte] = maior
	conferir(perto(maxima[0.4], maxima[1.0], 0.001) and perto(maxima[0.39] / maxima[1.0], 0.75, 0.01), "Com 40%% anda normal, abaixo disso a 75%% (%.2f e %.2f m/s)" % [maxima[1.0], maxima[0.39]])
	v.camera.position = m.corpo.position + Vector3(0, 4, 6)
	for i in 20:
		v.rotinas.atualizar_morador(m, PASSO, 50.0)
	conferir(m.postura.manca == 1.0 and m.postura.active, "De perto, o corpo manca")
	deixar_com(v, m, 0.8)
	for i in 20:
		v.rotinas.atualizar_morador(m, PASSO, 50.0)
	conferir(m.postura.manca == 0.0, "Curado, para de mancar")
	# No meio do corte: fere, continua com a mesma árvore e termina a viagem.
	var w = await ilha()
	w.ciclo.hora = 100.0
	gente(w, 4, 4)
	var l = w.rotinas.moradores[0]
	w.oficios.dar(l, Oficios.LENHADOR)
	for i in 1200:
		if l.estado == "trabalhar":
			break
		w._physics_process(DT)
	var fonte = l.fonte
	w.vida.ferir(l, 70.0, "fogo")
	conferir(l.estado == "trabalhar" and l.fonte == fonte and l.meta_corte > 0, "Ferido no meio do corte, não larga a árvore")
	var viagens: int = l.viagens
	for i in 1500:
		if l.viagens > viagens:
			break
		w._physics_process(DT)
	conferir(l.viagens > viagens and l.vital.manco and l.oficio == Oficios.LENHADOR, "Entrega mancando e continua lenhador")
	w.queue_free()
	await fim(v)

# --- Tutu -------------------------------------------------------------------------------------------

func so_tutu(v, segundos: float, pronto := Callable()) -> float:
	for i in roundi(segundos / PASSO):
		if pronto.is_valid() and pronto.call():
			return i * PASSO
		v.tutu.atualizar(PASSO, null)
		v.vida.atualizar(PASSO)
	return segundos

func com_recanto(v) -> void:
	var c = v.construcao
	Pronta.guardar(v, 60, 60)
	c.selecionar("Recanto do Tutu")
	for raio in range(18, 70, 3):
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
				return

func testar_tutu_dano() -> void:
	var v = await ilha()
	var t = v.tutu
	t.por_em(Vector2(68, 75), 0.0)
	v.milagres.explodir(t.corpo.position)
	conferir(perto(v.vida.pontos(t), 740.0) and v.vida.chamas_do_tutu != null, "Bola de fogo no Tutu: 60 e pega fogo")
	so_tutu(v, 5.0)
	conferir(perto(v.vida.pontos(t), 720.0, 0.1) and v.vida.chamas_do_tutu == null, "A queimadura tira mais 20 e apaga")
	v.milagres.explodir(t.corpo.position)
	so_tutu(v, 1.0)
	v.milagres.chover(t.corpo.position)
	v.milagres.chuvas.back().tempo = 5.0
	var util: bool = v.milagres.chuvas.back().util
	v.milagres.atualizar(PASSO)
	conferir(v.vida.chamas_do_tutu == null and t.vital.queima == 0.0 and v.milagres.chuvas.back().util == util, "A chuva apaga ele")
	v.milagres.explodir(t.corpo.position, true)
	conferir(perto(v.vida.pontos(t), 655.0, 0.6), "O fogo dele mesmo não machuca ele")
	# À toa ele cura devagar, dormindo no chão mais.
	deixar_com(v, t, 0.5)
	t.acordar(0.0)
	t.parar()
	conferir(perto(v.vida.ritmo(t), 0.001, 0.00001), "À toa: 0,10% por segundo")
	t.vida.comecar("soneca")
	conferir(perto(v.vida.ritmo(t), 0.0025, 0.00001), "Soneca na grama: 0,25%")
	conferir(v.vida.ferir(t, 5000.0, "fogo") > 399.0 and v.vida.recuperando, "Zera e não morre")
	await fim(v)

func testar_tutu_com_recanto() -> void:
	var v = await ilha()
	com_recanto(v)
	var t = v.tutu
	conferir(v.recanto.predio != null, "Recanto de pé")
	# No meio de um ato, com um tronco nas patas.
	t.carga = v.rotinas.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb"))[0]
	v.vida.ferir(t, 900.0, "pedra")
	conferir(t.carga == null and v.vida.recuperando and not t.a_toa(), "Zerado, larga o que levava")
	t.chamar_tutu()
	conferir(t.seguir <= 0.0, "Não vem quando chamam")
	var levou := so_tutu(v, 90.0, func(): return v.vida.deitado)
	conferir(v.recanto.dormindo() and v.vida.deitado, "Vai deitar no Recanto (%.0f s)" % levou)
	conferir(t.estado.text.contains(v.tr("TUTU_RECUPERANDO")), "O cartão diz que ele está se recuperando")
	t.espera = 0.0
	so_tutu(v, 60.0)
	conferir(v.vida.recuperando and v.recanto.dormindo() and t.carga == null, "De dia e com a hora do ato vencida, continua deitado")
	var falta: float = (1.0 - t.vital.parte) / 0.005
	levou = so_tutu(v, 300.0, func(): return not v.vida.recuperando)
	conferir(perto(levou, falta, 12.0) and v.vida.inteiro(t), "Cura 0,50%% por segundo: levanta com 100%% em %.0f s" % levou)
	so_tutu(v, 6.0)
	conferir(v.recanto.fazendo != "dormir" and t.animacao.peso < 0.4, "De pé de novo")
	t.espera = 0.0
	t.recente = 0.0
	so_tutu(v, 60.0, func(): return t.em_ato() or is_instance_valid(t.arvore) or t.ajuda.ocupado() or not t.caminho.is_empty())
	conferir(t.em_ato() or is_instance_valid(t.arvore) or t.ajuda.ocupado() or not t.caminho.is_empty(), "E volta a agir")
	await fim(v)

func testar_tutu_sem_recanto() -> void:
	var v = await ilha()
	var t = v.tutu
	t.por_em(Vector2(60, 75), 0.0)
	v.vida.ferir(t, 900.0, "pedra")
	var levou := so_tutu(v, 100.0, func(): return v.vida.deitado)
	var longe: float = v.rotinas.plano(t.corpo.position).distance_to(v.rotinas.plano(v.desejos.no.position))
	conferir(v.vida.deitado and longe < v.vida.AO_PE_DA_ARVORE + 2.5, "Sem Recanto: deita a %.1f m da Árvore dos Desejos (%.0f s)" % [longe, levou])
	so_tutu(v, 2.0)
	conferir(t.animacao.deitado(), "Deitado de verdade")
	levou = so_tutu(v, 260.0, func(): return not v.vida.recuperando)
	conferir(perto(levou, 198.0, 8.0) and v.vida.inteiro(t), "Levanta com 100%% depois de %.0f s" % levou)
	so_tutu(v, 3.0)
	conferir(t.vida.fazendo != "deitar" and not v.vida.recuperando, "E sai andando")
	await fim(v)

func testar_tutu_sem_caminho() -> void:
	var v = await ilha()
	com_recanto(v)
	var t = v.tutu
	t.por_em(Vector2(68, 75), 0.0)
	# Um quadrado fechado em volta dele.
	for x in range(60, 77):
		for z in range(67, 84):
			if maxi(absi(x - 68), absi(z - 75)) >= 4:
				t.mapa.set_point_solid(Vector2i(x, z))
	v.vida.ferir(t, 900.0, "pedra")
	var levou := so_tutu(v, 100.0, func(): return v.vida.deitado)
	conferir(v.vida.deitado and levou < 95.0, "Sem caminho pra lugar nenhum: deita onde está (%.0f s)" % levou)
	levou = so_tutu(v, 260.0, func(): return not v.vida.recuperando)
	conferir(levou < 215.0 and v.vida.inteiro(t), "E se recupera ali mesmo")
	await fim(v)

func testar_tutu_interrompido() -> void:
	var v = await ilha()
	com_recanto(v)
	var t = v.tutu
	v.vida.ferir(t, 900.0, "pedra")
	so_tutu(v, 90.0, func(): return v.vida.deitado)
	t.ensinar(true)
	t.ensinar(false)
	t.humor.mandar()
	so_tutu(v, 0.5)
	conferir(v.recanto.dormindo() and v.vida.deitado, "Carinho, tapa e ordem não tiram ele da cama")
	v.deus.tutu.ajudando = false
	v.milagres.explodir(t.corpo.position)
	so_tutu(v, 1.0)
	conferir(v.recanto.dormindo() and v.vida.recuperando, "Fogo em cima: machuca e ele continua lá")
	var o: Dictionary = v.construcao.historico.filter(func(x): return x.modelo == v.recanto.predio)[0]
	v.construcao.demolicao.demolir({predio = o.modelo, obra = o})
	conferir(v.recanto.predio == null, "Recanto demolido com ele dentro")
	so_tutu(v, 0.5)
	var levou := so_tutu(v, 100.0, func(): return v.vida.deitado)
	conferir(v.vida.deitado and t.vida.fazendo == "deitar", "Vai pra Árvore (%.0f s)" % levou)
	v.rotinas.noite = true
	t.desocupar(false)
	so_tutu(v, 30.0)
	conferir(v.vida.recuperando and v.vida.deitado, "Obra em cima dele: sai e deita de novo")
	so_tutu(v, 260.0, func(): return not v.vida.recuperando)
	conferir(v.vida.inteiro(t) and not v.vida.recuperando, "E termina de se recuperar")
	await fim(v)

# --- Barra ------------------------------------------------------------------------------------------

func testar_barra() -> void:
	var v = await ilha()
	var b = v.barras_de_vida
	var m = tres_idades(v).adulto
	b.atualizar(v)
	conferir(b.quais.is_empty(), "Todo mundo inteiro: nenhuma barra")
	v.vida.ferir(m, 20.0, "arremesso")
	b.atualizar(v)
	conferir(b.quais == [m] and Barras.cor(v.vida, m.vital.parte) == "cheia", "Levou dano: aparece, verde")
	for i in 39:
		v.vida.atualizar(0.1)
	b.atualizar(v)
	var ainda: bool = b.quais == [m]
	v.vida.atualizar(0.2)
	b.atualizar(v)
	conferir(ainda and b.quais.is_empty(), "Some depois de 4 s")
	v.iluminado = m.corpo
	b.atualizar(v)
	var na_mao: bool = b.quais == [m]
	v.iluminado = null
	b.atualizar(v)
	conferir(na_mao and b.quais.is_empty(), "Com a mão em cima, aparece")
	v.vida.ferir(m, 45.0, "arremesso")
	for i in 60:
		v.vida.atualizar(0.1)
	b.atualizar(v)
	conferir(b.quais == [m] and Barras.cor(v.vida, m.vital.parte) == "grave", "Abaixo de 40%, sempre, vermelha")
	conferir(Barras.cor(v.vida, 0.7) == "cheia" and Barras.cor(v.vida, 0.69) == "media" and Barras.cor(v.vida, 0.4) == "media" and Barras.cor(v.vida, 0.399) == "grave", "Verde de 70%, âmbar de 40%")
	conferir(Barras.cheio("aldeao", 1.0) == 34.0 and Barras.cheio("aldeao", 0.5) == 17.0 and Barras.cheio("aldeao", 0.001) == 1.0 and Barras.cheio("tutu", 0.0) == 0.0, "Enche pela largura útil, com pelo menos um pixel")
	for qual in Barras.MEDIDAS:
		for pedaco in ["moldura", "cheia", "media", "grave"]:
			var arte: Texture2D = Barras.arte(qual, pedaco)
			conferir(arte != null and arte.get_size() == Barras.MEDIDAS[qual].tamanho * Barras.NITIDEZ, "Arte %s-%s" % [qual, pedaco])
	v.vida.ferir(v.tutu, 10.0, "pedra")
	b.atualizar(v)
	conferir(v.tutu in b.quais, "O Tutu também")
	# Quem entra em casa some com a barra, e quem morre sai da lista sem erro.
	m.corpo.hide()
	await process_frame
	await process_frame
	v.vida.ferir(m, 999.0, "fogo")
	b.atualizar(v)
	conferir(m not in b.quais, "Morreu: sai")
	await fim(v)

# --- Save -------------------------------------------------------------------------------------------

func abrir_outra(v) -> Node3D:
	var caminho := "user://vida-%d.save" % Time.get_ticks_usec()
	Arquivo.gravar(caminho, Arquivo.capturar(v))
	var d := Arquivo.ler(caminho)
	conferir(not d.is_empty(), "Save aceito")
	var w = await ilha(0)
	conferir(Pronta.restaurar(w, d), "Save abre")
	return w

func testar_save_ferido() -> void:
	var v = await ilha()
	andar(v, 10.0)
	var g: Array = v.rotinas.moradores
	v.vida.ferir(g[0], 30.0, "pedra")
	v.vida.ferir(g[1], 70.0, "arremesso")
	for i in 30:
		v.vida.atualizar(0.1)
	conferir(not Arquivo.capturar(v).cidades[0].pessoas[2].has("saude"), "Quem está inteiro não ocupa o save")
	var w = await abrir_outra(v)
	var iguais := true
	for i in g.size():
		var a: Vida.Vital = g[i].vital
		var b: Vida.Vital = w.rotinas.moradores[i].vital
		iguais = iguais and perto(a.parte, b.parte, 0.0001) and (a.parte >= 1.0 or perto(a.calma, b.calma, 0.001))
	conferir(iguais and w.vida.feridos.size() == 2 and w.rotinas.moradores[1].vital.manco, "Vida e tempo desde o último dano iguais")
	w.queue_free()
	await fim(v)

func testar_save_queimando() -> void:
	var v = await ilha()
	var m = tres_idades(v).adulto
	bola(v, m, 1.0)
	m.para_agua = false
	m.caminho.clear()
	m.sem_progresso = 99.0
	for i in 20:
		v.rotinas.atualizar(PASSO)
	var w = await abrir_outra(v)
	var n = w.rotinas.moradores.filter(func(x): return x.id == m.id)[0]
	conferir(n.estado == "em_chamas" and n.chamas != null and perto(n.vital.queima, m.vital.queima, 0.001) and perto(n.tempo, m.tempo, 0.001) and n.vital.piso == m.vital.piso, "Volta pegando fogo, com o que faltava (%.1f s)" % n.vital.queima)
	queimar_tudo(v, m)
	queimar_tudo(w, n)
	conferir(perto(v.vida.pontos(m), w.vida.pontos(n), 0.1) and n.estado != "em_chamas", "As duas partidas terminam iguais (%.1f e %.1f)" % [v.vida.pontos(m), w.vida.pontos(n)])
	# Caído e mancando também abrem.
	v.pousar(m.corpo, m.corpo.position, Vector3(20, -20, 0), false, true)
	var x = await abrir_outra(v)
	var k = x.rotinas.moradores.filter(func(q): return q.id == m.id)[0]
	conferir(perto(k.vital.parte, m.vital.parte, 0.0001) and k.estado != "caido", "Salvo caído: abre em pé, com a mesma vida")
	w.queue_free()
	x.queue_free()
	await fim(v)

func testar_save_do_tutu() -> void:
	var v = await ilha()
	com_recanto(v)
	var t = v.tutu
	t.por_em(Vector2(60, 75), 0.0)
	v.milagres.explodir(t.corpo.position)
	so_tutu(v, 1.0)
	var w = await abrir_outra(v)
	conferir(perto(w.tutu.vital.parte, t.vital.parte, 0.0001) and w.vida.chamas_do_tutu != null and perto(w.tutu.vital.queima, t.vital.queima, 0.001), "Tutu em chamas")
	w.queue_free()
	v.vida.ferir(t, 900.0, "pedra")
	so_tutu(v, 1.0)
	w = await abrir_outra(v)
	conferir(w.vida.recuperando and not w.vida.deitado, "Zerado, no caminho")
	so_tutu(w, 90.0, func(): return w.vida.deitado)
	conferir(w.recanto.dormindo(), "Chega no Recanto depois de abrir")
	so_tutu(w, 40.0)
	var x = await abrir_outra(w)
	conferir(x.vida.recuperando and perto(x.tutu.vital.parte, w.tutu.vital.parte, 0.0001) and x.recanto.dormindo(), "Salvo deitado, abre deitado")
	so_tutu(x, 260.0, func(): return not x.vida.recuperando)
	conferir(x.vida.inteiro(x.tutu) and not x.vida.recuperando, "E levanta com 100%")
	w.queue_free()
	x.queue_free()
	await fim(v)

func testar_save_estragado() -> void:
	var v = await ilha()
	v.vida.ferir(v.rotinas.moradores[0], 30.0, "pedra")
	v.vida.ferir(v.tutu, 30.0, "pedra")
	var d := Arquivo.capturar(v)
	var caminho := "user://vida-ruim-%d.save" % Time.get_ticks_usec()
	for ruim in [3, {}, {vida = 1.5, calma = 1.0}, {vida = 0.0, calma = 1.0}, {vida = NAN, calma = 1.0}, {vida = 0.5, calma = -1.0}, {vida = 0.5, calma = 1.0, fogo = {}}, {vida = 0.5, calma = 1.0, recuperando = true},
			{vida = 0.5, calma = 1.0, fogo = {queima = 9.0, piso = 0.0, do_tutu = false, falta = 1.0, agua = false, caminho = PackedVector2Array()}}]:
		var copia := d.duplicate(true)
		copia.cidades[0].pessoas[0].saude = ruim
		Arquivo.gravar(caminho, copia)
		conferir(Arquivo.ler(caminho).is_empty(), "Recusa %s" % [ruim])
	for ruim in [3, {vida = -1.0, calma = 1.0}, {vida = 0.5, calma = 1.0, recuperando = 1}, {vida = 0.5, calma = 1.0, fogo = {queima = "a"}}]:
		var copia := d.duplicate(true)
		copia.cidades[0].saude_tutu = ruim
		Arquivo.gravar(caminho, copia)
		conferir(Arquivo.ler(caminho).is_empty(), "Recusa no Tutu %s" % [ruim])
	await fim(v)

# --- Peso -------------------------------------------------------------------------------------------

func testar_trezentos() -> void:
	var v = await ilha()
	var casas: Array = v.construcao.casas_em_ordem()
	while v.rotinas.moradores.size() < 300:
		var i: int = v.rotinas.moradores.size()
		var p = v.solo_em(Vector3(20 + (i % 20) * 2.0, 0, 45 + (i / 20) * 2.0))
		v.rotinas.registrar(v.criar_aldeao(p if p != null else casas[0].position), null)
	for i in 30:
		v.rotinas.atualizar(PASSO)
	var gasto := func(vezes: int) -> float:
		var antes := Time.get_ticks_usec()
		for i in vezes:
			v.vida.atualizar(PASSO)
			v.barras_de_vida.atualizar(v)
		return (Time.get_ticks_usec() - antes) / 1000.0 / vezes
	var inteiros: float = gasto.call(400)
	for m in v.rotinas.moradores:
		deixar_com(v, m, 0.3)
	var feridos: float = gasto.call(100)
	# Muita gente ferida é conferida em turmas: o tempo de cada um continua certo.
	for m in v.rotinas.moradores:
		m.vital.calma = 0.0
		m.vital.pendente = 0.0
	for i in 600:
		v.vida.atualizar(1.0 / 60)
	conferir(v.rotinas.moradores.all(func(m): return perto(m.vital.calma + m.vital.pendente, 10.0, 0.01) and m.vital.calma > 9.8), "Em turmas, 10 s são 10 s pra todos")
	var passo_todo := Time.get_ticks_usec()
	for i in 20:
		v.rotinas.atualizar(PASSO)
	var da_vila := (Time.get_ticks_usec() - passo_todo) / 20000.0
	print("300 moradores: inteiros %.4f ms, todos feridos %.3f ms por passo; a vila inteira %.1f ms" % [inteiros, feridos, da_vila])
	conferir(v.rotinas.moradores.size() == 300 and v.vida.feridos.size() == 300, "300 moradores, todos feridos")
	conferir(inteiros < 0.02, "Com todos inteiros não pesa (%.4f ms)" % inteiros)
	conferir(feridos < 1.5, "Com os 300 feridos ao mesmo tempo, %.2f ms" % feridos)
	await fim(v)

func executar() -> void:
	var pedido := OS.get_cmdline_user_args()
	for caso in MEUS:
		if pedido.is_empty() or caso in pedido:
			await call(caso)
	conferir(casos == MEUS.size() or not pedido.is_empty(), "Todos os casos foram até o fim (%d)" % casos)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
