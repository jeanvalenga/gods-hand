extends RefCounted

# Essência v1 (Jean e GPTÉCO, 23 dez; regras no planejamento, 26 dez). A Essência vem só de marcos da ilha, uma vez cada,
# e paga os conhecimentos do Livro da Criação (ui/livro.gd). É do deus: o que ele tem, o que aprendeu e os marcos cumpridos
# ficam em deus.gd e no save. Nada aqui vem por tempo nem olha o alinhamento.

# Ganho e preço sobem juntos: 1 no teste (120 por ilha), 100 no final (12.000 por ilha).
const ESCALA := 1
# Marco -> Essência, na ordem do Livro: primeiro os que se faz no começo. Somam 120 (Jean e GPTÉCO, 28 dez).
const MARCOS := {
	"base": 5, "cargas": 5, "campo": 5, "colheita": 10, "milagre": 5, "tutu": 5, "lado": 10,
	"gente_20": 10, "gente_25": 15, "gente_30": 15, "casas": 10, "cidade": 25,
}
const BASE := ["Casa", "Armazém", "Celeiro"]
const CARGAS := 3
const GENTE := {"gente_20": 20, "gente_25": 25, "gente_30": 30}
# Camas, e não casas: a casa popular dá 8 numa só, e quem escolhe esse caminho não pode ficar pra trás no marco.
static var CAMAS := 40
# O que o Livro ensina: preço em Essência, a construção que libera (ou "") e o ramo. Só entra aqui o que já existe no jogo.
# O ramo é a aba dele (livro.RAMOS). Com a mesma chave de construcao.MELHORIAS, ensina a melhoria do `predio`, e não o prédio:
# se o prédio também se aprende aqui, ela só existe depois dele (`pede`). Sem `predio` é habilidade do Tutu, com
# `nome` próprio (tutu_habitos.gd, `saber`). Com `brinquedo` é um item do Recanto (brinquedo.gd), e pede o Recanto pronto.
# Com `milagre`, o cartão só existe depois que o jogador lançar aquele milagre uma vez (milagres.gd, gastar).
const CONHECIMENTOS := {
	"casa_de_oficios": {custo = 60, predio = "Casa de Ofícios", ramo = "construcoes"},
	"ladrilho": {custo = 30, predio = "Estrada de ladrilho", ramo = "construcoes"},
	"pedreira": {custo = 30, predio = "Pedreira", ramo = "construcoes"},
	"creche": {custo = 15, predio = "Creche", ramo = "construcoes"},
	"popular": {custo = 15, predio = "Casa", ramo = "melhorias"},
	"confortavel": {custo = 15, predio = "Casa", ramo = "melhorias"},
	"armazem_2": {custo = 15, predio = "Armazém", ramo = "melhorias"},
	"pedreira_2": {custo = 15, predio = "Pedreira", ramo = "melhorias"},
	"tutu_construtor": {custo = 15, predio = "", nome = "TUTU_CONSTRUTOR", ramo = "tutu"},
	"tutu_coletor": {custo = 15, predio = "", nome = "TUTU_COLETOR", ramo = "tutu"},
	"tutu_chuva": {custo = 10, predio = "", nome = "TUTU_CHUVA", ramo = "tutu", milagre = "Chuva"},
	"tutu_fogo": {custo = 10, predio = "", nome = "TUTU_FOGO", ramo = "tutu", milagre = "Fogo"},
	"tutu_arranhador": {custo = 5, predio = "", nome = "TUTU_ARRANHADOR", ramo = "tutu", brinquedo = "arranhador"},
	"tutu_novelo": {custo = 5, predio = "", nome = "TUTU_NOVELO", ramo = "tutu", brinquedo = "novelo"},
	"tutu_peixe": {custo = 5, predio = "", nome = "TUTU_PEIXE", ramo = "tutu", brinquedo = "peixe"},
}
const CONFERIR := 1.0
const RECADO_POR := 7.0

var v: Node3D
var espera := 0.0
# Recados do alto da tela, um por vez, no relógio real.
var recados: Array[String] = []
var recado_ate := 0.0
# Relógio real do último ganho: o ícone do alto brilha uma vez.
var ganhou_em := -INF

func _init(vila: Node3D) -> void:
	v = vila

# A ilha introdutória ensina aos poucos; na campanha, sempre.
func liberada() -> bool:
	return v.deus.sabe("essencia")

static func valor(marco: String) -> int:
	return MARCOS[marco] * ESCALA

static func custo(conhecimento: String) -> int:
	return CONHECIMENTOS[conhecimento].custo * ESCALA

func ilha() -> String:
	return v.cidade.ilha()

func cumpridos() -> Array:
	return v.deus.marcos.get(ilha(), [])

# --- Ganhar --------------------------------------------------------------------------------------------

func atualizar(dt: float) -> void:
	espera -= dt
	if espera <= 0.0:
		espera = CONFERIR
		conferir()

func conferir() -> void:
	ganhar(MARCOS.keys().filter(func(m): return m not in cumpridos() and cumpriu(m)))

# Marco que se vê olhando a vila. Colheita, milagre e ensinar o Tutu são atos: chegam por acontecer().
func cumpriu(marco: String) -> bool:
	if GENTE.has(marco):
		return v.rotinas.moradores.size() >= GENTE[marco]
	match marco:
		"base":
			return BASE.all(func(t): return erguidos(func(tipo): return tipo == t) > 0)
		"cargas":
			return v.cidade.cargas >= CARGAS
		"campo":
			return erguidos(func(tipo): return tipo == "Campo") > 0
		"lado":
			# Vale igual pro deus bom e pro mau.
			return erguidos(func(tipo): return tipo in ["Santuário", "Totem"]) > 0
		"casas":
			return v.construcao.capacidade() >= CAMAS
		"cidade":
			return v.cidade.nivel >= 2
	return false

# Obras do jogador já prontas e de pé.
func erguidos(serve: Callable) -> int:
	var c = v.construcao
	return c.historico.filter(func(o): return serve.call(o.tipo) and o not in c.obras).size()

func acontecer(marco: String) -> void:
	if marco not in cumpridos():
		ganhar([marco])

# A mão pôs no estoque uma árvore ou pedra (avora.pousar) ou comida do campo ou do pé (colheita_mao.entregar).
func levou() -> void:
	if "cargas" not in cumpridos():
		v.cidade.cargas += 1

func ganhar(marcos: Array, calado := false) -> void:
	if marcos.is_empty() or not liberada():
		return
	var antes: int = v.deus.essencia
	var soma := 0
	var feitos: Array = v.deus.marcos.get_or_add(ilha(), [])
	for m in marcos:
		feitos.append(m)
		soma += valor(m)
	v.deus.essencia += soma
	ganhou_em = v.tempo
	if not calado:
		v.som.tocar("vitoria")
	# Vários de uma vez: um recado só.
	if marcos.size() > 2:
		avisar(v.tr("ESSENCIA_VARIOS") % [marcos.size(), soma])
	else:
		for m in marcos:
			avisar(v.tr("ESSENCIA_GANHOU") % [nome(m), valor(m)])
	# Mais de um de uma vez: um recado só também.
	var agora := CONHECIMENTOS.keys().filter(func(c): return not sabe(c) and tem_onde(c) and antes < custo(c) and v.deus.essencia >= custo(c))
	if agora.size() > 1:
		avisar(v.tr("ESSENCIA_JA_DA_VARIOS") % agora.size())
	elif agora.size() == 1:
		avisar(v.tr("ESSENCIA_JA_DA") % nome_do_saber(agora[0]))

func nome(marco: String) -> String:
	if GENTE.has(marco):
		return v.tr("MARCO_GENTE") % GENTE[marco]
	var chave := "MARCO_" + marco.to_upper()
	var texto: String = v.tr(chave)
	if marco == "cargas":
		return texto % CARGAS
	if marco == "casas":
		return texto % CAMAS
	if marco == "cidade":
		var partida = load("res://partida.gd")
		return texto % [partida.CIDADE_MORADORES, partida.CIDADE_COM_CASA]
	return texto

# O nome no Livro, com o quanto já andou.
func no_livro(marco: String) -> String:
	if marco == "cargas" and v.cidade.cargas > 0 and marco not in cumpridos():
		return "%s  •  %d/%d" % [nome(marco), mini(v.cidade.cargas, CARGAS), CARGAS]
	return nome(marco)

# Como se faz, numa linha: aparece ao passar o mouse no marco.
func dica(marco: String) -> String:
	var chave := "MARCO_DICA_" + ("GENTE" if GENTE.has(marco) else marco.to_upper())
	return v.tr(chave)

# --- Aprender -----------------------------------------------------------------------------------------

func sabe(conhecimento: String) -> bool:
	return conhecimento in v.deus.conhecimentos

func nome_do_saber(conhecimento: String) -> String:
	var c = v.construcao
	return c.nome_da_melhoria(conhecimento) if c.MELHORIAS.has(conhecimento) else v.tr(CONHECIMENTOS[conhecimento].get("nome", CONHECIMENTOS[conhecimento].predio))

func falta(conhecimento: String) -> int:
	return maxi(0, custo(conhecimento) - v.deus.essencia)

# O conhecimento do prédio que esta melhoria melhora, ou "": não é melhoria, ou o prédio é básico e a vila já sabe fazer.
func pede(conhecimento: String) -> String:
	var melhorias: Dictionary = v.construcao.MELHORIAS
	if not melhorias.has(conhecimento):
		return ""
	for outro in CONHECIMENTOS:
		if not melhorias.has(outro) and CONHECIMENTOS[outro].predio == CONHECIMENTOS[conhecimento].predio:
			return outro
	return ""

# O milagre do Tutu só entra no Livro depois que o jogador lançou o dele; a melhoria, depois de aprender o prédio dela.
func aparece(conhecimento: String) -> bool:
	return sabe(conhecimento) or CONHECIMENTOS[conhecimento].get("milagre", "") in [""] + v.deus.lancados and (pede(conhecimento) == "" or sabe(pede(conhecimento)))

func lancou(milagre: String) -> void:
	if milagre in v.deus.lancados:
		return
	v.deus.lancados.append(milagre)
	if not liberada():
		return
	for c in CONHECIMENTOS:
		if CONHECIMENTOS[c].get("milagre", "") == milagre and not sabe(c):
			avisar(v.tr("ESSENCIA_PAGINA_NOVA") % nome_do_saber(c))

# Brinquedo só se aprende com o Recanto de pé.
func tem_onde(conhecimento: String) -> bool:
	return aparece(conhecimento) and (not CONHECIMENTOS[conhecimento].has("brinquedo") or v.recanto.predio != null)

# Dá pra comprar agora: é o que acende o botão e a bolinha da aba.
func da_pra_aprender(conhecimento: String) -> bool:
	return not sabe(conhecimento) and falta(conhecimento) == 0 and tem_onde(conhecimento)

func aprender(conhecimento: String) -> bool:
	if not CONHECIMENTOS.has(conhecimento) or not da_pra_aprender(conhecimento):
		return false
	v.deus.essencia -= custo(conhecimento)
	if CONHECIMENTOS[conhecimento].has("brinquedo"):
		v.recanto.ganhar(CONHECIMENTOS[conhecimento].brinquedo)
	else:
		v.deus.conhecimentos.append(conhecimento)
	v.som.tocar("vitoria")
	return true

# Só pra testar (Jean, 28 dez): Essência que paga tudo o que o Livro ainda oferece. Não mexe nos marcos, e o botão não
# existe no jogo exportado pra valer (ui/livro.gd).
func encher() -> void:
	var soma := 0
	for c in CONHECIMENTOS:
		soma += 0 if sabe(c) or not tem_onde(c) else custo(c)
	v.deus.essencia = maxi(v.deus.essencia, soma)
	ganhou_em = v.tempo
	v.som.tocar("vitoria")

# --- Recado do alto -------------------------------------------------------------------------------------

func avisar(texto: String) -> void:
	recados.append(texto)
	if recados.size() == 1:
		recado_ate = v.tempo + RECADO_POR

func recado() -> String:
	while not recados.is_empty() and v.tempo >= recado_ate:
		recados.pop_front()
		recado_ate = v.tempo + RECADO_POR
	return "" if recados.is_empty() else recados[0]
