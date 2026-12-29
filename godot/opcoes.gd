extends RefCounted

# M8 · Opções do jogador, salvas entre sessões e separadas da partida.
# Mudar um valor vale na hora e já fica gravado.

static var caminho := "user://opcoes.cfg"
static var valores := {}

const PADRAO := {
	som_geral = 1.0, som_efeitos = 1.0, som_musica = 0.8,
	tela_cheia = false, resolucao = Vector2i(1440, 810), fps = 0, vsync = true, graficos = 2,
	idioma = "pt_BR",
	velocidade_camera = 1.0, inverter_camera = false,
	# Item 7: desligada, o martelo demole direto no clique (a dica com a mão em cima continua).
	confirmar_demolicao = true,
	# 28 dez: desligada, o botão Melhorar já faz a melhoria que o tipo tem, sem abrir o painel (ui/painel_melhoria.gd).
	confirmar_melhoria_casa = true, confirmar_melhoria_armazem = true, confirmar_melhoria_pedreira = true,
	# 4A: cor do ofício no chão. 0 sempre, 1 só com o painel aberto ou o aldeão na mão, 2 desligada.
	auras = 1,
	# 27 dez: a setinha do sistema de volta, no lugar da mãozinha dourada (ponteiro.gd).
	setinha = false,
}
const RESOLUCOES := [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1440, 810), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const LIMITES_FPS := [0, 30, 60, 120, 144]
const AURAS := ["AURAS_SEMPRE", "AURAS_AO_GERENCIAR", "AURAS_DESLIGADAS"]
const IDIOMAS := ["pt_BR"]
# Varredura, rodada 4 · Baixa, média e alta (a de sempre). Muda só sombra, serrilhado e até onde a grama
# aparece: aldeões, prédios e árvores são desenhados igual em todas. A sombra é desenhada uma, duas ou quatro
# vezes por quadro (`faixas`), e o alcance dela não muda: com a câmera de longe ela sumiria.
const GRAFICOS := [
	{nome = "GRAFICOS_BAIXA", sombra = 2048, faixas = DirectionalLight3D.SHADOW_ORTHOGONAL, msaa = Viewport.MSAA_DISABLED, grama = 45.0, grama_cheia = 12.0},
	{nome = "GRAFICOS_MEDIA", sombra = 4096, faixas = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, msaa = Viewport.MSAA_2X, grama = 64.0, grama_cheia = 20.0},
	{nome = "GRAFICOS_ALTA", sombra = 4096, faixas = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, msaa = Viewport.MSAA_4X, grama = 80.0, grama_cheia = 28.0},
]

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

static func graficos() -> Dictionary:
	return GRAFICOS[clampi(valor("graficos"), 0, GRAFICOS.size() - 1)]

# A ilha lê a mesma escolha quando monta (avora._ready).
static func aplicar_graficos() -> void:
	var g := graficos()
	RenderingServer.directional_shadow_atlas_set_size(g.sombra, true)
	var arvore := Engine.get_main_loop() as SceneTree
	arvore.root.msaa_3d = g.msaa
	arvore.call_group("graficos", "aplicar_graficos", g)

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
	aplicar_graficos()
	if DisplayServer.get_name() == "headless" or not janela:
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if valores.vsync else DisplayServer.VSYNC_DISABLED)
	if valores.tela_cheia:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(valores.resolucao)
