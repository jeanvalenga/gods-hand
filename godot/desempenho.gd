extends SceneTree

# Entrada independente. A partida, o menu e o salvamento ficam fora deste teste.
const ILHA = preload("res://avora.tscn")
const POPULACOES = [40, 75, 150, 300]
const RELATORIO = "user://desempenho.txt"
var duracao := 8.0
var aquecimento := 2.0
var linhas := PackedStringArray()

class RotinasMedidas extends "res://rotinas.gd":
	var passos_us := 0
	var rotas_us := 0
	var rotas := 0

	func andar(m: Morador, dt: float) -> void:
		var t := Time.get_ticks_usec()
		var antes := rotas_us
		super.andar(m, dt)
		passos_us += Time.get_ticks_usec() - t - (rotas_us - antes)

	func calcular_rota(origem: Vector3, local: Vector3, estado: String, minimo: float) -> PackedVector2Array:
		var t := Time.get_ticks_usec()
		var ok := super.calcular_rota(origem, local, estado, minimo)
		rotas_us += Time.get_ticks_usec() - t
		rotas += 1
		return ok

func _initialize() -> void:
	executar.call_deferred()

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
	var trechos: Array[float] = []
	r.passos_us = 0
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
		var ms := (agora-anterior)/1000.0
		if cortar:
			cortes.append(ms)
		else:
			comuns.append(ms)
	var todos := comuns + cortes
	todos.sort()
	var quadros := todos.size()
	var p95 := todos[ceili(quadros*0.95)-1]
	linhas.append("%s | %d quadros | %.1f FPS | p95 %.2f ms | pior %.2f ms | %.1f MiB" % [
		nome, quadros, quadros*1000000.0/(agora-inicio), p95, todos.back(), OS.get_static_memory_usage()/1048576.0])
	linhas.append("  Média por quadro em ms | andar %.3f | rotas %.3f (%d pedidos) | comum %.2f | com corte %.2f (pior %.2f) | trecho com limpeza %.2f (pior %.2f)" % [
		r.passos_us/1000.0/quadros, r.rotas_us/1000.0/quadros, r.rotas, comuns.reduce(somar)/comuns.size(),
		cortes.reduce(somar)/4, cortes.max(), trechos.reduce(somar)/4, trechos.max()])
	return n == r.moradores.size() and r.passos_us > 0

func somar(a: float, b: float) -> float:
	return a+b

func indices_mato(v) -> int:
	var total := 0
	for setor in v.get_node("Mato").find_children("*", "MeshInstance3D", true, false):
		if setor.visible:
			total += setor.mesh.surface_get_array_index_len(0)
	return total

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
	popular(v, n)
	# Desde a M2 o mato sai da faixa inteira ao confirmar a estrada.
	var antes := indices_mato(v)
	var obra := preparar_estrada(v.construcao)
	var ok: bool = not obra.is_empty() and v.rotinas.moradores.size() == n
	for vista in 2:
		if ok:
			ok = await medir(v, obra, vista)
	ok = ok and indices_mato(v) < antes
	v.free()
	await process_frame
	return ok

func executar() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Para medir FPS abra o teste com janela.")
		quit(1)
		return
	root.gui_disable_input = true
	linhas.append("Ávora | Godot %s | %s | %s | %s | 1×" % [Engine.get_version_info().string, OS.get_name(), RenderingServer.get_video_adapter_name(), root.size])
	linhas.append("Vila fixa, 4 cortes por vista. Memória estática do Godot. p95 = tempo máximo dos 95% de quadros mais rápidos.")
	for n in POPULACOES:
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
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if not arquivo:
		return false
	arquivo.store_string("\n".join(linhas)+"\n")
	arquivo.flush()
	var erro := arquivo.get_error()
	arquivo.close()
	return erro == OK

func _process(_dt: float) -> bool:
	return Input.is_key_pressed(KEY_ESCAPE)
