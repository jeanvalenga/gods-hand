extends "res://tests/construtores_test.gd"

# A ajuda do Tutu (ideia 34, rodada 2, 29 dez): pedra pro armazém, comida pro celeiro, material até a obra e o prédio erguido com
# o Construtor avançado. Só pega o que sobrou, divide as reservas com os aldeões e não perde nem cria material.
# godot --headless --path godot --script res://tests/ajuda_tutu_test.gd [-- nome do caso ...]
const Habitos = preload("res://tutu_habitos.gd")
const Ajuda = preload("res://tutu_ajuda.gd")
const SABER := "tutu_construtor"

func executar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["familia", "pedra", "pedra_e_save", "pedra_leve", "celeiro", "feixes", "ceifa", "ceifa_com_gente", "ceifa_no_fim", "ceifa_interrompida", "ceifa_e_save", "pra_obra", "divide", "ordem", "mao", "tapa", "some", "lotado", "noite", "ergue", "predios", "sem_caminho", "se_guarda", "chamado", "outro_chama", "bandeira", "livro", "salvar", "sorteio"]:
		if pedidos.is_empty() or caso in pedidos:
			seed(31)
			print("--- ", caso)
			await call(caso)
	if falhas == 0:
		print("TUDO OK")
	quit(mini(falhas, 1))

# Ninguém da vila pega serviço, e o Tutu só sai quando o teste manda.
func ilha(gente := 6, dados := {}):
	var v = await super(gente, dados)
	parar_todos(v)
	return v

func parar_todos(v) -> void:
	for m in v.rotinas.moradores:
		m.esperar()
		m.estado = "livre"
		m.disponivel_em = INF

func passar(v, segundos: float) -> void:
	andar(v, segundos)

# Manda ele pra uma ajuda e devolve se saiu.
func mandar(v, a: String) -> bool:
	var t = v.tutu
	t.ajuda.sem_ceifar = 0.0
	var alvo = t.alvo_de(a)
	if alvo == null:
		return false
	t.vida.largar()
	t.comecar_ato(a, alvo)
	return t.ajuda.ocupado()

func perto_dele(v, d := 14.0) -> Vector3:
	var p: Vector2 = v.rotinas.plano(v.tutu.corpo.position)
	for raio in range(int(d), 40, 2):
		for i in 16:
			var q := p + Vector2.from_angle(TAU * i / 16) * raio
			var solo = v.solo_em(Vector3(q.x, 0, q.y))
			if solo != null and v.construcao.lugar_de_arvore(q) and not v.ocupado_lenha(solo) and v.rotinas.posto_acessivel(q) \
					and v.armazens.proximo(q, 9.0) == null and v.celeiros.proximo(q, 9.0) == null:
				return solo
	return Vector3.INF

func pilha(v, tipo: String, qtd: int, d := 14.0) -> MeshInstance3D:
	return v.lenha.criar(perto_dele(v, d), qtd, false, tipo)

func soma(v, tipo: String) -> int:
	return material(v)[int(tipo == "pedra")]

func comida(v) -> int:
	var n := 0
	for s in v.celeiros.locais.values():
		n += s.quantidade
	for s in v.lenha.pilhas.values():
		if s.tipo == "trigo":
			n += s.quantidade
	for c in v.campos.lista:
		n += c.feixes
	return n

# Nenhuma reserva nem vaga esquecida no nome dele.
func limpo(v) -> bool:
	var id: int = v.tutu.get_instance_id()
	var saldos: Array = v.lenha.pilhas.values() + v.celeiros.locais.values()
	for n in v.armazens.locais:
		saldos.append_array(v.armazens.locais[n].values())
	return saldos.all(func(s): return not s.reservas.has(id) and not s.entradas.has(id)) and v.tutu.carga == null and not v.tutu.ajuda.ocupado() \
		and v.lenha.pilhas.values().all(func(s): return s.limite == v.lenha.LIMITES[s.tipo])

# --------------------------------------------------------------------------------------------------------

func familia() -> void:
	seed(5)
	var h := Habitos.new()
	# As do cocô só entram no sorteio com cocô no chão, e comer gente e os milagres uma vez por dia: aqui é a hora comum.
	var todas := Habitos.ACOES.keys().filter(func(a): return not a in ["enterrar", "comer_coco", "jogar_coco", "comer_gente", "chuva", "fogo", "coco_na_porta"] and Habitos.ACOES[a].tipo != "brinquedo")
	var conta := {}
	var seguidas := 0
	var antes := false
	for i in 6000:
		var a := h.sortear(todas)
		conta[a] = conta.get(a, 0) + 1
		var foi: bool = a != "" and Habitos.ajuda(a)
		seguidas += int(foi and antes)
		antes = foi
	var ajudas := 0
	for a in conta:
		ajudas += conta[a] if a != "" and Habitos.ajuda(a) else 0
	conferir(seguidas == 0, "Nunca duas ajudas seguidas, nem de tipos diferentes")
	conferir(ajudas < 6000 * 0.30 and ajudas > 6000 * 0.18, "Quatro ajudas valem uma vaga só no sorteio (%d de 6000)" % ajudas)
	h = Habitos.new()
	conferir(not h.acoes.has("pedra") and Habitos.peso_do_tipo("ajudar", {"madeira": h.vontade("madeira")}) == 0.5, "Coleta única, com o mesmo peso")
	h.ensinar("madeira", true)
	conferir(is_equal_approx(h.vontade("madeira"), 0.65) and is_equal_approx(h.vontade("obra"), 0.55) and is_equal_approx(h.vontade("brincar"), 0.5), "Carinho na pedra: as outras ajudas sobem um pouco, e só elas")
	conferir(is_equal_approx(h.vontade("construir"), 0.5), "Construir ainda não existe: a lição não chega nele")
	h.ensinar("madeira", true, [SABER])
	conferir(is_equal_approx(h.vontade("construir"), 0.55), "Depois do Livro, chega")
	for i in 60:
		h.ensinar("madeira", false, [SABER])
	conferir(h.vontade("madeira") == 0.0 and is_equal_approx(h.vontade("obra"), Habitos.FAMILIA_ATE), "Tapa sem parar na pedra: ela zera, as outras param em %.2f" % h.vontade("obra"))
	h.ensinar("obra", false)
	conferir(h.vontade("obra") == 0.0 and h.vontade("comida") > 0.0, "Só o tapa direto zera")
	var g := Habitos.new()
	g.ensinar("madeira", true)
	var uma := g.alvo_da_indole()
	conferir(uma > 0.0 and uma < 0.2, "A família pesa na índole como uma ação só (%.2f)" % uma)

func pedra() -> void:
	var v = await ilha()
	var a := Pronta.armazem(v)
	Pronta.guardar(v, 0, 10)
	var n := pilha(v, "pedra", 14)
	var total := soma(v, "pedra")
	conferir(not v.tutu.ajuda.precisa_de_pedra(), "Com dez pedras e sem madeira, prefere madeira")
	conferir(v.tutu.alvo_de("pedra") == null, "Acabou de cair: ainda não sobrou")
	passar(v, 23.0)
	Pronta.guardar(v, 50, 10)
	conferir(v.tutu.alvo_de("madeira") == n, "Com madeira de sobra, coleta escolhe a pilha de pedra")
	conferir(mandar(v, "madeira") and v.lenha.pilhas[n].reservado == 6, "Vinte segundos sem ninguém: vai, com seis reservadas")
	conferir(andar(v, 60.0, func(): return v.tutu.ajuda.levando()), "Chega nela e pega")
	var s = v.armazens.saldo(a, "pedra")
	conferir(v.lenha.pilhas[n].quantidade == 8 and v.lenha.pilhas[v.tutu.carga].quantidade == 6 and s.a_caminho == 6 and soma(v, "pedra") == total, "Seis nas patas, oito no chão, seis vagas guardadas")
	conferir(v.armazens.total("pedra", true) == v.armazens.total("pedra") - 6 and v.lenha.pilhas[v.tutu.carga].receber(3) == 3, "O que ele leva não é de mais ninguém, e nada junta nele")
	conferir(v.tutu.ato_aberto() == "madeira" and v.tutu.estado.text.contains("Levando pedra"), "Já dá pra ensinar (%s)" % v.tutu.estado.text)
	conferir(andar(v, 90.0, func(): return not v.tutu.ajuda.ocupado()) and s.quantidade == 16 and soma(v, "pedra") == total and limpo(v), "Guardou seis, sem sobrar reserva")
	conferir(v.deus.tutu.acoes.madeira.feitas == 1 and v.tutu.estado.text.contains("Trouxe pedra"), "E conta como ato")
	await fim(v)

# Semente 93 do equilíbrio: conferir as vagas antes do primeiro passo da ilha reaberta.
func pedra_e_save() -> void:
	var v = await ilha()
	Pronta.guardar(v, 0, 29)
	pilha(v, "pedra", 5)
	passar(v, 23.0)
	conferir(mandar(v, "pedra") and andar(v, 60.0, func(): return v.tutu.ajuda.levando()), "Pegou a pedra")
	var s = v.armazens.saldo(Pronta.armazem(v), "pedra")
	conferir(s.quantidade == 29 and s.a_caminho == 5, "Cinco vagas antes de salvar")
	v = await reabrir(v)
	s = v.armazens.saldo(Pronta.armazem(v), "pedra")
	conferir(s.quantidade == 29 and s.a_caminho == 5 and s.vagas() == s.limite - 34, "As cinco vagas voltam na abertura")
	conferir(andar(v, 90.0, func(): return not v.tutu.ajuda.ocupado()) and s.quantidade == 34 and s.a_caminho == 0, "Entrega uma vez e libera a reserva")
	await fim(v)

func pedra_leve() -> void:
	var v = await ilha()
	Pronta.guardar(v, 0, 0)
	var perto: Node3D
	var onde := perto_dele(v)
	for n in v.rotinas.reservas:
		if n.scene_file_path.ends_with("/pedra.glb"):
			perto = n
	perto.position = onde
	v.rotinas.reservas[perto] = 20
	passar(v, 23.0)
	conferir(v.tutu.alvo_de("pedra") == null, "Pedra inteira ele não quebra")
	v.rotinas.reservas[perto] = 5
	passar(v, 23.0)
	conferir(mandar(v, "pedra") and v.rotinas.fonte_ocupada(perto), "A que cabe numa viagem ele leva, e o mineiro procura outra")
	conferir(andar(v, 160.0, func(): return not v.tutu.ajuda.ocupado()) and v.armazens.total("pedra") == 5 and perto not in v.rotinas.reservas and limpo(v), "Levou as cinco e ela saiu do lugar")
	await fim(v)

func celeiro() -> void:
	var v = await ilha()
	var c := Pronta.celeiro(v)
	v.celeiros.locais[c].quantidade = 100
	var n := pilha(v, "trigo", 20)
	var total := comida(v)
	passar(v, 23.0)
	conferir(mandar(v, "comida") and andar(v, 60.0, func(): return v.tutu.ajuda.levando()), "Vai na comida do chão")
	conferir(v.lenha.pilhas[v.tutu.carga].quantidade == 12 and v.lenha.pilhas[n].quantidade == 8 and v.celeiros.total() == 100 and comida(v) == total, "Leva doze; nas patas ainda não é do celeiro")
	conferir(andar(v, 90.0, func(): return not v.tutu.ajuda.ocupado()) and v.celeiros.saldo(c).quantidade == 112 and comida(v) == total and limpo(v), "Guardou no celeiro")
	v.celeiros.locais[c].quantidade = 495
	v.tutu.recente = 0.0
	conferir(mandar(v, "comida") and andar(v, 150.0, func(): return not v.tutu.ajuda.ocupado()) and v.celeiros.saldo(c).quantidade == 500 and v.lenha.pilhas[n].quantidade == 3 and limpo(v), "Quase cheio: leva só o que cabe")
	conferir(v.tutu.alvo_de("comida") == null, "Cheio: não há o que fazer")
	await fim(v)

func campo(v):
	var o := obra(v, "Campo")
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	v.campos.atualizar(0.0)
	var c = v.campos.de(o.modelo)
	v.campos.mudar(c, v.campos.DOURADO)
	return c

# Campo no preparo, com o que sobrou da ceifa em feixes.
func feixes() -> void:
	var v = await ilha()
	var c = campo(v)
	v.campos.mudar(c, v.campos.PREPARO)
	c.feixes = 9
	v.campos.mostrar(c)
	var total := comida(v)
	var m = v.rotinas.moradores[0]
	m.campo = c
	passar(v, 23.0)
	conferir(v.tutu.alvo_de("comida") == null, "Com agricultor no campo, o feixe é dele")
	parar_todos(v)
	passar(v, 23.0)
	conferir(mandar(v, "comida") and andar(v, 150.0, func(): return not v.tutu.ajuda.ocupado()), "Sem ninguém, ele leva o que já foi ceifado")
	conferir(c.feixes == 0 and comida(v) == total and v.celeiros.total() == total and limpo(v), "Tudo no celeiro")
	await fim(v)

# O trigo todo: o de `comida`, o que está em pé maduro e o que os agricultores levam.
func trigo(v) -> int:
	var n := comida(v)
	for c in v.campos.lista:
		if c.estagio == v.campos.DOURADO:
			n += v.campos.comida_da_safra(c.area()) - c.ceifado
	for m in v.rotinas.moradores:
		n += m.trigo
	return n

func ceifa() -> void:
	var v = await ilha()
	var c = campo(v)
	var total := trigo(v)
	var antes: int = v.celeiros.total()
	conferir(mandar(v, "comida") and v.tutu.ajuda.tarefa.fonte == c.no, "Campo maduro sem ninguém: vai na hora, sem esperar os vinte segundos")
	conferir(andar(v, 60.0, func(): return v.tutu.ajuda.ceifando()) and c.contem(v.rotinas.plano(v.tutu.corpo.position), 1.5), "Chega na beira do trigo")
	conferir(v.tutu.ato_aberto() == "comida", "Já dá pra ensinar")
	var t0: float = v.rotinas.relogio
	passar(v, 4.0)
	var leva: int = v.lenha.pilhas[v.tutu.carga].quantidade if v.tutu.carga else 0
	conferir(leva > 0 and leva < 12 and c.ceifado == leva and c.feixes == 0 and trigo(v) == total and v.tutu.animacao.mostrada == Ajuda.POSE_DA_CEIFA and v.tutu.estado.text.contains("Ajudando na colheita"), "O monte cresce com o corte (%d), sem virar feixe" % leva)
	conferir(andar(v, 30.0, func(): return v.tutu.ajuda.levando()) and v.lenha.pilhas[v.tutu.carga].quantidade == 12 and c.ceifado == 12, "Doze, em %.1f s" % (v.rotinas.relogio - t0))
	conferir(andar(v, 90.0, func(): return not v.tutu.ajuda.ocupado()) and v.celeiros.total() == antes + 12 and trigo(v) == total and limpo(v), "E guarda no celeiro")
	conferir(v.deus.tutu.acoes.comida.feitas == 1 and v.tutu.estado.text.contains("Ajudou na colheita") and c.estagio == v.campos.DOURADO, "Conta como ato, e o resto do campo fica em pé")
	conferir(v.tutu.alvo_de("comida") == null and v.tutu.ajuda.sem_ceifar > 100.0, "E não volta logo pra outra ceifa: o camponês continua fazendo falta")
	# Feixes largados num campo ainda maduro: leva eles e completa ceifando.
	v.tutu.recente = 0.0
	c.trabalho = v.campos.trabalho_total(c) * 0.6
	v.campos.contar_ceifado(c)
	var tinha: int = c.feixes
	total = trigo(v)
	conferir(tinha > 0 and tinha < 12 and mandar(v, "comida") and andar(v, 120.0, func(): return not v.tutu.ajuda.ocupado()) and c.feixes == 0 and v.celeiros.total() == antes + 24 and trigo(v) == total and limpo(v), "Com %d em feixes no chão, leva eles e ceifa o que falta pra doze" % tinha)
	# A noite para o corte.
	v.tutu.recente = 0.0
	v.campos.mudar(c, v.campos.DOURADO)
	total = trigo(v)
	conferir(mandar(v, "comida") and andar(v, 60.0, func(): return v.tutu.ajuda.ceifando()), "De novo")
	passar(v, 3.0)
	v.rotinas.noite = true
	v.tutu.ajuda.cuidar(0.05)
	conferir(v.tutu.ajuda.levando() and v.tutu.ajuda.tarefa.qtd < 12 and v.celeiros.locais.values().any(func(s): return s.a_caminho == v.tutu.ajuda.tarefa.qtd) and trigo(v) == total, "Anoiteceu: leva o que já cortou, e devolve a vaga que não vai usar")
	conferir(v.tutu.alvo_de("comida") == null, "E de noite não sai pra colher")
	await fim(v)

# Agricultores ceifando o mesmo campo: cada unidade vai pra um só.
func ceifa_com_gente() -> void:
	var v = await ilha(8)
	Pronta.guardar(v, 20, 20)
	var c = campo(v)
	var total := trigo(v)
	for m in v.rotinas.moradores:
		m.disponivel_em = 0.0
	for i in 4:
		v.oficios.dar(v.rotinas.moradores[i], "agricultor")
	conferir(andar(v, 90.0, func(): return v.rotinas.moradores.any(func(m): return m.estado == "lavrar")), "Tem agricultor ceifando")
	v.tutu.recente = 0.0
	v.tutu.ajuda.desistir()
	v.deus.tutu.passado = ""
	conferir(mandar(v, "comida"), "Com gente no campo, ele vai do mesmo jeito")
	var certo := true
	var juntos := false
	for i in 1600:
		v._physics_process(DT)
		certo = certo and trigo(v) == total
		juntos = juntos or (v.tutu.ajuda.ceifando() and v.rotinas.moradores.any(func(m): return m.estado == "lavrar" and m.campo == c))
		if c.estagio != v.campos.DOURADO and not v.tutu.ajuda.ocupado():
			break
	conferir(juntos and certo, "Ceifam lado a lado, e a conta fecha em todos os passos")
	conferir(v.deus.tutu.acoes.comida.feitas >= 1 and limpo(v), "Ele levou a parte dele")
	await fim(v)

func ceifa_no_fim() -> void:
	var v = await ilha()
	var c = campo(v)
	var total := trigo(v)
	var antes: int = v.celeiros.total()
	c.trabalho = v.campos.trabalho_total(c) * 0.85
	v.campos.contar_ceifado(c, false)
	total = trigo(v)
	var resto: int = v.campos.comida_da_safra(c.area()) - c.ceifado
	var m = v.rotinas.moradores[0]
	m.campo = c
	if resto - 3 < 3:
		c.trabalho = v.campos.trabalho_total(c) * 0.75
		v.campos.contar_ceifado(c, false)
		total = trigo(v)
		resto = v.campos.comida_da_safra(c.area()) - c.ceifado
	conferir(resto < 15 and mandar(v, "comida") and v.tutu.ajuda.tarefa.qtd == mini(12, resto - 3), "Campo quase colhido e um camponês nele: de %d em pé, ele vai buscar todos menos três" % resto)
	conferir(andar(v, 120.0, func(): return not v.tutu.ajuda.ocupado()) and c.estagio == v.campos.DOURADO and v.tutu.ajuda.em_pe(c) == 3 and v.celeiros.total() == antes + resto - 3 and trigo(v) == total and limpo(v), "Os três últimos ficam em pé pro camponês")
	# O camponês chega com ele já ceifando: também para nos três.
	parar_todos(v)
	v.tutu.recente = 0.0
	c.trabalho = v.campos.trabalho_total(c) * 0.75
	v.campos.contar_ceifado(c, false)
	total = trigo(v)
	conferir(mandar(v, "comida") and andar(v, 60.0, func(): return v.tutu.ajuda.ceifando()), "Campo vazio: vai pro que falta")
	m.campo = c
	conferir(andar(v, 120.0, func(): return not v.tutu.ajuda.ocupado()) and v.tutu.ajuda.em_pe(c) == 3 and trigo(v) == total and limpo(v), "Camponês chegou no meio da ceifa: os três últimos são dele")
	parar_todos(v)
	antes = v.celeiros.total()
	v.tutu.recente = 0.0
	conferir(mandar(v, "comida") and andar(v, 120.0, func(): return not v.tutu.ajuda.ocupado()) and c.estagio == v.campos.PREPARO and v.celeiros.total() == antes + 3 and trigo(v) == total and limpo(v), "Sem ninguém, ele termina o campo, que já fica pronto pro preparo")
	v.campos.mudar(c, v.campos.DOURADO)
	v.tutu.recente = 0.0
	v.tutu.ajuda.sem_ceifar = 0.0
	var de: float = v.tutu.ajuda.longe(c.no)
	conferir(de < Ajuda.ALCANCE and v.tutu.alvo_de("comida") == c.no, "Maduro e inteiro também serve")
	# Quase nada em pé, com gente lá: fica pra eles.
	c.trabalho = v.campos.trabalho_total(c) * 0.97
	v.campos.contar_ceifado(c, false)
	m.campo = c
	conferir(v.tutu.alvo_de("comida") == null, "Só um feixe em pé com camponês ali: deixa pra ele")
	m.campo = null
	conferir(v.tutu.alvo_de("comida") == c.no, "Sem ninguém, ele termina")
	# Os agricultores acabam antes de ele chegar.
	conferir(mandar(v, "comida"), "Saiu")
	v.campos.mudar(c, v.campos.PREPARO)
	passar(v, 1.0)
	conferir(limpo(v) and v.deus.tutu.acoes.comida.feitas == 3, "Acabaram antes dele: desiste, e não conta")
	await fim(v)

func ceifa_interrompida() -> void:
	for qual in ["tapa", "tapa_cedo", "chamar", "campo", "acabou", "celeiro", "cheio", "encheu", "obra_em_cima"]:
		var v = await ilha()
		var c = campo(v)
		var total := trigo(v)
		var s = v.celeiros.locais.values()[0]
		var perdeu := 0
		if qual == "cheio":
			total += s.limite - 5 - s.quantidade
			s.quantidade = s.limite - 5
		conferir(mandar(v, "comida"), qual + ": saiu")
		if qual == "encheu":
			total += s.limite - s.quantidade
			s.quantidade = s.limite
			conferir(andar(v, 60.0, func(): return not v.tutu.ajuda.ocupado()) and c.ceifado == 0 and trigo(v) == total and limpo(v) and v.tutu.alvo_de("comida") == null, "Celeiro encheu no caminho: nem corta")
			await fim(v)
			continue
		conferir(andar(v, 60.0, func(): return v.tutu.ajuda.ceifando()), "Ceifando")
		if qual != "tapa_cedo":
			passar(v, 4.0)
		var leva: int = v.tutu.ajuda.tarefa.qtd
		conferir((leva > 0) == (qual != "tapa_cedo"), "Com %d" % leva)
		match qual:
			"tapa", "tapa_cedo":
				v.tutu.ensinar(false)
				conferir(v.deus.tutu.acoes.comida.rumo == -1 and limpo(v) and v.tutu.animacao.pose != Ajuda.POSE_DA_CEIFA, "Tapa: larga na hora, e aprende")
				passar(v, 5.0)
				# O campo de 7 m fica mais perto do celeiro: o que cai ao alcance dele já entra.
				var guardou: int = s.quantidade - 60
				var no_chao: int = v.lenha.pilhas.values().reduce(func(t, p): return t + (p.quantidade if p.tipo == "trigo" else 0), 0)
				conferir(c.ceifado == leva and v.voos.is_empty() and no_chao + guardou == leva, "O que cortou fica no chão, ou no celeiro se cair do lado dele (%d e %d)" % [no_chao, guardou])
			"chamar":
				v.tutu.chamar_tutu()
				conferir(limpo(v) and v.tutu.seguir > 0 and v.tutu.animacao.pose != Ajuda.POSE_DA_CEIFA, "Chamado: larga e vem")
			"campo":
				# O trigo em pé vai embora com o campo; o cortado, não.
				perdeu = v.campos.comida_da_safra(c.area()) - c.ceifado
				v.construcao.demolicao.demolir({predio = c.no, obra = v.construcao.demolicao.obra_de(c.no)})
			"acabou":
				# A mão do jogador colhe o resto.
				perdeu = v.campos.ceifar_com_a_mao(c, 60.0, 99)
				conferir(c.estagio == v.campos.PREPARO, "A mão terminou o campo")
			"celeiro":
				var n: Node3D = v.celeiros.locais.keys()[0]
				v.construcao.demolicao.demolir({predio = n, obra = v.construcao.demolicao.obra_de(n)})
		conferir(andar(v, 120.0, func(): return not v.tutu.ajuda.ocupado()) and limpo(v), "Resolve sozinho")
		passar(v, 6.0)
		conferir(trigo(v) == total - perdeu, "Nada some nem dobra (%d, era %d)" % [trigo(v), total - perdeu])
		if qual in ["campo", "acabou"]:
			conferir(v.celeiros.total() >= leva and v.deus.tutu.acoes.comida.feitas == 1, "E o que ele tinha cortado chega no celeiro")
		if qual == "cheio":
			conferir(s.quantidade == s.limite and c.ceifado == 5, "Cinco vagas: ceifa só cinco")
		await fim(v)

func ceifa_e_save() -> void:
	for qual in ["andando", "pausa", "comeco", "campo_demolido"]:
		var v = await ilha()
		var c = campo(v)
		conferir(mandar(v, "comida") and andar(v, 60.0, func(): return v.tutu.ajuda.ceifando()), qual + ": ceifando")
		if qual != "comeco":
			passar(v, 4.0)
		if qual == "pausa":
			# Com o jogo parado ele não anda, e o save grava assim mesmo.
			passar(v, 0.0)
		if qual == "campo_demolido":
			v.construcao.demolicao.demolir({predio = c.no, obra = v.construcao.demolicao.obra_de(c.no)})
		var leva: int = v.tutu.ajuda.tarefa.qtd
		var total := trigo(v)
		v = await reabrir(v)
		conferir(trigo(v) == total and v.tutu.ajuda.levando() == (leva > 0) and (leva == 0 or v.lenha.pilhas[v.tutu.carga].quantidade == leva), "Reabre já levando os %d, com a conta certa" % leva)
		conferir(andar(v, 120.0, func(): return not v.tutu.ajuda.ocupado()) and trigo(v) == total and limpo(v), "E termina")
		await fim(v)

func pra_obra() -> void:
	var v = await ilha()
	Pronta.guardar(v, 30, 30)
	var o := obra(v)
	var soma_antes := [soma(v, "madeira"), soma(v, "pedra")]
	conferir(v.tutu.alvo_de("obra") == null, "Obra nova: os aldeões têm a vez")
	passar(v, 26.0)
	conferir(mandar(v, "obra"), "Vinte segundos sem ninguém buscar: ele vai")
	var tipo: String = v.tutu.ajuda.tarefa.tipo
	var qtd: int = v.tutu.ajuda.tarefa.qtd
	conferir(qtd == mini(Ajuda.CARGA[tipo], o.custo[tipo]) and v.suprimentos.falta(o, tipo, []) == o.custo[tipo] - qtd and v.armazens.saldo(Pronta.armazem(v), tipo).reservado == qtd, "O que ele vai buscar já conta pra obra e fica reservado no armazém (%d de %s)" % [qtd, tipo])
	conferir(andar(v, 60.0, func(): return v.tutu.ajuda.levando()) and [soma(v, "madeira"), soma(v, "pedra")] == soma_antes, "Pegou no armazém sem perder nada")
	conferir(andar(v, 90.0, func(): return not v.tutu.ajuda.ocupado()) and o.entregue[tipo] == qtd and [soma(v, "madeira"), soma(v, "pedra")] == soma_antes and limpo(v), "Entregou na obra %s de %s" % [o.entregue, o.custo])
	conferir(v.deus.tutu.acoes.obra.feitas == 1, "E conta como ato")
	await fim(v)

# Com a vila trabalhando junto: ninguém leva a mais e nada some.
func divide() -> void:
	var v = await ilha(8)
	Pronta.guardar(v, 60, 40)
	var obras := [obra(v), obra(v, "Casa", 24), obra(v, "Armazém", 34)]
	obras = obras.filter(func(o): return not o.is_empty())
	var antes := [soma(v, "madeira"), soma(v, "pedra")]
	oficios(v, 2)
	v.oficios.dar(v.rotinas.moradores[2], "")
	var certo := true
	var foram := 0
	for i in 2400:
		v._physics_process(DT)
		if i % 40 == 0 and not v.tutu.ajuda.ocupado():
			v.tutu.recente = 0.0
			for k in v.tutu.ajuda.desde:
				v.tutu.ajuda.desde[k] = -INF
			foram += int(mandar(v, "obra"))
		certo = certo and [soma(v, "madeira"), soma(v, "pedra")] == antes
		for o in obras:
			for tipo in o.custo:
				var vindo: int = v.tutu.ajuda.trazendo(o, tipo)
				for m in v.rotinas.moradores:
					if is_same(m.obra, o) and m.frete.get("tipo", "") == tipo:
						vindo += m.frete.qtd
				certo = certo and o.entregue[tipo] + vindo <= o.custo[tipo]
	conferir(foram >= 3 and certo, "Ele e os aldeões nas mesmas obras: nunca passa do que falta, e nada some (%d viagens dele)" % foram)
	conferir(obras.all(func(o): return o.entregue == o.custo), "E tudo chega")
	await fim(v)

func ordem() -> void:
	var v = await ilha()
	var c = v.construcao
	Pronta.guardar(v, 4, 0)
	var a := obra(v)
	var b := obra(v, "Casa", 24)
	passar(v, 26.0)
	conferir(is_same(v.tutu.ajuda.material_pra_obra().get("obra", {}), a), "A mais antiga primeiro")
	Pronta.guardar(v, 4, 0)
	a.entregue.madeira = 2
	conferir(is_same(v.tutu.ajuda.material_pra_obra().get("obra", {}), a), "Pouca madeira: não vai pra de trás")
	c.priorizar(b)
	v.suprimentos.guardar_pra_prioridade()
	conferir(is_same(v.tutu.ajuda.material_pra_obra().get("obra", {}), b), "Com a bandeira, a escolhida")
	c.priorizar({})
	var r = v.lenha.criar(perto_dele(v), 12, false, "madeira")
	var f: Dictionary = v.tutu.ajuda.fonte_de(a, "madeira", 8)
	conferir(f.fonte == r and f.qtd == 8, "Prefere a pilha que enche a viagem")
	await fim(v)

# A mão entrega na obra o que ele só tinha reservado; e completa a obra com ele já carregado.
func mao() -> void:
	var v = await ilha()
	Pronta.guardar(v, 30, 30)
	var o := obra(v, "Armazém")
	var antes := [soma(v, "madeira"), soma(v, "pedra")]
	passar(v, 26.0)
	conferir(mandar(v, "obra"), "Saiu pra buscar")
	var tipo: String = v.tutu.ajuda.tarefa.tipo
	v.segurado = v.lenha.criar(o.alvo + Vector3.UP * 3, 16, false, tipo)
	v.na_mao = true
	conferir(v.suprimentos.entregar_da_mao(o.alvo) and o.entregue[tipo] == o.custo[tipo] and limpo(v), "A mão passa na frente e ele desiste")
	antes[int(tipo == "pedra")] += 16
	v.segurado = null
	v.na_mao = false
	conferir([soma(v, "madeira"), soma(v, "pedra")] == antes, "Nada some")
	passar(v, 23.0)
	conferir(mandar(v, "obra") and andar(v, 60.0, func(): return v.tutu.ajuda.levando()), "Pega o outro material")
	o.entregue = o.custo.duplicate()
	antes = [soma(v, "madeira"), soma(v, "pedra")]
	conferir(andar(v, 100.0, func(): return not v.tutu.ajuda.ocupado()) and [soma(v, "madeira"), soma(v, "pedra")] == antes and o.entregue == o.custo and limpo(v), "Obra completa no meio do caminho: devolve pro armazém")
	conferir(v.deus.tutu.acoes.obra.feitas == 0, "E isso não conta como ajuda na obra")
	await fim(v)

func tapa() -> void:
	var v = await ilha()
	Pronta.guardar(v, 0, 10)
	pilha(v, "pedra", 6)
	var total := soma(v, "pedra")
	var h = v.deus.tutu
	passar(v, 23.0)
	conferir(mandar(v, "pedra"), "Saiu")
	v.tutu.ensinar(false)
	conferir(limpo(v) and h.acoes.madeira.rumo == 0, "Tapa no caminho: desiste, sem lição, porque não fez nada")
	conferir(mandar(v, "pedra") and andar(v, 60.0, func(): return v.tutu.ajuda.levando()), "Pegou")
	v.tutu.ensinar(true)
	conferir(v.tutu.ajuda.levando() and h.vontade("madeira") > 0.6, "Carinho com ele carregado ensina e ele segue")
	v.tutu.ensinar(false)
	conferir(v.tutu.carga == null and limpo(v) and h.vontade("madeira") > 0.6, "Tapa depois: larga a carga, e a lição continua uma só")
	passar(v, 5.0)
	conferir(soma(v, "pedra") == total and v.lenha.pilhas.size() > 0 and v.voos.is_empty(), "A pedra ficou no chão, inteira")
	passar(v, 23.0)
	conferir(mandar(v, "pedra") and andar(v, 60.0, func(): return v.tutu.ajuda.levando()), "E dá pra pegar de novo")
	v.tutu.chamar_tutu()
	conferir(limpo(v) and v.tutu.seguir > 0, "Chamado: larga e vem")
	passar(v, 5.0)
	conferir(soma(v, "pedra") == total, "Sem perder nada")
	await fim(v)

# O destino some com ele carregado.
func some() -> void:
	for qual in ["obra", "reforma", "fonte", "armazem"]:
		var v = await ilha()
		var c = v.construcao
		Pronta.guardar(v, 30, 30)
		var o := {}
		if qual == "reforma":
			c.reformar(c.casas_em_ordem()[1], "confortavel")
			o = c.obras.back()
		else:
			o = obra(v)
		passar(v, 26.0)
		if qual == "armazem":
			pilha(v, "pedra", 6)
			passar(v, 23.0)
		conferir(mandar(v, "pedra" if qual == "armazem" else "obra"), qual + ": saiu")
		if qual != "fonte":
			conferir(andar(v, 60.0, func(): return v.tutu.ajuda.levando()), "Pegou")
		var alvo: Dictionary
		if qual in ["armazem", "fonte"]:
			alvo = {predio = Pronta.armazem(v), obra = c.demolicao.obra_de(Pronta.armazem(v))}
		elif qual == "reforma":
			alvo = {predio = o.modelo, obra = c.demolicao.obra_de(o.modelo)}
		else:
			alvo = {obra = o}
		var levava: int = v.lenha.pilhas[v.tutu.carga].quantidade if v.tutu.carga else 0
		var tipo: String = v.tutu.ajuda.tarefa.tipo
		c.demolicao.demolir(alvo)
		var logo: int = v.armazens.total(tipo)
		conferir(andar(v, 120.0, func(): return not v.tutu.ajuda.ocupado()), "Resolve sozinho")
		passar(v, 6.0)
		conferir(limpo(v) and v.armazens.total(tipo) >= logo and v.armazens.total(tipo) >= levava and v.deus.tutu.acoes.obra.feitas == 0, "Demolido no meio: nada some, nada fica reservado, e não conta como ato")
		await fim(v)

func lotado() -> void:
	var v = await ilha()
	var s = v.armazens.saldo(Pronta.armazem(v), "pedra")
	Pronta.guardar(v, 0, 48)
	pilha(v, "pedra", 10)
	var total := soma(v, "pedra")
	passar(v, 23.0)
	conferir(mandar(v, "pedra") and v.tutu.ajuda.tarefa.qtd == 2, "Duas vagas: vai buscar duas")
	s.quantidade += 2
	conferir(andar(v, 90.0, func(): return not v.tutu.ajuda.ocupado()) and limpo(v) and soma(v, "pedra") == total + 2 and v.tutu.alvo_de("pedra") == null, "Encheu antes de ele pegar: deixa lá e descansa")
	v.tutu.ajuda.descanso = 0.0
	s.quantidade = 44
	total = soma(v, "pedra")
	conferir(mandar(v, "pedra") and andar(v, 90.0, func(): return v.tutu.ajuda.levando()), "Abriu vaga: pega")
	s.quantidade = 50
	conferir(andar(v, 90.0, func(): return not v.tutu.ajuda.ocupado()) and soma(v, "pedra") == total + 6, "Encheu na chegada: o resto fica no pátio")
	await fim(v)

func noite() -> void:
	var v = await ilha()
	Pronta.guardar(v, 0, 0)
	pilha(v, "pedra", 6)
	passar(v, 23.0)
	conferir(v.tutu.alvo_de("pedra") != null, "De dia, sim")
	v.rotinas.noite = true
	conferir(v.tutu.alvo_de("pedra") == null, "De noite, não")
	v.tutu.ajuda.vigiar(3.0)
	conferir(v.tutu.ajuda.desde.is_empty(), "E a noite não conta como serviço esquecido")
	await fim(v)

func aprender(v) -> void:
	v.deus.conhecimentos.append(SABER)

func ergue() -> void:
	var v = await ilha()
	var c = v.construcao
	Pronta.guardar(v, 0, 0)
	v.tutu.ajuda.olhada = INF
	var o := obra(v)
	passar(v, 6.0)
	o.entregue = o.custo.duplicate()
	conferir(v.tutu.alvo_de("construir") == null, "Sem o Livro, não")
	aprender(v)
	o.entregue.madeira -= 1
	conferir(v.tutu.alvo_de("construir") == null, "Faltando uma madeira, não")
	o.entregue.madeira += 1
	conferir(mandar(v, "construir") and andar(v, 60.0, func(): return v.tutu.ajuda.erguendo()), "Com tudo lá, vai")
	var de: float = o.feito
	passar(v, 2.0)
	conferir(is_equal_approx(o.feito - de, 12.0) and v.tutu.animacao.mostrada == "construir" and v.tutu.estado.text.contains("Construindo"), "Dois segundos dele valem doze de um construtor (%.1f)" % (o.feito - de))
	v.tutu.ensinar(true)
	conferir(v.tutu.ajuda.erguendo() and v.deus.tutu.vontade("construir") > 0.6, "Carinho ensina e ele continua")
	var t0: float = v.rotinas.relogio
	conferir(andar(v, 20.0, func(): return not v.tutu.ajuda.ocupado()) and o.modelo in c.prontos and v.rotinas.relogio - t0 < 8.0, "Pronta em mais %.1f s" % (v.rotinas.relogio - t0))
	conferir(v.deus.tutu.acoes.construir.feitas == 1 and v.tutu.vida.fazendo == "pensar" and limpo(v), "Senta e olha pra mão")
	# Tapa no meio e obra demolida no meio.
	var b := obra(v)
	passar(v, 6.0)
	b.entregue = b.custo.duplicate()
	v.tutu.vida.largar()
	conferir(mandar(v, "construir") and andar(v, 60.0, func(): return v.tutu.ajuda.erguendo()), "Outra casa")
	passar(v, 1.0)
	v.tutu.ensinar(false)
	var parou: float = b.feito
	passar(v, 2.0)
	conferir(limpo(v) and b.feito == parou and b in c.obras and v.deus.tutu.acoes.construir.rumo == -1, "Tapa: para na hora, e a casa fica como está")
	conferir(mandar(v, "construir") and andar(v, 60.0, func(): return v.tutu.ajuda.erguendo()), "Volta")
	c.demolicao.demolir({obra = b})
	passar(v, 1.0)
	conferir(limpo(v) and v.deus.tutu.acoes.construir.feitas == 1, "Demolida no meio: não conta")
	# Reforma, de casa ou de armazém.
	c.reformar(c.casas_em_ordem()[1], "confortavel")
	var r: Dictionary = c.obras.back()
	passar(v, 6.0)
	r.entregue = r.custo.duplicate()
	conferir(mandar(v, "construir") and andar(v, 90.0, func(): return not v.tutu.ajuda.ocupado()) and r.modelo.get_meta("nivel", "") == "confortavel", "Casa em reforma também")
	c.reformar(Pronta.armazem(v), "armazem_2")
	r = c.obras.back()
	r.entregue = r.custo.duplicate()
	passar(v, 6.0)
	v.tutu.vida.largar()
	conferir(mandar(v, "construir") and andar(v, 120.0, func(): return not v.tutu.ajuda.ocupado()) and r.modelo.get_meta("nivel", "") == "armazem_2" and limpo(v), "Armazém também")
	await fim(v)

# Todo prédio do menu, com ele de verdade indo até lá; de graça, no meio de um save, e a Pedreira em reforma.
func predios() -> void:
	var v = await ilha()
	var c = v.construcao
	aprender(v)
	v.deus.conhecimentos.append_array(v.essencia.CONHECIMENTOS.keys().filter(func(k): return k != SABER))
	v.tutu.ajuda.olhada = INF
	for tipo in c.fichas:
		var o := obra(v, tipo, 20)
		if o.is_empty():
			# Um por vila: já há um de pé.
			var de_pe: Array = c.prontos.keys().filter(func(n): return c.prontos[n] == tipo)
			if c.fichas[tipo].unico and not de_pe.is_empty():
				c.demolicao.demolir({predio = de_pe[0], obra = c.demolicao.obra_de(de_pe[0])})
				passar(v, 15.0)
				o = obra(v, tipo, 20)
		conferir(not o.is_empty(), "Cabe na ilha: " + tipo)
		if o.is_empty():
			continue
		o.entregue = o.custo.duplicate()
		passar(v, 6.0)
		v.tutu.vida.largar()
		if tipo == "Campo":
			conferir(v.tutu.alvo_de("construir") == null, "Campo, não")
			c.demolicao.demolir({obra = o})
			continue
		# Perto dele: a ida longa é da rota, e não daqui.
		var p: Vector2 = v.rotinas.ponto_livre(v.rotinas.plano(o.alvo), c.fichas[tipo].raio_mundo() + 8.0) if v.rotinas.has_method("ponto_livre") else Vector2.INF
		if p == Vector2.INF:
			p = v.rotinas.plano(o.alvo) + Vector2.from_angle(0.4) * (c.fichas[tipo].raio_mundo() * 1.5 + 8.0)
		v.tutu.por_em(Vector2(v.rotinas.perto(p, 0, v.tutu.mapa)), 0.0)
		conferir(mandar(v, "construir") and is_same(v.tutu.ajuda.tarefa.obra, o), "Vai: " + tipo)
		conferir(andar(v, 60.0, func(): return v.tutu.ajuda.erguendo()), "Chega")
		if tipo in ["Templo", "Pedreira"]:
			passar(v, 1.0)
			var feito: float = o.feito
			v = await reabrir(v)
			c = v.construcao
			v.tutu.ajuda.olhada = INF
			o = c.obras.back()
			conferir(o.tipo == tipo and is_equal_approx(o.feito, feito) and v.tutu.ajuda.ocupado() and is_same(v.tutu.ajuda.tarefa.obra, o), "O save abre com ele na mesma obra")
		var n: Node3D = o.modelo
		conferir(andar(v, 90.0, func(): return not v.tutu.ajuda.ocupado()) and c.prontos.get(n, "") == tipo and limpo(v), "Pronto: " + tipo)
	var pedreira: Node3D = c.prontos.keys().filter(func(n): return c.prontos[n] == "Pedreira")[0]
	c.reformar(pedreira, "pedreira_2")
	var r: Dictionary = c.obras.back()
	r.entregue = r.custo.duplicate()
	passar(v, 6.0)
	v.tutu.vida.largar()
	conferir(mandar(v, "construir") and andar(v, 150.0, func(): return not v.tutu.ajuda.ocupado()) and pedreira.get_meta("nivel", "") == "pedreira_2" and limpo(v), "Pedreira em reforma")
	# Estrada nunca.
	c.obras.clear()
	conferir(not v.tutu.ajuda.pronta_pra_erguer({tipo = "Estrada"}), "Estrada, não")
	await fim(v)

# Obra pronta pra erguer onde ele não chega: tenta uma vez, vai na outra e só volta a tentar depois.
func sem_caminho() -> void:
	var v = await ilha()
	aprender(v)
	Pronta.guardar(v, 0, 0)
	var a = v.tutu.ajuda
	a.olhada = INF
	var o := obra(v)
	var b := obra(v, "Armazém", 24)
	passar(v, 6.0)
	for x in [o, b]:
		x.entregue = x.custo.duplicate()
	var perto: Dictionary = a.obra_pra_erguer().obra
	a.tarefa = {acao = "construir", obra = perto}
	a.nao_chegou()
	a.tarefa = {}
	conferir(is_same(a.obra_pra_erguer().obra, b if is_same(perto, o) else o), "Vai na outra")
	passar(v, a.DESCANSO + 1.0)
	conferir(is_same(a.obra_pra_erguer().obra, perto), "Depois tenta de novo")
	await fim(v)

# Prédio grande esperando material não prende a ajuda dele; sem nada mais pra buscar, sim, até chamar.
func se_guarda() -> void:
	var v = await ilha()
	aprender(v)
	Pronta.guardar(v, 0, 0)
	var a = v.tutu.ajuda
	a.olhada = INF
	v.tutu.por_em(v.rotinas.plano(Pronta.armazem(v).position) + Vector2(10, 0), 0.0)
	var o := obra(v, "Templo", 24)
	conferir(not a.espera_obra(), "Templo sem material: segue ajudando no resto")
	o.entregue = o.custo.duplicate()
	o.entregue.madeira -= 1
	conferir(not a.espera_obra(), "Falta uma madeira que ninguém traz: também")
	o.entregue.madeira += 1
	conferir(a.espera_obra(), "Com tudo lá, se guarda pra ele")
	a.chamaram[Ajuda.chave(o, Ajuda.ERGUER)] = true
	conferir(not a.espera_obra(), "Já chamou e ele não quis: volta pro resto")
	await fim(v)

func chamado() -> void:
	var foi := 0
	var v = await ilha()
	aprender(v)
	Pronta.guardar(v, 0, 0)
	var o := obra(v)
	passar(v, 6.0)
	var h = v.deus.tutu
	o.entregue = o.custo.duplicate()
	for i in 5:
		v.tutu.ajuda.ouvir_o_chamado()
	conferir(not v.tutu.ajuda.ocupado() and v.tutu.ajuda.chamaram.is_empty(), "Acabou de ajudar: não vai agora, e a casa ainda pode chamar")
	for i in 300:
		h.passado = ""
		v.tutu.ajuda.chamaram = {}
		v.tutu.ajuda.ouvir_o_chamado()
		foi += int(v.tutu.ajuda.ocupado())
		if i == 0:
			var primeira: bool = v.tutu.ajuda.ocupado()
			v.tutu.ajuda.desistir()
			h.passado = ""
			for k in 20:
				v.tutu.ajuda.ouvir_o_chamado()
			conferir(not v.tutu.ajuda.ocupado() and v.tutu.ajuda.chamaram.has(Ajuda.chave(o, Ajuda.ERGUER)), "Cada casa chama uma vez só (%s)" % primeira)
		v.tutu.ajuda.desistir()
	conferir(foi > 150 and foi < 225, "Vai na maioria das vezes, não em todas (%d de 300)" % foi)
	h.acoes.construir.vontade = 0.0
	foi = 0
	for i in 50:
		h.passado = ""
		v.tutu.ajuda.chamaram = {}
		v.tutu.ajuda.ouvir_o_chamado()
		foi += int(v.tutu.ajuda.ocupado())
	conferir(foi == 0, "Zerado no tapa, nunca")
	# Obra esperando material também chama, uma vez por material.
	v.construcao.trabalhar(o, o.total)
	Pronta.guardar(v, 30, 30)
	var b := obra(v, "Casa", 24)
	passar(v, 1.0)
	h.passado = "madeira"
	passar(v, 30.0)
	conferir(v.tutu.ajuda.chamaram.is_empty(), "Depois de uma ajuda, o chamado espera")
	h.passado = ""
	h.acoes.obra.vontade = 1.0
	h.acoes.construir.vontade = 0.5
	v.tutu.ajuda.vigiar(3.0)
	conferir(v.tutu.ajuda.chamaram.is_empty(), "Sabendo construir, com casa subindo, ele se guarda pra ela")
	h.acoes.construir.vontade = 0.0
	v.tutu.ajuda.vigiar(3.0)
	conferir(v.tutu.ajuda.chamaram.size() == 1 and h.passado in ["obra", ""], "Material esquecido chama (%s)" % ["foi" if v.tutu.ajuda.ocupado() else "não quis"])
	v.tutu.ajuda.desistir()
	b.entregue = b.custo.duplicate()
	v.tutu.ajuda.vigiar(3.0)
	conferir(not v.tutu.ajuda.chamaram.keys().any(func(q): return q[1] in b.custo), "Entregue, o chamado é esquecido")
	await fim(v)

# O mais perto já chamou e ele não quis: o outro, do mesmo tipo, chama do mesmo jeito.
func outro_chama() -> void:
	var v = await ilha()
	aprender(v)
	var h = v.deus.tutu
	var a = v.tutu.ajuda
	Pronta.guardar(v, 0, 0)
	var perto := pilha(v, "pedra", 6, 12.0)
	var outra := pilha(v, "pedra", 6, 24.0)
	h.passado = "madeira"
	passar(v, 23.0)
	h.acoes.madeira.vontade = 0.0001
	var chamou := func() -> Array: return [perto, outra].filter(func(n): return a.chamaram.has(n.get_instance_id()))
	h.passado = ""
	a.ouvir_o_chamado()
	conferir(chamou.call().size() == 1 and not a.ocupado(), "A primeira pilha chama, e ele não quer")
	a.ouvir_o_chamado()
	conferir(chamou.call().size() == 2 and a.chamaram.size() == 2, "Na vez seguinte chama a outra")
	conferir(v.tutu.alvo_de("pedra") != null, "No sorteio de sempre, as duas continuam valendo")
	var antes: Dictionary = a.chamaram.duplicate()
	a.ouvir_o_chamado()
	conferir(a.chamaram == antes, "E ninguém chama duas vezes")
	# Com casas e com a obra, igual.
	h.acoes.madeira.vontade = 0.0
	h.acoes.construir.vontade = 0.0001
	a.chamaram = {}
	var o := obra(v)
	var b := obra(v, "Casa", 24)
	h.passado = "madeira"
	passar(v, 6.0)
	for x in [o, b]:
		x.entregue = x.custo.duplicate()
	h.passado = ""
	a.ouvir_o_chamado()
	a.ouvir_o_chamado()
	conferir([o, b].all(func(x): return a.chamaram.has(Ajuda.chave(x, Ajuda.ERGUER))), "Duas casas com tudo: as duas chamam")
	await fim(v)

# Duas casas com tudo: vai na da bandeira, mesmo mais longe.
func bandeira() -> void:
	var v = await ilha()
	aprender(v)
	Pronta.guardar(v, 0, 0)
	var o := obra(v)
	var b := obra(v, "Casa", 24)
	passar(v, 6.0)
	for x in [o, b]:
		x.entregue = x.custo.duplicate()
	var a = v.tutu.ajuda
	var longe: Dictionary = b if a.longe(b.modelo) > a.longe(o.modelo) else o
	var perto: Dictionary = o if is_same(longe, b) else b
	conferir(is_same(a.obra_pra_erguer().obra, perto), "Sem bandeira, a mais perto")
	v.construcao.priorizar(longe)
	conferir(is_same(a.obra_pra_erguer().obra, longe), "Com a bandeira na mais longe, ela")
	longe.entregue.madeira -= 1
	conferir(is_same(a.obra_pra_erguer().obra, perto), "A da bandeira ainda sem tudo: a outra não espera")
	await fim(v)

func livro() -> void:
	var v = await ilha()
	var e = v.essencia
	var l = v.livrinho
	l.abrir()
	conferir(not l.linhas.construir.linha.visible and l.linhas.madeira.linha.visible and l.linhas.madeira.nome.text == "???", "O livrinho nem mostra que ele poderia construir")
	l.fechar()
	v.deus.essencia = 14
	v.livro.abrir()
	conferir(v.livro.cartoes.tutu_construtor.botao.disabled and not e.aprender(SABER), "Falta um de Essência")
	v.livro.fechar()
	v.deus.essencia = 15
	v.livro.abrir()
	conferir(e.nome_do_saber(SABER) == "Construtor avançado" and not v.livro.cartoes.tutu_construtor.botao.disabled, "Quinze dá")
	v.livro.cartoes.tutu_construtor.botao.pressed.emit()
	conferir(e.sabe(SABER) and v.deus.essencia == 0 and v.livro.cartoes.tutu_construtor.estado.text == tr("LIVRO_NO_LIVRINHO"), "Aprendeu no Livro (%s)" % v.livro.cartoes.tutu_construtor.estado.text)
	v.livro.fechar()
	l.abrir()
	conferir(l.linhas.construir.linha.visible and l.linhas.construir.nome.text == "???", "Agora a linha existe, ainda sem nome")
	l.fechar()
	await fim(v)

func salvar() -> void:
	for qual in ["indo", "pedra", "comida", "obra", "reforma", "construir"]:
		var v = await ilha()
		aprender(v)
		var c = v.construcao
		Pronta.guardar(v, 30, 20)
		v.tutu.ajuda.olhada = 0.0
		var o := {}
		if qual in ["pedra", "comida"]:
			pilha(v, "pedra" if qual == "pedra" else "trigo", 5)
		elif qual == "reforma":
			c.reformar(c.casas_em_ordem()[1], "confortavel")
			o = c.obras.back()
		else:
			o = obra(v)
		passar(v, 26.0)
		if qual == "construir":
			o.entregue = o.custo.duplicate()
		var a: String = {indo = "obra", reforma = "obra"}.get(qual, qual)
		var alvo = v.tutu.alvo_de(a)
		if qual == "construir" and v.tutu.ajuda.ocupado():
			v.tutu.ajuda.desistir()
			alvo = v.tutu.alvo_de(a)
		v.tutu.vida.largar()
		if alvo:
			v.tutu.comecar_ato(a, alvo)
		if qual == "construir":
			conferir(andar(v, 60.0, func(): return v.tutu.ajuda.erguendo()), "Erguendo")
		elif qual != "indo":
			conferir(andar(v, 60.0, func(): return v.tutu.ajuda.levando()), "Levando: " + qual)
		else:
			conferir(v.tutu.ajuda.ocupado(), "Saiu pra buscar")
		var antes := [soma(v, "madeira"), soma(v, "pedra"), comida(v)]
		var qtd: int = v.lenha.pilhas[v.tutu.carga].quantidade if v.tutu.carga else 0
		v = await reabrir(v)
		conferir([soma(v, "madeira"), soma(v, "pedra"), comida(v)] == antes, "Volta do save sem perder nem criar nada")
		if qual == "indo":
			conferir(limpo(v), "Ele esquece a viagem que nem começou, e a reserva some junto")
		else:
			conferir(v.tutu.ajuda.ocupado() and (v.tutu.carga != null) == (qtd > 0) and (qtd == 0 or v.lenha.pilhas[v.tutu.carga].quantidade == qtd and v.lenha.pilhas[v.tutu.carga].reservado == qtd), "Continua de onde parou")
			conferir(v.tutu.ato_aberto() == Ajuda.habito(a) or qual == "construir", "E ainda dá pra ensinar")
			conferir(andar(v, 120.0, func(): return not v.tutu.ajuda.ocupado()) and v.deus.tutu.acoes[Ajuda.habito(a)].feitas == 1 and limpo(v), "E termina")
			if qual != "construir":
				conferir([soma(v, "madeira"), soma(v, "pedra"), comida(v)] == antes, "Com a conta certa")
		await fim(v)
	# Demolir na pausa: ele nem anda, e o save automático grava assim mesmo.
	for qual in ["construir", "obra", "comida"]:
		var v = await ilha()
		aprender(v)
		var o := {}
		if qual == "comida":
			v.lenha.criar(perto_dele(v), 5, false, "trigo", true)
		else:
			o = obra(v)
		passar(v, 26.0)
		if qual == "construir":
			o.entregue = o.custo.duplicate()
		conferir(mandar(v, qual) and andar(v, 60.0, func(): return v.tutu.ajuda.erguendo() or v.tutu.ajuda.levando()), "No meio: " + qual)
		v.tutu.ensinar(true)
		var vontade: float = v.deus.tutu.vontade(qual)
		v = await reabrir(v)
		andar(v, 60.0, func(): return v.tutu.ajuda.erguendo() or v.tutu.ajuda.levando())
		conferir(v.tutu.ato_aberto() == "" and is_equal_approx(v.deus.tutu.vontade(qual), vontade), "Reabrir não vale outra lição")
		if qual == "comida":
			var s = v.lenha.pilhas[v.tutu.carga]
			s.quantidade = 0
			v.lenha.atualizar(v.tutu.carga)
			await process_frame
		else:
			v.construcao.demolicao.demolir({obra = v.construcao.obras.back()})
		var antes := [soma(v, "madeira"), soma(v, "pedra"), comida(v)]
		v = await reabrir(v)
		conferir([soma(v, "madeira"), soma(v, "pedra"), comida(v)] == antes and v.tutu.ajuda.levando() == (qual == "obra"), "Sumiu o destino ou a carga antes de ele andar: o save abre certo")
		await fim(v)
	var pilhas := [{tipo = "pedra", quantidade = 6}, {tipo = "madeira", quantidade = 12}, {tipo = "trigo", quantidade = 12}, {tipo = "pedra", quantidade = 7}]
	var obras := [{tipo = "Casa"}, {tipo = "Estrada"}, {tipo = "Armazém"}, {tipo = "Campo"}]
	for d in [{acao = "pedra", obra = -1, pilha = 0}, {acao = "obra", obra = 2, pilha = 1}, {acao = "obra", obra = -1, pilha = 1}, {acao = "comida", obra = -1, pilha = 2}, {acao = "construir", obra = 0, pilha = -1}, {acao = "construir", obra = 2, pilha = -1}]:
		conferir(Ajuda.valido(d, pilhas, obras), "Aceita %s" % d)
	for d in [3, {}, {acao = "pedra", obra = -1, pilha = 1}, {acao = "pedra", obra = -1, pilha = 3}, {acao = "pedra", obra = -1, pilha = 9}, {acao = "obra", obra = 1, pilha = 1}, {acao = "obra", obra = 7, pilha = 1},
			{acao = "obra", obra = 0, pilha = -1}, {acao = "obra", obra = 0, pilha = 2}, {acao = "comida", obra = 0, pilha = 2}, {acao = "construir", obra = 1, pilha = -1}, {acao = "construir", obra = 3, pilha = -1}, {acao = "construir", obra = 0, pilha = 0}, {acao = "cozinhar", obra = 0, pilha = 0}, {acao = "obra", obra = 0.0, pilha = 1}]:
		conferir(not Ajuda.valido(d, pilhas, obras), "Recusa %s" % [d])

# Vila solta com tudo acontecendo, tapas, chamados, demolição e saves no meio: a conta fecha sempre.
func sorteio() -> void:
	for semente in 3:
		seed(100 + semente)
		var v = await ilha(8)
		aprender(v)
		Pronta.guardar(v, 90, 45)
		oficios(v, 3)
		obra(v)
		obra(v, "Casa", 24)
		obra(v, "Celeiro", 30)
		pilha(v, "pedra", 14)
		pilha(v, "trigo", 30, 20)
		campo(v)
		var antes := [soma(v, "madeira"), soma(v, "pedra"), trigo(v)]
		var certo := true
		for i in 3000:
			v._physics_process(DT)
			if i % 25 == 0 and v.tutu.a_toa():
				v.tutu.recente = 0.0
				for k in v.tutu.ajuda.desde:
					v.tutu.ajuda.desde[k] = -INF
				mandar(v, ["pedra", "comida", "obra", "construir"].pick_random())
			if randf() < 0.004:
				v.tutu.ensinar(false)
				for a in v.deus.tutu.acoes:
					v.deus.tutu.acoes[a].vontade = 0.5
			if randf() < 0.001:
				v.tutu.chamar_tutu()
			if i == 1500:
				v = await reabrir(v)
				for m in v.rotinas.moradores:
					m.disponivel_em = 0.0
			for c in v.campos.lista:
				# Safra nova no fim do preparo: madura de novo na hora.
				if c.estagio < v.campos.DOURADO:
					v.campos.mudar(c, v.campos.DOURADO)
					antes[2] += v.campos.comida_da_safra(c.area())
			var agora := [soma(v, "madeira"), soma(v, "pedra"), trigo(v)]
			if agora != antes and certo:
				certo = false
				print("  passo %d: %s, era %s, ele %s" % [i, agora, antes, v.tutu.ajuda.tarefa.get("acao", "")])
		var feitas := {}
		for a in v.deus.tutu.acoes:
			feitas[a] = v.deus.tutu.acoes[a].feitas
		conferir(certo, "Partida %d: madeira, pedra e comida fecham em todos os passos %s" % [semente, feitas])
		v.tutu.ajuda.desistir()
		conferir(limpo(v), "E nada fica preso no nome dele")
		await fim(v)
