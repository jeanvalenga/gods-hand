extends SceneTree

# 4C · Casais: reprodutor pela mão, par, moradia do casal, gravidez e cama guardada, parentesco, viúvo, crianças sem
# reza, criança secreta, aviso de crescimento, o + do mural, save novo e save de antes.
# godot --headless --path godot --script res://tests/casais_test.gd [-- testar_caso]
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Oficios = preload("res://oficios.gd")
const DT := 0.1
const CASOS := ["testar_comeco", "testar_soltar", "testar_parentesco", "testar_dois_e_duas", "testar_viuvo", "testar_camas", "testar_irmaos", "testar_dois_casais", "testar_lotacao",
	"testar_descanso", "testar_separados", "testar_sem_teto", "testar_teto_de_gente", "testar_vitoria", "testar_save_do_descanso",
	"testar_criancas_nao_rezam", "testar_secreta", "testar_secreta_na_vida", "testar_secreta_familia", "testar_secreta_espera", "testar_avisos",
	"testar_mais", "testar_save"]
var sucesso := true
var casos := 0

func _initialize() -> void:
	preload("res://animo.gd").ligado = false # Aqui o ritmo é medido: a vila fica no neutro.
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	executar.call_deferred()

func conferir(condicao: bool, nome: String) -> void:
	print(nome, " ", condicao)
	sucesso = sucesso and condicao

func ilha(gente := 16) -> Node3D:
	seed(4343)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.mata.frutas.clear() # Sem frutas: aqui a comida e quem trabalha são só os do teste.
	v.celeiros.consumindo = false
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	while v.rotinas.moradores.size() < gente:
		var m = v.rotinas.nascer(v.rotinas.casa_com_vaga())
		v.acomodar(m.corpo, m.corpo.position)
	if gente > 0:
		v.familias.repartir()
	return v

func fim(v) -> void:
	casos += 1
	v.queue_free()
	await process_frame

# A vila andando de verdade.
func andar(v, segundos: float) -> void:
	for i in roundi(segundos / DT):
		v._physics_process(DT)

# Só o tempo e as conferências da família, a cada 5 s: rápido, para o que leva muitos minutos.
func passar(v, segundos: float, pronto := Callable()) -> bool:
	for i in roundi(segundos / 5.0):
		if pronto.is_valid() and pronto.call():
			return true
		v.ciclo.simulado += 5.0
		v.familias.conferir()
	return pronto.is_valid() and pronto.call()

func matar(v, m) -> void:
	v.pousar(m.corpo, null, Vector3.ZERO)

func so_estes(v, gente: Array) -> void:
	for m in v.rotinas.moradores.duplicate():
		if m not in gente:
			v.rotinas.moradores.erase(m)
			v.caixas.erase(m.corpo)
			m.corpo.queue_free()

# n homens e k mulheres adultos, sem parentesco, livres.
func gente(v, homens: int, mulheres: int) -> Array:
	so_estes(v, v.rotinas.moradores.slice(0, homens + mulheres))
	for i in homens + mulheres:
		v.familias.definir(v.rotinas.moradores[i], i >= homens, v.familias.INFANCIA + 400.0)
		v.oficios.dar(v.rotinas.moradores[i], "")
	return v.rotinas.moradores.duplicate()

func morar(v, m, casa: Node3D) -> void:
	m.casa = v.construcao.ponto_de_uso(casa, "entrada")
	m.filho = false

func casa_nova(v) -> Node3D:
	var c = v.construcao
	Pronta.estoque(v).madeira = 60
	c.selecionar("Casa")
	for raio in range(14, 110, 3):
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
				return o.modelo
	c.cancelar()
	return null

func criancas(v) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.crianca)

func gravidas(v) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.gravida_ate >= 0.0)

func reprodutores(v) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.oficio == Oficios.REPRODUTOR)

func no_limite(v) -> bool:
	return v.construcao.casas_em_ordem().all(func(p): return v.rotinas.ocupacao(p) <= v.rotinas.vagas_de(p))

func pares_certos(v) -> bool:
	return v.rotinas.moradores.all(func(m): return m.par == null or (m.par.par == m and m.par.mulher != m.mulher and not m.crianca and not v.familias.parentes(m, m.par)))

# Põe os dois na mesma casa, já depois do minuto de formar.
func casal(v, a, b, casa: Node3D) -> void:
	v.oficios.dar(a, Oficios.REPRODUTOR)
	v.familias.formar(a, b)
	for m in [a, b]:
		morar(v, m, casa)
		m.pronto_em = 0.0

# --- Da partida nova ao segundo filho ----------------------------------------------------------------

func testar_comeco() -> void:
	var v = await ilha()
	var f = v.familias
	v.oficios.repartir()
	conferir(v.oficios.contar() == {"": 4, "agricultor": 3, "lenhador": 3, "construtor": 3, "pedreiro": 1, "reprodutor": 2}, "Partida nova: 3 de cada, 1 pedreiro, 2 reprodutores e 4 livres")
	var ids := {}
	for m in v.rotinas.moradores:
		ids[m.id] = true
	conferir(ids.size() == 16 and 0 not in ids, "Cada pessoa tem um número só dela")
	andar(v, 30.0)
	var reps := reprodutores(v)
	conferir(reps.all(func(m): return m.par != null and m.par.oficio != Oficios.REPRODUTOR) and reps[0].par != reps[1].par and pares_certos(v), "Os dois reprodutores acham pares diferentes, que não são reprodutores")
	conferir(reps.all(func(m): return f.juntos(m)) and no_limite(v), "E cada casal mora junto")
	conferir(gravidas(v).is_empty(), "Antes de 1 min, nenhuma gravidez")
	var trabalhou := false
	for i in 500:
		v._physics_process(DT)
		trabalhou = trabalhou or reps.any(func(m): return not m.obra.is_empty() or m.fonte != null or m.campo != null)
	var gr := gravidas(v)
	conferir(gr.size() == 2 and gr.all(func(m): return m.pai_do_bebe == m.par.id), "Com 1 min, as duas mulheres engravidam")
	conferir(not trabalhou, "O reprodutor não pega serviço")
	conferir(reps.any(func(m): return v.rotinas.em_passeio(m) or m.estado in ["em_casa", "voltar", "templo", "rezar", "livre", "espera", "sair", "entrar"]), "Passeia ou fica em casa")
	conferir(v.rotinas.texto_ocupacao(gr[0].casa.get_parent()).contains("bebê em ~6 min"), "A dica da casa diz quando o bebê chega (%s)" % v.rotinas.texto_ocupacao(gr[0].casa.get_parent()))
	passar(v, 340.0)
	conferir(criancas(v).is_empty(), "Antes de 6 min de gravidez, ninguém nasce")
	passar(v, 30.0)
	conferir(criancas(v).size() == 2 and gravidas(v).is_empty(), "Com 6 min, dois bebês")
	conferir(criancas(v).all(func(b): return b.pais.size() == 2 and gr.any(func(m): return b.pais == [m.id, m.par.id] and b.casa == m.casa)), "Filhos dos dois, na casa deles")
	# Recuperação: 3 min, mais 1 pra formar de novo. O segundo nasce com o primeiro ainda pequeno.
	passar(v, 210.0)
	conferir(gravidas(v).is_empty(), "Nos 4 min seguintes, nenhuma gravidez nova")
	for i in 3:
		casa_nova(v)
	passar(v, 40.0)
	conferir(gravidas(v).size() == 2, "Depois deles, sim")
	passar(v, 375.0)
	conferir(criancas(v).size() == 4 and v.rotinas.moradores.size() == 20 and no_limite(v), "Dez minutos entre um filho e o outro, e ninguém cresceu ainda")
	conferir(gr.all(func(m): return criancas(v).filter(func(b): return m.id in b.pais and b.casa == m.casa).size() == 2), "Os dois irmãos pequenos na casa dos pais")
	passar(v, 600.0)
	conferir(v.rotinas.moradores.filter(func(m): return not m.crianca and not m.pais.is_empty()).size() == 2 and pares_certos(v), "Os primeiros viraram adultos")
	await fim(v)

# --- A mão -------------------------------------------------------------------------------------------

func soltar_parado(v, m, p: Vector3) -> void:
	m.corpo.show()
	v.segurado = m.corpo
	v.origem = m.corpo.position
	v.pose_original = m.corpo.transform
	v.na_mao = true
	v.historico.clear()
	for i in 2:
		v.amostrar(p)
		v.tempo += 0.02
	v.largar(p)

func previa(v, m, p: Vector3) -> String:
	v.segurado = m.corpo
	v.historico.clear()
	v.amostrar(p)
	var texto: String = v.oficios.previa(m.corpo, p)
	v.segurado = null
	v.historico.clear()
	return texto

# Um ponto da praça sem árvore, obra nem campo; todos longe dele.
func praca_livre(v) -> Vector3:
	var marco: Vector3 = v.oficios.marco.position
	for raio in [3.5, 4.5, 6.0]:
		for i in 12:
			var p = v.solo_em(marco + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12) * raio)
			if p != null and v.oficios.lugar_de(p).is_empty() and not v.fixos.any(func(f): return f.has_point(Vector2(p.x, p.z))):
				return p
	return Vector3.INF

func por(v, m, p: Vector3) -> void:
	m.esperar()
	m.corpo.position = p
	m.corpo.show()

func testar_soltar() -> void:
	var v = await ilha()
	var g := gente(v, 3, 3)
	var p := praca_livre(v)
	conferir(p.is_finite(), "Há um ponto livre na praça")
	for m in g:
		por(v, m, v.solo_em(p + Vector3(-9, 0, -9)))
	v.oficios.dar(g[3], Oficios.LENHADOR)
	por(v, g[3], p)
	v.alvo = p
	v.atualizar_camera()
	conferir(v.oficios.lugar_de(p).is_empty() and v.oficios.lugar_de(p, g[0]).get("pessoa") == g[3], "Com alguém na mão, em cima de outro adulto é um lugar")
	conferir(previa(v, g[0], p) == "Solte aqui: vira reprodutor  •  forma par com ela", "Prévia de um casal possível (%s)" % previa(v, g[0], p))
	soltar_parado(v, g[0], p)
	conferir(g[0].oficio == Oficios.REPRODUTOR and g[0].par == g[3] and g[3].oficio == Oficios.LENHADOR, "Solto nela: vira reprodutor, forma par, e ela segue lenhadora")
	# Mesmo sexo, já com par e parente: o ofício vale igual, e ele procura outro.
	por(v, g[0], v.solo_em(p + Vector3(-9, 0, -9)))
	conferir(previa(v, g[4], p) == "Solte aqui: vira reprodutora  •  procura outro par (mesmo sexo)", "Prévia no mesmo sexo (%s)" % previa(v, g[4], p))
	conferir("já tem um" in previa(v, g[1], p), "Prévia em quem já tem par (%s)" % previa(v, g[1], p))
	soltar_parado(v, g[4], p)
	conferir(g[4].oficio == Oficios.REPRODUTOR and g[4].par == null and g[0].par == g[3], "Solta em outra mulher: vira reprodutora do mesmo jeito, sem par ainda")
	por(v, g[4], v.solo_em(p + Vector3(-9, 0, -9)))
	v.voos.clear()
	v.familias.conferir()
	conferir(g[4].par != null and not g[4].par.mulher and pares_certos(v), "E acha um par sozinha")
	conferir("já tem par" in previa(v, g[0], p) and previa(v, g[0], p).begins_with("Já é reprodutor"), "Prévia de quem já é e já tem par")
	# Criança nunca é alvo; na mão, também não vira nada.
	por(v, g[3], v.solo_em(p + Vector3(-9, 0, -9)))
	var bebe = v.familias.nascer(g[0].casa.get_parent())
	por(v, bebe, p)
	conferir(v.oficios.lugar_de(p, g[2]).is_empty(), "Em cima de criança não é lugar")
	por(v, bebe, v.solo_em(p + Vector3(-9, 0, -9)))
	por(v, g[3], p)
	soltar_parado(v, bebe, p)
	conferir(bebe.oficio == "" and bebe.par == null, "Criança solta em cima de alguém continua criança")
	v.voos.clear()
	# O lugar de trabalho vence: numa obra há sempre gente embaixo da mão.
	Pronta.estoque(v).madeira = 60
	var c = v.construcao
	c.selecionar("Casa")
	var obra := {}
	for raio in range(14, 90, 3):
		for i in 24:
			var q = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if q == null or not obra.is_empty():
				continue
			c.atualizar(q)
			if c.valido:
				c.confirmar()
				obra = c.obras.back()
	c.cancelar()
	por(v, g[3], obra.alvo)
	conferir(v.oficios.lugar_de(obra.alvo, g[2]).oficio == Oficios.CONSTRUTOR, "Na obra, com alguém embaixo: construtor")
	# Arremessado em cima de alguém: nada.
	por(v, g[3], p)
	v.segurado = g[2].corpo
	v.origem = p
	v.pose_original = g[2].corpo.transform
	v.na_mao = true
	v.historico.clear()
	for k in [-4.0, -2.0]:
		v.amostrar(p + Vector3(k, 0, 0))
		v.tempo += 0.02
	v.largar(p)
	conferir(g[2].oficio == "", "Arremessar em cima de alguém não muda ofício")
	v.voos.clear()
	# Trocar de ofício não desfaz o casal nem a gravidez, mas não começa outra.
	casal(v, g[0], g[3], v.construcao.casas_em_ordem()[0])
	so_estes(v, [g[0], g[3]])
	v.familias.engravidar()
	conferir(g[3].gravida_ate > 0.0, "O casal engravida")
	v.oficios.dar(g[0], Oficios.CONSTRUTOR)
	conferir(g[0].par == g[3] and g[3].gravida_ate > 0.0, "Trocar o ofício mantém o par e a gravidez")
	passar(v, 365.0)
	conferir(criancas(v).size() == 1, "O bebê nasce")
	passar(v, 900.0)
	conferir(gravidas(v).is_empty() and v.rotinas.moradores.size() == 3, "Sem reprodutor no casal, não vem outro")
	v.oficios.dar(g[3], Oficios.REPRODUTOR)
	passar(v, 10.0)
	conferir(gravidas(v).size() == 1, "Basta um dos dois ser reprodutor")
	await fim(v)

# --- Parentesco --------------------------------------------------------------------------------------

func testar_parentesco() -> void:
	var v = await ilha()
	var f = v.familias
	var g := gente(v, 4, 2)
	var ids := func(m): return m.id
	g[1].pais.assign([g[0].id, g[4].id])
	g[5].pais.assign([g[0].id, 999])
	conferir(f.parentes(g[0], g[1]) and f.parentes(g[1], g[0]) and f.parentes(g[4], g[1]), "Pai, mãe e filho são parentes nos dois sentidos")
	conferir(f.parentes(g[1], g[5]), "Irmãos só por parte de pai também")
	conferir(not f.parentes(g[2], g[5]) and not f.parentes(g[2], g[3]) and not f.parentes(g[0], g[4]), "Sem pai em comum, não; fundadores entre si, não")
	conferir(f.impedimento(g[1], g[5]) == "PARENTE" and f.impedimento(g[2], g[5]) == "", "Irmão não forma casal, estranho sim")
	# Só parentes à volta: o reprodutor não acha par, mesmo morando em casas diferentes.
	so_estes(v, [g[0], g[1], g[5]])
	var casas: Array = v.construcao.casas_em_ordem()
	for i in 3:
		morar(v, [g[0], g[1], g[5]][i], casas[i])
	v.oficios.dar(g[5], Oficios.REPRODUTOR)
	passar(v, 60.0)
	conferir(g[5].par == null, "Pai e irmão em outra casa continuam parentes")
	# O pai morreu: os irmãos continuam irmãos. E o save guarda isso.
	matar(v, g[0])
	passar(v, 60.0)
	var d: Dictionary = Arquivo.capturar(v)
	var w = await ilha(0)
	conferir(Pronta.restaurar(w, d), "Abre")
	var a = w.rotinas.moradores[0]
	var b = w.rotinas.moradores[1]
	conferir(g[5].par == null and w.familias.parentes(a, b) and [a, b].map(ids) == [g[1], g[5]].map(ids), "Com o pai morto e depois de salvar, os irmãos ainda são irmãos")
	var novo = w.rotinas.nascer(w.construcao.casas_em_ordem()[0])
	conferir(novo.id > maxi(a.id, b.id) and novo.id > g[0].id, "Número de quem morreu não volta")
	w.queue_free()
	# Primos podem; uma vila inteira nunca junta parentes.
	conferir(pares_certos(v), "Nenhum casal de parentes")
	await fim(v)

# O 🟡 do GPTÉCO: duas mulheres numa casa e dois homens em outra.
func testar_dois_e_duas() -> void:
	var v = await ilha()
	var g := gente(v, 2, 2)
	var casas: Array = v.construcao.casas_em_ordem()
	for i in 4:
		morar(v, g[i], casas[0 if i < 2 else 1])
	andar(v, 60.0)
	conferir(gravidas(v).is_empty() and g.all(func(m): return m.par == null), "Sem reprodutor, ninguém forma casal")
	v.oficios.dar(g[0], Oficios.REPRODUTOR)
	andar(v, 90.0)
	conferir(g[0].par != null and v.familias.juntos(g[0]) and gravidas(v).size() == 1 and no_limite(v), "Um vira reprodutor: escolhe uma delas, moram juntos e ela engravida")
	# Todas as casas cheias de três: troca de lugar com quem mora com o outro.
	var w = await ilha(21)
	w.construcao.fichas["Casa"].vagas = 3
	var r = w.rotinas
	w.familias.repartir()
	casas = w.construcao.casas_em_ordem()
	for i in 21:
		morar(w, r.moradores[i], casas[i / 3])
		w.familias.definir(r.moradores[i], (i / 3) % 2 == 0, v.familias.INFANCIA + 400.0)
	w.oficios.dar(r.moradores[0], Oficios.REPRODUTOR)
	w.familias.conferir()
	w.familias.conferir()
	conferir(w.familias.juntos(r.moradores[0]) and no_limite(w), "Com as casas cheias, os dois trocam de lugar com alguém")
	passar(w, 90.0)
	conferir(gravidas(w).size() == 1 and w.familias.camas_livres() < 0, "Sem cama na vila, engravida mesmo assim")
	casa_nova(w)
	passar(w, 30.0)
	conferir(w.familias.camas_livres() >= 0 and no_limite(w), "Casa nova: volta a ter cama")
	w.queue_free()
	await fim(v)

func testar_viuvo() -> void:
	var v = await ilha()
	var g := gente(v, 2, 2)
	var casas: Array = v.construcao.casas_em_ordem()
	casal(v, g[0], g[2], casas[0])
	morar(v, g[1], casas[1])
	morar(v, g[3], casas[2])
	v.oficios.dar(g[1], Oficios.LENHADOR)
	v.familias.engravidar()
	conferir(g[2].gravida_ate > 0.0 and v.familias.camas_livres() == 30, "Grávida, com a cama guardada")
	matar(v, g[2])
	conferir(g[0].oficio == Oficios.REPRODUTOR and g[0].par == null and v.familias.camas_livres() == 32, "Ela cai no mar: a gravidez acaba, a cama volta, ele continua reprodutor")
	conferir("luto" in v.oficios.nome(Oficios.NOMES, g[0].oficio, g[0]) + v.familias.texto_do_par(g[0]), "A dica diz que está de luto")
	passar(v, 110.0)
	conferir(g[0].par == null, "Menos de 2 min de luto: sem par")
	passar(v, 20.0)
	conferir(g[0].par == g[3], "Depois, forma outro casal")
	passar(v, 90.0)
	conferir(g[3].gravida_ate > 0.0, "Que engravida")
	# O pai morre: a gravidez continua, e o bebê é filho dele.
	var pai: int = g[0].id
	matar(v, g[0])
	conferir(g[3].gravida_ate > 0.0 and g[3].luto_ate > 0.0, "O pai cai no mar: a gravidez continua")
	passar(v, 365.0)
	conferir(criancas(v).size() == 1 and criancas(v)[0].pais == [g[3].id, pai] and criancas(v)[0].casa == g[3].casa, "O bebê nasce com a mãe e guarda quem era o pai")
	await fim(v)

# Casa cheia: o filho que nasceu longe troca de lugar com um adulto avulso que mora com os pais dele.
func testar_irmaos() -> void:
	var v = await ilha(16)
	var f = v.familias
	var r = v.rotinas
	conferir(v.construcao.fichas["Casa"].vagas == 5 and v.construcao.fichas["Casa"].custo == Vector2i(10, 0), "Casa: 5 vagas por 10 madeiras")
	var g := gente(v, 5, 4)
	var casas: Array = v.construcao.casas_em_ordem()
	for x in casas.slice(2):
		v.construcao.demolicao.demolir({predio = x, obra = v.construcao.demolicao.obra_de(x)})
	# Pais (0 e 5), dois avulsos e o caçula numa; quatro adultos na outra, com o mais velho.
	casal(v, g[0], g[5], casas[0])
	f.esperar_por(g[5], 9000.0)
	for i in [1, 2]:
		morar(v, g[i], casas[0])
	for m in [g[3], g[4], g[6], g[7]]:
		morar(v, m, casas[1])
	r.moradores.erase(g[8])
	var filhos := []
	for casa in [casas[0], casas[1]]:
		var m = r.nascer(casa)
		f.definir(m, true, 0.0)
		m.pais.assign([g[5].id, g[0].id])
		filhos.append(m)
	conferir(r.ocupacoes().values() == [5, 5], "As duas casas cheias (%s)" % str(r.ocupacoes().values()))
	f.conferir()
	conferir(filhos.all(func(m): return m.casa == g[5].casa) and f.juntos(g[5]), "Os dois irmãos ficam com os pais")
	conferir(r.ocupacoes().values() == [5, 5] and r.sem_casa().is_empty() and no_limite(v), "E o avulso foi pra cama que era dela")
	var antes: Array = r.moradores.map(func(m): return m.casa)
	passar(v, 60.0)
	conferir(antes == r.moradores.map(func(m): return m.casa), "Depois disso ninguém fica trocando de casa")
	# Só pais e irmãos na casa: ninguém sai, o que sobra espera.
	for m in [g[1], g[2]]:
		if m.casa == g[5].casa:
			m.casa = null
			r.moradores.erase(m)
	while r.ocupacao(casas[0]) < 5:
		var m = r.nascer(casas[0])
		f.definir(m, true, 0.0)
		m.pais.assign([g[5].id, g[0].id])
	f.conferir()
	conferir(no_limite(v) and r.ocupacao(casas[0]) == 5, "Três filhos com os pais cabem na mesma casa")
	await fim(v)

# Dois casais com filhos na mesma casa: um deles vai com os filhos pra outra, e os avulsos de lá vêm pro lugar.
func testar_dois_casais() -> void:
	for caso in ["casa com vaga", "casa cheia", "sem outra casa"]:
		var v = await ilha(16)
		var f = v.familias
		var r = v.rotinas
		var g := gente(v, 5, 4)
		var casas: Array = v.construcao.casas_em_ordem()
		for x in casas.slice(1 if caso == "sem outra casa" else 2):
			v.construcao.demolicao.demolir({predio = x, obra = v.construcao.demolicao.obra_de(x)})
		casal(v, g[0], g[5], casas[0])
		casal(v, g[1], g[6], casas[0])
		for m in [g[5], g[6]]:
			f.esperar_por(m, 9000.0)
		var filha = r.nascer(casas[0])
		f.definir(filha, true, 0.0)
		filha.pais.assign([g[5].id, g[0].id])
		var fora := [g[2], g[3], g[4], g[7], g[8]]
		for m in fora:
			if caso == "sem outra casa" or (caso == "casa com vaga" and m not in [g[2], g[7]]):
				r.moradores.erase(m)
			else:
				morar(v, m, casas[1])
		f.conferir()
		if caso == "sem outra casa":
			conferir(r.moradores.all(func(m): return m.casa == g[0].casa), "%s: todos ficam onde estão" % caso)
		else:
			conferir(f.juntos(g[5]) and f.juntos(g[6]) and g[0].casa != g[1].casa and filha.casa == g[0].casa and no_limite(v) and r.sem_casa().is_empty(), "%s: um casal em cada, a filha com os pais dela" % caso)
			conferir(r.ocupacao(casas[0]) + r.ocupacao(casas[1]) == r.moradores.size(), "%s: ninguém perde a cama (%d e %d)" % [caso, r.ocupacao(casas[0]), r.ocupacao(casas[1])])
		var antes: Array = r.moradores.map(func(m): return m.casa)
		passar(v, 60.0)
		conferir(antes == r.moradores.map(func(m): return m.casa), "%s: e ninguém fica trocando de casa" % caso)
		v.queue_free()
		await process_frame
	casos += 1

# Vilas sorteadas, cheias ou quase, com grávidas: ninguém passa das vagas, perde a cama ou fica sem adulto, e todos sossegam
# (GPTÉCO, 27 dez: a reserva do bebê fazia três voltarem no lugar de dois).
func testar_lotacao() -> void:
	var v = await ilha(35)
	var f = v.familias
	var r = v.rotinas
	var casas: Array = v.construcao.casas_em_ordem()
	var todos: Array = r.moradores.duplicate()
	conferir(todos.size() == 35 and casas.size() == 7, "Sete casas pra 35")
	# O caso do achado: casal grávida sem filhos numa casa cheia com outro casal, e outra casa cheia de avulsos.
	limpar(v, todos)
	so_as_casas(v, casas, 2)
	r.moradores.assign(todos.slice(0, 10))
	for i in 10:
		f.definir(todos[i], i % 2 == 1, f.INFANCIA + 400.0)
		morar(v, todos[i], casas[0] if i < 5 else casas[1])
	for x in [0, 2]:
		casal(v, todos[x], todos[x + 1], casas[0])
		todos[x + 1].gravida_ate = f.agora() + 90000.0
	for i in 120:
		v.ciclo.simulado += 5.0
		f.volta += 1 # O rodízio de quem é visto primeiro, como em conferir_criancas.
		f.conferir_moradia()
	conferir(r.ocupacao(casas[0]) == 5 and r.ocupacao(casas[1]) == 5, "Duas casas de 5 cheias, com grávidas: seguem 5 e 5 (%d e %d)" % [r.ocupacao(casas[0]), r.ocupacao(casas[1])])
	var passou := 0
	var sem_cama := 0
	var sozinha := 0
	var inquietas := 0
	var divididas := 0
	seed(2712)
	for vez in 500:
		limpar(v, todos)
		var usados := 0
		var quantas := randi_range(2, 7)
		so_as_casas(v, casas, quantas)
		for casa in casas.slice(0, quantas):
			var cabem := 5 if randf() < 0.7 else randi_range(3, 4)
			var nesta := 0
			while nesta < cabem:
				var a = todos[usados]
				var com_par := cabem - nesta >= 2 and randf() < 0.6
				f.definir(a, false if com_par else randf() < 0.5, f.INFANCIA + 400.0)
				morar(v, a, casa)
				if com_par:
					var b = todos[usados + 1]
					f.definir(b, true, f.INFANCIA + 400.0)
					if randf() < 0.8:
						casal(v, a, b, casa)
					else:
						f.formar(a, b)
						morar(v, b, casa)
					if randf() < 0.5:
						b.gravida_ate = f.agora() + 90000.0
				nesta += 1 + int(com_par)
				usados += 1 + int(com_par)
		var gente_: Array = todos.slice(0, usados)
		r.moradores.assign(gente_)
		# Parte dos avulsos vira criança, de um casal qualquer, em casa que tenha adulto.
		var maes := gente_.filter(func(m): return m.mulher and m.par != null)
		for m in gente_:
			if not maes.is_empty() and m.par == null and randf() < 0.5 and gente_.any(func(x): return x != m and x.casa == m.casa and not x.crianca):
				var mae = maes.pick_random()
				f.definir(m, m.mulher, 0.0)
				m.pais.assign([mae.id, mae.par.id])
		var antes := casas_de_dois(v)
		var ruim := [0, 0, 0]
		for i in 60:
			v.ciclo.simulado += 5.0
			f.volta += 1
			f.conferir_moradia()
			ruim[0] += int(not no_limite(v))
			ruim[1] += int(not r.sem_casa().is_empty())
			ruim[2] += int(f.censo().values().any(func(l): return not l.criancas.is_empty() and l.adultos.is_empty()))
		passou += int(ruim[0] > 0)
		sem_cama += int(ruim[1] > 0)
		sozinha += int(ruim[2] > 0)
		divididas += int(casas_de_dois(v) < antes)
		var parado: Array = r.moradores.map(func(m): return m.casa)
		for i in 10:
			v.ciclo.simulado += 5.0
			f.conferir_moradia()
		inquietas += int(parado != r.moradores.map(func(m): return m.casa))
	conferir(passou == 0, "500 vilas sorteadas: nenhuma casa passa das vagas (%d)" % passou)
	conferir(sem_cama == 0 and sozinha == 0, "Ninguém perde a cama nem fica criança sem adulto (%d e %d)" % [sem_cama, sozinha])
	conferir(inquietas == 0, "E ninguém fica trocando de casa (%d)" % inquietas)
	conferir(divididas > 50, "Os casais continuam se separando quando dá (%d)" % divididas)
	so_as_casas(v, casas, 7)
	r.moradores.assign(todos)
	await fim(v)

# Só as primeiras contam como prontas.
func so_as_casas(v, casas: Array, quantas: int) -> void:
	for i in casas.size():
		if i < quantas:
			v.construcao.prontos[casas[i]] = "Casa"
		else:
			v.construcao.prontos.erase(casas[i])

func limpar(v, todos: Array) -> void:
	v.rotinas.moradores.assign(todos)
	for m in todos:
		m.par = null
		m.gravida_ate = -1.0
		m.luto_ate = -1.0
		m.pais.clear()
		m.oficio = ""
		m.casa = null
		m.filho = false
		m.estado = "livre"

func casas_de_dois(v) -> int:
	return v.familias.censo().values().filter(func(l): return l.adultos.filter(func(m): return m.mulher and v.familias.juntos(m) and v.familias.com_reprodutor(m)).size() > 1).size()

func testar_camas() -> void:
	var v = await ilha(21)
	v.construcao.fichas["Casa"].vagas = 3 # A conta das camas é a mesma com qualquer número.
	var r = v.rotinas
	var g: Array = r.moradores.duplicate()
	var casas: Array = v.construcao.casas_em_ordem()
	for i in 21:
		morar(v, g[i], casas[i / 3])
		v.familias.definir(g[i], i % 3 == 1, v.familias.INFANCIA + 400.0)
	# Sobra uma cama na vila, em casa de casal, e nascem dois.
	so_estes(v, g.filter(func(m): return m != g[2] and m != g[5]))
	casal(v, g[0], g[1], casas[0])
	casal(v, g[3], g[4], casas[1])
	var sem_teto = r.nascer(casas[2])
	sem_teto.casa = null
	v.familias.engravidar()
	conferir(gravidas(v).size() == 2 and v.familias.camas_livres() == -1, "Duas camas pra três: os dois casais engravidam")
	var dela: Node3D = gravidas(v)[0].casa.get_parent()
	r.realojar()
	conferir(sem_teto.casa == null and no_limite(v), "Quem está sem casa não fica com a cama de bebê nenhum")
	r.moradores.erase(sem_teto)
	conferir(not v.familias.cabe(dela, v.familias.censo()[dela]) and r.texto_populacao().contains("1"), "A cama guardada não é vaga")
	# A casa é demolida com ela grávida: o bebê nasce, com cama ou esperando uma na praça.
	var mae = gravidas(v)[0]
	v.construcao.demolicao.demolir({predio = dela, obra = v.construcao.demolicao.obra_de(dela)})
	passar(v, 440.0)
	conferir(mae.gravida_ate < 0.0 and criancas(v).size() >= 1 and criancas(v)[0].pais[0] == mae.id and no_limite(v), "Casa demolida: o parto acontece mesmo assim, sem passar do limite de casa nenhuma")
	for i in 3:
		casa_nova(v)
	r.realojar()
	andar(v, 30.0)
	conferir(r.moradores.all(func(m): return m.casa != null) and v.familias.juntos(mae) and criancas(v)[0].casa == mae.casa, "Com casa nova, a família mora junta de novo")
	await fim(v)

# --- Nascer sem casa (25 dez) ------------------------------------------------------------------------

# Cada filho faz a mãe descansar mais, com qualquer par.
func testar_descanso() -> void:
	var v = await ilha()
	var f = v.familias
	conferir(range(1, 9).map(func(n): return f.descanso(n) / 60.0) == [3.0, 5.0, 8.0, 12.0, 17.0, 23.0, 30.0, 38.0], "Descanso: 3, 5, 8, 12, 17, 23 e segue")
	var g := gente(v, 2, 1)
	casal(v, g[0], g[2], v.construcao.casas_em_ordem()[0])
	var partos := []
	var antes: int = 0
	for i in 55 * 12:
		passar(v, 5.0)
		if g[2].filhos > antes:
			antes = g[2].filhos
			partos.append(v.ciclo.simulado)
	var entre := []
	for k in range(1, partos.size()):
		entre.append(roundi((partos[k] - partos[k - 1]) / 60.0))
	conferir(entre.slice(0, 3) == [10, 12, 15], "Do primeiro ao quarto filho: 10, 12 e 15 min entre um parto e outro %s" % [entre])
	conferir("descansa" in f.texto_do_par(g[2]) and "descansa" in f.texto_do_par(g[0]), "A dica dos dois diz quanto falta (%s)" % f.texto_do_par(g[2]))
	# Outro marido não zera a conta dela.
	var falta: float = f.proxima_gravidez(g[2])
	matar(v, g[0])
	f.formar(g[1], g[2])
	conferir(g[2].filhos == partos.size() and is_equal_approx(g[2].pronto_em, falta), "Com outro par, o descanso dela continua o mesmo")
	# Nem quando já passou o simples e falta só o dobro de quem está sem casa.
	var h := gente(v, 2, 1)
	f.formar(h[0], h[2])
	for m in h:
		m.casa = null
	h[2].filhos = 5
	f.esperar_por(h[2], f.descanso(5) + f.FORMAR)
	v.ciclo.simulado += 19 * 60.0
	falta = f.proxima_gravidez(h[2])
	f.perder(h[0])
	f.formar(h[1], h[2])
	conferir(is_equal_approx(f.proxima_gravidez(h[2]), falta), "Sem casa e com par novo, o dobro continua (%.0f min)" % ((falta - v.ciclo.simulado) / 60.0))
	await fim(v)

# Em casas separadas ou sem casa: o descanso e o minuto de formar contam em dobro; a gravidez, não.
func testar_separados() -> void:
	var v = await ilha()
	var f = v.familias
	var g := gente(v, 1, 1)
	var casas: Array = v.construcao.casas_em_ordem()
	v.oficios.dar(g[0], Oficios.REPRODUTOR)
	f.formar(g[0], g[1])
	morar(v, g[0], casas[0])
	morar(v, g[1], casas[1])
	v.ciclo.simulado += 90.0
	f.engravidar()
	conferir(gravidas(v).is_empty() and "dobra" in f.texto_do_par(g[0]), "Casas separadas: 1 min e meio ainda não basta, e a dica explica (%s)" % f.texto_do_par(g[0]))
	v.ciclo.simulado += 31.0
	f.engravidar()
	conferir(gravidas(v) == [g[1]] and is_equal_approx(g[1].gravida_ate - v.ciclo.simulado, f.GRAVIDEZ), "Com 2 min, engravida; a gravidez dura os mesmos 6")
	f.dar_a_luz(g[1])
	for m in g:
		m.casa = null
	v.ciclo.simulado += 5 * 60.0
	conferir(not f.pronta_para_engravidar(g[1]), "Sem casa: 5 min depois do parto (4 bastariam em casa), ainda não")
	for m in g:
		morar(v, m, casas[2])
	conferir(f.pronta_para_engravidar(g[1]), "Ganharam casa: o dobro some na hora")
	for m in g:
		m.casa = null
	v.ciclo.simulado += 3 * 60.0 + 1.0
	conferir(f.pronta_para_engravidar(g[1]), "Sem casa: aos 8 min, sim")
	await fim(v)

# Vila cheia: nasce sem casa, perto da mãe, e nenhum aviso fala de cama nem de casa. Casa nova recolhe a família.
func testar_sem_teto() -> void:
	var v = await ilha(21)
	v.construcao.fichas["Casa"].vagas = 3
	var f = v.familias
	var r = v.rotinas
	var casas: Array = v.construcao.casas_em_ordem()
	for i in 21:
		morar(v, r.moradores[i], casas[i / 3])
		f.definir(r.moradores[i], i % 3 == 1, v.familias.INFANCIA + 400.0)
	casal(v, r.moradores[0], r.moradores[1], casas[0])
	var mae = r.moradores[1]
	passar(v, 30.0)
	r.atualizar_painel()
	conferir(mae.gravida_ate > 0.0 and f.camas_livres() < 0 and not f.falta_casa() and not r.aviso.visible, "Grávida sem cama livre: nenhum aviso (%s)" % r.aviso.text)
	passar(v, 340.0)
	conferir(criancas(v).size() == 1 and criancas(v)[0].casa == null and mae.casa != null and no_limite(v), "Nasce na hora, sem casa")
	conferir(criancas(v)[0].corpo.position.distance_to(r.frente_da_casa(mae)) < 6.0 or criancas(v)[0].corpo.position.distance_to(mae.corpo.position) < 6.0, "Perto da mãe")
	passar(v, 20.0)
	r.atualizar_painel()
	conferir(f.falta_casa() and not r.aviso.visible, "Gente sem casa: nenhum aviso na tela, só a árvore sabe (%s)" % r.aviso.text)
	# Os avisos de crescimento seguem a ordem deles com gente sem casa: antes, o de casa escondia todos.
	r.moradores[0].oficio = ""
	passar(v, 20.0)
	r.atualizar_painel()
	conferir(f.falta_casa() and r.aviso.visible and r.aviso.text == tr("NASCER_FALTA_REPRODUTOR"), "Sem casa e sem reprodutor: avisa o reprodutor (%s)" % r.aviso.text)
	r.moradores[0].oficio = Oficios.REPRODUTOR
	r.moradores[20].casa = null
	casa_nova(v)
	r.realojar()
	passar(v, 10.0)
	conferir(r.sem_casa().is_empty() and criancas(v)[0].casa != null and not f.falta_casa(), "Casa nova: todos com casa")
	conferir(f.censo()[criancas(v)[0].casa.get_parent()].adultos.size() > 0, "A criança mora com um adulto")
	# Sem casal possível entre os adultos, a casinha não aparece na árvore: denunciaria a criança secreta.
	for m in r.moradores:
		f.definir(m, false, v.familias.INFANCIA + 400.0)
		m.par = null
		m.gravida_ate = -1.0
	r.moradores[5].casa = null
	passar(v, 30.0)
	conferir(f.aviso == "" and not f.falta_casa() and r.sem_casa().size() == 1, "Só homens e um sem casa: tudo calado")
	r.sem_teto = 1
	r.atualizar_painel()
	conferir(tr("PAINEL_SEM_CASA") % 1 in r.painel.text, "O painel continua contando")
	# 300 sem casa: cada um no seu lugar.
	var de_verdade: Array = r.moradores.duplicate()
	var lugares: Array[Vector2] = []
	var separados := true
	for i in 300:
		var falso = preload("res://rotinas.gd").Morador.new()
		falso.corpo = de_verdade[0].corpo
		r.moradores.append(falso)
		var lugar: Vector3 = r.lugar_na_praca(falso)
		var q := Vector2(lugar.x, lugar.z)
		separados = separados and not lugares.any(func(u): return u.distance_to(q) < 1.49)
		lugares.append(q)
	r.moradores.assign(de_verdade)
	r.lugares_na_praca.clear()
	conferir(separados, "300 sem casa dormem em lugares separados em volta da praça")
	await fim(v)

func testar_teto_de_gente() -> void:
	var v = await ilha()
	var f = v.familias
	var g := gente(v, 2, 2)
	for k in 2:
		casal(v, g[k], g[k + 2], v.construcao.casas_em_ordem()[k])
	var falsos := []
	for i in f.MAXIMO_DE_GENTE - 5:
		var falso = preload("res://rotinas.gd").Morador.new()
		falso.crianca = true
		falsos.append(falso)
		v.rotinas.moradores.append(falso)
	f.engravidar()
	conferir(gravidas(v).size() == 1, "Com 999, engravida só uma: o teto escondido é 1000 (%d)" % gravidas(v).size())
	v.rotinas.moradores.assign(g)
	f.engravidar()
	conferir(gravidas(v).size() == 2, "Longe do teto, as duas")
	await fim(v)

# 40 moradores e 80% com casa, com as duas partes no objetivo.
func testar_vitoria() -> void:
	var j = preload("res://partida.tscn").instantiate()
	j.caminho = "user://vitoria-%d.save" % Time.get_ticks_usec()
	root.add_child(j)
	j.set_physics_process(false)
	await physics_frame
	await physics_frame
	var v = j.vila
	v.set_physics_process(false)
	j.abrir()
	j.comecar()
	v.som.button_pressed = true
	var r = v.rotinas
	r.preparar_mapa()
	var mais_um := func(): r.registrar(v.criar_aldeao(Pronta.armazem(v).position), null)
	while r.moradores.size() < 39:
		mais_um.call()
	var com := func(n: int):
		var entrada: Node3D = v.construcao.ponto_de_uso(v.construcao.casas_em_ordem()[0], "entrada")
		for i in r.moradores.size():
			r.moradores[i].casa = entrada if i < n else null
	com.call(39)
	j.atualizar_hud()
	conferir(j.nivel == 1 and "39/40" in r.porte and "100%/80%" in r.porte, "39 com casa: Vila, e o objetivo mostra as duas partes (%s)" % r.porte)
	mais_um.call()
	com.call(31)
	j.atualizar_hud()
	conferir(j.nivel == 1 and "40/40" in r.porte and "77%/80%" in r.porte, "40 moradores e 31 com casa: ainda Vila (%s)" % r.porte)
	com.call(32)
	j.atualizar_hud()
	conferir(j.nivel == 2 and j.titulo.text == tr("VITORIA_TITULO"), "32 de 40 com casa: vira Cidade")
	com.call(5)
	j.atualizar_hud()
	conferir(j.nivel == 2 and tr("NIVEL_CIDADE") in r.porte, "Depois não volta atrás (%s)" % r.porte)
	paused = false
	Engine.time_scale = 1.0
	if FileAccess.file_exists(j.caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(j.caminho))
	j.queue_free()
	await process_frame
	casos += 1

# Descanso em dobro e número de filhos sobrevivem ao save.
func testar_save_do_descanso() -> void:
	var v = await ilha()
	var f = v.familias
	var g := gente(v, 1, 2)
	casal(v, g[0], g[1], v.construcao.casas_em_ordem()[0])
	for i in 2:
		g[1].pai_do_bebe = g[0].id
		f.dar_a_luz(g[1])
	for m in [g[0], g[1]]:
		m.casa = null
	# 7 min depois do parto: em casa já podia (5 + 1); sem casa falta até os 12.
	v.ciclo.simulado += 7 * 60.0
	var d := Arquivo.capturar(v)
	var w = await ilha(0)
	conferir(Pronta.restaurar(w, d) and retrato(w).map(func(x): return x.slice(0, 8)) == retrato(v).map(func(x): return x.slice(0, 8)), "Descanso, dobro e filhos iguais ao abrir")
	var mae = w.rotinas.moradores[1]
	var pai = w.rotinas.moradores[0]
	mae.casa = null
	pai.casa = null
	w.ciclo.simulado += 4 * 60.0
	conferir(mae.filhos == 2 and not w.familias.pronta_para_engravidar(mae), "Aos 11 min, sem casa, ainda não")
	w.ciclo.simulado += 61.0
	conferir(w.familias.pronta_para_engravidar(mae), "Aos 12, sim")
	w.queue_free()
	await fim(v)

func testar_criancas_nao_rezam() -> void:
	var v = await ilha()
	var g := gente(v, 1, 1)
	var ninguem: Array[int] = []
	for i in 10:
		v.familias.nascer(v.construcao.casas_em_ordem()[i % 6] if i > 5 else g[0].casa.get_parent())
		if criancas(v).size() < i + 1:
			v.familias.nascer(null, ninguem, null, g[0].corpo.position)
	var pequenos := criancas(v)
	conferir(pequenos.size() == 10 and pequenos.all(func(m): return not v.rotinas.rezar_perto(m)), "Pedir pra criança rezar: não vai")
	var rezou := false
	var brincou := false
	# Passa pelas três portas: decidir, acordar em casa e levantar da praça.
	for i in 3000:
		if i % 40 == 0:
			for k in pequenos.size():
				var m = pequenos[k]
				if m.estado in ["em_casa", "praca"]:
					m.tempo = 0.0
				elif k % 3 == 0:
					m.esperar()
					m.tempo = 0.0
					m.viagens = 5
		v._physics_process(DT)
		rezou = rezou or pequenos.any(func(m): return m.estado in ["templo", "rezar"] or m.depois_de_sair.get("estado", "") == "templo")
		brincou = brincou or pequenos.any(func(m): return v.rotinas.em_passeio(m))
	conferir(not rezou and brincou, "Em 5 min, criança nenhuma reza, e elas passeiam")
	conferir(v.deus.ATOS.arremesso_crianca <= 3 * v.deus.ATOS.arremesso and v.deus.ATOS.mar_crianca < v.deus.ATOS.mar, "Arremessar criança pesa mais que adulto")
	await fim(v)

# --- Criança secreta ---------------------------------------------------------------------------------

# Tudo o que a interface mostra e que não pode denunciar a criança.
func pistas(v) -> Array:
	v.rotinas.atualizar_painel()
	return [v.familias.aviso, v.familias.recado, v.rotinas.aviso.visible, v.rotinas.recado.visible]

func testar_secreta() -> void:
	var v = await ilha()
	var f = v.familias
	var g := gente(v, 5, 0)
	for m in g:
		v.oficios.dar(m, Oficios.LENHADOR)
	conferir(not f.tem_saida(), "Cinco homens: não há casal possível nem trocando de ofício")
	passar(v, 175.0)
	conferir(criancas(v).is_empty(), "Antes de 3 min, nada")
	var antes := pistas(v)
	passar(v, 35.0)
	var filha = criancas(v)[0] if not criancas(v).is_empty() else null
	conferir(filha != null and criancas(v).size() == 1, "Com 3 min, uma criança")
	conferir(filha.mulher and filha.pais.size() == 1 and g.any(func(m): return not f.parentes(m, filha)), "Menina, filha de um deles, e outro pode ser par dela")
	conferir(pistas(v) == antes and antes == ["", "", false, false], "Nenhum aviso, recado ou caixa na tela %s" % [pistas(v)])
	conferir("secret" not in v.rotinas.texto_ocupacao(filha.casa.get_parent()).to_lower() and v.rotinas.texto_ocupacao(filha.casa.get_parent()).ends_with("•  1 criança"), "A casa mostra só uma criança, como qualquer outra")
	passar(v, 500.0)
	conferir(v.rotinas.moradores.size() == 6, "Enquanto ela cresce, não vem outra")
	# Ela morre logo: espera o intervalo inteiro.
	var w = await ilha()
	gente(w, 4, 0)
	passar(w, 215.0)
	var nasceu: float = w.ciclo.simulado
	matar(w, criancas(w)[0])
	passar(w, 60.0)
	conferir(criancas(w).is_empty(), "Perdeu a criança: a próxima não vem na hora")
	passar(w, 400.0, func(): return not criancas(w).is_empty())
	conferir(criancas(w).size() == 1 and w.ciclo.simulado - nasceu >= 270.0, "Vem depois do intervalo (%.0f s)" % (w.ciclo.simulado - nasceu))
	w.queue_free()
	# Salvar e abrir no meio da espera não zera nem adianta.
	w = await ilha()
	gente(w, 4, 0)
	passar(w, 120.0)
	var d: Dictionary = Arquivo.capturar(w)
	var x = await ilha(0)
	Pronta.restaurar(x, d)
	passar(x, 60.0)
	conferir(criancas(x).is_empty(), "Aberto com 2 min de espera: 1 min depois ainda não")
	passar(x, 45.0)
	conferir(criancas(x).size() == 1, "Mas logo em seguida sim: a espera foi salva")
	x.queue_free()
	w.queue_free()
	await fim(v)

# Do bloqueio até a vila voltar a crescer sozinha, com o jogador só dando o ofício.
func testar_secreta_na_vida() -> void:
	for semente in 4:
		var v = await ilha()
		seed(100 + semente)
		var g := gente(v, 3 if semente % 2 == 0 else 0, 0 if semente % 2 == 0 else 3)
		passar(v, 215.0 + v.familias.INFANCIA + 10.0)
		var jovem = v.rotinas.moradores.filter(func(m): return m not in g)[0]
		v.oficios.dar(jovem, Oficios.REPRODUTOR)
		passar(v, 480.0)
		conferir(not jovem.crianca and jovem.par in g and criancas(v).size() == 1 and pares_certos(v), "Semente %d: ela cresce, forma casal com quem não é da família e nasce um bebê normal" % semente)
		v.queue_free()
		await process_frame
	casos += 1

func testar_secreta_familia() -> void:
	# Pai e filho: a criança não pode ser de nenhum dos dois.
	var v = await ilha()
	var f = v.familias
	var g := gente(v, 2, 0)
	g[1].pais.assign([g[0].id])
	passar(v, 215.0)
	conferir(criancas(v).size() == 1 and criancas(v)[0].mulher and criancas(v)[0].pais.is_empty() and f.tem_saida(), "Só pai e filho: menina sem parentesco com eles")
	# Um adulto só: a primeira é filha dele; a segunda, de fora, forma casal com ela.
	g = gente(v, 1, 0)
	f.sem_saida_desde = -1.0
	f.proxima_secreta = 0.0
	passar(v, 215.0)
	var primeira = criancas(v)[0]
	conferir(criancas(v).size() == 1 and primeira.pais == [g[0].id] and not f.tem_saida(), "Um homem sozinho: a primeira é filha dele")
	passar(v, 400.0, func(): return criancas(v).size() == 2)
	var segundo = criancas(v).back()
	conferir(criancas(v).size() == 2 and segundo.mulher != primeira.mulher and not f.parentes(primeira, segundo) and f.tem_saida(), "O segundo, de outro sexo e sem parentesco, pode ser par dela")
	passar(v, 600.0)
	conferir(v.rotinas.moradores.size() == 3, "E para por aí")
	# Só crianças: sem adulto não nasce ninguém (refugiados são da 4F).
	so_estes(v, [v.rotinas.moradores[1]])
	f.definir(v.rotinas.moradores[0], true, 0.0)
	f.sem_saida_desde = -1.0
	f.proxima_secreta = 0.0
	passar(v, 400.0)
	conferir(v.rotinas.moradores.size() == 1, "Sem adulto nenhum, a criança secreta não vem")
	# Casas cheias: nasce mesmo assim e espera casa.
	await fim(v)

# Tudo que o jogador resolve sozinho não dispara.
func testar_secreta_espera() -> void:
	for caso in ["sem reprodutor", "sem comida", "sem casa", "crescendo", "grávida"]:
		var v = await ilha()
		var g := gente(v, 3, 1)
		match caso:
			"sem comida":
				# Só homens, mas a vila sem comida: espera o jogador produzir.
				so_estes(v, g.slice(0, 3))
				v.celeiros.saldo(Pronta.celeiro(v)).quantidade = 0
			"sem casa":
				var casas: Array = v.construcao.casas_em_ordem()
				for casa in casas:
					if casa != casas[0]:
						v.construcao.demolicao.demolir({predio = casa, obra = v.construcao.demolicao.obra_de(casa)})
			"crescendo":
				v.familias.definir(g[3], true, 0.0)
			"grávida":
				# O único casal: ele morre com ela grávida e os outros são filhos dela.
				casal(v, g[0], g[3], v.construcao.casas_em_ordem()[0])
				v.familias.engravidar()
				matar(v, g[0])
				for k in [1, 2]:
					g[k].pais.assign([g[3].id])
				passar(v, 300.0)
				conferir(v.rotinas.moradores.size() == 3 and v.familias.sem_saida_desde < 0.0, "Com uma gravidez, espera o bebê")
				v.queue_free()
				await process_frame
				continue
		var antes: int = v.rotinas.moradores.size()
		passar(v, 560.0)
		conferir(v.rotinas.moradores.size() == antes, "Vila %s: a criança secreta não vem" % caso)
		if caso == "sem comida":
			v.celeiros.saldo(Pronta.celeiro(v)).quantidade = 60
			passar(v, 35.0)
			conferir(criancas(v).size() == 1, "Voltou a comida, vem")
		v.queue_free()
		await process_frame
	casos += 1

# --- Interface ---------------------------------------------------------------------------------------

func testar_avisos() -> void:
	var v = await ilha()
	var f = v.familias
	var r = v.rotinas
	var g := gente(v, 6, 6)
	conferir(tr("NASCER_FALTA_REPRODUTOR") != "NASCER_FALTA_REPRODUTOR" and ["NASCER_DEVAGAR", "PAR_DESCANSO", "PAR_SEPARADOS"].all(func(k): return tr(k) != k), "Os avisos têm texto")
	passar(v, 10.0)
	conferir(f.aviso == "", "Sem reprodutor há pouco: ainda não avisa")
	passar(v, 15.0)
	r.atualizar_painel()
	conferir(r.aviso.visible and r.aviso.text == tr("NASCER_FALTA_REPRODUTOR"), "Nenhum reprodutor: avisa e diz como (%s)" % r.aviso.text)
	v.celeiros.saldo(Pronta.celeiro(v)).quantidade = 0
	f.conferir()
	r.atualizar_painel()
	conferir(not r.aviso.visible, "Sem comida, o de crescimento cala")
	v.celeiros.saldo(Pronta.celeiro(v)).quantidade = 200
	v.oficios.dar(g[0], Oficios.REPRODUTOR)
	passar(v, 30.0)
	r.atualizar_painel()
	conferir(f.aviso == "" and not r.aviso.visible, "Com um, o aviso some; antes do primeiro bebê não reclama do ritmo")
	passar(v, 440.0)
	var visto := 0
	for i in 60:
		passar(v, 5.0)
		visto += int(f.aviso == "NASCER_DEVAGAR")
	conferir(criancas(v).size() == 1 and visto > 0 and visto <= 9, "Depois do primeiro bebê, um reprodutor pra 12 adultos: avisa por uns segundos, não o tempo todo (%d de 60)" % visto)
	for k in [1, 2]:
		v.oficios.dar(g[k], Oficios.REPRODUTOR)
	passar(v, 60.0)
	conferir(f.causa == "DEVAGAR", "Com 3 pra 12, ainda é pouco")
	v.oficios.dar(g[3], Oficios.REPRODUTOR)
	passar(v, 60.0)
	conferir(f.causa != "DEVAGAR", "Com 4 pra 12, um a cada três, não avisa")
	conferir("procurando" not in f.texto_do_par(g[1]) and f.texto_do_par(g[1]) == tr("PAR_COM"), "A dica do reprodutor diz que tem par")
	# Um reprodutor, e todas as mulheres já casadas com outros: diz o que falta. Dando o ofício a um casado, resolve.
	for k in 6:
		v.oficios.dar(g[k], "")
		g[k].par = null
		g[k + 6].par = null
	for k in range(1, 6):
		f.formar(g[k], g[k + 6])
	matar(v, g[6])
	v.oficios.dar(g[0], Oficios.REPRODUTOR)
	for m in v.rotinas.moradores:
		m.gravida_ate = -1.0
	for m in criancas(v):
		m.nasceu = v.ciclo.simulado
	passar(v, 30.0)
	conferir(g[0].par == null and f.aviso == "NASCER_FALTA_PAR" and tr(f.aviso) != f.aviso, "Reprodutor sem ninguém disponível: o aviso explica (%s)" % f.aviso)
	v.oficios.dar(g[1], Oficios.REPRODUTOR)
	passar(v, 10.0)
	conferir(f.causa != "PAR", "Um casado vira reprodutor: o aviso some")
	# Ilha que ainda não ensinou: nada.
	for m in g:
		v.oficios.dar(m, "")
	v.deus.aprendendo = true
	passar(v, 60.0)
	conferir(f.aviso == "", "Ilha que ainda não ensinou: sem aviso")
	await fim(v)

func testar_mais() -> void:
	var v = await ilha()
	var p = v.oficios.painel
	v.oficios.casa = v.oficios.marco
	var g := gente(v, 4, 4)
	p.abrir()
	v.oficios.mais(Oficios.REPRODUTOR)
	p.conferir()
	var reps := reprodutores(v)
	conferir(reps.size() == 1 and reps[0].par != null and p.numeros.reprodutor.text == "1", "O + cria um reprodutor já com par")
	conferir(p.dados.casais.text == "1" and p.dados.gravidas.text == "0", "O mural conta os casais e as grávidas")
	v.oficios.mais(Oficios.REPRODUTOR)
	conferir(reprodutores(v).size() == 2 and reprodutores(v).all(func(m): return m.par != null and m.par.oficio == "") and pares_certos(v), "O segundo + não gasta o par do primeiro")
	# Só sobram homens livres sem par possível.
	for m in g:
		if m.par == null and m.mulher:
			v.rotinas.moradores.erase(m)
	conferir(v.oficios.mais(Oficios.REPRODUTOR) == tr("OFICIOS_SEM_PAR") and reprodutores(v).size() == 2, "Sem par possível, não gasta ninguém e explica")
	for m in v.rotinas.moradores:
		if m.oficio == "":
			v.oficios.dar(m, Oficios.CONSTRUTOR)
	conferir(v.oficios.mais(Oficios.REPRODUTOR) == tr("OFICIOS_SEM_LIVRE"), "Sem livre, o texto de sempre")
	await fim(v)

# --- Save --------------------------------------------------------------------------------------------

func retrato(v) -> Array:
	var casas: Array = v.construcao.casas_em_ordem()
	var agora: float = v.ciclo.simulado
	return v.rotinas.moradores.map(func(m): return [m.id, Array(m.pais), m.par.id if m.par else 0, roundi(m.gravida_ate - agora) if m.gravida_ate >= 0.0 else -1,
		m.pai_do_bebe if m.gravida_ate >= 0.0 else 0, roundi(m.pronto_em - agora) if m.pronto_em + m.espera > agora else 0, roundi(m.espera) if m.pronto_em + m.espera > agora else 0, m.filhos if m.mulher else 0, roundi(maxf(-1.0, m.luto_ate - agora)), casas.find(m.casa.get_parent()) if m.casa else -1, m.oficio, m.crianca])

func testar_save() -> void:
	var v = await ilha()
	v.oficios.repartir()
	andar(v, 100.0)
	# A grávida cai no mar: ele fica de luto.
	var viuvo = gravidas(v)[0].par
	matar(v, viuvo.par)
	passar(v, 100.0)
	var caminho := "user://casais-%d.save" % Time.get_ticks_usec()
	conferir(gravidas(v).size() == 1 and viuvo.luto_ate > v.ciclo.simulado and Arquivo.gravar(caminho, Arquivo.capturar(v)), "Grava com uma grávida e um viúvo de luto")
	var d := Arquivo.ler(caminho)
	conferir(not d.is_empty(), "Lê de volta")
	var w = await ilha(0)
	conferir(Pronta.restaurar(w, d) and retrato(w) == retrato(v), "Par, pais, gravidez, recuperação e luto iguais")
	conferir(w.familias.proximo == v.familias.proximo, "O próximo número também")
	passar(v, 280.0)
	passar(w, 280.0)
	conferir(criancas(w).size() == 1 and criancas(v).size() == 1 and criancas(w)[0].pais == criancas(v)[0].pais, "O bebê nasce na hora certa, dos mesmos pais")
	# Salvo logo depois do parto: não repete.
	var x = await ilha(0)
	Pronta.restaurar(x, Arquivo.capturar(w))
	passar(x, 20.0)
	conferir(criancas(x).size() == 1 and x.rotinas.moradores.size() == w.rotinas.moradores.size(), "Reabrir não repete o parto")
	x.queue_free()
	# Campo ruim não abre.
	for mudanca in [{id = 0}, {id = "a"}, {id = 2}, {pais = [1, 2, 3]}, {pais = ["a"]}, {par = -1}, {par = 1.5}, {gravidez = 3}, {gravidez = {falta = NAN, pai = 1}}, {gravidez = {falta = 10.0}}, {pronto = "x"}, {pronto = 1e9}, {espera = -1.0}, {espera = NAN}, {filhos = -1}, {filhos = 1.5}, {luto = INF}]:
		var ruim := d.duplicate(true)
		ruim.cidades[0].pessoas[0].merge(mudanca, true)
		Arquivo.gravar(caminho, ruim)
		conferir(Arquivo.ler(caminho).is_empty(), "Recusa pessoa com %s" % mudanca)
	for mudanca in [{familias = 3}, {familias = {}}, {familias = {proximo = 1, sem_saida = NAN, secreta = 0.0, saida = 0.0}}]:
		var ruim := d.duplicate(true)
		ruim.cidades[0].merge(mudanca, true)
		Arquivo.gravar(caminho, ruim)
		conferir(Arquivo.ler(caminho).is_empty(), "Recusa cidade com %s" % mudanca)
	# Par que não é dos dois lados: abre, sem o par.
	var torto := d.duplicate(true)
	for p in torto.cidades[0].pessoas:
		if p.has("par"):
			p.erase("par")
			break
	x = await ilha(0)
	conferir(Pronta.restaurar(x, torto) and pares_certos(x), "Par só de um lado: abre sem ele")
	x.queue_free()
	w.queue_free()
	DirAccess.remove_absolute(caminho)
	await fim(v)

func executar() -> void:
	var pedido := OS.get_cmdline_user_args()
	for caso in CASOS:
		if pedido.is_empty() or caso in pedido:
			await call(caso)
	conferir(casos == CASOS.size() or not pedido.is_empty(), "Todos os casos foram até o fim (%d)" % casos)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
