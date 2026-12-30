extends RefCounted

# Comer gente (ideia 34, rodada 4, Jean, 29 dez: "ele pode comer aldeão sem problema, e quanto mais ele comer sem ser repreendido,
# mais ele vai gostar disso"). O gosto é um hábito como os outros (tutu_habitos.gd); aqui moram as travas e o ato.
# Nada avisa antes: ele pega a pessoa como quem vai jogar, segura SEGURA segundos, e um tapa nesse tempo solta ela viva.
const Ciclo = preload("res://ciclo.gd")
const SEGURA := 4.0
# Uma por dia: um dia inteiro da simulação entre uma e outra.
const ENTRE := 1200.0
const VILA_MINIMA := 20
const SOBRAM := 4

var vila: Node3D
var cheio := 0.0

func _init(cena: Node3D) -> void:
	vila = cena

func passar(dt: float) -> void:
	cheio = maxf(0.0, cheio - dt)

# A hora sorteada só dá prioridade ao ato. Antes dela ele pode sair pelo sorteio normal.
# Comeu ou levou uma lição na hora, já foi (`conhecida`, que vai no save): dali em diante é só sorteio.
const PRIMEIRA_DE := Ciclo.DURACAO + Ciclo.FIM_DIA
const PRIMEIRA_ATE := 2.0 * Ciclo.DURACAO + Ciclo.FIM_AMANHECER

# Sorteio adiado para a primeira consulta ou gravação. Ao reabrir já recebe o valor salvo.
var primeira_em := -1.0:
	get:
		if primeira_em < 0.0:
			primeira_em = randf_range(PRIMEIRA_DE, PRIMEIRA_ATE)
		return primeira_em

static func hora_valida(x: Variant) -> bool:
	return x is float and x >= PRIMEIRA_DE and x <= PRIMEIRA_ATE

func primeira_vez() -> bool:
	return not vila.deus.tutu.conhecida("comer_gente") and vila.ciclo.dias * Ciclo.DURACAO + vila.ciclo.hora >= primeira_em

# A vila aguenta perder alguém agora?
func vila_aguenta() -> bool:
	return cheio <= 0.0 and vila.animo.protecao <= 0.0 and vila.rotinas.moradores.size() >= VILA_MINIMA \
		and mini(adultos(true), adultos(false)) >= SOBRAM

func adultos(mulher: bool) -> int:
	return vila.rotinas.moradores.filter(func(x): return x.mulher == mulher and not x.crianca and not x.idoso).size()

# Nunca criança, grávida ou quem está em missão, e sempre sobram SOBRAM homens e SOBRAM mulheres, fora os idosos, seja quem for
# a pessoa (GPTÉCO, 29 dez): com três mulheres ele não come nem homem.
func pode(m) -> bool:
	if m == null or not vila_aguenta() or m.crianca or m.gravida_ate >= 0.0 or m == vila.desejos.mensageiro:
		return false
	return m.idoso or adultos(m.mulher) > SOBRAM

func procurar() -> Node3D:
	return vila.tutu.mais_perto_na_rua(pode) if vila_aguenta() else null

# Engoliu: a pessoa sai da vila já, e o corpo some na boca dele.
func engolir(m) -> void:
	var t = vila.tutu
	var corpo: Node3D = m.corpo
	vila.animo.assustar_do_tutu("comer", corpo)
	vila.velhice.tirar(m)
	cheio = ENTRE
	t.coco.encher()
	t.soneca.encher()
	t.animacao.reagir("comer")
	corpo.reparent(t.animacao.cabeca)
	var some := corpo.create_tween().set_parallel()
	some.tween_property(corpo, "position", BOCA, 0.45).set_ease(Tween.EASE_IN)
	some.tween_property(corpo, "scale", corpo.scale * 0.05, 0.45).set_ease(Tween.EASE_IN)
	some.chain().tween_callback(corpo.queue_free)
	vila.som.tocar("pegar")

# No espaço da cabeça dele.
const BOCA := Vector3(0, -0.42, 0.9)

static func valido(x: Variant) -> bool:
	return x is float and is_finite(x) and x >= 0.0 and x <= ENTRE
