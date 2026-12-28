extends "res://tests/cidade_sim.gd"
# A vila grande já de pé (GENTE=160 ou 300) de cidade_sim, sem encomenda e sem esvaziar armazém, com a lenha.
var medidas = preload("res://tests/lenha_medidas.gd").new()

func lenhadores(pop: int) -> int:
	return int(medidas.numero("LENHADORES", super(pop)))

func esvaziar(_v) -> void:
	pass

func encher(_v) -> void:
	pass

func encomendar(_v, res: Dictionary) -> bool:
	res.projeto = 0.0
	return false

func administrar(v, pop: int) -> void:
	medidas.antes(v)
	if not medidas.cortou(v):
		super(v, pop)
		medidas.depois(v, self)

func extra(v, res: Dictionary) -> void:
	medidas.extra(v, res)
