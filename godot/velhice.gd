extends RefCounted

# Fase 4 · Rodada 4F (ideia 22, liberada em 24 dez): velhice, morte em casa e refugiados.
# Tudo é idade, conta de data como em familias.gd. Cada pessoa tem a idade em que envelhece (`velhice_com`) e a em que
# morre (`morte_com`), tiradas do número dela: uns 120 min de vida adulta e 30 de velhice, espalhados, para ninguém
# envelhecer ou morrer em bloco. Morte por dano (vida.gd) entra pelo mesmo `morrer`.
# O idoso anda e trabalha mais devagar (rotinas.folego), larga lenhador, construtor, pedreiro e reprodutor, e pode seguir no
# campo. Sem ofício, junta pilha solta e traz o trigo de socorro. Não tem mais filhos: se o par ainda é adulto, o casal
# se desfaz e o outro pode formar um novo.
# Na hora, larga tudo, vai pra casa e morre lá (sem casa, no lugar dele na praça).
# Refugiados: o último recurso, depois da criança secreta. Só com 30 min seguidos sem nenhuma chance de nascer alguém
# (familias.sem_saida_desde). Chegam a pé, sem comida, sem ofício e sem casa.

const Aparencia = preload("res://aparencia.gd")
const Oficios = preload("res://oficios.gd")
const Familias = preload("res://familias.gd")
# Idade adulta e velhice, em segundos: de tanto a tanto.
const VIDA_ADULTA := Vector2(6480, 7920)
const VELHICE := Vector2(1500, 2100)
# Passo e trabalho do idoso. Com fome e sono, nunca abaixo de Sono.PISO.
const RITMO := 0.75
const PESADOS := [Oficios.LENHADOR, Oficios.CONSTRUTOR, Oficios.PEDREIRO, Oficios.REPRODUTOR]
const MENOS := {Oficios.LENHADOR: "MENOS_LENHADOR", Oficios.CONSTRUTOR: "MENOS_CONSTRUTOR", Oficios.PEDREIRO: "MENOS_PEDREIRO", Oficios.REPRODUTOR: "MENOS_REPRODUTOR"}
# Quem não consegue chegar em casa morre onde está depois disto.
const ESPERA_PELA_CASA := 300.0
# Os casais que têm filhos vão envelhecer todos dentro deste tempo: avisa antes de a vila parar.
const AVISO_ANTES := 900.0
const ESPERA_DOS_REFUGIADOS := 1800.0
# Dois homens e duas mulheres, sem parentesco, com a vida adulta quase toda pela frente.
const REFUGIADOS := 4
# De 5 a 25 min de vida adulta: a infância entra na conta, pra nenhum chegar criança.
const IDADE_DO_REFUGIADO := Vector2(Familias.INFANCIA + 300.0, Familias.INFANCIA + 1500.0)
const FORA_DE_ALCANCE := ["suspenso", "caido", "em_chamas", "sair", "entrar"]

var v: Node3D

func _init(vila: Node3D) -> void:
	v = vila

# --- Quanto cada um vive ---------------------------------------------------------------------------

# Números seguidos caem longe um do outro na faixa. Sempre igual para a mesma pessoa.
func sortear(m) -> void:
	m.velhice_com = v.familias.INFANCIA + lerpf(VIDA_ADULTA.x, VIDA_ADULTA.y, fposmod(m.id * 0.754878, 1.0))
	m.morte_com = m.velhice_com + lerpf(VELHICE.x, VELHICE.y, fposmod(m.id * 0.569840, 1.0))

func falta_pra_velhice(m) -> float:
	return m.velhice_com - v.familias.idade(m)

# --- Conferência (familias.ETAPAS, a cada 5 s) -------------------------------------------------------

func conferir() -> void:
	if not v.deus.sabe("velhice"):
		return
	var sairam := {}
	var mortos := []
	for m in v.rotinas.moradores:
		if m.crianca:
			continue
		var idade: float = v.familias.idade(m)
		if not m.idoso:
			# Grávida espera o parto. Na mão, no ar, na porta ou no chão, espera a próxima conferência.
			if idade >= m.velhice_com and m.gravida_ate < 0.0 and ao_alcance(m):
				var oficio: String = m.oficio
				envelhecer(m)
				if oficio in PESADOS:
					sairam.get_or_add(oficio, []).append(m)
		elif idade >= m.morte_com and partir(m, idade):
			mortos.append(m)
	for oficio in sairam:
		avisar_saida(oficio, sairam[oficio])
	for m in mortos:
		morrer(m)
	if not mortos.is_empty():
		avisar_mortes(mortos)
	conferir_refugiados()

func ao_alcance(m) -> bool:
	return v.oficios.disponivel(m) and m.estado not in FORA_DE_ALCANCE

func envelhecer(m) -> void:
	virar_idoso(m)
	if m.par != null and not m.par.idoso:
		m.par.par = null
		m.par = null
	if m.oficio in PESADOS:
		v.oficios.dar(m, Oficios.LIVRE)
	# Larga a obra, o corte e a pedra na hora; com carga nas costas, termina a entrega.
	if m.carga == 0 and m.madeira == 0 and m.trigo == 0 and not m.frete.get("retirado", false):
		if not m.obra.is_empty() or (m.fonte and m.fonte not in v.lenha.pilhas):
			m.esperar()

# Só o jeito dele: o corpo de velho com cabelo branco (corpos.gd) e as costas curvas (animacao_aldeao.gd).
func virar_idoso(m) -> void:
	m.idoso = true
	Aparencia.envelhecer(m.corpo)
	m.cores = m.corpo.get_meta("cores", 0)

# --- Morte em casa ---------------------------------------------------------------------------------

# Manda pra casa quem chegou na hora. Verdadeiro quando já está na cama (ou no lugar da praça).
func partir(m, idade: float) -> bool:
	if not v.oficios.disponivel(m) or m.estado in ["suspenso", "caido", "em_chamas"]:
		return false
	m.partindo = true
	if m.estado in ["em_casa", "praca"] and m.trigo == 0:
		return true
	if m.estado != "sair" and idade >= m.morte_com + ESPERA_PELA_CASA:
		return true
	# O mesmo caminho do exausto: larga madeira e pedra em pilha, entrega o trigo e solta as reservas.
	v.sono.recolher(m)
	return false

func morrer(m) -> void:
	var corpo: Node3D = m.corpo
	var a_vista: bool = m.estado != "em_casa" and corpo.visible and not m.em_lote
	tirar(m)
	if a_vista:
		m.animar("Man_Death", 0.7)
		corpo.create_tween().tween_callback(corpo.queue_free).set_delay(4.0)
	else:
		corpo.queue_free()

# Sai da vila de vez, sem perder o que levava. O corpo fica com quem chamou (aqui e tutu_fome.gd).
func tirar(m) -> void:
	if m.cuida != null:
		v.creches.sair(m)
	var r = v.rotinas
	var corpo: Node3D = m.corpo
	if m.carga > 0 or m.madeira > 0:
		r.largar_carga(m)
	# O que não couber nos celeiros fica no chão, em feixe: os agricultores levam quando abrir espaço.
	v.celeiros.por_no_chao(v.celeiros.guardar(m.trigo, corpo.position), corpo.position, m.trigo_do_kit, m.fruta)
	m.trigo = 0
	m.esperar()
	v.familias.perder(m)
	r.moradores.erase(m)
	r.lugares_na_praca.erase(m)
	r.nasceu_alguem = true
	v.caixas.erase(corpo)
	if v.iluminado == corpo:
		v.destacar(null)
	if v.tutu.vitima == corpo:
		v.tutu.vitima = null

# --- Refugiados ------------------------------------------------------------------------------------

func conferir_refugiados() -> void:
	var f = v.familias
	if f.sem_saida_desde < 0.0 or f.agora() - f.sem_saida_desde < ESPERA_DOS_REFUGIADOS or f.tem_saida():
		return
	if chegar_refugiados():
		# A conta recomeça: outro grupo, só com mais 30 min inteiros sem saída.
		f.sem_saida_desde = -1.0
		f.avisar(v.tr("REFUGIADOS_CHEGARAM") % REFUGIADOS)

func chegar_refugiados() -> bool:
	var r = v.rotinas
	var onde = beira_da_vila()
	if onde == null:
		return false
	for i in REFUGIADOS:
		var q: Vector2i = r.perto(r.plano(onde) + Vector2.from_angle(TAU * i / REFUGIADOS) * 1.2)
		var solo = v.solo_em(Vector3(q.x, 0, q.y))
		var m = r.registrar(v.criar_aldeao(solo if solo != null else onde), null)
		v.familias.definir(m, i % 2 == 1, lerpf(IDADE_DO_REFUGIADO.x, IDADE_DO_REFUGIADO.y, fposmod(m.id * 0.618034, 1.0)))
		m.sem_tarefa = true
		if not r.ir(m, r.lugar_na_praca(m), "voltar"):
			m.esperar()
	r.nasceu_alguem = true
	return true

# Um ponto de grama longe do centro, com caminho até a praça: o mais longe que houver.
func beira_da_vila() -> Variant:
	var r = v.rotinas
	var centro: Vector2 = v.cidade.praca.centro
	var praca: Vector2i = r.perto(centro)
	var volta := randf() * TAU
	r.atualizar_rede()
	var raio: float = minf(r.raio_da_vila() + r.ARREDORES_ALEM, r.ARREDORES_MAXIMO)
	while raio > 8.0:
		for i in 12:
			var q := centro + Vector2.from_angle(volta + TAU * i / 12) * raio
			var solo = v.solo_em(Vector3(q.x, 0, q.y))
			if solo != null and r.livre_para_passeio(q) and not r.calcular_rota(solo, Vector3(praca.x, 0, praca.y), "voltar", 0.0).is_empty():
				return solo
		raio -= 8.0
	return v.solo_em(Vector3(praca.x, 0, praca.y))

# --- Textos ----------------------------------------------------------------------------------------

func avisar_saida(oficio: String, gente: Array) -> void:
	if gente.size() == 1:
		v.familias.avisar(v.tr(MENOS[oficio] + ("_F" if gente[0].mulher else "")))
	else:
		v.familias.avisar(v.tr(MENOS[oficio] + "_N") % gente.size())

func avisar_mortes(gente: Array) -> void:
	var texto: String = v.tr("MORREU_F" if gente[0].mulher else "MORREU") if gente.size() == 1 else v.tr("MORRERAM") % gente.size()
	var agricultores := gente.filter(func(m): return m.oficio == Oficios.AGRICULTOR).size()
	if agricultores > 0:
		texto += v.tr("MORREU_AGRICULTOR") if agricultores == 1 else v.tr("MORRERAM_AGRICULTORES") % agricultores
	v.familias.avisar(texto)

# Não sobrou ninguém que possa trabalhar ou crescer. Aqui a criança secreta nem existe, então dizer não a denuncia.
func so_idosos() -> bool:
	return v.rotinas.moradores.all(func(m): return m.idoso)

# --- Save ------------------------------------------------------------------------------------------

func dados_de(m) -> Dictionary:
	return {vida = {velhice = m.velhice_com, morte = m.morte_com, idoso = m.idoso}}

# Save sem o campo: vale a idade natural, mas ninguém abre idoso nem envelhece logo, e os mais velhos se espalham.
func restaurar(m, d: Dictionary) -> void:
	m.velhice_com = d.velhice
	m.morte_com = d.morte
	if d.idoso and not m.crianca:
		virar_idoso(m)

static func valido(d: Variant) -> bool:
	return d is Dictionary and d.get("idoso") is bool and ["velhice", "morte"].all(func(chave): return d.get(chave) is float and is_finite(d[chave])) \
		and d.velhice >= 600.0 and d.morte > d.velhice
