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
