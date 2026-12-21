extends Node3D

# Somente a representação do material. A obra continua dona dos valores.
var quantidade := {}
var proximo_consumo := INF
var montes := {}

func _init(vila: Node3D, obra: Dictionary, raio: float) -> void:
	name = "Canteiro"
	position = obra.alvo
	rotation.y = obra.modelo.rotation.y
	for tipo in obra.custo:
		if obra.custo[tipo] <= 0:
			continue
		var monte := MeshInstance3D.new()
		monte.name = tipo
		monte.visible = false
		add_child(monte)
		montes[tipo] = monte
		# Prolongar a direção oposta ao posto até a borda do lote girado.
		var posto: Vector3 = vila.rotinas.posto_de_obra(obra,2 if tipo == "madeira" else 1)
		var direcao := basis.inverse() * (position - posto)
		monte.position = direcao * (raio / maxf(absf(direcao.x),absf(direcao.z)))
		var solo = vila.solo_em(transform * monte.position)
		if solo != null:
			monte.position.y = solo.y - position.y
		monte.scale = Vector3.ONE * minf(1.0, raio * 0.65)

static func consumido(o: Dictionary, tipo: String) -> int:
	return floori(o.custo[tipo] * o.feito / o.total)

static func restante(o: Dictionary, tipo: String) -> int:
	return maxi(0, o.entregue[tipo] - consumido(o,tipo))

# Chamado na entrega, na restauração ou ao cruzar o próximo consumo inteiro.
func atualizar(o: Dictionary, lenha) -> void:
	proximo_consumo = INF
	for tipo in montes:
		var custo: int = o.custo[tipo]
		var usado := consumido(o,tipo)
		if usado < custo:
			proximo_consumo = minf(proximo_consumo, (usado+1)*o.total/custo)
		var qtd := restante(o,tipo)
		if quantidade.get(tipo,-1) == qtd:
			continue
		quantidade[tipo] = qtd
		var monte: MeshInstance3D = montes[tipo]
		monte.visible = qtd > 0
		if qtd > 0:
			var nivel := clampi(ceili(4.0*qtd/custo),1,4)
			monte.mesh = lenha.modelo(nivel) if tipo == "madeira" else lenha.modelo_pedra(nivel)
