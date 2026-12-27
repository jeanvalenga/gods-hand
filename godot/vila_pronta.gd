extends RefCounted

const Arquivo = preload("res://arquivo.gd")

# Ferramenta das suítes e do testador de FPS: a ilha já plantada, com sete casas, armazém, celeiro, poço e mural em volta da
# praça, pra não ter de erguer tudo antes de cada teste. São construções de jogador como as outras, postas pelo mesmo
# caminho do save, e o martelo derruba todas. O jogo nunca usa isto: quem quer liga `avora.pronta` antes de pôr a ilha na
# árvore. Ilha que abre um save (`praca_salva`) não ganha nada.

# Rumo (praca.lugar), distância da beira e um desvio da porta, que olha pra praça. Os rumos 0 e PI ficam livres pras ruas.
const EM_VOLTA := {
	Casa1 = ["Casa", 2.70, 6.8, 0.10], Casa2 = ["Casa", 3.58, 7.6, -0.12], Casa3 = ["Casa", 4.12, 6.4, 0.06],
	Casa4 = ["Casa", 5.28, 6.6, -0.10], Casa5 = ["Casa", 5.84, 7.4, 0.08], Casa6 = ["Casa", 0.46, 6.4, -0.05],
	Casa7 = ["Casa", 4.70, 7.8, 0.12], Deposito = ["Armazém", 1.62, 7.6, 0.0], Poco = ["Poço", 2.18, 5.4, 0.0],
	Celeiro = ["Celeiro", 1.02, 10.6, 0.0], Marco = ["Mural", 1.18, -1.4, PI],
}
# Pra quem testa rua: duas retas de ladrilho saindo da praça, uma pra cada lado, no eixo u do plano dela.
static var com_ruas := false
const RUMOS_DAS_RUAS := [0.0, PI]
const FIM_DA_RUA := 32.0
const MADEIRA := 4
const PEDRA := 2
const COMIDA := 60

# Chamado pela ilha no fim do _ready. O chão só responde ao raio um ou dois passos depois.
static func montar(v: Variant) -> void:
	if not v.praca_salva.is_empty():
		return
	var arvore: SceneTree = v.get_tree()
	while true:
		await arvore.physics_frame
		if not is_instance_valid(v) or not v.is_inside_tree() or v.has_meta("aberta"):
			return
		if v.solo_em(v.centro_da_praca()) != null:
			return erguer(v)

static func erguer(v: Node3D) -> void:
	for nome: String in EM_VOLTA:
		var d: Array = EM_VOLTA[nome]
		por(v, d[0], v.cidade.praca.lugar(d[1], v.cidade.praca.raio + d[2]), d[3]).name = nome
	for rumo in (RUMOS_DAS_RUAS if com_ruas else []):
		rua(v, rumo, FIM_DA_RUA - v.cidade.praca.raio + 0.5, "ladrilho")
	if v.armazens.madeira_de_teste == 0:
		v.armazens.saldo(armazem(v), "madeira").quantidade = MADEIRA
	v.armazens.saldo(armazem(v), "pedra").quantidade = PEDRA
	v.armazens.exibir(armazem(v))
	v.celeiros.restaurar(celeiro(v), {comida = COMIDA})
	# Vila de pé não está no primeiro dia: a árvore já pode pedir, e o Lume já viu a casa, o armazém e o celeiro.
	var adianta: float = maxf(0.0, v.desejos.DIA - v.ciclo.simulado)
	v.ciclo.simulado += adianta
	for m in v.rotinas.moradores:
		m.nasceu += adianta
		m.sono_em += adianta
	v.lume = v.LUME.find("Madeira")
	var casas: Array = v.construcao.casas_em_ordem()
	for i in mini(casas.size(), v.rotinas.moradores.size()):
		v.rotinas.dar_casa(v.rotinas.moradores[i], casas[i])
	# Como a partida nova: árvores e pedras fora da praça, dos lotes e das ruas.
	v.realocar_fontes()

# Uma construção pronta, sem passar pela obra.
static func por(v: Node3D, tipo: String, p: Vector2, desvio := 0.0) -> Node3D:
	var c = v.construcao
	var ficha = c.fichas[tipo]
	var pose := Transform3D(Basis(Vector3.UP, v.cidade.praca.virado(p) + desvio).scaled(Vector3.ONE * ficha.escala), Vector3(p.x, v.altura_da_vila, p.y))
	var h: float = ficha.raio
	c.restaurar({tipo = tipo, transform = pose, lote = v.projecao(pose * AABB(Vector3(-h, 0, -h), Vector3(2 * h, 4, 2 * h))),
		feito = ficha.trabalho, total = ficha.trabalho, entregue = {madeira = ficha.custo.x, pedra = ficha.custo.y}})
	return c.historico.back().modelo

# Na partida: 16 adultos, cada um numa casa.
static func povoar(v: Node3D) -> void:
	for i in range(v.rotinas.moradores.size(), v.ADULTOS_NO_COMECO):
		var casa = v.rotinas.casa_com_vaga()
		if casa == null:
			return
		var m = v.rotinas.nascer(casa)
		v.acomodar(m.corpo, m.corpo.position)

# --- Pras suítes ---------------------------------------------------------------------------------------

# Abre um save numa ilha pronta: tira o que ela ganhou e restaura como o jogo faz.
static func restaurar(v: Node3D, dados: Dictionary) -> bool:
	v.set_meta("aberta", true)
	var demolicao = v.construcao.demolicao
	for s in v.armazens.locais.values():
		s.madeira.quantidade = 0
		s.pedra.quantidade = 0
	for s in v.celeiros.locais.values():
		s.quantidade = 0
	for o in v.construcao.historico.duplicate():
		demolicao.demolir_predio({predio = o.modelo, obra = o}, {madeira = 0, pedra = 0})
	demolicao.terminar(demolicao.afundando.duplicate())
	return Arquivo.restaurar(v, dados)

# Os primeiros da vila, também depois de abrir um save.
static func armazem(v: Node3D) -> Node3D:
	return v.armazens.locais.keys()[0]

static func celeiro(v: Node3D) -> Node3D:
	return v.celeiros.locais.keys()[0]

# O que há no primeiro armazém, num dicionário só: ler e escrever aqui mexe nele.
static func estoque(v: Node3D) -> Dictionary:
	var s: Dictionary = v.armazens.locais[armazem(v)]
	if not is_same(s.madeira.estoque, s.pedra.estoque):
		s.madeira.estoque.pedra = s.pedra.quantidade
		s.pedra.estoque = s.madeira.estoque
	return s.madeira.estoque

static func guardar(v: Node3D, madeira: int, pedra := 0) -> void:
	estoque(v).merge({madeira = madeira, pedra = pedra}, true)

# Uma rua reta pronta, saindo da praça.
static func rua(v: Node3D, rumo := 0.0, longe := 30.0, piso := "terra") -> Dictionary:
	var c = v.construcao
	var p = v.cidade.praca
	var pontos := PackedVector2Array()
	for k in int(longe) + 1:
		pontos.append(p.lugar(rumo, p.raio - 0.5 + k))
	var n := ceili(longe / c.TRECHO)
	var feitos := []
	var pagos := []
	for k in n:
		feitos.append(999.0)
		pagos.append(true)
	c.restaurar({tipo = "Estrada", piso = piso, transform = Transform3D(), lote = Rect2(), pontos = pontos, feitos = feitos, pagos = pagos})
	if not v.rotinas.celulas_rede.is_empty():
		v.rotinas.atualizar_rede()
	return c.historico.back()

# Fecha uma estrada em obra: paga e assenta os trechos que faltam.
static func terminar_rua(v: Node3D, obra: Dictionary) -> void:
	var c = v.construcao
	for k in obra.trechos:
		if not obra.pagos[k]:
			c.pagar_trecho(obra, k)
		c.avancar_trecho(obra, k, c.TRABALHO_TRECHO, true)
	c.conferir(obra, true)
