extends RefCounted

# Milagre da Gravidade (Jean, 2 jan 2027). Segurando o botão, uma esfera fica na mão e o que está em volta do chão apontado sobe e
# gira em volta dela. Recurso e gente nunca se misturam: com a esfera vazia, o mais perto do centro decide.
#
# O que está na esfera, e o que está descendo dela, fica em `v.voos`, como tudo que voa: ninguém busca, reserva nem conta. Só que
# quem anda com ele é daqui (`tem`), e não `avora.atualizar_voos`. Solto com a mão rápida, vira voo comum e sai daqui.
const ALCANCE := 9.0
const CABEM := 20
const PESSOA := 5
# Em segundos de verdade: o gesto é da mão, e a 3x ela não fica três vezes mais depressa. Em pausa, para.
const DURA := 8.0
const SOME := 2.0
# Entre um puxão e o outro, e quanto cada um leva pra subir.
const ENTRE := 0.12
const SOBE := 0.7
const GIRO := 1.5
# A velocidade da descida, e o menor e o maior tempo dela.
const DESCE := 2.6
const DESCE_EM := Vector2(0.9, 3.0)
# Arrancar: o tronco até esta distância do centro, por este tempo.
const TRONCO := 1.2
const ARRANCA := 3.0
# A mão rápida do arremesso comum vai até 75; com esta, caem a uns 28 m.
const ARREMESSO := 24.0
# Quanto a mão sobe com a esfera aberta (mao.gd).
const ERGUE := 1.6
const RODA := Color("9b8cff")

var v: Node3D
var aberta := false
var pagou := false
var resta := DURA
# O chão apontado, já preso na área da cidade.
var chao := Vector3.ZERO
# O que gira: {no, m (a pessoa, ou nulo), de, sobe, fase, raio, volta (a pose no chão, pro save e pro que não achar lugar)}.
var itens: Array[Dictionary] = []
# O que desce: {no, m, de, para, t, dura, volta}.
var descendo: Array[Dictionary] = []
var tronco: Node3D
var puxando_tronco := 0.0
var espera := 0.0
var giro := 0.0
var centro := Vector3.ZERO
# Visual provisório, até a arte do GPTÉCO.
var esfera := Node3D.new()
var miolo := ShaderMaterial.new()
var anel := ShaderMaterial.new()

func _init(vila: Node3D) -> void:
	v = vila
	esfera.name = "Gravidade"
	var bola := SphereMesh.new()
	bola.radius = 0.62
	bola.height = 1.24
	var aro := TorusMesh.new()
	aro.inner_radius = 0.92
	aro.outer_radius = 1.06
	aro.ring_segments = 8
	for caso in [[bola, miolo, false], [aro, anel, true]]:
		var parte := MeshInstance3D.new()
		parte.mesh = caso[0]
		caso[1].shader = preload("res://gravidade.gdshader")
		caso[1].set_shader_parameter("anel", caso[2])
		parte.material_override = caso[1]
		parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		esfera.add_child(parte)
	esfera.hide()
	v.add_child(esfera)

# --- Perguntas ---------------------------------------------------------------------------------------

func tem(n: Node3D) -> bool:
	return itens.any(func(i): return i.no == n) or descendo.any(func(i): return i.no == n)

func com_gente() -> bool:
	return not itens.is_empty() and itens[0].m != null

func quanto(n: Node3D) -> int:
	return v.lenha.pilhas[n].quantidade if n in v.lenha.pilhas else v.lenha.rendimento(n)

func carga() -> int:
	var soma := 0
	for i in itens:
		soma += PESSOA if i.m != null else quanto(i.no)
	return soma

# --- O gesto (milagres.mouse) ------------------------------------------------------------------------

func abrir(p: Vector3) -> void:
	aberta = true
	pagou = false
	resta = DURA
	espera = 0.0
	chao = v.alcance.prender(p)
	v.historico.clear()
	v.amostrar(p)
	v.chacoalho.zerar()

# Soltou o botão: mão rápida arremessa, mão parada deposita.
func soltar(p: Variant) -> void:
	if p != null:
		v.amostrar(p)
	var impulso: Vector3 = v.impulso_do_arrasto(ARREMESSO) if not v.historico.is_empty() else Vector3.ZERO
	if impulso.is_zero_approx():
		# Solta de propósito, com a mão parada, a pessoa ganha o ofício do lugar, como na mão. Em cima de outra pessoa não: viraria
		# um bando de reprodutores.
		for i in itens:
			if i.m != null and valido(i) and not v.oficios.lugar_de(chao, i.m).has("pessoa"):
				v.oficios.soltar(i.no, chao)
		fechar()
		return
	for i in itens:
		if valido(i):
			v.voos[i.no] = impulso
			i.no.set_meta("da_mao", true)
	itens.clear()
	fechar()

# Acabou o tempo, Esc, chacoalhão ou foco perdido: tudo desce devagar.
func fechar() -> void:
	aberta = false
	largar_tronco()
	var livres := itens.filter(valido)
	itens.clear()
	var onde := lugares(livres)
	for k in livres.size():
		var i: Dictionary = livres[k]
		descendo.append({no = i.no, m = i.m, de = i.no.position, para = onde[k], t = 0.0, volta = i.volta,
			dura = clampf(i.no.position.distance_to(onde[k]) / DESCE, DESCE_EM.x, DESCE_EM.y) + 0.08 * k})
	# Sem ter puxado nada ela não custou: o milagre continua escolhido.
	if pagou and v.milagres.escolha == "Gravidade":
		v.milagres.escolha = ""
		v.construcao.aviso.text = ""

# A vila pode ter comido o trigo, ou a mão ter pegado o que descia.
func valido(i: Dictionary) -> bool:
	return is_instance_valid(i.no) and i.no in v.voos

# --- O passo -----------------------------------------------------------------------------------------

func atualizar(dt: float) -> void:
	if dt <= 0.0:
		return
	var real := dt / Engine.time_scale
	descer(real)
	if not aberta:
		return
	itens.assign(itens.filter(valido))
	if v.chao_do_quadro != null:
		chao = v.alcance.prender(v.chao_do_quadro)
	if pagou:
		resta -= real
		if resta <= 0.0:
			fechar()
			return
	giro += GIRO * real
	for i in itens:
		i.sobe = minf(1.0, i.sobe + real / SOBE)
	espera -= real
	while espera <= 0.0:
		espera += ENTRE
		if not puxar():
			espera = maxf(espera, 0.0)
			break
	mirar_tronco(real)

func livre(n: Node3D) -> bool:
	return n.visible and n not in v.voos and n != v.segurado and n != v.tutu.carga and n not in v.milagres.incendios and v.alcance.tem_o(n)

# Adulto e idoso. Nunca criança nem grávida.
func serve(m) -> bool:
	return not m.crianca and m.gravida_ate < 0.0 and not m.vital.morto and livre(m.corpo)

func longe(n: Node3D) -> float:
	return Vector2(n.position.x - chao.x, n.position.z - chao.z).length()

# Puxa o mais perto do centro. Falso: nada a puxar agora.
func puxar() -> bool:
	var cabe := CABEM - carga()
	var melhor: Node3D
	var pessoa = null
	var perto := ALCANCE
	if not com_gente():
		for n: Node3D in v.lenha.pilhas:
			if cabe > 0 and longe(n) < perto and livre(n):
				perto = longe(n)
				melhor = n
		for n: Node3D in v.rotinas.reservas:
			if n.scene_file_path.ends_with("/pedra.glb") and longe(n) < perto and quanto(n) in range(1, cabe + 1) and livre(n):
				perto = longe(n)
				melhor = n
	if itens.is_empty() or com_gente() and cabe >= PESSOA:
		for m in v.rotinas.moradores:
			if longe(m.corpo) < perto and serve(m):
				perto = longe(m.corpo)
				melhor = m.corpo
				pessoa = m
	# Um tronco debaixo do centro conta como recurso. Sendo o mais perto, ela espera por ele em vez de encher com o que está em volta.
	var alvo := tronco_no_centro()
	if melhor == null or (alvo != null and longe(alvo) <= perto):
		return false
	if pessoa != null:
		v.creches.retirar(pessoa)
		entrar(melhor, pessoa, Transform3D(Basis(Vector3.UP, melhor.rotation.y).scaled(melhor.scale), melhor.position))
	else:
		var volta := melhor.transform
		var parte: Node3D = pegar_da_pilha(melhor, cabe) if melhor in v.lenha.pilhas else melhor
		if parte != melhor:
			# O pedaço de uma pilha volta pro lado dela.
			var lado: Vector3 = v.lenha.lugar_no_patio(melhor.position, 2)
			if lado.is_finite():
				volta.origin = lado
		entrar(parte, null, volta)
	v.som.tocar("pegar")
	return true

# A pilha inteira, ou só o que cabe: o resto fica no chão. Quem tinha reservado mais do que sobrou escolhe outra coisa.
func pegar_da_pilha(n: MeshInstance3D, cabe: int) -> MeshInstance3D:
	var s = v.lenha.pilhas[n]
	if s.quantidade <= cabe:
		v.lenha.cancelar(n)
		return n
	s.quantidade -= cabe
	if s.reservado > s.quantidade:
		v.lenha.cancelar(n)
	v.lenha.atualizar(n)
	var parte: MeshInstance3D = v.lenha.criar(n.position, cabe, false, s.tipo, n.get_meta("kit", false), n.get_meta("fruta", false))
	if n.has_meta("levada"):
		parte.set_meta("levada", n.get_meta("levada"))
	return parte

# `volta`: a pose no chão, onde fica se o jogo for salvo agora.
func entrar(n: Node3D, m, volta: Transform3D) -> void:
	if not pagou:
		pagou = true
		v.milagres.gastar("Gravidade")
	v.voos[n] = Vector3.ZERO
	n.remove_meta("do_tutu")
	n.remove_meta("da_mao")
	var k := itens.size()
	itens.append({no = n, m = m, de = n.position, sobe = 0.0, fase = k * 2.4, raio = 1.9 + 0.45 * (k % 3), volta = volta})

# --- Arrancar árvore ----------------------------------------------------------------------------------

func tronco_no_centro() -> Node3D:
	if com_gente():
		return null
	var cabe := CABEM - carga()
	var melhor: Node3D
	var perto := TRONCO
	for n: Node3D in v.rotinas.reservas:
		# Árvore não divide: se a madeira toda não cabe, ela fica.
		if longe(n) < perto and v.mata.e_arvore(n) and not v.arvore_deitada(n) and quanto(n) in range(1, cabe + 1) and livre(n):
			perto = longe(n)
			melhor = n
	return melhor

func mirar_tronco(real: float) -> void:
	var n := tronco_no_centro()
	if n != tronco:
		largar_tronco()
		tronco = n
	if tronco == null:
		return
	var antes := puxando_tronco
	puxando_tronco += real
	if floori(antes / 0.5) != floori(puxando_tronco / 0.5):
		v.construcao.demolicao.poeira(tronco.position, 0.5)
	if puxando_tronco >= ARRANCA:
		arrancar(tronco)

func largar_tronco() -> void:
	tronco = null
	puxando_tronco = 0.0

func arrancar(n: Node3D) -> void:
	largar_tronco()
	var p := n.position
	var madeira := quanto(n)
	v.mata.vedar(Vector2(p.x, p.z))
	v.remover_arvore(n)
	v.construcao.demolicao.poeira(p, 1.4)
	v.som.tocar("baque_madeira")
	while madeira > 0:
		var parte := mini(madeira, v.lenha.MAX_PILHA)
		entrar(v.lenha.criar(p, parte), null, Transform3D(Basis.IDENTITY, p))
		madeira -= parte
	v.deus.agir("arrancar")

# --- Descer ------------------------------------------------------------------------------------------

# Onde cada um pousa. O que o lugar recebe (armazém, celeiro, obra, prédio) cai todo no mesmo ponto; o resto se espalha em volta.
func lugares(lista: Array) -> Array:
	var ja: Array[Vector3] = []
	var onde := []
	for i in lista:
		if i.m == null and recebe(i.no):
			onde.append(chao)
			continue
		var p := vago(i.m != null, ja)
		if p.is_finite():
			ja.append(p)
		onde.append(p if p.is_finite() else i.volta.origin)
	return onde

func recebe(n: Node3D) -> bool:
	var p := Vector2(chao.x, chao.z)
	var trigo: bool = n in v.lenha.pilhas and v.lenha.pilhas[n].tipo == "trigo"
	return (v.celeiros if trigo else v.armazens).proximo(p) != null or obra_em(p) or v.predio_embaixo(p, 0.7) != null

func obra_em(p: Vector2) -> bool:
	return v.construcao.obras.any(func(o): return o.tipo != "Estrada" and v.construcao.no_lote(o.lote, p))

# De preferência fora da rua e da praça, mas perto: se não der a até 5 m, ali mesmo.
func vago(gente: bool, ja: Array[Vector3]) -> Vector3:
	var passo := 1.3 if gente else 1.7
	for exigente in ([false] if gente else [true, false]):
		for volta in range(0, 4 if exigente else 9):
			var n := maxi(1, volta * 6)
			for k in n:
				var q: Vector3 = chao + Vector3.RIGHT.rotated(Vector3.UP, TAU * k / n) * volta * passo
				if ja.any(func(o): return Vector2(o.x - q.x, o.z - q.z).length() < passo * 0.9):
					continue
				var solo = v.relevo.pisar_em(q) if gente else v.solo_em(q)
				if solo == null or solo.y < 0.8 or v.predio_embaixo(Vector2(q.x, q.z), 0.3) != null:
					continue
				if not gente and v.ocupado_lenha(solo) or exigente and not v.construcao.lugar_de_arvore(Vector2(q.x, q.z), false):
					continue
				return solo
	return Vector3.INF

func descer(real: float) -> void:
	for k in range(descendo.size() - 1, -1, -1):
		var i := descendo[k]
		if not valido(i):
			descendo.remove_at(k)
			continue
		i.t += real
		i.no.position = i.de.lerp(i.para, smoothstep(0.0, 1.0, i.t / i.dura))
		if i.t >= i.dura:
			descendo.remove_at(k)
			pousar(i)

# As regras de sempre de quem solta: obra, armazém, celeiro, prédio embaixo. Sem a marca da mão, que puxaria a barra pro bem.
func pousar(i: Dictionary) -> void:
	var n: Node3D = i.no
	v.voos.erase(n)
	n.transform.basis = i.volta.basis
	var p := Vector2(i.para.x, i.para.z)
	if i.m == null and obra_em(p) and entregar_na_obra(n, i.para):
		return
	var solo = v.relevo.pisar_em(i.para) if i.m != null else v.solo_em(i.para)
	v.pousar(n, solo if solo != null else i.volta.origin, Vector3.ZERO)
	# A sobra do que não coube no armazém não fica uma em cima da outra.
	if i.m == null and is_instance_valid(n) and n in v.lenha.pilhas and v.lenha.pilhas.keys().any(func(o): return o != n and o not in v.voos and o.position.distance_to(n.position) < 1.0):
		var lado: Vector3 = v.lenha.lugar_no_patio(n.position, 2)
		if lado.is_finite():
			n.position = lado

# A entrega é a da mão, que trabalha com o que está nela: o que o jogador estiver segurando agora espera um instante.
func entregar_na_obra(n: Node3D, onde: Vector3) -> bool:
	var antes := [v.segurado, v.na_mao, v.apertou_em, v.mao.anterior]
	v.segurado = n
	var foi: bool = v.suprimentos.entregar_da_mao(onde)
	var ficou: bool = v.segurado != null
	v.segurado = antes[0]
	v.na_mao = antes[1]
	v.apertou_em = antes[2]
	v.mao.anterior = antes[3]
	return foi and not ficou

# --- Save --------------------------------------------------------------------------------------------

# Aberto o jogo, não há botão apertado: o que estava na esfera volta pro chão de onde saiu, como o que está na mão, e o que já descia
# vai pro lugar onde ia pousar. Nulo: não está aqui.
func no_chao(n: Node3D) -> Variant:
	for i in itens:
		if i.no == n:
			return i.volta
	for i in descendo:
		if i.no == n:
			return Transform3D(i.volta.basis, i.para)
	return null

# --- O desenho ---------------------------------------------------------------------------------------

# Depois da mão se mover no quadro (milagres.seguir_mao). Ela segura a esfera como segura a bola de fogo.
func seguir_mao(mostrar: bool) -> void:
	var ponta: Vector3 = v.mao.ponto
	esfera.visible = mostrar and v.mao.mao.visible and ponta.is_finite()
	if ponta.is_finite():
		centro = ponta
	if esfera.visible:
		esfera.position = centro
		esfera.scale = Vector3.ONE * (1.0 + 0.03 * sin(v.tempo * 5.0) if aberta else 0.6)
		esfera.get_child(1).rotation = Vector3(0.35 * sin(v.tempo * 0.9), v.tempo * 0.8, 0.35)
		var firme := clampf(resta / SOME, 0.0, 1.0) if aberta else 1.0
		for tinta in [miolo, anel]:
			tinta.set_shader_parameter("firme", firme)
		anel.set_shader_parameter("cheio", float(carga()) / CABEM if aberta else 0.0)
	for i in itens:
		if not valido(i):
			continue
		var a: float = i.fase + giro
		var em := centro + Vector3(cos(a) * i.raio, 0.45 * sin(a * 1.3 + i.fase) - 0.5, sin(a) * i.raio)
		i.no.position = i.de.lerp(em, smoothstep(0.0, 1.0, i.sobe))
		i.no.rotation.y = i.volta.basis.get_euler().y + giro * i.sobe
