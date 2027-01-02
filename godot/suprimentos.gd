extends RefCounted

# Cada frete cobre uma viagem. A reserva na fonte termina ao retirar.
var v: Node3D
func _init(vila: Node3D) -> void:
	v = vila

func falta(o: Dictionary, tipo: String, equipe: Array) -> int:
	# Trigo não entra em obra nenhuma: vai inteiro pro lado.
	var n: int = o.custo.get(tipo, 0) - o.entregue.get(tipo, 0)
	for m in equipe:
		if m.frete.get("tipo","") == tipo:
			n -= m.frete.qtd
	return maxi(n - v.tutu.ajuda.trazendo(o, tipo),0)

# O que a obra da bandeira ainda espera, por material, refeito a cada rodada: as outras só usam o que passar disso.
# Se ninguém consegue chegar nela agora, nada fica guardado.
var guardado := {}

func guardar_pra_prioridade() -> void:
	guardado = {}
	var o: Dictionary = v.construcao.da_vez()
	var r = v.rotinas
	if o.is_empty() or r.esperando_sair(o) or o.get("sem_acesso", false) or (o.has("custo") and not r.posto_acessivel(r.plano(r.posto_de_obra(o, 0)))):
		return
	var equipe: Array = r.moradores.filter(func(m): return is_same(m.obra, o))
	if o.has("custo"):
		for tipo in o.custo:
			guardado[tipo] = falta(o, tipo, equipe)
	else:
		guardado[v.construcao.material_da_estrada(o)] = falta_na_estrada(o, equipe)

func pode_usar(o: Dictionary, tipo: String) -> bool:
	return guardado.get(tipo, 0) == 0 or is_same(o, v.construcao.na_frente) or v.armazens.total(tipo, true) > guardado[tipo]

# Primeiro o material que segura a obra: o de menor proporção, contando o que já vem.
func na_ordem(o: Dictionary, equipe: Array) -> Array:
	var parte := func(tipo): return 1.0 - float(falta(o,tipo,equipe)) / maxi(o.custo[tipo],1)
	return ["pedra","madeira"] if parte.call("pedra") < parte.call("madeira") else ["madeira","pedra"]

# Quantos metros a próxima carga ainda anda até a obra (INF: ninguém vem).
func proxima_carga(equipe: Array) -> float:
	var r = v.rotinas
	var menor := INF
	for m in equipe:
		var f: Dictionary = m.frete
		if f.is_empty():
			continue
		var d: float = r.comprimento_da_rota(m.caminho,r.plano(m.corpo.position))
		var depois: PackedVector2Array = m.depois_de_sair.get("caminho",PackedVector2Array())
		if not depois.is_empty():
			d += r.comprimento_da_rota(depois,depois[0])
		if not f.retirado and is_instance_valid(f.n):
			d += r.plano(f.n.position).distance_to(r.plano(f.destino))
		menor = minf(menor,d)
	return menor

# Só o gesto deliberado sobre o lote fornece material. Fretes já retirados
# continuam com seus construtores até a entrega; os só reservados cedem à mão.
# Itens 9, 10 e 12 (Jean 21 dez): soltar sobre a obra entrega na hora o que ela ainda precisa
# (vira pilha do canteiro). O que passar fica como pilha no chão ao lado da obra, em vez de
# voltar pra mão. Árvore sempre vira pilha de madeira; pedra em obra que não usa pedra cai
# ao lado, inteira, sem entrar. Vale igual pra pilha de madeira ou de pedra na mão.
func entregar_da_mao(chao: Vector3) -> bool:
	var n: Node3D = v.segurado
	var pilha: bool = n in v.lenha.pilhas
	if not pilha and n not in v.rotinas.reservas:
		return false
	var ponto := Vector2(chao.x,chao.z)
	var alvo = obra_na_mira(n,ponto)
	if alvo == null:
		return false
	var o: Dictionary = alvo
	var tipo := "madeira"
	var qtd: int
	var rocha := false
	if pilha:
		var saldo = v.lenha.pilhas[n]
		tipo = saldo.tipo
		qtd = saldo.quantidade - saldo.reservado
	elif n.scene_file_path.ends_with("/pedra.glb"):
		tipo = "pedra"
		rocha = true
		qtd = v.lenha.rendimento(n)
	else:
		qtd = v.lenha.rendimento(n)
	var equipe: Array = v.rotinas.moradores.filter(func(m): return m.obra == o)
	var unidades := mini(qtd,falta(o,tipo,equipe))
	# Item 12 (21 dez): a mão passa à frente de quem só reservou o material e ainda não o
	# retirou. Esses fretes são cancelados (do mais longe para o mais perto da obra) e a
	# reserva volta ao depósito. Carga já retirada continua contando como a caminho.
	if unidades < qtd:
		var pendentes := equipe.filter(func(m): return m.frete.get("tipo","") == tipo and not m.frete.retirado)
		pendentes.sort_custom(func(a,b): return a.corpo.position.distance_squared_to(o.alvo) > b.corpo.position.distance_squared_to(o.alvo))
		for m in pendentes:
			if unidades >= qtd:
				break
			m.esperar()
			unidades = mini(qtd,falta(o,tipo,equipe))
		if unidades < qtd and v.tutu.ajuda.trazendo(o,tipo) > 0 and not v.tutu.ajuda.levando():
			v.tutu.ajuda.desistir()
			unidades = mini(qtd,falta(o,tipo,equipe))
	unidades = maxi(unidades,0)
	v.apertou_em = -1
	v.chacoalho.zerar()
	if unidades > 0:
		o.entregue[tipo] += unidades
	var sobra := qtd - unidades
	if pilha:
		v.lenha.pilhas[n].quantidade -= unidades
		if v.lenha.pilhas[n].quantidade <= 0:
			v.lenha.atualizar(n)
			v.segurado = null
		elif not largar_ao_lado(o,n,ponto):
			# Sem lugar livre ao lado (raro): a sobra continua na mão, como antes.
			v.lenha.atualizar(n)
			v.mao.anterior = null # Recalcular altura e peso da pilha menor.
	elif rocha and unidades <= 0:
		# Item 10: pedra em obra que não usa pedra (ou já tem toda) cai inteira ao lado.
		# Posta direto no lugar (sem pousar), pra um armazém vizinho não engolir (revisão do GPT).
		var lado = v.lugar_ao_lado_da_obra(o,ponto,1.0,n)
		if lado == null:
			v.som.tocar("cancelar")
			return true
		v.segurado = null
		n.transform.basis = v.pose_original.basis
		v.som.tocar(v.baque_de(n))
		v.acomodar(n,lado)
	elif qtd <= 0:
		# Árvore sem madeira (não devia existir: `vila.esgotar` tira a que acabou): só vai pro chão ao lado.
		var lado = v.lugar_ao_lado_da_obra(o,ponto,1.0,n)
		if lado == null:
			v.som.tocar("cancelar")
			return true
		v.segurado = null
		v.pousar(n,lado,Vector3.ZERO)
	else:
		v.segurado = null
		v.remover_arvore(n)
		var resto := sobra_ao_lado(o,tipo,sobra,ponto) if sobra > 0 else 0
		if resto > 0:
			# Sem lugar ao lado: o resto fica na mão como pilha, como antes da Rodada D.
			var solo = v.solo_em(v.origem)
			var na_mao := mini(resto,v.lenha.MAX_PILHA)
			v.segurado = v.lenha.criar(solo if solo != null else chao,na_mao,false,tipo)
			v.lenha.empilhar(chao,resto-na_mao,tipo)
			v.pose_original = v.segurado.transform
			v.pego_no_ar = false
			v.segurado.position = n.position
	v.na_mao = v.segurado != null
	v.construcao.conferir(o)
	v.som.tocar("entrega" if unidades > 0 else "cancelar")
	return true

# A obra debaixo do cursor. O que está na mão flutua mais de um metro acima do chão: com a câmera inclinada, ele
# aparece em cima da fundação com o cursor ainda na grama da frente. Vale também a obra que ele cobre na tela.
const ALCANCE_DA_MIRA := 2.0
# E o desenho dela, no máximo isto pra fora: a fundação torta tem quina.
const FOLGA_DA_MIRA := 0.5
# Distância de verdade até o lote da obra, girado ou redondo: na quina, a margem do quadrado chegava a 2,8 m.
func ate_o_lote(o: Dictionary, p: Vector2) -> float:
	var c = v.construcao
	var raio: float = c.fichas[o.tipo].raio_mundo()
	var meio: Vector2 = c.plano3(o.modelo.position)
	return p.distance_to(meio) - raio if c.fichas[o.tipo].redondo else c.ate_o_quadrado(p, meio, o.modelo.rotation.y, Vector2.ONE * raio)

func obra_na_mira(n: Node3D, ponto: Vector2) -> Variant:
	# Armazém em reforma segue recebendo: o que a mão solta nele entra no estoque, e a equipe tira dali.
	var predios: Array = v.construcao.obras.filter(func(o): return o.tipo != "Estrada" and not o.modelo in v.armazens.locais)
	for o in predios:
		if v.construcao.no_lote(o.lote, ponto):
			return o
	# Só depois que a mão já desenhou o objeto no lugar dele, e nunca no lugar do que está debaixo do cursor
	# (armazém, prédio pronto, Tutu). Trigo não serve pra obra.
	if v.mao.anterior != n or (n in v.lenha.pilhas and v.lenha.pilhas[n].tipo == "trigo"):
		return null
	if v.armazens.proximo(ponto) != null or v.predio_embaixo(ponto,0.1) != null or ponto.distance_to(v.rotinas.plano(v.tutu.corpo.position)) < 3.8:
		return null
	var raio: Vector3 = v.camera.global_position.direction_to(n.global_position)
	for o in predios:
		var visto = Plane(Vector3.UP,o.alvo.y).intersects_ray(v.camera.global_position,raio)
		if visto != null and ate_o_lote(o, ponto) <= ALCANCE_DA_MIRA and v.construcao.no_lote(o.lote, v.rotinas.plano(visto), FOLGA_DA_MIRA):
			return o
	return null

# Pilhas soltas do mesmo material encostadas na obra (até 2 m do lote) recebem primeiro.
func juntar_ao_lado(o: Dictionary, tipo: String, qtd: int, fora: Node3D = null) -> int:
	var area: Rect2 = o.lote.grow(2.0)
	for outra: MeshInstance3D in v.lenha.pilhas.keys():
		if qtd <= 0:
			break
		var s = v.lenha.pilhas[outra]
		if outra == fora or s.tipo != tipo or outra in v.voos or outra == v.segurado:
			continue
		# Trigo do kit e trigo colhido nunca se misturam: só o do kit vale no chão depois do celeiro.
		if v.celeiros.do_kit(outra) != (fora != null and v.celeiros.do_kit(fora)):
			continue
		if not area.has_point(v.rotinas.plano(outra.position)) or o.lote.has_point(v.rotinas.plano(outra.position)):
			continue
		var antes := qtd
		qtd = s.receber(qtd)
		if qtd != antes:
			if tipo == "trigo":
				v.lenha.misturar(outra, fora != null and fora.get_meta("fruta", false))
			v.lenha.atualizar(outra)
	return qtd

# A sobra vira pilha no chão ao lado da obra. Devolve o que não coube em lugar nenhum.
func sobra_ao_lado(o: Dictionary, tipo: String, qtd: int, de: Vector2) -> int:
	qtd = juntar_ao_lado(o,tipo,qtd)
	while qtd > 0:
		var lado = v.lugar_ao_lado_da_obra(o,de,0.7)
		if lado == null:
			break
		var lote := mini(qtd,v.lenha.LIMITES[tipo])
		v.lenha.criar(lado,lote,false,tipo)
		qtd -= lote
	return qtd

# A pilha que estava na mão vai inteira (já sem o entregue) pro chão ao lado da obra.
func largar_ao_lado(o: Dictionary, n: MeshInstance3D, de: Vector2) -> bool:
	var s = v.lenha.pilhas[n]
	s.quantidade = juntar_ao_lado(o,s.tipo,s.quantidade,n)
	if s.quantidade <= 0:
		v.lenha.atualizar(n)
		v.segurado = null
		return true
	var lado = v.lugar_ao_lado_da_obra(o,de,0.7,n)
	if lado == null:
		return false
	# Direto no lugar (sem lenha.soltar), igual à sobra da árvore: não entra num armazém vizinho.
	v.segurado = null
	n.position = lado
	n.rotation = Vector3.ZERO
	n.set_meta("patio", false)
	v.lenha.atualizar(n)
	return true

# Uma madeira (ou pedra, no ladrilho) por trecho cobrado, até quatro por viagem (três de pedra). Não contar duas
# vezes a carga que outro construtor já reservou ou carrega nesta rua. `devido`: o que é das obras mais antigas.
func pedido_estrada(o: Dictionary, equipe: Array, destino: Vector3, devido := {}) -> Dictionary:
	var tipo: String = v.construcao.material_da_estrada(o)
	var unidades := falta_na_estrada(o, equipe)
	# Prédio e melhoria vêm antes da rua, também os pedidos depois dela (Jean, 1 jan); a da bandeira passa na frente de todos.
	var antes: int = 0 if is_same(o, v.construcao.da_vez()) else maxi(devido.get(tipo, 0), pedem_os_predios(tipo))
	if antes > 0:
		unidades = mini(unidades, v.armazens.total(tipo,true) - antes)
	return fonte(destino,tipo,unidades) if unidades > 0 and pode_usar(o, tipo) else {}

# O que os prédios e as melhorias em obra ainda esperam e ninguém está trazendo. Obra sem caminho, ou com gente saindo do lote,
# não conta: ninguém pode levar nada a ela, e a rua ficaria parada à toa.
func pedem_os_predios(tipo: String) -> int:
	var soma := 0
	for o in v.construcao.obras:
		if o.has("custo") and o.entregue.get(tipo, 0) < o.custo.get(tipo, 0) and not v.rotinas.esperando_sair(o) and tem_caminho(o):
			soma += falta(o, tipo, v.rotinas.moradores.filter(func(m): return is_same(m.obra, o)))
	return soma

# Guardado por alguns segundos, como o posto do trecho: a conta é uma rota até a praça.
func tem_caminho(o: Dictionary) -> bool:
	var r = v.rotinas
	if not o.has("caminho") or r.relogio - o.caminho[1] >= r.RECONFERIR_POSTO:
		o.caminho = [r.posto_acessivel(r.plano(r.posto_de_obra(o, 0))), r.relogio]
	return o.caminho[0]

func falta_na_estrada(o: Dictionary, equipe: Array) -> int:
	var unidades := 0
	for k in o.trechos:
		if v.construcao.trecho_precisa_material(o,k):
			unidades += 1
	for colega in equipe:
		unidades -= colega.madeira + colega.frete.get("qtd",0)
	return maxi(0, unidades)

func fonte(destino: Vector3, tipo: String, qtd: int) -> Dictionary:
	var r = v.rotinas
	var melhor := {}
	var minimo := INF
	var origem: Vector2 = r.plano(destino)
	for grupo in [v.armazens.locais,v.lenha.pilhas]:
		for n in grupo:
			var pilha := is_same(grupo,v.lenha.pilhas)
			if pilha and (n == v.segurado or n in v.voos or grupo[n].tipo != tipo):
				continue
			var s = grupo[n] if pilha else v.armazens.saldo(n,tipo)
			var livre: int = s.quantidade-s.reservado
			if livre <= 0:
				continue
			var alcance := 2.5 if pilha else 8.0
			var p: Vector2 = r.plano(n.position)
			if origem.distance_to(p)-alcance >= minimo:
				continue
			var rota: PackedVector2Array = r.calcular_rota(destino,n.position,"retirar",0)
			if rota.is_empty() or rota[-1].distance_to(p)>alcance or rota[0].distance_to(origem)>16:
				continue
			var custo: float = r.comprimento_da_rota(rota,origem)
			if custo < minimo:
				minimo = custo
				melhor = {n=n,saldo=s,tipo=tipo,qtd=mini(livre,mini(qtd,3 if tipo=="pedra" else 4)),destino=destino,retirado=false}
	return melhor

func reservar(m, f: Dictionary) -> void:
	m.frete = f
	f.saldo.reservar(m.get_instance_id(),f.qtd)

func interromper(m) -> void:
	var f: Dictionary = m.frete
	m.frete = {}
	if not f.retirado:
		f.saldo.reservas.erase(m.get_instance_id())
	else:
		var solo = v.solo_em(m.corpo.position)
		# Puseram uma construção em cima dele: a pilha fica ao lado do lote, não embaixo do prédio.
		var p: Vector2 = v.rotinas.plano(m.corpo.position)
		for i in v.fixos.size():
			if i != v.indice_tutu and v.construcao.no_lote(v.fixos[i], p):
				var lado = v.lugar_ao_lado_da_obra({lote=v.fixos[i]}, p, 1.0)
				if lado != null:
					solo = lado
				break
		v.lenha.criar(solo if solo != null else m.obra.alvo,f.qtd,false,f.tipo)
		v.rotinas.mostrar_pacote(m)

func retirar(m) -> void:
	var f: Dictionary = m.frete
	if f.is_empty() or not is_instance_valid(f.n) or f.n == v.segurado or f.n in v.voos:
		m.esperar()
		return
	var estrada: bool = m.trecho >= 0
	f.qtd = f.saldo.retirar(m.get_instance_id())
	if f.n in v.lenha.pilhas:
		v.lenha.atualizar(f.n)
	else:
		v.armazens.exibir(f.n)
	if f.qtd <= 0:
		m.esperar()
		return
	f.retirado = true
	if estrada:
		m.madeira += f.qtd
		m.material = f.tipo
		m.frete = {}
	v.rotinas.mostrar_pacote(m)
	if not v.rotinas.ir(m,f.destino,"canteiro"):
		m.esperar()

func entregar(m) -> void:
	var f: Dictionary = m.frete
	m.obra.entregue[f.tipo] += f.qtd
	m.frete = {}
	v.rotinas.mostrar_pacote(m)
	v.construcao.conferir(m.obra)
	# O construtor já fica erguendo com o que trouxe. Os outros voltam a carregar até chegar tudo.
	if (m.obra.entregue != m.obra.custo and not (v.rotinas.construtor(m) and v.construcao.tem_servico(m.obra))) or v.rotinas.so_carrega(m):
		# Com o campo chamando, o agricultor volta direto pra fila.
		m.recem = m.recem or (m.oficio == v.rotinas.Oficios.AGRICULTOR and v.campos.faltam > 0)
		m.esperar()

# Os ids do motor não sobrevivem ao save. Guardar o índice da fonte e da obra.
func dados(m, indices: Dictionary) -> Dictionary:
	var f: Dictionary = m.frete
	# A reforma vai pelo índice da casa dela.
	var obra: Dictionary = v.construcao.demolicao.obra_de(m.obra.modelo) if m.obra.has("reforma") else m.obra
	var d := {obra=v.construcao.historico.find(obra),posto=m.posto,trecho=m.trecho,
		caminho=m.caminho.duplicate(),alvo=m.alvo,estado=m.estado,saida=m.depois_de_sair.duplicate(true)}
	if not f.is_empty():
		d.tipo = f.tipo
		d.qtd = f.qtd
		d.retirado = f.retirado
		d.destino = f.destino
		if not f.retirado:
			d.pilha = indices.get(f.n,-1)
			d.local = f.n.position
	return d

func restaurar(m, d: Dictionary, pilhas: Array) -> void:
	m.obra = v.construcao.historico[d.obra]
	var reforma: Dictionary = v.construcao.reforma_de(m.obra.modelo)
	if not reforma.is_empty():
		m.obra = reforma
	m.posto = d.posto
	m.trecho = d.trecho
	m.caminho = d.caminho.duplicate()
	m.alvo = d.alvo
	m.estado = d.estado
	m.depois_de_sair = d.saida.duplicate(true)
	if d.has("tipo"):
		var f := {tipo=d.tipo,qtd=d.qtd,retirado=d.retirado,destino=d.destino}
		if d.retirado:
			m.frete = f
		else:
			f.n = pilhas[d.pilha] if d.pilha>=0 else v.armazens.proximo(v.rotinas.plano(d.local),0.1)
			f.saldo = v.lenha.pilhas[f.n] if d.pilha>=0 else v.armazens.saldo(f.n,d.tipo)
			reservar(m,f)
	v.rotinas.mostrar_pacote(m)
	m.animar("Man_Walk")
