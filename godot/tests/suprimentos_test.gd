extends SceneTree

const Arquivo = preload("res://arquivo.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso," ",ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	testar.call_deferred()

func ilha():
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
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
	Arquivo.restaurar(v,lido)
	return v

func iniciar(v, tipo := "Casa") -> Dictionary:
	var c = v.construcao
	c.selecionar(tipo)
	for x in range(-30,31,6):
		for z in range(-30,31,6):
			var p = v.solo_em(Vector3(x,0,z))
			c.atualizar(p)
			if c.local_livre:
				c.confirmar()
				return c.obras.back()
	push_error("Sem lote")
	quit(1)
	return {}

func livres(v) -> void:
	for m in v.rotinas.moradores:
		m.esperar()
		m.estado = "livre"
		m.tempo = 20

func zerou(v) -> bool:
	for local in v.armazens.locais.values():
		for saldo in local.values():
			if saldo.reservado or saldo.a_caminho:
				return false
	for saldo in v.lenha.pilhas.values():
		if saldo.reservado:
			return false
	return true

func testar() -> void:
	seed(1234)
	var v = await ilha()
	var r = v.rotinas
	for n in r.reservas:
		r.reservas[n] = 0
	r.estoque = {"madeira":0,"pedra":0}
	var primeira = iniciar(v)
	var segunda = iniciar(v)
	livres(v)
	r.atualizar(0.3)
	conferir(r.moradores.all(func(m): return m.obra.is_empty()) and primeira.feito==0,"Sem estoque, nenhuma equipe presa")
	var entregador = r.moradores[0]
	entregador.carga = 4
	r.decidir(entregador)
	r.atualizar(0.3)
	conferir(v.lenha.deposito.a_caminho==4 and v.lenha.deposito.reservado==0,"Entrega futura não pode ser retirada")
	for i in 2000:
		r.atualizar(0.1)
		if v.lenha.deposito.reservado>0:
			break
	conferir(v.lenha.deposito.reservado==4 and r.estoque.madeira==4 and r.moradores.any(func(m):return m.obra==primeira) and r.moradores.all(func(m):return m.obra!=segunda),"Obra antiga tem prioridade e reserva sem descontar")
	var d = Arquivo.capturar(v)
	v.queue_free()
	v = await carregar(d)
	r = v.rotinas
	conferir(v.lenha.deposito.reservado==4 and v.lenha.deposito.a_caminho==0,"Reserva retomada antes da retirada")
	for i in 2000:
		r.atualizar(0.1)
		if r.moradores.any(func(m):return m.frete.get("retirado",false)):
			break
	conferir(r.estoque.madeira==0 and zerou(v),"Desconta na retirada")
	d = Arquivo.capturar(v)
	v.queue_free()
	v = await carregar(d)
	r = v.rotinas
	primeira = v.construcao.obras[0]
	segunda = v.construcao.obras[1]
	for i in 1600:
		r.atualizar(0.1)
		if primeira.entregue.madeira==4:
			break
	conferir(primeira.canteiro.quantidade=={madeira=4} and segunda.canteiro.quantidade=={madeira=0},"Frete atualiza só o canteiro de destino")
	conferir(primeira.entregue.madeira==4 and segunda.entregue.madeira==0 and zerou(v) and r.moradores.all(func(m):return m.obra.is_empty()),"Carga retomada uma vez e equipe liberada")
	v.armazens.receber(v.armazens.inicial,"madeira",8)
	for i in 3000:
		r.atualizar(0.1)
		if v.construcao.obras.is_empty():
			break
	conferir(v.construcao.obras.is_empty() and zerou(v) and r.estoque.madeira==0,"Duas obras retomam e terminam sem reservas")
	var o = iniciar(v)
	v.armazens.receber(v.armazens.inicial,"madeira",3)
	livres(v)
	for i in 2000:
		r.atualizar(0.1)
		if o.entregue.madeira==3:
			break
	v.armazens.receber(v.armazens.inicial,"madeira",3)
	livres(v)
	r.atualizar(0.3)
	conferir(v.lenha.deposito.reservado==3,"Cancelamento durante a busca")
	v.construcao.cancelar_em(o.alvo)
	conferir(zerou(v) and r.estoque.madeira==3 and v.lenha.pilhas.size()==1 and v.lenha.pilhas.values()[0].quantidade==3 and o not in v.construcao.historico,"Cancelamento devolve material no lote")
	var nova = iniciar(v)
	var pilha = v.lenha.pilhas.keys()[0]
	var fonte = v.suprimentos.fonte(pilha.position,"madeira",4)
	conferir(fonte.n==pilha and fonte.qtd==3,"Pilha próxima ganha do armazém")
	for i in 3000:
		r.atualizar(0.1)
		if nova not in v.construcao.obras:
			break
	conferir(nova not in v.construcao.obras and zerou(v) and v.lenha.pilhas.is_empty(),"Reutiliza a pilha sem duplicação")
	# Uma única pilha solta deve sustentar as duas viagens sem virar estoque.
	var lote = iniciar(v)
	var n = v.lenha.criar(v.solo_em(r.posto_de_obra(lote,0)),6)
	livres(v)
	r.atualizar(0.3)
	conferir(v.lenha.pilhas[n].reservado==6,"Construtores dividem uma pilha")
	d = Arquivo.capturar(v)
	v.queue_free()
	v = await carregar(d)
	r = v.rotinas
	conferir(v.lenha.pilhas.values()[0].reservado==6,"Reserva da pilha após carregar")
	for i in 3000:
		r.atualizar(0.1)
		if v.construcao.obras.is_empty():
			break
	conferir(zerou(v) and v.construcao.obras.is_empty() and v.lenha.pilhas.is_empty(),"Pilha esgotada sem reservar em dobro")
	iniciar(v)
	d = Arquivo.capturar(v)
	d.cidades[0].obras.back().erase("entregue")
	d.cidades[0].obras.back().feito = 2.0
	v.queue_free()
	v = await carregar(d)
	r = v.rotinas
	conferir(v.construcao.obras[0].canteiro.quantidade=={madeira=5},"Save antigo desconta o consumo já feito")
	for i in 3000:
		r.atualizar(0.1)
		if v.construcao.obras.is_empty():
			break
	conferir(v.construcao.obras.is_empty() and r.estoque.madeira==0 and zerou(v),"Obra paga no save antigo termina sem cobrar outra vez")
	# As quatro grades devem voltar às mesmas condições, inclusive nas bordas.
	var antes := {}
	for x in range(-40,41):
		for z in range(-40,41):
			var id := Vector2i(x,z)
			antes[id] = [r.mapa.is_point_solid(id),r.rede.is_point_solid(id),r.emergencia.is_point_solid(id),v.tutu.mapa.is_point_solid(id)]
	var remover = iniciar(v)
	var centro := Vector2i(remover.lote.get_center().round())
	var bloqueou: bool = r.mapa.is_point_solid(centro)
	v.construcao.cancelar_obra(remover)
	conferir(bloqueou and antes.keys().all(func(id): return antes[id] == [r.mapa.is_point_solid(id),r.rede.is_point_solid(id),r.emergencia.is_point_solid(id),v.tutu.mapa.is_point_solid(id)]),"Cancelamento mantém as quatro grades")
	var grande = iniciar(v)
	grande.entregue = {madeira=35,pedra=18}
	v.construcao.cancelar_obra(grande)
	var lotes := {"madeira": [],"pedra": []}
	var posicoes := {}
	for monte in v.lenha.pilhas:
		var saldo = v.lenha.pilhas[monte]
		lotes[saldo.tipo].append(saldo.quantidade)
		posicoes[monte.position] = true
	conferir(lotes.madeira==[16,16,3] and lotes.pedra==[16,2] and posicoes.size()==5,"Cancelamento grande devolve cinco pilhas separadas")
	v.queue_free()
	await testar_canteiro()
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)

func testar_canteiro() -> void:
	var v = await ilha()
	v.rotinas.estoque = {madeira=0,pedra=0}
	var c = v.construcao
	var o = iniciar(v,"Armazém")
	var area = o.canteiro
	var madeira = area.montes.madeira
	var pedra = area.montes.pedra
	conferir(area.get_parent()==o.modelo.get_parent() and not madeira.visible and not pedra.visible,"Canteiro vazio fora do modelo")
	o.entregue = {madeira=3,pedra=1}
	c.conferir(o)
	conferir(area.quantidade==o.entregue and madeira.visible and pedra.visible and madeira.mesh==v.lenha.modelo(2) and pedra.mesh==v.lenha.modelo_pedra(1),"Entrega parcial reutiliza as malhas")
	o.entregue = o.custo.duplicate()
	c.conferir(o)
	conferir(area.quantidade=={madeira=10,pedra=4} and madeira.mesh==v.lenha.modelo(4) and pedra.mesh==v.lenha.modelo_pedra(4),"Canteiro cheio")
	conferir(v.lenha.pilhas.is_empty() and v.suprimentos.fonte(o.alvo,"madeira",4).is_empty() and v.suprimentos.fonte(o.alvo,"pedra",4).is_empty(),"Material entregue não é fonte")
	c.trabalhar(o,1.39)
	conferir(area.quantidade==o.custo,"Consumo arredonda para baixo")
	c.trabalhar(o,0.02)
	conferir(area.quantidade=={madeira=9,pedra=4},"Primeira madeira consumida antes da pedra")
	c.trabalhar(o,o.total*0.5-o.feito)
	conferir(area.quantidade=={madeira=5,pedra=2} and area.scale.y==1 and madeira.mesh==v.lenha.modelo(2) and pedra.mesh==v.lenha.modelo_pedra(2),"Meia obra mantém escala e mostra metade")
	var d = Arquivo.capturar(v)
	conferir(not d.cidades[0].obras.back().has("canteiro"),"Save guarda só os dados da obra")
	v.queue_free()
	v = await carregar(d)
	c = v.construcao
	o = c.obras[0]
	area = o.canteiro
	conferir(area.quantidade=={madeira=5,pedra=2} and area.montes.madeira.mesh==v.lenha.modelo(2) and area.montes.pedra.mesh==v.lenha.modelo_pedra(2),"Canteiro restaurado com as mesmas pilhas")
	c.cancelar_obra(o)
	await process_frame
	var devolvido := {madeira=0,pedra=0}
	for saldo in v.lenha.pilhas.values():
		devolvido[saldo.tipo] += saldo.quantidade
	conferir(not is_instance_valid(area) and devolvido=={madeira=5,pedra=2},"Cancelar devolve só o saldo visível")
	o = iniciar(v)
	area = o.canteiro
	conferir(area.get_child_count()==1 and area.montes.has("madeira"),"Casa só mostra madeira")
	o.entregue = o.custo.duplicate()
	c.conferir(o)
	c.trabalhar(o,o.total)
	await process_frame
	conferir(not is_instance_valid(area) and not is_instance_valid(o.placa) and o.modelo in c.prontos,"Prédio pronto remove placa e canteiro")
	v.queue_free()
