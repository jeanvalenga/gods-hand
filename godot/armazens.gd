extends RefCounted

const Saldo = preload("res://saldo.gd")
const TIPO := "Armazém"
# Madeira e pedra que cabem no armazém inicial. O nível 2 está em construcao.MELHORIAS.
const LIMITE := Vector2i(100, 50)
const Escala = preload("res://escala.gd")
# As pilhas à mostra na frente, em metros a partir do meio do lote: a escala e o lugar de cada uma, na ordem em que enchem.
# As do nível 2 são do desenho do GPTÉCO, da mais longe do portão pra mais perto. Cada pilha tem 4 camadas, mais as
# da `base`, cheias, embaixo.
const PILHAS := {
	"": {escala = 0.84, base = 0, madeira = [Vector3(-1.62, 0.028, 2.254)], pedra = [Vector3(1.62, 0.028, 2.254)]},
	"armazem_2": {escala = 0.535, base = 2, madeira = [Vector3(-2.49, 0.015, 2.16), Vector3(-1.65, 0.015, 2.16)], pedra = [Vector3(2.49, 0.015, 2.16), Vector3(1.65, 0.015, 2.16)]},
}
const CAMADAS := 4
var v: Node3D
var locais := {}
# Só no modo de teste (--madeira-999): o primeiro armazém pronto já vem com isto.
var madeira_de_teste := 0
var espera := preload("res://espera_de_dica.gd").new()

func _init(vila: Node3D) -> void:
	v = vila

func registrar(n: Node3D) -> void:
	locais[n] = {madeira=Saldo.new("madeira",LIMITE.x), pedra=Saldo.new("pedra",LIMITE.y)}
	if madeira_de_teste > 0:
		locais[n].madeira.quantidade = madeira_de_teste
		madeira_de_teste = 0
	por_pilhas(n)

func pilhas_de(n: Node3D) -> Dictionary:
	return PILHAS[n.get_meta("nivel", "")]

# A primeira pilha de cada material tem o nome dele; as outras, o nome e o número.
func por_pilhas(n: Node3D) -> void:
	for antes in n.get_children():
		if antes.has_meta("estoque"):
			antes.free()
	var delas := pilhas_de(n)
	for tipo in locais[n]:
		for k in delas[tipo].size():
			var monte := MeshInstance3D.new()
			monte.name = nome_da_pilha(tipo, k)
			monte.set_meta("estoque", true)
			monte.position = delas[tipo][k] / Escala.ARMAZEM
			monte.scale = Vector3.ONE * delas.escala / Escala.ARMAZEM
			n.add_child(monte)
	exibir(n)

func nome_da_pilha(tipo: String, k: int) -> String:
	return tipo if k == 0 else "%s_%d" % [tipo, k + 1]

# Só o limite muda: o estoque, o que está reservado e o que vem a caminho são os mesmos saldos.
func por_nivel(n: Node3D, nivel: String) -> void:
	var cabe: Vector2i = v.construcao.MELHORIAS[nivel].limite
	locais[n].madeira.limite = cabe.x
	locais[n].pedra.limite = cabe.y
	preload("res://construcoes_modelo.gd").vestir_armazem(n, nivel)
	por_pilhas(n)

func saldo(n: Node3D, tipo: String) -> RefCounted:
	return locais[n][tipo]

# As pilhas soltas também contam: é delas que o construtor tira enquanto não há armazém, e um
# número zerado com 60 madeiras no chão mentiria.
func total(tipo: String, disponivel := false) -> int:
	var soma := 0
	for s in v.lenha.pilhas.values():
		if s.tipo == tipo:
			soma += s.quantidade - (s.reservado if disponivel else 0)
	for n in locais:
		var s = saldo(n,tipo)
		soma += s.quantidade - (s.reservado if disponivel else 0)
	return soma

# Pra barra de cima: só o que está dentro dos armazéns prontos, e quanto cabe em todos eles.
func guardado(tipo: String) -> int:
	var soma := 0
	for n in locais:
		soma += saldo(n, tipo).quantidade
	return soma

func limite(tipo: String) -> int:
	var soma := 0
	for n in locais:
		soma += saldo(n, tipo).limite
	return soma

# O que as obras abertas ainda esperam, fora o que já vem nas costas de alguém.
func pedem(tipo: String) -> int:
	var c = v.construcao
	var soma := 0
	for o in c.obras:
		if o.has("custo"):
			soma += o.custo[tipo] - o.entregue[tipo]
		elif c.material_da_estrada(o) == tipo:
			for k in o.trechos:
				soma += int(c.trecho_precisa_material(o, k))
	for m in v.rotinas.moradores:
		if m.frete.get("retirado", false) and m.frete.tipo == tipo:
			soma -= m.frete.qtd
		elif m.trecho >= 0 and m.material == tipo:
			soma -= m.madeira
	return maxi(0, soma)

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
	var base: int = pilhas_de(n).base
	var altas := CAMADAS + base
	for tipo in locais[n]:
		var s = saldo(n,tipo)
		var quantas: int = pilhas_de(n)[tipo].size()
		var camadas := clampi(ceili(float(altas * quantas) * s.quantidade / s.limite), 0, altas * quantas)
		for k in quantas:
			var monte := n.get_node(nome_da_pilha(tipo, k)) as MeshInstance3D
			var desta := clampi(camadas - altas * k, 0, altas)
			monte.visible = desta > 0
			if desta > 0:
				monte.mesh = v.lenha.modelo(desta, base) if tipo == "madeira" else v.lenha.modelo_pedra(desta, base)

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
	var texto: String = v.construcao.nome_do_predio(n) + "  •  " + "     |     ".join(partes)
	# Jean e GPTÉCO, 28 dez: o que a vila ainda precisa juntar pras obras abertas e, embaixo, a lenha da noite.
	var faltam := ["madeira", "pedra"].map(func(tipo): return maxi(0, pedem(tipo) - total(tipo)))
	if faltam != [0, 0]:
		texto += "\n" + tr("SALDO_FALTAM") % faltam
	var lenha: String = v.lareira.dica_do_armazem()
	return texto if lenha.is_empty() else texto + "\n" + lenha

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
	var tipo: String = m.leva()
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
	var tipo: String = m.leva()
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
		# A caminho daqui, o Tutu não vai pro save: abrindo, ele escolhe de novo.
		d[tipo].reservas.erase(v.tutu.get_instance_id())
	return d

func restaurar(n: Node3D, d: Dictionary) -> void:
	for tipo in locais[n]:
		var s = saldo(n,tipo)
		if d.has(tipo):
			s.quantidade = d[tipo].quantidade
			s.reservas = d[tipo].reservas.duplicate()
	exibir(n)
