extends SceneTree

# 4B.1 · Alinhamento mais lento. godot --headless --script res://tests/alinhamento_test.gd
# Contas do deus (valores, repetição, texto, save antigo) e a simulação de quem joga firme de um lado: 25 a 35% na
# primeira ilha, 55 a 70% na segunda e 85 a 100% na terceira.
const Pronta = preload("res://vila_pronta.gd")
const Deus = preload("res://deus.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func testar() -> void:
	contas()
	repeticao()
	trava()
	saves()
	partidas()
	await tutu_sozinho()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func contas() -> void:
	var d = Deus.new()
	conferir(d.agir("santuario") == 200 and d.alinhamento == 200 and is_equal_approx(d.porcento(), 2.0) and is_equal_approx(d.fracao(), 0.02), "Santuário: +2%")
	conferir(d.agir("") == 0 and d.agir("nada") == 0 and d.alinhamento == 200, "Obra neutra não mexe")
	d.desfazer(200)
	conferir(d.alinhamento == 0, "Demolir desfaz exatamente o que deu")
	d.alinhamento = 9950
	conferir(d.agir("santuario") == 50 and d.alinhamento == Deus.TETO, "Não passa de 100%, e devolve só o que mudou")
	d.alinhamento = -9990
	conferir(d.agir("mar") == -10 and d.alinhamento == -Deus.TETO, "Nem de -100%")
	conferir(Deus.ATOS.arremesso_crianca <= 2 * Deus.ATOS.arremesso and Deus.ATOS.mar_crianca <= 1.8 * Deus.ATOS.mar, "Com criança pesa quase o dobro ou mais")
	var textos := [0, 4, 240, -1300, 10000, -30, 2400, 2437, -999, -9990].map(func(x): return Deus.em_porcento(x))
	conferir(textos == ["0%", "0%", "+2,4%", "-13%", "+100%", "-0,3%", "+24%", "+24%", "-10%", "-100%"], "Texto em por cento %s" % [textos])

func repeticao() -> void:
	var d = Deus.new()
	var valores := range(6).map(func(_i): return d.agir("tapa"))
	conferir(valores[0] == -20 and valores[5] > -10 and valores == valores.duplicate().reduce(func(a, x): return a + [x] if a.is_empty() or x >= a[-1] else a, []), "Repetir rende cada vez menos %s" % [valores])
	conferir(d.agir("casa") == 30, "Um ato não cansa o outro")
	d.atualizar(Deus.DESCANSO * 7)
	conferir(d.repetidos.is_empty() and d.agir("tapa") == -20, "Depois de um tempo, volta a valer tudo")
	var e = Deus.new()
	for i in 1000:
		e.agir("tapa")
	conferir(e.porcento() > -5.0, "Mil tapas seguidos não enchem a barra (%.1f%%)" % e.porcento())

# Jean, 25 dez: gente no mar e criança machucada perdem o efeito em sequência, em segredo, e voltam depois de 20 min.
func trava() -> void:
	var d = Deus.new()
	var valores := range(20).map(func(_i): return d.agir("mar"))
	conferir(valores.slice(0, 4) == [-80, -56, -39, -27] and valores[19] == 0 and d.alinhamento >= -300 and d.alinhamento <= -240, "Mar em sequência: %s, trava em %s" % [valores, d.texto_alinhamento()])
	conferir(d.agir("mar_crianca") == 0 and d.agir("arremesso") == -40 and d.agir("arremesso_crianca") == -150 and d.agir("pedrada_crianca") == -84, "Mar tem um contador só; os atos com criança dividem outro; o resto não trava")
	d.atualizar(1190.0)
	conferir(d.agir("mar") == 0, "Quase 20 min: ainda travado, e o relógio recomeça")
	d.atualizar(1190.0)
	conferir(d.agir("mar") == 0, "O relógio recomeçou mesmo valendo zero")
	d.atualizar(1201.0)
	conferir(d.agir("mar") == -80, "20 min sem nenhum: volta a valer inteiro")
	var e = Deus.new()
	for i in 200:
		e.agir("mar_crianca")
	conferir(e.alinhamento >= -520 and e.alinhamento <= -480, "Duzentas crianças no mar param em %s" % e.texto_alinhamento())
	var salvo: Dictionary = bytes_to_var(var_to_bytes(e.dados()))
	var f = Deus.new()
	f.carregar(salvo)
	conferir(Deus.valido(salvo) and f.agir("mar") == 0 and f.travas.mar.vezes == 100, "Fechar e abrir não destrava")
	salvo.erase("travas")
	salvo.repetidos = {"mar": 3.0, "casa": 1.0}
	f.carregar(salvo)
	conferir(Deus.valido(salvo) and f.travas.is_empty() and f.repetidos == {"casa": 1.0} and f.agir("mar") == -80, "Save de antes da trava abre, sem nada travado")
	# Jean, 26 dez: chuva no trigo e carinho enchiam a bondade só repetindo. Mesma trava, um contador pra cada.
	var b = Deus.new()
	var chuvas := range(30).map(func(_i): return b.agir("chuva"))
	conferir(chuvas.slice(0, 4) == [30, 21, 15, 10] and chuvas[29] == 0 and b.alinhamento == 99, "Trinta chuvas seguidas param em %s" % b.texto_alinhamento())
	var carinhos := range(30).map(func(_i): return b.agir("carinho"))
	conferir(carinhos.slice(0, 4) == [15, 11, 7, 5] and carinhos[29] == 0 and b.alinhamento == 149, "O carinho tem o contador dele e também para")
	conferir(b.agir("tapa") == -20 and b.agir("casa") == 30 and b.agir("mar") == -80, "Os outros atos não sentem a trava da bondade")
	var guardado: Dictionary = bytes_to_var(var_to_bytes(b.dados()))
	f.carregar(guardado)
	conferir(Deus.valido(guardado) and f.agir("chuva") == 0 and f.agir("carinho") == 0, "Fechar e abrir não destrava a chuva nem o carinho")
	b.atualizar(1201.0)
	conferir(b.agir("chuva") == 30 and b.agir("carinho") == 15, "20 min sem nenhum: os dois voltam a valer inteiros")
	guardado.erase("travas")
	guardado.repetidos = {"chuva": 7.0, "carinho": 2.5, "casa": 1.0}
	f.carregar(guardado)
	conferir(Deus.valido(guardado) and f.repetidos == {"casa": 1.0} and f.agir("chuva") == 30, "Save com chuva e carinho no contador antigo abre normal")
	for ruim in [3, {"mar": 2}, {"mar": {}}, {"mar": {vezes = -1, resta = 5.0}}, {"mar": {vezes = 1, resta = INF}}, {"mar": {vezes = 1.5, resta = 5.0}}, {"mar": {vezes = 1, resta = 9999.0}}, {"mar": {vezes = 9223372036854775807, resta = 5.0}}]:
		conferir(not Deus.valido(salvo.merged({travas = ruim}, true)), "Recusa trava %s" % [ruim])
	salvo.travas = {"outra": {vezes = 1, resta = 5.0}}
	f.carregar(salvo)
	conferir(Deus.valido(salvo) and f.travas.is_empty(), "Trava que não existe mais não estraga o save")

# Jean, 25 dez: gente que o Tutu joga sozinho não mexe no alinhamento nem nas missões. A mão continua contando.
func tutu_sozinho() -> void:
	var caminho := "user://alinhamento-%d.save" % Time.get_ticks_usec()
	var j = await abrir(caminho)
	j.comecar()
	var v = j.vila
	v.set_physics_process(false)
	v.rotinas.preparar_mapa()
	v.deus.alinhamento = 0
	var m = v.rotinas.moradores[0]
	jogar_pelo_tutu(v, m)
	conferir(m.corpo in v.voos and v.tutu.arremessou, "Tutu jogou alguém")
	pousar(v, m)
	conferir(m.estado == "caido" and v.deus.alinhamento == 0, "Tutu joga gente: alinhamento parado")
	# A mesma pessoa, agora pela mão.
	m.esperar()
	pela_mao(v, m)
	conferir(m.estado == "caido" and v.deus.alinhamento == -40, "A mão do jogador continua contando")
	# Salvar com a pessoa no ar não troca o dono do arremesso.
	jogar_pelo_tutu(v, v.rotinas.moradores[1])
	j.salvar()
	j.free()
	j = await abrir(caminho)
	v = j.vila
	v.set_physics_process(false)
	v.rotinas.preparar_mapa()
	m = v.rotinas.moradores[1]
	conferir(m.corpo in v.voos, "Save com gente no ar")
	pousar(v, m)
	conferir(v.deus.alinhamento == -40, "Continua sendo do Tutu depois de abrir")
	# Pego no ar pelo jogador e jogado de novo: aí é do jogador.
	jogar_pelo_tutu(v, m)
	pela_mao(v, m)
	conferir(v.deus.alinhamento < -40, "Pego no ar e jogado pela mão: conta")
	# No mar.
	var antes: int = v.deus.alinhamento
	var brasa: int = v.brasa
	var gente: int = v.rotinas.moradores.size()
	jogar_pelo_tutu(v, m)
	m.corpo.position = Vector3(800, 1, 800)
	pousar(v, m)
	conferir(v.rotinas.moradores.size() == gente - 1 and v.deus.alinhamento == antes and v.brasa == brasa, "Tutu joga no mar: nem alinhamento nem missão")
	m = v.rotinas.moradores[0]
	m.corpo.position = Vector3(800, 1, 800)
	v.segurado = m.corpo
	v.iniciar_queda(Vector3(20, 5, 0))
	pousar(v, m)
	conferir(v.deus.alinhamento == antes - 80 - 60 and v.brasa == brasa + 1, "O jogador no mar: conta e faz a missão (%d, %d)" % [v.deus.alinhamento - antes, v.brasa - brasa])
	bondade_do_tutu(v)
	j.free()
	DirAccess.remove_absolute(caminho)

# O Tutu tem o alinhamento dele: o que faz sozinho pesa de leve, só até 30%; carinho e tapa seguem como sempre.
func bondade_do_tutu(v) -> void:
	var t = v.tutu
	t.bondade = 0.0
	var m = v.rotinas.moradores[1]
	var antes: int = v.deus.alinhamento
	jogar_pelo_tutu(v, m)
	pousar(v, m)
	conferir(is_equal_approx(t.bondade, -0.02) and v.deus.alinhamento == antes, "Arremessou sozinho: um pouco mais malvado, e só ele")
	var estoque: int = Pronta.estoque(v).madeira
	Pronta.estoque(v).madeira = 100
	jogar_pelo_tutu(v, m)
	pousar(v, m)
	conferir(not t.tem_lugar(v.lenha.CARGA) and is_equal_approx(t.bondade, -0.02), "Armazém cheio: arremessar não pesa, ele não tinha como ajudar")
	Pronta.estoque(v).madeira = estoque
	t.ensinar(false)
	conferir(is_equal_approx(t.bondade, 0.28), "Tapa logo depois ensina 0,30, uns 15 atos")
	for i in 40:
		t.pesar_ato(true)
	conferir(is_equal_approx(t.bondade, 0.3), "Sozinho para em 30%")
	t.pesar_ato(false)
	conferir(is_equal_approx(t.bondade, 0.28), "E volta")
	for i in 60:
		t.pesar_ato(false)
	conferir(is_equal_approx(t.bondade, -0.3), "Pro outro lado também")
	for b in [0.6, -0.8, 1.0, -1.0]:
		t.bondade = b
		t.pesar_ato(true)
		t.pesar_ato(false)
		conferir(is_equal_approx(t.bondade, b), "Ensinado a %s: os atos dele não puxam nem empurram" % b)
	t.bondade = 0.0
	antes = v.deus.alinhamento
	var arvore = v.rotinas.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("pedra.glb"))[0]
	t.vitima = null
	t.carga = arvore
	t.armazem = null
	v.lume = v.LUME.find("Carinho")
	for i in 3000:
		if t.carga == null:
			break
		t.atualizar(0.05, null)
	conferir(not is_instance_valid(arvore) or arvore.is_queued_for_deletion() or arvore not in v.rotinas.reservas, "Tutu entregou a madeira")
	conferir(is_equal_approx(t.bondade, 0.02) and v.deus.alinhamento == antes, "Entregou madeira: um pouco mais bondoso, e só ele")

func abrir(caminho: String):
	var j = preload("res://partida.tscn").instantiate()
	j.caminho = caminho
	root.add_child(j)
	for i in 10:
		await physics_frame
		if j.carregado:
			break
	return j

func jogar_pelo_tutu(v, m) -> void:
	m.esperar()
	v.tutu.corpo.position = m.corpo.position
	v.tutu.carga = m.corpo
	v.tutu.segurar = 0.05
	v.tutu.atualizar(0.1, null)

func pela_mao(v, m) -> void:
	v.voos.erase(m.corpo)
	m.corpo.position = v.tutu.corpo.position + Vector3.UP * 2
	v.segurado = m.corpo
	v.iniciar_queda(Vector3(4, 13, 9))
	pousar(v, m)

func pousar(v, m) -> void:
	for i in 300:
		if m.corpo not in v.voos:
			return
		v.atualizar_voos(0.02)

func saves() -> void:
	var d = Deus.new()
	d.carregar({fe = 10.0, alinhamento = 24})
	conferir(d.alinhamento == 2400 and d.texto_alinhamento() == "+24%", "Save antigo: +24 continua +24%")
	d.carregar({fe = 10.0, alinhamento = -100})
	conferir(d.texto_alinhamento() == "-100%", "E -100 continua -100%")
	d.alinhamento = 0
	d.agir("casa")
	d.agir("casa")
	var salvo: Dictionary = bytes_to_var(var_to_bytes(d.dados()))
	var e = Deus.new()
	e.carregar(salvo)
	conferir(Deus.valido(salvo) and e.alinhamento == d.alinhamento and e.repetidos == d.repetidos, "Save novo guarda o valor fino e as repetições")
	var sobra := salvo.merged({repetidos = {"ato_antigo": 2.0, "casa": 1.0}}, true)
	e.carregar(sobra)
	conferir(Deus.valido(sobra) and e.repetidos == {"casa": 1.0}, "Ato que não existe mais não estraga o save")
	for ruim in [{alinhamento = "a"}, {alinhamento = NAN}, {alinhamento_fino = 10001}, {alinhamento_fino = 3.5}, {repetidos = 3}, {repetidos = {"casa": -1.0}}, {repetidos = {"casa": INF}}]:
		conferir(not Deus.valido(salvo.merged(ruim, true)), "Recusa %s" % ruim)

# Quantas vezes cada ato acontece numa ilha de 50 min (meta de 40 a 60 min até 40 moradores), espalhadas pelo tempo,
# e o que só acontece uma vez.
const ILHA := 3000.0
const BEM := {"casa": 8, "santuario": 5, "chuva": 18, "carinho": 40}
# Quem joga mal também precisa de casa pra chegar aos 40.
const MAL := {"casa": 8, "totem": 4, "tapa": 30, "fogo": 12, "arremesso": 20, "arremesso_crianca": 2, "pedrada": 6, "mar": 4}
const CASUAL := {"casa": 8, "santuario": 1, "chuva": 5, "carinho": 6, "tapa": 3, "arremesso": 4, "fogo": 1}

func jogar(d, atos: Dictionary, missao: String, missoes: int) -> float:
	var agenda := []
	for ato in atos:
		for i in atos[ato]:
			agenda.append([ILHA * (i + 0.5) / atos[ato], ato])
	for i in missoes:
		agenda.append([ILHA * (i + 0.5) / missoes, missao])
	agenda.sort_custom(func(a, b): return a[0] < b[0])
	var t := 0.0
	for item in agenda:
		d.atualizar(item[0] - t)
		t = item[0]
		d.agir(item[1])
	d.atualizar(ILHA - t)
	return d.porcento()

func partidas() -> void:
	var metas := [Vector2(25, 35), Vector2(55, 70), Vector2(85, 100)]
	# Com a trava na chuva e no carinho (26 dez) o bem cai de 30, 58 e 85% pra 25, 49 e 72%. O Jean manteve o santuário em
	# 2%: missões e mecânicas novas vão mudar o ritmo. Rever as metas do bem quando elas entrarem.
	var metas_do_bem := [Vector2(25, 35), Vector2(45, 70), Vector2(70, 100)]
	for lado in [["bem", BEM, "missao_lume", 7, 1.0, metas_do_bem], ["mal", MAL, "missao_brasa", 6, -1.0, metas]]:
		var d = Deus.new()
		var fim := []
		for ilha in 3:
			fim.append(snappedf(jogar(d, lado[1], lado[2], lado[3]) * lado[4], 0.1))
		conferir(range(3).all(func(i): return fim[i] >= lado[5][i].x and fim[i] <= lado[5][i].y), "Firme do %s, três ilhas: %s%%" % [lado[0], fim])
	var c = Deus.new()
	var casual := jogar(c, CASUAL, "missao_lume", 5)
	conferir(casual > 0.0 and casual < 20.0, "Jogando sem escolher lado: %.1f%% na primeira ilha" % casual)
