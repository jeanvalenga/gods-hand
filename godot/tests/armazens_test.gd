extends SceneTree

const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Rotinas = preload("res://rotinas.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso," ",ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func ilha():
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	# 4A: sem livres catando pedra, a conta do armazém fica só da obra.
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "construtor")
	return v

func carregar(d: Dictionary):
	var caminho := "user://teste-armazens-%d.save" % Time.get_ticks_usec()
	conferir(Arquivo.gravar(caminho,d),"Gravação")
	var lido := Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	if lido.is_empty():
		push_error("Save rejeitado")
		quit(1)
		return
	var v = await ilha()
	Pronta.restaurar(v,lido)
	return v

func construir(v) -> Node3D:
	var c = v.construcao
	c.selecionar("Armazém")
	for x in range(-48,49,4):
		for z in range(-48,49,4):
			var p = v.solo_em(Vector3(x,0,z))
			if p == null or p.distance_to(Pronta.armazem(v).position)<32:
				continue
			c.atualizar(p)
			if c.valido:
				c.confirmar()
				var obra = c.obras.back()
				conferir(v.armazens.locais.size()==1, "Fundação não recebe entregas")
				# Avançar a obra por viagens reais.
				for i in 5000:
					v.rotinas.atualizar(0.1)
					if obra not in c.obras:
						break
				return obra.modelo
	return null

func testar() -> void:
	seed(5102)
	var v = await ilha()
	Pronta.guardar(v, 142, 74)
	var d := Arquivo.capturar(v)
	var inicial: Vector3 = v.get_node("Deposito").position
	v.queue_free()
	v = await carregar(d)
	var a = v.armazens
	var c = v.construcao
	conferir(Pronta.armazem(a.v).position == inicial and c.prontos[Pronta.armazem(a.v)]=="Armazém" and a.total("madeira")==142 and a.total("pedra")==74,"Acima dos limites volta inteiro")
	conferir("Armazém" in c.catalogo.itens() and c.catalogo.aba_de("Armazém") == "Armazenamento" and c.preco_base("Armazém")==Vector2i(10,4),"Menu (aba Armazenamento) e custo")
	var novo := construir(v)
	if not novo:
		push_error("Sem terreno para o armazém")
		quit(1)
		return
	conferir(a.locais.size()==2 and a.total("madeira")==132 and a.total("pedra")==70,"Custo cobrado uma vez")
	for n in [Pronta.armazem(a.v),novo]:
		v.camera.position = n.position + Vector3(0,15,1)
		conferir(c.copiar(n.position) and c.tipo=="Armazém","Cópia de armazém")
		c.cancelar()
	var q := Vector2(600,360)
	conferir(a.dica(novo,q,0.1)=="" and a.dica(novo,q+Vector2(9,0),0.31)=="" and a.dica(novo,q+Vector2(9,0),0.11).contains("0/100") and a.dica(null,q,1)=="","Dica só após repouso")
	conferir(not novo.get_node("madeira").visible and not novo.get_node("pedra").visible,"Lote inicialmente vazio")
	a.receber(novo,"madeira",12)
	a.receber(novo,"pedra",39)
	var malha = novo.get_node("madeira").mesh
	a.receber(novo,"madeira",60)
	a.saldo(novo,"madeira").reservar(81,5)
	conferir(novo.get_node("pedra").visible and malha != novo.get_node("madeira").mesh and a.total("madeira",true)==199, "Pilhas crescem e reserva desconta só do disponível")
	var r = v.rotinas
	r.atualizar_painel()
	conferir(r.painel.text.contains("204") and r.painel.text.contains("109"),"Soma no HUD")
	var m = r.moradores[0]
	# A obra do armazém foi concluída à mão no teste; quem estava na equipe larga a obra antes.
	m.esperar()
	m.carga = 4
	r.mostrar_pacote(m)
	r.decidir(m)
	conferir(m.alvo == novo.position and a.saldo(novo,"madeira").a_caminho==4,"Pula o inicial cheio e reserva entrada")
	for i in 15:
		r.atualizar_morador(m,0.05,1)
	var ponto: Vector3 = novo.position
	var salvo := Arquivo.capturar(v)
	v.queue_free()
	v = await carregar(salvo)
	r = v.rotinas
	m = r.moradores[0]
	a = v.armazens
	novo = a.proximo(r.plano(ponto))
	conferir(novo and m.estado=="entregar" and m.alvo==ponto and m.carga==4 and m.entrega.a_caminho==4 and m.entrega.reservado==5, "Save no transporte e reservas")
	for i in 4000:
		r.atualizar_morador(m,0.05,1)
		if m.carga == 0:
			break
	conferir(m.carga==0 and a.saldo(novo,"madeira").quantidade==76 and a.saldo(novo,"madeira").a_caminho==0 and a.total("madeira")==208,"Entrega única no destino salvo")
	var inicio: Vector3 = m.corpo.position
	a.saldo(Pronta.armazem(a.v),"madeira").quantidade=0
	conferir(a.rota(inicio,"madeira").local==novo, "Mais próximo com vaga")
	var area := Rect2i(Vector2i(r.plano(ponto).round())-Vector2i(8,8),Vector2i(17,17))
	r.mapa.fill_solid_region(area)
	conferir(a.rota(inicial+Vector3(10,0,0),"madeira").local==Pronta.armazem(a.v), "Ignora destino inacessível")
	r.mapa.clear()
	r.preparar_mapa()
	var outro = r.moradores[1]
	outro.tipo="pedra"
	outro.carga=3
	outro.corpo.position=inicio
	r.decidir(outro)
	conferir(outro.alvo==novo.position and a.saldo(novo,"pedra").a_caminho==3,"Pedra vai ao mais próximo")
	outro.esperar()
	conferir(a.saldo(novo,"pedra").a_caminho==0, "Interrupção libera espaço")
	a.receber(novo,"pedra",11)
	a.receber(novo,"madeira",24)
	a.receber(Pronta.armazem(a.v),"madeira",100)
	m.carga=4
	r.decidir(m)
	for i in 1200:
		r.atualizar_morador(m,0.05,1)
		if m.carga==0:
			break
	conferir(v.lenha.pilhas.size()==1 and v.lenha.pilhas.keys()[0].position.distance_to(ponto)<16,"Pátio do armazém mais próximo")
	var t = v.tutu
	var arvore = r.reservas.keys().filter(func(n): return v.arvores.usa_corpo(n))[0]
	a.saldo(novo,"madeira").quantidade=90
	r.reservas[arvore] = 4
	t.carga=arvore
	t.atualizar(0.05,null)
	conferir(t.armazem==novo and a.saldo(novo,"madeira").a_caminho==4,"Tutu reserva no acessível com espaço")
	salvo = Arquivo.capturar(v)
	v.queue_free()
	v = await carregar(salvo)
	t = v.tutu
	a = v.armazens
	novo = a.proximo(v.rotinas.plano(ponto))
	conferir(t.armazem==novo and a.saldo(novo,"madeira").a_caminho==4, "Reserva do Tutu após carregar")
	for i in 1600:
		t.atualizar(0.05,null)
		if t.carga==null:
			break
	conferir(a.saldo(novo,"madeira").quantidade==94 and a.saldo(novo,"madeira").a_caminho==0,"Entrega do Tutu")
	# Duas viagens para a última vaga. Uma parte da carga segue para outro prédio.
	r = v.rotinas
	m = r.moradores[0]
	a.saldo(novo,"madeira").quantidade = 99
	a.saldo(Pronta.armazem(a.v),"madeira").quantidade = 90
	m.corpo.position = inicio
	m.carga = 4
	r.decidir(m)
	conferir(m.alvo==ponto and m.entrega.a_caminho==1 and a.rota(inicio,"madeira").local==Pronta.armazem(a.v),"Última vaga não é prometida duas vezes")
	for i in 4000:
		r.atualizar_morador(m,0.05,1)
		if m.carga==0:
			break
	conferir(m.carga==0 and a.saldo(novo,"madeira").quantidade==100 and a.saldo(Pronta.armazem(a.v),"madeira").quantidade==93,"Carga dividida entre dois destinos")
	conferir(v.lenha.entregar(3,novo,"pedra")==0 and v.lenha.pilhas.values().any(func(s): return s.tipo=="pedra" and s.quantidade==3),"Pedra no pátio separada da lenha")
	v.queue_free()
	await testar_patio_limitado()
	await testar_revisao_gpt_rodada_d()
	await testar_obra_sem_ninguem()
	await testar_tutu_cheio()
	await testar_tutu_repetindo()
	await testar_estrada_sem_acesso()
	await testar_fonte_de_perto()
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)

# Jean, 25 dez: a árvore e a pedra de perto do armazém saem antes, mesmo com o lenhador passeando longe.
func testar_fonte_de_perto() -> void:
	var v = await ilha()
	var r = v.rotinas
	var a = v.armazens
	var deposito: Vector2 = r.plano(Pronta.armazem(a.v).position)
	var m = r.moradores[0]
	for pedra in [false, true]:
		var tipo := "pedra" if pedra else "madeira"
		var fontes: Array[Node3D] = r.fontes_livres(pedra)
		# Só as que dão pra alcançar da praça.
		var praca: Vector3 = v.solo_em(Vector3(v.construcao.praca.centro.x, 0, v.construcao.praca.centro.y))
		fontes.assign(fontes.filter(func(n): return not r.calcular_rota(praca, n.position, "buscar", 1.0).is_empty()))
		var ate := func(n): return r.plano(n.position).distance_to(deposito)
		# Duas do mesmo lado da vila: de lados opostos, atravessar tudo pela de perto não compensa.
		var perto: Node3D
		var longe: Node3D
		var ganho := 0.0
		for x in fontes:
			for y in fontes:
				var g: float = 2.0 * (ate.call(y) - ate.call(x)) - r.plano(x.position).distance_to(r.plano(y.position))
				if g > ganho:
					ganho = g
					perto = x
					longe = y
		conferir(ganho > 5.0, "%s: uma a %.0f m do armazém e outra a %.0f" % [tipo.capitalize(), ate.call(perto), ate.call(longe)])
		# Ao lado da árvore de longe.
		m.esperar()
		m.corpo.position = v.solo_em(Vector3(r.perto(r.plano(longe.position), 1.5).x, 0, r.perto(r.plano(longe.position), 1.5).y))
		var escolha := func() -> Node3D:
			var duas: Array[Node3D] = [longe, perto]
			var gente: Array[Rotinas.Morador] = [m]
			r.orcamento = 10
			r.tentativas.clear()
			var ida: Array = r.ir_a_fonte(gente, duas, r.voltas_das_fontes(duas, tipo))
			m.esperar()
			r.ocupadas.clear()
			return ida[1]
		conferir(escolha.call() == perto, "%s: ao lado da de longe, escolhe a de perto do armazém" % tipo.capitalize())
		# Um segundo armazém junto da de longe: agora é lá que a carga fica.
		var outro := Node3D.new()
		v.add_child(outro)
		outro.position = longe.position
		a.locais[outro] = {madeira = preload("res://saldo.gd").new("madeira", 100), pedra = preload("res://saldo.gd").new("pedra", 50)}
		conferir(escolha.call() == longe, "%s: com um armazém com vaga ao lado dela, vale a de longe" % tipo.capitalize())
		a.locais[outro][tipo].quantidade = a.locais[outro][tipo].limite
		conferir(escolha.call() == perto, "%s: esse armazém encheu, volta a valer a de perto do outro" % tipo.capitalize())
		a.locais.erase(outro)
		outro.queue_free()
	v.queue_free()
	await process_frame

# Item 5 (Rodada D): pátio com no máximo 2 pilhas de cada material por armazém; com tudo cheio
# ninguém junta pilha; quem está carregando espera ou leva pra uma obra; ao abrir vaga, pátio primeiro.
func testar_patio_limitado() -> void:
	var v = await ilha()
	var a = v.armazens
	var r = v.rotinas
	var l = v.lenha
	for n in r.reservas:
		r.reservas[n] = 0
	a.saldo(Pronta.armazem(a.v),"madeira").quantidade = 100
	a.saldo(Pronta.armazem(a.v),"pedra").quantidade = 50
	var sobra_madeira: int = l.entregar(40,Pronta.armazem(a.v))
	var sobra_pedra: int = l.entregar(40,Pronta.armazem(a.v),"pedra")
	conferir(sobra_madeira == 8 and sobra_pedra == 8 and l.pilhas_no_patio(Pronta.armazem(a.v),"madeira") == 2 and l.pilhas_no_patio(Pronta.armazem(a.v),"pedra") == 2,"Pátio aceita só 2 pilhas de cada material (o resto fica com quem carrega)")
	var m = r.moradores[0]
	m.esperar()
	m.tipo = "madeira"
	m.carga = 4
	r.decidir(m)
	conferir(m.sem_vaga and m.estado == "espera" and m.carga == 4 and m.entrega == null,"Tudo cheio e pátio lotado: fica parado com a carga")
	var solta = l.criar(v.solo_em(Pronta.armazem(a.v).position + Vector3(14,0,-14)),5)
	for outro in r.moradores:
		if outro != m:
			outro.esperar()
			outro.estado = "livre"
			outro.tempo = 20
	r.distribuir()
	conferir(l.pilhas[solta].reservado == 0 and not r.moradores.any(func(x): return x.fonte == solta),"Armazéns cheios: ninguém junta pilha solta")
	var c = v.construcao
	c.selecionar("Casa")
	var obra := {}
	for x in range(-30,31,6):
		for z in range(-30,31,6):
			if obra.is_empty():
				var p = v.solo_em(Vector3(x,0,z))
				c.atualizar(p)
				if c.local_livre:
					c.confirmar()
					obra = c.obras.back()
	var destino: Vector3 = r.posto_de_obra(obra,0)
	conferir(r.levar_carga_parada(obra,[],0,destino) and m.obra == obra and m.frete.retirado and m.frete.qtd == 4 and m.carga == 0 and not m.sem_vaga,"Parado com carga leva direto pra obra que precisa")
	for i in 3000:
		r.atualizar_morador(m,0.05,1)
		if m.frete.is_empty():
			break
	conferir(obra.entregue.madeira == 4,"Carga parada entra na obra")
	c.demolicao.demolir({predio=obra.modelo, obra=obra})
	for outro in r.moradores:
		outro.esperar()
		outro.estado = "livre"
		outro.tempo = 20
		outro.tipo = "madeira"
	# Vaga pra 8: só duas viagens, e as duas devem ir pro pátio.
	a.saldo(Pronta.armazem(a.v),"madeira").quantidade = 92
	r.distribuir()
	var do_patio: Array = l.pilhas.keys().filter(func(n): return l.do_patio(n,Pronta.armazem(a.v),"madeira"))
	conferir(do_patio.any(func(n): return l.pilhas[n].reservado > 0) and l.pilhas[solta].reservado == 0,"Abriu vaga: pilhas do pátio primeiro")
	v.queue_free()


# Casos da revisão do GPT da Rodada D.
func testar_revisao_gpt_rodada_d() -> void:
	var v = await ilha()
	var a = v.armazens
	var r = v.rotinas
	var l = v.lenha
	Pronta.guardar(r.vila, 60, 30)
	var segundo := construir(v)
	if not segundo:
		conferir(false,"Segundo armazém")
		return
	for n in r.reservas:
		r.reservas[n] = 0
	for n in [Pronta.armazem(a.v), segundo]:
		a.saldo(n,"madeira").quantidade = 100
		a.saldo(n,"pedra").quantidade = 50
	# (1) O inicial com o pátio lotado; o segundo com o pátio vazio. Quem carrega vai pro segundo.
	conferir(l.entregar(32,Pronta.armazem(a.v)) == 0 and l.cabe_no_patio(Pronta.armazem(a.v),"madeira",4) == 0 and l.cabe_no_patio(segundo,"madeira",4) >= 32,"Pátio do inicial lotado, do segundo livre")
	var m = r.moradores[0]
	m.esperar()
	m.tipo = "madeira"
	m.carga = 4
	m.corpo.position = Pronta.armazem(a.v).position + Vector3(3,0,3)
	r.decidir(m)
	conferir(not m.sem_vaga and m.estado == "entregar" and m.alvo == segundo.position,"Carregador vai pro armazém com pátio livre, não fica parado (GPT 1)")
	# (3) Save guarda o dono das pilhas do pátio.
	var pilha_do_inicial: MeshInstance3D = l.pilhas.keys().filter(func(n): return l.do_patio(n,Pronta.armazem(a.v),"madeira"))[0]
	var perto_do_segundo: Vector3 = v.solo_em(segundo.position + Vector3(6,0,0))
	pilha_do_inicial.position = perto_do_segundo
	conferir(l.dono(pilha_do_inicial) == Pronta.armazem(a.v),"Dono pela meta, não pelo mais perto")
	var d := Arquivo.capturar(v)
	var lugar_inicial: Vector3 = Pronta.armazem(a.v).position
	var lugar_segundo: Vector3 = segundo.position
	v.queue_free()
	v = await carregar(d)
	a = v.armazens
	l = v.lenha
	r = v.rotinas
	var inicial2 = a.proximo(r.plano(lugar_inicial),0.1)
	var segundo2 = a.proximo(r.plano(lugar_segundo),0.1)
	conferir(l.pilhas_no_patio(inicial2,"madeira") == 2 and l.pilhas_no_patio(segundo2,"madeira") <= 1,"Save mantém o dono das pilhas do pátio (GPT 3)")
	v.queue_free()

	# (2) Todos parados com carga e ninguém livre: a obra chama os parados.
	v = await ilha()
	a = v.armazens
	r = v.rotinas
	l = v.lenha
	for n in r.reservas:
		r.reservas[n] = 0
	a.saldo(Pronta.armazem(a.v),"madeira").quantidade = 100
	a.saldo(Pronta.armazem(a.v),"pedra").quantidade = 50
	l.entregar(32,Pronta.armazem(a.v))
	l.entregar(32,Pronta.armazem(a.v),"pedra")
	for i in r.moradores.size():
		var x = r.moradores[i]
		x.esperar()
		x.tipo = "madeira"
		if i == 0:
			x.madeira = 3
		else:
			x.carga = 4
		r.decidir(x)
	conferir(r.moradores.all(func(x): return x.sem_vaga),"Todos parados com carga")
	var c = v.construcao
	c.selecionar("Casa")
	var obra := {}
	for x in range(-30,31,6):
		for z in range(-30,31,6):
			if obra.is_empty():
				var p = v.solo_em(Vector3(x,0,z))
				c.atualizar(p)
				if c.local_livre:
					c.confirmar()
					obra = c.obras.back()
	var chamados := 0
	var estrada_foi := false
	for i in 2400:
		r.atualizar(0.1)
		chamados = maxi(chamados, r.moradores.filter(func(x): return x.obra == obra).size())
		var primeiro = r.moradores[0]
		estrada_foi = estrada_foi or (primeiro.obra == obra and primeiro.frete.get("tipo","") == "madeira")
		if obra not in c.obras or obra.entregue == obra.custo:
			break
	conferir(chamados >= 2 and obra.entregue.madeira == obra.custo.madeira,"Sem ninguém livre, os parados abastecem a obra (GPT 2)")
	conferir(estrada_foi and r.moradores[0].madeira < 3,"Sobra de estrada parada também vai pra obra")
	v.queue_free()

	# (4) Pedra solta numa casa em obra perto de armazém fica inteira ao lado, sem entrar no armazém.
	v = await ilha()
	a = v.armazens
	r = v.rotinas
	c = v.construcao
	c.selecionar("Casa")
	obra = {}
	for x in range(-30,31,6):
		for z in range(-30,31,6):
			if obra.is_empty():
				var p = v.solo_em(Vector3(x,0,z))
				c.atualizar(p)
				if c.local_livre:
					c.confirmar()
					obra = c.obras.back()
	c.cancelar()
	var lugar_antigo: Vector3 = Pronta.armazem(a.v).position
	Pronta.armazem(a.v).position = obra.alvo + Vector3(0,0,4.5)
	var rocha = r.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb"))[0]
	var pedras_antes: int = a.total("pedra")
	v.lenha.cancelar(rocha)
	v.segurado = rocha
	v.origem = rocha.position
	v.pose_original = rocha.transform
	v.na_mao = true
	v.historico.clear()
	v.largar(obra.alvo)
	conferir(v.mao_vazia() and rocha in r.reservas and a.total("pedra") == pedras_antes and not obra.lote.has_point(r.plano(rocha.position)),"Pedra ao lado da obra perto de armazém fica inteira (GPT 4)")
	Pronta.armazem(a.v).position = lugar_antigo
	v.queue_free()

	# (5) O save guarda o tempo que falta pro tronco caído virar serviço.
	v = await ilha()
	r = v.rotinas
	l = v.lenha
	var tronco = r.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb") and l.v.construcao.lugar_de_arvore(r.plano(n.position)))[0]
	tronco.rotation.z = PI/2
	l.marcar(tronco)
	var onde: Vector3 = tronco.position
	d = Arquivo.capturar(v)
	v.queue_free()
	v = await carregar(d)
	r = v.rotinas
	l = v.lenha
	for x in r.moradores:
		v.oficios.dar(x, "lenhador")
		x.esperar()
		x.estado = "livre"
		x.tempo = 20
	var achado = l.caidas.keys().filter(func(n): return n.position.distance_to(onde) < 0.5)
	r.distribuir()
	var cedo: bool = not achado.is_empty() and not r.moradores.any(func(x): return x.fonte == achado[0])
	r.relogio += r.CAIDA_VIRA_SERVICO
	for x in r.moradores:
		x.esperar()
		x.estado = "livre"
		x.tempo = 20
	r.distribuir()
	conferir(cedo and r.moradores.any(func(x): return x.fonte == achado[0]),"Save mantém os 20 s do tronco caído (GPT 5)")
	v.queue_free()


func total_de(v, tipo: String) -> int:
	var soma: int = v.armazens.total(tipo)
	for m in v.rotinas.moradores:
		if m.carga > 0 and m.tipo == tipo:
			soma += m.carga
		if tipo == "madeira":
			soma += m.madeira
		if m.frete.get("tipo","") == tipo:
			soma += m.frete.qtd
	for o in v.construcao.obras:
		if o.has("entregue"):
			soma += o.entregue[tipo]
	return soma

# Ilha com armazém e pátio lotados e todo mundo parado segurando carga do tipo dado.
func ilha_parada(tipo: String, sem_pedra := false):
	var v = await ilha()
	var a = v.armazens
	var r = v.rotinas
	for n in r.reservas:
		r.reservas[n] = 0
	a.saldo(Pronta.armazem(a.v),"madeira").quantidade = 100
	a.saldo(Pronta.armazem(a.v),"pedra").quantidade = 0 if sem_pedra else 50
	v.lenha.entregar(32,Pronta.armazem(a.v))
	if not sem_pedra:
		v.lenha.entregar(32,Pronta.armazem(a.v),"pedra")
	for x in r.moradores:
		x.esperar()
		x.tipo = tipo
		x.carga = 3 if tipo == "pedra" else 4
		r.decidir(x)
	return v

func casa_nova(v) -> Dictionary:
	var c = v.construcao
	c.selecionar("Casa")
	for x in range(-30,31,6):
		for z in range(-30,31,6):
			var p = v.solo_em(Vector3(x,0,z))
			c.atualizar(p)
			if c.local_livre:
				c.confirmar()
				return c.obras.back()
	return {}

# 2ª revisão do GPT da Rodada D: obra sem ninguém e todo mundo parado com carga.
func testar_obra_sem_ninguem() -> void:
	# (a) Estrada precisando de madeira.
	var v = await ilha_parada("madeira")
	var r = v.rotinas
	var c = v.construcao
	var madeira_antes := total_de(v,"madeira")
	var rua := estrada_de_teste(v)
	if rua.is_empty():
		conferir(false,"Estrada de teste")
		return
	conferir(rua in c.obras,"Estrada de teste em obra")
	var feito_antes: float = rua.feitos.reduce(func(x,y): return x+y)
	for i in 600:
		r.atualizar(0.1)
	var andou: float = rua.feitos.reduce(func(x,y): return x+y) - feito_antes if rua in c.obras else 99.0
	# Cada trecho pago gasta uma madeira (a estrada pode ter terminado).
	var gasto_na_rua: int = rua.pagos.filter(func(x): return x).size()
	conferir(andou > 0.0 and total_de(v,"madeira") + gasto_na_rua == madeira_antes,"Estrada com todos parados: um vai com a madeira que segura, sem perder madeira")
	var antes := 0
	v.queue_free()
	# (b) Casa já abastecida pela mão.
	v = await ilha_parada("madeira")
	r = v.rotinas
	c = v.construcao
	var casa := casa_nova(v)
	casa.entregue = casa.custo.duplicate()
	c.conferir(casa)
	antes = total_de(v,"madeira")
	for i in 2400:
		r.atualizar(0.1)
		if casa not in c.obras:
			break
	conferir(casa not in c.obras and total_de(v,"madeira") == antes - casa.custo.madeira,"Casa abastecida com todos parados termina, sem perder madeira")
	v.queue_free()
	# (c) Todos com pedra e a casa precisando de madeira.
	v = await ilha_parada("pedra")
	r = v.rotinas
	c = v.construcao
	casa = casa_nova(v)
	var pedra_antes := total_de(v,"pedra")
	# Dez madeiras são três viagens de uns 80 s. Com só três moradores, às vezes um deles faz as três sozinho.
	for i in 4800:
		r.atualizar(0.1)
		if casa not in c.obras:
			break
	conferir(casa not in c.obras and total_de(v,"pedra") == pedra_antes,"Todos com pedra e casa pedindo madeira: termina, sem perder pedra")
	v.queue_free()
	# (d) Revisão separada: obra que ninguém consegue atender (santuário pedindo pedra que não existe).
	# Ninguém larga a carga à toa.
	v = await ilha_parada("madeira", true)
	r = v.rotinas
	c = v.construcao
	c.selecionar("Santuário")
	var santuario := {}
	for x in range(-30,31,6):
		for z in range(-30,31,6):
			if santuario.is_empty():
				var p = v.solo_em(Vector3(x,0,z))
				c.atualizar(p)
				if c.local_livre:
					c.confirmar()
					santuario = c.obras.back()
	santuario.entregue.madeira = santuario.custo.madeira
	c.conferir(santuario)
	var pilhas_antes: int = v.lenha.pilhas.size()
	for i in 300:
		r.atualizar(0.1)
	conferir(not santuario.is_empty() and r.moradores.all(func(x): return x.carga == 4 and x.sem_vaga) and v.lenha.pilhas.size() == pilhas_antes,"Obra que ninguém pode atender: ninguém larga a carga à toa")
	v.queue_free()
	# (e) 3ª revisão do GPT: três santuários impossíveis na frente da fila não seguram a casa abastecida.
	v = await ilha_parada("madeira", true)
	r = v.rotinas
	c = v.construcao
	var impossiveis := []
	c.selecionar("Santuário")
	for x in range(-30,31,6):
		for z in range(-30,31,6):
			if impossiveis.size() < 3:
				var p = v.solo_em(Vector3(x,0,z))
				c.atualizar(p)
				if c.local_livre:
					c.confirmar()
					var o = c.obras.back()
					o.entregue.madeira = o.custo.madeira
					c.conferir(o)
					impossiveis.append(o)
					c.selecionar("Santuário")
	c.cancelar()
	var casa_atras := casa_nova(v)
	casa_atras.entregue = casa_atras.custo.duplicate()
	c.conferir(casa_atras)
	var posicao_na_fila: int = c.obras.find(casa_atras)
	for i in 1200:
		r.atualizar(0.1)
		if casa_atras not in c.obras:
			break
	conferir(impossiveis.size() == 3 and posicao_na_fila >= 3 and casa_atras not in c.obras,"Obras impossíveis na frente da fila não seguram a casa abastecida (GPT 3ª)")
	v.queue_free()
	# (f) 3ª revisão do GPT: o único livre está longe e não alcança a obra; um parado vai no lugar.
	v = await ilha_parada("madeira")
	r = v.rotinas
	c = v.construcao
	var longe = r.moradores[0]
	longe.carga = 0
	longe.esperar()
	longe.estado = "livre"
	longe.tempo = 999
	longe.corpo.position = v.solo_em(Vector3(150,0,150)) if v.solo_em(Vector3(150,0,150)) != null else longe.corpo.position + Vector3(200,0,0)
	var casa_perto := casa_nova(v)
	casa_perto.entregue = casa_perto.custo.duplicate()
	c.conferir(casa_perto)
	r.distribuir()
	var chamou: bool = r.moradores.any(func(x): return x != longe and x.obra == casa_perto)
	conferir(chamou,"Livre longe que não alcança: um parado vai pra obra (GPT 3ª)")
	v.queue_free()

# Mesma estrada de três trechos do demolicao_test.
func estrada_de_teste(v) -> Dictionary:
	var c = v.construcao
	for u in [36, -36, 20, -20, 12, -12]:
		for lado in [-1, 1]:
			var a: Vector2 = c.cidade(u, lado * 3.0)
			var b: Vector2 = c.cidade(u, lado * 18.0)
			var livre := true
			for i in 16:
				var q := a.lerp(b, i / 15.0)
				var solo = v.solo_em(Vector3(q.x, 0, q.y))
				if solo == null or solo.y < 1.5 or v.fixos.any(func(f): return f.grow(1.5).has_point(q)):
					livre = false
					break
			if not livre:
				continue
			c.restaurar({tipo = "Estrada", piso = "terra", transform=Transform3D(), lote=Rect2(), feito=0.0, feitos=[0.0, 0.0, 0.0],
				pagos=[false, false, false], pontos=PackedVector2Array([a, b])})
			c.atualizar_caminhos()
			return c.historico.back()
	return {}

# Revisão do GPTÉCO (22 dez): com armazém e pátio cheios, o Tutu não cria pilha nova. Não busca árvore,
# não arranca sem lugar reservado, larga o tronco com a sobra e volta a brincar. Dica mostra o que vem
# a caminho e "Sem espaço livre".
func testar_tutu_cheio() -> void:
	var v = await ilha()
	var a = v.armazens
	var t = v.tutu
	var r = v.rotinas
	var dep: Node3D = Pronta.armazem(a.v)
	var s = a.saldo(dep, "madeira")
	var arvores: Array = r.reservas.keys().filter(func(n): return v.arvores.usa_corpo(n) and n not in v.voos)
	# Com vaga: chegar na árvore reserva o lugar antes de arrancar.
	s.quantidade = 50
	var arvore: Node3D = arvores[0]
	r.reservas[arvore] = 4
	t.arvore = arvore
	t.corpo.position = arvore.position + Vector3(0.5, 0, 0)
	t.atualizar(0.05, null)
	conferir(t.carga == arvore and t.armazem == dep and s.a_caminho == 4, "Tutu reserva o lugar no armazém antes de arrancar a árvore")
	t.carga = null
	t.parar()
	v.voos[arvore] = Vector3.ZERO
	# Armazém sem vaga (94 + 6 a caminho) e as 2 pilhas do pátio cheias.
	s.quantidade = 94
	s.entradas[123456] = 6
	conferir(v.lenha.excedente(40, dep, "madeira") > 0 and v.lenha.cabe_no_patio(dep, "madeira", 1) == 0, "Pátio cheio com as 2 pilhas")
	var pilhas: int = v.lenha.pilhas.size()
	conferir(not t.tem_lugar(4), "Sem lugar pra madeira")
	var dica: String = a.dica(dep, Vector2.ZERO, 1.0)
	conferir(dica.contains(tr("SALDO_MATERIAL") % [tr("MATERIAL_MADEIRA"), 94, 100]) and dica.contains(tr("SALDO_A_CAMINHO") % 6) and dica.contains(tr("SALDO_SEM_ESPACO")), "Dica: Madeira 94/100 · 6 a caminho · Sem espaço livre (%s)" % dica)
	# Chegando numa árvore sem lugar: não arranca e volta a brincar.
	var outra: Node3D = arvores[1]
	t.arvore = outra
	t.corpo.position = outra.position + Vector3(0.5, 0, 0)
	t.atualizar(0.05, null)
	conferir(t.carga == null and t.arvore == null and outra not in v.voos, "Sem lugar: não arranca a árvore")
	# Já carregando quando lotou: entrega no armazém cheio, larga o tronco com a sobra, nenhuma pilha nova.
	for k in 4:
		var tronco: Node3D = arvores[2 + k]
		r.reservas[tronco] = 12
		t.carga = tronco
		t.armazem = dep
		t.destino = r.plano(dep.position)
		t.caminho.clear()
		t.corpo.position = dep.position + Vector3(3, 0, 0)
		t.levar_madeira(r.plano(t.corpo.position))
		conferir(t.carga == null and tronco in v.voos and r.reservas.get(tronco, 0) > 0, "Entrega %d sem lugar: larga o tronco com a madeira" % (k + 1))
	conferir(v.lenha.pilhas.size() == pilhas, "Nenhuma pilha nova no chão (%d)" % v.lenha.pilhas.size())
	# Perdeu o destino sem lugar nenhum: larga.
	var ultimo: Node3D = arvores[7]
	r.reservas[ultimo] = 12
	t.carga = ultimo
	t.armazem = null
	t.levar_madeira(r.plano(t.corpo.position))
	conferir(t.carga == null and v.lenha.pilhas.size() == pilhas, "Sem destino nem lugar: larga o tronco, sem pilha")
	# Espera e busca: sem lugar, não sai atrás de árvore.
	t.espera = 0
	so_madeira(v)
	t.arvore = null
	var vitimas := 0
	for i in 100:
		t.espera = 0
		t.vitima = null
		t.atualizar(0.05, null)
		if is_instance_valid(t.vitima):
			vitimas += 1
	conferir(t.arvore == null, "Sem lugar, ele não sai atrás de árvore (brinca ou passeia)")
	# Revisão do GPTÉCO (22 dez): bondoso e sem lugar, ele não troca a ajuda por arremesso (era 100 de 100).
	print("Tutu bondoso sem lugar: ", vitimas, " vítimas em 100 decisões")
	conferir(vitimas == 0, "Tutu bondoso sem lugar não escolhe vítima no lugar de ajudar")
	# Abriu vaga: volta a buscar.
	s.entradas.clear()
	s.quantidade = 60
	conferir(t.tem_lugar(4), "Com vaga, tem lugar de novo")
	v.queue_free()
	await process_frame

# Só quer trazer madeira: os outros hábitos, largados de vez.
func so_madeira(v) -> void:
	for a in v.deus.tutu.acoes:
		v.deus.tutu.acoes[a].vontade = 1.0 if a == "madeira" else 0.0

# 23 dez, print e save do Jean: armazém em 100, espaço no pátio, e o Tutu parado ao lado das pilhas com o
# pinheiro na mão, largando e pegando de novo. O lugar dele próprio "fechava" as pilhas ao chegar, e com
# menos vagas que a carga ele largava a sobra do lado e voltava a pegar.
func testar_tutu_repetindo() -> void:
	var v = await ilha()
	var a = v.armazens
	var t = v.tutu
	var r = v.rotinas
	var dep: Node3D = Pronta.armazem(a.v)
	var s = a.saldo(dep, "madeira")
	s.quantidade = 100
	# Jean, 23 dez: armazém em 100 e pátio vazio, ele não busca nem arranca.
	var perto: Node3D = r.reservas.keys().filter(func(n): return v.arvores.usa_corpo(n) and n not in v.voos)[0]
	conferir(v.lenha.cabe_no_patio(dep, "madeira", 4) >= 4 and not t.tem_lugar(4) and t.onde_guardar(4).is_empty(), "Armazém em 100: o pátio não chama o Tutu")
	t.arvore = perto
	t.corpo.position = perto.position + Vector3(0.5, 0, 0)
	t.atualizar(0.05, null)
	conferir(t.carga == null and t.arvore == null and perto not in v.voos, "Armazém em 100: não arranca a árvore")
	# Outro armazém com espaço vale.
	var ficha: Node3D = Node3D.new()
	v.add_child(ficha)
	ficha.position = dep.position
	a.locais[ficha] = {madeira=preload("res://saldo.gd").new("madeira", 100), pedra=preload("res://saldo.gd").new("pedra", 50)}
	conferir(t.tem_lugar(4) and t.onde_guardar(4).get("local") == ficha, "Espaço em qualquer armazém vale")
	a.locais.erase(ficha)
	ficha.free()
	conferir(v.lenha.excedente(24, dep, "madeira") == 0, "Pátio com 24 de 32")
	var do_patio: Array = v.lenha.pilhas.keys().filter(func(n): return v.lenha.do_patio(n, dep, "madeira"))
	var no_patio := func() -> int: return do_patio.reduce(func(soma, n): return soma + v.lenha.pilhas[n].quantidade, 0)
	# Chega em cima de cada pilha com o tronco: entrega 4, não larga.
	var arvores: Array = r.reservas.keys().filter(func(n): return v.arvores.usa_corpo(n) and n not in v.voos)
	for pilha in do_patio:
		var antes: int = no_patio.call()
		var tronco: Node3D = arvores.pop_back()
		r.reservas[tronco] = 4
		t.corpo.position = pilha.position
		v.fixos[v.indice_tutu] = Rect2(r.plano(pilha.position), Vector2.ZERO).grow(t.RAIO)
		conferir(v.lenha.cabe_no_patio(dep, "madeira", 4) >= 4, "Tutu em cima da pilha não fecha o pátio")
		t.carga = tronco
		t.levar_madeira(r.plano(t.corpo.position))
		if t.carga == tronco:
			t.caminho.clear()
			t.levar_madeira(r.plano(t.corpo.position))
		conferir(t.carga == null and tronco not in v.voos and no_patio.call() == antes + 4, "Tutu entrega no pátio parado em cima da pilha")
	conferir(no_patio.call() == 32, "Pátio cheio")
	# Só 1 vaga: a carga inteira não cabe, então nem sai atrás de árvore.
	s.quantidade = 99
	conferir(not t.tem_lugar(4) and t.onde_guardar(4).is_empty(), "1 vaga não é lugar pra carga de 4")
	conferir(t.tem_lugar(1) and t.onde_guardar(1).get("local") == dep, "1 vaga é lugar pra 1")
	# Dez minutos só do Tutu, com a vila gastando 1 de madeira a cada 20 s: toda viagem termina em entrega.
	seed(23)
	so_madeira(v)
	t.seguir = 0
	t.passeio = 3
	var viagens := 0
	var largadas := 0
	var anterior: Node3D = null
	for i in 10 * 60 * 20:
		if i % 400 == 0 and s.quantidade > 0:
			s.quantidade -= 1
		t.espera = minf(t.espera, 2.0)
		t.vitima = null
		t.atualizar(0.05, null)
		if t.carga and t.carga != anterior:
			viagens += 1
		elif t.carga == null and is_instance_valid(anterior) and anterior in v.voos:
			largadas += 1
			v.voos.erase(anterior)
		anterior = t.carga
	print("Tutu em 10 min: ", viagens, " viagens, ", largadas, " largadas, madeira ", s.quantidade, ", pátio ", no_patio.call())
	conferir(viagens > 0 and largadas == 0, "Nenhum tronco largado sem entregar")
	conferir(viagens <= 8 and no_patio.call() == 32, "Só busca quando a árvore cabe inteira no armazém; o pátio fica como está")
	# Enche com ele no caminho e sem o destino: entrega no pátio uma vez, e não volta a buscar.
	s.quantidade = 100
	v.lenha.pilhas[do_patio[0]].quantidade = 8
	var levado: Node3D = arvores.pop_back()
	r.reservas[levado] = 4
	t.carga = levado
	for i in 60 * 20:
		t.atualizar(0.05, null)
		if t.carga == null:
			break
	conferir(t.carga == null and no_patio.call() == 28, "Encheu no caminho: entrega uma vez no pátio")
	var repegou := false
	for i in 60 * 20:
		t.espera = 0
		t.vitima = null
		t.atualizar(0.05, null)
		repegou = repegou or t.arvore != null
	conferir(not repegou, "Armazém em 100: não repega, mesmo com espaço no pátio")
	# Trava: largou sem entregar, fica 90 s sem buscar mesmo com lugar; e não leva o mesmo tronco pra sempre.
	s.quantidade = 0
	var preso: Node3D = arvores.pop_back()
	r.reservas[preso] = 12
	t.carga = preso
	t.levando = t.LEVAR_NO_MAXIMO
	t.atualizar(0.05, null)
	conferir(t.carga == null and preso in v.voos, "Mais de 90 s com o mesmo tronco: larga")
	v.voos.erase(preso)
	var buscou := false
	for i in 80 * 20:
		t.espera = 0
		t.vitima = null
		t.atualizar(0.05, null)
		buscou = buscou or t.arvore != null
	conferir(not buscou, "Largou sem entregar: não busca madeira por um tempo")
	for i in 30 * 20:
		t.espera = 0
		t.vitima = null
		t.atualizar(0.05, null)
		buscou = buscou or t.arvore != null
	conferir(buscou, "Passado o tempo, volta a buscar")
	v.queue_free()
	await process_frame

# Revisão do GPTÉCO (22 dez, save do Jean): o posto de um trecho caía numa ilhota de células livres cercada
# por casas, sem rota pra nada, e a estrada ficava em "Falta madeira" pra sempre com o armazém cheio.
# Agora o trecho usa o outro lado (ou o meio) e termina; sem acesso nenhum, o aviso diz "Sem acesso".
func ilhota(r, centro: Vector2, raio: int) -> Array:
	var c := Vector2i(centro.round())
	var mudadas := []
	for x in range(-raio, raio + 1):
		for z in range(-raio, raio + 1):
			var id := c + Vector2i(x, z)
			if maxi(absi(x), absi(z)) <= 1 or not r.mapa.is_in_boundsv(id) or r.mapa.is_point_solid(id):
				continue
			r.mapa.set_point_solid(id, true)
			mudadas.append(id)
	return mudadas

func testar_estrada_sem_acesso() -> void:
	var v = await ilha()
	var r = v.rotinas
	var c = v.construcao
	Pronta.estoque(r.vila).madeira = 999
	var rua := estrada_de_teste(v)
	if rua.is_empty():
		conferir(false, "Estrada de teste (sem acesso)")
		return
	# Ilhota em volta do lado de costume do trecho 1 (cercada, como as quatro casas do save do Jean).
	var comprimento: float = c.comprimento_da_trilha(rua.trilha)
	var ponto: Array = c.ponto_da_trilha(rua.trilha, minf(1.5 * c.TRECHO, comprimento) / comprimento)
	var lado: Vector2 = ponto[0] + ponto[1].orthogonal() * -1.8
	var outro: Vector2 = ponto[0] + ponto[1].orthogonal() * 1.8
	ilhota(r, lado, 3)
	var posto = r.posto_de_trecho(rua, 1)
	conferir(posto != null and Vector2(posto.x, posto.z).distance_to(lado) > 1.0, "Posto do trecho cercado vai pro lado com acesso")
	for i in 3000:
		r.atualizar(0.1)
		if rua not in c.obras:
			break
	conferir(rua not in c.obras, "Estrada com um lado cercado termina")
	v.queue_free()
	# Sem acesso nenhum (os dois lados e o meio cercados): aviso "Sem acesso", não "Falta madeira".
	v = await ilha()
	r = v.rotinas
	c = v.construcao
	Pronta.estoque(r.vila).madeira = 999
	rua = estrada_de_teste(v)
	for k in rua.trechos:
		var p: Array = c.ponto_da_trilha(rua.trilha, minf((k + 0.5) * c.TRECHO, comprimento) / comprimento)
		var meio: Vector2 = p[0]
		var c0 := Vector2i(meio.round())
		for x in range(-6, 7):
			for z in range(-6, 7):
				var id := c0 + Vector2i(x, z)
				if r.mapa.is_in_boundsv(id) and maxi(absi(x), absi(z)) >= 5:
					r.mapa.set_point_solid(id, true)
	Pronta.estoque(r.vila).madeira = 999
	for i in 100:
		r.atualizar(0.1)
	var aviso: Label = rua.placa.get_node("FaltaMadeira")
	conferir(rua.get("sem_acesso", false) and aviso.visible and aviso.text == "SEM_ACESSO_OBRA", "Estrada sem acesso avisa Sem acesso")
	v.queue_free()
