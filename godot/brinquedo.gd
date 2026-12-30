extends RefCounted

# Um brinquedo do Tutu posto no recanto (recanto.gd). Cada um é um item inteiro: modelo, lugar, colisão, brincadeira e
# o jeito que ele mexe. O Livro da Criação ensina cada um (essencia.gd) e chama `recanto.ganhar(id)`.
# `onde`: lugar no recanto (x, z). `fica`: de onde o Tutu brinca, a partir do brinquedo, sempre de frente pra ele.
# `faz`: nome da brincadeira, que é também a pose em animacao_tutu.gd e o que vai no save. `dura`: em segundos.
# `raio` e `meia`: só em quem é sólido; quanto fecha na grade e a meia caixa da física e da mão.
# `solto`: com este ele faz o que der vontade (JEITOS): um carinho, uns tapas ou jogar longe (Jean, 29 dez). Brinquedo solto novo
# entra também em tutu_habitos.SOLTOS.
const Modelo = preload("res://brinquedos_modelo.gd")
const TODOS := {
	"arranhador": {onde = Vector2(2.15, -1.05), fica = Vector2(-1.119, 1.072), faz = "arranhar", dura = Vector2(9, 13), raio = 0.49, meia = Vector3(0.42, 1.12, 0.42)},
	"novelo": {onde = Vector2(1.35, 0.75), fica = Vector2(-1.15, -0.95), faz = "novelo", dura = Vector2(11, 16), solto = true},
	"peixe": {onde = Vector2(2.2, 1.95), fica = Vector2(-1.62, 0.0), faz = "peixe", dura = Vector2(11, 15), solto = true},
}

# Jeito -> o hábito dele (tutu_habitos.gd), que o carinho e o tapa ensinam. Vale pra todos os soltos.
const JEITOS := {"carinho": "brinquedo_carinho", "bater": "brinquedo_bater", "jogar": "brinquedo_jogar"}
# Antes de jogar ele dá uns tapas, este tanto de segundos.
const ANTES_DE_JOGAR := Vector2(2.0, 3.5)

var id := ""
var ficha := {}
var no: Node3D
# Quanto ele ainda mexe: 0 parado no lugar. A bolinha para aos poucos; novelo e peixe, junto com o Tutu.
var embalo := 0.0

func _init(qual: String, predio: Node3D) -> void:
	id = qual
	ficha = TODOS[id]
	no = Modelo.criar_brinquedo(id)
	predio.add_child(no)
	voltar(predio)

# No lugar dele no recanto, parado.
func voltar(predio: Node3D) -> void:
	if no.get_parent() != predio:
		no.reparent(predio)
	no.transform = Transform3D(Basis.IDENTITY, Vector3(ficha.onde.x, 0, ficha.onde.y))

# O brinquedo dessa brincadeira ("" = nenhum: dormir e cochilar são na cama).
static func de(faz: String) -> String:
	for qual in TODOS:
		if TODOS[qual].faz == faz:
			return qual
	return ""

# `a`: animacao_tutu.gd. O brinquedo segue o relógio da pose dele e volta pro lugar quando ela acaba.
func mexer(a, dt: float) -> void:
	var usando: bool = a.mostrada == ficha.faz and a.peso > 0.0
	if not usando and embalo <= 0.0:
		return
	var k: float = smoothstep(0.0, 1.0, a.peso) if usando else 0.0
	if id == "arranhador":
		embalo = move_toward(embalo, 1.0 if usando and a.pose != "" else 0.0, dt * (1.2 if usando else 0.25))
		no.get_node("Bolinha").rotation = Vector3(0.42 * sin(a.tempo * 4.1), 0, 0.30 * sin(a.tempo * 3.3 + 0.8)) * embalo * embalo
		return
	embalo = 1.0 if usando else 0.0
	if id == "novelo":
		# Rola de lado na frente dele: o giro acompanha o caminho.
		var lado: Vector2 = Vector2(0.95, -1.15).normalized() * a.batida() * k * 0.55
		var bola: Node3D = no.get_node("Bola")
		bola.position = Modelo.DESCANSO.Bola + Vector3(lado.x, 0, lado.y)
		bola.rotation = Vector3(lado.y, 0, -lado.x) / Modelo.RAIO_DO_NOVELO
	elif id == "peixe":
		var b: float = a.bote()
		var pula: float = (sin(PI * clampf((b - 0.68) / 0.24, 0.0, 1.0)) + 0.12 * absf(sin(b * 40.0)) * (1.0 - smoothstep(0.3, 0.45, b))) * k
		var corpo: Node3D = no.get_node("Corpo")
		corpo.position = Modelo.DESCANSO.Corpo + Vector3.UP * 0.75 * pula
		corpo.rotation = Vector3(pula * 1.4, pula * 0.9, pula * 0.6)
