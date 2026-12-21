extends RefCounted

# Cada frete cobre uma viagem. A reserva na fonte termina ao retirar.
var v: Node3D
func _init(vila: Node3D) -> void:
	v = vila

func falta(o: Dictionary, tipo: String, equipe: Array) -> int:
	var n: int = o.custo[tipo] - o.entregue[tipo]
	for m in equipe:
		if m.frete.get("tipo","") == tipo:
			n -= m.frete.qtd
	return maxi(n,0)

# Só o gesto deliberado sobre o lote fornece material. Fretes já retirados
# continuam com seus construtores até a entrega; os só reservados cedem à mão.
func entregar_da_mao(chao: Vector3) -> bool:
	var n: Node3D = v.segurado
	var pilha: bool = n in v.lenha.pilhas
	if not pilha and n not in v.rotinas.reservas:
		return false
	var ponto := Vector2(chao.x,chao.z)
	for o in v.construcao.obras:
		if o.tipo == "Estrada" or not o.lote.has_point(ponto):
			continue
		var tipo := "madeira"
		var qtd: int
		if pilha:
			var saldo = v.lenha.pilhas[n]
			tipo = saldo.tipo
			qtd = saldo.quantidade - saldo.reservado
		elif n.scene_file_path.ends_with("/pedra.glb"):
			tipo = "pedra"
			qtd = mini(3,v.rotinas.reservas[n])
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
		v.apertou_em = -1
		v.chacoalho.zerar()
		if unidades <= 0:
			v.som.tocar("cancelar")
			return true
		o.entregue[tipo] += unidades
		if pilha:
			v.lenha.pilhas[n].quantidade -= unidades
			v.lenha.atualizar(n)
			if n not in v.lenha.pilhas:
				v.segurado = null
			else:
				v.mao.anterior = null # Recalcular altura e peso da pilha menor.
		else:
			v.segurado = null
			v.remover_arvore(n)
			if qtd > unidades:
				# Salvar na mão devolve a sobra ao chão na origem da pegada.
				var solo = v.solo_em(v.origem)
				v.segurado = v.lenha.criar(solo if solo != null else chao,qtd-unidades,false,tipo)
				v.pose_original = v.segurado.transform
				v.pego_no_ar = false
				v.segurado.position = n.position
		v.na_mao = v.segurado != null
		v.construcao.conferir(o)
		v.som.tocar("entrega")
		return true
	return false

# Uma madeira por trecho cobrado, até quatro por viagem. Não contar duas
# vezes a carga que outro construtor já reservou ou carrega nesta rua.
func pedido_estrada(o: Dictionary, equipe: Array, destino: Vector3) -> Dictionary:
	var unidades := 0
	for k in o.trechos:
		if v.construcao.trecho_precisa_madeira(o,k):
			unidades += 1
	for colega in equipe:
		unidades -= colega.madeira + colega.frete.get("qtd",0)
	return fonte(destino,"madeira",unidades) if unidades > 0 else {}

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
			if rota.is_empty() or rota[-1].distance_to(p)>alcance or rota[0].distance_to(origem)>3:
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
	if m.obra.entregue != m.obra.custo:
		m.esperar()

# Os ids do motor não sobrevivem ao save. Guardar o índice da fonte e da obra.
func dados(m, indices: Dictionary) -> Dictionary:
	var f: Dictionary = m.frete
	var d := {obra=v.construcao.historico.find(m.obra),posto=m.posto,trecho=m.trecho,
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
