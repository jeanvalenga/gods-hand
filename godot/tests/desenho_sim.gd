extends "res://tests/ruas_sim.gd"
# Os três desenhos das ruas (Jean, 1 jan): a partida nova de animo_sim até o minuto PARAR, com o jogador gastando a rua de graça.
# PERFIL=neutro DESENHO=circulo|cruz|livre USO=predio|cruz GRATIS=50 PARAR=40 SEMENTE=17 SAIDA=arquivo.json godot --headless --fixed-fps 60 --path . --script res://tests/desenho_sim.gd
# USO: como ele gasta os metros. `predio`: cada prédio que ele põe longe da rede ganha uma rua até a porta, na ordem em que são
# postos. `cruz`: tudo no minuto 0; no Livre ele refaz a Cruz, e com o que sobra (ou já na Cruz) puxa quatro de lado. GRATIS troca os metros da ficha.
const Ruas = preload("res://desenho_das_ruas.gd")
var uso := OS.get_environment("USO")
var desenho := OS.get_environment("DESENHO")
var servidos := {}
var conta := {andando = 0, acordados = 0, na_rua = 0, metros = 0.0, pedra = 0.0, dias = 0.0, celeiro = -1.0, gente_25 = -1.0, puxadas = 0, gratis_usados = 0.0, recusadas = 0}
var onde_estavam := {}

func trocar_desenho() -> bool:
	Ruas.ja_vem = OS.get_environment("DESENHO")
	FIM = float(OS.get_environment("PARAR"))
	return true

func medir_obras(v) -> void:
	super(v)
	if conta.metros == 0.0:
		for o in v.construcao.historico:
			conta.metros += v.construcao.comprimento_da_trilha(o.trilha) if o.tipo == "Estrada" else 0.0
		if OS.get_environment("GRATIS") != "":
			v.cidade.ruas.gratis = float(OS.get_environment("GRATIS"))
		conta.gratis = v.cidade.ruas.gratis
		conta.metros += conta.gratis
		if uso == "cruz":
			tudo_de_uma_vez(v)
	if uso == "predio":
		for o in v.construcao.historico.duplicate():
			if o.tipo != "Estrada" and not servidos.has(o.placa) and v.construcao.resta_de_graca() > 0.0:
				servidos[o.placa] = true
				servir(v, o)
	conta.gratis_usados = conta.gratis - v.cidade.ruas.gratis
	var minuto: float = v.ciclo.simulado / 60.0
	conta.celeiro = saiu.marcos.get("celeiro", -1.0)
	conta.gente_25 = saiu.marcos.get("gente_25", -1.0)
	conta.dias = v.ciclo.simulado / v.desejos.DIA
	conta.pedra = pedra_junta(v) - 16
	# O tempo de caminhada: de quem está acordado de dia, quanto anda, e quanto disso é em rua.
	if not v.rotinas.noite and minuto > 1.0:
		for m in v.rotinas.moradores:
			if m.crianca or m.dormindo or not m.corpo.visible:
				continue
			conta.acordados += 1
			if not m.caminho.is_empty():
				conta.andando += 1
				conta.na_rua += int(v.construcao.piso_em(v.rotinas.plano(m.corpo.position)) == "ladrilho")

# A pedra que a vila já tirou da ilha: guardada, no chão e posta em obra.
func pedra_junta(v) -> int:
	var c = v.construcao
	var soma: int = v.armazens.total("pedra")
	for o in c.historico:
		if o.has("entregue"):
			soma += o.entregue.get("pedra", 0)
	return soma

func extra(v, res: Dictionary) -> void:
	super(v, res)
	res.desenho = conta

func tudo_de_uma_vez(v) -> void:
	var p = v.cidade.praca
	for k in 4:
		var rumo := TAU * k / 4
		if desenho == "livre":
			de_ate(v, p.lugar(rumo, p.raio - 0.5), p.lugar(rumo, 31.9))
	for k in 4:
		var rumo := TAU * k / 4
		var metros_de_lado: float = v.cidade.ruas.gratis / (4.0 - k)
		if metros_de_lado >= 4.0:
			var de: Vector2 = p.lugar(rumo, 20.0)
			de_ate(v, de, de + (p.lugar(rumo + PI * 0.5, 1.0) - p.centro) * metros_de_lado)

# Da rede até perto da porta dele, pelo caminho mais curto.
func servir(v, o: Dictionary) -> void:
	var c = v.construcao
	var q: Vector2 = v.rotinas.plano(o.modelo.position)
	var de: Vector2 = v.cidade.praca.borda(q)
	for via in c.vias:
		var ali := Geometry2D.get_closest_point_to_segment(q, via.a, via.b)
		if ali.distance_to(q) < de.distance_to(q):
			de = ali
	var longe: float = de.distance_to(q) - c.fichas[o.tipo].raio_mundo() - 1.0
	if longe >= 4.0:
		de_ate(v, de, de.move_toward(q, minf(longe, maxf(4.0, v.cidade.ruas.gratis))))

# Como o jogador: leva a mão até lá e confirma. Com pedra ou prédio no caminho, tenta chegar por perto.
func de_ate(v, de: Vector2, ate: Vector2) -> void:
	var c = v.construcao
	for giro in [0.0, 0.15, -0.15, 0.3, -0.3, 0.5, -0.5]:
		var fim: Vector2 = de + (ate - de).rotated(giro)
		c.selecionar("Estrada")
		c.inicio = de
		c.trilha = PackedVector2Array([de])
		v.cursor = Vector2(-1, -1)
		for k in 8:
			var q := de.lerp(fim, (k + 1) / 8.0)
			c.atualizar(v.solo_em(Vector3(q.x, 0, q.y)))
		if c.local_livre:
			c.confirmar()
			c.cancelar()
			conta.puxadas += 1
			return
		c.cancelar()
	conta.recusadas += 1
