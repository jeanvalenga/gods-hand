extends RefCounted

# Clique num prédio ou numa obra com a mão vazia (Jean e GPTÉCO, 28 dez). Clique curto mostra o botão Melhorar, ou o
# de priorizar na obra; segurar
# parado copia; mexer antes disso arrasta o mapa; Esc ou perder o foco cancela. No campo dourado segurar já é colher
# (colheita_mao.gd), então ali quem copia é o clique curto. Estrada, gente, árvore, pedra, Tutu, mural e Casa de Ofícios
# têm o clique deles e não passam por aqui.
const SEGURAR := 0.4
# Até este tanto de tela (pixels) a mão conta como parada.
const FOLGA := 7.0
# Quanto dura o brilho no prédio copiado.
const PISCA := 0.25

var v: Node3D
var ativo := false
# O que construcao.sob_o_clique achou, e o ponto do chão que ele puxa se virar arrasto.
var achado := []
var chao := Vector3.ZERO
var onde := Vector2.ZERO
var desde := 0.0
var colhe := false
var brilhando := []

func _init(vila: Node3D) -> void:
	v = vila

func apertar(p: Vector3) -> bool:
	var a: Array = v.construcao.sob_o_clique(p)
	if a[0] == null and a[1].is_empty():
		return false
	ativo = true
	achado = a
	chao = p
	onde = v.cursor
	desde = v.tempo
	colhe = a[0] != null and v.construcao.prontos[a[0]] == v.campos.TIPO and v.colheita.maduro(p) != null
	return true

func largar() -> void:
	ativo = false
	achado = []

func mover() -> void:
	if ativo and onde.distance_to(v.cursor) > FOLGA:
		largar()
		v.ancora = chao

func soltar() -> void:
	if not ativo:
		return
	var a := achado
	var era_campo := colhe
	largar()
	if era_campo:
		if copiar(a):
			# O botão já subiu: o molde fica na mão, solto.
			v.construcao.botao = 0
			v.construcao.copiando = false
	elif a[0] != null:
		v.melhoria.mostrar(a[0])
	else:
		v.melhoria.mostrar_obra(a[1])

# Uma vez por quadro, depois dos cliques.
func conferir() -> void:
	if not ativo:
		return
	if (achado[0] != null and achado[0] not in v.construcao.prontos) or (achado[0] == null and achado[1] not in v.construcao.obras):
		return largar()
	if colhe:
		if v.tempo - desde >= v.colheita.SEGURAR:
			largar()
			v.colheita.comecar()
	elif v.tempo - desde >= SEGURAR:
		copiar(achado)

func copiar(a: Array) -> bool:
	if not v.construcao.copiar_o_que(a, Vector2(chao.x, chao.z)):
		# Prédio único não se copia: ainda dá pra soltar ou arrastar.
		return false
	largar()
	v.construcao.pendente = false
	v.som.tocar("pegar")
	piscar(a[0] if a[0] != null else a[1].modelo)
	return true

func piscar(n: Node3D) -> void:
	for parte: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if parte.material_overlay == null:
			parte.material_overlay = v.brilho
			brilhando.append(parte)
	v.get_tree().create_timer(PISCA).timeout.connect(apagar)

func apagar() -> void:
	for parte in brilhando:
		if is_instance_valid(parte) and parte.material_overlay == v.brilho:
			parte.material_overlay = null
	brilhando.clear()
