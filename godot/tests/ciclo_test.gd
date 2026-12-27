extends SceneTree

# Fase 3 · Rodada 3A: dia de 20 min (amanhecer 2, dia 11, entardecer 2, noite 5), céu da noite,
# janelas, regras da noite (ninguém pega tarefa nova, entrega em andamento termina, obra espera o
# dia), velocidades (pausa, 1×, 2× e 3×) e o relógio no save.
const Arquivo = preload("res://arquivo.gd")
const Ciclo = preload("res://ciclo.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").mapa_de_partida = 4 # a vila que nasce pronta; começar do zero é da comeco_test
	testar.call_deferred()

func ilha():
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.cidade.estoque.madeira = 100
	v.cidade.estoque.pedra = 50
	for i in range(v.rotinas.moradores.size(), 16):
		var casa = v.rotinas.casa_com_vaga()
		if casa == null:
			break
		var m = v.rotinas.nascer(casa)
		v.acomodar(m.corpo, m.corpo.position)
	return v

func passos(v, segundos: float, dt := 0.1) -> void:
	for i in roundi(segundos / dt):
		v._physics_process(dt)

func obra(v, tipo: String) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(14, 60, 4):
		for i in 24:
			var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.valido:
				c.confirmar()
				return c.obras.back()
	c.cancelar()
	return {}

func testar() -> void:
	testar_relogio()
	await testar_noite()
	await testar_save()
	await testar_ritmo()
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func testar_relogio() -> void:
	var c = Ciclo.new()
	conferir(is_equal_approx(Ciclo.DURACAO, 1200.0), "Dia completo de 20 min")
	conferir(c.periodo() == "dia" and not c.noite(), "Partida nova começa de dia")
	var vistos := {}
	var mudancas := []
	var anterior: String = c.periodo()
	for i in 12000:
		c.avancar(0.1)
		var p: String = c.periodo()
		vistos[p] = vistos.get(p, 0.0) + 0.1
		if p != anterior:
			mudancas.append(p)
			anterior = p
	conferir(c.dias == 1 and is_equal_approx(c.simulado, 1200.0), "Um dia por 20 min de simulação")
	conferir(absf(vistos.amanhecer - 120) < 0.3 and absf(vistos.dia - 660) < 0.3 and absf(vistos.entardecer - 120) < 0.3 and absf(vistos.noite - 300) < 0.3, "Amanhecer 2, dia 11, entardecer 2, noite 5 " + str(vistos))
	conferir(mudancas == ["entardecer", "noite", "amanhecer", "dia"], "Ordem dos períodos " + str(mudancas))
	c.hora = 500
	conferir(c.claridade() == 1.0, "Dia claro")
	c.hora = 1000
	conferir(c.claridade() == 0.0 and c.noite(), "Noite escura")
	c.hora = Ciclo.FIM_DIA + 60
	conferir(c.claridade() > 0.2 and c.claridade() < 0.8 and not c.noite(), "Entardecer entre os dois, ainda sem a regra da noite")
	var copia = Ciclo.new()
	copia.carregar(c.dados())
	conferir(copia.hora == c.hora and copia.dias == c.dias and copia.simulado == c.simulado, "Relógio volta igual")
	copia.carregar(null)
	conferir(copia.hora == Ciclo.INICIO and copia.dias == 0, "Save sem relógio começa o dia inicial")
	# Relógio Solar (futuro): mexer na hora do céu não mexe no tempo da simulação.
	var antes: float = c.simulado
	c.hora = 100
	conferir(c.simulado == antes, "Hora do céu separada do tempo da simulação")

func testar_noite() -> void:
	var v = await ilha()
	var r = v.rotinas
	# Uma casa em obra com equipe, perto de anoitecer.
	var o := obra(v, "Casa")
	conferir(not o.is_empty(), "Obra de teste")
	v.ciclo.hora = Ciclo.FIM_DIA - 60
	passos(v, 40)
	conferir(not r.noite, "Ainda de dia")
	var equipe: int = r.moradores.filter(func(m): return m.obra == o).size()
	conferir(equipe > 0, "De dia a obra chama equipe (%d)" % equipe)
	# Um aldeão leva madeira pro armazém quando a noite começa: termina a entrega.
	var carregador = null
	for m in r.moradores:
		if m.obra.is_empty() and m.casa:
			carregador = m
			break
	var madeira_antes: int = v.armazens.total("madeira")
	carregador.esperar()
	carregador.tipo = "madeira"
	carregador.carga = 2
	r.decidir(carregador)
	v.ciclo.hora = Ciclo.FIM_ENTARDECER + 1
	passos(v, 0.2)
	conferir(r.noite and v.ciclo.periodo() == "noite", "Noite começou")
	var feito_na_noite: float = o.feito
	passos(v, 120)
	conferir(carregador.carga == 0 and v.armazens.total("madeira") >= madeira_antes + 2, "Entrega em andamento termina antes de dormir")
	conferir(not r.moradores.any(func(m): return m.estado == "construir"), "Ninguém constrói de noite")
	conferir(is_equal_approx(o.feito, feito_na_noite) or o.feito <= feito_na_noite + 1.0, "Obra espera o dia (%.1f → %.1f)" % [feito_na_noite, o.feito])
	var em_casa: int = r.moradores.filter(func(m): return m.estado in ["em_casa", "praca", "entrar"]).size()
	conferir(em_casa >= r.moradores.size() - 1, "Todos em casa ou na praça (%d de %d)" % [em_casa, r.moradores.size()])
	conferir(not r.moradores.any(func(m): return m.estado == "rezar" or r.em_passeio(m)), "Ninguém reza nem passeia de noite")
	var acesas_cedo: int = v.ceu.casas_acesas()
	conferir(acesas_cedo > 0, "Janelas acesas com gente em casa (%d)" % acesas_cedo)
	v.ciclo.hora = Ciclo.FIM_ENTARDECER + Ciclo.NOITE * 0.97
	passos(v, 3)
	var acesas_tarde: int = v.ceu.casas_acesas()
	conferir(acesas_tarde < acesas_cedo, "Casas apagam em horas diferentes (%d → %d)" % [acesas_cedo, acesas_tarde])
	conferir(v.ceu.material_estrelas.get_shader_parameter("noite") > 0.9 and v.ceu.lua.visible and not v.ceu.mancha_templo.visible and v.desejos.noite > 0.9, "Estrelas, lua e árvore acesa de noite")
	conferir(v.ceu.sol.light_energy > 0.2, "Noite com luz suficiente pra enxergar o chão")
	# Revisão do GPTÉCO da 3A: o disco da lua a 8° (dentro do campo da câmera), a luz dela dos 26°.
	v.ceu._process(0.0)
	var rumo_lua: Vector3 = (v.ceu.lua.global_position - v.camera.global_position).normalized()
	var luz_lua: Vector3 = -v.ceu.direcao_da_lua()
	conferir(absf(rad_to_deg(asin(rumo_lua.y)) - 8.0) < 0.5 and absf(rad_to_deg(asin(luz_lua.y)) - 26.0) < 0.5, "Lua aparece a 8° e ilumina dos 26°")
	# Amanhece: a vila volta ao trabalho e a obra anda.
	v.ciclo.hora = Ciclo.FIM_AMANHECER + 5
	passos(v, 60)
	conferir(not r.noite and v.ceu.casas_acesas() == 0, "De dia ninguém acende a luz")
	conferir(o.feito > feito_na_noite or o not in v.construcao.obras, "De dia a obra volta a andar")
	conferir(v.ceu.material_estrelas.get_shader_parameter("noite") == 0.0 and not v.ceu.lua.visible, "Sem estrelas nem lua de dia")
	v.queue_free()
	await process_frame

func testar_save() -> void:
	var v = await ilha()
	v.ciclo.hora = 1050.0
	v.ciclo.dias = 2
	var d := Arquivo.capturar(v)
	conferir(d.has("ciclo"), "Save guarda o relógio")
	var caminho := "user://teste-ciclo-%d.save" % Time.get_ticks_usec()
	conferir(Arquivo.gravar(caminho, d), "Gravação")
	var lido := Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	v.queue_free()
	await process_frame
	var w = await ilha()
	Arquivo.restaurar(w, lido)
	conferir(is_equal_approx(w.ciclo.hora, 1050.0) and w.ciclo.dias == 2 and w.rotinas.noite, "Salvar de noite volta de noite, no mesmo dia")
	var antigo := lido.duplicate(true)
	antigo.erase("ciclo")
	var x = await ilha()
	Arquivo.restaurar(x, antigo)
	conferir(x.ciclo.hora == Ciclo.INICIO and not x.rotinas.noite, "Save de antes da 3A abre de dia")
	for n in [w, x]:
		n.queue_free()
	await process_frame

func testar_ritmo() -> void:
	var v = await ilha()
	v.set_physics_process(true)
	v.definir_ritmo(3)
	conferir(Engine.time_scale == 3.0 and Engine.physics_ticks_per_second == 180, "3×: mais passos, mesmo passo de 1/60")
	# O motor faz o passo: cada um avança 1/60 s de simulação, e o relógio real só um terço disso.
	var hora: float = v.ciclo.simulado
	var real: float = v.tempo
	for i in 90:
		await physics_frame
	var simulado: float = v.ciclo.simulado - hora
	var andou_real: float = v.tempo - real
	conferir(absf(simulado - 1.5) < 0.05, "90 passos em 3× = 1,5 s de simulação (%.3f)" % simulado)
	conferir(absf(andou_real - 0.5) < 0.05, "e 0,5 s de relógio real para a mão e a câmera (%.3f)" % andou_real)
	v.alternar_pausa()
	conferir(v.ritmo == 0 and Engine.time_scale == 0.0, "Espaço pausa")
	# A troca vale a partir do próximo quadro do motor: num quadro lento ele ainda dá os passos que
	# faltavam no ritmo antigo, e os aldeões (passos agrupados por quadro, avora.simular_aldeoes) andam
	# no quadro seguinte o tempo que já tinha passado. Medir depois disso.
	await process_frame
	await physics_frame
	await process_frame
	await physics_frame
	hora = v.ciclo.simulado
	real = v.tempo
	var antes: Vector3 = v.rotinas.moradores[0].corpo.position
	for i in 30:
		await physics_frame
	conferir(v.ciclo.simulado == hora and v.rotinas.moradores[0].corpo.position.distance_to(antes) < 0.001, "Em pausa a ilha para (%.4f, %s)" % [v.ciclo.simulado - hora, v.rotinas.moradores[0].corpo.position - antes])
	conferir(v.tempo > real, "Em pausa a mão e a câmera seguem no relógio real")
	v.alternar_pausa()
	conferir(v.ritmo == 3, "Espaço de novo volta à velocidade de antes")
	v.suspender_ritmo(true)
	conferir(Engine.time_scale == 1.0 and v.ritmo == 3, "Menu e tela inicial no ritmo normal, guardando a escolha")
	v.suspender_ritmo(false)
	conferir(Engine.time_scale == 3.0, "Ao voltar do menu, a velocidade volta")
	v.definir_ritmo(0)
	v.alternar_pausa()
	conferir(v.ritmo == 3, "Pausar pelo botão e voltar pelo Espaço mantém a velocidade")
	v.definir_ritmo(9)
	conferir(v.ritmo == 3, "Nada acima de 3×")
	v.definir_ritmo(1)
	conferir(Engine.time_scale == 1.0 and Engine.physics_ticks_per_second == 60 and Engine.max_physics_steps_per_frame == 3, "1× como antes da 3A")
	var botoes = v.relogio.botoes
	conferir(botoes[1].button_pressed and not botoes[3].button_pressed, "Botão da velocidade marcado")
	v.queue_free()
	await process_frame
