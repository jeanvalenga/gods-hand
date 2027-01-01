extends RefCounted

# Felicidade e medo da vila (ideia 29, Jean e GPTÉCO, 28 dez). Os dois aparecem no mural (ui/painel_oficios.gd); os números
# saíram do simulador (tests/animo_sim.gd e cidade_sim.gd).
# Felicidade: média da vila, de 0 a 100, por morador, incluindo a ajuda do deus.
# 60 é o neutro. Medo: de 0 a 100, é da vila inteira e some sozinho. Os dois, com o tempo, puxam o alinhamento (deus.viver).
# O medo tira felicidade, mas o que ele tira não conta nos nascimentos: pra isso vale `bem`, a felicidade sem o medo.

# Os números num lugar só, pro simulador trocar (ANIMO=nome=valor,...).
static var n := {
	# Efeito com a felicidade em 100 (em 0, o contrário) e com o medo em 100.
	trabalho_feliz = 0.05, obra_feliz = 0.05, filhos_feliz = 0.20, fe_feliz = 0.15,
	trabalho_medo = 0.10, obra_medo = 0.20, fe_medo = 0.15,
	# As contas de cada morador: a vila bem cuidada, em casa inicial, fica em 60.
	cama = 20.0, comida = 25.0, descanso = 15.0, comida_minutos = 6.0,
	# Pontos por minuto: quanto a felicidade anda até o valor de agora, e quanto do medo some.
	anda = 1.5, acima = 0.75, queda_feliz = 2.0, some = 4.0,
	# Felicidade que o medo em 100 tira.
	tira = 30.0,
	# Repetir o mesmo ato assusta menos; cada repetição é esquecida em `esquece` segundos. No alinhamento é 0,7 e só volta
	# depois de 20 min sem nenhum.
	queda = 0.85, esquece = 240.0,
}
# Quanto cada ato assusta na primeira vez. Demolir vale pelo que o prédio custou: o de graça não assusta ninguém.
static var ATOS := {
	pedra_perto = 10.0, pedrada = 14.0, pedrada_crianca = 20.0, arremesso = 16.0, arremesso_crianca = 24.0,
	demolir = 20.0, fogo = 25.0, totem = 30.0, mar = 30.0, mar_crianca = 40.0,
	# Só do Tutu: comeu alguém, e jogou cocô.
	comer = 30.0, cocada = 4.0,
}
const CUSTO_CHEIO := 16.0
# Só assusta o que alguém vê: um morador acordado e na rua a até tantos metros.
const VISTO_A := 15.0
# Onde nada muda: a vila bem cuidada, em casa inicial. Acima, o efeito cresce até 100; abaixo, ao contrário até 0.
static var NEUTRO := 60.0
const ENTRE_CONTAS := 1.0

# As suítes que medem tempo de trabalho, reza ou nascimento desligam: a vila delas fica sempre no neutro.
static var ligado := true

var v: Node3D
# `medo` é o que a vila tem do deus: só ele puxa o alinhamento, rende trabalho e fé e faz tremer da mão. O do Tutu é
# separado (Jean, 29 dez): soma no mural e tira felicidade, e quem tem medo foge dele, mas a conta não é do jogador.
var medo := 0.0
var medo_tutu := 0.0
var vezes_tutu := {}
var bem := 30.0
# Tempo de simulação que ainda protege a vila das desvantagens. Zero é definitivo.
var protecao := 1800.0
# Demolir e reconstruir não repete a ajuda.
var maximos := {}

func nova_obra(tipo: String) -> void:
	if tipo not in ["Casa", "Santuário"]:
		return
	var quantidade: int = v.construcao.prontos.values().count(tipo)
	if quantidade > maximos.get(tipo, 0):
		maximos[tipo] = quantidade
		if tipo == "Casa":
			v.deus.ajudar(0.1)
		elif quantidade <= v.deus.PREDIOS_QUE_CONTAM:
			v.deus.ajudar(0.3)

var vezes := {}
var falta := ENTRE_CONTAS
# Contas de cada segundo: quanto rende o trabalho comum, a obra e a reza.
var ritmo := 1.0
var ritmo_da_obra := 1.0
var ritmo_da_fe := 1.0
# Só pro simulador: quanto cada ato já somou.
var somou := {}

func _init(vila: Node3D) -> void:
	v = vila

func felicidade() -> float:
	return maxf(0.0, bem - n.tira * medo_total() / 100.0)

# A que conta no alinhamento e no fim da proteção: sem o susto que o Tutu deu.
func felicidade_do_deus() -> float:
	return maxf(0.0, bem - n.tira * medo / 100.0)

func medo_total() -> float:
	return minf(100.0, medo + medo_tutu)

# -1 em 0, 0 no neutro e 1 em 100.
static func lado(x: float) -> float:
	return (x - NEUTRO) / (100.0 - NEUTRO if x > NEUTRO else NEUTRO)

# --- Efeitos -----------------------------------------------------------------------------------------

func efeito(valor: float) -> float:
	return lado(maxf(NEUTRO, valor) if protecao > 0 else valor)

func fazer_contas() -> void:
	var f := efeito(felicidade())
	var m := medo / 100.0
	ritmo = (1.0 + n.trabalho_feliz * f) * (1.0 + n.trabalho_medo * m)
	# Quem constrói recebe só o bônus da obra, não os dois do medo.
	ritmo_da_obra = (1.0 + n.obra_feliz * f) * (1.0 + n.obra_medo * m)
	# Os dois de fé não se somam: vale o maior. Vila infeliz perde, e o medo cobre a falta aos poucos.
	var feliz: float = n.fe_feliz * f
	ritmo_da_fe = 1.0 + (maxf(feliz, n.fe_medo * m) if f >= 0.0 else lerpf(feliz, n.fe_medo, m))

# A espera da mãe depois de um parto. A felicidade encurta ou estica o intervalo inteiro, de um parto ao outro, e tudo sai
# da espera: a gravidez dura sempre o mesmo. O medo não entra aqui.
func entre_filhos(espera: float, gravidez: float) -> float:
	return maxf(0.0, espera - (espera + gravidez) * n.filhos_feliz * efeito(bem)) if ligado else espera

# --- Felicidade --------------------------------------------------------------------------------------

func comida() -> float:
	return n.comida * clampf(v.celeiros.cobertura() / n.comida_minutos, 0.0, 1.0)

# Um dia inteiro acordado é o normal. Daí até a exaustão, perde tudo.
func descansado(m) -> float:
	return n.descanso * (1.0 - clampf(inverse_lerp(v.sono.CANSADO, v.sono.EXAUSTO, v.sono.cansaco(m)), 0.0, 1.0))

func de(m, comida_: float) -> float:
	var soma: float = comida_ + descansado(m) + v.deus.ajuda
	if m.casa != null:
		soma += n.cama + v.construcao.conforto_de(m.casa.get_parent()) + v.vizinhanca.conforto(m.casa.get_parent()) - v.tutu.coco.tira(m.casa.get_parent())
	return clampf(soma, 0.0, 100.0)

func media() -> float:
	var gente: Array = v.rotinas.moradores
	if gente.is_empty():
		return NEUTRO
	v.vizinhanca.familias(gente)
	var comida_ := comida()
	return gente.reduce(func(soma, m): return soma + de(m, comida_), 0.0) / gente.size()

func aproximar(meta: float, minutos: float) -> void:
	if meta < bem:
		bem = move_toward(bem, meta, n.queda_feliz * minutos)
	else:
		if bem < NEUTRO:
			var antes := bem
			bem = move_toward(bem, minf(meta, NEUTRO), n.anda * minutos)
			minutos = maxf(0.0, minutos - (bem - antes) / n.anda)
		if bem >= NEUTRO:
			bem = move_toward(bem, meta, n.acima * minutos)
	if felicidade_do_deus() >= NEUTRO:
		protecao = 0.0

func atualizar(dt: float) -> void:
	if not ligado:
		return
	protecao = maxf(0.0, protecao - dt)
	medo = maxf(0.0, medo - n.some * dt / 60.0)
	medo_tutu = maxf(0.0, medo_tutu - n.some * dt / 60.0)
	for conta in [vezes, vezes_tutu]:
		for ato in conta.keys():
			conta[ato] -= dt / n.esquece
			if conta[ato] <= 0.0:
				conta.erase(ato)
	correr_da_mao(dt)
	falta -= dt
	if falta <= 0.0:
		var passou := ENTRE_CONTAS - falta
		aproximar(media(), passou / 60.0)
		v.cidade.vida = v.deus.viver(v.cidade.vida, felicidade_do_deus(), medo, passou, v.rotinas.moradores.size(), v.cidade.pico_populacao)
		falta = ENTRE_CONTAS
		fazer_contas()

# --- Medo --------------------------------------------------------------------------------------------

# `menos`: quem sofreu o ato não é testemunha dele.
func alguem_viu(onde: Vector3, menos: Node3D = null) -> bool:
	return v.rotinas.moradores.any(func(m): return m.corpo != menos and m.corpo.visible and not m.dormindo and m.corpo.position.distance_to(onde) <= VISTO_A)

# `onde` nulo: a vila inteira fica sabendo. Devolve quanto o medo subiu.
func assustar(ato: String, onde: Variant = null, parte := 1.0) -> float:
	if not ligado or parte <= 0.0 or (onde != null and not alguem_viu(onde)):
		return 0.0
	var antes := medo
	medo = minf(100.0, medo + ATOS[ato] * parte * pow(n.queda, vezes.get(ato, 0.0)))
	vezes[ato] = vezes.get(ato, 0.0) + 1.0
	somou[ato] = somou.get(ato, 0.0) + medo - antes
	fazer_contas()
	return medo - antes

# O Tutu aprontou com `vitima`, ou em `onde`: só assusta se mais alguém viu. Quanto o medo dele subiu.
func assustar_do_tutu(ato: String, vitima: Node3D, onde = null) -> float:
	if not ligado or not alguem_viu(onde if onde != null else vitima.global_position, vitima):
		return 0.0
	var antes := medo_tutu
	medo_tutu = minf(100.0, medo_tutu + ATOS[ato] * pow(n.queda, vezes_tutu.get(ato, 0.0)))
	vezes_tutu[ato] = vezes_tutu.get(ato, 0.0) + 1.0
	fazer_contas()
	return medo_tutu - antes

# Derrubar o totem não assusta, e levantar outro só assusta se a vila nunca teve tantos: senão erguer e derrubar o mesmo
# segurava o medo em 83 sem fé e sem pesar no alinhamento.
var totens := 0

func ergueu_totem(onde: Vector3) -> void:
	var de_pe: int = v.construcao.prontos.values().count("Totem")
	if de_pe > totens:
		totens = de_pe
		assustar("totem", onde)

func demoliu(tipo: String, onde: Vector3) -> void:
	var custo: Vector2i = v.construcao.fichas[tipo].custo
	if tipo != "Totem":
		assustar("demolir", onde, minf(1.0, (custo.x + custo.y) / CUSTO_CHEIO))

# --- A mão perto de quem tem medo ----------------------------------------------------------------------

# A partir de TREME_DESDE quem está perto da mão se encolhe pra longe dela e treme, cada vez mais (animacao_aldeao.gd).
# A partir de CORRE_DESDE, quem está à toa também corre, e só de novo depois de CORRE_DE_NOVO segundos.
const TREME_DESDE := 25.0
const TREME_A := 7.0
const CORRE_DESDE := 60.0
const CORRE_A := 2.5
const CORRE_DE_NOVO := 8.0
var olhada := 0.0

# De 0 a 1: quanto alguém ali se assusta com a mão.
func susto_em(p: Vector3) -> float:
	if medo <= TREME_DESDE or not v.mao.mao.visible:
		return 0.0
	var dela: Vector3 = v.mao.lugar()
	var d := Vector2(p.x - dela.x, p.z - dela.z).length()
	return smoothstep(TREME_DESDE, 85.0, medo) * (1.0 - smoothstep(CORRE_A, TREME_A, d))

func correr_da_mao(dt: float) -> void:
	olhada -= dt
	if olhada > 0.0:
		return
	olhada = 0.25
	if medo < CORRE_DESDE or not v.mao.mao.visible:
		return
	var mao: Vector2 = v.rotinas.plano(v.mao.lugar())
	for m in v.rotinas.moradores:
		if Vector2(m.corpo.position.x, m.corpo.position.z).distance_squared_to(mao) < CORRE_A * CORRE_A and m.corpo.visible and v.rotinas.relogio >= m.corre_em \
				and v.rotinas.correr_da_mao(m, mao):
			m.corre_em = v.rotinas.relogio + CORRE_DE_NOVO

# --- Save ----------------------------------------------------------------------------------------------

func dados() -> Dictionary:
	var d := {medo = medo, bem = bem, vezes = vezes.duplicate(), totens = totens, protecao = protecao, maximos = maximos.duplicate()}
	# Opcionais: sem medo dele, o save é o mesmo de antes.
	if medo_tutu > 0.0 or not vezes_tutu.is_empty():
		d.medo_tutu = medo_tutu
		d.vezes_tutu = vezes_tutu.duplicate()
	return d

static func contagem(d) -> bool:
	return d is Dictionary and d.keys().all(func(ato): return ATOS.has(ato) and d[ato] is float and is_finite(d[ato]) and d[ato] >= 0.0)

static func valido(d) -> bool:
	if not d is Dictionary or not d.get("vezes") is Dictionary or not d.get("totens") is int or d.totens < 0:
		return false
	var p = d.get("maximos", {})
	if not p is Dictionary or not p.keys().all(func(k): return k in ["Casa", "Santuário"] and p[k] is int and p[k] >= 0):
		return false
	var resta = d.get("protecao", 0.0)
	if not resta is float or not is_finite(resta) or resta < 0 or resta > 1800:
		return false
	if ["medo", "bem"].any(func(k): return not d.get(k) is float or not is_finite(d[k]) or d[k] < 0.0 or d[k] > 100.0):
		return false
	var dele = d.get("medo_tutu", 0.0)
	if not dele is float or not is_finite(dele) or dele < 0.0 or dele > 100.0:
		return false
	return contagem(d.vezes) and contagem(d.get("vezes_tutu", {}))

func carregar(d: Dictionary) -> void:
	maximos = d.get("maximos", {}).duplicate()
	protecao = d.get("protecao", 0.0)
	medo = d.get("medo", 0.0)
	medo_tutu = d.get("medo_tutu", 0.0)
	vezes_tutu = d.get("vezes_tutu", {}).duplicate()
	bem = d.get("bem", NEUTRO)
	vezes = d.get("vezes", {}).duplicate()
	totens = d.get("totens", 0)
	fazer_contas()
