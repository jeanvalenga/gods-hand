extends RefCounted
const Escala = preload("res://escala.gd")
const Desvio = preload("res://desvio_da_mao.gd")

const X := [-0.6, -0.2, 0.2, 0.6]
const L := [0.95, 1.1, 1.05, 0.8]
const PONTA := Vector3(0, -0.35, -2.55)
# Resultados de fitGrip da web para tronco, pedra e fogo, no espaço da palma.
const CURVAS := [Vector4(1.62,1.74,1.72,1.48), Vector4(0.98,0.9,0.86,0.9), Vector4(0.28,0.32,0.38,0.49)]
# A esfera da Gravidade: os dedos em concha em volta dela, sem tapar o miolo.
const CONCHA := Vector4(0.56, 0.60, 0.64, 0.74)
const CENTROS := [Vector3(0,-0.616,-0.55), Vector3(0,-1.056,-0.8), Vector3(0,-0.94,-0.58)]
const POLEGARES := [Vector2(-1.1,0.7), Vector2(-0.34,-0.3), Vector2(-0.30,0.67)]

var mao: Node3D
var ossos := Skeleton3D.new()
var curvas := Vector4.ONE * 0.12
var angulo := Vector2(-0.06,0.75)
var contato := PONTA
var fechamento := 0.0
var anterior: Node3D
var forma := 0
var largura := 1.0
var altura := 0.0
var tamanho := 1.0
var gesto := 0.0
# Fechando num prédio enquanto segura o clique pra copiar (toque.gd), de 0 a 1.
var agarra := 0.0
var carinho := false
var ponto := Vector3.INF
var inclinacao := Vector2.ZERO
var apoio := 0.0
var esforco := Vector2.ZERO
var alvo_anterior := Vector3.ZERO
var relaxamento := 0.0
var peso := 0.0
# Item 2 (Jean 21 dez): a mão passa por cima do que é sólido (chão em encosta, casas, árvores, pedras).
# Pontos da parte de baixo da mão (da ponta ao punho), em relação ao ponto de contato, do quadro anterior.
var embaixo_da_mao: Array[Vector3] = []
# Segurando algo, quanto a mão está subindo por cima do que tem embaixo (suavizado). O que ela solta cai dali, reto, então
# aqui ela só pode subir: vindo pra câmera, mudaria o lugar da queda.
var acima := 0.0
# Mão livre e ferramentas (Jean, 30 dez): quanto ela vem do chão debaixo do mouse na direção da câmera, pra passar pela
# frente de casa, árvore e pilha sem sair de cima do mouse na tela (desvio_da_mao.gd). Suavizado.
var vem := 0.0
var vem_ate := 0.0
var situacao_antes := []
var desvio: Desvio
# Puxando o mapa: o ponto que ela agarrou quando o arrasto começou. Árvore ou casa que passe na frente não a tira dele.
var agarrou: Variant = null
# O ponto que fica em cima do mouse: o do contato ou, segurando algo, o do chão com o que ela subiu (ponteiro.gd confere).
var toca := Vector3.INF
# Do ponto de contato até o lugar do mundo que ela toca, sem a altura em que ela paira (lugar()).
var recuo := Vector3.ZERO
var caixa_da_mao := AABB()
# O ponto do chão que ela segue neste quadro, antes de subir pelo que tem embaixo (nulo fora da ilha).
var chao: Variant = null
# Item 20 (Jean 21 dez): apontando (obras, estrada, martelo), a ponta do indicador fica no ponto do mouse.
# 0 = mão normal, 1 = apontando (suavizado).
var aponta := 0.0
# Item 6: martelinho na mão no modo demolir (feito aqui por enquanto, trocado depois pela arte nova).
var martelo: Node3D
# O cinzel do modo Melhorias (cinzel.gd), desenho do GPTÉCO: a pegada na origem, a ponta em +X.
var cinzel: Node3D
var golpe := 0.0
const GOLPE := 0.32
# Quanto o golpe levanta a mão: o do cinzel é uma batida curta.
var impulso := 1.0
const DE_LEVE := 0.5
const CRISTAL := Vector3(1.85, 0.0, 0.0)
# O meio da cabeça do martelo.
const CABECA := Vector3(1.75, 0.0, 0.0)
var ponta_do_cabo := 0.0
var na_ponta := CRISTAL
const INDICADOR := 2
const PONTA_DO_INDICADOR := Vector3(0, 0.015, -0.42)
const ALTURA_APONTANDO := 0.12
const INCLINAR_APONTANDO := -0.55
const FOLGA_ACIMA := 0.35
# Pairando no chão com a câmera deitada, ela não vem mais que isto (vezes a altura em que paira) nem que esta parte do
# caminho até a câmera.
const PAIRAR_ATE := 2.5
const PAIRAR_PARTE := 0.25
# Mais perto da câmera que esta parte da distância dela, a mão encolhe junto, pra não tapar a tela.
const PERTO_DEMAIS := 0.7

# Volume da caixa local na escala do mundo. Girar a pedra não altera o peso.
const VOLUME_MAXIMO := 12.0

# Quanto a base do feixe fica abaixo do meio da palma aberta.
const NA_PALMA := 0.55

func peso_da_pedra(objeto: Node3D, caixa: AABB) -> float:
	if objeto.has_meta("peso_lenha"):
		return objeto.get_meta("peso_lenha")
	if not objeto.scene_file_path.ends_with("/pedra.glb"):
		return 0.0
	# Escala B: a pedra menor pesa o mesmo que antes (o jogo continua parecido).
	return caixa.get_volume() * absf(objeto.global_basis.determinant()) / (VOLUME_MAXIMO * Escala.PEDRA ** 3)

# Cada cadeia começa no nó do dedo. As medidas seguem os anéis da malha de Ávora.
const POLEGAR := 4
const PUNHO := 2.0
const BASE_POLEGAR := Vector3(-0.69, -0.095, 0.11)
const ARCO := [0.015, 0.075, 0.035, -0.055]

func dedos_em_repouso(t: float) -> Vector4:
	# Um dedo de cada vez se estica ou se recolhe, com pausas entre os gestos.
	var flexao := Vector4(0.20, 0.36, 0.51, 0.65)
	for i in 4:
		var fase := fposmod(t + [0.0, 4.4, 1.6, 3.05][i], 6.1)
		var gesto_dedo := sin(PI * minf(fase / 1.22, 1.0))
		flexao[i] += [0.39, 0.31, -0.36, -0.42][i] * gesto_dedo * gesto_dedo
		flexao[i] += 0.06 * sin(t * (1.2 + i * 0.27) + i * 1.9)
	return flexao

func base_dedo(i: int) -> Vector3:
	return BASE_POLEGAR if i == POLEGAR else Vector3(X[i], ARCO[i], -0.82)

func junta(i: int, distal: bool) -> float:
	if i == POLEGAR:
		return 0.75 if distal else 0.38
	return L[i] * (1.35 if distal else 0.94)

func _init(modelo: Node3D) -> void:
	mao = modelo
	var partes := mao.find_children("*", "MeshInstance3D", true, false)
	partes[0].get_parent().add_child(ossos)
	for i in 5:
		var raiz := ossos.add_bone("Dedo%d" % i)
		var meio := ossos.add_bone("Meio%d" % i)
		var ponta := ossos.add_bone("Ponta%d" % i)
		ossos.set_bone_parent(meio, raiz)
		ossos.set_bone_parent(ponta, meio)
		ossos.set_bone_rest(raiz, Transform3D(Basis.IDENTITY, base_dedo(i)))
		ossos.set_bone_rest(meio, Transform3D(Basis.IDENTITY, Vector3.FORWARD * junta(i, false)))
		ossos.set_bone_rest(ponta, Transform3D(Basis.IDENTITY, Vector3.FORWARD * (junta(i, true) - junta(i, false))))
	ossos.reset_bone_poses()
	var pele := ossos.create_skin_from_rest_transforms()
	arredondar_palma(partes[0])
	# O polegar e a unha vêm em um pivô próprio. Incorporar a posição à malha
	# para os cinco dedos compartilharem o mesmo espaço de repouso.
	partes[5].get_parent().transform = Transform3D.IDENTITY
	for i in 5:
		vincular(partes[i+1], i, pele)
	var unha: MeshInstance3D = partes[6]
	var esmalte := unha.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	esmalte.albedo_color = Color("e3ae95")
	unha.material_override = esmalte
	for i in 4:
		var nova := unha.duplicate() as MeshInstance3D
		ossos.get_parent().add_child(nova)
		nova.transform = Transform3D(Basis(Vector3.RIGHT, -0.17) * Basis.from_scale(Vector3(0.103, 0.032, 0.145)),
			base_dedo(i) + Vector3(0, 0.135, -1.54 * L[i]))
		vincular(nova, i, pele, true)
	unha.position += BASE_POLEGAR
	vincular(unha, POLEGAR, pele, true)

func substituir(parte: MeshInstance3D, dados: Array) -> void:
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	malha.surface_set_material(0, parte.mesh.surface_get_material(0))
	parte.mesh = malha

# --- A área de pegar (pegada.gd): do começo da palma à ponta dos dedos, na tela ------------------------

# O contorno da palma, no espaço do esqueleto, e quanto cada dedo passa da última junta. Medidos na malha.
var palma := PackedVector3Array()
var pontas := PackedFloat32Array([0, 0, 0, 0, 0])
# Da ponta da mão (o mouse) até cada ponto dela, na tela, no último quadro em que ela estava livre.
var _area := PackedVector2Array()

# A malha da palma vem com o pulso. A palma acaba onde ele já ficou da largura mais estreita, ou quase.
func medir_palma(pontos: PackedVector3Array) -> void:
	var fatias := {}
	for p in pontos:
		var k := roundi(p.z * 5.0)
		if not fatias.has(k):
			fatias[k] = [p, p]
		if p.x < fatias[k][0].x:
			fatias[k][0] = p
		if p.x > fatias[k][1].x:
			fatias[k][1] = p
	var largura_de := func(k: int) -> float: return fatias[k][1].x - fatias[k][0].x
	var pulso: float = fatias.keys().map(largura_de).min()
	for k in fatias:
		if largura_de.call(k) > pulso * 1.2:
			palma.append_array(PackedVector3Array(fatias[k]))

func medir_area(camera: Camera3D) -> void:
	var pontos := ossos.global_transform * palma
	for i in 5:
		var ponta_do_dedo := ossos.get_bone_global_pose(3 * i + 2)
		pontos.append(ossos.global_transform * ossos.get_bone_global_pose(3 * i + 1).origin)
		pontos.append(ossos.global_transform * ponta_do_dedo.origin)
		pontos.append(ossos.global_transform * (ponta_do_dedo * (Vector3.FORWARD * pontas[i])))
	if camera.is_position_behind(ponto) or Array(pontos).any(camera.is_position_behind):
		return
	var ponta := camera.unproject_position(ponto)
	_area = PackedVector2Array([Vector2.ZERO])
	for p in pontos:
		_area.append(camera.unproject_position(p) - ponta)

# O contorno dela com a ponta no lugar `onde` da tela. Vazio antes do primeiro quadro.
func area_na_tela(onde: Vector2) -> PackedVector2Array:
	return Geometry2D.convex_hull(Transform2D(0.0, onde) * _area) if not _area.is_empty() else _area

func arredondar_palma(parte: MeshInstance3D) -> void:
	var dados := parte.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	for k in pontos.size():
		var p := pontos[k]
		var arco := (0.09 - 0.22 * p.x * p.x) * (1.0 - smoothstep(-0.5, 0.85, p.z))
		p.y += arco
		p.z -= 0.13 * smoothstep(0.52, 0.94, -p.z)
		pontos[k] = p
	dados[Mesh.ARRAY_VERTEX] = pontos
	substituir(parte, dados)
	medir_palma(pontos)

func vincular(parte: MeshInstance3D, i: int, pele: Skin, unha := false) -> void:
	var dados := parte.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var normais: PackedVector3Array = dados[Mesh.ARRAY_NORMAL]
	var indices := PackedInt32Array()
	var pesos := PackedFloat32Array()
	var base := base_dedo(i)
	var normal := parte.basis.inverse().transposed()
	for k in pontos.size():
		var v := pontos[k]
		if unha:
			v = parte.transform * v
			normais[k] = (normal * normais[k]).normalized()
		elif i == POLEGAR:
			v += base
		else:
			# Desfazer a convergência e a dobra já esculpidas na pose original.
			var u := clampf((-v.z - 0.82) / L[i], 0, 1.68)
			v.x += X[i] * 0.13 * u
			v.y += ARCO[i] + L[i] * (0.085 * u + 0.19 * maxf(0, u - 1.0))
			v.z -= 0.07 * u * L[i]
		pontos[k] = v
		var d := base.z - v.z
		pontas[i] = maxf(pontas[i], d - junta(i, true))
		var meio := 1.0 if unha else smoothstep(-0.18, 0.18, d - junta(i, false))
		var ponta := 1.0 if unha else smoothstep(-0.13, 0.13, d - junta(i, true))
		indices.append_array([3*i, 3*i+1, 3*i+2, 0])
		pesos.append_array([1.0 - meio, meio - ponta, ponta, 0.0])
	dados[Mesh.ARRAY_VERTEX] = pontos
	dados[Mesh.ARRAY_NORMAL] = normais
	dados[Mesh.ARRAY_BONES] = indices
	dados[Mesh.ARRAY_WEIGHTS] = pesos
	parte.transform = Transform3D.IDENTITY
	substituir(parte, dados)
	parte.skin = pele
	parte.skeleton = parte.get_path_to(ossos)

func pegar(objeto: Node3D, fogo: bool, caixa: AABB) -> void:
	peso = peso_da_pedra(objeto, caixa)
	gesto = 0
	fechamento = 0
	var tipo := objeto.scene_file_path.get_file().get_basename()
	if objeto.has_meta("peso_lenha"):
		tipo = "pedra"
	# O trigo vai em pé na palma aberta, como a chama: por baixo da mão ele nem aparecia.
	var na_palma := objeto.has_meta("na_palma")
	forma = 2 if fogo or na_palma else (1 if tipo == "pedra" else 0)
	largura = [0.65,0.95,1.0][forma]
	tamanho = objeto.scale.x
	altura = 0
	if fogo or na_palma:
		tamanho = 1
		altura = 0.0 if fogo else NA_PALMA
	elif tipo == "pedra":
		altura = caixa.get_center().y * objeto.scale.y
	elif tipo == "aldeao":
		# Escala B: a mão segue do tamanho de antes; os dedos fecham mais pra cintura menor.
		largura = 0.5 * Escala.ALDEAO / Escala.MAO
		tamanho = 1
		altura = 0.98 * Escala.ALDEAO
	else:
		altura = {"arvore_b":0.75,"pinheiro":0.85}.get(tipo,0.62) * objeto.scale.y

# A pilha na mão cresceu ou diminuiu: só o peso e a altura mudam, sem pegar de novo.
func medir(objeto: Node3D, caixa: AABB) -> void:
	peso = peso_da_pedra(objeto, caixa)
	altura = NA_PALMA if objeto.has_meta("na_palma") else caixa.get_center().y * objeto.scale.y

# Item 2: quanto a mão precisa subir, no ponto alvo, pra parte de baixo dela (da ponta ao punho) e do que
# ela segura ficar acima do chão, dos telhados, das árvores, das pedras e das pilhas. Com algo aceso pra
# pegar, só o chão conta: ela desce até o objeto como antes. O que ela segura não conta como obstáculo.
func folga_embaixo(vila: Node3D, alvo: Vector3, sem_chao := false) -> float:
	if embaixo_da_mao.is_empty():
		return 0.0
	var so_chao: bool = vila.alcance.tem_o(vila.iluminado) and not vila.milagres.gravidade.aberta
	var falta := 0.0
	var perto := []
	var centro := Vector2(alvo.x, alvo.z)
	if not so_chao:
		# Só o que está perto da mão (a mão inteira cabe em uns 7 m). Distância antes de tudo, é barato.
		for objeto: Node3D in vila.caixas:
			if absf(objeto.position.x - centro.x) > 12 or absf(objeto.position.z - centro.y) > 12:
				continue
			if objeto == vila.segurado or not objeto.visible or objeto in vila.voos:
				continue
			if objeto not in vila.rotinas.reservas and objeto not in vila.lenha.pilhas:
				continue
			var caixa: AABB = objeto.global_transform * vila.caixas[objeto]
			# Deitada, a caixa alinhada ao mundo fica enorme: vale a faixa do tronco.
			if vila.arvore_deitada(objeto):
				caixa = caixa.grow(-0.25 * minf(caixa.size.x, caixa.size.z))
			perto.append([Rect2(caixa.position.x, caixa.position.z, caixa.size.x, caixa.size.z), caixa.end.y])
		for extra in predios_sem_caixa(vila):
			if extra[0].grow(8).has_point(centro):
				perto.append(extra)
	var solidos: Dictionary = {} if so_chao else vila.solidos_dos_lotes()
	for desvio in embaixo_da_mao:
		var q := Vector3(alvo.x + desvio.x, alvo.y, alvo.z + desvio.z)
		var p := Vector2(q.x, q.z)
		var topo := -INF
		# Puxando o mapa no chão, a mão agarra a terra (afunda os dedos): o chão não conta, só o que tem em cima.
		var chao = null if sem_chao else vila.relevo.pisar_em(q)
		if chao != null:
			topo = chao.y
		for lote: Rect2 in solidos:
			if lote.has_point(p):
				# Lote aberto (o recanto): só o que é sólido conta (recanto.partes).
				for s: Dictionary in solidos[lote].get("partes", [solidos[lote]]):
					var l: Vector3 = s.inversa * (q - s.centro)
					if absf(l.x) < s.meia.x + 0.2 and absf(l.z) < s.meia.z + 0.2:
						topo = maxf(topo, s.centro.y + s.meia.y)
		for item in perto:
			if item[0].has_point(p):
				topo = maxf(topo, item[1])
		if is_finite(topo):
			# A parte de baixo da mão (ou do que ela segura) nesse ponto fica desvio.y acima do ponto de contato.
			falta = maxf(falta, topo + FOLGA_ACIMA - (alvo.y + desvio.y))
	return falta

# Árvore dos Desejos e armazéns (fora da caixa girada do item 19): caixa do modelo no mundo.
var _predios_extras := []
var _predios_extras_conta := -1
func predios_sem_caixa(vila: Node3D) -> Array:
	var nos: Array = []
	for local in vila.armazens.locais:
		if is_instance_valid(local) and local not in nos:
			nos.append(local)
	# Muda também quando um armazém ganha o modelo novo, mais alto.
	var conta: int = hash([nos.size(), nos.filter(func(n): return n.has_meta("nivel")).size(), vila.desejos.colocada])
	if conta == _predios_extras_conta:
		return _predios_extras
	_predios_extras_conta = conta
	_predios_extras = []
	for n: Node3D in nos:
		var lim := AABB(n.global_position, Vector3.ZERO)
		for parte: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
			if parte.mesh != null:
				lim = lim.merge(parte.global_transform * parte.get_aabb())
		_predios_extras.append([Rect2(lim.position.x, lim.position.z, lim.size.x, lim.size.z), lim.end.y])
	if vila.desejos.colocada:
		_predios_extras.append(vila.desejos.volume())
	return _predios_extras

# Guarda os pontos de baixo da mão no quadro atual (relativos ao ponto de contato), pro próximo quadro:
# em cada uma das 3×3 colunas da caixa da mão, o ponto mais baixo (girada, muda de canto). Segurando
# algo, entram também os cantos de baixo dele.
func medir_embaixo(objeto: Node3D, caixa_objeto: AABB) -> void:
	if caixa_da_mao == AABB():
		var primeira := true
		var inversa := mao.global_transform.affine_inverse()
		for parte: MeshInstance3D in mao.find_children("*", "MeshInstance3D", true, false):
			var dela := (inversa * parte.global_transform) * parte.get_aabb()
			caixa_da_mao = dela if primeira else caixa_da_mao.merge(dela)
			primeira = false
		if primeira:
			return
	embaixo_da_mao.clear()
	var lim := caixa_da_mao
	for i in 3:
		for k in 3:
			var mais_baixo := Vector3.INF
			for j in 3:
				var g := mao.global_transform * (lim.position + lim.size * Vector3(i / 2.0, j / 2.0, k / 2.0))
				if g.y < mais_baixo.y:
					mais_baixo = g
			embaixo_da_mao.append(mais_baixo - ponto)
	if ponta_do_cabo > 0.0:
		for x in [0.9, 1.4, na_ponta.x]:
			embaixo_da_mao.append(mao.global_transform * (CENTROS[1] + Vector3(x, -0.2, 0)) - ponto)
	if objeto != null and caixa_objeto != AABB():
		var dele := objeto.global_transform * caixa_objeto
		for canto in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0.5)]:
			var g := Vector3(dele.position.x + dele.size.x * canto.x, dele.position.y, dele.position.z + dele.size.z * canto.y)
			embaixo_da_mao.append(g - ponto)

# Onde ela está desenhada: raiz e ponta de cada dedo, a palma e o punho. Pra saber se dá pra vê-la (ponteiro.gd).
func pontos_da_mao() -> PackedVector3Array:
	var pontos := PackedVector3Array([ossos.global_transform * Vector3(0, 0, -0.55), ossos.global_transform * Vector3(0, 0, PUNHO)])
	for i in 5:
		pontos.append(ossos.global_transform * ossos.get_bone_global_pose(3 * i).origin)
		pontos.append(ossos.global_transform * ossos.get_bone_global_pose(3 * i + 2).origin)
	return pontos

# Onde no mundo ela está tocando: o chão debaixo do mouse ou a frente da casa. É daqui que se mede quem está perto dela.
func lugar() -> Vector3:
	return ponto + recuo

# Mão livre, cinzel, martelo e puxando o mapa: o ponto de contato fica na linha entre a câmera e o chão debaixo do mouse, na
# frente da primeira coisa que essa linha encontra. No chão limpo ela só paira, mais baixo com a câmera deitada.
func na_linha_do_mouse(vila: Node3D, solo: Vector3, altura_no_chao: float, onda: float, dt: float) -> Vector3:
	if desvio == null:
		desvio = Desvio.new(vila)
	var olho: Vector3 = vila.camera.global_position
	var rumo := solo.direction_to(olho)
	var caminho := solo.distance_to(olho)
	var sobe := maxf(rumo.y, 0.05)
	var pairar := minf(altura_no_chao / sobe, minf(altura_no_chao * PAIRAR_ATE, caminho * PAIRAR_PARTE))
	var puxando: bool = vila.ancora != null
	var lista := desvio.formas(olho, solo) if not puxando or agarrou == null or agarrou != solo else []
	var bate := Desvio.primeira(lista, olho, solo) if agarrou == null else maxf(0.0, rumo.dot(agarrou - solo))
	if not puxando:
		agarrou = null
		bate = maxf(bate, desvio.no_alvo(olho, solo, bate))
	elif agarrou == null:
		agarrou = solo + rumo * bate
	var destino := maxf(pairar, bate + Desvio.FOLGA if bate > 0.0 else 0.0)
	# Com algo aceso debaixo do dedo, ela encosta nele como está; senão a mão inteira tem de caber.
	if not embaixo_da_mao.is_empty() and (vila.pegada.fora_do_dedo or not vila.alcance.tem_o(vila.iluminado)):
		# O corpo dela no tamanho que terá em cada distância: medido no de agora, encolher ao chegar perto já a livrava, ela
		# voltava, crescia e entrava de novo, sem parar.
		var agora := maxf(0.001, mao.scale.x)
		var frente := rumo.dot(vila.camera.global_basis.z)
		var tamanho_em := func(s: float) -> float: return tamanho_livre(vila, (caminho - s) * frente) * Escala.MAO / agora
		destino = Desvio.livrar(lista, olho, solo, destino, 7.0 * tamanho_livre(vila, INF) * Escala.MAO, embaixo_da_mao, tamanho_em)
		# O morro: olhando por cima de um barranco, o punho fica sobre um chão mais alto que o do mouse.
		for volta in (0 if puxando else 5):
			var falta := 0.0
			var cabe: float = tamanho_em.call(destino)
			for d in embaixo_da_mao:
				var q := solo + rumo * destino + d * cabe
				var terra = vila.solo_em(q)
				if terra != null:
					falta = maxf(falta, terra.y + 0.1 - q.y)
			destino = maxf(destino, minf(caminho * 0.7, destino + falta / maxf(rumo.y, 0.3)))
			if falta < 0.5:
				break
	destino = minf(destino, caminho - maxf(0.6, vila.distancia * 0.05))
	# Com o mouse e a câmera parados ela não volta atrás: só o balanço do punho já trocaria a conta de lado, sem parar.
	var situacao := [olho, solo, vila.iluminado, vila.construcao.tipo, puxando]
	var parada: bool = situacao == situacao_antes
	situacao_antes = situacao
	if ponto == Vector3.INF or dt <= 0.0:
		vem = destino
		vem_ate = destino
	else:
		destino = maxf(destino, vem_ate) if parada else destino
		vem_ate = destino
		# Entrando na frente de uma casa ela chega ligeiro, senão atravessava a parede; voltando, devagar.
		vem = lerpf(vem, destino, 1.0 - exp(-dt * (40.0 if destino > vem else 12.0)))
	vem = minf(vem, caminho - 0.6)
	recuo = -rumo * vem if bate <= 0.0 else Vector3.ZERO
	return solo + rumo * maxf(0.0, vem + onda)

# A escala da mão vazia, a `fundo` metros da câmera.
func tamanho_livre(vila: Node3D, fundo: float) -> float:
	return minf(1.0, vila.distancia / 20.0) * clampf(fundo / (vila.distancia * PERTO_DEMAIS), 0.05, 1.0)

func ensinar(afago: bool) -> void:
	carinho = afago
	gesto = 0.85 if carinho else 0.44

func atualizar(vila: Node3D, solo: Variant, dt: float) -> void:
	var objeto: Node3D = vila.segurado
	# A esfera da Gravidade vai na mão como a bola de fogo, só que mais alta enquanto está aberta.
	var fogo: bool = vila.milagres.escolha in ["Fogo", "Gravidade"] or (objeto != null and objeto == vila.milagres.bola)
	if fogo and forma != 2:
		forma = 2
		peso = 0
		largura = 1
		altura = 0
		tamanho = 1
	if fogo:
		altura = move_toward(altura, vila.milagres.Gravidade.ERGUE if vila.milagres.gravidade.aberta else 0.0, dt * 5.0)
	if objeto and objeto != anterior and not fogo:
		pegar(objeto, objeto == vila.milagres.bola, vila.caixas.get(objeto,AABB()))
	anterior = objeto
	fechamento = move_toward(fechamento, 1 if objeto or fogo else 0, dt / (0.3 + peso * 0.14 if objeto or fogo else 0.2))
	var f := smoothstep(0,1,fechamento)
	# Item 6: com o martelo ou o cinzel, a mão fecha segurando o cabo em vez de apontar.
	var com_martelo: bool = vila.construcao.tipo == vila.construcao.MARTELO and not objeto
	var com_cinzel: bool = vila.construcao.tipo == vila.construcao.CINZEL and not objeto
	mostrar_martelo(com_martelo)
	mostrar_cinzel(com_cinzel)
	var com_cabo := com_martelo or com_cinzel
	var apontar: bool = vila.construcao.tipo != "" and not com_cabo
	aponta = move_toward(aponta, 1.0 if apontar and not objeto else 0.0, dt * 6.0)
	var livre: bool = not objeto and not apontar and not com_cabo and vila.ancora == null and vila.milagres.escolha == "" and gesto <= 0
	# Com o aceso só debaixo da palma ela não muda nada: mudando, a área de pegar mudava junto e ele piscava.
	var preparar: bool = livre and not vila.pegada.fora_do_dedo and vila.alcance.tem_o(vila.iluminado) and not vila.pesada_demais(vila.iluminado)
	var tempo: float = vila.tempo
	var repouso := 0.12
	var elevacao := minf(1.7,vila.distancia * 0.08)
	# Medir o deslocamento real do mapa no referencial da câmera, sem
	# modificar a âncora, as coordenadas do mouse ou o deslocamento.
	var puxando: bool = vila.ancora != null
	var carga := Vector2.ZERO
	if puxando and apoio > 0 and dt > 0:
		var delta: Vector3 = (alvo_anterior - vila.alvo).rotated(Vector3.UP, -vila.giro)
		carga = (Vector2(delta.x,delta.z) / (dt * maxf(6, vila.distancia * 0.45))).limit_length()
	alvo_anterior = vila.alvo
	esforco = esforco.lerp(carga, 1.0-exp(-13*dt))
	apoio = move_toward(apoio, 1.0 if puxando else 0.0, dt * 7)
	if puxando:
		solo = vila.ancora
		repouso = 0.79
		elevacao = 1.0
	elif preparar:
		repouso = 0.32
		elevacao = 1
	elif vila.milagres.escolha != "":
		repouso = -0.05
	# Palma pra baixo e dedos curvos, com o broto de luz embaixo.
	if vila.milagres.escolha == "Cura" and not puxando:
		repouso = 0.42
	var destino := Vector4(0,1.2,1.2,1.2) if apontar else Vector4.ONE * repouso
	if livre:
		destino = Vector4(0.07, 0.15, 0.22, 0.32) if preparar else dedos_em_repouso(tempo)
	if puxando:
		destino = Vector4(0.75,0.77,0.84,0.94) + Vector4.ONE * (0.18 * esforco.length() + 0.09 * esforco.y)
	if com_cabo:
		destino = CURVAS[1]
	agarra = maxf(vila.toque.aperto(), agarra - dt * 5.0)
	var fecha := smoothstep(0.0, 0.8, agarra)
	destino = destino.lerp(Vector4(1.3, 1.35, 1.35, 1.4), fecha)
	var alvo := Vector3.ZERO
	var giro_gesto := 0.0
	chao = solo
	# Em cima do ícone de um desejo ela se recolhe, e quem aponta é o cursor (ponteiro.gd).
	mao.visible = (solo != null and vila.lendo == null) or gesto > 0
	if not mao.visible:
		ponto = Vector3.INF
		toca = Vector3.INF
		recuo = Vector3.ZERO
		return
	if gesto > 0:
		var t := 1 - gesto / (0.85 if carinho else 0.44)
		var onda := sin(t * TAU * 1.5) if carinho else sin(t * PI)
		alvo = vila.tutu.corpo.position + Vector3.UP * vila.tutu.limites().end.y * vila.tutu.corpo.scale.y
		alvo += Vector3(0.65*onda,0.25,0) if carinho else Vector3(1.5-3*t,1.6-1.55*onda,0)
		giro_gesto = 0.1*onda if carinho else 1.1*(1-2*t)
		destino = Vector4.ONE * (0.23 if carinho else 0.02)
		gesto = maxf(0,gesto-dt)
	else:
		var onda := 0.10 * sin(tempo * 1.85) + 0.055 * sin(tempo * 2.73)
		var preso := f if objeto or fogo else f * f
		var livre_em := Vector3.ZERO
		if preso < 1.0 and aponta < 1.0:
			# Copiando, os dedos afundam um pouco no telhado, como quem agarra.
			livre_em = na_linha_do_mouse(vila, solo, elevacao, onda * relaxamento - 0.9 * fecha, dt)
		if preso > 0.0:
			alvo = solo + Vector3.UP * (1.2 + altura - 0.28 * peso + onda * relaxamento)
			# Item 2: o que ela segura e a mão inteira passam por cima do que tem embaixo.
			var falta := folga_embaixo(vila, alvo, puxando)
			acima = move_toward(acima, falta, dt * (14.0 if falta > acima else 5.0) * clampf(absf(falta - acima), 1.0, 3.0))
			alvo.y += acima
			recuo *= 1.0 - preso
		else:
			acima = 0.0
		alvo = livre_em.lerp(alvo, preso)
		# Item 20: apontando, a ponta do dedo desce até o ponto (um fio acima do chão).
		alvo = alvo.lerp(solo + Vector3.UP * ALTURA_APONTANDO, aponta)
		if aponta > 0.0:
			recuo *= 1.0 - aponta
		toca = alvo.lerp(solo + Vector3.UP * acima, preso)
		alvo.y += 0.9 * impulso * subida_do_golpe()
	if gesto > 0:
		toca = alvo
		recuo = Vector3.ZERO
	if ponto == Vector3.INF:
		ponto = alvo
		inclinacao = Vector2.ZERO
		relaxamento = 0.0
	if not objeto and gesto <= 0:
		# Chegar mais perto ou mais longe da câmera não é mexer a mão: na tela ela está parada.
		var linha := alvo.direction_to(vila.camera.global_position)
		ponto += linha * (alvo - ponto).dot(linha)
	# Só o pulso recebe inércia lateral, no referencial da câmera.
	# A ponta acompanha o cursor de perto mesmo numa mudança brusca.
	var velocidade := (alvo - ponto).rotated(Vector3.UP, -vila.giro) * 20.0
	# Ao parar, o punho assenta em torno do ponto de contato. O raio de seleção não muda.
	var solto := 1.0 - smoothstep(1.0, 10.0, Vector2(velocidade.x, velocidade.z).length())
	var repousar := (0.35 if preparar else 0.65 + 0.35 * solto) if livre else 0.0
	relaxamento = lerpf(relaxamento, repousar, 1.0 - exp(-dt * (5.0 if livre else 18.0)))
	var balanco := Vector2(minf(0.2, velocidade.length() * 0.003), clampf(-velocidade.x * 0.004, -0.3, 0.3))
	inclinacao = inclinacao.lerp(balanco, 1.0 - exp(-14.0 * dt))
	ponto = ponto.lerp(alvo, 1.0 - exp(-24.0 * dt))
	if not objeto and gesto <= 0:
		ponto = alvo + (ponto - alvo).limit_length(0.22 * clampf(vila.distancia / 20.0, 0.2, 1.0))
	var fundo: float = -(vila.camera.global_transform.affine_inverse() * ponto).z
	var escala := lerpf(tamanho_livre(vila, fundo),tamanho,f)
	mao.scale = Vector3.ONE * escala * Escala.MAO
	var rolamento := [-PI/2, 0.0, PI][forma] as float
	var pulso := Vector3(0.15 + 0.055 * sin(tempo * 1.85 + 0.5),
		0.34 + 0.065 * sin(tempo * 1.14), 0.19 + 0.07 * sin(tempo * 1.53 + 0.9))
	pulso *= relaxamento * (1.0 - f)
	mao.rotation = Vector3((-0.12-repouso*0.1)*(1-f)+inclinacao.x,
		vila.giro, lerpf(inclinacao.y+giro_gesto,rolamento,f)) + pulso
	mao.rotation += apoio * Vector3(0.34 + esforco.y * 0.24, 0.53 - esforco.x * 0.35, 0.10 + esforco.x * 0.17)
	# Apontando, a mão inclina com o dedo pra baixo: o punho fica no alto, fora do chão.
	mao.rotation.x += INCLINAR_APONTANDO * aponta
	# Martelada: o punho recua no alto e desce batendo.
	if golpe > 0:
		mao.rotation.x += 0.85 * impulso * subida_do_golpe()
		golpe = maxf(0.0, golpe - dt)
	contato = PONTA.lerp(CENTROS[forma],f)
	if aponta > 0:
		# A ponta do indicador (esqueleto), não o meio da mão.
		contato = contato.lerp(ossos.get_bone_global_pose(INDICADOR) * PONTA_DO_INDICADOR, aponta)
	ponta_do_cabo = move_toward(ponta_do_cabo, 1.0 if com_cabo and not puxando else 0.0, dt * 6.0)
	if com_cabo:
		na_ponta = CRISTAL if com_cinzel else CABECA
	if ponta_do_cabo > 0:
		# Quem fica no ponto do mouse é o cristal ou a cabeça do martelo: a mão vai pro lado e não tapa o prédio nem a prévia.
		# A ferramenta é filha da mão, e o contato se mede no esqueleto.
		var no_esqueleto: Vector3 = ossos.global_basis.inverse() * (mao.global_transform * (CENTROS[1] + na_ponta) - mao.global_position)
		contato = contato.lerp(no_esqueleto, smoothstep(0.0, 1.0, ponta_do_cabo))
	mao.position = ponto - ossos.global_basis * contato
	if objeto:
		objeto.position = ponto if fogo else vila.origem.lerp(ponto - Vector3.UP * altura,f)
	medir_embaixo(objeto if objeto and not fogo else null, vila.caixas.get(objeto, AABB()) if objeto else AABB())
	var passo := 1-exp(-dt*(14 if objeto else 10))
	var apertar := f if objeto or fogo else 0.0
	curvas = curvas.lerp(destino.lerp(CONCHA if vila.milagres.escolha == "Gravidade" else CURVAS[forma],apertar),passo)
	var polegar_livre := Vector2(-0.5 * repouso, 0.75) if not com_cabo else POLEGARES[1]
	polegar_livre += Vector2(-0.15 + 0.045 * sin(tempo * 1.33), -0.19) * relaxamento
	polegar_livre = polegar_livre.lerp(Vector2(-0.81,0.92), apoio)
	angulo = angulo.lerp(polegar_livre.lerp(POLEGARES[forma],apertar),passo)
	var solta := relaxamento * (1.0 - f)
	var oposicao := Basis(Vector3.RIGHT, angulo.x) * Basis(Vector3.UP, angulo.y)
	ossos.set_bone_pose_rotation(12, oposicao.get_rotation_quaternion())
	ossos.set_bone_pose_rotation(13, Quaternion(Vector3.RIGHT, -0.19 - 0.14 * sin(tempo * 1.85) * solta - 0.22 * f))
	ossos.set_bone_pose_rotation(14, Quaternion(Vector3.RIGHT, -0.14 - 0.12 * sin(tempo * 1.85 - 0.65) * solta - 0.16 * f))
	for i in 4:
		var c := curvas[i]
		var abrir := (1.5-i) * (0.043 + 0.031 * solta) * (1-minf(c,1)) * (1-f)
		abrir += 0.045 * sin(tempo * (1.6 + 0.21*i) + i*2.1) * solta
		var base := base_dedo(i)
		base.x *= lerpf(1, largura, f)
		var ajuste := 0.065 * sin(tempo * (2.05 + i*0.17) + i*1.8) * solta
		ossos.set_bone_pose_position(3*i, base)
		ossos.set_bone_pose_rotation(3*i, Quaternion.from_euler(Vector3(-0.72*c + ajuste, abrir, 0)))
		ossos.set_bone_pose_rotation(3*i+1, Quaternion(Vector3.RIGHT, -0.88*c - ajuste))
		ossos.set_bone_pose_rotation(3*i+2, Quaternion(Vector3.RIGHT, -0.47*c - 0.035*solta))

	# Apoiar a ponta mais baixa na terra ao inclinar o pulso.
	if apoio > 0 and not objeto and solo != null:
		var menor := INF
		var centro := Vector3.ZERO
		for i in 4:
			var ponta: Vector3 = ossos.get_bone_global_pose(i*3+2) * (Vector3.FORWARD * L[i] * 0.32)
			var deslocamento := ossos.global_basis * ponta
			menor = minf(menor, deslocamento.y)
			centro += deslocamento * 0.25
		centro.y = menor - 0.085 * escala * Escala.MAO
		# Na terra ela agarra o próprio ponto do mapa; em cima de uma casa ou da copa, o ponto dela debaixo do mouse.
		var pega: Vector3 = solo if recuo != Vector3.ZERO else ponto
		mao.position = mao.position.lerp(pega - centro, smoothstep(0,1,apoio))
	if livre:
		medir_area(vila.camera)

# --- Item 6 · martelinho -----------------------------------------------------------------------------

func martelada() -> void:
	golpe = GOLPE
	impulso = 1.0

func bater_de_leve() -> void:
	golpe = GOLPE
	impulso = DE_LEVE

# 0 → 1 subindo (45% do tempo), 1 → 0 descendo rápido até bater.
func subida_do_golpe() -> float:
	if golpe <= 0:
		return 0.0
	var t := 1.0 - golpe / GOLPE
	return smoothstep(0.0, 1.0, t / 0.45) if t < 0.45 else 1.0 - (t - 0.45) / 0.55

func mostrar_martelo(ligado: bool) -> void:
	if ligado and martelo == null:
		martelo = Node3D.new()
		martelo.name = "Martelo"
		var madeira := StandardMaterial3D.new()
		madeira.albedo_color = Color("8a5a32")
		madeira.roughness = 0.9
		var ferro := StandardMaterial3D.new()
		ferro.albedo_color = Color("6e7378")
		ferro.metallic = 0.6
		ferro.roughness = 0.45
		# Cabo atravessando o punho fechado (no eixo X da mão), cabeça na ponta do lado do mindinho.
		var cabo := MeshInstance3D.new()
		cabo.name = "Cabo"
		var cilindro := CylinderMesh.new()
		cilindro.top_radius = 0.09
		cilindro.bottom_radius = 0.1
		cilindro.height = 2.6
		cabo.mesh = cilindro
		cabo.material_override = madeira
		cabo.rotation.z = PI / 2
		cabo.position = CENTROS[1] + Vector3(0.55, 0.0, 0.0)
		martelo.add_child(cabo)
		var cabeca := MeshInstance3D.new()
		cabeca.name = "Cabeca"
		var bloco := BoxMesh.new()
		bloco.size = Vector3(0.36, 0.42, 0.95)
		cabeca.mesh = bloco
		cabeca.material_override = ferro
		cabeca.position = CENTROS[1] + Vector3(1.75, 0.0, 0.0)
		martelo.add_child(cabeca)
		mao.add_child(martelo)
	if martelo != null:
		martelo.visible = ligado

func mostrar_cinzel(ligado: bool) -> void:
	if ligado and cinzel == null:
		cinzel = load(preload("res://construcoes_modelo.gd").CINZEL).instantiate()
		cinzel.name = "Cinzel"
		# O mesmo punho fechado do martelo: as medidas do modelo já são as dele.
		cinzel.position = CENTROS[1]
		for nome in ["Cristal", "Runa"]:
			var parte: MeshInstance3D = cinzel.get_node(nome)
			var aceso: StandardMaterial3D = parte.mesh.surface_get_material(0).duplicate()
			aceso.emission_enabled = true
			aceso.emission = Color("42e0c4")
			aceso.emission_energy_multiplier = 0.35 if nome == "Cristal" else 0.8
			parte.material_override = aceso
		mao.add_child(cinzel)
	if cinzel != null:
		cinzel.visible = ligado
