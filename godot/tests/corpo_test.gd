extends SceneTree

# 4F, parte 2: os quatro modelos da vila (corpos.gd) e a barriga em três estágios.
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Aparencia = preload("res://aparencia.gd")
const Corpos = preload("res://corpos.gd")
const Multidao = preload("res://multidao.gd")
const CASOS = ["testar_malhas", "testar_pessoa", "testar_barriga"]
var sucesso := true
var casos := 0

func _initialize() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	executar.call_deferred()

func conferir(condicao: bool, nome: String) -> void:
	print(nome, " ", condicao)
	sucesso = sucesso and condicao

func ilha() -> Node3D:
	seed(4242)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.celeiros.consumindo = false
	return v

func malha(m) -> Mesh:
	return Aparencia.corpo_de(m.corpo).mesh

func testar_malhas() -> void:
	var modelo: Node3D = preload("res://modelos/aldeao.glb").instantiate()
	var skin := Aparencia.corpo_de(modelo).skin
	var ossos := Aparencia.ossos_de(skin)
	var solas := []
	var alturas := {}
	for tipo in ["homem", "mulher", "menino", "menina", "velho", "velha"]:
		for corte in (2 if tipo in ["homem", "mulher"] else 1):
			for estagio in (4 if tipo == "mulher" else 1):
				var m := Aparencia.malha_de(skin, tipo, corte, estagio)
				var a := m.surface_get_arrays(0)
				var pontos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var pesos: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
				var certo := true
				var sola := INF
				var topo := -INF
				for i in pontos.size():
					var soma := 0.0
					for j in 4:
						soma += pesos[4 * i + j]
					certo = certo and pontos[i].is_finite() and a[Mesh.ARRAY_NORMAL][i].is_normalized() and absf(soma - 1.0) < 0.01
					sola = minf(sola, pontos[i].z)
					topo = maxf(topo, pontos[i].z)
				solas.append(sola)
				alturas[tipo] = topo
				var triangulos: int = a[Mesh.ARRAY_INDEX].size() / 3
				# O corpo antigo tinha 6 superfícies, 3.967 vértices e 1.852 triângulos (2.040 na mulher).
				conferir(certo and m.get_surface_count() == 1 and pontos.size() < 1500 and triangulos < 2300, "%s %d %d: inteiro, uma superfície, %d vértices e %d triângulos" % [tipo, corte, estagio, pontos.size(), triangulos])
	conferir(solas.max() - solas.min() < 0.002 and absf(solas[0] + 0.934) < 0.004, "Todos com a sola no mesmo chão")
	conferir(alturas.values().max() - alturas.values().min() < 0.12, "Cabeças na mesma altura pro chapéu")
	var longe := 0
	for tipo in Multidao.CORPOS_DE_LONGE:
		var a := Corpos.de_longe(ossos, tipo)
		longe += a[Mesh.ARRAY_INDEX].size() / 3
		conferir(a[Mesh.ARRAY_BONES].size() == 4 * a[Mesh.ARRAY_VERTEX].size() and a[Mesh.ARRAY_INDEX].size() > 600, "De longe, %s vai só com os vértices que usa" % tipo)
	conferir(longe < 800, "Os dois corpos de longe juntos: %d triângulos" % longe)
	var player: AnimationPlayer = modelo.get_node("AnimationPlayer")
	Aparencia.aliviar(player)
	var trilhas := 0
	var sobra := false
	for nome in player.get_animation_list():
		var clipe := player.get_animation(nome)
		trilhas = maxi(trilhas, clipe.get_track_count())
		for i in clipe.get_track_count():
			var osso := clipe.track_get_path(i).get_concatenated_subnames()
			# Nos gestos do trabalho, um osso da mão que o corpo não usa é a ferramenta (gestos.gd).
			if not (Aparencia.Gestos.GESTOS.has(nome) and osso == Aparencia.Gestos.osso_da_ferramenta(nome)):
				sobra = sobra or osso.get_slice(".", 0) in Aparencia.SEM_USO
	conferir(not sobra and trilhas >= 18, "Clipes sem as trilhas dos dedos (%d por clipe)" % trilhas)
	modelo.free()
	casos += 1

func testar_pessoa() -> void:
	var v = await ilha()
	var r = v.rotinas
	var homem = r.moradores.filter(func(m): return not m.mulher)[0]
	var mulher = r.moradores.filter(func(m): return m.mulher)[0]
	var vistos := {}
	for m in [homem, mulher]:
		var cor: int = m.cores
		var nos: int = m.corpo.find_children("*", "", true, false).size()
		vistos[malha(m)] = true
		v.familias.definir(m, m.mulher, 100.0)
		vistos[malha(m)] = true
		v.familias.crescer(m)
		conferir(vistos.has(malha(m)) and m.cores == cor, "Cresce com as mesmas cores")
		v.velhice.virar_idoso(m)
		vistos[malha(m)] = true
		conferir(m.corpo.find_children("*", "", true, false).size() == nos, "Trocar de corpo não cria nó")
		var paleta: Image = Aparencia.corpo_de(m.corpo).get_active_material(0).albedo_texture.get_image()
		conferir(paleta.get_pixel(2, 0).to_html(false) == Aparencia.GRISALHO and paleta.get_pixel(0, 0).to_html(false) == Aparencia.CORES.Shirt[cor & 7], "Cabelo branco, roupa a mesma")
	conferir(vistos.size() == 6, "Homem, mulher, menino, menina, velho e velha são seis corpos")
	# Quem tem as mesmas cores divide o material.
	conferir(Aparencia.tinta(homem.cores) == Aparencia.tinta(homem.cores) and Aparencia.tinta(homem.cores) != Aparencia.tinta(homem.cores ^ 1), "Um material por combinação de cores")
	casos += 1
	v.queue_free()
	await process_frame

func testar_barriga() -> void:
	var v = await ilha()
	var f = v.familias
	var m = v.rotinas.moradores.filter(func(x): return x.mulher)[0]
	for x in v.rotinas.moradores:
		x.gravida_ate = -1.0
		f.vestir(x)
	var sem := malha(m)
	m.gravida_ate = f.agora() + f.GRAVIDEZ
	m.pai_do_bebe = v.rotinas.moradores.filter(func(x): return not x.mulher)[0].id
	f.vestir(m)
	var fases := [malha(m)]
	conferir(f.barriga(m) == 1 and fases[0] != sem, "Engravidou: primeira barriga na hora")
	var trocas := []
	for i in 72:
		v.ciclo.simulado += 5.0
		if f.agora() < m.gravida_ate:
			f.partos()
			if malha(m) != fases[-1]:
				fases.append(malha(m))
				trocas.append((i + 1) * 5)
	conferir(fases.size() == 3 and trocas in [[125, 245], [120, 240]], "Três estágios, trocando a cada 2 min (%s)" % [trocas])
	var frente := fases.map(func(x): return x.get_aabb().position.y)
	conferir(frente[0] > frente[1] - 0.001 and frente[1] > frente[2] + 0.01, "Cada um maior que o anterior")
	# No save: abre com a barriga do estágio em que estava.
	v.ciclo.simulado = m.gravida_ate - 200.0
	f.vestir(m)
	var i: int = v.rotinas.moradores.find(m)
	var w = await ilha()
	conferir(Pronta.restaurar(w, Arquivo.capturar(v)) and w.familias.barriga(w.rotinas.moradores[i]) == 2 and malha(w.rotinas.moradores[i]) == malha(m), "Reabrir mantém a barriga")
	w.queue_free()
	v.ciclo.simulado = m.gravida_ate + 1.0
	conferir(f.barriga(m) == 3, "Passou da hora: fica no último")
	f.dar_a_luz(m)
	conferir(f.barriga(m) == 0 and malha(m) == sem and v.rotinas.moradores.back().crianca, "Nasceu: a barriga some")
	casos += 1
	v.queue_free()
	await process_frame

func executar() -> void:
	var pedido := OS.get_cmdline_user_args()
	for caso in CASOS:
		if pedido.is_empty() or caso in pedido:
			await call(caso)
	conferir(casos == CASOS.size() or not pedido.is_empty(), "Todos os casos foram até o fim (%d)" % casos)
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
