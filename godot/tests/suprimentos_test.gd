extends SceneTree

const Arquivo = preload("res://arquivo.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso," ",ok)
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
	# 4A: aqui se conta entrega e obra; quem constrói é construtor.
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
	Arquivo.restaurar(v,lido)
	return v

# Tirar uma obra é sempre pelo martelo. Sem esperar o prédio terminar de afundar.
func demolir(v, o: Dictionary) -> void:
	var d = v.construcao.demolicao
	d.demolir({predio=o.modelo, obra=o})
	d.terminar(d.afundando.duplicate())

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
	demolir(v,o)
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
	d.cidades[0].obras.back().erase("total")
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
	demolir(v,remover)
	conferir(bloqueou and antes.keys().all(func(id): return antes[id] == [r.mapa.is_point_solid(id),r.rede.is_point_solid(id),r.emergencia.is_point_solid(id),v.tutu.mapa.is_point_solid(id)]),"Cancelamento mantém as quatro grades")
	var grande = iniciar(v)
	grande.entregue = {madeira=35,pedra=18}
	demolir(v,grande)
	var lotes := {"madeira": [],"pedra": []}
	var posicoes := {}
	for monte in v.lenha.pilhas:
		var saldo = v.lenha.pilhas[monte]
		lotes[saldo.tipo].append(saldo.quantidade)
		posicoes[monte.position] = true
	conferir(lotes.madeira==[16,16,3] and lotes.pedra==[16,2] and posicoes.size()==5,"Cancelamento grande devolve cinco pilhas separadas")
	v.queue_free()
	await testar_canteiro()
	await testar_estagios()
	await testar_mao()
	await testar_mira()
	await testar_mira_de_outro()
	await testar_esgotada()
	await testar_copiar_obra()
	await testar_laje()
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
	c.trabalhar(o,o.total/10.0-0.01)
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
	demolir(v,o)
	await process_frame
	var devolvido := {madeira=0,pedra=0}
	for saldo in v.lenha.pilhas.values():
		devolvido[saldo.tipo] += saldo.quantidade
	conferir(not is_instance_valid(area) and devolvido=={madeira=8,pedra=3},"Demolir meia obra devolve o saldo visível e 75% do que já foi usado")
	o = iniciar(v)
	area = o.canteiro
	conferir(area.montes.size()==1 and area.montes.has("madeira"),"Casa só mostra madeira")
	o.entregue = o.custo.duplicate()
	c.conferir(o)
	c.trabalhar(o,o.total)
	await process_frame
	conferir(not is_instance_valid(area) and not is_instance_valid(o.placa) and o.modelo in c.prontos,"Prédio pronto remove placa e canteiro")
	v.queue_free()

# 2.2.5 · Estágios visuais: corte de altura, laje, andaime e nome na placa.
func corte_esperado(o, ficha, progresso: float) -> float:
	var area = o.canteiro
	return o.modelo.global_position.y + area.base + (area.topo - area.base) * ficha.altura(progresso)

func cortado(o) -> bool:
	var area = o.canteiro
	if area.partes.is_empty():
		return false
	for parte in area.partes:
		if not is_equal_approx(parte.get_instance_shader_parameter("corte"), area.corte):
			return false
		for i in parte.mesh.get_surface_count():
			var m = parte.get_surface_override_material(i)
			if not m is ShaderMaterial or m.shader != preload("res://obra_corte.gdshader"):
				return false
	return true

func testar_estagios() -> void:
	const Catalogo = preload("res://catalogo.gd")
	var v = await ilha()
	v.rotinas.estoque = {madeira=0,pedra=0}
	var c = v.construcao
	var o = iniciar(v)
	var ficha = c.fichas[o.tipo]
	var area = o.canteiro
	var aviso: Label = o.placa.get_node("FaltaMadeira")
	conferir(o.modelo.scale.is_equal_approx(Vector3.ONE * ficha.escala) and cortado(o) and area.laje.visible and not area.andaime.visible,"Obra nova na escala do catálogo, cortada no chão e com laje")
	conferir(absf(area.corte - corte_esperado(o,ficha,0)) < 0.01 and area.topo - area.base > 3.5 * ficha.escala,"Nada do prédio aparece acima do chão em 0%")
	conferir(aviso.visible and aviso.text == tr("OBRA_CONTADOR") % [0,o.custo.madeira,0,o.custo.pedra],"Sem material a placa mostra o que falta")
	var outra = iniciar(v)
	conferir(outra.modelo.find_children("*","MeshInstance3D",true,false)[0].get_surface_override_material(0) == area.partes[0].get_surface_override_material(0),"Material de corte compartilhado entre obras")
	conferir(outra.canteiro.andaime.get_child_count() == 4 and area.laje.get_parent() == area and area.laje.get_child_count() == 0,"Andaime e laje sem física, dentro do canteiro")
	demolir(v,outra)
	o.entregue = o.custo.duplicate()
	c.conferir(o)
	var esperado := [[0.0, Catalogo.FUNDACAO, 0.0], [0.2, Catalogo.PAREDES, 0.08], [0.5, Catalogo.PAREDES, 0.33], [0.8, Catalogo.ACABAMENTO, 0.58]]
	for caso in esperado:
		c.trabalhar(o, caso[0] * o.total - o.feito)
		var e = Catalogo.Ficha.estagio(o.feito / o.total)
		var altura: float = (area.corte - o.modelo.global_position.y - area.base) / (area.topo - area.base)
		conferir(e == caso[1] and area.estagio == caso[1] and absf(altura - caso[2]) < 0.01 and cortado(o) and o.modelo.scale.is_equal_approx(Vector3.ONE * ficha.escala)
				and area.andaime.visible == (caso[1] != Catalogo.FUNDACAO) and area.laje.visible
				and aviso.visible and aviso.text == tr(Catalogo.NOME_DO_ESTAGIO[caso[1]]),"Estágio em %d%%" % roundi(caso[0] * 100))
	c.trabalhar(o, 0.5 * o.total - o.feito)
	aviso.text = "sem refazer"
	c.trabalhar(o, 0.01)
	conferir(aviso.text == "sem refazer","Aviso não é refeito dentro do mesmo estágio")
	c.trabalhar(o, 0.8 * o.total - o.feito)
	conferir(aviso.text == tr("OBRA_ACABAMENTO"),"Aviso refeito ao mudar de estágio")
	c.trabalhar(o, 0.5 * o.total - o.feito)
	conferir(area.estagio == Catalogo.PAREDES and aviso.text == tr("OBRA_PAREDES"),"Volta de estágio (só em teste) também atualiza")
	var d = Arquivo.capturar(v)
	conferir(not d.cidades[0].obras.back().has("estagio") and not d.cidades[0].obras.back().has("aviso"),"Save sem campo novo")
	# Save de antes da 2.2.5: a obra subia achatada e a escala ia junto no transform.
	var antigo: Dictionary = d.duplicate(true)
	var t: Transform3D = antigo.cidades[0].obras.back().transform
	t.basis = t.basis.scaled_local(Vector3(1, 0.35, 1))
	antigo.cidades[0].obras.back().transform = t
	v.queue_free()
	v = await carregar(d)
	c = v.construcao
	o = c.obras[0]
	area = o.canteiro
	conferir(area.estagio == Catalogo.PAREDES and cortado(o) and absf(area.corte - corte_esperado(o,ficha,0.5)) < 0.01 and area.andaime.visible
			and o.placa.get_node("FaltaMadeira").text == tr("OBRA_PAREDES"),"Save no meio volta em Paredes com o mesmo corte")
	v.queue_free()
	v = await carregar(antigo)
	c = v.construcao
	o = c.obras[0]
	area = o.canteiro
	conferir(o.modelo.scale.is_equal_approx(Vector3.ONE * ficha.escala) and is_equal_approx(o.modelo.rotation.y, t.basis.get_euler().y) and area.estagio == Catalogo.PAREDES and cortado(o),"Save com a obra achatada (antes da 2.2.5) volta na escala do catálogo no estágio certo")
	var partes: Array = area.partes.duplicate()
	c.trabalhar(o, o.total - o.feito)
	await process_frame
	var original := true
	for parte in partes:
		for i in parte.mesh.get_surface_count():
			original = original and parte.get_surface_override_material(i) == null and parte.get_active_material(i) is StandardMaterial3D
	conferir(not is_instance_valid(area) and original and o.modelo.scale.is_equal_approx(Vector3.ONE * ficha.escala) and o.modelo in c.prontos,"Concluir tira laje, andaime e material de corte")
	o = iniciar(v,"Armazém")
	area = o.canteiro
	conferir(area.andaime.get_child_count() == 6,"Prédio comprido ganha seis postes")
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total * 0.5)
	var laje = area.laje
	demolir(v,o)
	await process_frame
	conferir(not is_instance_valid(area) and not is_instance_valid(laje) and not is_instance_valid(o.modelo) and not is_instance_valid(o.placa),"Cancelar remove modelo, laje, andaime e placa")
	v.queue_free()

func segurar(v, n: Node3D) -> void:
	v.lenha.cancelar(n)
	v.segurado = n
	v.origem = n.position
	v.pose_original = n.transform
	v.na_mao = true
	v.historico.clear()

func fora_do_lote(v, o: Dictionary, n: Node3D) -> bool:
	var p: Vector2 = v.rotinas.plano(n.position)
	return not o.lote.has_point(p) and o.lote.grow(4.0).has_point(p)

func clicar_em(v, alvo: Vector3) -> void:
	v.alvo = alvo
	v.distancia = 12
	v.atualizar_camera()
	var evento := InputEventMouseButton.new()
	evento.position = v.camera.unproject_position(alvo)
	evento.button_index = MOUSE_BUTTON_LEFT
	for pressionado in [true,false]:
		evento.pressed = pressionado
		v.mouse(evento)

func testar_mao() -> void:
	var v = await ilha()
	var r = v.rotinas
	r.estoque = {madeira=0,pedra=0}
	var o = iniciar(v,"Armazém")
	var arvore = r.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb"))[0]
	var pedra = r.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb"))[0]
	segurar(v,arvore)
	v.largar(o.alvo)
	conferir(v.mao_vazia() and arvore not in r.reservas and o.entregue.madeira==4 and o.canteiro.quantidade.madeira==4,"Árvore abastece a obra sem passar pelo depósito")
	segurar(v,pedra)
	v.largar(o.alvo)
	conferir(v.mao_vazia() and pedra not in r.reservas and o.entregue.pedra==3,"Pedra entrega três unidades")
	var pedras = v.lenha.criar(v.origem,1,false,"pedra")
	segurar(v,pedras)
	v.largar(o.alvo)
	conferir(v.mao_vazia() and pedras not in v.lenha.pilhas and o.entregue.pedra==4,"Pilha consumida some da mão e das fontes")
	var outra = r.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb"))[0]
	segurar(v,outra)
	v.largar(o.alvo)
	segurar(v,r.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb"))[0])
	v.largar(o.alvo)
	var ao_lado = v.lenha.pilhas.keys().filter(func(p): return v.lenha.pilhas[p].tipo == "madeira")
	conferir(o.entregue==o.custo and o.aviso==0 and v.mao_vazia() and ao_lado.size()==1 and v.lenha.pilhas[ao_lado[0]].quantidade==2 and fora_do_lote(v,o,ao_lado[0]) and r.estoque.madeira==0,"Última árvore abastece a fundação e a sobra vira pilha ao lado (item 9)")
	# Árvore sobre obra que não precisa de mais madeira vira pilha inteira ao lado, junto da sobra.
	var mais = r.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb"))[0]
	var rende_mais: int = v.lenha.rendimento(mais)
	segurar(v,mais)
	v.largar(o.alvo)
	conferir(v.mao_vazia() and mais not in r.reservas and o.entregue==o.custo and v.lenha.pilhas[ao_lado[0]].quantidade==2+rende_mais and v.lenha.pilhas.size()==1,"Árvore em obra já abastecida vira pilha ao lado (junta com a sobra)")
	v.lenha.pilhas[ao_lado[0]].quantidade = 2
	v.lenha.atualizar(ao_lado[0])
	var d = Arquivo.capturar(v)
	v.queue_free()
	v = await carregar(d)
	o = v.construcao.obras[0]
	conferir(o.entregue==o.custo and v.lenha.pilhas.size()==1 and v.lenha.pilhas.values()[0].quantidade==2,"Recarga preserva sobra e canteiro")
	v.queue_free()

	v = await ilha()
	r = v.rotinas
	r.estoque = {madeira=4,pedra=0}
	for n in r.reservas:
		r.reservas[n] = 0
	o = iniciar(v)
	livres(v)
	r.atualizar(0.3)
	var pilha = v.lenha.criar(v.solo_em(r.posto_de_obra(o,0)),7)
	v.vista(1)
	clicar_em(v,pilha.to_global(pilha.mesh.get_aabb().get_center()))
	conferir(v.segurado==pilha and v.na_mao,"Primeiro clique pega a pilha inteira")
	clicar_em(v,o.alvo)
	conferir(v.lenha.deposito.reservado==0 and o.entregue.madeira==o.custo.madeira and v.mao_vazia() and v.lenha.pilhas[pilha].quantidade==7-o.custo.madeira and fora_do_lote(v,o,pilha),"Mão passa à frente do frete só reservado e o excedente fica ao lado (itens 9 e 12)")
	conferir(not r.moradores.any(func(m): return m.obra == o and not m.frete.is_empty()),"Frete cancelado devolve a reserva")
	v.segurado = null
	v.na_mao = false
	var o2 = iniciar(v)
	for i in 1600:
		r.atualizar(0.1)
		if r.moradores.any(func(m):return m.obra == o2 and m.frete.get("retirado",false)):
			break
	var em_viagem := 0
	for m in r.moradores:
		if m.obra == o2 and m.frete.get("retirado",false):
			em_viagem += m.frete.qtd
	var tronco = r.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb"))[0]
	var rende: int = v.lenha.rendimento(tronco)
	segurar(v,tronco)
	v.largar(o2.alvo)
	var cabe: int = mini(rende, o2.custo.madeira - em_viagem)
	conferir(em_viagem > 0 and o2.entregue.madeira==cabe and v.mao_vazia() and (rende == cabe or v.lenha.pilhas.keys().any(func(p): return v.lenha.pilhas[p].quantidade==rende-cabe and fora_do_lote(v,o2,p))),"Árvore inteira entrega e carga em trânsito também conta")
	if v.segurado:
		v.largar_deitada()
	r.estoque = {madeira=r.estoque.madeira+6,pedra=0}
	for i in 2400:
		r.atualizar(0.1)
		if v.construcao.obras.is_empty():
			break
	conferir(o.entregue==o.custo and v.construcao.obras.is_empty() and zerou(v),"Equipe conclui sem duplicar a entrega manual")
	var nova = iniciar(v)
	var errada = v.lenha.criar(nova.alvo,2,false,"pedra")
	segurar(v,errada)
	v.largar(nova.alvo)
	conferir(v.mao_vazia() and v.lenha.pilhas[errada].quantidade==2 and nova.entregue.pedra==0 and fora_do_lote(v,nova,errada),"Casa recusa pilha de pedra, que cai ao lado sem consumir (item 10)")
	var rocha = r.reservas.keys().filter(func(n): return n.scene_file_path.ends_with("/pedra.glb"))[0]
	segurar(v,rocha)
	v.largar(nova.alvo)
	conferir(v.mao_vazia() and rocha in r.reservas and nova.entregue.pedra==0 and fora_do_lote(v,nova,rocha),"Pedra em casa cai inteira ao lado, sem entrar (item 10)")
	pilha = v.lenha.criar(v.solo_em(nova.alvo+Vector3.RIGHT*8),3)
	segurar(v,pilha)
	v.historico.clear()
	v.amostrar(nova.alvo+Vector3.RIGHT*5)
	v.largar(nova.alvo)
	conferir(pilha in v.voos and nova.entregue.madeira==0,"Arremesso sobre obra continua sendo arremesso")
	v.queue_free()

# Item 15 (Rodada D): com a mão vazia, clicar numa obra copia o tipo e a rotação; a cópia começa do zero.
func testar_copiar_obra() -> void:
	var v = await ilha()
	var c = v.construcao
	c.selecionar("Armazém")
	c.girar(1)
	c.girar(1)
	var o := {}
	for x in range(-30,31,6):
		for z in range(-30,31,6):
			if o.is_empty():
				var p = v.solo_em(Vector3(x,0,z))
				c.atualizar(p)
				if c.local_livre:
					c.confirmar()
					o = c.obras.back()
	c.cancelar()
	o.entregue.madeira = 5
	c.conferir(o)
	var giro: float = o.modelo.rotation.y
	conferir(c.copiar(o.alvo) and c.tipo == "Armazém" and is_equal_approx(c.angulo, giro),"Clicar na obra copia tipo e rotação")
	c.copiando = false
	c.pendente = false
	c.botao = 0
	var nova := {}
	for x in range(-30,31,6):
		for z in range(-30,31,6):
			if nova.is_empty():
				var p = v.solo_em(Vector3(x,0,z))
				c.atualizar(p)
				if c.local_livre:
					c.confirmar()
					nova = c.obras.back()
	conferir(not nova.is_empty() and nova != o and nova.tipo == "Armazém" and is_equal_approx(nova.modelo.rotation.y, giro) and nova.entregue.madeira == 0 and nova.entregue.pedra == 0,"Cópia da obra começa do zero, na mesma rotação")
	c.cancelar()
	# Com a mão segurando material, clicar na obra continua sendo entrega (não copia).
	var pilha = v.lenha.criar(v.solo_em(o.alvo + Vector3.RIGHT * 9),2)
	segurar(v,pilha)
	v.largar(o.alvo)
	conferir(c.tipo == "" and o.entregue.madeira == 7,"Com material na mão, a obra recebe em vez de copiar")
	# Item 4 (Rodada D): a placa só aparece com a mão em cima da obra.
	v.alvo = o.alvo
	v.distancia = 20
	v.atualizar_camera()
	c.posicionar_barras(null)
	var sem_mao: bool = not o.placa.visible
	c.posicionar_barras(v.solo_em(o.alvo + Vector3(20,0,0)))
	var longe: bool = not o.placa.visible
	c.posicionar_barras(o.alvo)
	conferir(sem_mao and longe and o.placa.visible,"Placa da obra só com a mão em cima")
	# Item 18 (Rodada D): até 3 construtores nos prédios de agora; cada um a mais rende menos.
	var r = v.rotinas
	var fichas_ok: bool = ["Casa","Santuário","Totem","Armazém"].all(func(t): return c.fichas[t].construtores == 3)
	var ritmos := []
	for n in [1,2,3]:
		for i in r.moradores.size():
			var m = r.moradores[i]
			m.esperar()
			if i < n:
				m.obra = o
				m.estado = "construir"
		r.relogio += 0.1
		ritmos.append(r.ritmo_da_equipe(o) * n)
	for m in r.moradores:
		m.esperar()
	conferir(fichas_ok and is_equal_approx(ritmos[0],1.0) and is_equal_approx(ritmos[1],1.8) and is_equal_approx(ritmos[2],2.4),"Limite de 3 construtores e ganho menor a cada um (1; 1,8; 2,4)")
	o.entregue = o.custo.duplicate()
	c.conferir(o)
	livres(v)
	for i in 3000:
		r.atualizar(0.1)
		if o not in c.obras:
			break
		var equipe: int = r.moradores.filter(func(m): return m.obra == o).size()
		if equipe > 3:
			conferir(false,"Equipe passou de 3")
			break
	conferir(o not in c.obras,"Obra termina com a equipe limitada")
	v.queue_free()

# Pontos com grama embaixo da laje (uma grade de 7 por 7).
func grama_na_laje(v, planta: Transform3D) -> int:
	var total := 0
	for x in range(-3, 4):
		for z in range(-3, 4):
			var p := planta * Vector3(x / 6.0, 0, z / 6.0)
			total += int(v.paisagem.tem_grama(Vector2(p.x, p.z)))
	return total

func testar_laje() -> void:
	var v = await ilha()
	var c = v.construcao
	c.selecionar("Armazém")
	c.atualizar(v.solo_em(Vector3(-32,0,-3)))
	conferir(c.local_livre,"Lote inclinado do armazém disponível")
	if not c.local_livre:
		v.queue_free()
		return
	# Item 13: o lote em declive é aplainado ao confirmar (leve) ou só cortado (médio, com base de pedra).
	var aplainou: bool = not c.corte_pendente.is_empty() and not c.corte_pendente.medio
	var lote: Transform3D = c.molde.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * 6), Vector3.ZERO)
	var antes := grama_na_laje(v, lote)
	c.confirmar()
	var o = c.obras.back()
	var laje: MeshInstance3D = o.canteiro.laje
	var planta := laje.global_transform
	var alturas: Array[float] = []
	for p in [Vector3.ZERO,Vector3(-0.5,0,-0.5),Vector3(-0.5,0,0.5),Vector3(0.5,0,-0.5),Vector3(0.5,0,0.5)]:
		alturas.append(v.solo_em(planta*p).y)
	var topo := laje.global_position.y + laje.scale.y*0.5
	var fundo := laje.global_position.y - laje.scale.y*0.5
	var inclinado_ou_plano: bool = alturas.max()-alturas.min()<0.06 if aplainou else alturas.max()-alturas.min()>0.2
	conferir(inclinado_ou_plano and absf(o.modelo.rotation.y)>0.01 and is_equal_approx(topo,alturas.max()+0.08) and is_equal_approx(fundo,alturas.min()-0.10),"Laje girada cobre o declive nos cantos e centro")
	conferir(antes>40 and grama_na_laje(v,planta)==0,"Confirmar tira a grama da planta do armazém")
	demolir(v,o)
	await process_frame
	conferir(grama_na_laje(v,planta)==0,"Demolir mantém a área limpa")
	v.queue_free()

func soltar_com_clique(v, n: Node3D, solo: Vector3, cursor: Vector2) -> void:
	segurar(v, n)
	v.origem = solo
	v.clique = Vector2(-99, -99)
	v.mouse(evento_do_mouse(cursor, true, true))
	for i in 60:
		v._physics_process(1.0 / 60)
	for apertado in [true, false]:
		v.mouse(evento_do_mouse(cursor, apertado))
		for i in 3:
			v._physics_process(1.0 / 60)

func evento_do_mouse(ponto: Vector2, apertado: bool, so_mexer := false) -> InputEventMouse:
	var e: InputEventMouse = InputEventMouseMotion.new() if so_mexer else InputEventMouseButton.new()
	e.position = ponto
	if not so_mexer:
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = apertado
	return e

# Jean, 26 dez: com a câmera inclinada, a árvore na mão aparece em cima da fundação com o cursor ainda na grama da
# frente. Caía ao lado da obra. Vale igual pra pedra e pra pilha.
func testar_mira() -> void:
	for caso in ["arvore", "pedra", "pilha"]:
		var v = await ilha()
		v.ciclo.hora = 1100.0
		var o = iniciar(v, "Armazém" if caso == "pedra" else "Casa")
		var r = v.rotinas
		v.alvo = o.alvo
		v.distancia = 25.0
		v.inclinacao = 0.6
		v.atualizar_camera()
		var frente: float = o.lote.size.y * 0.5 + 0.7
		var solo: Vector3 = v.solo_em(o.alvo + Vector3(0, 0, frente).rotated(Vector3.UP, v.giro))
		var n: Node3D
		if caso == "pilha":
			n = v.lenha.criar(v.solo_em(o.alvo + Vector3(14, 0, 0)), 4)
		else:
			n = r.reservas.keys().filter(func(q): return q.scene_file_path.ends_with("/pedra.glb") == (caso == "pedra") and not v.pesada_demais(q))[0]
		soltar_com_clique(v, n, solo, v.camera.unproject_position(solo))
		var ganho: int = o.entregue.pedra if caso == "pedra" else o.entregue.madeira
		conferir(not o.lote.has_point(r.plano(solo)) and ganho == (3 if caso == "pedra" else 4) and v.mao_vazia(), "Solta com o desenho em cima da fundação entrega (%s: %d)" % [caso, ganho])
		v.queue_free()
		await process_frame
	# Longe da obra, no cursor e no desenho, continua sendo soltar no chão.
	var v = await ilha()
	v.ciclo.hora = 1100.0
	var o = iniciar(v)
	v.alvo = o.alvo
	v.distancia = 25.0
	v.inclinacao = 0.6
	v.atualizar_camera()
	var longe: Vector3 = v.solo_em(o.alvo + Vector3(0, 0, 7).rotated(Vector3.UP, v.giro))
	var n: Node3D = v.rotinas.reservas.keys().filter(func(q): return not q.scene_file_path.ends_with("/pedra.glb"))[0]
	soltar_com_clique(v, n, longe, v.camera.unproject_position(longe))
	conferir(o.entregue.madeira == 0 and n in v.rotinas.reservas and v.mao_vazia(), "Fora da obra a árvore só cai no chão")
	v.queue_free()

# Revisão separada, 26 dez: a obra de trás não rouba o que foi solto num armazém, no Tutu ou longe dela.
func testar_mira_de_outro() -> void:
	for caso in ["armazém", "tutu", "longe"]:
		var v = await ilha()
		v.ciclo.hora = 1100.0
		var r = v.rotinas
		var o = iniciar(v)
		v.distancia = 25.0
		v.giro = 0.0
		v.inclinacao = 0.35 if caso == "tutu" else 0.6
		var solo: Vector3 = v.solo_em(o.alvo + Vector3(0, 0, o.lote.size.y * 0.5 + (0.7 if caso == "tutu" else 3.0)))
		var n: Node3D = r.reservas.keys().filter(func(q): return not q.scene_file_path.ends_with("/pedra.glb"))[0]
		var antes: int = r.estoque.madeira
		if caso == "armazém":
			solo = v.armazens.inicial.position
			# A obra do outro lado do armazém, na linha da câmera.
			var atras := Vector2(solo.x, solo.z - 7.0)
			o.lote = Rect2(atras - o.lote.size * 0.5, o.lote.size)
			o.alvo = Vector3(atras.x, solo.y, atras.y)
		elif caso == "tutu":
			v.tutu.espera = 9999.0
			v.tutu.corpo.position = solo
		v.alvo = solo
		v.atualizar_camera()
		segurar(v, n)
		v.clique = Vector2(-99, -99)
		v.mao.anterior = n
		# O objeto desenhado alto o bastante pra cobrir a obra de trás na tela.
		var raio: Vector3 = v.camera.global_position.direction_to(o.alvo)
		n.position = v.camera.global_position + raio * v.camera.global_position.distance_to(o.alvo) * 0.85
		conferir(v.suprimentos.obra_na_mira(n, r.plano(solo)) == null, "Obra atrás não pega o que foi solto em outro lugar (%s)" % caso)
		if caso == "armazém":
			v.largar(solo)
			for i in 200:
				if v.voos.is_empty():
					break
				v.atualizar_voos(1.0 / 60)
				await physics_frame
			conferir(r.estoque.madeira == antes + 4 and o.entregue.madeira == 0, "E o armazém recebe as quatro")
		v.queue_free()
		await process_frame

# Jean, 26 dez: a árvore cortada até o fim ficava de pé, com cara de inteira e sem madeira. Agora ela cai e some, e a
# pedra afunda. Nos saves de antes, as que tinham ficado não voltam.
func testar_esgotada() -> void:
	var v = await ilha()
	var r = v.rotinas
	v.cidade.estoque.madeira = 0
	v.cidade.estoque.pedra = 0
	for pedra in [false, true]:
		var n: Node3D = r.reservas.keys().filter(func(q): return q.scene_file_path.ends_with("/pedra.glb") == pedra)[0]
		var m = r.moradores[int(pedra)]
		r.reservas[n] = 2
		m.esperar()
		m.tipo = "pedra" if pedra else "madeira"
		m.fonte = n
		m.meta_corte = 4
		m.alvo = n.position
		m.depois_de_sair = {}
		m.estado = "trabalhar"
		m.tempo = 0.0
		for i in 600:
			r.atualizar_morador(m, 0.1, 0.0)
			if n not in r.reservas:
				break
		conferir(n not in r.reservas and n not in v.caixas and m.fonte == null and m.carga == 2, "%s que acabou sai do jogo na hora, e o aldeão leva o que tirou" % ("Pedra" if pedra else "Árvore"))
		for i in 400:
			await process_frame
			if not is_instance_valid(n):
				break
		conferir(not is_instance_valid(n), "E some da tela")
	# Save de antes: uma árvore e uma pedra esgotadas de pé, uma pela metade.
	var fontes: Array = r.reservas.keys()
	var arvores := fontes.filter(func(q): return not q.scene_file_path.ends_with("/pedra.glb"))
	var pedras := fontes.filter(func(q): return q.scene_file_path.ends_with("/pedra.glb"))
	r.reservas[arvores[0]] = 0
	r.reservas[pedras[0]] = 0
	r.reservas[arvores[1]] = 5
	var d = Arquivo.capturar(v)
	v.queue_free()
	v = await carregar(d)
	conferir(v.rotinas.reservas.size() == fontes.size() - 2 and not v.rotinas.reservas.values().has(0) and v.rotinas.reservas.values().has(5), "Save de antes abre sem as esgotadas, e a cortada pela metade continua")
	v.queue_free()
