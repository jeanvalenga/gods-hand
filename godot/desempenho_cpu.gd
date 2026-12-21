extends SceneTree

# Medição sem tela (nuvem ou servidor): o custo de CPU da simulação, das animações e dos picos,
# separado do render, que só o teste com janela (desempenho.gd) mede.
# godot --headless --path godot --script res://desempenho_cpu.gd
# Acrescente -- --perfil para medir funções ou -- --comparar para repetir as duas vistas com 300.
const ILHA = preload("res://avora.tscn")
const POPULACOES = [40, 75, 150, 300]
const QUADROS := 300
const AQUECIMENTO := 90

class RotinasMedidas extends "res://rotinas.gd":
	var us := 0
	var obras_controladas := false

	func convocar_obras(livres: Array[Morador]) -> void:
		if not obras_controladas:
			super.convocar_obras(livres)

	func atualizar(dt: float) -> void:
		var t := Time.get_ticks_usec()
		super.atualizar(dt)
		us += Time.get_ticks_usec() - t

# Diagnóstico opcional. Os tempos incluem as chamadas internas e o custo
# dos relógios. Usar o modo normal para comparar o custo total entre versões.
class Perfil extends RotinasMedidas:
	var tempos := {}
	var chamadas := {}
	var rotas_no_passo := 0
	var pico_rotas := 0

	func registrar_tempo(nome: StringName, inicio: int) -> void:
		tempos[nome] = tempos.get(nome, 0) + Time.get_ticks_usec() - inicio
		chamadas[nome] = chamadas.get(nome, 0) + 1

	func relatar(vista: int) -> void:
		print("Perfil de ", moradores.size(), " moradores ", "perto" if vista == 0 else "longe", ". Pico de ", pico_rotas, " rotas novas por passo.")
		for nome in tempos:
			print("  %s | %d chamadas | %.3f ms/passo de física" % [nome, chamadas[nome], tempos[nome] / (1000.0 * QUADROS)])

	func calcular_rota(origem: Vector3, local: Vector3, estado: String, minimo: float) -> PackedVector2Array:
		var inicio := Time.get_ticks_usec()
		var resultado := super.calcular_rota(origem, local, estado, minimo)
		registrar_tempo(&"calcular_rota", inicio)
		return resultado

	func iniciar_rota(m: Morador, caminho: PackedVector2Array, local: Vector3, estado: String) -> void:
		rotas_no_passo += 1
		var inicio := Time.get_ticks_usec()
		super.iniciar_rota(m, caminho, local, estado)
		registrar_tempo(&"iniciar_rota", inicio)

	func suavizar(caminho: PackedVector2Array, origem: Vector2, grade: AStarGrid2D = mapa) -> PackedVector2Array:
		var inicio := Time.get_ticks_usec()
		var resultado := super.suavizar(caminho, origem, grade)
		registrar_tempo(&"suavizar", inicio)
		return resultado

	func linha_livre(a: Vector2, b: Vector2, grade: AStarGrid2D = mapa) -> bool:
		var inicio := Time.get_ticks_usec()
		var resultado := super.linha_livre(a, b, grade)
		registrar_tempo(&"linha_livre", inicio)
		return resultado

	func andar(m: Morador, dt: float) -> void:
		var inicio := Time.get_ticks_usec()
		super.andar(m, dt)
		registrar_tempo(&"andar", inicio)

	func alvo_na_rota(m: Morador, base: Vector2, alcance: float) -> Vector2:
		var inicio := Time.get_ticks_usec()
		var resultado := super.alvo_na_rota(m, base, alcance)
		registrar_tempo(&"alvo_na_rota", inicio)
		return resultado

	func ponto_adiante(caminho: PackedVector2Array, p: Vector2, alcance: float) -> Vector2:
		var inicio := Time.get_ticks_usec()
		var resultado := super.ponto_adiante(caminho, p, alcance)
		registrar_tempo(&"ponto_adiante", inicio)
		return resultado

	func detalhar_animacao(m: Morador, dt: float, distancia2: float, espacar: bool, vez: bool) -> void:
		var inicio := Time.get_ticks_usec()
		super.detalhar_animacao(m, dt, distancia2, espacar, vez)
		registrar_tempo(&"detalhar_animacao", inicio)

	func distribuir() -> void:
		var inicio := Time.get_ticks_usec()
		super.distribuir()
		registrar_tempo(&"distribuir", inicio)

func _initialize() -> void:
	executar.call_deferred()

func popular(v, total: int) -> void:
	var r = v.rotinas
	var casas = v.construcao.casas_em_ordem()
	for i in range(r.moradores.size(), total):
		var m = r.nascer(casas[i % casas.size()])
		var p := Vector2(5,22) + Vector2.from_angle(i*2.39996)*sqrt(i)*2.1
		var q: Vector2i = r.perto(p)
		m.corpo.position = v.solo_em(Vector3(q.x,0,q.y))
		m.tempo = randf_range(0.1, 4.0)

# Estrada sobre o mato: tempo de confirmar (instalar) e de cada trecho que começa.
func estrada(v) -> Array:
	var c = v.construcao
	c.selecionar("Estrada")
	for u in [30, -30]:
		for z in [25, 20, 15, -20, -15]:
			c.inicio = c.cidade(u, z)
			c.fim = c.cidade(u + signi(u)*41, z)
			c.trilha = PackedVector2Array([c.inicio, c.fim])
			if c.desenhar_faixa() and c.superficies.size() >= 8 and not c.superficies.has(-1):
				c.concluir_mato()
				var t := Time.get_ticks_usec()
				c.instalar()
				var instalar := (Time.get_ticks_usec() - t) / 1000.0
				c.cancelar()
				var obra = c.obras.back()
				# A fila de limpeza roda nos quadros seguintes, enquanto os aldeões chegam.
				var fila := 0.0
				for i in 120:
					t = Time.get_ticks_usec()
					if c.has_method("limpar_da_fila"):
						c.limpar_da_fila()
					fila = maxf(fila, (Time.get_ticks_usec() - t) / 1000.0)
				var pior := 0.0
				for k in 4:
					t = Time.get_ticks_usec()
					c.avancar_trecho(obra, k, 0.1, false)
					pior = maxf(pior, (Time.get_ticks_usec() - t) / 1000.0)
				c.obras.erase(obra)
				return [instalar, pior, fila]
	return [-1.0, -1.0, -1.0]

# --obras: oito lotes abastecidos e um passo de trabalho por quadro
# em vez de equipes variáveis. Mesma sequência nas duas versões.
func preparar_obras(v) -> bool:
	var c = v.construcao
	var tipos := ["Casa","Santuário","Totem","Armazém"]
	for x in range(-54,55,9):
		for z in range(-50,51,9):
			c.selecionar(tipos[c.obras.size()%4])
			c.atualizar(v.solo_em(Vector3(x,0,z)))
			if not c.local_livre:
				c.cancelar()
				continue
			c.confirmar()
			var o = c.obras.back()
			o.entregue = o.custo.duplicate()
			c.conferir(o)
			if c.obras.size()==8:
				c.concluir_limpeza()
				return true
	return false

func executar() -> void:
	var obras := "--obras" in OS.get_cmdline_user_args()
	var linhas := PackedStringArray(["População | vista | simulação ms/passo p25 | mediana | processo do Godot ms/quadro (animações e scripts) p25 | mediana"])
	var casos := []
	var perfil := "--perfil" in OS.get_cmdline_user_args()
	var so_extra := "--so-extra" in OS.get_cmdline_user_args()
	var rapido := "--rapido" in OS.get_cmdline_user_args()
	var lista: Array = [40, 300] if rapido else POPULACOES
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--populacoes="):
			lista = Array(argumento.get_slice("=", 1).split(",")).map(func(x): return int(x))
	var escolhida := lista != POPULACOES and not rapido
	for n in ([] if so_extra else lista):
		for vista in (1 if rapido else 2):
			casos.append([n, vista, ""])
	# Separar a animação: os mesmos 300 com os AnimationPlayer parados, e sem a camada procedural.
	if not rapido and not escolhida:
		casos.append([300, 0, "sem_player"])
		casos.append([300, 0, "sem_camada"])
	if so_extra:
		casos.append([300, 0, ""])
		casos.append([300, 0, "sem_esqueleto"])
		casos.append([300, 0, "sem_brilho"])
	if perfil or "--comparar" in OS.get_cmdline_user_args():
		var n_perfil: int = lista[-1] if escolhida else 300
		casos = [[n_perfil, 0, ""], [n_perfil, 1, ""]]
	for caso in casos:
		var n: int = caso[0]
		var vista: int = caso[1]
		if true:
			seed(42017)
			var v = ILHA.instantiate()
			v.script_rotinas = Perfil if perfil else RotinasMedidas
			root.add_child(v)
			v.set_physics_process(false)
			v.set_process_unhandled_input(false)
			await physics_frame
			await physics_frame
			if v.rotinas.mapa.region.size == Vector2i.ZERO:
				v.rotinas.preparar_mapa()
			v.rotinas.obras_controladas = obras
			if obras and not preparar_obras(v):
				push_error("Sem espaço para oito obras")
				quit(1)
				return
			popular(v, n)
			v.vista(1)
			v.distancia = 32 if vista == 0 else 92
			v.atualizar_camera()
			var r = v.rotinas
			if caso[2] == "sem_player":
				for m in r.moradores:
					m.corpo.get_node("AnimationPlayer").active = false
			elif caso[2] == "sem_esqueleto":
				for m in r.moradores:
					for e in m.corpo.find_children("*", "Skeleton3D", true, false):
						e.process_mode = Node.PROCESS_MODE_DISABLED
			elif caso[2] == "sem_brilho":
				for m in r.moradores:
					m.brilho.queue_free()
			elif caso[2] == "sem_camada":
				for m in r.moradores:
					m.postura.process_mode = Node.PROCESS_MODE_DISABLED
					m.postura.active = false
			var sim := 0.0
			var aldeoes := 0.0
			var processos: Array[float] = []
			var passos: Array[float] = []
			var pior := 0.0
			for i in AQUECIMENTO + QUADROS:
				if perfil:
					r.rotas_no_passo = 0
					if i == AQUECIMENTO:
						r.chamadas.clear()
						r.tempos.clear()
				r.us = 0
				var t := Time.get_ticks_usec()
				if obras:
					for o in v.construcao.obras:
						v.construcao.trabalhar(o,o.total/(QUADROS+AQUECIMENTO+1.0))
				v._physics_process(1.0 / 60)
				var ms := (Time.get_ticks_usec() - t) / 1000.0
				var q := Time.get_ticks_usec()
				await process_frame
				if i >= AQUECIMENTO:
					if perfil:
						r.pico_rotas = maxi(r.pico_rotas, r.rotas_no_passo)
					sim += ms
					passos.append(ms)
					aldeoes += r.us / 1000.0
					pior = maxf(pior, ms)
					processos.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			if obras and v.construcao.obras.size()!=8:
				push_error("O cenário não manteve oito obras")
				quit(1)
				return
			processos.sort()
			passos.sort()
			# Percentil 25: a máquina compartilhada da nuvem tem picos que não são do jogo; o valor baixo
			# de cada série é o mais estável para comparar antes e depois.
			linhas.append("%d | %s%s | %.2f | %.2f | %.2f | %.2f" % [n, "perto" if vista == 0 else "longe", (" " + caso[2]) if caso[2] else "",
				passos[passos.size() / 4], passos[passos.size() / 2], processos[processos.size() / 4], processos[processos.size() / 2]])
			if n == POPULACOES[0] and vista == 0:
				var e := estrada(v)
				linhas.append("Estrada de 41 m: instalar %.2f ms | trecho que começa, pior %.2f ms | fila, pior quadro %.2f ms" % e)
			if perfil:
				r.relatar(vista)
			v.free()
			await process_frame
	print("\n".join(linhas))
	quit()
