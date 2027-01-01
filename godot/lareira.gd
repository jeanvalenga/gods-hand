extends RefCounted

# Lenha (Jean e GPTÉCO, 28 dez; números na ideia 31): ao entardecer, cada casa com gente gasta CONSUMO de madeira dos armazéns.
# Quem não recebe passa a noite no frio: janela apagada e descanso pior (sono.deitar). Começa no segundo dia, com o primeiro
# armazém pronto, e daí em diante não desliga: demolir o armazém não livra ninguém. Pilha no chão não esquenta casa.
# Faltando, a vez roda: a volta seguinte começa depois da última casa que recebeu.
const CONSUMO := 2
# Fica no armazém pra obra, além do que já está reservado.
const RESERVA := 12
# Parte do cansaço que some numa noite no frio. Com 85% ninguém sentia; com 50%, a terceira noite seguida deixa exausto.
const DESCANSO := 0.65

# As suítes que medem estoque ou sono desligam.
static var ligada := true

var v: Node3D
var comecou := false
# O dia (ciclo.dias) da última volta.
var paga := -1
var vez := 0
# Casas no frio, e as que voltaram a ter lenha hoje: nelas a luz acende devagar (ceu.gd).
var cobradas := {}
var frias := {}
var voltaram := {}

func _init(vila: Node3D) -> void:
	v = vila

func atualizar() -> void:
	if not ligada or v.ciclo.dias < 1 or paga == v.ciclo.dias or v.ciclo.periodo() != "entardecer":
		return
	comecou = comecou or not v.armazens.locais.is_empty()
	if comecou:
		acender()

func ocupadas() -> Array:
	var com_gente := {}
	for m in v.rotinas.moradores:
		if m.casa != null:
			com_gente[m.casa.get_parent()] = true
	return v.construcao.casas_em_ordem().filter(func(c): return com_gente.has(c))

func acender() -> void:
	paga = v.ciclo.dias
	var antes := frias
	frias = {}
	voltaram = {}
	var casas := ocupadas()
	cobradas.clear()
	var recebem := mini(disponivel() / CONSUMO, casas.size())
	gastar(recebem * CONSUMO)
	for i in casas.size():
		var casa: Node3D = casas[(vez + i) % casas.size()]
		cobradas[casa] = true
		if i >= recebem:
			frias[casa] = true
		elif antes.has(casa):
			voltaram[casa] = true
	if not casas.is_empty():
		vez = (vez + recebem) % casas.size()
	# Um exausto pode já ter entrado antes da cobrança.
	for m in v.rotinas.moradores:
		if m.estado == "em_casa":
			receber_visita(m)

func receber_visita(m) -> void:
	if not ligada or not comecou or paga != v.ciclo.dias or m.cama == null or m.cama == m.casa:
		return
	var casa: Node3D = m.cama.get_parent()
	if casa in cobradas:
		return
	cobradas[casa] = true
	if disponivel() >= CONSUMO:
		gastar(CONSUMO)
	else:
		frias[casa] = true

# O que a obra da bandeira espera também fica.
func disponivel() -> int:
	var soma := 0
	for n in v.armazens.locais:
		soma += livre(n)
	return maxi(0, soma - maxi(RESERVA, v.suprimentos.guardado.get("madeira", 0)))

func livre(n: Node3D) -> int:
	var s = v.armazens.saldo(n, "madeira")
	return maxi(0, s.quantidade - s.reservado)

# Do armazém mais cheio pro mais vazio.
func gastar(qtd: int) -> void:
	var locais: Array = v.armazens.locais.keys()
	locais.sort_custom(func(a, b): return livre(a) > livre(b))
	for n in locais:
		var tira := mini(qtd, livre(n))
		if tira > 0:
			v.armazens.saldo(n, "madeira").quantidade -= tira
			v.armazens.exibir(n)
			qtd -= tira

func fria(predio) -> bool:
	return frias.has(predio)

# Quantas passaram frio na última volta e continuam com gente.
func no_frio() -> int:
	return v.construcao.casas_em_ordem().filter(fria).size()

# A madeira da próxima volta: 0 enquanto a lenha não começou.
func por_noite() -> int:
	return ocupadas().size() * CONSUMO if ligada and (comecou or v.ciclo.dias >= 1) else 0

# --- Tela e save -----------------------------------------------------------------------------------

func dica_do_armazem() -> String:
	var quanto := por_noite()
	return "" if quanto == 0 else v.tr("SALDO_LENHA_PROXIMA" if paga == v.ciclo.dias else "SALDO_LENHA") % quanto

func dados() -> Dictionary:
	if not comecou:
		return {}
	var casas: Array = v.construcao.casas_em_ordem()
	return {paga = paga, vez = vez, cobradas = range(casas.size()).filter(func(i): return casas[i] in cobradas), frias = range(casas.size()).filter(func(i): return fria(casas[i]))}

# Depois das casas.
func carregar(d: Variant) -> void:
	comecou = d is Dictionary
	paga = d.paga if comecou else -1
	vez = d.vez if comecou else 0
	frias = {}
	voltaram = {}
	var casas: Array = v.construcao.casas_em_ordem()
	cobradas.clear()
	for i in (d.cobradas if comecou else []):
		if i < casas.size():
			cobradas[casas[i]] = true
	for i in (d.frias if comecou else []):
		if i < casas.size():
			frias[casas[i]] = true

static func valida(d: Variant) -> bool:
	return d is Dictionary and d.get("paga") is int and d.get("vez") is int and d.vez >= 0 and d.get("frias") is Array \
		and d.get("cobradas") is Array and d.cobradas.all(func(i): return i is int and i >= 0) \
		and d.frias.all(func(i): return i is int and i >= 0)
