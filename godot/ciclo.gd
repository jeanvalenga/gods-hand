extends RefCounted

# Fase 3 · Rodada 3A (Jean e GPTÉCO, 22 dez): dia completo de 20 min em 1×, sem estações.
# Amanhecer 2 min, dia 11 min, entardecer 2 min, noite 5 min. Sujeito ao balanceamento.
#
# `hora` é a hora do céu (0 = começo do amanhecer). Ela anda com o tempo da simulação, mas fica
# separada dele de propósito: o futuro Relógio Solar Divino (ideias/16) mexe só na hora do céu
# e nas rotinas, nunca em obras, produção, fome, idade ou crescimento das plantações. O tempo da
# simulação de cada sistema continua sendo o `dt` que ele recebe.
const AMANHECER := 120.0
const DIA := 660.0
const ENTARDECER := 120.0
const NOITE := 300.0
const DURACAO := AMANHECER + DIA + ENTARDECER + NOITE
const FIM_AMANHECER := AMANHECER
const FIM_DIA := AMANHECER + DIA
const FIM_ENTARDECER := AMANHECER + DIA + ENTARDECER
# Partida nova (e save sem o campo) começa logo depois do amanhecer, com o dia inteiro pela frente.
const INICIO := AMANHECER + 10.0

var hora := INICIO
var dias := 0
# Tempo de simulação somado pelo relógio (informativo e para os testes; nunca volta).
var simulado := 0.0

func avancar(dt: float) -> void:
	if dt <= 0:
		return
	simulado += dt
	hora += dt
	while hora >= DURACAO:
		hora -= DURACAO
		dias += 1

func periodo() -> String:
	if hora < FIM_AMANHECER:
		return "amanhecer"
	if hora < FIM_DIA:
		return "dia"
	if hora < FIM_ENTARDECER:
		return "entardecer"
	return "noite"

# Rotinas: a noite começa no fim do entardecer e vai até o amanhecer.
func noite() -> bool:
	return hora >= FIM_ENTARDECER

# Quanto de claro (0 noite, 1 dia), suave no amanhecer e no entardecer.
func claridade() -> float:
	if hora < FIM_AMANHECER:
		return smoothstep(0.0, 1.0, hora / AMANHECER)
	if hora < FIM_DIA:
		return 1.0
	if hora < FIM_ENTARDECER:
		return 1.0 - smoothstep(0.0, 1.0, (hora - FIM_DIA) / ENTARDECER)
	return 0.0

# Andamento do sol no céu, de 0 (nasce no começo do amanhecer) a 1 (some no fim do entardecer).
func arco_do_sol() -> float:
	return clampf(hora / FIM_ENTARDECER, 0.0, 1.0)

# Andamento da noite: 0 no fim do entardecer, 1 no começo do amanhecer.
func andamento_da_noite() -> float:
	return clampf((hora - FIM_ENTARDECER) / NOITE, 0.0, 1.0)

# Andamento do período atual (0 a 1).
func andamento() -> float:
	match periodo():
		"amanhecer":
			return hora / AMANHECER
		"dia":
			return (hora - FIM_AMANHECER) / DIA
		"entardecer":
			return (hora - FIM_DIA) / ENTARDECER
	return andamento_da_noite()

func dados() -> Dictionary:
	return {hora=hora, dias=dias, simulado=simulado}

# Save sem o campo (antes da 3A): começa o dia do início, como partida nova.
func carregar(d: Variant) -> void:
	hora = INICIO
	dias = 0
	simulado = 0.0
	if d is Dictionary:
		hora = fposmod(float(d.get("hora", INICIO)), DURACAO)
		dias = int(d.get("dias", 0))
		simulado = float(d.get("simulado", 0.0))
