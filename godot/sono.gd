extends RefCounted

# Fase 4 · Rodada 4E (desenho aprovado pelo Jean em 23 dez, ideia 22; cuidados dele e do GPTÉCO em 24 dez): o sono.
# O cansaço de cada pessoa são segundos acordada, no tempo da simulação. É conta de data, não contador: guarda o
# cansaço num instante (m.cansaco, m.sono_em) e soma ou tira o que passou desde então. Um dia inteiro acordado dá
# 900 s, e dormir devolve aos poucos, pelo tempo dormido: em casa zera, na praça só até a metade. Entrar e sair não
# muda quase nada.
# Cansado (CANSADO): boceja e fica um pouco mais lento. Exausto (EXAUSTO): larga o serviço com todas as reservas e
# vai dormir, até de dia. Um dia comum não chega ao primeiro, nem pra quem mora longe.
# Vale igual pra criança; a idade é outra data (familias.gd), então dormir não atrasa o crescimento.
# A pessoa acorda sozinha ao mudar de estado (Morador.estado), então ninguém dorme andando.

const CANSADO := 1200.0
const EXAUSTO := 1650.0
# Ritmo de quem está quase exausto. Junto com a fome, nunca abaixo de PISO.
const RITMO_CANSADO := 0.85
const PISO := 0.4
# Cansaço que some por segundo dormido. Em casa, 90 s tiram um dia inteiro: com fome a volta pra casa é lenta, e
# quem deita no fim da noite ainda precisa levantar descansado.
const EM_CASA := 10.0
const NA_PRACA := 5.0
# O exausto que dorme de dia em casa levanta com isto, sem esperar zerar. Na praça, com a metade.
const LEVANTA_COM := 600.0
# Cada pessoa é conferida uma vez neste tempo, em rodízio: poucas por passo, sem engasgo.
const ENTRE_CONFERENCIAS := 5.0
# Já chegando com a carga: termina a entrega antes de dormir.
const ENTREGA_PERTO := 15.0
const OCUPADO := ["suspenso", "caido", "em_chamas", "fugir", "olhar", "desocupar"]

var v: Node3D
var vez := 0
var saldo := 0.0

func _init(vila: Node3D) -> void:
	v = vila

func agora() -> float:
	return v.ciclo.simulado

# Segundos acordado que faltam descansar, de 0 a EXAUSTO.
func cansaco(m) -> float:
	var passou: float = agora() - m.sono_em
	if m.dormindo:
		return maxf(m.piso_do_sono, m.cansaco - passou * (EM_CASA if m.estado == "em_casa" else NA_PRACA))
	return clampf(m.cansaco + passou, 0.0, EXAUSTO)

static func ritmo_com(cansaco_: float) -> float:
	return lerpf(1.0, RITMO_CANSADO, clampf(inverse_lerp(CANSADO, EXAUSTO, cansaco_), 0.0, 1.0))

# --- Deitar e acordar ------------------------------------------------------------------------------

func deitar(m) -> void:
	var c := cansaco(m)
	m.cansaco = c
	m.sono_em = agora()
	m.piso_do_sono = piso(m, c)
	m.dormindo = true

# Até onde esta cama descansa: a de casa zera, a do frio deixa uma parte (lareira.gd) e a da praça, a metade. De dia o frio
# da noite passada não conta.
func piso(m, c: float) -> float:
	if m.estado != "em_casa":
		return c * 0.5
	return c * (1.0 - v.lareira.DESCANSO) if v.rotinas.noite and m.pouso != null and v.lareira.fria(m.pouso.get_parent()) else 0.0

func acordar(m) -> void:
	var c := cansaco(m)
	m.cansaco = c
	m.sono_em = agora()
	m.dormindo = false
	m.vigor = ritmo_com(c)

# --- Conferência -----------------------------------------------------------------------------------

func atualizar(dt: float) -> void:
	var gente: Array = v.rotinas.moradores
	if gente.is_empty():
		return
	saldo = minf(saldo + gente.size() * dt / ENTRE_CONFERENCIAS, gente.size())
	while saldo >= 1.0:
		saldo -= 1.0
		vez = (vez + 1) % gente.size()
		conferir(gente[vez])

# A manhã começa a pagar no amanhecer, mesmo no caminho de volta ou já exausto.
# A exaustão mantém seu próprio prazo. Só levanta depois dos dois.
func pagar_turno(m, dt: float) -> void:
	m.divida_turno = maxf(0.0, m.divida_turno - dt)
	if m.divida_turno > 0.0:
		return
	conferir(m)
	if not m.recolhido and m.estado == "voltar":
		m.esperar()

func conferir(m) -> void:
	if not v.deus.sabe("sono"):
		restaurar(m, null)
		return
	var c := cansaco(m)
	if m.exausto and m.dormindo and c <= maxf(m.piso_do_sono, LEVANTA_COM):
		m.exausto = false
	elif c >= EXAUSTO:
		m.exausto = true
	var na_cama: bool = m.estado in ["em_casa", "praca"]
	if na_cama and (v.rotinas.noite or m.exausto or m.repouso_turno):
		if not m.dormindo:
			deitar(m)
		return
	if m.dormindo:
		acordar(m)
	m.vigor = ritmo_com(c)
	if m.exausto or m.repouso_turno:
		recolher(m)

# O exausto larga tudo e vai dormir. Madeira e pedra viram pilha aos pés dele (nada se perde); quem já está chegando
# e quem leva trigo, que não tem pilha no chão, entregam primeiro. Quem não pode agora fica pra próxima conferência.
func recolher(m) -> void:
	var r = v.rotinas
	if m.estado in OCUPADO or m.estado in ["em_casa", "praca", "voltar", "entrar"] or m.cambaleio > 0 or not v.oficios.disponivel(m):
		return
	if m.trigo > 0:
		# A vaga no campo já fica pra outro.
		m.campo = null
		m.socorro = false
		if m.estado in ["levar_trigo", "devolver_trigo"] or (m.estado in ["espera", "sair"] and v.celeiros.aceita(1)):
			return
	elif m.estado == "entregar" and r.comprimento_da_rota(m.caminho, r.plano(m.corpo.position)) <= ENTREGA_PERTO:
		return
	if m.carga > 0 or m.madeira > 0:
		r.largar_carga(m)
	m.sem_vaga = false
	var na_porta: bool = m.estado == "sair" and m.pouso != null
	# Solta frete, vaga de entrega, árvore, tronco, pilha, campo, obra e trecho.
	m.esperar()
	if na_porta:
		r.atravessar_porta(m, true)
	elif not r.voltar(m):
		# Sem caminho até a cama: dorme sentado ali mesmo.
		r.descansar_na_praca(m)
	m.sem_tarefa = true

# --- Texto e save ----------------------------------------------------------------------------------

# Continuação da dica do aldeão apontado. Descansado, nada.
func texto(m) -> String:
	if m.dormindo:
		return v.tr("SONO_DORMINDO")
	if m.exausto:
		return v.tr("SONO_EXAUSTO")
	return v.tr("SONO_CANSADO") if m.vigor < 1.0 else ""

# `cama`: o piso do sono de quem está dormindo.
func dados_de(m) -> Dictionary:
	var d := {cansaco = cansaco(m), exausto = m.exausto}
	if m.divida_turno > 0.0:
		d.turno = m.divida_turno
	if m.dormindo:
		d.cama = m.piso_do_sono
	return d

# Depois de o estado voltar. Save sem o campo: todos descansados.
func restaurar(m, d: Variant) -> void:
	m.dormindo = false
	m.piso_do_sono = 0.0
	m.sono_em = agora()
	m.cansaco = d.cansaco if d is Dictionary else 0.0
	m.divida_turno = d.get("turno", 0.0) if d is Dictionary else 0.0
	m.exausto = d.exausto if d is Dictionary else false
	m.vigor = ritmo_com(m.cansaco)
	if d is Dictionary and d.has("cama") and m.estado in ["em_casa", "praca"]:
		m.piso_do_sono = d.cama
		m.dormindo = true

static func valido(d: Variant) -> bool:
	return d is Dictionary and segundos(d.get("turno", 0.0)) and segundos(d.get("cansaco")) and d.get("exausto") is bool and (not d.has("cama") or (segundos(d.cama) and d.cama <= d.cansaco))

static func segundos(x: Variant) -> bool:
	return x is float and x >= 0.0 and x <= EXAUSTO
