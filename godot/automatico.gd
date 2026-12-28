extends RefCounted

# Modo automático da Casa de Ofícios (Jean, 26 dez). O jogador diz a proporção de cada ofício (ui/painel_casa.gd) e a vila se
# ajeita: quem está livre, ou a criança que cresceu, assume o ofício que mais falta. Ninguém que já tem ofício é trocado,
# dar na mão continua valendo. O que sobra da conta é livre.
# O reprodutor entrou em 28 dez, em 0%: só vira um quem forma um casal novo na hora (oficios.nao_serve); sem ninguém assim,
# a vaga espera e o livre vai pro ofício que falta em seguida. Com a comida pouca, nenhum novo até ela melhorar.
# Libera quando a cidade com a Casa de pé chega a MORADORES, e não volta a trancar se ela encolher.
# Guardado na cidade (cidade.automatico): vazio antes de liberar; depois, {ligado, metas = {ofício: %}}.

const Oficios = preload("res://oficios.gd")
const MORADORES := 100
const PASSO := 5
# Minutos de comida guardada (celeiros.cobertura): abaixo do primeiro, para de criar reprodutor; só volta no segundo. O
# primeiro é o do aviso amarelo; a distância entre os dois é o que impede de ligar e desligar a cada refeição.
const COMIDA_PARA := 10.0
const COMIDA_VOLTA := 15.0
# Segundos entre as conferências e quantos mudam em cada uma: a vila grande se ajeita em meio minuto, sem tranco.
const CONFERIR := 1.0
const POR_VEZ := 4

var v: Node3D
var espera := 0.0
var comida_pouca := false

func liberado() -> bool:
	return not v.cidade.automatico.is_empty()

func ligado() -> bool:
	return liberado() and v.cidade.automatico.ligado

func ligar(sim: bool) -> void:
	v.cidade.automatico.ligado = sim
	espera = 0.0

func meta(oficio: String) -> int:
	return v.cidade.automatico.metas.get(oficio, 0)

# O que fica pros livres, em %.
func sobra() -> int:
	return 100 - soma(v.cidade.automatico.metas)

static func soma(metas: Dictionary) -> int:
	return metas.values().reduce(func(a, b): return a + b, 0)

func mudar(oficio: String, quanto: int) -> void:
	v.cidade.automatico.metas[oficio] = clampi(meta(oficio) + quanto, 0, meta(oficio) + sobra())

# Quantos a proporção pede: dos adultos que podem trabalhar, reprodutores também (oficios.contar).
func pede(oficio: String, n: Dictionary) -> int:
	return roundi(soma(n) * meta(oficio) / 100.0)

func atualizar(dt: float) -> void:
	espera -= dt
	if espera > 0.0:
		return
	espera = CONFERIR
	if not v.oficios.pode_gerir():
		return
	if not liberado() and v.rotinas.moradores.size() >= MORADORES:
		liberar()
	comida_pouca = v.celeiros.cobertura() < (COMIDA_VOLTA if comida_pouca else COMIDA_PARA)
	if ligado():
		completar()

# Abre desligado, com a proporção que a vila já tem.
func liberar() -> void:
	var n: Dictionary = v.oficios.contar()
	var metas := {}
	for oficio in Oficios.TODOS:
		metas[oficio] = 0 if oficio == Oficios.REPRODUTOR else floori(100.0 * n[oficio] / maxi(1, soma(n)) / PASSO) * PASSO
	v.cidade.automatico = {ligado = false, metas = metas}
	v.familias.avisar(v.tr("AUTOMATICO_LIBERADO"))

func completar() -> void:
	# Ofícios em que ninguém pôde entrar nesta conferência.
	var fora := [Oficios.REPRODUTOR] if comida_pouca else []
	var entraram := 0
	while entraram < POR_VEZ:
		var n: Dictionary = v.oficios.contar()
		if n[Oficios.LIVRE] == 0:
			return
		var oficio := o_que_mais_falta(n, fora)
		if oficio == "":
			return
		if v.oficios.mais(oficio) == "":
			entraram += 1
		else:
			fora.append(oficio)

func o_que_mais_falta(n: Dictionary, fora := []) -> String:
	var maior := 0
	var qual := ""
	for oficio in Oficios.TODOS:
		var falta: int = pede(oficio, n) - n[oficio]
		if falta > maior and oficio not in fora and v.oficios.conhecido(oficio):
			maior = falta
			qual = oficio
	return qual

static func valido(d: Variant) -> bool:
	if not d is Dictionary:
		return false
	if d.is_empty():
		return true
	return d.get("ligado") is bool and d.get("metas") is Dictionary and d.metas.keys().all(func(o): return o in Oficios.TODOS) \
		and d.metas.values().all(func(n): return n is int and n >= 0 and n <= 100) and soma(d.metas) <= 100
