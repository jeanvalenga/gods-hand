class_name Desempenho
extends SceneTree

# Entrada independente. A partida, o menu e o salvamento ficam fora deste teste.
const ILHA = preload("res://avora.tscn")
const POPULACOES = [40, 75, 150, 300]
const RELATORIO = "user://desempenho.txt"
const Opcoes = preload("res://opcoes.gd")
const NOMES_GRAFICOS = ["Baixa", "Média", "Alta"]
# Teste de desempenho exportado (.exe com a etiqueta teste_desempenho): roda sozinho em modo diagnóstico uma cidade cheia
# (cidade_cheia.gd), de perto e de longe, na Baixa, na Média e na Alta, e grava o resultado ao lado do .exe a cada vista
# medida: Esc ou fechar a janela não perde o que já saiu.
const Cidade = preload("res://cidade_cheia.gd")
# Usa uma pasta própria do usuário (Avora-teste-desempenho): não lê nem grava a partida nem as opções do jogo.
var exportado := OS.has_feature("teste_desempenho")
var diagnostico := exportado or "--diagnostico" in OS.get_cmdline_user_args()
var populacoes: Array = POPULACOES
var resumo := PackedStringArray()
var duracao := 8.0
var aquecimento := 2.0
var cabecalho := PackedStringArray()
var linhas := PackedStringArray()
var qualidades := [0, 1, 2]
# `--comparar-troca` (Comparar-casas-de-longe.cmd): a mesma cidade cheia, sempre na Alta, com a construção trocando pela versão simples
# em distâncias diferentes. [nome, metros das casas, metros dos outros prédios]; a primeira é a de antes de 31 dez. Vazio: por qualidade.
const TROCAS := [["Antes", 41.5, 83.0], ["60 m", 60.0, 83.0], ["80 m", 80.0, 83.0], ["100 m", 100.0, 100.0]]
var trocas := []
# Só no exportado. Medidas: "qualidade/vista" -> [média, 1% pior, mínimo] em FPS.
var etapa := ""
var medidas := {}
var descricao_graficos := PackedStringArray()
var minimizadas := PackedStringArray()
var destino := ""
var situacao := "completo"
var mostrando := false
var conteudo := ""
var placar: Label
var placar_em := 0

class RotinasMedidas extends "res://rotinas.gd":
	var passos_us := 0
	var passos := 0
	var rotas_us := 0
	var rotas := 0

	func andar(m: Morador, dt: float) -> void:
		var t := Time.get_ticks_usec()
		var antes := rotas_us
		passos += 1
		super.andar(m, dt)
		passos_us += Time.get_ticks_usec() - t - (rotas_us - antes)

	func calcular_rota(origem: Vector3, local: Vector3, estado: String, minimo: float) -> PackedVector2Array:
		var t := Time.get_ticks_usec()
		var ok := super.calcular_rota(origem, local, estado, minimo)
		rotas_us += Time.get_ticks_usec() - t
		rotas += 1
		return ok

func _initialize() -> void:
	iniciar.call_deferred()

func iniciar() -> void:
	if exportado:
		Opcoes.valores = Opcoes.PADRAO.duplicate()
		if current_scene:
			current_scene.queue_free()
	else:
		Opcoes.carregar()
	for argumento in OS.get_cmdline_user_args():
		if argumento == "--comparar-troca":
			trocas = TROCAS
			qualidades = [2]
			usar_graficos(2)
			# A janela da medida tem 720 linhas: as trocas caem nas distâncias que teriam em 1080p.
			root.mesh_lod_threshold *= 720.0 / 1080.0
		if argumento.begins_with("--graficos="):
			# 0 baixa, 1 média, 2 alta. Só nesta medição, sem gravar.
			usar_graficos(int(argumento.get_slice("=", 1)))
			qualidades = [Opcoes.valores.graficos]
		if argumento.begins_with("--populacoes="):
			populacoes = Array(argumento.get_slice("=", 1).split(",")).map(func(x): return int(x))
		if argumento.begins_with("--segundos="):
			duracao = float(argumento.get_slice("=", 1))
	if diagnostico:
		# Só no processo da medição. Não chamar Opcoes.definir, que grava.
		Engine.max_fps = 0
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1280,720)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await process_frame
	executar()

func usar_graficos(qual: int) -> void:
	Opcoes.valores.graficos = clampi(qual, 0, 2)
	Opcoes.aplicar_graficos()

func configuracao(v: Node3D) -> PackedStringArray:
	var sol: DirectionalLight3D = v.get_node("Sol")
	var ambiente: Environment = v.get_node("Camera").environment
	var modo := "janela" if root.mode == Window.MODE_WINDOWED else "tela cheia ou maximizada"
	var vsync := ["desligado","ligado","adaptativo","mailbox"][DisplayServer.window_get_vsync_mode()] as String
	return PackedStringArray([
		"Ávora | Godot %s | %s | %s | 1×" % [Engine.get_version_info().string, OS.get_name(), RenderingServer.get_video_adapter_name()],
		"Modo diagnóstico" if diagnostico else "Modo normal",
		"Renderizador %s | driver %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()],
		"Resolução %d × %d | %s | escala 3D %.2f | VSync %s | limite %s" % [root.size.x, root.size.y, modo, root.scaling_3d_scale, vsync, str(Engine.max_fps) if Engine.max_fps else "livre"],
		"Qualidade gráfica %s | MSAA 3D %s | SSAO %s | neblina %s | LOD %.2f px" % [["baixa","média","alta"][Opcoes.valor("graficos")], ["desligado","2×","4×","8×"][root.msaa_3d], ambiente.ssao_enabled, ambiente.fog_enabled, root.mesh_lod_threshold],
		"Sombras do sol %s | mapa %d px | alcance %.1f m | modo %d" % [sol.shadow_enabled, Opcoes.graficos().sombra, sol.directional_shadow_max_distance, sol.directional_shadow_mode],
		"Vila fixa, quatro cortes por vista. Comum = quadro inteiro sem corte, incluindo espera. p95 = limite dos 95% mais rápidos. Memória estática do Godot."
	])

func preparar_estrada(c) -> Dictionary:
	# Uma faixa sobre terreno natural. Só o teste pode iniciar cada trecho.
	c.selecionar("Estrada")
	for u in [30, -30]:
		for z in [25, 20, 15, -20, -15]:
			c.inicio = c.cidade(u, z)
			c.fim = c.cidade(u + signi(u)*41, z)
			c.trilha = PackedVector2Array([c.inicio, c.fim])
			if c.desenhar_faixa() and c.superficies.size() >= 8 and not c.superficies.has(-1):
				c.instalar()
				c.cancelar()
				return c.obras.pop_back()
	return {}

func popular(v, total: int) -> void:
	var r = v.rotinas
	var casas = v.construcao.casas_em_ordem()
	# Distribuição reproduzível em células livres em torno da vila.
	for i in range(r.moradores.size(), total):
		var m = r.nascer(casas[i % casas.size()])
		var p: Vector2 = v.cidade.praca.centro - Vector2(1, 2) + Vector2.from_angle(i*2.39996)*sqrt(i)*2.1
		var q: Vector2i = r.perto(p)
		m.corpo.position = v.solo_em(Vector3(q.x,0,q.y))
		m.tempo = randf_range(0.1, 4.0)
	v.oficios.repartir()

func apontar(v, vista: int) -> void:
	v.vista(1)
	v.distancia = 32 if vista == 0 else 92
	v.atualizar_camera()

func medir(v, obra: Dictionary, vista: int) -> bool:
	var r: RotinasMedidas = v.rotinas
	var n := r.moradores.size()
	apontar(v, vista)
	var nome := "%d moradores | %s" % [n, "perto" if vista == 0 else "longe"]
	if etapa != "":
		nome = "%s | %s" % [etapa, nome]
		root.title = "Ávora | teste de FPS, etapa %d de %d | %s | Esc para e guarda o que já mediu" % [medidas.size() + 1, etapas().size() * 2, nome]
	else:
		root.title = "Ávora | " + nome + " | Esc para sair"
	print(nome)
	await create_timer(aquecimento).timeout
	await process_frame
	var comuns: Array[float] = []
	var cortes: Array[float] = []
	# Desempenho 5: custo separado por quadro. Processo = scripts e animações; física = simulação dos
	# aldeões e demais passos; render = CPU e GPU medidos pelo servidor de render.
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var custo := {processo=0.0, fisica=0.0, render_cpu=0.0, render_gpu=0.0}
	var trechos: Array[float] = []
	r.passos_us = 0
	r.passos = 0
	var fisica := Engine.get_physics_frames()
	r.rotas_us = 0
	r.rotas = 0
	var inicio := Time.get_ticks_usec()
	var agora := inicio
	var alvo := duracao * 1000000
	var minimizada := false
	# A cidade cheia não tem trecho de estrada pra abrir.
	var quantos_cortes := 0 if obra.is_empty() else 4
	while agora - inicio < alvo or cortes.size() < quantos_cortes or comuns.size() < 2:
		var anterior := agora
		var cortar := cortes.size() < quantos_cortes and agora-inicio >= alvo*(cortes.size()+1)/5
		if cortar:
			var t := Time.get_ticks_usec()
			v.construcao.avancar_trecho(obra, 4*vista+cortes.size(), 0.1, false)
			trechos.append((Time.get_ticks_usec()-t)/1000.0)
		await process_frame
		agora = Time.get_ticks_usec()
		minimizada = minimizada or root.mode == Window.MODE_MINIMIZED
		custo.processo += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		custo.fisica += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		custo.render_cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport) + RenderingServer.get_frame_setup_time_cpu()
		custo.render_gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		var ms := (agora-anterior)/1000.0
		if cortar:
			cortes.append(ms)
		else:
			comuns.append(ms)
	var todos := comuns + cortes
	todos.sort()
	var quadros := todos.size()
	var p95 := todos[ceili(quadros*0.95)-1]
	# Resumo: média, 1% pior (média do 1% de quadros mais lentos) e o pior quadro, em FPS.
	var lentos := todos.slice(todos.size() - maxi(1, quadros / 100))
	var fps := [quadros*1000000.0/(agora-inicio), 1000.0 / (lentos.reduce(somar) / lentos.size()), 1000.0 / todos.back()]
	resumo.append("%s: média %.1f FPS | 1%% pior %.1f FPS | mínimo %.1f FPS" % [nome, fps[0], fps[1], fps[2]])
	linhas.append("%s | %d quadros | %.1f FPS | p95 %.2f ms | pior %.2f ms | %.1f MiB" % [
		nome, quadros, quadros*1000000.0/(agora-inicio), p95, todos.back(), OS.get_static_memory_usage()/1048576.0])
	if cortes.is_empty():
		cortes.append(0.0)
		trechos.append(0.0)
	linhas.append("  Média por quadro em ms | andar %.3f | rotas %.3f (%d pedidos) | comum %.2f | com corte %.2f (pior %.2f) | trecho com limpeza %.2f (pior %.2f) | %.2f atualizações de física/quadro | %.2f µs/passo (%d passos)" % [
		r.passos_us/1000.0/quadros, r.rotas_us/1000.0/quadros, r.rotas, comuns.reduce(somar)/comuns.size(),
		cortes.reduce(somar)/cortes.size(), cortes.max(), trechos.reduce(somar)/trechos.size(), trechos.max(),
		float(Engine.get_physics_frames() - fisica) / quadros, float(r.passos_us) / maxi(1,r.passos), r.passos])
	linhas.append("  Custo por quadro em ms | processo (animações e scripts) %.2f | física (simulação) %.2f | render CPU %.2f | render GPU %.2f" % [
		custo.processo/quadros, custo.fisica/quadros, custo.render_cpu/quadros, custo.render_gpu/quadros])
	RenderingServer.viewport_set_measure_render_time(viewport, false)
	if etapa != "":
		medidas["%s/%d" % [etapa, vista]] = fps
		if minimizada:
			minimizadas.append(nome)
		gravar_exportado()
	return n == r.moradores.size() and r.passos_us > 0

func somar(a: float, b: float) -> float:
	return a+b

func area_de_grama(v) -> int:
	return v.paisagem.mascara.get_data().count(255)

func montar(n: int, vila_de_pe: Script = preload("res://vila_pronta.gd")):
	seed(42017)
	var v = ILHA.instantiate()
	v.pronta = vila_de_pe # a vila de pé, pra comparar com as medidas de antes
	v.script_rotinas = RotinasMedidas
	root.add_child(v)
	if vila_de_pe == Cidade:
		v.set_physics_process(false)
	v.set_process_unhandled_input(false)
	await physics_frame
	await physics_frame
	if v.rotinas.mapa.region.size == Vector2i.ZERO:
		v.rotinas.preparar_mapa()
	if n > 0:
		popular(v, n)
	return v

func rodada(n: int) -> bool:
	var v = await montar(n)
	if cabecalho.is_empty():
		cabecalho = configuracao(v)
	# Desde a M2 a grama sai da faixa inteira ao confirmar a estrada.
	var antes := area_de_grama(v)
	var obra := preparar_estrada(v.construcao)
	var ok: bool = not obra.is_empty() and v.rotinas.moradores.size() == n
	for vista in 2:
		if ok:
			ok = await medir(v, obra, vista)
	ok = ok and area_de_grama(v) < antes
	v.free()
	await process_frame
	return ok

func executar() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Para medir FPS abra o teste com janela.")
		quit(1)
		return
	root.gui_disable_input = true
	if exportado or not trocas.is_empty():
		await executar_exportado()
		return
	for n in populacoes:
		if not await rodada(n):
			push_error("Cenário inválido com %d moradores." % n)
			quit(1)
			return
	var caminho := ProjectSettings.globalize_path(RELATORIO)
	if not gravar(caminho):
		quit(1)
		return
	print(caminho)
	OS.shell_open(caminho)
	quit()

func gravar(caminho: String) -> bool:
	var partes := cabecalho.duplicate()
	if not resumo.is_empty():
		partes.append_array(PackedStringArray(["", "Resumo"]) + resumo + PackedStringArray(["", "Detalhes"]))
	return escrever(caminho, "\n".join(partes + linhas)+"\n")

func escrever(caminho: String, texto: String) -> bool:
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if not arquivo:
		return false
	arquivo.store_string(texto)
	arquivo.flush()
	var erro := arquivo.get_error()
	arquivo.close()
	return erro == OK

# A mesma cidade serve às três qualidades: antes de cada uma, tudo volta ao mesmo ponto.
# O save comum não conhece a duração artificial das obras do teste. Guarda a
# fração pronta no tempo normal e alonga de novo só depois de reabrir.
func preparar_cidade() -> Dictionary:
	var v = await montar(0, Cidade)
	var cidade := Cidade.new(v)
	cidade.erguer()
	cidade.arrumar()
	cidade.passar(cidade.ACOMODAR)
	cidade.arrumar()
	for o in v.construcao.obras:
		o.feito /= Cidade.OBRA_LENTA
		o.total /= Cidade.OBRA_LENTA
	var inicio := preload("res://arquivo.gd").capturar(v)
	v.free()
	await process_frame
	return inicio

func executar_exportado() -> void:
	var quando := Time.get_datetime_string_from_system().replace("T", "-").replace(":", "").left(15)
	destino = OS.get_executable_path().get_base_dir().path_join("resultado-desempenho-%s.txt" % quando)
	if not trocas.is_empty():
		destino = ProjectSettings.globalize_path("user://comparar-casas-de-longe-%s.txt" % quando)
	criar_placar()
	placar.text = "Montando a cidade..."
	await process_frame
	await process_frame
	var inicio := await preparar_cidade()
	for i in etapas().size():
		etapa = etapas()[i]
		var v = await montar(0, Cidade)
		if not preload("res://arquivo.gd").restaurar(v, inicio.duplicate(true)) or v.construcao.obras.size() != Cidade.OBRAS:
			v.free()
			situacao = "parou: não foi possível repor a cidade em " + etapa
			break
		for o in v.construcao.obras:
			o.feito *= Cidade.OBRA_LENTA
			o.total *= Cidade.OBRA_LENTA
		v.rotinas.preparar_mapa()
		v.rotinas.atualizar_rede()
		var cidade := Cidade.new(v)
		var n := cidade.contar()
		conteudo = "Cidade com %d moradores, %d casas, %d outros prédios, %d campos e %d obras ou reformas" % [n.moradores, n.casas, n.predios - n.casas, n.campos, n.obras]
		usar_graficos(qualidades[0 if trocas else i])
		if trocas:
			preload("res://construcoes_modelo.gd").trocar_em(trocas[i][1], trocas[i][2])
		var linhas_config := configuracao(v)
		if cabecalho.is_empty():
			cabecalho = linhas_config
		descricao_graficos.append(linhas_config[4].get_slice(" | SSAO", 0) + " | " + linhas_config[5])
		# Cada qualidade desenha sombra e serrilhado por outro caminho, que a placa prepara na primeira vez: fora da conta.
		root.title = "Ávora | teste de FPS | preparando a qualidade %s" % etapa
		for vista in [1, 0]:
			apontar(v, vista)
			await create_timer(aquecimento).timeout
		seed(42017)
		preload("res://gestos.gd").sorte.seed = 42017
		v.set_physics_process(true)
		for vista in 2:
			if not await medir(v, {}, vista):
				situacao = "parou: a cidade mudou na qualidade %s" % etapa
				break
		v.free()
		await process_frame
		if situacao != "completo":
			break
	gravar_exportado()
	print(destino)
	mostrar_tabela()

func etapas() -> Array:
	return trocas.map(func(t): return t[0]) if trocas else qualidades.map(func(q): return NOMES_GRAFICOS[q])

func criar_placar() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 100
	root.add_child(camada)
	placar = letreiro("", 26)
	placar.add_theme_color_override("font_outline_color", Color("1d2430"))
	placar.add_theme_constant_override("outline_size", 10)
	placar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 92)
	placar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	placar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camada.add_child(placar)

# Uma linha por qualidade. Vista que não foi medida fica com traço.
func tabela() -> Array:
	var t := [["Troca a" if trocas else "Qualidade", "Perto média", "1% pior", "mínimo", "Longe média", "1% pior", "mínimo"]]
	for nome in etapas():
		var linha := [nome]
		for vista in 2:
			for valor in medidas.get("%s/%d" % [nome, vista], [null, null, null]):
				linha.append("-" if valor == null else "%.1f" % valor)
		t.append(linha)
	return t

func texto_situacao() -> String:
	var parcial := medidas.size() < etapas().size() * 2
	return "Teste %s | %d de %d medidas | FPS" % ["parcial" if parcial and situacao == "completo" else situacao, medidas.size(), etapas().size() * 2]

func gravar_exportado() -> void:
	var partes := PackedStringArray([
		"Ávora | teste de FPS | versão %s | %s" % [ProjectSettings.get_setting("application/config/version", "sem número"), Time.get_datetime_string_from_system(false, true)],
		"Processador %s | placa %s | %s" % [OS.get_processor_name(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()],
		cabecalho[3] if cabecalho.size() > 3 else "",
		conteudo, texto_situacao(), ""])
	for linha in tabela():
		var texto := ""
		for i in linha.size():
			texto += (linha[i] as String).rpad(11) if i == 0 else (linha[i] as String).lpad(13 if i in [1, 4] else 9)
		partes.append(texto)
	if not minimizadas.is_empty():
		partes.append_array(["", "Janela minimizada durante a medida (não vale): " + "; ".join(minimizadas)])
	partes.append_array(["", "Detalhes"])
	partes.append_array(cabecalho.slice(0, 4))
	partes.append_array(descricao_graficos)
	partes.append_array(linhas)
	if escrever(destino, "\n".join(partes) + "\n"):
		return
	# Pasta do .exe sem permissão de escrita: vai para a pasta própria do teste.
	destino = ProjectSettings.globalize_path("user://" + destino.get_file())
	escrever(destino, "\n".join(partes) + "\n")

func mostrar_tabela() -> void:
	mostrando = true
	placar.hide()
	Engine.max_fps = 30
	root.title = "Ávora | teste de FPS terminado | Esc para fechar"
	var fundo := ColorRect.new()
	fundo.color = Color("1d2430")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(centro)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 18)
	centro.add_child(coluna)
	coluna.add_child(letreiro("%s · %s" % [RenderingServer.get_video_adapter_name(), texto_situacao()], 24))
	coluna.add_child(letreiro(conteudo, 20))
	var grade := GridContainer.new()
	grade.columns = 7
	grade.add_theme_constant_override("h_separation", 34)
	grade.add_theme_constant_override("v_separation", 7)
	coluna.add_child(grade)
	for linha in tabela():
		for i in linha.size():
			var celula := letreiro(linha[i], 20)
			if i > 0:
				celula.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			grade.add_child(celula)
	coluna.add_child(letreiro(("Mande este texto, que também abriu no Bloco de Notas. Esc fecha." if trocas else "Mande o arquivo %s, que está ao lado do programa. Esc fecha." % destino.get_file()), 20))
	OS.shell_open(destino)

func letreiro(texto: String, tamanho: int) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", Color("f2ead8"))
	return l

func _process(_dt: float) -> bool:
	if placar and etapa != "" and Time.get_ticks_msec() - placar_em > 250:
		placar_em = Time.get_ticks_msec()
		placar.text = "%d FPS  •  qualidade %s  •  %d de %d  •  Esc para e guarda" % [Engine.get_frames_per_second(), etapa, mini(medidas.size() + 1, etapas().size() * 2), etapas().size() * 2]
	if not Input.is_key_pressed(KEY_ESCAPE):
		return false
	if (exportado or trocas) and not mostrando and not destino.is_empty():
		situacao = "interrompido com Esc"
		gravar_exportado()
		OS.shell_open(destino)
	return true
