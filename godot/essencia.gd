extends RefCounted

# Essência v1 (Jean e GPTÉCO, 23 dez; regras no planejamento, 26 dez). A Essência vem só de marcos da ilha, uma vez cada,
# e paga os conhecimentos do Livro da Criação (ui/livro.gd). É do deus: o que ele tem, o que aprendeu e os marcos cumpridos
# ficam em deus.gd e no save. Nada aqui vem por tempo nem olha o alinhamento.

# Ganho e preço sobem juntos: 1 no teste (100 por ilha), 100 no final (10.000 por ilha).
const ESCALA := 1
# Marco -> Essência, na ordem do Livro. Somam 100.
const MARCOS := {
	"predio": 5, "campo": 5, "colheita": 10, "milagre": 5, "casas": 10,
	"gente_20": 10, "gente_25": 15, "gente_30": 15, "cidade": 25,
}
const GENTE := {"gente_20": 20, "gente_25": 25, "gente_30": 30}
const CASAS := 5
# Começando do zero as primeiras casas são só pra todo mundo ter cama: o marco pede as 7 que antes vinham prontas e mais
# as 5. Com 5 no total, a Casa de Ofícios chegava aos 9 min em vez de uns 25.
const CASAS_DO_ZERO := 12
# O que o Livro ensina: preço em Essência, a construção que libera (ou "") e o ramo. Só entra aqui o que já existe no jogo.
const CONHECIMENTOS := {
	"casa_de_oficios": {custo = 40, predio = "Casa de Ofícios", ramo = "engenharia"},
	"ladrilho": {custo = 30, predio = "Estrada de ladrilho", ramo = "engenharia"},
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

# Marco que se vê olhando a vila. Colheita e milagre são atos: chegam por acontecer().
func cumpriu(marco: String) -> bool:
	if GENTE.has(marco):
		return v.rotinas.moradores.size() >= GENTE[marco]
	match marco:
		"predio":
			# O poço e o mural são de graça: não contam.
			return erguidos(func(tipo): return tipo not in ["Estrada", "Campo", "Poço", "Mural"]) > 0
		"campo":
			return erguidos(func(tipo): return tipo == "Campo") > 0
		"casas":
			return erguidos(func(tipo): return tipo == "Casa") >= casas_do_marco()
		"cidade":
			return v.cidade.nivel >= 2
	return false

func casas_do_marco() -> int:
	return CASAS_DO_ZERO if v.do_zero() else CASAS

# Obras do jogador já prontas e de pé.
func erguidos(serve: Callable) -> int:
	var c = v.construcao
	return c.historico.filter(func(o): return serve.call(o.tipo) and o not in c.obras).size()

func acontecer(marco: String) -> void:
	if marco not in cumpridos():
		ganhar([marco])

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
	# Vários de uma vez (save de antes da Essência): um recado só.
	if marcos.size() > 2:
		avisar(v.tr("ESSENCIA_VARIOS") % [marcos.size(), soma])
	else:
		for m in marcos:
			avisar(v.tr("ESSENCIA_GANHOU") % [nome(m), valor(m)])
	for c in CONHECIMENTOS:
		if not sabe(c) and antes < custo(c) and v.deus.essencia >= custo(c):
			avisar(v.tr("ESSENCIA_JA_DA") % v.tr(CONHECIMENTOS[c].predio))

func nome(marco: String) -> String:
	if GENTE.has(marco):
		return v.tr("MARCO_GENTE") % GENTE[marco]
	var chave := "MARCO_" + marco.to_upper()
	var texto: String = v.tr(chave)
	if marco == "casas":
		return texto % casas_do_marco()
	if marco == "cidade":
		var partida = load("res://partida.gd")
		return texto % [partida.CIDADE_MORADORES, partida.CIDADE_COM_CASA]
	return texto

# Save de antes da Essência: o que a vila já provou ter feito. Vila (nível 1) já teve 25 moradores e Cidade, 40.
# Sem som: o save abre com a tela inicial na frente.
func reconhecer() -> void:
	var nivel: int = v.cidade.nivel
	var campos: Array = v.campos.lista
	var fez := {
		"colheita": nivel >= 1 or v.celeiros.total() > v.celeiros.INICIAL or campos.any(func(c): return c.estagio == v.campos.PREPARO),
		"milagre": v.lume > v.LUME.find("Chuva") or v.brasa > v.BRASA.find("Fogo") or not v.milagres.chuvas.is_empty(),
		"gente_20": nivel >= 1, "gente_25": nivel >= 1, "gente_30": nivel >= 2,
	}
	ganhar(MARCOS.keys().filter(func(m): return m not in cumpridos() and (fez.get(m, false) or cumpriu(m))), true)

# --- Aprender -----------------------------------------------------------------------------------------

func sabe(conhecimento: String) -> bool:
	return conhecimento in v.deus.conhecimentos

func falta(conhecimento: String) -> int:
	return maxi(0, custo(conhecimento) - v.deus.essencia)

func aprender(conhecimento: String) -> bool:
	if not CONHECIMENTOS.has(conhecimento) or sabe(conhecimento) or falta(conhecimento) > 0:
		return false
	v.deus.essencia -= custo(conhecimento)
	v.deus.conhecimentos.append(conhecimento)
	v.som.tocar("vitoria")
	return true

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
