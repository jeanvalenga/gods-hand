extends "res://tests/equilibrio_test.gd"
# Simulador da ideia 29 (felicidade, medo e casas). Um jogador automático por perfil, até a vitória e no mínimo MINUTOS.
# PERFIL=bom|neutro|mau|misto SEMENTE=17 MINUTOS=60 SAIDA=arquivo.json godot --headless --fixed-fps 60 --script res://tests/animo_sim.gd
# ANIMO=nome=valor,...  troca números de animo.gd e dos atos; "feliz=0" e "medo=0" desligam os efeitos de cada um.
# CASA=popular:8:-10:4:0:30,...  troca vagas, conforto, custo e trabalho.  JEITO=nome,... liga manias do jogador (veja `jeito`).
const Animo = preload("res://animo.gd")
# FIM_EM=160 vai além dos 90 min, pra ver a vila grande.
static var FIM := maxf(90.0, float(OS.get_environment("FIM_EM")))
var perfil := OS.get_environment("PERFIL")
# matar: assusta só jogando no mar. so_pedra: só pedra perto. refazer: demole e refaz casa. refazer_totem: idem com totem.
# puro: medo sempre em 100, sem ato nenhum (só pra medir o efeito). sem_casa: não reforma. ousado: metade dos adultos vira
# Livro: a casa do perfil é a primeira coisa que ele aprende. livre: já sabe tudo. oficios_antes: junta 40 pra Casa de Ofícios
# primeiro. pedreira: depois aprende e ergue uma, com 4 pedreiros. armazem2: cheio, melhora o armazém em vez de erguer outro.
# creche: aprende depois da casa do perfil e ergue uma onde houver 3 crianças ou mais sem vaga por perto. DESCONTO=0.4 troca os 30%;
# creche_primeiro: antes de tudo. sem_desconto: a creche existe, mas não encurta nada (mede só o preço dela).
# reprodutor já no começo. corrida: só faz casa até ter 40 camas. projeto: aos 21 min encomenda sete prédios de uma vez, com material sobrando, e mede quanto levam.
var jeito := OS.get_environment("JEITO").split(",", false)
var ultimo_ato := -INF
var ultima_chuva := -INF
var atos := {}
# Obra vista -> desde quando; duração de cada casa e reforma pronta, em segundos.
var abertas := {}
var duracoes := {casa = [], reforma = []}

func medir_obras(v) -> void:
	for o in v.construcao.obras:
		if o.tipo == "Casa" and o.entregue == o.custo and not abertas.has(o.placa):
			abertas[o.placa] = [v.ciclo.simulado, "reforma" if o.has("reforma") else "casa"]
	for placa in abertas.keys():
		if not is_instance_valid(placa) or placa.is_queued_for_deletion():
			duracoes[abertas[placa][1]].append(v.ciclo.simulado - abertas[placa][0])
			abertas.erase(placa)

# Tudo que a vila já juntou: o estoque mais o que está nas construções.
func juntou(v) -> int:
	var soma: int = v.armazens.total("madeira") + v.armazens.total("pedra")
	for o in v.construcao.historico:
		if o.has("custo"):
			soma += o.entregue.madeira + o.entregue.pedra
	for p in v.construcao.casas_em_ordem():
		if p.has_meta("nivel"):
			var custo: Vector2i = v.construcao.MELHORIAS[p.get_meta("nivel")].custo
			soma += custo.x + custo.y
	return soma

func trocar_numeros() -> void:
	for par in OS.get_environment("ANIMO").split(",", false):
		var nome := par.get_slice("=", 0)
		var valor := float(par.get_slice("=", 1))
		if nome == "feliz":
			for k in ["trabalho_feliz", "obra_feliz", "filhos_feliz", "fe_feliz"]:
				Animo.n[k] *= valor
		elif nome == "medo":
			for k in ["trabalho_medo", "obra_medo", "fe_medo", "tira"]:
				Animo.n[k] *= valor
		elif nome in Animo.ATOS:
			Animo.ATOS[nome] = valor
		else:
			assert(nome in Animo.n)
			Animo.n[nome] = valor
	for casa in OS.get_environment("CASA").split(",", false):
		var p := casa.split(":")
		preload("res://construcao.gd").MELHORIAS[p[0]].merge({vagas = int(p[1]), conforto = float(p[2]), custo = Vector2i(int(p[3]), int(p[4])), trabalho = float(p[5])}, true)

func tem(o_que: String) -> bool:
	return o_que in jeito

# --- O jogador -----------------------------------------------------------------------------------------

# O mesmo de equilibrio_test, com as casas e o prédio de reza do perfil.
func estudar(v) -> void:
	var ordem := []
	if tem("oficios_antes"):
		ordem.append("casa_de_oficios")
	if melhoria() != "":
		ordem.append(melhoria())
	if tem("creche"):
		ordem.insert(0 if tem("creche_primeiro") else ordem.size(), "creche")
	for c in ["armazem2", "pedreira"]:
		if tem(c):
			ordem.append("armazem_2" if c == "armazem2" else c)
	for c in ordem:
		if tem("livre"):
			if not v.essencia.sabe(c):
				v.deus.conhecimentos.append(c)
		elif not v.essencia.sabe(c):
			v.essencia.aprender(c)
			return

func melhorar_armazem(v) -> bool:
	for n in v.armazens.locais:
		if "armazem_2" in v.construcao.melhorias_de(n) and v.armazens.total("madeira") >= 20 and v.armazens.total("pedra") >= 8:
			v.construcao.reformar(n, "armazem_2")
			return true
	return v.construcao.obras.any(func(o): return o.get("reforma", "") == "armazem_2")

func administrar(v, pop: int) -> void:
	estudar(v)
	var c = v.construcao
	# Rua em obra não conta: o jogador não deixa de pedir prédio por causa dela (ruas_sim).
	var novas: Array = c.obras.filter(func(o): return not o.has("reforma") and o.tipo != "Estrada")
	var comecando: bool = not c.ja_tem("Armazém") or not c.ja_tem("Celeiro") or v.familias.camas_livres() < 0
	var pedidos := []
	# Sem olhar se já há algo na ilha: no desenho Livre não há rua, e ele punha duas casas antes do celeiro (Jean, 1 jan).
	for tipo in ["Armazém", "Celeiro"]:
		if not c.ja_tem(tipo):
			pedidos.append(tipo)
	correndo = tem("corrida") and c.capacidade() + 5 * novas.filter(func(o): return o.tipo == "Casa").size() < 40
	if v.familias.camas_livres() < folga(pop) or correndo:
		# Quem vai de popular aumenta uma casa pronta em vez de erguer outra.
		if not (melhoria() == "popular" and reformar_uma(v, "popular", frentes(pop))):
			pedidos.append("Casa")
			if comecando:
				pedidos.append("Casa")
	var reza := "Totem" if perfil in ["mau", "misto"] else "Santuário"
	if pop >= 15 and quer_reza() and not c.historico.any(func(o): return o.tipo == reza):
		pedidos.append(reza)
	if pop >= 18 and not c.ja_tem("Templo"):
		pedidos.append("Templo")
	var cabe := 0
	for local in v.armazens.locais.values():
		cabe += local.madeira.limite + local.pedra.limite
	if cabe > 0 and v.armazens.total("madeira") + v.armazens.total("pedra") > 0.8 * cabe and not melhorar_armazem(v):
		pedidos.append("Armazém")
	if v.essencia.sabe("pedreira") and not c.ja_tem("Pedreira"):
		pedidos.append("Pedreira")
	if v.essencia.sabe("creche") and not v.construcao.obras.any(func(o): return o.tipo == "Creche") and sem_vaga(v) != null:
		# Vai na frente da casa: é o que o jogador que aprendeu quer ver de pé.
		pedidos.push_front("Creche")
	for tipo in pedidos:
		if novas.size() >= (3 if comecando else frentes(pop)):
			break
		if novas.filter(func(o): return o.tipo == tipo).size() < (2 if comecando and tipo == "Casa" else frentes(pop) / 2):
			if tipo == "Creche":
				construir(v, tipo, onde_da_creche(v))
			else:
				construir(v, tipo)
			novas = c.obras.filter(func(o): return not o.has("reforma") and o.tipo != "Estrada")
	# A confortável vem no tempo livre: ninguém na rua e nenhuma obra esperando.
	if melhoria() == "confortavel" and novas.is_empty() and v.rotinas.sem_casa().is_empty():
		reformar_uma(v, "confortavel", frentes(pop) / 2)
	if v.tempo < 60:
		return
	if v.campos.em_obra.is_empty() and v.campos.cabem() < pop:
		construir(v, "Campo")
	var n: Dictionary = v.familias.contar()
	var adultos: int = pop - n.criancas - n.idosos
	if tem("ousado"):
		# Um reprodutor pra cada dois adultos desde o começo: a vila inteira em casais e o mínimo de braços no resto.
		var o: Dictionary = v.oficios.contar()
		if o.reprodutor < floori(adultos / 2.0):
			var minimo := {agricultor = 3, lenhador = 1, construtor = 2, pedreiro = 1}
			for de in ["", "lenhador", "construtor", "agricultor"]:
				if de == "" or o[de] > minimo[de]:
					var sai: Array = v.rotinas.moradores.filter(func(m): return m.oficio == de and not m.crianca and not m.idoso and m.par == null and v.oficios.disponivel(m))
					if not sai.is_empty():
						v.oficios.dar(sai[0], "reprodutor")
						return
		if v.oficios.contar()[""] == 0:
			return
	designar(v, "agricultor", mini(ceili(pop / float(v.campos.POR_AGRICULTOR)), v.campos.lista.size() * 2))
	designar(v, "lenhador", lenhadores(pop))
	designar(v, "construtor", ceili(pop / 7.0))
	if "Pedreira" in c.prontos.values():
		designar(v, "pedreiro", 4)
	designar(v, "reprodutor", roundi(adultos / REP))

# O santuário ou totem do perfil (alinhamento_sim.gd tira).
func quer_reza() -> bool:
	return true

func lenhadores(pop: int) -> int:
	return ceili(pop / 10.0) + 1

func extra(_v, _res: Dictionary) -> void:
	pass

# Um reprodutor a cada tantos adultos.
static var REP := float(OS.get_environment("REP")) if OS.get_environment("REP") != "" else 3.0

# Camas de sobra e obras ao mesmo tempo: a vila grande cresce mais depressa (cidade_sim.gd troca).
func folga(pop: int) -> int:
	return maxi(3, pop / 12) if FIM > 90.0 else 3

# A casa com mais crianças sem vaga em volta (3 ou mais), que é onde a creche faz falta.
func sem_vaga(v) -> Variant:
	var melhor = null
	var mais := 2
	for casa in v.construcao.casas_em_ordem():
		var quantas: int = v.creches.esperando(casa)
		if quantas > mais:
			mais = quantas
			melhor = casa
	return melhor

func onde_da_creche(v) -> Vector3:
	var casa = sem_vaga(v)
	return casa.position if casa != null else v.patio_da_vila()

var correndo := false
func frentes(pop: int) -> int:
	return 6 if correndo else maxi(2, pop / 25) if FIM > 90.0 else 2

func melhoria() -> String:
	if tem("confortavel"):
		return "confortavel"
	if tem("sem_casa") or perfil == "neutro":
		return ""
	return "popular" if perfil == "mau" or tem("popular") else "confortavel"

# A casa inicial pronta há mais tempo; com material pra reforma, sem faltar pra uma casa nova. Verdadeiro se há alguma em obra.
func reformar_uma(v, nivel: String, ao_mesmo_tempo: int) -> bool:
	var c = v.construcao
	if c.obras.filter(func(o): return o.has("reforma")).size() >= ao_mesmo_tempo:
		return true
	var custo: Vector2i = c.MELHORIAS[nivel].custo
	if v.armazens.total("pedra") < custo.y or (nivel == "confortavel" and v.armazens.total("madeira") < custo.x + 10):
		return false
	for o in c.historico:
		if o.tipo == "Casa" and o not in c.obras and nivel in c.melhorias_de(o.modelo):
			c.reformar(o.modelo, nivel)
			return true
	return false

# Uma encomenda grande, com o material todo no estoque: quanto tempo a vila leva pra erguer.
static var projeto_em := 1260.0
static var PROJETO := ["Casa", "Casa", "Santuário", "Armazém", "Casa", "Celeiro", "Casa"]
var projeto_desde := -1.0
var projeto_de_dia := 0.0

func encomendar(v, res: Dictionary) -> bool:
	var c = v.construcao
	if projeto_desde < 0.0:
		if v.ciclo.simulado < projeto_em or not c.obras.is_empty():
			return false
		projeto_desde = v.ciclo.simulado
		for tipo in PROJETO:
			construir(v, tipo)
		var saldo: Dictionary = v.armazens.locais.values()[0]
		saldo.madeira.quantidade = saldo.madeira.limite
		saldo.pedra.quantidade = saldo.pedra.limite
		return true
	if c.obras.is_empty() and not res.has("projeto"):
		res.projeto = projeto_de_dia / 60.0
	# De noite a obra dorme: só conta o dia.
	projeto_de_dia += 0.0 if v.rotinas.noite else 1.0
	return true

# --- O deus bom ----------------------------------------------------------------------------------------

# Chove no campo que está crescendo, com a fé que sobra.
func fazer_o_bem(v) -> void:
	if v.rotinas.fe < 60 or v.tempo - ultima_chuva < 120 or v.rotinas.noite:
		return
	for c in v.campos.lista:
		if c.estagio in [0, 1]:
			ultima_chuva = v.tempo
			v.rotinas.fe -= v.milagres.CUSTO.Chuva
			v.milagres.chover(c.no.position)
			atos["chuva"] = atos.get("chuva", 0) + 1
			return

# --- O deus mau ----------------------------------------------------------------------------------------

# Um ato a cada ENTRE_ATOS, no máximo, até o medo passar de META. Escolhe o que assusta mais agora, contando a repetição.
static var ENTRE_ATOS := float(OS.get_environment("ATO_A_CADA")) if OS.get_environment("ATO_A_CADA") != "" else 45.0
static var META := float(OS.get_environment("META")) if OS.get_environment("META") != "" else 85.0

func meter_medo(v) -> void:
	if v.tempo < 180 or v.tempo - ultimo_ato < ENTRE_ATOS or v.animo.medo > META:
		return
	var a = v.animo
	if tem("puro"):
		# Só pra medir o efeito: o medo aparece sem ato nenhum.
		a.medo = 100.0
		return
	var na_rua: Array = v.rotinas.moradores.filter(func(m): return m.corpo.visible and not m.dormindo and not m.crianca and m.gravida_ate < 0.0 \
		and m.estado not in ["caido", "suspenso", "em_chamas"] and m.corpo not in v.voos and m.corpo != v.tutu.carga)
	if na_rua.is_empty():
		return
	var pode := ["pedra_perto", "pedrada", "arremesso"]
	if v.rotinas.fe >= v.milagres.CUSTO.Fogo:
		pode.append("fogo")
	if tem("matar"):
		pode = ["mar"]
	elif tem("so_pedra"):
		pode = ["pedra_perto"]
	elif tem("refazer") or tem("refazer_totem"):
		pode = ["demolir"]
	pode.sort_custom(func(x, y): return espera_de(a, x) > espera_de(a, y))
	var ato: String = pode[0]
	var m = na_rua[randi() % na_rua.size()]
	var p: Vector3 = m.corpo.position
	match ato:
		"pedra_perto":
			a.assustar(ato, p)
		"pedrada":
			v.pedrada(m, Vector3(8, -8, 0))
		"arremesso":
			v.deus.agir(ato)
			a.assustar(ato, p)
			v.rotinas.derrubar(m, Vector3(10, -16, 0))
		"fogo":
			# Na frente de alguém, longe das árvores e sem queimar ninguém, se der.
			var melhor := INF
			for x in na_rua:
				var q: Vector3 = x.corpo.position + Vector3(6, 0, 0)
				if v.solo_em(q) == null:
					continue
				var custo := 0
				for n in r_perto(v, q):
					custo += n
				if custo < melhor:
					melhor = custo
					p = q
			v.rotinas.fe -= v.milagres.CUSTO.Fogo
			v.milagres.explodir(p)
		"mar":
			v.pousar(m.corpo, null, Vector3(0, -5, 0))
		"demolir":
			var tipo := "Totem" if tem("refazer_totem") else "Casa"
			var c = v.construcao
			var prontas: Array = c.historico.filter(func(o): return o.tipo == tipo and o not in c.obras)
			# Só com gente por perto pra ver.
			prontas = prontas.filter(func(o): return a.alguem_viu(o.modelo.global_position))
			if prontas.is_empty():
				if tipo == "Totem" and not c.ja_tem("Totem"):
					construir(v, "Totem")
				return
			v.construcao.demolicao.demolir({predio = prontas.back().modelo, obra = prontas.back()})
	ultimo_ato = v.tempo
	atos[ato] = atos.get(ato, 0) + 1

# Árvores que pegariam fogo e quem queimaria ali.
func r_perto(v, q: Vector3) -> Array:
	var arvores: int = v.rotinas.reservas.keys().filter(func(n): return not n.scene_file_path.ends_with("/pedra.glb") and n.position.distance_to(q) < 7.5).size()
	return [arvores, 3 * v.rotinas.moradores.filter(func(m): return m.corpo.visible and m.corpo.position.distance_to(q) < 3.5).size()]

func espera_de(a, ato: String) -> float:
	return a.ATOS[ato] * pow(a.n.queda, a.vezes.get(ato, 0.0))

# --- A partida -----------------------------------------------------------------------------------------

func executar() -> void:
	trocar_numeros()
	if OS.get_environment("DESCONTO") != "":
		preload("res://creches.gd").DESCANSO = 1.0 - float(OS.get_environment("DESCONTO"))
	if tem("sem_desconto"):
		preload("res://creches.gd").DESCANSO = 1.0
	preload("res://avora.gd").plantar_em = preload("res://praca.gd").REGIAO.centro
	seed(int(OS.get_environment("SEMENTE")))
	var j = Partida.instantiate()
	# Cada execução parte de uma ilha vazia, mesmo ao trocar de perfil no mesmo HOME.
	j.caminho = "user://animo-%d-%d.save" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.add_child(j)
	j.set_physics_process(false)
	await physics_frame
	await physics_frame
	var v = j.vila
	var r = v.rotinas
	j.abrir()
	j.comecar()
	v.set_physics_process(false)
	v.som.button_pressed = true
	r.preparar_mapa()
	var minimo := float(OS.get_environment("MINUTOS")) if OS.get_environment("MINUTOS") != "" else 60.0
	var res := {perfil = perfil, comeu = 0.0, fome_total = 0.0, crise_total = 0.0, creche_medidos = 0, dia_medidos = 0, criancas = 0, sem_vaga = 0, brincando = 0, curva = [], vitoria = -1.0, marcos = {}, linhas = [], crise = 0.0, seco = 0.0, com_obra = 0.0, na_rua = 0.0, feliz = 0.0, bem = 0.0, medo = 0.0, medidos = 0, pior = 1.0, camas = {}, essencia = {}, aprendeu = {}, armazens = []}
	for i in int(FIM * 600) + 1:
		var pop: int = r.moradores.size()
		var t := i * DT / 60.0
		if i % 10 == 0:
			for a in [20, 25, 30, 40, 50, 60]:
				if pop >= a and not res.marcos.has(str(a)):
					res.marcos[str(a)] = snappedf(t, 0.1)
			for tipo in ["madeira", "pedra"]:
				if not v.armazens.locais.is_empty() and not res.has("cheio_" + tipo) and v.armazens.vagas(tipo, false) == 0:
					res["cheio_" + tipo] = snappedf(t, 0.1)
			for c in v.deus.conhecimentos:
				if not res.aprendeu.has(c):
					res.aprendeu[c] = snappedf(t, 0.1)
			for m in v.essencia.cumpridos():
				if not res.essencia.has(m):
					res.essencia[m] = snappedf(t, 0.1)
			var camas: int = v.construcao.capacidade()
			for a in range(40, 90, 5):
				if camas >= a and not res.camas.has(str(a)):
					res.camas[str(a)] = snappedf(t, 0.1)
			if not res.has("casas_8") and v.construcao.casas_em_ordem().size() >= 8:
				res.casas_8 = snappedf(t, 0.1)
			if res.vitoria < 0.0 and j.virou_cidade():
				res.vitoria = t
				res.pop_na_vitoria = pop
			var ate: bool = res.vitoria < 0.0
			if ate and t >= 10.0:
				res.medidos += 1
				res.feliz += v.animo.felicidade()
				res.bem += v.animo.bem
				res.medo += v.animo.medo
			if ate:
				res.crise += (1.0 / 60) if v.celeiros.crise else 0.0
				res.na_rua += r.sem_casa().size() / 60.0
				res.pior = minf(res.pior, v.celeiros.ritmo())
				if not v.construcao.obras.is_empty():
					res.com_obra += 1.0 / 60
					if v.armazens.total("madeira", true) == 0 and v.construcao.obras.any(func(o): return v.suprimentos.falta(o, "madeira", r.moradores.filter(func(m): return m.obra == o)) > 0):
						res.seco += 1.0 / 60
			medir_obras(v)
			# A partida inteira, também depois da vitória.
			var kids: Array = r.moradores.filter(func(m): return m.crianca)
			res.comeu += pop / 60.0
			res.fome_total += (1.0 / 60) if v.celeiros.total() <= 0 and t > 10.0 else 0.0
			res.crise_total += (1.0 / 60) if v.celeiros.crise else 0.0
			if not v.creches.locais.is_empty():
				res.creche_medidos += 1
				res.criancas += kids.size()
				res.sem_vaga += kids.filter(func(m): return m.creche == null).size()
				res.brincando += kids.filter(func(m): return m.estado == "creche").size() if not r.noite else 0
				res.dia_medidos += 0 if r.noite else 1
			if i % 6000 == 0:
				res.curva.append([roundi(t), pop, kids.size(), v.creches.locais.size(), kids.filter(func(m): return m.creche == null).size(), v.celeiros.total(), snappedf(v.celeiros.cobertura(), 0.1), v.campos.lista.size(), r.sem_casa().size()])
			if i in [18000, 27000, 36000, 45000, 54000, 72000, 96000]:
				res["pop_%d" % (i / 600)] = pop
				res["juntou_%d" % (i / 600)] = juntou(v)
			if i % 3000 == 0:
				res.armazens.append([roundi(t), v.armazens.locais.size(), v.armazens.locais.keys().filter(func(n): return n.has_meta("nivel")).size(), v.armazens.total("madeira"), v.armazens.total("pedra")])
				var of: Dictionary = v.oficios.contar()
				var niveis: Array = v.construcao.casas_em_ordem().map(func(p): return p.get_meta("nivel", "inicial"))
				res.linhas.append([roundi(t), pop, v.familias.contar().criancas, r.sem_casa().size(), v.familias.camas_livres(), roundi(v.animo.felicidade()), roundi(v.animo.bem), roundi(v.animo.medo),
					v.armazens.total("madeira"), v.armazens.total("pedra"), v.celeiros.total(), niveis.count("inicial"), niveis.count("popular"), niveis.count("confortavel"), of.reprodutor, of.lenhador, roundi(r.fe)])
			if t >= minimo and res.vitoria >= 0.0:
				break
			if tem("projeto") and encomendar(v, res):
				if res.has("projeto"):
					break
			else:
				administrar(v, pop)
			if perfil == "bom" or perfil == "misto":
				fazer_o_bem(v)
			if perfil == "mau" or perfil == "misto":
				meter_medo(v)
		j._physics_process(DT)
		v._physics_process(DT)
		if paused:
			paused = false
	res.fim = r.moradores.size()
	res.creches = v.creches.locais.size()
	res.partos = v.familias.proximo
	res.alinhamento = v.deus.porcento()
	res.ajuda = v.deus.ajuda
	res.fe_guardada = r.fe
	res.atos = atos
	res.duracoes = duracoes
	res.fe = roundi(r.fe) + 40 * (atos.get("chuva", 0) + atos.get("fogo", 0))
	res.somou = v.animo.somou
	for k in ["feliz", "bem", "medo"]:
		res[k] /= maxi(1, res.medidos)
	extra(v, res)
	var arq := FileAccess.open(OS.get_environment("SAIDA"), FileAccess.WRITE)
	arq.store_string(JSON.stringify(res))
	arq.close()
	quit()
