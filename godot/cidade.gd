extends RefCounted

# T1 · Uma cidade, com identificador e dono. Tudo o que será de cada cidade quando houver várias
# mora aqui: estoques, população, moradias, construções, vias e o porte. Os módulos antigos
# (rotinas.estoque, construcao.prontos...) continuam funcionando e leem e gravam nesta cidade.
# Sistemas novos (fome, moradia, autonomia) guardam o que é da cidade aqui e em dados()/carregar().

const ID_DO_JOGADOR = "avora-1"
const DONO_JOGADOR = "jogador"
const NOME_PADRAO = "Ávora"

var id := ID_DO_JOGADOR
var dono := DONO_JOGADOR
var nome := NOME_PADRAO
var estoque := {"madeira": 4, "pedra": 2}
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
# A praça (praca.gd): centro, giro e forma. Quem põe é a ilha, antes de montar o resto (avora.preparar_ilha).
# Nos mapas 1, 2 e 3 ela sai do número do mapa e não vai no save. No 4 vai (praca.dados).
var praca: RefCounted
# 2.8: casas da ilha inicial que o jogador demoliu (nome do nó). As obras do jogador somem do histórico.
var demolidos: Array = []
# 3E: o primeiro campo da partida nasce verde, uma vez só. Vai no save: demolir, refazer ou carregar não
# dá outro.
var campo_verde_dado := false
# 4A: trigo que os livres já trouxeram nesta crise de comida (-1 sem crise). A crise começa com a comida em zero
# e só acaba com 10 min guardados, para a ajuda não virar rotina.
var socorro := -1
# A proporção de ofícios que a vila segue sozinha (automatico.gd). Vazio: ainda não liberada.
var automatico := {}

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
	var d := {id=id, dono=dono, nome=nome, estoque=estoque, nivel=nivel, nascimento=nascimento}
	if not demolidos.is_empty():
		d.demolidos = demolidos.duplicate()
	if campo_verde_dado:
		d.campo_verde_dado = true
	if praca != null and not praca.dados().is_empty():
		d.praca = praca.dados()
	if socorro >= 0:
		d.socorro = socorro
	if not automatico.is_empty():
		d.automatico = automatico.duplicate(true)
	return d

func carregar(d: Dictionary) -> void:
	id = d.get("id", ID_DO_JOGADOR)
	dono = d.get("dono", DONO_JOGADOR)
	nome = d.get("nome", NOME_PADRAO)
	estoque = d.estoque
	nivel = d.get("nivel", 0)
	nascimento = d.get("nascimento", 12.0)
	demolidos = d.get("demolidos", []).duplicate()
	socorro = d.get("socorro", -1)
	automatico = d.get("automatico", {}).duplicate(true)
	# Save de antes da 3E: quem já tem campo pronto (os da 3C guardavam os do mapa à parte) já usou o dele.
	campo_verde_dado = d.get("campo_verde_dado", d.has("campos_iniciais") \
		or d.get("obras", []).any(func(o): return o.has("campo")))
