extends RefCounted

# Escala B (item 11, aprovada pelo Jean em 21 dez): proporções em relação à versão anterior.
# Tudo que é tamanho de modelo ou de lote sai daqui; mudar um número aqui muda o jogo inteiro.
# Saves feitos antes da escala B não abrem (ver arquivo.gd, VERSAO_ESCALA).
const ALDEAO := 0.6
const CASA := 0.7
const ARMAZEM := 0.7
const TEMPLO := 0.85
const TUTU := 0.8
const ARVORE := 0.85
const PEDRA := 0.8
const MAO := 0.85
# A câmera inicial começa 45% mais longe.
const CAMERA := 1.45
# Item 1 (mapa novo, saves novos): praça, rua de pedra e estradas a 70%. O mapa antigo (saves de antes) fica em 1,0.
const PRACA := 0.7
const ESTRADA := 0.7

# Escala de cada modelo de prédio pelo nome do arquivo do modelo ou do tipo.
static func de_predio(tipo: String) -> float:
	match tipo:
		"Templo", "templo":
			return TEMPLO
		"Armazém", "Deposito", "deposito":
			return ARMAZEM
	return CASA
