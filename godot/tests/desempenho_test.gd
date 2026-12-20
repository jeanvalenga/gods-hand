extends "res://desempenho.gd"

func executar() -> void:
	if diagnostico and (root.size != Vector2i(1280,720) or Engine.max_fps != 0):
		push_error("O diagnóstico precisa de 720p e FPS livre")
		quit(1)
		return
	duracao = 0.2
	aquecimento = 0.45
	for n in POPULACOES:
		if not await rodada(n):
			push_error("Falhou com %d moradores" % n)
			quit(1)
			return
	var caminho := "user://teste-desempenho-%d.txt" % Time.get_ticks_usec()
	if linhas.size() != 24 or not gravar(caminho):
		quit(1)
		return
	var texto := FileAccess.get_file_as_string(caminho)
	DirAccess.remove_absolute(caminho)
	for campo in ["Modo diagnóstico" if diagnostico else "Modo normal", "Renderizador", "driver", "Resolução %d × %d" % [root.size.x, root.size.y], "Qualidade", "MSAA", "Sombras do sol", "VSync"]:
		if not texto.get_slice("40 moradores",0).contains(campo):
			push_error("Configuração ausente: " + campo)
			quit(1)
			return
	# Resumo no começo (média, 1% pior e mínimo em FPS por vista); depois os detalhes.
	var detalhes := texto.get_slice("Detalhes", 1)
	if texto.count("1% pior") != 8 or texto.count("mínimo") != 8:
		push_error("Resumo incompleto")
		quit(1)
		return
	if detalhes.count("µs/passo") != 8 or detalhes.count(" FPS") != 8 or texto.count("trecho com limpeza") != 8 or texto.count("render GPU") != 8 or texto.contains("nan"):
		quit(1)
		return
	print("TUDO OK")
	quit()
