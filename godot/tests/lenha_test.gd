extends SceneTree

const Pronta = preload("res://vila_pronta.gd")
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
	Pronta.restaurar(nova, dados)
	nova.rotinas.preparar_mapa()
	v.queue_free()
	return nova

func testar() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	seed(452)
	var saldo := Saldo.new("madeira",16)
	saldo.receber(7)
	conferir(saldo.reservar(1,4)==4 and saldo.reservar(2,4)==3 and saldo.reservar(3,2)==0, "Sem dupla reserva")
	conferir(saldo.retirar(2)==3 and saldo.retirar(2)==0 and saldo.reservado==4, "Retirada única")
	var v = await ilha()
	var r = v.rotinas
	var l = v.lenha
	var n = r.reservas.keys().filter(func(a): return v.arvores.usa_corpo(a))[0]
	var inteira: int = r.reservas[n]
	var m = r.moradores[0]
	var feita: Dictionary = Pronta.rua(v)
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
	# Item 24: recém-caída é só obstáculo; vira serviço depois de um tempo no chão.
	conferir(not r.moradores.any(func(a): return a.fonte==n),"Árvore recém-caída não vira tarefa na hora")
	r.relogio += r.CAIDA_VIRA_SERVICO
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
	conferir(m.carga==4 and v.lenha.pilhas.values().map(func(s): return s.quantidade) == [inteira-4] and m.estado=="entregar","O tronco vira pilha inteira; ele leva 4 e o resto espera (%d)" % inteira)
	var resto = v.lenha.pilhas.keys()[0]
	v.lenha.pilhas[resto].quantidade = 0
	v.lenha.atualizar(resto)
	v = await recarregar(v)
	m = v.rotinas.moradores[0]
	conferir(m.carga==4 and m.estado=="entregar" and not m.caminho.is_empty(),"Viagem restaurada")
	var antes: int = Pronta.estoque(v).madeira
	for i in 5000:
		v.rotinas.atualizar_morador(m,0.05,1)
		if m.carga==0:
			break
	conferir(Pronta.estoque(v).madeira==antes+4 and m.carga==0,"Entrega sem duplicar")
	l = v.lenha
	Pronta.estoque(v).madeira = 98
	conferir(l.entregar(17, Pronta.armazem(v))==0 and Pronta.estoque(v).madeira==100 and l.pilhas.size()==1,"Excedente no pátio")
	var pilha = l.pilhas.keys()[0]
	l.entregar(4, Pronta.armazem(v))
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
	Pronta.estoque(v).madeira = 96
	m.esperar()
	m.estado = "livre"
	v.rotinas.distribuir()
	conferir(m.fonte in l.pilhas and m.saldo.reservado > 0,"Vaga reabre a coleta")
	var total := 96+19
	for i in 1000:
		v.rotinas.atualizar_morador(m,0.05,1)
		if m.viagens >= 2:
			break
	var depois: int = Pronta.estoque(v).madeira + m.carga
	for s in l.pilhas.values():
		depois += s.quantidade
	conferir(depois == total and Pronta.estoque(v).madeira > 96,"Conserva estoque entre pátio e depósito")
	var no_patio: int = total - Pronta.estoque(v).madeira
	Pronta.estoque(v).madeira = 108
	l.entregar(2, Pronta.armazem(v))
	conferir(Pronta.estoque(v).madeira==108, "Save antigo acima do limite")
	var grande = l.criar(p, 8)
	v.camera.position = p + Vector3(0,3,1)
	v.camera.look_at(p)
	conferir(v.escolher(p)==grande,"Pilha selecionável pela mão")
	v.construcao.selecionar("Casa")
	# Sem o ímã da rua (Jean, 22 dez), que tiraria o molde de cima da pilha.
	v.construcao.sem_ima = true
	conferir(not v.construcao.validar_predio(p) and grande not in v.construcao.limpar,"Obra não apaga a pilha")
	v.construcao.sem_ima = false
	v.construcao.cancelar()
	v.pousar(grande, v.get_node("Deposito").position, Vector3.ZERO)
	conferir(grande not in l.pilhas and Pronta.estoque(v).madeira==108,"Entrega manual com depósito cheio")
	var soma := 0
	for s in l.pilhas.values():
		soma += s.quantidade
	conferir(soma == no_patio + 10,"Sem perda na entrega manual")
	testar_cota(await ilha(),p)
	await testar_save_corte()
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)

# Várias rodadas seguidas sem andar: até quem está a caminho ocupa uma vaga.
func testar_cota(v, rua: Vector3) -> void:
	var r = v.rotinas
	var l = v.lenha
	var casa = v.construcao.casas_em_ordem()[0]
	v.mata.frutas.clear()
	for i in range(r.moradores.size(),300):
		r.nascer(casa)
	for m in r.moradores:
		v.oficios.dar(m, "lenhador" if r.moradores.find(m) < 30 else "")
		m.estado = "livre"
		m.corpo.position = rua
	# 4A: sem pedra no mapa, para os livres não entrarem na conta da madeira.
	for n in r.reservas:
		if n.scene_file_path.ends_with("/pedra.glb"):
			r.reservas[n] = 0
	# Aumentar só a capacidade desta rodada para isolar o teto de trabalhadores.
	v.armazens.saldo(Pronta.armazem(v), "madeira").limite = 500
	for i in 14:
		r.distribuir()
	var ativos = r.moradores.filter(func(m): return m.fonte != null)
	conferir(ativos.filter(func(m): return m.oficio=="lenhador").size()==30 and ativos.filter(func(m): return m.oficio=="" and m.tipo=="madeira").size()<=1,"300 moradores: os 30 lenhadores cortam, e no máximo um livre")
	if ativos.is_empty():
		return
	var primeiro = ativos[0]
	var fonte = primeiro.fonte
	primeiro.caminho.clear()
	primeiro.estado = "trabalhar"
	primeiro.tempo = 0
	r.atualizar_morador(primeiro,0.1,1)
	var restante: int = r.reservas[fonte]
	conferir(primeiro.carga==1,"Corte em andamento")
	v.armazens.saldo(Pronta.armazem(v), "madeira").limite = 100
	Pronta.estoque(r.vila).madeira = 100
	for m in ativos:
		r.atualizar_morador(m,0.1,1)
	r.distribuir()
	conferir(r.moradores.all(func(m): return m.fonte==null) and primeiro.carga==1 and r.reservas[fonte]==restante,"Lotação interrompe viagem e corte sem perder a carga")
	# Daqui em diante todos lenhadores: os 30 primeiros ainda estão na pausa de quem largou a tarefa.
	for m in r.moradores:
		v.oficios.dar(m, "lenhador")
	# Mesmo cheio, troncos na rua passam à frente de todos os demais.
	var arvores = r.reservas.keys().filter(func(n): return v.arvores.usa_corpo(n))
	var campo := Vector3.INF
	for a in arvores:
		if a.position.distance_to(rua) < 60 and v.construcao.lugar_de_arvore(r.plano(a.position)) and not r.calcular_rota(rua,a.position,"buscar",1.0).is_empty():
			campo = a.position
			break
	conferir(campo.is_finite(), "Campo acessível")
	if not campo.is_finite():
		return
	for i in 35:
		var n = arvores[i]
		n.position = rua if i==34 else campo
		n.rotation.z = PI/2
		l.marcar(n)
	r.relogio += r.CAIDA_VIRA_SERVICO
	# Itens 5 e 24 (Rodada D): com tudo cheio, tronco caído (até na rua) é só obstáculo; ninguém busca.
	for i in 12:
		r.distribuir()
	conferir(r.moradores.all(func(m): return m.fonte == null), "Cheio, ninguém busca tronco caído")
	# Abriu espaço: o tronco da rua vai primeiro, e só caídas enquanto houver.
	Pronta.estoque(r.vila).madeira = 0
	r.distribuir()
	conferir(r.moradores.any(func(m): return m.fonte==arvores[34]), "Rua atendida no primeiro grupo")
	for i in 12:
		r.distribuir()
	ativos = r.moradores.filter(func(m): return m.fonte != null)
	conferir(ativos.size() > 1 and ativos.all(func(m): return m.fonte in l.caidas) and ativos.map(func(m): return mini(l.CARGA, l.rendimento(m.fonte))).reduce(func(a,b): return a+b) <= 100,"Com espaço, caídas primeiro até o espaço ou o limite")
	Pronta.estoque(r.vila).madeira = 100
	for m in r.moradores:
		m.esperar()
		m.estado = "livre"
		m.corpo.position = rua
	for n in l.caidas.keys():
		l.liberar(n)
		n.rotation.z = 0
	Pronta.estoque(r.vila).madeira = 98
	r.distribuir()
	ativos = r.moradores.filter(func(m): return m.fonte != null)
	conferir(ativos.size()==1 and ativos[0].meta_corte==1, "Duas vagas menos uma madeira a caminho")

func testar_save_corte() -> void:
	var v = await ilha()
	# Só três vagas. Restaurar uma meta padrão de quatro também seria um erro.
	Pronta.estoque(v).madeira = 97
	var m = v.rotinas.moradores[0]
	v.oficios.dar(m, "lenhador")
	m.estado = "em_casa"
	m.corpo.position = m.casa.global_position
	m.corpo.hide()
	m.sem_tarefa = true
	v.rotinas.distribuir()
	conferir(m.fonte != null and m.meta_corte == 3, "Reserva de corte parcial")
	if not m.fonte:
		return
	var origem: Vector3 = m.fonte.position
	var inicial: int = v.rotinas.reservas[m.fonte]
	v = await recarregar(v)
	m = v.rotinas.moradores[0]
	conferir(m.estado == "sair" and m.meta_corte == 3 and m.depois_de_sair.get("alvo") == origem, "Tarefa ao sair de casa %s" % [[m.estado, m.meta_corte, m.depois_de_sair, origem]])
	for i in 120:
		v.rotinas.atualizar_morador(m,0.05,1)
		if m.estado != "sair":
			break
	var caminho = m.caminho.duplicate()
	v = await recarregar(v)
	m = v.rotinas.moradores[0]
	conferir(m.fonte != null and m.fonte.position == origem and m.estado == "buscar" and m.caminho == caminho, "Mesmo trajeto até a árvore %s" % [[m.estado, m.fonte, m.caminho, caminho]])
	if not m.fonte:
		return
	for i in 3000:
		v.rotinas.atualizar_morador(m,0.05,1)
		if m.carga == 1:
			break
	v.rotinas.atualizar_morador(m,0.35,1)
	var tempo: float = m.tempo
	v = await recarregar(v)
	m = v.rotinas.moradores[0]
	conferir(m.fonte != null and m.fonte.position == origem and m.estado == "trabalhar" and m.carga == 1 and m.meta_corte == 3 and is_equal_approx(m.tempo,tempo), "Corte retoma com carga, meta e tempo restantes")
	if not m.fonte:
		return
	var arvore = m.fonte
	for i in 3000:
		v.rotinas.atualizar_morador(m,0.05,1)
		if m.viagens > 0:
			break
	conferir(Pronta.estoque(v).madeira == 100 and v.rotinas.reservas[arvore] == inicial-3 and m.meta_corte == 0 and m.carga == 0 and v.lenha.pilhas.is_empty(), "Três unidades entregues uma única vez")
