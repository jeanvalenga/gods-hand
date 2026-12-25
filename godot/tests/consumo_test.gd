extends SceneTree

# Fase 3 · Rodada 3E: a vila come do celeiro (0,25 por morador por minuto, a cada 5 s, do mais cheio),
# os minutos de comida, o aviso amarelo e o vermelho, e o primeiro campo da partida, que nasce verde uma
# vez só (demolir, refazer, copiar ou carregar o save não dá outro).
const Arquivo = preload("res://arquivo.gd")
const Campos = preload("res://campos.gd")
const Celeiros = preload("res://celeiros.gd")
const CAMINHO := "user://consumo-teste.save"
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	testar.call_deferred()

func ilha(gente := 16):
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	v.mapa = 2
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.cidade.estoque.madeira = 100
	v.cidade.estoque.pedra = 50
	povoar(v, gente)
	return v

func povoar(v, gente: int) -> void:
	while v.rotinas.moradores.size() < gente:
		v.rotinas.nascer(v.construcao.casas_em_ordem()[0])
	# 4A: aqui a produção é só a dos campos; sobra agricultor (a falta deles está em oficios_test).
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "agricultor")

func comida(v, qtd: int) -> void:
	v.celeiros.saldo(v.celeiros.inicial).quantidade = qtd

func comecar(v, tipo := "Campo") -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(14, 110, 3):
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

func terminar(v, o: Dictionary) -> RefCounted:
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	v.campos.atualizar(0.0)
	return v.campos.de(o.modelo)

func recarregar(v):
	conferir(Arquivo.gravar(CAMINHO, Arquivo.capturar(v)), "Grava")
	var lido := Arquivo.ler(CAMINHO)
	conferir(not lido.is_empty(), "Lê o que gravou")
	var w = await ilha(0)
	conferir(Arquivo.restaurar(w, lido), "Restaura")
	return w

func soltar(lista: Array) -> void:
	for v in lista:
		v.queue_free()
	await process_frame

func testar() -> void:
	await testar_consumo()
	await testar_aviso()
	await testar_laranja()
	await testar_campo_verde()
	await testar_saves()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func testar_consumo() -> void:
	conferir(is_equal_approx(60.0 / Celeiros.ENTRE_REFEICOES / Celeiros.POR_UNIDADE, Campos.CONSUMO_POR_MINUTO), "A conta da refeição dá 0,25 por minuto")
	var v = await ilha(16)
	var c = v.celeiros
	conferir(c.total() == 60 and is_equal_approx(c.cobertura(), 15.0), "60 de comida duram 15 min para 16")
	c.comer(0.0)
	c.comer(4.9)
	conferir(c.total() == 60 and c.conta == 0, "Pausado e antes dos 5 s ninguém come")
	c.comer(0.1)
	conferir(c.total() == 60 and c.conta == 16, "Primeira refeição: a fração fica guardada")
	for i in 119:
		c.comer(5.0)
	conferir(c.total() == 20, "Em 10 min, 16 comem 40 exatos (%d)" % c.total())
	# Mesmo tempo em passos de tamanhos diferentes dá o mesmo (1×, 3× e um passo grande).
	comida(v, 60)
	c.restaurar_refeicao(null)
	for i in 600 * 10:
		c.comer(0.1)
	var miudo: int = c.total()
	comida(v, 60)
	c.restaurar_refeicao(null)
	c.comer(600.0)
	# A soma de 0,1 pode deixar a última refeição (um terço de unidade) para o passo seguinte.
	conferir(c.total() == 20 and miudo in [20, 21], "Passos miúdos ou um passo só: mesmo consumo (%d e %d)" % [miudo, c.total()])
	# Dois celeiros: sai do mais cheio, e a sobra do outro.
	var outro: Node3D = comecar(v, "Celeiro").modelo
	terminar(v, v.construcao.obras.back())
	c.saldo(outro).quantidade = 50
	comida(v, 20)
	c.gastar(3)
	conferir(c.saldo(outro).quantidade == 47 and c.saldo(c.inicial).quantidade == 20, "Come do celeiro mais cheio")
	c.gastar(60)
	conferir(c.total() == 7, "Passa de um celeiro para o outro (%d)" % c.total())
	c.gastar(100)
	conferir(c.total() == 0, "Acabou: para em zero, sem dívida")
	comida(v, 9)
	conferir(c.total() == 9, "A entrega seguinte entra inteira")
	# No jogo: a vila anda e come sozinha, de noite também.
	comida(v, 60)
	c.restaurar_refeicao(null)
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 1.0
	for i in 1201:
		v._physics_process(0.1)
	conferir(c.total() == 52, "2 min de noite: 16 comem 8 (%d)" % c.total())
	await soltar([v])

func testar_aviso() -> void:
	var v = await ilha(16)
	var c = v.celeiros
	var r = v.rotinas
	r.atualizar_painel()
	conferir(c.alerta() == "" and not r.aviso_comida.visible, "Começo com 15 min de comida: sem aviso")
	comida(v, 40)
	conferir(c.alerta() == "", "10 min exatos ainda não avisa")
	comida(v, 39)
	r.atualizar_painel()
	conferir(c.alerta() == "pouca" and r.aviso_comida.visible and tr("COMIDA_FALTAM_CAMPOS") in r.aviso_comida.text and tr("COMIDA_POUCA") % 10 in r.aviso_comida.text, "Menos de 10 min e sem campo: amarelo com a orientação")
	var amarelo: StyleBoxFlat = r.aviso_comida.get_theme_stylebox("normal")
	conferir(r.aviso_comida.position.y >= r.painel.position.y + r.painel.get_combined_minimum_size().y, "O aviso fica abaixo do painel da cidade")
	comida(v, 44)
	conferir(c.alerta() == "pouca", "Aos 11 min não pisca: só some com 12")
	comida(v, 48)
	conferir(c.alerta() == "", "Com 12 min some")
	comida(v, 44)
	conferir(c.alerta() == "", "E não volta antes de cair de 10")
	# Produção suficiente apaga: 16 moradores pedem 2 campos.
	comida(v, 20)
	conferir(c.alerta() == "pouca" and v.campos.sustentam() == 0, "Sem campo a produção é zero")
	terminar(v, comecar(v))
	conferir(v.campos.sustentam() == 10 and c.alerta() == "pouca", "Um campo sustenta 10: ainda avisa para 16")
	var o := comecar(v)
	conferir(v.campos.sustentam() == 10, "Campo em obra sem material não conta")
	o.entregue = o.custo.duplicate()
	conferir(v.campos.sustentam() == 20 and c.alerta() == "", "Com o material entregue conta, e o amarelo apaga")
	var segundo = terminar(v, o)
	segundo.alcancavel = false
	conferir(v.campos.sustentam() == 10 and c.alerta() == "pouca", "Campo a que ninguém chega não conta")
	segundo.alcancavel = true
	# Falta de repente: vermelho na hora, mesmo com campos suficientes, e ninguém nasce.
	comida(v, 200)
	conferir(c.alerta() == "", "Celeiro cheio: sem aviso")
	comida(v, 0)
	r.atualizar_painel()
	conferir(c.alerta() == "acabou", "Zerou de repente: vermelho na hora")
	conferir(tr("COMIDA_ACABOU") in r.aviso_comida.text and tr("COMIDA_ESPERE_COLHEITA") in r.aviso_comida.text and tr("COMIDA_FALTAM_CAMPOS") not in r.aviso_comida.text, "Com campos bastantes, o vermelho manda esperar a colheita")
	conferir(r.aviso_comida.get_theme_stylebox("normal").border_color != amarelo.border_color, "Vermelho e amarelo têm bordas diferentes")
	povoar(v, 21)
	r.atualizar_painel()
	conferir(tr("COMIDA_FALTAM_CAMPOS") in r.aviso_comida.text, "Faltando campo, o vermelho pede mais campos")
	comida(v, 9)
	r.atualizar_painel()
	conferir(c.alerta() == "critica" and tr("COMIDA_POUCA") % 2 in r.aviso_comida.text, "Chegou uma entrega pequena: laranja")
	conferir(tr("COMIDA_DURA") % [2, 20, 21] in c.texto_da_cobertura(), "Detalhe do painel: minutos e quantos os campos alimentam (%s)" % c.texto_da_cobertura())
	await soltar([v])

# 4D: laranja abaixo de 5 min, sempre antes do vermelho, e o clique que leva ao problema.
func testar_laranja() -> void:
	var v = await ilha(16)
	var c = v.celeiros
	var r = v.rotinas
	v.ciclo.hora = v.ciclo.INICIO
	terminar(v, comecar(v))
	terminar(v, comecar(v))
	for campo in v.campos.lista:
		campo.estagio = Campos.VERDE
	comida(v, 8)
	r.atualizar_painel()
	conferir(c.alerta() == "" and not r.aviso_comida.visible, "2 min exatos com campos e gente de sobra: sem aviso")
	comida(v, 7)
	r.atualizar_painel()
	conferir(c.alerta() == "critica" and tr("COMIDA_POUCA") % 2 in r.aviso_comida.text and tr("COMIDA_COLHEITA_REPOE") in r.aviso_comida.text, "Menos de 2 min: laranja mesmo com campos e gente de sobra")
	var laranja: Color = r.aviso_comida.get_theme_stylebox("normal").border_color
	conferir(laranja != ThemeDB.get_project_theme().get_stylebox("normal", "CaixaAviso").border_color and laranja != ThemeDB.get_project_theme().get_stylebox("normal", "CaixaRecusa").border_color, "O laranja tem borda própria")
	comida(v, 11)
	conferir(c.alerta() == "critica", "Não pisca: só some com 3 min")
	comida(v, 12)
	conferir(c.alerta() == "", "Com 3 min some")
	# Faltando gente (ou campo), o limite volta a ser 5 min, com a mesma folga.
	var lavradores: Array = r.moradores.filter(func(m): return m.oficio == "agricultor")
	for m in lavradores:
		v.oficios.dar(m, "construtor")
	comida(v, 20)
	conferir(c.alerta() == "pouca", "5 min exatos faltando agricultor: ainda amarelo")
	comida(v, 19)
	conferir(c.alerta() == "critica", "Menos de 5 min faltando agricultor: laranja")
	comida(v, 23)
	conferir(c.alerta() == "critica", "Faltando agricultor, só some com 6 min")
	for m in lavradores:
		v.oficios.dar(m, "agricultor")
	comida(v, 16)
	conferir(c.alerta() == "" and c.alerta() == "", "Pondo os agricultores com 4 min, apaga e não volta")
	# Descendo aos poucos, com campos bastando ou sem nenhum, nunca pula do nada (ou do amarelo) para o vermelho.
	for com_campos in [true, false]:
		if not com_campos:
			for campo in v.campos.lista:
				campo.alcancavel = false
		c.pouca = false
		c.critica = false
		comida(v, 60)
		c.restaurar_refeicao(null)
		var niveis := []
		for i in 1000:
			c.comer(1.0)
			var nivel: String = c.alerta()
			if niveis.is_empty() or niveis[-1] != nivel:
				niveis.append(nivel)
		conferir(niveis == (["", "critica", "acabou"] if com_campos else ["", "pouca", "critica", "acabou"]), "Ordem dos avisos (%s)" % [niveis])
	for campo in v.campos.lista:
		campo.alcancavel = true
	# Clique: campo maduro sem gente, campo que não basta (praça), sem campo (praça).
	var maduro = v.campos.lista[1]
	maduro.estagio = Campos.DOURADO
	conferir(v.campos.com_problema() == maduro and c.lugar_do_problema() == maduro.no.position, "O problema é o campo maduro sem ninguém")
	r.atualizar_painel()
	conferir(r.aviso_comida.mouse_filter == Control.MOUSE_FILTER_STOP and r.aviso_comida.tooltip_text != "", "O aviso de comida recebe o clique")
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_LEFT
	clique.pressed = true
	r.aviso_comida.gui_input.emit(clique)
	for i in 120:
		v.deslizar_camera(1.0 / 60)
	conferir(Vector2(v.alvo.x, v.alvo.z).distance_to(Vector2(maduro.no.position.x, maduro.no.position.z)) < 0.5 and v.destino_da_camera == null, "A câmera desliza até o campo e para")
	v.levar_camera(Vector3(170, 0, 0))
	for i in 200:
		v.deslizar_camera(1.0 / 60)
	conferir(v.destino_da_camera == null, "Lugar além do limite da câmera: para no limite")
	v.levar_camera(Vector3.ZERO)
	v.vista(1)
	conferir(v.destino_da_camera == null, "Escolher uma vista cancela o deslize")
	maduro.alcancavel = false
	conferir(c.lugar_do_problema() == maduro.no.position, "Campo sem caminho também é problema")
	maduro.alcancavel = true
	maduro.estagio = Campos.VERDE
	povoar(v, 30)
	conferir(c.faltam_campos() and c.lugar_do_problema() == v.oficios.marco.position, "Campos andando mas poucos: leva à praça")
	for campo in v.campos.lista.duplicate():
		v.construcao.demolicao.demolir(v.construcao.demolicao.alvo_em(campo.no.position))
	conferir(v.campos.com_problema() == null and c.lugar_do_problema() == v.oficios.marco.position, "Sem campo: leva à praça")
	# O aviso de crescimento só aparece sem aviso de comida, e o clique passa por ele.
	v.familias.aviso = "NASCER_FALTA_CASA"
	r.atualizar_painel()
	conferir(tr("NASCER_FALTA_CASA") not in r.aviso_comida.text, "Com aviso de comida, o de crescimento espera")
	comida(v, 200)
	c.alerta()
	r.atualizar_painel()
	conferir(r.aviso_comida.text == tr("NASCER_FALTA_CASA") and r.aviso_comida.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Com comida, o de crescimento volta, sem clique")
	await soltar([v])

func testar_campo_verde() -> void:
	var v = await ilha(16)
	conferir(not v.cidade.campo_verde_dado, "Partida nova: o campo verde está guardado")
	# Obra cancelada antes de terminar não gasta.
	var o := comecar(v)
	v.construcao.demolicao.demolir(v.construcao.demolicao.alvo_em(o.modelo.position))
	conferir(v.campos.em_obra.is_empty() and not v.cidade.campo_verde_dado, "Cancelar a obra não gasta o campo verde")
	# Salvo com a obra no meio: o benefício continua valendo.
	o = comecar(v)
	var meio = await recarregar(v)
	conferir(not meio.cidade.campo_verde_dado, "Salvar com o campo em obra não gasta")
	conferir(terminar(meio, meio.construcao.obras.back()).estagio == Campos.VERDE, "E ele nasce verde depois de carregar")
	var primeiro = terminar(v, o)
	conferir(primeiro.estagio == Campos.VERDE and primeiro.tempo == 0.0 and v.cidade.campo_verde_dado, "O primeiro nasce verde")
	conferir(terminar(v, comecar(v)).estagio == Campos.BROTO, "O segundo nasce broto")
	# Demolir todos e refazer.
	for c in v.campos.lista.duplicate():
		v.construcao.demolicao.demolir(v.construcao.demolicao.alvo_em(c.no.position))
	conferir(v.campos.lista.is_empty(), "Todos demolidos")
	conferir(terminar(v, comecar(v)).estagio == Campos.BROTO, "Demolir e refazer: nasce broto")
	for c in v.campos.lista.duplicate():
		v.construcao.demolicao.demolir(v.construcao.demolicao.alvo_em(c.no.position))
	# Salvar sem nenhum campo e carregar: continua gasto.
	var w = await recarregar(v)
	conferir(w.campos.lista.is_empty() and w.cidade.campo_verde_dado, "Carregar sem nenhum campo: continua gasto")
	conferir(terminar(w, comecar(w)).estagio == Campos.BROTO, "Carregar e refazer: nasce broto")
	await soltar([v, w, meio])

func testar_saves() -> void:
	var v = await ilha(16)
	var campo = terminar(v, comecar(v))
	campo.tempo = 50.0
	comida(v, 33)
	for i in 7:
		v.celeiros.comer(1.0)
	conferir(v.celeiros.conta == 16 and is_equal_approx(v.celeiros.proxima_refeicao, 3.0), "Refeição no meio")
	var w = await recarregar(v)
	conferir(w.celeiros.total() == 33 and w.celeiros.conta == 16 and is_equal_approx(w.celeiros.proxima_refeicao, 3.0), "Carregar volta no meio da mesma refeição")
	conferir(w.campos.lista.size() == 1 and w.campos.lista[0].estagio == Campos.VERDE and is_equal_approx(w.campos.lista[0].tempo, 50.0), "Carregar não adianta o campo que já existe")
	# Save de antes da 3E com campo pronto: benefício usado. Sem campo: ainda vale.
	var antigo := Arquivo.capturar(v)
	var cidade: Dictionary = Arquivo.cidade_do_jogador(antigo)
	cidade.erase("campo_verde_dado")
	cidade.erase("refeicao")
	conferir(Arquivo.gravar(CAMINHO, antigo) and not Arquivo.ler(CAMINHO).is_empty(), "Save de antes da 3E abre")
	var x = await ilha(0)
	Arquivo.restaurar(x, antigo)
	conferir(x.cidade.campo_verde_dado and x.celeiros.conta == 0 and terminar(x, comecar(x)).estagio == Campos.BROTO, "Save antigo com campo: o próximo nasce broto")
	var y = await ilha(16)
	var sem_campo := Arquivo.capturar(y)
	Arquivo.cidade_do_jogador(sem_campo).erase("refeicao")
	var z = await ilha(0)
	Arquivo.restaurar(z, sem_campo)
	conferir(terminar(z, comecar(z)).estagio == Campos.VERDE, "Save antigo sem campo: o primeiro nasce verde")
	# Valores estragados não abrem.
	for ruim in [{campo_verde_dado = 1}, {refeicao = 3}, {refeicao = {falta = 9.0, conta = 0}}, {refeicao = {falta = 1.0, conta = 48}}, {refeicao = {falta = NAN, conta = 0}}]:
		var d := Arquivo.capturar(v)
		Arquivo.cidade_do_jogador(d).merge(ruim, true)
		Arquivo.gravar(CAMINHO, d)
		conferir(Arquivo.ler(CAMINHO).is_empty(), "Recusa %s" % ruim)
	await soltar([v, w, x, y, z])
