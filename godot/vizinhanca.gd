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

func saldo(p: Vector2, crianca: bool, molde := "", onde := Vector2.ZERO) -> int:
	var soma := 0
	for tipo in EFEITOS:
		if tipo == "Creche" and not crianca:
			continue
		var e: Vector2 = EFEITOS[tipo]
		if (tipo == molde and p.distance_squared_to(onde) <= e.x * e.x) or perto(tipo, p):
			soma += int(e.y)
	return clampi(soma, -LIMITE, LIMITE)

func conforto(casa: Node3D) -> int:
	if not casas.has(casa):
		casas[casa] = saldo(Vector2(casa.position.x, casa.position.z), com_crianca.has(casa))
	return casas[casa]

func diferenca(casa: Node3D, tipo: String, onde: Vector2) -> int:
	var p := Vector2(casa.position.x, casa.position.z)
	return saldo(p, com_crianca.has(casa), tipo, onde) - conforto(casa)

# A mesma conta pra uma casa em obra, sem criança e fora do cache: só a prévia usa, a obra não dá conforto a ninguém.
func diferenca_vazia(p: Vector2, tipo: String, onde: Vector2) -> int:
	return saldo(p, false, tipo, onde) - saldo(p, false)
