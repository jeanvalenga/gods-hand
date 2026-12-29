extends "res://tests/animo_sim.gd"
# O automático da Casa de Ofícios numa vila pronta, com um jogador que segue mandando obra (28 dez).
# VILA=/caminho/copia.save abre um save; sem isso monta GENTE moradores. JOGADOR=0 não manda nada, só o que já está na fila.
# CRESCE=1 liga o crescimento. SEMENTE, MINUTOS, SAIDA como em animo_sim. Roda também com o automático de porcentagens
# (até a 315e637), em METAS=50,10,10,5 (agricultor, lenhador, construtor, mineiro).
const PARADOS := ["livre", "passear", "passeio_pausa", "em_casa", "praca", "espera", "voltar"]
var oficio_de := {}
var saiu_de := {}
var res := {trocas = 0, vaivem = 0, fome = 0, menor = 1e9, prontas = 0, ocioso = {}, linhas = [], cpu_auto = 0.0, cpu = 0.0, dia = 0, madeira = 0, mudou = {}, abaixo_2 = 0, sem_pedra = 0, colhido = 0}

func num(nome: String, padrao: float) -> float:
	return float(OS.get_environment(nome)) if OS.get_environment(nome) != "" else padrao

func executar() -> void:
	seed(int(num("SEMENTE", 17)))
	var salvo := OS.get_environment("VILA")
	if salvo == "":
		preload("res://avora.gd").plantar_em = preload("res://praca.gd").REGIAO.centro
	var j = Partida.instantiate()
	j.caminho = "user://vila.save"
	if salvo != "":
		DirAccess.copy_absolute(salvo, ProjectSettings.globalize_path("user://vila.save"))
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
	if salvo == "":
		montar(v, int(num("GENTE", 100)))
	var a = v.oficios.automatico
	var antigo: bool = a.has_method("mudar")
	for par in OS.get_environment("AUTO").split(",", false):
		a.get_script().set(par.get_slice("=", 0), str_to_var(par.get_slice("=", 1)))
		assert(a.get_script().get(par.get_slice("=", 0)) == str_to_var(par.get_slice("=", 1)))
	if antigo:
		if salvo == "" or v.cidade.automatico.is_empty():
			var m: Array = (OS.get_environment("METAS") if OS.get_environment("METAS") != "" else "50,10,10,5").split(",")
			v.cidade.automatico = {ligado = true, metas = {agricultor = int(m[0]), lenhador = int(m[1]), construtor = int(m[2]), pedreiro = int(m[3]), reprodutor = 33 if num("CRESCE", 0) > 0 else 0}}
		v.cidade.automatico.ligado = true
	else:
		v.cidade.automatico = {ligado = true, crescimento = num("CRESCE", 0) > 0}
	res.metas = v.cidade.automatico.duplicate(true)
	res.no_comeco = quadro(v)
	for m in r.moradores:
		oficio_de[m] = m.oficio
	var joga := num("JOGADOR", 1) > 0
	var passos := int(num("MINUTOS", 40) * 600)
	for i in passos + 1:
		if i % 10 == 0:
			medir_vila(v)
			if num("CRESCE", 0) == 0:
				manter_casais(v)
			if joga:
				mandar(v)
			if i % 1200 == 0:
				res.linhas.append([i / 600] + quadro(v).values())
		var antes := Time.get_ticks_usec()
		j._physics_process(DT)
		v._physics_process(DT)
		res.cpu += Time.get_ticks_usec() - antes
		if paused:
			paused = false
	res.passos = passos
	res.cpu_ms = res.cpu / 1000.0 / passos
	res.no_fim = quadro(v)
	res.erase("cpu")
	# Só a conferência, isolada.
	var t := Time.get_ticks_usec()
	for i in 50:
		a.espera = 0.0
		a.atualizar(0.1)
	res.cpu_auto = (Time.get_ticks_usec() - t) / 50000.0
	var arq := FileAccess.open(OS.get_environment("SAIDA"), FileAccess.WRITE)
	arq.store_string(JSON.stringify(res))
	arq.close()
	quit()

func quadro(v) -> Dictionary:
	var n: Dictionary = v.oficios.contar()
	return {pop = v.rotinas.moradores.size(), criancas = v.familias.contar().criancas, livre = n[""], agricultor = n.agricultor, lenhador = n.lenhador, construtor = n.construtor, mineiro = n.pedreiro, reprodutor = n.reprodutor,
		comida = v.celeiros.total(), minutos = snappedf(v.celeiros.cobertura(), 0.1), madeira = v.armazens.total("madeira"), pedra = v.armazens.total("pedra"), obras = v.construcao.obras.size(), campos = v.campos.lista.size(), celeiros = v.celeiros.locais.size(), prontas = res.prontas}

var feitas_antes := -1

func medir_vila(v) -> void:
	var r = v.rotinas
	var feitas := 0
	for o in v.construcao.historico:
		feitas += int(o not in v.construcao.obras) + int(o.modelo.has_meta("nivel"))
	if feitas_antes >= 0:
		res.prontas += maxi(0, feitas - feitas_antes)
	feitas_antes = feitas
	var ha: int = v.celeiros.total()
	res.fome += int(ha <= 0)
	res.abaixo_2 += int(v.celeiros.cobertura() < 2.0)
	res.menor = minf(res.menor, v.celeiros.cobertura())
	res.sem_pedra += int(not r.noite and v.construcao.obras.size() > 0 and v.armazens.total("pedra", true) == 0)
	for m in r.moradores:
		if oficio_de.has(m) and m.oficio != oficio_de[m] and not m.idoso and m.oficio != "reprodutor" and oficio_de[m] != "reprodutor":
			res.trocas += 1
			var par: String = "%s>%s" % [oficio_de[m], m.oficio]
			res.mudou[par] = res.mudou.get(par, 0) + 1
			# Voltou pro ofício de que saiu há menos de 10 min.
			if saiu_de.has(m) and saiu_de[m][0] == m.oficio and v.familias.agora() - saiu_de[m][1] < 600.0:
				res.vaivem += 1
			saiu_de[m] = [oficio_de[m], v.familias.agora()]
		oficio_de[m] = m.oficio
	if r.noite:
		return
	res.dia += 1
	for m in r.moradores:
		if m.crianca or m.idoso or m.oficio == "reprodutor":
			continue
		var o: Array = res.ocioso.get_or_add(m.oficio if m.oficio != "" else "livre", [0, 0])
		o[1] += 1
		o[0] += int(m.estado in PARADOS and m.fonte == null and m.campo == null and m.obra.is_empty() and m.carga == 0 and m.trigo == 0 and m.madeira == 0)

# O jogador repõe os reprodutores que envelhecem.
var casais := -1

func manter_casais(v) -> void:
	var ha: int = v.oficios.contar().reprodutor
	casais = ha if casais < 0 else casais
	if ha >= casais:
		return
	for m in v.rotinas.moradores:
		if m.oficio in ["", "construtor", "agricultor"] and not m.crianca and not m.idoso and m.par == null and v.oficios.disponivel(m):
			v.oficios.dar(m, "reprodutor")
			return

# Sempre com obra na fila: campo e casa quando faltam, senão melhora uma casa.
func mandar(v) -> void:
	var c = v.construcao
	var pop: int = v.rotinas.moradores.size()
	if v.campos.em_obra.is_empty() and v.campos.cabem() < pop:
		construir(v, "Campo")
	if v.familias.camas_livres() < pop / 25 and c.obras.filter(func(o): return o.tipo == "Casa" and not o.has("reforma")).size() < maxi(1, pop / 60):
		construir(v, "Casa")
	if c.obras.size() < maxi(2, pop / 25):
		for o in c.historico:
			if o.tipo == "Casa" and o not in c.obras and "confortavel" in c.melhorias_de(o.modelo):
				c.reformar(o.modelo, "confortavel")
				return
		construir(v, "Casa")

func montar(v, gente: int) -> void:
	for x in ["pedreira", "confortavel", "armazem_2", "casa_de_oficios"]:
		if not v.essencia.sabe(x):
			v.deus.conhecimentos.append(x)
	for tipo in ["Armazém", "Celeiro", "Templo", "Casa de Ofícios", "Pedreira"]:
		erguer(v, tipo)
	for i in ceili(gente * 1.07 / v.construcao.fichas["Casa"].vagas):
		erguer(v, "Casa")
	for i in maxi(0, roundi(gente / 100.0) - 1):
		erguer(v, "Celeiro")
		erguer(v, "Armazém")
	while v.campos.cabem() < gente + 5 and erguer(v, "Campo"):
		pass
	var r = v.rotinas
	while r.moradores.size() < gente:
		var k: int = r.moradores.size()
		var m = r.nascer(r.casa_com_vaga())
		v.acomodar(m.corpo, m.corpo.position)
		v.familias.definir(m, k % 2 == 1, v.familias.anos_de_adulto(k) if k % 5 else fposmod(k * 0.618034, 1.0) * v.familias.INFANCIA)
	r.realojar()
	for s in v.armazens.locais.values():
		s.madeira.quantidade = 50
		s.pedra.quantidade = 20
	for s in v.celeiros.locais.values():
		s.quantidade = 200
	v.tempo += 600
	for alvo in [["agricultor", ceili(gente / float(v.campos.POR_AGRICULTOR))], ["construtor", ceili(gente / 12.0)], ["lenhador", ceili(gente / 25.0)], ["pedreiro", 3], ["reprodutor", roundi(gente / 9.0)]]:
		for k in alvo[1]:
			designar(v, alvo[0], alvo[1])
	v.animo.bem = v.animo.media()

func erguer(v, tipo: String) -> bool:
	if not construir(v, tipo):
		push_error("Não coube " + tipo)
		return false
	var o: Dictionary = v.construcao.obras.back()
	o.entregue = o.custo.duplicate()
	v.construcao.trabalhar(o, o.total)
	v.campos.atualizar(0.0)
	return true
