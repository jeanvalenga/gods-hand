extends RefCounted

# O começo de cada ilha (ideia 25, rodada 5): plantou, a semente cai, a auréola se fecha nela, a árvore cresce do chão, as
# raízes correm, o calçamento sobe do centro pra fora, as pilhas aparecem e todo mundo se levanta.
# É só desenho. A vila já está fundada e gravada quando isto começa (semente.plantar), então fechar o jogo, salvar ou
# carregar no meio não perde nem repete nada, e nenhum valor da ilha pode ser mudado aqui: a árvore se mexe pelas peças
# dela, e as pilhas são cópias. Enquanto `v.nascendo`, avora.gd só chama `passo`, com o tempo de verdade.
const Modelo = preload("res://arvore_desejos.gd")
const Semente = preload("res://semente.gd")
# Segundos de cada parte: quando começa e quando acaba.
const QUEDA := [0.0, 0.5]
const TRONCO := [0.5, 3.3]
const RAIZES := [0.9, 3.9]
const FOLHAS := [2.0, 4.5]
const PEDRAS := [2.3, 4.8]
const PILHAS := [4.2, 5.4]
const DE_PE := [4.5, 5.5]
# As quatro ruas do começo saem do chão quando as pedras chegam na beira da praça.
const RUAS := [4.2, 5.4]
const RUA_ENTERRADA := 0.22
const FIM := 6.2
# Um clique pula, mas não o segundo de um clique duplo ao plantar.
const PULA_DEPOIS_DE := 0.7
# O tronco sobe girando: o quanto falta girar no começo, em radianos.
const TORCE := 1.9

var v
var t := 0.0
var semente: Node3D
var de := Vector3.ZERO
var centro := Vector3.ZERO
# [peça da árvore, lugar dela]
var pecas := []
# [pilha de verdade, cópia que aparece no lugar]
var pilhas := []
# As faixas das ruas do começo. Sobe a malha, não o modelo: o lugar dele vai no save.
var ruas := []
# Quando cada morador se levanta; quem já levantou sai.
var sentados := {}
var batendo := {}
var som_do_fim := false

func _init(vila, no: Node3D) -> void:
	v = vila
	semente = no
	de = no.position
	centro = v.centro_da_praca()
	v.nascendo = true
	# A árvore se veste do alinhamento de agora antes de qualquer peça sair do lugar.
	v.desejos.animar(0.0)
	for n in v.desejos.no.get_children():
		if n is GeometryInstance3D:
			pecas.append([n, n.transform])
	for o in v.construcao.historico:
		ruas.append(o.modelo.get_child(0))
	for n in v.lenha.pilhas:
		var copia := MeshInstance3D.new()
		copia.mesh = n.mesh
		copia.material_override = n.material_override
		copia.transform = n.transform
		v.add_child(copia)
		copia.hide()
		n.hide()
		pilhas.append([n, copia])
	for m in v.rotinas.moradores:
		sentados[m] = lerpf(DE_PE[0], DE_PE[1], randf())
		m.animar("Man_Sitting")
	v.som.tocar("brotar")
	# A praça nasceu na beirada da tela: a câmera desliza até ela. Mexer na câmera cancela, como nos avisos.
	v.levar_camera(centro)
	mostrar()

# De 0 a 1 dentro de uma parte.
func parte(qual: Array) -> float:
	return clampf((t - qual[0]) / (qual[1] - qual[0]), 0.0, 1.0)

# Passa um pouco do ponto e volta.
static func salta(k: float) -> float:
	var q := k - 1.0
	return 1.0 + 2.4 * q * q * q + 1.4 * q * q

func passo(real: float) -> void:
	for evento in v.eventos.duplicate():
		mouse(evento)
		if not v.nascendo:
			return
	v.eventos.clear()
	if v.com_foco:
		v.camera_pelo_teclado(real)
	v.deslizar_camera(real)
	v.ceu.atualizar(0.0)
	v.pintar_ceu()
	var antes := t
	t += real
	if antes < QUEDA[1] and t >= QUEDA[1]:
		bater_no_chao()
	if t >= FIM:
		return concluir()
	mostrar()
	v.tutu.animacao.atualizar(real, 0.0, false)
	for m in v.rotinas.moradores:
		if sentados.has(m) and t >= sentados[m]:
			sentados.erase(m)
			m.animar("Man_Idle")
			batendo[m] = t + 0.45
		elif batendo.has(m) and t >= batendo[m]:
			batendo.erase(m)
			m.animar("Man_Clapping")
		v.rotinas.detalhar_animacao(m, real, 0.0, false, true)
		m.postura.atualizar(v, m, real, v.tempo, m.corpo.position.distance_squared_to(v.camera.position))
	v.mao.atualizar(v, v.terreno(), real)

func mouse(evento: InputEventMouse) -> void:
	if not v.com_foco:
		return
	v.cursor = evento.position
	v.congelado_ate_mexer = false
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed and t > PULA_DEPOIS_DE:
			concluir()
		return
	if evento is InputEventMouseButton or evento.button_mask != 0:
		v.destino_da_camera = null
	v.camera_pelo_mouse(evento)
	v.atualizar_camera()

# O único momento pesado do começo é a grade de caminhos (uns 0,1 s). Feita aqui, some no baque da semente.
func bater_no_chao() -> void:
	v.rotinas.preparar_mapa()
	v.som.tocar("baque_madeira")
	var poeira: CPUParticles3D = preload("res://particulas.gd").new().particulas("d8c39a", 2.2, 2.4)
	poeira.amount = 48
	poeira.one_shot = true
	poeira.explosiveness = 0.9
	poeira.lifetime = 0.9
	poeira.spread = 65
	poeira.position = centro + Vector3.UP * 0.2
	poeira.finished.connect(poeira.queue_free)
	v.add_child(poeira)

# O desenho inteiro sai só de `t`: qualquer quadro pode ser mostrado sem os anteriores.
func mostrar() -> void:
	# A semente cai e entra no chão; o clarão dela cresce e se apaga enquanto o tronco sai.
	var cai := parte(QUEDA)
	var apaga := clampf((t - QUEDA[1]) / 1.5, 0.0, 1.0)
	semente.visible = apaga < 1.0
	semente.position = Vector3(lerpf(de.x, centro.x, cai), lerpf(de.y, centro.y - 0.5, cai * cai), lerpf(de.z, centro.z, cai))
	semente.rotation.y = 7.0 * cai * cai
	for nome in ["Casca", "Folha0", "Folha1"]:
		semente.get_node(nome).visible = cai < 1.0
	var clarao: Node3D = semente.get_node("Clarao")
	clarao.scale = Vector3.ONE * maxf(1.0 + 0.4 * cai + (3.2 * sqrt(apaga) if cai >= 1.0 else 0.0) - 4.4 * apaga * apaga, 0.01)
	# A auréola se fecha na semente e, com as pedras, corre de volta pra fora e some.
	# Depois da praça ela segue no mesmo passo até o fim da cena: a pedrinha solta mais longe só fica do tamanho certo quando
	# a frente passa uns 12,3 m, e parando antes ela saltava no último quadro (GPTÉCO, 27 dez).
	var frente := 1.6 + 9.9 * maxf((t - PEDRAS[0]) / (PEDRAS[1] - PEDRAS[0]), 0.0)
	if cai < 1.0:
		var c: Vector2 = preload("res://praca.gd").REGIAO.centro.lerp(Vector2(centro.x, centro.z), cai)
		v.semente.acender(1.0 + 0.6 * cai, c, lerpf(preload("res://praca.gd").REGIAO.raio, 0.6, cai * cai))
	else:
		var some := clampf((frente - 7.0) / 4.0, 0.0, 1.0)
		v.semente.acender(0.9 * (1.0 - some) if parte(PEDRAS) > 0.0 else 0.0, Vector2(centro.x, centro.z), frente + 0.6)
	crescer(parte(TRONCO), parte(RAIZES), parte(FOLHAS), frente)
	for nome in ["Piso", "Soltas"]:
		v.calcada.get_node(nome).material_override.set_shader_parameter("nasce", frente)
	for faixa in ruas:
		faixa.visible = t >= RUAS[0]
		faixa.position.y = -RUA_ENTERRADA * (1.0 - smoothstep(0.0, 1.0, parte(RUAS)))
	for i in pilhas.size():
		var k := clampf((parte(PILHAS) * (pilhas.size() + 3) - i) / 4.0, 0.0, 1.0)
		var copia: Node3D = pilhas[i][1]
		copia.visible = k > 0.0
		copia.basis = pilhas[i][0].basis.scaled(Vector3.ONE * maxf(salta(k), 0.02))

# A forma, a cor e o tamanho final são os do modelo: aqui ele só chega até lá.
func crescer(tronco: float, raizes: float, folhas: float, frente: float) -> void:
	var k := 1.0 - pow(1.0 - tronco, 2.6)
	var alto := maxf(k, 0.001)
	var largo := maxf(0.30 * minf(tronco * 5.0, 1.0) + 0.70 * smoothstep(0.0, 1.0, tronco), 0.001)
	var tudo := Transform3D(Basis(Vector3.UP, -TORCE * (1.0 - k)).scaled(Vector3(largo, alto, largo)), Vector3.ZERO)
	for par in pecas:
		if par[0].name == "Tigelas":
			# Os braseiros sobem no lugar deles, quando as pedras chegam.
			var sobe := clampf((frente - 5.2) / 1.4, 0.0, 1.0)
			par[0].transform = Transform3D(Basis(), Vector3.DOWN * 1.5 * (1.0 - salta(sobe))) * par[1]
		else:
			par[0].transform = tudo * par[1]
	Modelo.brotar(lerpf(0.9, 5.2, raizes) if raizes < 1.0 else INF, 1.0 - folhas)

# O fim, chegando nele ou pulando: tudo no lugar, a vila começa a andar. Pode ser chamado a qualquer momento.
func concluir() -> void:
	if not v.nascendo:
		return
	v.nascendo = false
	if t < QUEDA[1]:
		v.rotinas.preparar_mapa()
	v.eventos.clear()
	# O clique que pulou não vale pra mais nada: o jogo espera o próximo.
	v.aguardar_pressao = true
	semente.queue_free()
	for par in pecas:
		par[0].transform = par[1]
	Modelo.brotar(INF, 0.0)
	v.desejos.refazer = true
	for nome in ["Piso", "Soltas"]:
		v.calcada.get_node(nome).material_override.set_shader_parameter("nasce", 1000.0)
	v.semente.acender(0.0)
	for faixa in ruas:
		faixa.show()
		faixa.position.y = 0.0
	for par in pilhas:
		par[0].show()
		par[1].queue_free()
	for m in v.rotinas.moradores:
		m.animar("Man_Idle")
	v.som.tocar("vitoria")
	v.semente.mostrar_tela()
