extends RefCounted

# A mão desvia do que é sólido sem sair de cima do mouse (Jean, 30 dez): em vez de subir reto, ela vem pela linha que vai do
# chão debaixo do mouse até a câmera. Na tela o ponto de contato não sai do lugar, em qualquer inclinação.
# Aqui mora a conta: o que é sólido no caminho dessa linha, onde ela encosta e o quanto a mão ainda precisa vir pra caber.
const Canteiro = preload("res://canteiro.gd")

# Entre a ponta da mão e o que ela toca, e entre o resto dela e as coisas (metros).
const FOLGA := 0.35
const FOLGA_DO_CORPO := 0.18
# Até onde uma coisa pode estar da linha e ainda encostar no punho.
const EM_VOLTA := 5.0

var v: Node3D
# Prédios prontos, armazéns e a Árvore dos Desejos: [centro no plano, raio, formas]. Refeito quando muda a lista deles.
var _parados := []
var _parados_de := 0

func _init(vila: Node3D) -> void:
	v = vila

# Uma forma é {inversa, caixa, folgada} no espaço dela, ou {inversa, bola, folgada}: uma bola de raio 1 achatada.
static func caixa(onde: Transform3D, cabe: AABB) -> Dictionary:
	return {inversa = onde.affine_inverse(), caixa = cabe, folgada = cabe.grow(FOLGA_DO_CORPO / maxf(0.01, onde.basis.get_scale().x))}

static func bola(onde: Transform3D, raios: Vector3) -> Dictionary:
	return {inversa = (onde * Transform3D(Basis.from_scale(raios), Vector3.ZERO)).affine_inverse(), caixa = null,
		folgada = (onde * Transform3D(Basis.from_scale(raios + Vector3.ONE * FOLGA_DO_CORPO), Vector3.ZERO)).affine_inverse()}

func parados() -> Array:
	var lotes: Dictionary = v.solidos_dos_lotes()
	var chave := hash([v._solidos_chave, v.armazens.locais.size(), v.construcao.historico.size(), v.desejos.colocada, v.armazens.locais.keys().filter(func(n): return is_instance_valid(n) and n.has_meta("nivel")).size()])
	if chave == _parados_de:
		return _parados
	_parados_de = chave
	_parados = []
	for lote: Rect2 in lotes:
		var formas := []
		for s: Dictionary in lotes[lote].get("partes", [lotes[lote]]):
			formas.append(caixa(Transform3D(s.inversa.transposed(), s.centro), AABB(-s.meia, s.meia * 2.0)))
		_parados.append([lote.get_center(), lote.size.length() * 0.5, formas])
	for n: Node3D in v.armazens.locais:
		if is_instance_valid(n):
			var onde := Transform3D(n.global_basis.orthonormalized(), n.global_position)
			_parados.append([v.rotinas.plano(n.global_position), 6.0, [caixa(onde, Canteiro.caixa_de(n))]])
	if v.desejos.colocada:
		var onde: Transform3D = v.desejos.no.global_transform
		_parados.append([v.rotinas.plano(onde.origin), v.desejos.COPA.x, [caixa(onde, v.desejos.TRONCO),
			bola(onde * Transform3D(Basis.IDENTITY, v.desejos.MEIO_DA_COPA), v.desejos.COPA)]])
	return _parados

# Tudo que é sólido perto da linha entre a câmera e o chão debaixo do mouse.
func formas(olho: Vector3, solo: Vector3) -> Array:
	var de := Vector2(olho.x, olho.z)
	var linha := Vector2(solo.x, solo.z) - de
	var longe := linha.length()
	var rumo := linha / maxf(longe, 0.001)
	var perto := func(p: Vector2, raio: float) -> bool:
		var d := p - de
		var frente := d.dot(rumo)
		return absf(d.cross(rumo)) < raio + EM_VOLTA and frente > -raio and frente < longe + raio + EM_VOLTA
	var lista := []
	for par in parados():
		if perto.call(par[0], par[1]):
			lista.append_array(par[2])
	# A conta de `perto` aberta aqui: são centenas de árvores e pedras por quadro.
	for grupo: Dictionary in [v.rotinas.reservas, v.lenha.pilhas]:
		for n: Node3D in grupo:
			var p := n.position
			var x := p.x - de.x
			var z := p.z - de.y
			if absf(x * rumo.y - z * rumo.x) > 11.0:
				continue
			var frente := x * rumo.x + z * rumo.y
			if frente < -6.0 or frente > longe + 11.0 or not n.visible or n == v.segurado or n in v.voos or not v.caixas.has(n):
				continue
			lista.append(caixa(n.global_transform, v.caixas[n]))
	for o in v.construcao.obras:
		if o.tipo == "Estrada" or v.construcao.prontos.has(o.modelo) or not perto.call(v.rotinas.plano(o.modelo.global_position), 5.0):
			continue
		if not o.modelo.has_meta("caixa_da_obra"):
			o.modelo.set_meta("caixa_da_obra", Canteiro.caixa_de(o.modelo))
		var cabe: AABB = o.modelo.get_meta("caixa_da_obra")
		# O que passa do corte ainda não aparece.
		var corte: float = o.canteiro.corte if o.get("canteiro") != null else INF
		if is_finite(corte):
			cabe.size.y = clampf(corte - o.modelo.global_position.y - cabe.position.y, 0.05, cabe.size.y)
		lista.append(caixa(Transform3D(o.modelo.global_basis.orthonormalized(), o.modelo.global_position), cabe))
	if v.tutu != null and v.tutu.corpo.visible and perto.call(v.rotinas.plano(v.tutu.corpo.global_position), 4.0):
		lista.append(caixa(v.tutu.corpo.global_transform, v.tutu.limites()))
	# Gente só conta acesa debaixo do dedo: é nela que a mão encosta pra pegar.
	if is_instance_valid(v.iluminado) and not v.pegada.fora_do_dedo and v.iluminado not in v.rotinas.reservas and v.iluminado not in v.lenha.pilhas and v.caixas.has(v.iluminado):
		lista.append(caixa(v.iluminado.global_transform, v.caixas[v.iluminado]))
	# A prévia da melhoria pode ser mais alta que o prédio recolhido.
	var previa = v.construcao.cinzel.previa
	if previa.predio != null:
		lista.append(caixa(previa.modelos[previa.nivel].global_transform, previa.caixas[previa.nivel]))
	return lista

# Vindo da câmera, a que distância de `ate` a linha encosta na forma, ou -1. Com a câmera dentro dela, não conta.
static func encosta(f: Dictionary, olho: Vector3, ate: Vector3, folgada: bool) -> float:
	if f.caixa == null:
		var inversa: Transform3D = f.folgada if folgada else f.inversa
		var a := inversa * olho
		var b := inversa * ate
		if a.length_squared() <= 1.0:
			return -1.0
		var bate := Geometry3D.segment_intersects_sphere(a, b, Vector3.ZERO, 1.0)
		return -1.0 if bate.is_empty() else olho.distance_to(ate) * bate[0].distance_to(b) / maxf(a.distance_to(b), 0.0001)
	var cabe: AABB = f.folgada if folgada else f.caixa
	var de: Vector3 = f.inversa * olho
	if cabe.has_point(de):
		return -1.0
	var fim: Vector3 = f.inversa * ate
	var ponto = cabe.intersects_segment(de, fim)
	return -1.0 if ponto == null else olho.distance_to(ate) * ponto.distance_to(fim) / maxf(de.distance_to(fim), 0.0001)

static func dentro(f: Dictionary, p: Vector3) -> bool:
	return (f.folgada * p).length_squared() < 1.0 if f.caixa == null else f.folgada.has_point(f.inversa * p)

# O quanto a ponta da mão vem de `solo` até a primeira coisa debaixo do mouse, ou 0.
static func primeira(lista: Array, olho: Vector3, solo: Vector3) -> float:
	var vem := 0.0
	for f in lista:
		vem = maxf(vem, encosta(f, olho, solo, false))
	return vem

# O cinzel e o martelo pegam o prédio também pelo ar em cima do telhado, dentro do lote dele: ali a ponta fica por cima do
# prédio aceso, e não no chão lá atrás.
func no_alvo(olho: Vector3, solo: Vector3, bate: float) -> float:
	var c = v.construcao
	var alvo = c.cinzel.alvo if c.tipo == c.CINZEL else c.demolicao.alvo.get("predio") if c.tipo == c.MARTELO else null
	if not is_instance_valid(alvo) or not c.prontos.has(alvo) or c.ficha_de(alvo).mira_no_chao:
		return 0.0
	var lote: AABB = c.caixa_da_mira(c.ficha_de(alvo).raio)
	var sai = lote.intersects_segment(alvo.to_local(solo), alvo.to_local(olho))
	var entra = lote.intersects_segment(alvo.to_local(olho), alvo.to_local(solo))
	if sai == null or entra == null or bate > solo.distance_to(alvo.to_global(sai)):
		return 0.0
	return solo.distance_to(alvo.to_global((sai + entra) * 0.5))

# Vindo mais um pouco, o resto da mão (`corpo`: pontos dela em volta do contato, vezes o tamanho que ela tem ali) sai de
# dentro do que estiver em volta.
static func livrar(lista: Array, olho: Vector3, solo: Vector3, vem: float, limite: float, corpo: Array[Vector3], tamanho_em: Callable) -> float:
	var rumo := solo.direction_to(olho)
	var ate := vem + limite
	for volta in 3:
		var antes := vem
		for f in lista:
			var cabe: float = tamanho_em.call(vem)
			for ponto in corpo:
				var d := ponto * cabe
				if dentro(f, solo + rumo * vem + d):
					vem = maxf(vem, encosta(f, olho + d, solo + d, true) + 0.01)
					if vem >= ate:
						return ate
		if vem == antes:
			break
	return vem
