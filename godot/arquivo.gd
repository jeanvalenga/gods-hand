extends RefCounted

const MODELOS = ["arvore", "arvore_b", "pinheiro", "frutifera", "pedra"]
const Cidade = preload("res://cidade.gd")
const Praca = preload("res://praca.gd")
const Pedreiras = preload("res://pedreiras.gd")
const Creches = preload("res://creches.gd")
# O que é do deus fica em "deus" e o que é de cada cidade em "cidades". Save de outra versão, ou de outro mapa (avora.MAPA),
# não abre: `antigo` diz isso pra tela inicial avisar. Até o lançamento nada aqui adapta save de antes (Jean, 27 dez).
const VERSAO = 3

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
	# Nenhuma rota guardada atravessa uma obra que acabou de ser posta.
	r.dar_a_volta(r.desvios.size())
	var cidade: Dictionary = v.cidade.dados()
	cidade.familias = v.familias.dados()
	cidade.desejos = v.desejos.dados()
	cidade.animo = v.animo.dados()
	if r.turno.usada():
		cidade.turno_usado = true
	if v.lareira.comecou:
		cidade.lareira = v.lareira.dados()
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
		if n.get_meta("fruta", false):
			cidade.pilhas.back().fruta = true
		if n.get_meta("levada", false):
			cidade.pilhas.back().levada = true
		if t.coletor.voando(n) and not t.coletor.dados(n).is_empty():
			cidade.pilhas.back().jogada = t.coletor.dados(n)
	var ajuda: Dictionary = t.ajuda.dados(indices)
	if not ajuda.is_empty():
		cidade.ajuda_tutu = ajuda
	cidade.coco_tutu = t.coco.dados()
	cidade.soneca_tutu = t.soneca.dados()
	var saude_do_tutu: Dictionary = v.vida.dados_de(t)
	if not saude_do_tutu.is_empty():
		cidade.saude_tutu = saude_do_tutu
	cidade.tutu_primeira_em = t.fome.primeira_em
	if t.fome.cheio > 0.0:
		cidade.tutu_cheio = t.fome.cheio
	if t.sem_buscar > 0.0:
		cidade.tutu_sem_buscar = t.sem_buscar
	if t.milagre.descanso > 0.0:
		cidade.tutu_descanso = t.milagre.descanso
	cidade.obras = []
	cidade.pessoas = []
	var dados := {
		versao=VERSAO, mapa=v.MAPA, deus=v.deus.dados(), cidades=[cidade], cidade_do_jogador=v.cidade.id,
		camera=[v.alvo,v.altura_vista,v.distancia,v.giro,v.inclinacao],
		tutu=[t.corpo.transform,t.recente,t.seguir,t.espera],
		tempo=v.tempo, semente=v.mata.semente, fontes=[], chuvas=[], bolas=[], flores=v.milagres.flores_salvas(),
		# Item 13: alturas do chão aplainado (só os vértices que mudaram) e os cortes feitos.
		chao=v.relevo.salvar(),
		# 3A: hora do céu e dias do ciclo de 20 min.
		ciclo=v.ciclo.dados()
	}
	# O caminho escolhido na faixa do cinzel. Opcional: sem ele, o jogador escolhe de novo.
	if not v.construcao.cinzel.caminho.is_empty():
		dados.caminhos = v.construcao.cinzel.caminho.duplicate()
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
	# A névoa da cura no meio: onde está, quanto falta e se já puxou pro bem. Opcional.
	if not v.milagres.cura.nevoas.is_empty():
		dados.nevoas = v.milagres.cura.nevoas.map(func(n): return {centro=n.centro, tempo=n.tempo, util=n.util})
	# Onde a Gravidade arrancou árvore e nenhuma nasce por um dia. Opcional.
	if not v.mata.vedados.is_empty():
		dados.vedados = v.mata.vedados.duplicate(true)
	for n in v.voos:
		if n not in v.caixas:
			dados.bolas.append(corpo(v,n))
	for o in v.construcao.historico:
		var d := {tipo=o.tipo, transform=o.modelo.transform, lote=o.lote, feito=o.feito}
		if o.has("trilha"):
			d.pontos = o.trilha
			d.feitos = o.feitos.duplicate()
			d.pagos = o.pagos.duplicate()
			if true in o.gratis:
				d.gratis = o.gratis.duplicate()
			d.piso = o.piso
			if o.fase > 0.0:
				d.fase = o.fase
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
		if o.modelo.has_meta("nivel"):
			d.nivel = o.modelo.get_meta("nivel")
		# Nasceu melhorado, pronto ou ainda em obra: o preço e o trabalho dele são outros.
		if o.has("nivel"):
			d.nivel = o.nivel
			d.direto = true
		# A reforma vai junto do prédio: ela não tem lugar próprio no histórico.
		var reforma: Dictionary = v.construcao.reforma_de(o.modelo)
		if not reforma.is_empty():
			d.reforma = {nivel=reforma.reforma, feito=reforma.feito, entregue=reforma.entregue.duplicate()}
		# A bandeira de prioridade; na casa em reforma, é da reforma.
		var da_vez: Dictionary = v.construcao.da_vez()
		if not da_vez.is_empty() and (is_same(da_vez, o) or is_same(da_vez, reforma)):
			d.prioridade = true
		# A fila das obras: a reforma pode ser mais nova ou mais velha que o prédio de baixo.
		var vez: int = v.construcao.obras.find_custom(func(x): return x.modelo == o.modelo)
		if vez >= 0:
			d.vez = vez
			if r.turno.nesta(v.construcao.obras[vez]):
				d.turno = r.turno.dados()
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
			if m.fruta:
				cidade.pessoas.back().fruta = true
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
		# Só de quem está ferido ou pegando fogo (vida.gd).
		var saude: Dictionary = v.vida.dados_de(m)
		if not saude.is_empty():
			cidade.pessoas.back().saude = saude
		# 4E: há quanto está acordado e, dormindo, até onde esta cama descansa.
		cidade.pessoas.back().sono = v.sono.dados_de(m)
		if m.campo_preferido:
			var i := obra_do_campo(v, m.campo_preferido)
			if i >= 0:
				cidade.pessoas.back().campo_preferido = i
		if m.pedreira:
			for i in v.construcao.historico.size():
				if v.construcao.historico[i].modelo == m.pedreira:
					cidade.pessoas.back().pedreira = i
					cidade.pessoas.back().corte = m.corte
		# Cortando na pedreira: a obra vai junto, porque quem só ajuda não tem `pedreira`.
		var bloco: Dictionary = v.pedreiras.dados_de(m)
		if not bloco.is_empty():
			bloco.obra = v.construcao.historico.find_custom(func(o): return o.modelo == m.fonte)
			cidade.pessoas.back().bloco = bloco
		# A vaga na creche da criança; na mãe, se o desconto do último parto já foi.
		if m.sem_cuidar_dia == v.ciclo.dias:
			cidade.pessoas.back().retirado_creche = true
		var creche: Dictionary = v.creches.dados_de(m)
		if not creche.is_empty():
			creche.obra = v.construcao.historico.find_custom(func(o): return o.modelo == v.creches.onde(m))
			cidade.pessoas.back().creche = creche
		if m.descontou:
			cidade.pessoas.back().descontou = true
		if not m.frete.is_empty() or (m.trecho >= 0 and m.madeira > 0 and not m.obra.is_empty()):
			cidade.pessoas.back().frete = v.suprimentos.dados(m,indices)
			# Remover a chave transitória. A viagem recria a reserva com o novo id.
			if not m.frete.is_empty() and not m.frete.retirado and m.frete.n in v.armazens.locais:
				for obra in cidade.obras:
					if obra.has("armazem") and obra.transform.origin == m.frete.n.position:
						obra.armazem[m.frete.tipo].reservas.erase(m.get_instance_id())
						break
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
			if m.sem_cama:
				cidade.pessoas.back().visita.sem_cama = true
			elif m.cama != null:
				cidade.pessoas.back().visita.cama = casas.find(m.cama.get_parent())
	for n in r.reservas:
		dados.fontes.append({modelo=n.scene_file_path.get_file().get_basename(),
			corpo=corpo(v,n), reserva=r.reservas.get(n,0),
			fogo=v.milagres.incendios.get(n,{}).get("tempo",0),
			carga=n == t.carga})
		dados.fontes.back().merge(v.mata.dados(n))
		if t.coletor.voando(n) and not t.coletor.dados(n).is_empty():
			dados.fontes.back().jogada = t.coletor.dados(n)
		if n in cortes:
			dados.fontes.back().corte = cortes[n]
		# Revisão do GPT da Rodada D (item 24): o tempo que falta pro tronco caído virar serviço.
		if n in v.lenha.caidas and n.has_meta("caiu_em"):
			var falta: float = r.CAIDA_VIRA_SERVICO - (r.relogio - float(n.get_meta("caiu_em")))
			if falta > 0:
				dados.fontes.back().caida_espera = falta
	return dados

static func corpo(v, n: Node3D) -> Dictionary:
	# Na esfera da Gravidade, ou descendo dela: vai pro chão.
	var no_chao = v.milagres.gravidade.no_chao(n)
	if no_chao != null:
		return {pose=no_chao, voo=null}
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
	elif dados.voo != null and n.has_meta("da_mao"):
		dados.da_mao = true
	return dados

# Quem salvou no meio do serviço volta com um gesto do serviço certo.
static func retomar_gesto(m) -> void:
	if m.estado in ["trabalhar", "rezar"]:
		preload("res://gestos.gd").trabalhar(m, 0.0, 1.0)
	else:
		m.animar("Man_Walk")

static func posicionar(v, n: Node3D, d: Dictionary) -> void:
	n.transform = d.pose
	if d.voo != null:
		v.voos[n] = d.voo
		if d.get("do_tutu", false):
			n.set_meta("do_tutu", true)
		elif d.get("da_mao") == true:
			n.set_meta("da_mao", true)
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
	v.ciclo.carregar(d.ciclo)
	for n in r.reservas.keys():
		v.remover_arvore(n)
	# Item 13: o chão aplainado volta antes de tudo (obras, pilhas e aldeões pousam nele).
	v.relevo.restaurar(d.get("chao"))
	v.construcao.cinzel.carregar(d.get("caminhos"))
	# As flores da chuva voltam antes das obras, para as estradas limparem as que ficaram embaixo.
	v.milagres.restaurar_flores(d.get("flores", []))
	for o in cidade.obras:
		v.construcao.restaurar(o)
		if o.get("prioridade", false) or o.has("turno"):
			var feita: Dictionary = v.construcao.historico.back()
			var reforma: Dictionary = v.construcao.reforma_de(feita.modelo)
			var alvo := feita if reforma.is_empty() else reforma
			if o.get("prioridade", false):
				v.construcao.priorizar(alvo)
			if o.has("turno"):
				r.turno.marcar(alvo)
				r.turno.equipe = o.turno.equipe.duplicate()
				r.turno.fracao = o.turno.fracao
		if o.has("armazem"):
			v.armazens.restaurar(v.construcao.historico.back().modelo,o.armazem)
		if o.has("celeiro"):
			v.celeiros.restaurar(v.construcao.historico.back().modelo,o.celeiro)
		if o.has("campo"):
			v.campos.restaurar(v.campos.de(v.construcao.historico.back().modelo),o.campo)
	v.lareira.carregar(cidade.get("lareira"))
	v.construcao.ordenar_obras(cidade.obras)
	var pilhas := []
	for item in cidade.pilhas:
		var n = v.lenha.criar(item.corpo.pose.origin,item.quantidade,item.patio,item.tipo,item.get("kit",false),item.get("fruta",false))
		if item.has("patio_de"):
			n.set_meta("patio_de", item.patio_de)
		if item.get("levada", false):
			n.set_meta("levada", true)
		posicionar(v,n,item.corpo)
		if item.has("jogada"):
			t.coletor.restaurar(n, item.jogada)
		pilhas.append(n)
	v.celeiros.restaurar_refeicao(cidade.get("refeicao"))
	v.celeiros.restaurar_fome(cidade.get("fome"))
	var casas: Array = v.construcao.casas_em_ordem()
	for antigo in r.moradores:
		v.caixas.erase(antigo.corpo)
		antigo.corpo.queue_free()
	r.moradores.clear()
	v.vida.feridos.clear()
	for i in cidade.pessoas.size():
		var p = cidade.pessoas[i]
		var entrada = v.construcao.ponto_de_uso(casas[p.casa], "entrada") if p.casa >= 0 and p.casa < casas.size() else null
		var m = r.registrar(v.criar_aldeao(p.corpo.pose.origin, p.variante), entrada, p.tipo)
		v.familias.definir(m, p.mulher, p.idade)
		m.filho = p.get("filho", false) and not m.crianca
		v.familias.restaurar_pessoa(m, p)
		v.velhice.restaurar(m, p.vida)
		if p.get("segurando",false):
			t.carga = m.corpo
			t.segurar = 1.3
		var escala: Vector3 = m.corpo.scale
		posicionar(v,m.corpo,p.corpo)
		m.corpo.scale = escala
		m.carga = p.carga
		m.madeira = p.madeira
		m.material = p.get("material", "madeira")
		m.trigo = p.get("trigo", 0)
		m.trigo_do_kit = p.get("trigo_do_kit", false)
		m.fruta = p.get("fruta", false)
		m.viagens = p.viagens
		m.ja_rezou = p.rezou
		if not m.crianca:
			var preferido: int = p.get("campo_preferido", -1)
			v.oficios.dar(m, p.oficio, v.campos.de(v.construcao.historico[preferido].modelo) if preferido >= 0 else null)
			if p.has("pedreira") and v.construcao.historico[p.pedreira].modelo in v.pedreiras.locais:
				v.pedreiras.devolver_vaga(m, v.construcao.historico[p.pedreira].modelo, p.corte)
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
			retomar_gesto(m)
		elif p.has("visita"):
			v.camas.restaurar(m, casas, p.visita.get("cama"))
			m.estado = p.visita.estado
			m.sem_cama = p.visita.get("sem_cama", false) == true
			m.sem_tarefa = p.visita.get("sem_tarefa",false)
			m.tempo = p.visita.tempo
			m.caminho = p.visita.caminho
			m.alvo = p.visita.alvo
			m.corpo.visible = m.estado != "em_casa"
			if m.estado == "praca" or not m.corpo.visible:
				m.animar("Man_Sitting" if m.estado == "praca" else "Man_Idle")
			else:
				retomar_gesto(m)
		elif p.has("bloco") and not m.crianca and v.construcao.historico[p.bloco.obra].modelo in v.pedreiras.locais:
			v.pedreiras.restaurar(m, v.construcao.historico[p.bloco.obra].modelo, p.bloco)
		if p.get("retirado_creche", false):
			m.sem_cuidar_dia = v.ciclo.dias
		if p.has("creche"):
			v.creches.restaurar(m, v.construcao.historico[p.creche.obra].modelo, p.creche)
		m.descontou = p.get("descontou", false)
		v.sono.restaurar(m, p.sono)
		v.vida.restaurar(m, p.get("saude", {}))
	v.familias.carregar(cidade.familias, cidade.pessoas)
	# R17: o caminho da porta é refeito a partir das casas e das ruas do save.
	v.construcao.atualizar_caminhos()
	var cortes := {}
	var esperas := {}
	v.mata.semente = d.get("semente", 0.0)
	for f in d.fontes:
		var n = load("res://modelos/%s.glb" % f.modelo).instantiate()
		v.add_child(n)
		v.registrar(n)
		posicionar(v,n,f.corpo)
		r.reservas[n] = f.reserva
		v.mata.restaurar(n, f)
		if f.has("caida_espera"):
			esperas[n] = f.caida_espera
		if f.has("corte"):
			cortes[n] = f.corte
		if f.fogo > 0:
			v.milagres.incendiar(n,f.fogo)
		if f.carga:
			t.carga = n
		if f.has("jogada"):
			t.coletor.restaurar(n, f.jogada)
	for chuva in d.chuvas:
		v.milagres.chover(chuva.centro)
		v.milagres.chuvas.back().merge(chuva,true)
		var molhados: Array = chuva.campos.map(func(i): return v.construcao.historico[i].modelo)
		v.milagres.chuvas.back().campos = molhados.map(func(n): return v.campos.de(n)).filter(func(c): return c != null)
		v.milagres.chuvas.back().vapor.atualizar(chuva.tempo)
	for n in d.get("nevoas", []):
		v.milagres.cura.abrir(n.centro, n.tempo, n.util)
	v.mata.vedados.assign(d.get("vedados", []).duplicate(true))
	for bola in d.bolas:
		posicionar(v,v.milagres.bola_de_fogo(bola.pose.origin),bola)
	# Fé, alinhamento e o que é da cidade valem por último, depois de refazer as obras.
	v.cidade.carregar(cidade)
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
	if cidade.has("ajuda_tutu"):
		t.ajuda.restaurar(cidade.ajuda_tutu, pilhas)
	v.deus.carregar(d.deus)
	t.coco.carregar(cidade.get("coco_tutu", {}))
	t.soneca.carregar(cidade.get("soneca_tutu", {}))
	t.fome.primeira_em = cidade.get("tutu_primeira_em", -1.0)
	t.fome.cheio = cidade.get("tutu_cheio", 0.0)
	t.sem_buscar = cidade.get("tutu_sem_buscar", 0.0)
	t.milagre.descanso = cidade.get("tutu_descanso", 0.0)
	if t.vai_comer():
		# O tempo de um tapa salvar volta inteiro.
		t.segurar = t.fome.SEGURA
	v.oficios.por_marco(v.oficios.marco)
	v.tempo = d.tempo
	v.rotinas.noite = v.ciclo.noite()
	# A ordem salva já existia. Só depois de retomá-la bloqueamos novas ordens.
	r.turno.usada_em = v.ciclo.dias if cidade.get("turno_usado", false) else -1
	v.camas.de_noite = v.rotinas.noite
	v.ceu.atualizar(0.0)
	t.corpo.transform = d.tutu[0]
	t.recente = d.tutu[1]
	t.seguir = d.tutu[2]
	t.espera = d.tutu[3]
	v.fixos[v.indice_tutu] = Rect2(r.plano(t.corpo.position),Vector2.ZERO).grow(t.RAIO)
	v.recanto.restaurar(d.get("recanto", {}))
	v.vida.restaurar(t, cidade.get("saude_tutu", {}))
	v.realocar_fontes()
	for n in r.reservas:
		if n in esperas:
			n.set_meta("caiu_em", r.relogio - (r.CAIDA_VIRA_SERVICO - esperas[n]))
		v.lenha.marcar(n, true)
	# Árvore dos Desejos: os pedidos.
	v.desejos.restaurar(cidade.desejos)
	v.animo.carregar(cidade.get("animo", {}))
	# Só retomar após remontar a ilha. Se a árvore mudou de lugar ou ficou
	# indisponível, o aldeão mantém a carga e volta à rotina normal.
	for n in cortes:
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
		retomar_gesto(m)
	for i in 5:
		v.set(["alvo","altura_vista","distancia","giro","inclinacao"][i], d.camera[i])
	v.atualizar_camera()
	t.atualizar_painel()
	return true

static func gravar(caminho: String, dados: Dictionary) -> bool:
	# Um erro em capturar() devolve um dicionário vazio: nunca trocar um save bom por ele.
	if not dados.has("versao") or not dados.has("cidades"):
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

# A praça do save; vazio sem save.
static func praca_de(d: Dictionary) -> Dictionary:
	return cidade_do_jogador(d).get("praca", {}) if d.has("cidades") else {}

# Save íntegro de um jogo mais velho (versão, mapa ou estrada sem piso): não abre, mas a tela inicial avisa.
static func antigo(caminho: String) -> bool:
	return de_antes(abrir(caminho))

static func de_antes(d: Dictionary) -> bool:
	if not d.get("versao") is int:
		return false
	return d.versao < VERSAO or (d.versao == VERSAO and (not d.get("mapa") is int or d.mapa < load("res://avora.gd").MAPA or sem_piso(d)))

# A praça nova passou uma hora sem os dois pisos (27 dez).
static func sem_piso(d: Dictionary) -> bool:
	return d.get("cidades") is Array and d.cidades.any(func(c): return c is Dictionary and c.get("obras") is Array \
		and c.obras.any(func(o): return o is Dictionary and o.get("tipo") == "Estrada" and not o.has("piso")))

static func ler(caminho: String) -> Dictionary:
	var d := abrir(caminho)
	if d.is_empty() or de_antes(d):
		return {}
	if d.get("versao") != VERSAO or d.get("mapa") != load("res://avora.gd").MAPA or not d.has_all(["deus","cidades","camera","tutu","tempo","ciclo","fontes","chuvas","bolas"]):
		return {}
	if not d.camera is Array or d.camera.size() != 5 or not d.camera[0] is Vector3 or not d.camera[0].is_finite():
		return {}
	for i in range(1, 5):
		var valor = d.camera[i]
		if not (valor is float or valor is int) or not is_finite(valor):
			return {}
	if d.has("recanto") and not load("res://recanto.gd").valido(d.recanto):
		return {}
	if not d.deus is Dictionary or not d.deus.has_all(["fe","alinhamento"]) or not preload("res://deus.gd").valido(d.deus) or not d.cidades is Array or d.cidades.is_empty():
		return {}
	for c in d.cidades:
		if not c is Dictionary or not c.has_all(["id","dono","pessoas","obras","pilhas","familias","desejos","nivel","nascimento"]):
			return {}
		if c.has("entrega_tutu"):
			var e = c.entrega_tutu
			if not e is Dictionary or not e.get("alvo") is Vector3 or not e.get("caminho") is PackedVector2Array or not e.get("vagas") is int:
				return {}
		if not c.get("turno_usado", false) is bool:
			return {}
		if not (c.get("pico_populacao", 0) is int and c.get("pico_populacao", 0) >= 0):
			return {}
		if c.has("vida") and not (c.vida is float and is_finite(c.vida) and absf(c.vida) <= preload("res://deus.gd").TETO_DO_VIVER):
			return {}
		if c.has("cargas") and not (c.cargas is int and c.cargas >= 0):
			return {}
		if c.has("campo_verde_dado") and not c.campo_verde_dado is bool:
			return {}
		# A praça não sai de lugar nenhum além daqui.
		if not (Praca.valida(c.get("praca")) and Praca.cabe(c.praca.centro, c.praca.raio, load("res://chao.gd").altura_de_fabrica)):
			return {}
		if c.has("ruas") and not load("res://desenho_das_ruas.gd").valida(c.ruas):
			return {}
		if c.has("socorro") and not (c.socorro is int and c.socorro >= 0 and c.socorro <= load("res://campos.gd").SOCORRO):
			return {}
		if c.has("refeicao") and not load("res://celeiros.gd").refeicao_valida(c.refeicao):
			return {}
		if c.has("lareira") and not load("res://lareira.gd").valida(c.lareira):
			return {}
		if c.has("animo") and not load("res://animo.gd").valido(c.animo):
			return {}
		if not load("res://desejos.gd").valido(c.desejos):
			return {}
		if c.has("fome") and not load("res://celeiros.gd").fome_valida(c.fome):
			return {}
		var locais := []
		for obra in c.obras:
			if obra.has("total") and (typeof(obra.total) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(obra.total) or obra.total<=0):
				return {}
			if obra.tipo == "Estrada" and not (obra.get("pontos") is PackedVector2Array and obra.pontos.size() > 1 and obra.get("feitos") is Array \
					and obra.get("pagos") is Array and obra.pagos.size() == obra.feitos.size() and load("res://construcao.gd").PISOS.has(obra.get("piso"))):
				return {}
			if obra.has("gratis") and not (obra.gratis is Array and obra.tipo == "Estrada" and obra.gratis.size() == obra.feitos.size() and obra.gratis.all(func(g): return g is bool)):
				return {}
			if obra.has("fase") and not (obra.fase is float and obra.fase >= 0.0 and obra.fase < load("res://construcao.gd").TRECHO):
				return {}
			if obra.tipo != "Estrada" and not (obra.has("total") and obra.has("entregue")):
				return {}
			if obra.has("sobre_terra") and not (obra.sobre_terra is bool and obra.get("piso") == "ladrilho"):
				return {}
			if obra.has("entregue"):
				for tipo in ["madeira","pedra"]:
					if not obra.entregue is Dictionary or not obra.entregue.get(tipo) is int or obra.entregue[tipo]<0:
						return {}
			if not preload("res://construcao.gd").nivel_valido(obra):
				return {}
			if obra.has("turno") and not preload("res://turno.gd").valido(obra.turno):
				return {}
			if obra.has("prioridade") and not obra.prioridade is bool:
				return {}
			if (obra.has("alinhou") and not obra.alinhou is int) or (obra.has("vez") and not obra.vez is int):
				return {}
			if obra.has("armazem"):
				if obra.tipo != "Armazém" or obra.feito < obra.total:
					return {}
				locais.append(obra.armazem)
			if obra.has("celeiro") and (obra.tipo != "Celeiro" or obra.feito < obra.total or not comida_valida(obra.celeiro)):
				return {}
			if obra.has("campo") and (obra.tipo != "Campo" or obra.feito < obra.total or not load("res://campos.gd").valido(obra.campo)):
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
		for item in c.pilhas:
			if not item is Dictionary or item.get("tipo") not in ["madeira","pedra","trigo"] or not item.has_all(["corpo","quantidade","patio"]) or not item.quantidade is int or item.quantidade < 1 or item.quantidade > load("res://madeira.gd").LIMITES[item.tipo]:
				return {}
			if item.has("patio_de") and not item.patio_de is Vector2:
				return {}
			if ["kit", "fruta", "levada"].any(func(chave): return item.has(chave) and not (item[chave] is bool and item.tipo == "trigo")):
				return {}
			# No ar, a pilha é toda do arremesso.
			if item.has("jogada") and not load("res://tutu_coletor.gd").valido(item.jogada):
				return {}
			saldos.append(0 if item.has("jogada") else item.quantidade)
		if c.has("coco_tutu") and not load("res://tutu_coco.gd").valido(c.coco_tutu):
			return {}
		if c.has("soneca_tutu") and not load("res://tutu_soneca.gd").valido(c.soneca_tutu):
			return {}
		if c.has("saude_tutu") and not load("res://vida.gd").valido(c.saude_tutu, true):
			return {}
		if c.has("tutu_primeira_em") and not load("res://tutu_fome.gd").hora_valida(c.tutu_primeira_em):
			return {}
		if c.has("tutu_cheio") and not load("res://tutu_fome.gd").valido(c.tutu_cheio):
			return {}
		if c.has("tutu_sem_buscar") and not (tempo_valido(c.tutu_sem_buscar, 1200.0) and c.tutu_sem_buscar >= 0.0):
			return {}
		if c.has("tutu_descanso") and not load("res://tutu_milagres.gd").valido(c.tutu_descanso):
			return {}
		if c.has("ajuda_tutu") and not load("res://tutu_ajuda.gd").valido(c.ajuda_tutu, c.pilhas, c.obras):
			return {}
		# A carga dele é toda dele: ninguém mais pode ter reserva nela.
		if c.has("ajuda_tutu") and c.ajuda_tutu.pilha >= 0:
			saldos[c.ajuda_tutu.pilha] = 0
		if c.has("automatico") and not load("res://automatico.gd").valido(c.automatico):
			return {}
		if not familias_validas(c.familias):
			return {}
		var ids := {}
		for pessoa in c.pessoas:
			# 4C: todos têm número, sem repetir.
			if not pessoa.has_all(["id", "idade", "mulher", "vida", "sono", "oficio", "variante", "tipo", "casa", "corpo"]) or not familia_valida(pessoa) or ids.has(pessoa.id):
				return {}
			ids[pessoa.id] = true
			if pessoa.has("trigo") and (not pessoa.trigo is int or pessoa.trigo < 1 or pessoa.trigo > load("res://campos.gd").CARGA):
				return {}
			if not (pessoa.oficio is String and load("res://oficios.gd").NOMES.has(pessoa.oficio)):
				return {}
			if not (pessoa.idade is float and is_finite(pessoa.idade) and pessoa.idade >= 0.0):
				return {}
			if not load("res://velhice.gd").valido(pessoa.vida):
				return {}
			if pessoa.has("saude") and not load("res://vida.gd").valido(pessoa.saude):
				return {}
			if not load("res://sono.gd").valido(pessoa.sono):
				return {}
			if ["mulher", "filho", "trigo_do_kit", "fruta", "descontou"].any(func(chave): return pessoa.has(chave) and not pessoa[chave] is bool):
				return {}
			if pessoa.has("material") and pessoa.material not in ["madeira", "pedra"]:
				return {}
			if pessoa.has("campo_preferido") and not (pessoa.campo_preferido is int and pessoa.campo_preferido >= 0 and pessoa.campo_preferido < c.obras.size()):
				return {}
			if pessoa.has("pedreira") and not (pessoa.pedreira is int and pessoa.pedreira >= 0 and pessoa.pedreira < c.obras.size() and pessoa.get("corte") is int and pessoa.corte >= 0):
				return {}
			if pessoa.has("bloco") and not (Pedreiras.valido(pessoa.bloco) and pessoa.bloco.get("obra") is int and pessoa.bloco.obra >= 0 and pessoa.bloco.obra < c.obras.size()):
				return {}
			if pessoa.has("retirado_creche") and (not pessoa.retirado_creche is bool or pessoa.has("creche")):
				return {}
			if pessoa.has("creche") and not (Creches.valido(pessoa.creche) and pessoa.creche.get("obra") is int and pessoa.creche.obra >= 0 and pessoa.creche.obra < c.obras.size()):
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
						if f.pilha == -1 and locais.is_empty():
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
		if (not chuva.get("campos") is Array or chuva.campos.any(func(i): return not i is int or i < 0 or i >= cidade_do_jogador(d).obras.size())):
			return {}
	if not load("res://cura.gd").validas(d.get("nevoas", [])) or not load("res://mata.gd").vedados_validos(d.get("vedados", [])):
		return {}
	var pessoas: Array = cidade_do_jogador(d).pessoas
	var ocupados := {}
	for f in d.fontes:
		if f.modelo not in MODELOS or not f.get("reserva") is int or f.reserva < 0 or not load("res://mata.gd").valida(f):
			return {}
		if f.has("caida_espera") and not (f.caida_espera is float and f.caida_espera >= 0.0 and f.caida_espera <= 60.0):
			return {}
		if f.has("jogada") and not load("res://tutu_coletor.gd").valido(f.jogada):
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

# 4C: número, pais, par, gravidez, descanso, filhos e luto de uma pessoa, e quanto falta da proteção do automático.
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
	return (not p.has("pronto") or tempo_valido(p.pronto, ESPERA_MAXIMA)) and (not p.has("luto") or tempo_valido(p.luto, 3600.0)) and (not p.has("da_mao") or tempo_valido(p.da_mao, 1200.0))

static func familias_validas(d) -> bool:
	return d is Dictionary and d.get("proximo") is int and ["sem_saida", "secreta", "saida"].all(func(chave): return d.get(chave) is float and is_finite(d[chave]))

# 3B: {comida: int de 0 a 500}.
static func comida_valida(d) -> bool:
	return d is Dictionary and d.get("comida") is int and d.comida >= 0 and d.comida <= preload("res://celeiros.gd").CAPACIDADE \
		and d.get("frutas", 0) is int and d.get("frutas", 0) >= 0
