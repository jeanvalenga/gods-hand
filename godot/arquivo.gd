extends RefCounted

const MODELOS = ["arvore", "arvore_b", "pinheiro", "frutifera", "pedra"]
const Cidade = preload("res://cidade.gd")
const Praca = preload("res://praca.gd")
# T1 · Versão 2: o que é do deus fica em "deus" e o que é de cada cidade em "cidades".
# Saves da versão 1 (tudo no topo) são convertidos ao ler, para a cidade do jogador.
# 3: escala B (21 dez). Saves 1 e 2 guardam tamanhos e posições da escala antiga e não abrem.
const VERSAO = 3
# Antes da 2.2.7 só o trabalho feito era gravado.
const TRABALHO_ANTIGO = {"Casa":9.0, "Santuário":10.0, "Totem":8.0, "Armazém":14.0}

# Índice da obra do campo no histórico, ou -1 se ele já saiu.
static func obra_do_campo(v, campo) -> int:
	var h: Array = v.construcao.historico
	for i in h.size():
		if h[i].tipo == "Campo" and campo in v.campos.lista and h[i].modelo == campo.no:
			return i
	return -1

static func capturar(v) -> Dictionary:
	var r = v.rotinas
	var t = v.tutu
	var cidade: Dictionary = v.cidade.dados()
	cidade.estoque = v.cidade.estoque.duplicate()
	# Começando do zero (mapa 5) não há armazém, celeiro nem mural de fábrica: o que existir vai nas obras.
	if v.armazens.inicial:
		cidade.armazem_inicial = v.armazens.dados(v.armazens.inicial)
	# 3B: comida e lugar do celeiro inicial (saves sem o campo ganham o celeiro com 60 ao abrir).
	if v.celeiros.inicial:
		cidade.celeiro_inicial = v.celeiros.dados(v.celeiros.inicial)
		cidade.celeiro_inicial.pose = v.celeiros.inicial.transform
	if not v.do_zero():
		cidade.marco = v.oficios.marco.position
	cidade.familias = v.familias.dados()
	cidade.desejos = v.desejos.dados()
	# 3E: a refeição em andamento.
	cidade.refeicao = v.celeiros.dados_da_refeicao()
	# 4D: há quanto tempo a vila passa fome e se a crise já devolveu o jogo a 1×.
	if not v.celeiros.dados_da_fome().is_empty():
		cidade.fome = v.celeiros.dados_da_fome()
	if t.armazem:
		var s = v.armazens.saldo(t.armazem,"madeira")
		cidade.entrega_tutu = {alvo=t.armazem.position, caminho=t.caminho.duplicate(), vagas=s.entradas.get(t.get_instance_id(),0)}
	cidade.pilhas = []
	var indices := {}
	for n in v.lenha.pilhas:
		indices[n] = cidade.pilhas.size()
		cidade.pilhas.append({tipo=v.lenha.pilhas[n].tipo, corpo=corpo(v,n), quantidade=v.lenha.pilhas[n].quantidade, patio=n.get_meta("patio")})
		# Revisão do GPT da Rodada D: o dono da pilha do pátio (posição do armazém) volta com o save.
		if n.has_meta("patio_de"):
			cidade.pilhas.back().patio_de = n.get_meta("patio_de")
		if n.get_meta("kit", false):
			cidade.pilhas.back().kit = true
	cidade.obras = []
	cidade.pessoas = []
	var dados := {
		versao=VERSAO, mapa=v.mapa, deus=v.deus.dados(), cidades=[cidade], cidade_do_jogador=v.cidade.id,
		missoes=[v.lume,v.brasa,v.entregas], arremessou=t.arremessou,
		camera=[v.alvo,v.altura_vista,v.distancia,v.giro,v.inclinacao],
		tutu=[t.corpo.transform,t.recente,t.seguir,t.espera],
		tempo=v.tempo, fontes=[], chuvas=[], bolas=[], flores=v.milagres.flores_salvas(),
		# Item 13: alturas do chão aplainado (só os vértices que mudaram) e os cortes feitos.
		chao=v.relevo.salvar(),
		# 3A: hora do céu e dias do ciclo de 20 min (saves sem o campo começam no dia inicial).
		ciclo=v.ciclo.dados()
	}
	# Recanto do Tutu: o que ele faz lá e as esperas (saves sem o campo abrem com ele à toa).
	if not v.recanto.dados().is_empty():
		dados.recanto = v.recanto.dados()
	for chuva in v.milagres.chuvas:
		dados.chuvas.append({
			centro=chuva.centro, tempo=chuva.tempo, espera=chuva.espera, total=chuva.total, limite=chuva.limite,
			espera_flor=chuva.espera_flor, total_flores=chuva.total_flores,
			# 4B.1: os campos que esta chuva já adiantou, pela obra deles.
			util=chuva.util,
			campos=chuva.campos.map(func(c): return obra_do_campo(v, c)).filter(func(i): return i >= 0)
		})
	for n in v.voos:
		if n not in v.caixas:
			dados.bolas.append(corpo(v,n))
	for o in v.construcao.historico:
		var d := {tipo=o.tipo, transform=o.modelo.transform, lote=o.lote, feito=o.feito}
		if o.has("trilha"):
			d.pontos = o.trilha
			d.feitos = o.feitos.duplicate()
			d.pagos = o.pagos.duplicate()
			d.piso = o.piso
			if o.get("sobre_terra", false):
				d.sobre_terra = true
		else:
			d.total = o.total
			d.entregue = o.entregue.duplicate()
			if o.has("alinhou"):
				d.alinhou = o.alinhou
		if o.modelo in v.armazens.locais:
			d.armazem = v.armazens.dados(o.modelo)
		if o.modelo in v.celeiros.locais:
			d.celeiro = v.celeiros.dados(o.modelo)
		if v.campos.de(o.modelo):
			d.campo = v.campos.dados(v.campos.de(o.modelo))
		if o.has("base"):
			d.base = o.base.duplicate()
		cidade.obras.append(d)
	var casas: Array = v.construcao.casas_em_ordem()
	var cortes := {}
	for m in r.moradores:
		var dados_corpo := corpo(v, m.corpo)
		if m.estado == "caido":
			# Salvar caído como em pé, para não voltar inclinado nem flutuando.
			dados_corpo.pose = Transform3D(Basis.from_euler(Vector3(0, m.corpo.rotation.y, 0)).scaled(m.corpo.scale), m.chao_queda)
		elif m.cambaleio > 0:
			# Item 27: cambaleando, grava em pé.
			dados_corpo.pose = Transform3D(Basis.from_euler(Vector3(0, m.corpo.rotation.y, 0)).scaled(m.corpo.scale), m.corpo.position)
		# R13: índice da casa onde mora; -1 sem casa.
		cidade.pessoas.append({casa=casas.find(m.casa.get_parent()) if m.casa else -1, corpo=dados_corpo,
			variante=m.corpo.get_meta("variante"), tipo=m.tipo, segurando=m.corpo == t.carga, carga=m.carga, madeira=m.madeira, viagens=m.viagens, rezou=m.ja_rezou})
		if m.madeira > 0 and m.material != "madeira":
			cidade.pessoas.back().material = m.material
		# 3D: trigo nas costas. Quem estava no campo ou na entrega volta em pé no lugar e retoma sozinho.
		if m.trigo > 0:
			cidade.pessoas.back().trigo = m.trigo
			if m.trigo_do_kit:
				cidade.pessoas.back().trigo_do_kit = true
		# 4A: ofício (vazio é livre) e o campo onde o agricultor foi solto, pela obra dele.
		cidade.pessoas.back().oficio = m.oficio
		# 4B: a idade (a data de nascimento é refeita ao abrir), o sexo e se ainda mora onde cresceu.
		cidade.pessoas.back().idade = v.familias.idade(m)
		cidade.pessoas.back().mulher = m.mulher
		# Quem fez 10 min e ainda não passou pela conferência já vai como o jovem que é.
		if m.filho or (m.crianca and m.casa and v.familias.idade(m) >= v.familias.INFANCIA):
			cidade.pessoas.back().filho = true
		# 4C: número, pais, par, gravidez, recuperação e luto.
		cidade.pessoas.back().merge(v.familias.dados_de(m))
		# 4F: em que idade envelhece e morre, e se já é idoso.
		cidade.pessoas.back().merge(v.velhice.dados_de(m))
		# 4E: há quanto está acordado e, dormindo, até onde esta cama descansa.
		cidade.pessoas.back().sono = v.sono.dados_de(m)
		if m.campo_preferido:
			var i := obra_do_campo(v, m.campo_preferido)
			if i >= 0:
				cidade.pessoas.back().campo_preferido = i
		if not m.frete.is_empty() or (m.trecho >= 0 and m.madeira > 0 and not m.obra.is_empty()):
			cidade.pessoas.back().frete = v.suprimentos.dados(m,indices)
			# Remover a chave transitória. A viagem recria a reserva com o novo id.
			if not m.frete.is_empty() and not m.frete.retirado and m.frete.n in v.armazens.locais:
				var local = cidade.get("armazem_inicial")
				if m.frete.n != v.armazens.inicial:
					for obra in cidade.obras:
						if obra.has("armazem") and obra.transform.origin == m.frete.n.position:
							local = obra.armazem
							break
				local[m.frete.tipo].reservas.erase(m.get_instance_id())
			continue
		# Uma reserva por árvore. O índice da pessoa vale apenas neste save.
		if m.meta_corte > 0 and m.fonte in r.reservas and m.estado in ["sair", "buscar", "trabalhar"] \
				and m.fonte != v.segurado and m.fonte != t.carga and m.fonte not in v.voos \
				and m.corpo != v.segurado and m.corpo != t.carga and m.corpo not in v.voos:
			cortes[m.fonte] = {
				pessoa=cidade.pessoas.size()-1, meta=m.meta_corte, estado=m.estado,
				tempo=m.tempo, caminho=m.caminho.duplicate(), alvo=m.alvo,
				saida=m.depois_de_sair.duplicate(true)}
		# O índice da pilha e a pessoa substituem os IDs transitórios do motor.
		if m.fonte in indices or (m.estado == "entregar" and (m.carga > 0 or m.madeira > 0)):
			cidade.pessoas.back().transporte = {
				vagas=m.entrega.entradas.get(m.get_instance_id(),0) if m.entrega else 0,
				pilha=indices.get(m.fonte,-1), reservado=m.saldo.reservas.get(m.get_instance_id(),0) if m.saldo else 0,
				estado=m.estado, tempo=m.tempo, caminho=m.caminho.duplicate(), alvo=m.alvo,
				saida=m.depois_de_sair.duplicate(true)}
		if m.estado in ["voltar", "entrar", "em_casa", "sair", "praca"] and m.corpo != v.segurado and m.corpo != t.carga and m.corpo not in v.voos:
			cidade.pessoas.back().visita = {estado=m.estado, sem_tarefa=m.sem_tarefa, tempo=m.tempo, caminho=m.caminho.duplicate(), alvo=m.alvo}
	for n in r.reservas.keys() + v.milagres.brotos.keys():
		dados.fontes.append({modelo=n.scene_file_path.get_file().get_basename(),
			corpo=corpo(v,n), reserva=r.reservas.get(n,0),
			fogo=v.milagres.incendios.get(n,{}).get("tempo",0),
			broto=v.milagres.brotos.get(n,-1.0), carga=n == t.carga})
		if n in cortes:
			dados.fontes.back().corte = cortes[n]
		# Revisão do GPT da Rodada D (item 24): o tempo que falta pro tronco caído virar serviço.
		if n in v.lenha.caidas and n.has_meta("caiu_em"):
			var falta: float = r.CAIDA_VIRA_SERVICO - (r.relogio - float(n.get_meta("caiu_em")))
			if falta > 0:
				dados.fontes.back().caida_espera = falta
	return dados

static func corpo(v, n: Node3D) -> Dictionary:
	var pose := n.transform
	if n == v.segurado:
		pose = v.pose_original
	var dados := {pose=pose, voo=v.voos.get(n)}
	# Pego no ar e salvo na mão: volta a cair de onde foi pego.
	if n == v.segurado and v.pego_no_ar:
		dados.voo = Vector3.ZERO
	# R14: giro do corpo rígido no meio da queda; a velocidade já vai em voo.
	if n in v.arvores.corpos:
		dados.giro = v.arvores.giro_de(n)
	if n.has_meta("do_tutu"):
		dados.do_tutu = true
	return dados

static func posicionar(v, n: Node3D, d: Dictionary) -> void:
	n.transform = d.pose
	if d.voo != null:
		v.voos[n] = d.voo
		if d.get("do_tutu", false):
			n.set_meta("do_tutu", true)
		if d.has("giro"):
			v.arvores.giros_pendentes[n] = d.giro

# A cidade do jogador num save já lido (versão 2).
static func cidade_do_jogador(d: Dictionary) -> Dictionary:
	for c in d.cidades:
		if c.id == d.get("cidade_do_jogador", Cidade.ID_DO_JOGADOR):
			return c
	return d.cidades[0]

# Devolve true só se chegou ao fim: um erro no meio para a função e devolve false.
static func restaurar(v, d: Dictionary) -> bool:
	var r = v.rotinas
	var t = v.tutu
	var cidade := cidade_do_jogador(d)
	# 4B: o relógio volta antes das pessoas, porque a idade é contada por ele.
	v.ciclo.carregar(d.get("ciclo"))
	# Save de antes da 3A: o tempo de jogo era o da simulação.
	if not d.has("ciclo"):
		v.ciclo.simulado = d.tempo
	for n in r.reservas.keys():
		v.remover_arvore(n)
	# Item 13: o chão aplainado volta antes de tudo (obras, pilhas e aldeões pousam nele). Saves sem o campo: chão original.
	v.relevo.restaurar(d.get("chao"))
	# 2.8: casas iniciais demolidas saem antes das obras e dos moradores (índice das casas).
	for nome in cidade.get("demolidos", []):
		v.construcao.demolicao.tirar_do_cenario(nome)
	# As flores da chuva voltam antes das obras, para as estradas limparem as que ficaram embaixo.
	v.milagres.restaurar_flores(d.get("flores", []))
	for o in cidade.obras:
		if o.tipo in TRABALHO_ANTIGO:
			var total: float = v.construcao.fichas[o.tipo].trabalho
			var anterior: float = o.get("total",TRABALHO_ANTIGO[o.tipo])
			if anterior != total:
				o = o.duplicate()
				o.feito = clampf(o.feito / anterior,0.0,1.0) * total
		elif o.tipo == "Estrada" and not o.has("piso"):
			# Save de antes da estrada de terra: tudo era de ladrilho.
			o = o.merged({piso = "ladrilho"})
		v.construcao.restaurar(o)
		if o.has("armazem"):
			v.armazens.restaurar(v.construcao.historico.back().modelo,o.armazem)
		if o.has("celeiro"):
			v.celeiros.restaurar(v.construcao.historico.back().modelo,o.celeiro)
		if o.has("campo"):
			v.campos.restaurar(v.campos.de(v.construcao.historico.back().modelo),o.campo)
	var pilhas := []
	for item in cidade.get("pilhas", []):
		var n = v.lenha.criar(item.corpo.pose.origin,item.quantidade,item.patio,item.get("tipo","madeira"),item.get("kit",false))
		if item.has("patio_de"):
			n.set_meta("patio_de", item.patio_de)
		posicionar(v,n,item.corpo)
		pilhas.append(n)
	# 3B: o celeiro inicial volta no lugar e com a comida do save. Save de antes da 3B: ganha o celeiro
	# com 60; se o lugar dele já tem prédio, obra, estrada ou pilha, ele vai pro lugar livre mais perto
	# (depois das pilhas do save, para enxergar as do pátio).
	if cidade.has("celeiro_inicial"):
		var celeiro = cidade.celeiro_inicial
		var n: Node3D = v.celeiros.inicial
		if not n.transform.is_equal_approx(celeiro.pose):
			var p: Transform3D = celeiro.pose
			v.celeiros.mover_inicial(p.origin, p.basis.orthonormalized().get_euler().y, v.celeiros.lote_de(n))
		v.celeiros.restaurar(n, celeiro)
	elif v.celeiros.inicial:
		v.celeiros.restaurar(v.celeiros.inicial, {comida=v.celeiros.INICIAL})
		v.celeiros.acomodar_inicial()
	v.celeiros.restaurar_refeicao(cidade.get("refeicao"))
	v.celeiros.restaurar_fome(cidade.get("fome"))
	# Saves da 3C guardavam os três campos do mapa à parte: viram campos normais (Jean, 22 dez à noite).
	v.campos.converter_do_mapa(cidade.get("campos_iniciais"))
	var casas: Array = v.construcao.casas_em_ordem()
	for antigo in r.moradores:
		v.caixas.erase(antigo.corpo)
		antigo.corpo.queue_free()
	r.moradores.clear()
	for i in cidade.pessoas.size():
		var p = cidade.pessoas[i]
		var entrada = v.construcao.ponto_de_uso(casas[p.casa], "entrada") if p.casa >= 0 and p.casa < casas.size() else null
		var m = r.registrar(v.criar_aldeao(p.corpo.pose.origin, p.get("variante", i)), entrada, p.get("tipo",""))
		if p.has("idade"):
			v.familias.definir(m, p.get("mulher", false), p.idade)
			m.filho = p.get("filho", false) and not m.crianca
		v.familias.restaurar_pessoa(m, p)
		v.velhice.restaurar(m, p.get("vida"))
		if p.get("segurando",false):
			t.carga = m.corpo
			t.segurar = 1.3
		var escala: Vector3 = m.corpo.scale
		posicionar(v,m.corpo,p.corpo)
		m.corpo.scale = escala
		m.carga = p.carga
		m.madeira = p.get("madeira", 0)
		m.material = p.get("material", "madeira")
		m.trigo = p.get("trigo", 0)
		m.trigo_do_kit = p.get("trigo_do_kit", false)
		m.viagens = p.viagens
		m.ja_rezou = p.rezou
		if p.has("oficio") and not m.crianca:
			var preferido: int = p.get("campo_preferido", -1)
			v.oficios.dar(m, p.oficio, v.campos.de(v.construcao.historico[preferido].modelo) if preferido >= 0 else null)
		r.mostrar_pacote(m)
		if p.has("transporte"):
			var tarefa = p.transporte
			if tarefa.pilha >= 0:
				v.lenha.atribuir(m, pilhas[tarefa.pilha], tarefa.reservado)
			m.estado = tarefa.estado
			m.caminho = tarefa.caminho.duplicate()
			m.alvo = tarefa.alvo
			m.tempo = tarefa.tempo
			m.depois_de_sair = tarefa.saida.duplicate(true)
			m.animar("Man_Clapping" if m.estado == "trabalhar" else "Man_Walk")
		elif p.has("visita"):
			m.estado = p.visita.estado
			m.sem_tarefa = p.visita.get("sem_tarefa",false)
			m.tempo = p.visita.tempo
			m.caminho = p.visita.caminho
			m.alvo = p.visita.alvo
			m.corpo.visible = m.estado != "em_casa"
			m.animar("Man_Sitting" if m.estado == "praca" else "Man_Walk" if m.corpo.visible else "Man_Idle")
		v.sono.restaurar(m, p.get("sono"))
	# R13: saves antigos punham mais de três numa casa (nascimento em casa sorteada). Redistribuir.
	r.migrar_moradias()
	# 4B: save sem idades. Todos adultos, homens e mulheres alternados, sempre do mesmo jeito.
	if not cidade.pessoas.any(func(p): return p.has("idade")):
		v.familias.repartir()
	v.familias.carregar(cidade.get("familias", {}), cidade.pessoas)
	# R17: o caminho da porta é refeito a partir das casas e das ruas do save.
	v.construcao.atualizar_caminhos()
	var cortes := {}
	var esperas := {}
	for f in d.fontes:
		# Jean, 26 dez: árvore e pedra que acabaram somem (`vila.esgotar`). Nos saves de antes elas ficaram de pé.
		if f.reserva <= 0 and f.broto < 0 and not f.carga:
			continue
		var n = load("res://modelos/%s.glb" % f.modelo).instantiate()
		v.add_child(n)
		v.registrar(n)
		posicionar(v,n,f.corpo)
		if f.broto >= 0:
			v.milagres.brotos[n] = f.broto
		else:
			r.reservas[n] = f.reserva
			if f.has("caida_espera"):
				esperas[n] = f.caida_espera
			if f.has("corte"):
				cortes[n] = f.corte
		if f.fogo > 0:
			v.milagres.incendiar(n,f.fogo)
		if f.carga:
			t.carga = n
	for chuva in d.chuvas:
		v.milagres.chover(chuva.centro)
		v.milagres.chuvas.back().merge(chuva,true)
		var molhados: Array = chuva.get("campos",[]).map(func(i): return v.construcao.historico[i].modelo)
		if not chuva.has("campos"):
			# Save de antes da 4B.1 com a chuva caindo: o campo marcado já tinha avançado e a chuva já tinha contado.
			for i in cidade.obras.size():
				if cidade.obras[i].get("campo",{}).get("chuva",false):
					molhados.append(v.construcao.historico[i].modelo)
			v.milagres.chuvas.back().util = true
		v.milagres.chuvas.back().campos = molhados.map(func(n): return v.campos.de(n)).filter(func(c): return c != null)
		v.milagres.chuvas.back().vapor.atualizar(chuva.tempo)
	for bola in d.bolas:
		posicionar(v,v.milagres.bola_de_fogo(bola.pose.origin),bola)
	var progresso = d.get("missoes",[0,0,0])
	v.lume = progresso[0]
	v.brasa = progresso[1]
	v.entregas = progresso[2]
	t.arremessou = d.get("arremessou",false)
	# Como antes da T1: estoque, fé e alinhamento valem por último, depois de refazer as obras.
	v.cidade.carregar(cidade)
	if v.armazens.inicial:
		v.armazens.restaurar(v.armazens.inicial,cidade.get("armazem_inicial",{}))
	for i in cidade.pessoas.size():
		var m = r.moradores[i]
		if cidade.pessoas[i].has("frete"):
			v.suprimentos.restaurar(m,cidade.pessoas[i].frete,pilhas)
		elif m.estado == "entregar":
			var n = v.armazens.proximo(r.plano(m.alvo),0.1)
			if n:
				m.entrega = v.armazens.saldo(n,m.leva())
				m.entrega.reservar_entrada(m.get_instance_id(),cidade.pessoas[i].transporte.get("vagas",m.carga))
	if cidade.has("entrega_tutu") and t.carga in r.reservas:
		var e = cidade.entrega_tutu
		var n = v.armazens.proximo(r.plano(e.alvo),0.1)
		if n:
			t.reservar_entrega(n,e.vagas,e.caminho.duplicate())
	v.deus.carregar(d.deus)
	v.oficios.mostrar_marco()
	v.tempo = d.tempo
	v.rotinas.noite = v.ciclo.noite()
	v.ceu.atualizar(0.0)
	t.corpo.transform = d.tutu[0]
	t.recente = d.tutu[1]
	t.seguir = d.tutu[2]
	t.espera = d.tutu[3]
	v.fixos[v.indice_tutu] = Rect2(r.plano(t.corpo.position),Vector2.ZERO).grow(t.RAIO)
	v.recanto.restaurar(d.get("recanto", {}))
	v.realocar_fontes()
	for n in r.reservas:
		# Saves antigos (sem o campo) deixam o tronco disponível na hora, como antes.
		if n in esperas:
			n.set_meta("caiu_em", r.relogio - (r.CAIDA_VIRA_SERVICO - esperas[n]))
		v.lenha.marcar(n, true)
	# 4A: lugar do marco (saves sem o campo: ponto livre mais perto do lugar dele).
	if v.do_zero():
		pass
	elif cidade.has("marco"):
		if not v.oficios.marco.position.is_equal_approx(cidade.marco):
			v.oficios.mover_marco(cidade.marco)
	else:
		v.oficios.acomodar_marco()
	# Árvore dos Desejos: os pedidos e, no save de antes dela, um lugar livre perto da praça.
	v.desejos.restaurar(cidade.get("desejos"))
	# Só retomar após remontar a ilha. Se a árvore mudou de lugar ou ficou
	# indisponível, o aldeão mantém a carga e volta à rotina normal.
	for n in cortes:
		# A Árvore dos Desejos pode ter tirado do lugar dela a árvore que ele cortava.
		if n not in r.reservas:
			continue
		var tarefa: Dictionary = cortes[n]
		var m = r.moradores[tarefa.pessoa]
		if n in v.voos or n == t.carga or n in v.milagres.incendios or n in v.lenha.caidas \
				or n.position != tarefa.saida.get("alvo", tarefa.alvo) or m.tipo != "madeira" \
				or m.carga >= tarefa.meta or tarefa.meta - m.carga > r.reservas[n]:
			continue
		m.fonte = n
		m.meta_corte = tarefa.meta
		m.estado = tarefa.estado
		m.tempo = tarefa.tempo
		m.caminho = tarefa.caminho.duplicate()
		m.alvo = tarefa.alvo
		m.depois_de_sair = tarefa.saida.duplicate(true)
		m.animar("Man_Clapping" if m.estado == "trabalhar" else "Man_Walk")
	# 4A: save de antes dos ofícios. Depois das tarefas, para quem já estava num serviço ficar nele.
	if not cidade.pessoas.any(func(p): return p.has("oficio")):
		v.oficios.migrar(v.campos.lista.size())
	# 4C: save de antes dos casais.
	if not cidade.pessoas.any(func(p): return p.has("id")):
		v.familias.converter()
	# Save de antes da Essência: os marcos que a vila já cumpriu, uma vez.
	if not d.deus.has("marcos"):
		v.essencia.reconhecer()
	for i in 5:
		v.set(["alvo","altura_vista","distancia","giro","inclinacao"][i], d.camera[i])
	v.atualizar_camera()
	t.atualizar_painel()
	return true

static func gravar(caminho: String, dados: Dictionary) -> bool:
	# Um erro em capturar() devolve um dicionário vazio: nunca trocar um save bom por ele.
	if not dados.has("versao") or (dados.versao > 1 and not dados.has("cidades")):
		return false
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

static func abrir(caminho: String) -> Dictionary:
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
	return d if d is Dictionary else {}

# Item 1: mapa inicial do save. Sem save, o atual; save sem o campo é de antes do mapa novo.
static func mapa_de(d: Dictionary) -> int:
	if d.is_empty():
		return load("res://avora.gd").mapa_de_partida
	var mapa = d.get("mapa", 1)
	return mapa if mapa is int else 1

# A praça redonda do save (mapa 4 em diante); vazio nos outros, que tiram a deles do número do mapa.
static func praca_de(d: Dictionary) -> Dictionary:
	return cidade_do_jogador(d).get("praca", {}) if d.has("cidades") and mapa_de(d) >= Praca.MAPA_DA_REDONDA else {}

# Save íntegro de antes da escala B (versão 1 ou 2): não abre, mas a tela inicial avisa.
static func antigo(caminho: String) -> bool:
	var versao = abrir(caminho).get("versao")
	return versao is int and versao < VERSAO

static func ler(caminho: String) -> Dictionary:
	var d := abrir(caminho)
	if d.is_empty():
		return {}
	if d.get("versao") == 1:
		if not d.has_all(["estoque","fe","alinhamento","camera","tutu","tempo","obras","fontes",
				"pessoas","nivel","nascimento","chuvas","bolas"]):
			return {}
		d = converter_v1(d)
	if d.get("versao") != VERSAO or not d.has_all(["deus","cidades","camera","tutu","tempo","fontes","chuvas","bolas"]):
		return {}
	if d.has("recanto") and not load("res://recanto.gd").valido(d.recanto):
		return {}
	if not d.deus is Dictionary or not d.deus.has_all(["fe","alinhamento"]) or not preload("res://deus.gd").valido(d.deus) or not d.cidades is Array or d.cidades.is_empty():
		return {}
	for c in d.cidades:
		if not c is Dictionary or not c.has_all(["id","dono","estoque","pessoas","obras","nivel","nascimento"]):
			return {}
		if c.has("entrega_tutu"):
			var e = c.entrega_tutu
			if not e is Dictionary or not e.get("alvo") is Vector3 or not e.get("caminho") is PackedVector2Array or not e.get("vagas") is int:
				return {}
		if c.has("demolidos") and (not c.demolidos is Array or c.demolidos.any(func(nome): return not nome is String)):
			return {}
		if c.has("celeiro_inicial") and (not comida_valida(c.celeiro_inicial) or not c.celeiro_inicial.get("pose") is Transform3D):
			return {}
		if c.has("campo_verde_dado") and not c.campo_verde_dado is bool:
			return {}
		if c.has("marco") and not (c.marco is Vector3 and c.marco.is_finite()):
			return {}
		# A praça do mapa novo não sai de lugar nenhum além daqui. Nos mapas de antes, um campo desses não é nosso.
		if (mapa_de(d) >= Praca.MAPA_DA_REDONDA or c.has("praca")) and not (Praca.valida(c.get("praca")) and Praca.cabe(c.praca.centro, c.praca.raio, load("res://chao.gd").altura_de_fabrica)):
			return {}
		# Do zero (mapa 5) não existe armazém, celeiro nem mural de fábrica; antes dele, poço e mural não eram obra.
		var do_zero: bool = mapa_de(d) >= load("res://avora.gd").MAPA_DO_ZERO
		if do_zero and ["armazem_inicial", "celeiro_inicial", "marco"].any(func(chave): return c.has(chave)):
			return {}
		if not do_zero and c.obras is Array and c.obras.any(func(o): return o is Dictionary and o.get("tipo") in ["Poço", "Mural"]):
			return {}
		if c.has("socorro") and not (c.socorro is int and c.socorro >= 0 and c.socorro <= load("res://campos.gd").SOCORRO):
			return {}
		if c.has("refeicao") and not load("res://celeiros.gd").refeicao_valida(c.refeicao):
			return {}
		if c.has("desejos") and not load("res://desejos.gd").valido(c.desejos):
			return {}
		if c.has("fome") and not load("res://celeiros.gd").fome_valida(c.fome):
			return {}
		if c.has("campos_iniciais") and (not c.campos_iniciais is Array or c.campos_iniciais.any(func(x): return not load("res://campos.gd").valido(x))):
			return {}
		var locais := []
		if c.has("armazem_inicial"):
			locais.append(c.armazem_inicial)
		for obra in c.obras:
			if obra.has("total") and (typeof(obra.total) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(obra.total) or obra.total<=0):
				return {}
			if obra.has("pagos") and (not obra.pagos is Array or obra.pagos.size()!=obra.feitos.size()):
				return {}
			if obra.has("piso") and not load("res://construcao.gd").PISOS.has(obra.piso):
				return {}
			if obra.has("sobre_terra") and not (obra.sobre_terra is bool and obra.get("piso") == "ladrilho"):
				return {}
			if obra.has("entregue"):
				for tipo in ["madeira","pedra"]:
					if not obra.entregue is Dictionary or not obra.entregue.get(tipo) is int or obra.entregue[tipo]<0:
						return {}
			if obra.has("alinhou") and not obra.alinhou is int:
				return {}
			if obra.has("armazem"):
				if obra.tipo != "Armazém" or obra.feito < obra.get("total",TRABALHO_ANTIGO["Armazém"]):
					return {}
				locais.append(obra.armazem)
			if obra.has("celeiro") and (obra.tipo != "Celeiro" or not obra.has("total") or obra.feito < obra.total or not comida_valida(obra.celeiro)):
				return {}
			if obra.has("campo") and (obra.tipo != "Campo" or not obra.has("total") or obra.feito < obra.total or not load("res://campos.gd").valido(obra.campo)):
				return {}
		for local in locais:
			if not local is Dictionary:
				return {}
			for tipo in ["madeira","pedra"]:
				var s = local.get(tipo)
				if not s is Dictionary or not s.get("quantidade") is int or s.quantidade < 0 or not s.get("reservas") is Dictionary:
					return {}
				var livre: int = s.quantidade
				for qtd in s.reservas.values():
					if not qtd is int or qtd <= 0 or qtd > livre:
						return {}
					livre -= qtd
		var saldos := []
		for item in c.get("pilhas", []):
			if not item is Dictionary or item.get("tipo","madeira") not in ["madeira","pedra","trigo"] or not item.has_all(["corpo","quantidade","patio"]) or not item.quantidade is int or item.quantidade < 1 or item.quantidade > load("res://madeira.gd").LIMITES[item.get("tipo","madeira")]:
				return {}
			if item.has("patio_de") and not item.patio_de is Vector2:
				return {}
			if item.has("kit") and not (item.kit is bool and item.get("tipo") == "trigo"):
				return {}
			saldos.append(item.quantidade)
		if c.has("automatico") and not load("res://automatico.gd").valido(c.automatico):
			return {}
		if c.has("familias") and not familias_validas(c.familias):
			return {}
		var ids := {}
		for pessoa in c.pessoas:
			# 4C: ou todos têm número, sem repetir, ou ninguém tem.
			if not familia_valida(pessoa) or (pessoa.has("id") != c.pessoas[0].has("id")) or ids.has(pessoa.get("id")) and pessoa.has("id"):
				return {}
			ids[pessoa.get("id")] = true
			if pessoa.has("trigo") and (not pessoa.trigo is int or pessoa.trigo < 1 or pessoa.trigo > load("res://campos.gd").CARGA):
				return {}
			if pessoa.has("oficio") and not (pessoa.oficio is String and load("res://oficios.gd").NOMES.has(pessoa.oficio)):
				return {}
			if pessoa.has("idade") and not (pessoa.idade is float and is_finite(pessoa.idade) and pessoa.idade >= 0.0):
				return {}
			if pessoa.has("vida") and not load("res://velhice.gd").valido(pessoa.vida):
				return {}
			if pessoa.has("sono") and not load("res://sono.gd").valido(pessoa.sono):
				return {}
			if ["mulher", "filho", "trigo_do_kit"].any(func(chave): return pessoa.has(chave) and not pessoa[chave] is bool):
				return {}
			if pessoa.has("material") and pessoa.material not in ["madeira", "pedra"]:
				return {}
			if pessoa.has("campo_preferido") and not (pessoa.campo_preferido is int and pessoa.campo_preferido >= 0 and pessoa.campo_preferido < c.obras.size()):
				return {}
			if pessoa.has("frete"):
				var f = pessoa.frete
				if not f is Dictionary or not f.has_all(["obra","estado","caminho","alvo","saida","posto","trecho"]) or not f.obra is int or f.obra<0 or f.obra>=c.obras.size() or not f.caminho is PackedVector2Array:
					return {}
				if f.has("tipo"):
					if f.tipo not in ["madeira","pedra"] or not f.get("qtd") is int or f.qtd<1 or f.qtd>4 or not f.get("destino") is Vector3 or not f.get("retirado") is bool:
						return {}
					if not f.retirado:
						if not f.get("local") is Vector3 or not f.get("pilha") is int or f.pilha < -1 or f.pilha >= saldos.size():
							return {}
						# Material de armazém pede um armazém.
						if f.pilha == -1 and do_zero and locais.is_empty():
							return {}
						if f.pilha>=0:
							saldos[f.pilha] -= f.qtd
							if saldos[f.pilha]<0:
								return {}
			if not pessoa.has("transporte"):
				continue
			var t = pessoa.transporte
			if not t is Dictionary or not t.has_all(["pilha","reservado","estado","tempo","caminho","alvo","saida"]) or not t.pilha is int or not t.reservado is int:
				return {}
			if t.pilha == -1 and t.estado == "entregar" and t.reservado == 0 and t.get("vagas",0) is int and t.get("vagas",0)>=0:
				continue
			if t.pilha < 0 or t.pilha >= saldos.size() or t.reservado < 1 or t.reservado > saldos[t.pilha]:
				return {}
			saldos[t.pilha] -= t.reservado
	for chuva in d.chuvas:
		if not chuva.get("util", false) is bool:
			return {}
		if chuva.has("campos") and (not chuva.campos is Array or chuva.campos.any(func(i): return not i is int or i < 0 or i >= cidade_do_jogador(d).obras.size())):
			return {}
	var pessoas: Array = cidade_do_jogador(d).pessoas
	var ocupados := {}
	for f in d.fontes:
		if f.modelo not in MODELOS:
			return {}
		if f.has("caida_espera") and not (f.caida_espera is float and f.caida_espera >= 0.0 and f.caida_espera <= 60.0):
			return {}
		if f.has("corte"):
			var t = f.corte
			if not t is Dictionary or not t.has_all(["pessoa","meta","estado","tempo","caminho","alvo","saida"]):
				return {}
			if not t.pessoa is int or t.pessoa < 0 or t.pessoa >= pessoas.size() or t.pessoa in ocupados \
					or pessoas[t.pessoa].has("transporte") or f.modelo == "pedra" \
					or not t.meta is int or t.meta < 1 or t.meta > load("res://madeira.gd").CARGA \
					or t.estado not in ["sair","buscar","trabalhar"] or not t.tempo is float \
					or not t.caminho is PackedVector2Array or not t.alvo is Vector3 or not t.saida is Dictionary:
				return {}
			if t.estado == "sair" and (t.saida.get("estado") != "buscar" or not t.saida.get("alvo") is Vector3 or not t.saida.get("caminho") is PackedVector2Array):
				return {}
			ocupados[t.pessoa] = true
	return d

static func tempo_valido(x, ate: float) -> bool:
	return x is float and is_finite(x) and x <= ate

# O descanso da mãe cresce a cada filho (familias.descanso): folga larga, de um dia.
const ESPERA_MAXIMA := 86400.0

# 4C: número, pais, par, gravidez, descanso, filhos e luto de uma pessoa.
static func familia_valida(p: Dictionary) -> bool:
	for chave in ["id", "par"]:
		if p.has(chave) and not (p[chave] is int and p[chave] > 0):
			return false
	if p.has("pais") and not (p.pais is Array and p.pais.size() <= 2 and p.pais.all(func(x): return x is int and x >= 0)):
		return false
	if p.has("gravidez") and not (p.gravidez is Dictionary and p.gravidez.get("pai") is int and tempo_valido(p.gravidez.get("falta"), 3600.0)):
		return false
	if p.has("filhos") and not (p.filhos is int and p.filhos >= 0 and p.filhos < 1000):
		return false
	if p.has("espera") and not (tempo_valido(p.espera, ESPERA_MAXIMA) and p.espera >= 0.0):
		return false
	return (not p.has("pronto") or tempo_valido(p.pronto, ESPERA_MAXIMA)) and (not p.has("luto") or tempo_valido(p.luto, 3600.0))

static func familias_validas(d) -> bool:
	return d is Dictionary and d.get("proximo") is int and ["sem_saida", "secreta", "saida"].all(func(chave): return d.get(chave) is float and is_finite(d[chave]))

# 3B: {comida: int de 0 a 500}.
static func comida_valida(d) -> bool:
	return d is Dictionary and d.get("comida") is int and d.comida >= 0 and d.comida <= preload("res://celeiros.gd").CAPACIDADE

# Versão 1 → 2: estoques, pessoas, obras, porte e nascimento vão para a cidade do jogador;
# fé, alinhamento e o aprendizado do Tutu vão para o deus. Nada se perde.
static func converter_v1(antigo: Dictionary) -> Dictionary:
	var d := antigo.duplicate()
	var cidade := {id=Cidade.ID_DO_JOGADOR, dono=Cidade.DONO_JOGADOR, nome=Cidade.NOME_PADRAO,
		estoque=d.estoque, nivel=d.nivel, nascimento=d.nascimento, pessoas=d.pessoas, obras=d.obras}
	d.deus = {fe=d.fe, alinhamento=d.alinhamento, bondade_tutu=d.tutu[1]}
	d.tutu = [d.tutu[0], d.tutu[2], d.tutu[3], d.tutu[4]]
	for chave in ["estoque","fe","alinhamento","nivel","nascimento","pessoas","obras"]:
		d.erase(chave)
	d.cidades = [cidade]
	d.cidade_do_jogador = Cidade.ID_DO_JOGADOR
	d.versao = 2
	return d
