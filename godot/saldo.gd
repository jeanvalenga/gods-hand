extends RefCounted

# O depósito mantém o dicionário da cidade. Uma pilha ou outro local
# pode ter estoque próprio. Reservas não retiram material até a coleta.
var tipo: String
var estoque: Dictionary
var limite: int
var reservas := {}
var quantidade: int:
	get: return estoque.get(tipo, 0)
	set(valor): estoque[tipo] = valor
var reservado: int:
	get: return reservas.values().reduce(func(a,b): return a+b, 0)

func _init(material: String, capacidade: int, local := {}) -> void:
	tipo = material
	limite = capacidade
	estoque = local

func receber(unidades: int) -> int:
	var aceitas := clampi(unidades, 0, vagas())
	quantidade += aceitas
	return unidades - aceitas

func reservar(dono: int, unidades: int) -> int:
	reservas.erase(dono)
	var n := clampi(unidades, 0, maxi(0, quantidade - reservado))
	if n > 0:
		reservas[dono] = n
	return n

func retirar(dono: int) -> int:
	var n := mini(quantidade, reservas.get(dono, 0))
	reservas.erase(dono)
	quantidade -= n
	return n

# As viagens reservam espaço livre. Não alteram o estoque antes da chegada.
var entradas := {}
var a_caminho: int:
	get: return entradas.values().reduce(func(a,b): return a+b, 0)

func vagas() -> int:
	return maxi(0, limite - quantidade - a_caminho)

func reservar_entrada(dono: int, qtd: int) -> int:
	entradas.erase(dono)
	var n := mini(qtd, vagas())
	if n > 0:
		entradas[dono] = n
	return n
