extends RefCounted

# Recanto do Tutu (Jean e GPTÉCO, 25 dez): o canto do gato na vila. Um por cidade, construção básica. É um lote
# ABERTO: por dentro anda gente e o Tutu, e só bate o que é sólido (muro, postes, blocos da entrada e brinquedo com `raio`).
# Quem marca a grade pergunta `tampa(lote, folga, p)`; a física e a mão usam as caixas de `partes()`.
# De noite o Tutu dorme no feno; de dia, de vez em quando, cochila ou brinca. Sem o recanto, nada muda.
# Nasce só com a cama (Jean, 25 dez): os brinquedos (brinquedo.gd) são aprendidos no Livro da Criação e entram por
# `ganhar(id)`. Ele só brinca com o que tem. O que ele joga longe segue em tutu_brincadeira.gd.
# Qualquer outra coisa dele vem primeiro (chamado, carga, vítima, obra em cima): `cuidar` só roda quando ele
# está à toa, e `acordar(segundos)` larga o que ele faz aqui e segura a volta pro feno.
const Modelo = preload("res://recanto_modelo.gd")
const Brinquedo = preload("res://brinquedo.gd")
const TIPO := "Recanto do Tutu"
const RAIO := 4.15
const FOLGA_DO_TUTU := 0.9
const FOLGA_DE_GENTE := 0.5

const DORMIR := "dormir"
const COCHILAR := "cochilar"
static var fazeres: Array = [DORMIR, COCHILAR] + Brinquedo.TODOS.values().map(func(f): return f.faz)
# De dia, tempo sem usar o recanto entre uma vontade e outra, e quanto dura cada uma. A madeira vem primeiro: com
# uma árvore já escolhida, a vontade espera.
const ENTRE_VONTADES := Vector2(150, 260)
# O cochilo tem hora própria (tutu_soneca.gd). Uma em cada quatro vontades de brincar passa sem ele vir.
const CHANCE_DE_NADA := 0.25
# Depois de incomodado, quanto fica acordado antes de voltar pro feno.
const SUSTO := 45.0
const AFAGO := 8.0
const CHAMADO := 15.0
const SEM_CAMINHO := 60.0
# A rota termina na célula livre mais perto do lugar; mais longe que isso, não chegou.
const CHEGOU := 3.5
# Do fim da rota até o lugar certo, e da pose até ficar de pé.
const ENTRAR := 0.8
const LEVANTAR := 0.9
# Visitas: poucos por vez, só passeando.
const CHANCE_DE_VISITA := 0.3
const VISITAS := 3
const VISITA_ATE := 60.0
const LUGARES_DA_VISITA := [Vector2(-2.3, 2.1), Vector2(-0.6, 2.5), Vector2(0.9, 2.6), Vector2(0.55, -1.6), Vector2(2.9, 0.5), Vector2(-0.1, 1.7)]

var vila: Node3D
var predio: Node3D
var lote := Rect2()
var luz: MeshInstance3D
static var material_luz: ShaderMaterial

# O que o Tutu faz aqui ("" = nada), em que pé está ("indo", "entrando", "nele", "levantando") e quanto falta.
var fazendo := ""
var fase := ""
var resta := 0.0
var proxima := 90.0
var desperto := 0.0
var de := Transform3D.IDENTITY
# O que ele faz com o brinquedo desta vez (Brinquedo.JEITOS). "" no arranhador, na cama e no save antigo.
var jeito := ""
# Brinquedos que o Tutu tem, na ordem em que ganhou: são conhecimentos do deus (`SABER` + id), então valem em qualquer ilha.
# `postos` são os que estão aqui. Demolir não perde nenhum: voltam quando outro recanto fica pronto.
const SABER := "tutu_"
var tem: Array[String]:
	get:
		var lista: Array[String] = []
		for c in vila.deus.conhecimentos:
			if c.begins_with(SABER) and c.trim_prefix(SABER) in Brinquedo.TODOS:
				lista.append(c.trim_prefix(SABER))
		return lista
var postos: Array[Brinquedo] = []
var espera_lugar := 0.0

const SHADER_LUZ := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float noite = 0.0;
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float a = pow(clamp(1.0 - d, 0.0, 1.0), 1.8);
	float vela = 0.94 + 0.06 * sin(TIME * 6.3);
	ALBEDO = vec3(1.0, 0.66, 0.28) * a * COLOR.r * vela * noite;
}
"""

func _init(cena: Node3D) -> void:
	vila = cena
	if material_luz == null:
		material_luz = ShaderMaterial.new()
		material_luz.shader = Shader.new()
		material_luz.shader.code = SHADER_LUZ

# --- Construção ------------------------------------------------------------------------------------

func registrar(n: Node3D, area: Rect2) -> void:
	predio = n
	lote = area
	vila.relevo.abrir_patio(n, RAIO, RAIO, 0.0)
	# Pra pedra, árvore e pilha soltas em cima, vale o lote inteiro: na frente aberta o modelo acaba antes dele.
	n.set_meta("caixa_do_modelo", AABB(Vector3(-RAIO, 0, -RAIO), Vector3(RAIO * 2, Modelo.ALTO_DE_TRAS, RAIO * 2)))
	luz = MeshInstance3D.new()
	luz.name = "Luzes"
	luz.mesh = Modelo.prontas.luzes
	luz.material_override = material_luz
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	luz.visible = false
	n.add_child(luz)
	por_brinquedos()
	vila._solidos_chave = 0
	# Em obra o lote inteiro fechava a passagem; pronto, só o que é sólido.
	vila.rotinas.liberar_lote(lote)

func remover(n: Node3D) -> void:
	if n != predio or predio == null:
		return
	vila.relevo.fechar_patio(n)
	vila.tutu.brincadeira.largar()
	acordar(0.0)
	predio = null
	postos.clear()
	lote = Rect2()
	luz = null
	vila._solidos_chave = 0

# Já existe um, pronto ou em obra?
func existe() -> bool:
	return vila.construcao.ja_tem(TIPO)

# Brinquedo novo (o Livro chama daqui). Falso se ele já tem ou se não existe.
func ganhar(id: String) -> bool:
	if id in tem or id not in Brinquedo.TODOS:
		return false
	vila.deus.conhecimentos.append(SABER + id)
	por_brinquedos()
	return true

# Põe os que faltam. O sólido espera sair quem estiver no lugar dele (🟡 do GPTÉCO, 25 dez); `mexer_brinquedos` tenta de novo.
func por_brinquedos() -> void:
	if predio == null:
		return
	for id in tem:
		if postos.any(func(b): return b.id == id):
			continue
		var solido: bool = Brinquedo.TODOS[id].has("raio")
		if solido and tem_gente(id):
			continue
		postos.append(Brinquedo.new(id, predio))
		# Só o que é sólido mexe na grade e nas caixas.
		if solido:
			vila._solidos_chave = 0
			vila.rotinas.bloquear(lote)

func tem_gente(id: String) -> bool:
	var q := no_mundo(Brinquedo.TODOS[id].onde)
	var raio: float = Brinquedo.TODOS[id].raio
	if vila.rotinas.plano(vila.tutu.corpo.position).distance_to(q) < raio + FOLGA_DO_TUTU:
		return true
	return vila.rotinas.moradores.any(func(m): return m.corpo.visible and vila.rotinas.plano(m.corpo.position).distance_to(q) < raio + FOLGA_DE_GENTE)

func acender(noite: float) -> void:
	if predio == null:
		return
	luz.visible = noite > 0.001
	material_luz.set_shader_parameter("noite", noite)

# --- O que é sólido --------------------------------------------------------------------------------

func aberto(area: Rect2) -> bool:
	return predio != null and area.is_equal_approx(lote)

func local(p: Vector2) -> Vector2:
	return (p - Vector2(predio.position.x, predio.position.z)).rotated(predio.rotation.y)

func no_mundo(q: Vector2) -> Vector2:
	return Vector2(predio.position.x, predio.position.z) + q.rotated(-predio.rotation.y)

# Distância do ponto (no espaço do prédio) até a coisa sólida mais perto.
func ate_o_solido(q: Vector2) -> float:
	var r := q - Modelo.MEIO_DO_MURO
	var a := atan2(r.x, -r.y)
	var d := INF
	for b in postos:
		if b.ficha.has("raio"):
			d = minf(d, q.distance_to(b.ficha.onde) - b.ficha.raio)
	if absf(a) <= Modelo.FIM_DO_MURO:
		d = minf(d, absf(r.length() - Modelo.RAIOS_DO_MURO.x) - Modelo.MEIA_ESPESSURA)
	for s in [-1.0, 1.0]:
		d = minf(d, q.distance_to(Modelo.no_muro(s * Modelo.POSTES_DA_FRENTE)) - Modelo.RAIO_DO_POSTE)
		d = minf(d, q.distance_to(Modelo.degrau(s, 0.45)) - 0.45)
	return d

# O lote fecha esse ponto da grade, com a folga de quem anda?
func tampa(area: Rect2, folga: float, p: Vector2) -> bool:
	if not aberto(area):
		return vila.rotinas.cobre(area.grow(folga), p)
	return area.grow(folga).has_point(p) and ate_o_solido(local(p)) < folga

# Caixas pra física e pra mão: o muro em pedaços, a placa, a entrada e os brinquedos sólidos.
func partes() -> Array:
	var lista := []
	var n := 12
	for i in n:
		var a := lerpf(-Modelo.FIM_DO_MURO, Modelo.FIM_DO_MURO, (i + 0.5) / n)
		var largo: float = 2.0 * Modelo.FIM_DO_MURO / n * Modelo.RAIOS_DO_MURO.x
		lista.append(caixa(Modelo.no_muro(a), -a, Vector3(largo * 0.5 + 0.08, 0.62, Modelo.MEIA_ESPESSURA + 0.05)))
	var fundo := Modelo.no_muro(Modelo.POSTES_DE_TRAS)
	lista.append(caixa(Vector2(0, fundo.y), 0.0, Vector3(fundo.x + 0.2, 1.2, 0.2)))
	for b in postos:
		if b.ficha.has("meia"):
			lista.append(caixa(b.ficha.onde, 0.0, b.ficha.meia))
	for s in [-1.0, 1.0]:
		lista.append(caixa(Modelo.no_muro(s * Modelo.POSTES_DA_FRENTE), 0.0, Vector3(0.25, 1.0, 0.25)))
		lista.append(caixa(Modelo.degrau(s, 0.45), 0.0, Vector3(0.40, 0.35, 0.40)))
	return lista

func caixa(q: Vector2, giro: float, meia: Vector3) -> Dictionary:
	var b := Basis(Vector3.UP, predio.rotation.y + giro)
	var p := no_mundo(q)
	return {giro = b, inversa = b.transposed(), centro = Vector3(p.x, predio.position.y + meia.y, p.y), meia = meia}

# --- Visitas ---------------------------------------------------------------------------------------

func dentro_de(alcance: float, p: Vector2) -> bool:
	return predio != null and p.distance_to(lote.get_center()) < alcance

func dentro(p: Vector2) -> bool:
	if predio == null:
		return false
	var q := local(p)
	return absf(q.x) < RAIO and absf(q.y) < RAIO

# Um lugar livre aqui dentro pra quem saiu a passeio, ou null.
func visita(origem: Vector2) -> Variant:
	if predio == null or vila.rotinas.noite or origem.distance_to(lote.get_center()) > VISITA_ATE or randf() > CHANCE_DE_VISITA:
		return null
	var ocupados: Array[Vector2] = []
	for m in vila.rotinas.moradores:
		if vila.rotinas.em_passeio(m):
			for q in [vila.rotinas.plano(m.alvo)] + m.passeio.map(vila.rotinas.plano):
				if dentro(q):
					ocupados.append(q)
	if ocupados.size() >= VISITAS:
		return null
	var livres := LUGARES_DA_VISITA.map(no_mundo).filter(func(q): return not ocupados.any(func(o): return o.distance_to(q) < 1.2))
	return null if livres.is_empty() else livres.pick_random()

# Quem para aqui dentro olha pro Tutu, se ele está em casa, ou pra cama e pros brinquedos.
func olhar_da_visita(p: Vector2) -> Vector2:
	var gato: Vector2 = vila.rotinas.plano(vila.tutu.corpo.position)
	return p.direction_to(gato if dentro(gato) else no_mundo(Modelo.CAMA if postos.is_empty() else Vector2(0.6, -0.4)))

# --- O Tutu aqui -----------------------------------------------------------------------------------

# Lugar de cada coisa (no espaço do prédio) e pra onde ele olha.
static func lugar(o_que: String) -> Array:
	var id := Brinquedo.de(o_que)
	if id != "":
		var f: Dictionary = Brinquedo.TODOS[id]
		return [f.onde + f.fica, -f.fica.normalized()]
	return [Modelo.CAMA, Vector2(0.0, 1.0)]

func pose_no_mundo(o_que: String) -> Array:
	var l := lugar(o_que)
	var p := no_mundo(l[0])
	var rumo: Vector2 = l[1].rotated(-predio.rotation.y)
	return [p, atan2(rumo.x, rumo.y)]

# Um prédio colado na frente pode fechar a passagem dele (a folga do Tutu é larga; gente ainda passa): se ele
# ficou preso aqui dentro, sai em linha reta, como quando põem uma obra em cima dele.
func soltar_preso() -> void:
	var t = vila.tutu
	var p: Vector2 = vila.rotinas.plano(t.corpo.position)
	if not dentro(p):
		return
	var a: Vector2i = vila.rotinas.perto(p, 0, t.mapa)
	var praca: Vector2i = vila.rotinas.perto(vila.cidade.praca.centro, 0, t.mapa)
	if t.mapa.is_in_boundsv(a) and t.mapa.is_in_boundsv(praca) and t.mapa.get_id_path(a, praca).is_empty():
		t.desocupar(false)

# Galho ou árvore solta perto dele aqui dentro é comida, não entulho no lote.
func da_pro_tutu(p: Vector2) -> bool:
	var gato: Vector2 = vila.rotinas.plano(vila.tutu.corpo.position)
	return dentro(gato) and p.distance_to(gato) < 3.8

func dormindo() -> bool:
	return fazendo in [DORMIR, COCHILAR] and fase == "nele"

# Com um brinquedo solto na pata: é um ato, e o carinho e o tapa valem lição (tutu_habitos.gd). Jogado longe, o ato segue em
# tutu_brincadeira.gd.
func brincando() -> bool:
	return jeito != "" and fase == "nele"

# Os que ele ainda procura: se o tapa zerou os três jeitos, só o arranhador.
func quer() -> Array:
	var h = vila.deus.tutu
	return postos if Brinquedo.JEITOS.values().any(func(a): return h.vontade(a) > 0.0) else postos.filter(func(b): return not b.ficha.get("solto", false))

# O dono do turno do Tutu enquanto devolve true: quem chama não decide mais nada neste passo.
func cuidar(dt: float) -> bool:
	if predio == null:
		return false
	var t = vila.tutu
	desperto = maxf(0.0, desperto - dt)
	if fazendo == "":
		# Mandado só ajudar, de dia ele não vem aqui (tutu_humor.gd).
		if vila.deus.tutu.ajudando and not vila.rotinas.noite:
			return false
		if vila.rotinas.noite:
			if desperto > 0.0:
				return false
			return comecar(DORMIR)
		proxima -= dt
		if proxima > 0.0 or desperto > 0.0 or t.recente > 0.0 or is_instance_valid(t.arvore):
			return false
		var brinquedos := quer()
		if brinquedos.is_empty() or randf() < CHANCE_DE_NADA:
			proxima = sortear(ENTRE_VONTADES)
			return false
		return comecar(brinquedos.pick_random().ficha.faz)
	match fase:
		"indo":
			# Anoiteceu a caminho de um brinquedo: vai pra cama.
			if vila.rotinas.noite and fazendo != DORMIR:
				return comecar(DORMIR)
			if t.caminho.is_empty():
				var onde: Vector2 = pose_no_mundo(fazendo)[0]
				if vila.rotinas.plano(t.corpo.position).distance_to(onde) > CHEGOU:
					# Uma obra nova em qualquer canto zera a rota dele: refaz, e só desiste se não houver caminho.
					return comecar(fazendo)
				fase = "entrando"
				resta = ENTRAR
				de = t.corpo.transform
		"entrando":
			resta -= dt
			encostar(1.0 - clampf(resta / ENTRAR, 0.0, 1.0))
			if resta <= 0.0:
				fase = "nele"
				t.animacao.posar(pose())
				if jeito != "":
					vila.deus.tutu.mandado = false
					vila.deus.tutu.comecou(Brinquedo.JEITOS[jeito])
				if fazendo == COCHILAR:
					t.soneca.comecou()
				resta = INF if fazendo == DORMIR else t.soneca.dura() if fazendo == COCHILAR else sortear(Brinquedo.ANTES_DE_JOGAR if jeito == "jogar" else Brinquedo.TODOS[Brinquedo.de(fazendo)].dura)
		"nele":
			resta -= dt
			# Se recuperando (vida.gd), dorme até a vida encher, de dia também.
			var amanheceu: bool = fazendo == DORMIR and not vila.rotinas.noite and not vila.vida.recuperando
			if resta <= 0.0 and jeito == "jogar" and not vila.rotinas.noite:
				t.brincadeira.jogar(postos[postos.find_custom(func(b): return b.ficha.faz == fazendo)])
				return true
			if resta <= 0.0 or (vila.rotinas.noite and fazendo != DORMIR) or amanheceu:
				if amanheceu:
					vila.deus.tutu.alegrar(vila.deus.tutu.NOITE_NO_RECANTO)
				elif Brinquedo.de(fazendo) != "":
					vila.deus.tutu.alegrar(vila.deus.tutu.BRINQUEDO)
				if jeito != "":
					var ato: String = Brinquedo.JEITOS[jeito]
					largar()
					t.terminou(ato)
					return true
				levantar()
		"levantando":
			resta -= dt
			if resta <= 0.0:
				var cochilou := fazendo == COCHILAR
				largar()
				if cochilou:
					t.vida.comecar("espreguicar")
					return true
	return fazendo != ""

func levantar() -> void:
	vila.tutu.animacao.posar("")
	fase = "levantando"
	resta = LEVANTAR

func comecar(o_que: String) -> bool:
	var t = vila.tutu
	t.vida.largar()
	var onde: Vector2 = pose_no_mundo(o_que)[0]
	var ha_rota: bool = t.ir(onde)
	var chega: Vector2 = t.caminho[-1] if not t.caminho.is_empty() else vila.rotinas.plano(t.corpo.position)
	if not ha_rota or chega.distance_to(onde) > CHEGOU:
		# Entrada fechada (prédio na frente, por exemplo): vive como sem recanto e tenta de novo daqui a pouco.
		fazendo = ""
		desistir()
		return false
	t.arvore = null
	fazendo = o_que
	fase = "indo"
	var id := Brinquedo.de(o_que)
	jeito = sortear_jeito() if id != "" and Brinquedo.TODOS[id].get("solto", false) else ""
	return true

func sortear_jeito() -> String:
	var h = vila.deus.tutu
	var pesos := {}
	for j in Brinquedo.JEITOS:
		if h.vontade(Brinquedo.JEITOS[j]) > 0.0:
			pesos[j] = h.vontade(Brinquedo.JEITOS[j])
	return h.por_peso(pesos)

func pose() -> String:
	return "afagar" if jeito == "carinho" else fazendo

func desistir() -> void:
	fazendo = ""
	fase = ""
	jeito = ""
	vila.tutu.parar()
	desperto = SEM_CAMINHO
	proxima = SEM_CAMINHO

# Anda do fim da rota até o lugar exato, já virando. As coisas de dentro não entram na grade dele.
func encostar(k: float) -> void:
	var t = vila.tutu
	var fim := pose_no_mundo(fazendo)
	var p: Vector2 = vila.rotinas.plano(de.origin).lerp(fim[0], smoothstep(0.0, 1.0, k))
	t.por_em(p, lerp_angle(de.basis.get_euler().y, fim[1], smoothstep(0.0, 1.0, k)))

func largar() -> void:
	if fazendo == "":
		return
	# A soneca não atrasa a vontade de brincar.
	var dormia := fazendo == COCHILAR
	fazendo = ""
	fase = ""
	jeito = ""
	resta = 0.0
	if not dormia:
		proxima = sortear(ENTRE_VONTADES)
	vila.tutu.animacao.posar("")
	vila.tutu.parar()

# Carinho, tapa, fogo, chamado, obra em cima: para o que estiver fazendo e só volta depois.
func acordar(segundos: float) -> void:
	largar()
	desperto = maxf(desperto, segundos)

static func sortear(faixa: Vector2) -> float:
	return randf_range(faixa.x, faixa.y)

func mexer_brinquedos(dt: float) -> void:
	for b in postos:
		b.mexer(vila.tutu.animacao, dt)
	espera_lugar -= dt
	if espera_lugar <= 0.0:
		espera_lugar = 1.0
		if predio != null and postos.size() < tem.size():
			por_brinquedos()

# --- Save ------------------------------------------------------------------------------------------

func dados() -> Dictionary:
	if predio == null:
		return {}
	var d := {fazendo = fazendo, fase = fase, resta = minf(resta, 3600.0), proxima = proxima, desperto = desperto}
	if jeito != "":
		d.jeito = jeito
	return d

static func valido(d) -> bool:
	if not d is Dictionary or not d.get("fazendo") is String or not d.get("fase") is String:
		return false
	if d.fazendo != "" and (d.fazendo not in fazeres or d.fase not in ["indo", "entrando", "nele", "levantando"]):
		return false
	if d.has("jeito") and not (d.jeito is String and Brinquedo.JEITOS.has(d.jeito)):
		return false
	return ["resta", "proxima", "desperto"].all(func(c): return d.get(c) is float and is_finite(d[c]) and d[c] <= 3600.0)

# Depois do Tutu voltar pro lugar dele. No meio do sono ou da brincadeira, continua já na pose; a caminho, refaz a
# rota quando a grade existir (o primeiro passo).
func restaurar(d: Dictionary) -> void:
	por_brinquedos()
	if predio == null or d.is_empty():
		return
	proxima = d.proxima
	desperto = d.desperto
	# Save de quando os brinquedos vinham com o prédio: o Tutu abre de pé, sem emendar num cochilo.
	var id := Brinquedo.de(d.fazendo)
	if id != "" and id not in tem:
		proxima = sortear(ENTRE_VONTADES)
		return
	if d.fazendo == "" or d.fase != "nele":
		return
	fazendo = d.fazendo
	jeito = d.get("jeito", "")
	fase = "nele"
	resta = INF if fazendo == DORMIR else d.resta
	encostar_ja()
	vila.tutu.animacao.posar(pose(), true)

func encostar_ja() -> void:
	de = vila.tutu.corpo.transform
	encostar(1.0)
