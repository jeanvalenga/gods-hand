extends "res://tests/lenha_sim.gd"
# O dia do Tutu (ideia 34): quantas vezes ele faz cada coisa e quanto tempo passa em cada uma. Tudo de lenha_sim, e mais:
# LICAO=nada|bom|mau|sem_jogar  TRAZ=0 (não traz madeira)
#   bom: três carinhos em cada ato bom e três tapas em jogar gente, no começo da partida, um por ato. mau: o contrário.
#   sem_jogar: só tapas em jogar gente, até zerar.
var licoes := {}
var tempos := {}
var diario_do_tutu := []
var antes_feitas := {}
var medo_dele := 0.0
var medidas_do_medo := 0

func administrar(v, pop: int) -> void:
	super(v, pop)
	var t = v.tutu
	var h = v.deus.tutu
	if OS.get_environment("TRAZ") == "0":
		h.acoes.madeira.vontade = 0.0
	for a in h.acoes:
		if h.acoes[a].feitas > antes_feitas.get(a, 0):
			antes_feitas[a] = h.acoes[a].feitas
			diario_do_tutu.append([snappedf(v.ciclo.simulado / 60.0, 0.1), a, snappedf(h.vontade(a), 0.01)])
	var modo := OS.get_environment("LICAO")
	var qual: String = t.ato_aberto()
	if qual != "" and t.recente > 0 and modo not in ["", "nada"]:
		var bom: bool = h.ACOES[qual].lado > 0
		if licoes.get(qual, 0) < (3 if modo != "sem_jogar" else 99) and (modo != "sem_jogar" or not bom):
			licoes[qual] = licoes.get(qual, 0) + 1
			t.ensinar(bom if modo != "mau" else not bom)
	var agora: String = "segue" if t.seguir > 0 else "carrega" if t.carga != null else "busca" if is_instance_valid(t.arvore) or is_instance_valid(t.vitima) else t.vida.fazendo if t.vida.fazendo != "" else "recanto_" + v.recanto.fazendo if v.recanto.fazendo != "" else "anda" if not t.caminho.is_empty() else "parado"
	if not v.rotinas.noite:
		tempos[agora] = tempos.get(agora, 0) + 1
	medo_dele += v.animo.medo_tutu
	medidas_do_medo += 1

func extra(v, res: Dictionary) -> void:
	super(v, res)
	var h = v.deus.tutu
	res.tutu = {dias = float(OS.get_environment("MINUTOS")) / 20.0, atos = diario_do_tutu, tempos = tempos, feitas = antes_feitas, vontades = h.dados(), medo = medo_dele / maxi(1, medidas_do_medo), licoes = licoes}
