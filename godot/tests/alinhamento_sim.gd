extends "res://tests/animo_sim.gd"
# A partida de animo_sim anotada pra comparar regras de alinhamento sem jogar de novo (ideia 32): cada ato, desejo atendido,
# prédio desfeito e, a cada 10 s, como a vila vive. A conta de cada regra é de ferramentas/alinhamento/regras.py.
# PREDIOS=n quantos santuários ou totens ele faz (padrão 1), um a cada ENTRE_PREDIOS min (padrão 6). SPAM=1: um atrás do outro.
# GASTA=1: lança (sem efeito) um milagre toda vez que a Fé chega no preço, e anota quando.
# ATENCAO=segundos entre uma olhada e outra na vila.
# TUTU=segundos entre um carinho (bom) ou tapa (mau) e outro. AJUDA=1.6 é a ajuda que o deus já traz da ilha anterior.
class Anotado extends "res://deus.gd":
	var hora := Callable()
	var diario := []
	func agir(ato: String) -> int:
		if ATOS.has(ato):
			diario.append([hora.call(), "ato", ato])
		return super(ato)
	func agir_em_parte(ato: String, parte: float) -> int:
		diario.append([hora.call(), "parte", ato, parte])
		return super(ato, parte)
	func ajudar(pontos := 0.1) -> void:
		diario.append([hora.call(), "ajuda", pontos])
		super(pontos)
	func ignorar(quanto: float) -> void:
		diario.append([hora.call(), "ignorou", quanto])
		super(quanto)

static func num(nome: String, padrao: float) -> float:
	return float(OS.get_environment(nome)) if OS.get_environment(nome) != "" else padrao

var segundos := 0
var barras := []
var amostras := []
var gastou := []
var templo_em := -1.0
var ultimo_predio := -INF
var ultimo_tutu := 0.0

func quer_reza() -> bool:
	return num("PREDIOS", 1) > 0

func administrar(v, pop: int) -> void:
	if not v.deus is Anotado:
		var d := Anotado.new()
		d.carregar(v.deus.dados())
		d.alinhamento = roundi(num("BARRA", 0))
		d.ajuda = num("AJUDA", 0)
		d.hora = func(): return snappedf(v.ciclo.simulado, 0.1)
		v.deus = d
	if segundos > 0 and segundos % 1200 == 0:
		barras.append(v.deus.porcento())
	segundos += 1
	# ATENCAO=240: só olha a vila 20 s a cada 4 min. As faltas chegam a virar desejo na árvore.
	if num("ATENCAO", 0) <= 0 or fmod(v.tempo, num("ATENCAO", 0)) < 20:
		super(v, pop)
	var c = v.construcao
	var reza := "Totem" if perfil in ["mau", "misto"] else "Santuário"
	var feitos: int = c.historico.filter(func(o): return o.tipo == reza).size()
	if num("SPAM", 0) > 0:
		if pop >= 15 and not c.obras.any(func(o): return o.tipo == reza):
			construir(v, reza)
	elif feitos > 0 and feitos < num("PREDIOS", 1) and v.tempo - ultimo_predio > 60 * num("ENTRE_PREDIOS", 6) and not c.obras.any(func(o): return o.tipo == reza):
		construir(v, reza)
		ultimo_predio = v.tempo
	if feitos > 0 and ultimo_predio < 0:
		ultimo_predio = v.tempo
	if num("TUTU", 0) > 0 and v.tempo - ultimo_tutu > num("TUTU", 0) and v.tutu.recente > 0:
		ultimo_tutu = v.tempo
		v.tutu.ensinar(perfil == "bom")
	if num("GASTA", 0) > 0 and v.rotinas.fe >= v.milagres.CUSTO.Fogo:
		v.rotinas.fe -= v.milagres.CUSTO.Fogo
		gastou.append(snappedf(v.ciclo.simulado / 60.0, 0.1))
	if templo_em < 0 and v.templo != null:
		templo_em = snappedf(v.ciclo.simulado / 60.0, 0.1)
	if int(v.tempo) % 10 == 0:
		amostras.append([roundi(v.ciclo.simulado), pop, snappedf(v.animo.bem, 0.1), snappedf(v.animo.medo, 0.1), snappedf(1.0 - v.rotinas.sem_casa().size() / maxf(1.0, pop), 0.01), snappedf(v.celeiros.cobertura(), 0.1), int(v.celeiros.crise)])

func extra(v, res: Dictionary) -> void:
	res.diario = v.deus.diario
	res.amostras = amostras
	res.barras = barras
	res.fino = v.deus.alinhamento
	res.vida = v.cidade.get("vida")
	res.gastou = gastou
	res.templo_em = templo_em
	res.predios = v.construcao.prontos.values().filter(func(t): return t in ["Santuário", "Totem"]).size()
