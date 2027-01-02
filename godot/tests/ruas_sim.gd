extends "res://tests/animo_sim.gd"
# O que a estrada do começo custa à partida nova: a de animo_sim, com uns METROS de rua mandados fazer de uma vez, puxados das
# quatro do começo. Sai em `ruas` do SAIDA. Roda igual antes e depois do ladrilho único (Jean, 1 jan).
# PERFIL=neutro METROS=120 QUANDO=0 SEMENTE=17 SAIDA=arquivo.json godot --headless --fixed-fps 60 --path . --script res://tests/ruas_sim.gd
# QUANDO: minuto em que o jogador puxa as ruas. Sem METROS, só as quatro do começo.
var metros := float(OS.get_environment("METROS"))
var quando := float(OS.get_environment("QUANDO"))
var saiu := {rua = 0.0, fim_dos_dias = [], marcos = {}, sem_pedra = 0.0, predio_sem_pedra = 0.0, sem_madeira = 0.0, predio_sem_madeira = 0.0}
var ruas := []
var puxou := false

func medir_obras(v) -> void:
	var c = v.construcao
	var minuto: float = v.ciclo.simulado / 60.0
	if not puxou and minuto >= quando:
		puxou = true
		puxar_ruas(v)
		saiu.piso = ruas[0].piso if not ruas.is_empty() else ""
	for tipo in ["madeira", "pedra"]:
		if v.armazens.total(tipo, true) > 0:
			continue
		var esperam: Array = c.obras.filter(func(o): return falta(v, o, tipo))
		saiu["sem_" + tipo] += 1.0 / 60 if not esperam.is_empty() else 0.0
		saiu["predio_sem_" + tipo] += 1.0 / 60 if esperam.any(func(o): return o.tipo != "Estrada") else 0.0
	var prontos: Array = c.historico.filter(func(o): return o not in c.obras).map(func(o): return o.tipo)
	marco("ruas", not ruas.is_empty() and ruas.all(func(o): return o not in c.obras), minuto)
	marco("armazem", "Armazém" in prontos, minuto)
	marco("celeiro", "Celeiro" in prontos, minuto)
	for n in [1, 5, 8]:
		marco("casas_%d" % n, prontos.count("Casa") >= n, minuto)
	for n in [20, 25, 30]:
		marco("gente_%d" % n, v.rotinas.moradores.size() >= n, minuto)
	# A partida começa com o amanhecer já passado: o primeiro dia é 2 min mais curto.
	if v.ciclo.dias > saiu.fim_dos_dias.size():
		var soltas: Array = v.rotinas.reservas.keys().filter(func(n): return is_instance_valid(n) and n.scene_file_path.ends_with("/pedra.glb"))
		saiu.fim_dos_dias.append({madeira = v.armazens.total("madeira"), pedra = v.armazens.total("pedra"), gente = v.rotinas.moradores.size(), casas = prontos.count("Casa"),
			na_ilha = soltas.reduce(func(s, n): return s + v.rotinas.reservas[n], 0), obras = c.obras.map(func(o): return o.tipo), predios = prontos.size() - prontos.count("Estrada")})

func extra(_v, res: Dictionary) -> void:
	res.ruas = saiu

func marco(nome: String, cumpriu: bool, minuto: float) -> void:
	if cumpriu and not saiu.marcos.has(nome):
		saiu.marcos[nome] = snappedf(minuto, 0.1)

# Esta obra ainda espera material que ninguém está trazendo?
func falta(v, o: Dictionary, tipo: String) -> bool:
	if o.tipo == "Estrada":
		return v.construcao.material_da_estrada(o) == tipo and range(o.trechos).any(func(k): return v.construcao.trecho_precisa_material(o, k))
	return v.suprimentos.falta(o, tipo, v.rotinas.moradores.filter(func(m): return m.obra == o)) > 0

# Estende as do começo até perto da linha da área e, delas, puxa as de lado, até somar os metros pedidos.
func puxar_ruas(v) -> void:
	var c = v.construcao
	var p = v.cidade.praca
	var comeco: Array = c.historico.filter(func(o): return o.tipo == "Estrada")
	for o in comeco:
		var de: Vector2 = o.trilha[-1]
		puxar(v, de, de + p.centro.direction_to(de) * (p.raio + 31.0 - p.centro.distance_to(de)))
	for o in comeco:
		var fora: Vector2 = p.centro.direction_to(o.trilha[-1])
		for lado in [-1.0, 1.0]:
			var de: Vector2 = p.centro + fora * 17.0
			puxar(v, de, de + fora.orthogonal() * lado * 24.0)

func puxar(v, de: Vector2, ate: Vector2) -> void:
	var c = v.construcao
	ate = de + (ate - de).limit_length(metros - saiu.rua)
	while de.distance_to(ate) > 6.0:
		c.selecionar("Estrada")
		c.inicio = de
		c.fim = ate
		c.trilha = PackedVector2Array([de, ate])
		if c.desenhar_faixa() and v.alcance.tem(ate) and c.ligado(de):
			c.instalar()
			ruas.append(c.obras.back())
			saiu.rua += de.distance_to(ate)
			break
		ate = ate.move_toward(de, 1.0)
	c.cancelar()
