extends RefCounted

# A dica do que está sob a mão só aparece depois de um instante com o cursor quieto em cima dele.
const ESPERA := 0.4
var apontado
var inicio := Vector2.ZERO
var tempo := 0.0

func pronta(alvo, cursor: Vector2, dt: float) -> bool:
	if alvo != apontado or inicio.distance_to(cursor) > 5:
		apontado = alvo
		inicio = cursor
		tempo = 0
	if alvo == null:
		return false
	tempo += dt
	return tempo >= ESPERA
