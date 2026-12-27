extends RefCounted

# Colheita com a mão (Jean e GPTÉCO, 25 dez). Segurar o clique parado num campo dourado faz o trigo voar pra mão:
# 15 s de simulação por campo, da mesma safra em que os agricultores trabalham (campos.ceifar_com_a_mao). Depois de
# começar, a mão pode passear pelo campo ou ir pra outro. Clique curto e arrasto continuam copiando o campo.
#
# O trigo na mão é uma pilha de madeira.gd do tipo "trigo", de até uma safra: solta, arremessa, cai na água e salva
# como a madeira e a pedra. Solto num celeiro, guarda o que cabe e o resto fica na mão; no chão, os agricultores
# buscam (campos.recolher_pilhas).

const Campos = preload("res://campos.gd")
const SEGURAR := 0.3
# Até este tanto de tela (pixels) a mão conta como parada. Passou disso antes da hora, é arrasto.
const FOLGA := 7.0
const VOO := 0.75
const ESPIGAS := 64
const POR_UNIDADE := 8

var v: Node3D
# Apertou de mão vazia num campo dourado: ainda pode virar cópia (soltou logo ou arrastou) ou colheita (segurou).
var armada := false
var ativa := false
var lote: MultiMeshInstance3D
var voando := []

func _init(vila: Node3D) -> void:
	v = vila

func na_mao() -> int:
	return v.lenha.pilhas[v.segurado].quantidade if tem_trigo() else 0

func tem_trigo() -> bool:
	return v.segurado != null and v.segurado in v.lenha.pilhas and v.lenha.pilhas[v.segurado].tipo == "trigo"

func maduro(chao: Variant) -> Campos.Campo:
	var c: Campos.Campo = v.campos.no_ponto(chao)
	return c if c != null and c.estagio == Campos.DOURADO else null

# --- Gesto ------------------------------------------------------------------------------------------

# Logo depois de construcao.copiar pegar o campo.
func armar(chao: Variant) -> void:
	armada = v.construcao.copiando and v.construcao.tipo == Campos.TIPO and maduro(chao) != null

func parar() -> void:
	armada = false
	ativa = false

func comecar() -> void:
	armada = false
	ativa = true
	v.apertou_em = -1
	v.chacoalho.zerar()

# Uma vez por quadro, depois dos cliques.
func conferir_gesto(chao: Variant) -> void:
	var c = v.construcao
	if armada:
		if not c.pendente or c.tipo != Campos.TIPO:
			armada = false
		elif v.tempo - c.comeco >= SEGURAR and c.pressao.distance_to(v.cursor) < FOLGA:
			c.cancelar()
			comecar()
	# A comida do kit na mão não colhe: o trigo novo viraria comida de chão (GPTÉCO, 26 dez).
	elif not ativa and v.na_mao and v.apertou_em >= 0 and tem_trigo() and not v.celeiros.do_kit(v.segurado):
		if v.cursor.distance_to(v.pos_pressao) > FOLGA:
			v.apertou_em = v.tempo
			v.pos_pressao = v.cursor
		# Mirando o telhado do celeiro, o chão atrás dele pode ser um campo: ali o clique demorado guarda.
		elif v.tempo - v.apertou_em >= SEGURAR and maduro(chao) != null and v.construcao.predio_no_raio(chao) not in v.celeiros.locais:
			comecar()

# --- Trigo ------------------------------------------------------------------------------------------

# Um passo da simulação: em pausa não colhe, em 2× e 3× colhe mais depressa.
func colher(dt: float, chao: Variant) -> void:
	if not ativa:
		return
	if v.segurado != null and not tem_trigo():
		parar()
		return
	var c := maduro(chao)
	if c == null:
		return
	var beira: float = v.campos.beira(c)
	var colhido: int = v.campos.ceifar_com_a_mao(c, dt, Campos.SAFRA_NA_MAO - na_mao())
	if colhido <= 0:
		return
	if v.segurado == null:
		pegar(chao, colhido)
	else:
		v.lenha.pilhas[v.segurado].quantidade += colhido
		# Trigo por cima das frutas: a pilha vira trigo.
		v.segurado.remove_meta("fruta")
		medir()
	for i in mini(colhido * POR_UNIDADE, ESPIGAS - voando.size()):
		var p: Vector2 = c.centro + Vector2(randf_range(-c.meia.x, c.meia.x), beira).rotated(-c.giro)
		voando.append({de = Vector3(p.x, c.no.position.y + 0.6, p.y), t = -randf() * 0.55, giro = randf() * TAU})

# O primeiro feixe entra na mão como uma pilha pega do chão dali: é pra lá que ela volta se o jogo fechar.
func pegar(chao: Vector3, qtd: int, fruta := false) -> void:
	var n: MeshInstance3D = v.lenha.criar(chao, qtd, false, "trigo", false, fruta)
	v.segurado = n
	v.origem = chao
	v.pose_original = n.transform
	v.pego_no_ar = false
	v.na_mao = true
	v.apertou_em = -1
	v.clique = Vector2.INF
	v.historico.clear()
	v.amostrar(chao)
	v.som.tocar("pegar")

# Com comida na mão, cada clique numa frutífera madura junta as frutas dela.
func colher_frutas(chao: Vector3) -> bool:
	if not tem_trigo() or v.celeiros.do_kit(v.segurado):
		return false
	var arvore: Node3D = v.mata.madura_sob_o_cursor(chao)
	if arvore == null:
		return false
	v.apertou_em = -1
	v.chacoalho.zerar()
	if na_mao() + v.mata.FRUTAS > Campos.SAFRA_NA_MAO:
		v.som.tocar("cancelar")
		return true
	v.lenha.pilhas[v.segurado].quantidade += v.mata.colher(arvore)
	medir()
	v.som.tocar("pegar")
	return true

func medir() -> void:
	v.lenha.atualizar(v.segurado)
	v.mao.medir(v.segurado, v.caixas[v.segurado])

# O celeiro apontado (o raio passa por ele e cai no chão atrás) ou o que está perto do ponto.
func celeiro_em(chao: Variant) -> Node3D:
	if chao == null:
		return null
	var predio: Node3D = v.construcao.predio_no_raio(chao)
	return predio if predio in v.celeiros.locais else v.celeiros.proximo(v.rotinas.plano(chao))

# Guarda o que couber e devolve o que sobrou na pilha. O alinhamento só conta o que entrou no celeiro numa crise de comida.
func entregar(n: MeshInstance3D, celeiro: Node3D) -> int:
	var pilha = v.lenha.pilhas[n]
	var antes: int = pilha.quantidade
	pilha.quantidade = v.celeiros.saldo(celeiro).receber(antes)
	var guardado: int = antes - pilha.quantidade
	if guardado > 0:
		v.celeiros.exibir(celeiro)
		v.som.tocar("entrega")
		# A do kit já era da vila: guardar não é colheita nem socorro.
		var kit: bool = v.celeiros.do_kit(n)
		if not kit and not n.get_meta("fruta", false):
			v.essencia.acontecer("colheita")
		if kit:
			pass
		elif v.celeiros.crise or v.celeiros.total() == guardado:
			v.deus.agir_em_parte("colheita", float(guardado) / Campos.SAFRA_NA_MAO)
	v.lenha.atualizar(n)
	return antes - guardado

# Solto com a mão parada (avora.largar).
func entregar_da_mao(chao: Vector3) -> bool:
	if not tem_trigo():
		return false
	var celeiro := celeiro_em(chao)
	if celeiro == null:
		return false
	var n: MeshInstance3D = v.segurado
	var antes := na_mao()
	var resto := entregar(n, celeiro)
	v.apertou_em = -1
	v.chacoalho.zerar()
	if resto <= 0:
		v.segurado = null
		v.na_mao = false
	else:
		medir()
		if resto == antes:
			v.som.tocar("cancelar")
	return true

# --- Tela -------------------------------------------------------------------------------------------

func texto(chao: Variant) -> String:
	if not tem_trigo():
		return ""
	var partes := PackedStringArray([v.tr("FRUTAS_NA_MAO" if v.segurado.get_meta("fruta", false) else "TRIGO_NA_MAO") % [na_mao(), Campos.SAFRA_NA_MAO]])
	var celeiro := celeiro_em(chao) if not ativa else null
	if celeiro != null:
		partes.append(v.tr("TRIGO_GUARDAR" if v.celeiros.saldo(celeiro).vagas() > 0 else "TRIGO_CELEIRO_CHEIO"))
	elif na_mao() >= Campos.SAFRA_NA_MAO:
		partes.append(v.tr("TRIGO_MAO_CHEIA"))
	elif not ativa and maduro(chao) != null and not v.celeiros.do_kit(v.segurado):
		partes.append(v.tr("TRIGO_SEGURE"))
	return "  •  ".join(partes)

# As espigas saem da beira do corte e chegam na palma, no relógio real.
func animar(real: float) -> void:
	if voando.is_empty():
		if lote != null:
			lote.hide()
		return
	if lote == null:
		var nenhuma: Array[Transform3D] = []
		nenhuma.resize(ESPIGAS)
		lote = Campos.lote_de_malhas("EspigasNoAr", Campos.tufo(4, 0.6, 0.04, Color("a07f2e"), Color("d9b44c"), 0.26, 0.22), nenhuma)
		v.add_child(lote)
	for e in voando:
		e.t += real / VOO
	voando = voando.filter(func(e): return e.t < 1.0 and v.mao.ponto.is_finite())
	var i := 0
	for e in voando:
		if e.t < 0.0:
			continue
		var s: float = e.t * e.t * (3.0 - 2.0 * e.t)
		var p: Vector3 = e.de.lerp(v.mao.ponto, s) + Vector3.UP * sin(PI * s) * 1.1
		var b := Basis(Vector3.UP, e.giro + 5.0 * s) * Basis(Vector3.RIGHT, 1.3 * s)
		lote.multimesh.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * lerpf(1.25, 0.8, s)), p))
		i += 1
	lote.multimesh.visible_instance_count = i
	lote.visible = i > 0
