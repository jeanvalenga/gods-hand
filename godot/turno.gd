extends RefCounted

# Uma ordem para a noite desta data. Sem mudar o ofício nem criar outra fila de materiais.
const MAXIMO := 4
const REPOUSO := 0.48
const MEDO_POR_MINUTO := 3.0
const MAL_POR_MINUTO := 10.0 # centésimos de ponto percentual por pessoa
var v: Node3D
var obra := {}
var dia := -1
var usada_em := -1
var equipe := {}
var fracao := 0.0
var lampiao: Node3D

func _init(vila: Node3D) -> void:
	v = vila

func nesta(o: Dictionary) -> bool:
	return not obra.is_empty() and is_same(obra, o)

func usada() -> bool:
	return usada_em == v.ciclo.dias

func marcar(o: Dictionary) -> void:
	if usada() or not obra.is_empty() or not v.construcao.obras.any(func(x): return is_same(x, o)):
		return
	obra = o
	dia = v.ciclo.dias

func apto(m) -> bool:
	return not m.crianca and not m.idoso and m.gravida_ate < 0.0 and not m.recolhido and v.rotinas.construtor(m) and v.oficios.disponivel(m)

func admitir(m) -> bool:
	if not nesta(m.obra) or not apto(m):
		return false
	if not equipe.has(m.id):
		if equipe.size() >= MAXIMO:
			return false
		equipe[m.id] = false
	return true

func convocar(livres: Array) -> void:
	if obra.is_empty():
		return
	var r = v.rotinas
	for m in r.moradores:
		if nesta(m.obra):
			admitir(m)
	var candidatos := livres.filter(func(m): return apto(m) and equipe.has(m.id))
	var vagas := MAXIMO - equipe.size()
	if vagas > 0:
		candidatos.append_array(livres.filter(func(m): return apto(m) and not equipe.has(m.id)).slice(0, vagas))
	# Cada convocação pode reservar uma carga. Limitar antes de reservar.
	r.orcamento = mini(r.orcamento, candidatos.size())
	if r.orcamento > 0 and not candidatos.is_empty():
		r.convocar_obras(candidatos, obra)
		for m in livres:
			if nesta(m.obra):
				admitir(m)

func registrar(m, segundos: float) -> void:
	if segundos <= 0.0:
		return
	usada_em = v.ciclo.dias
	equipe[m.id] = true
	m.divida_turno += segundos * REPOUSO
	var minutos := segundos / 60.0
	fracao += minutos * MAL_POR_MINUTO
	if fracao >= 1.0:
		v.deus.mudar(-floori(fracao))
		fracao -= floorf(fracao)
	if v.animo.ligado:
		v.animo.medo = minf(100.0, v.animo.medo + MEDO_POR_MINUTO * minutos)

func encerrar() -> void:
	if obra.is_empty():
		return
	for m in v.rotinas.moradores:
		if not equipe.has(m.id):
			continue
		if nesta(m.obra) and m.estado in ["canteiro", "construir", "retirar", "madeira_obra", "sair"]:
			if m.madeira > 0:
				v.rotinas.largar_carga(m)
			m.esperar()
		if equipe[m.id]:
			m.postura.manhecer_turno = dia + 1
		if equipe[m.id] and not m.dormindo:
			v.sono.conferir(m)
	equipe.clear()
	obra = {}
	if lampiao:
		lampiao.queue_free()
		lampiao = null

func atualizar() -> void:
	if obra.is_empty():
		return
	if dia != v.ciclo.dias or not v.construcao.obras.any(func(o): return nesta(o)):
		encerrar()
		return
	if v.rotinas.noite and not lampiao:
		var modelo := preload("res://recanto_modelo.gd").new()
		modelo.comecar(0)
		modelo.lampiao(1.0)
		var malha := MeshInstance3D.new()
		malha.mesh = modelo.fechar()
		malha.position = -modelo.lugar_do_lampiao(1.0)
		lampiao = Node3D.new()
		lampiao.name = "LampiaoTurno"
		lampiao.add_child(malha)
		var luz := OmniLight3D.new()
		luz.light_color = Color("ffb85b")
		luz.omni_range = 3.0
		luz.position.y = 0.18
		lampiao.add_child(luz)
		v.add_child(lampiao)
	if lampiao:
		lampiao.position = obra.posicao_placa + Vector3.UP * 0.9

func dados() -> Dictionary:
	return {equipe=equipe.duplicate(), fracao=fracao}

static func valido(d) -> bool:
	if not (d is Dictionary and d.get("equipe") is Dictionary and d.equipe.size() <= MAXIMO and d.get("fracao") is float and d.fracao >= 0 and d.fracao < 1):
		return false
	return d.equipe.keys().all(func(id): return id is int and d.equipe[id] is bool)
