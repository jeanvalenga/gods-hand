extends SceneTree

# Árvore dos Desejos e templo construído (Jean e GPTÉCO, 25 dez): a árvore na praça, os três desejos, o relógio de
# quem ignora, as pausas de quem resolve, a dica, o templo no menu e os saves de antes.
# Rodar: godot --headless --path godot --script res://tests/desejos_test.gd [-- nome do caso]
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Desejos = preload("res://desejos.gd")
const PASSO := 1.0 / 20
const CAMINHO := "user://desejos-teste.save"
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func ilha(gente := 16, mapa := 3):
	seed(11)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	Pronta.estoque(v).madeira = 90
	Pronta.estoque(v).pedra = 60
	v.celeiros.consumindo = false
	while v.rotinas.moradores.size() < gente:
		v.rotinas.nascer(v.rotinas.casa_com_vaga())
	v.familias.repartir()
	v.oficios.repartir()
	v.ciclo.hora = 200.0
	return v

func passar(v, segundos: float, passo := PASSO) -> void:
	for i in roundi(segundos / passo):
		v._physics_process(passo)

func plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func soltar(v) -> void:
	v.queue_free()
	await process_frame

func testar() -> void:
	var args := OS.get_cmdline_user_args()
	for caso in ["praca", "copa", "templo", "relogio", "comida", "casa", "criancas", "mensageiro", "dica", "eclipse", "aurora", "revisao", "cuidar", "crise", "salvar"]:
		if args.is_empty() or caso in args:
			await call("testar_" + caso)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)

func comecar(v, tipo: String, de := 18) -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	for raio in range(de, 80, 2):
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

func pronto(v, tipo: String) -> Dictionary:
	var o := comecar(v, tipo)
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	return o

func demolir(v, o: Dictionary) -> void:
	v.construcao.demolicao.demolir({predio = o.modelo, obra = o})

# --- Praça ---------------------------------------------------------------------------------------

func testar_praca() -> void:
	var v = await ilha()
	conferir(v.templo == null and v.desejos.colocada, "Jogo novo: árvore na praça, sem templo")
	conferir(plano(v.desejos.no.position).distance_to(v.construcao.praca.centro) < 0.01, "Bem no meio da praça")
	conferir(v.fixos.has(v.desejos.lote()) and v.rotinas.mapa.is_point_solid(Vector2i(plano(v.desejos.no.position).round())), "O pé dela fecha a passagem")
	var alcanca := 0
	var r = v.rotinas
	var praca: Vector2i = r.perto(v.construcao.praca.centro, 0)
	for casa in v.construcao.casas_em_ordem():
		alcanca += int(not r.mapa.get_id_path(r.perto(plano(v.construcao.ponto_de_uso(casa, "entrada").global_position)), praca).is_empty())
	conferir(alcanca == v.construcao.casas_em_ordem().size(), "Todas as casas continuam ligadas à praça")
	v.construcao.selecionar("Demolir")
	conferir(v.construcao.demolicao.alvo_em(v.solo_em(v.desejos.no.position)).get("recusa", "") == "NAO_DEMOLIVEL", "O martelo recusa a árvore")
	v.construcao.cancelar()
	r.atualizar_rede()
	var na_praca := false
	for i in 400:
		var q = r.ponto_de_passeio("arvore", v.construcao.praca.centro, 40.0)
		na_praca = na_praca or q != null
	conferir(na_praca, "O passeio passa pela árvore")
	v._process(PASSO)
	conferir(Desejos.TODOS.all(func(nome): return not v.desejos.no.get_node("Desejo" + nome.capitalize()).visible), "Sem desejo, nada pendurado")
	await soltar(v)

# --- Templo ----------------------------------------------------------------------------------------

func rezando(v) -> int:
	return v.rotinas.moradores.filter(func(m): return m.estado in ["templo", "rezar"] or m.depois_de_sair.get("estado", "") == "templo").size()

func testar_templo() -> void:
	var v = await ilha()
	var c = v.construcao
	var r = v.rotinas
	conferir(c.catalogo.aba_de("Templo") == "Fé" and "Templo" in c.catalogo.itens() and c.fichas["Templo"].conhecimento == "", "Templo no menu desde o começo, na aba Fé")
	conferir(c.preco_base("Templo") == Vector2i(20, 18) and c.fichas["Templo"].ato == "", "Custa 20 madeiras e 18 pedras e não mexe no alinhamento")
	var viu := 0
	for i in 600:
		passar(v, 0.5, 0.1)
		viu += rezando(v)
	conferir(viu == 0 and not r.tem_oracao(), "Sem lugar de oração ninguém reza, nem na árvore")
	conferir(v.deus.fe > 59.0, "E a fé sobe sozinha (%.0f em 5 min)" % v.deus.fe)
	var o := comecar(v, "Templo")
	conferir(not o.is_empty() and c.ja_tem("Templo") and v.templo == null and not r.tem_oracao(), "Templo em obra ainda não serve pra rezar")
	c.selecionar("Templo")
	var livre := false
	for i in 24:
		c.atualizar(v.solo_em(Pronta.armazem(v).position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * 45))
		livre = livre or c.local_livre
	conferir(not livre and c.motivo_predio == tr("MOTIVO_UM_TEMPLO"), "Só um por cidade")
	c.cancelar()
	for m in r.moradores.slice(0, 5):
		v.oficios.dar(m, "construtor")
	var t := 0.0
	while o in c.obras and t < 900.0:
		v.ciclo.hora = 300.0
		passar(v, 5.0, 0.1)
		t += 5.0
	conferir(o not in c.obras and v.templo == o.modelo and not v.has_node("Templo"), "Os construtores terminam em %.0f s" % t)
	conferir(not c.copiar(v.solo_em(o.alvo)) and c.tipo == "", "Clicar no templo não copia")
	viu = 0
	for i in 600:
		v.ciclo.hora = 300.0
		passar(v, 0.5, 0.1)
		viu += rezando(v)
	conferir(viu > 0, "Com templo, eles rezam")
	# Quanto rende cada lugar.
	var m = r.moradores[0]
	var rende := func(onde: Vector3) -> float:
		m.esperar()
		m.estado = "rezar"
		m.alvo = onde
		m.tempo = 100.0
		var antes: float = r.fe
		r.atualizar_morador(m, 1.0, 0.0)
		m.esperar()
		return r.fe - antes
	conferir(is_equal_approx(rende.call(v.templo.position), 0.30), "Templo: 0,30 de fé por segundo")
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 60.0
	v.ceu.atualizar(0.0)
	conferir(v.ceu.mancha_templo.visible and not v.ceu.copias_templo.is_empty() and plano(v.ceu.mancha_templo.global_position).distance_to(plano(v.templo.position)) < 0.1, "De noite o templo construído brilha")
	var s := pronto(v, "Santuário")
	conferir(is_equal_approx(rende.call(s.modelo.position), 0.0), "Santuário sem reza")
	v.ciclo.hora = 300.0
	v._physics_process(PASSO)
	# Demolido no meio de uma oração e com alguém a caminho.
	m.estado = "rezar"
	m.alvo = v.templo.position
	m.tempo = 50.0
	var n = r.moradores[1]
	n.esperar()
	n.alvo = v.templo.position
	n.estado = "templo"
	n.caminho = PackedVector2Array([plano(n.corpo.position) + Vector2(0.5, 0)])
	var onde: Vector3 = v.templo.position
	demolir(v, o)
	conferir(v.templo == null and m.estado == "espera" and v.ceu.copias_templo.is_empty() and not c.ja_tem("Templo"), "Demolido: param de rezar e dá pra construir outro")
	n.estado = "templo"
	n.alvo = onde
	n.caminho = PackedVector2Array([plano(n.corpo.position) + Vector2(0.5, 0)])
	var parou := false
	for i in 60:
		passar(v, PASSO)
		parou = parou or n.estado != "templo"
	conferir(parou and n.estado != "rezar", "Quem vinha não reza no terreno vazio")
	demolir(v, s)
	passar(v, 60.0, 0.1)
	viu = 0
	for i in 200:
		v.ciclo.hora = 300.0
		passar(v, 0.5, 0.1)
		viu += rezando(v)
	conferir(viu == 0, "Sem nenhum, a reza para")
	await soltar(v)

# --- Relógio ---------------------------------------------------------------------------------------

# Liga um desejo à mão, sem que nada o atenda nem o resolva.
class Teimoso:
	extends "res://desejos.gd"
	var querendo := []
	var resolve := []
	func quer(nome: String) -> bool:
		return nome in querendo
	func atendido(d: Desejo) -> bool:
		return d.nome not in querendo
	func faz_sentido(_nome: String) -> bool:
		return true
	func resolvendo(d: Desejo, _dt: float) -> bool:
		return d.nome in resolve

func teimoso(v, nomes: Array):
	var d = Teimoso.new(v)
	d.no = v.desejos.no
	d.materiais = v.desejos.materiais
	d.colocada = true
	d.querendo = nomes
	v.desejos = d
	return d

func ignorar(v, d, dias: float) -> int:
	var antes: int = v.deus.alinhamento
	for i in roundi(dias * Desejos.DIA / 5.0):
		d.conferir(5.0)
	return v.deus.alinhamento - antes

func testar_relogio() -> void:
	var v = await ilha()
	var d = teimoso(v, ["comida"])
	for i in 2:
		d.conferir(5.0)
	conferir(not d.lista.comida.ativo, "Um aperto de 10 s não pendura nada")
	d.conferir(5.0)
	conferir(d.lista.comida.ativo, "Com 15 s, o pedido aparece")
	var dias := range(5).map(func(_i): return ignorar(v, d, 1.0))
	conferir(dias == [0, -10, -25, -50, -50], "Comida ignorada, por dia, em centésimos de por cento: %s" % [dias])
	d = teimoso(v, ["criancas"])
	for i in 3:
		d.conferir(5.0)
	dias = range(5).map(func(_i): return ignorar(v, d, 1.0))
	conferir(dias == [0, 0, -5, -5, -5], "Crianças: %s" % [dias])
	d = teimoso(v, ["comida", "moradia", "criancas"])
	for i in 3:
		d.conferir(5.0)
	dias = range(4).map(func(_i): return ignorar(v, d, 1.0))
	conferir(dias == [0, -10, -25, -50], "Os três juntos: vale só o maior %s" % [dias])
	# Pausa e memória.
	d = teimoso(v, ["moradia"])
	for i in 3:
		d.conferir(5.0)
	ignorar(v, d, 1.5)
	var parado: float = d.lista.moradia.ignorado
	d.resolve = ["moradia"]
	conferir(ignorar(v, d, 3.0) == 0 and d.lista.moradia.ignorado == parado, "Resolvendo, o relógio para onde estava")
	conferir(not d.lista.moradia.ativo and d.lista.moradia.cuidando and d.lista.moradia.nivel() == 0.0, "E o pedido sai da árvore")
	d.resolve = []
	d.querendo = []
	d.conferir(5.0)
	conferir(not d.lista.moradia.ativo and d.lista.moradia.ignorado == parado, "Atendido: sai da árvore")
	d.querendo = ["moradia"]
	for i in 4:
		d.conferir(5.0)
	conferir(d.lista.moradia.ativo and d.lista.moradia.ignorado >= parado, "Voltou logo depois: continua de onde estava")
	d.querendo = []
	for i in 70:
		d.conferir(5.0)
	conferir(d.lista.moradia.ignorado == 0.0, "Resolvido de verdade: zera")
	conferir(v.deus.fe < 30.0 and v.deus.essencia == 0, "Nenhum prêmio em fé ou Essência")
	await soltar(v)

# --- Cada desejo -------------------------------------------------------------------------------------

func comida(v, quanto: int) -> void:
	for n in v.celeiros.locais:
		v.celeiros.locais[n].quantidade = 0
	v.celeiros.guardar(quanto)

func conferencias(v, segundos: float) -> void:
	for i in roundi(segundos / 5.0):
		v.desejos.conferir(5.0)

func testar_comida() -> void:
	var v = await ilha()
	var x = v.desejos.lista.comida
	# Um agricultor só: o que falta depois é gente.
	for m in v.rotinas.moradores:
		if m.oficio == "agricultor" and v.oficios.contar().agricultor > 1:
			v.oficios.dar(m, "lenhador")
	comida(v, 100)
	conferencias(v, 60)
	conferir(not v.desejos.algum(), "Com comida, ninguém pede comida")
	# Um celeiro cabe 500: 10% são 50, que com 16 bocas duram 12 min. Só vale com menos de 5 min, ou 20.
	comida(v, 20)
	conferencias(v, 60)
	conferir(v.celeiros.alerta() != "" and not x.ativo, "4% guardado, mas são 5 min: ainda não pede")
	comida(v, 19)
	conferencias(v, 20)
	conferir(x.ativo, "Menos de 5 min, pede comida")
	comida(v, 32)
	conferencias(v, 60)
	conferir(x.ativo, "Uma entrega de 12 não tira o pedido: sem piscar")
	comida(v, 40)
	conferencias(v, 5)
	conferir(not x.ativo, "Com 10 min, sai")
	comida(v, 0)
	conferencias(v, 20)
	conferir(x.ativo, "Zerou: pede")
	comida(v, 19)
	x.zerar()
	conferencias(v, 1200)
	conferir(x.ignorado >= 1200.0, "Sem fazer nada, o relógio corre")
	var o := comecar(v, "Campo")
	conferencias(v, 60)
	conferir(x.ignorado >= 1260.0, "Só riscar o campo no chão não para o relógio")
	var parado: float = x.ignorado
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, 5.0)
	conferencias(v, 5)
	conferir(not x.ativo and x.cuidando and x.ignorado == parado and v.desejos.festa > 0.0, "Com material e trabalho, conta como atendido: sai e a árvore floresce")
	v.desejos.festa = 0.0
	conferencias(v, 580)
	conferir(not x.ativo and x.ignorado == parado, "Quase 10 min sem ninguém mexer na obra: ainda não volta")
	conferencias(v, 60)
	conferir(x.ativo and not x.cuidando and x.ignorado >= parado and x.ignorado < parado + 60.0, "Obra largada: o pedido volta com o tempo que já tinha")
	v.construcao.trabalhar(o, 5.0)
	conferencias(v, 5)
	conferir(not x.ativo and v.desejos.festa == 0.0, "Retomou: sai de novo, sem outra festa")
	parado = x.ignorado
	v.construcao.trabalhar(o, o.total)
	for m in v.rotinas.moradores:
		if m.oficio != "agricultor" and v.oficios.contar().agricultor < 4:
			v.oficios.dar(m, "agricultor")
	conferencias(v, 5)
	conferir(x.cuidando and x.ignorado == parado and v.campos.sustentam() < 16, "Mais um agricultor num campo que ainda não basta: tempo de uma safra")
	conferencias(v, 580)
	conferir(x.cuidando and x.ignorado == parado, "Durante a safra, fora da árvore")
	conferencias(v, 100)
	conferir(x.ativo and x.ignorado > parado, "Passou a safra e continua faltando: o pedido volta")
	parado = x.ignorado
	pronto(v, "Campo")
	comida(v, 5)
	conferencias(v, 1500)
	conferir(v.campos.sustentam() >= 16 and x.ignorado == parado and x.cuidando and not x.ativo, "Produção que basta pra todos: espera a colheita o tempo que for (%d)" % v.campos.sustentam())
	# No papel basta, mas a comida acabou de verdade: a árvore mostra, sem cobrar.
	v.celeiros.crise = true
	comida(v, 0)
	conferencias(v, 1300)
	conferir(x.ativo and x.ignorado == parado, "Comida em zero com campos que bastam: o pedido aparece, e o relógio não corre")
	v.celeiros.crise = false
	comida(v, 150)
	conferencias(v, 5)
	conferir(not x.ativo and not x.cuidando and x.ignorado == 0.0 and v.desejos.festa == 0.0, "Comida de volta: o enfeite sai e o tempo zera, sem outra festa pela mesma falta")
	# Vila que oscila entre 5 e 10 min de comida: a festa não se repete.
	for m in v.rotinas.moradores:
		if m.oficio == "agricultor":
			v.oficios.dar(m, "lenhador")
	x.zerar()
	var festas := 0
	for i in 5:
		v.desejos.festa = 0.0
		comida(v, 19)
		conferencias(v, 60)
		conferir(x.ativo, "Oscilou pra baixo: pede")
		comida(v, 41)
		conferencias(v, 60)
		festas += int(v.desejos.festa > 0.0)
	conferir(festas == 1, "Cinco oscilações em 10 min, uma festa (%d)" % festas)
	for m in v.rotinas.moradores.slice(0, 4):
		v.oficios.dar(m, "agricultor")
	x.zerar()
	# Com os campos bastando, a comida baixa sem chegar a zero: a árvore nem pede.
	v.desejos.festa = 0.0
	comida(v, 10)
	var pediu := false
	for i in 60:
		conferencias(v, 5)
		pediu = pediu or x.ativo
	conferir(not pediu and x.cuidando and v.desejos.festa == 0.0, "Pouca comida com campos e gente que bastam: nem pede nem festeja")
	await soltar(v)

func testar_casa() -> void:
	var v = await ilha(16)
	var r = v.rotinas
	comida(v, 150)
	var x = v.desejos.lista.moradia
	conferencias(v, 60)
	conferir(not x.ativo, "Com casa pra todos, ninguém pede casa")
	while r.sem_casa().size() < 3:
		r.registrar(v.criar_aldeao(Pronta.armazem(v).position + Vector3(3, 0, 3)), null)
		v.familias.definir(r.moradores.back(), r.moradores.size() % 2 == 0, v.familias.INFANCIA + 300.0)
		r.realojar()
	conferencias(v, 30)
	conferir(x.ativo, "Gente na praça: pede casa")
	conferencias(v, 600)
	conferir(x.ignorado >= 590.0, "O relógio corre")
	# Riscar e cancelar sem parar não segura o relógio.
	var antes: float = x.ignorado
	for i in 6:
		var o := comecar(v, "Casa")
		conferencias(v, 60)
		demolir(v, o)
	conferir(x.ignorado >= antes + 355.0, "Riscar e cancelar não segura o relógio")
	# Entregar material e cancelar segura, mas só até o limite.
	antes = x.ignorado
	for i in 40:
		var o := comecar(v, "Casa")
		conferencias(v, 5)
		o.entregue.madeira = 2
		conferencias(v, 55)
		demolir(v, o)
	conferir(x.ativo and x.ignorado >= antes + 2400.0 - Desejos.PAUSA_MAXIMA * 1.1 - 60.0, "Entregar e cancelar 40 vezes só segura %d min (contou %.0f s de 2400)" % [Desejos.PAUSA_MAXIMA / 60, x.ignorado - antes])
	# De noite a obra dorme com a vila.
	var o := comecar(v, "Casa")
	x.pausa = 0.0
	conferencias(v, 5)
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, 10.0)
	conferencias(v, 5)
	antes = x.ignorado
	r.noite = true
	conferencias(v, 300)
	conferencias(v, 900)
	conferir(x.ignorado == antes and not x.ativo, "De noite a obra parada não conta como abandonada")
	r.noite = false
	x.pausa = 0.0
	conferencias(v, 540)
	conferir(x.ignorado == antes and not x.ativo, "De dia, 9 min sem ninguém mexer: ainda não conta")
	conferencias(v, 160)
	conferir(x.ativo and x.ignorado > antes, "Mais de 10 min parada: volta e conta")
	antes = x.ignorado
	v.construcao.trabalhar(o, o.total)
	r.realojar()
	conferencias(v, 5)
	conferir(r.sem_casa().is_empty() and not x.ativo, "Todos com casa: atendido")
	# Só homens: a casinha fica fora da árvore, senão denunciaria a criança secreta. Com um casal possível, aparece.
	x.zerar()
	r.moradores[0].casa = null
	var era: Array = r.moradores.map(func(m): return m.mulher)
	for m in r.moradores:
		m.mulher = false
	conferencias(v, 60)
	conferir(not r.sem_casa().is_empty() and not x.ativo, "Sem casal possível, a árvore não pede casa")
	for i in era.size():
		r.moradores[i].mulher = era[i]
	conferencias(v, 60)
	conferir(x.ativo, "Com casal possível, pede")
	for m in r.moradores:
		m.mulher = false
	conferencias(v, 5)
	conferir(not x.ativo, "Sem casal de novo: o pedido sai")
	await soltar(v)

func testar_criancas() -> void:
	var v = await ilha(16)
	var r = v.rotinas
	var f = v.familias
	var x = v.desejos.lista.criancas
	comida(v, 150)
	conferencias(v, 60)
	conferir(not x.ativo, "Só comida guardada, sem campo que sustente: não pede crianças")
	pronto(v, "Campo")
	pronto(v, "Campo")
	for m in r.moradores:
		if v.oficios.contar().agricultor < 4:
			v.oficios.dar(m, "agricultor")
	conferir(v.campos.sustentam() >= 16, "Produção sustentável")
	comida(v, 40)
	v.celeiros.alerta()
	conferencias(v, 60)
	conferir(not x.ativo, "Com 10 min de comida, ainda não")
	comida(v, 70)
	conferencias(v, 30)
	conferir(x.ativo and x.meta == 2, "Comida pra 15 min, produção e todos com teto: pede crianças (basta %d)" % x.meta)
	# Falta de casa depois não derruba o pedido.
	r.registrar(v.criar_aldeao(Pronta.armazem(v).position + Vector3(3, 0, 3)), null)
	f.definir(r.moradores.back(), true, v.familias.INFANCIA + 300.0)
	r.moradores.back().casa = null
	conferencias(v, 30)
	conferir(x.ativo, "Alguém ficou sem casa: o pedido continua")
	conferencias(v, 100)
	var antes: float = x.ignorado
	var mae = r.moradores.filter(func(m): return m.mulher and not m.crianca)[0]
	var pai = r.moradores.filter(func(m): return not m.mulher and not m.crianca)[0]
	mae.gravida_ate = f.agora() + 100.0
	mae.pai_do_bebe = pai.id
	conferencias(v, 600)
	conferir(x.ignorado == antes and x.cuidando and not x.ativo, "Gravidez em curso: o pedido sai da árvore")
	var outra = r.moradores.filter(func(m): return m.mulher and not m.crianca and m != mae)[0]
	outra.gravida_ate = f.agora() + 100.0
	outra.pai_do_bebe = pai.id
	x.meta = 5
	mae.esperar()
	f.dar_a_luz(mae)
	conferir(x.nascidas == 1, "A gravidez de antes também conta")
	conferencias(v, 5)
	conferir(x.cuidando and x.folga == 0.0, "Ainda tem uma grávida: espera")
	outra.gravida_ate = -1.0
	conferencias(v, 5)
	conferir(not x.ativo and not x.cuidando and x.folga > 0.0, "Nasceu criança e ninguém mais está grávida: atendido")
	r.moradores.filter(func(m): return m.casa == null).map(func(m): r.moradores.erase(m))
	conferencias(v, 600)
	conferir(not x.ativo, "Outro pedido só depois de um dia")
	conferencias(v, 700)
	conferir(x.ativo == v.desejos.prosperidade(), "Depois do dia, pode voltar")
	x.ativo = true
	x.pendurado = true
	v.desejos.festa = 0.0
	comida(v, 0)
	conferencias(v, 5)
	conferir(not x.ativo and v.desejos.festa == 0.0, "Comida acabou: o pedido some sem festa")
	# Criança secreta: sem casal possível a árvore não pede criança nem casa.
	comida(v, 150)
	for m in r.moradores:
		m.mulher = true
	x.folga = 0.0
	conferencias(v, 120)
	conferir(not x.ativo and not v.desejos.lista.moradia.ativo, "Sem casal possível, a árvore não conta nada")
	await soltar(v)

func testar_mensageiro() -> void:
	var v = await ilha(16)
	var r = v.rotinas
	comida(v, 20)
	var m = r.moradores[4]
	m.esperar()
	var foi := false
	for tentativa in 40:
		if r.iniciar_passeio(m):
			foi = true
			break
	m.corpo.position = v.solo_em(v.desejos.no.position + Vector3(14, 0, 14))
	conferir(foi, "Alguém passeando perto da praça")
	v.desejos.pedir(v.desejos.lista.comida)
	conferir(v.desejos.mensageiro != null and not v.desejos.lista.comida.pendurado, "Ele vai buscar o enfeite")
	var t := 0.0
	var perto := INF
	while not v.desejos.lista.comida.pendurado and t < 60.0:
		passar(v, PASSO)
		t += PASSO
		if v.desejos.maos > 0.0:
			perto = minf(perto, plano(v.desejos.mensageiro.corpo.position).distance_to(plano(v.desejos.no.position)))
	conferir(v.desejos.lista.comida.pendurado and t <= Desejos.PRAZO + 4.0, "Pendurado em %.0f s, a %.1f m" % [t, perto])
	for i in 40:
		v._process(PASSO)
	conferir(v.desejos.no.get_node("DesejoComida").visible and v.desejos.no.get_node("DesejoComida").scale.x > 0.69, "O enfeite aparece")
	# Sem ninguém por perto, aparece sozinho.
	for outro in r.moradores:
		outro.esperar()
	v.desejos.pedir(v.desejos.lista.moradia)
	conferir(v.desejos.lista.moradia.pendurado, "Sem ninguém passeando, aparece sozinho")
	# Desbota e festeja.
	v.desejos.lista.comida.ignorado = 4000.0
	for i in 400:
		v._process(PASSO)
	conferir(v.desejos.desbote > 0.99 and v.desejos.materiais.comida.get_shader_parameter("apagado") > 0.7 and v.desejos.materiais.moradia.get_shader_parameter("apagado") == 0.0, "Só o enfeite ignorado desbota, e a copa inteira sente")
	v.desejos.tirar(v.desejos.lista.comida, true)
	for i in 60:
		v._process(PASSO)
	conferir(v.desejos.no.get_node("FloresFesta").visible and v.desejos.no.get_node("Fagulhas").visible and not v.desejos.no.get_node("DesejoComida").visible, "Atendido: flores e fagulhas")
	for i in 400:
		v._process(PASSO)
	conferir(not v.desejos.no.get_node("FloresFesta").visible and not v.desejos.no.get_node("Fagulhas").visible and v.desejos.desbote == 0.0, "E volta ao normal")
	await soltar(v)

# A copa de perto e a de longe trocam no mesmo lugar (Jean, 30 dez: a árvore ficava pelada com a câmera parada num vão de 10 cm entre
# as duas). A conta é a da placa: a distância até o meio da caixa de cada peça.
func testar_copa() -> void:
	var v = await ilha()
	var no: Node3D = v.desejos.no
	for par in [["Folhas", "FolhasLonge"], ["Flores", "FloresLonge"]]:
		var pecas: Array = par.map(func(nome): return no.get_node(nome))
		var comum: AABB = pecas[0].custom_aabb
		conferir(comum == pecas[1].custom_aabb and pecas.all(func(n): return comum.encloses(n.get_aabb().grow(0.14))), "%s: caixa comum cobre vento e festa" % par[0])
		var meios: Array = pecas.map(func(n): return n.global_transform * (n.custom_aabb if n.custom_aabb.has_volume() else n.get_aabb()).get_center())
		var nenhuma := 0
		var duas := 0
		var viu := {}
		for inclinacao in [0.12, 0.45, 0.8, 1.1, 1.4]:
			for lado in 12:
				var rumo := Vector3(0, 0, 1).rotated(Vector3.RIGHT, -inclinacao).rotated(Vector3.UP, TAU * lado / 12)
				for passo in 800:
					var olho: Vector3 = no.global_position + rumo * (pecas[1].visibility_range_begin - 8.0 + passo * 0.025)
					var aparecem := []
					for k in 2:
						var longe: float = olho.distance_to(meios[k])
						if longe >= pecas[k].visibility_range_begin and (pecas[k].visibility_range_end <= 0.0 or longe <= pecas[k].visibility_range_end):
							aparecem.append(k)
							viu[k] = true
					nenhuma += int(aparecem.is_empty())
					duas += int(aparecem.size() == 2)
		conferir(nenhuma == 0 and duas == 0 and viu.size() == 2, "%s: sempre uma das duas, de qualquer ângulo (%d vistas sem, %d com as duas)" % [par[0], nenhuma, duas])
	await soltar(v)

func testar_dica() -> void:
	var v = await ilha()
	var d = v.desejos
	for nome in Desejos.TODOS:
		d.lista[nome].ativo = true
		d.lista[nome].pendurado = true
	for i in 40:
		v._process(PASSO)
	# De frente pra árvore, na altura dos desejos.
	v.vista(1)
	v.alvo = d.no.position + Vector3.UP * 4.4
	v.giro = atan2(3.5, 21.0) + d.no.rotation.y
	v.distancia = 22.6
	v.inclinacao = 0.34
	v.atualizar_camera()
	v._process(PASSO)
	conferir(not d.no.get_node("IconeComida").visible, "De perto e de frente, sem medalha")
	for nome in Desejos.TODOS:
		var p: Vector3 = d.no.to_global(Desejos.Modelo.PONTOS[Desejos.Modelo.DESEJOS[nome]] + Vector3.DOWN * 0.95)
		var mouse: Vector2 = v.camera.unproject_position(p)
		conferir(d.no_mouse(mouse) == nome, "Apontar o enfeite acha: " + nome)
		conferir(d.dica(nome, null, Vector2(5, 5), 0.1) == "" and d.dica(nome, null, Vector2(5, 5), 0.5).contains(tr(Desejos.TEXTO[nome] + "_DESC")), "Com a mão quieta, conta o desejo")
	conferir(d.na_arvore(d.no.position) and d.texto("arvore").contains(tr("DESEJO_COMIDA").to_lower()), "Apontar o pé da árvore lista os desejos")
	conferir(not d.na_arvore(d.no.position + Vector3(20, 0, 5)), "Longe dela, nada")
	d.lista.comida.ignorado = 3000.0
	conferir(d.texto("comida").contains(tr("DESEJO_IGNORADO")), "Desbotando, a dica diz")
	conferir(tr("DESEJO_CUIDANDO") == "DESEJO_CUIDANDO", "Nenhuma dica diz que ele já está cuidando")
	var limpo := true
	for alvo in ["arvore"] + Desejos.TODOS:
		for i in 10:
			limpo = limpo and not d.texto(alvo).contains(str(i))
	conferir(limpo, "Nenhum número pro jogador")
	v.inclinacao = 1.2
	v.atualizar_camera()
	v._process(PASSO)
	conferir(Desejos.TODOS.all(func(nome): return d.no.get_node("Icone" + nome.capitalize()).visible), "De cima aparecem as medalhas")
	var icone: Vector3 = d.no.get_node("IconeMoradia").global_position
	conferir(d.no_mouse(v.camera.unproject_position(icone)) == "moradia", "E a medalha também tem dica")
	await testar_dica_de_todo_lado(v)
	await soltar(v)

# Jean, 28 dez: com céu, mar, árvore, gente ou casa atrás do ícone, a dica não abria. Agora vale o que está na tela. Enquanto
# isso a mão se recolhe, nada atrás acende e o clique só puxa o mapa.
func testar_dica_de_todo_lado(v) -> void:
	var d = v.desejos
	var antes := root.size
	root.size = Vector2i(1440, 810)
	await physics_frame
	var tela := Rect2(Vector2.ZERO, Vector2(root.size)).grow(-4)
	var m: Node3D = v.rotinas.moradores[0].corpo
	var conta := {casos = 0, nao_achou = 0, sem_dica = 0, com_mao = 0, acesos = 0, sem_chao = 0, em_cima_de_algo = 0, pegou = 0}
	for longe in [70.0, 40.0, 20.0]:
		for altura in [1.25, 0.8, 0.45, 0.2]:
			for giro in 8:
				for nome in Desejos.TODOS:
					v.alvo = v.centro_da_praca() + Vector3.UP * 4.0
					v.distancia = longe
					v.inclinacao = altura
					v.giro = TAU * giro / 8
					v.atualizar_camera()
					for outro in Desejos.TODOS:
						d.lista[outro].pendurado = true
						d.lista[outro].tamanho = 1.0
					v._process(PASSO)
					var a: Array = d.alvos_de(nome).back()
					var p: Vector2 = v.camera.unproject_position(a[0])
					if not tela.has_point(p) or d.atras_de_predio(a[0]):
						continue
					v.cursor = p
					v.congelado_ate_mexer = false
					# Gente bem atrás do ícone, na linha do mouse.
					var chao = v.terreno()
					if chao != null and giro % 2 == 0:
						m.position = chao
						conta.em_cima_de_algo += int(v.escolher(chao) != null)
					conta.sem_chao += int(chao == null)
					v._physics_process(PASSO)
					v.cursor = p
					v._physics_process(0.5)
					if v.lendo == null:
						conta.nao_achou += int(not v.mouse_na_interface())
						continue
					conta.casos += 1
					var certo: String = d.texto(v.lendo)
					conta.sem_dica += int(v.construcao.aviso.text != certo)
					conta.com_mao += int(v.get_node("Mao").visible)
					conta.acesos += int(v.iluminado != null)
					var e := InputEventMouseButton.new()
					e.button_index = MOUSE_BUTTON_LEFT
					e.pressed = true
					e.position = p
					v.mouse(e)
					conta.pegou += int(v.segurado != null or v.construcao.tipo != "")
					v.cancelar()
	conferir(conta.casos > 200 and conta.nao_achou == 0 and conta.sem_dica == 0 and conta.sem_chao > 5 and conta.em_cima_de_algo > 20, "A dica do ícone abre de qualquer lado, com céu ou gente atrás %s" % conta)
	root.size = antes
	conferir(conta.com_mao == 0 and conta.acesos == 0 and conta.pegou == 0, "E a mão se recolhe, sem acender nem pegar o que está atrás")

# A Árvore do Eclipse segue o alinhamento ruim, devagar; no bom ou no neutro nada dele aparece.
func testar_eclipse() -> void:
	var v = await ilha()
	var d = v.desejos
	for nome in Desejos.TODOS:
		d.lista[nome].ativo = true
		d.lista[nome].pendurado = true
	v.deus.alinhamento = 0
	d.animar(PASSO)
	var pecas: Array = [d.no.get_node("Espinhos"), d.no.get_node("Coroa"), d.no.get_node("DesejoCriancas/Correntes")]
	var visto := func(): return pecas.map(func(n): return n.visible)
	var folhas: ShaderMaterial = Desejos.Modelo.materiais.folhas
	conferir(d.mal == 0.0 and visto.call() == [false, false, false], "Neutro: a árvore de sempre")
	v.deus.alinhamento = 8000
	d.animar(60.0)
	conferir(d.mal == 0.0 and folhas.get_shader_parameter("mal") == 0.0, "Bondoso: também")
	v.deus.alinhamento = 0
	d.animar(60.0)
	v.deus.alinhamento = -5000
	d.animar(PASSO)
	conferir(d.mal > 0.0 and d.mal < 0.01, "Um ato pesado não muda a árvore de uma vez")
	d.animar(60.0)
	conferir(is_equal_approx(d.mal, 0.5) and visto.call() == [false, false, true] and is_equal_approx(folhas.get_shader_parameter("mal"), 0.5), "-50%: correntes, sem espinhos")
	conferir(Desejos.TODOS.all(func(nome): return is_equal_approx(d.materiais[nome].get_shader_parameter("mal"), 0.5) and d.materiais[nome].get_shader_parameter("papel") >= 7), "Os enfeites mudam junto")
	v.deus.alinhamento = -10000
	d.animar(60.0)
	var acesas := func(n): return d.no.get_children().filter(func(x): return x is MeshInstance3D and x.mesh.surface_get_material(0) == Desejos.Modelo.materiais.chama and x.visible).size() == n
	d.anoitecer(0.0)
	conferir(visto.call() == [true, true, true] and acesas.call(6), "-100%: tudo, e os braseiros acesos de dia")
	d.anoitecer(1.0)
	d.anoitecer(0.0)
	conferir(acesas.call(6), "Continuam acesos depois da noite")
	for i in 40:
		d.animar(PASSO)
	conferir(is_equal_approx(d.no.get_node("DesejoComida").scale.x, 0.7), "Enfeites 30% menores")
	d.festejar()
	d.animar(2.0)
	conferir(d.no.get_node("Petalas").visible and Desejos.Modelo.materiais.petala.get_shader_parameter("mal") == 1.0, "Atendido: sobem fagulhas")
	d.animar(20.0)
	d.animar(PASSO)
	conferir(not d.no.get_node("Petalas").visible, "E param")
	var salvo := ida_e_volta(v)
	var w = await reabrir(salvo)
	w.desejos.animar(PASSO)
	conferir(w.desejos.mal == 1.0 and w.desejos.no.get_node("Espinhos").visible, "O save abre no estágio certo, sem esperar")
	await soltar(w)
	v.deus.alinhamento = 0
	d.animar(30.0)
	conferir(is_equal_approx(d.mal, 0.5), "Voltar pro bem também é aos poucos")
	d.animar(60.0)
	conferir(d.mal == 0.0 and visto.call() == [false, false, false] and acesas.call(0), "E volta a ser a árvore de sempre")
	await soltar(v)

# A da Aurora é o espelho, no mesmo ritmo; no zero, o equilíbrio da arte.
func testar_aurora() -> void:
	var v = await ilha()
	var d = v.desejos
	var mat: Dictionary = Desejos.Modelo.materiais
	var valor := func(nome, qual): return mat[nome].get_shader_parameter(qual)
	var pecas: Array = [d.no.get_node("FloresAurora"), d.no.get_node("VeiosAurora"), d.no.get_node("SolAurora")]
	var visto := func(): return pecas.map(func(n): return n.visible)
	var chamas := func(): return d.no.get_children().filter(func(x): return x is MeshInstance3D and x.mesh.surface_get_material(0) == mat.chama and x.visible).size()
	v.deus.alinhamento = 0
	d.animar(PASSO)
	conferir(visto.call() == [false, false, false] and valor.call("folhas", "meio") == 1.0 and valor.call("flores", "abre") == 0.0, "Zero: folhas de outono, medalhão meio a meio, sem flores")
	conferir(valor.call("sol", "meio") == 1.0 and valor.call("sol", "linha") < 0.001, "A divisa do medalhão começa no centro")
	v.deus.alinhamento = 2500
	d.animar(PASSO)
	conferir(d.bem > 0.0 and d.bem < 0.01, "Um ato bom não muda a árvore de uma vez")
	d.animar(15.0)
	conferir(is_equal_approx(d.bem, 0.25) and visto.call() == [true, false, false] and valor.call("folhas", "meio") == 0.0 and valor.call("flores", "abre") == 1.0, "+25%: as primeiras flores grandes, e nada mais do zero")
	conferir(is_equal_approx(valor.call("sol", "meio"), 0.75) and valor.call("sol", "linha") > 0.15 and valor.call("sol", "linha") < 0.25, "O medalhão ainda está longe de cheio em +25%")
	# O medidor: a divisa anda pros dois lados sem salto nem volta, e só chega na beira em 100%.
	var antes := 0.0
	var medidor := true
	for i in 101:
		var f := i / 100.0
		Desejos.Aurora.equilibrar(d.no, f)
		var linha: float = valor.call("sol", "linha")
		medidor = medidor and linha >= antes and linha - antes < 0.05 and (linha < 0.99 or i > 99) and valor.call("sol_aurora", "linha") == linha
		antes = linha
		Desejos.Aurora.equilibrar(d.no, -f)
		medidor = medidor and valor.call("sol", "linha") == linha
	conferir(medidor and antes == 1.0 and valor.call("sol", "meio") == 0.0, "Medalhão contínuo e igual dos dois lados, inteiro só em 100%")
	Desejos.Aurora.equilibrar(d.no, d.lado)
	d.anoitecer(0.0)
	v.deus.alinhamento = 7000
	d.animar(60.0)
	conferir(visto.call() == [true, true, false] and chamas.call() == 6 and not d.no.get_node("Fagulhas").visible, "+70%: veios de luz e braseiros acesos de dia")
	v.deus.alinhamento = 10000
	d.animar(60.0)
	conferir(visto.call() == [true, true, true] and d.no.get_node("Fagulhas").visible and is_equal_approx(valor.call("flores_aurora", "abre"), 1.0), "+100%: sol, copa florida e vaga-lumes de dia")
	d.anoitecer(1.0)
	d.anoitecer(0.0)
	d.animar(PASSO)
	conferir(chamas.call() == 6 and d.no.get_node("Fagulhas").visible, "Continuam acesos depois da noite")
	d.festejar()
	d.animar(2.0)
	conferir(d.no.get_node("Petalas").visible and valor.call("flores_aurora", "festa") > 0.9, "Atendido: chove pétala")
	d.animar(20.0)
	d.animar(PASSO)
	conferir(not d.no.get_node("Petalas").visible, "E para")
	d.lista.moradia.ativo = true
	d.lista.moradia.ignorado = 4.0 * Desejos.DIA
	d.animar(20.0)
	conferir(valor.call("flores_aurora", "queda") == 1.0 and valor.call("veios_aurora", "triste") == 1.0, "Ignorado: as flores caem e a luz apaga")
	var w = await reabrir(ida_e_volta(v))
	w.desejos.animar(PASSO)
	conferir(w.desejos.bem == 1.0 and w.desejos.no.get_node("SolAurora").visible, "O save abre no estágio certo, sem esperar")
	await soltar(w)
	v.deus.alinhamento = -5000
	d.animar(60.0)
	conferir(absf(d.lado) < 0.001, "Do bem pro mal, passa pelo zero")
	d.animar(60.0)
	conferir(is_equal_approx(d.mal, 0.5) and d.bem == 0.0 and visto.call() == [false, false, false] and chamas.call() == 0, "E do lado de lá não sobra nada da Aurora")
	await soltar(v)

# Casos da revisão separada.
func testar_revisao() -> void:
	var v = await ilha(16)
	var r = v.rotinas
	var x = v.desejos.lista.moradia
	comida(v, 150)
	# A vila cresce mais que as casas, e o jogador sempre constrói: nunca pesa.
	var pior := 0.0
	for ciclo in 8:
		while r.sem_casa().is_empty():
			r.registrar(v.criar_aldeao(Pronta.armazem(v).position + Vector3(3, 0, 3)), null)
			v.familias.definir(r.moradores.back(), r.moradores.size() % 2 == 0, v.familias.INFANCIA + 300.0)
			r.realojar()
		conferencias(v, 40)
		var o := comecar(v, "Casa")
		conferencias(v, 5)
		o.entregue = o.custo.duplicate()
		for i in 36:
			v.construcao.trabalhar(o, 1.0)
			conferencias(v, 5)
		v.construcao.trabalhar(o, o.total)
		r.realojar()
		conferencias(v, 5)
		pior = maxf(pior, x.ignorado + x.pausa)
		conferencias(v, 60)
	conferir(pior == 0.0, "Oito pedidos seguidos, sempre resolvidos: nada acumula (%.0f s)" % pior)
	# Sem casa que morre não é casa pronta.
	r.registrar(v.criar_aldeao(Pronta.armazem(v).position + Vector3(3, 0, 3)), null)
	v.familias.definir(r.moradores.back(), true, v.familias.INFANCIA + 300.0)
	r.moradores.back().casa = null
	while r.sem_casa().is_empty() or r.casa_com_vaga() != null:
		r.registrar(v.criar_aldeao(Pronta.armazem(v).position + Vector3(3, 0, 3)), null)
		r.realojar()
	conferencias(v, 700)
	x.pendurado = true
	v.desejos.festa = 0.0
	conferir(x.ativo and x.ignorado > 0.0, "Pedido de casa de pé")
	# Abrir o save no meio do pedido não o derruba.
	var w = await reabrir(ida_e_volta(v))
	w.desejos.conferir(5.0)
	conferir(w.desejos.lista.moradia.ativo, "Aberto o save, o pedido de casa continua")
	await soltar(w)
	for m in r.sem_casa():
		r.moradores.erase(m)
	conferencias(v, 5)
	conferir(not x.ativo and x.ignorado > 0.0 and v.desejos.festa == 0.0, "Sem-casa que se foi: o pedido some, sem festa e sem zerar")
	# Entre 5 e 10 min: o pedido tem folga, e abrir o save não o tira.
	var y = v.desejos.lista.comida
	comida(v, 19)
	conferencias(v, 900)
	comida(v, 30)
	w = await reabrir(ida_e_volta(v))
	w.desejos.conferir(5.0)
	conferir(y.ativo and w.desejos.lista.comida.ativo and w.desejos.festa == 0.0, "Com 7 min guardados, abrir o save não atende o pedido")
	await soltar(w)
	# Campo pronto e com gente não atende enquanto o celeiro não encher de novo, mas segura o relógio.
	for m in r.moradores:
		if v.oficios.contar().agricultor < 8:
			v.oficios.dar(m, "agricultor")
	var campos := []
	for i in 5:
		campos.append(comecar(v, "Campo"))
		campos.back().entregue = campos.back().custo.duplicate()
	for o in campos:
		v.construcao.trabalhar(o, o.total)
	conferencias(v, 5)
	conferir(not y.ativo and y.cuidando and v.desejos.festa > 0.0, "Campos prontos e com gente: conta como atendido e floresce")
	comida(v, 150)
	conferencias(v, 5)
	conferir(not y.ativo and not y.cuidando and y.ignorado == 0.0, "Celeiro cheio de novo: zera")
	# 60 bocas: 10% duram 3 min e pouco e valem inteiros. A partir de 100, os 2 min vêm antes.
	while r.moradores.size() < 60:
		r.registrar(v.criar_aldeao(Pronta.armazem(v).position + Vector3(3, 0, 3)), null)
	comida(v, 51)
	conferir(not v.celeiros.comida_no_fim(), "60 bocas, 51 guardados: ainda não")
	comida(v, 50)
	conferir(v.celeiros.comida_no_fim(), "Com 10% guardado, pede")
	comida(v, 99)
	conferir(not v.celeiros.comida_de_volta(), "E só sai com 20%")
	comida(v, 100)
	conferir(v.celeiros.comida_de_volta(), "20% e mais de 4 min: sai")
	while r.moradores.size() < 260:
		r.registrar(v.criar_aldeao(Pronta.armazem(v).position + Vector3(3, 0, 3)), null)
	comida(v, 131)
	conferir(not v.celeiros.comida_no_fim(), "260 bocas, 131 guardados: ainda não")
	comida(v, 129)
	conferir(v.celeiros.comida_no_fim() and v.celeiros.total() > 50, "129: menos de 2 min, pede antes dos 10%")
	comida(v, 259)
	conferir(not v.celeiros.comida_de_volta(), "259 ainda não tira")
	comida(v, 260)
	conferir(v.celeiros.comida_de_volta(), "4 min: sai")
	while r.moradores.size() < 420:
		r.registrar(v.criar_aldeao(Pronta.armazem(v).position + Vector3(3, 0, 3)), null)
	comida(v, 399)
	conferir(not v.celeiros.comida_de_volta(), "420 bocas num celeiro só: 399 ainda não tira")
	comida(v, 400)
	conferir(v.celeiros.comida_de_volta(), "Quase cheio tira: os 4 min não caberiam")
	await soltar(v)

# Começou a resolver: sai da árvore, com uma festa por falta. O pedido volta se a solução parar e a falta continuar.
func testar_cuidar() -> void:
	var v = await ilha(16)
	v.construcao.fichas["Casa"].vagas = 3
	var r = v.rotinas
	var x = v.desejos.lista.moradia
	comida(v, 150)
	while r.sem_casa().size() < 12:
		r.registrar(v.criar_aldeao(Pronta.armazem(v).position + Vector3(3, 0, 3)), null)
		v.familias.definir(r.moradores.back(), r.moradores.size() % 2 == 0, v.familias.INFANCIA + 300.0)
		r.realojar()
	conferencias(v, 720)
	conferir(x.ativo and x.pendurado, "Doze sem casa: pede")
	var ignorado: float = x.ignorado
	var obras := [comecar(v, "Casa"), comecar(v, "Casa"), comecar(v, "Casa")]
	var visto := {festas = 0, voltas = 0}
	var passo := func(segundos: float) -> void:
		for i in roundi(segundos / 5.0):
			conferencias(v, 5)
			visto.festas += int(v.desejos.festa > 0.0)
			visto.voltas += int(x.ativo)
			v.desejos.festa = 0.0
	conferencias(v, 5)
	v.desejos.festa = 0.0
	ignorado = x.ignorado
	for o in obras:
		# O material demora a chegar em cada uma.
		passo.call(100.0 if o != obras[0] else 0.0)
		o.entregue = o.custo.duplicate()
		for i in 10:
			v.construcao.trabalhar(o, 1.0)
			passo.call(10.0)
		v.construcao.trabalhar(o, o.total)
		r.realojar()
	conferir(visto.festas == 1 and visto.voltas == 0 and x.ignorado == ignorado, "Três casas em fila: uma festa só, e o pedido não volta entre elas (%d festas, %d voltas)" % [visto.festas, visto.voltas])
	conferir(not r.sem_casa().is_empty() and x.cuidando, "Ainda falta casa (%d na praça)" % r.sem_casa().size())
	passo.call(30.0)
	conferir(x.ativo and x.ignorado >= ignorado, "Acabaram as obras e a falta continua: o pedido volta com o tempo dele")
	# Obra largada que esgota o tempo.
	var o := comecar(v, "Casa")
	conferencias(v, 5)
	var minutos := 0.0
	for i in 400:
		o.entregue.madeira = 1 if o.entregue.madeira == 0 else 0
		if i % 2 == 0:
			v.construcao.trabalhar(o, 0.0)
		conferencias(v, 5)
		if x.ativo and i > 5:
			break
		minutos += 5.0 / 60.0
	conferir(minutos > 22.0 and minutos < 24.0, "Obra que anda e nunca termina segura 20 min, e mais 3 da última casa pronta (%.1f)" % minutos)
	# Uma casa pronta de verdade devolve o tempo das obras, e o pedido some com a falta.
	for i in 8:
		if r.sem_casa().is_empty():
			break
		pronto(v, "Casa")
		r.realojar()
	passo.call(5.0)
	conferir(r.sem_casa().is_empty() and not x.ativo and not x.cuidando and x.ignorado == 0.0, "Todos com casa: aí sim o tempo zera")
	await soltar(v)

# Achado do GPTÉCO (25 dez), em partida normal: ele esperou o pedido, fez dois campos e deu quatro agricultores. A comida
# zerou por uns 3 min antes da primeira safra, e a árvore ficou calada.
func testar_crise() -> void:
	var v = await ilha(16)
	var x = v.desejos.lista.comida
	v.mata.frutas.clear() # Sem frutas: aqui a comida e quem trabalha são só os do teste.
	v.celeiros.consumindo = true
	v.ciclo.hora = v.ciclo.INICIO
	for m in v.rotinas.moradores:
		if m.oficio == "agricultor":
			v.oficios.dar(m, "")
	var t := 0.0
	while not x.ativo and t < 1200.0:
		passar(v, 5.0, 0.1)
		t += 5.0
	conferir(x.ativo and v.celeiros.total() > 0, "Pede antes de a comida acabar (%.1f min, %d guardados)" % [t / 60.0, v.celeiros.total()])
	for i in 2:
		pronto(v, "Campo")
	for m in v.rotinas.moradores.slice(0, 4):
		v.oficios.dar(m, "agricultor")
	var antes := 0.0
	var trocas := 0
	var estava := false
	var zerada := 0.0
	var calada := 0.0
	var seguidos := 0.0
	var festas := 0
	v.desejos.festa = 0.0
	passar(v, 5.0, 0.1)
	conferir(not x.ativo and x.cuidando, "Campos e gente que bastam: sai da árvore")
	antes = x.ignorado
	# Uns 17 min: depois disso a vila já cresceu além dos dois campos, e o pedido novo é outra falta.
	for i in 200:
		passar(v, 5.0, 0.1)
		festas += int(v.desejos.festa > 0.0)
		v.desejos.festa = 0.0
		trocas += int(x.ativo != estava)
		estava = x.ativo
		seguidos = seguidos + 5.0 if v.celeiros.total() == 0 else 0.0
		zerada += 5.0 if v.celeiros.total() == 0 else 0.0
		calada += 5.0 if seguidos > 30.0 and not x.ativo else 0.0
	conferir(zerada > 60.0, "A comida zera antes da primeira safra (%.1f min)" % (zerada / 60.0))
	conferir(calada == 0.0, "Com a comida em zero a árvore não fica calada (%.1f min calada)" % (calada / 60.0))
	conferir(x.ignorado == antes and v.deus.alinhamento >= 0, "E não cobra nada de quem já resolveu (%d para %d s, alinhamento %d)" % [antes, x.ignorado, v.deus.alinhamento])
	conferir(trocas == 2 and festas <= 1, "Aparece e sai uma vez só (%d trocas, %d festas)" % [trocas, festas])
	conferir(not x.ativo and v.celeiros.total() > 0, "A safra chegou: sai (%d guardados)" % v.celeiros.total())
	await soltar(v)
	# Produção nova que ainda não basta, e obra andando: em zero, também aparece, sem cobrar enquanto ele age.
	v = await ilha(16)
	x = v.desejos.lista.comida
	comida(v, 10)
	conferencias(v, 20)
	pronto(v, "Campo")
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "agricultor" if m in v.rotinas.moradores.slice(0, 2) else "lenhador")
	conferencias(v, 5)
	conferir(x.cuidando and v.campos.sustentam() < 16, "Um campo que ainda não basta: tempo de uma safra")
	antes = x.ignorado
	comida(v, 0)
	v.celeiros.crise = true
	conferencias(v, 20)
	conferir(x.ativo and x.ignorado == antes, "Zerou durante a safra: aparece sem cobrar")
	conferencias(v, 560)
	conferir(x.ativo and x.ignorado == antes, "Até o fim da safra, sem cobrar")
	conferencias(v, 60)
	conferir(x.ativo and x.ignorado > antes, "Passou a safra e não basta: cobra")
	var o := comecar(v, "Campo")
	conferencias(v, 5)
	o.entregue = o.custo.duplicate()
	conferencias(v, 5)
	antes = x.ignorado
	conferencias(v, 300)
	conferir(x.ativo and x.ignorado == antes, "Outro campo em obra: continua à vista, sem cobrar")
	conferencias(v, 400)
	conferir(x.ativo and x.ignorado > antes, "Obra largada: volta a cobrar")
	# Entregas pequenas no meio da crise não piscam o enfeite nem repetem a festa.
	v.construcao.trabalhar(o, o.total)
	for m in v.rotinas.moradores.slice(0, 4):
		v.oficios.dar(m, "agricultor")
	v.desejos.festa = 0.0
	var sempre := true
	festas = 0
	for i in 30:
		comida(v, 12 if i % 3 == 0 else 0)
		conferencias(v, 5)
		sempre = sempre and x.ativo
		festas += int(v.desejos.festa > 0.0)
		v.desejos.festa = 0.0
	conferir(sempre and festas == 0, "Entregas de 12 que acabam logo: o trigo fica firme na árvore")
	await soltar(v)

# --- Save --------------------------------------------------------------------------------------------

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

func ida_e_volta(v) -> Dictionary:
	conferir(Arquivo.gravar(CAMINHO, Arquivo.capturar(v)), "Grava")
	return Arquivo.ler(CAMINHO)

func testar_salvar() -> void:
	var v = await ilha()
	var o := pronto(v, "Templo")
	comida(v, 19)
	conferencias(v, 900)
	var x = v.desejos.lista.comida
	x.nascidas = 3
	v.desejos.lista.criancas.folga = 400.0
	var d := ida_e_volta(v)
	conferir(not d.is_empty() and d.mapa == 5, "Salva os pedidos")
	var w = await reabrir(d)
	var y = w.desejos.lista.comida
	conferir(y.ativo and y.pendurado and y.ignorado == x.ignorado and y.marca == x.marca and y.nascidas == 3 and w.desejos.lista.criancas.folga == 400.0, "Volta igual, já pendurado")
	conferir(w.templo != null and not w.has_node("Templo") and w.templo.position.is_equal_approx(o.modelo.position) and w.rotinas.lugar_de_oracao(w.templo.position) and not w.ceu.copias_templo.is_empty(), "O templo construído volta de pé e serve pra rezar")
	conferir(w.desejos.colocada and w.fixos.count(w.desejos.lote()) == 1, "Uma árvore só, no lugar dela")
	conferencias(w, 5)
	conferir(y.ignorado == x.ignorado + 5.0, "E o relógio segue")
	await soltar(w)
	# Cuidando na hora de salvar: abre fora da árvore, sem festa, e a obra largada continua largada.
	var campo := comecar(v, "Campo")
	conferencias(v, 5)
	campo.entregue = campo.custo.duplicate()
	conferencias(v, 300)
	var tinha: float = x.ignorado
	conferir(x.cuidando and x.festejou and not x.ativo, "Campo em obra: fora da árvore")
	w = await reabrir(ida_e_volta(v))
	y = w.desejos.lista.comida
	conferencias(w, 60)
	conferir(y.cuidando and y.festejou and not y.ativo and not y.pendurado and y.ignorado == tinha and w.desejos.festa == 0.0, "Aberto o save, continua fora, com o tempo guardado")
	conferencias(w, 280)
	conferir(y.ativo and y.ignorado >= tinha, "Os 10 min da obra parada contam desde antes de salvar")
	await soltar(w)
	for ruim in [3, {comida = {}}, {comida = d.cidades[0].desejos.comida.merged({cuidando = 1}, true)}, {comida = d.cidades[0].desejos.comida.merged({festejou = "x"}, true)}, {comida = d.cidades[0].desejos.comida.merged({ignorado = NAN}, true)}, {comida = d.cidades[0].desejos.comida.merged({ativo = 1}, true)}, {moradia = d.cidades[0].desejos.moradia.merged({marca = -1}, true)}]:
		var e := d.duplicate(true)
		e.cidades[0].desejos = ruim
		Arquivo.gravar(CAMINHO, e)
		conferir(Arquivo.ler(CAMINHO).is_empty(), "Campo estragado é recusado")
	await soltar(v)
