extends RefCounted

# A cidade do testador de FPS (desempenho.gd): a ilha com ruas, todas as construções que existem, obras e reformas em
# andamento e aldeões de todo tipo em todo ofício. O jogo nunca usa isto. Prédio e rua passam pela mesma conferência do
# jogador (construcao.validar_predio e desenhar_faixa), então só ficam onde o jogo deixa. Sempre igual.
# Construção nova no jogo: acrescente em `erguer`, senão a desempenho_cidade_test acusa.

const Pronta = preload("res://vila_pronta.gd")
const Velhice = preload("res://velhice.gd")
const LADRILHO := "Estrada de ladrilho"
const GENTE := 300
# Quanto a cidade abre pra cada lado do centro da praça e onde passam as ruas de lado, em metros.
const MEIO := 34.0
const RUAS := [-15.0, 15.0, -28.0, 28.0]
const FUNDO := 36.0
# Uma obra dura tanto mais, pra continuar em obra até o fim da medida.
const OBRA_LENTA := 200.0
const OBRAS := 12
const ANDAMENTOS := [0.3, 0.55, 0.7, 0.9]
const ARVORES := 60
# Segundos de jogo antes de medir: cada um chega no seu serviço.
const ACOMODAR := 45.0
const PASSO := 0.1

var v: Node3D
var c: RefCounted
var centro: Vector2
var faltou := PackedStringArray()

# Chamado pela ilha no fim do _ready, no lugar da vila pronta: aqui ela nasce vazia.
static func montar(_vila: Node3D) -> void:
	pass

func _init(vila: Node3D) -> void:
	v = vila
	c = v.construcao
	centro = v.cidade.praca.centro

func erguer() -> void:
	# O relógio já andou: ninguém nasceu antes do começo, e a árvore já pede.
	v.ciclo.simulado += 12000.0
	ruas()
	for tipo in ["Poço", "Mural"]:
		perto_da_praca(tipo)
	for tipo in ["Casa de Ofícios", "Templo", "Pedreira", "Recanto do Tutu"]:
		if em_volta(tipo) == null:
			faltou.append(tipo)
	varios("Armazém", 6)
	varios("Celeiro", 4)
	varios("Santuário", 2)
	varios("Totem", 2)
	var armazens: Array = v.armazens.locais.keys()
	for i in range(1, armazens.size(), 2):
		melhorar(armazens[i], "armazem_2")
	moradias()
	varios("Creche", 3)
	varios("Campo", 27, 20.0)
	povoar()
	obras()
	arvores()
	v.realocar_fontes()
	v.rotinas.preparar_mapa()
	v.rotinas.atualizar_rede()

# --- Ruas ----------------------------------------------------------------------------------------------

func ruas() -> void:
	var beira: float = v.cidade.praca.raio - 0.5
	for lado in [-1.0, 1.0]:
		rua(Vector2(lado * beira, 0), Vector2(lado * MEIO, 0), LADRILHO)
		rua(Vector2(0, lado * beira), Vector2(0, lado * FUNDO), LADRILHO)
	for z in RUAS:
		rua(Vector2(-MEIO, z), Vector2(MEIO, z), "Estrada")
	# As que ligam as ruas de lado, nas duas pontas da cidade.
	for lado in [-1.0, 1.0]:
		rua(Vector2(lado * (MEIO - 3.0), RUAS[2]), Vector2(lado * (MEIO - 3.0), RUAS[3]), "Estrada")

# Sai do GENTE pedido e encurta até o jogo aceitar.
func rua(de: Vector2, ate: Vector2, nome: String) -> bool:
	while de.distance_to(ate) > 8.0:
		c.selecionar(nome)
		c.inicio = centro + de
		c.fim = centro + ate
		c.trilha = PackedVector2Array([c.inicio, c.fim])
		if c.desenhar_faixa():
			c.instalar()
			var obra: Dictionary = c.obras.back()
			Pronta.terminar_rua(v, obra)
			c.cancelar()
			return true
		ate = ate.move_toward(de, 3.0)
		if absf(de.x) > 20.0 and is_equal_approx(de.y, ate.y):
			de = de.move_toward(ate, 3.0)
	c.cancelar()
	return false

# --- Prédios -------------------------------------------------------------------------------------------

# Põe se o jogo deixar, e entrega pronto. `andamento` abaixo de 1: fica em obra.
func por(tipo: String, onde: Vector2, andamento := 1.0) -> Node3D:
	var solo = v.solo_em(Vector3(onde.x, 0, onde.y))
	if solo == null:
		return null
	if c.tipo != tipo:
		c.selecionar(tipo)
	c.limpar.clear()
	c.corte_pendente = {}
	if not c.validar_predio(solo):
		return null
	c.local_livre = true
	c.confirmar()
	var o: Dictionary = c.obras.back()
	o.entregue = o.custo.duplicate()
	if andamento < 1.0:
		o.total *= OBRA_LENTA
	c.trabalhar(o, o.total * andamento, true)
	if o.tipo == "Campo" and andamento >= 1.0:
		v.campos.atualizar(0.0)
	return o.modelo

# Em anéis, do centro (ou de `desde` metros dele) pra fora.
func em_volta(tipo: String, desde := 13.0, andamento := 1.0) -> Node3D:
	var anel := desde
	while anel < 125.0:
		var n := ceili(TAU * anel / 4.0)
		for i in n:
			var feito := por(tipo, centro + Vector2.from_angle(TAU * i / n + anel) * anel, andamento)
			if feito != null:
				return feito
		anel += 2.5
	c.cancelar()
	return null

func varios(tipo: String, quantos: int, desde := 13.0) -> void:
	for i in quantos:
		if em_volta(tipo, desde) == null:
			faltou.append(tipo)
			return

func perto_da_praca(tipo: String) -> void:
	for i in 24:
		var longe: float = v.cidade.praca.raio + (3.5 if tipo == "Poço" else -1.4)
		if por(tipo, centro + Vector2.from_angle(1.0 + i * 0.37) * longe) != null:
			return
	if em_volta(tipo, 10.0) == null:
		faltou.append(tipo)

func melhorar(predio: Node3D, nivel: String, andamento := 1.0) -> void:
	c.reformar(predio, nivel)
	var o: Dictionary = c.reforma_de(predio)
	o.entregue = o.custo.duplicate()
	if andamento < 1.0:
		o.total *= OBRA_LENTA
	c.trabalhar(o, o.total * andamento, true)

# As camas de todo mundo mais uma folga, nos lotes da beira das ruas mais perto da praça. Um terço de cada tipo de casa.
func moradias() -> void:
	var lotes: Array[Vector2] = []
	for o in c.historico:
		if o.tipo != "Estrada":
			continue
		var de: Vector2 = o.trilha[0]
		var rumo := de.direction_to(o.trilha[-1])
		var longe: float = c.MEIA_LARGURA + c.AFASTAMENTO_DA_RUA + c.fichas["Casa"].raio_mundo()
		for k in floori(de.distance_to(o.trilha[-1]) / c.ESPACO_ENTRE_CASAS):
			for lado in [-1.0, 1.0]:
				lotes.append(de + rumo * (k + 0.5) * c.ESPACO_ENTRE_CASAS + rumo.orthogonal() * lado * longe)
	lotes.sort_custom(func(a, b): return a.distance_squared_to(centro) < b.distance_squared_to(centro))
	var i := 0
	var precisa := ceili(GENTE * 1.08) + 5
	while c.capacidade() < precisa:
		var casa: Node3D = null
		if not lotes.is_empty():
			casa = por("Casa", lotes.pop_front())
			if casa == null:
				continue
		else:
			casa = em_volta("Casa", 20.0)
			if casa == null:
				faltou.append("Casa")
				break
		if i % 3 > 0:
			melhorar(casa, ["popular", "confortavel"][i % 3 - 1])
		i += 1
	c.cancelar()

# Casas e outros prédios novos com o andaime, e reformas dos três tipos, em vários pontos do serviço.
func obras() -> void:
	var casas: Array = c.casas_em_ordem().filter(c.pode_reformar)
	var armazens: Array = v.armazens.locais.keys().filter(c.pode_reformar)
	for n in v.pedreiras.locais:
		melhorar(n, "pedreira_2")
	for i in OBRAS:
		var andamento: float = ANDAMENTOS[i % 4]
		if i == 1 and armazens.size() > 1:
			melhorar(armazens.back(), "armazem_2", andamento)
		elif i % 2 == 1 and not casas.is_empty():
			melhorar(casas.pop_front(), ["popular", "confortavel"][i / 2 % 2], andamento)
		else:
			em_volta(["Casa", "Celeiro", "Casa", "Totem"][i / 2 % 4], 13.0, andamento)
	c.cancelar()

# --- Gente ---------------------------------------------------------------------------------------------

func povoar() -> void:
	var r = v.rotinas
	var vagas := []
	for casa in c.casas_em_ordem():
		for k in c.vagas_de(casa):
			vagas.append([k, vagas.size(), casa])
	# Uma cama de cada casa por vez: nenhuma fica só com crianças.
	vagas.sort()
	for m in r.moradores:
		r.dar_casa(m, vagas.pop_front()[2])
	while r.moradores.size() < GENTE:
		r.nascer(vagas.pop_front()[2] if not vagas.is_empty() else c.casas_em_ordem()[0])
	var lista: Array = r.moradores
	for i in lista.size():
		var m = lista[i]
		# De cada 20: 5 crianças, 2 idosos e 13 adultos, metade homens e metade mulheres. O primeiro de cada casa é adulto.
		var tipo := i * 7 % 20 if i >= c.casas_em_ordem().size() else 19
		var parte := fposmod(i * 0.618034, 1.0)
		if tipo < 5:
			v.familias.definir(m, i % 2 == 1, parte * v.familias.INFANCIA * 0.9)
		elif tipo < 7:
			v.familias.definir(m, i % 2 == 1, lerpf(m.velhice_com, m.morte_com, 0.1 + parte * 0.5))
			v.velhice.envelhecer(m)
		else:
			v.familias.definir(m, i % 2 == 1, v.familias.INFANCIA + 300.0 + parte * (Velhice.VIDA_ADULTA.x - 1800.0))
		var q: Vector2i = r.perto(centro + Vector2.from_angle(i * 2.39996) * sqrt(i) * MEIO / sqrt(GENTE))
		m.corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
		m.tempo = parte * 4.0
	oficios()

func oficios() -> void:
	var livres: Array = v.rotinas.moradores.filter(func(m): return not m.crianca and not m.idoso)
	var pedreira = v.pedreiras.locais.keys()[0] if not v.pedreiras.locais.is_empty() else null
	for par in [["construtor", OBRAS * 3], ["agricultor", 60], ["lenhador", 36], ["pedreiro", 16], ["reprodutor", 20]]:
		for k in mini(par[1], livres.size()):
			v.oficios.dar(livres.pop_front(), par[0], null, pedreira if k < 8 else null)
	for m in v.rotinas.moradores.filter(func(x): return x.idoso):
		if m.id % 2:
			v.oficios.dar(m, "agricultor")
	for k in 40:
		v.familias.procurar_pares()

# --- Medida --------------------------------------------------------------------------------------------

func arvores() -> void:
	var tem: int = v.rotinas.fontes_livres(false).size()
	for tentativa in 600:
		if tem >= ARVORES:
			return
		var p = v.mata.lugar(Vector3(centro.x, 0, centro.y), Vector2(MEIO * 0.7, MEIO + 40.0))
		if p != null:
			v.mata.criar(["arvore", "pinheiro", "arvore_b", "frutifera"][tem % 4], p, 100000.0)
			tem += 1

# Tudo de volta ao mesmo ponto antes de cada qualidade: de manhã, todos descansados, comida e material pela metade, as
# obras onde estavam, árvores e pedras inteiras, e ninguém nasce nem morre no meio da medida.
func arrumar() -> void:
	v.ciclo.hora = v.ciclo.INICIO + 60.0
	for s in v.celeiros.locais.values():
		s.quantidade = v.celeiros.CAPACIDADE / 2
	for local in v.armazens.locais:
		for tipo in ["madeira", "pedra"]:
			var s = v.armazens.saldo(local, tipo)
			s.quantidade = maxi(s.reservado, s.limite / 3)
		v.armazens.exibir(local)
	for n in v.rotinas.reservas:
		v.rotinas.reservas[n] = maxi(v.rotinas.reservas[n], 20 if n.scene_file_path.ends_with("/pedra.glb") else v.mata.adulta(n))
	for i in v.campos.lista.size():
		var campo = v.campos.lista[i]
		if campo.estagio < v.campos.DOURADO and i % 3 == 0:
			v.campos.mudar(campo, v.campos.DOURADO)
	var gravidas := 0
	for m in v.rotinas.moradores:
		m.cansaco = 0.0
		m.sono_em = v.ciclo.simulado
		if m.crianca:
			m.nasceu = maxf(m.nasceu, v.ciclo.simulado - v.familias.INFANCIA * 0.9)
		if not m.mulher or m.crianca or m.idoso:
			continue
		m.gravida_ate = -1.0
		if v.familias.com_reprodutor(m):
			v.familias.esperar_por(m, 6000.0)
			if gravidas < 12:
				gravidas += 1
				m.pai_do_bebe = m.par.id
				m.gravida_ate = v.ciclo.simulado + 119.0 * (1 + gravidas % 3)
		v.familias.vestir(m)

# O tempo de jogo que passa sem desenhar.
func passar(segundos: float) -> void:
	for i in roundi(segundos / PASSO):
		v._physics_process(PASSO)

func contar() -> Dictionary:
	var n := {moradores = v.rotinas.moradores.size(), casas = c.casas_em_ordem().size(), obras = 0, predios = 0, tipos = {}}
	for o in c.historico:
		if o.tipo != "Estrada":
			var nome: String = o.tipo + (" " + o.modelo.get_meta("nivel") if o.modelo.get_meta("nivel", "") != "" else "")
			n.tipos[nome] = n.tipos.get(nome, 0) + 1
			n.predios += int(o.tipo != "Campo" and o not in c.obras)
	n.campos = v.campos.lista.size()
	n.obras = c.obras.size()
	return n
