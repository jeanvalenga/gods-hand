extends RefCounted

# T1 · O que é do deus e vale para todas as cidades: fé, Essência, conhecimentos, alinhamento,
# milagres aprendidos e o aprendizado do Tutu. Os módulos antigos (rotinas.fe, milagres.alinhamento,
# tutu.bondade) leem e gravam aqui.

var fe := 20.0
var essencia := 0
var conhecimentos: Array[String] = []
var alinhamento := 0
var milagres: Array[String] = ["Chuva", "Fogo"]
# Chance de o Tutu ajudar, de -1 a 1, aprendida com carinho e tapa.
var bondade_tutu := 0.0

func dados() -> Dictionary:
	return {fe=fe, essencia=essencia, conhecimentos=conhecimentos.duplicate(), alinhamento=alinhamento,
		milagres=milagres.duplicate(), bondade_tutu=bondade_tutu}

func carregar(d: Dictionary) -> void:
	fe = d.fe
	essencia = d.get("essencia", 0)
	conhecimentos.assign(d.get("conhecimentos", []))
	alinhamento = d.alinhamento
	milagres.assign(d.get("milagres", ["Chuva", "Fogo"]))
	bondade_tutu = d.get("bondade_tutu", 0.0)
