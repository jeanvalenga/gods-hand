extends RefCounted

const Saldo = preload("res://saldo.gd")
const TIPO := "Armazém"
var v: Node3D
var locais := {}
var inicial: Node3D
var espera := preload("res://espera_de_dica.gd").new()

func _init(vila: Node3D) -> void:
	v = vila

func registrar(n: Node3D, primeiro := false) -> void:
	if primeiro:
		inicial = n
	var madeira = v.lenha.deposito if primeiro else Saldo.new("madeira",100)
	var pedra := Saldo.new("pedra",50)
	if primeiro:
		pedra.estoque = v.cidade.estoque
	locais[n] = {madeira=madeira, pedra=pedra}
	for tipo in locais[n]:
		var monte := MeshInstance3D.new()
		monte.name = tipo
		monte.position = Vector3(-2.15 if tipo == "madeira" else 2.15, 0.04, 3.22)
		monte.scale = Vector3.ONE * 1.2
		n.add_child(monte)
	exibir(n)

func saldo(n: Node3D, tipo: String) -> RefCounted:
	var s = locais[n][tipo]
	if n == inicial:
		s.estoque = v.cidade.estoque
	return s

# Começando do zero, as pilhas soltas também contam: é delas que o construtor tira enquanto não há armazém, e um
# número zerado com 60 madeiras no chão mentiria.
func total(tipo: String, disponivel := false) -> int:
	var soma := 0
	if v.do_zero():
		for s in v.lenha.pilhas.values():
			if s.tipo == tipo:
				soma += s.quantidade - (s.reservado if disponivel else 0)
	for n in locais:
		var s = saldo(n,tipo)
		soma += s.quantidade - (s.reservado if disponivel else 0)
	return soma

func vagas(tipo: String, descontar_viagens := true) -> int:
	var soma := 0
	for n in locais:
		var s = saldo(n,tipo)
		soma += s.vagas() if descontar_viagens else maxi(0,s.limite-s.quantidade)
	return soma

# Quanto a vila ainda pode juntar. Sem armazém nenhum, o que cabe no monte da vila (as mesmas 2 pilhas do pátio): é o
# que deixa cortar e quebrar pedra com o kit gasto (ideia 25, rodada 3).
func espaco(tipo: String, descontar_viagens := true) -> int:
	if locais.is_empty():
		return v.lenha.cabe_no_patio(null, tipo, 2 * v.lenha.MAX_PILHA)
	return vagas(tipo, descontar_viagens)

func proximo(p: Vector2, alcance := 5.5) -> Node3D:
	var alvo: Node3D
	for n in locais:
		var d := p.distance_to(Vector2(n.position.x,n.position.z))
		if d < alcance:
			alvo = n
			alcance = d
	return alvo

# Item 5: a pilha do pátio é do armazém mais perto dela.
func dono_do_patio(p: Vector3) -> Node3D:
	var dono: Node3D
	var menor := INF
	for n in locais:
		var d := Vector2(p.x - n.position.x, p.z - n.position.z).length_squared()
		if d < menor:
			menor = d
			dono = n
	return dono

func exibir(n: Node3D) -> void:
	for tipo in locais[n]:
		var s = saldo(n,tipo)
		var monte := n.get_node(NodePath(String(tipo))) as MeshInstance3D
		var nivel := clampi(ceili(4.0*s.quantidade/s.limite),0,4)
		monte.visible = nivel > 0
		if nivel > 0:
			monte.mesh = v.lenha.modelo(nivel) if tipo == "madeira" else v.lenha.modelo_pedra(nivel)

func dica(n: Node3D, cursor: Vector2, dt: float) -> String:
	if not espera.pronta(n, cursor, dt):
		return ""
	# Revisão do GPTÉCO (22 dez): "Madeira 94/100 · 6 a caminho · Sem espaço livre". O que já vem a
	# caminho ocupa vaga, então o armazém pode lotar antes do número chegar no limite.
	var partes := PackedStringArray()
	for tipo in locais[n]:
		var s = saldo(n,tipo)
		var linha := PackedStringArray([tr("SALDO_MATERIAL") % [tr("MATERIAL_MADEIRA") if tipo == "madeira" else tr("MATERIAL_PEDRA"), s.quantidade, s.limite]])
		if s.a_caminho > 0:
			linha.append(tr("SALDO_A_CAMINHO") % s.a_caminho)
		if s.reservado > 0:
			linha.append(tr("SALDO_RESERVADO") % s.reservado)
		if s.vagas() <= 0:
			linha.append(tr("SALDO_SEM_ESPACO"))
		partes.append("  ·  ".join(linha))
	return tr("Armazém") + "  •  " + "     |     ".join(partes)

# Mede o caminho até a borda livre do lote. A grade do Tutu tem folga maior.
# Só faz a busca quando começa uma entrega ou perde o destino.
# com_patio > 0 (só quando não há vaga em armazém nenhum): conta como livre o armazém cujo pátio
# ainda cabe essa carga (revisão do GPT da Rodada D: antes ia pro mais perto e ficava parado).
# O Tutu (gato) com com_patio > 0 só conta como livre onde cabe a carga inteira.
func rota(origem: Vector3, tipo: String, gato := false, com_patio := 0) -> Dictionary:
	var r = v.rotinas
	var grade: AStarGrid2D = v.tutu.mapa if gato else r.mapa
	var de: Vector2 = r.plano(origem)
	var a: Vector2i = r.perto(de,0,grade)
	if not grade.is_in_boundsv(a):
		return {}
	var melhor := {}
	var menor := INF
	var com_vaga := false
	for n in locais:
		var s = saldo(n,tipo)
		var livre: bool = v.lenha.cabe_tudo(n,tipo,com_patio) if gato and com_patio > 0 else s.vagas() > 0 or (com_patio > 0 and v.lenha.cabe_no_patio(n,tipo,com_patio) >= com_patio)
		if com_vaga and not livre:
			continue
		var centro: Vector2 = r.plano(n.position)
		var alcance := 9 if gato else 8
		if livre == com_vaga and de.distance_to(centro)-alcance >= menor:
			continue
		var b: Vector2i = r.perto(centro,0,grade,alcance+1)
		if not grade.is_in_boundsv(b) or centro.distance_to(Vector2(b)) > alcance:
			continue
		var caminho: PackedVector2Array = grade.get_point_path(a,b) if gato else r.calcular_rota(origem,n.position,"entregar",0)
		if caminho.is_empty():
			continue
		var custo: float = r.comprimento_da_rota(caminho,de)
		if (livre and not com_vaga) or custo < menor:
			menor = custo
			com_vaga = livre
			melhor = {local=n, caminho=caminho, saldo=s}
	return melhor

func despachar(m) -> bool:
	var tipo: String = m.tipo if m.carga > 0 else "madeira"
	# Item 5: tudo cheio e o pátio com as 2 pilhas cheias. Fica com a carga parado (tenta de novo
	# daqui a pouco) ou é chamado pra levar a uma obra que precise. Sem vaga em lugar nenhum, nem calcula rota.
	var qtd: int = m.carga if m.carga > 0 else m.madeira
	if locais.is_empty():
		return despachar_pro_monte(m,tipo,qtd)
	if vagas(tipo) <= 0 and not locais.keys().any(func(n): return v.lenha.cabe_no_patio(n,tipo,qtd) >= qtd):
		m.esperar()
		m.sem_vaga = true
		return false
	var viagem := rota(m.corpo.position,tipo,false,qtd if vagas(tipo) <= 0 else 0)
	if viagem.is_empty():
		m.esperar()
		return false
	if viagem.saldo.vagas() <= 0 and v.lenha.cabe_no_patio(viagem.local,tipo,qtd) < qtd:
		m.esperar()
		m.sem_vaga = true
		return false
	m.sem_vaga = false
	m.entrega = viagem.saldo
	m.entrega.reservar_entrada(m.get_instance_id(), m.carga if m.carga > 0 else m.madeira)
	v.rotinas.iniciar_rota(m,viagem.caminho,viagem.local.position,"entregar")
	return true

# Sem armazém: a carga vai pro monte da vila. Cheio, ele espera com ela, como no pátio cheio.
func despachar_pro_monte(m, tipo: String, qtd: int) -> bool:
	var alvo: Vector3 = v.lenha.lugar_no_monte(tipo,qtd)
	m.sem_vaga = not alvo.is_finite()
	if m.sem_vaga or not v.rotinas.ir(m,alvo,"entregar"):
		m.esperar()
		return false
	return true

func receber(n: Node3D, tipo: String, qtd: int) -> int:
	var sobra: int = saldo(n,tipo).receber(qtd)
	exibir(n)
	return sobra

func chegada(m) -> void:
	var tipo: String = m.tipo if m.carga > 0 else "madeira"
	var n := proximo(v.rotinas.plano(m.alvo),0.1)
	m.entrega = null
	if not n and not locais.is_empty():
		m.esperar()
		return
	var trazia: int = m.carga if m.carga>0 else m.madeira
	var sobra: int = receber(n,tipo,trazia) if n else v.lenha.excedente(trazia,null,tipo)
	if n and sobra > 0:
		var outra := rota(m.corpo.position,tipo) if vagas(tipo)>0 else {}
		if outra.is_empty() or outra.saldo.vagas()==0:
			sobra = v.lenha.excedente(sobra,n,tipo)
	if m.carga>0:
		m.carga = sobra
	else:
		m.madeira = sobra
	v.rotinas.mostrar_pacote(m)
	m.esperar()
	if sobra>0 and vagas(tipo)>0:
		despachar(m)
	elif sobra==0:
		m.viagens += 1

# Cada obra leva seus saldos no save, sem depender da ordem de conclusão.
# As vagas de entrega são reatribuídas pelos dados dos transportadores.
func dados(n: Node3D) -> Dictionary:
	var d := {}
	for tipo in locais[n]:
		var s = saldo(n,tipo)
		d[tipo] = {quantidade=s.quantidade,reservas=s.reservas.duplicate()}
	return d

func restaurar(n: Node3D, d: Dictionary) -> void:
	for tipo in locais[n]:
		var s = saldo(n,tipo)
		if d.has(tipo):
			if n != inicial:
				s.quantidade = d[tipo].quantidade
			s.reservas = d[tipo].reservas.duplicate()
	exibir(n)
