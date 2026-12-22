extends RefCounted

# M8 · Opções do jogador, salvas entre sessões e separadas da partida.
# Mudar um valor vale na hora e já fica gravado.

static var caminho := "user://opcoes.cfg"
static var valores := {}

const PADRAO := {
	som_geral = 1.0, som_efeitos = 1.0, som_musica = 0.8,
	tela_cheia = false, resolucao = Vector2i(1440, 810), fps = 0, vsync = true,
	idioma = "pt_BR",
	velocidade_camera = 1.0, inverter_camera = false,
	# Item 7: desligada, o martelo demole direto no clique (a dica com a mão em cima continua).
	confirmar_demolicao = true,
}
const RESOLUCOES := [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1440, 810), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const LIMITES_FPS := [0, 30, 60, 120, 144]
const IDIOMAS := ["pt_BR"]

static func carregar() -> void:
	valores = PADRAO.duplicate()
	var arquivo := ConfigFile.new()
	var existe := arquivo.load(caminho) == OK
	if existe:
		for chave in PADRAO:
			var valor = arquivo.get_value("opcoes", chave, PADRAO[chave])
			if typeof(valor) == typeof(PADRAO[chave]):
				valores[chave] = valor
	# Sem opções salvas, a janela fica como o sistema abriu.
	aplicar(existe)

static func valor(chave: String) -> Variant:
	if valores.is_empty():
		carregar()
	return valores[chave]

static func definir(chave: String, novo: Variant) -> void:
	if valores.is_empty():
		carregar()
	valores[chave] = novo
	aplicar(chave in ["tela_cheia", "resolucao", "vsync"])
	salvar()

static func salvar() -> bool:
	var arquivo := ConfigFile.new()
	for chave in valores:
		arquivo.set_value("opcoes", chave, valores[chave])
	return arquivo.save(caminho) == OK

static func preparar_barramentos() -> void:
	for nome in ["Efeitos", "Musica"]:
		if AudioServer.get_bus_index(nome) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nome)
			AudioServer.set_bus_send(i, "Master")

static func volume(barramento: String, linear: float) -> void:
	var i := AudioServer.get_bus_index(barramento)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(i, linear <= 0.001)

static func aplicar(janela := true) -> void:
	preparar_barramentos()
	volume("Master", valores.som_geral)
	volume("Efeitos", valores.som_efeitos)
	volume("Musica", valores.som_musica)
	TranslationServer.set_locale(valores.idioma)
	Engine.max_fps = valores.fps
	if DisplayServer.get_name() == "headless" or not janela:
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if valores.vsync else DisplayServer.VSYNC_DISABLED)
	if valores.tela_cheia:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(valores.resolucao)
