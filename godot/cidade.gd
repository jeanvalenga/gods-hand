extends RefCounted

# T1 · Uma cidade, com identificador e dono. Tudo o que será de cada cidade quando houver várias
# mora aqui: população, moradias, construções, vias e o porte (o estoque é de cada armazém e celeiro). Os módulos
# (construcao.prontos, rotinas.moradores...) leem e gravam nesta cidade.
# Sistemas novos (fome, moradia, autonomia) guardam o que é da cidade aqui e em dados()/carregar().

const ID_DO_JOGADOR = "avora-1"
const DONO_JOGADOR = "jogador"
const NOME_PADRAO = "Ávora"

var id := ID_DO_JOGADOR
var dono := DONO_JOGADOR
var nome := NOME_PADRAO
# Array[Morador] de rotinas.gd; a lista tipada é criada por rotinas.gd.
var moradores: Variant = []
# Prédio pronto -> tipo; obras em andamento; todas as obras feitas, na ordem; vias da rede.
var prontos := {}
var obras: Array[Dictionary] = []
var historico: Array[Dictionary] = []
var vias: Array[Dictionary] = []
# Porte (0 aldeia, 1 vila, 2 cidade) e o tempo até o próximo nascimento.
var nivel := 0
var nascimento := 12.0
# A praça (praca.gd): centro, giro e raio. Quem põe é a ilha, antes de montar o resto (avora.preparar_ilha).
var praca: RefCounted
# 3E: o primeiro campo da partida nasce verde, uma vez só. Vai no save: demolir, refazer ou carregar não
# dá outro.
var campo_verde_dado := false
# Cargas que a mão já pôs no estoque, até o marco do Livro sair (essencia.levou).
var cargas := 0
# 4A: trigo que os livres já trouxeram nesta crise de comida (-1 sem crise). A crise começa com a comida em zero
# e só acaba com 10 min guardados, para a ajuda não virar rotina.
var socorro := -1
# O automático da Casa de Ofícios (automatico.gd): {ligado, crescimento}. Vazio: ainda não liberado.
var automatico := {}
# Quanto do alinhamento veio de como esta cidade vive, em centésimos de por cento (deus.viver).
var vida := 0.0
var pico_populacao := 0
# As ruas com que ela nasceu (desenho_das_ruas.gd): {desenho, gratis, comeco}. `gratis`: metros de rua sem pedra que ainda restam;
# `comeco`: quantas ruas nasceram. Vazio: ilha sem desenho.
var ruas := {}
# Até onde o deus desta cidade alcança (influencia.gd). Cada cidade tem a dela; sai da praça e dos prontos, então não se grava.
var influencia := preload("res://influencia.gd").new()
func area() -> RefCounted:
	if influencia.suja:
		influencia.refazer(self)
	return influencia

func _init(identificador := ID_DO_JOGADOR, de_quem := DONO_JOGADOR, nome_da_cidade := NOME_PADRAO) -> void:
	id = identificador
	dono = de_quem
	nome = nome_da_cidade

# A ilha da cidade ("avora-1" fica em "avora"): os marcos da Essência são pagos uma vez por ilha, não por cidade.
func ilha() -> String:
	return id.get_slice("-", 0)

func do_jogador() -> bool:
	return dono == DONO_JOGADOR

# O que se grava da cidade sem depender dos nós da ilha. Pessoas e obras são gravadas pelo arquivo.gd.
func dados() -> Dictionary:
	var d := {id=id, dono=dono, nome=nome, nivel=nivel, nascimento=nascimento}
	if campo_verde_dado:
		d.campo_verde_dado = true
	if cargas > 0:
		d.cargas = cargas
	if praca != null:
		d.praca = praca.dados()
	if socorro >= 0:
		d.socorro = socorro
	if not automatico.is_empty():
		d.automatico = automatico.duplicate(true)
	d.pico_populacao = pico_populacao
	if vida != 0.0:
		d.vida = vida
	if not ruas.is_empty():
		d.ruas = ruas.duplicate()
	return d

func carregar(d: Dictionary) -> void:
	id = d.get("id", ID_DO_JOGADOR)
	dono = d.get("dono", DONO_JOGADOR)
	nome = d.get("nome", NOME_PADRAO)
	nivel = d.get("nivel", 0)
	nascimento = d.get("nascimento", 12.0)
	socorro = d.get("socorro", -1)
	automatico = load("res://automatico.gd").lido(d.get("automatico", {}))
	campo_verde_dado = d.get("campo_verde_dado", false)
	cargas = d.get("cargas", 0)
	vida = d.get("vida", 0.0)
	ruas = d.get("ruas", {}).duplicate()
	pico_populacao = d.get("pico_populacao", 0)
