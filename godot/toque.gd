extends RefCounted

# Clique num prédio ou numa obra com a mão vazia (Jean e GPTÉCO, 28 dez). Clique curto na obra, ou no prédio em reforma,
# mostra os botões dela (ui/botoes_da_obra.gd); segurar parado copia; mexer antes disso arrasta o mapa; Esc ou perder o foco cancela. No campo dourado segurar já é colher
# (colheita_mao.gd), então ali quem copia é o clique curto. Estrada, gente, árvore, pedra, Tutu, mural e Casa de Ofícios
# têm o clique deles e não passam por aqui.
const SEGURAR := 0.4
# Até este tanto de tela (pixels) a mão conta como parada.
const FOLGA := 7.0
# Enquanto segura, a mão fecha no prédio (mao.gd) e ele vai ficando dourado (Jean, 28 dez). Começa depois de um instante,
# pra não piscar em todo clique curto, e some neste tempo quando solta ou quando copia.
const ESPERA := 0.1
const APAGA := 0.25
const OURO := Color(1.0, 0.6, 0.16, 0.55)
# Copiou: o molde se solta do prédio, sobe pra mão este tanto (metros) e fica dourado ali até ela sair do lugar (pixels);
# aí desce pro chão. Sem isso ele nascia vermelho em cima do próprio prédio.
const VOO := 0.28
const SALTO := 2.8
const SAIU := 45.0
const MOLDE := Color(1.0, 0.78, 0.3, 0.5)
# Quanto a dica de prédio único fica depois de soltar.
const LER := 1.2

var v: Node3D
var ativo := false
# O que construcao.sob_o_clique achou, e o ponto do chão que ele puxa se virar arrasto.
var achado := []
var chao := Vector3.ZERO
var onde := Vector2.ZERO
var desde := 0.0
var colhe := false
# Fora da área da mão (alcance.gd): dá pra abrir os botões da obra, não pra copiar nem colher.
var longe := false
# O brilho de quem está sendo copiado: um material só, porque só acende um prédio por vez, e a força dele (0 a 1).
var ouro := StandardMaterial3D.new()
var brilhando := []
var forca := 0.0
# O nome do tipo, quando é prédio de um só.
var unico := ""
var ler_ate := -1.0
var saltando: Node3D
var saltou := 0.0
var saiu := false
var saiu_de := Vector3.ZERO
var nasceu := Vector3.INF
var partes := {}
var aceso: Node3D

func _init(vila: Node3D) -> void:
	v = vila
	ouro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ouro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ouro.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ouro.disable_fog = true

func apertar(p: Vector3) -> bool:
	var a: Array = v.construcao.sob_o_clique(p)
	if a[0] == null and a[1].is_empty():
		return false
	ativo = true
	achado = a
	chao = p
	onde = v.cursor
	desde = v.tempo
	var tipo: String = v.construcao.prontos[a[0]] if a[0] != null else a[1].tipo
	unico = tipo if v.construcao.fichas[tipo].unico else ""
	colhe = a[0] != null and v.construcao.prontos[a[0]] == v.campos.TIPO and v.colheita.maduro(p) != null
	longe = not (v.alcance.tem(v.rotinas.plano(p)) if colhe else v.alcance.tem_o(a[0] if a[0] != null else a[1].modelo))
	return true

func largar() -> void:
	ativo = false
	achado = []

# De 0 a 1, quanto falta pra copiar o que está debaixo da mão. É o que fecha os dedos dela.
func aperto() -> float:
	return clampf((v.tempo - desde - ESPERA) / (SEGURAR - ESPERA), 0.0, 1.0) if ativo and unico.is_empty() and not colhe and not longe else 0.0

# Segurou um prédio de um só: por que não copiou.
func recado() -> String:
	return tr(v.construcao.SO_UM[unico]) if v.tempo < ler_ate and not unico.is_empty() else ""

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
		v.botoes_da_obra.mostrar_do_predio(a[0])
	else:
		v.botoes_da_obra.mostrar(a[1])

# Uma vez por quadro, depois dos cliques.
func conferir() -> void:
	if not ativo:
		return
	if (achado[0] != null and achado[0] not in v.construcao.prontos) or (achado[0] == null and achado[1] not in v.construcao.obras):
		return largar()
	if not unico.is_empty():
		if v.tempo - desde >= SEGURAR:
			ler_ate = v.tempo + LER
	elif colhe:
		if v.tempo - desde >= v.colheita.SEGURAR:
			largar()
			if longe:
				v.alcance.sinal()
			else:
				v.colheita.comecar()
	elif v.tempo - desde >= SEGURAR:
		copiar(achado)

func copiar(a: Array) -> bool:
	if not v.alcance.tem_o(a[0] if a[0] != null else a[1].modelo):
		largar()
		v.alcance.sinal()
		return false
	if not v.construcao.copiar_o_que(a, Vector2(chao.x, chao.z)):
		return false
	largar()
	v.construcao.pendente = false
	v.som.tocar("pegar")
	var modelo: Node3D = a[0] if a[0] != null else a[1].modelo
	acender(modelo)
	forca = 1.0
	saltando = v.construcao.molde
	saltou = 0.0
	saiu = false
	nasceu = Vector3.INF
	saiu_de = modelo.global_position
	for n in saltando.get_children():
		if n is Node3D:
			partes[n] = n.position
	return true

# Uma vez por quadro desenhado: o brilho no prédio e o salto do molde.
func animar(dt: float) -> void:
	var quer := aperto()
	if quer > 0.0:
		acender(achado[0] if achado[0] != null else achado[1].modelo)
		forca = quer
	elif forca > 0.0:
		forca = move_toward(forca, 0.0, dt / APAGA)
		if forca == 0.0:
			apagar()
	ouro.albedo_color = Color(OURO, OURO.a * forca)
	if partes.is_empty():
		return
	if not is_instance_valid(saltando) or saltando != v.construcao.molde:
		return assentar()
	if nasceu == Vector3.INF:
		nasceu = saltando.global_position
	# Andar com a câmera pelo teclado também tira a mão do lugar.
	saiu = saiu or onde.distance_to(v.cursor) > SAIU or nasceu.distance_to(saltando.global_position) > 3.0
	saltou = move_toward(saltou, 0.0 if saiu else 1.0, dt / VOO)
	if saiu and saltou == 0.0:
		return assentar()
	var t := smoothstep(0.0, 1.0, saltou)
	var falta: Vector3 = Vector3.UP * SALTO * t + (saiu_de - saltando.global_position) * (t if saiu else 1.0)
	if not saiu:
		v.construcao.tinta.albedo_color = MOLDE
	for n: Node3D in partes:
		n.position = partes[n] + saltando.global_basis.inverse() * falta

# O molde desce e fica onde a obra vai ficar.
func assentar() -> void:
	for n in partes:
		if is_instance_valid(n):
			n.position = partes[n]
	partes.clear()

func acender(n: Node3D) -> void:
	if n == aceso and not brilhando.is_empty():
		return
	apagar()
	aceso = n
	for parte: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if parte.material_overlay == null:
			parte.material_overlay = ouro
			brilhando.append(parte)

func apagar() -> void:
	for parte in brilhando:
		if is_instance_valid(parte) and parte.material_overlay == ouro:
			parte.material_overlay = null
	brilhando.clear()
	aceso = null
