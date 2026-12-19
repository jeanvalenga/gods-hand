extends RefCounted

# M3 · Chacoalhar a mão: golpes rápidos e largos de um lado para o outro.
# O limite é alto para não disparar ao mover o mouse normalmente: cada golpe precisa
# cobrir 9% da largura da tela em até 0,3 s, e são 3 viradas em menos de 1 s.
const AMPLITUDE := 0.09
const DURACAO_GOLPE := 0.3
const JANELA := 1.0
const VIRADAS := 3
# Tremidas menores que isso no sentido contrário não contam como virada.
const TOLERANCIA := 12.0

var sentido := 0
var golpe := 0.0
var contra := 0.0
var inicio_golpe := 0.0
var viradas: Array[float] = []

func zerar() -> void:
	sentido = 0
	golpe = 0.0
	contra = 0.0
	viradas.clear()

# Devolve true quando completa o chacoalhão.
func registrar(dx: float, largura: float, agora: float) -> bool:
	if is_zero_approx(dx):
		return false
	var lado := signi(roundi(signf(dx)))
	if sentido == 0:
		sentido = lado
		golpe = absf(dx)
		inicio_golpe = agora
		return false
	if lado == sentido:
		golpe += absf(dx) + contra
		contra = 0.0
		return false
	contra += absf(dx)
	if contra < TOLERANCIA:
		return false
	var valeu := golpe >= largura * AMPLITUDE and agora - inicio_golpe <= DURACAO_GOLPE
	sentido = lado
	golpe = contra
	contra = 0.0
	inicio_golpe = agora
	if not valeu:
		viradas.clear()
		return false
	viradas.append(agora)
	while not viradas.is_empty() and agora - viradas[0] > JANELA:
		viradas.pop_front()
	if viradas.size() >= VIRADAS:
		zerar()
		return true
	return false
