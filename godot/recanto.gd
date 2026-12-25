extends RefCounted

# Recanto do Tutu (Jean e GPTÉCO, 25 dez): o canto do gato na vila. Um por cidade, construção básica. É um lote
# ABERTO: por dentro anda gente e o Tutu, e só bate o que é sólido (muro, postes, blocos da entrada e arranhador).
# Quem marca a grade pergunta `tampa(lote, folga, p)`; a física e a mão usam as caixas de `partes()`.
# De noite o Tutu dorme no feno; de dia, de vez em quando, cochila ou brinca. Sem o recanto, nada muda.
# Qualquer outra coisa dele vem primeiro (chamado, carga, vítima, obra em cima): `cuidar` só roda quando ele
# está à toa, e `acordar(segundos)` larga o que ele faz aqui e segura a volta pro feno.
const Modelo = preload("res://recanto_modelo.gd")
const TIPO := "Recanto do Tutu"
const RAIO := 4.15

const DORMIR := "dormir"
const COCHILAR := "cochilar"
const BRINCADEIRAS := ["arranhar", "novelo", "peixe"]
const FAZERES := [DORMIR, COCHILAR, "arranhar", "novelo", "peixe"]
# De dia, tempo sem usar o recanto entre uma vontade e outra, e quanto dura cada uma. A madeira vem primeiro: com
# uma árvore já escolhida, a vontade espera.
const ENTRE_VONTADES := Vector2(150, 260)
const DURACAO := {"arranhar": Vector2(9, 13), "novelo": Vector2(11, 16), "peixe": Vector2(11, 15), "cochilar": Vector2(35, 50)}
# Um cochilo a cada tantas vontades, em média.
const CHANCE_DE_COCHILO := 0.25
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
var embalo := 0.0
var rola := 0.0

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
	luz = MeshInstance3D.new()
	luz.name = "Luzes"
	luz.mesh = Modelo.prontas.luzes
	luz.material_override = material_luz
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	luz.visible = false
	n.add_child(luz)
	vila._solidos_chave = 0
	# Em obra o lote inteiro fechava a passagem; pronto, só o que é sólido.
	vila.rotinas.liberar_lote(lote)

func remover(n: Node3D) -> void:
	if n != predio or predio == null:
		return
	acordar(0.0)
	predio = null
	lote = Rect2()
	luz = null
	vila._solidos_chave = 0

# Já existe um, pronto ou em obra?
func existe() -> bool:
	return predio != null or vila.construcao.obras.any(func(o): return o.tipo == TIPO)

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
static func ate_o_solido(q: Vector2) -> float:
	var r := q - Modelo.MEIO_DO_MURO
	var a := atan2(r.x, -r.y)
	var d := q.distance_to(Modelo.ARRANHADOR) - Modelo.RAIO_DO_ARRANHADOR - 0.13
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

# Caixas pra física e pra mão: o muro em pedaços, a placa e o arranhador.
func partes() -> Array:
	var lista := []
	var n := 12
	for i in n:
		var a := lerpf(-Modelo.FIM_DO_MURO, Modelo.FIM_DO_MURO, (i + 0.5) / n)
		var largo: float = 2.0 * Modelo.FIM_DO_MURO / n * Modelo.RAIOS_DO_MURO.x
		lista.append(caixa(Modelo.no_muro(a), -a, Vector3(largo * 0.5 + 0.08, 0.62, Modelo.MEIA_ESPESSURA + 0.05)))
	var fundo := Modelo.no_muro(Modelo.POSTES_DE_TRAS)
	lista.append(caixa(Vector2(0, fundo.y), 0.0, Vector3(fundo.x + 0.2, 1.2, 0.2)))
	lista.append(caixa(Modelo.ARRANHADOR, 0.0, Vector3(0.42, 1.12, 0.42)))
	for s in [-1.0, 1.0]:
		lista.append(caixa(Modelo.no_muro(s * Modelo.POSTES_DA_FRENTE), 0.0, Vector3(0.25, 1.0, 0.25)))
		lista.append(caixa(Modelo.degrau(s, 0.45), 0.0, Vector3(0.40, 0.35, 0.40)))
	return lista

func caixa(q: Vector2, giro: float, meia: Vector3) -> Dictionary:
	var b := Basis(Vector3.UP, predio.rotation.y + giro)
	var p := no_mundo(q)
	return {giro = b, inversa = b.transposed(), centro = Vector3(p.x, predio.position.y + meia.y, p.y), meia = meia}

# --- Visitas ---------------------------------------------------------------------------------------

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

# Quem para aqui dentro olha pro Tutu, se ele está em casa, ou pros brinquedos.
func olhar_da_visita(p: Vector2) -> Vector2:
	var gato: Vector2 = vila.rotinas.plano(vila.tutu.corpo.position)
	return p.direction_to(gato if dentro(gato) else no_mundo(Vector2(0.6, -0.4)))

# --- O Tutu aqui -----------------------------------------------------------------------------------

# Lugar de cada coisa (no espaço do prédio) e pra onde ele olha.
static func lugar(o_que: String) -> Array:
	match o_que:
		"arranhar":
			var d := Vector2(-0.72, 0.69).normalized()
			return [Modelo.ARRANHADOR + d * 1.55, -d]
		"novelo":
			return [Modelo.NOVELO + Vector2(-1.15, -0.95), Vector2(1.15, 0.95).normalized()]
		"peixe":
			return [Modelo.PEIXE + Vector2(-1.62, 0.05), Vector2(1, 0)]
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
	var praca: Vector2i = vila.rotinas.perto(vila.construcao.CENTRO, 0, t.mapa)
	if t.mapa.is_in_boundsv(a) and t.mapa.is_in_boundsv(praca) and t.mapa.get_id_path(a, praca).is_empty():
		t.desocupar(false)

# Galho ou árvore solta perto dele aqui dentro é comida, não entulho no lote.
func da_pro_tutu(p: Vector2) -> bool:
	var gato: Vector2 = vila.rotinas.plano(vila.tutu.corpo.position)
	return dentro(gato) and p.distance_to(gato) < 3.8

func dormindo() -> bool:
	return fazendo in [DORMIR, COCHILAR] and fase == "nele"

# O dono do turno do Tutu enquanto devolve true: quem chama não decide mais nada neste passo.
func cuidar(dt: float) -> bool:
	if predio == null:
		return false
	var t = vila.tutu
	desperto = maxf(0.0, desperto - dt)
	if fazendo == "":
		if vila.rotinas.noite:
			if desperto > 0.0:
				return false
			return comecar(DORMIR)
		proxima -= dt
		if proxima > 0.0 or desperto > 0.0 or t.recente > 0.0 or is_instance_valid(t.arvore):
			return false
		var o_que: String = COCHILAR if randf() < CHANCE_DE_COCHILO else BRINCADEIRAS.pick_random()
		return comecar(o_que)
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
				t.animacao.posar(fazendo)
				resta = INF if fazendo == DORMIR else sortear(DURACAO[fazendo])
		"nele":
			resta -= dt
			if resta <= 0.0 or (vila.rotinas.noite and fazendo != DORMIR) or (fazendo == DORMIR and not vila.rotinas.noite):
				t.animacao.posar("")
				fase = "levantando"
				resta = LEVANTAR
		"levantando":
			resta -= dt
			if resta <= 0.0:
				largar()
	return fazendo != ""

func comecar(o_que: String) -> bool:
	var t = vila.tutu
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
	return true

func desistir() -> void:
	fazendo = ""
	fase = ""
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
	fazendo = ""
	fase = ""
	resta = 0.0
	proxima = sortear(ENTRE_VONTADES)
	vila.tutu.animacao.posar("")
	vila.tutu.parar()

# Carinho, tapa, fogo, chamado, obra em cima: para o que estiver fazendo e só volta depois.
func acordar(segundos: float) -> void:
	largar()
	desperto = maxf(desperto, segundos)

static func sortear(faixa: Vector2) -> float:
	return randf_range(faixa.x, faixa.y)

# --- Brinquedos ------------------------------------------------------------------------------------

# A bolinha balança com o arranhão e para sozinha; novelo e peixe andam só com ele brincando e voltam pro lugar.
func mexer_brinquedos(dt: float) -> void:
	if predio == null:
		return
	var a = vila.tutu.animacao
	var k: float = smoothstep(0.0, 1.0, a.peso)
	var arranhando: bool = a.mostrada == "arranhar" and a.peso > 0.0
	embalo = move_toward(embalo, 1.0 if arranhando and a.pose != "" else 0.0, dt * (1.2 if arranhando else 0.25))
	var brinca: bool = a.mostrada in ["novelo", "peixe"] and a.peso > 0.0
	if embalo <= 0.0 and not brinca and rola == 0.0:
		return
	rola = 1.0 if brinca else 0.0
	var bolinha: Node3D = predio.get_node("Bolinha")
	var tempo: float = a.tempo
	bolinha.rotation = Vector3(0.42 * sin(tempo * 4.1), 0, 0.30 * sin(tempo * 3.3 + 0.8)) * embalo * embalo
	var bate: float = a.batida() * k if a.mostrada == "novelo" else 0.0
	var novelo: Node3D = predio.get_node("Novelo")
	# Rola de lado na frente dele: o giro acompanha o caminho.
	var lado := Vector2(0.95, -1.15).normalized() * bate * 0.55
	novelo.position = Vector3(Modelo.NOVELO.x + lado.x, Modelo.RAIO_DO_NOVELO + 0.06, Modelo.NOVELO.y + lado.y)
	novelo.rotation = Vector3(lado.y, 0, -lado.x) / Modelo.RAIO_DO_NOVELO
	var peixe: Node3D = predio.get_node("Peixe")
	var pula := 0.0
	if a.mostrada == "peixe":
		var b: float = a.bote()
		pula = (sin(PI * clampf((b - 0.68) / 0.24, 0.0, 1.0)) + 0.12 * absf(sin(b * 40.0)) * (1.0 - smoothstep(0.3, 0.45, b))) * k
	peixe.position = Vector3(Modelo.PEIXE.x, 0.22 + 0.75 * pula, Modelo.PEIXE.y)
	peixe.rotation = Vector3(pula * 1.4, pula * 0.9, pula * 0.6)

# --- Save ------------------------------------------------------------------------------------------

func dados() -> Dictionary:
	if predio == null:
		return {}
	return {fazendo = fazendo, fase = fase, resta = minf(resta, 3600.0), proxima = proxima, desperto = desperto}

static func valido(d) -> bool:
	if not d is Dictionary or not d.get("fazendo") is String or not d.get("fase") is String:
		return false
	if d.fazendo != "" and (d.fazendo not in FAZERES or d.fase not in ["indo", "entrando", "nele", "levantando"]):
		return false
	return ["resta", "proxima", "desperto"].all(func(c): return d.get(c) is float and is_finite(d[c]) and d[c] <= 3600.0)

# Depois do Tutu voltar pro lugar dele. No meio do sono ou da brincadeira, continua já na pose; a caminho, refaz a
# rota quando a grade existir (o primeiro passo).
func restaurar(d: Dictionary) -> void:
	if predio == null or d.is_empty():
		return
	proxima = d.proxima
	desperto = d.desperto
	if d.fazendo == "" or d.fase != "nele":
		return
	fazendo = d.fazendo
	fase = "nele"
	resta = INF if fazendo == DORMIR else d.resta
	encostar_ja()
	vila.tutu.animacao.posar(fazendo, true)

func encostar_ja() -> void:
	de = vila.tutu.corpo.transform
	encostar(1.0)
