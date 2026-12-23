class_name Desempenho
extends SceneTree

# Entrada independente. A partida, o menu e o salvamento ficam fora deste teste.
const ILHA = preload("res://avora.tscn")
const POPULACOES = [40, 75, 150, 300]
const RELATORIO = "user://desempenho.txt"
# Teste de desempenho exportado (.exe com a etiqueta teste_desempenho): roda sozinho em modo
# diagnóstico com 300, 600, 1.000 e 1.500 aldeões e grava o resultado ao lado do .exe.
# Usa uma pasta própria do usuário (Avora-teste-desempenho): não lê nem grava a partida nem as opções do jogo.
var exportado := OS.has_feature("teste_desempenho")
var diagnostico := exportado or "--diagnostico" in OS.get_cmdline_user_args()
var populacoes: Array = [300, 600, 1000, 1500] if exportado else POPULACOES
var resumo := PackedStringArray()
var duracao := 8.0
var aquecimento := 2.0
var cabecalho := PackedStringArray()
var linhas := PackedStringArray()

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
	if not exportado:
		preload("res://opcoes.gd").carregar()
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--graficos="):
			# 0 baixa, 1 média, 2 alta. Só nesta medição, sem gravar.
			var Opcoes = preload("res://opcoes.gd")
			Opcoes.valor("graficos")
			Opcoes.valores.graficos = int(argumento.get_slice("=", 1))
			Opcoes.aplicar_graficos()
		if argumento.begins_with("--populacoes="):
			populacoes = Array(argumento.get_slice("=", 1).split(",")).map(func(x): return int(x))
	if diagnostico:
		# Só no processo da medição. Não chamar Opcoes.definir, que grava.
		Engine.max_fps = 0
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1280,720)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await process_frame
	executar()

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
		"Qualidade gráfica %s | MSAA 3D %s | SSAO %s | neblina %s | LOD %.2f px" % [["baixa","média","alta"][preload("res://opcoes.gd").valor("graficos")], ["desligado","2×","4×","8×"][root.msaa_3d], ambiente.ssao_enabled, ambiente.fog_enabled, root.mesh_lod_threshold],
		"Sombras do sol %s | mapa %d px | alcance %.1f m | modo %d" % [sol.shadow_enabled, preload("res://opcoes.gd").graficos().sombra, sol.directional_shadow_max_distance, sol.directional_shadow_mode],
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
		var p := Vector2(5,22) + Vector2.from_angle(i*2.39996)*sqrt(i)*2.1
		var q: Vector2i = r.perto(p)
		m.corpo.position = v.solo_em(Vector3(q.x,0,q.y))
		m.tempo = randf_range(0.1, 4.0)

func medir(v, obra: Dictionary, vista: int) -> bool:
	var r: RotinasMedidas = v.rotinas
	var n := r.moradores.size()
	v.vista(1)
	v.distancia = 32 if vista == 0 else 92
	v.atualizar_camera()
	var nome := "%d moradores | %s" % [n, "perto" if vista == 0 else "longe"]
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
	while agora - inicio < alvo or cortes.size() < 4 or comuns.size() < 2:
		var anterior := agora
		var cortar := cortes.size() < 4 and agora-inicio >= alvo*(cortes.size()+1)/5
		if cortar:
			var t := Time.get_ticks_usec()
			v.construcao.avancar_trecho(obra, 4*vista+cortes.size(), 0.1, false)
			trechos.append((Time.get_ticks_usec()-t)/1000.0)
		await process_frame
		agora = Time.get_ticks_usec()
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
	resumo.append("%s: média %.1f FPS | 1%% pior %.1f FPS | mínimo %.1f FPS" % [
		nome, quadros*1000000.0/(agora-inicio), 1000.0 / (lentos.reduce(somar) / lentos.size()), 1000.0 / todos.back()])
	linhas.append("%s | %d quadros | %.1f FPS | p95 %.2f ms | pior %.2f ms | %.1f MiB" % [
		nome, quadros, quadros*1000000.0/(agora-inicio), p95, todos.back(), OS.get_static_memory_usage()/1048576.0])
	linhas.append("  Média por quadro em ms | andar %.3f | rotas %.3f (%d pedidos) | comum %.2f | com corte %.2f (pior %.2f) | trecho com limpeza %.2f (pior %.2f) | %.2f atualizações de física/quadro | %.2f µs/passo (%d passos)" % [
		r.passos_us/1000.0/quadros, r.rotas_us/1000.0/quadros, r.rotas, comuns.reduce(somar)/comuns.size(),
		cortes.reduce(somar)/4, cortes.max(), trechos.reduce(somar)/4, trechos.max(),
		float(Engine.get_physics_frames() - fisica) / quadros, float(r.passos_us) / maxi(1,r.passos), r.passos])
	linhas.append("  Custo por quadro em ms | processo (animações e scripts) %.2f | física (simulação) %.2f | render CPU %.2f | render GPU %.2f" % [
		custo.processo/quadros, custo.fisica/quadros, custo.render_cpu/quadros, custo.render_gpu/quadros])
	RenderingServer.viewport_set_measure_render_time(viewport, false)
	return n == r.moradores.size() and r.passos_us > 0

func somar(a: float, b: float) -> float:
	return a+b

func area_de_grama(v) -> int:
	return v.paisagem.mascara.get_data().count(255)

func rodada(n: int) -> bool:
	seed(42017)
	var v = ILHA.instantiate()
	v.script_rotinas = RotinasMedidas
	root.add_child(v)
	v.set_process_unhandled_input(false)
	await physics_frame
	await physics_frame
	if v.rotinas.mapa.region.size == Vector2i.ZERO:
		v.rotinas.preparar_mapa()
	if cabecalho.is_empty():
		cabecalho = configuracao(v)
	popular(v, n)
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
	for n in populacoes:
		if not await rodada(n):
			push_error("Cenário inválido com %d moradores." % n)
			quit(1)
			return
	var caminho := ProjectSettings.globalize_path(RELATORIO)
	if exportado:
		caminho = OS.get_executable_path().get_base_dir().path_join("resultado-desempenho.txt")
	if not gravar(caminho):
		quit(1)
		return
	print(caminho)
	OS.shell_open(caminho)
	quit()

func gravar(caminho: String) -> bool:
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if not arquivo:
		return false
	var partes := cabecalho.duplicate()
	if not resumo.is_empty():
		partes.append_array(PackedStringArray(["", "Resumo"]) + resumo + PackedStringArray(["", "Detalhes"]))
	arquivo.store_string("\n".join(partes + linhas)+"\n")
	arquivo.flush()
	var erro := arquivo.get_error()
	arquivo.close()
	return erro == OK

func _process(_dt: float) -> bool:
	return Input.is_key_pressed(KEY_ESCAPE)
