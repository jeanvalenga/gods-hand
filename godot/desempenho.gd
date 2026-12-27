class_name Desempenho
extends SceneTree

# Entrada independente. A partida, o menu e o salvamento ficam fora deste teste.
const ILHA = preload("res://avora.tscn")
const POPULACOES = [40, 75, 150, 300]
const RELATORIO = "user://desempenho.txt"
const Opcoes = preload("res://opcoes.gd")
const NOMES_GRAFICOS = ["Baixa", "Média", "Alta"]
# Teste de desempenho exportado (.exe com a etiqueta teste_desempenho): roda sozinho em modo
# diagnóstico com 300, 600, 1.000 e 1.500 aldeões, na Baixa, na Média e na Alta (a dos testes de 20 dez),
# grava o resultado ao lado do .exe a cada vista medida: Esc ou fechar a janela não perde o que já saiu.
# O teste de 20 dez abria também a tela inicial: desenhava duas ilhas juntas, pela câmera dela, de perto e de longe.
# Aqui ela sai antes de medir; a última etapa (COMO_ANTES) a põe de volta só para comparar com aqueles números.
const COMO_ANTES = "Alta*"
const NOTA_COMO_ANTES = "* Como no teste de 20 dez, que desenhava a tela inicial e outra ilha junto. Só para comparar com ele."
# Usa uma pasta própria do usuário (Avora-teste-desempenho): não lê nem grava a partida nem as opções do jogo.
var exportado := OS.has_feature("teste_desempenho")
var diagnostico := exportado or "--diagnostico" in OS.get_cmdline_user_args()
var populacoes: Array = [300, 600, 1000, 1500] if exportado else POPULACOES
var resumo := PackedStringArray()
var duracao := 8.0
var aquecimento := 2.0
var cabecalho := PackedStringArray()
var linhas := PackedStringArray()
var qualidades := [0, 1, 2]
# Só no exportado. Etapas em ordem: [nome, gráficos, aldeões]. Medidas: "nome/aldeões/vista" -> [média,
# 1% pior, mínimo] em FPS.
var etapas := []
var etapa := ""
var medidas := {}
var descricao_graficos := PackedStringArray()
var minimizadas := PackedStringArray()
var destino := ""
var situacao := "completo"
var mostrando := false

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
	if exportado:
		nome = "%s | %s" % [etapa, nome]
		root.title = "Ávora | teste de FPS, etapa %d de %d | %s | Esc para e guarda o que já mediu" % [medidas.size() + 1, etapas.size() * 2, nome]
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
	while agora - inicio < alvo or cortes.size() < 4 or comuns.size() < 2:
		var anterior := agora
		var cortar := cortes.size() < 4 and agora-inicio >= alvo*(cortes.size()+1)/5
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
	linhas.append("  Média por quadro em ms | andar %.3f | rotas %.3f (%d pedidos) | comum %.2f | com corte %.2f (pior %.2f) | trecho com limpeza %.2f (pior %.2f) | %.2f atualizações de física/quadro | %.2f µs/passo (%d passos)" % [
		r.passos_us/1000.0/quadros, r.rotas_us/1000.0/quadros, r.rotas, comuns.reduce(somar)/comuns.size(),
		cortes.reduce(somar)/4, cortes.max(), trechos.reduce(somar)/4, trechos.max(),
		float(Engine.get_physics_frames() - fisica) / quadros, float(r.passos_us) / maxi(1,r.passos), r.passos])
	linhas.append("  Custo por quadro em ms | processo (animações e scripts) %.2f | física (simulação) %.2f | render CPU %.2f | render GPU %.2f" % [
		custo.processo/quadros, custo.fisica/quadros, custo.render_cpu/quadros, custo.render_gpu/quadros])
	RenderingServer.viewport_set_measure_render_time(viewport, false)
	if exportado:
		medidas["%s/%d/%d" % [etapa, n, vista]] = fps
		if minimizada:
			minimizadas.append(nome)
		gravar_exportado()
	return n == r.moradores.size() and r.passos_us > 0

func somar(a: float, b: float) -> float:
	return a+b

func area_de_grama(v) -> int:
	return v.paisagem.mascara.get_data().count(255)

func montar(n: int):
	seed(42017)
	var v = ILHA.instantiate()
	v.pronta = preload("res://vila_pronta.gd") # a vila de pé, pra comparar com as medidas de antes
	v.script_rotinas = RotinasMedidas
	root.add_child(v)
	v.set_process_unhandled_input(false)
	await physics_frame
	await physics_frame
	if v.rotinas.mapa.region.size == Vector2i.ZERO:
		v.rotinas.preparar_mapa()
	popular(v, n)
	return v

# Cada qualidade desenha sombra e serrilhado por outro caminho, que a placa prepara na primeira vez. Uma ilha
# fora da conta, nas duas vistas e com um trecho de estrada, tira esse engasgo da primeira medida.
func preparar_placa() -> void:
	root.title = "Ávora | teste de FPS | preparando a qualidade %s" % NOMES_GRAFICOS[Opcoes.valor("graficos")]
	var v = await montar(populacoes[0])
	var obra := preparar_estrada(v.construcao)
	for vista in 2:
		apontar(v, vista)
		if not obra.is_empty():
			v.construcao.avancar_trecho(obra, vista, 0.1, false)
		await create_timer(aquecimento).timeout
	v.free()
	await process_frame

func rodada(n: int) -> bool:
	var v = await montar(n)
	if cabecalho.is_empty():
		cabecalho = configuracao(v)
	if exportado and n == populacoes[0] and etapa != COMO_ANTES:
		var linhas_config := configuracao(v)
		descricao_graficos.append(linhas_config[4].get_slice(" | SSAO", 0) + " | " + linhas_config[5])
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
	if exportado:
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

func executar_exportado() -> void:
	var quando := Time.get_datetime_string_from_system().replace("T", "-").replace(":", "").left(15)
	destino = OS.get_executable_path().get_base_dir().path_join("resultado-desempenho-%s.txt" % quando)
	for qual in qualidades:
		for n in populacoes:
			etapas.append([NOMES_GRAFICOS[qual], qual, n])
	if 2 in qualidades:
		etapas.append([COMO_ANTES, 2, populacoes[0]])
	var junto: Node
	for e in etapas:
		var trocou: bool = e[0] != etapa
		etapa = e[0]
		if etapa == COMO_ANTES:
			junto = load("res://partida.tscn").instantiate()
			root.add_child(junto)
			await create_timer(aquecimento).timeout
		elif trocou:
			usar_graficos(e[1])
			await preparar_placa()
		if not await rodada(e[2]):
			situacao = "parou: cenário inválido com %d moradores na %s" % [e[2], etapa]
			break
	if junto:
		junto.queue_free()
	gravar_exportado()
	print(destino)
	mostrar_tabela()
	OS.shell_open(destino)

# Uma linha por qualidade e quantidade. Vista que não foi medida fica com traço.
func tabela() -> Array:
	var t := [["Qualidade", "Aldeões", "Perto média", "1% pior", "mínimo", "Longe média", "1% pior", "mínimo"]]
	for e in etapas:
		var linha := [e[0], str(e[2])]
		for vista in 2:
			for valor in medidas.get("%s/%d/%d" % [e[0], e[2], vista], [null, null, null]):
				linha.append("-" if valor == null else "%.1f" % valor)
		t.append(linha)
	return t

func texto_situacao() -> String:
	var parcial := medidas.size() < etapas.size() * 2
	return "Teste %s | %d de %d medidas | FPS" % ["parcial" if parcial and situacao == "completo" else situacao, medidas.size(), etapas.size() * 2]

func gravar_exportado() -> void:
	var partes := PackedStringArray([
		"Ávora | teste de FPS | versão %s | %s" % [ProjectSettings.get_setting("application/config/version", "sem número"), Time.get_datetime_string_from_system(false, true)],
		"Processador %s | placa %s | %s" % [OS.get_processor_name(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()],
		cabecalho[3] if cabecalho.size() > 3 else "",
		texto_situacao(), ""])
	for linha in tabela():
		var texto := ""
		for i in linha.size():
			texto += (linha[i] as String).rpad(11) if i == 0 else (linha[i] as String).lpad(13 if i in [2, 5] else 9)
		partes.append(texto)
	if etapas.back()[0] == COMO_ANTES:
		partes.append(NOTA_COMO_ANTES)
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
	var grade := GridContainer.new()
	grade.columns = 8
	grade.add_theme_constant_override("h_separation", 34)
	grade.add_theme_constant_override("v_separation", 7)
	coluna.add_child(grade)
	for linha in tabela():
		for i in linha.size():
			var celula := letreiro(linha[i], 20)
			if i > 0:
				celula.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			grade.add_child(celula)
	if etapas.back()[0] == COMO_ANTES:
		coluna.add_child(letreiro(NOTA_COMO_ANTES, 16))
	coluna.add_child(letreiro("Mande o arquivo %s, que está ao lado do programa. Esc fecha." % destino.get_file(), 20))

func letreiro(texto: String, tamanho: int) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", Color("f2ead8"))
	return l

func _process(_dt: float) -> bool:
	if not Input.is_key_pressed(KEY_ESCAPE):
		return false
	if exportado and not mostrando and not destino.is_empty():
		situacao = "interrompido com Esc"
		gravar_exportado()
		OS.shell_open(destino)
	return true
