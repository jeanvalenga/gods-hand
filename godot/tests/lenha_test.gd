extends SceneTree

const Arquivo = preload("res://arquivo.gd")
const Saldo = preload("res://saldo.gd")
var sucesso := true

func conferir(condicao: bool, caso: String) -> void:
	print(caso, " ", condicao)
	sucesso = sucesso and condicao

func _initialize() -> void:
	testar.call_deferred()

func ilha():
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	return v

func recarregar(v):
	var arquivo := "user://teste_lenha.save"
	conferir(Arquivo.gravar(arquivo, Arquivo.capturar(v)), "Gravação")
	var dados := Arquivo.ler(arquivo)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivo))
	var nova = await ilha()
	Arquivo.restaurar(nova, dados)
	nova.rotinas.preparar_mapa()
	v.queue_free()
	return nova

func testar() -> void:
	seed(452)
	var saldo := Saldo.new("madeira",16)
	saldo.receber(7)
	conferir(saldo.reservar(1,4)==4 and saldo.reservar(2,4)==3 and saldo.reservar(3,2)==0, "Sem dupla reserva")
	conferir(saldo.retirar(2)==3 and saldo.retirar(2)==0 and saldo.reservado==4, "Retirada única")
	var v = await ilha()
	var r = v.rotinas
	var l = v.lenha
	var n = r.reservas.keys().filter(func(a): return v.arvores.usa_corpo(a))[0]
	var m = r.moradores[0]
	var rua := Vector2i.ZERO
	for id in r.celulas_rede:
		var livre := true
		for x in range(-4,5):
			for y in range(-4,5):
				if r.mapa.is_point_solid(id+Vector2i(x,y)):
					livre = false
		if livre and not v.construcao.na_praca(Vector2(id)) and Vector2(id).distance_to(r.plano(v.get_node("Deposito").position)) > 10 and Vector2(id).distance_to(r.plano(v.tutu.corpo.position)) > 6:
			rua = id
			break
	conferir(rua != Vector2i.ZERO,"Trecho livre")
	var p: Vector3 = v.solo_em(Vector3(rua.x,0,rua.y))
	n.position = p
	n.rotation.z = PI/2
	var peso = r.rede.get_point_weight_scale(rua)
	v.voos[n] = Vector3.ZERO
	l.marcar(n)
	conferir(l.caidas.is_empty(),"Ignora voo")
	v.voos.erase(n)
	v.pousar(n,p,Vector3.ZERO,false,true,true)
	conferir(l.na_rua(n) and n.position == p and r.rede.get_point_weight_scale(rua)==30,"Repouso sem teleporte e bloqueio")
	m.corpo.position = p - Vector3.BACK*3
	m.caminho = PackedVector2Array([Vector2(rua)+Vector2.DOWN*3])
	m.estado = "passear"
	m.ultimo_ponto = r.plano(m.corpo.position)
	var seguro := true
	for i in 300:
		r.andar(m,0.05)
		if Vector2i(r.plano(m.corpo.position).round()) in l.bloqueios:
			seguro = false
		if m.caminho.is_empty():
			break
	conferir(seguro and m.corpo.position.z > p.z+2.9, "Contorno local")
	m.esperar()
	m.estado = "livre"
	r.distribuir()
	conferir(m.fonte==n and r.moradores.filter(func(a):return a.fonte==n).size()==1,"Um cortador prioriza a rua")
	for i in 300:
		r.atualizar_morador(m,0.05,1)
		if m.saldo:
			break
	conferir(m.saldo != null and l.pilhas.size()==1 and l.caidas.is_empty() and is_equal_approx(peso,r.rede.get_point_weight_scale(rua)),"Corte e liberação da rede")
	if not m.saldo:
		quit(1)
		return
	v = await recarregar(v)
	m = v.rotinas.moradores[0]
	conferir(m.saldo != null and m.saldo.reservado == 4, "Reserva restaurada")
	for i in 40:
		v.rotinas.atualizar_morador(m,0.05,1)
		if m.carga:
			break
	conferir(m.carga==4 and v.lenha.pilhas.is_empty() and m.estado=="entregar","Coleta única")
	v = await recarregar(v)
	m = v.rotinas.moradores[0]
	conferir(m.carga==4 and m.estado=="entregar" and not m.caminho.is_empty(),"Viagem restaurada")
	var antes: int = v.cidade.estoque.madeira
	for i in 5000:
		v.rotinas.atualizar_morador(m,0.05,1)
		if m.carga==0:
			break
	conferir(v.cidade.estoque.madeira==antes+4 and m.carga==0,"Entrega sem duplicar")
	l = v.lenha
	v.cidade.estoque.madeira = 98
	conferir(l.entregar(17)==0 and v.cidade.estoque.madeira==100 and l.pilhas.size()==1,"Excedente no pátio")
	var pilha = l.pilhas.keys()[0]
	l.entregar(4)
	conferir(l.pilhas.size()==2 and l.pilhas[pilha].quantidade==16 and not l.na_rua(pilha), "Completa pilha e cria outra")
	var outra = l.pilhas.keys()[1]
	conferir(l.pilhas[outra].quantidade==3 and outra.mesh != pilha.mesh and v.mao.peso_da_pedra(outra,v.caixas[outra]) < v.mao.peso_da_pedra(pilha,v.caixas[pilha]),"Malha e peso")
	l.atribuir(m,pilha)
	l.cancelar(pilha)
	conferir(m.fonte==null and l.pilhas[pilha].reservado==0,"Mão interrompe reserva")
	v.segurado = pilha
	v.iniciar_queda(Vector3.ZERO)
	v.atualizar_voos(0.05)
	conferir(pilha not in v.voos and l.pilhas[pilha].quantidade==16,"Pilha inteira em repouso")
	# Ao abrir vagas, a madeira volta do pátio em viagens limitadas pela carga.
	v.cidade.estoque.madeira = 96
	m.esperar()
	m.estado = "livre"
	v.rotinas.distribuir()
	conferir(m.fonte in l.pilhas and m.saldo.reservado > 0,"Vaga reabre a coleta")
	var total := 96+19
	for i in 1000:
		v.rotinas.atualizar_morador(m,0.05,1)
		if m.viagens >= 2:
			break
	var depois: int = v.cidade.estoque.madeira + m.carga
	for s in l.pilhas.values():
		depois += s.quantidade
	conferir(depois == total and v.cidade.estoque.madeira > 96,"Conserva estoque entre pátio e depósito")
	var no_patio: int = total - v.cidade.estoque.madeira
	v.cidade.estoque.madeira = 108
	l.entregar(2)
	conferir(v.cidade.estoque.madeira==108 and l.deposito.quantidade==108, "Save antigo acima do limite")
	var grande = l.criar(p, 8)
	v.camera.position = p + Vector3(0,3,1)
	v.camera.look_at(p)
	conferir(v.escolher(p)==grande,"Pilha selecionável pela mão")
	v.construcao.selecionar("Casa")
	conferir(not v.construcao.validar_predio(p) and grande not in v.construcao.limpar,"Obra não apaga a pilha")
	v.construcao.cancelar()
	v.pousar(grande, v.get_node("Deposito").position, Vector3.ZERO)
	conferir(grande not in l.pilhas and v.cidade.estoque.madeira==108,"Entrega manual com depósito cheio")
	var soma := 0
	for s in l.pilhas.values():
		soma += s.quantidade
	conferir(soma == no_patio + 10,"Sem perda na entrega manual")
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)
