extends "res://tests/oficios_test.gd"

# Construções desenhadas pelo GPTÉCO (28 dez): os quatro modelos com os materiais do poço e dentro do lote, a casa que troca de modelo
# no lugar, o que acende de noite, a Casa de Ofícios da obra à demolição e a pedreira com os postos e a grua.
# Rodar: godot --headless --path godot --script res://tests/modelos_test.gd [-- nome do caso]
const Catalogo = preload("res://catalogo.gd")
const Modelos = preload("res://construcoes_modelo.gd")
const Oficina = preload("res://oficina_modelo.gd")
const Pedreira = preload("res://pedreira_modelo.gd")
const Ceu = preload("res://ceu.gd")
const Canteiro = preload("res://canteiro.gd")
const CASA := "Casa de Ofícios"

func caixa(n: Node3D) -> AABB:
	var r := AABB()
	var primeira := true
	for parte: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var local := parte.transform
		var pai := parte.get_parent()
		while pai != n:
			local = pai.transform * local
			pai = pai.get_parent()
		var dela := Transform3D(Basis.from_scale(n.scale)) * local * parte.mesh.get_aabb()
		r = dela if primeira else r.merge(dela)
		primeira = false
	return r

func triangulos(malha: Mesh) -> int:
	var t := 0
	for s in malha.get_surface_count():
		t += malha.surface_get_array_index_len(s) / 3
	return t

func testar_arte() -> void:
	var poco: Node = preload("res://modelos/poco.glb").instantiate()
	var do_poco := []
	var origem: Mesh = poco.find_children("*", "MeshInstance3D", true, false)[0].mesh
	for s in origem.get_surface_count():
		do_poco.append(origem.surface_get_material(s))
	poco.free()
	# Medidas da arte, em metros, e a metade do lote.
	var esperado := {popular = [Vector3(2.595, 3.43, 2.51), 1.3125], confortavel = [Vector3(2.575, 3.12, 2.575), 1.3125], pedreira = [Vector3(6.73, 4.43, 5.61), 3.4], pedreira_2 = [Vector3(6.70, 5.49, 6.70), 3.4], casa_de_oficios = [Vector3(5.13, 4.08, 4.61), 2.6], armazem_2 = [Vector3(5.153, 4.26, 5.13), 2.94], creche = [Vector3(5.447, 3.106, 5.498), 2.8]}
	if Modelos.florestal:
		# O telhado de folha passa do lote de propósito, só acima de 1,30 m.
		esperado.popular = [Vector3(2.932, 4.099, 2.766), 1.5]
		esperado.confortavel = [Vector3(2.931, 2.686, 2.981), 1.5]
		esperado.armazem = [Vector3(4.958, 3.331, 4.075), 2.94]
		esperado.armazem_2 = [Vector3(5.338, 4.254, 4.916), 2.94]
		esperado.celeiro = [Vector3(4.038, 3.472, 3.955), 2.03]
		esperado.santuario = [Vector3(2.444, 3.304, 2.456), 1.26]
		esperado.totem = [Vector3(1.51, 3.08, 1.51), 0.77]
		esperado.poco = [Vector3(1.94, 2.351, 1.633), 1.05]
		esperado.mural = [Vector3(1.769, 2.45, 0.976), 0.9]
		esperado.casa_de_oficios = [Vector3(5.106, 4.076, 4.741), 2.6]
		esperado.pedreira = [Vector3(6.602, 4.466, 5.57), 3.4]
		esperado.pedreira_2 = [Vector3(6.782, 5.461, 6.695), 3.4]
		esperado.recanto = [Vector3(8.014, 2.442, 7.367), 4.15]
		esperado.creche = [Vector3(5.511, 2.872, 5.542), 2.8]
		for nome in Modelos.CASAS:
			var baixo := 0.0
			for s in Modelos.malhas(nome).Predio.get_surface_count():
				for p in Modelos.malhas(nome).Predio.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					if p.y <= 1.3:
						baixo = maxf(baixo, maxf(absf(p.x), absf(p.z)))
			conferir(baixo <= 1.3125, "%s: embaixo do telhado cabe no lote (%.3f)" % [nome, baixo])
	for nome: String in esperado:
		var n := Modelos.criar(nome)
		var a := caixa(n)
		conferir((a.size - esperado[nome][0]).length() < 0.05, "%s no tamanho da arte %s" % [nome, a.size])
		conferir(a.position.y > -0.3 and maxf(maxf(-a.position.x, a.end.x), maxf(-a.position.z, a.end.z)) <= esperado[nome][1], "%s dentro do lote" % nome)
		var malha: Mesh = n.get_node("Predio").mesh
		var so_do_poco := true
		for parte: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for s in parte.mesh.get_surface_count():
				var m := parte.mesh.surface_get_material(s)
				so_do_poco = so_do_poco and (m in do_poco or m == Modelos.tinta("vento") or (Modelos.e_florestal(nome) and m in ["florestal", "brasa", "agua"].map(Modelos.tinta)))
		conferir(so_do_poco, "%s com os materiais do poço" % nome)
		var outro := Modelos.criar(nome)
		conferir(outro.get_node("Predio").mesh == malha, "%s: uma malha pra todos" % nome)
		n.free()
		outro.free()
	for nome in Modelos.CASAS:
		var malha: Mesh = Modelos.malhas(nome).Predio
		var longe := 0
		for s in malha.get_surface_count():
			var lods: Array = RenderingServer.mesh_get_surface(malha.get_rid(), s).get("lods", [])
			longe += triangulos_do_nivel(lods[0], malha, s) if not lods.is_empty() else malha.surface_get_array_index_len(s) / 3
		conferir(triangulos(malha) < 8000 and (DisplayServer.get_name() == "headless" or longe < 2500), "%s: %d triângulos de perto, %d de longe" % [nome, triangulos(malha), longe])

func triangulos_do_nivel(nivel: Dictionary, malha: Mesh, s: int) -> int:
	return nivel.index_data.size() / (2 if malha.surface_get_array_len(s) <= 65536 else 4) / 3

# A casa muda no lugar: mesma porta, mesmo lote, a colisão pela forma nova e as janelas de cada modelo.
func testar_casa() -> void:
	var v = await ilha()
	var casa: Node3D = v.get_node("Casa1")
	var c = v.construcao
	var entrada: Vector3 = c.ponto_de_uso(casa, "entrada").global_position
	var antes: Dictionary = solido_da(v, casa)
	var altos := {"": antes.meia.y * 2.0}
	for nivel in ["popular", "confortavel", ""]:
		Modelos.vestir_casa(casa, nivel)
		v._solidos_chave = 0
		v._solidos_quadro = -1
		var s: Dictionary = solido_da(v, casa)
		altos[nivel] = s.meia.y * 2.0
		conferir(c.ponto_de_uso(casa, "entrada").global_position == entrada and maxf(s.meia.x, s.meia.z) <= maxf(c.ficha_de(casa).raio_mundo(), maxf(antes.meia.x, antes.meia.z)) + 0.001, "Casa %s: mesma porta e dentro do lote (%s)" % [nivel, s.meia])
		var porta: Vector3 = s.inversa * (entrada - s.centro)
		conferir(absf(porta.z) > s.meia.z, "Casa %s: a porta fica do lado de fora (%.2f de %.2f)" % [nivel, absf(porta.z), s.meia.z])
		conferir(v.ceu.modelo_da_casa(casa) != null and v.ceu.janelas_de(v.ceu.modelo_da_casa(casa).mesh) != null, "Casa %s: tem o que acender" % nivel)
	conferir(is_equal_approx(altos[""], antes.meia.y * 2.0) and absf(altos.popular - (4.10 if Modelos.florestal else 3.43)) < 0.05 and absf(altos.confortavel - (2.69 if Modelos.florestal else 3.12)) < 0.05, "A altura segue o modelo %s" % altos)
	# Noite: dono em casa, as três formas acendem juntas.
	var casas: Array = c.casas_em_ordem()
	Modelos.vestir_casa(casas[0], "popular")
	Modelos.vestir_casa(casas[1], "confortavel")
	for i in 3:
		var m = v.rotinas.moradores[i]
		v.rotinas.dar_casa(m, casas[i])
		m.estado = "em_casa"
	v.ciclo.hora = 905.0
	for i in 6:
		v.ceu.atualizar(0.3)
	var acesos := 0
	for malha in v.ceu.janelas:
		acesos += int(v.ceu.janelas[malha].no.multimesh.visible_instance_count > 0)
	conferir(acesos == (4 if Modelos.florestal else 3), "De noite acendem as três formas de casa e, no florestal, o armazém (%d)" % acesos)
	# Popular: em cada um dos quatro jeitos, duas janelas de cima e sempre uma na frente.
	Modelos.malhas("popular")
	var vidro: Mesh = Modelos.vidros[Modelos.malhas("popular").Predio]
	var d := vidro.surface_get_arrays(0)
	for jeito in 4:
		var faces := {}
		for i in d[Mesh.ARRAY_VERTEX].size():
			var uv: Vector2 = d[Mesh.ARRAY_TEX_UV][i] if jeito < 2 else d[Mesh.ARRAY_TEX_UV2][i]
			if uv[jeito % 2] > 0.5:
				var p: Vector3 = d[Mesh.ARRAY_VERTEX][i]
				var n: Vector3 = d[Mesh.ARRAY_NORMAL][i]
				faces[[n.round(), signf(p.x if absf(n.z) > 0.5 else p.z) if not Modelos.florestal else signf(p.y - 1.5)]] = true
		conferir(faces.size() == 2 and faces.keys().any(func(f): return f[0].z > 0.5), "Jeito %d: duas janelas, uma na frente" % jeito)
	# O martelo leva a casa trocada como qualquer outra.
	var quantas: int = c.prontos.size()
	c.demolicao.demolir({predio = casas[0], obra = c.demolicao.obra_de(casas[0])})
	conferir(c.prontos.size() == quantas - 1, "O martelo leva a casa popular")
	await fim(v)

func solido_da(v, n: Node3D) -> Dictionary:
	for s in v.solidos_dos_lotes().values():
		if Vector2(s.centro.x - n.position.x, s.centro.z - n.position.z).length() < 0.8:
			return s
	return {}

# Armazém florestal: as pilhas cheias não encostam no prédio nem tapam as folhas do portão, e os dois níveis acendem de noite.
func testar_armazem() -> void:
	var v = await ilha()
	var n: Node3D = Pronta.armazem(v)
	for nivel in ["", "armazem_2"]:
		if nivel != "":
			v.construcao.por_nivel(n, nivel)
		var pilhas := []
		var predio := []
		for tipo in ["madeira", "pedra"]:
			v.armazens.saldo(n, tipo).quantidade = v.armazens.saldo(n, tipo).limite
		v.armazens.exibir(n)
		for parte: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var local := parte.transform if parte.get_parent() == n else (parte.get_parent() as Node3D).transform * parte.transform
			local = Transform3D(Basis.from_scale(n.scale)) * local
			if parte.has_meta("estoque"):
				pilhas.append(local * parte.get_aabb())
			else:
				for s in parte.mesh.get_surface_count():
					for p in parte.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
						predio.append(local * p)
		var bate := pilhas.any(func(a): return predio.any(func(p): return a.has_point(p)))
		conferir(pilhas.size() == (4 if nivel else 2) and not bate, "Armazém %s: pilhas cheias fora do prédio" % nivel)
		conferir(pilhas.all(func(a): return minf(absf(a.position.x), absf(a.end.x)) > 0.95 and a.end.z < 2.94), "Armazém %s: portão livre, tudo no lote" % nivel)
		if Modelos.florestal:
			v.ciclo.hora = 905.0
			for i in 6:
				v.ceu.atualizar(0.3)
			conferir(v.ceu.acesas.get(n, 0.0) > 0.5 and v.ceu.janelas_de(v.ceu.modelo_da_casa(n).mesh) != null, "Armazém %s: janela acesa de noite" % nivel)
	await fim(v)

# Celeiro, fé, poço e Recanto florestais no jogo: sacos na baia, a chama só depois de pronto e os lampiões à noite.
func testar_outros() -> void:
	if not Modelos.florestal:
		return
	var v = await ilha()
	v.set_physics_process(false)
	var celeiro: Node3D = Pronta.celeiro(v)
	var sacos: Array = range(Catalogo.LUGARES_DE_SACOS).map(func(k): return celeiro.get_node("Sacos%d" % k)).map(func(n): return Transform3D(Basis.from_scale(celeiro.scale)) * n.transform * n.get_aabb())
	conferir(sacos.slice(0, 6).all(func(a): return absf(a.position.y - 0.328) < 0.02) and sacos.all(func(a): return a.end.z < 1.95 and minf(absf(a.position.x), absf(a.end.x)) > 0.55 and a.end.y < 1.2), "Sacos em cima da baia, fora da porta e debaixo do toldo")
	conferir(celeiro.get_node("Entrada").position.z * celeiro.scale.z > 2.1, "A entrada segue na frente da porta")
	for tipo in ["Santuário", "Totem"]:
		var o := obra(v, tipo)
		var chama: MeshInstance3D = o.modelo.find_child("Fogo", true, false)
		var na_obra := chama.get_surface_override_material(0) as ShaderMaterial
		conferir(na_obra != null and na_obra.get_shader_parameter("cor").a == 0.0, "%s em obra: a chama não aparece" % tipo)
		o.entregue = o.custo.duplicate()
		v.construcao.trabalhar(o, o.total)
		conferir(chama.get_surface_override_material(0) == null and chama.get_active_material(0) == Modelos.tinta("brasa"), "%s pronto: acesa" % tipo)
	conferir(v.poco.find_child("Agua", true, false).get_active_material(0) == Modelos.tinta("agua"), "O poço tem água")
	var o := obra(v, "Recanto do Tutu", true)
	v.ciclo.hora = 905.0
	for i in 6:
		v.ceu.atualizar(0.3)
	conferir(v.recanto.predio == o.modelo and v.recanto.luz.visible and v.ceu.acesas.get(o.modelo, 0.0) > 0.5 and v.ceu.janelas_de(v.ceu.modelo_da_casa(o.modelo).mesh) != null, "Os lampiões do Recanto acendem à noite")
	await fim(v)

func testar_oficina() -> void:
	var v = await ilha()
	var c = v.construcao
	v.deus.conhecimentos.append("casa_de_oficios")
	var o := obra(v, CASA)
	conferir(not o.is_empty() and not o.modelo.has_node("Luzes"), "Em obra não brilha")
	o.entregue = o.custo.duplicate()
	c.trabalhar(o, o.total * 0.5)
	var parte: MeshInstance3D = o.modelo.get_node("Predio")
	conferir(parte.get_surface_override_material(0) is ShaderMaterial, "A obra mostra o modelo até a altura do andamento")
	c.trabalhar(o, o.total * 0.5)
	conferir(v.oficios.casa == o.modelo and parte.get_surface_override_material(0) == null and o.modelo.has_node("Luzes"), "Pronta, com os materiais dela e a luz posta")
	v.ciclo.hora = 400.0
	v.ceu.atualizar(0.1)
	conferir(not o.modelo.get_node("Luzes").visible, "De dia a luz não aparece")
	v.ciclo.hora = 1000.0
	v.ceu.atualizar(0.1)
	conferir(o.modelo.get_node("Luzes").visible, "De noite aparece")
	# As caixas são refeitas uma vez por quadro de física.
	await physics_frame
	var s := solido_da(v, o.modelo)
	conferir(not s.is_empty() and absf(s.meia.y * 2.0 - 4.08) < 0.05, "A luz não entra na caixa do prédio %s" % s)
	c.demolicao.demolir({predio = o.modelo, obra = o})
	v.ceu.atualizar(0.1)
	conferir(v.oficios.casa == null, "O martelo leva, e o céu segue sem ela")
	conferir(Canteiro.material_de_corte(Modelos.tinta("vento")) == Canteiro.material_de_corte(Modelos.tinta("liso")), "Pano e flor entram na obra como o liso parado")
	await fim(v)

func testar_pedreira() -> void:
	for nivel in ["", "pedreira_2"]:
		await conferir_pedreira(nivel)

func conferir_pedreira(nivel: String) -> void:
	var n := Pedreira.criar() if nivel == "" else Modelos.criar(nivel)
	if nivel != "":
		n.set_meta("nivel", nivel)
	root.add_child(n)
	var desenho := Pedreira.nivel(n)
	var postos: Array = desenho.postos
	for vaga in postos.size():
		var p: Vector2 = postos[vaga].centro
		conferir(not Pedreira.solido(n, p, 0.44) and not range(vaga).any(func(outra): return p.distance_to(postos[outra].centro) < 0.9), "%s posto %d com 0,45 m livres em volta" % [nivel, vaga])
		var rota := Pedreira.entrada(n, vaga)
		var livre := true
		for i in rota.size() - 1:
			for k in 20:
				livre = livre and not Pedreira.solido(n, rota[i].lerp(rota[i + 1], k / 19.0), 0.2)
		conferir(livre and is_equal_approx(rota[0].y, Pedreira.BOCA) and rota[-1] == p, "A rota %d não passa por pedra" % vaga)
		# No golpe tem rocha: a face do corte está ao alcance da picareta.
		conferir(Pedreira.solido(n, p + postos[vaga].olha * (Pedreira.GOLPE + 0.02)), "A picareta do posto %d alcança o corte" % vaga)
	var roda: Node3D = n.get_node("Roda")
	var meio: Vector3 = roda.mesh.get_aabb().get_center()
	Pedreira.grua(1.0, n)
	conferir((roda.transform * meio).distance_to(meio) < 0.02 and is_equal_approx(n.get_node("Carga").position.y, desenho.sobe), "A roda gira no eixo e o bloco sobe %.2f" % desenho.sobe)
	var corda: AABB = n.get_node("Corda").transform * n.get_node("Corda").mesh.get_aabb()
	conferir(absf(corda.end.y - n.get_node("Corda").mesh.get_aabb().end.y) < 0.01 and absf(corda.position.y - n.get_node("Corda").mesh.get_aabb().position.y - desenho.sobe) < 0.02, "A corda encurta presa na roldana")
	Pedreira.grua(0.0, n)
	conferir(roda.transform.is_equal_approx(Transform3D.IDENTITY) and n.get_node("Corda").transform.is_equal_approx(Transform3D.IDENTITY), "Parada, igual ao desenho")
	Pedreira.icar(n)
	Pedreira.icar(n)
	var alto := 0.0
	var passou := 0.0
	while n.has_meta("icando") and passou < 6.0:
		await process_frame
		passou += root.get_process_delta_time()
		alto = maxf(alto, n.get_node("Carga").position.y)
	conferir(alto > 0.19 and absf(n.get_node("Carga").position.y) < 0.001 and passou < 5.0, "Bloco pronto: sobe e volta uma vez (%.1f s)" % passou)
	var efeitos = preload("res://particulas.gd").new()
	for i in 3:
		Pedreira.golpe(n, 2, efeitos)
	conferir(n.find_children("Golpe*", "", false, false).size() == 1 and n.get_node("Golpe2").get_child_count() == 2, "Golpe repetido reaproveita a mesma poeira")
	n.queue_free()
	await process_frame

# A cidade muda de cor com o alinhamento, no passo da Árvore dos Desejos e sem salto; obra, prévia e modelo pronto leem a mesma paleta.
func testar_cores() -> void:
	var v = await ilha()
	var arte := [load(Modelos.PALETAS[0]).get_image(), load(Modelos.PALETAS[1]).get_image()]
	# Uma folha de cada telhado, na ordem inicial, popular e confortável. Cor de vértice × tinta + brilho.
	for amostra in [[8, Color8(200, 169, 100)], [31, Color8(180, 80, 47)], [59, Color8(70, 127, 128)]]:
		var folha_em := func(coluna: int) -> Color:
			return amostra[1] * arte[0].get_pixel(coluna, amostra[0]) + arte[1].get_pixel(coluna, amostra[0])
		var inicio: Color = folha_em.call(1)
		var fim: Color = folha_em.call(2)
		conferir(minf(inicio.r, inicio.g) > inicio.b and inicio.r > inicio.b * 1.5, "Telhado amarelo no Equilíbrio")
		conferir(fim.g > fim.r and fim.g > fim.b and fim.g < inicio.g and fim.r < inicio.r, "Telhado verde mais escuro na Aurora")
	var igual := func(coluna: int) -> bool:
		return range(2).all(func(k): return range(arte[k].get_height()).all(func(y): return Modelos.mistura(k).get_pixel(0, y).is_equal_approx(arte[k].get_pixel(coluna, y))))
	v.deus.alinhamento = 0
	v.desejos.escurecer(200.0)
	conferir(Modelos.lado == 0.0 and igual.call(1), "No meio da barra, as cores do Equilíbrio")
	for ponta in [[-1, 0, "Eclipse"], [1, 2, "Aurora"]]:
		v.deus.alinhamento = ponta[0] * v.deus.TETO
		var antes: Image = Modelos.mistura(0)
		var salto := 0.0
		var junto := true
		for i in 20 * 125:
			v.desejos.escurecer(0.05)
			junto = junto and absf(Modelos.lado - v.desejos.lado) <= Modelos.PASSO_DA_COR
			if i % 5 == 4:
				var agora: Image = Modelos.mistura(0)
				for y in agora.get_height():
					var a := agora.get_pixel(0, y)
					var b := antes.get_pixel(0, y)
					salto = maxf(salto, maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))))
				antes = agora
		conferir(junto and Modelos.lado == ponta[0] and igual.call(ponta[1]), "Barra cheia: %s inteiro, junto com a Árvore" % ponta[2])
		conferir(salto <= 3.1 / 255.0, "%s sem salto de cor (maior passo em 0,25 s: %.4f)" % [ponta[2], salto])
	var folha: ShaderMaterial = Modelos.tinta("florestal")
	var parado: StandardMaterial3D = folha.get_meta("parado")
	conferir(folha.get_shader_parameter("paleta") == Modelos.valendo[0] and Canteiro.material_de_corte(folha).get_shader_parameter("textura") == Modelos.valendo[0]
		and preload("res://previa_melhoria.gd").claro(folha).albedo_texture == Modelos.valendo[0] and parado.albedo_texture == Modelos.valendo[0], "Pronta, obra e prévia com a mesma paleta")
	await fim(v)
	v = await ilha()
	v.desejos.escurecer(0.0)
	conferir(Modelos.lado == clampf(v.deus.fracao(), -1.0, 1.0), "Outra partida começa com a cor dela (%.2f)" % Modelos.lado)
	await fim(v)

func testar() -> void:
	var casos := ["testar_arte", "testar_casa", "testar_cores", "testar_armazem", "testar_outros", "testar_oficina", "testar_pedreira"]
	var pedidos := OS.get_cmdline_user_args()
	for caso in casos:
		if pedidos.is_empty() or caso.trim_prefix("testar_") in pedidos:
			print("--- ", caso)
			await call(caso)
	if sucesso:
		print("TUDO OK")
	quit(0 if sucesso else 1)
