extends SceneTree

# Cama da noite (Jean, 31 dez, "Meio-termo"): família na casa dela, os outros na cama livre mais perto, ninguém sobra, casal longe
# demais dorme perto só naquela noite, casa demolida com visita e save.
# Rodar: godot --headless --path godot --script res://tests/camas_test.gd [-- nome do caso]
const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
const Camas = preload("res://camas.gd")
const CAMINHO := "user://teste-camas.save"
const DT := 0.1
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = Pronta
	testar.call_deferred()

func ilha(gente := 14):
	seed(7)
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	v.celeiros.consumindo = false
	v.lareira.ligada = false
	v.tutu.espera = 9999.0
	v.tutu.passeio = 9999.0
	while v.rotinas.moradores.size() < gente:
		v.rotinas.nascer(v.rotinas.casa_com_vaga())
	for m in v.rotinas.moradores:
		v.oficios.dar(m, "")
		v.familias.perder(m)
		m.luto_ate = -1.0
	return v

func fim(v) -> void:
	v.queue_free()
	await process_frame

func andar(v, segundos: float, pronto := Callable()) -> bool:
	for i in roundi(segundos / DT):
		v._physics_process(DT)
		if pronto.is_valid() and pronto.call():
			return true
	return false

func dia(v) -> void:
	v.ciclo.hora = v.ciclo.INICIO
	v.rotinas.noite = false
	v.camas.de_noite = false

func anoitecer(v) -> void:
	v.ciclo.hora = v.ciclo.FIM_ENTARDECER + 1.0
	v.rotinas.noite = true
	v.rotinas.proxima_rodada = 0.0

func predio(m) -> Node3D:
	return m.casa.get_parent()

func onde_dorme(m) -> Node3D:
	return m.pouso.get_parent()

func solto(v, m, onde: Vector3) -> void:
	m.fonte = null
	m.obra = {}
	m.carga = 0
	m.trigo = 0
	m.madeira = 0
	m.esperar()
	var q: Vector2i = v.rotinas.perto(v.rotinas.plano(onde))
	m.corpo.position = v.solo_em(Vector3(q.x, 0, q.y))
	m.corpo.show()
	m.estado = "livre"
	m.tempo = 0.0
	m.disponivel_em = 0.0

# Um ponto com caminho até a casa, a mais ou menos `d` metros dela.
func longe_de(v, n: Node3D, d: float) -> Vector3:
	for i in 48:
		var p: Vector3 = n.global_position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 48) * d
		var solo = v.solo_em(p)
		if solo == null or solo.y < 0.8:
			continue
		var q: Vector2i = v.rotinas.perto(v.rotinas.plano(solo))
		if v.rotinas.mapa.is_in_boundsv(q) and not v.rotinas.calcular_rota(Vector3(q.x, solo.y, q.y), v.rotinas.frente_da_casa(v.rotinas.moradores[0]), "voltar", 0.0).is_empty():
			return solo
	return Vector3.INF

func lotadas(v) -> Array:
	var n := {}
	for m in v.rotinas.moradores:
		if m.pouso != null:
			n[onde_dorme(m)] = n.get(onde_dorme(m), 0) + 1
	return n.keys().filter(func(p): return n[p] > v.rotinas.vagas_de(p))

func testar_perto() -> void:
	var v = await ilha()
	var casas: Array = v.construcao.casas_em_ordem()
	var ms: Array = v.rotinas.moradores
	dia(v)
	var casa_de := {}
	for i in ms.size():
		casa_de[ms[i]] = predio(ms[i])
		# Cada um na porta de uma casa que não é a dele.
		solto(v, ms[i], casas[(casas.find(predio(ms[i])) + 3) % casas.size()].global_position + Vector3(0, 0, 3))
	var de_dia = ms[0]
	v.rotinas.voltar(de_dia)
	conferir(de_dia.cama == null and onde_dorme(de_dia) == predio(de_dia), "De dia, volta pra casa dele")
	solto(v, de_dia, casas[(casas.find(predio(de_dia)) + 3) % casas.size()].global_position + Vector3(0, 0, 3))
	anoitecer(v)
	conferir(andar(v, 60.0, func(): return ms.all(func(m): return m.estado == "em_casa" and m.dormindo)), "Anoiteceu: em 1 min todo mundo dorme")
	conferir(ms.filter(func(m): return onde_dorme(m) != casa_de[m]).size() >= 10, "Quase todos numa casa que não é a deles (%d)" % ms.filter(func(m): return onde_dorme(m) != casa_de[m]).size())
	conferir(lotadas(v).is_empty(), "Nenhuma casa com gente a mais")
	conferir(ms.all(func(m): return predio(m) == casa_de[m]), "A casa de cada um continua a mesma")
	var camas: Array = ms.map(onde_dorme)
	andar(v, 120.0)
	conferir(ms.map(onde_dorme) == camas and ms.all(func(m): return m.estado == "em_casa"), "Fica na mesma cama a noite toda")
	var acesas := {}
	for m in ms:
		acesas[onde_dorme(m)] = true
	conferir(acesas.size() > 1, "A janela acende onde há gente")
	dia(v)
	conferir(andar(v, 200.0, func(): return ms.all(func(m): return m.cama == null or m.estado == "em_casa")) and ms.any(func(m): return m.cama == null), "De manhã, sai pela porta de lá e a cama deixa de ser dele")
	await fim(v)

func testar_familia() -> void:
	var v = await ilha()
	var casas: Array = v.construcao.casas_em_ordem()
	var r = v.rotinas
	var ms: Array = r.moradores
	dia(v)
	# Um casal com filho na primeira casa, uma mãe sozinha com filho na segunda.
	var a = ms.filter(func(m): return not m.mulher)[0]
	var b = ms.filter(func(m): return m.mulher)[0]
	var mae = ms.filter(func(m): return m.mulher)[1]
	for m in ms:
		v.familias.mudar(m, casas[2 + ms.find(m) % (casas.size() - 2)])
	for m in [a, b]:
		v.familias.mudar(m, casas[0])
	v.familias.mudar(mae, casas[1])
	v.familias.formar(a, b)
	var filho = v.familias.nascer(casas[0], [a.id, b.id] as Array[int])
	var outro = v.familias.nascer(casas[1], [mae.id, 999] as Array[int])
	conferir(v.familias.juntos(a) and filho != null and outro != null, "Montou as famílias")
	var canto: Vector3 = casas[4].global_position + Vector3(0, 0, 3)
	for m in [a, b, mae, filho, outro]:
		solto(v, m, canto)
	anoitecer(v)
	conferir(andar(v, 90.0, func(): return [a, b, mae, filho, outro].all(func(m): return m.estado == "em_casa")), "Todos dormindo")
	conferir([a, b, mae, filho, outro].all(func(m): return onde_dorme(m) == predio(m)), "Casal, mãe e crianças atravessam a vila pra dormir na casa da família")
	# Um do casal longe demais: dorme numa cama de perto, e só nesta noite.
	dia(v)
	var la: Vector3 = longe_de(v, casas[0], Camas.LONGE + 15.0)
	conferir(la.is_finite(), "Achou um canto longe")
	# A vila inteira é perto da praça: a cama de perto é uma casa posta lá.
	var n: Node3D = Pronta.por(v, "Casa", r.plano(la), 0.0)
	r.preparar_mapa()
	solto(v, a, la + Vector3(4, 0, 4))
	solto(v, b, casas[0].global_position + Vector3(0, 0, 3))
	anoitecer(v)
	conferir(andar(v, 60.0, func(): return a.estado == "em_casa") and onde_dorme(a) == n and predio(a) == casas[0], "Longe demais: dorme perto, a casa continua a da família")
	conferir(andar(v, 60.0, func(): return b.estado == "em_casa") and onde_dorme(b) == casas[0], "A outra fica com o filho")
	dia(v)
	solto(v, a, casas[0].global_position + Vector3(0, 0, 3))
	solto(v, b, casas[0].global_position + Vector3(0, 0, 3))
	anoitecer(v)
	conferir(andar(v, 60.0, func(): return a.estado == "em_casa") and onde_dorme(a) == casas[0], "Na noite seguinte, em casa de novo")
	# Os dois longe: um deles volta, pra criança não ficar só.
	dia(v)
	for m in [a, b]:
		solto(v, m, la + Vector3(4, 0, 4))
	anoitecer(v)
	andar(v, 2.0)
	conferir([a, b].filter(func(m): return onde_dorme(m) == casas[0]).size() == 1, "Os dois longe: um volta pra ficar com a criança")
	# Grávida vai sempre pra casa.
	dia(v)
	b.gravida_ate = v.familias.agora() + 9999.0
	for m in [a, b]:
		solto(v, m, la + Vector3(4, 0, 4))
	anoitecer(v)
	andar(v, 2.0)
	conferir(b.cama == null and onde_dorme(b) == casas[0] and onde_dorme(a) == n, "Grávida volta pra casa dela")
	await fim(v)

# Vila cheia, todos no mesmo canto: cada um com a sua cama, a da família guardada.
func testar_cheia() -> void:
	var v = await ilha(35)
	var casas: Array = v.construcao.casas_em_ordem()
	var ms: Array = v.rotinas.moradores
	conferir(ms.size() == casas.size() * 5 and v.rotinas.sem_casa().is_empty(), "Vila lotada: %d camas" % ms.size())
	dia(v)
	var casal: Array = []
	for m in ms:
		if predio(m) == casas[3] and not casal.any(func(x): return x.mulher == m.mulher):
			casal.append(m)
	v.familias.formar(casal[0], casal[1])
	for m in ms:
		solto(v, m, casas[3].global_position + Vector3(0, 0, 3))
	anoitecer(v)
	conferir(andar(v, 120.0, func(): return ms.all(func(m): return m.estado == "em_casa")), "Todos acham cama")
	conferir(lotadas(v).is_empty() and casal.all(func(m): return onde_dorme(m) == casas[3]), "Cinco por casa, e o casal na dele")
	# A casa cai de noite: visitas e donos pra rua, sem ninguém preso nem dentro dela.
	var visitas: Array = ms.filter(func(m): return onde_dorme(m) == casas[3] and predio(m) != casas[3])
	conferir(not visitas.is_empty(), "Havia visita na casa (%d)" % visitas.size())
	var o: Dictionary = v.construcao.historico.filter(func(x): return x.modelo == casas[3])[0]
	v.construcao.demolicao.demolir({predio = casas[3], obra = o})
	conferir(ms.all(func(m): return m.pouso == null or onde_dorme(m) != casas[3]) and visitas.all(func(m): return m.corpo.visible), "Demoliu: as visitas saem pela porta")
	conferir(andar(v, 120.0, func(): return ms.all(func(m): return m.estado in ["em_casa", "praca"])) and ms.filter(func(m): return m.estado == "praca").size() == 5 and lotadas(v).is_empty() and v.rotinas.sem_casa().size() == 5, "As visitas sem vaga dormem na praça, sem superlotar nem expulsar quem já dormia")
	dia(v)
	andar(v, 60.0)
	for m in ms:
		solto(v, m, casas[2].global_position + Vector3(0, 0, 3))
	anoitecer(v)
	conferir(andar(v, 120.0, func(): return ms.all(func(m): return m.estado in ["em_casa", "praca"])) and ms.filter(func(m): return m.estado == "praca").size() == 5 and lotadas(v).is_empty(), "Na noite seguinte: trinta em casa, cinco na praça")
	await fim(v)

class SemCaminho extends Camas:
	var tentadas := []
	func tentar_cama(_m, casa) -> bool:
		tentadas.append(casa)
		return false

func testar_limite() -> void:
	var v = await ilha(35)
	var m = v.rotinas.moradores[0]
	var casas: Array = v.construcao.casas_em_ordem()
	var p: Vector3 = m.corpo.position
	casas.sort_custom(func(a, b): return p.distance_squared_to(a.position) < p.distance_squared_to(b.position))
	m.casa = v.construcao.ponto_de_uso(casas.back(), "entrada")
	m.cama = v.construcao.ponto_de_uso(casas[0], "entrada")
	var c := SemCaminho.new(v)
	c.outra_rota(m)
	conferir(c.tentadas == [casas.back(), casas[1], casas[2], casas[3]] and m.sem_cama, "Casa própria e três tentativas antes da praça (%d)" % c.tentadas.size())
	m.cama = v.construcao.ponto_de_uso(casas[0], "entrada")
	m.casa = null
	c.tentadas.clear()
	c.outra_rota(m)
	conferir(c.tentadas == casas.slice(1, 4), "Sem casa própria tenta só as três mais perto")
	await fim(v)

func testar_rota() -> void:
	var v = await ilha(35)
	var r = v.rotinas
	var ms: Array = r.moradores
	var m = ms[0]
	var outra = ms.filter(func(x): return x.casa != m.casa)[0]
	var livre = ms.filter(func(x): return x.casa != m.casa and x.casa != outra.casa)[0]
	anoitecer(v)
	for x in ms:
		x.cama = x.casa
	outra.cama = m.casa
	m.cama = outra.casa
	var alvo: Vector2i = r.perto(r.plano(r.frente_da_casa(m)))
	for delta in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		r.mapa.set_point_solid(alvo + delta)
	m.corpo.position = r.frente_da_casa(livre)
	livre.cama = null
	livre.estado = "livre"
	conferir(r.voltar(m) and m.cama == livre.casa, "A visita ocupou a última vaga de casa, há outra cama acessível")
	livre.cama = livre.casa
	m.cama = outra.casa
	conferir(r.voltar(m) and m.pouso == null and m.casa != null, "Sem outra cama, vai à praça sem perder a residência")
	for i in 1000:
		if m.estado == "praca":
			break
		r.andar(m, DT)
	conferir(m.estado == "praca" and m.pouso == null, "Descansa na praça")
	await fim(v)

func testar_sem_origem() -> void:
	var v = await ilha(35)
	var casas: Array = v.construcao.casas_em_ordem()
	var ms: Array = v.rotinas.moradores
	for m in ms:
		solto(v, m, casas[(casas.find(predio(m)) + 3) % casas.size()].global_position + Vector3(0, 0, 3))
	anoitecer(v)
	andar(v, 63.0)
	var i := ms.find_custom(func(m): return m.cama != null and m.cama != m.casa and m.estado == "em_casa")
	var antiga := predio(ms[i])
	var destino := onde_dorme(ms[i]).position
	v.construcao.demolicao.demolir({predio = antiga, obra = v.construcao.demolicao.obra_de(antiga)})
	var d: Dictionary = Arquivo.ler(CAMINHO) if Arquivo.gravar(CAMINHO, Arquivo.capturar(v)) else {}
	await fim(v)
	var w = await ilha(3)
	conferir(Pronta.restaurar(w, d), "Abre depois da demolição")
	var visita = w.rotinas.moradores[i]
	conferir(visita.casa == null and visita.estado == "em_casa" and visita.cama != null and onde_dorme(visita).position == destino, "Conserva a cama de visita sem residência")
	await fim(w)

func testar_save() -> void:
	var v = await ilha()
	var casas: Array = v.construcao.casas_em_ordem()
	var ms: Array = v.rotinas.moradores
	dia(v)
	for m in ms:
		solto(v, m, casas[(casas.find(predio(m)) + 3) % casas.size()].global_position + Vector3(0, 0, 3))
	anoitecer(v)
	andar(v, 3.0)
	for vez in ["a caminho", "dormindo"]:
		var fora: int = ms.filter(func(m): return onde_dorme(m) != predio(m)).size()
		var d: Dictionary = Arquivo.ler(CAMINHO) if Arquivo.gravar(CAMINHO, Arquivo.capturar(v)) else {}
		var w = await ilha(3)
		conferir(fora > 5 and Pronta.restaurar(w, d), "Salva e abre com gente %s (%d fora de casa)" % [vez, fora])
		var antes: Array = ms.map(func(m): return [casas.find(onde_dorme(m)), casas.find(predio(m)), m.estado])
		var la: Array = w.construcao.casas_em_ordem()
		conferir(w.rotinas.moradores.map(func(m): return [la.find(onde_dorme(m)), la.find(predio(m)), m.estado]) == antes, "Cada um na mesma cama")
		conferir(andar(w, 60.0, func(): return w.rotinas.moradores.all(func(m): return m.estado == "em_casa" and m.dormindo)) and lotadas(w).is_empty(), "E dormem")
		await fim(w)
		andar(v, 60.0)
	await fim(v)

func testar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for caso in ["limite", "rota", "sem_origem", "perto", "familia", "cheia", "save"]:
		if pedidos.is_empty() or caso in pedidos:
			print("--- ", caso)
			await call("testar_" + caso)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	print("TUDO OK" if sucesso else "FALHOU")
	quit(0 if sucesso else 1)
