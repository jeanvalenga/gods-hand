extends "res://tests/casais_test.gd"

# 4F · Velhice: datas espalhadas, passo do idoso, o que ele larga e o que ainda faz, casal desfeito, morte em casa,
# refugiados como último recurso, avisos, mural, save novo e save de antes.
# godot --headless --path godot --script res://tests/velhice_test.gd [-- testar_caso]
const Velhice = preload("res://velhice.gd")
const Sono = preload("res://sono.gd")
const Aparencia = preload("res://aparencia.gd")
const MEUS := ["testar_datas", "testar_envelhecer", "testar_ritmo", "testar_largar", "testar_trabalho_leve", "testar_mao", "testar_morte",
	"testar_ocupado", "testar_refugiados", "testar_refugiados_cancelados", "testar_vila_vazia", "testar_avisos_da_velhice",
	"testar_vida", "testar_save_da_velhice", "testar_save_de_antes"]

# Põe a idade de alguém a `falta` segundos da velhice (ou, idoso, da morte).
func quase_idoso(v, m, falta := 1.0) -> void:
	m.nasceu = v.ciclo.simulado - (m.velhice_com - falta)

func idoso(v, m, falta_morrer := 900.0) -> void:
	m.nasceu = v.ciclo.simulado - (m.morte_com - falta_morrer)
	v.velhice.envelhecer(m)

func velhos(v) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.idoso)

func na_vila(v, m) -> bool:
	return m in v.rotinas.moradores

func testar_datas() -> void:
	var v = await ilha()
	var adulta := []
	var velhice := []
	var fim_da_vida := []
	var modelo = v.rotinas.moradores[0]
	for i in 300:
		modelo.id = i + 1
		v.velhice.sortear(modelo)
		adulta.append((modelo.velhice_com - v.familias.INFANCIA) / 60)
		velhice.append((modelo.morte_com - modelo.velhice_com) / 60)
		fim_da_vida.append(modelo.morte_com)
	var media := func(lista): return lista.reduce(func(a, b): return a + b) / lista.size()
	conferir(absf(media.call(adulta) - 120) < 1 and adulta.min() >= 108 and adulta.max() <= 132, "Vida adulta de 108 a 132 min, média de %.1f" % media.call(adulta))
	conferir(absf(media.call(velhice) - 30) < 1 and velhice.min() >= 25 and velhice.max() <= 35, "Velhice de 25 a 35 min, média de %.1f" % media.call(velhice))
	# Uma leva nascida junto não morre junto.
	var leva: Array = fim_da_vida.slice(0, 12)
	leva.sort()
	conferir(leva[-1] - leva[0] > 900.0, "Doze nascidos no mesmo minuto morrem espalhados por %.0f min" % ((leva[-1] - leva[0]) / 60))
	# Os 16 do começo: ninguém envelhece antes dos 40 min de jogo nem todos juntos.
	v.familias.numerar(modelo)
	var w = await ilha()
	var faltas: Array = w.rotinas.moradores.map(func(m): return w.velhice.falta_pra_velhice(m) / 60)
	faltas.sort()
	conferir(faltas[0] > 40 and faltas[-1] - faltas[0] > 45, "Os fundadores envelhecem entre %.0f e %.0f min de jogo" % [faltas[0], faltas[-1]])
	w.queue_free()
	await fim(v)

func testar_envelhecer() -> void:
	var v = await ilha()
	var f = v.familias
	var g := gente(v, 6, 6)
	var oficios := {0: Oficios.LENHADOR, 1: Oficios.CONSTRUTOR, 2: Oficios.AGRICULTOR, 7: Oficios.LENHADOR}
	for i in oficios:
		v.oficios.dar(g[i], oficios[i])
	casal(v, g[3], g[6], v.construcao.casas_em_ordem()[0])
	for m in [g[0], g[1], g[2], g[3]]:
		m.estado = "livre"
		quase_idoso(v, m, 4.0)
	var antes: Dictionary = v.familias.adultos()
	var cor: int = g[0].cores
	passar(v, 5.0)
	conferir(velhos(v) == [g[0], g[1], g[2], g[3]], "Quem chega na idade vira idoso")
	conferir(g[0].oficio == "" and g[1].oficio == "" and g[3].oficio == "", "Lenhador, construtor e reprodutor largam o ofício")
	conferir(g[2].oficio == Oficios.AGRICULTOR and g[2].estilo == Oficios.CHAPEU[Oficios.AGRICULTOR], "O agricultor continua, com o chapéu")
	conferir(g[3].par == null and g[6].par == null and g[6].luto_ate < 0.0, "O casal se desfaz: ela, ainda adulta, pode formar outro")
	conferir(g[0].cores != cor and (g[0].cores >> 6 & 7) == Aparencia.COR_GRISALHA and (g[0].cores & ~(7 << 6)) == (cor & ~(7 << 6)), "Só o cabelo muda de cor")
	var n: Dictionary = v.oficios.contar()
	conferir(n == {"": 7, "agricultor": 1, "lenhador": 1, "construtor": 0, "pedreiro": 0, "reprodutor": 0}, "O idoso sem ofício não conta como livre %s" % n)
	var a: Dictionary = f.adultos()
	conferir(a.idosos == 4 and a.homens == antes.homens - 4 and a.mulheres == antes.mulheres, "O mural separa os idosos dos adultos")
	v.oficios.painel.abrir()
	var d: Dictionary = v.oficios.painel.dados
	conferir(d.idosos.text == "4" and int(d.homens.text) + int(d.mulheres.text) + int(d.criancas.text) + int(d.idosos.text) == 12, "Aba Vila: homens, mulheres, crianças e idosos somam a população")
	conferir(tr("PAINEL_IDOSOS") % 4 in v.rotinas.texto_populacao(), "E o detalhe do painel da cidade também (%s)" % v.rotinas.texto_populacao())
	# Um recado por vez, um por ofício.
	var lidos := [f.recado] + Array(f.recados)
	conferir(lidos == [tr("MENOS_LENHADOR"), tr("MENOS_CONSTRUTOR"), tr("MENOS_REPRODUTOR")], "Avisa um por um: %s" % [lidos])
	v.tempo += 7.0
	v.rotinas.mostrar_recado()
	conferir(f.recado == tr("MENOS_CONSTRUTOR") and v.rotinas.recado.text == f.recado, "O segundo entra quando o primeiro sai")
	# Reprodutor de novo só com gente jovem.
	conferir(f.impedimento(g[6], g[0]) == "IDOSO" and f.melhor_par(g[6]) in [g[4], g[5]], "Idoso não forma casal")
	v.oficios.casa = v.oficios.marco
	for m in v.rotinas.moradores:
		if not m.idoso:
			v.oficios.dar(m, Oficios.CONSTRUTOR)
	conferir(v.oficios.mais(Oficios.LENHADOR) == tr("OFICIOS_SEM_LIVRE"), "O + não pega idoso")
	# Grávida espera o parto.
	for m in v.rotinas.moradores_da_casa(v.construcao.casas_em_ordem()[1]):
		m.casa = null
	casal(v, g[4], g[7], v.construcao.casas_em_ordem()[1])
	f.engravidar()
	quase_idoso(v, g[7])
	passar(v, 300.0)
	conferir(g[7].gravida_ate >= 0.0 and not g[7].idoso, "Grávida não envelhece")
	passar(v, 100.0)
	conferir(criancas(v).size() == 1 and g[7].idoso, "Depois do parto, sim")
	await fim(v)

func testar_ritmo() -> void:
	var v = await ilha()
	var r = v.rotinas
	var m = r.moradores[0]
	r.ritmo_da_vila = 1.0
	conferir(r.folego(m) == 1.0, "Adulto descansado: ritmo inteiro")
	v.velhice.virar_idoso(m)
	conferir(is_equal_approx(r.folego(m), Velhice.RITMO), "Idoso: %d%%" % roundi(100 * r.folego(m)))
	m.vigor = Sono.RITMO_CANSADO
	r.ritmo_da_vila = 0.75
	conferir(is_equal_approx(r.folego(m), 0.75 * 0.85 * 0.75), "Fome, sono e idade se somam")
	r.ritmo_da_vila = 0.4
	conferir(r.folego(m) == Sono.PISO, "Mas nunca abaixo de 40%")
	v.oficios.dar(m, Oficios.AGRICULTOR)
	m.trigo = 3
	conferir(is_equal_approx(r.folego(m), 0.85 * 0.75), "O agricultor idoso não perde pela fome")
	m.trigo = 0
	m.vigor = 1.0
	r.ritmo_da_vila = 1.0
	# Andando de verdade, a mesma rota.
	var tempos := []
	so_estes(v, [m, r.moradores[2]])
	for quem in [m, r.moradores[1]]:
		quem.esperar()
		quem.corpo.position = v.solo_em(v.armazens.inicial.position + Vector3(4, 0, 6))
		quem.corpo.show()
		r.ir(quem, v.solo_em(v.armazens.inicial.position + Vector3(4, 0, 30)), "voltar")
		var t := 0.0
		while not quem.caminho.is_empty() and t < 120.0 and quem.estado == "voltar":
			r.andar(quem, DT)
			t += DT
		tempos.append(t)
	conferir(tempos[0] > tempos[1] * 1.2 and tempos[0] < tempos[1] * 1.45, "Leva mais tempo no mesmo caminho (%.1f e %.1f s)" % tempos)
	# Um campo com dois idosos rende menos que com dois adultos.
	conferir(is_equal_approx(v.oficios.bracos_no_campo(), 0.75), "Na conta da comida, o idoso vale 0,75 agricultor")
	await fim(v)

# Envelhece no meio de cada serviço: nada fica reservado e a carga chega.
func testar_largar() -> void:
	var v = await ilha()
	var r = v.rotinas
	v.oficios.repartir()
	v.cidade.estoque.madeira = 60
	v.cidade.estoque.pedra = 30
	var c = v.construcao
	c.selecionar("Armazém")
	for raio in range(14, 60, 3):
		for i in 24:
			var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p != null and c.obras.is_empty():
				c.atualizar(p)
				if c.valido:
					c.confirmar()
	c.cancelar()
	var vistos := {}
	for volta_ in 400:
		andar(v, 1.0)
		for m in r.moradores:
			if m.idoso or not v.velhice.ao_alcance(m):
				continue
			var tarefa := ""
			if m.meta_corte > 0:
				tarefa = "corte com carga" if m.carga > 0 else "corte"
			elif not m.frete.is_empty():
				tarefa = "frete retirado" if m.frete.retirado else "frete"
			elif not m.obra.is_empty():
				tarefa = "obra"
			if tarefa != "" and not vistos.has(tarefa):
				vistos[tarefa] = m
				idoso(v, m, 1500.0)
				if tarefa in ["corte", "frete", "obra"]:
					conferir(m.fonte == null and m.obra.is_empty() and m.frete.is_empty() and m.saldo == null and m.entrega == null and m.oficio not in Velhice.PESADOS, "No %s: larga na hora com tudo solto" % tarefa)
		if vistos.size() == 5:
			break
	conferir(vistos.size() == 5, "Envelheceu em cada serviço: %s" % [vistos.keys()])
	andar(v, 90.0)
	conferir(vistos.values().all(func(m): return m.obra.is_empty() and m.frete.is_empty() and m.meta_corte == 0 and m.carga == 0 and m.madeira == 0), "Um minuto e meio depois ninguém deles tem serviço pesado nem carga")
	andar(v, 240.0)
	conferir(c.obras.is_empty(), "E a obra termina com os outros")
	await fim(v)

func testar_trabalho_leve() -> void:
	var v = await ilha()
	var r = v.rotinas
	for m in r.moradores:
		idoso(v, m, 1700.0)
	v.cidade.estoque.madeira = 20
	v.cidade.estoque.pedra = 0
	var c = v.construcao
	var antes: int = r.reservas.values().reduce(func(a, b): return a + b)
	c.selecionar("Casa")
	var obra := {}
	for raio in range(14, 60, 3):
		for i in 24:
			var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p != null and obra.is_empty():
				c.atualizar(p)
				if c.valido:
					c.confirmar()
					obra = c.obras.back()
	c.cancelar()
	obra.entregue = obra.custo.duplicate()
	v.lenha.criar(v.solo_em(v.armazens.inicial.position + Vector3(9, 0, 9)), 3, false, "pedra")
	var pesado := false
	for i in 240:
		andar(v, 1.0)
		pesado = pesado or r.moradores.any(func(m): return not m.obra.is_empty() or m.meta_corte > 0 or (m.fonte and m.fonte not in v.lenha.pilhas))
	conferir(not pesado and obra.feito == 0.0 and r.reservas.values().reduce(func(a, b): return a + b) == antes, "Vila só de idosos: ninguém corta, quebra pedra nem constrói")
	conferir(v.armazens.total("pedra") == 3, "Mas juntam a pilha solta")
	conferir(r.moradores.any(func(m): return r.em_passeio(m)) or r.passeando >= 0, "E passeiam")
	await fim(v)

func testar_mao() -> void:
	var v = await ilha()
	var r = v.rotinas
	var g := gente(v, 4, 4)
	var m = g[0]
	idoso(v, m)
	var arvore: Vector3 = r.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb"))[0].position
	conferir(previa(v, m, arvore) == tr("IDOSO") + tr("IDOSO_NAO_PODE"), "Prévia na árvore: %s" % previa(v, m, arvore))
	v.oficios.soltar(m.corpo, arvore)
	conferir(m.oficio == "" and not m.recem, "Soltar na árvore não muda nada")
	var p := praca_livre(v)
	por(v, g[5], p)
	conferir(previa(v, m, p) == tr("IDOSO") + tr("IDOSO_NAO_PODE"), "Em cima de alguém, também não")
	por(v, g[1], p + Vector3(20, 0, 0))
	por(v, g[5], p + Vector3(-20, 0, 0))
	por(v, m, p)
	conferir(tr("PAR_NAO_IDOSO") in previa(v, g[1], p), "Um adulto em cima do idoso vira reprodutor e procura outro par (%s)" % previa(v, g[1], p))
	v.oficios.soltar(g[1].corpo, p)
	conferir(g[1].oficio == Oficios.REPRODUTOR and g[1].par == null, "E é o que acontece")
	# No campo, pode.
	v.cidade.estoque.madeira = 60
	var c = v.construcao
	c.selecionar("Campo")
	for raio in range(14, 90, 3):
		for i in 24:
			var q = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if q != null and v.campos.lista.is_empty() and c.obras.is_empty():
				c.atualizar(q)
				if c.valido:
					c.confirmar()
					var o: Dictionary = c.obras.back()
					o.entregue = o.custo.duplicate()
					c.trabalhar(o, o.total)
	c.cancelar()
	var campo = v.campos.lista[0]
	var meio: Vector3 = v.solo_em(Vector3(campo.centro.x, 0, campo.centro.y))
	conferir(previa(v, m, meio) == tr("OFICIO_VIRA_AGRICULTOR"), "Prévia no campo: %s" % previa(v, m, meio))
	v.oficios.soltar(m.corpo, meio)
	conferir(m.oficio == Oficios.AGRICULTOR and v.oficios.texto_da_pessoa(m) == tr("OFICIO_AGRICULTOR") + "  •  " + tr("IDOSO").to_lower(), "Vira agricultor idoso (%s)" % v.oficios.texto_da_pessoa(m))
	v.campos.mudar(campo, v.campos.DOURADO)
	var rendeu := []
	for quem in [m, g[2]]:
		v.oficios.dar(quem, Oficios.AGRICULTOR)
		quem.campo = campo
		campo.trabalho = 0.0
		v.campos.trabalhar(campo, 0.0)
		for i in 10:
			v.campos.lavrar(quem, DT)
		rendeu.append(campo.trabalho)
		quem.campo = null
		quem.esperar()
	conferir(is_equal_approx(rendeu[0], rendeu[1] * Velhice.RITMO), "Na lavoura o idoso rende 75%% de um adulto %s" % [rendeu])
	v.oficios.dar(g[2], Oficios.CONSTRUTOR)
	campo.trabalho = 0.0
	por(v, m, meio)
	m.recem = true
	var trouxe := false
	for i in 400:
		andar(v, 1.0)
		trouxe = trouxe or m.trigo > 0
	conferir(trouxe, "E leva o trigo pro celeiro")
	await fim(v)

func testar_morte() -> void:
	var v = await ilha()
	var r = v.rotinas
	var f = v.familias
	var g := gente(v, 5, 5)
	# Viúvo de casal idoso, em casa e com carga nas costas.
	for m in [g[0], g[5]]:
		morar(v, m, v.construcao.casas_em_ordem()[0])
		idoso(v, m, 2000.0)
	f.formar(g[0], g[5])
	por(v, g[0], v.solo_em(v.armazens.inicial.position + Vector3(10, 0, 10)))
	g[0].tipo = "pedra"
	g[0].carga = 3
	g[0].nasceu = v.ciclo.simulado - g[0].morte_com + 2.0
	var pedra := func(): return v.armazens.total("pedra") + v.lenha.pilhas.values().filter(func(s): return s.tipo == "pedra").reduce(func(a, s): return a + s.quantidade, 0)
	var tinha: int = pedra.call()
	var antes: Array = v.caixas.keys()
	var caixas: int = antes.size()
	var corpo: Node3D = g[0].corpo
	var onde := ""
	for i in 1500:
		andar(v, DT)
		if not na_vila(v, g[0]):
			break
		onde = g[0].estado
	conferir(not na_vila(v, g[0]) and onde == "em_casa", "Na hora, vai pra casa e morre lá (%s)" % onde)
	await process_frame
	conferir(not is_instance_valid(corpo) and pedra.call() == tinha + 3, "O corpo some e a carga fica na vila")
	conferir(g[5].par == null and g[5].luto_ate > v.ciclo.simulado and f.recado == tr("MORREU"), "Quem fica está de luto, e a vila avisa (%s)" % f.recado)
	# A carga pode ter virado uma pilha nova no caminho, que também tem caixa.
	var novas: int = v.caixas.keys().filter(func(n): return n not in antes).size()
	conferir(r.moradores.size() == 9 and v.caixas.size() - novas == caixas - 1, "Sai de todas as listas")
	# Agricultor: o aviso diz.
	v.oficios.dar(g[1], Oficios.AGRICULTOR)
	idoso(v, g[1], 1.0)
	f.recado = ""
	andar(v, 150.0)
	conferir(not na_vila(v, g[1]) and (tr("MORREU") + tr("MORREU_AGRICULTOR")) in [f.recado] + Array(f.recados), "Agricultor que morre: %s" % [[f.recado] + Array(f.recados)])
	# Sem casa: na praça.
	idoso(v, g[2], 1.0)
	r.tirar_de_casa(g[2])
	for casa in v.construcao.casas_em_ordem():
		if r.moradores_da_casa(casa).is_empty():
			v.construcao.demolicao.demolir({predio = casa, obra = {}})
	for m in r.moradores:
		if m != g[2] and m.casa == null:
			m.casa = g[5].casa
	g[2].casa = null
	r.proximo_realojamento = INF
	corpo = g[2].corpo
	por(v, g[2], v.solo_em(v.armazens.inicial.position + Vector3(5, 0, 9)))
	onde = ""
	for i in 1500:
		andar(v, DT)
		if not na_vila(v, g[2]):
			break
		onde = g[2].estado
	conferir(onde == "praca" and is_instance_valid(corpo) and corpo.get_node("AnimationPlayer").current_animation == "Man_Death", "Sem casa, cai no lugar dele na praça (%s)" % onde)
	# Ninguém morre de fome nem de cansaço: só de idade.
	v.celeiros.consumindo = true
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 0
	var vivos: int = r.moradores.size()
	andar(v, 600.0)
	conferir(r.moradores.size() == vivos, "Dez minutos sem comida: ninguém morre")
	await fim(v)

# Na mão, no ar ou no chão, a hora espera.
func testar_ocupado() -> void:
	var v = await ilha()
	var g := gente(v, 3, 3)
	var m = g[0]
	quase_idoso(v, m, -1.0)
	m.corpo.show()
	v.segurado = m.corpo
	andar(v, 12.0)
	conferir(not m.idoso, "Na mão, não envelhece")
	v.segurado = null
	andar(v, 12.0)
	conferir(m.idoso, "Solto, sim")
	m.nasceu = v.ciclo.simulado - m.morte_com - 1.0
	v.segurado = m.corpo
	m.corpo.show()
	andar(v, 400.0)
	conferir(na_vila(v, m), "Na mão, não morre, nem passando da hora")
	v.segurado = null
	andar(v, 100.0)
	conferir(not na_vila(v, m), "Solto, vai embora")
	# Quem não tem como chegar em casa não fica pra sempre.
	var preso = g[1]
	idoso(v, preso, 0.0)
	v.destacar(preso.corpo)
	preso.nasceu -= Velhice.ESPERA_PELA_CASA + 5.0
	preso.estado = "espera"
	preso.corpo.show()
	passar(v, 5.0)
	conferir(not na_vila(v, preso) and v.iluminado == null, "Passados 5 min sem chegar em casa, morre onde está; a mão solta o destaque")
	# Ilha que ensina: sem o conhecimento, ninguém envelhece.
	var w = await ilha()
	w.deus.aprendendo = true
	for x in w.rotinas.moradores:
		quase_idoso(w, x, -5.0)
	passar(w, 60.0)
	conferir(velhos(w).is_empty(), "Mecânica não liberada: ninguém envelhece")
	w.queue_free()
	await fim(v)

# --- Refugiados --------------------------------------------------------------------------------------

func testar_refugiados() -> void:
	var v = await ilha()
	var r = v.rotinas
	var f = v.familias
	var g := gente(v, 3, 3)
	for m in g:
		idoso(v, m, 6000.0)
	passar(v, 1790.0)
	conferir(r.moradores.size() == 6, "Só idosos: em 29 min não chega ninguém, nem criança secreta")
	conferir(f.aviso == "VILA_SO_IDOSOS" and tr("VILA_SO_IDOSOS") != "VILA_SO_IDOSOS", "O aviso diz por quê (%s)" % tr(f.aviso))
	# Salvar e abrir no meio da espera não zera nem adianta.
	var d: Dictionary = Arquivo.capturar(v)
	var w = await ilha(0)
	conferir(Arquivo.restaurar(w, d) and velhos(w).size() == 6, "Abre com os seis idosos")
	passar(w, 5.0)
	conferir(w.rotinas.moradores.size() == 6, "Aberto: ainda não")
	passar(w, 60.0)
	conferir(w.rotinas.moradores.size() == 10, "Mas chega na hora certa")
	w.queue_free()
	var comida: int = v.celeiros.total()
	passar(v, 60.0, func(): return r.moradores.size() > 6)
	var novos: Array = r.moradores.filter(func(m): return m not in g)
	conferir(novos.size() == Velhice.REFUGIADOS and novos.filter(func(m): return m.mulher).size() == 2, "Aos 30 min chegam %d, dois homens e duas mulheres" % novos.size())
	conferir(novos.all(func(m): return not m.crianca and not m.idoso and m.oficio == "" and m.casa == null and m.carga == 0 and m.pais.is_empty() and v.velhice.falta_pra_velhice(m) > 80 * 60), "Adultos jovens, sem ofício, sem casa, sem carga e sem parentesco")
	conferir(novos.all(func(m): return r.plano(m.corpo.position).distance_to(v.construcao.CENTRO) > 15.0 and m.estado == "voltar"), "Vêm a pé, de fora da vila")
	conferir(v.celeiros.total() == comida and f.recado == tr("REFUGIADOS_CHEGARAM") % 4 and f.tem_saida(), "Não trazem comida, e a vila avisa (%s)" % f.recado)
	# Com vaga, ganham casa pelo caminho de sempre.
	andar(v, 90.0)
	conferir(novos.all(func(m): return m.casa != null) and r.sem_teto == 0 and no_limite(v), "Com vaga nas casas, vão morar nelas")
	passar(v, 1900.0)
	conferir(r.moradores.size() == 10, "Com a vila podendo crescer, não vem outro grupo")
	# Sem saída de novo: mais 30 min inteiros.
	for m in novos:
		matar(v, m)
	passar(v, 1780.0)
	conferir(r.moradores.size() == 6, "Outro grupo só depois de mais 30 min")
	passar(v, 80.0)
	conferir(r.moradores.size() == 10, "E aí vem")
	# Casas cheias: ficam na praça.
	w = await ilha(0)
	Arquivo.restaurar(w, d)
	for casa in w.construcao.casas_em_ordem().slice(2):
		w.construcao.demolicao.demolir({predio = casa, obra = {}})
	passar(w, 60.0)
	andar(w, 150.0)
	conferir(w.rotinas.moradores.size() == 10 and w.rotinas.moradores.filter(func(m): return m.casa == null).size() == 4 and w.rotinas.sem_teto == 4, "Sem vaga, ficam na vila sem casa, trabalhando e passeando")
	w.queue_free()
	await fim(v)

func testar_refugiados_cancelados() -> void:
	var v = await ilha()
	var f = v.familias
	# Adultos de um sexo só, com comida: a criança secreta resolve, e os refugiados nunca vêm.
	gente(v, 5, 0)
	passar(v, 2400.0)
	conferir(v.rotinas.moradores.size() == 6 and f.sem_saida_desde < 0.0, "Só homens, com comida: quem resolve é a criança secreta")
	# Sem comida, ela não vem: 30 min e chegam os refugiados.
	var w = await ilha()
	gente(w, 5, 0)
	w.celeiros.saldo(w.celeiros.inicial).quantidade = 0
	passar(w, 1500.0)
	conferir(w.rotinas.moradores.size() == 5, "Só homens e sem comida: espera")
	conferir(w.familias.aviso == "" and w.familias.recado == "", "Sem dizer nada")
	# A comida volta aos 25 min: a criança secreta vem, e os refugiados não.
	w.celeiros.saldo(w.celeiros.inicial).quantidade = 60
	passar(w, 900.0)
	conferir(w.rotinas.moradores.size() == 6 and criancas(w).size() + w.rotinas.moradores.filter(func(m): return m.mulher and not m.crianca).size() == 1, "Voltou a comida antes da hora: cancela os refugiados")
	w.queue_free()
	w = await ilha()
	gente(w, 5, 0)
	w.celeiros.saldo(w.celeiros.inicial).quantidade = 0
	passar(w, 1900.0)
	conferir(w.rotinas.moradores.size() == 9, "Sem comida os 30 min inteiros: chegam")
	w.queue_free()
	# Em pausa o prazo não anda.
	w = await ilha()
	for m in gente(w, 2, 2):
		idoso(w, m, 6000.0)
	passar(w, 60.0)
	var desde: float = w.familias.agora() - w.familias.sem_saida_desde
	for i in 100:
		w._physics_process(0.0)
	conferir(w.familias.agora() - w.familias.sem_saida_desde == desde, "Em pausa o prazo não anda")
	w.queue_free()
	await fim(v)

func testar_vila_vazia() -> void:
	var v = await ilha()
	var f = v.familias
	for m in gente(v, 3, 2):
		idoso(v, m, 60.0)
	for i in 30:
		andar(v, 10.0)
		if v.rotinas.moradores.is_empty():
			break
	conferir(v.rotinas.moradores.is_empty(), "Todos morrem de velhice")
	andar(v, 30.0)
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 0
	v.rotinas.atualizar_painel()
	conferir(v.rotinas.aviso.visible and v.rotinas.aviso.text == tr("VILA_VAZIA"), "A vila vazia diz o que esperar (%s)" % v.rotinas.aviso.text)
	v.celeiros.saldo(v.celeiros.inicial).quantidade = 60
	var d: Dictionary = Arquivo.capturar(v)
	Arquivo.gravar("user://vazia.save", d)
	conferir(not Arquivo.ler("user://vazia.save").is_empty(), "Vila vazia grava e lê")
	DirAccess.remove_absolute("user://vazia.save")
	passar(v, 1900.0)
	conferir(v.rotinas.moradores.size() == 4, "E os refugiados recomeçam a vila")
	andar(v, 120.0)
	conferir(v.rotinas.moradores.all(func(m): return m.casa != null), "Já com casa")
	conferir(f.aviso == "NASCER_FALTA_REPRODUTOR", "E o aviso volta a pedir reprodutor")
	await fim(v)

# --- Avisos ------------------------------------------------------------------------------------------

func testar_avisos_da_velhice() -> void:
	var v = await ilha()
	var f = v.familias
	var g := gente(v, 5, 5)
	casal(v, g[0], g[5], v.construcao.casas_em_ordem()[0])
	quase_idoso(v, g[0], 1200.0)
	passar(v, 30.0)
	conferir(f.causa == "DEVAGAR" or f.aviso == "", "Faltando 20 min pro casal envelhecer: nada (%s)" % f.aviso)
	quase_idoso(v, g[0], 890.0)
	passar(v, 30.0)
	conferir(f.aviso == "NASCER_FALTA_CASAIS_JOVENS" and tr(f.aviso) != f.aviso, "Faltando menos de 15: avisa (%s)" % tr(f.aviso))
	casal(v, g[1], g[6], v.construcao.casas_em_ordem()[1])
	passar(v, 5.0)
	conferir(f.aviso != "NASCER_FALTA_CASAIS_JOVENS", "Com um casal mais novo, some")
	# Uma vila de um sexo só, com idosos do outro: nada denuncia.
	var w = await ilha()
	g = gente(w, 4, 2)
	idoso(w, g[4], 6000.0)
	idoso(w, g[5], 6000.0)
	w.familias.recado = ""
	w.familias.recados.clear()
	passar(w, 170.0)
	var antes := pistas(w)
	passar(w, 60.0)
	conferir(criancas(w).size() == 1 and criancas(w)[0].mulher and pistas(w) == antes and antes == ["", "", false, false], "Homens adultos e mulheres idosas: a criança secreta vem, calada %s" % [antes])
	conferir(criancas(w)[0].pais.all(func(p): return p in g.slice(0, 4).map(func(m): return m.id)), "Filha de um adulto, não de idoso")
	w.queue_free()
	await fim(v)

# --- Uma vida inteira ----------------------------------------------------------------------------------

func testar_vida() -> void:
	var v = await ilha()
	var f = v.familias
	gente(v, 6, 6)
	var bebe = f.nascer(v.construcao.casas_em_ordem()[0])
	var nasceu: float = v.ciclo.simulado
	var cresceu := 0.0
	var velho := 0.0
	var morreu := 0.0
	for i in 40000:
		passar(v, 5.0)
		if cresceu == 0.0 and not bebe.crianca:
			cresceu = v.ciclo.simulado - nasceu
		if velho == 0.0 and bebe.idoso:
			velho = v.ciclo.simulado - nasceu
			# Só o tempo passa aqui: ele fica em casa.
		if not na_vila(v, bebe):
			morreu = v.ciclo.simulado - nasceu
			break
		if bebe.idoso:
			bebe.estado = "em_casa"
	conferir(absf(cresceu - 600) <= 5 and velho >= 118 * 60 and velho <= 142 * 60 + 5 and morreu - velho >= 25 * 60 - 5 and morreu - velho <= 35 * 60 + 5, "Cresce aos %.0f, envelhece aos %.0f e morre aos %.0f min" % [cresceu / 60, velho / 60, morreu / 60])
	await fim(v)

# --- Save --------------------------------------------------------------------------------------------

func retrato_de_vida(v) -> Array:
	return v.rotinas.moradores.map(func(m): return [m.id, m.idoso, roundi(m.velhice_com), roundi(m.morte_com), roundi(v.familias.idade(m)), m.oficio, m.cores])

func testar_save_da_velhice() -> void:
	var v = await ilha()
	v.oficios.repartir()
	andar(v, 30.0)
	for m in [v.rotinas.moradores[0], v.rotinas.moradores[1], v.rotinas.moradores[4]]:
		idoso(v, m, 500.0)
	idoso(v, v.rotinas.moradores[5], 1.0)
	var caminho := "user://velhice-%d.save" % Time.get_ticks_usec()
	conferir(Arquivo.gravar(caminho, Arquivo.capturar(v)), "Grava")
	var d := Arquivo.ler(caminho)
	var w = await ilha(0)
	conferir(not d.is_empty() and Arquivo.restaurar(w, d) and retrato_de_vida(w) == retrato_de_vida(v), "Idade, velhice, morte, ofício e cabelo iguais")
	conferir(velhos(w).filter(func(m): return m.oficio == Oficios.AGRICULTOR).size() == velhos(v).filter(func(m): return m.oficio == Oficios.AGRICULTOR).size(), "O agricultor idoso continua no campo")
	andar(v, 180.0)
	andar(w, 180.0)
	conferir(w.rotinas.moradores.size() == 15 and v.rotinas.moradores.size() == 15, "Quem estava na hora morre nas duas (%d e %d)" % [v.rotinas.moradores.size(), w.rotinas.moradores.size()])
	for mudanca in [3, {}, {velhice = 7000.0, morte = 9000.0}, {velhice = "a", morte = 9000.0, idoso = false}, {velhice = NAN, morte = 9000.0, idoso = false}, {velhice = 7000.0, morte = 6000.0, idoso = false},
			{velhice = 7000.0, morte = INF, idoso = false}, {velhice = 10.0, morte = 9000.0, idoso = false}, {velhice = 7000.0, morte = 9000.0, idoso = 1}]:
		var ruim := d.duplicate(true)
		ruim.cidades[0].pessoas[0].vida = mudanca
		Arquivo.gravar(caminho, ruim)
		conferir(Arquivo.ler(caminho).is_empty(), "Recusa vida %s" % [mudanca])
	# Idoso com ofício pesado (save mexido): abre sem o ofício.
	var torto := d.duplicate(true)
	for p in torto.cidades[0].pessoas:
		if p.vida.idoso:
			p.oficio = Oficios.LENHADOR
	var x = await ilha(0)
	conferir(Arquivo.restaurar(x, torto) and velhos(x).size() == 4 and velhos(x).all(func(m): return m.oficio == ""), "Idoso lenhador no arquivo: abre sem ofício")
	x.queue_free()
	w.queue_free()
	DirAccess.remove_absolute(caminho)
	await fim(v)

# Save da 4E ou de antes, com uma vila que já jogou muitas horas.
func testar_save_de_antes() -> void:
	var v = await ilha()
	v.oficios.repartir()
	for i in v.rotinas.moradores.size():
		v.rotinas.moradores[i].nasceu = v.ciclo.simulado - 600.0 - i * 1500.0
	var d: Dictionary = Arquivo.capturar(v)
	for p in d.cidades[0].pessoas:
		p.erase("vida")
	var w = await ilha(0)
	conferir(Arquivo.restaurar(w, d) and velhos(w).is_empty() and criancas(w).is_empty(), "Gente de até 6 h de idade: ninguém abre idoso nem criança")
	passar(w, 890.0)
	conferir(velhos(w).is_empty() and w.rotinas.moradores.filter(func(m): return not m.crianca).size() == 16, "Nem nos primeiros 15 min")
	var faltas: Array = w.rotinas.moradores.filter(func(m): return not m.crianca and m.id <= 16).map(func(m): return w.velhice.falta_pra_velhice(m) / 60)
	faltas.sort()
	conferir(faltas[8] - faltas[0] > 10, "Os mais velhos se espalham (%.0f a %.0f min)" % [faltas[0], faltas[-1]])
	w.queue_free()
	await fim(v)

func executar() -> void:
	var pedido := OS.get_cmdline_user_args()
	for caso in MEUS:
		if pedido.is_empty() or caso in pedido:
			await call(caso)
	conferir(casos == MEUS.size() or not pedido.is_empty(), "Todos os casos foram até o fim (%d)" % casos)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
