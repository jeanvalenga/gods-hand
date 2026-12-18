extends "res://desempenho.gd"

func executar() -> void:
	duracao = 0.2
	aquecimento = 0.45
	for n in POPULACOES:
		if not await rodada(n):
			push_error("Falhou com %d moradores" % n)
			quit(1)
			return
	var caminho := "user://teste-desempenho-%d.txt" % Time.get_ticks_usec()
	if linhas.size() != 16 or not gravar(caminho):
		quit(1)
		return
	var texto := FileAccess.get_file_as_string(caminho)
	DirAccess.remove_absolute(caminho)
	if texto.count(" FPS") != 8 or texto.count("trecho com limpeza") != 8 or texto.contains("nan"):
		quit(1)
		return
	print("TUDO OK")
	quit()
