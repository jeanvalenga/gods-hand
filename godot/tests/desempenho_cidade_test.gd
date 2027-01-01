extends "res://desempenho.gd"

# O testador em .exe, sem tela: a cidade cheia sobe com tudo que o jogo constrói, a conta bate e a tabela sai.
func iniciar() -> void:
	exportado = true
	if current_scene:
		current_scene.queue_free()
	Opcoes.valores = Opcoes.PADRAO.duplicate()
	await process_frame
	executar()

var falhas := 0

func conferir(ok: bool, nome: String) -> void:
	print(nome, " ", ok)
	falhas += int(not ok)

func executar() -> void:
	duracao = 0.3
	aquecimento = 0.1
	criar_placar()
	var v = await montar(0, Cidade)
	v.set_physics_process(false)
	var cidade := Cidade.new(v)
	cidade.erguer()
	cidade.arrumar()
	cidade.passar(cidade.ACOMODAR)
	var n := cidade.contar()
	print(n)
	var c = v.construcao
	conferir(cidade.faltou.is_empty(), "Coube tudo")
	conferir(n.moradores == Cidade.GENTE and v.rotinas.sem_casa().is_empty(), "300 moradores com casa")
	conferir(c.fichas.keys().all(func(t): return c.prontos.values().has(t) or v.campos.lista.size() > 0 and t == "Campo"), "Uma de cada construção")
	conferir(c.MELHORIAS.keys().all(func(m): return c.prontos.keys().any(func(p): return p.get_meta("nivel", "") == m)), "Uma de cada melhoria")
	conferir(["terra", "ladrilho"].all(func(p): return c.vias.any(func(via): return via.piso == p and via.pronta)), "Os dois pisos")
	conferir(n.obras == Cidade.OBRAS and c.obras.any(func(o): return o.has("reforma")) and c.obras.any(func(o): return not o.has("reforma")), "Obras e reformas abertas")
	var gente: Array = v.rotinas.moradores
	conferir(v.oficios.TODOS.all(func(o): return v.oficios.contar()[o] > 0), "Todos os ofícios")
	conferir(gente.any(func(m): return m.crianca) and gente.any(func(m): return m.idoso) and gente.any(func(m): return m.gravida_ate >= 0.0), "Crianças, idosos e grávidas")
	conferir(gente.filter(func(m): return v.oficios.servico(m) > 0).size() >= 80, "Gente trabalhando")
	# Mais que o tempo de uma qualidade.
	cidade.arrumar()
	cidade.passar(60.0)
	conferir(cidade.contar().moradores == Cidade.GENTE and c.obras.size() == Cidade.OBRAS, "Nada muda no meio da medida")
	v.free()
	await process_frame
	await executar_exportado()
	# A comparação das distâncias em que a construção troca pela versão de longe usa a mesma cidade e a mesma tabela.
	exportado = false
	comparando = true
	inicio_da_cidade.clear()
	trocas = TROCAS
	qualidades = [2]
	medidas.clear()
	resumo.clear()
	linhas.clear()
	cabecalho.clear()
	descricao_graficos.clear()
	await executar_exportado()
	print("TUDO OK" if falhas == 0 else "FALHOU")
	quit(falhas)

var comparando := false

# No lugar de abrir a tabela na tela: confere o arquivo e apaga.
func mostrar_tabela() -> void:
	var texto := FileAccess.get_file_as_string(destino)
	print(texto.get_slice("Detalhes", 0))
	if comparando:
		conferir(situacao == "completo" and medidas.size() == 8 and texto.contains("8 de 8 medidas") and TROCAS.all(func(t): return texto.contains("\n%s " % t[0])) and not texto.contains("nan"), "Tabela das distâncias")
		DirAccess.remove_absolute(destino)
		return
	conferir(situacao == "completo" and medidas.size() == 6 and texto.contains("6 de 6 medidas") and texto.contains("300 moradores") and not texto.contains("nan"), "Tabela completa")
	DirAccess.remove_absolute(destino)

# Antes do aquecimento da primeira vista, inclusive quem está entrando na creche.
var inicio_da_cidade := []

func apontar(v, vista: int) -> void:
	if vista == 1 and not v.is_physics_processing():
		var estado := []
		for m in v.rotinas.moradores:
			estado.append([m.estado, m.corpo.position, m.caminho.duplicate(), m.posto])
		if inicio_da_cidade.is_empty():
			inicio_da_cidade = estado
		else:
			conferir(estado == inicio_da_cidade, "Mesmos moradores, tarefas e caminhos em " + etapa)
	super.apontar(v, vista)
