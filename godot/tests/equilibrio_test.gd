extends SceneTree

# godot --headless --fixed-fps 60 --script res://tests/equilibrio_test.gd
# MAPA=4 mede o começo de antes, com a vila pronta; sem isso, a partida nova (mapa 5, do zero).
# LUGAR=x,z planta a semente a tantos metros do meio da região (ideia 25, rodada 4).
# ATIVO=1 também cumpre os marcos que são atos: planta 5 árvores aos 3 min, ensina o Tutu e lança o primeiro milagre.
# ATIVO=milagre faz só o milagre.
# -- --cena testa os três moradores da cena sem completar a população no menu.
const Partida = preload("res://partida.tscn")
const Arquivo = preload("res://arquivo.gd")
const DT := 0.1
const LIMITE := 54000
var sucesso := true

func _initialize() -> void:
	executar.call_deferred()

static func construir(v, tipo: String, centro: Vector3 = v.patio_da_vila()) -> bool:
	var c = v.construcao
	c.selecionar(tipo)
	# Mesma busca em anéis (a partir do armazém inicial, ou do celeiro no caso dos campos) em todas as partidas.
	for raio in range(1,12):
		for x in range(-raio,raio+1):
			for z in range(-raio,raio+1):
				if maxi(absi(x),absi(z)) != raio:
					continue
				var solo = v.solo_em(centro+Vector3(x*6,0,z*6))
				if solo != null:
					c.atualizar(solo)
					if c.local_livre:
						c.confirmar()
						return true
	c.cancelar()
	return false

static func jogador(v, pop: int) -> void:
	var c = v.construcao
	var pedidos := []
	# Do zero: o armazém e o celeiro logo depois da primeira casa.
	var comecando: bool = (not c.ja_tem("Armazém") or not c.ja_tem("Celeiro") or v.familias.camas_livres() < 0)
	if not c.historico.is_empty():
		for tipo in ["Armazém","Celeiro"]:
			if not c.ja_tem(tipo):
				pedidos.append(tipo)
	# 4C: a cama do bebê que vem já tem dono (o painel mostra as vagas assim).
	if v.familias.camas_livres() < 3:
		pedidos.append("Casa")
		if comecando:
			pedidos.append("Casa")
	if pop >= 15 and not c.historico.any(func(o): return o.tipo=="Santuário"):
		pedidos.append("Santuário")
	# O templo agora é o jogador que faz.
	if pop >= 18 and not c.ja_tem("Templo"):
		pedidos.append("Templo")
	var capacidade := 0
	for local in v.armazens.locais.values():
		capacidade += local.madeira.limite + local.pedra.limite
	if capacidade > 0 and v.armazens.total("madeira")+v.armazens.total("pedra") > 0.8*capacidade:
		pedidos.append("Armazém")
	for tipo in pedidos:
		if c.obras.size()>=(3 if comecando else 2):
			break
		# Com gente na rua, ele põe duas casas de uma vez.
		if c.obras.filter(func(o): return o.tipo==tipo).size() < (2 if comecando and tipo == "Casa" else 1):
			construir(v,tipo)
	if OS.get_environment("ATIVO") != "":
		agir(v)
	# 3E: a vila come. O primeiro campo sai no primeiro minuto e os outros acompanham a população.
	var campos = v.campos
	if v.tempo >= 60 and campos.em_obra.is_empty() and campos.cabem() < pop:
		construir(v,"Campo")
	# 4A: a partida começa com 3 de cada; daí em diante quem planta é gente que o jogador escolhe.
	if v.tempo >= 60 and not ("--sem-designar" in OS.get_cmdline_user_args()):
		designar(v,"agricultor",mini(ceili(pop/float(campos.POR_AGRICULTOR)),campos.lista.size()*2))
		designar(v,"lenhador",ceili(pop/10.0)+1)
		designar(v,"construtor",ceili(pop/7.0))
		# 4C: começa com 2 reprodutores e mantém um a cada três adultos, o que o aviso de crescimento pede. REP=5 mede
		# outra proporção.
		var n: Dictionary = v.familias.contar()
		var adultos: int = pop - n.criancas - n.idosos
		var por_adulto := float(OS.get_environment("REP")) if OS.get_environment("REP") != "" else 3.0
		designar(v,"reprodutor",roundi(adultos / por_adulto))

static func agir(v) -> void:
	var feitos: Array = v.essencia.cumpridos()
	var tudo := OS.get_environment("ATIVO") != "milagre"
	if tudo and "arvores" not in feitos and v.tempo >= 180:
		for n in v.mata.arvores().filter(func(n): return n != v.tutu.carga and n not in v.voos).slice(0, 5):
			v.essencia.plantou(n)
	if tudo and "tutu" not in feitos and v.tutu.recente > 0:
		v.tutu.ensinar(true)
	if "milagre" not in feitos and v.rotinas.fe >= v.milagres.CUSTO and not v.campos.lista.is_empty():
		v.rotinas.fe -= v.milagres.CUSTO
		v.milagres.chover(v.campos.lista[0].no.position)
		v.essencia.acontecer("milagre")

# O jogador solta livres no trabalho até ter essa quantidade.
static func designar(v, oficio: String, quantos: int) -> void:
	if v.oficios.contar()[oficio] >= quantos:
		return
	for m in v.rotinas.moradores:
		if m.oficio == "" and not m.crianca and not m.idoso and v.oficios.disponivel(m) and (oficio != "reprodutor" or m.par == null):
			v.oficios.dar(m,oficio)
			return

# Comparar valores da logística, nunca IDs locais do motor.
func estado(v) -> Array:
	var dados := [v.tempo,v.rotinas.moradores.size(),v.cidade.nascimento,v.construcao.capacidade()]
	for n in v.armazens.locais:
		for tipo in ["madeira","pedra"]:
			var saldo = v.armazens.saldo(n,tipo)
			dados.append([tipo,saldo.quantidade,saldo.reservado,saldo.a_caminho])
	for saldo in v.lenha.pilhas.values():
		dados.append([saldo.tipo,saldo.quantidade,saldo.reservado])
	for o in v.construcao.historico:
		dados.append([o.tipo,o.feito,o.total,o.entregue.duplicate(),o in v.construcao.obras])
	dados.append([v.celeiros.total(),v.celeiros.dados_da_refeicao(),v.cidade.campo_verde_dado])
	for c in v.campos.lista:
		dados.append(["campo",c.estagio,c.tempo,c.trabalho,c.feixes])
	# 4B: idade (em décimos de segundo), sexo e casa de cada um.
	var casas: Array = v.construcao.casas_em_ordem()
	for m in v.rotinas.moradores:
		dados.append([roundi(v.familias.idade(m)*10),m.mulher,m.crianca,m.filho,casas.find(m.casa.get_parent()) if m.casa else -1])
	for m in v.rotinas.moradores:
		if not m.frete.is_empty():
			dados.append([m.frete.tipo,m.frete.qtd,m.frete.retirado,m.obra.alvo])
	return dados

func conferir_save(caminho: String, esperado: Array) -> void:
	var dados := Arquivo.ler(caminho)
	if dados.is_empty() or esperado.is_empty():
		sucesso = false
		return
	var v = preload("res://avora.tscn").instantiate()
	v.praca_salva = Arquivo.praca_de(dados)
	root.add_child(v)
	v.set_physics_process(false)
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	Arquivo.restaurar(v,dados)
	var atual := estado(v)
	print("Save ",esperado==atual)
	if esperado!=atual:
		sucesso = false
		print(esperado," vs ",atual)
	v.queue_free()

func simular(semente: int, cena: bool) -> void:
	seed(semente)
	var j = Partida.instantiate()
	j.caminho = "user://ritmo-%d-%d.save" % [semente,Time.get_ticks_usec()]
	root.add_child(j)
	j.set_physics_process(false)
	await physics_frame
	await physics_frame
	var v = j.vila
	var r = v.rotinas
	var c = v.construcao
	if cena:
		v.realocar_fontes()
		j.carregado = true
	else:
		j.abrir()
	j.comecar()
	v.set_physics_process(false)
	v.som.button_pressed = true
	r.preparar_mapa()
	var marcos := {}
	var passos := 0
	var esperado := []
	var sem_madeira := 0
	var espera := 0
	var ativos := 0
	var ociosos := 0
	var vagas := 0
	var tempos := {}
	var casas := 0
	var sem_comida := 0
	var pior_ritmo := 1.0
	var primeira_falta := INF
	var primeira_entrega := INF
	# Essência v1: quando cada marco saiu e quando deu pra aprender a Casa de Ofícios. Milagre, árvores e Tutu
	# dependem do jogador: só com ATIVO=1.
	var pagos := {}
	var deu_a_casa := INF
	var inicio: int = r.moradores.size()
	print("Início ",semente," ",inicio," moradores, capacidade ",c.capacidade()," casal ",(r.ocupacoes().values()+[0]).max()>=2)
	for i in LIMITE+1:
		var pop: int = r.moradores.size()
		for alvo in [10,20,25,30,40]:
			if pop>=alvo and alvo not in marcos:
				marcos[alvo] = i*DT
		# TRACO=1 conta a partida a cada 3 min.
		if i % 1800 == 0 and OS.get_environment("TRACO") != "":
			var f = v.familias
			var a: Dictionary = f.adultos()
			print("t %d pop %d ad %d rep %d casais %d grav %d camas %d cap %d obras %d comida %d causa %s sep %d pronta %d" % [i/600, pop, a.homens+a.mulheres, v.oficios.contar().reprodutor, a.casais, a.gravidas, f.camas_livres(), c.capacidade(), c.obras.size(), v.celeiros.total(), f.causa, r.moradores.filter(func(m): return m.par != null and not f.juntos(m)).size(), r.moradores.filter(f.pronta_para_engravidar).size()])
		if pop>=40 or i==LIMITE:
			break
		if not cena and esperado.is_empty() and pop>=27 and not c.obras.is_empty():
			esperado = estado(v)
			if not Arquivo.gravar(j.caminho+".meio",Arquivo.capturar(v)):
				sucesso = false
		passos += 1
		if i%10==0:
			jogador(v,pop)
		if not c.obras.is_empty():
			ativos += 1
			if c.obras.any(func(o):return o.entregue!=o.custo):
				espera += 1
				if v.armazens.total("madeira",true)==0 and c.obras.any(func(o):
					return v.suprimentos.falta(o,"madeira",r.moradores.filter(func(m):return m.obra==o))>0):
					sem_madeira += 1
		var livres: int = v.oficios.contar().lenhador
		vagas += livres
		for m in r.moradores:
			if m.oficio=="lenhador" and (m.fonte or m.carga > 0):
				livres -= 1
		ociosos += maxi(0,livres)
		var abertas: Array = c.obras.duplicate()
		for o in abertas:
			if not o.has("inicio"):
				o.inicio = i
		var guardada: int = v.celeiros.total()
		j._physics_process(DT)
		v._physics_process(DT)
		if v.celeiros.total() > guardada and primeira_entrega == INF:
			primeira_entrega = i*DT
		pior_ritmo = minf(pior_ritmo, v.celeiros.ritmo())
		for m in v.essencia.cumpridos():
			if m not in pagos:
				pagos[m] = [snappedf(i*DT/60,0.1),pop]
		if deu_a_casa == INF and v.deus.essencia >= v.essencia.custo("casa_de_oficios"):
			deu_a_casa = i*DT
			print("Casa de Ofícios: %d de Essência aos %.1f min, com %d moradores" % [v.essencia.custo("casa_de_oficios"),deu_a_casa/60,pop])
		if v.celeiros.total() == 0:
			sem_comida += 1
			primeira_falta = minf(primeira_falta, i*DT)
		for o in abertas:
			if o.feito>0 and not o.has("primeiro"):
				o.primeiro = i
			if o not in c.obras:
				if o.tipo=="Casa":
					casas += 1
				if o.tipo not in tempos:
					tempos[o.tipo] = []
				tempos[o.tipo].append([(i+1-o.inicio)*DT,(i+1-o.primeiro)*DT])
	for tipo in tempos:
		var soma := Vector2.ZERO
		for t in tempos[tipo]:
			soma += Vector2(t[0],t[1])
		print(tipo," média total/trabalho ",soma/tempos[tipo].size())
	print("Falta de madeira %d/%d passos com obra aberta (%.2f%%)" % [sem_madeira,ativos,100.0*sem_madeira/maxi(1,ativos)])
	print("Informativo: espera partida %.2f%% ativa %.2f%% ociosidade %.2f%%" % [100.0*espera/maxi(1,passos),100.0*espera/maxi(1,ativos),100.0*ociosos/vagas])
	print("RESULTADO ",semente," ",marcos," casas ",casas," população final ",r.moradores.size())
	print("Comida: primeira entrega %.1f min, primeira falta %.1f min, %.1f min sem comida até os 40, %d campos, ofícios %s" % [primeira_entrega/60,primeira_falta/60,sem_comida*DT/60,v.campos.lista.size(),v.oficios.contar()])
	print("Essência: ",v.deus.essencia," marcos ",pagos)
	print("Fome: pior ritmo da vila %d%%" % roundi(pior_ritmo*100))
	if not cena:
		# 4C: só casal com reprodutor tem filho. Meta aprovada: 40 moradores entre 40 e 60 min (na 4B, 21 a 22). Faltar uns
		# minutos de comida é esperado. 4D: quem cuida dos campos nunca deixa a vila abaixo de 75% do ritmo.
		# Com --sem-designar o jogador esqueceu os ofícios: só mede, porque atrasar e faltar comida é o esperado.
		if inicio != 16:
			push_error("Semente %d: esperado início com 16" % semente)
			sucesso = false
		var tempo_40: float = marcos.get(40, INF)
		if "--sem-designar" in OS.get_cmdline_user_args():
			print("Sem designar: 40 aos %.1f min, só informativo" % (tempo_40/60))
		else:
			if primeira_entrega >= primeira_falta or sem_comida*DT > 300:
				push_error("Semente %d: a primeira colheita tem de chegar antes de a comida acabar, com menos de 5 min de falta até os 40" % semente)
				sucesso = false
			if pior_ritmo < 0.75:
				push_error("Semente %d: a fome não pode passar de 75%% para quem cuida dos campos" % semente)
				sucesso = false
			if tempo_40 < 40*60 or tempo_40 > 60*60:
				push_error("Semente %d: esperado 40 moradores entre 40 e 60 min" % semente)
				sucesso = false
		if ativos == 0 or sem_madeira*100 >= ativos*15:
			push_error("Semente %d: esperada falta de madeira em menos de 15%% dos passos com obra aberta" % semente)
			sucesso = false
		await conferir_save(j.caminho+".meio",esperado)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(j.caminho+".meio"))
	if FileAccess.file_exists(j.caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(j.caminho))
	j.queue_free()
	await process_frame

# Trabalho efetivo com três contribuições a cada 0,1 s. Inclui o totem,
# que o jogador automático não encomenda. Mede sem trajetos nem fretes.
func equipe_completa() -> void:
	seed(227)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	var c = v.construcao
	for tipo in ["Casa","Santuário","Totem","Armazém"]:
		if not construir(v,tipo):
			sucesso = false
			continue
		var o = c.obras.back()
		o.entregue = o.custo.duplicate()
		c.conferir(o)
		# Item 18 (Rodada D): equipe cheia rende a soma dos ganhos (3 construtores: 2,4 vezes), não 3.
		var n: int = c.fichas[tipo].construtores
		var rende := 0.0
		for i in n:
			rende += v.rotinas.GANHO_POR_CONSTRUTOR[mini(i, 3)]
		var passos := 0
		while o in c.obras and passos<1200:
			passos += 1
			for trabalhador in n:
				c.trabalhar(o,DT*rende/n)
				if o not in c.obras:
					break
		var duracao := passos*DT
		print(tipo," equipe completa ",duracao," s")
		if o in c.obras or absf(duracao-o.total/rende)>DT+0.001:
			sucesso = false
	v.queue_free()
	await process_frame

func executar() -> void:
	# Onde plantar, em metros do meio da região: LUGAR=11,0. Sem isso, no meio.
	var lugar := OS.get_environment("LUGAR").split_floats(",", false)
	preload("res://avora.gd").plantar_em = preload("res://praca.gd").REGIAO.centro + (Vector2(lugar[0], lugar[1]) if lugar.size() == 2 else Vector2.ZERO)
	var sementes := [17,42,93]
	if OS.get_environment("SEMENTE") != "":
		sementes = [int(OS.get_environment("SEMENTE"))]
	for s in sementes:
		await simular(s,"--cena" in OS.get_cmdline_user_args())
	await equipe_completa()
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)
