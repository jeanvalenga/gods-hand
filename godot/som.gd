extends Button

# Frequências em Hz e duração de cada nota em segundos.
const EFEITOS = {
	"pegar":[0.14,320,620], "soltar":[0.15,160,70], "girar":[0.05,880,1100],
	"entrega":[0.12,880,1320], "obra":[0.11,523,659,784,1046],
	"vitoria":[0.14,523,659,784,1046,1318], "carinho":[0.12,700,900,1100],
	"tapa":[0.08,160,80], "cancelar":[0.06,520,330], "fogo":[0.2,90,60,30], "chuva":[0.22,1100,880,660],
}

var sons := {}

func _ready() -> void:
	text = tr("SILENCIAR")
	focus_mode = Control.FOCUS_NONE
	toggle_mode = true
	var hud = preload("res://hud.gd")
	theme_type_variation = "BotaoFrio"
	custom_minimum_size.x = 130
	hud.canto(self, Control.PRESET_TOP_RIGHT, Vector2(-18, 16))
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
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
		player.stream = sintetizar(EFEITOS[nome_efeito])
		add_child(player)
		sons[nome_efeito] = player
	sons[nome_efeito].play()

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
