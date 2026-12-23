extends SceneTree

# 4B.1 · Alinhamento mais lento. godot --headless --script res://tests/alinhamento_test.gd
# Contas do deus (valores, repetição, texto, save antigo) e a simulação de quem joga firme de um lado: 25 a 35% na
# primeira ilha, 55 a 70% na segunda e 85 a 100% na terceira.
const Deus = preload("res://deus.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	contas()
	repeticao()
	saves()
	partidas()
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
	conferir(Deus.ATOS.arremesso_crianca <= 2 * Deus.ATOS.arremesso and Deus.ATOS.mar_crianca <= 2 * Deus.ATOS.mar, "Com criança pesa pelo menos o dobro")
	var textos := [0, 4, 240, -1300, 10000, -30, 2400, 2437, -999, -9990].map(func(x): return Deus.em_porcento(x))
	conferir(textos == ["0%", "0%", "+2,4%", "-13%", "+100%", "-0,3%", "+24%", "+24%", "-10%", "-100%"], "Texto em por cento %s" % [textos])

func repeticao() -> void:
	var d = Deus.new()
	var valores := range(6).map(func(_i): return d.agir("carinho"))
	conferir(valores[0] == 15 and valores[5] < 10 and valores == valores.duplicate().reduce(func(a, x): return a + [x] if a.is_empty() or x <= a[-1] else a, []), "Repetir rende cada vez menos %s" % [valores])
	conferir(d.agir("casa") == 30, "Um ato não cansa o outro")
	d.atualizar(Deus.DESCANSO * 7)
	conferir(d.repetidos.is_empty() and d.agir("carinho") == 15, "Depois de um tempo, volta a valer tudo")
	var e = Deus.new()
	for i in 1000:
		e.agir("carinho")
	conferir(e.porcento() < 5.0, "Mil carinhos seguidos não enchem a barra (%.1f%%)" % e.porcento())

func saves() -> void:
	var d = Deus.new()
	d.carregar({fe = 10.0, alinhamento = 24})
	conferir(d.alinhamento == 2400 and d.texto_alinhamento() == "+24%", "Save antigo: +24 continua +24%")
	d.carregar({fe = 10.0, alinhamento = -100})
	conferir(d.texto_alinhamento() == "-100%", "E -100 continua -100%")
	d.alinhamento = 0
	d.agir("chuva")
	d.agir("chuva")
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
	for lado in [["bem", BEM, "missao_lume", 7, 1.0], ["mal", MAL, "missao_brasa", 6, -1.0]]:
		var d = Deus.new()
		var fim := []
		for ilha in 3:
			fim.append(snappedf(jogar(d, lado[1], lado[2], lado[3]) * lado[4], 0.1))
		conferir(range(3).all(func(i): return fim[i] >= metas[i].x and fim[i] <= metas[i].y), "Firme do %s, três ilhas: %s%%" % [lado[0], fim])
	var c = Deus.new()
	var casual := jogar(c, CASUAL, "missao_lume", 5)
	conferir(casual > 0.0 and casual < 20.0, "Jogando sem escolher lado: %.1f%% na primeira ilha" % casual)
