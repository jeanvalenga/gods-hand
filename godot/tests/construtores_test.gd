extends SceneTree

# Obra que sobe com o material que chegou, e construtor que não fica esperando (Jean, 28 dez).
# godot --headless --path godot --script res://tests/construtores_test.gd [-- nome do caso ...]
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Canteiro = preload("res://canteiro.gd")
const CAMINHO := "user://teste-construtores.save"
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
	for caso in ["fracao", "demolir", "reforma", "sozinho", "outra_obra", "espera_curta", "sem_material", "pouco_material", "solto_na_obra", "sem_construtor", "noite", "salvar", "sorteio"]:
		if pedidos.is_empty() or caso in pedidos:
			seed(31)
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
	# Quem acabou de ajudar não atende chamado: aqui a obra é só dos aldeões.
	v.deus.tutu.passado = "madeira"
	# E cocô, só quando o teste pede.
	v.tutu.coco.dia = v.ciclo.dias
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

func oficios(v, construtores: int) -> void:
	for i in v.rotinas.moradores.size():
		var m = v.rotinas.moradores[i]
		m.esperar()
		m.estado = "livre"
		m.disponivel_em = 0.0
		v.oficios.dar(m, "construtor" if i < construtores else "lenhador")

# Os outros não pegam serviço nenhum.
func so_ele(v) -> void:
	for m in v.rotinas.moradores.slice(1):
		m.disponivel_em = INF

func andar(v, segundos: float, pronto := Callable()) -> bool:
	for i in roundi(segundos / DT):
		if pronto.is_valid() and pronto.call():
			return true
		v._physics_process(DT)
	return pronto.is_valid() and pronto.call()

func na_obra(v, o: Dictionary) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.obra == o and m.estado == "construir")

func chega(o: Dictionary, madeira: int, pedra := 0) -> void:
	o.entregue.madeira += madeira
	o.entregue.pedra += pedra

# Trabalho de sobra: a obra anda até onde o material deixa.
func erguer(v, o: Dictionary) -> float:
	for i in 400:
		v.construcao.trabalhar(o, 1.0)
	return o.feito / o.total

# Madeira e pedra em todo lugar: guardadas, em pilha, nas costas, nas obras abertas e no que já ficou pronto.
func material(v) -> Array:
	var soma := [v.armazens.total("madeira"), v.armazens.total("pedra")]
	for m in v.rotinas.moradores:
		if m.frete.get("retirado", false):
			soma[int(m.frete.tipo == "pedra")] += m.frete.qtd
		if m.carga > 0:
			soma[int(m.tipo == "pedra")] += m.carga
		if m.madeira > 0:
			soma[int(m.material == "pedra")] += m.madeira
	for o in v.construcao.historico + v.construcao.obras.filter(func(o): return o.has("reforma")):
		if o.has("entregue"):
			soma[0] += o.entregue.madeira
			soma[1] += o.entregue.pedra
	for n in v.construcao.prontos:
		if n.has_meta("nivel"):
			var custo: Vector2i = v.construcao.MELHORIAS[n.get_meta("nivel")].custo
			soma[0] += custo.x
			soma[1] += custo.y
	return soma

# --- Casos ---------------------------------------------------------------------------------------------

func fracao() -> void:
	var v = await ilha()
	Pronta.guardar(v, 0, 0)
	var c = v.construcao
	var o := obra(v)
	conferir(erguer(v, o) == 0.0 and not c.tem_servico(o), "Sem nada, a casa não anda")
	chega(o, 4)
	conferir(is_equal_approx(erguer(v, o), 0.4) and o in c.obras and not c.tem_servico(o), "Com 4 de 10, sobe até 40%% (%.2f)" % (o.feito / o.total))
	conferir(o.canteiro.quantidade.madeira == 0 and not o.canteiro.montes.madeira.visible, "E gasta as 4: a pilha do canteiro some")
	var placa: Label = o.placa.get_node("FaltaMadeira")
	conferir("4/10" in placa.text and is_equal_approx(o.placa.value, 0.4), "A placa mostra o que falta e o andamento (%s)" % placa.text)
	chega(o, 3)
	c.conferir(o)
	conferir(o.canteiro.quantidade.madeira == 3 and "7/10" in placa.text, "Chegaram mais 3: a pilha volta com 3")
	conferir(is_equal_approx(erguer(v, o), 0.7), "E a casa vai até 70%")
	chega(o, 3)
	erguer(v, o)
	conferir(o not in c.obras and o.modelo in c.prontos, "Com tudo, fica pronta")
	# Madeira e pedra: manda o que chegou em menor proporção.
	var a := obra(v, "Armazém")
	chega(a, 10)
	conferir(erguer(v, a) == 0.0, "Toda a madeira e nenhuma pedra: ainda não dá")
	chega(a, 0, 2)
	conferir(is_equal_approx(erguer(v, a), 0.5) and a.canteiro.quantidade == {madeira = 5, pedra = 0}, "Metade da pedra: metade do armazém, e sobram 5 madeiras")
	conferir(v.suprimentos.na_ordem(a, [])[0] == "pedra", "O próximo a buscar é a pedra")
	chega(a, 0, 2)
	erguer(v, a)
	conferir(a not in c.obras, "E fica pronto")
	# Em passos quebrados, pra pegar sobra de arredondamento.
	for passo in [0.0137, 0.07, 0.333, 1.9]:
		var q := obra(v, "Santuário")
		for i in 4:
			chega(q, 2, 1)
			for j in ceili(q.total / passo):
				if not c.tem_servico(q):
					break
				c.trabalhar(q, passo)
		conferir(q not in c.obras, "Passos de %s s: termina" % passo)
	# De graça: não espera material nenhum.
	c.demolicao.demolir({predio = v.poco, obra = c.demolicao.obra_de(v.poco)})
	var p := obra(v, "Poço")
	conferir(c.tem_servico(p) and erguer(v, p) >= 1.0 and p not in c.obras, "Obra de graça segue igual")
	await fim(v)

# Em qualquer ponto, o que volta é o que sobrou mais 75% do gasto, nunca mais do que chegou.
func demolir() -> void:
	var v = await ilha()
	Pronta.guardar(v, 0, 0)
	var c = v.construcao
	var certo := true
	var fecha := true
	for tipo in ["Casa", "Armazém", "Totem"]:
		var o := obra(v, tipo)
		for madeira in o.custo.madeira + 1:
			for pedra in o.custo.pedra + 1:
				o.entregue = {madeira = madeira, pedra = pedra}
				for parte in [0.0, 0.31, 0.5, 0.83, 1.0]:
					o.feito = minf(c.coberto(o) * parte, o.total * 0.999)
					var volta: Dictionary = c.demolicao.recuperavel({predio = o.modelo, obra = o})
					for m in ["madeira", "pedra"]:
						var gasto := Canteiro.consumido(o, m)
						fecha = fecha and gasto + Canteiro.restante(o, m) == o.entregue[m]
						certo = certo and volta[m] <= o.entregue[m] and volta[m] == o.entregue[m] - gasto + floori(gasto * 0.75)
		o.entregue = {madeira = 0, pedra = 0}
		o.feito = 0.0
	conferir(fecha, "Gasto e sobra fecham com o que chegou, em toda combinação")
	conferir(certo, "Demolir devolve a sobra e 75% do gasto, nunca mais que o entregue")
	# De verdade, com gente carregando e o resto parado no meio.
	Pronta.guardar(v, 7, 0)
	oficios(v, 6)
	for o in c.obras.slice(1):
		c.demolicao.demolir({predio = o.modelo, obra = o})
	var casa: Dictionary = c.obras[0]
	conferir(andar(v, 400.0, func(): return casa.entregue.madeira == 7 and not c.tem_servico(casa)), "Com 7 madeiras no mundo, a casa para em 70%% (%.2f)" % (casa.feito / casa.total))
	c.demolicao.demolir({predio = casa.modelo, obra = casa})
	conferir(v.armazens.total("madeira") == 5 and v.rotinas.moradores.all(func(m): return m.obra.is_empty()), "Demolida ali, voltam 5 (75%% de 7) (%d)" % v.armazens.total("madeira"))
	await fim(v)

func reforma() -> void:
	var v = await ilha()
	Pronta.guardar(v, 0, 0)
	var c = v.construcao
	var casa: Node3D = c.casas_em_ordem()[0]
	var moram: int = v.rotinas.ocupacao(casa)
	c.reformar(casa, "confortavel")
	var o: Dictionary = c.reforma_de(casa)
	chega(o, 4, 3)
	conferir(is_equal_approx(erguer(v, o), 0.5) and casa in c.prontos and v.rotinas.ocupacao(casa) == moram, "Reforma com metade da pedra para na metade, com os moradores dentro")
	var volta: Dictionary = c.demolicao.recuperavel({predio = casa, obra = c.demolicao.obra_de(casa)})
	conferir(volta == {madeira = 8, pedra = 2}, "Demolir ali devolve metade da casa e o que sobrou da reforma %s" % volta)
	chega(o, 0, 3)
	erguer(v, o)
	conferir(casa.get_meta("nivel", "") == "confortavel" and c.obras.is_empty(), "Com o resto, a reforma termina")
	# O armazém continua valendo como armazém com a obra parada no meio.
	var a := Pronta.armazem(v)
	c.reformar(a, "armazem_2")
	var r: Dictionary = c.reforma_de(a)
	chega(r, 10, 8)
	conferir(is_equal_approx(erguer(v, r), 0.5) and v.armazens.saldo(a, "madeira").limite == 100, "Armazém: metade da obra, e ele segue com 100 de limite")
	# A equipe dele: tira do próprio estoque e termina.
	Pronta.guardar(v, 10, 0)
	oficios(v, 3)
	conferir(andar(v, 600.0, func(): return c.obras.is_empty()) and v.armazens.saldo(a, "madeira").limite == 250, "E a equipe termina com o que tira dele")
	await fim(v)

# Um construtor só na vila: traz uma carga, já ergue com ela, busca outra.
func sozinho() -> void:
	var v = await ilha()
	Pronta.guardar(v, 10, 0)
	oficios(v, 1)
	so_ele(v)
	var o := obra(v)
	var subidas := []
	var parado := 0.0
	for i in 6000:
		v._physics_process(DT)
		if o not in v.construcao.obras:
			break
		if o.feito > 0.0 and o.entregue.madeira < 10 and o.entregue.madeira not in subidas:
			subidas.append(o.entregue.madeira)
		if not na_obra(v, o).is_empty() and not v.construcao.tem_servico(o):
			parado += DT
	conferir(subidas == [4, 8] and o not in v.construcao.obras, "Sozinho: ergue com 4, com 8 e termina com 10 %s" % [subidas])
	conferir(parado < 1.0, "E nunca fica olhando a obra (%.1f s)" % parado)
	await fim(v)

# A casa parou por falta de material: o construtor vai pra outra em que dá pra trabalhar.
func outra_obra() -> void:
	var v = await ilha()
	Pronta.guardar(v, 0, 0)
	var velha := obra(v)
	var nova := obra(v, "Casa", 30)
	oficios(v, 1)
	so_ele(v)
	chega(velha, 4)
	velha.feito = v.construcao.coberto(velha) - 1.0
	chega(nova, 6)
	var ele = v.rotinas.moradores[0]
	conferir(andar(v, 120.0, func(): return ele.obra == velha and ele.estado == "construir"), "Começa pela mais antiga")
	conferir(andar(v, 120.0, func(): return ele.obra == nova and ele.estado == "construir") and not v.construcao.tem_servico(velha), "Acabou o material dela: vai pra outra")
	conferir(andar(v, 120.0, func(): return not v.construcao.tem_servico(nova)) and is_equal_approx(nova.feito / nova.total, 0.6), "E ergue até onde dá")
	# Chegou madeira na vila: ninguém traz, então ele mesmo busca.
	Pronta.guardar(v, 10, 0)
	conferir(andar(v, 60.0, func(): return ele.frete.get("tipo", "") == "madeira"), "Sem outra pra erguer, ele mesmo busca o que falta")
	conferir(andar(v, 900.0, func(): return v.construcao.obras.is_empty()) and v.armazens.total("madeira") == 0, "E as duas ficam prontas")
	await fim(v)

# Só espera na obra quando a carga já está chegando; com ela longe, sai.
func espera_curta() -> void:
	for longe in [false, true]:
		var v = await ilha()
		Pronta.guardar(v, 0, 0)
		var o := obra(v)
		oficios(v, 1)
		var ele = v.rotinas.moradores[0]
		var outro = v.rotinas.moradores[1]
		var posto: Vector3 = v.solo_em(v.rotinas.posto_de_obra(o, 0))
		ele.obra = o
		ele.posto = 0
		ele.estado = "construir"
		ele.corpo.position = posto
		outro.obra = o
		outro.posto = 1
		outro.estado = "canteiro"
		outro.frete = {tipo = "madeira", qtd = 4, retirado = true, destino = posto}
		var anda := 60.0 if longe else 6.0
		outro.corpo.position = v.solo_em(posto + (v.centro_da_praca() - posto).normalized() * 3.0)
		outro.caminho = PackedVector2Array([Vector2(outro.corpo.position.x + anda, outro.corpo.position.z), Vector2(posto.x, posto.z)])
		v.rotinas.atualizar(DT)
		conferir(ele.obra.is_empty() == longe, "Carga %s: %s" % ["longe" if longe else "chegando", "sai" if longe else "espera"])
		await fim(v)

# Sem madeira no mundo: a obra fica no ponto em que parou e ninguém fica plantado nela.
func sem_material() -> void:
	var v = await ilha(5)
	Pronta.guardar(v, 6, 0)
	oficios(v, 3)
	var o := obra(v)
	conferir(andar(v, 400.0, func(): return is_equal_approx(o.feito / o.total, 0.6)), "6 de 10: sobe até 60%")
	var plantado := 0
	for i in 600:
		v._physics_process(DT)
		plantado += na_obra(v, o).size()
	conferir(plantado <= 10 and o in v.construcao.obras, "Em 1 min sem material, ninguém fica na frente dela (%d)" % plantado)
	Pronta.guardar(v, 4, 0)
	conferir(andar(v, 400.0, func(): return o not in v.construcao.obras), "Chegou o resto: termina")
	await fim(v)

# Três casas e madeira pra uma e meia: a primeira sai, em vez de três pela metade.
func pouco_material() -> void:
	var v = await ilha(8)
	Pronta.guardar(v, 15, 0)
	oficios(v, 5)
	var casas := [obra(v), obra(v), obra(v)]
	andar(v, 700.0, func(): return casas[0] not in v.construcao.obras)
	conferir(casas[0] not in v.construcao.obras, "A mais antiga fica pronta")
	andar(v, 200.0, func(): return casas[1].entregue.madeira == 5 and not v.construcao.tem_servico(casas[1]))
	conferir(casas[1].entregue.madeira == 5 and casas[2].entregue.madeira == 0 and is_equal_approx(casas[1].feito / casas[1].total, 0.5), "E o que sobra vai todo pra segunda")
	await fim(v)

func solto_na_obra() -> void:
	var v = await ilha(4)
	Pronta.guardar(v, 0, 0)
	oficios(v, 0)
	var o := obra(v)
	chega(o, 5)
	var m = v.rotinas.moradores[0]
	m.corpo.position = v.solo_em(v.rotinas.posto_de_obra(o, 0))
	v.oficios.dar(m, "construtor")
	m.obra_pedida = o
	m.recem = true
	m.esperar()
	conferir(andar(v, 20.0, func(): return m.obra == o and m.estado == "construir" and o.feito > 0.0), "Solto numa obra com metade do material: já trabalha")
	conferir(andar(v, 90.0, func(): return m.obra.is_empty()) and is_equal_approx(o.feito / o.total, 0.5), "Acabou o material: sai de lá")
	await fim(v)

# Sem construtor na vila, um livre ergue sozinho, mas só depois de não ter mais o que buscar.
func sem_construtor() -> void:
	var v = await ilha(4)
	Pronta.guardar(v, 7, 0)
	oficios(v, 0)
	var o := obra(v)
	var maximo := 0
	for i in 4000:
		v._physics_process(DT)
		maximo = maxi(maximo, na_obra(v, o).filter(func(m): return v.construcao.tem_servico(o)).size())
		if o.feito > 0.0 and o.entregue.madeira < 7:
			falhas += 1
			print("Livre ergueu com madeira ainda por buscar false")
			break
		if is_equal_approx(o.feito / o.total, 0.7):
			break
	conferir(is_equal_approx(o.feito / o.total, 0.7) and maximo == 1, "Só livres: levam as 7 e um deles sobe até 70%")
	await fim(v)

func noite() -> void:
	var v = await ilha(4)
	Pronta.guardar(v, 0, 0)
	oficios(v, 3)
	var o := obra(v)
	chega(o, 5)
	andar(v, 120.0, func(): return o.feito > 2.0)
	var feito: float = o.feito
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER
	andar(v, 2.0)
	var de_noite: float = o.feito
	andar(v, 60.0)
	conferir(v.rotinas.noite and feito > 0.0 and o.feito == de_noite and na_obra(v, o).is_empty(), "De noite a obra pela metade dorme")
	v.ciclo.hora = v.ciclo.INICIO
	conferir(andar(v, 300.0, func(): return is_equal_approx(o.feito / o.total, 0.5)), "De manhã ela volta até onde o material dá")
	await fim(v)

func retrato(v) -> Array:
	var o: Dictionary = v.construcao.obras[0]
	return [o.tipo, o.feito, o.entregue, o.canteiro.quantidade, o.placa.value, o.placa.get_node("FaltaMadeira").text, v.construcao.coberto(o), material(v),
		v.rotinas.moradores.map(func(m): return [m.frete.get("tipo", ""), m.frete.get("qtd", 0), m.frete.get("retirado", false)])]

# Armazém com 10 de madeira e 4 de pedra: grava no meio, com gente carregando, e termina depois de abrir.
func salvar() -> void:
	var v = await ilha(5)
	Pronta.guardar(v, 30, 20)
	oficios(v, 3)
	var o := obra(v, "Armazém")
	var antes_de_tudo := material(v)
	for etapa in 3:
		conferir(andar(v, 900.0, func(): return chegou_na(v, etapa)), "Etapa %d" % (etapa + 1))
		var antes := retrato(v)
		v = await reabrir(v)
		oficios_de(v)
		conferir(retrato(v) == antes, "Volta igual %s" % [antes.slice(1, 8)])
	conferir(andar(v, 900.0, func(): return v.construcao.obras.is_empty()) and material(v) == antes_de_tudo, "Termina e a conta fecha %s %s" % [antes_de_tudo, material(v)])
	await fim(v)

func chegou_na(v, etapa: int) -> bool:
	var o: Dictionary = v.construcao.obras[0]
	if etapa == 0:
		return o.feito > 0.0 and o.entregue != o.custo and v.rotinas.moradores.any(func(m): return m.frete.get("retirado", false))
	# O resto do material pode já ter chegado todo nas outras duas.
	return o.feito > (0.3 if etapa == 1 else 0.8) * o.total

func oficios_de(v) -> void:
	for m in v.rotinas.moradores:
		m.disponivel_em = 0.0

# Vila sorteada: obras, reformas, demolição, gente na mão, derrubada, material solto no lote e save no meio. Nada aparece nem some.
func sorteio() -> void:
	for semente in [5, 11, 23]:
		seed(semente)
		var v = await ilha(10)
		Pronta.guardar(v, 90, 45)
		oficios(v, 5)
		var conta := material(v)
		var certo := true
		var passou := true
		for passo in 160:
			var c = v.construcao
			var abertas: Array = c.obras.filter(func(o): return o.has("entregue"))
			match randi() % 9:
				0, 1:
					if abertas.size() < 4 and c.historico.size() < 24:
						obra(v, ["Casa", "Armazém", "Totem", "Santuário"][randi() % 4], 14 + randi() % 20)
				2:
					var casas: Array = c.casas_em_ordem().filter(func(n): return c.pode_reformar(n))
					if not casas.is_empty():
						c.reformar(casas[randi() % casas.size()], ["popular", "confortavel"][randi() % 2])
				3:
					if not abertas.is_empty():
						var o: Dictionary = abertas[randi() % abertas.size()]
						var predio: Node3D = o.modelo
						if not o.has("reforma"):
							var volta: Dictionary = c.demolicao.recuperavel({predio = predio, obra = o})
							certo = certo and volta.madeira <= o.entregue.madeira and volta.pedra <= o.entregue.pedra
							conta[0] -= o.entregue.madeira - volta.madeira
							conta[1] -= o.entregue.pedra - volta.pedra
							c.demolicao.demolir({predio = predio, obra = o})
				4:
					var m = v.rotinas.moradores[randi() % v.rotinas.moradores.size()]
					if m.corpo.visible:
						m.esperar()
				5:
					var m = v.rotinas.moradores[randi() % v.rotinas.moradores.size()]
					if m.corpo.visible and m.estado != "caido":
						v.rotinas.derrubar(m, Vector3(1, 0, 0))
				6:
					var m = v.rotinas.moradores[randi() % v.rotinas.moradores.size()]
					v.oficios.dar(m, ["construtor", "", "lenhador"][randi() % 3])
				7:
					if passo % 4 == 0:
						v = await reabrir(v)
			# Sem árvore nova pra cortar: a conta só tem o que já existe.
			andar(v, 2.0 + randf() * 9.0, func():
				sem_fontes(v)
				return false)
			for o in v.construcao.obras:
				if o.has("entregue"):
					certo = certo and o.feito <= v.construcao.coberto(o) + 0.0001 and o.entregue.madeira <= o.custo.madeira and o.entregue.pedra <= o.custo.pedra
			if material(v) != conta and passou:
				passou = false
				print("passo ", passo, " esperava ", conta, " achou ", material(v))
		conferir(passou, "Semente %d: o material fecha em 160 passos" % semente)
		conferir(certo, "Semente %d: obra nunca passa do material, nem devolve mais que o entregue" % semente)
		await fim(v)
