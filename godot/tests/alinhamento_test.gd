extends SceneTree

# 4B.1 · Alinhamento mais lento. godot --headless --script res://tests/alinhamento_test.gd
# Contas do deus (valores, repetição, texto, save antigo), o jeito que a vila vive (ideia 32) e a conta de quem joga firme
# de um lado: 30 a 40% na primeira ilha, 60 a 80% na segunda e 90 a 100% na terceira.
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
	viver()
	partidas()
	await predios()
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
	var gente: int = v.rotinas.moradores.size()
	jogar_pelo_tutu(v, m)
	m.corpo.position = Vector3(800, 1, 800)
	pousar(v, m)
	conferir(v.rotinas.moradores.size() == gente - 1 and v.deus.alinhamento == antes, "Tutu joga no mar: não mexe no alinhamento")
	m = v.rotinas.moradores[0]
	m.corpo.position = Vector3(800, 1, 800)
	v.segurado = m.corpo
	v.iniciar_queda(Vector3(20, 5, 0))
	pousar(v, m)
	conferir(v.deus.alinhamento == antes - 80, "O jogador no mar: conta (%d)" % (v.deus.alinhamento - antes))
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
const BEM := {"casa": 8, "santuario": 2, "chuva": 18, "carinho": 40}
# Quem joga mal também precisa de casa pra chegar aos 40.
const MAL := {"casa": 8, "totem": 2, "tapa": 30, "fogo": 12, "arremesso": 20, "arremesso_crianca": 2, "pedrada": 6, "mar": 4}
const CASUAL := {"casa": 8, "santuario": 1, "chuva": 5, "carinho": 6, "tapa": 3, "arremesso": 4, "fogo": 1}

# A felicidade e o medo de cada um, como saíram nas partidas de alinhamento_sim: a vila começa em 30, chega em 60 aos 20
# min e em 82 perto dos 50; quem assusta mantém o medo em 90. A só bem cuidada para em 64.
static func humor(lado: String, t: float) -> Vector2:
	if lado == "mal":
		return Vector2(20, 90 if t > 180 else 0)
	return Vector2(minf(64.0 if lado == "neutro" else 82.0, 30 + t / 40.0 if t < 1200 else 60 + (t - 1200) / 80.0), 0)

func jogar(d, atos: Dictionary, lado: String) -> float:
	var agenda := []
	for ato in atos:
		for i in atos[ato]:
			agenda.append([ILHA * (i + 0.5) / atos[ato], ato])
	agenda.sort_custom(func(a, b): return a[0] < b[0])
	var t := 0.0
	for item in agenda:
		d.atualizar(item[0] - t)
		t = item[0]
		d.agir(item[1])
	d.atualizar(ILHA - t)
	var vida := 0.0
	for s in int(ILHA):
		var h := humor(lado, s)
		vida = d.viver(vida, h.x, h.y, 1.0)
	return d.porcento()

# Jean, 29 dez: a barra segue como a vila vive, com teto por ilha.
func viver() -> void:
	var d = Deus.new()
	var minuto := func(felicidade: float, medo: float) -> float: return Deus.new().viver(0.0, felicidade, medo, 60.0)
	conferir(is_zero_approx(minuto.call(64.0, 0.0)) and is_zero_approx(minuto.call(20.0, 0.0)), "Vila só bem cuidada ou infeliz, sem medo: não mexe")
	conferir(is_equal_approx(minuto.call(80.0, 0.0), 200.0) and is_equal_approx(minuto.call(95.0, 0.0), 200.0) and is_equal_approx(minuto.call(72.5, 0.0), 100.0), "Feliz: até +2% por minuto")
	conferir(is_equal_approx(minuto.call(20.0, 100.0), -50.0) and is_equal_approx(minuto.call(90.0, 50.0), -25.0), "Com medo: até -0,5% por minuto, e a felicidade não esconde")
	var vida := 0.0
	for i in 3600 * 5:
		vida = d.viver(vida, 90.0, 0.0, 1.0)
	conferir(vida == 2500.0 and d.alinhamento == 2500, "Cinco horas na mesma ilha feliz: para em +25%")
	for i in 3600 * 5:
		vida = d.viver(vida, 20.0, 100.0, 1.0)
	conferir(vida == -2500.0 and d.alinhamento == -2500, "Virou cruel: vai até -25%")
	d.alinhamento = 0
	vida = 0.0
	for i in 600:
		vida = d.viver(vida, 66.0, 1.0, 0.1)
	conferir(d.alinhamento == roundi(vida) and vida > 10.0 and vida < 14.0, "Aos pedacinhos, nada se perde no arredondamento (%.1f)" % vida)

	# GPTÉCO, 29 dez: barra no fim não acumula o que ela não andou.
	for lado in [1, -1]:
		var e = Deus.new()
		e.alinhamento = lado * (Deus.TETO - 300)
		var v := 0.0
		for i in 3600 * 2:
			v = e.viver(v, 90.0 if lado > 0 else 20.0, 0.0 if lado > 0 else 100.0, 1.0)
		conferir(e.alinhamento == lado * Deus.TETO and v == lado * 300.0, "Barra no fim: a ilha só conta o que andou (%d)" % roundi(v))
		for i in 3600 * 5:
			v = e.viver(v, 20.0 if lado > 0 else 90.0, 100.0 if lado > 0 else 0.0, 1.0)
		conferir(e.alinhamento == lado * (Deus.TETO - 300 - 2500), "Mudou de lado: só devolve o que a barra tinha recebido")
	conferir([Deus.como_vive(80, 0), Deus.como_vive(80, 90), Deus.como_vive(80, 20), Deus.como_vive(62, 0), Deus.como_vive(62, 1), Deus.como_vive(30, 60)] == ["VIDA_FELIZ", "VIDA_COM_MEDO", "VIDA_FELIZ", "VIDA_NEUTRA", "VIDA_NEUTRA", "VIDA_COM_MEDO"], "A frase é a do lado que puxa mais")

# Só os dois primeiros de pé contam, com o jogo de verdade; demolir e refazer não rende.
func predios() -> void:
	var caminho := "user://alinhamento-predios-%d.save" % Time.get_ticks_usec()
	var j = await abrir(caminho)
	j.comecar()
	var v = j.vila
	v.set_physics_process(false)
	v.rotinas.preparar_mapa()
	v.animo.ligado = false
	for caso in [["Santuário", 200, 1.0], ["Totem", -300, -1.0]]:
		v.deus.alinhamento = 0
		v.deus.ajuda = 0.0
		var feitos := []
		for i in 5:
			v.deus.repetidos.clear()
			feitos.append(erguer(v, caso[0]))
		conferir(v.deus.alinhamento == 2 * caso[1] and feitos.map(func(o): return o.get("alinhou", 0)) == [caso[1], caso[1], 0, 0, 0], "%s: só os dois primeiros mexem (%s)" % [caso[0], v.deus.texto_alinhamento()])
		conferir(is_equal_approx(v.deus.ajuda, 0.6 if caso[0] == "Santuário" else 0.0), "%s: ajuda %.1f" % [caso[0], v.deus.ajuda])
		v.construcao.demolicao.demolir({predio = feitos[4].modelo, obra = feitos[4]})
		conferir(v.deus.alinhamento == 2 * caso[1], "Demolir um que não contou não muda nada")
		for i in 4:
			v.construcao.demolicao.demolir({predio = feitos[0].modelo, obra = feitos[0]})
			v.deus.repetidos.clear()
			feitos[0] = erguer(v, caso[0])
		conferir(v.deus.alinhamento == 2 * caso[1], "Demolir e refazer quatro vezes não rende")
	v.animo.ligado = true
	# O que a vila já viveu vai no save.
	v.deus.alinhamento = 0
	v.cidade.vida = 0.0
	v.animo.bem = 90.0
	v.animo.medo = 0.0
	for i in 30:
		v.animo.atualizar(1.0)
	conferir(v.deus.alinhamento > 60 and v.deus.alinhamento == roundi(v.cidade.vida), "A vila feliz do jogo puxa a barra (%s)" % v.deus.texto_alinhamento())
	var frases := []
	for humor_ in [[90.0, 0.0], [90.0, 90.0], [62.0, 0.0]]:
		v.animo.bem = humor_[0]
		v.animo.medo = humor_[1]
		v.rotinas.atualizar_painel()
		frases.append(v.rotinas.linha_do_alinhamento.tooltip_text)
	conferir(frases == ["A vila vive feliz", "A vila vive com medo", "A vila não puxa pra nenhum lado"], "Dica da barra: %s" % [frases])
	conferir(v.rotinas.linha_do_alinhamento.mouse_filter == Control.MOUSE_FILTER_PASS, "A dica não segura o clique")
	var antes: Array = [v.cidade.vida, v.deus.alinhamento]
	j.salvar()
	j.free()
	j = await abrir(caminho)
	conferir([j.vila.cidade.vida, j.vila.deus.alinhamento] == antes, "Save guarda o quanto a ilha já deu")
	j.free()
	var bom: Dictionary = preload("res://arquivo.gd").ler(caminho)
	conferir(not bom.is_empty() and bom.cidades[0].vida == antes[0], "O save abre com a vida da ilha")
	for ruim in [NAN, INF, 2501.0, -9999.0, "a", 3]:
		var d := bom.duplicate(true)
		d.cidades[0].vida = ruim
		preload("res://arquivo.gd").gravar(caminho, d)
		conferir(preload("res://arquivo.gd").ler(caminho).is_empty(), "Recusa vida %s" % ruim)
	DirAccess.remove_absolute(caminho)

func erguer(v, tipo: String) -> Dictionary:
	if not preload("res://tests/equilibrio_test.gd").construir(v, tipo):
		push_error("Não coube " + tipo)
		return {}
	var o: Dictionary = v.construcao.obras.back()
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	return o

func partidas() -> void:
	var metas := [Vector2(30, 45), Vector2(58, 85), Vector2(88, 100)]
	# O mau do roteiro assusta sem parar e ainda soma muitos atos: anda na frente do bom.
	for lado in [["bem", BEM, 1.0], ["mal", MAL, -1.0]]:
		var d = Deus.new()
		var fim := []
		for ilha in 3:
			fim.append(snappedf(jogar(d, lado[1], lado[0]) * lado[2], 0.1))
		conferir(range(3).all(func(i): return fim[i] >= metas[i].x and fim[i] <= metas[i].y), "Firme do %s, três ilhas: %s%%" % [lado[0], fim])
	var c = Deus.new()
	var casual := jogar(c, CASUAL, "neutro")
	conferir(casual > 0.0 and casual < 20.0, "Jogando sem escolher lado: %.1f%% na primeira ilha" % casual)
