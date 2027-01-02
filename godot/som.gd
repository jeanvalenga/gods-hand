extends Button

# Frequências em Hz e duração de cada nota em segundos.
const EFEITOS = {
	"pegar":[0.14,320,620], "girar":[0.05,880,1100],
	"entrega":[0.12,880,1320], "obra":[0.11,523,659,784,1046],
	"demolir":[0.13,392,330,262,196],
	"vitoria":[0.14,523,659,784,1046,1318], "carinho":[0.12,700,900,1100],
	"brotar":[0.21, 262,330,392,523,392,523,659,784,659,784,1046,1318],
	"tapa":[0.08,160,80], "cancelar":[0.06,520,330], "fogo":[0.2,90,60,30], "chuva":[0.22,1100,880,660], "cura":[0.2,523,659,880,1175],
}

# Baques de impacto por material: duração, frequência do corpo (Hz), quanto é ruído (0 a 1) e queda.
# Um golpe só, curto e grave, em vez das duas notas descendentes que soavam como cancelar.
const BAQUES = {
	"baque_pedra": [0.16, 105, 0.55, 26.0],
	"baque_madeira": [0.24, 72, 0.35, 16.0],
	"baque_aldeao": [0.14, 130, 0.45, 30.0],
}

var sons := {}

func _ready() -> void:
	text = tr("SILENCIAR")
	focus_mode = Control.FOCUS_NONE
	toggle_mode = true
	theme_type_variation = "BotaoFrio"
	custom_minimum_size.x = 130
	toggled.connect(silenciar)

func silenciar(mudo: bool) -> void:
	text = tr("ATIVAR_SOM" if mudo else "SILENCIAR")
	if mudo:
		for player in sons.values():
			player.stop()

func tocar(nome_efeito: String) -> void:
	if button_pressed:
		return
	if not sons.has(nome_efeito):
		var player := AudioStreamPlayer.new()
		player.stream = sintetizar_baque(BAQUES[nome_efeito]) if BAQUES.has(nome_efeito) else sintetizar(EFEITOS[nome_efeito])
		add_child(player)
		sons[nome_efeito] = player
	sons[nome_efeito].play()

func sintetizar_baque(baque: Array) -> AudioStreamWAV:
	var onda := AudioStreamWAV.new()
	onda.mix_rate = 22050
	onda.format = AudioStreamWAV.FORMAT_16_BITS
	var tamanho := roundi(onda.mix_rate * baque[0])
	var dados := PackedByteArray()
	dados.resize(2 * tamanho)
	var ruido := RandomNumberGenerator.new()
	ruido.seed = int(baque[1])
	var filtrado := 0.0
	for j in tamanho:
		var t := float(j) / onda.mix_rate
		# O tom cai um pouco durante o golpe; o ruído passa por um filtro simples para não chiar.
		var corpo := sin(TAU * baque[1] * t * (1.0 - 0.35 * t / baque[0]))
		filtrado = lerpf(filtrado, ruido.randf_range(-1, 1), 0.18)
		var volume := minf(t * 400, 1) * exp(-t * baque[3])
		var amostra := roundi(7000 * volume * lerpf(corpo, filtrado * 2.2, baque[2]))
		dados.encode_s16(2 * j, clampi(amostra, -32767, 32767))
	onda.data = dados
	return onda

func sintetizar(notas: Array) -> AudioStreamWAV:
	var onda := AudioStreamWAV.new()
	onda.mix_rate = 22050
	onda.format = AudioStreamWAV.FORMAT_16_BITS
	var tamanho := roundi(onda.mix_rate * notas[0])
	var dados := PackedByteArray()
	dados.resize(2 * tamanho * (notas.size()-1))
	for i in range(1,notas.size()):
		for j in tamanho:
			var t := float(j) / onda.mix_rate
			var volume := minf(t*150,1) * pow(1.0-float(j)/tamanho,2)
			var amostra := roundi(5500 * volume * sin(TAU * notas[i] * t))
			dados.encode_s16(2*((i-1)*tamanho+j),amostra)
	onda.data = dados
	return onda
