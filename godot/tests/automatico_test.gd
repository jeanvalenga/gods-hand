extends "res://tests/essencia_test.gd"

# O automático da Casa de Ofícios (Jean e GPTÉCO, 28 dez): a vila decide pela necessidade, sem porcentagem.
# Rodar: godot --headless --path godot --script res://tests/automatico_test.gd [-- nome do caso]
const Automatico = preload("res://automatico.gd")

func testar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["liberar", "painel", "frases", "campo", "estoque", "obras", "sobra", "da_mao", "noite", "fome", "crescimento", "freio", "oficio_novo", "salvar"]:
		if pedidos.is_empty() or caso in pedidos:
			await call(caso)
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)

# Uma vila com a Casa de pé, todos livres, sem agricultura e com o automático liberado e ligado.
func vila(gente := 60):
	var v = await ilha(gente)
	obra(v, CASA)
	todos(v, Oficios.LIVRE)
	v.cidade.automatico = {ligado = true, crescimento = false}
	return v

func conferencias(v, quantas: int) -> void:
	for i in quantas:
		v.ciclo.simulado += Automatico.CONFERIR
		v.oficios.automatico.espera = 0.0
		v.oficios.automatico.atualizar(0.1)

func comida(v, minutos: float) -> void:
	v.celeiros.saldo(Pronta.celeiro(v)).quantidade = ceili(minutos * v.rotinas.moradores.size() * v.campos.CONSUMO_POR_MINUTO)

func dar_a(v, oficio: String, quantos: int) -> Array:
	var gente: Array = v.rotinas.moradores.filter(func(m): return m.oficio == "").slice(0, quantos)
	for m in gente:
		v.oficios.dar(m, oficio)
	return gente

func liberar() -> void:
	var v = await ilha(99)
	var a = v.oficios.automatico
	var p = v.oficios.gestao
	obra(v, CASA)
	conferencias(v, 1)
	p.abrir()
	conferir(not a.liberado() and not p.fileira.visible and p.mostrando("oficios"), "Com 99 moradores a aba nem aparece")
	p.fechar()
	var casa = v.oficios.casa
	v.oficios.casa = null
	povoar(v, 100)
	conferencias(v, 1)
	conferir(not a.liberado(), "Com 100 e sem a Casa, também não")
	v.oficios.casa = casa
	conferencias(v, 1)
	conferir(a.liberado() and not a.ligado() and not a.cresce() and v.familias.recado == tr("AUTOMATICO_LIBERADO"), "Com os dois, libera desligado, no crescimento manual, e avisa")
	var antes: Dictionary = v.oficios.contar()
	conferencias(v, 60)
	conferir(v.oficios.contar() == antes, "Desligado, ninguém muda")
	await fim(v)

func painel() -> void:
	var v = await vila(100)
	var a = v.oficios.automatico
	var p = v.oficios.gestao
	a.ligar(false)
	p.abrir()
	p.abas.automatico.pressed.emit()
	conferir(p.mostrando("automatico") and p.chave.text == tr("AUTOMATICO_LIGAR") and p.frase.text == tr("AUTOMATICO_TEXTO"), "Desligado explica o que faz")
	p.chave.pressed.emit()
	conferir(a.ligado() and p.chave.text == tr("AUTOMATICO_DESLIGAR") and p.frase.text == tr("AUTOMATICO_COMECANDO"), "O botão liga")
	conferir(p.crescimento[false].button_pressed and not p.crescimento[true].button_pressed, "Crescimento começa no manual")
	p.crescimento[true].pressed.emit()
	conferir(a.cresce() and p.crescimento[true].button_pressed and not p.crescimento[false].button_pressed, "E passa pro automático")
	p.crescimento[false].pressed.emit()
	conferir(not a.cresce(), "E volta")
	conferencias(v, 1)
	p.conferir()
	conferir(p.frase.text == tr(a.frase()) and p.frase.text != tr("AUTOMATICO_COMECANDO") and "\n" not in p.frase.text, "Uma frase só: %s" % p.frase.text)
	await process_frame
	await process_frame
	var tela: Vector2 = root.get_visible_rect().size
	conferir(p.caixa.size.y <= tela.y and p.caixa.position.y >= 0.0, "Cabe na tela (%d de %d)" % [p.caixa.size.y, tela.y])
	p.paginas.automatico.get_node("Numeros").pressed.emit()
	conferir(p.mostrando("oficios") and p.numeros[Oficios.LIVRE].text == str(v.oficios.contar()[""]), "O botão leva pros números")
	await fim(v)

# Cada situação e a frase dela.
func frases() -> void:
	var v = await vila(60)
	var a = v.oficios.automatico
	comida(v, 1.0)
	conferencias(v, 1)
	conferir(a.frase() == "AUTOMATICO_FALTA_CAMPO", "Sem campo e sem comida: %s" % a.frase())
	comida(v, 30.0)
	var o := obra(v, "Casa", false)
	conferencias(v, 1)
	conferir(a.frase() == "AUTOMATICO_OBRAS", "Obra com material: %s" % a.frase())
	Pronta.estoque(v).madeira = 0
	conferencias(v, 1)
	conferir(a.frase() == "AUTOMATICO_MADEIRA", "Falta madeira: %s" % a.frase())
	for n in v.rotinas.reservas.keys():
		v.remover_arvore(n)
	conferencias(v, 1)
	conferir(a.frase() == "AUTOMATICO_MADEIRA_ACABOU", "E não há árvore: %s" % a.frase())
	demolir(v, o)
	conferencias(v, 1)
	conferir(a.frase() == "AUTOMATICO_EM_DIA", "Sem obra: %s" % a.frase())
	for chave in ["COMIDA", "FALTA_CELEIRO", "PEDRA", "PEDRA_CHEIA", "PEDRA_ACABOU", "MADEIRA_CHEIA", "CRESCE_COMIDA", "CRESCE_CAMPO", "FALTA_GENTE"]:
		if tr("AUTOMATICO_" + chave) == "AUTOMATICO_" + chave:
			conferir(false, "Falta o texto de " + chave)
	await fim(v)

# Dois por campo com a comida guardada, até as quatro vagas quando ela aperta, e nunca acima delas.
func campo() -> void:
	var v = await vila(20)
	var a = v.oficios.automatico
	for i in 4:
		obra(v, "Campo")
	var vagas: int = v.campos.lista.reduce(func(s, c): return s + v.campos.vagas(c.area()), 0)
	povoar(v, v.campos.cabem())
	todos(v, "")
	comida(v, 30.0)
	conferencias(v, 20)
	conferir(vagas == 16 and v.oficios.contar().agricultor == 8, "Com comida, dois por campo (%d em %d vagas)" % [v.oficios.contar().agricultor, vagas])
	comida(v, 5.0)
	conferencias(v, 20)
	var meio: int = v.oficios.contar().agricultor
	comida(v, 0.5)
	conferencias(v, 20)
	conferir(meio > 8 and meio < 16 and v.oficios.contar().agricultor == 16, "Apertando, entram os outros: %d, e depois todas as vagas" % meio)
	comida(v, 0.0)
	conferencias(v, 20)
	conferir(v.oficios.contar().agricultor == 16, "Nem na fome passa das vagas")
	povoar(v, roundi(v.campos.cabem() * 1.5))
	comida(v, 30.0)
	conferencias(v, 20)
	conferir(v.oficios.contar().agricultor == 16, "Gente demais pros campos: todas as vagas, mesmo com comida guardada")
	await fim(v)

func estoque() -> void:
	var v = await vila(60)
	Pronta.estoque(v).madeira = 100
	Pronta.estoque(v).pedra = 50
	conferencias(v, 20)
	var cheio: Dictionary = v.oficios.contar()
	Pronta.estoque(v).madeira = 0
	Pronta.estoque(v).pedra = 0
	conferencias(v, 20)
	var vazio: Dictionary = v.oficios.contar()
	conferir(cheio.lenhador == 1 and cheio.pedreiro == 1 and vazio.lenhador > 4 and vazio.pedreiro > 4, "Estoque cheio pede um de cada; vazio, mais (%d lenhadores, %d mineiros)" % [vazio.lenhador, vazio.pedreiro])
	for n in v.rotinas.reservas.keys():
		if n.scene_file_path.ends_with("/pedra.glb"):
			v.remover_arvore(n)
	conferencias(v, 40)
	conferir(v.oficios.contar().pedreiro == 0, "Sem pedra na ilha nem Pedreira, nenhum mineiro")
	obra(v, "Pedreira")
	conferencias(v, 20)
	conferir(v.oficios.contar().pedreiro > v.pedreiras.VAGAS and v.oficios.contar().pedreiro <= v.pedreiras.VAGAS + 1, "Com ela, um por vaga e um de fora (%d)" % v.oficios.contar().pedreiro)
	await fim(v)

# Obra parada por falta de material não chama construtor.
func obras() -> void:
	var v = await vila(80)
	var a = v.oficios.automatico
	for i in 4:
		obra(v, "Casa", false)
	Pronta.estoque(v).madeira = 0
	for p in v.lenha.pilhas.keys():
		v.lenha.pilhas[p].quantidade = 0
	var parada: int = a.construtores().quer
	Pronta.estoque(v).madeira = 60
	conferir(parada == a.PRONTIDAO + 1 and a.construtores().quer == 4 * v.construcao.fichas["Casa"].construtores, "Sem madeira %d de prontidão; com ela, as vagas das quatro casas (%d)" % [parada, a.construtores().quer])
	await fim(v)

# Tira gente só depois de confirmar, poucos por vez, sem interromper trabalho.
func sobra() -> void:
	var v = await vila(60)
	var a = v.oficios.automatico
	Pronta.estoque(v).madeira = 100
	dar_a(v, Oficios.LENHADOR, 20)
	conferencias(v, a.CONFIRMA - 1)
	conferir(v.oficios.contar().lenhador == 20, "Ainda confirmando: ninguém sai")
	var ocupado = v.rotinas.moradores.filter(func(m): return m.oficio == Oficios.LENHADOR)[0]
	ocupado.carga = 2
	conferencias(v, 1)
	conferir(v.oficios.contar().lenhador == 20 - a.POR_VEZ, "Confirmado, saem %d por vez" % a.POR_VEZ)
	conferencias(v, 20)
	conferir(ocupado.oficio == Oficios.LENHADOR, "Com carga nas costas, fica até entregar")
	ocupado.carga = 0
	conferencias(v, 2)
	conferir(v.oficios.contar().lenhador == 1, "Sobra um")
	# Agricultor sem campo que está levando material pra uma obra não é sobra.
	var o := obra(v, "Casa")
	dar_a(v, Oficios.AGRICULTOR, 10)
	var levando = v.rotinas.moradores.filter(func(m): return m.oficio == Oficios.AGRICULTOR)[0]
	levando.obra = o
	conferencias(v, a.CONFIRMA_CAMPO + 10)
	conferir(levando.oficio == Oficios.AGRICULTOR and v.oficios.contar().agricultor < 10, "Quem leva material pra obra fica até voltar (%d)" % v.oficios.contar().agricultor)
	levando.obra = {}
	await fim(v)

func da_mao() -> void:
	var v = await vila(60)
	var a = v.oficios.automatico
	Pronta.estoque(v).madeira = 100
	var gente := dar_a(v, Oficios.LENHADOR, 5)
	v.oficios.da_mao(gente[0])
	v.oficios.mais(Oficios.LENHADOR)
	conferir(v.rotinas.moradores.filter(func(m): return a.da_mao(m)).size() == 2, "Solto pela mão e dado no painel contam como escolha do jogador")
	conferencias(v, 40)
	conferir(v.oficios.contar().lenhador == 2 and gente[0].oficio == Oficios.LENHADOR, "Os dois ficam, os outros saem")
	conferencias(v, ceili(a.DA_MAO / a.CONFERIR))
	conferir(v.oficios.contar().lenhador == 1, "Um dia depois, a vila volta a decidir")
	await fim(v)

func noite() -> void:
	var v = await vila(60)
	Pronta.estoque(v).madeira = 100
	dar_a(v, Oficios.LENHADOR, 20)
	v.rotinas.noite = true
	conferencias(v, 60)
	conferir(v.oficios.contar().lenhador == 20 and v.oficios.contar()[""] == 40, "De noite ninguém troca")
	v.rotinas.noite = false
	conferencias(v, 5)
	conferir(v.oficios.contar().lenhador == 20, "E a noite não conta como confirmação")
	await fim(v)

func fome() -> void:
	var v = await vila(60)
	var a = v.oficios.automatico
	for i in 4:
		obra(v, "Campo")
	comida(v, 30.0)
	todos(v, Oficios.CONSTRUTOR)
	for m in v.rotinas.moradores:
		m.oficio_desde = v.familias.agora()
	comida(v, 0.0)
	v.campos.faltam = 12
	conferencias(v, 1)
	conferir(v.oficios.contar().agricultor == a.POR_VEZ_NA_FOME, "Sem comida e com campo chamando, o reforço vem na hora (%d)" % v.oficios.contar().agricultor)
	v.campos.faltam = 0
	var antes: int = v.oficios.contar().agricultor
	conferencias(v, 1)
	conferir(v.oficios.contar().agricultor == antes, "Com o trigo crescendo, não arranca ninguém do serviço")
	await fim(v)

func crescimento() -> void:
	var v = await vila(60)
	var a = v.oficios.automatico
	for i in 6:
		obra(v, "Campo")
	comida(v, 30.0)
	var reps := func() -> Array: return v.rotinas.moradores.filter(func(m): return m.oficio == Oficios.REPRODUTOR)
	conferencias(v, 30)
	conferir(reps.call().is_empty(), "No manual, nenhum reprodutor")
	a.crescer(true)
	comida(v, 1.0)
	conferencias(v, 5)
	conferir(a.comida_pouca and reps.call().is_empty(), "Com pouca comida, espera")
	comida(v, 30.0)
	conferencias(v, 60)
	var n: int = reps.call().size()
	conferir(n > 5 and n <= a.adultos() / v.familias.ADULTOS_POR_REPRODUTOR and reps.call().all(func(m): return m.par != null), "Com comida, até um a cada três adultos, todos com par (%d)" % n)
	a.crescer(false)
	conferencias(v, 60)
	conferir(reps.call().size() == n, "De volta ao manual, não tira nenhum")
	await fim(v)

# O freio olha o que cabe: 212 moradores e um celeiro só guardam 9,4 min, e antes ele só soltava com 15.
func freio() -> void:
	var v = await vila(212)
	var a = v.oficios.automatico
	conferir(is_equal_approx(a.cheio(), 500.0 / 53.0) and a.volta() < a.cheio() and a.para() < a.volta(), "Para em %.1f e volta em %.1f min, com %.1f de teto" % [a.para(), a.volta(), a.cheio()])
	comida(v, a.para() - 0.5)
	conferencias(v, 1)
	conferir(a.comida_pouca, "Pouca comida: freia")
	comida(v, a.volta() - 0.3)
	conferencias(v, 1)
	conferir(a.comida_pouca, "Não fica ligando e desligando")
	comida(v, a.volta() + 0.3)
	conferencias(v, 1)
	conferir(not a.comida_pouca, "E solta antes do celeiro cheio")
	await fim(v)
	v = await vila(16)
	conferir(v.oficios.automatico.para() == 10.0 and v.oficios.automatico.volta() == 15.0, "Na vila pequena, os 10 e 15 min de antes")
	await fim(v)

# Um ofício novo: entra na conta com a regra dele, e só depois de liberado.
func oficio_novo() -> void:
	Oficios.TODOS.append("teste")
	Oficios.NOMES.teste = "OFICIO_AGRICULTOR"
	Oficios.COR.teste = "Rosa"
	Oficios.exige.teste = "Segredo"
	var v = await vila(60)
	var a = v.oficios.automatico
	a.regras.teste = func(): return {minimo = 2, quer = 5, vagas = 5}
	conferencias(v, 5)
	conferir(not a.visto.has("teste"), "Trancado, não entra na conta")
	v.deus.conhecimentos.append("Segredo")
	a.medir()
	conferir(a.visto.teste.alvo == 5 and a.o_que_mais_falta(v.oficios.contar()) != "", "Liberado, pede cinco")
	await fim(v)
	for tabela in [Oficios.NOMES, Oficios.COR, Oficios.exige]:
		tabela.erase("teste")
	Oficios.TODOS.erase("teste")

func salvar() -> void:
	var v = await vila(20)
	v.oficios.automatico.crescer(true)
	var m = dar_a(v, Oficios.LENHADOR, 3)[1]
	# Salvar no mesmo instante: a conta do que falta arredonda pra cima neste relógio, e o save tem que abrir.
	v.ciclo.simulado = 1024.016666666064
	v.oficios.da_mao(m)
	conferir(m.da_mao_ate - v.familias.agora() > 1200.0 and not gravar_e_ler(Arquivo.capturar(v)).is_empty(), "Escolheu e salvou na hora: o save abre")
	v.ciclo.simulado += 200.0
	var i: int = v.rotinas.moradores.find(m)
	var d := gravar_e_ler(Arquivo.capturar(v))
	conferir(not d.is_empty() and d.versao == 3, "Grava e lê, na mesma versão")
	var w = await ilha(3)
	Pronta.restaurar(w, d)
	var a = w.oficios.automatico
	conferir(a.ligado() and a.cresce(), "Volta ligado, com o crescimento automático")
	conferir(absf(w.rotinas.moradores[i].da_mao_ate - w.familias.agora() - 1000.0) < 0.01 and w.rotinas.moradores.filter(func(x): return a.da_mao(x)).size() == 1, "A escolha do jogador guarda o tempo que falta")
	await fim(w)
	# As porcentagens de antes não valem mais: o save abre e segue ligado, no crescimento manual.
	d = Arquivo.capturar(v)
	Arquivo.cidade_do_jogador(d).automatico = {ligado = true, metas = {"agricultor": 50, "lenhador": 10}}
	w = await ilha(3)
	conferir(Pronta.restaurar(w, gravar_e_ler(d)) and w.cidade.automatico == {ligado = true, crescimento = false}, "Save com porcentagens abre")
	await fim(w)
	for ruim in [3, {ligado = 1}, {crescimento = true}, {ligado = true, crescimento = 2}]:
		d = Arquivo.capturar(v)
		Arquivo.cidade_do_jogador(d).automatico = ruim
		conferir(gravar_e_ler(d).is_empty(), "Recusa %s" % [ruim])
	await fim(v)
