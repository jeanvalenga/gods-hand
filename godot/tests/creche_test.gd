extends SceneTree

# Creche (Jean e GPTÉCO, 28 dez): do Livro ao molde, as dez vagas por bairro, o dia no pátio, o que chama a criança de lá, o
# desconto da mãe (um por parto), martelo e save.
# Rodar: godot --headless --path godot --script res://tests/creche_test.gd [-- nome do caso]
const Pronta = preload("res://vila_pronta.gd")
const Modelo = preload("res://creche_modelo.gd")
const Arquivo = preload("res://arquivo.gd")
const CAMINHO := "user://teste-creche.save"
const TIPO := "Creche"
const DT := 0.1
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	preload("res://animo.gd").ligado = false
	testar.call_deferred()

func ilha():
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.construcao.fichas["Casa"].vagas = 30
	v.celeiros.consumindo = false
	v.mata.frutas.clear()
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	v.ciclo.hora = 120.0
	return v

func fim(v) -> void:
	v.queue_free()
	await process_frame

func andar(v, segundos: float, pronto := Callable()) -> bool:
	for i in roundi(segundos / DT):
		v._physics_process(DT)
		if pronto.is_valid() and pronto.call():
			return true
	return false

# Um prédio pronto, o mais perto que der de `perto` e a pelo menos `longe` metros.
func erguer(v, tipo: String, perto: Vector3, longe := 7.0, giro = null, pronta := true) -> Dictionary:
	var c = v.construcao
	if tipo == TIPO and "creche" not in v.deus.conhecimentos:
		v.deus.conhecimentos.append("creche")
	c.selecionar(tipo)
	if giro != null:
		c.angulo = giro
		c.giro_manual = true
	for k in 40:
		for i in 24:
			var p = v.solo_em(perto + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * (longe + 1.5 * k))
			if p == null:
				continue
			c.atualizar(p)
			if c.local_livre:
				c.confirmar()
				c.cancelar()
				var o: Dictionary = c.obras.back()
				if pronta:
					o.entregue = o.custo.duplicate()
					c.trabalhar(o, o.total)
				return o
	c.cancelar()
	return {}

# Uma criança com tantos segundos de vida; `pais` são números de gente.
func crianca(v, casa: Node3D, anos: float, pais: Array[int] = []):
	var m = v.familias.nascer(casa, pais, null, v.centro_da_praca())
	v.familias.definir(m, m.mulher, anos)
	m.tempo = 0.0
	return m

func casa_do_teste(v) -> Node3D:
	return v.construcao.casas_em_ordem()[0]

func criancas(v) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.crianca)

func no_patio(v) -> int:
	return v.rotinas.moradores.filter(func(m): return m.crianca and m.estado == "creche").size()

func testar_livro() -> void:
	var v = await ilha()
	conferir(not TIPO in v.construcao.catalogo.itens(), "Sem aprender, não aparece no menu")
	v.deus.essencia = 15
	conferir(v.essencia.aprender("creche") and v.deus.essencia == 0 and TIPO in v.construcao.catalogo.itens(), "15 de Essência ensina")
	conferir(v.construcao.fichas[TIPO].custo == Vector2i(12, 6), "12 madeiras e 6 pedras")
	var perto: Vector3 = casa_do_teste(v).position
	var a := erguer(v, TIPO, perto)
	var b := erguer(v, TIPO, perto)
	conferir(not a.is_empty() and not b.is_empty() and v.creches.locais.size() == 2, "Pode ter mais de uma")
	# De noite acendem só as duas janelas do pátio.
	v.ciclo.hora = 1000.0
	for i in 20:
		v.ceu.atualizar(0.5)
	var malha: Mesh = a.modelo.get_node("Predio").mesh
	conferir(v.ceu.janelas.has(malha) and v.ceu.janelas[malha].no.multimesh.visible_instance_count == 2 and preload("res://construcoes_modelo.gd").vidros[malha].get_aabb().end.z < -2.4, "De noite, as janelas do pátio das duas acendem")
	conferir(v.rotinas.moradores.all(func(m): return m.crianca or v.oficios.lugar_de(a.modelo.position).get("creche") == null) and not v.oficios.NOMES.has("creche"), "Sem ofício novo")
	await fim(v)

func testar_vagas() -> void:
	var v = await ilha()
	var casa := casa_do_teste(v)
	var n: Node3D = erguer(v, TIPO, casa.position).modelo
	var todas := []
	for i in 14:
		todas.append(crianca(v, casa, 100.0 + 40.0 * i))
	# As rotas vão aos poucos.
	for k in 5:
		v.creches.conferir()
	conferir(range(14).all(func(i): return (todas[i].creche == n) == (i < 10)), "Dez vagas, das mais novas")
	conferir(range(10).map(func(i): return todas[i].posto).reduce(func(s, x): return s + [x] if x not in s else s, []).size() == 10, "Um lugar pra cada")
	conferir(v.creches.esperando(n) == 4, "Quatro esperando por perto")
	v.creches.dica(n, Vector2.ZERO, 9.0)
	conferir(v.creches.dica(n, Vector2.ZERO, 9.0).begins_with(tr("CRECHE_DICA") % [10, 10] + tr("CRECHE_DICA_FILA") % 4), "A dica conta matriculadas e quem espera")
	var bebe = crianca(v, casa, 0.0)
	v.creches.conferir()
	conferir(bebe.creche == null and todas[9].creche == n, "Bebê novo não tira a vaga de ninguém")
	v.familias.definir(todas[3], todas[3].mulher, v.familias.INFANCIA + 1.0)
	v.creches.conferir()
	conferir(todas[3].creche == null and bebe.creche == n, "Cresceu, sai; entra a mais nova da fila")
	# Perder a casa não tira a vaga, e quem não tem casa não entra.
	todas[0].casa = null
	todas[10].casa = null
	v.creches.conferir()
	conferir(todas[0].creche == n, "Sem casa, continua com a vaga que tinha")
	# A mais perto com vaga: uma segunda creche recebe as que sobraram.
	var outra: Node3D = erguer(v, TIPO, casa.position, 12.0).modelo
	for k in 5:
		v.creches.conferir()
	conferir(v.creches.matriculados(outra).size() == 3 and todas[10].creche == null, "A segunda recebe quem esperava, menos quem não tem casa")
	# Mudou pra longe: perde. A casa nova fica a mais de 30 m das duas.
	var longe := {}
	for d in range(38, 90, 6):
		longe = erguer(v, "Casa", casa.position, d)
		if longe.is_empty() or [n, outra].all(func(x): return v.rotinas.plano(longe.modelo.position).distance_to(v.rotinas.plano(x.position)) > v.creches.PERTO):
			break
	v.familias.mudar(todas[1], longe.modelo)
	v.creches.conferir()
	conferir(todas[1].creche == null and v.creches.esperando(n) == 0, "Mudou pra longe, perde a vaga e não conta como de perto")
	await fim(v)

# Vão de dia, cada uma no lugar e no gesto dela, sem atravessar cerca, brinquedo nem casinha; à noite voltam; de manhã, de novo.
func testar_dia() -> void:
	for giro in [0.0, 0.8, 2.4, -1.9]:
		var v = await ilha()
		var casa := casa_do_teste(v)
		var n: Node3D = erguer(v, TIPO, casa.position, 9.0, giro).modelo
		for i in 10:
			crianca(v, casa, 100.0 + 40.0 * i)
		var batidas := {}
		var olhar := func():
			for m in criancas(v):
				var l: Vector3 = n.to_local(m.corpo.position)
				if m.corpo.visible and Modelo.solido(Vector2(l.x, l.z), 0.12):
					batidas[Vector2(l.x, l.z)] = m.estado
			return false
		var chegaram := andar(v, 150.0, func(): return olhar.call() or no_patio(v) == 10)
		conferir(chegaram, "Giro %.1f: as dez no pátio (%d)" % [giro, no_patio(v)])
		andar(v, 1.0)
		conferir(criancas(v).all(func(m): return v.rotinas.plano(m.corpo.position).distance_to(v.creches.no_mundo(n, Modelo.LUGARES[m.posto].onde)) < 0.05), "Cada uma no lugar dela")
		conferir(criancas(v).all(func(m): return m.player.current_animation in [Modelo.LUGARES[m.posto].gesto, "Man_Idle"]), "E no gesto dele")
		andar(v, 20.0, olhar)
		conferir(no_patio(v) == 10, "Ficam lá")
		v.ciclo.hora = 905.0
		conferir(andar(v, 120.0, func(): return olhar.call() or criancas(v).all(func(m): return m.estado == "em_casa")), "De noite, todas em casa")
		conferir(criancas(v).all(func(m): return m.creche == n), "Com a vaga guardada")
		v.ciclo.hora = 60.0
		conferir(andar(v, 150.0, func(): return olhar.call() or no_patio(v) == 10), "De manhã, voltam")
		conferir(batidas.is_empty(), "Ninguém atravessa nada %s" % [batidas])
		await fim(v)

# O pátio no papel: ninguém passa a menos de 32 cm de quem já está no lugar, nem encosta no que é sólido (medidas do GPTÉCO).
func testar_planta() -> void:
	var perto := INF
	var bate := false
	for vaga in v_lugares():
		var rota := Modelo.entrada(vaga)
		for i in rota.size() - 1:
			for k in 41:
				var q: Vector2 = rota[i].lerp(rota[i + 1], k / 40.0)
				bate = bate or Modelo.solido(q, 0.25)
				for outra in v_lugares():
					if outra != vaga:
						perto = minf(perto, q.distance_to(Modelo.LUGARES[outra].onde))
	conferir(not bate, "Os dez caminhos passam livres")
	conferir(perto >= 0.32, "O mais apertado passa a %.2f m de uma criança" % perto)
	conferir(Modelo.LUGARES.slice(0, 10).map(func(l): return l.gesto).reduce(func(s, x): return s + [x] if x not in s else s, []).size() == 4, "Quatro gestos")

func v_lugares() -> Array:
	return range(Modelo.LUGARES.size())

# Na ladeira de verdade a creche fica na base de pedra: as dez andam no piso dela, e não no chão da ilha lá embaixo (Jean, 30 dez).
func testar_ladeira() -> void:
	var v = await ilha()
	var c = v.construcao
	v.deus.conhecimentos.append("creche")
	c.selecionar(TIPO)
	var melhor := [0.0]
	for raio in range(12, 34, 2):
		for i in 36:
			var p = v.solo_em(v.centro_da_praca() + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 36.0) * raio)
			if p == null:
				continue
			c.angulo = PI * 0.5 * (i % 4)
			c.giro_manual = true
			c.atualizar(p)
			var e: Vector2 = v.relevo.extremos(Vector2(p.x, p.z), c.angulo, Modelo.BOCA)
			if c.local_livre and e.y - e.x > melhor[0]:
				melhor = [e.y - e.x, p, c.angulo]
	c.angulo = melhor[2]
	c.atualizar(melhor[1])
	c.confirmar()
	c.cancelar()
	var o: Dictionary = c.obras.back()
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total)
	var n: Node3D = o.modelo
	var alto: float = n.position.y - v.relevo.extremos(Vector2(n.position.x, n.position.z), n.rotation.y, Modelo.BOCA).x
	conferir(alto > 0.4, "A creche fica %.2f m acima do chão mais baixo" % alto)
	var casa: Node3D = erguer(v, "Casa", n.position, 9.0).modelo
	v.rotinas.nascer(casa)
	for i in 10:
		crianca(v, casa, 100.0 + 20.0 * i)
	conferir(andar(v, 200.0, func(): return no_patio(v) == 10), "As dez chegam aos lugares")
	conferir(criancas(v).all(func(m): return absf(n.to_local(m.corpo.position).y - Modelo.PISO) < 0.005), "Em cima do piso, nem enterradas nem no ar")
	# A mão solta uma delas lá dentro, do alto.
	var solta = criancas(v).filter(func(m): return m.posto == 4)[0]
	solta.esperar()
	solta.corpo.position.y += 1.5
	v.voos[solta.corpo] = Vector3.ZERO
	var fundo := [INF]
	andar(v, 8.0, func():
		var l: Vector3 = n.to_local(solta.corpo.position)
		if maxf(absf(l.x), absf(l.z)) < Modelo.BOCA - 0.3:
			fundo[0] = minf(fundo[0], l.y)
		return false)
	conferir(absf(fundo[0]) < 0.03 and solta.corpo not in v.voos, "Solta lá dentro, cai no piso (%.2f)" % fundo[0])
	var fora: Vector2 = v.creches.no_mundo(n, Vector2(0, Modelo.BOCA + 1.5))
	var q := Vector3(fora.x, 0, fora.y)
	conferir(v.relevo.pisar_em(q).is_equal_approx(v.solo_em(q)), "Longe do portão, o chão de sempre")
	v.construcao.demolicao.demolir({predio = n, obra = v.construcao.historico.filter(func(h): return h.modelo == n)[0]})
	conferir(v.relevo.patios.is_empty() and v.relevo.patios_ali.is_empty(), "Demolida, o piso dela some")
	await fim(v)

# Tudo o que chama a criança vem antes.
func testar_chamadas() -> void:
	var v = await ilha()
	var casa := casa_do_teste(v)
	var n: Node3D = erguer(v, TIPO, casa.position).modelo
	for i in 5:
		crianca(v, casa, 100.0 + 40.0 * i)
	conferir(andar(v, 150.0, func(): return no_patio(v) == 5), "Cinco no pátio")
	var ms := criancas(v)
	# A mão pega e solta lá fora: volta sozinha.
	v.segurado = ms[0].corpo
	v._physics_process(DT)
	conferir(ms[0].estado == "suspenso", "A mão leva")
	v.segurado = null
	ms[0].corpo.position = v.rotinas.frente_da_casa(ms[0])
	conferir(andar(v, 90.0, func(): return ms[0].estado == "creche"), "Solta, volta pra creche")
	v.rotinas.assustar(v.rotinas.plano(ms[1].corpo.position))
	conferir(ms.any(func(m): return m.estado == "em_chamas") and ms.all(func(m): return m.estado in ["em_chamas", "olhar"]), "O fogo assusta e queima ali também")
	conferir(andar(v, 120.0, func(): return no_patio(v) == 5), "Passou, voltam")
	ms[2].cansaco = v.sono.EXAUSTO
	ms[2].sono_em = v.sono.agora()
	conferir(andar(v, 60.0, func(): return ms[2].estado == "em_casa"), "Exausta, vai dormir em casa")
	conferir(v.rotinas.correr_da_mao(ms[3], v.rotinas.plano(ms[3].corpo.position) + Vector2(0.3, 0)) and ms[3].estado == "fugir", "Com medo, corre da mão")
	conferir(ms.all(func(m): return m.creche == n), "E ninguém perde a vaga")
	# Um adulto solto no pátio sai pelo portão.
	var a = v.rotinas.moradores.filter(func(m): return not m.crianca)[0]
	a.esperar()
	var q: Vector2 = v.creches.no_mundo(n, Vector2(1.3, 1.5))
	a.corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
	a.corpo.show()
	conferir(v.rotinas.ir(a, v.centro_da_praca(), "voltar"), "Adulto no pátio acha saída")
	var bateu := [false]
	andar(v, 6.0, func():
		var l: Vector3 = n.to_local(a.corpo.position)
		bateu[0] = bateu[0] or Modelo.solido(Vector2(l.x, l.z), 0.1)
		return false)
	conferir(not bateu[0] and v.creches.dentro(a.corpo.position) == null, "E não atravessa a cerca")
	await fim(v)

# Divide a grade entre a porta e o portão, mantendo livres as duas pontas da rota.
func barreira_entre(v, m, n: Node3D) -> Rect2:
	var r = v.rotinas
	var de: Vector2 = r.plano(r.frente_da_casa(m))
	var ate: Vector2 = r.plano(v.creches.acesso(n))
	var meio := (de + ate) / 2.0
	var grade := Rect2(r.mapa.region)
	if absf(de.x - ate.x) > absf(de.y - ate.y):
		return Rect2(meio.x - 0.5, grade.position.y, 1, grade.size.y - 1)
	return Rect2(grade.position.x, meio.y - 0.5, grade.size.x - 1, 1)


func testar_desconto() -> void:
	var v = await ilha()
	var f = v.familias
	var casa := casa_do_teste(v)
	var n: Node3D = erguer(v, TIPO, casa.position).modelo
	var mae = v.rotinas.moradores.filter(func(m): return m.mulher and not m.crianca)[0]
	var pai = v.rotinas.moradores.filter(func(m): return not m.mulher and not m.crianca)[0]
	for m in [mae, pai]:
		m.casa = null
		v.rotinas.dar_casa(m, casa)
	f.formar(mae, pai)
	var falta := func(): return mae.pronto_em - f.agora()
	var parir := func():
		f.dar_a_luz(mae)
		return v.rotinas.moradores.back()
	# Parto com vaga: 3 min viram 2,25, e o minuto de formar fica inteiro.
	mae.pai_do_bebe = pai.id
	var um = parir.call()
	conferir(is_equal_approx(falta.call(), 240.0) and not mae.descontou, "Sem creche ainda, 3 min mais o de formar")
	# A mesma casa já tinha caminho. Uma barreira corta a ilha antes de vencer o cache.
	v.creches.matricular([um], {n: [0]})
	conferir(um.creche == n, "Rota aberta antes do bloqueio")
	v.creches.sair(um)
	var r = v.rotinas
	var barreira := barreira_entre(v, um, n)
	r.bloquear(barreira)
	v.creches.conferir()
	conferir(not v.creches.ha_caminho(um, n) and um.creche == null and not mae.descontou and is_equal_approx(falta.call(), 240.0), "Caminho fechado dentro dos 60 s: sem vaga e sem desconto")
	r.liberar_lote(barreira)
	v.creches.conferir()
	conferir(um.creche == n and v.creches.cuidador(n) != null and not mae.descontou, "De dia a matrícula sozinha não adianta o parto")
	r.noite = true
	v.creches.conferir()
	conferir(um.creche == n and is_equal_approx(falta.call(), 60.0 + 180.0 * 0.75) and mae.descontou, "O bebê ganhou vaga: 25%% a menos do descanso (%.0f s)" % falta.call())
	conferir(is_equal_approx(mae.espera, 240.0 * 0.75), "Separados, o dobro também encurta")
	for k in 3:
		v.creches.conferir()
	conferir(is_equal_approx(falta.call(), 195.0), "Só uma vez")
	# Demolir e erguer outra não reaplica.
	var outra: Node3D = erguer(v, TIPO, casa.position, 12.0).modelo
	v.construcao.demolicao.demolir({predio = n, obra = v.construcao.historico.filter(func(o): return o.modelo == n)[0]})
	conferir(um.creche == null, "Demolida, a criança fica sem vaga")
	for k in 3:
		v.creches.conferir()
	conferir(um.creche == outra and is_equal_approx(falta.call(), 195.0), "Outra creche: vaga nova, sem desconto de novo")
	# Segundo parto com as vagas cheias: vale o irmão já matriculado.
	for i in 9:
		crianca(v, casa, 1.0)
	for k in 3:
		v.creches.conferir()
	conferir(v.creches.matriculados(outra).size() == 10, "Cheia")
	mae.pai_do_bebe = pai.id
	var dois = parir.call()
	barreira = barreira_entre(v, um, outra)
	r.bloquear(barreira)
	v.creches.conferir()
	conferir(um.creche == outra and not mae.descontou, "Irmão sem caminho mantém a vaga, mas não adianta o próximo parto")
	r.liberar_lote(barreira)
	v.creches.conferir()
	conferir(dois.creche == null and is_equal_approx(falta.call(), 60.0 + 300.0 * 0.75), "Irmão matriculado vale pro parto novo, um desconto só")
	# Sem ninguém com vaga, nada; a vaga que vem depois vale sobre o que falta.
	for m in criancas(v):
		if m.creche == outra:
			f.definir(m, m.mulher, f.INFANCIA + 1.0)
	f.definir(dois, dois.mulher, f.INFANCIA + 1.0)
	v.creches.conferir()
	for i in 10:
		crianca(v, casa, 1.0)
	for k in 3:
		v.creches.conferir()
	mae.pai_do_bebe = pai.id
	var tres = parir.call()
	for k in 3:
		v.creches.conferir()
	conferir(tres.creche == null and is_equal_approx(falta.call(), 60.0 + 480.0) and not mae.descontou, "Sem vaga, o descanso inteiro")
	f.esperar_por(mae, 200.0)
	for m in v.creches.matriculados(outra).slice(0, 1):
		f.definir(m, m.mulher, f.INFANCIA + 1.0)
	v.creches.conferir()
	conferir(tres.creche == outra and is_equal_approx(falta.call(), 60.0 + 140.0 * 0.75), "Vaga depois: 25%% do que ainda falta (%.0f s)" % falta.call())
	# Descanso quase no fim: não há o que descontar.
	mae.descontou = false
	f.esperar_por(mae, 40.0)
	v.creches.conferir()
	conferir(is_equal_approx(falta.call(), 40.0) and is_equal_approx(mae.espera, 60.0 - 40.0 + 20.0 * 0.75), "No último minuto, junto não muda; separado, só o que passa dele")
	# A gravidez não muda.
	mae.pronto_em = f.agora() - 1.0
	pai.pronto_em = f.agora() - 1.0
	mae.oficio = "reprodutor"
	v.celeiros.locais.values()[0].quantidade = 100
	f.engravidar()
	conferir(is_equal_approx(mae.gravida_ate - f.agora(), 360.0), "Gravidez de 6 min")
	await fim(v)

func gravar_e_ler(d: Dictionary) -> Dictionary:
	return Arquivo.ler(CAMINHO) if Arquivo.gravar(CAMINHO, d) else {}

func testar_patio() -> void:
	var v = await ilha()
	var casa := casa_do_teste(v)
	erguer(v, TIPO, casa.position)
	var m = crianca(v, casa, 100.0)
	var i: int = v.rotinas.moradores.find(m)
	conferir(andar(v, 120.0, func(): return m.estado == "patio_creche" and m.caminho.size() == 2), "Passou do portão")
	var resto: PackedVector2Array = m.caminho.duplicate()
	var d := gravar_e_ler(Arquivo.capturar(v))
	await fim(v)
	var w = await ilha()
	conferir(Pronta.restaurar(w, d), "Abre no pátio")
	var b = w.rotinas.moradores[i]
	conferir(b.estado == "patio_creche" and b.caminho == resto, "Retoma sem voltar ao portão")
	conferir(andar(w, 10.0, func(): return b.estado == "creche"), "Chega ao lugar")
	await fim(w)

func testar_save() -> void:
	var v = await ilha()
	var casa := casa_do_teste(v)
	var n: Node3D = erguer(v, TIPO, casa.position).modelo
	for i in 12:
		crianca(v, casa, 100.0 + 20.0 * i)
	var mae = v.rotinas.moradores.filter(func(m): return m.mulher and not m.crianca)[0]
	mae.descontou = true
	conferir(andar(v, 200.0, func(): return no_patio(v) >= 6), "Seis brincando, as outras a caminho")
	var d := gravar_e_ler(Arquivo.capturar(v))
	conferir(not d.is_empty() and d.versao == 3, "Grava na mesma versão")
	var w = await ilha()
	conferir(Pronta.restaurar(w, d) and w.creches.locais.size() == 1, "Volta com a creche")
	var dela: Node3D = w.creches.locais.keys()[0]
	conferir(range(v.rotinas.moradores.size()).all(func(i):
		var a = v.rotinas.moradores[i]
		var b = w.rotinas.moradores[i]
		return (b.creche == dela) == (a.creche == n) and b.descontou == a.descontou and (a.creche == null or b.posto == a.posto) and (a.estado == "creche") == (b.estado == "creche")), "Cada uma com a vaga e o lugar dela, e a mãe com a marca")
	conferir(andar(w, 150.0, func(): return no_patio(w) == 10), "As dez continuam (%d)" % no_patio(w))
	await fim(w)
	var i: int = v.rotinas.moradores.find_custom(func(m): return m.creche == n)
	for ruim in [{lugar = 11}, {lugar = "a"}, {brinca = 1}, {obra = 999}, {obra = 0.5}]:
		d = Arquivo.capturar(v)
		Arquivo.cidade_do_jogador(d).pessoas[i].creche.merge(ruim, true)
		conferir(gravar_e_ler(d).is_empty(), "Recusa creche %s" % [ruim])
	d = Arquivo.capturar(v)
	Arquivo.cidade_do_jogador(d).pessoas[0].descontou = 1
	conferir(gravar_e_ler(d).is_empty(), "Recusa marca torta")
	d = Arquivo.capturar(v)
	Arquivo.cidade_do_jogador(d).pessoas[i].creche.obra = 0
	w = await ilha()
	conferir(Pronta.restaurar(w, gravar_e_ler(d)) and w.rotinas.moradores[i].creche == null and w.rotinas.moradores[i].estado != "creche", "Obra que não é creche não conta")
	await fim(w)
	# Demolida com gente dentro: todo mundo sai andando.
	v.construcao.demolicao.demolir({predio = n, obra = v.construcao.historico.filter(func(o): return o.modelo == n)[0]})
	conferir(v.creches.locais.is_empty() and v.rotinas.moradores.all(func(m): return m.creche == null and m.estado not in v.creches.NA_CRECHE), "O martelo solta todas")
	andar(v, 20.0)
	d = gravar_e_ler(Arquivo.capturar(v))
	conferir(not d.is_empty(), "E o save segue inteiro")
	# Demolida bem quando ela sai pela porta de casa: não segue pro lugar vazio.
	n = erguer(v, TIPO, casa.position).modelo
	v.creches.conferir()
	conferir(andar(v, 120.0, func(): return v.creches.aberta(n)), "O cuidador chegou antes da saída")
	for m in criancas(v):
		m.esperar()
		m.estado = "em_casa"
		m.sem_tarefa = true
		m.tempo = 60.0
		m.corpo.position = casa.position
	conferir(andar(v, 30.0, func(): return criancas(v).any(func(m): return m.estado == "sair" and m.depois_de_sair.get("estado") == "ir_creche")), "Saindo de casa pra creche")
	v.construcao.demolicao.demolir({predio = n, obra = v.construcao.historico.filter(func(o): return o.modelo == n)[0]})
	conferir(criancas(v).all(func(m): return m.depois_de_sair.get("estado") != "ir_creche"), "Demoliram: ninguém segue pra lá")
	await fim(v)

func testar_cuidador() -> void:
	var v = await ilha()
	var casa := casa_do_teste(v)
	var c = v.creches
	var ms: Array = v.rotinas.moradores.duplicate()
	for m in ms:
		v.oficios.dar(m, "lenhador")
	var a: Node3D = erguer(v, TIPO, casa.position).modelo
	c.procurar_cuidador()
	conferir(c.cuidador(a) == null, "Sem criança, ninguém cuida")
	var mae = ms.filter(func(m): return m.mulher)[0]
	mae.filhos = 1
	v.familias.esperar_por(mae, 500.0)
	for i in 10:
		crianca(v, casa, 200.0 + i, [mae.id])
	c.conferir()
	var vagas: Array = c.matriculados(a).map(func(m): return m.posto)
	var dica: String = c.dica(a, Vector2.ZERO, 9.0) + c.dica(a, Vector2.ZERO, 9.0)
	conferir(vagas.size() == 10 and dica.contains("Fechada: ninguém livre pra cuidar"), "Sem livres, dez vagas mantidas e motivo na dica")
	andar(v, 15.0)
	conferir(no_patio(v) == 0 and not mae.descontou, "Fechada sem desconto")
	var quem = ms[0]
	v.oficios.dar(quem, "")
	quem.partindo = true
	c.procurar_cuidador()
	conferir(c.cuidador(a) == null, "Quem vai partir não assume")
	quem.partindo = false
	var auto = v.oficios.automatico
	auto.medir()
	auto.distribuir()
	conferir(c.cuidador(a) == quem and not v.rotinas.reza(quem) and v.oficios.candidato("construtor").quem == null, "O automático reserva o último livre")
	conferir(v.oficios.contar()[""] == 0 and v.oficios.texto_da_pessoa(quem) == "Cuidador", "Sai dos livres e muda a placa")
	for painel in [v.oficios.painel, v.oficios.gestao]:
		painel.contar_oficios()
		conferir(painel.linhas.cuidador.visible and painel.numeros.cuidador.text == "1", "Cuidador nos dois painéis")
	conferir(not v.oficios.gestao.botoes.has("cuidador"), "Só leitura")
	var fila: Array = c.matriculados(a)
	c.levar(fila)
	conferir(fila.size() == 10 and not c.aberta(a), "As dez esperam a chegada dele")
	conferir(andar(v, 120.0, func(): return no_patio(v) == 10), "Depois da chegada entram todas")
	var lugar: Vector2 = c.no_mundo(a, Modelo.LUGARES[c.CUIDADOR].onde)
	c.conferir()
	conferir(v.rotinas.plano(quem.corpo.position).distance_to(lugar) < 0.05 and mae.descontou, "No posto de adulto, com desconto")
	v.segurado = quem.corpo
	andar(v, 0.3)
	v.segurado = null
	conferir(andar(v, 50.0, func(): return c.matriculados(a).all(func(m): return m.estado not in c.NA_CRECHE)), "A mão tira o cuidador do pátio cheio e as dez saem")
	conferir(c.cuidador(a) == null and mae.descontou and c.matriculados(a).map(func(m): return m.posto) == vagas, "Ficam as vagas e o desconto concedido")
	var velho = ms[1]
	v.velhice.envelhecer(velho)
	v.oficios.dar(ms[2], "")
	c.procurar_cuidador()
	conferir(c.cuidador(a) == velho, "Idoso antes de adulto")
	conferir(andar(v, 120.0, func(): return no_patio(v) == 10), "O substituto reabre")
	var w = await ilha()
	conferir(Pronta.restaurar(w, gravar_e_ler(Arquivo.capturar(v))), "Salva e abre")
	var dele = w.rotinas.moradores[1]
	conferir(dele.cuida != null and w.creches.aberta(dele.cuida) and dele.posto == c.CUIDADOR and no_patio(w) == 10, "Posto, cuidador e crianças restaurados")
	var tirado = w.rotinas.moradores[0]
	conferir(not w.creches.pode_cuidar(tirado), "Reabrir não devolve o posto no dia")
	w.ciclo.dias += 1
	conferir(w.creches.pode_cuidar(tirado), "No dia seguinte pode de novo")
	await fim(w)
	v.velhice.tirar(velho)
	conferir(c.cuidador(a) == null and andar(v, 60.0, func(): return no_patio(v) == 0), "Morreu no pátio cheio, elas voltam")
	c.procurar_cuidador()
	conferir(c.cuidador(a) == ms[2], "Outro assume")
	v.oficios.dar(ms[2], "agricultor")
	v.oficios.dar(ms[2], "")
	c.procurar_cuidador()
	conferir(c.cuidador(a) == null, "Dar ofício e soltar no mesmo dia não devolve a pessoa")
	await fim(v)

func testar_duas() -> void:
	var v = await ilha()
	var casa := casa_do_teste(v)
	var c = v.creches
	var ms: Array = v.rotinas.moradores.duplicate()
	for m in ms:
		v.oficios.dar(m, "lenhador")
	var a: Node3D = erguer(v, TIPO, casa.position).modelo
	var b: Node3D = erguer(v, TIPO, casa.position).modelo
	for i in 12:
		crianca(v, casa, 200.0 + i)
	v.oficios.dar(ms[0], "")
	c.conferir()
	conferir(c.matriculados(a).size() > 0 and c.matriculados(b).size() > 0 and (c.cuidador(a) == null) != (c.cuidador(b) == null), "Duas creches, uma pessoa só")
	v.oficios.dar(ms[1], "")
	v.oficios.automatico.medir()
	conferir(andar(v, 150.0, func(): return no_patio(v) == 12), "Uma pessoa por pátio")
	v.velhice.envelhecer(ms[2])
	c.procurar_cuidador()
	andar(v, 8.0)
	conferir(ms[2].cuida == null and no_patio(v) == 12, "Idoso espera o fim do dia sem interromper")
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 1.0
	conferir(andar(v, 90.0, func(): return ms[2].cuida != null and v.rotinas.moradores.all(func(m): return m.estado in ["em_casa", "praca"])), "À noite, troca feita e todos dormem")
	for n in [a, b]:
		var o: Dictionary = v.construcao.historico.filter(func(x): return x.modelo == n)[0]
		v.construcao.demolicao.demolir({predio = n, obra = o})
	conferir(v.rotinas.moradores.all(func(m): return m.cuida == null and m.creche == null), "Demoliram as duas: ninguém preso")
	await fim(v)

func testar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["patio", "livro", "planta", "ladeira", "vagas", "dia", "chamadas", "desconto", "cuidador", "duas", "save"]:
		if pedidos.is_empty() or caso in pedidos:
			print("--- ", caso)
			await call("testar_" + caso)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
