extends SceneTree

# 4B · Idade, sexo e moradia: começo 8 e 8, bebê criança que come e não trabalha, crescer em 10 min, casa nova
# vazia, quem se muda, criança nunca sozinha, mão e painel, save novo e save de antes.
# godot --headless --path godot --script res://tests/familias_test.gd
const Arquivo = preload("res://arquivo.gd")
const Oficios = preload("res://oficios.gd")
const DT := 0.1
const CASOS := 10
var sucesso := true
var casos := 0

func _initialize() -> void:
	executar.call_deferred()

func conferir(condicao: bool, nome: String) -> void:
	print(nome, " ", condicao)
	sucesso = sucesso and condicao

func ilha(gente := 0) -> Node3D:
	seed(4242)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.celeiros.consumindo = false
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	while v.rotinas.moradores.size() < gente:
		var m = v.rotinas.nascer(v.rotinas.casa_com_vaga())
		v.acomodar(m.corpo, m.corpo.position)
	if gente > 0:
		v.familias.repartir()
	return v

func fim(v) -> void:
	casos += 1
	v.queue_free()
	await process_frame

func andar(v, segundos: float) -> void:
	for i in roundi(segundos / DT):
		v._physics_process(DT)

func casa_nova(v) -> Node3D:
	var c = v.construcao
	v.cidade.estoque.madeira = 60
	c.selecionar("Casa")
	for raio in range(14, 110, 3):
		for i in 24:
			var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null:
				continue
			c.atualizar(p)
			if c.valido:
				c.confirmar()
				var o: Dictionary = c.obras.back()
				o.entregue = o.custo.duplicate()
				c.trabalhar(o, o.total)
				return o.modelo
	c.cancelar()
	return null

func criancas(v) -> Array:
	return v.rotinas.moradores.filter(func(m): return m.crianca)

func ninguem_sozinho(v) -> bool:
	return v.familias.censo().values().all(func(lar): return lar.criancas.is_empty() or not lar.adultos.is_empty())

func no_limite(v) -> bool:
	return v.rotinas.ocupacoes().keys().all(func(p): return v.rotinas.ocupacao(p) <= v.rotinas.vagas_de(p))

func malha(m) -> Mesh:
	return m.corpo.get_node("RootNode/HumanArmature/Skeleton3D/BaseHuman").mesh

func testar_comeco() -> void:
	var v = await ilha(16)
	v.oficios.repartir()
	var n: Dictionary = v.familias.contar()
	conferir(n == {homens = 8, mulheres = 8, criancas = 0}, "Partida nova: 8 homens, 8 mulheres e nenhuma criança %s" % n)
	conferir(v.familias.censo().values().all(func(l): return l.adultos.size() < 2 or v.familias.tem_casal(l)), "Casa com dois ou mais tem os dois sexos")
	var idades: Array = v.rotinas.moradores.map(func(m): return v.familias.idade(m))
	idades.sort()
	conferir(idades[0] >= 600.0 and idades[-1] <= 4200.0 and idades[-1] - idades[0] > 2400.0, "Idades espalhadas, todos adultos")
	var homem = v.rotinas.moradores.filter(func(m): return not m.mulher)[0]
	var mulher = v.rotinas.moradores.filter(func(m): return m.mulher)[0]
	conferir(malha(homem) != malha(mulher) and mulher.corpo.find_children("*", "", true, false).size() - mulher.corpo.find_children("Chapeu", "", true, false).size() * 4 <= homem.corpo.find_children("*", "", true, false).size() + 4, "Mulher tem outra malha")
	v.oficios.dar(mulher, Oficios.LENHADOR)
	conferir(v.oficios.nome(Oficios.NOMES, mulher.oficio, mulher) == "Lenhadora" and v.oficios.nome(Oficios.NOMES, Oficios.LENHADOR, homem) == "Lenhador", "Ofício no feminino")
	for tabela in [Oficios.NOMES, Oficios.VIRA, Oficios.JA_E]:
		for oficio in Oficios.TODOS:
			conferir(tr(tabela[oficio] + "_F") != tabela[oficio] + "_F", "Texto no feminino existe: %s_F" % tabela[oficio])
	# A chance de menino acompanha a parte de mulheres, entre 35 e 65%.
	conferir(is_equal_approx(v.familias.chance_de_menino(), 0.5), "Metade e metade: 50% de menino")
	for m in v.rotinas.moradores:
		m.mulher = true
	conferir(is_equal_approx(v.familias.chance_de_menino(), 0.65), "Só mulheres: 65% de menino")
	for m in v.rotinas.moradores:
		m.mulher = false
	conferir(is_equal_approx(v.familias.chance_de_menino(), 0.35), "Só homens: 35% de menino")
	conferir(v.rotinas.casa_para_nascer() == null, "Sem casal ninguém nasce")
	await fim(v)

func testar_nascer_e_crescer() -> void:
	var v = await ilha(16)
	var r = v.rotinas
	v.oficios.repartir()
	var casa = r.casa_para_nascer()
	conferir(casa != null and v.familias.tem_casal(v.familias.censo()[casa]), "Nasce na casa de um casal com vaga")
	var m = v.familias.nascer(casa)
	conferir(m.crianca and m.casa.get_parent() == casa and m.estado == "em_casa" and not m.corpo.visible, "O bebê nasce criança, dentro da casa")
	conferir(is_equal_approx(m.corpo.scale.x, m.corpo.get_meta("adulto").x * 0.5), "Com metade do tamanho")
	conferir(v.caixas[m.corpo] == v.CAIXA_CRIANCA and v.e_aldeao(m.corpo), "A caixa de pegar é a de criança")
	conferir(r.texto_ocupacao(casa).ends_with("•  1 criança"), "A dica da casa conta a criança")
	conferir(r.texto_populacao().begins_with(tr("PAINEL_POPULACAO").split("Vagas")[0] % [16, 1]), "O painel separa adultos e crianças (%s)" % r.texto_populacao())
	# Come como todo mundo.
	v.celeiros.consumindo = true
	v.celeiros.conta = 0
	v.celeiros.proxima_refeicao = 0.0
	v.celeiros.comer(0.01)
	conferir(v.celeiros.conta == 17, "A criança come como um adulto")
	v.celeiros.consumindo = false
	# Dez minutos de vida: nunca trabalha, sai de casa, brinca, cresce aos poucos.
	var trabalhou := false
	var brincou := false
	var correu := false
	var meio := 0.0
	v.cidade.estoque.madeira = 40
	for i in 5990:
		v._physics_process(DT)
		trabalhou = trabalhou or not m.obra.is_empty() or m.fonte != null or m.campo != null or m.carga > 0 or m.oficio != ""
		brincou = brincou or r.em_passeio(m)
		correu = correu or (m.correndo and m.velocidade > 1.7)
		if i == 3000:
			meio = m.tamanho
	conferir(m.crianca and not trabalhou, "Em 10 min a criança não pega serviço nenhum")
	conferir(brincou and correu, "Ela sai pra brincar e corre")
	conferir(absf(meio - 0.66) < 0.02 and m.tamanho > 0.8 and m.tamanho <= 0.82, "Cresce aos poucos (%.2f no meio, %.2f no fim)" % [meio, m.tamanho])
	andar(v, 8.0)
	conferir(not m.crianca and m.filho and m.tamanho == 1.0 and m.corpo.scale.is_equal_approx(m.corpo.get_meta("adulto")), "Com 10 min vira adulto, ainda na casa dos pais")
	conferir(v.caixas[m.corpo] == v.CAIXA_ALDEAO and m.oficio == "" and v.oficios.contar()[""] == 8, "Adulto livre, na conta dos livres")
	r.atualizar_painel()
	r.mostrar_detalhe(Vector2(900, 500))
	conferir(r.recado.visible and "cresceu" in r.recado.text, "Recado discreto (%s)" % r.recado.text)
	v.tempo += 10.0
	r.atualizar_painel()
	conferir(not r.recado.visible, "O recado some sozinho")
	v.oficios.dar(m, Oficios.CONSTRUTOR)
	conferir(m.oficio == Oficios.CONSTRUTOR, "Já pode trabalhar")
	await fim(v)

func testar_pausa_e_ritmo() -> void:
	var v = await ilha(16)
	var m = v.familias.nascer(v.rotinas.casa_para_nascer())
	andar(v, 30.0)
	var antes: float = v.familias.idade(m)
	for i in 100:
		v._physics_process(0.0)
	conferir(is_equal_approx(v.familias.idade(m), antes) and absf(antes - 30.0) < 0.2, "A idade anda com a simulação e para na pausa (%.1f s)" % antes)
	# No céu a hora pode mudar; a idade não.
	v.ciclo.hora = 5.0
	conferir(is_equal_approx(v.familias.idade(m), antes), "Mexer na hora do céu não envelhece ninguém")
	# Crescer na mão ou no ar espera ela pousar.
	m.nasceu = v.ciclo.simulado - 700.0
	v.segurado = m.corpo
	v.familias.conferir()
	conferir(m.crianca, "Na mão ela não cresce")
	v.segurado = null
	v.familias.conferir()
	conferir(not m.crianca, "Solta, cresce na conferência seguinte")
	await fim(v)

func testar_casa_nova() -> void:
	var v = await ilha(16)
	var r = v.rotinas
	var casa = casa_nova(v)
	conferir(r.moradores.size() == 16, "Terminar uma casa não cria ninguém")
	andar(v, 30.0)
	var lares: Dictionary = v.familias.censo()
	conferir(lares.values().all(func(l): return l.adultos.size() == 2 and v.familias.tem_casal(l)), "Quem sobrava em casa de três se muda aos poucos: 8 casas, um casal em cada")
	conferir(lares[casa].adultos.all(func(m): return m.casa.get_parent() == casa) and no_limite(v), "Os da casa nova moram nela")
	var outra = casa_nova(v)
	andar(v, 30.0)
	conferir(v.familias.censo()[outra].adultos.is_empty(), "Sem ninguém sobrando, a casa nova fica vazia")
	# O jovem que cresceu com os pais vai pra casa vazia.
	var m = v.familias.nascer(r.casa_para_nascer())
	var pais: Node3D = m.casa.get_parent()
	conferir(pais != outra, "Com vaga na casa dos pais, o bebê fica nela")
	m.nasceu = v.ciclo.simulado - 600.0
	v.familias.conferir()
	conferir(not m.crianca and m.casa.get_parent() == outra and not m.filho, "O jovem adulto se muda para a casa vazia")
	conferir(not v.familias.censo()[pais].adultos.is_empty(), "E os pais ficam")
	# De noite ninguém se muda sozinho.
	r.noite = true
	var antes: Dictionary = v.familias.censo()
	casa_nova(v)
	v.familias.conferir()
	conferir(antes.keys().all(func(p): return v.familias.censo()[p].adultos.size() == antes[p].adultos.size()), "De noite ninguém se muda")
	await fim(v)

func testar_criancas_com_adulto() -> void:
	var v = await ilha(16)
	var r = v.rotinas
	for i in 9:
		casa_nova(v)
	var ok := true
	var nasceram := 0
	for i in 40:
		var casa = r.casa_para_nascer()
		if casa == null:
			break
		if v.familias.nascer(casa) != null:
			nasceram += 1
		ok = ok and ninguem_sozinho(v) and no_limite(v)
	conferir(ok and r.moradores.size() >= 40, "De 16 a %d: nenhuma criança sozinha, nenhuma casa além do limite" % r.moradores.size())
	conferir(v.familias.censo().values().any(func(l): return v.familias.tem_casal(l)), "Sobra pelo menos um casal")
	andar(v, 60.0)
	conferir(ninguem_sozinho(v) and no_limite(v), "Continua assim depois de um minuto andando")
	v.queue_free()
	await process_frame
	# Os adultos da casa caem no mar.
	v = await ilha(16)
	r = v.rotinas
	casa_nova(v)
	var casa: Node3D = r.casa_para_nascer()
	v.familias.nascer(casa)
	var lares: Dictionary = v.familias.censo()
	for pai in lares[casa].adultos:
		r.moradores.erase(pai)
		v.caixas.erase(pai.corpo)
		pai.corpo.queue_free()
	conferir(not ninguem_sozinho(v), "Perdeu o adulto: a criança ficou sozinha")
	v.familias.conferir()
	conferir(ninguem_sozinho(v) and no_limite(v), "Na conferência seguinte alguém cuida dela")
	# Casa demolida: os adultos acham vaga primeiro, a criança vai pra casa de um adulto ou fica na praça.
	lares = v.familias.censo()
	casa = lares.keys().filter(func(p): return not lares[p].criancas.is_empty())[0]
	v.construcao.demolicao.demolir(v.construcao.demolicao.alvo_de(casa) if v.construcao.demolicao.has_method("alvo_de") else {predio = casa, obra = v.construcao.historico.filter(func(o): return o.modelo == casa).front() if v.construcao.historico.any(func(o): return o.modelo == casa) else {}})
	andar(v, 20.0)
	conferir(ninguem_sozinho(v) and no_limite(v), "Depois de demolir uma casa com criança, também")
	await fim(v)

func testar_mao_e_painel() -> void:
	var v = await ilha(16)
	var r = v.rotinas
	v.oficios.repartir()
	var m = v.familias.nascer(r.casa_para_nascer())
	m.corpo.show()
	m.esperar()
	m.corpo.position = v.solo_em(v.armazens.inicial.position + Vector3(6, 0, 6))
	var arvore: Vector3 = v.rotinas.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb"))[0].position
	v.segurado = m.corpo
	v.historico.clear()
	conferir(v.oficios.previa(m.corpo, arvore) == tr("CRIANCA_MENINA" if m.mulher else "CRIANCA_MENINO") % 10 + tr("CRIANCA_NAO_TRABALHA"), "Prévia na árvore: criança não trabalha (%s)" % v.oficios.previa(m.corpo, arvore))
	v.auras.atualizar(v, 0.5)
	conferir(not v.auras.visible, "Criança na mão não tem aura: não tem ofício")
	v.segurado = null
	v.oficios.soltar(m.corpo, arvore)
	conferir(m.oficio == "" and not m.recem, "Soltar em lugar de trabalho não dá ofício")
	conferir(v.oficios.contar() == {"": 7, "agricultor": 3, "lenhador": 3, "construtor": 3}, "Criança não entra nos contadores")
	v.oficios.painel.abrir()
	conferir(v.oficios.painel.dados.criancas.text == "1" and v.oficios.painel.numeros[""].text == "7", "O painel mostra as crianças à parte")
	# + com 25 moradores e só crianças livres: explica, não pega criança.
	v.cidade.nivel = 1
	for x in r.moradores:
		if not x.crianca:
			v.oficios.dar(x, Oficios.CONSTRUTOR)
	conferir(v.oficios.mais(Oficios.AGRICULTOR) == tr("OFICIOS_SEM_LIVRE") and m.oficio == "", "O + não pega criança")
	# Arremessada, cai e levanta como todo mundo.
	v.voos[m.corpo] = Vector3(4, 6, 0)
	andar(v, 12.0)
	conferir(m.corpo not in v.voos and m in r.moradores and m.estado not in ["suspenso", "caido"], "Arremessada, cai, levanta e segue (%s)" % m.estado)
	# Em cima do lote de uma obra: sai como os outros.
	var c = v.construcao
	v.cidade.estoque.madeira = 60
	for x in r.moradores:
		if x != m:
			x.corpo.position = v.solo_em(v.armazens.inicial.position + Vector3(3, 0, 8))
	c.selecionar("Casa")
	var o := {}
	for raio in range(14, 60, 3):
		for i in 24:
			var p = v.solo_em(v.armazens.inicial.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24) * raio)
			if p == null or not o.is_empty():
				continue
			m.esperar()
			m.corpo.position = p
			c.atualizar(p)
			if c.valido:
				c.confirmar()
				o = c.obras.back()
	c.cancelar()
	andar(v, 20.0)
	conferir(not o.is_empty() and o.get("vazio", false) and not r.no_lote_da_obra(o, r.plano(m.corpo.position), 0.0), "Criança no lote sai e a obra começa")
	await fim(v)

# Achados da revisão separada de 23 dez.
func testar_revisao() -> void:
	var v = await ilha(16)
	var r = v.rotinas
	var m = v.familias.nascer(r.casa_para_nascer())
	# Salvo logo depois dos 10 min, antes da conferência: abre como o jovem que mora com os pais.
	m.nasceu = v.ciclo.simulado - 602.0
	var d: Dictionary = Arquivo.capturar(v)
	conferir(m.crianca and d.cidades[0].pessoas.back().get("filho", false), "Save na hora de crescer guarda o filho")
	# Filho adulto com a mãe não conta como casal.
	v.rotinas.noite = true
	v.familias.conferir()
	var lar: Dictionary = v.familias.censo()[m.casa.get_parent()]
	conferir(m.filho and lar.adultos.size() == 3 and lar.homens == 1 and lar.mulheres == 1, "O filho crescido não conta pra casal")
	# Saindo pela porta, ninguém troca de casa.
	v.rotinas.noite = false
	var casa = casa_nova(v)
	var sobra = r.moradores.filter(func(x): return x.casa.get_parent() != casa)
	for x in sobra:
		x.estado = "sair"
	var antes: int = v.familias.censo()[casa].adultos.size()
	v.familias.conferir()
	conferir(v.familias.censo()[casa].adultos.size() == antes, "Quem está saindo pela porta não se muda")
	v.queue_free()
	await process_frame
	# Um adulto por casa, nenhum casal: alguém se junta e a vila volta a crescer.
	v = await ilha(16)
	r = v.rotinas
	var casas: Array = v.construcao.casas_em_ordem()
	for x in r.moradores.slice(casas.size()):
		v.caixas.erase(x.corpo)
		x.corpo.queue_free()
	r.moradores.resize(casas.size())
	for i in casas.size():
		r.moradores[i].casa = v.construcao.ponto_de_uso(casas[i], "entrada")
		r.moradores[i].mulher = i % 2 == 0
	conferir(r.casa_para_nascer() == null, "Um por casa: ninguém nasce")
	andar(v, 12.0)
	conferir(r.casa_para_nascer() != null and no_limite(v), "Sem nenhum casal na vila, dois sozinhos se juntam")
	await fim(v)

func testar_save() -> void:
	var v = await ilha(16)
	v.oficios.repartir()
	for i in 4:
		v.familias.nascer(v.rotinas.casa_para_nascer())
		andar(v, 40.0)
	var jovem = criancas(v)[0]
	jovem.nasceu = v.ciclo.simulado - 650.0
	v.rotinas.noite = true
	v.ciclo.hora = 1000.0
	v.familias.conferir()
	var esperado := retrato(v)
	conferir(jovem.filho and criancas(v).size() == 3, "Antes de salvar: 3 crianças e um jovem na casa dos pais")
	var caminho := "user://familias-%d.save" % Time.get_ticks_usec()
	conferir(Arquivo.gravar(caminho, Arquivo.capturar(v)), "Grava")
	var d := Arquivo.ler(caminho)
	conferir(not d.is_empty(), "Lê de volta")
	var w = await ilha()
	conferir(Arquivo.restaurar(w, d), "Abre")
	conferir(retrato(w) == esperado, "Idade, sexo, tamanho, casa e ofício iguais")
	conferir(criancas(w).all(func(m): return w.caixas[m.corpo] == w.CAIXA_CRIANCA and malha(m) != malha(w.rotinas.moradores[0])), "Criança volta com corpo e caixa de criança")
	w.rotinas.noite = false
	w.ciclo.hora = 200.0
	andar(w, 650.0)
	conferir(criancas(w).is_empty() and w.rotinas.moradores.size() == 20, "Depois de abrir elas crescem na hora certa")
	# Campo ruim não abre.
	for mudanca in [{idade = -1.0}, {idade = "velho"}, {idade = NAN}, {mulher = 1}, {filho = "sim"}]:
		var ruim := d.duplicate(true)
		ruim.cidades[0].pessoas[0].merge(mudanca, true)
		Arquivo.gravar(caminho, ruim)
		conferir(Arquivo.ler(caminho).is_empty(), "Recusa pessoa com %s" % mudanca)
	DirAccess.remove_absolute(caminho)
	w.queue_free()
	await fim(v)

func retrato(v) -> Array:
	var casas: Array = v.construcao.casas_em_ordem()
	# O tamanho é refeito a cada 30 s; aqui vale o de agora.
	for m in criancas(v):
		v.familias.medir(m)
	return v.rotinas.moradores.map(func(m): return [roundi(v.familias.idade(m) * 10), m.mulher, m.crianca, m.filho, snappedf(m.corpo.scale.x, 0.001), casas.find(m.casa.get_parent()) if m.casa else -1, m.oficio])

func testar_save_antigo() -> void:
	var v = await ilha(16)
	v.oficios.repartir()
	andar(v, 60.0)
	var d: Dictionary = Arquivo.capturar(v)
	for p in d.cidades[0].pessoas:
		for chave in ["idade", "mulher", "filho"]:
			p.erase(chave)
	var retratos := []
	for i in 2:
		var w = await ilha()
		conferir(Arquivo.restaurar(w, d.duplicate(true)), "Save de antes da 4B abre")
		var n: Dictionary = w.familias.contar()
		conferir(n == {homens = 8, mulheres = 8, criancas = 0}, "Todos adultos, 8 e 8 %s" % n)
		conferir(w.oficios.contar() == v.oficios.contar(), "Com os ofícios que tinham")
		conferir(w.rotinas.casa_para_nascer() != null, "E a vila continua crescendo")
		retratos.append(retrato(w))
		w.queue_free()
		await process_frame
	conferir(retratos[0] == retratos[1], "O mesmo save abre sempre com a mesma gente")
	await fim(v)

func testar_ilha_que_ensina() -> void:
	var v = await ilha(16)
	v.deus.aprendendo = true
	conferir(v.rotinas.casa_para_nascer() == null, "Ilha que ensina: sem famílias liberadas ninguém nasce")
	v.deus.conhecimentos.append("familias")
	conferir(v.rotinas.casa_para_nascer() != null, "Liberou, nasce")
	await fim(v)

func executar() -> void:
	for caso in ["testar_comeco", "testar_nascer_e_crescer", "testar_pausa_e_ritmo", "testar_casa_nova", "testar_criancas_com_adulto", "testar_mao_e_painel", "testar_revisao", "testar_save", "testar_save_antigo", "testar_ilha_que_ensina"]:
		var pedido := OS.get_cmdline_user_args()
		if pedido.is_empty() or caso in pedido:
			await call(caso)
	conferir(casos == CASOS or not OS.get_cmdline_user_args().is_empty(), "Todos os casos foram até o fim (%d)" % casos)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
