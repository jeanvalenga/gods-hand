extends RefCounted

const MODELOS = ["arvore", "arvore_b", "pinheiro", "frutifera", "pedra"]

static func capturar(v) -> Dictionary:
	var r = v.rotinas
	var t = v.tutu
	var dados := {
		versao=1, missoes=[v.lume,v.brasa,v.entregas], arremessou=t.arremessou, estoque=r.estoque, fe=r.fe, alinhamento=v.milagres.alinhamento,
		camera=[v.alvo,v.altura_vista,v.distancia,v.giro,v.inclinacao],
		tutu=[t.corpo.transform,t.bondade,t.recente,t.seguir,t.espera],
		tempo=v.tempo, obras=[], fontes=[], pessoas=[], chuvas=[], bolas=[], flores=v.milagres.flores_salvas()
	}
	for chuva in v.milagres.chuvas:
		dados.chuvas.append({centro=chuva.centro, tempo=chuva.tempo, espera=chuva.espera, total=chuva.total})
	for n in v.voos:
		if n not in v.caixas:
			dados.bolas.append(corpo(v,n))
	for o in v.construcao.historico:
		var d := {tipo=o.tipo, transform=o.modelo.transform, lote=o.lote, feito=o.feito}
		if o.has("trilha"):
			d.pontos = o.trilha
			d.feitos = o.feitos.duplicate()
		dados.obras.append(d)
	var casas: Array = v.construcao.casas_em_ordem()
	for m in r.moradores:
		var dados_corpo := corpo(v, m.corpo)
		if m.estado == "caido":
			# Salvar caído como em pé, para não voltar inclinado nem flutuando.
			dados_corpo.pose = Transform3D(Basis.from_euler(Vector3(0, m.corpo.rotation.y, 0)).scaled(m.corpo.scale), m.chao_queda)
		dados.pessoas.append({casa=casas.find(m.casa.get_parent()), corpo=dados_corpo,
			variante=m.corpo.get_meta("variante"), tipo=m.tipo, segurando=m.corpo == t.carga, carga=m.carga, madeira=m.madeira, viagens=m.viagens, rezou=m.ja_rezou})
		if m.estado in ["voltar", "entrar", "em_casa", "sair"] and m.corpo != v.segurado and m.corpo != t.carga and m.corpo not in v.voos:
			dados.pessoas.back().visita = {estado=m.estado, sem_tarefa=m.sem_tarefa, tempo=m.tempo, caminho=m.caminho.duplicate(), alvo=m.alvo}
	for n in r.reservas.keys() + v.milagres.brotos.keys():
		dados.fontes.append({modelo=n.scene_file_path.get_file().get_basename(),
			corpo=corpo(v,n), reserva=r.reservas.get(n,0),
			fogo=v.milagres.incendios.get(n,{}).get("tempo",0),
			broto=v.milagres.brotos.get(n,-1.0), carga=n == t.carga})
	return dados

static func corpo(v, n: Node3D) -> Dictionary:
	var pose := n.transform
	if n == v.segurado:
		pose.origin = v.origem
	return {pose=pose, voo=v.voos.get(n)}

static func posicionar(v, n: Node3D, d: Dictionary) -> void:
	n.transform = d.pose
	if d.voo != null:
		v.voos[n] = d.voo

static func restaurar(v, d: Dictionary) -> void:
	var r = v.rotinas
	var t = v.tutu
	for n in r.reservas.keys():
		v.remover_arvore(n)
	# As flores da chuva voltam antes das obras, para as estradas limparem as que ficaram embaixo.
	v.milagres.restaurar_flores(d.get("flores", []))
	for o in d.obras:
		v.construcao.restaurar(o)
	var casas: Array = v.construcao.casas_em_ordem()
	for antigo in r.moradores:
		v.caixas.erase(antigo.corpo)
		antigo.corpo.queue_free()
	r.moradores.clear()
	for i in d.pessoas.size():
		var p = d.pessoas[i]
		var entrada = v.construcao.ponto_de_uso(casas[p.casa], "entrada")
		var m = r.registrar(v.criar_aldeao(p.corpo.pose.origin, p.get("variante", i)), entrada, p.get("tipo",""))
		if p.get("segurando",false):
			t.carga = m.corpo
			t.segurar = 1.3
		var escala: Vector3 = m.corpo.scale
		posicionar(v,m.corpo,p.corpo)
		m.corpo.scale = escala
		m.carga = p.carga
		m.madeira = p.get("madeira", 0)
		m.viagens = p.viagens
		m.ja_rezou = p.rezou
		r.mostrar_pacote(m)
		if p.has("visita"):
			m.estado = p.visita.estado
			m.sem_tarefa = p.visita.get("sem_tarefa",false)
			m.tempo = p.visita.tempo
			m.caminho = p.visita.caminho
			m.alvo = p.visita.alvo
			m.corpo.visible = m.estado != "em_casa"
			m.animar("Man_Walk" if m.corpo.visible else "Man_Idle")
	for f in d.fontes:
		var n = load("res://modelos/%s.glb" % f.modelo).instantiate()
		v.add_child(n)
		v.registrar(n)
		posicionar(v,n,f.corpo)
		if f.broto >= 0:
			v.milagres.brotos[n] = f.broto
		else:
			r.reservas[n] = f.reserva
		if f.fogo > 0:
			v.milagres.incendiar(n,f.fogo)
		if f.carga:
			t.carga = n
	for chuva in d.chuvas:
		v.milagres.chover(chuva.centro)
		v.milagres.chuvas.back().merge(chuva,true)
	for bola in d.bolas:
		posicionar(v,v.milagres.bola_de_fogo(bola.pose.origin),bola)
	var progresso = d.get("missoes",[0,0,0])
	v.lume = progresso[0]
	v.brasa = progresso[1]
	v.entregas = progresso[2]
	t.arremessou = d.get("arremessou",false)
	r.estoque = d.estoque
	r.fe = d.fe
	v.milagres.alinhamento = d.alinhamento
	v.tempo = d.tempo
	t.corpo.transform = d.tutu[0]
	t.bondade = d.tutu[1]
	t.recente = d.tutu[2]
	t.seguir = d.tutu[3]
	t.espera = d.tutu[4]
	v.fixos[v.indice_tutu] = Rect2(r.plano(t.corpo.position),Vector2.ZERO).grow(t.RAIO)
	v.realocar_fontes()
	for i in 5:
		v.set(["alvo","altura_vista","distancia","giro","inclinacao"][i], d.camera[i])
	v.atualizar_camera()
	t.atualizar_painel()

static func gravar(caminho: String, dados: Dictionary) -> bool:
	var arquivo := FileAccess.open(caminho + ".tmp", FileAccess.WRITE)
	if not arquivo:
		return false
	var bytes := var_to_bytes(dados)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	var ok := arquivo.store_buffer(hash.finish()) and arquivo.store_buffer(bytes)
	arquivo.close()
	return ok and DirAccess.rename_absolute(caminho + ".tmp", caminho) == OK

static func ler(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if not arquivo or arquivo.get_length() <= 32:
		return {}
	var soma := arquivo.get_buffer(32)
	var bytes := arquivo.get_buffer(arquivo.get_length()-32)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	if hash.finish() != soma:
		return {}
	var d = bytes_to_var(bytes)
	if not d is Dictionary or d.get("versao") != 1 or not d.has_all([
		"estoque","fe","alinhamento","camera","tutu","tempo","obras","fontes",
		"pessoas","nivel","nascimento","chuvas","bolas"]):
		return {}
	for f in d.fontes:
		if f.modelo not in MODELOS:
			return {}
	return d
