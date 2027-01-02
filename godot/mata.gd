extends RefCounted

# A mata da ilha (Jean e GPTÉCO, 27 dez): árvore nasce muda, cresce, solta semente e, se for frutífera, dá fruta.
# A madeira de cada árvore continua em `rotinas.reservas`; aqui fica só a idade das mudas (`mudas`; adulta sai de lá) e o
# tempo das frutas (`frutas`, uma entrada por frutífera adulta). Muda nasce valendo 1, então nada em `reservas` fica em 0.

const Escala = preload("res://escala.gd")
const Campos = preload("res://campos.gd")
const Copas = preload("res://copas.gd")
# Madeira da árvore adulta, por modelo: 36 pinheiros, 12 comuns, 5 grandes e 7 frutíferas somam 716.
const MADEIRA := {"pinheiro": 10, "arvore": 16, "arvore_b": 16, "frutifera": 12}
const FRUTIFERA := "frutifera"
# O quanto cada tipo vale na ilha do começo. A mata rebrota puxando de volta pra essa mistura: sem isso, como o lenhador
# deixa as frutíferas por último, com o tempo só sobrariam elas.
const MISTURA := {"pinheiro": 36.0, "arvore": 12.0, "arvore_b": 5.0, "frutifera": 7.0}
const CRESCER := 600.0
# Tamanho da muda recém-nascida, em relação à adulta, e quanto ela leva pra sair do chão.
const TAMANHO_DA_MUDA := 0.22
const BROTAR := 1.2
# Crescendo, o desenho só muda a cada tanto: cada mudança refaz o lote dela (cenario_lotes.gd).
const DEGRAU := 6.0
# Com isto de árvores na ilha ninguém solta semente e a chuva não cria muda. É por ilha: a próxima leva o mesmo tanto por
# área de terra (planejamento, "Mata que rebrota").
const TETO := 80
# Cada árvore adulta solta uma semente a cada 4 dias e meio, longe da vila; perto dela, a semente se perde. Medido até os 40
# moradores: nesse ritmo a mata de quem corta o que gasta fica em umas 58 árvores, e a de quem leva tudo na mão acaba.
const ENTRE_SEMENTES := 5400.0
const LONGE_DO_LOTE := 8.0
const LONGE_DA_RUA := 5.0
const ALCANCE_DA_SEMENTE := Vector2(3.5, 10.0)
const ENTRE_TRONCOS := 3.5
# A chuva inteira adianta isto em toda muda debaixo dela, aos poucos, enquanto pinga.
const CHUVA_ADIANTA := 180.0
const CHUVA_DURA := 7.7
const ALCANCE_DA_CHUVA := 10.0
const MUDAS_POR_CHUVA := 2
# A chave das frutas, desligada (Jean, 29 dez: mais atrapalhavam do que ajudavam). Com `false` ninguém entra em `frutas`, e a
# frutífera é árvore comum pra mão, lenhador e Tutu; a comida já colhida segue valendo. Pra religar basta `true`.
# `static var` e não `const` só porque os testes da fruta ligam.
static var da_fruta := false
# Comida por frutífera e o tempo até a próxima.
const FRUTAS := 2
const FRUTIFICAR := 600.0
# Colhendo a pé, a pessoa emenda na próxima frutífera até esta distância.
const EMENDA := 25.0
const CONFERIR := 1.0
# Onde a Gravidade arrancou uma árvore, nenhuma nasce por um dia, até esta distância.
const VEDA := 3.0
const VEDA_DURA := preload("res://ciclo.gd").DURACAO

var v: Node3D
var mudas: Dictionary[Node3D, float] = {}
var frutas: Dictionary[Node3D, float] = {}
var semente := 0.0
# {p (Vector2), falta}
var vedados: Array[Dictionary] = []
var espera := 0.0
var espera_da_dica := preload("res://espera_de_dica.gd").new()

func _init(vila: Node3D) -> void:
	v = vila

static func tipo(n: Node3D) -> String:
	return n.scene_file_path.get_file().get_basename()

func e_arvore(n: Node3D) -> bool:
	return MADEIRA.has(tipo(n))

# A árvore que já vem na ilha: adulta, com as frutas no ponto. Devolve a madeira dela.
func adulta(n: Node3D) -> int:
	if da_fruta and tipo(n) == FRUTIFERA:
		frutas[n] = FRUTIFICAR
		mostrar_frutas(n)
	return MADEIRA[tipo(n)]

func madeira(n: Node3D, idade: float) -> int:
	return maxi(1, floori(MADEIRA[tipo(n)] * minf(1.0, idade / CRESCER)))

# Cada uma cresce até um tamanho um pouco diferente (`porte`), como as da ilha.
static func tamanho(idade: float) -> float:
	return lerpf(TAMANHO_DA_MUDA, 1.0, minf(1.0, idade / CRESCER)) * maxf(0.02, 1.0 - pow(1.0 - minf(1.0, idade / BROTAR), 3))

# De pé, no chão e fora do fogo: só assim ela cresce, dá fruta e solta semente.
func plantada(n: Node3D) -> bool:
	return n != v.segurado and n != v.tutu.carga and n not in v.voos and n not in v.milagres.incendios and not v.arvore_deitada(n)

func esquecer(n: Node3D) -> void:
	mudas.erase(n)
	frutas.erase(n)

# --- Crescer ----------------------------------------------------------------------------------------

func atualizar(dt: float) -> void:
	if dt <= 0.0:
		return
	for n in mudas.keys():
		if plantada(n):
			crescer(n, dt)
	for n in frutas:
		if frutas[n] < FRUTIFICAR and plantada(n):
			var antes := frutas[n]
			frutas[n] = minf(FRUTIFICAR, antes + dt)
			if estagio(antes) != estagio(frutas[n]):
				mostrar_frutas(n)
	for i in range(vedados.size() - 1, -1, -1):
		vedados[i].falta -= dt
		if vedados[i].falta <= 0.0:
			vedados.remove_at(i)
	espera -= dt
	if espera <= 0.0:
		espera += CONFERIR
		semear(CONFERIR)

func crescer(n: Node3D, dt: float) -> void:
	var antes := mudas[n]
	var idade := minf(CRESCER, antes + dt)
	mudas[n] = idade
	# Só o que cresceu agora: o que já tiraram dela não volta.
	v.rotinas.reservas[n] += madeira(n, idade) - madeira(n, antes)
	if antes < BROTAR or idade >= CRESCER or floori(antes / DEGRAU) != floori(idade / DEGRAU):
		dimensionar(n)
	if idade >= CRESCER:
		mudas.erase(n)
		if da_fruta and tipo(n) == FRUTIFERA:
			frutas[n] = 0.0

func dimensionar(n: Node3D) -> void:
	n.scale = Vector3.ONE * tamanho(mudas[n]) * n.get_meta("porte", 1.0) * Escala.ARVORE

# Cada passo de chuva, em toda muda debaixo dela. Duas chuvas juntas no mesmo lugar molham como uma: nem gastando toda a
# fé de uma vez a árvore amadurece na hora.
func regar(centros: Array, dt: float) -> void:
	if centros.is_empty():
		return
	for n in mudas.keys():
		var p: Vector2 = v.rotinas.plano(n.position)
		if plantada(n) and centros.any(func(c): return p.distance_to(v.rotinas.plano(c)) < ALCANCE_DA_CHUVA):
			crescer(n, dt * CHUVA_ADIANTA / CHUVA_DURA)

# --- Nascer -----------------------------------------------------------------------------------------

func arvores() -> Array:
	return v.rotinas.reservas.keys().filter(func(n): return is_instance_valid(n) and e_arvore(n))

func cheia() -> bool:
	return arvores().size() >= TETO

func criar(modelo: String, p: Vector3, idade := 0.0) -> Node3D:
	var n := load("res://modelos/%s.glb" % modelo).instantiate() as Node3D
	v.add_child(n)
	n.position = p
	n.rotation.y = randf() * TAU
	v.registrar(n)
	mudas[n] = idade
	v.rotinas.reservas[n] = madeira(n, idade)
	n.set_meta("porte", randf_range(0.95, 1.15))
	dimensionar(n)
	return n

func vedar(q: Vector2) -> void:
	vedados.append({p = q, falta = VEDA_DURA})

func vedado(q: Vector2) -> bool:
	return vedados.any(func(x): return x.p.distance_to(q) < VEDA)

# Um lugar em volta do ponto pra uma muda, ou nulo. `longe`: também fora do alcance da vila.
func lugar(centro: Vector3, alcance: Vector2, longe := false) -> Variant:
	for tentativa in 8:
		var p := centro + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(alcance.x, alcance.y)
		var q := Vector2(p.x, p.z)
		if vedado(q) or not v.chao_de_arvore(p) or (longe and not longe_da_vila(q)):
			continue
		# A caixa da muda é pequena, mas ela vai crescer.
		if v.rotinas.reservas.keys().any(func(n): return is_instance_valid(n) and q.distance_to(v.rotinas.plano(n.position)) < ENTRE_TRONCOS):
			continue
		if [v.desejos.no, v.templo].any(func(n): return n != null and n.visible and q.distance_to(v.rotinas.plano(n.position)) < 9):
			continue
		return v.solo_em(p)
	return null

func longe_da_vila(q: Vector2) -> bool:
	if v.construcao.na_praca(q, -LONGE_DO_LOTE) or v.campos.ocupa(q, LONGE_DO_LOTE):
		return false
	for i in v.fixos.size():
		if i != v.indice_tutu and v.fixos[i].grow(LONGE_DO_LOTE).has_point(q):
			return false
	for r in v.construcao.vias:
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q, r.a, r.b)) < r.raio + LONGE_DA_RUA:
			return false
	return true

# A mata rebrota sozinha: quanto mais adultas, mais depressa. A mãe é do tipo que mais falta entre os que ainda há; se em
# volta dela não couber, tenta uma do tipo seguinte. Senão uma árvore cercada, a única do tipo, parava a mata toda.
func semear(dt: float) -> void:
	var todas := arvores()
	if todas.size() >= TETO:
		return
	var maes := todas.filter(func(n): return n not in mudas and plantada(n))
	semente += dt * maes.size() / ENTRE_SEMENTES
	if semente < 1.0:
		return
	semente -= 1.0
	var tem := {}
	for n in todas:
		tem[tipo(n)] = tem.get(tipo(n), 0) + 1
	var tipos: Array = tem.keys().filter(func(t): return maes.any(func(n): return tipo(n) == t))
	tipos.sort_custom(func(a, b): return tem[a] / MISTURA[a] < tem[b] / MISTURA[b])
	for t in tipos:
		var mae: Node3D = maes.filter(func(n): return tipo(n) == t).pick_random()
		var onde = lugar(mae.position, ALCANCE_DA_SEMENTE, true)
		if onde != null:
			criar(t, onde)
			return

# A muda da chuva é do tipo da árvore adulta mais perto. Sem nenhuma por perto, a comum.
func brotar_na_chuva(centro: Vector3) -> bool:
	if cheia():
		return false
	var onde = lugar(centro, Vector2(1, 9))
	if onde == null:
		return false
	var modelo := "arvore"
	var perto := 25.0
	for n in arvores():
		var d: float = n.position.distance_to(onde)
		if n not in mudas and d < perto and plantada(n):
			perto = d
			modelo = tipo(n)
	criar(modelo, onde)
	return true

# Onde o lenhador derrubou uma adulta nasce outra igual, do zero; ocupado o lugar, ali perto. Mão, Tutu e livres não plantam.
func replantar(modelo: String, onde: Vector3) -> bool:
	if cheia():
		return false
	var p: Variant = onde
	if vedado(v.rotinas.plano(onde)) or not v.chao_de_arvore(onde, null, true) or v.rotinas.reservas.keys().any(func(n): return is_instance_valid(n) and v.rotinas.plano(onde).distance_to(v.rotinas.plano(n.position)) < 2.0):
		p = lugar(onde, Vector2(2, 10))
	if p == null:
		return false
	criar(modelo, p)
	return true

# --- Cortar -----------------------------------------------------------------------------------------

# Dando fruta, o lenhador deixa as frutíferas por último, enquanto há outra adulta livre. Muda ninguém corta.
func pra_cortar(fontes: Array[Node3D]) -> Array[Node3D]:
	var comuns := fontes.filter(func(n): return n not in mudas and (not da_fruta or tipo(n) != FRUTIFERA))
	if comuns.is_empty():
		comuns = fontes.filter(func(n): return n not in mudas)
	return comuns

# --- Frutas -----------------------------------------------------------------------------------------

func madura(n: Node3D) -> bool:
	return frutas.get(n, 0.0) >= FRUTIFICAR and plantada(n)

# Tira as frutas da árvore e devolve a comida.
func colher(n: Node3D) -> int:
	if not madura(n):
		return 0
	frutas[n] = 0.0
	mostrar_frutas(n)
	return FRUTAS

# O chão ao lado do tronco, do lado da câmera.
func ao_pe(n: Node3D) -> Vector3:
	var rumo: Vector3 = v.camera.global_position - n.position
	var p = v.solo_em(n.position + Vector3(rumo.x, 0, rumo.z).normalized() * 2.0)
	return p if p != null else n.position

func maduras() -> Array[Node3D]:
	var lista: Array[Node3D] = []
	for n in frutas:
		if madura(n) and not v.rotinas.fonte_ocupada(n):
			lista.append(n)
	return lista

# Quem acabou de colher uma emenda na mais perto que ninguém pegou.
func proxima(m) -> Node3D:
	var melhor: Node3D = null
	var menor := EMENDA
	for n in maduras():
		var d: float = n.position.distance_to(m.corpo.position)
		if d < menor and not v.rotinas.moradores.any(func(k): return k.fonte == n):
			menor = d
			melhor = n
	return melhor

# A frutífera madura debaixo do cursor (a copa conta), a mais perto da câmera.
func madura_sob_o_cursor(chao: Vector3) -> Node3D:
	var olho: Vector3 = v.camera.global_position
	var melhor: Node3D = null
	var menor := INF
	for n in frutas:
		if not madura(n):
			continue
		var local := n.global_transform.affine_inverse()
		var ponto = v.caixas[n].intersects_segment(local * olho, local * chao)
		if ponto != null and olho.distance_to(n.to_global(ponto)) < menor:
			menor = olho.distance_to(n.to_global(ponto))
			melhor = n
	return melhor

# 0 sem nada, 1 verdes, 2 no ponto.
static func estagio(tempo: float) -> int:
	return 2 if tempo >= FRUTIFICAR else 1 if tempo >= FRUTIFICAR * 0.5 else 0

# As frutas são filhas da árvore: vão junto na mão, no tombo e no fogo.
func mostrar_frutas(n: Node3D) -> void:
	var e := estagio(frutas[n])
	var no := n.get_node_or_null("Frutas") as MeshInstance3D
	if e == 0:
		if no:
			no.hide()
		return
	if no == null:
		no = MeshInstance3D.new()
		no.name = "Frutas"
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.visibility_range_end = 130.0
		n.add_child(no)
	no.mesh = malha_das_frutas(e == 2)
	no.show()

static var malhas := {}

# Uma fruta: bolinha achatada com o cabo. Cor por vértice, mais clara em cima.
static func fruta(st: SurfaceTool, centro: Vector3, raio: float, cor: Color) -> void:
	const LADOS := 7
	var aneis := [[-0.9, 0.35], [-0.35, 0.95], [0.4, 0.92], [0.85, 0.45]]
	for i in aneis.size() - 1:
		for k in LADOS:
			for c in [[i, k], [i, k + 1], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i + 1, k]]:
				var a: Array = aneis[c[0]]
				var g: float = TAU * c[1] / LADOS
				var d := Vector3(cos(g) * a[1], a[0], sin(g) * a[1])
				st.set_color(cor.darkened(0.3).lerp(cor.lightened(0.08), (a[0] + 0.9) / 1.75))
				st.set_normal(d.normalized())
				st.add_vertex(centro + d * raio)
	for k in LADOS:
		for topo in [true, false]:
			var a: Array = aneis[-1 if topo else 0]
			var ponta := Vector3(0, a[0] * 1.02, 0)
			for g in ([k, k + 1, -1] if topo else [k, -1, k + 1]):
				var d := ponta if g < 0 else Vector3(cos(TAU * g / LADOS) * a[1], a[0], sin(TAU * g / LADOS) * a[1])
				st.set_color(cor.lightened(0.08) if topo else cor.darkened(0.3))
				st.set_normal(d.normalized())
				st.add_vertex(centro + d * raio)

static func material_das_frutas() -> StandardMaterial3D:
	if not malhas.has("material"):
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.8
		mat.metallic_specular = 0.2
		malhas.material = mat
	return malhas.material

# Penduradas na casca de cada tufo da copa (copas.gd), viradas pra fora.
static func malha_das_frutas(maduras_: bool) -> ArrayMesh:
	var chave := "maduras" if maduras_ else "verdes"
	if malhas.has(chave):
		return malhas[chave]
	Copas.refazer_todas()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 5
	var meio: Vector3 = Copas.tufos[FRUTIFERA][0][0]
	for t in Copas.tufos[FRUTIFERA]:
		for i in 4:
			var g := TAU * i / 4 + sorte.randf() * 1.2
			var y := sorte.randf_range(-0.5, 0.45)
			var d := Vector3(cos(g) * sqrt(1 - y * y), y, sin(g) * sqrt(1 - y * y))
			var p: Vector3 = t[0] + d * (t[1] as Vector3) * 1.02
			# Nada de fruta virada pro miolo da copa.
			if t[0] != meio and Vector2(d.x, d.z).dot(Vector2(t[0].x - meio.x, t[0].z - meio.z)) < 0:
				continue
			fruta(st, p, 0.17 if maduras_ else 0.09, Color("a5160c") if maduras_ else Color("7f9f2c"))
	st.set_material(material_das_frutas())
	malhas[chave] = st.commit()
	return malhas[chave]

# Cesto de vime com as frutas à mostra: nas costas de quem colhe, na mão e no chão.
static func cesto(st: SurfaceTool, onde: Vector3, giro := 0.0) -> void:
	const LADOS := 9
	var aneis := [[0.0, 0.2], [0.13, 0.25], [0.26, 0.28], [0.3, 0.31], [0.33, 0.31], [0.33, 0.26], [0.24, 0.24]]
	var cores := [Color("6e4a26"), Color("8c6233"), Color("a87a42"), Color("c39355"), Color("c39355"), Color("8c6233"), Color("5b3c1f")]
	for i in aneis.size() - 1:
		for k in LADOS:
			for c in [[i, k], [i, k + 1], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i + 1, k]]:
				var a: Array = aneis[c[0]]
				var g: float = giro + TAU * c[1] / LADOS
				# Trama: um gomo claro, outro escuro.
				st.set_color(cores[c[0]].darkened(0.14 * ((k + i) % 2)))
				st.set_normal(Vector3(cos(g), 0.3, sin(g)).normalized())
				st.add_vertex(onde + Vector3(cos(g) * a[1], a[0], sin(g) * a[1]))
	for i in 7:
		var g := giro + TAU * i / 6
		var p := Vector3(0, 0.38, 0) if i == 6 else Vector3(cos(g) * 0.15, 0.3, sin(g) * 0.15)
		fruta(st, onde + p, 0.1, Color("a5160c").lerp(Color("c4541a"), 0.35 * (i % 3)))

static func malha_do_cesto() -> ArrayMesh:
	return cestos(1)

# Um cesto a cada 8 de comida, até cinco.
static func cestos(qtd: int) -> ArrayMesh:
	var n := clampi(ceili(qtd / 8.0), 1, 5)
	if not malhas.has(n):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in n:
			var g := TAU * i / maxi(n, 1)
			cesto(st, Vector3.ZERO if n == 1 else Vector3(cos(g), 0, sin(g)) * (0.33 if n == 2 else 0.4 + 0.06 * n), 0.7 * i)
		st.set_material(material_das_frutas())
		malhas[n] = st.commit()
	return malhas[n]

# --- Tela -------------------------------------------------------------------------------------------

func dica(n: Node3D, cursor: Vector2, real: float) -> String:
	if not espera_da_dica.pronta(n if n in mudas or n in frutas else null, cursor, real):
		return ""
	if n in mudas:
		return v.tr("DICA_MUDA") % ceili((CRESCER - mudas[n]) / 60.0)
	if madura(n):
		return v.tr("DICA_FRUTAS")
	return v.tr("DICA_SEM_FRUTAS") % ceili((FRUTIFICAR - frutas[n]) / 60.0)

# --- Save -------------------------------------------------------------------------------------------

static func vedados_validos(lista: Variant) -> bool:
	return lista is Array and lista.all(func(x): return x is Dictionary and x.get("p") is Vector2 and x.p.is_finite() \
		and x.get("falta") is float and x.falta > 0.0 and x.falta <= VEDA_DURA)

static func valida(f: Dictionary) -> bool:
	if f.has("muda") and not (f.muda is float and f.muda >= 0.0 and f.muda <= CRESCER and MADEIRA.has(f.modelo)):
		return false
	if f.has("porte") and not (f.porte is float and f.porte > 0.5 and f.porte < 2.0):
		return false
	return not f.has("fruta") or (f.fruta is float and f.fruta >= 0.0 and f.fruta <= FRUTIFICAR and f.modelo == FRUTIFERA)

func dados(n: Node3D) -> Dictionary:
	if n in mudas:
		return {muda = mudas[n], porte = n.get_meta("porte", 1.0)}
	return {fruta = frutas[n]} if n in frutas else {}

func restaurar(n: Node3D, f: Dictionary) -> void:
	if f.has("muda"):
		mudas[n] = f.muda
		n.set_meta("porte", f.get("porte", 1.0))
	# Save feito com as frutas desligadas não traz o tempo: ao religar, ela começa do zero.
	elif da_fruta and f.modelo == FRUTIFERA:
		frutas[n] = f.get("fruta", 0.0)
		mostrar_frutas(n)
