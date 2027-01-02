extends SceneTree

# Agricultor e mineiro à toa levam material pras obras e nunca erguem (Jean, 28 dez), e a fila das obras com pouca pedra.
# godot --headless --path godot --script res://tests/carregadores_test.gd [-- nome do caso ...]
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Campos = preload("res://campos.gd")
const Oficios = preload("res://oficios.gd")
const CAMINHO := "user://teste-carregadores.save"
const DT := 0.1
var falhas := 0

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	executar.call_deferred()

func conferir(ok: bool, nome: String) -> void:
	print(nome, " ", ok)
	falhas += int(not ok)

func executar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["so_leva", "com_construtor", "campo_chama", "mineiro", "estrada", "oficio_novo", "fila", "ordem_no_save", "sorteio"]:
		if pedidos.is_empty() or caso in pedidos:
			seed(41)
			await call(caso)
	if falhas == 0:
		print("TUDO OK")
	quit(mini(falhas, 1))

func ilha(gente := 6, dados := {}):
	var v = load("res://avora.tscn").instantiate()
	if not dados.is_empty():
		v.praca_salva = Arquivo.praca_de(dados)
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	if dados.is_empty():
		while v.rotinas.moradores.size() < gente:
			var m = v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
			v.acomodar(m.corpo, m.corpo.position)
	else:
		conferir(Arquivo.restaurar(v, dados), "A ilha volta")
	sem_fontes(v)
	v.celeiros.consumindo = false
	v.animo.ligado = false
	return v

# Só o material do estoque: a conta fica exata.
func sem_fontes(v) -> void:
	v.mata.frutas.clear()
	# Quem já corta uma árvore que cresceu agora larga antes de ela zerar.
	for m in v.rotinas.moradores:
		if v.rotinas.reservas.get(m.fonte, 0) > 0:
			m.esperar()
	for n in v.rotinas.reservas:
		v.rotinas.reservas[n] = 0

func fim(v) -> void:
	v.queue_free()
	await process_frame

func reabrir(v):
	var dados: Dictionary = Arquivo.capturar(v)
	conferir(Arquivo.gravar(CAMINHO, dados), "Grava")
	await fim(v)
	dados = Arquivo.ler(CAMINHO)
	conferir(not dados.is_empty(), "E o save abre")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	return await ilha(0, dados)

func obra(v, tipo := "Casa", de := 14) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(de, 110, 3):
		for i in 24:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.local_livre:
				c.confirmar()
				return c.obras.back()
	c.cancelar()
	return {}

func andar(v, segundos: float, pronto := Callable()) -> bool:
	for i in roundi(segundos / DT):
		if pronto.is_valid() and pronto.call():
			return true
		v._physics_process(DT)
	return pronto.is_valid() and pronto.call()

# Os primeiros com os ofícios da lista; o resto não pega serviço nenhum.
func gente(v, oficios: Array) -> void:
	for i in v.rotinas.moradores.size():
		var m = v.rotinas.moradores[i]
		m.esperar()
		m.estado = "livre"
		m.ja_rezou = true
		m.disponivel_em = 0.0 if i < oficios.size() else INF
		v.oficios.dar(m, oficios[i] if i < oficios.size() else "lenhador")

# Anda e confere o tempo todo que ninguém de `oficios` ergueu.
var ergueu := false
func vigiar(v, segundos: float, pronto := Callable()) -> bool:
	return andar(v, segundos, func():
		ergueu = ergueu or v.rotinas.moradores.any(func(m): return m.estado == "construir" and v.rotinas.so_carrega(m) and m.obra.tipo != "Estrada")
		return pronto.is_valid() and pronto.call())

func campo(v, estagio: int) -> RefCounted:
	var o := obra(v, "Campo", 20)
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	v.campos.atualizar(0.0)
	var c = v.campos.de(o.modelo)
	v.campos.mudar(c, estagio)
	return c

func reformas(v, quantas: int) -> Array:
	var casas: Array = v.construcao.casas_em_ordem()
	for i in quantas:
		v.construcao.reformar(casas[i], "confortavel")
	return v.construcao.obras.filter(func(o): return o.has("reforma"))

# --- Casos ---------------------------------------------------------------------------------------------

# Sem construtor: o material chega inteiro, a obra não anda e ninguém fica plantado nela.
func so_leva() -> void:
	for oficio in Oficios.SO_CARREGAM:
		var v = await ilha()
		Pronta.guardar(v, 60, 30)
		gente(v, [oficio, oficio, oficio, oficio, oficio, oficio])
		var o := obra(v, "Armazém")
		ergueu = false
		conferir(vigiar(v, 300.0, func(): return o.entregue == o.custo), "%s leva tudo o que a obra pede %s" % [oficio, o.entregue])
		vigiar(v, 40.0)
		conferir(not ergueu and o.feito == 0.0 and v.rotinas.moradores.all(func(m): return m.obra.is_empty()), "E não ergue nem fica nela")
		conferir(v.armazens.total("madeira") == 60 - o.custo.madeira and v.armazens.total("pedra") == 30 - o.custo.pedra, "Sem levar a mais")
		await fim(v)

# Carregam além da equipe: três construtores erguendo e gente trazendo ao mesmo tempo.
func com_construtor() -> void:
	var tempos := []
	for com in [false, true]:
		var v = await ilha(9)
		Pronta.guardar(v, 60, 30)
		gente(v, ["construtor", "construtor", "construtor"] + (["agricultor", "agricultor", "pedreiro", "pedreiro"] if com else []))
		var o := obra(v, "Templo", 30)
		var de: float = v.ciclo.simulado
		ergueu = false
		var juntos := [false]
		conferir(vigiar(v, 900.0, func():
			var la: Array = v.rotinas.moradores.filter(func(m): return m.obra == o)
			juntos[0] = juntos[0] or (la.filter(v.rotinas.construtor).size() == 3 and la.any(v.rotinas.so_carrega))
			return o not in v.construcao.obras), "Templo pronto, %s carregadores" % ("com" if com else "sem"))
		conferir(not ergueu and juntos[0] == com, "Carregador não ocupa a vaga do construtor nem ergue")
		tempos.append(v.ciclo.simulado - de)
		await fim(v)
	conferir(tempos[1] < tempos[0], "Com eles sai antes: %.0f s, sem eles %.0f s" % [tempos[1], tempos[0]])

func campo_chama() -> void:
	var v = await ilha()
	Pronta.guardar(v, 80, 30)
	var c = campo(v, Campos.BROTO)
	gente(v, ["agricultor", "agricultor", "agricultor", "agricultor"])
	var o := obra(v, "Templo", 30)
	conferir(andar(v, 60.0, func(): return v.rotinas.moradores.filter(func(m): return not m.frete.is_empty() and m.frete.retirado).size() >= 1), "Com o trigo crescendo, eles carregam")
	var com: Array = v.rotinas.moradores.filter(func(m): return m.frete.get("retirado", false))
	var indo: Array = v.rotinas.moradores.filter(func(m): return not m.frete.is_empty() and not m.frete.retirado)
	v.campos.mudar(c, Campos.DOURADO)
	andar(v, 1.5)
	conferir(indo.all(func(m): return m.campo == c or m.frete.is_empty()), "Trigo maduro: quem só ia buscar larga na hora (%d)" % indo.size())
	conferir(com.all(func(m): return m.frete.get("retirado", false) or m.obra.is_empty()), "Quem já leva termina a entrega (%d)" % com.size())
	var levou: int = o.entregue.madeira + o.entregue.pedra + com.map(func(m): return m.frete.get("qtd", 0)).reduce(func(a, b): return a + b, 0)
	conferir(andar(v, 60.0, func(): return v.campos.trabalhadores(c) == 4), "E os quatro vão pro campo")
	conferir(o.entregue.madeira + o.entregue.pedra == levou and v.armazens.saldo(Pronta.armazem(v), "madeira").reservado == 0, "A carga chegou e nada ficou reservado")
	# Um campo só: quem sobra segue carregando.
	gente(v, ["agricultor", "agricultor", "agricultor", "agricultor", "agricultor", "agricultor"])
	andar(v, 20.0)
	conferir(v.campos.trabalhadores(c) == 4 and v.rotinas.moradores.any(func(m): return m.obra == o), "Com o campo cheio, os que sobram voltam pra obra")
	await fim(v)

func mineiro() -> void:
	var v = await ilha()
	Pronta.guardar(v, 80, 10)
	gente(v, ["pedreiro", "pedreiro"])
	var o := obra(v, "Templo", 30)
	andar(v, 6.0)
	conferir(v.rotinas.moradores.slice(0, 2).all(func(m): return m.obra == o), "Sem pedra pra quebrar, o mineiro carrega")
	gente(v, ["pedreiro", "pedreiro"])
	var pedras: Array = v.rotinas.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb"))
	v.rotinas.reservas[pedras[0]] = 20
	andar(v, 6.0)
	conferir(v.rotinas.moradores.slice(0, 2).any(func(m): return m.fonte == pedras[0]) and v.rotinas.moradores.slice(0, 2).any(func(m): return m.obra == o), "Com uma pedra solta, um vai nela e o outro carrega")
	await fim(v)

func estrada() -> void:
	var v = await ilha()
	Pronta.guardar(v, 60, 30)
	gente(v, ["agricultor", "pedreiro"])
	# Sem pedra solta: o pedreiro só mexe na do armazém, e a conta fecha.
	for n in v.rotinas.reservas:
		v.rotinas.reservas[n] = 0
	var c = v.construcao
	c.selecionar("Estrada")
	var p = v.cidade.praca
	c.inicio = p.lugar(0.0, p.raio - 0.5)
	c.trilha = PackedVector2Array([c.inicio])
	for k in range(1, 27):
		var q: Vector2 = p.lugar(0.0, p.raio + k)
		c.atualizar(v.solo_em(Vector3(q.x, 0, q.y)))
	c.confirmar()
	c.cancelar()
	var o: Dictionary = c.historico.back()
	conferir(o.tipo == "Estrada" and o.trechos >= 4, "A rua tem %d trechos" % o.get("trechos", 0))
	conferir(andar(v, 200.0, func(): return range(o.trechos).all(func(k): return not c.trecho_precisa_material(o, k))), "Eles levam o material de cada trecho %s" % [o.pagos])
	andar(v, 30.0)
	conferir(o.feitos.all(func(f): return f == 0.0) and v.rotinas.moradores.all(func(m): return m.obra.is_empty()), "Sem assentar nenhum")
	var gasto: int = o.cobra.count(true)
	conferir(andar(v, 60.0, func(): return v.armazens.total("pedra") == 30 - gasto), "Gastou um por trecho e o resto voltou (%d de 30, %d trechos)" % [v.armazens.total("pedra"), gasto])
	v.oficios.dar(v.rotinas.moradores[0], "construtor")
	conferir(andar(v, 200.0, func(): return o not in c.obras) and v.armazens.total("pedra") == 30 - gasto, "O construtor assenta sem buscar mais nada")
	await fim(v)

# Um ofício a mais na lista já segue a regra.
func oficio_novo() -> void:
	var antes: Array = Oficios.SO_CARREGAM
	Oficios.SO_CARREGAM = antes + [Oficios.LENHADOR]
	var v = await ilha()
	Pronta.guardar(v, 60, 30)
	gente(v, ["lenhador", "lenhador"])
	var o := obra(v)
	ergueu = false
	conferir(vigiar(v, 200.0, func(): return o.entregue == o.custo) and not ergueu and o.feito == 0.0, "Ofício posto na lista só carrega")
	Oficios.SO_CARREGAM = antes
	await fim(v)

# Pedra pingando, com construtor e carregador de sobra: enche uma reforma de cada vez, na ordem.
func fila() -> void:
	for quem in [["construtor", "construtor", "construtor", "construtor", "construtor", "construtor"], ["construtor", "construtor", "construtor", "construtor", "pedreiro", "pedreiro", "agricultor", "agricultor"]]:
		var v = await ilha(8)
		Pronta.guardar(v, 60, 0)
		gente(v, quem)
		var abertas := reformas(v, 4)
		var fora := 0
		for i in 1800:
			if i % 60 == 0:
				Pronta.estoque(v).pedra += 1
			v._physics_process(DT)
			# Pedra entregue, nas costas ou separada: a de baixo só ganha quando a de cima já tem a dela, separada ou no armazém.
			var falta := abertas.map(func(o): return v.suprimentos.falta(o, "pedra", v.rotinas.moradores.filter(func(m): return m.obra == o)) if o in v.construcao.obras else 0)
			for k in range(1, abertas.size()):
				fora += int(falta[k] < abertas[k].custo.pedra and falta[k - 1] > v.armazens.total("pedra", true))
		conferir(fora < 20, "Só uma por vez separa pedra (%d de 1800 passos fora de ordem)" % fora)
		conferir(abertas.filter(func(o): return o not in v.construcao.obras).size() >= 2, "Com 30 pedras saem as primeiras: faltam %d" % v.construcao.obras.size())
		await fim(v)

# A reforma mandada antes continua na frente depois de abrir o save.
func ordem_no_save() -> void:
	var v = await ilha()
	Pronta.guardar(v, 0, 0)
	var casas: Array = v.construcao.casas_em_ordem()
	for i in [5, 2, 4]:
		v.construcao.reformar(casas[i], "confortavel")
	var nova := obra(v)
	v.construcao.reformar(casas[0], "popular")
	var ordem := func(w) -> Array: return w.construcao.obras.map(func(o): return w.construcao.historico.find_custom(func(x): return x.modelo == o.modelo))
	var antes: Array = ordem.call(v)
	conferir(not nova.is_empty() and antes.size() == 5, "Cinco obras na fila %s" % [antes])
	v = await reabrir(v)
	conferir(ordem.call(v) == antes, "Na mesma ordem depois de abrir %s" % [ordem.call(v)])
	await fim(v)

# Vila misturada, com troca de ofício, campo abrindo e fechando e save no meio: nada some nem aparece.
func sorteio() -> void:
	var v = await ilha(16)
	Pronta.guardar(v, 80, 40)
	var c = campo(v, Campos.BROTO)
	var tudo := func(w) -> Array:
		var soma := [w.armazens.total("madeira"), w.armazens.total("pedra")]
		for m in w.rotinas.moradores:
			if m.frete.get("retirado", false):
				soma[int(m.frete.tipo == "pedra")] += m.frete.qtd
			if m.carga > 0:
				soma[int(m.tipo == "pedra")] += m.carga
			soma[int(m.material == "pedra")] += m.madeira
		for o in w.construcao.historico:
			if o.has("entregue") and o in w.construcao.obras:
				soma[0] += o.entregue.madeira
				soma[1] += o.entregue.pedra
			elif o.tipo == "Casa" and o.has("canteiro") and not o.has("velha"):
				soma[0] += o.custo.madeira
		return soma
	for o in v.construcao.historico:
		o.velha = true
	var antes: Array = tudo.call(v)
	for k in 3:
		obra(v)
	gente(v, ["construtor", "agricultor", "agricultor", "agricultor", "agricultor", "pedreiro", "pedreiro", "", "", "agricultor", "construtor", "pedreiro"])
	var certo := true
	ergueu = false
	for i in 40:
		vigiar(v, 5.0)
		var m = v.rotinas.moradores[randi() % 12]
		if i % 3 == 0:
			v.oficios.dar(m, ["agricultor", "pedreiro", "construtor", "lenhador"][randi() % 4])
			m.disponivel_em = 0.0
		if i % 7 == 0:
			v.campos.mudar(c, Campos.DOURADO if c.estagio == Campos.BROTO else Campos.BROTO)
		sem_fontes(v)
		certo = certo and tudo.call(v) == antes
	conferir(certo, "Madeira e pedra fecham o tempo todo %s %s" % [antes, tudo.call(v)])
	andar(v, 30.0)
	await fim(v)
