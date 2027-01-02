extends "res://tests/bem_e_mal_sim.gd"
# Partidas malucas: o jogador automático cuida da vila e, por cima, uma mão faz coisas ao acaso pelo mouse de verdade (pegar, largar,
# arremessar, os quatro milagres, construir, demolir, trocar ofício, pausar, mudar a velocidade, salvar e abrir). O jogo roda pelo laço
# do próprio motor, como no PC, e a cada tanto confere material, reservas, gente parada, vida e o que está no ar.
# SEMENTE=1 PARTIDA=60 [MONTADA=150] [CALMA=8] godot --headless --fixed-fps 60 --path godot --script res://tests/maluca_sim.gd
# PARTIDA: minutos de jogo. MONTADA: começa com a cidade dos testes de FPS e tantos moradores, em vez da partida nova. CALMA: segundos de
# jogo entre um ato e outro, em média. SO=ato,ato faz só estes. Cada falha sai com o minuto e os últimos atos; a mesma SEMENTE repete os
# mesmos sorteios. Termina com RESULTADO e código 1 se houve falha.
const PRONTO := 1.0 / 60
const TELA := Vector2(720, 405)
static var PARTIDA := float(OS.get_environment("PARTIDA")) if OS.get_environment("PARTIDA") != "" else 60.0
static var MONTADA := int(OS.get_environment("MONTADA"))
static var CALMA := float(OS.get_environment("CALMA")) if OS.get_environment("CALMA") != "" else 8.0
var so := OS.get_environment("SO").split(",", false)
var dado := RandomNumberGenerator.new()
var jogo
var v
var caminho_do_save := ""
var falhas := {}
var feitos_por_ato := {}
var ultimos := []
var maior := 0
var menor := 9999
var saves := 0
var mortes := 0
# O livro-caixa do material.
var caixa := {}
var livre_de_conta := 0
var desde := {}
var passos := 0
var fim_da_partida := false

func minuto() -> float:
	return v.ciclo.simulado / 60.0

func falha(chave: String, texto: String) -> void:
	if not falhas.has(chave):
		falhas[chave] = 0
	falhas[chave] += 1
	if falhas[chave] <= 4:
		print("FALHA [%s] min %.2f passo %d: %s | atos: %s" % [chave, minuto(), passos, texto, " > ".join(ultimos)])

# --- O que tem de valer sempre -------------------------------------------------------------------------

func e_pedra(n: Node3D) -> bool:
	return n.scene_file_path.ends_with("/pedra.glb")

# Madeira e pedra em tudo que não é fonte: pilha, armazém, costas, obra, rua. `partes` diz quanto em cada lugar, pra falha contar onde foi.
var partes := {}
func contar() -> Dictionary:
	partes = {}
	var s := {madeira = 0, pedra = 0, trigo = 0}
	var por := func(onde: String, tipo: String, q: int) -> void:
		if q != 0:
			s[tipo] += q
			partes[onde + " " + tipo] = partes.get(onde + " " + tipo, 0) + q
	for p in v.lenha.pilhas.values():
		por.call("chão", p.tipo, p.quantidade)
	for l in v.armazens.locais.values():
		por.call("armazém", "madeira", l.madeira.quantidade)
		por.call("armazém", "pedra", l.pedra.quantidade)
	por.call("celeiro", "trigo", v.celeiros.total())
	for m in v.rotinas.moradores:
		if m.carga > 0:
			por.call("costas", m.tipo, m.carga)
		if m.madeira > 0:
			por.call("braços", m.material, m.madeira)
		if m.frete.get("retirado", false):
			por.call("frete", m.frete.tipo, m.frete.qtd)
		por.call("costas", "trigo", m.trigo)
	for o in v.construcao.historico + v.construcao.obras.filter(func(o): return o.has("reforma")):
		if o.has("entregue"):
			for t in o.entregue:
				por.call(("obra " if o in v.construcao.obras else "pronto ") + o.tipo, t, o.entregue[t])
		elif o.tipo == "Estrada":
			for k in o.trechos:
				por.call("rua", v.construcao.material_da_estrada(o), int(o.cobra[k] and o.pagos[k] and not o.gratis[k]))
	for n in v.construcao.prontos:
		if is_instance_valid(n):
			var mais := da_melhoria(n)
			por.call("melhoria", "madeira", mais.x)
			por.call("melhoria", "pedra", mais.y)
	return s

func onde_mudou(antes: Dictionary, tipo: String) -> String:
	var lista := []
	for k in antes.merged(partes):
		if k.ends_with(" " + tipo) and antes.get(k, 0) != partes.get(k, 0):
			lista.append("%s %d→%d" % [k, antes.get(k, 0), partes.get(k, 0)])
	return ", ".join(lista)

# O que a melhoria já pronta custou (a que está em obra conta pelo `entregue`). Nascido melhorado, o custo já é o da obra.
func da_melhoria(n: Node3D) -> Vector2i:
	if not n.has_meta("nivel") or v.construcao.historico.any(func(o): return o.modelo == n and o.has("nivel")):
		return Vector2i.ZERO
	return v.construcao.MELHORIAS[n.get_meta("nivel")].custo

func fontes() -> Dictionary:
	var f := {}
	for n in v.rotinas.reservas:
		f[n] = [v.rotinas.reservas[n], e_pedra(n), n in v.milagres.incendios, n in v.mata.mudas, n.position.snapped(Vector3.ONE * 0.1)]
	return f

func conferir_material() -> void:
	livre_de_conta = maxi(livre_de_conta, limpou)
	limpou = 0
	var s := contar()
	var f := fontes()
	if not caixa.is_empty() and livre_de_conta <= 0:
		for t in ["madeira", "pedra"]:
			var veio := 0
			var sumiu := 0
			var quais := []
			for n in caixa.fontes:
				var antes: Array = caixa.fontes[n]
				if antes[1] != (t == "pedra"):
					continue
				if f.has(n):
					# Muda que cresceu rende mais.
					if f[n][0] < antes[0]:
						veio += antes[0] - f[n][0]
						quais.append([antes, f[n][0]])
				elif antes[2] or (t == "madeira" and antes[4].distance_to(v.tutu.corpo.position) < 5.0):
					# Queimou, ou o Tutu ganhou da mão e comeu.
					sumiu += antes[0]
				else:
					veio += antes[0]
					quais.append(antes)
			# O que voava por cima do mar e afundou, e a lenha da noite.
			var mudou: int = s[t] - caixa.soma[t] + no_mar(t) + (na_lareira() if t == "madeira" else 0)
			# O bloco da Pedreira nasce na mão do mineiro.
			var da_pedreira := 0
			if t == "pedra":
				for m in v.rotinas.moradores:
					da_pedreira += maxi(0, m.carga - caixa.mineiros.get(m, m.carga))
			if (mudou < veio - sumiu or mudou > veio + sumiu or (sumiu == 0 and mudou != veio)) and not (t == "pedra" and mudou > veio and mudou <= veio + da_pedreira):
				falha("material " + t, "%s mudou %d e saiu das fontes %d (queimou %d, pedreira %d) %s %s" % [t, mudou, veio, sumiu, da_pedreira, quais, onde_mudou(caixa.partes, t)])
	livre_de_conta = maxi(0, livre_de_conta - 1)
	var mineiros_agora := {}
	for m in v.rotinas.moradores:
		if m.fonte in v.pedreiras.locais:
			mineiros_agora[m] = m.carga
	caixa = {soma = s, partes = partes, fontes = f, mineiros = mineiros_agora, voando = voando(), lenha = lenha()}

# Cada coisa no ar: {o nó: [tipo, quanto, onde vai estar no próximo passo]}.
func voando() -> Dictionary:
	var d := {}
	for n in v.voos:
		if not is_instance_valid(n):
			continue
		var onde: Vector3 = n.position + v.voos[n] * 3.0 / 60.0
		if n in v.lenha.pilhas:
			d[n] = [v.lenha.pilhas[n].tipo, v.lenha.pilhas[n].quantidade, onde]
		elif n in v.rotinas.reservas:
			d[n] = ["pedra" if e_pedra(n) else "madeira", v.rotinas.reservas[n], onde]
	return d

# Quantas casas a lenha já esquentou nesta volta (lareira.gd).
func lenha() -> Array:
	var l = v.lareira
	return [l.paga, l.cobradas.size() - l.frias.size()]

func na_lareira() -> int:
	var agora := lenha()
	return v.lareira.CONSUMO * (agora[1] - (caixa.lenha[1] if caixa.lenha[0] == agora[0] else 0))

func no_mar(tipo: String) -> int:
	var soma := 0
	for n in caixa.voando:
		var c: Array = caixa.voando[n]
		if c[0] == tipo and (not is_instance_valid(n) or n.is_queued_for_deletion()) and v.solo_em(c[2]) == null:
			soma += c[1]
	return soma

# Passa de tantos segundos seguidos? `chave` some quando deixa de valer.
func dura(chave, vale: bool, segundos: float) -> bool:
	if not vale:
		desde.erase(chave)
		return false
	if not desde.has(chave):
		desde[chave] = v.ciclo.simulado
	return v.ciclo.simulado - desde[chave] > segundos

func nome(m) -> String:
	return "%d %s%s %s/%s" % [m.id, "criança" if m.crianca else "idoso" if m.idoso else "adulto", " f" if m.mulher else "", m.oficio, m.estado]

func conferir_reservas() -> void:
	var r = v.rotinas
	var donos := {}
	for m in r.moradores:
		donos[m.get_instance_id()] = m
	var do_tutu := [v.tutu.get_instance_id(), v.tutu.ajuda.get_instance_id(), v.tutu.coletor.get_instance_id()]
	var saldos := {}
	for n in v.lenha.pilhas:
		saldos[v.lenha.pilhas[n]] = "pilha de " + v.lenha.pilhas[n].tipo
	for n in v.armazens.locais:
		for t in ["madeira", "pedra"]:
			saldos[v.armazens.saldo(n, t)] = "armazém " + t
	for n in v.celeiros.locais:
		saldos[v.celeiros.locais[n]] = "celeiro"
	for s in saldos:
		if s.reservado > s.quantidade:
			if dura(["mais", s], true, 1.0):
				falha("reserva maior que o estoque", "%s tem %d e reservou %d" % [saldos[s], s.quantidade, s.reservado])
		else:
			desde.erase(["mais", s])
		for id in s.reservas:
			var m = donos.get(id)
			var certo: bool = id in do_tutu or (m != null and (m.saldo == s or (m.frete.get("saldo") == s and not m.frete.retirado)))
			if dura(["r", s, id], not certo and s.reservas[id] > 0, 5.0):
				falha("reserva presa", "%s: %d de %s" % [saldos[s], s.reservas[id], "ninguém" if m == null else nome(m)])
		for id in s.entradas:
			var m = donos.get(id)
			var certo: bool = id in do_tutu or (m != null and m.entrega == s)
			if dura(["e", s, id], not certo and s.entradas[id] > 0, 5.0):
				falha("vaga presa", "%s: %d de %s" % [saldos[s], s.entradas[id], "ninguém" if m == null else nome(m)])
	for n in v.creches.locais:
		var m = v.creches.cuidador(n)
		if m != null and (m not in r.moradores or m.cuida != n):
			falha("cuidador preso", "creche com quem não cuida")
	var vagas := {}
	var obras := {}
	for o in v.construcao.obras:
		obras[o.placa] = true
	for m in r.moradores:
		if m.par != null and (m.par not in r.moradores or m.par.par != m):
			falha("par preso", nome(m))
		if m.pedreira != null and (not is_instance_valid(m.pedreira) or m.pedreira not in v.pedreiras.locais):
			falha("pedreira presa", nome(m))
		if m.pedreira != null and vagas.has([m.pedreira, m.corte]):
			falha("vaga da pedreira repetida", nome(m))
		vagas[[m.pedreira, m.corte]] = true
		if m.creche != null:
			if m.creche not in v.creches.locais:
				falha("creche presa", nome(m))
			if vagas.has([m.creche, m.posto]):
				falha("vaga da creche repetida", nome(m))
			vagas[[m.creche, m.posto]] = true
		if dura(["campo", m], m.campo != null and m.campo not in v.campos.lista, 2.0):
			falha("campo preso", nome(m))
		if m.casa != null and not is_instance_valid(m.casa):
			falha("casa presa", nome(m))
		if dura(["obra", m], not m.obra.is_empty() and not obras.has(m.obra.placa), 2.0):
			falha("obra presa", nome(m))
	for o in v.construcao.obras:
		if dura(["aj", o.placa], o.get("ajudante", 0) is int and o.get("ajudante", 0) != 0 and not donos.has(o.get("ajudante", 0)), 10.0):
			falha("ajudante preso", o.tipo)
	for n in v.construcao.prontos:
		if is_instance_valid(n) and v.construcao.ficha_de(n).vagas > 0 and r.moradores_da_casa(n).size() > r.vagas_de(n):
			if dura(["cheia", n], true, 60.0):
				falha("casa com gente demais", "%d em %d" % [r.moradores_da_casa(n).size(), r.vagas_de(n)])
				desde.erase(["cheia", n])

# Os prédios em cujo lote, na forma de verdade dele, o ponto está.
func perto_de(p: Vector3) -> Array:
	return v.construcao.historico.filter(func(o): return o.tipo != "Estrada" and is_instance_valid(o.modelo) and v.construcao.no_lote(o.lote, v.rotinas.plano(p))).map(func(o): return o.tipo)

const PODE_FICAR := ["em_casa", "praca", "rezar", "creche", "lavrar", "construir", "trabalhar", "livre", "espera", "passeio_pausa", "plantar"]
var onde_estava := {}

func conferir_gente() -> void:
	var r = v.rotinas
	for m in r.moradores:
		if not is_instance_valid(m.corpo):
			falha("corpo sumiu", nome(m))
			continue
		var c: Node3D = m.corpo
		var p: Vector3 = c.position
		if not (m.vital.parte > 0.0 and m.vital.parte <= 1.0) or is_nan(m.vital.parte):
			falha("vida fora da conta", "%s %f" % [nome(m), m.vital.parte])
		if m.vital.parte < 1.0 and m not in v.vida.feridos:
			falha("ferido fora da lista", nome(m))
		if not p.is_finite() or not c.basis.is_finite():
			falha("posição quebrada", nome(m))
			continue
		var no_ar: bool = c in v.voos or c == v.segurado or c == v.tutu.carga
		if not no_ar and c.visible:
			var solo = v.relevo.pisar_em(p)
			if dura(["altura", m], solo == null or absf(solo.y - p.y) > 1.2, 3.0) and m.estado not in ["rezar", "subir"]:
				falha("no alto ou enterrado", "%s a %.1f do chão" % [nome(m), 99.0 if solo == null else p.y - solo.y])
				desde.erase(["altura", m])
		if dura(["suspenso", m], m.estado == "suspenso" and not no_ar, 2.0) or dura(["caido", m], m.estado == "caido", 15.0) or dura(["fogo", m], m.estado == "em_chamas", 12.0):
			falha("estado que não acaba", nome(m))
			for k in ["suspenso", "caido", "fogo"]:
				desde.erase([k, m])
		if dura(["chama", m], (m.chamas != null) != (m.estado == "em_chamas"), 1.0):
			falha("chama solta", nome(m))
		var ali: Array = onde_estava.get(m, [Vector3.INF, 0.0])
		if no_ar or p.distance_to(ali[0]) > 0.6 or (m.caminho.is_empty() and m.estado in PODE_FICAR):
			onde_estava[m] = [p, v.ciclo.simulado]
		elif v.ciclo.simulado - ali[1] > 45.0:
			falha("travado", "%s há 45 s em %s, caminho %d, sem_progresso %.1f" % [nome(m), p.snapped(Vector3.ONE * 0.1), m.caminho.size(), m.sem_progresso])
			onde_estava[m] = [p, v.ciclo.simulado]
	for quem in v.vida.feridos:
		if quem != v.tutu and quem not in r.moradores:
			falha("morto na lista de feridos", "")
	for m in onde_estava.keys():
		if m not in r.moradores:
			onde_estava.erase(m)
	var t = v.tutu
	if not (t.vital.parte >= 0.0 and t.vital.parte <= 1.0):
		falha("vida do Tutu fora da conta", str(t.vital.parte))
	if t.vital.parte <= 0.0 and not v.vida.recuperando:
		falha("Tutu zerado sem se recuperar", "")
	if v.vida.recuperando:
		if t.carga != null or t.ajuda.ocupado() or is_instance_valid(t.vitima) or is_instance_valid(t.arvore) or t.coco.ativo() or t.milagre.ativo() or t.brincadeira.ativa() or t.seguir > 0.0:
			if dura("tutu age", true, 1.0):
				falha("Tutu se recuperando e fazendo outra coisa", "carga %s ajuda %s vítima %s árvore %s coco %s milagre %s brinca %s segue %.1f" % [t.carga, t.ajuda.ocupado(), t.vitima, t.arvore, t.coco.ativo(), t.milagre.ativo(), t.brincadeira.ativa(), t.seguir])
				desde.erase("tutu age")
		else:
			desde.erase("tutu age")
	if dura("tutu recupera", v.vida.recuperando and not v.vida.deitado, 150.0):
		falha("Tutu não chega a deitar", "em %s" % t.corpo.position)
		desde.erase("tutu recupera")

func conferir_coisas() -> void:
	for k in desde.keys():
		if k is Array and k[0] == "voo" and (not is_instance_valid(k[1]) or k[1] not in v.voos):
			desde.erase(k)
	for n in v.voos.keys():
		if not is_instance_valid(n):
			falha("no ar e não existe", "")
			continue
		if dura(["voo", n], not v.milagres.gravidade.aberta, 40.0):
			falha("nunca pousa", "%s em %s, esfera %s" % [n.name, n.position, v.milagres.gravidade.tem(n)])
			desde.erase(["voo", n])
	for n in v.lenha.pilhas:
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			falha("pilha que não existe", "")
			continue
		if v.lenha.pilhas[n].quantidade <= 0 or v.lenha.pilhas[n].quantidade > v.lenha.LIMITES[v.lenha.pilhas[n].tipo]:
			falha("pilha com quantidade errada", str(v.lenha.pilhas[n].quantidade))
		var solta: bool = n not in v.voos and n != v.segurado and n != v.tutu.carga
		# O templo é redondo: no canto do quadrado dele a pilha está do lado de fora.
		var dentro: bool = solta and v.predio_embaixo(v.rotinas.plano(n.position), -0.3) != null and not perto_de(n.position).is_empty() and v.armazens.proximo(v.rotinas.plano(n.position)) == null and v.celeiros.proximo(v.rotinas.plano(n.position)) == null
		if dura(["dentro", n], dentro, 20.0):
			falha("pilha dentro de prédio", "%d de %s em %s, %s" % [v.lenha.pilhas[n].quantidade, v.lenha.pilhas[n].tipo, n.position, perto_de(n.position)])
			desde.erase(["dentro", n])
		var solo = v.solo_em(n.position)
		if dura(["pilha alta", n], solta and (solo == null or absf(solo.y - n.position.y) > 1.0), 5.0):
			falha("pilha no alto ou enterrada", "%s %s" % [n.position, solo])
			desde.erase(["pilha alta", n])
	for n in v.rotinas.reservas:
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			falha("fonte que não existe", "")
		elif v.rotinas.reservas[n] < 0:
			falha("fonte negativa", "")
		elif e_pedra(n) and n not in v.voos and n != v.segurado and dura(["pedra", n], n.position.y < -3.0 or n.position.y > 60.0, 5.0):
			falha("pedra perdida", str(n.position))
	var g = v.milagres.gravidade
	if g.aberta and (g.carga() > g.CABEM or (g.com_gente() and g.itens.any(func(i): return i.m == null)) or (not g.com_gente() and g.itens.any(func(i): return i.m != null))):
		falha("esfera fora da regra", str(g.carga()))
	if g.aberta and v.milagres.escolha != "Gravidade":
		falha("esfera aberta sem o milagre na mão", v.milagres.escolha)
	if v.rotinas.fe < -0.001 or is_nan(v.rotinas.fe):
		falha("fé negativa", str(v.rotinas.fe))

# Comparar antes e depois de salvar e abrir.
func retrato() -> Dictionary:
	var s := contar()
	var f := {madeira = 0, pedra = 0}
	for n in v.rotinas.reservas:
		f["pedra" if e_pedra(n) else "madeira"] += v.rotinas.reservas[n]
	var gente := {}
	for m in v.rotinas.moradores:
		gente[m.id] = [snappedf(m.vital.parte, 0.0001), m.oficio, m.carga, m.trigo, m.casa != null, m.creche != null, m.cuida != null, m.par.id if m.par != null else 0, m.pedreira != null, m.crianca, m.idoso, m.gravida_ate >= 0.0]
	return {solto = s, fontes = f, gente = gente, tutu = snappedf(v.tutu.vital.parte, 0.0001), recuperando = v.vida.recuperando, fe = snappedf(v.rotinas.fe, 0.01), alinhamento = v.deus.alinhamento,
		obras = v.construcao.obras.size(), predios = v.construcao.prontos.size(), nevoas = v.milagres.cura.nevoas.size(), chuvas = v.milagres.chuvas.size(), vedados = v.mata.vedados.size(), automatico = v.cidade.automatico.hash()}

# --- A mão ---------------------------------------------------------------------------------------------

func quadros(n: int) -> void:
	for i in n:
		await physics_frame
		await depois_do_passo()

func evento(p: Vector2, botao := -1) -> void:
	var e: InputEventMouse = InputEventMouseMotion.new() if botao < 0 else InputEventMouseButton.new()
	e.position = p
	if botao < 0:
		e.relative = p - v.cursor
	if botao >= 0:
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = botao == 1
	v.eventos.append(e)

func na_tela(p: Vector3) -> Vector2:
	return v.camera.unproject_position(p)

func olhar(p: Vector3, longe := 24.0) -> void:
	v.destino_da_camera = null
	v.ancora = null
	v.alvo = p
	v.distancia = longe
	v.inclinacao = dado.randf_range(0.5, 1.2)
	v.giro = dado.randf() * TAU
	v.atualizar_camera()

func algum(lista: Array) -> Variant:
	return null if lista.is_empty() else lista[dado.randi() % lista.size()]

func chao(perto: Vector3, raio: float) -> Vector3:
	for k in 20:
		var q := perto + Vector3.RIGHT.rotated(Vector3.UP, dado.randf() * TAU) * dado.randf() * raio
		var solo = v.solo_em(q)
		if solo != null and v.alcance.alcanca(v.rotinas.plano(solo)):
			return solo
	return v.centro_da_praca()

func lugar_qualquer() -> Vector3:
	match dado.randi() % 6:
		0, 1:
			var m = algum(v.rotinas.moradores.filter(func(x): return x.corpo.visible))
			if m != null:
				return m.corpo.position
		2:
			var p = algum(v.construcao.prontos.keys())
			if p != null:
				return p.position
		3:
			var n = algum(v.lenha.pilhas.keys())
			if n != null:
				return n.position
		4:
			var o = algum(v.construcao.obras)
			if o != null:
				return v.solo_em(o.alvo) if v.solo_em(o.alvo) != null else v.centro_da_praca()
	return chao(v.centro_da_praca(), 35.0)

# Prédio novo tira a árvore que estava no lugar: a madeira dela não volta, e é assim mesmo.
static var limpou := 0
static func construir(w, tipo: String, centro: Vector3 = w.patio_da_vila()) -> bool:
	limpou = 2
	return super(w, tipo, centro)

# Leva o mouse de um ponto ao outro em tantos quadros.
func levar(a: Vector3, b: Vector3, n: int) -> void:
	for k in n:
		evento(na_tela(a.lerp(b, float(k + 1) / n)))
		await quadros(1)

func esperar_mao() -> bool:
	# Nada na mão antes de começar outro ato.
	if v.segurado != null or v.milagres.escolha != "" or v.construcao.tipo != "" or v.milagres.gravidade.aberta:
		v.cancelar()
		await quadros(3)
	return true

func pegar(alvo: Node3D) -> bool:
	olhar(alvo.position)
	await quadros(2)
	if not is_instance_valid(alvo):
		return false
	evento(na_tela(alvo.position + Vector3.UP * 0.5))
	await quadros(2)
	if not is_instance_valid(alvo):
		return false
	evento(na_tela(alvo.position + Vector3.UP * 0.5), 1)
	await quadros(2)
	if v.segurado == null:
		evento(v.cursor, 0)
		await quadros(1)
		return false
	return true

func largar_mao(onde: Vector3, rapido: bool) -> void:
	var de: Vector3 = v.segurado.position if is_instance_valid(v.segurado) else onde
	if rapido:
		await levar(de, de.lerp(onde, 0.3), 12)
		await levar(de.lerp(onde, 0.3), onde, 5)
	else:
		await levar(de, onde, 25)
		for k in 12:
			evento(na_tela(onde))
			await quadros(1)
	evento(na_tela(onde), 0)
	await quadros(2)
	if v.segurado != null:
		# Um clique a mais: quem ficou na mão sai no segundo.
		evento(v.cursor, 1)
		await quadros(3)
		evento(v.cursor, 0)
		await quadros(2)
	if v.segurado != null and dado.randf() < 0.7:
		v.cancelar()
		await quadros(2)

func escolher_milagre(qual: String) -> bool:
	v.rotinas.fe = maxf(v.rotinas.fe, 130.0)
	v.milagres.mirar(null)
	evento(v.milagres.barra.get_node(qual).get_global_rect().get_center(), 1)
	evento(v.milagres.barra.get_node(qual).get_global_rect().get_center(), 0)
	await quadros(2)
	return v.milagres.escolha == qual

# --- Os atos -------------------------------------------------------------------------------------------

const ATOS := {pegar_gente = 6, jogar_gente = 3, pegar_coisa = 7, jogar_coisa = 5, chuva = 4, fogo = 4, cura = 5, gravidade = 9, gravidade_em_gente = 5, gravidade_na_borda = 4, fogo_no_tutu = 2, tudo_junto = 3,
	construir = 4, demolir = 4, oficio = 5, abrir = 5, velocidade = 4, pausa = 3, soltar_tudo = 3, esc = 3, chamar_tutu = 2, martelo_na_rua = 1, mar = 1}

func sortear_ato() -> String:
	var lista: Array = ATOS.keys().filter(func(a): return so.is_empty() or a in so)
	if v.rotinas.moradores.size() < 14:
		lista = lista.filter(func(a): return a not in ["jogar_gente", "fogo", "fogo_no_tutu", "mar", "tudo_junto"])
	var soma: int = lista.reduce(func(s, a): return s + ATOS[a], 0)
	var k := dado.randi() % soma
	for a in lista:
		k -= ATOS[a]
		if k < 0:
			return a
	return lista[0]

func agir_maluco() -> void:
	var ato := sortear_ato()
	ultimos.append("%s@%.2f" % [ato, minuto()])
	if ultimos.size() > 5:
		ultimos.pop_front()
	feitos_por_ato[ato] = feitos_por_ato.get(ato, 0) + 1
	await esperar_mao()
	await call("ato_" + ato)

func coisa() -> Node3D:
	var perto: Array = v.lenha.pilhas.keys() if dado.randf() < 0.55 and not v.lenha.pilhas.is_empty() else v.rotinas.reservas.keys()
	return algum(perto.filter(func(n): return n.visible and v.alcance.tem_o(n) and n not in v.voos))

func ato_pegar_gente() -> void:
	var m = algum(v.rotinas.moradores.filter(func(x): return x.corpo.visible and v.alcance.tem_o(x.corpo)))
	if m != null and await pegar(m.corpo):
		await largar_mao(chao(v.alvo, 9.0) if dado.randf() < 0.5 else v.alcance.prender(lugar_qualquer()), false)

func ato_jogar_gente() -> void:
	var m = algum(v.rotinas.moradores.filter(func(x): return x.corpo.visible and v.alcance.tem_o(x.corpo)))
	if m != null and await pegar(m.corpo):
		await largar_mao(chao(v.alvo, 9.0), true)

func ato_pegar_coisa() -> void:
	var n := coisa()
	if n != null and await pegar(n):
		await largar_mao(chao(v.alvo, 9.0) if dado.randf() < 0.4 else v.alcance.prender(lugar_qualquer()), false)

func ato_jogar_coisa() -> void:
	var n := coisa()
	if n != null and await pegar(n):
		await largar_mao(chao(v.alvo, 9.0), true)

func clicar_milagre(qual: String, onde: Vector3) -> void:
	olhar(onde)
	await quadros(1)
	if not await escolher_milagre(qual):
		return
	evento(na_tela(onde))
	await quadros(2)
	evento(na_tela(onde), 1)
	await quadros(3)
	evento(na_tela(onde), 0)
	await quadros(2)

func ato_chuva() -> void:
	await clicar_milagre("Chuva", v.alcance.prender(lugar_qualquer()))

func ato_cura() -> void:
	await clicar_milagre("Cura", v.alcance.prender(lugar_qualquer()))

func fogo_em(onde: Vector3) -> void:
	olhar(onde)
	await quadros(1)
	if not await escolher_milagre("Fogo"):
		return
	evento(na_tela(onde))
	await quadros(2)
	evento(na_tela(onde), 1)
	await quadros(6)
	if dado.randf() < 0.4:
		await levar(onde, chao(onde, 8.0), 5)
	evento(v.cursor, 0)
	await quadros(2)

func ato_fogo() -> void:
	await fogo_em(v.alcance.prender(lugar_qualquer()))

func ato_fogo_no_tutu() -> void:
	if not v.alcance.alcanca(v.rotinas.plano(v.tutu.corpo.position)):
		return
	if dado.randf() < 0.5:
		# Quase zerado: a próxima bola derruba.
		v.tutu.vital.parte = minf(v.tutu.vital.parte, 0.03)
		v.vida.feridos[v.tutu] = true
	await fogo_em(v.tutu.corpo.position)

func esfera(onde: Vector3) -> void:
	olhar(onde, 30.0)
	await quadros(1)
	if not await escolher_milagre("Gravidade"):
		return
	evento(na_tela(onde))
	await quadros(2)
	evento(na_tela(onde), 1)
	await quadros(dado.randi_range(10, 120))
	var ali := onde
	for k in dado.randi() % 4:
		var outro := chao(ali, 8.0)
		await levar(ali, outro, dado.randi_range(8, 60))
		ali = outro
		await quadros(dado.randi_range(1, 150))
	match dado.randi() % 7:
		0:
			v.cancelar()
		1:
			v.interromper_gesto()
		2:
			# Até o tempo acabar.
			await quadros(560)
			evento(v.cursor, 0)
		3, 4:
			await levar(ali, chao(ali, 14.0), 5)
			evento(v.cursor, 0)
		_:
			await quadros(15)
			evento(v.cursor, 0)
	await quadros(2)
	if dado.randf() < 0.2:
		await ato_abrir()

func ato_gravidade() -> void:
	var n := coisa()
	await esfera(n.position if n != null and dado.randf() < 0.7 else v.alcance.prender(lugar_qualquer()))

func ato_gravidade_em_gente() -> void:
	var m = algum(v.rotinas.moradores.filter(func(x): return x.corpo.visible and v.alcance.tem_o(x.corpo) and not x.crianca))
	if m != null:
		await esfera(m.corpo.position)

# O mouse além da folga: o centro para na borda e a roda puxa também o que está do lado de fora.
func ato_gravidade_na_borda() -> void:
	var rumo := Vector2.from_angle(dado.randf() * TAU)
	var meio: Vector2 = v.rotinas.plano(v.centro_da_praca())
	var d := 10.0
	while d < 90.0 and v.alcance.alcanca(meio + rumo * d):
		d += 1.0
	var solo = v.solo_em(Vector3(meio.x + rumo.x * (d + 3.0), 0, meio.y + rumo.y * (d + 3.0)))
	if solo != null:
		await esfera(solo)

# Névoa, fogo e esfera no mesmo lugar.
func ato_tudo_junto() -> void:
	var onde: Vector3 = v.alcance.prender(lugar_qualquer())
	await clicar_milagre("Cura", onde)
	await fogo_em(onde)
	if dado.randf() < 0.5:
		await clicar_milagre("Chuva", onde)
	await esfera(onde)

func ato_construir() -> void:
	var tipos := ["Casa", "Armazém", "Celeiro", "Campo", "Santuário", "Totem", "Creche", "Pedreira", "Poço", "Casa de Ofícios", "Templo", "Recanto do Tutu"]
	var tipo: String = algum(tipos.filter(func(t): return v.construcao.fichas.has(t) and not (v.construcao.fichas[t].unico and v.construcao.ja_tem(t))))
	construir(v, tipo, chao(v.centro_da_praca(), 30.0))

func ato_demolir() -> void:
	var c = v.construcao
	var o = algum(c.historico.filter(func(x): return x.tipo != "Estrada"))
	if o == null or c.prontos.size() < 6:
		return
	demolir_agora({predio = o.modelo, obra = o})

func demolir_agora(alvo: Dictionary) -> void:
	var c = v.construcao
	if alvo.is_empty() or not c.demolicao.alvo_valido(alvo):
		return
	var antes := contar()
	var some := {madeira = 0, pedra = 0}
	if not alvo.has("trecho"):
		# O posto nele, na reforma e na melhoria some da conta. O estoque do armazém volta inteiro, dentro do que ele promete.
		var mais := da_melhoria(alvo.predio) if is_instance_valid(alvo.predio) else Vector2i.ZERO
		var reforma: Dictionary = c.reforma_de(alvo.obra.modelo)
		for t in some:
			some[t] = alvo.obra.get("entregue", {}).get(t, 0) + (mais.x if t == "madeira" else mais.y) + reforma.get("entregue", {}).get(t, 0)
			if alvo.obra.modelo in v.armazens.locais:
				some[t] += v.armazens.locais[alvo.obra.modelo][t].quantidade
	var volta: Dictionary = c.demolicao.demolir(alvo)
	var depois := contar()
	for t in some:
		if not alvo.has("trecho") and depois[t] != antes[t] - some[t] + int(volta.get(t, 0)):
			falha("demolir não fecha a conta de " + t, "%s: prometeu %s, de %d a %d, tinha %d nele" % [alvo.obra.tipo, volta, antes[t], depois[t], some[t]])
	livre_de_conta = 2
	await quadros(2)

func ato_martelo_na_rua() -> void:
	var c = v.construcao
	var o = algum(c.historico.filter(func(x): return x.tipo == "Estrada"))
	if o == null:
		return
	var q: Vector2 = algum(Array(o.trilha))
	var solo = v.solo_em(Vector3(q.x, 0, q.y))
	if solo != null:
		await demolir_agora(c.demolicao.alvo_em(solo))

func ato_oficio() -> void:
	var m = algum(v.rotinas.moradores.filter(func(x): return not x.crianca and not x.idoso and v.oficios.disponivel(x)))
	if m != null:
		v.oficios.trocar(m, algum(["", "lenhador", "construtor", "agricultor", "pedreiro"]))

func ato_velocidade() -> void:
	v.definir_ritmo(dado.randi_range(1, 3))

func ato_pausa() -> void:
	v.definir_ritmo(0)
	await quadros(dado.randi_range(5, 60))
	if dado.randf() < 0.5:
		await ato_gravidade()
	v.definir_ritmo(3)

func ato_soltar_tudo() -> void:
	v.interromper_gesto()
	v.cancelar()

func ato_esc() -> void:
	# Pega, e desiste com Esc: volta ou cai ali.
	var n := coisa()
	if n != null and await pegar(n):
		await levar(n.position, chao(v.alvo, 8.0), 15)
		v.cancelar(dado.randf() < 0.5)
		await quadros(2)

func ato_chamar_tutu() -> void:
	v.tutu.chamar_tutu()

func ato_mar() -> void:
	var m = algum(v.rotinas.moradores.filter(func(x): return x.corpo.visible and v.alcance.tem_o(x.corpo)))
	if m != null and await pegar(m.corpo):
		v.segurado = null
		v.na_mao = false
		livre_de_conta = 3
		v.pousar(m.corpo, null, Vector3(0, -5, 0))

func ato_abrir() -> void:
	saves += 1
	# Nada na mão: o que está nela volta pra onde estava, e a comparação é com isso.
	var antes := retrato()
	var dados := Arquivo.capturar(v)
	if not Arquivo.gravar(caminho_do_save, dados):
		falha("não gravou", "")
		return
	if Arquivo.ler(caminho_do_save).is_empty():
		falha("save recusado", "o próprio save não abre")
		DirAccess.copy_absolute(caminho_do_save, caminho_do_save + ".recusado%d" % saves)
		return
	var ritmo: int = v.ritmo
	jogo.queue_free()
	await process_frame
	await process_frame
	jogo = null
	await abrir_jogo()
	v.definir_ritmo(maxi(1, ritmo))
	var depois := retrato()
	# Abrir já dá um passo: uma machadada passa uma unidade da árvore pras costas.
	var golpes: int = antes.fontes.madeira - depois.fontes.madeira + antes.fontes.pedra - depois.fontes.pedra
	for k in antes:
		if k == "gente":
			if antes.gente.size() != depois.gente.size():
				falha("save muda a gente", "%d e %d" % [antes.gente.size(), depois.gente.size()])
			for id in antes.gente:
				var x: Array = antes.gente[id]
				var y: Array = depois.gente.get(id, [])
				if not y.is_empty() and x[9] and not y[9]:
					# Fez anos entre uma conferência de idades e outra: o jogo aberto já conta adulto.
					x[9] = false
					y = y.duplicate()
					x[0] = y[0]
				if not x[9]:
					# Quem acabou de crescer larga a creche na conferência seguinte; aberto, já largou.
					x[5] = y[5] if not y.is_empty() else x[5]
				if not y.is_empty() and y[2] == x[2] + 1 and golpes > 0:
					golpes -= 1
					y = y.duplicate()
					y[2] = x[2]
				if y.is_empty() or absf(x[0] - y[0]) > 0.002 or x.slice(1) != y.slice(1):
					falha("save muda a pessoa", "%s virou %s" % [antes.gente[id], depois.gente.get(id)])
		elif k in ["fe", "tutu"] and absf(antes[k] - depois[k]) <= 0.05:
			pass
		elif k in ["solto", "fontes"] and antes.solto.madeira + antes.fontes.madeira == depois.solto.madeira + depois.fontes.madeira and antes.solto.pedra + antes.fontes.pedra == depois.solto.pedra + depois.fontes.pedra and antes.solto.trigo == depois.solto.trigo:
			pass
		elif k == "fontes" and antes[k].pedra == depois[k].pedra and depois[k].madeira - antes[k].madeira in [0, 1, 2]:
			# Muda crescendo no passo da abertura.
			pass
		elif antes[k] != depois[k]:
			falha("save muda " + k, "%s virou %s" % [antes[k], depois[k]])
	caixa = {}
	desde.clear()
	onde_estava.clear()

# --- A partida -----------------------------------------------------------------------------------------

func depois_do_passo() -> void:
	passos += 1
	if v == null or not is_instance_valid(v) or v.ritmo == 0:
		return
	if jogo.tela.visible:
		jogo.comecar()
	conferir_material()
	if passos % 20 == 0:
		conferir_coisas()
	if passos % 30 == 0:
		conferir_gente()
		conferir_reservas()
	if passos % 60 == 0:
		maior = maxi(maior, v.rotinas.moradores.size())
		menor = mini(menor, v.rotinas.moradores.size())

func abrir_jogo() -> void:
	jogo = Partida.instantiate()
	jogo.caminho = caminho_do_save
	root.add_child(jogo)
	v = jogo.vila
	v.som.button_pressed = true
	for i in 300:
		await physics_frame
		if jogo.carregado:
			break
	jogo.comecar()
	await physics_frame

func montar_cidade() -> void:
	var cidade = preload("res://cidade_cheia.gd").new(v)
	cidade.erguer()

func executar() -> void:
	trocar_numeros()
	var semente := int(OS.get_environment("SEMENTE"))
	dado.seed = semente
	seed(semente)
	preload("res://avora.gd").plantar_em = preload("res://praca.gd").REGIAO.centro
	caminho_do_save = "user://maluca-%d-%d.save" % [semente, OS.get_process_id()]
	await abrir_jogo()
	if MONTADA > 0:
		cidade_grande()
	v.definir_ritmo(3)
	var proximo := 30.0
	var cuidou := 0.0
	var ligou := dado.randf() < 0.5
	while minuto() < PARTIDA and not fim_da_partida:
		await quadros(1)
		if v.ciclo.simulado - cuidou >= 1.0 and v.ritmo > 0:
			cuidou = v.ciclo.simulado
			v.tempo = maxf(v.tempo, 61.0)
			administrar(v, v.rotinas.moradores.size())
			if ligou and v.oficios.automatico.liberado() and minuto() > 20.0:
				ligou = false
				v.cidade.automatico.ligado = true
		if v.ciclo.simulado >= proximo:
			proximo = v.ciclo.simulado + dado.randf_range(0.3, 1.7) * CALMA
			await agir_maluco()
			if v.ritmo == 0:
				v.definir_ritmo(3)
		if v.rotinas.moradores.size() < 2:
			falha("a vila acabou", "")
			break
	print("RESULTADO semente %d montada %d: %.1f min de jogo, gente de %d a %d (fim %d), %d saves abertos, atos %s, falhas %s" % [semente, MONTADA, minuto(), menor, maior, v.rotinas.moradores.size(), saves, feitos_por_ato, falhas])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_do_save))
	jogo.queue_free()
	await process_frame
	quit(1 if not falhas.is_empty() else 0)

# A vila grande: casas, campos e estoque prontos, e gente de toda idade.
func cidade_grande() -> void:
	var r = v.rotinas
	for tipo in ["Armazém", "Celeiro", "Templo", "Santuário", "Armazém", "Armazém", "Celeiro", "Celeiro", "Pedreira", "Creche", "Recanto do Tutu"]:
		pronto(tipo)
	var por_casa: int = v.construcao.fichas["Casa"].vagas
	for i in ceili(MONTADA * 1.25 / por_casa):
		pronto("Casa")
	while v.campos.cabem() < MONTADA * 1.2 and pronto("Campo"):
		pass
	while r.moradores.size() < MONTADA:
		var k: int = r.moradores.size()
		var m = r.nascer(r.casa_com_vaga())
		v.acomodar(m.corpo, m.corpo.position)
		v.familias.definir(m, k % 2 == 1, v.familias.anos_de_adulto(k) if k % 4 else fposmod(k * 0.618034, 1.0) * v.familias.INFANCIA)
	r.realojar()
	for s in v.armazens.locais.values():
		s.madeira.quantidade = 20
		s.pedra.quantidade = 20
	for s in v.celeiros.locais.values():
		s.quantidade = 150
	var adultos: int = MONTADA - v.familias.contar().criancas
	for alvo in [["agricultor", ceili(MONTADA / float(v.campos.POR_AGRICULTOR))], ["lenhador", lenhadores(MONTADA)], ["construtor", ceili(MONTADA / 7.0)], ["pedreiro", 6], ["reprodutor", roundi(adultos / REP)]]:
		for k in alvo[1]:
			designar(v, alvo[0], alvo[1])
	print("Montada: %d moradores, %d camas, %d campos, %d prédios" % [r.moradores.size(), v.construcao.capacidade(), v.campos.lista.size(), v.construcao.prontos.size()])

func pronto(tipo: String) -> bool:
	if not construir(v, tipo):
		print("Não coube ", tipo)
		return false
	var o: Dictionary = v.construcao.obras.back()
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	v.campos.atualizar(0.0)
	return true
