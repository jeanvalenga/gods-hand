extends RefCounted

# PROTÓTIPO DE SIMULAÇÃO (28 dez, ideias/31): não é código do jogo, não tem save, aviso nem tela.
# Lenha: ao anoitecer, cada casa com morador gasta CONSUMO de madeira dos armazéns. Sem lenha, quem dorme ali acorda com
# parte do cansaço. Começa depois do primeiro dia e do primeiro armazém pronto; depois de ligada, não desliga.
static var CONSUMO := 0
# Fica pra obra, além do que já está reservado.
static var RESERVA := 12
# Quanto do cansaço some numa noite sem lenha.
static var DESCANSO := 0.85
# O lenhador planta outra do mesmo tipo onde derrubou uma adulta.
static var REPLANTIO := false
# Proposta extra: quem não é pedreiro busca pedra solta só de vez em quando, um por vez, como já é no corte.
static var PEDRA_RARA := false

var v: Node3D
var ligada := false
var antes := false
var vez := 0
var frias := {}
# Medidas. `saiu`: madeira tirada das árvores, por quem.
var saiu := {lenhador = 0, livre = 0, outro = 0, tutu = 0, mao = 0}
var pedra := {pedreiro = 0, livre = 0, outro = 0}
var noites := []
var gastou := 0
var plantou := 0
var sem_lugar := 0

func _init(vila: Node3D) -> void:
	v = vila

func disponivel() -> int:
	var soma := 0
	for n in v.armazens.locais:
		var s = v.armazens.saldo(n, "madeira")
		soma += maxi(0, s.quantidade - s.reservado)
	return maxi(0, soma - RESERVA)

func atualizar() -> void:
	var noite: bool = v.ciclo.noite()
	if noite == antes:
		return
	antes = noite
	if not noite or CONSUMO <= 0:
		return
	if v.ciclo.dias >= 1 and not v.armazens.locais.is_empty():
		ligada = true
	if ligada:
		acender()

# Uma volta pelas casas, começando depois da última que recebeu.
func acender() -> void:
	frias.clear()
	var ocupadas: Dictionary = {}
	for m in v.rotinas.moradores:
		if m.casa != null:
			ocupadas[m.casa.get_parent()] = true
	var casas: Array = v.construcao.casas_em_ordem().filter(func(c): return ocupadas.has(c))
	var tem := disponivel()
	var acesas := 0
	for i in casas.size():
		var c = casas[(vez + i) % casas.size()]
		if tem >= CONSUMO:
			tem -= CONSUMO
			gastar(CONSUMO)
			acesas += 1
		else:
			frias[c] = true
	if not casas.is_empty():
		vez = (vez + acesas) % casas.size()
	noites.append([snappedf(v.ciclo.simulado / 60.0, 0.1), casas.size(), frias.size(), v.armazens.total("madeira")])

func gastar(qtd: int) -> void:
	gastou += qtd
	var locais: Array = v.armazens.locais.keys()
	locais.sort_custom(func(a, b): return v.armazens.saldo(a, "madeira").quantidade > v.armazens.saldo(b, "madeira").quantidade)
	for n in locais:
		var s = v.armazens.saldo(n, "madeira")
		var tira := mini(qtd, maxi(0, s.quantidade - s.reservado))
		s.quantidade -= tira
		qtd -= tira
		if tira > 0:
			v.armazens.exibir(n)
		if qtd <= 0:
			return

func fria(m) -> bool:
	return m.casa != null and frias.has(m.casa.get_parent())

func contar(m, tipo: String) -> void:
	var conta: Dictionary = saiu if tipo == "madeira" else pedra
	var dono := "lenhador" if tipo == "madeira" else "pedreiro"
	conta[dono if m.oficio == dono else "livre" if m.oficio == "" else "outro"] += 1

func plantar(modelo: String, onde: Vector3) -> void:
	if v.mata.cheia():
		return
	var p = v.solo_em(onde) if serve(onde) else v.mata.lugar(onde, Vector2(2.0, 10.0))
	if p == null:
		sem_lugar += 1
		return
	v.mata.criar(modelo, p)
	plantou += 1

func serve(p: Vector3) -> bool:
	return v.chao_de_arvore(p) and not v.rotinas.reservas.keys().any(func(n): return is_instance_valid(n) and v.rotinas.plano(p).distance_to(v.rotinas.plano(n.position)) < 2.0)
