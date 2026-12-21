extends Node

# Item 25 (21 dez): diagnóstico de aldeão deslizando, pra jogar normalmente no PC do Jean.
# Liga só no executável exportado com a etiqueta diagnostico_deslize ou com o argumento
# --diagnostico-deslize (editor: godot --path godot -- --diagnostico-deslize).
# Grava deslizes.txt ao lado do .exe (fora dele, em user://). Um registro por episódio por aldeão,
# a linha de fim quando ele volta ao normal e um sinal de vida a cada 5 minutos.
# F8 marca no arquivo "vi deslizar agora", com o estado dos aldeões andando na tela (até 8):
# se o Jean marcar e o monitor não tiver acusado nada, o problema é de render, não da simulação.
const Monitor = preload("res://monitor_deslize.gd")
const MAXIMO_REGISTROS := 300
const SINAL_DE_VIDA := 300.0

var vila: Node3D
var monitor := Monitor.new()
var arquivo: FileAccess
var registros := 0
var relogio := 0.0
var proximo_sinal := SINAL_DE_VIDA

static func ligado() -> bool:
	return OS.has_feature("diagnostico_deslize") or "--diagnostico-deslize" in OS.get_cmdline_user_args()

static func caminho() -> String:
	if OS.has_feature("template"):
		return OS.get_executable_path().get_base_dir().path_join("deslizes.txt")
	return "user://deslizes.txt"

func _ready() -> void:
	vila = get_parent()
	monitor.so_na_tela = true
	process_priority = 1000
	var destino := caminho()
	arquivo = FileAccess.open(destino, FileAccess.READ_WRITE) if FileAccess.file_exists(destino) else FileAccess.open(destino, FileAccess.WRITE)
	if arquivo == null:
		destino = "user://deslizes.txt"
		arquivo = FileAccess.open(destino, FileAccess.READ_WRITE) if FileAccess.file_exists(destino) else FileAccess.open(destino, FileAccess.WRITE)
	if arquivo == null:
		push_warning("Diagnóstico de deslize: não deu pra criar " + destino)
		set_process(false)
		return
	arquivo.seek_end()
	var janela := get_viewport().get_visible_rect().size
	escrever("=== Início %s | placa %s | %s | janela %dx%d | vsync %d | limite fps %d | física %d Hz" % [
		Time.get_datetime_string_from_system(false, true), RenderingServer.get_video_adapter_name(),
		ProjectSettings.get_setting("rendering/renderer/rendering_method"), janela.x, janela.y,
		DisplayServer.window_get_vsync_mode(), Engine.max_fps, Engine.physics_ticks_per_second])
	print("Diagnóstico de deslize ligado: ", ProjectSettings.globalize_path(destino))

func _process(dt: float) -> void:
	relogio += dt
	if vila.rotinas == null or vila.camera == null:
		return
	var achados: Dictionary = monitor.observar(vila.rotinas, vila.camera)
	for d in achados["novos"]:
		if registros < MAXIMO_REGISTROS:
			escrever("%s DESLIZE %s" % [hora(), Monitor.linha(d)])
		elif registros == MAXIMO_REGISTROS:
			escrever("%s limite de %d registros atingido, o resto não é gravado" % [hora(), MAXIMO_REGISTROS])
		registros += 1
	for d in achados["fechados"]:
		if registros < MAXIMO_REGISTROS:
			escrever("%s fim aldeao %d, deslizou cerca de %.1f s" % [hora(), d["aldeao"], d["segundos"]])
	if relogio >= proximo_sinal:
		proximo_sinal += SINAL_DE_VIDA
		escrever("%s rodando | %d fps | %d moradores | %d episódios até agora" % [hora(), Engine.get_frames_per_second(), vila.rotinas.moradores.size(), monitor.total])

func _input(evento: InputEvent) -> void:
	if arquivo == null or not (evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_F8):
		return
	var planos: Array = vila.camera.get_frustum()
	var andando: Array = []
	for m in vila.rotinas.moradores:
		if m.corpo.visible and m.velocidade > 0.1 and monitor.na_tela(planos, m.corpo.position):
			andando.append(m)
	andando.sort_custom(func(a, b): return a.corpo.position.distance_squared_to(vila.camera.position) < b.corpo.position.distance_squared_to(vila.camera.position))
	escrever("%s F8 JEAN VIU DESLIZE | %d fps | %d andando na tela | %d episódios abertos" % [hora(), Engine.get_frames_per_second(), andando.size(), monitor.episodios.size()])
	for m in andando.slice(0, 8):
		escrever("    " + Monitor.linha(monitor.descrever(vila.rotinas, m, vila.camera, -1.0)))

func hora() -> String:
	return "[%02d:%02d]" % [int(relogio) / 60, int(relogio) % 60]

func escrever(texto: String) -> void:
	arquivo.store_line(texto)
	arquivo.flush()
