extends SceneTree

# Recanto do Tutu (Jean e GPTÉCO, 25 dez): construir (um por cidade), passar por dentro, dormir de noite, cochilar e
# brincar de dia, ser interrompido em cada estado, demolir no meio, salvar no meio e abrir save de antes. O recanto nasce
# sem brinquedo; os casos que precisam deles dão os três com `ganhar_todos`.
# Rodar: godot --headless --path godot --script res://tests/recanto_test.gd [-- nome do caso]
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Recanto = preload("res://recanto.gd")
const Modelo = preload("res://recanto_modelo.gd")
const PASSO := 1.0 / 20
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func ilha(gente := 8):
	seed(11)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	Pronta.estoque(v).madeira = 60
	Pronta.estoque(v).pedra = 40
	v.celeiros.consumindo = false
	while v.rotinas.moradores.size() < gente:
		v.rotinas.nascer(v.rotinas.casa_com_vaga())
	v.ciclo.hora = 200.0
	# Cocô tem o teste dele.
	v.tutu.coco.dia = v.ciclo.dias
	return v

func passar(v, segundos: float, passo := PASSO) -> void:
	for i in roundi(segundos / passo):
		v._physics_process(passo)

func plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

# Molde do recanto num lugar bom perto da vila; devolve o ponto do chão ou null.
func achar_lugar(v) -> Variant:
	var c = v.construcao
	for raio in range(18, 70, 3):
		for i in 24:
			var p = v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.local_livre:
				return p
	return null

func comecar(v) -> Dictionary:
	var c = v.construcao
	c.selecionar(Recanto.TIPO)
	if achar_lugar(v) == null:
		return {}
	c.confirmar()
	return c.obras.back()

func ganhar_todos(v) -> void:
	for id in Recanto.Brinquedo.TODOS:
		v.recanto.ganhar(id)

func terminar(v, o: Dictionary) -> void:
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)

func pronto(v) -> Dictionary:
	var o := comecar(v)
	terminar(v, o)
	return o

# Só o Tutu, com a vila parada: é o que os casos de estado precisam, e roda bem mais rápido.
func so_tutu(v, segundos: float) -> void:
	for i in roundi(segundos / PASSO):
		v.tutu.atualizar(PASSO, null)

func levar_ate(v, o_que: String, fase := "nele") -> bool:
	var r = v.recanto
	r.largar()
	r.desperto = 0.0
	v.rotinas.noite = o_que == "dormir"
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	if not r.comecar(o_que):
		return false
	# Novelo e peixe: os casos daqui são o de sempre, dar uns tapas. Os outros jeitos moram no caso `jeitos`.
	if r.jeito != "":
		r.jeito = "bater"
	for i in 1600:
		if r.fase == fase:
			return true
		v.tutu.atualizar(PASSO, null)
	return false

# De pé de verdade: tronco reto no lugar, cabeça sem tombo e as duas patas de trás no chão (Jean, 26 dez: ele levantava
# do sono com as pernas dentro do corpo e a cabeça torta, e ficava assim).
func de_pe(t) -> bool:
	var a = t.animacao
	var ok: bool = a.peso == 0.0 and a.mostrada == "" and absf(a.cabeca.rotation.z) < 0.02
	ok = ok and a.tronco.basis.y.normalized().dot(Vector3.UP) > 0.99 and Vector2(a.tronco.position.x, a.tronco.position.z).length() < 0.01
	for i in 2:
		var pe: Vector3 = a.tronco.transform * (a.pernas[i].transform * a.joelhos[i].pata.position)
		ok = ok and pe.y < a.cabeca.position.y * 0.3 and (a.pernas[i].basis * Vector3.DOWN).dot(Vector3.DOWN) > 0.6
	return ok

func testar() -> void:
	var args := OS.get_cmdline_user_args()
	for caso in ["construir", "grade", "sono", "sem_brinquedo", "ganhar", "brincar", "interromper", "preso", "demolir", "salvar", "visitas", "madeira"]:
		if args.is_empty() or caso in args:
			await call("testar_" + caso)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func soltar(v) -> void:
	v.queue_free()
	await process_frame

func testar_construir() -> void:
	var v = await ilha()
	var c = v.construcao
	conferir(Recanto.TIPO in c.catalogo.itens() and c.catalogo.aba_de(Recanto.TIPO) == "Comunidade" and c.fichas[Recanto.TIPO].conhecimento == "", "No menu desde o começo, na aba Comunidade")
	conferir(c.preco_base(Recanto.TIPO) == Vector2i(6, 4), "Custa 6 madeiras e 4 pedras")
	Pronta.estoque(v).madeira = 0
	Pronta.estoque(v).pedra = 0
	c.selecionar(Recanto.TIPO)
	conferir(achar_lugar(v) != null and c.local_livre and not c.valido and c.tinta.albedo_color.g > c.tinta.albedo_color.r, "Molde verde sem material")
	c.confirmar()
	var o: Dictionary = c.obras.back()
	conferir(o.tipo == Recanto.TIPO and v.recanto.predio == null and v.recanto.existe(), "Obra começada conta como a única")
	c.selecionar(Recanto.TIPO)
	conferir(achar_lugar(v) == null and c.motivo_predio == tr("MOTIVO_UM_RECANTO"), "Com um em obra, outro molde fica vermelho e diz por quê")
	c.cancelar()
	conferir(not c.copiar(v.solo_em(o.alvo)) and c.tipo == "", "Clicar na obra do recanto não copia")
	Pronta.estoque(v).madeira = 60
	Pronta.estoque(v).pedra = 40
	for m in v.rotinas.moradores.slice(0, 4):
		v.oficios.dar(m, "construtor")
	var t := 0.0
	while o in c.obras and t < 400.0:
		passar(v, 5.0)
		t += 5.0
	conferir(o not in c.obras and v.recanto.predio == o.modelo, "Construtores terminam a obra em %.0f s" % t)
	conferir(not c.copiar(v.solo_em(o.alvo)) and c.tipo == "", "Clicar no recanto pronto não copia")
	c.selecionar(Recanto.TIPO)
	conferir(achar_lugar(v) == null, "Pronto, outro molde continua vermelho")
	c.cancelar()
	# Ao lado de uma rua, a frente vira pra ela sozinha, como nos outros prédios.
	v.construcao.demolicao.demolir({predio=o.modelo, obra=o})
	Pronta.rua(v)
	c.selecionar(Recanto.TIPO)
	var viradas := 0
	var tortas := 0
	for via in c.vias:
		for k in 9:
			for lado in [-1.0, 1.0]:
				var q: Vector2 = via.a.lerp(via.b, (k + 0.5) / 9.0) + (via.b - via.a).normalized().orthogonal() * lado * 7.5
				var p = v.solo_em(Vector3(q.x, 0, q.y))
				if p == null:
					continue
				c.atualizar(p)
				if not c.local_livre:
					continue
				var centro := plano(c.molde.position)
				var frente := Vector2(sin(c.molde.rotation.y), cos(c.molde.rotation.y))
				if centro.direction_to(Geometry2D.get_closest_point_to_segment(centro, via.a, via.b)).dot(frente) > 0.9:
					viradas += 1
				else:
					tortas += 1
	c.cancelar()
	conferir(viradas > 0 and tortas == 0, "Na beira da rua, a frente vira pra ela (%d lugares)" % viradas)
	await soltar(v)

func testar_grade() -> void:
	var v = await ilha()
	var r = v.rotinas
	var antes := {}
	var o := comecar(v)
	var centro := plano(o.modelo.position)
	conferir(r.mapa.is_point_solid(Vector2i(centro.round())), "Em obra, o lote fecha a passagem")
	terminar(v, o)
	var rec = v.recanto
	ganhar_todos(v)
	var livres := 0
	var muro := 0
	var errado := 0
	for x in range(-6, 7):
		for z in range(-6, 7):
			var id := Vector2i(centro.round()) + Vector2i(x, z)
			var q: Vector2 = rec.local(Vector2(id))
			if maxf(absf(q.x), absf(q.y)) > Recanto.RAIO - 0.1:
				continue
			var d: float = v.recanto.ate_o_solido(q)
			var solido: bool = r.mapa.is_point_solid(id)
			if solido:
				muro += 1
			else:
				livres += 1
			if solido != (d < r.FOLGA_LOTE) and not id in r.temporarios:
				errado += 1
	conferir(livres > 20 and muro > 10 and errado == 0, "Pronto, só muro, postes e arranhador fecham (%d livres, %d fechadas)" % [livres, muro])
	# Rota de fora até cada lugar de dentro, por fora do muro.
	var fora: Vector2i = r.perto(rec.no_mundo(Vector2(0, 7)))
	var ok := true
	for q in Recanto.LUGARES_DA_VISITA + [Modelo.CAMA]:
		ok = ok and v.recanto.ate_o_solido(q) > r.FOLGA_LOTE
		var rota: PackedVector2Array = r.mapa.get_point_path(fora, r.perto(rec.no_mundo(q)))
		ok = ok and not rota.is_empty() and rota[-1].distance_to(rec.no_mundo(q)) < 1.2
	conferir(ok, "Da rua dá pra chegar na cama e nos seis lugares da visita")
	var atras: PackedVector2Array = r.mapa.get_point_path(r.perto(rec.no_mundo(Vector2(0, -5.5))), r.perto(rec.no_mundo(Vector2(0, -2.2))))
	conferir(atras.size() > 9, "Pelo muro do fundo ninguém passa: tem que dar a volta")
	for o_que in Recanto.fazeres:
		v.tutu.por_em(rec.no_mundo(Vector2(0, 8)), 0.0)
		v.tutu.parar()
		ok = ok and v.tutu.ir(rec.pose_no_mundo(o_que)[0]) and v.tutu.caminho[-1].distance_to(rec.pose_no_mundo(o_que)[0]) < 2.0
	conferir(ok, "O Tutu tem rota até perto da cama e dos três brinquedos")
	# Refazer a grade do zero (como ao abrir um save) dá o mesmo resultado.
	var copia := []
	for x in range(-7, 8):
		for z in range(-7, 8):
			copia.append(r.mapa.is_point_solid(Vector2i(centro.round()) + Vector2i(x, z)))
	r.preparar_mapa()
	var k := 0
	for x in range(-7, 8):
		for z in range(-7, 8):
			ok = ok and copia[k] == r.mapa.is_point_solid(Vector2i(centro.round()) + Vector2i(x, z))
			k += 1
	conferir(ok, "Grade refeita do zero igual à de depois da obra")
	# Pessoa solta dentro fica dentro; pedra, árvore e pilha vão pro lado.
	var m = r.moradores[0]
	var dentro: Vector2 = rec.no_mundo(Vector2(0, 1.8))
	v.tutu.por_em(rec.no_mundo(Vector2(0, 12)), 0.0)
	v.pousar(m.corpo, v.solo_em(Vector3(dentro.x, 0, dentro.y)), Vector3.ZERO)
	conferir(plano(m.corpo.position).distance_to(dentro) < 0.8, "Aldeão solto com a mão lá dentro fica lá dentro")
	var pedra: Node3D = r.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb"))[0]
	v.pousar(pedra, v.solo_em(Vector3(dentro.x, 0, dentro.y)), Vector3.ZERO)
	conferir(not o.lote.has_point(plano(pedra.position)), "Pedra solta lá dentro vai pro chão do lado")
	var pilha = v.lenha.criar(v.solo_em(Vector3(dentro.x, 0, dentro.y)), 3)
	v.lenha.soltar(pilha, v.solo_em(Vector3(dentro.x, 0, dentro.y)))
	conferir(not rec.dentro(plano(pilha.position)), "Pilha também")
	await soltar(v)

func testar_sono() -> void:
	var v = await ilha()
	var t = v.tutu
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 5.0
	v.rotinas.noite = true
	t.espera = 9999.0
	so_tutu(v, 30.0)
	conferir(v.recanto.fazendo == "", "Sem recanto, ele dorme pela vila mesmo (tutu_vida.gd)")
	t.acordar(0.0)
	var o := pronto(v)
	t.por_em(v.recanto.no_mundo(Vector2(0, 9)), 0.0)
	t.parar()
	so_tutu(v, 40.0)
	conferir(v.recanto.dormindo() and t.animacao.deitado(), "De noite, vai pro feno e dorme enrolado")
	conferir(plano(t.corpo.position).distance_to(v.recanto.no_mundo(Modelo.CAMA)) < 0.05, "Deitado bem no meio da cama")
	conferir(t.animacao.olhos.all(func(olho): return not olho.visible) and t.animacao.riscos.all(func(x): return x.visible), "De olho fechado")
	var onde: Vector3 = t.corpo.position
	so_tutu(v, 60.0)
	conferir(t.corpo.position == onde and v.recanto.dormindo(), "Um minuto depois, no mesmo lugar")
	v.rotinas.noite = false
	so_tutu(v, 3.0)
	conferir(v.recanto.fazendo == "" and not t.animacao.deitado() and t.animacao.olhos.all(func(olho): return olho.visible), "Amanheceu: levanta e abre os olhos")
	conferir(de_pe(t), "De pé, com as patas no chão e a cabeça reta")
	t.passeio = 0.0
	so_tutu(v, 12.0)
	conferir(plano(t.corpo.position).distance_to(plano(onde)) > 1.0, "E sai passeando")
	# Tronco na boca ao anoitecer: entrega primeiro.
	v.rotinas.noite = false
	var arvore: Node3D = v.rotinas.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb"))[0]
	t.carga = arvore
	v.rotinas.noite = true
	var tinha: int = v.armazens.total("madeira")
	so_tutu(v, 90.0)
	conferir(t.carga == null and v.armazens.total("madeira") > tinha and v.recanto.dormindo(), "Com tronco na boca, entrega e só depois dorme")
	await soltar(v)

# Quanto ele usa o recanto em 20 min à toa de dia: vezes de cada coisa e parte do tempo.
func a_toa(v) -> Dictionary:
	v.recanto.proxima = 5.0
	# Dia novo: volta a hora das sonecas (tutu_soneca.gd).
	v.ciclo.dias += 1
	v.tutu.coco.dia = v.ciclo.dias
	var conta := {tempo = 0.0}
	var antes := ""
	for i in roundi(1200.0 / PASSO):
		v.tutu.atualizar(PASSO, null)
		var agora: String = v.recanto.fazendo
		if agora != "":
			conta.tempo += PASSO / 1200.0
			if antes == "":
				conta[agora] = conta.get(agora, 0) + 1
		antes = agora
	return conta

func testar_sem_brinquedo() -> void:
	var v = await ilha()
	pronto(v)
	var predio: Node3D = v.recanto.predio
	conferir(v.recanto.tem.is_empty() and v.recanto.postos.is_empty() and not ["Arranhador", "Novelo", "Peixe", "Bolinha"].any(predio.has_node), "Nasce sem brinquedo")
	var o := 0
	for i in 4:
		var conta := a_toa(v)
		o += conta.get("cochilar", 0)
		conferir(conta.keys().all(func(k): return k in ["tempo", "cochilar"]) and conta.tempo < 0.25, "20 min à toa: só cochila (%d vezes, %.0f%% do tempo)" % [conta.get("cochilar", 0), conta.tempo * 100])
	conferir(o >= 4 and o <= 16, "De vez em quando: %d cochilos em 80 min" % o)
	await soltar(v)

func testar_ganhar() -> void:
	var v = await ilha()
	var r = v.rotinas
	var pr := pronto(v)
	var rec = v.recanto
	var centro := Vector2i(plano(pr.modelo.position).round())
	var foto := func() -> Array:
		var lista := []
		for x in range(-7, 8):
			for z in range(-7, 8):
				lista.append([r.mapa.is_point_solid(centro + Vector2i(x, z)), v.tutu.mapa.is_point_solid(centro + Vector2i(x, z))])
		return lista
	v.tutu.por_em(rec.no_mundo(Vector2(0, 14)), 0.0)
	v.tutu.parar()
	var vazia: Array = foto.call()
	var caixas: int = v.solidos_dos_lotes()[rec.lote].partes.size()
	conferir(not rec.ganhar("foguete") and rec.ganhar("novelo") and not rec.ganhar("novelo") and rec.tem.size() == 1, "Ganha uma vez só, e só o que existe")
	var ok := true
	var contas := []
	# Isolar a escolha do Recanto dos sorteios de coleta e dos demais atos livres.
	var espera: float = v.tutu.espera
	v.tutu.espera = INF
	for i in 3:
		var conta := a_toa(v)
		contas.append(conta)
		ok = ok and conta.has("novelo") and not conta.has("arranhar") and not conta.has("peixe")
	v.tutu.espera = espera
	print("  ", contas)
	conferir(ok, "Só com o novelo, nunca vai no arranhador nem no peixe")
	rec.largar()
	v.tutu.por_em(rec.no_mundo(Vector2(0, 14)), 0.0)
	r.preparar_mapa()
	conferir(foto.call() == vazia and v.solidos_dos_lotes()[rec.lote].partes.size() == caixas, "O novelo não fecha passagem")
	# O sólido entra com ele dormindo: não acorda, fecha a grade na hora e a de agora é a refeita do zero.
	levar_ate(v, "dormir")
	conferir(rec.ganhar("arranhador") and rec.dormindo(), "Ganhar o arranhador não acorda ele")
	rec.largar()
	v.tutu.por_em(rec.no_mundo(Vector2(0, 14)), 0.0)
	var agora: Array = foto.call()
	r.preparar_mapa()
	conferir(agora != vazia and foto.call() == agora, "O arranhador fecha a grade na hora, igual à refeita do zero")
	conferir(v.solidos_dos_lotes()[rec.lote].partes.size() == caixas + 1, "E conta pra física e pra mão")
	# Ganho antes de existir recanto: espera por ele.
	v.construcao.demolicao.demolir({predio=pr.modelo, obra=pr})
	conferir(rec.ganhar("peixe") and rec.postos.is_empty(), "Sem recanto, o brinquedo fica guardado")
	pronto(v)
	conferir(rec.postos.map(func(b): return b.id) == ["novelo", "arranhador", "peixe"], "E aparece quando a obra termina")
	await soltar(v)

func testar_brincar() -> void:
	var v = await ilha()
	var t = v.tutu
	pronto(v)
	ganhar_todos(v)
	var predio: Node3D = v.recanto.predio
	for caso in [["arranhar", "Arranhador/Bolinha"], ["novelo", "Novelo/Bola"], ["peixe", "Peixe/Corpo"]]:
		var chegou := levar_ate(v, caso[0])
		var no: Node3D = predio.get_node(caso[1])
		var repouso := no.transform
		var mexeu := false
		for i in 80:
			v.tutu.atualizar(PASSO, null)
			mexeu = mexeu or not no.transform.is_equal_approx(repouso)
		conferir(chegou and v.recanto.fase == "nele" and t.animacao.mostrada == caso[0] and mexeu, "%s: ele brinca e o brinquedo mexe" % caso[0])
		so_tutu(v, 30.0)
		conferir(v.recanto.fazendo == "" and t.animacao.peso == 0.0 and (no.transform.origin.is_equal_approx(repouso.origin)), "%s: acaba sozinho e o brinquedo volta pro lugar" % caso[0])
		conferir(de_pe(t), "%s: e ele fica de pé" % caso[0])
	conferir(levar_ate(v, "cochilar") and t.animacao.pose == "cochilar", "Cochila de dia")
	so_tutu(v, 160.0)
	conferir(v.recanto.fazendo == "", "E acorda sozinho em até dois minutos e meio")
	t.vida.largar()
	so_tutu(v, 1.0)
	conferir(de_pe(t), "Do cochilo também levanta inteiro")
	# De verdade, à toa: a vontade vem de tempo em tempo e não emenda.
	v.recanto.proxima = 5.0
	var vezes := 0
	var antes := ""
	var ocupado := 0.0
	for i in roundi(1200.0 / PASSO):
		t.atualizar(PASSO, null)
		if v.recanto.fazendo != "" and antes == "":
			vezes += 1
		antes = v.recanto.fazendo
		if antes != "":
			ocupado += PASSO
	print("Em 20 min à toa: %d vezes, %.0f%% do tempo no recanto" % [vezes, ocupado / 12.0])
	conferir(vezes >= 3 and vezes <= 8 and ocupado / 1200.0 < 0.2, "Brincadeira é de vez em quando")
	await soltar(v)

func testar_interromper() -> void:
	var v = await ilha()
	var t = v.tutu
	pronto(v)
	ganhar_todos(v)
	var meio: Vector3 = v.solo_em(Vector3(v.construcao.praca.centro.x, 0, v.construcao.praca.centro.y))
	for o_que in Recanto.fazeres:
		var ok := true
		for motivo in ["carinho", "tapa", "chamar", "fogo", "galho", "vitima"]:
			for fase in ["indo", "entrando", "nele"]:
				# Com o brinquedo solto na pata, o carinho é uma lição e ele continua (tutu_ajudar_test, `ensina_brinquedo`).
				if motivo == "carinho" and fase == "nele" and o_que in ["novelo", "peixe"]:
					continue
				if not levar_ate(v, o_que, fase):
					ok = false
					print("  não chegou: ", o_que, " ", fase)
					continue
				if fase == "nele":
					so_tutu(v, 1.5)
				match motivo:
					"carinho": t.reagir(true)
					"tapa": t.reagir(false)
					"chamar": t.chamar_tutu()
					"fogo": v.milagres.explodir(t.corpo.position + Vector3(3, 0, 0))
					"galho":
						var n: Node3D = v.rotinas.reservas.keys().filter(func(a): return is_instance_valid(a) and not a.is_queued_for_deletion() and not a.scene_file_path.ends_with("/pedra.glb"))[0]
						v.pousar(n, v.solo_em(t.corpo.position), Vector3.ZERO)
						ok = ok and t.animacao.gesto == "comer"
					"vitima": t.vitima = v.rotinas.moradores[0].corpo
				t.atualizar(PASSO, meio)
				var saiu: bool = v.recanto.fazendo == "" and t.animacao.pose == ""
				for i in 40:
					t.atualizar(PASSO, meio)
				saiu = saiu and v.recanto.fazendo == "" and de_pe(t)
				if motivo == "chamar":
					var de: Vector2 = plano(t.corpo.position)
					for i in 60:
						t.atualizar(PASSO, meio)
					saiu = saiu and (plano(t.corpo.position).distance_to(de) > 2.0 or de.distance_to(plano(meio)) < 6.0)
				if not saiu:
					print("  preso: ", o_que, " ", fase, " ", motivo)
				ok = ok and saiu
				t.vitima = null
				t.seguir = 0.0
				if t.carga:
					v.voos.erase(t.carga)
					t.carga = null
		conferir(ok, "%s: carinho, tapa, chamado, fogo, galho e vítima tiram ele na hora" % o_que)
	# Cartão aberto com ele dormindo: continua deitado, e o clique acha a caixa baixa.
	levar_ate(v, "dormir")
	so_tutu(v, 2.0)
	t.abrir()
	so_tutu(v, 5.0)
	conferir(v.recanto.dormindo() and t.animacao.deitado(), "Com o cartão aberto ele continua dormindo")
	conferir(t.limites().size.y < v.limites_tutu.size.y * 0.7, "Dormindo, a área do clique é a dele deitado")
	t.fechar()
	t.reagir(true)
	conferir(v.recanto.desperto == Recanto.AFAGO, "Carinho acorda por pouco tempo")
	so_tutu(v, 40.0)
	conferir(v.recanto.dormindo(), "E ele volta a dormir")
	t.reagir(false)
	so_tutu(v, 20.0)
	conferir(not v.recanto.dormindo(), "Tapa tira o sono por mais tempo")
	# Obra nova longe daqui com ele a caminho do feno: refaz a rota e dorme.
	conferir(levar_ate(v, "dormir", "indo"), "A caminho do feno")
	v.rotinas.bloquear(Rect2(-60, -60, 2, 2))
	so_tutu(v, 0.2)
	conferir(v.recanto.fazendo == "dormir" and v.recanto.desperto == 0.0, "Obra em outro canto não tira ele do caminho da cama")
	# Entrada fechada: sem rota, vive como sem recanto.
	v.recanto.largar()
	v.recanto.desperto = 0.0
	t.por_em(v.recanto.no_mundo(Vector2(0, 14)), 0.0)
	t.parar()
	var guarda = t.mapa
	for x in range(-9, 10):
		for z in range(-9, 10):
			t.mapa.set_point_solid(Vector2i(plano(v.recanto.predio.position).round()) + Vector2i(x, z))
	so_tutu(v, 5.0)
	conferir(v.recanto.fazendo == "" and v.recanto.desperto > 0.0 and guarda == t.mapa, "Sem caminho até lá, desiste e tenta mais tarde")
	await soltar(v)

# Prédio colado na frente com ele lá dentro (revisão): sai sozinho e segue a vida.
func testar_preso() -> void:
	var v = await ilha()
	var c = v.construcao
	var t = v.tutu
	var fechou := 0
	var saiu := 0
	seed(5)
	for vez in 400:
		if fechou >= 5:
			break
		var o := por(v, Recanto.TIPO, Vector2(6, 24) + Vector2.from_angle(randf() * TAU) * randf_range(18, 55), randf() * TAU)
		if o.is_empty():
			continue
		terminar(v, o)
		for tipo in ["Casa", "Celeiro", "Armazém"]:
			t.por_em(v.recanto.pose_no_mundo("dormir")[0], 0.0)
			t.parar()
			t.saindo = false
			var longe: float = Recanto.RAIO + c.fichas[tipo].raio_mundo() + randf_range(0.5, 0.8)
			var h := por(v, tipo, v.recanto.no_mundo(Vector2(0, longe)), o.modelo.rotation.y + PI)
			if h.is_empty():
				continue
			if t.saindo:
				fechou += 1
				so_tutu(v, 15.0)
				saiu += int(not v.recanto.dentro(plano(t.corpo.position)) and t.ir(v.cidade.praca.lugar(0.0, 14.0)))
			else:
				conferir(t.ir(v.cidade.praca.lugar(0.0, 14.0)), "Com passagem ele fica onde está")
			c.demolicao.demolir({predio=h.modelo, obra=h})
		c.demolicao.demolir({predio=o.modelo, obra=o})
	print("  entrada fechada %d vezes, saiu %d" % [fechou, saiu])
	conferir(fechou >= 3 and saiu == fechou, "Prédio que fecha a entrada com ele dentro: sai em linha reta e volta a andar pela vila")
	await soltar(v)

func por(v, tipo: String, q: Vector2, giro: float) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	c.angulo = giro
	c.giro_manual = true
	var p = v.solo_em(Vector3(q.x, 0, q.y))
	if p != null:
		c.atualizar(p)
	if p == null or not c.local_livre:
		c.cancelar()
		return {}
	c.confirmar()
	return c.obras.back()

func testar_demolir() -> void:
	var v = await ilha()
	var t = v.tutu
	ganhar_todos(v)
	for o_que in ["", "dormir", "novelo"]:
		var o := pronto(v)
		conferir(v.recanto.postos.size() == 3 and o.modelo.has_node("Novelo"), "Recanto novo já vem com os brinquedos que ele tinha")
		conferir(not o.is_empty() and v.recanto.predio == o.modelo, "Recanto de pé")
		if o_que != "":
			conferir(levar_ate(v, o_que), "Tutu em " + o_que)
			so_tutu(v, 1.5)
		var madeira: int = v.lenha.pilhas.values().reduce(func(s, p): return s + (p.quantidade if p.tipo == "madeira" else 0), 0)
		var a := {predio=o.modelo, obra=o}
		var volta: Dictionary = v.construcao.demolicao.demolir(a)
		var agora: int = v.lenha.pilhas.values().reduce(func(s, p): return s + (p.quantidade if p.tipo == "madeira" else 0), 0)
		conferir(volta.madeira == 3 and volta.pedra == 2 and agora - madeira == 3, "Demolir devolve metade: 3 madeiras e 2 pedras")
		conferir(v.recanto.predio == null and v.recanto.postos.is_empty() and v.recanto.fazendo == "" and not v.recanto.existe(), "Recanto some, Tutu solto")
		v.rotinas.noite = false
		t.passeio = 0.0
		so_tutu(v, 10.0)
		conferir((t.animacao.peso == 0.0 or t.vida.fazendo != "") and not v.rotinas.mapa.is_point_solid(Vector2i(plano(o.alvo).round())) or Vector2i(plano(o.alvo).round()) in v.rotinas.temporarios, "O chão fica livre e ele de pé")
	# No meio da obra.
	var o := comecar(v)
	conferir(not v.construcao.demolicao.demolir({predio=o.modelo, obra=o}).is_empty() and not v.recanto.existe(), "Obra demolida libera outra")
	conferir(not comecar(v).is_empty(), "E dá pra começar de novo")
	await soltar(v)

func reabrir(d: Dictionary):
	var w = preload("res://avora.tscn").instantiate()
	root.add_child(w)
	w.set_physics_process(false)
	w.som.button_pressed = true
	await physics_frame
	conferir(Pronta.restaurar(w, d), "Save abre até o fim")
	w.rotinas.preparar_mapa()
	w.celeiros.consumindo = false
	return w

const CAMINHO := "user://recanto-teste.save"

func ida_e_volta(v) -> Dictionary:
	conferir(Arquivo.gravar(CAMINHO, Arquivo.capturar(v)), "Grava")
	return Arquivo.ler(CAMINHO)

func testar_salvar() -> void:
	var v = await ilha()
	var antigo := ida_e_volta(v)
	conferir(not antigo.is_empty() and not antigo.has("recanto"), "Sem recanto, nada novo no save")
	pronto(v)
	ganhar_todos(v)
	for o_que in ["dormir", "cochilar", "arranhar", "novelo", "peixe"]:
		levar_ate(v, o_que)
		so_tutu(v, 2.0)
		if o_que == "dormir":
			v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 50.0
		else:
			v.ciclo.hora = 300.0
		var resta: float = v.recanto.resta
		var d := ida_e_volta(v)
		conferir(d.has("recanto") and d.recanto.fazendo == o_que, "Salvo no meio de " + o_que)
		var w = await reabrir(d)
		conferir(w.recanto.predio != null and w.construcao.prontos.get(w.recanto.predio) == Recanto.TIPO, "O recanto volta de pé")
		conferir(w.recanto.fazendo == o_que and w.recanto.fase == "nele" and w.tutu.animacao.peso == 1.0 and (o_que == "dormir" or is_equal_approx(w.recanto.resta, resta)), o_que + ": continua de onde parou, já na pose")
		conferir(plano(w.tutu.corpo.position).distance_to(plano(v.tutu.corpo.position)) < 0.02, "No mesmo lugar")
		so_tutu(w, 1.0)
		conferir(w.recanto.fazendo == o_que, "E segue")
		w.tutu.chamar_tutu()
		for i in 60:
			w.tutu.atualizar(PASSO, w.solo_em(Vector3(6, 0, 24)))
		conferir(w.recanto.fazendo == "" and de_pe(w.tutu), "Chamado depois de abrir, ele vem de pé")
		conferir(w.recanto.tem == v.recanto.tem and w.recanto.postos.size() == 3, "Com os mesmos brinquedos")
		await soltar(w)
		if Recanto.Brinquedo.de(o_que) == "":
			continue
		# Save da primeira versão do recanto: brinquedo no prédio e nenhuma lista. Abre sem ele, com o Tutu de pé.
		for fase in ["indo", "entrando", "nele", "levantando"]:
			var velho := d.duplicate(true)
			velho.deus.conhecimentos = []
			velho.recanto.fase = fase
			velho.recanto.proxima = -0.01
			Arquivo.gravar(CAMINHO, velho)
			w = await reabrir(Arquivo.ler(CAMINHO))
			var ok: bool = w.recanto.tem.is_empty() and w.recanto.fazendo == "" and w.tutu.animacao.pose == "" and w.tutu.animacao.peso == 0.0
			so_tutu(w, 1.0)
			ok = ok and w.recanto.fazendo == "" and w.recanto.proxima > 100.0 and w.tutu.ir(Vector2(6, 40))
			w.recanto.proxima = 0.0
			w.rotinas.noite = true
			w.tutu.parar()
			w.tutu.espera = 9999.0
			so_tutu(w, 40.0)
			conferir(ok and w.recanto.dormindo(), "Save antigo em %s, %s: sem brinquedo, de pé, e de noite dorme" % [o_que, fase])
			await soltar(w)
	# A caminho: volta sem estado e recomeça sozinho.
	levar_ate(v, "dormir", "indo")
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 50.0
	var x = await reabrir(ida_e_volta(v))
	x.rotinas.noite = true
	so_tutu(x, 40.0)
	conferir(x.recanto.dormindo(), "Salvo a caminho da cama: chega e dorme")
	await soltar(x)
	# Demolido: o que ele tem continua dele depois de abrir.
	v.construcao.demolicao.demolir({predio=v.recanto.predio, obra=v.construcao.historico.filter(func(h): return h.tipo == Recanto.TIPO)[0]})
	x = await reabrir(ida_e_volta(v))
	conferir(x.recanto.predio == null and x.recanto.tem.size() == 3, "Sem recanto, os brinquedos ficam guardados no save")
	pronto(x)
	conferir(x.recanto.postos.size() == 3, "E voltam no próximo")
	await soltar(x)
	pronto(v)
	# Obra pela metade.
	v.construcao.demolicao.demolir({predio=v.recanto.predio, obra=v.construcao.historico.filter(func(h): return h.tipo == Recanto.TIPO)[0]})
	var o := comecar(v)
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, 20.0)
	var y = await reabrir(ida_e_volta(v))
	conferir(y.recanto.predio == null and y.recanto.existe() and is_equal_approx(y.construcao.obras.back().feito, 20.0), "Obra pela metade volta pela metade")
	await soltar(y)
	# Save de antes do recanto e campo estragado.
	var z = await reabrir(antigo)
	conferir(z.recanto.predio == null and z.recanto.fazendo == "", "Save de antes abre sem recanto")
	pronto(z)
	conferir(z.recanto.predio != null, "E dá pra construir nele")
	await soltar(z)
	for ruim in [{}, {fazendo="voar", fase="nele", resta=1.0, proxima=1.0, desperto=0.0}, {fazendo="dormir", fase="nele", resta=INF, proxima=1.0, desperto=0.0}, {fazendo="", fase="", resta="1", proxima=1.0, desperto=0.0},
			{fazendo="", fase="", resta=0.0, proxima=1.0, desperto=0.0, jeito=3}, {fazendo="novelo", fase="nele", resta=0.0, proxima=1.0, desperto=0.0, jeito="morder"}]:
		var d := antigo.duplicate(true)
		d.recanto = ruim
		Arquivo.gravar(CAMINHO, d)
		conferir(Arquivo.ler(CAMINHO).is_empty(), "Campo estragado é recusado")
	await soltar(v)

func testar_visitas() -> void:
	var v = await ilha(20)
	var r = v.rotinas
	pronto(v)
	v.tutu.espera = 9999.0
	var visitas := {}
	var juntos := 0
	var pior := {}
	for i in roundi(420.0 / 0.1):
		v._physics_process(0.1)
		v.ciclo.hora = 300.0
		var agora := 0
		for m in r.moradores:
			if not m.corpo.visible:
				continue
			var p := plano(m.corpo.position)
			if v.recanto.dentro(p) and v.recanto.ate_o_solido(v.recanto.local(p)) > 0.0:
				agora += 1
				if m.estado == "passeio_pausa":
					visitas[m] = true
				pior[m] = pior.get(m, 0.0) + 0.1
			else:
				pior[m] = 0.0
			if pior[m] > 40.0:
				conferir(false, "Alguém ficou preso lá dentro (%s)" % m.estado)
				pior[m] = -9999.0
		juntos = maxi(juntos, agora)
	print("Em 7 min: %d visitantes, no máximo %d de uma vez" % [visitas.size(), juntos])
	conferir(visitas.size() >= 2 and juntos <= 8, "Quem passeia visita o Tutu, poucos por vez")
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 5.0
	r.noite = true
	conferir(range(40).all(func(_i): return v.recanto.visita(plano(v.recanto.predio.position)) == null), "De noite ninguém visita")
	await soltar(v)

# A brincadeira não pode tirar o Tutu da madeira: dois minutos de dia, com e sem recanto.
func testar_madeira() -> void:
	var trazida := []
	for com in [false, true]:
		var v = await ilha()
		for a in v.deus.tutu.acoes:
			v.deus.tutu.acoes[a].vontade = 1.0 if a == "madeira" else 0.0
		if com:
			pronto(v)
			v.recanto.proxima = 100.0
		Pronta.estoque(v).madeira = 0
		v.armazens.saldo(Pronta.armazem(v), "madeira").quantidade = 0
		seed(5)
		var soma := 0
		for i in roundi(660.0 / PASSO):
			v.tutu.atualizar(PASSO, null)
			var s = v.armazens.saldo(Pronta.armazem(v), "madeira")
			soma += s.quantidade
			s.quantidade = 0
		trazida.append(soma)
		await soltar(v)
	print("Madeira do Tutu num dia: %d sem recanto, %d com" % trazida)
	conferir(trazida[1] >= trazida[0] * 0.7, "Com o recanto ele ainda traz quase a mesma madeira de dia")
