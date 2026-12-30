extends RefCounted

# Calçamento da praça nova (ideia 25, rodada 2): pedras irregulares em rodas, com a beira torta, a terra em volta das
# raízes no meio e umas pedras soltas na grama. Tudo malha parada, feita uma vez e guardada: a cor é do vértice e o
# grão, o da pedra da árvore. O nó fica no centro da praça, na altura do chão. O mosaico e o surgir são do sombreador.
# Duas peças: Piso (a argamassa na superfície 0, que tira a grama, e as pedras na 1) e Soltas.
const TEXTURA := "res://modelos/arvore_desejos/tex_pedra.res"
# A folha de mosaico do GPTÉCO, uma só, desenrolada (ferramentas/construcoes/chao.py): repete oito vezes em volta.
const FOLHAS := "res://modelos/faixa_da_praca.res"
# O topo das pedras fica a 7 cm do chão, um pouco acima das estradas, que entram por baixo.
const ALTURA := 0.075
const ARGAMASSA := 0.032
# Onde as pedras começam: mais pra dentro é terra, debaixo das raízes.
const MIOLO := 2.5
const FIADA := 0.66
const PEDRA := 0.80
const VAO := 0.028
const CHANFRO := 0.045
# Quanto a beira passa do raio, pra cobrir a emenda das estradas: de um mínimo até tanto a mais.
const SOBRA := Vector2(0.12, 0.32)
# As cores vêm do praca.png do GPTÉCO, um pouco abaixo pro sol do jogo não estourar o creme.
const CORES := [["d6c5ad", 5.0], ["cdbda4", 4.0], ["d0bca7", 3.4], ["bfa895", 1.6], ["beb59d", 1.2], ["c2b29c", 2.4]]
const TERRA := Color("6a4f38")
const REJUNTE := Color("83705a")

static var prontas := {}
var sorte := RandomNumberGenerator.new()
var ondas := []

static func criar(raio: float) -> Node3D:
	if not prontas.has(raio):
		prontas[raio] = [new().piso(raio), new().soltas(raio)]
	var no := Node3D.new()
	no.name = "Praca"
	for k in 2:
		var parte := MeshInstance3D.new()
		parte.name = ["Piso", "Soltas"][k]
		parte.mesh = prontas[raio][k]
		parte.material_override = material(k == 1)
		parte.material_override.set_shader_parameter("raio", raio)
		parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(parte)
	return no

static func material(solta: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://praca.gdshader")
	m.set_shader_parameter("textura", load(TEXTURA))
	m.set_shader_parameter("solta", solta)
	m.set_shader_parameter("folhas", load(FOLHAS))
	return m

# --- Piso ------------------------------------------------------------------------------------------

func piso(raio: float) -> ArrayMesh:
	sorte.seed = 254
	var m := ArrayMesh.new()
	var st := comecar()
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
	chao(st, raio)
	st.commit(m)
	st = comecar()
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
	var fiadas := maxi(3, roundi((raio - MIOLO) / FIADA))
	# Cada divisa entre duas rodas ondula do seu jeito; as duas rodas usam a mesma, então nenhuma pedra invade outra.
	for i in fiadas + 1:
		ondas.append([sorte.randf() * TAU, sorte.randf() * TAU, sorte.randf_range(-0.06, 0.06)])
	for i in fiadas:
		roda(st, raio, i, fiadas)
	st.index()
	st.commit(m)
	return m

static func comecar() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

# Raio da divisa `i` nesse rumo.
func divisa(raio: float, i: int, fiadas: int, a: float) -> float:
	var r := lerpf(MIOLO, raio, float(i) / fiadas)
	if i == fiadas:
		return r
	var o: Array = ondas[i]
	return r + o[2] + 0.055 * sin(a * (5 + i) + o[0]) + 0.035 * sin(a * (11 + 2 * i) + o[1])

func roda(st: SurfaceTool, raio: float, i: int, fiadas: int) -> void:
	var meio := lerpf(MIOLO, raio, (i + 0.5) / fiadas)
	var n := maxi(6, roundi(TAU * meio / PEDRA))
	var passo := TAU / n
	var juntas := []
	var de := sorte.randf() * passo
	for k in n:
		juntas.append(de + passo * (k + sorte.randf_range(-0.22, 0.22)))
	juntas.append(juntas[0] + TAU)
	for k in n:
		var a: float = juntas[k]
		var b: float = juntas[k + 1]
		var fora := raio + sorte.randf_range(SOBRA.x, SOBRA.y) if i == fiadas - 1 else 0.0
		# De vez em quando, duas pedras miúdas no lugar de uma. Na beira não, pra ela continuar fechada.
		if fora == 0.0 and sorte.randf() < 0.10:
			var corte := sorte.randf_range(0.42, 0.58)
			pedra(st, func(x): return divisa(raio, i, fiadas, x), func(x): return lerpf(divisa(raio, i, fiadas, x), divisa(raio, i + 1, fiadas, x), corte), a, b)
			pedra(st, func(x): return lerpf(divisa(raio, i, fiadas, x), divisa(raio, i + 1, fiadas, x), corte), func(x): return divisa(raio, i + 1, fiadas, x), a, b)
		else:
			# A pedra da beira é redonda pra fora, cada uma com o seu tanto.
			pedra(st, func(x): return divisa(raio, i, fiadas, x), (func(x): return fora - 0.10 * pow(absf((x - a) / (b - a) * 2.0 - 1.0), 2.0)) if fora > 0.0 else (func(x): return divisa(raio, i + 1, fiadas, x)), a, b)

# Uma pedra entre dois raios (funções do rumo) e dois rumos: cantos cortados, chanfro em volta e o topo quase plano.
func pedra(st: SurfaceTool, dentro: Callable, fora: Callable, a: float, b: float) -> void:
	var contorno := PackedVector2Array()
	var ra: float = (dentro.call(a) + fora.call(a)) * 0.5
	var folga := VAO * 0.5 / ra
	a += folga
	b -= folga
	var canto := sorte.randf_range(0.10, 0.17)
	for p in [[a, canto, 0], [a, 1.0 - canto, 0], [lerpf(a, b, canto * 0.8), 1.0, 0], [(a + b) * 0.5, 1.0, 0], [lerpf(b, a, canto * 0.8), 1.0, 0],
			[b, 1.0 - canto, 0], [b, canto, 0], [lerpf(b, a, canto * 0.8), 0.0, 0], [lerpf(a, b, canto * 0.8), 0.0, 0]]:
		var r0: float = dentro.call(p[0]) + VAO * 0.5
		var r1: float = fora.call(p[0]) - VAO * 0.5
		contorno.append(Vector2.from_angle(p[0]) * lerpf(r0, r1, p[1]))
	var alto := ALTURA + sorte.randf_range(-0.008, 0.010)
	var tomba := Vector2(sorte.randf_range(-1, 1), sorte.randf_range(-1, 1)) * 0.012
	bloco(st, contorno, alto, tomba, CHANFRO, ARGAMASSA - 0.01, cor_da_pedra(), Vector3.ZERO, false)

func cor_da_pedra() -> Color:
	var soma := 0.0
	for c in CORES:
		soma += c[1]
	var x := sorte.randf() * soma
	for c in CORES:
		x -= c[1]
		if x <= 0.0:
			var cor := Color(c[0])
			return cor.lightened(sorte.randf() * 0.07) if sorte.randf() < 0.5 else cor.darkened(sorte.randf() * 0.09)
	return Color(CORES[0][0])

# Topo e chanfro de um contorno convexo. Cada pedra olha um pedaço e um giro da textura.
func bloco(st: SurfaceTool, contorno: PackedVector2Array, alto: float, tomba: Vector2, chanfro: float, pe: float, cor: Color, base: Vector3, abaulada: bool) -> void:
	var c := Vector2.ZERO
	for q in contorno:
		c += q / contorno.size()
	var giro := sorte.randf() * TAU
	var onde := Vector2(sorte.randf(), sorte.randf())
	if base == Vector3.ZERO:
		# Pedra do calçamento: o meio dela e o atraso com que surge (nascer.gd).
		base = Vector3(c.x, 0.1 + 0.9 * onde.x, c.y)
	var uv := func(q: Vector2) -> Vector2: return (q - c).rotated(giro) * 0.42 + onde
	var topo := []
	for q in contorno:
		var p := q.move_toward(c, chanfro)
		topo.append(Vector3(p.x, alto + tomba.dot(p - c), p.y))
	var cima := Vector3(-tomba.x, 1.0, -tomba.y).normalized()
	var ponta := Vector3(c.x, alto + (0.35 * alto if abaulada else 0.004), c.y)
	var borda := cor.darkened(0.22)
	var n := contorno.size()
	for k in n:
		var j := (k + 1) % n
		var fora_k := Vector3(contorno[k].x - c.x, 0, contorno[k].y - c.y).normalized()
		var fora_j := Vector3(contorno[j].x - c.x, 0, contorno[j].y - c.y).normalized()
		var nk := (cima + fora_k * (0.6 if abaulada else 0.16)).normalized()
		var nj := (cima + fora_j * (0.6 if abaulada else 0.16)).normalized()
		var ek := Vector3(contorno[k].x, pe, contorno[k].y)
		var ej := Vector3(contorno[j].x, pe, contorno[j].y)
		var lk := (cima * 0.75 + fora_k).normalized()
		var lj := (cima * 0.75 + fora_j).normalized()
		tri(st, [ponta, topo[k], topo[j]], [cima, nk, nj], [cor, cor, cor], uv, base)
		tri(st, [topo[k], ek, ej], [nk, lk, lj], [cor, borda, borda], uv, base)
		tri(st, [topo[k], ej, topo[j]], [nk, lj, nj], [cor, borda, cor], uv, base)

# O contorno anda no sentido dos ângulos (x pra z): visto de cima, o triângulo já sai virado pra cima.
static func tri(st: SurfaceTool, pontos: Array, normais: Array, cores: Array, uv: Callable, base: Vector3) -> void:
	for k in 3:
		st.set_normal(normais[k])
		st.set_color(cores[k])
		st.set_uv(uv.call(Vector2(pontos[k].x, pontos[k].z)))
		st.set_custom(0, Color(base.x, base.y, base.z, 0.0))
		st.add_vertex(pontos[k])

# Argamassa por baixo das pedras e terra no meio, num disco só, até a sombra das pedras da beira.
func chao(st: SurfaceTool, raio: float) -> void:
	var raios := [0.0, MIOLO - 0.35, MIOLO + 0.15, lerpf(MIOLO, raio, 0.5), raio + 0.03]
	var tons := [TERRA, TERRA, REJUNTE, REJUNTE, REJUNTE.darkened(0.12)]
	var n := 48
	for i in raios.size() - 1:
		for k in n:
			var a := TAU * k / n
			var b := TAU * (k + 1) / n
			var quina := [[a, i], [a, i + 1], [b, i + 1], [a, i], [b, i + 1], [b, i]]
			for t in 2:
				if i == 0 and t == 1:
					continue
				var pontos := []
				var cores := []
				for v in quina.slice(t * 3, t * 3 + 3):
					var q: Vector2 = Vector2.from_angle(v[0]) * raios[v[1]]
					pontos.append(Vector3(q.x, ARGAMASSA, q.y))
					cores.append(tons[v[1]])
				tri(st, pontos, [Vector3.UP, Vector3.UP, Vector3.UP], cores, func(q): return q * 0.3, Vector3.ZERO)

# --- Pedras soltas ---------------------------------------------------------------------------------

# Meio enterradas na grama, de tamanhos variados, umas em dupla. O pé vai em CUSTOM0 (some debaixo de estrada e prédio).
func soltas(raio: float) -> ArrayMesh:
	sorte.seed = 77
	var st := comecar()
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
	var n := roundi(TAU * raio / 1.75)
	for k in n:
		var a := TAU * (k + sorte.randf_range(-0.32, 0.32)) / n
		var tamanho := sorte.randf_range(0.17, 0.36)
		uma_solta(st, Vector2.from_angle(a) * (raio + SOBRA.y + 0.45 + sorte.randf() * 0.65), tamanho)
		if sorte.randf() < 0.35:
			uma_solta(st, Vector2.from_angle(a + sorte.randf_range(-0.09, 0.09)) * (raio + SOBRA.y + 1.35 + sorte.randf() * 0.4), tamanho * 0.55)
	st.index()
	return st.commit()

func uma_solta(st: SurfaceTool, onde: Vector2, tamanho: float) -> void:
	var contorno := PackedVector2Array()
	var giro := sorte.randf() * TAU
	var achata := sorte.randf_range(0.65, 0.95)
	for k in 8:
		var q := Vector2.from_angle(TAU * k / 8) * tamanho * sorte.randf_range(0.88, 1.10)
		contorno.append(onde + Vector2(q.x, q.y * achata).rotated(giro))
	bloco(st, contorno, tamanho * 0.42, Vector2(sorte.randf_range(-1, 1), sorte.randf_range(-1, 1)) * 0.12, tamanho * 0.34, -0.06, cor_da_pedra().lerp(Color("b9a791"), 0.4), Vector3(onde.x, 0, onde.y), true)
