extends RefCounted

const HUD = preload("res://hud.gd")

class Morador:
	var corpo: Node3D
	var casa: Node3D
	var tipo: String
	var fonte: Node3D
	var alvo: Vector3
	var caminho := PackedVector2Array()
	var estado := "espera"
	var tempo := 0.0
	var carga := 0
	var pacote := Node3D.new()
	var viagens := 0
	var obra: Dictionary = {}
	var posto := 0
	var trecho := -1
	var madeira := 0
	var ja_rezou := false
	var brilho: CPUParticles3D

	func animar(nome: String, ritmo := 1.0) -> void:
		var player: AnimationPlayer = corpo.get_node("AnimationPlayer")
		player.speed_scale = ritmo
		if player.current_animation != nome and player.has_animation(nome):
			player.get_animation(nome).loop_mode = Animation.LOOP_NONE if nome == "Man_Death" else Animation.LOOP_LINEAR
			player.play(nome, 0.2)

	func esperar() -> void:
		estado = "espera"
		brilho.emitting = false
		tempo = randf_range(1, 5)
		caminho.clear()
		fonte = null
		obra = {}
		trecho = -1
		animar("Man_Idle")

var vila: Node3D
var moradores: Array[Morador] = []
var estoque := {"madeira": 4, "pedra": 2}
var reservas: Dictionary[Node3D, int] = {}
var fe := 20.0
var mapa := AStarGrid2D.new()
var temporarios: Array[Vector2i] = []
var painel := Label.new()

func _init(cena: Node3D) -> void:
	vila = cena
	HUD.legenda(painel, "ffdf93", 18)
	painel.grow_horizontal = Control.GROW_DIRECTION_END
	painel.position = Vector2(18, 16)
	vila.add_child(painel)
	var casas: Array = vila.construcao.casas_em_ordem()
	for objeto: Node3D in vila.caixas:
		if objeto.scene_file_path != vila.ALDEAO.resource_path:
			reservas[objeto] = 20 if objeto.scene_file_path.ends_with("/pedra.glb") else 12
			continue
		registrar(objeto, vila.construcao.ponto_de_uso(casas[moradores.size()], "entrada"))

func nascer(casa: Node3D) -> Morador:
	var entrada := vila.construcao.ponto_de_uso(casa, "entrada") as Node3D
	var ponto = vila.solo_em(entrada.global_position)
	return registrar(vila.criar_aldeao(ponto if ponto != null else entrada.global_position), entrada)

# A grade desvia do retângulo que envolve a casa. Em casas giradas a
# porta fica dentro desse retângulo. Só o morador faz o trecho final.
func frente_da_casa(m: Morador) -> Vector3:
	var porta := m.casa.global_position
	var centro: Vector3 = m.casa.get_parent().global_position
	var frente := (porta - centro).slide(Vector3.UP).normalized()
	for distancia in [1.7, 1.2, 0.7]:
		var ponto := porta + frente * float(distancia)
		if vila.fixos.any(func(lote): return lote.has_point(plano(ponto))):
			continue
		var solo = vila.solo_em(ponto)
		if solo != null:
			return solo
	return porta

func atravessar_porta(m: Morador, entrando: bool) -> void:
	m.estado = "entrar" if entrando else "sair"
	m.alvo = m.casa.global_position if entrando else frente_da_casa(m)
	m.caminho = PackedVector2Array([plano(m.alvo)])
	m.corpo.show()
	m.animar("Man_Walk")

func ocupar_casa(casa: Node3D) -> void:
	var m := nascer(casa)
	m.corpo.position = frente_da_casa(m)
	atravessar_porta(m, true)

func registrar(objeto: Node3D, entrada: Node3D, tipo := "") -> Morador:
	var m := Morador.new()
	m.corpo = objeto
	m.brilho = CPUParticles3D.new()
	m.brilho.emitting = false
	m.brilho.position = Vector3.UP * 6
	m.brilho.amount = 5
	m.brilho.lifetime = 1.8
	m.brilho.direction = Vector3.UP
	m.brilho.gravity = Vector3.ZERO
	m.brilho.initial_velocity_min = 1.5
	m.brilho.initial_velocity_max = 2
	var luz := SphereMesh.new()
	var ouro := StandardMaterial3D.new()
	ouro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ouro.albedo_color = Color("ffe39a")
	luz.material = ouro
	m.brilho.mesh = luz
	m.brilho.scale_amount_min = 0.09
	m.brilho.scale_amount_max = 0.16
	m.corpo.add_child(m.brilho)
	m.casa = entrada
	m.tipo = "pedra" if moradores.size() % 3 == 1 else "madeira"
	if not tipo.is_empty():
		m.tipo = tipo
	m.tempo = (moradores.size() % 3) * 0.5 + 0.3
	preparar_carga(m)
	moradores.append(m)
	return m

func preparar_carga(m: Morador) -> void:
	m.pacote.position = Vector3(0, 3, -1)
	m.pacote.hide()
	m.corpo.add_child(m.pacote)
	for i in (3 if m.tipo == "pedra" else 4):
		var item := MeshInstance3D.new()
		var material := StandardMaterial3D.new()
		if m.tipo == "pedra":
			var pedra := SphereMesh.new()
			pedra.radial_segments = 6
			pedra.rings = 3
			item.mesh = pedra
			item.scale = Vector3(1, 0.45, 0.9)
			item.position = Vector3([-0.45, 0.45, 0][i], 0.65 if i == 2 else 0.0, 0)
			material.albedo_color = Color("87909e")
		else:
			var tora := CylinderMesh.new()
			tora.radial_segments = 8
			item.mesh = tora
			item.rotation.z = PI / 2
			item.scale = Vector3(0.56, 1.25, 0.56)
			item.position = Vector3(0, floori(i / 2.0) * 0.56, -(i % 2) * 0.56)
			material.albedo_color = Color("95532c")
		item.material_override = material
		item.hide()
		m.pacote.add_child(item)

func preparar_mapa() -> void:
	mapa.region = Rect2i(-150, -150, 301, 301)
	mapa.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	mapa.update()
	var gato: AStarGrid2D = vila.tutu.mapa
	gato.region = mapa.region
	gato.diagonal_mode = mapa.diagonal_mode
	gato.update()
	for x in range(-150, 151):
		for z in range(-150, 151):
			var solo = vila.solo_em(Vector3(x, 0, z))
			if solo == null or solo.y < 0.8:
				mapa.set_point_solid(Vector2i(x,z))
				gato.set_point_solid(Vector2i(x,z))
	for i in vila.fixos.size():
		if i != vila.indice_tutu:
			marcar(vila.fixos[i])
	mover_tutu(vila.fixos[vila.indice_tutu])

# Desmarcar somente as células que o gato ocupou sobre terreno livre.
func mover_tutu(lote: Rect2) -> void:
	for p in temporarios:
		mapa.set_point_solid(p, false)
	temporarios.clear()
	var margem := lote.grow(0.65)
	for x in range(ceili(margem.position.x), floori(margem.end.x)+1):
		for z in range(ceili(margem.position.y), floori(margem.end.y)+1):
			var p := Vector2i(x,z)
			if mapa.is_in_boundsv(p) and not mapa.is_point_solid(p):
				temporarios.append(p)
				mapa.set_point_solid(p)

func marcar(lote: Rect2) -> void:
	vila.tutu.bloquear(lote)
	var margem := lote.grow(0.65)
	for x in range(ceili(margem.position.x), floori(margem.end.x)+1):
		for z in range(ceili(margem.position.y), floori(margem.end.y)+1):
			temporarios.erase(Vector2i(x,z))
			mapa.set_point_solid(Vector2i(x,z))

func bloquear(lote: Rect2) -> void:
	if mapa.region.size == Vector2i.ZERO:
		return
	marcar(lote)
	for m in moradores:
		if Array(m.caminho).any(func(p): return lote.grow(0.8).has_point(p)):
			m.esperar()

func recrutar() -> void:
	for m in moradores:
		if m.estado in ["buscar","trabalhar","espera"] and m.carga == 0 and m.corpo != vila.segurado and m.corpo not in vila.voos:
			m.esperar()
			m.tempo = 0
			return

func plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

# Procurar um ponto acessível na borda do destino, nunca no interior do lote.
func perto(p: Vector2, minimo := 0.0, grade: AStarGrid2D = mapa) -> Vector2i:
	for raio in range(16):
		for i in maxi(1, raio * 8):
			var q := Vector2i((p + Vector2.RIGHT.rotated(TAU*i/maxi(1, raio*8))*raio).round())
			if grade.is_in_boundsv(q) and not grade.is_point_solid(q) and p.distance_to(q) >= minimo:
				return q
	return Vector2i(999,999)

func ir(m: Morador, local: Vector3, estado: String, minimo := 0.0) -> bool:
	var a := perto(plano(m.corpo.position))
	var b := perto(plano(local), minimo)
	if estado == "buscar" and Vector2(b).distance_to(plano(local)) > 2.5:
		return false
	if not mapa.is_in_boundsv(a) or not mapa.is_in_boundsv(b):
		return false
	m.caminho = mapa.get_point_path(a, b)
	if m.caminho.is_empty():
		return false
	m.estado = estado
	m.alvo = local
	m.animar("Man_Run" if estado == "fugir" else "Man_Walk")
	return true

func rezar_perto(m: Morador) -> bool:
	var templo: Node3D = vila.get_node("Templo")
	var local := templo
	var p := plano(m.corpo.position)
	var melhor := p.distance_to(plano(templo.position)) * 1.5
	for n: Node3D in vila.construcao.prontos:
		if vila.construcao.ficha_de(n).permite_oracao:
			var d := p.distance_to(plano(n.position))
			if d < melhor:
				local = n
				melhor = d
	return ir(m, local.position, "templo", 8.6 if local == templo else 2.9)

func assustar(centro: Vector2) -> void:
	for m in moradores:
		var p := plano(m.corpo.position)
		var d := centro.distance_to(p)
		if not m.corpo.visible or d >= 11 or m.corpo == vila.tutu.carga or m.corpo == vila.segurado or m.corpo in vila.voos:
			continue
		m.esperar()
		if d < 3:
			m.estado = "atordoado"
			m.tempo = 4
		else:
			var duracao := randf_range(3,5)
			var fuga := p + centro.direction_to(p) * 5 * duracao
			if ir(m, Vector3(fuga.x,0,fuga.y), "fugir"):
				m.tempo = duracao

func posto_de_obra(obra: Dictionary, i: int) -> Vector3:
	var raio: float = vila.construcao.fichas[obra.tipo].raio * sqrt(2.0) + 0.9
	var angulo: float = obra.modelo.rotation.y + TAU*i/3 + 0.4
	return obra.alvo + Vector3(sin(angulo),0,cos(angulo))*raio

# Estrada: cada aldeão fica ao lado do seu trecho, alternando o lado da rua.
func posto_de_trecho(obra: Dictionary, k: int) -> Vector3:
	var c = vila.construcao
	var comprimento: float = c.comprimento_da_trilha(obra.trilha)
	var ponto: Array = c.ponto_da_trilha(obra.trilha, minf((k+0.5)*c.TRECHO, comprimento)/maxf(comprimento,0.001))
	var p: Vector2 = ponto[0] + ponto[1].orthogonal() * (1.8 if k % 2 == 0 else -1.8)
	return Vector3(p.x,0,p.y)

const EQUIPE_ESTRADA = 3
const LOTE_ESTRADA = 4

# Pega o primeiro trecho livre da estrada. Se ele precisa de madeira e o aldeão não tem, passa no armazém antes.
func pegar_trecho(m: Morador, obra: Dictionary) -> bool:
	var c = vila.construcao
	if plano(m.corpo.position).distance_to(plano(obra.alvo)) >= 140:
		return false
	var equipe := moradores.filter(func(outro): return outro != m and outro.obra == obra)
	if equipe.size() >= EQUIPE_ESTRADA:
		return false
	var k: int = c.trecho_livre(obra, equipe.map(func(outro): return outro.trecho))
	if k < 0:
		return false
	if c.trecho_precisa_madeira(obra, k) and m.madeira < 1:
		if estoque.madeira < 1:
			# Sem madeira no armazém: a obra para até chegar mais.
			if equipe.is_empty():
				obra.parada = true
				c.conferir(obra)
			return false
		if not ir(m, vila.get_node("Deposito").position, "madeira_obra"):
			return false
	elif not ir(m, posto_de_trecho(obra, k), "canteiro"):
		return false
	m.obra = obra
	m.trecho = k
	return true

func mostrar_pacote(m: Morador) -> void:
	var itens := m.carga if m.carga > 0 or m.tipo != "madeira" else m.madeira
	m.pacote.visible = itens > 0
	for item in m.pacote.get_children():
		item.visible = item.get_index() < itens

# Trabalho na estrada: só no trecho dele. Terminou, segue pro próximo livre.
func construir_estrada(m: Morador, dt: float) -> void:
	var c = vila.construcao
	var obra := m.obra
	var k := m.trecho
	if not obra.pagos[k]:
		if obra.cobra[k]:
			if m.madeira < 1:
				# Acabou a madeira que trouxe: volta no armazém buscar mais.
				var outros := moradores.any(func(outro): return outro != m and outro.obra == obra)
				if estoque.madeira >= 1 and ir(m, vila.get_node("Deposito").position, "madeira_obra"):
					return
				if not outros:
					obra.parada = true
					c.conferir(obra)
				m.esperar()
				return
			m.madeira -= 1
			mostrar_pacote(m)
		c.pagar_trecho(obra, k)
	if c.trabalhar_trecho(obra, k, dt, m.corpo.position) <= 0.0 and obra.feitos[k] < c.TRABALHO_TRECHO:
		# Ficou longe do trecho (desvio no caminho): chega mais perto.
		if not ir(m, c.alvo_do_trecho(obra, k), "canteiro") or m.caminho.size() <= 1:
			m.esperar()
		return
	if obra.feitos[k] < c.TRABALHO_TRECHO:
		return
	if obra not in c.obras:
		m.esperar()
		return
	m.trecho = -1
	if not pegar_trecho(m, obra):
		m.esperar()

func decidir(m: Morador) -> void:
	if m.carga > 0:
		ir(m, vila.get_node("Deposito").position, "entregar")
		return
	for obra in vila.construcao.obras:
		if obra.tipo == "Estrada":
			if pegar_trecho(m, obra):
				return
			continue
		if plano(m.corpo.position).distance_to(plano(obra.alvo)) >= 140:
			continue
		for i in 3:
			if moradores.any(func(outro): return outro.obra == obra and outro.posto == i):
				continue
			if ir(m, posto_de_obra(obra,i), "canteiro"):
				m.obra = obra
				m.posto = i
				return
	if m.madeira > 0:
		# Sobrou madeira da estrada: devolve no armazém.
		ir(m, vila.get_node("Deposito").position, "entregar")
		return
	var rezando := moradores.filter(func(outro): return outro.estado in ["templo", "rezar"]).size() >= ceili(moradores.size()*0.28)
	var primeira_reza := moradores.find(m) == 2 and not m.ja_rezou
	if not rezando and (primeira_reza or randf() < 0.22 or m.viagens >= 2):
		if rezar_perto(m):
			m.ja_rezou = true
			m.viagens = 0
			return
	var candidatas: Array[Node3D] = []
	for fonte in reservas:
		if fonte == vila.tutu.carga or fonte in vila.milagres.incendios or reservas[fonte] <= 0 or fonte == vila.segurado or fonte in vila.voos:
			continue
		if fonte.scene_file_path.ends_with("/pedra.glb") != (m.tipo == "pedra"):
			continue
		if not moradores.any(func(outro): return outro.fonte == fonte):
			candidatas.append(fonte)
	var p := m.corpo.position
	candidatas.sort_custom(func(a,b): return p.distance_squared_to(a.position) < p.distance_squared_to(b.position))
	for fonte in candidatas:
		if ir(m, fonte.position, "buscar", 1.0):
			m.fonte = fonte
			return
	ir(m, frente_da_casa(m), "voltar")

func andar(m: Morador, dt: float) -> void:
	var p := plano(m.corpo.position)
	var velocidade := 2.4 if m.estado == "templo" else 1.7
	if m.estado == "fugir":
		velocidade = 5
	elif vila.construcao.ligado(p):
		velocidade *= 1.6
	if velocidade > 3:
		m.animar("Man_Run")
	else:
		m.animar("Man_Walk", clampf(velocidade / 1.7, 0.8, 1.5))
	var q := p.move_toward(m.caminho[0], velocidade * dt)
	var solo = vila.solo_em(Vector3(q.x, 0, q.y))
	if solo == null:
		m.esperar()
		return
	m.corpo.position = solo
	if p != q:
		m.corpo.rotation.y = atan2(q.x-p.x, q.y-p.y)
	if not q.is_equal_approx(m.caminho[0]):
		return
	m.caminho.remove_at(0)
	if not m.caminho.is_empty():
		return
	var frente := plano(m.alvo) - q
	m.corpo.rotation.y = atan2(frente.x, frente.y)
	match m.estado:
		"canteiro":
			frente = plano(m.obra.alvo if m.trecho < 0 else vila.construcao.alvo_do_trecho(m.obra, m.trecho)) - q
			m.corpo.rotation.y = atan2(frente.x,frente.y)
			m.estado = "construir"
			m.animar("Man_Clapping")
		"buscar":
			m.estado = "trabalhar"
			m.tempo = 2
			m.animar("Man_Clapping")
		"madeira_obra":
			# Leva um lote pra não ficar indo e voltando: até 4, nunca mais do que falta pagar na estrada.
			var c = vila.construcao
			var falta := 0
			for k in m.obra.trechos:
				if c.trecho_precisa_madeira(m.obra, k):
					falta += 1
			for outro in moradores:
				if outro != m and outro.obra == m.obra:
					falta -= outro.madeira
			var lote := mini(mini(LOTE_ESTRADA, estoque.madeira), maxi(falta, 1))
			if lote < 1 and m.madeira < 1:
				if not moradores.any(func(outro): return outro != m and outro.obra == m.obra):
					m.obra.parada = true
					c.conferir(m.obra)
				m.esperar()
				return
			lote = maxi(lote, 0)
			estoque.madeira -= lote
			m.madeira += lote
			mostrar_pacote(m)
			if m.obra.parada:
				m.obra.parada = false
				c.conferir(m.obra)
			if not ir(m, posto_de_trecho(m.obra, m.trecho), "canteiro"):
				m.esperar()
		"entregar":
			estoque[m.tipo] += m.carga
			estoque.madeira += m.madeira
			m.carga = 0
			m.madeira = 0
			m.pacote.hide()
			m.viagens += 1
			m.esperar()
		"templo":
			m.estado = "rezar"
			m.brilho.emitting = true
			m.tempo = randf_range(9,16)
			m.animar("Man_Clapping")
		"voltar":
			# A grade pode terminar longe da porta quando há um obstáculo.
			# Nunca cortar caminho pela parede ou atravessar um lote vizinho.
			var porta := plano(m.casa.global_position)
			var normal_porta := porta - plano(m.casa.get_parent().global_position)
			if q.distance_to(porta) <= 2.5 and (q - porta).dot(normal_porta) >= 0:
				atravessar_porta(m, true)
			else:
				m.esperar()
		"entrar":
			m.esperar()
			m.estado = "em_casa"
			m.corpo.hide()
		"sair":
			m.esperar()
			m.tempo = 0
		"fugir":
			m.esperar()

func atualizar(dt: float) -> void:
	if dt <= 0:
		return
	if mapa.region.size == Vector2i.ZERO:
		# A colisão da ilha pode entrar no mundo físico só no segundo quadro.
		if vila.solo_em(vila.get_node("Templo").position) == null:
			return
		preparar_mapa()
	for m in moradores:
		if m.corpo == vila.segurado or m.corpo == vila.tutu.carga or m.corpo in vila.voos:
			if m.estado != "suspenso":
				m.esperar()
				m.estado = "suspenso"
				m.animar("Man_Jump")
			continue
		if m.estado == "suspenso":
			m.esperar()
		fe += dt * 0.015
		if m.fonte and (m.fonte == vila.tutu.carga or m.fonte == vila.segurado or m.fonte in vila.voos or m.fonte.position != m.alvo):
			m.esperar()
		if m.estado in ["fugir", "atordoado"]:
			m.tempo -= dt
			if m.tempo <= 0:
				m.esperar()
			elif m.estado == "fugir":
				andar(m,dt)
			else:
				m.corpo.rotation.y += dt * 6
			continue
		if not m.obra.is_empty() and m.obra not in vila.construcao.obras:
			m.esperar()
		if not m.caminho.is_empty():
			andar(m, dt)
			continue
		if m.estado == "construir" and m.obra.tipo == "Estrada":
			construir_estrada(m, dt)
			continue
		if m.estado == "construir":
			vila.construcao.trabalhar(m.obra,dt)
			if m.obra.feito >= m.obra.total or m.obra.get("parada", false):
				m.esperar()
			continue
		if m.estado == "rezar":
			var templo: bool = m.alvo == vila.get_node("Templo").position
			fe += minf(dt, m.tempo) * (0.18 if templo else 0.30)
		m.tempo -= dt
		if m.tempo > 0:
			continue
		match m.estado:
			"em_casa":
				atravessar_porta(m, false)
			"espera":
				m.tempo = 2
				decidir(m)
			"trabalhar":
				reservas[m.fonte] -= 1
				m.carga += 1
				m.pacote.show()
				for item in m.pacote.get_children():
					item.visible = item.get_index() < m.carga
				m.tempo = 2
				if reservas[m.fonte] == 0 or m.carga >= (3 if m.tipo == "pedra" else 4):
					m.fonte = null
					m.esperar()
					decidir(m)
			"rezar":
				m.esperar()
				ir(m, frente_da_casa(m), "voltar")
	atualizar_painel()

func atualizar_painel() -> void:
	painel.text = "Madeira  %d    Pedra  %d    ✦ Fé  %d    Em oração  %d    Alinhamento  %+d    População  %d/%d" % [
		estoque.madeira, estoque.pedra, floori(fe),
		moradores.filter(func(m): return m.estado == "rezar").size(), vila.milagres.alinhamento,
		moradores.size(), vila.construcao.capacidade()]
