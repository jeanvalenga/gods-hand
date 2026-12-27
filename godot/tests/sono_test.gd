extends SceneTree

# Fase 4 · Rodada 4E: o sono. Cansaço é conta de horas acordado; dormir devolve aos poucos (casa zera, praça só a
# metade); cansado fica um pouco lento; exausto solta todas as reservas e dorme, até de dia; criança dorme e cresce
# no mesmo tempo; fome e sono juntos param em 40%; vai no save.
const Arquivo = preload("res://arquivo.gd")
const Celeiros = preload("res://celeiros.gd")
const Oficios = preload("res://oficios.gd")
const Sono = preload("res://sono.gd")
const CAMINHO := "user://sono-teste.save"
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").mapa_de_partida = 4 # a vila que nasce pronta; começar do zero é da comeco_test
	testar.call_deferred()

func ilha(gente := 16):
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	v.mapa = 2
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.cidade.estoque.madeira = 100
	v.cidade.estoque.pedra = 50
	v.celeiros.consumindo = false
	while v.rotinas.moradores.size() < gente:
		v.rotinas.nascer(v.rotinas.casa_com_vaga())
	v.ciclo.hora = v.ciclo.INICIO
	return v

func passar(v, segundos: float) -> void:
	for i in roundi(segundos * 10):
		v._physics_process(0.1)

func perto_de(a: float, b: float, folga := 0.01) -> bool:
	return absf(a - b) <= folga

func acordado(m, segundos: float) -> void:
	m.sono.acordar(m)
	m.cansaco = segundos
	m.vigor = Sono.ritmo_com(segundos)

func erguer(v, tipo: String) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(14, 110, 3):
		for i in 24:
			var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.valido:
				c.confirmar()
				return c.obras.back()
	c.cancelar()
	return {}

func soltar(lista: Array) -> void:
	for v in lista:
		v.queue_free()
	await process_frame

func testar() -> void:
	await testar_conta()
	await testar_ritmo()
	await testar_dia_comum()
	await testar_reservas()
	await testar_exausto()
	await testar_crianca()
	await testar_reza()
	await testar_save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func testar_conta() -> void:
	var v = await ilha()
	var s = v.sono
	var m = v.rotinas.moradores[0]
	acordado(m, 0.0)
	v.ciclo.simulado += 900.0
	conferir(perto_de(s.cansaco(m), 900.0), "Um dia acordado: 900 s de cansaço, só pela data")
	m.estado = "em_casa"
	s.deitar(m)
	v.ciclo.simulado += 1.0
	m.estado = "sair"
	conferir(perto_de(s.cansaco(m), 890.0) and not m.dormindo, "Entrar e sair por 1 s devolve 10 s, não zera")
	m.estado = "em_casa"
	s.deitar(m)
	v.ciclo.simulado += 45.0
	conferir(perto_de(s.cansaco(m), 440.0), "Meio sono, meio descanso")
	v.ciclo.simulado += 45.0
	conferir(perto_de(s.cansaco(m), 0.0), "Menos de um terço da noite em casa zera um dia inteiro")
	v.ciclo.simulado += 150.0
	m.estado = "sair"
	conferir(perto_de(s.cansaco(m), 0.0), "Dormir mais não deixa crédito")
	acordado(m, 900.0)
	m.estado = "praca"
	s.deitar(m)
	v.ciclo.simulado += 60.0
	conferir(perto_de(s.cansaco(m), 600.0), "Na praça descansa em metade do ritmo")
	v.ciclo.simulado += 240.0
	conferir(perto_de(s.cansaco(m), 450.0), "E a noite inteira só tira a metade")
	acordado(m, 0.0)
	v.ciclo.simulado += 99999.0
	conferir(s.cansaco(m) == Sono.EXAUSTO, "Tem teto: ninguém deve dias de sono")
	await soltar([v])

func testar_ritmo() -> void:
	conferir(Sono.ritmo_com(Sono.CANSADO) == 1.0 and perto_de(Sono.ritmo_com(1425.0), 0.925) and perto_de(Sono.ritmo_com(Sono.EXAUSTO), 0.85), "Só acima de 1200 s fica mais lento, até 85%")
	var v = await ilha()
	var r = v.rotinas
	var m = r.moradores[5]
	v.oficios.dar(m, Oficios.LENHADOR)
	acordado(m, Sono.EXAUSTO)
	r.ritmo_da_vila = 1.0
	conferir(perto_de(r.folego(m), 0.85), "Sem fome: 85%")
	r.ritmo_da_vila = 0.8
	conferir(perto_de(r.folego(m), 0.68), "Fome e sono se somam")
	r.ritmo_da_vila = 0.4
	conferir(r.folego(m) == 0.4, "Mas nunca passam de 40%")
	v.oficios.dar(m, Oficios.AGRICULTOR)
	m.trigo = 9
	conferir(perto_de(r.folego(m), 0.85), "Agricultor entregando: sem fome, mas com sono")
	m.trigo = 0
	acordado(m, 0.0)
	conferir(r.folego(m) == 0.4, "Descansado: só a fome")
	conferir(v.sono.texto(m) == "", "Descansado: nada na dica")
	acordado(m, 1300.0)
	conferir(v.sono.texto(m) == tr("SONO_CANSADO"), "Cansado aparece na dica")
	await soltar([v])

# Critério da rodada: um dia comum não cansa ninguém, nem quem mora longe e volta tarde.
func testar_dia_comum() -> void:
	var v = await ilha()
	var r = v.rotinas
	var s = v.sono
	erguer(v, "Casa")
	erguer(v, "Campo")
	v.ciclo.hora = 0.0
	var maior := 0.0
	var lentos := 0
	var longe := false
	for i in 24000:
		if not longe and v.ciclo.noite():
			longe = true
			# Anoiteceu com três deles do outro lado da ilha.
			for k in 3:
				var q: Vector2i = r.perto(Vector2(70 + k * 2, 40))
				r.moradores[k].esperar()
				r.moradores[k].corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
		v._physics_process(0.1)
		if i % 10 == 0:
			for m in r.moradores:
				if not m.dormindo:
					maior = maxf(maior, s.cansaco(m))
				lentos += int(m.vigor < 1.0 or m.exausto)
		if i == 12050:
			conferir(r.moradores.all(func(m): return s.cansaco(m) < 60.0), "Amanhece com todos descansados, quem voltou de longe também")
	conferir(lentos == 0 and maior < Sono.CANSADO - 50.0, "Dois dias comuns: ninguém cansado (mais acordado: %d s)" % maior)
	await soltar([v])

func livre_de_tudo(v, m) -> bool:
	var id: int = m.get_instance_id()
	for n in v.armazens.locais:
		for tipo in ["madeira", "pedra"]:
			var s = v.armazens.saldo(n, tipo)
			if s.reservas.has(id) or s.entradas.has(id):
				return false
	for n in v.lenha.pilhas:
		if v.lenha.pilhas[n].reservas.has(id):
			return false
	for n in v.celeiros.locais:
		if v.celeiros.locais[n].entradas.has(id):
			return false
	return m.fonte == null and m.saldo == null and m.meta_corte == 0 and m.entrega == null and m.frete.is_empty() \
		and m.obra.is_empty() and m.trecho == -1 and m.campo == null and not m.socorro and m.carga == 0 and m.madeira == 0 \
		and not m.sem_vaga and m.depois_de_sair.is_empty()

func material(v) -> int:
	var soma: int = v.armazens.total("madeira") + v.armazens.total("pedra")
	for n in v.lenha.pilhas:
		soma += v.lenha.pilhas[n].quantidade
	for m in v.rotinas.moradores:
		soma += m.carga + m.madeira + (m.frete.qtd if m.frete.get("retirado", false) else 0)
	for o in v.construcao.obras:
		if o.has("entregue"):
			soma += o.entregue.madeira + o.entregue.pedra
	return soma

# Exausto no meio de cada serviço: nada fica reservado no nome dele e nada se perde.
func testar_reservas() -> void:
	var v = await ilha()
	var r = v.rotinas
	erguer(v, "Casa")
	erguer(v, "Armazém")
	var campo_ = erguer(v, "Campo")
	campo_.entregue = campo_.custo.duplicate()
	v.construcao.trabalhar(campo_, campo_.total)
	v.campos.mudar(v.campos.de(campo_.modelo), v.campos.DOURADO)
	for k in 3:
		v.lenha.criar(v.solo_em(v.armazens.inicial.position + Vector3(9 + 3 * k, 0, 9)), 8, false)
	# Uma estrada curta, que leva a madeira de outro jeito.
	var c = v.construcao
	var a: Vector2 = c.cidade(-20, 3.0)
	var b: Vector2 = c.cidade(-20, 18.0)
	c.restaurar({tipo = "Estrada", transform = Transform3D(), lote = Rect2(), feito = 0.0, feitos = [0.0, 0.0, 0.0], pagos = [false, false, false], pontos = PackedVector2Array([a, b])})
	c.atualizar_caminhos()
	for k in 9:
		v.oficios.dar(r.moradores[k], Oficios.TODOS[k % 3])
	var vistos := {}
	for i in 9000:
		v._physics_process(0.1)
		if v.ciclo.noite():
			v.ciclo.hora = v.ciclo.INICIO
		for m in r.moradores:
			var chave: String = m.estado
			if not m.frete.is_empty():
				chave += "_frete" + ("_na_mao" if m.frete.retirado else "")
			elif m.saldo:
				chave += "_pilha"
			elif m.trecho >= 0:
				chave += "_estrada" + ("_na_mao" if m.madeira > 0 else "")
			if chave in ["espera", "livre", "em_casa", "praca", "voltar", "entrar", "passeio_pausa", "suspenso", "caido"] or vistos.has(chave) or m.exausto:
				continue
			if chave == "sair" and m.depois_de_sair.is_empty():
				continue
			var antes := material(v)
			var perto: bool = m.estado == "entregar" and r.comprimento_da_rota(m.caminho, r.plano(m.corpo.position)) <= Sono.ENTREGA_PERTO
			var trigo: int = m.trigo
			acordado(m, Sono.EXAUSTO)
			v.sono.conferir(m)
			if perto:
				conferir(m.exausto and m.estado == "entregar", "Já chegando com a carga: entrega antes")
				vistos["entregar_perto"] = true
			elif trigo > 0:
				conferir(m.exausto and m.trigo == trigo and m.campo == null and m.estado in ["levar_trigo", "devolver_trigo"], "%s: entrega o trigo antes, e a vaga no campo já é de outro" % chave)
				vistos[chave] = true
			else:
				conferir(m.exausto and livre_de_tudo(v, m) and material(v) == antes and m.estado in ["voltar", "entrar", "praca"], "%s: soltou tudo, nada se perdeu e foi dormir (%s)" % [chave, m.estado])
				vistos[chave] = true
	for chave in ["buscar", "trabalhar", "construir", "lavrar", "levar_trigo", "canteiro_frete_na_mao", "templo"]:
		conferir(vistos.has(chave), "Conferido no meio de: %s" % chave)
	print(vistos.keys())
	await soltar([v])

func testar_exausto() -> void:
	var v = await ilha()
	var r = v.rotinas
	var s = v.sono
	var m = r.moradores[4]
	v.oficios.dar(m, Oficios.LENHADOR)
	m.esperar()
	m.corpo.show()
	acordado(m, Sono.EXAUSTO)
	passar(v, 6)
	conferir(m.exausto and m.estado in ["voltar", "entrar", "em_casa"], "De dia, exausto vai pra casa (%s)" % m.estado)
	conferir(s.texto(m) in [tr("SONO_EXAUSTO"), tr("SONO_DORMINDO")], "A dica diz que ele vai dormir")
	for i in 900:
		if m.dormindo:
			break
		passar(v, 0.1)
	conferir(m.estado == "em_casa" and m.dormindo and not v.ciclo.noite(), "E dorme de dia")
	var chamado := false
	for i in 950:
		v._physics_process(0.1)
		chamado = chamado or m.estado != "em_casa"
	conferir(not chamado and m.exausto, "Ninguém o chama pra trabalhar no meio do sono")
	passar(v, 16)
	conferir(not m.exausto and s.cansaco(m) < Sono.LEVANTA_COM  and m.vigor == 1.0, "Descansou: levanta com folga (%d s)" % s.cansaco(m))
	var saiu := false
	for i in 600:
		v._physics_process(0.1)
		saiu = saiu or m.estado != "em_casa"
	conferir(saiu, "E volta à rotina")
	# O jogador o solta num trabalho: ganha o ofício, dorme, e depois vai trabalhar.
	m.esperar()
	m.corpo.show()
	acordado(m, Sono.EXAUSTO)
	m.exausto = true
	m.recem = true
	v.oficios.dar(m, Oficios.CONSTRUTOR)
	passar(v, 6)
	conferir(m.oficio == Oficios.CONSTRUTOR and m.estado in ["voltar", "entrar", "em_casa"], "Solto exausto num trabalho: ganha o ofício e vai dormir")
	# Na mão, no ar ou caído, ninguém dorme.
	m.esperar()
	m.corpo.show()
	v.segurado = m.corpo
	passar(v, 6)
	conferir(m.estado == "suspenso" and m.exausto and not m.dormindo, "Na mão continua acordado")
	v.segurado = null
	# Sem casa: dorme na praça, até a metade.
	r.tirar_de_casa(m)
	v.construcao.fichas["Casa"].vagas = 0
	passar(v, 80)
	conferir(m.estado == "praca" and m.dormindo and perto_de(m.piso_do_sono, Sono.EXAUSTO / 2, 1.0), "Sem casa, dorme sentado na praça")
	passar(v, 175)
	conferir(not m.exausto and s.cansaco(m) >= Sono.EXAUSTO / 2, "E levanta com metade do cansaço")
	v.construcao.fichas["Casa"].vagas = 3
	# Sem caminho até a cama, dorme ali mesmo em vez de ficar tentando.
	m = r.moradores[6]
	m.esperar()
	m.corpo.show()
	var q: Vector2i = r.perto(Vector2(40, 30))
	m.corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
	for x in range(-3, 4):
		for z in range(-3, 4):
			if maxi(absi(x), absi(z)) == 3:
				r.mapa.set_point_solid(q + Vector2i(x, z))
				r.rede.set_point_solid(q + Vector2i(x, z))
	acordado(m, Sono.EXAUSTO)
	v.sono.conferir(m)
	conferir(m.estado == "praca" and m.exausto, "Cercado, sem caminho até a cama: dorme ali")
	passar(v, 6)
	conferir(m.dormindo, "E descansa")
	# Mecânica que a ilha introdutória pode deixar para depois.
	v.deus.aprendendo = true
	acordado(m, Sono.EXAUSTO)
	v.sono.conferir(m)
	conferir(not m.exausto and s.cansaco(m) == 0.0 and m.vigor == 1.0, "Sono ainda não liberado: ninguém cansa")
	await soltar([v])

func testar_crianca() -> void:
	var v = await ilha()
	var f = v.familias
	var r = v.rotinas
	var mae = r.moradores.filter(func(m): return m.mulher)[0]
	mae.gravida_ate = f.agora() + 200.0
	mae.pai_do_bebe = r.moradores.filter(func(m): return not m.mulher)[0].id
	var pais: Array[int] = []
	var filhos := []
	for k in 2:
		var casa = r.casa_com_vaga()
		filhos.append(f.nascer(casa, pais, k == 0))
	var nasceu: Array = filhos.map(func(m): return m.nasceu)
	conferir(filhos.all(func(m): return v.sono.cansaco(m) == 0.0), "Bebê nasce descansado")
	passar(v, 60)
	acordado(filhos[0], Sono.EXAUSTO)
	acordado(mae, Sono.EXAUSTO)
	passar(v, 60)
	conferir(filhos[0].dormindo and filhos[0].estado in ["em_casa", "praca"], "Criança exausta também dorme de dia")
	passar(v, 90)
	conferir(mae.gravida_ate < 0.0 and r.moradores.size() == 19, "A mãe dormindo tem o bebê no tempo de sempre")
	passar(v, 380)
	conferir(filhos.all(func(m): return m.crianca), "Aos 9 min e 50 s, ainda crianças")
	passar(v, 20)
	conferir(filhos.all(func(m): return not m.crianca) and filhos.map(func(m): return m.nasceu) == nasceu, "Quem dormiu e quem não dormiu crescem juntos, aos 10 min")
	await soltar([v])

func testar_reza() -> void:
	var v = await ilha()
	var r = v.rotinas
	var m = r.moradores[3]
	for noite in [false, true]:
		m.esperar()
		m.corpo.show()
		var q: Vector2i = r.perto(r.plano(v.get_node("Templo").position), 14.0)
		m.corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
		v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 1.0 if noite else v.ciclo.INICIO
		r.noite = noite
		r.rezar_perto(m)
		var rezou := false
		for i in 300:
			v._physics_process(0.1)
			rezou = rezou or m.estado == "rezar"
			if rezou or m.estado == "voltar":
				break
		conferir(rezou != noite and (not noite or m.estado == "voltar"), "Chegou ao templo de %s: %s" % ["noite" if noite else "dia", m.estado])
	await soltar([v])

func testar_save() -> void:
	var v = await ilha()
	var r = v.rotinas
	var gente: Array = r.moradores
	acordado(gente[0], 700.0)
	acordado(gente[1], 1500.0)
	acordado(gente[2], Sono.EXAUSTO)
	gente[2].exausto = true
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 10.0
	for m in [gente[3], gente[4]]:
		m.esperar()
		acordado(m, 1000.0)
	gente[3].estado = "em_casa"
	gente[3].tempo = 5.0
	r.descansar_na_praca(gente[4])
	for m in [gente[3], gente[4]]:
		v.sono.deitar(m)
	v.ciclo.simulado += 40.0
	conferir(Arquivo.gravar(CAMINHO, Arquivo.capturar(v)), "Grava")
	var lido := Arquivo.ler(CAMINHO)
	var w = await ilha(0)
	conferir(not lido.is_empty() and Arquivo.restaurar(w, lido), "Abre")
	var igual := true
	for i in gente.size():
		var a = gente[i]
		var b = w.rotinas.moradores[i]
		igual = igual and perto_de(v.sono.cansaco(a), w.sono.cansaco(b)) and a.exausto == b.exausto and a.dormindo == b.dormindo and perto_de(a.vigor, b.vigor, 0.02)
	conferir(igual, "Todos com o mesmo cansaço, dormindo ou não")
	v.ciclo.simulado += 1000.0
	w.ciclo.simulado += 1000.0
	conferir(perto_de(w.sono.cansaco(w.rotinas.moradores[4]), 500.0) and perto_de(v.sono.cansaco(gente[4]), 500.0), "Salvar no meio do sono não muda até onde a praça descansa")
	for p in Arquivo.cidade_do_jogador(lido).pessoas:
		p.erase("sono")
	Arquivo.gravar(CAMINHO, lido)
	lido = Arquivo.ler(CAMINHO)
	conferir(not lido.is_empty() and Arquivo.restaurar(w, lido) and w.rotinas.moradores.all(func(m): return w.sono.cansaco(m) == 0.0 and not m.exausto), "Save de antes da 4E abre, com todos descansados")
	for ruim in [1, {}, {cansaco = -1.0, exausto = false}, {cansaco = 1651.0, exausto = false}, {cansaco = NAN, exausto = false}, {cansaco = 10, exausto = false}, {cansaco = 10.0, exausto = 1}, {cansaco = 10.0, exausto = false, cama = INF}, {cansaco = 10.0, exausto = false, cama = 20.0}]:
		var d := Arquivo.capturar(v)
		Arquivo.cidade_do_jogador(d).pessoas[2].sono = ruim
		Arquivo.gravar(CAMINHO, d)
		conferir(Arquivo.ler(CAMINHO).is_empty(), "Recusa %s" % [ruim])
	await soltar([v, w])
