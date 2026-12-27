extends RefCounted

# Árvore dos Desejos (Jean e GPTÉCO, 25 dez, ideia 24): o que a vila mais quer fica pendurado na árvore da praça. Três
# desejos: comida, casa e crianças. O enfeite só existe enquanto o desejo existe. Não há recompensa nem número na
# tela: atendido, a árvore floresce; ignorado, o enfeite desbota, as folhas caem e o alinhamento desce bem devagar.
# Começou a resolver (`resolvendo`), o pedido conta como atendido: floresce e sai da árvore (Jean, 25 dez). A falta
# continua acompanhada por trás (`cuidando`): se a solução parar e ela não tiver acabado, o pedido volta, com o tempo
# que já tinha sido ignorado. Esse tempo só zera quando a falta acaba de verdade.
# Ninguém reza na árvore e o martelo não a derruba. Desenho da árvore: arvore_desejos.gd.
# Com o alinhamento ruim ela vira a Árvore do Eclipse (arvore_eclipse.gd), com o bom a da Aurora (arvore_aurora.gd), aos
# poucos e só na aparência. No zero, o equilíbrio da arte.
const Modelo = preload("res://arvore_desejos.gd")
const Eclipse = preload("res://arvore_eclipse.gd")
const Aurora = preload("res://arvore_aurora.gd")
const Chao = preload("res://chao.gd")

const COMIDA := "comida"
const CASA := "moradia"
const CRIANCAS := "criancas"
const TODOS := [COMIDA, CASA, CRIANCAS]
const DIA := 1200.0
# Centésimos de por cento por dia inteiro ignorado: 1º, 2º, 3º, 4º em diante. Dois desejos ignorados não somam: vale
# só o maior (Jean, 25 dez).
const PENA := {COMIDA: [0.0, 10.0, 25.0, 50.0], CASA: [0.0, 10.0, 25.0, 50.0], CRIANCAS: [0.0, 0.0, 5.0]}
const ENTRE_CONFERENCIAS := 5.0
# A vontade precisa durar isto pra virar pedido: um aperto de segundos não pendura nada.
const VONTADE := 15.0
# Pedido que sumiu e volta antes disto continua de onde parou: fazer e desfazer não apaga o tempo ignorado.
const MEMORIA := 300.0
# Obra que não recebeu material nem martelada neste tempo de dia claro está abandonada.
const OBRA_PARADA := 600.0
# Quanto as obras seguram o relógio sem que nenhuma fique pronta. Terminar uma devolve tudo.
const PAUSA_MAXIMA := 1200.0
# Mais campo ou mais agricultor do que já houve neste pedido: tempo de uma safra crescer e chegar ao celeiro.
const UMA_SAFRA := 600.0
# Casa pronta com outras riscadas: tempo de dia pro material chegar na próxima, sem o pedido voltar no intervalo.
const PROXIMA_CASA := 180.0
# Desejo de crianças: comida garantida e produção que sustenta todos, sem ninguém na rua (só pra nascer o pedido).
const COMIDA_GARANTIDA := 15.0
# Vila grande com poucos celeiros nunca guardaria 15 min: 120 em cada celeiro também vale (era 60% dos 200 de antes).
const CELEIRO_SERVIDO := 120
const ENTRE_CRIANCAS := 1200.0
const GENTE_POR_CRIANCA := 12.0

class Desejo:
	var nome := ""
	var ativo := false
	var vontade := 0.0
	# Segundos ignorados, e há quanto tempo o pedido saiu da árvore.
	var ignorado := 0.0
	var ausente := INF
	# Desde o último avanço de obra, e quanto as obras já seguraram.
	var parado := INF
	var pausa := 0.0
	# Comida: a maior produção vista e a folga de uma safra. Casa: quantas de pé e a folga até a próxima obra.
	var marca := 0
	var carencia := 0.0
	# Crianças: nascidas desde o pedido, quantas bastam e o tempo até poder pedir de novo.
	var nascidas := 0
	var meta := 0
	var folga := 0.0
	# Fez algo que conta desde que a falta apareceu.
	var resolveu := false
	# Fora da árvore porque a solução está andando. Nunca junto com `ativo`.
	var cuidando := false
	# Uma festa só por falta, pra não repetir a cada obra começada.
	var festejou := false
	# Na tela: se já penduraram, o tamanho do enfeite e o quanto desbotou.
	var pendurado := false
	var tamanho := 0.0
	var desbote := 0.0

	func _init(qual: String) -> void:
		nome = qual

	func zerar() -> void:
		ignorado = 0.0
		ausente = INF
		pausa = 0.0
		marca = 0
		resolveu = false
		festejou = false
		carencia = 0.0
		nascidas = 0
		meta = 0

	# 0 no primeiro meio dia, 1 depois de três dias.
	func nivel() -> float:
		return clampf((ignorado / DIA - 0.5) / 2.5, 0.0, 1.0) if ativo else 0.0

var v: Node3D
var no: Node3D
# Num save de antes da árvore ela só entra depois de achar um lugar livre.
var colocada := false
var lista := {}
var falta := ENTRE_CONFERENCIAS
# De cada obra, o avanço visto por último e há quanto tempo de dia ela não anda.
var obras := {}
# Acabou de abrir um save: as obras continuam paradas pelo tempo que estavam.
var aberto := false
var materiais := {}
var espera := preload("res://espera_de_dica.gd").new()

func _init(vila: Node3D) -> void:
	v = vila
	for nome in TODOS:
		lista[nome] = Desejo.new(nome)

# --- Regras ----------------------------------------------------------------------------------------

func atualizar(dt: float) -> void:
	if dt <= 0.0 or not colocada:
		return
	acompanhar_mensageiro(dt)
	falta -= dt
	if falta > 0.0:
		return
	var passou := ENTRE_CONFERENCIAS - falta
	falta = ENTRE_CONFERENCIAS
	conferir(passou)

# Começando do zero todo mundo está sem casa: a árvore espera um dia antes do primeiro pedido, e o tempo ignorado só conta
# dali (Jean e GPTÉCO, 26 dez). Comida em zero nunca fica calada, nem nesse dia.
func em_carencia() -> bool:
	return v.do_zero() and v.ciclo.simulado < DIA

func conferir(dt: float) -> void:
	var carencia := em_carencia()
	ver_obras(lista[COMIDA], v.campos.TIPO, dt)
	ver_obras(lista[CASA], "Casa", dt)
	aberto = false
	var pena := 0.0
	for d: Desejo in lista.values():
		d.folga = maxf(0.0, d.folga - dt)
		if carencia and not comida_zerou(d) and not d.ativo and not d.cuidando:
			d.vontade = 0.0
			continue
		if not d.ativo and not d.cuidando:
			d.ausente += dt
			if d.ausente >= MEMORIA:
				d.zerar()
			d.vontade = d.vontade + dt if quer(d.nome) else 0.0
			if d.vontade >= VONTADE:
				pedir(d)
			continue
		creditar(d)
		if v.rotinas.moradores.is_empty():
			tirar(d, false)
			continue
		if atendido(d):
			tirar(d, true)
			continue
		if not faz_sentido(d.nome):
			tirar(d, false)
			continue
		var agindo := resolvendo(d, dt)
		if agindo and not comida_zerou(d):
			d.vontade = 0.0
			if d.ativo:
				cuidar(d)
			continue
		if d.cuidando:
			# A solução parou e a falta continua. Comida entre o pedido e a folga dele ainda não volta.
			d.vontade = d.vontade + dt if d.nome == CRIANCAS or quer(d.nome) else 0.0
			if d.vontade >= VONTADE:
				pendurar(d)
			continue
		if agindo:
			# Ele já está resolvendo, mas a comida acabou: o pedido fica à vista, sem cobrar nada.
			continue
		if carencia:
			continue
		var dias: Array = PENA[d.nome]
		pena = maxf(pena, dias[mini(int(d.ignorado / DIA), dias.size() - 1)] * dt / DIA)
		d.ignorado += dt
	if pena > 0.0:
		v.deus.ignorar(pena)

# Existe a vontade que faz o pedido nascer?
func quer(nome: String) -> bool:
	match nome:
		COMIDA:
			return not v.rotinas.moradores.is_empty() and v.celeiros.comida_no_fim()
		CASA:
			return v.familias.falta_casa()
		CRIANCAS:
			return lista[CRIANCAS].folga <= 0.0 and v.deus.sabe("familias") and v.oficios.conhecido("reprodutor") and prosperidade() and faz_sentido(CRIANCAS)
	return false

func prosperidade() -> bool:
	var gente: int = v.rotinas.moradores.size()
	var c = v.celeiros
	var guardada: bool = c.cobertura() >= COMIDA_GARANTIDA or c.total() >= CELEIRO_SERVIDO * maxi(1, c.locais.size())
	return gente > 0 and guardada and v.campos.sustentam() >= gente and v.rotinas.sem_casa().is_empty()

func atendido(d: Desejo) -> bool:
	match d.nome:
		COMIDA:
			return v.celeiros.comida_de_volta()
		CASA:
			return v.rotinas.sem_casa().is_empty()
	# Quem estava grávida já teve, e a vila se deu por satisfeita: não precisa chegar na conta inteira.
	return d.nascidas >= d.meta or (d.cuidando and d.nascidas > 0 and v.familias.gravidas() == 0)

# Quantos os campos prontos sustentam, sem os em obra.
func produz() -> int:
	return mini(v.campos.cabem(false), int(v.oficios.bracos_no_campo() * v.campos.POR_AGRICULTOR))

func basta() -> bool:
	return produz() >= v.rotinas.moradores.size()

# Casa pronta ou produção maior do que já houve: o que o jogador fez de verdade. Demolir e refazer não passa da marca.
func creditar(d: Desejo) -> void:
	if d.nome == CRIANCAS:
		return
	var tem: int = produz() if d.nome == COMIDA else v.construcao.casas_em_ordem().size()
	if tem <= d.marca:
		return
	d.marca = tem
	d.pausa = 0.0
	d.resolveu = true
	d.carencia = UMA_SAFRA if d.nome == COMIDA else PROXIMA_CASA

# O pedido de crianças some com a comida acabando ou sem quem possa ter filhos, e não volta por falta de casa.
func faz_sentido(nome: String) -> bool:
	if v.rotinas.moradores.is_empty():
		return false
	if nome == CASA:
		return v.familias.falta_casa()
	if nome == CRIANCAS:
		var f = v.familias
		return v.celeiros.alerta() == "" and v.rotinas.moradores.size() < f.MAXIMO_DE_GENTE \
			and f.ha_casal_possivel(v.rotinas.moradores.filter(func(m): return not m.crianca and not m.idoso))
	return true

# A falta começou. Se o jogador já está cuidando dela, a árvore nem chega a pedir.
func pedir(d: Desejo) -> void:
	d.resolveu = false
	match d.nome:
		COMIDA:
			d.marca = maxi(d.marca, produz())
		CASA:
			d.marca = maxi(d.marca, v.construcao.casas_em_ordem().size())
		CRIANCAS:
			d.nascidas = 0
			d.meta = clampi(ceili(v.rotinas.moradores.size() / GENTE_POR_CRIANCA), 1, 6)
	if resolvendo(d, 0.0) and not comida_zerou(d):
		d.vontade = 0.0
		d.cuidando = true
	else:
		pendurar(d)

func pendurar(d: Desejo) -> void:
	d.ativo = true
	d.cuidando = false
	d.vontade = 0.0
	mandar_pendurar(d)

# O jogador começou a resolver: conta como atendido, e a falta segue acompanhada fora da árvore.
func cuidar(d: Desejo) -> void:
	if d.pendurado and not d.festejou:
		festejar()
		d.festejou = true
	d.cuidando = true
	despendurar(d)

func tirar(d: Desejo, foi_atendido: bool) -> void:
	# Quem nem chegou a ver o enfeite não vê a festa.
	# Nem festa por casa que sobrou porque alguém morreu.
	if foi_atendido and d.pendurado and not d.festejou and (d.nome != CASA or d.resolveu):
		festejar()
		d.festejou = true
	despendurar(d)
	d.cuidando = false
	d.vontade = 0.0
	d.ausente = 0.0
	if d.nome == CRIANCAS and foi_atendido:
		d.zerar()
		d.folga = ENTRE_CRIANCAS
	elif foi_atendido and d.resolveu:
		# Resolveu de verdade: zera. A marca fica pela MEMORIA.
		d.ignorado = 0.0
		d.pausa = 0.0
		d.festejou = false

func despendurar(d: Desejo) -> void:
	d.ativo = false
	d.pendurado = false
	if mensageiro != null and mensageiro_de == d:
		mensageiro.disponivel_em = minf(mensageiro.disponivel_em, v.rotinas.relogio)
		mensageiro = null

# Do primeiro zero até haver uns minutos guardados, a falta aparece mesmo com ele resolvendo (GPTÉCO, 25 dez): nada mais
# na tela conta que a comida acabou. A `crise` tem folga própria, então o enfeite não pisca a cada entrega.
func comida_zerou(d: Desejo) -> bool:
	return d.nome == COMIDA and v.celeiros.crise

# O jogador começou a resolver? Enquanto sim, o relógio fica parado e o pedido, fora da árvore (menos em `comida_zerou`).
func resolvendo(d: Desejo, dt: float) -> bool:
	if d.nome == CRIANCAS:
		return v.familias.gravidas() > 0
	if d.nome == COMIDA:
		var folga := d.carencia > 0.0
		d.carencia = maxf(0.0, d.carencia - dt)
		if folga or basta():
			return true
	elif d.carencia > 0.0 and v.construcao.obras.any(func(o): return o.tipo == "Casa"):
		if not v.rotinas.noite:
			d.carencia -= dt
		return true
	# Sem nenhuma obra de pé, `parado` é infinito.
	if d.parado >= OBRA_PARADA or d.pausa >= PAUSA_MAXIMA:
		return false
	if not v.rotinas.noite:
		d.pausa += dt
	return true

# Há quanto tempo de dia nenhuma obra deste tipo recebe material ou trabalho. De noite a obra dorme com a vila: não
# conta como abandonada. Obra que nunca recebeu nada não conta como começada.
func ver_obras(d: Desejo, tipo: String, dt: float) -> void:
	var menor := INF
	for o in v.construcao.obras:
		if o.tipo != tipo:
			continue
		var agora: float = o.feito + o.entregue.madeira + o.entregue.pedra
		var visto = obras.get(o.modelo)
		if visto == null:
			# A primeira vista só anota: abrir um save não conta como trabalho.
			visto = [agora, d.parado if aberto and agora > 0.0 else INF]
			obras[o.modelo] = visto
		elif agora > visto[0]:
			visto[1] = 0.0
		elif not v.rotinas.noite:
			visto[1] += dt
		visto[0] = agora
		menor = minf(menor, visto[1])
	d.parado = menor
	for n in obras.keys():
		if not is_instance_valid(n) or not v.construcao.obras.any(func(o): return o.modelo == n):
			obras.erase(n)

# Chamado a cada criança que nasce (familias.dar_a_luz), também das gravidezes de antes do pedido.
func nasceu() -> void:
	if lista[CRIANCAS].ativo or lista[CRIANCAS].cuidando:
		lista[CRIANCAS].nascidas += 1

func algum() -> bool:
	return lista.values().any(func(d): return d.ativo)

# --- Quem pendura ----------------------------------------------------------------------------------

# De dia, alguém que passeia perto vai até a árvore e pendura o enfeite. Se ninguém puder ou o caminho atrasar, ele
# aparece sozinho. É só um passeio: nada disso vai pro save.
const PERTO := 40.0
const PRAZO := 30.0
const ALCANCE := 9.5
const PENDURANDO := 1.6
var mensageiro = null
var mensageiro_de: Desejo
var prazo := 0.0
var maos := 0.0
var oficio_dele := ""

func mandar_pendurar(d: Desejo) -> void:
	if mensageiro != null or v.rotinas.noite:
		d.pendurado = true
		return
	var r = v.rotinas
	var aqui: Vector2 = r.plano(no.position)
	var melhor = null
	var menor := PERTO
	for m in r.moradores:
		if m.estado not in ["passear", "passeio_pausa"] or not m.corpo.visible or m.recolhido or m.trigo > 0 or not v.oficios.disponivel(m):
			continue
		var longe := aqui.distance_to(r.plano(m.corpo.position))
		if longe < menor:
			menor = longe
			melhor = m
	var gancho: Vector3 = no.to_global(Modelo.PONTOS[Modelo.DESEJOS[d.nome]])
	# Debaixo do gancho, do lado de fora do pé da árvore.
	var beira := Vector2(r.perto(r.plano(gancho)))
	if melhor == null or not r.ir(melhor, Vector3(beira.x, no.position.y, beira.y), "passear"):
		d.pendurado = true
		return
	melhor.passeio.clear()
	# Nenhuma tarefa nova até ele chegar.
	melhor.disponivel_em = maxf(melhor.disponivel_em, r.relogio + PRAZO)
	mensageiro = melhor
	mensageiro_de = d
	prazo = PRAZO
	maos = 0.0
	oficio_dele = melhor.oficio

func acompanhar_mensageiro(dt: float) -> void:
	if mensageiro == null:
		return
	prazo -= dt
	var m = mensageiro
	if maos > 0.0:
		maos -= dt
	elif m.estado == "passeio_pausa" and v.rotinas.plano(m.corpo.position).distance_to(v.rotinas.plano(no.position)) < ALCANCE:
		maos = PENDURANDO
		m.tempo = maxf(m.tempo, PENDURANDO + 2.0)
		var rumo: Vector2 = v.rotinas.plano(m.corpo.position).direction_to(v.rotinas.plano(no.position))
		m.corpo.rotation.y = atan2(rumo.x, rumo.y)
		m.animar("Man_Clapping")
		return
	# Ganhou um ofício no caminho: vai trabalhar já.
	elif prazo > 0.0 and m.oficio == oficio_dele and m.estado in ["passear", "passeio_pausa"]:
		return
	if maos <= 0.0:
		mensageiro_de.pendurado = true
		mensageiro = null
		m.disponivel_em = minf(m.disponivel_em, v.rotinas.relogio)

# --- A árvore --------------------------------------------------------------------------------------

const MEIO_LOTE := 6.0
const FESTA := 14.0
const DESBOTA_EM := 8.0
# Vista de cima ou de longe a copa tapa os enfeites: entram as medalhas por cima dela.
const DE_CIMA := 0.8
const DE_LONGE := 36.0
var festa := 0.0
var desbote := 0.0
var noite := -1.0
var refazer := true
# Alinhamento que a árvore mostra, de -1 a 1. Segue o de verdade devagar; INF = pular direto (ilha nova ou save).
var lado := INF
const DE_PONTA_A_PONTA := 120.0
# Quanto do Eclipse e da Aurora aparece, de 0 a 1: um dos dois é sempre zero.
var mal := 0.0
var bem := 0.0

# Na praça redonda (mapa 4) a base de pedra sai (Jean, 26 dez): a árvore desce até as raízes tocarem o calçamento, os
# seis braseiros ficam no chão em volta e o lote só fecha as raízes e eles.
const DESCE := 0.66
const MEIO_LOTE_SEM_BASE := 4.9
const RAIZES := 3.8
const BRASEIRO := 0.5
var sem_base := false

func criar(lugar: Vector3) -> void:
	sem_base = v.cidade.praca.raio > 0.0
	no = Modelo.criar()
	if sem_base:
		Modelo.tirar_base(no)
	Eclipse.vestir(no)
	Aurora.vestir(no)
	v.add_child(no)
	no.rotation.y = v.cidade.praca.giro
	for nome in TODOS:
		var enfeite: MeshInstance3D = no.get_node("Desejo" + nome.capitalize())
		# Cada um desbota no seu tempo.
		materiais[nome] = enfeite.material_override.duplicate()
		materiais[nome].set_shader_parameter("papel", Eclipse.DESEJOS[nome])
		enfeite.material_override = materiais[nome]
		enfeite.hide()
	Modelo.estado(no, 0.0, 0.0)
	# Os materiais são de todas as ilhas da sessão: a de antes pode ter sido largada no meio do começo.
	Modelo.brotar(INF, 0.0)
	no.hide()
	if lugar.is_finite():
		por_na_praca(lugar)

# De pé no meio da praça, com o lote dela. Partida nova: só depois de a semente ser plantada (avora.fundar).
func por_na_praca(lugar: Vector3) -> void:
	no.position = lugar + Vector3.DOWN * (DESCE if sem_base else 0.0)
	no.show()
	colocada = true
	v.fixos.append(lote())
	noite = -1.0
	refazer = true

func lote(meio := MEIO_LOTE_SEM_BASE if sem_base else MEIO_LOTE) -> Rect2:
	return Rect2(no.position.x - meio, no.position.z - meio, 2.0 * meio, 2.0 * meio)

# O lote sem a base não fecha inteiro (avora.lote_aberto): dá pra andar rente às raízes e entre os braseiros.
func lote_aberto(area: Rect2) -> bool:
	return sem_base and area.is_equal_approx(lote())

func tampa(area: Rect2, folga: float, p: Vector2) -> bool:
	if not area.grow(folga).has_point(p):
		return false
	var q := (p - Vector2(no.position.x, no.position.z)).rotated(no.rotation.y)
	return q.length() < RAIZES + folga or range(1, 7).any(func(k):
		var b: Vector3 = Modelo.PONTOS["chama_%d" % k]
		return q.distance_to(Vector2(b.x, b.z)) < BRASEIRO + folga)

# O mesmo pra um retângulo no mundo (o corpo de quem é solto ou derrubado ali).
func bate(area: Rect2) -> bool:
	var meio := Vector2(no.position.x, no.position.z)
	var toca := func(p: Vector2, raio: float) -> bool: return p.clamp(area.position, area.end).distance_to(p) < raio
	return toca.call(meio, RAIZES) or range(1, 7).any(func(k):
		var b: Vector3 = Modelo.PONTOS["chama_%d" % k]
		return toca.call(meio + Vector2(b.x, b.z).rotated(-no.rotation.y), BRASEIRO))

# A sombra da copa: até onde a mão precisa subir pra passar por cima.
func volume() -> Array:
	return [lote(MEIO_LOTE).grow(0.9), no.position.y + (10.6 if mal > 0.7 else 10.3)]

func festejar() -> void:
	if festa <= 0.0:
		v.som.tocar("carinho")
	festa = FESTA

func anoitecer(valor: float) -> void:
	if not colocada or is_equal_approx(valor, noite):
		return
	noite = valor
	Modelo.anoitecer(no, valor)
	if v.calcada:
		for parte: MeshInstance3D in v.calcada.get_children():
			parte.material_override.set_shader_parameter("noite", valor)
	for nome in materiais:
		materiais[nome].set_shader_parameter("noite", valor)
	refazer = true

# Uma vez por quadro desenhado: enfeites entrando e saindo, folhas, flores e medalhas.
func animar(dt: float) -> void:
	if not colocada:
		return
	escurecer(dt)
	var alvo := 0.0
	var mudou := refazer or festa > 0.0
	for d: Desejo in lista.values():
		var nivel := d.nivel()
		alvo = maxf(alvo, nivel)
		var tamanho := move_toward(d.tamanho, 1.0 if d.pendurado else 0.0, dt / 0.8)
		var desbotou := move_toward(d.desbote, nivel, dt / DESBOTA_EM)
		if tamanho != d.tamanho or desbotou != d.desbote or refazer:
			d.tamanho = tamanho
			d.desbote = desbotou
			var enfeite: MeshInstance3D = no.get_node("Desejo" + d.nome.capitalize())
			enfeite.visible = tamanho > 0.0
			enfeite.scale = Vector3.ONE * Modelo.ESCALA_DOS_DESEJOS * maxf(0.01, ease(tamanho, 0.4))
			materiais[d.nome].set_shader_parameter("apagado", desbotou * 0.8)
	var antes := desbote
	desbote = move_toward(desbote, alvo, dt / DESBOTA_EM)
	festa = maxf(0.0, festa - dt)
	if mudou or desbote != antes:
		Modelo.estado(no, desbote, smoothstep(0.0, 1.5, FESTA - festa) * smoothstep(0.0, 3.0, festa))
		# As fagulhas são da noite; na festa aparecem de dia também.
		var brilho := maxf(maxf(noite, 0.0), smoothstep(0.0, 3.0, festa))
		no.get_node("Fagulhas").visible = brilho > 0.01 or bem > Aurora.VAGALUMES
		Modelo.materiais["fagulha"].set_shader_parameter("noite", brilho)
	refazer = false
	var alto: bool = v.inclinacao > DE_CIMA or v.camera.global_position.distance_to(no.global_position) > DE_LONGE
	Modelo.icones(no, TODOS.filter(func(nome): return alto and lista[nome].tamanho > 0.5))

# A árvore acompanha o alinhamento sem salto: um ato pesado leva uns segundos pra aparecer nela.
func escurecer(dt: float) -> void:
	var alvo := clampf(v.deus.fracao(), -1.0, 1.0)
	if lado == alvo:
		return
	lado = move_toward(lado, alvo, 2.0 * dt / DE_PONTA_A_PONTA) if is_finite(lado) else alvo
	mal = maxf(-lado, 0.0)
	bem = maxf(lado, 0.0)
	Eclipse.escurecer(no, mal)
	Aurora.clarear(no, bem)
	Aurora.equilibrar(no, lado)
	if v.calcada:
		var piso: ShaderMaterial = v.calcada.get_node("Piso").material_override
		piso.set_shader_parameter("mal", mal)
		piso.set_shader_parameter("bem", bem)
	refazer = true
	for nome in materiais:
		materiais[nome].set_shader_parameter("mal", mal)

# --- Dica ------------------------------------------------------------------------------------------

const TEXTO := {COMIDA: "DESEJO_COMIDA", CASA: "DESEJO_CASA", CRIANCAS: "DESEJO_CRIANCAS"}

# O que a mão aponta: o nome de um desejo, "arvore" ou null.
func apontado(chao: Variant) -> Variant:
	if chao == null or not colocada:
		return null
	var olho: Vector3 = v.camera.global_position
	var melhor = null
	var menor := 1.0
	for nome in TODOS:
		if lista[nome].tamanho < 0.5:
			continue
		var alvos := [[no.to_global(Modelo.PONTOS[Modelo.DESEJOS[nome]] + Vector3.DOWN * 0.95), 0.80]]
		var icone: Node3D = no.get_node("Icone" + nome.capitalize())
		if icone.visible:
			alvos.append([icone.global_position, 0.75 * clampf(olho.distance_to(icone.global_position) / 26.0, 0.75, 2.6)])
		for a in alvos:
			# A medalha fica acima da copa, longe do chão: a linha segue depois do ponto apontado.
			var perto := Geometry3D.get_closest_point_to_segment(a[0], olho, chao)
			var d: float = perto.distance_to(a[0]) / a[1]
			if d < menor:
				menor = d
				melhor = nome
	if melhor != null:
		return melhor
	var local := no.global_transform.affine_inverse()
	# A copa, o tronco e o pé: a base de pedra ou, sem ela, as raízes.
	var pe := AABB(Vector3(-RAIZES, DESCE, -RAIZES), Vector3(2.0 * RAIZES, 0.5, 2.0 * RAIZES)) if sem_base else AABB(Vector3(-5.6, 0, -5.6), Vector3(11.2, 0.9, 11.2))
	for caixa in [AABB(Vector3(-6.3, 5.6, -6.3), Vector3(12.6, 4.3, 12.6)), AABB(Vector3(-1.6, 0, -1.6), Vector3(3.2, 6, 3.2)), pe]:
		if caixa.intersects_segment(local * olho, local * chao) != null:
			return "arvore"
	return null

# A copa ou o tronco entre a câmera e o ponto do chão. A copa é um ovo, não a caixa de `apontado`: as quinas são ar.
func na_frente(chao: Vector3) -> bool:
	if not colocada:
		return false
	var local := no.global_transform.affine_inverse()
	var olho: Vector3 = local * v.camera.global_position
	var ponto := local * chao
	if AABB(Vector3(-1.6, 0, -1.6), Vector3(3.2, 6, 3.2)).intersects_segment(olho, ponto) != null:
		return true
	var achata := Vector3(1.0 / 6.3, 1.0 / 2.6, 1.0 / 6.3)
	var meio := Vector3(0, 7.7, 0)
	return not Geometry3D.segment_intersects_sphere((olho - meio) * achata, (ponto - meio) * achata, Vector3.ZERO, 1.0).is_empty()

func dica(chao: Variant, cursor: Vector2, dt: float) -> String:
	var alvo = apontado(chao)
	return texto(alvo) if espera.pronta(alvo, cursor, dt) else ""

func texto(alvo: String) -> String:
	if alvo == "arvore":
		var nomes := TODOS.filter(func(nome): return lista[nome].pendurado).map(func(nome): return v.tr(TEXTO[nome]).to_lower())
		return v.tr("ARVORE_DICA") + "\n" + (v.tr("ARVORE_SEM_DESEJO") if nomes.is_empty() else v.tr("ARVORE_DESEJOS") % ", ".join(nomes))
	var d: Desejo = lista[alvo]
	var linhas := v.tr("DESEJO_TITULO") % v.tr(TEXTO[alvo]).to_lower() + "\n" + v.tr(TEXTO[alvo] + "_DESC")
	if d.nivel() > 0.0:
		linhas += "\n" + v.tr("DESEJO_IGNORADO")
	return linhas

# --- Save antigo: um lugar pra árvore ----------------------------------------------------------------

# O templo do save fica onde está. A árvore vai pro lugar livre mais perto da praça: primeiro sem mexer em nada; se a
# vila cresceu demais em volta, tira as árvores do mato que estiverem no lugar.
func acomodar() -> void:
	if colocada:
		return
	var centro: Vector2 = v.cidade.praca.centro
	for tirando in [false, true]:
		for anel in range(8, 64):
			var raio := anel * 1.5
			var passos := ceili(TAU * raio / 2.0)
			for i in passos:
				var q := centro + Vector2.from_angle(TAU * i / passos) * raio
				var corte = lugar_livre(q, tirando)
				if corte != null:
					plantar(corte)
					return
	push_warning("Árvore dos Desejos: nenhum lugar livre perto da praça.")

func lugar_livre(q: Vector2, tirando: bool) -> Variant:
	var c = v.construcao
	var meio = v.solo_em(Vector3(q.x, 0, q.y))
	if meio == null or meio.y < 1.3 or not c.livre(q, 0.0, false):
		return null
	var area := Rect2(q - Vector2.ONE * MEIO_LOTE, Vector2.ONE * 2.0 * MEIO_LOTE)
	if v.fixos.any(func(f: Rect2): return area.grow(1.8).intersects(f)):
		return null
	if v.campos.invade(q, 0.0, Vector2.ONE * (MEIO_LOTE + 1.0)):
		return null
	for n: Node3D in v.caixas:
		if v.e_aldeao(n) or n == v.tutu.carga or n in v.voos or not area.grow(1.5).has_point(Vector2(n.position.x, n.position.z)):
			continue
		if not tirando or n not in v.rotinas.reservas:
			return null
	var alturas := PackedFloat32Array()
	for x in range(-6, 7):
		for z in range(-6, 7):
			var p := q + Vector2(x, z)
			if not c.livre(p, 0.0, false):
				return null
			var s = v.solo_em(Vector3(p.x, 0, p.y))
			if s == null or s.y < 1.3 or s.y > 40.0:
				return null
			alturas.append(s.y)
	var medida: Dictionary = Chao.classificar(alturas, 2.0 * MEIO_LOTE)
	if medida.faixa != "leve":
		return null
	return {centro = q, giro = 0.0, meio = MEIO_LOTE, altura = medida.altura, medio = false}

func plantar(corte: Dictionary) -> void:
	var q: Vector2 = corte.centro
	var area := Rect2(q - Vector2.ONE * MEIO_LOTE, Vector2.ONE * 2.0 * MEIO_LOTE).grow(1.5)
	for n: Node3D in v.rotinas.reservas.keys():
		if area.has_point(Vector2(n.position.x, n.position.z)):
			v.remover_arvore(n)
	v.relevo.assentar(corte, false)
	v.relevo.aplainar(corte)
	colocar(Vector3(q.x, corte.altura, q.y))

func colocar(p: Vector3) -> void:
	no.position = p
	no.show()
	colocada = true
	refazer = true
	v.fixos.append(lote())
	v.rotinas.bloquear(lote())
	v.paisagem.proibir_lote(lote())

# --- Save ------------------------------------------------------------------------------------------

const NUMEROS := ["vontade", "ignorado", "pausa", "carencia", "folga"]
const LIMITE := 1.0e7

func dados() -> Dictionary:
	var d := {}
	# No mapa da árvore o lugar é sempre o mesmo.
	if colocada and v.has_node("Templo"):
		d.lugar = no.position
	for x: Desejo in lista.values():
		var um := {ativo = x.ativo, cuidando = x.cuidando, festejou = x.festejou, resolveu = x.resolveu, marca = x.marca, nascidas = x.nascidas, meta = x.meta}
		for chave in NUMEROS:
			um[chave] = x.get(chave)
		# INF não vai pro arquivo: sem o campo, nunca aconteceu.
		for chave in ["ausente", "parado"]:
			if is_finite(x.get(chave)):
				um[chave] = x.get(chave)
		d[x.nome] = um
	return d

static func valido(d: Variant) -> bool:
	if not d is Dictionary or (d.has("lugar") and not (d.lugar is Vector3 and d.lugar.is_finite())):
		return false
	for nome in TODOS:
		if not d.has(nome):
			continue
		var um = d[nome]
		if not um is Dictionary or not um.get("ativo") is bool or ["resolveu", "cuidando", "festejou"].any(func(chave): return not um.get(chave, false) is bool) or ["marca", "nascidas", "meta"].any(func(chave): return not um.get(chave) is int or um[chave] < 0):
			return false
		if NUMEROS.any(func(chave): return not um.has(chave)) or (NUMEROS + ["ausente", "parado"]).any(func(chave): return um.has(chave) and not (um[chave] is float and um[chave] >= -ENTRE_CRIANCAS and um[chave] <= LIMITE)):
			return false
	return true

func restaurar(d: Variant) -> void:
	if not d is Dictionary:
		d = {}
	if d.has("lugar") and not colocada:
		colocar(d.lugar)
	acomodar()
	for nome in TODOS:
		var x := Desejo.new(nome)
		lista[nome] = x
		if not d.has(nome):
			continue
		var um: Dictionary = d[nome]
		for chave in ["ativo", "cuidando", "festejou", "resolveu", "marca", "nascidas", "meta"] + NUMEROS + ["ausente", "parado"]:
			if um.has(chave):
				x.set(chave, um[chave])
		x.cuidando = x.cuidando and not x.ativo
		# Save de antes desta regra: abrir não solta festa por pedido que já estava sendo resolvido.
		x.festejou = um.get("festejou", x.ativo)
		x.pendurado = x.ativo
		x.tamanho = 1.0 if x.ativo else 0.0
		x.desbote = x.nivel()
	desbote = lista.values().map(func(x): return x.desbote).max()
	obras.clear()
	aberto = true
	falta = ENTRE_CONFERENCIAS
	lado = INF
	refazer = true
