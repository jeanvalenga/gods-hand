extends "res://tests/animo_sim.gd"
# A partida do zero de animo_sim, contando a lenha, a mata e a pedra (ambiente em lenha_medidas.gd).
var medidas = preload("res://tests/lenha_medidas.gd").new()

func lenhadores(pop: int) -> int:
	return mini(super(pop), int(medidas.numero("LENHADORES", 999)))

func administrar(v, pop: int) -> void:
	medidas.antes(v)
	super(v, pop)
	medidas.depois(v, self)

func extra(v, res: Dictionary) -> void:
	medidas.extra(v, res)
