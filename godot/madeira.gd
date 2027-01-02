extends RefCounted

const Saldo = preload("res://saldo.gd")
const MAX_PILHA := 16
const CARGA := 4
# O trigo colhido com a mão (colheita_mao.gd) é uma pilha como as outras, só que vai pro celeiro. Todo trigo em
# pilha saiu do campo pela mão e, guardado, não sai mais do celeiro: por isso a entrega nunca conta duas vezes.
const LIMITES := {"madeira": MAX_PILHA, "pedra": MAX_PILHA, "trigo": preload("res://campos.gd").SAFRA_NA_MAO}
var v: Node3D
var pilhas := {}
var caidas := {}
var bloqueios := {}
var modelos := {}

func _init(vila: Node3D) -> void:
	v = vila

func cheia() -> bool:
	# Sem armazém, quem já saiu pra cortar termina; se o monte da vila encheu, ele espera com a carga.
	return not v.armazens.locais.is_empty() and v.armazens.vagas("madeira",false) == 0

# Tudo o que resta na árvore ou na pedra: é o que a mão e o Tutu entregam (Jean e GPTÉCO, 27 dez), e o que um tronco
# caído vira ao ser cortado. O lenhador na árvore em pé tira uma CARGA por viagem.
func rendimento(n: Node3D) -> int:
	return v.rotinas.reservas.get(n, 0)

# Pilhas de até MAX_PILHA neste ponto ou no chão livre mais perto, uma ao lado da outra.
func empilhar(p: Vector3, qtd: int, tipo := "madeira") -> void:
	while qtd > 0:
		var parte := mini(qtd, LIMITES[tipo])
		var onde := p
		if v.ocupado_lenha(p) or not v.construcao.lugar_de_arvore(v.rotinas.plano(p), false):
			var livre := lugar_no_patio(p, 2)
			onde = livre if livre.is_finite() else p
		criar(onde, parte, false, tipo)
		qtd -= parte

# A malha inteira é compartilhada. Cada grupo de quatro unidades acrescenta
# uma camada com menos toras. As duas pontas têm madeira clara exposta.
# `base`: quantas camadas cheias, da largura da primeira, vão embaixo do monte de sempre (armazém nível 2).
func modelo(camadas: int, base := 0) -> ArrayMesh:
	var chave := Vector2i(camadas, base)
	if modelos.has(chave):
		return modelos[chave]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in camadas:
		var acima := maxi(0, j-base)
		for i in 4-acima:
			# Tora em cima de tora sobe um diâmetro inteiro; no vão entre duas, menos.
			var centro := Vector3((i - (3-acima)*0.5)*0.32, 0.16+(j-acima)*0.32+acima*0.28, 0)
			var ponta := Vector3.BACK * (0.68 + 0.04*((i+j)%3))
			for k in 10:
				var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU*k/10) * 0.16
				var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU*(k+1)/10) * 0.16
				st.set_color(Color("75412a") if i%2 else Color("905238"))
				for ponto in [a-ponta,a+ponta,b+ponta,a-ponta,b+ponta,b-ponta]:
					st.add_vertex(centro+ponto)
				st.set_color(Color("dbab70"))
				for ponto in [ponta,b+ponta,a+ponta,-ponta,a-ponta,b-ponta]:
					st.add_vertex(centro+ponto)
	st.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	st.set_material(material)
	modelos[chave] = st.commit()
	return modelos[chave]

func modelo_pedra(nivel: int, base := 0) -> ArrayMesh:
	var chave := Vector2i(-nivel, base)
	if modelos.has(chave):
		return modelos[chave]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rocha := SphereMesh.new()
	rocha.radial_segments = 6
	rocha.rings = 3
	rocha.height = 0.72
	for j in nivel:
		var acima := maxi(0, j-base)
		for i in 5-acima:
			var angulo := TAU*i/(5-acima) + j
			var centro := Vector3(0,0.17+j*0.29,0)+Vector3.RIGHT.rotated(Vector3.UP,angulo)*(0.46-0.11*acima)
			var forma := Basis(Vector3.UP,angulo).scaled(Vector3(0.64,0.54,0.67))
			st.append_from(rocha,0,Transform3D(forma,centro))
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("878b93")
	st.set_material(material)
	modelos[chave] = st.commit()
	return modelos[chave]

# Feixes em pé, um a cada POR_FEIXE de comida: um no meio, cinco em volta e o resto por fora, inclinados pro meio.
func modelo_trigo(feixes: int) -> ArrayMesh:
	var chave := "trigo%d" % feixes
	if modelos.has(chave):
		return modelos[chave]
	var feixe: ArrayMesh = v.campos.malha_feixe()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in feixes:
		var fora := 0 if i == 0 else (1 if i < 6 else 2)
		var giro: float = TAU * (i - [0, 1, 6][fora]) / [1, 5, 6][fora] + 0.3 * fora
		var forma := Basis(Vector3.UP, giro) * Basis(Vector3.BACK, 0.16 * fora) * Basis(Vector3.UP, i * 1.7)
		st.append_from(feixe, 0, Transform3D(forma.scaled(Vector3.ONE * 1.15), Vector3.RIGHT.rotated(Vector3.UP, giro) * 0.36 * fora))
	st.set_material(feixe.surface_get_material(0))
	modelos[chave] = st.commit()
	return modelos[chave]

func atualizar(n: MeshInstance3D) -> void:
	var qtd: int = pilhas[n].quantidade
	if qtd <= 0:
		pilhas.erase(n)
		v.caixas.erase(n)
		n.queue_free()
		return
	var nivel := ceili(float(qtd)/CARGA)
	match pilhas[n].tipo:
		"madeira":
			n.mesh = modelo(nivel)
		"pedra":
			n.mesh = modelo_pedra(nivel)
		"trigo":
			n.mesh = v.mata.cestos(qtd) if n.get_meta("fruta", false) else modelo_trigo(ceili(float(qtd) / v.campos.POR_FEIXE))
	# O trigo pesa a metade.
	n.set_meta("peso_lenha", float(qtd) / LIMITES[pilhas[n].tipo] * (0.5 if pilhas[n].tipo == "trigo" else 1.0))
	v.caixas[n] = n.mesh.get_aabb()

# `kit`: a comida de graça do começo. É a única que vale no chão com celeiro pronto (celeiros.vale); a marca vai no save.
# `fruta`: comida que veio de frutífera (mata.gd). Vale como a colhida; só muda o desenho e não conta como colheita de trigo.
func criar(p: Vector3, qtd: int, patio := false, tipo := "madeira", kit := false, fruta := false) -> MeshInstance3D:
	assert(qtd > 0 and qtd <= LIMITES[tipo])
	var n := MeshInstance3D.new()
	n.name = {"madeira": "Lenha", "pedra": "Pedras", "trigo": "Trigo"}[tipo]
	n.position = p
	n.set_meta("patio", patio)
	if tipo == "trigo":
		n.set_meta("na_palma", true)
	if kit:
		n.set_meta("kit", true)
	if fruta:
		n.set_meta("fruta", true)
	v.add_child(n)
	pilhas[n] = Saldo.new(tipo, LIMITES[tipo], {tipo: qtd})
	atualizar(n)
	return n

# Tudo que está em pilha fora dos prédios. Com trigo, também o que a vila só come depois de entregue (celeiros.vale).
func no_chao(tipo: String) -> int:
	var soma := 0
	for s in pilhas.values():
		if s.tipo == tipo:
			soma += s.quantidade
	return soma

func lugar_no_patio(centro: Vector3, de := 6) -> Vector3:
	for raio in range(de, int(RAIO_DO_PATIO) + 1, 2):
		for i in raio*3:
			var p := centro + Vector3.RIGHT.rotated(Vector3.UP, TAU*i/(raio*3))*raio
			var solo = v.solo_em(p)
			if solo != null and solo.y > 1.9 and v.construcao.lugar_de_arvore(Vector2(p.x,p.z)) and not v.ocupado_lenha(solo):
				return solo
	return Vector3.INF

func entregar(qtd: int, local: Node3D, tipo := "madeira") -> int:
	return excedente(v.armazens.receber(local,tipo,qtd),local,tipo)

# Item 5 (Jean 21 dez): o pátio de cada armazém aceita no máximo 2 pilhas de cada material.
# Passou disso, quem está carregando fica com a carga (espera vaga ou leva pra uma obra).
const PILHAS_NO_PATIO := 2
# O pátio fica perto do armazém: pilhas novas e as que recebem sobra, a até 20 m dele.
const RAIO_DO_PATIO := 20.0

# Dono da pilha do pátio: o armazém que a criou ou juntou nela (meta). Sem a meta (save), o mais perto.
func dono(n: Node3D) -> Node3D:
	if n.has_meta("patio_de"):
		var onde: Vector2 = n.get_meta("patio_de")
		for local in v.armazens.locais:
			if Vector2(local.position.x, local.position.z).distance_to(onde) < 0.5:
				return local
	return v.armazens.dono_do_patio(n.position)

# Sem armazém nenhum, `local` é nulo e o pátio é o monte da vila, com as mesmas regras.
func meio_do_patio(local: Node3D) -> Vector3:
	return local.position if local else v.patio_da_vila()

func lugar_novo(local: Node3D) -> Vector3:
	return lugar_no_patio(meio_do_patio(local), 6 if local else 2)

# Pra onde levar uma carga com a vila sem armazém: a pilha do monte com lugar pra ela, ou o chão da próxima. INF: cheio.
func lugar_no_monte(tipo: String, qtd: int) -> Vector3:
	if cabe_no_patio(null, tipo, qtd) < qtd:
		return Vector3.INF
	for n in pilhas:
		if patio_usavel(n, null, tipo):
			return n.position
	return lugar_novo(null)

func do_patio(n: Node3D, local: Node3D, tipo: String) -> bool:
	return pilhas[n].tipo == tipo and n.get_meta("patio", false) and dono(n) == local

# Pilha do pátio que ainda pode receber sobra (mesma regra em cabe_no_patio e excedente).
# O Tutu em cima não conta (23 dez): chegando com a madeira ele mesmo "fechava" as pilhas e nunca entregava.
func patio_usavel(n: Node3D, local: Node3D, tipo: String) -> bool:
	return do_patio(n, local, tipo) and n != v.segurado and n not in v.voos and pilhas[n].quantidade < MAX_PILHA \
		and n.position.distance_to(meio_do_patio(local)) <= RAIO_DO_PATIO and v.construcao.lugar_de_arvore(v.rotinas.plano(n.position), false)

func pilhas_no_patio(local: Node3D, tipo: String) -> int:
	# Sem armazém, só contam as do monte da vila: as que sobraram de um armazém demolido longe não ocupam vaga.
	return pilhas.keys().filter(func(n): return do_patio(n, local, tipo) and (local != null or n.position.distance_to(meio_do_patio(null)) <= RAIO_DO_PATIO)).size()

# Quanto ainda cabe no pátio deste armazém: espaço nas pilhas dele e as pilhas que faltam pra chegar a 2
# (só se ainda há chão livre perto). Tem que bater com excedente(), senão o carregador vai e volta.
func cabe_no_patio(local: Node3D, tipo: String, precisa := 1) -> int:
	var cabe := 0
	for n in pilhas:
		if patio_usavel(n, local, tipo):
			cabe += MAX_PILHA - pilhas[n].quantidade
	var novas := maxi(0, PILHAS_NO_PATIO - pilhas_no_patio(local, tipo))
	if cabe < precisa and novas > 0 and lugar_novo(local).is_finite():
		cabe += novas * MAX_PILHA
	return cabe

# A carga inteira cabe aqui (vagas do armazém mais o pátio)?
func cabe_tudo(local: Node3D, tipo: String, qtd: int) -> bool:
	var falta: int = qtd - v.armazens.saldo(local, tipo).vagas()
	return falta <= 0 or cabe_no_patio(local, tipo, falta) >= falta

func excedente(sobra: int, local: Node3D, tipo: String) -> int:
	if sobra <= 0:
		return 0
	var centro := meio_do_patio(local)
	# Item 5: só as pilhas do pátio deste armazém recebem; pilha do jogador ou da demolição fica como está.
	var candidatas := pilhas.keys().filter(func(n): return patio_usavel(n, local, tipo))
	candidatas.sort_custom(func(a,b): return a.position.distance_squared_to(centro) < b.position.distance_squared_to(centro))
	for n in candidatas:
		sobra = pilhas[n].receber(sobra)
		atualizar(n)
		if sobra == 0:
			return 0
	while sobra > 0 and pilhas_no_patio(local, tipo) < PILHAS_NO_PATIO:
		var p := lugar_novo(local)
		if not p.is_finite():
			break # Manter a sobra com o transportador.
		var lote := mini(sobra, MAX_PILHA)
		var nova := criar(p, lote, true, tipo)
		if local:
			nova.set_meta("patio_de", Vector2(centro.x, centro.z))
		sobra -= lote
	return sobra

# Trigo que entra num cesto de frutas faz dele uma pilha de trigo: guardada, conta como colheita.
func misturar(n: Node3D, fruta: bool) -> void:
	if not fruta:
		n.remove_meta("fruta")

func soltar(n: MeshInstance3D, solo: Variant) -> void:
	var da_mao := n.has_meta("da_mao")
	n.remove_meta("da_mao")
	if solo == null:
		pilhas[n].quantidade = 0
	else:
		n.position = solo
		n.rotation = Vector3.ZERO
		n.set_meta("patio", false)
		# Item 8: solta em cima de prédio pronto, a pilha fica no chão ao lado dele.
		var lote_embaixo = v.predio_embaixo(v.rotinas.plano(solo), 0.7)
		# No alcance de um armazém (ou, com trigo, de um celeiro), a entrega vale antes (abaixo).
		var trigo: bool = pilhas[n].tipo == "trigo"
		var celeiro: Node3D = v.celeiros.proximo(v.rotinas.plano(solo)) if trigo else null
		if celeiro and v.colheita.entregar(n, celeiro, da_mao) <= 0:
			return
		if lote_embaixo != null and (trigo or v.armazens.proximo(v.rotinas.plano(solo)) == null):
			# Revisão do GPT (22 dez): junta primeiro com pilha do mesmo material já encostada nesse prédio,
			# até a capacidade; o que sobrar vai pra um lugar livre ao lado.
			var saldo = pilhas[n]
			for outra: MeshInstance3D in pilhas.keys():
				if saldo.quantidade <= 0:
					break
				if outra == n or pilhas[outra].tipo != saldo.tipo or outra.get_meta("kit", false) != n.get_meta("kit", false) or outra in v.voos or outra == v.segurado:
					continue
				if not v.perto_do_predio(lote_embaixo, v.rotinas.plano(outra.position), 2.0):
					continue
				var antes: int = saldo.quantidade
				saldo.quantidade = pilhas[outra].receber(antes)
				if saldo.quantidade != antes:
					if trigo:
						misturar(outra, n.get_meta("fruta", false))
					atualizar(outra)
			if saldo.quantidade > 0:
				var lado = v.lugar_ao_lado(lote_embaixo, v.rotinas.plano(solo), 0.7, n)
				if lado != null:
					n.position = lado
		var local: Node3D = null if trigo else v.armazens.proximo(v.rotinas.plano(solo))
		if local:
			# A própria pilha não pode receber o seu excedente.
			var saldo = pilhas[n]
			pilhas.erase(n)
			saldo.quantidade = entregar(saldo.quantidade,local,saldo.tipo)
			pilhas[n] = saldo
	atualizar(n)

# Contagem por célula permite remover apenas um de dois troncos cruzados.
# Na rede a penalidade mantém a conectividade mesmo na única rua do bairro.
func marcar(n: Node3D, carregando := false) -> void:
	if not v.arvore_deitada(n) or n in v.voos or n == v.tutu.carga:
		return
	liberar(n)
	# Item 24 (Jean 21 dez): árvore que acabou de cair é obstáculo; ninguém larga o que faz pra buscar.
	# Só depois de um tempo vira serviço de corte (e só com espaço nos armazéns, item 5). Ao carregar, já vale.
	if not carregando:
		n.set_meta("caiu_em", v.rotinas.relogio)
	var a := Vector2(n.position.x, n.position.z)
	var ponta: Vector3 = n.position + n.basis.y * v.caixas[n].end.y * 0.8
	var b := Vector2(ponta.x, ponta.z)
	var celulas := []
	var faixa := Rect2(a, Vector2.ZERO).expand(b).grow(1.0)
	for x in range(ceili(faixa.position.x), floori(faixa.end.x)+1):
		for y in range(ceili(faixa.position.y), floori(faixa.end.y)+1):
			var p := Vector2(x,y)
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b)) <= 0.92:
				var id := Vector2i(x,y)
				celulas.append(id)
				bloqueios[id] = bloqueios.get(id,0)+1
				if v.rotinas.celulas_rede.has(id):
					v.rotinas.rede.set_point_weight_scale(id, 30.0)
	caidas[n] = celulas

func liberar(n: Node3D) -> void:
	if not caidas.has(n):
		return
	for id in caidas[n]:
		bloqueios[id] -= 1
		if bloqueios[id] == 0:
			bloqueios.erase(id)
			if v.rotinas.celulas_rede.has(id):
				v.rotinas.rede.set_point_weight_scale(id, v.rotinas.mapa.get_point_weight_scale(id))
	caidas.erase(n)

func na_rua(n: Node3D) -> bool:
	if n in caidas:
		for id in caidas[n]:
			if v.rotinas.celulas_rede.has(id):
				return true
	return v.construcao.ligado(v.rotinas.plano(n.position))

# Só calcula um contorno ao encontrar o obstáculo no próximo passo da rota.
# O trecho restante é reaproveitado, sem atualizar o mapa da ilha.
func contornar(m, p: Vector2) -> void:
	var inicio := Vector2i(p.round())
	# No pátio da creche e da Pedreira, e colado na boca deles, o caminho é o do desenho: a grade ali é toda fechada, não há
	# volta, e quem encontrava um tronco ficava preso. Pula por cima.
	if inicio in bloqueios or m.estado in ["entrar", "sair", "patio_creche", "encostar"] or v.creches.dentro(m.corpo.position) != null or v.rotinas.mapa.is_point_solid(inicio):
		return
	var frente := Vector2i(p.move_toward(m.caminho[0], 1.2).round())
	if frente not in bloqueios:
		return
	var local := AStarGrid2D.new()
	local.region = Rect2i(inicio-Vector2i(8,8),Vector2i(17,17)).intersection(v.rotinas.mapa.region)
	if not local.region.has_point(inicio):
		return
	local.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	local.update()
	for x in range(local.region.position.x, local.region.end.x):
		for y in range(local.region.position.y, local.region.end.y):
			var id := Vector2i(x,y)
			if id in bloqueios or v.rotinas.mapa.is_point_solid(id):
				local.set_point_solid(id)
			elif v.rotinas.barranco(id):
				local.set_point_weight_scale(id, v.rotinas.CUSTO_BARRANCO)
	var k := 0
	var destino := frente
	while k < m.caminho.size():
		destino = Vector2i(p.move_toward(m.caminho[k], 7).round())
		if local.region.has_point(destino) and not local.is_point_solid(destino):
			break
		k += 1
	if k == m.caminho.size():
		# O tronco está bem na frente do pátio: não há outra entrada.
		if m.estado == "ir_creche" or m.fonte in v.pedreiras.locais:
			return
		# Não completar uma entrega nem cortar a distância por engano.
		if m.estado == "passear" or p.distance_to(m.caminho[-1]) < 1.8:
			m.caminho = PackedVector2Array([p])
		else:
			m.esperar()
		return
	var volta := local.get_point_path(inicio, destino)
	if volta.is_empty():
		m.esperar()
		return
	volta.remove_at(0)
	volta.append_array(m.caminho.slice(k))
	m.caminho = volta
	m.ultimo_ponto = p

func cancelar(n: Node3D) -> void:
	if n not in pilhas and n not in caidas:
		return
	for m in v.rotinas.moradores:
		if m.fonte == n or m.frete.get("n") == n:
			m.esperar()
	if v.tutu.ajuda.tarefa.get("fonte") == n:
		v.tutu.ajuda.desistir()
	liberar(n)

func cortar(m) -> void:
	var n: Node3D = m.fonte
	var qtd := rendimento(n)
	var solo = v.solo_em(n.position)
	m.fonte = null
	v.remover_arvore(n)
	if qtd > 0:
		var pilha := criar(solo if solo != null else m.corpo.position, mini(qtd, MAX_PILHA))
		atribuir(m, pilha)
		m.alvo = pilha.position
		m.tempo = 0.55
	else:
		m.esperar()

func atribuir(m, n: Node3D, qtd := CARGA) -> void:
	m.fonte = n
	if n in pilhas:
		m.saldo = pilhas[n]
		m.saldo.reservar(m.get_instance_id(), qtd)

func recolher(m) -> void:
	var n: Node3D = m.fonte
	var qtd: int = m.saldo.retirar(m.get_instance_id())
	if m.saldo.tipo == "trigo":
		m.trigo += qtd
		m.trigo_do_kit = n.get_meta("kit", false)
		m.fruta = n.get_meta("fruta", false)
	else:
		m.carga += qtd
	m.fonte = null
	atualizar(n)
	v.rotinas.mostrar_pacote(m)
	m.esperar()
	v.rotinas.decidir(m)
