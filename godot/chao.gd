extends RefCounted

# Item 13 · Construir em desnível (Jean 21 dez). O chão da ilha é uma grade regular de 281 × 281 vértices
# (avora.MALHA_DO_CHAO). Sob um prédio em desnível leve o chão é aplainado na altura média, com a borda
# suavizada (perto de rua, na altura do chão dela, e o que sobrar é terra com grama, aterro.gd); em desnível
# médio só o que fica acima é cortado, e o prédio ganha uma base de pedra aparente até o chão mais baixo. Íngreme continua recusado. A malha visual e a colisão mudam juntas, e o save
# guarda cada corte (arquivo.gd, campo "chao") para refazer o mesmo chão ao carregar.

# Faixas pela razão desnível/largura do lote (Jean: leve aplaina, médio ganha base, íngreme recusa).
const LEVE := 0.30
const MEDIO := 0.65
const MAX_MEDIO := 3.0
# A base de pedra desce um pouco abaixo do chão mais baixo, para não ver fresta.
const FUNDO_DA_BASE := 0.35
# Folgas em volta do lote, em passos da grade: plano até 1,2 passo, borda suavizada até 2,5.
const PLANO := 1.2
const BORDA := 2.5
# Praça nova (ideia 25, rodada 4): o corte redondo, com `raio`. Plano até um pouco além da beira e uma borda bem mais larga
# que a dos prédios, porque estrada só sobe 25°. Borda maior não ajuda: numa encosta comprida ela sobe mais no fim (8 m, 28°).
const PLANO_DA_PRACA := 1.0
const BORDA_DA_PRACA := 6.0
const COR_DA_BASE := Color("8b8378")

var vila
var malha: MeshInstance3D
# Colisão do chão em blocos de BLOCO × BLOCO células: aplainar refaz só os blocos mexidos (a ilha inteira
# levava ~130 ms a cada prédio). Mesma ordem e giro dos triângulos do create_trimesh_shape.
const BLOCO := 20
var blocos: Array[ConcavePolygonShape3D] = []
# Faces de todos os blocos numa lista só: o bloco b ocupa de blocos_comeco[b] a blocos_comeco[b + 1].
var faces := PackedVector3Array()
var blocos_comeco := PackedInt32Array()
var dados: Array
var vertices: PackedVector3Array
var normais: PackedVector3Array
var indices: PackedInt32Array
var grade := PackedInt32Array()
var inicio := 0.0
var passo := 1.0
var lado := 0
# Onde cada vértice aparece na lista de faces.
var faces_comeco := PackedInt32Array()
var faces_lista := PackedInt32Array()
var cortes: Array = []
# Alturas da malha importada: o save guarda só os vértices que diferem delas (revisão separada: refazer
# os cortes ao carregar dava outro chão, porque as travas de rua e vizinho ainda não existem no load).
var originais := PackedFloat32Array()
# Vértices que já mudaram alguma vez: o save olha só estes, não os da ilha toda.
var mudados := {}
var pronto := false
static var tinta_base: StandardMaterial3D

func _init(cena) -> void:
	vila = cena

# Chamado em avora.preparar_ilha com a malha do chão, antes da colisão (montar_colisao).
func registrar(m: MeshInstance3D, grade_do_chao: Dictionary) -> void:
	malha = m
	inicio = grade_do_chao.inicio
	passo = grade_do_chao.passo
	lado = grade_do_chao.lado
	var mesh := m.mesh as ArrayMesh
	if mesh == null or mesh.get_surface_count() != 1 or not m.global_transform.is_equal_approx(Transform3D.IDENTITY):
		push_warning("Item 13: chão da ilha fora do formato esperado; prédios em desnível não aplainam.")
		return
	dados = mesh.surface_get_arrays(0)
	vertices = dados[Mesh.ARRAY_VERTEX]
	normais = dados[Mesh.ARRAY_NORMAL] if dados[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	indices = dados[Mesh.ARRAY_INDEX] if dados[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if vertices.size() != lado * lado or indices.is_empty() or normais.size() != vertices.size():
		push_warning("Item 13: chão da ilha fora do formato esperado; prédios em desnível não aplainam.")
		return
	grade.resize(lado * lado)
	grade.fill(-1)
	for i in vertices.size():
		var coluna := roundi((vertices[i].x - inicio) / passo)
		var linha := roundi((vertices[i].z - inicio) / passo)
		if coluna < 0 or linha < 0 or coluna >= lado or linha >= lado or grade[linha * lado + coluna] >= 0:
			push_warning("Item 13: chão da ilha fora da grade; prédios em desnível não aplainam.")
			return
		grade[linha * lado + coluna] = i
	originais.resize(vertices.size())
	for i in vertices.size():
		originais[i] = vertices[i].y
	pronto = true

# --- Faixa do desnível ----------------------------------------------------------------------------

# alturas: o chão medido no lote (construcao.validar_predio). Devolve {faixa, altura, fundo}.
# faixa: "leve", "medio" ou "ingreme".
static func classificar(alturas: PackedFloat32Array, largura: float) -> Dictionary:
	var menor := INF
	var maior := -INF
	var soma := 0.0
	for a in alturas:
		menor = minf(menor, a)
		maior = maxf(maior, a)
		soma += a
	var media := soma / maxf(alturas.size(), 1)
	var desnivel := maior - menor
	var faixa := "ingreme"
	if desnivel <= maxf(0.25, LEVE * largura):
		faixa = "leve"
	elif desnivel <= minf(MEDIO * largura, MAX_MEDIO):
		faixa = "medio"
	return {faixa = faixa, altura = media, fundo = menor - FUNDO_DA_BASE, desnivel = desnivel}

# --- Aplainar -------------------------------------------------------------------------------------

# corte: {centro: Vector2, giro: float, meio: float (meio lado do lote no mundo), altura: float, medio: bool}
func aplainar(corte: Dictionary) -> void:
	if not pronto:
		return
	var mexidos := aplicar(corte)
	if mexidos.is_empty():
		return
	cortes.append(corte.duplicate())
	var antes := alturas_dos_objetos(corte)
	reconstruir(mexidos)
	acomodar_objetos(antes)
	refazer_caminhos(corte)

# O chão da praça nova, na altura `altura`. Antes de existir qualquer obra ou rua: nada prende.
func aplainar_praca(praca: RefCounted, altura: float) -> void:
	aplainar({centro = praca.centro, giro = 0.0, meio = praca.raio, raio = praca.raio, altura = altura, medio = false})

# Até onde o corte é plano e onde ele acaba, do centro.
func faixas(corte: Dictionary) -> Vector2:
	if corte.has("raio"):
		return Vector2(corte.raio + PLANO_DA_PRACA, corte.raio + PLANO_DA_PRACA + BORDA_DA_PRACA)
	return Vector2(corte.meio + PLANO * passo, corte.meio + BORDA * passo)

# Distância do centro na forma do corte: quadrado girado ou círculo.
static func ate_o_corte(corte: Dictionary, p: Vector2) -> float:
	if corte.has("raio"):
		return p.distance_to(corte.centro)
	var local: Vector2 = (p - corte.centro).rotated(corte.giro)
	return maxf(absf(local.x), absf(local.y))

# Ao carregar: as alturas salvas voltam direto, e a malha e a colisão são refeitas uma vez só.
func restaurar(salvo: Variant) -> void:
	cortes.clear()
	if not salvo is Dictionary or not pronto:
		return
	var lista = salvo.get("vertices")
	var alturas = salvo.get("alturas")
	if not lista is PackedInt32Array or not alturas is PackedFloat32Array or lista.size() != alturas.size():
		return
	if salvo.get("cortes") is Array:
		cortes = salvo.cortes.duplicate(true)
	var mexidos := {}
	for k in lista.size():
		var i: int = lista[k]
		if i < 0 or i >= vertices.size() or not is_finite(alturas[k]):
			continue
		mexidos[i] = absf(alturas[k] - vertices[i].y)
		vertices[i].y = alturas[k]
		mudados[i] = true
	if not mexidos.is_empty():
		reconstruir(mexidos)

func salvar() -> Dictionary:
	var lista := PackedInt32Array()
	var alturas := PackedFloat32Array()
	if pronto:
		var ordem := mudados.keys()
		ordem.sort()
		for i: int in ordem:
			if vertices[i].y != originais[i]:
				lista.append(i)
				alturas.append(vertices[i].y)
	return {cortes = cortes.duplicate(true), vertices = lista, alturas = alturas}

# Caminho de terra da porta das casas perto: feito rente ao chão antigo, é refeito no novo.
func refazer_caminhos(corte: Dictionary) -> void:
	var c = vila.construcao
	if c == null:
		return
	var alcance: float = corte.meio + BORDA * passo * 1.42 + c.DISTANCIA_PORTA + 2.0
	for predio: Node3D in c.caminhos.keys():
		if is_instance_valid(predio) and Vector2(predio.global_position.x, predio.global_position.z).distance_to(corte.centro) < alcance:
			c.remover_caminho(predio)
			c.criar_caminho(predio)

# Muda as alturas dos vértices em volta do lote. Devolve {vertice: quanto mudou} dos que mudaram.
func aplicar(corte: Dictionary) -> Dictionary:
	var presos := {} if corte.has("raio") else vertices_presos(corte)
	var centro: Vector2 = corte.centro
	var h: float = corte.altura
	var medio: bool = corte.medio
	var plano := faixas(corte).x
	var borda := faixas(corte).y
	var alcance := borda * 1.42
	var primeira := Vector2i(((centro - Vector2.ONE * alcance - Vector2.ONE * inicio) / passo).floor()).maxi(0)
	var ultima := Vector2i(((centro + Vector2.ONE * alcance - Vector2.ONE * inicio) / passo).ceil()).mini(lado - 1)
	var mexidos := {}
	for linha in range(primeira.y, ultima.y + 1):
		for coluna in range(primeira.x, ultima.x + 1):
			var i := grade[linha * lado + coluna]
			var v := vertices[i]
			var d := ate_o_corte(corte, Vector2(v.x, v.z))
			if d >= borda:
				continue
			var peso := 1.0
			if d > plano:
				var t := (d - plano) / (borda - plano)
				peso = 1.0 - t * t * (3.0 - 2.0 * t)
			var alvo := lerpf(v.y, h, peso)
			# Médio: só corta o que fica acima; embaixo do lote a base de pedra cobre a diferença.
			if medio and alvo > v.y:
				continue
			if absf(alvo - v.y) < 0.002:
				continue
			if presos.has(i):
				continue
			mexidos[i] = maxf(mexidos.get(i, 0.0), absf(alvo - v.y))
			vertices[i].y = alvo
			mudados[i] = true
	return mexidos

# Vértices que não podem mudar: os que têm rua, praça, outro prédio ou campo em algum triângulo em volta. O
# chão de cada um fica exatamente como estava, senão o mato passa por cima da rua e da laje do vizinho
# (Jean, 22 dez: a rua sumia engolida pela grama ao pôr casas dos dois lados numa ladeira).
var presos_de := []
var presos_guardados := {}

func vertices_presos(corte: Dictionary) -> Dictionary:
	var c = vila.construcao
	if c == null:
		return {}
	var chave := [corte.centro, c.vias.size(), vila.fixos.size(), vila.campos.todos().size()]
	if chave == presos_de:
		return presos_guardados
	presos_de = chave
	presos_guardados = {}
	var alcance: float = (corte.meio + BORDA * passo) * 1.42 + passo * 1.5
	var vias: Array = c.vias.filter(func(r): return corte.centro.distance_to(Geometry2D.get_closest_point_to_segment(corte.centro, r.a, r.b)) < alcance + r.raio)
	var lotes := []
	for k in vila.fixos.size():
		# O lote do Tutu anda com ele: não trava o chão.
		if k != vila.indice_tutu and vila.fixos[k].grow(alcance).has_point(corte.centro) and vila.fixos[k].get_center().distance_to(corte.centro) > 0.05:
			lotes.append([vila.fixos[k].grow(0.05), c.dono_do_lote(vila.fixos[k])])
	# Os seis triângulos em volta de um vértice (diagonal da malha), nas pontas e no meio das arestas.
	var volta := [Vector2.ZERO]
	for d in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, -1)]:
		volta.append_array([d * passo, d * passo * 0.5])
	for d in [Vector2(0.5, 0.5), Vector2(-0.5, 1), Vector2(-1, 0.5), Vector2(-0.5, -0.5), Vector2(0.5, -1), Vector2(1, -0.5)]:
		volta.append(d * passo)
	var primeira := Vector2i(((corte.centro - Vector2.ONE * (alcance + inicio)) / passo).floor()).maxi(0)
	var ultima := Vector2i(((corte.centro + Vector2.ONE * (alcance - inicio)) / passo).ceil()).mini(lado - 1)
	for linha in range(primeira.y, ultima.y + 1):
		for coluna in range(primeira.x, ultima.x + 1):
			var v := Vector2(coluna, linha) * passo + Vector2.ONE * inicio
			for d: Vector2 in volta:
				var q := v + d
				if c.praca.dentro(q) or lotes.any(func(f): return f[0].has_point(q) and (f[1].is_empty() or c.no_lote_girado(f[1][0], f[1][1], q, 0.05))) or vila.campos.ocupa(q, 0.05) \
						or vias.any(func(r): return q.distance_to(Geometry2D.get_closest_point_to_segment(q, r.a, r.b)) < r.raio + 0.05):
					presos_guardados[grade[linha * lado + coluna]] = true
					break
	return presos_guardados

# Menor e maior altura do chão dentro do lote (13 × 13 pontos).
func extremos(centro: Vector2, giro: float, meio: float) -> Vector2:
	var e := Vector2(INF, -INF)
	for x in range(-6, 7):
		for z in range(-6, 7):
			var q := centro + (Vector2(x, z) * meio / 6.0).rotated(-giro)
			var y := altura_em(q.x, q.y)
			if is_finite(y):
				e = Vector2(minf(e.x, y), maxf(e.y, y))
	return e

# Perto de rua, praça ou outro lote há chão que não muda, e é ele que manda na altura (Jean, 30 dez): o prédio
# fica no ponto mais alto que sobra dele no lote, e o resto do terreno é nivelado com isso. Sem chão preso, vale a
# altura pedida. O médio só corta, e sobe até nada atravessar o piso.
func assentar(corte: Dictionary, com_base: bool) -> void:
	if not pronto:
		return
	if com_base and not corte.medio:
		corte.altura = altura_da_rua(corte)
	for vez in 8:
		var antes := vertices.duplicate()
		aplicar(corte)
		var e := extremos(corte.centro, corte.giro, corte.meio)
		vertices = antes
		var alto: bool = e.y > corte.altura + 0.01
		if alto:
			corte.altura = e.y
		if not alto or vez == 7:
			# A base de pedra é só da ladeira de verdade (médio). No leve, o que sobrar vira terra com grama (aterro.gd).
			if com_base and corte.medio:
				corte.fundo = minf(corte.get("fundo", INF), e.x - FUNDO_DA_BASE)
			return

# O mais baixo dos chãos presos que ficam no lote: dali, assentar sobe só o que precisar. Sem nenhum, a altura pedida.
func altura_da_rua(corte: Dictionary) -> float:
	var menor := INF
	var presos := vertices_presos(corte)
	for i: int in presos:
		var v := vertices[i]
		if ate_o_corte(corte, Vector2(v.x, v.z)) < corte.meio + passo * 0.5:
			menor = minf(menor, v.y)
	return menor if menor < INF else corte.altura

# --- Aterro: terra com grama no vão pequeno (aterro.gd) ----------------------------------------------

const Aterro = preload("res://aterro.gd")
const SETOR_DO_ATERRO := 8.0
var aterros := {}

# Um prédio nivelado sem base de pedra. Devolve o nó, ou null se não sobra vão.
func aterrar(centro: Vector2, giro: float, meio: float, altura: float, redondo: bool) -> MeshInstance3D:
	if not pronto or vila.paisagem == null:
		return null
	var vao := altura - extremos(centro, giro, meio).x
	if vao < 0.02:
		return null
	var a := Aterro.new(vila, centro, giro, meio, altura, redondo, vao)
	for s in setores_de(a.caixa):
		aterros.get_or_add(s, []).append(a)
	return a

func desaterrar(a: MeshInstance3D) -> void:
	for s in setores_de(a.caixa):
		aterros[s].erase(a)
		if aterros[s].is_empty():
			aterros.erase(s)

static func setores_de(caixa: Rect2) -> Array:
	var de := Vector2i((caixa.position / SETOR_DO_ATERRO).floor())
	var ate := Vector2i((caixa.end / SETOR_DO_ATERRO).floor())
	var lista := []
	for x in range(de.x, ate.x + 1):
		for y in range(de.y, ate.y + 1):
			lista.append(Vector2i(x, y))
	return lista

# Mudou o chão, uma rua ou um lote ali: o aterro que encosta é refeito no próximo quadro.
var aterros_velhos := {}
func mudou_em_volta(area: Rect2) -> void:
	if aterros.is_empty():
		return
	for s in setores_de(area):
		for a in aterros.get(s, []):
			if a.caixa.intersects(area):
				a.velho = true
				aterros_velhos[a] = true

func atualizar_aterros() -> void:
	for a in aterros_velhos:
		if is_instance_valid(a):
			a.desenhar()
	aterros_velhos.clear()

# --- Pátio aberto: anda-se no piso do prédio ----------------------------------------------------------

# Creche, pedreira e Recanto têm gente andando dentro. Na ladeira o prédio fica em cima da base de pedra, com o chão da ilha lá
# embaixo: sem isto, quem entrava afundava até o pescoço (Jean, 30 dez). Na frente do vão, uma rampa curta até o chão de fora.
const RAMPA := 1.0

class Patio:
	var centro: Vector2
	var giro: float
	var meio: float
	var vao: float
	var piso: float

	func altura(p: Vector2, solo: float) -> float:
		var q := (p - centro).rotated(giro)
		var fora := maxf(maxf(absf(q.x) - meio, -q.y - meio), 0.0)
		if fora > 0.0 or q.y > meio + RAMPA or (q.y > meio and absf(q.x) > vao):
			return solo
		return piso if q.y <= meio else lerpf(piso, solo, smoothstep(0.0, RAMPA, q.y - meio))

# O templo é redondo, com degraus em toda a volta: sobe da beira (`fora`) até a varanda (`meio`).
class Degraus extends Patio:
	var fora: float

	func altura(p: Vector2, solo: float) -> float:
		var d := p.distance_to(centro)
		return solo if d >= fora else lerpf(piso, solo, clampf((d - meio) / (fora - meio), 0.0, 1.0))

var patios := {}
var patios_ali := {}

# `meio`: metade do lado do lote. `vao`: metade da entrada, no +Z. `piso`: altura do chão do modelo.
func abrir_patio(n: Node3D, meio: float, vao: float, piso: float) -> void:
	var a := Patio.new()
	a.meio = meio
	a.vao = vao
	guardar_patio(n, a, piso)

func abrir_degraus(n: Node3D, varanda: float, fora: float, piso: float) -> void:
	var a := Degraus.new()
	a.meio = varanda * n.scale.x
	a.fora = fora * n.scale.x
	guardar_patio(n, a, piso * n.scale.y)

func guardar_patio(n: Node3D, a: Patio, piso: float) -> void:
	fechar_patio(n)
	a.centro = Vector2(n.position.x, n.position.z)
	a.giro = n.rotation.y
	a.piso = n.position.y + piso
	patios[n] = a
	for s in setores_do_patio(a):
		patios_ali.get_or_add(s, []).append(a)

func fechar_patio(n: Node3D) -> void:
	if n not in patios:
		return
	var a: Patio = patios[n]
	patios.erase(n)
	for s in setores_do_patio(a):
		patios_ali[s].erase(a)
		if patios_ali[s].is_empty():
			patios_ali.erase(s)

func setores_do_patio(a: Patio) -> Array:
	return setores_de(Rect2(a.centro, Vector2.ZERO).grow((a.meio + RAMPA) * sqrt(2.0)))

# Onde se pisa: o chão da ilha, o piso do pátio aberto e, no lote nivelado e em volta dele, a terra por cima. Para pés e caminho da porta;
# estrada, obra nova e física usam o chão da ilha (vila.solo_em).
func pisar_em(ponto: Vector3) -> Variant:
	var solo = vila.solo_em(ponto)
	if solo != null:
		solo.y = com_a_terra(Vector2(ponto.x, ponto.z), solo.y)
	return solo

# A altura do chão da ilha naquele ponto com o piso do pátio e a terra dos lotes por cima.
func com_a_terra(p: Vector2, altura: float) -> float:
	if aterros.is_empty() and patios.is_empty():
		return altura
	for a in patios_ali.get(Vector2i((p / SETOR_DO_ATERRO).floor()), []):
		altura = maxf(altura, a.altura(p, altura))
	for a in aterros.get(Vector2i((p / SETOR_DO_ATERRO).floor()), []):
		if a.caixa.has_point(p):
			altura = maxf(altura, a.altura(p, altura))
	return altura

# A pintura da ilha naquele ponto, entre os quatro vértices em volta.
func cor_em(p: Vector2) -> Color:
	var cores: PackedColorArray = dados[Mesh.ARRAY_COLOR]
	var f := (p - Vector2.ONE * inicio) / passo
	var c := clampi(floori(f.x), 0, lado - 2)
	var l := clampi(floori(f.y), 0, lado - 2)
	var x := clampf(f.x - c, 0, 1)
	var cima := cores[grade[l * lado + c]].lerp(cores[grade[l * lado + c + 1]], x)
	var baixo := cores[grade[(l + 1) * lado + c]].lerp(cores[grade[(l + 1) * lado + c + 1]], x)
	return cima.lerp(baixo, clampf(f.y - l, 0, 1))

# Visual e colisão. Só as normais em volta dos vértices mexidos são recalculadas.
func reconstruir(mexidos: Dictionary) -> void:
	var vizinhos := {}
	for i: int in mexidos:
		var coluna := roundi((vertices[i].x - inicio) / passo)
		var linha := roundi((vertices[i].z - inicio) / passo)
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var c := coluna + dx
				var l := linha + dz
				if c >= 0 and l >= 0 and c < lado and l < lado:
					vizinhos[l * lado + c] = true
	for celula: int in vizinhos:
		var c := celula % lado
		var l := celula / lado
		var esquerda := altura_da_celula(maxi(c - 1, 0), l)
		var direita := altura_da_celula(mini(c + 1, lado - 1), l)
		var atras := altura_da_celula(c, maxi(l - 1, 0))
		var frente := altura_da_celula(c, mini(l + 1, lado - 1))
		normais[grade[celula]] = Vector3(esquerda - direita, 2.0 * passo, atras - frente).normalized()
	dados[Mesh.ARRAY_VERTEX] = vertices
	dados[Mesh.ARRAY_NORMAL] = normais
	vila.paisagem.chao_mudou(mexidos)
	var area := Rect2()
	for i: int in mexidos:
		var p := Vector2(vertices[i].x, vertices[i].z)
		area = area.expand(p) if area.has_area() else Rect2(p, Vector2.ONE * 0.01)
	vila.rotinas.chao_mudou(area.grow(passo))
	mudou_em_volta(area.grow(passo))
	if blocos.is_empty():
		return
	var tocados := {}
	for i: int in mexidos:
		for k in range(faces_comeco[i], faces_comeco[i + 1]):
			var onde := faces_lista[k]
			faces[onde] = vertices[i]
			tocados[bloco_de_face(onde)] = true
	for b: int in tocados:
		blocos[b].set_faces(faces.slice(blocos_comeco[b], blocos_comeco[b + 1]))

func bloco_de_face(onde: int) -> int:
	return blocos_comeco.bsearch(onde, false) - 1

# Altura do chão pela grade, na mesma diagonal dos triângulos. Cinco vezes mais rápida que o raio de física;
# serve quando só interessa o chão da ilha. Fora dela, ou sem a grade, cai no raio.
func altura_em(x: float, z: float) -> float:
	var fx := (x - inicio) / passo
	var fz := (z - inicio) / passo
	var c := floori(fx)
	var l := floori(fz)
	if not pronto or c < 0 or l < 0 or c >= lado - 1 or l >= lado - 1:
		var solo = vila.solo_em(Vector3(x, 0, z))
		return solo.y if solo != null else -INF
	fx -= c
	fz -= l
	var direita := altura_da_celula(c + 1, l)
	var frente := altura_da_celula(c, l + 1)
	if fx + fz < 1.0:
		var a := altura_da_celula(c, l)
		return a + fx * (direita - a) + fz * (frente - a)
	var d := altura_da_celula(c + 1, l + 1)
	return d + (1.0 - fx) * (frente - d) + (1.0 - fz) * (direita - d)

# O quanto o chão sobe por metro naquele ponto (a tangente do ângulo): o do triângulo que passa ali. Fora da grade, zero.
func rampa_em(x: float, z: float) -> float:
	var fx := (x - inicio) / passo
	var fz := (z - inicio) / passo
	var c := floori(fx)
	var l := floori(fz)
	if not pronto or c < 0 or l < 0 or c >= lado - 1 or l >= lado - 1:
		return 0.0
	var direita := altura_da_celula(c + 1, l)
	var frente := altura_da_celula(c, l + 1)
	var canto := altura_da_celula(c, l) if fx - c + fz - l < 1.0 else altura_da_celula(c + 1, l + 1)
	return Vector2(direita - canto, frente - canto).length() / passo

# O chão da ilha como veio do modelo, sem nenhuma ilha montada: serve pra conferir um save antes de abrir (praca.cabe).
# Fora da grade, -INF.
static var de_fabrica := PackedFloat32Array()

static func altura_de_fabrica(x: float, z: float) -> float:
	var g: Dictionary = load("res://avora.gd").MALHA_DO_CHAO
	if de_fabrica.is_empty():
		var cena: Node = load("res://modelos/ilha.glb").instantiate()
		var pontos: PackedVector3Array = (cena.find_children("*", "MeshInstance3D")[0] as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		cena.free()
		de_fabrica.resize(g.lado * g.lado)
		de_fabrica.fill(-INF)
		for p in pontos:
			var i := roundi((p.x - g.inicio) / g.passo) + roundi((p.z - g.inicio) / g.passo) * int(g.lado)
			if i >= 0 and i < de_fabrica.size():
				de_fabrica[i] = p.y
	var fx: float = (x - g.inicio) / g.passo
	var fz: float = (z - g.inicio) / g.passo
	var c := floori(fx)
	var l := floori(fz)
	if c < 0 or l < 0 or c >= g.lado - 1 or l >= g.lado - 1:
		return -INF
	fx -= c
	fz -= l
	var i: int = l * g.lado + c
	return lerpf(lerpf(de_fabrica[i], de_fabrica[i + 1], fx), lerpf(de_fabrica[i + g.lado], de_fabrica[i + g.lado + 1], fx), fz)

func altura_da_celula(coluna: int, linha: int) -> float:
	return vertices[grade[linha * lado + coluna]].y

# Colisão do chão em blocos, no corpo da ilha. Cada triângulo vai para o bloco da sua primeira célula.
# Devolve false se o chão não está na grade (avora usa então o create_trimesh_shape de sempre).
func montar_colisao(corpo: StaticBody3D) -> bool:
	if not pronto:
		return false
	var por_lado := ceili(float(lado - 1) / BLOCO)
	var quantos := por_lado * por_lado
	var bloco_do_triangulo := PackedInt32Array()
	bloco_do_triangulo.resize(indices.size() / 3)
	blocos_comeco.resize(quantos + 1)
	blocos_comeco.fill(0)
	for t in bloco_do_triangulo.size():
		var c := lado
		var l := lado
		for j in 3:
			var v := vertices[indices[t * 3 + j]]
			c = mini(c, roundi((v.x - inicio) / passo))
			l = mini(l, roundi((v.z - inicio) / passo))
		var b := mini(l / BLOCO, por_lado - 1) * por_lado + mini(c / BLOCO, por_lado - 1)
		bloco_do_triangulo[t] = b
		blocos_comeco[b + 1] += 3
	for b in quantos:
		blocos_comeco[b + 1] += blocos_comeco[b]
	faces_comeco.resize(vertices.size() + 1)
	faces_comeco.fill(0)
	for k in indices.size():
		faces_comeco[indices[k] + 1] += 1
	for i in vertices.size():
		faces_comeco[i + 1] += faces_comeco[i]
	faces_lista.resize(indices.size())
	faces.resize(indices.size())
	var cheio := faces_comeco.duplicate()
	var posicao := blocos_comeco.duplicate()
	for k in indices.size():
		var b := bloco_do_triangulo[k / 3]
		var i := indices[k]
		faces[posicao[b]] = vertices[i]
		faces_lista[cheio[i]] = posicao[b]
		cheio[i] += 1
		posicao[b] += 1
	for b in quantos:
		if blocos_comeco[b + 1] == blocos_comeco[b]:
			blocos.append(null)
			continue
		var forma := ConcavePolygonShape3D.new()
		forma.set_faces(faces.slice(blocos_comeco[b], blocos_comeco[b + 1]))
		blocos.append(forma)
		var no := CollisionShape3D.new()
		no.shape = forma
		corpo.add_child(no)
	return true

# Árvores, pedras e pilhas paradas na borda acompanham o chão novo.
func alturas_dos_objetos(corte: Dictionary) -> Array:
	var lista := []
	var borda := faixas(corte).y
	# O Tutu também: agora dá pra construir em cima dele.
	for n: Node3D in vila.caixas.keys() + [vila.tutu.corpo]:
		if not is_instance_valid(n) or n in vila.voos or n == vila.tutu.carga:
			continue
		if ate_o_corte(corte, Vector2(n.position.x, n.position.z)) >= borda:
			continue
		var s = vila.solo_em(n.position)
		if s != null:
			lista.append([n, s.y])
	return lista

func acomodar_objetos(antes: Array) -> void:
	# Quem está caído segue a altura guardada na queda, não a posição.
	var caidos := {}
	for m in vila.rotinas.moradores:
		if m.estado == "caido":
			caidos[m.corpo] = m
	for item in antes:
		var n: Node3D = item[0]
		if not is_instance_valid(n):
			continue
		var s = vila.solo_em(n.position)
		if s != null:
			n.position.y += s.y - item[1]
			if caidos.has(n):
				caidos[n].chao_queda.y += s.y - item[1]

# --- Base de pedra do desnível médio ----------------------------------------------------------------

# Caixa do tamanho do lote, do chão do prédio até um pouco abaixo do chão mais baixo.
static func criar_base(centro: Vector2, giro: float, meio: float, altura: float, fundo: float, redondo := false) -> MeshInstance3D:
	if tinta_base == null:
		tinta_base = StandardMaterial3D.new()
		tinta_base.albedo_color = COR_DA_BASE
		tinta_base.roughness = 1.0
	var base := MeshInstance3D.new()
	base.name = "BaseDePedra"
	var alto := altura - 0.02
	if redondo:
		var disco := CylinderMesh.new()
		disco.top_radius = meio * 0.96
		disco.bottom_radius = disco.top_radius
		disco.height = maxf(alto - fundo, 0.1)
		base.mesh = disco
	else:
		var caixa := BoxMesh.new()
		caixa.size = Vector3(meio * 2.0 * 0.96, maxf(alto - fundo, 0.1), meio * 2.0 * 0.96)
		base.mesh = caixa
	base.material_override = tinta_base
	base.position = Vector3(centro.x, (alto + fundo) * 0.5, centro.y)
	base.rotation.y = giro
	return base
