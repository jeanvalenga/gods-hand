extends RefCounted

# Alcance no plano em metros, efeito no conforto da casa. Cada tipo entra uma vez.
const EFEITOS := {
	"Santuário": Vector2(18, 6), "Templo": Vector2(22, 4), "Creche": Vector2(30, 4),
	"Poço": Vector2(14, 3), "Recanto do Tutu": Vector2(18, 3),
	"Totem": Vector2(18, -6), "Pedreira": Vector2(20, -8),
}
const LIMITE := 15
const BONUS := 1.10
const FE_MINUTO := 1.0

var locais := {}
var com_crianca := {}
var casas := {}
var revisao := 0
var devocao := 0.0

func registrar(no: Node3D, tipo: String) -> void:
	if tipo in EFEITOS:
		locais.get_or_add(tipo, {})[no] = Vector2(no.position.x, no.position.z)
		mudou()
	elif tipo == "Casa":
		revisao += 1

func remover(no: Node3D, tipo: String) -> void:
	if tipo in locais:
		locais[tipo].erase(no)
		mudou()
	elif tipo == "Casa":
		casas.erase(no)
		com_crianca.erase(no)
		revisao += 1

func mudou() -> void:
	casas.clear()
	revisao += 1
	devocao = FE_MINUTO * (mini(2, locais.get("Totem", {}).size()) + mini(2, locais.get("Santuário", {}).size())) / 60.0

func familias(gente: Array) -> void:
	var agora := {}
	for m in gente:
		if m.crianca and m.casa != null:
			agora[m.casa.get_parent()] = true
	if agora != com_crianca:
		com_crianca = agora
		casas.clear()
		revisao += 1

func perto(tipo: String, p: Vector2) -> bool:
	if not locais.has(tipo):
		return false
	var raio: float = EFEITOS[tipo].x
	for no in locais[tipo]:
		if p.distance_squared_to(locais[tipo][no]) <= raio * raio:
			return true
	return false

func trabalho(p: Vector3) -> float:
	return BONUS if perto("Totem", Vector2(p.x, p.z)) else 1.0

# `obras` (tipo -> lugares) só vem da prévia: conta o prédio em obra como se já estivesse de pé.
func saldo(p: Vector2, crianca: bool, molde := "", onde := Vector2.ZERO, obras := {}) -> int:
	var soma := 0
	for tipo in EFEITOS:
		if tipo == "Creche" and not crianca:
			continue
		var e: Vector2 = EFEITOS[tipo]
		if (tipo == molde and p.distance_squared_to(onde) <= e.x * e.x) or perto(tipo, p) or obra_perto(tipo, p, obras) != Vector3.INF:
			soma += int(e.y)
	return clampi(soma, -LIMITE, LIMITE)

func conforto(casa: Node3D) -> int:
	if not casas.has(casa):
		casas[casa] = saldo(Vector2(casa.position.x, casa.position.z), com_crianca.has(casa))
	return casas[casa]

# O que o molde muda pra quem mora em `p`. Fora do alcance dele, nada.
func diferenca(p: Vector2, crianca: bool, tipo: String, onde: Vector2, obras := {}) -> int:
	if p.distance_to(onde) > EFEITOS[tipo].x:
		return 0
	return saldo(p, crianca, tipo, onde, obras) - saldo(p, crianca, "", Vector2.ZERO, obras)

# A obra mais perto que alcança `p`, ou INF.
func obra_perto(tipo: String, p: Vector2, obras: Dictionary) -> Vector3:
	var achada := Vector3.INF
	var menor: float = EFEITOS[tipo].x ** 2
	for lugar in obras.get(tipo, []):
		var d := p.distance_squared_to(Vector2(lugar.x, lugar.z))
		if d <= menor:
			menor = d
			achada = lugar
	return achada

# Os prédios que mexem com uma casa vazia em `p`, um por tipo como no saldo: [tipo, lugar, em obra]. O pronto vem
# antes da obra, que perto dele não soma nada.
func motivos(p: Vector2, obras: Dictionary) -> Array:
	var lista := []
	for tipo in EFEITOS:
		if tipo == "Creche":
			continue
		var de_pe := {tipo: locais.get(tipo, {}).keys().map(func(no): return no.position)}
		var lugar := obra_perto(tipo, p, de_pe)
		var em_obra := lugar == Vector3.INF
		if em_obra:
			lugar = obra_perto(tipo, p, obras)
		if lugar != Vector3.INF:
			lista.append([tipo, lugar, em_obra])
	return lista
