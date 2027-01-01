extends Node3D

# Fase 3 · Rodada 3A (Jean e GPTÉCO, 22 dez): céu, sol e lua pelo ciclo de 20 min, e a noite
# com vida, toda barata (sem luz dinâmica nova): estrelas que surgem aos poucos e cintilam, lua
# no céu com luz azulada, templo dourado, janelas amareladas que acendem e apagam em horas um
# pouco diferentes conforme os moradores chegam e vão dormir. A noite continua clara o bastante
# para ver o terreno e construir. A única luz é o próprio Sol, que de noite vira a luz da lua.

const Ciclo = preload("res://ciclo.gd")
const Construcoes = preload("res://construcoes_modelo.gd")
const Oficina = preload("res://oficina_modelo.gd")

# Sol do dia como era antes da 3A (avora.tscn): cor, força e direção do meio da manhã.
const COR_SOL := Color(1, 0.882, 0.714)
const FORCA_SOL := 0.84
const DIRECAO_BASE := Vector3(0.9, -0.78, -0.48)
const COR_SOL_BAIXO := Color(1.0, 0.64, 0.42)
const COR_LUA := Color(0.66, 0.76, 1.0)
const FORCA_LUA := 0.34
const ALTURA_LUA := 26.0
# Revisão do GPTÉCO da 3A: a câmera só alcança ~13° acima do horizonte, então o disco da lua
# fica a 8° para aparecer; a luz da lua continua vindo dos 26°.
const ALTURA_VISUAL_LUA := 8.0
# Céu de fundo (o alinhamento ainda tinge por cima, em avora.gd).
const CEU_DIA := Color("93cbed")
const CEU_NOITE := Color("1b2a4c")
const CEU_DOURADO := Color("e7a37c")
# Luz ambiente: de noite fica azulada e mais fraca, sem apagar o terreno.
const AMBIENTE_DIA := Color("cedeff")
const AMBIENTE_NOITE := Color("8ea3e6")
const FORCA_AMBIENTE_DIA := 0.5
const FORCA_AMBIENTE_NOITE := 0.34

const ESTRELAS := 700
const RAIO_DO_CEU := 520.0
const RAIO_LUA := 480.0
const TAMANHO_LUA := 26.0
# Janelas: o vidro das casas é a cor #394249 do modelo (casa.glb e casa_b.glb).
const COR_DO_VIDRO := Color("394249")
const AFASTAR_VIDRO := 0.012
const COR_JANELA := Color(1.0, 0.74, 0.36)
const ACENDER_EM := 0.8
const ACENDER_DEVAGAR := 8.0
const RITMO_JANELAS := 0.25

var vila: Node3D
var ciclo
var sol: DirectionalLight3D
var ambiente: Environment
var estrelas := MultiMeshInstance3D.new()
var material_estrelas := ShaderMaterial.new()
var lua := MeshInstance3D.new()
var material_lua := ShaderMaterial.new()
var brilho_templo := ShaderMaterial.new()
var mancha_templo := MeshInstance3D.new()
var material_mancha := ShaderMaterial.new()
var copias_templo: Array[MeshInstance3D] = []
const MAR_DE_NOITE := 0.42
var material_janela := ShaderMaterial.new()
# Cor do céu do momento, sem o tom do alinhamento.
var cor_do_ceu := CEU_DIA
var escuro := 0.0
# Janelas por malha de casa: {malha: {no: MultiMeshInstance3D, vidro: Mesh}}.
var janelas := {}
# Brilho de cada casa (0 a 1), que sobe e desce devagar.
var acesas := {}
var relogio_janelas := 0.0

const SHADER_ESTRELAS := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float noite = 0.0;
varying float brilho;
void vertex() {
	// Cada estrela já vem virada para o centro do céu, onde fica a câmera (ceu.gd).
	// custom: fase, força, quando surge.
	float surge = smoothstep(INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.z + 0.18, noite);
	float pisca = 0.78 + 0.22 * sin(TIME * (0.8 + INSTANCE_CUSTOM.x * 2.2) + INSTANCE_CUSTOM.x * 40.0);
	brilho = INSTANCE_CUSTOM.y * surge * pisca;
}
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float a = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
	ALBEDO = vec3(1.0, 0.96, 0.88) * a * brilho;
}
"""

const SHADER_LUA := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float noite = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float d = length(p);
	float disco = 1.0 - smoothstep(0.48, 0.52, d);
	float halo = pow(clamp(1.0 - d, 0.0, 1.0), 3.0) * 0.35;
	// Manchas suaves no disco.
	float manchas = 0.9 - 0.12 * (1.0 - smoothstep(0.0, 0.18, length(p - vec2(-0.14, 0.1)))) - 0.08 * (1.0 - smoothstep(0.0, 0.12, length(p - vec2(0.16, -0.12))));
	vec3 cor = mix(vec3(0.72, 0.8, 1.0), vec3(0.97, 0.96, 0.9) * manchas, disco);
	ALBEDO = cor;
	ALPHA = clamp(disco + halo, 0.0, 1.0) * noite;
}
"""

# Brilho dourado do templo: a mesma malha por cima, um pouco afastada, somando ouro.
const SHADER_TEMPLO := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
uniform float noite = 0.0;
varying float altura;
void vertex() {
	VERTEX += NORMAL * 0.02;
	altura = VERTEX.y;
}
void fragment() {
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float base = 0.10 + 0.06 * (1.0 - smoothstep(0.0, 8.0, altura));
	ALBEDO = vec3(1.0, 0.72, 0.3) * (base + borda * 0.22) * noite;
}
"""

# Mancha de luz dourada no chão da praça em volta do templo (luz simulada, sem luz de verdade).
const SHADER_MANCHA := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float noite = 0.0;
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float a = pow(clamp(1.0 - d, 0.0, 1.0), 1.8);
	ALBEDO = vec3(1.0, 0.68, 0.32) * a * 0.22 * noite;
}
"""

# A cor da luz vem no vértice (sRGB). UV e UV2 dizem em quais dos quatro jeitos de acender aquela janela entra: cada casa tem o dela,
# pelo sorteio, e vizinhas não acendem iguais. Na casa inicial todas entram em todos.
const SHADER_JANELA := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
varying float aceso;
varying float fase;
void vertex() {
	vec4 jeitos = vec4(UV, UV2);
	fase = INSTANCE_CUSTOM.y;
	aceso = INSTANCE_CUSTOM.x * jeitos[int(clamp(fase * 4.0, 0.0, 3.0))];
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	}
}
void fragment() {
	// Leve tremor de vela, diferente em cada casa.
	float vela = 0.92 + 0.08 * sin(TIME * 7.0 + fase * 50.0);
	ALBEDO = COLOR.rgb * aceso * vela * 1.15;
}
"""

func _init(cena: Node3D, relogio) -> void:
	vila = cena
	ciclo = relogio
	name = "Ceu"

func _ready() -> void:
	sol = vila.get_node("Sol")
	montar_estrelas()
	montar_lua()
	preparar_templo()
	if vila.templo:
		iluminar_templo(vila.templo)
	var shader := Shader.new()
	shader.code = SHADER_JANELA
	material_janela.shader = shader
	ambiente = vila.camera.environment
	atualizar(0.0)

func montar_estrelas() -> void:
	var shader := Shader.new()
	shader.code = SHADER_ESTRELAS
	material_estrelas.shader = shader
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = ESTRELAS
	# Sempre o mesmo céu: semente fixa.
	var sorteio := RandomNumberGenerator.new()
	sorteio.seed = 20261222
	for i in ESTRELAS:
		# Mais estrelas para o alto (a parte de baixo some na neblina do horizonte).
		var altura := deg_to_rad(lerpf(9.0, 90.0, pow(sorteio.randf(), 0.8)))
		var rumo := sorteio.randf() * TAU
		var direcao := Vector3(cos(altura) * cos(rumo), sin(altura), cos(altura) * sin(rumo))
		var forca := lerpf(0.35, 1.0, pow(sorteio.randf(), 2.0))
		var tamanho := lerpf(1.6, 3.4, forca) * (1.0 + 0.3 * sorteio.randf())
		var cima := Vector3.UP if absf(direcao.y) < 0.98 else Vector3.FORWARD
		var giro := Basis.looking_at(-direcao, cima).scaled(Vector3.ONE * tamanho)
		mm.set_instance_transform(i, Transform3D(giro, direcao * RAIO_DO_CEU))
		mm.set_instance_custom_data(i, Color(sorteio.randf(), forca, lerpf(0.05, 0.7, sorteio.randf()), 0.0))
	estrelas.name = "Estrelas"
	estrelas.multimesh = mm
	estrelas.material_override = material_estrelas
	estrelas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	estrelas.custom_aabb = AABB(Vector3.ONE * -RAIO_DO_CEU * 1.2, Vector3.ONE * RAIO_DO_CEU * 2.4)
	add_child(estrelas)

func montar_lua() -> void:
	var shader := Shader.new()
	shader.code = SHADER_LUA
	material_lua.shader = shader
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * TAMANHO_LUA * 2.0
	lua.name = "Lua"
	lua.mesh = quad
	lua.material_override = material_lua
	lua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lua.custom_aabb = AABB(Vector3.ONE * -TAMANHO_LUA * 2, Vector3.ONE * TAMANHO_LUA * 4)
	add_child(lua)

# Os materiais existem mesmo sem templo: são preparados na abertura (aquecimento.gd).
func preparar_templo() -> void:
	brilho_templo.shader = Shader.new()
	brilho_templo.shader.code = SHADER_TEMPLO
	material_mancha.shader = Shader.new()
	material_mancha.shader.code = SHADER_MANCHA
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * 30.0
	mancha_templo.name = "LuzDoTemplo"
	mancha_templo.mesh = plano
	mancha_templo.material_override = material_mancha
	mancha_templo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mancha_templo.visible = false
	add_child(mancha_templo)

# O templo ficou pronto (ou já vinha no save).
func iluminar_templo(templo: Node3D) -> void:
	apagar_templo()
	for parte: MeshInstance3D in templo.find_children("*", "MeshInstance3D", true, false):
		var copia := MeshInstance3D.new()
		copia.name = "BrilhoDaNoite"
		copia.mesh = parte.mesh
		copia.material_override = brilho_templo
		copia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copia.visible = false
		parte.add_child(copia)
		copias_templo.append(copia)
	var chao = vila.solo_em(templo.global_position)
	mancha_templo.global_position = (chao if chao != null else templo.global_position) + Vector3.UP * 0.08

# Demolido: as cópias afundam com ele e a mancha do chão some.
func apagar_templo() -> void:
	copias_templo.clear()
	mancha_templo.visible = false

func direcao_do_sol(arco: float) -> Vector3:
	# Nasce de um lado, passa alto ao meio-dia e se põe do outro; no meio da manhã fica como era.
	var base := -DIRECAO_BASE.normalized()
	var rumo := atan2(base.z, base.x) + (arco - 0.32) * deg_to_rad(150.0)
	var altura := deg_to_rad(5.0 + 55.0 * sin(PI * arco))
	return -Vector3(cos(altura) * cos(rumo), sin(altura), cos(altura) * sin(rumo))

func direcao_da_lua(graus := ALTURA_LUA) -> Vector3:
	var base := -DIRECAO_BASE.normalized()
	var rumo := atan2(base.z, base.x) + PI * 0.85
	var altura := deg_to_rad(graus)
	return -Vector3(cos(altura) * cos(rumo), sin(altura), cos(altura) * sin(rumo))

func apontar_luz(direcao: Vector3) -> void:
	var cima := Vector3.UP if absf(direcao.normalized().y) < 0.99 else Vector3.FORWARD
	sol.look_at(sol.global_position + direcao, cima)

# `dt` é tempo de simulação (janelas acendem conforme a vila); a cor do céu sai só da hora.
func atualizar(dt: float) -> void:
	var claro: float = ciclo.claridade()
	escuro = 1.0 - claro
	var arco: float = ciclo.arco_do_sol()
	var dir_sol := direcao_do_sol(arco)
	var dir_lua := direcao_da_lua()
	var altura_sol := sin(PI * arco)
	var cor_sol := COR_SOL_BAIXO.lerp(COR_SOL, smoothstep(0.1, 0.55, altura_sol))
	var forca_sol := FORCA_SOL * lerpf(0.6, 1.0, smoothstep(0.1, 0.5, altura_sol))
	# A luz só troca de sol para lua (e de volta) no amanhecer e no entardecer, deslizando.
	var direcao := dir_lua.slerp(dir_sol, claro)
	apontar_luz(direcao)
	sol.light_color = COR_LUA.lerp(cor_sol, claro)
	sol.light_energy = lerpf(FORCA_LUA, forca_sol, claro)
	# Céu: noite azul-escura, dourado no meio do amanhecer e do entardecer, azul de dia.
	var dourado := 1.0 - absf(2.0 * claro - 1.0)
	cor_do_ceu = CEU_NOITE.lerp(CEU_DIA, claro).lerp(CEU_DOURADO, dourado * 0.55)
	if ambiente:
		ambiente.ambient_light_color = AMBIENTE_NOITE.lerp(AMBIENTE_DIA, claro)
		ambiente.ambient_light_energy = lerpf(FORCA_AMBIENTE_NOITE, FORCA_AMBIENTE_DIA, claro)
	material_estrelas.set_shader_parameter("noite", smoothstep(0.25, 1.0, escuro))
	material_lua.set_shader_parameter("noite", smoothstep(0.35, 1.0, escuro))
	var templo := smoothstep(0.3, 0.9, escuro)
	brilho_templo.set_shader_parameter("noite", templo)
	material_mancha.set_shader_parameter("noite", templo)
	mancha_templo.visible = templo > 0.001 and not copias_templo.is_empty()
	for copia in copias_templo:
		copia.visible = templo > 0.001
	vila.recanto.acender(templo)
	Oficina.anoitecer(vila.oficios.casa, templo)
	vila.desejos.anoitecer(templo)
	vila.paisagem.material_mar.set_shader_parameter("tom", lerpf(1.0, MAR_DE_NOITE, escuro))
	estrelas.visible = escuro > 0.2
	lua.visible = escuro > 0.3
	relogio_janelas += dt
	if relogio_janelas >= RITMO_JANELAS:
		atualizar_janelas(relogio_janelas)
		relogio_janelas = 0.0

# Estrelas e lua acompanham a câmera (ficam sempre no fundo, nunca perto).
func _process(_dt: float) -> void:
	var olho: Vector3 = vila.camera.global_position
	estrelas.global_position = olho
	lua.global_position = olho - direcao_da_lua(ALTURA_VISUAL_LUA) * RAIO_LUA

# Número de 0 a 1 fixo para cada casa (horários um pouco diferentes, sem mudar ao recarregar).
static func sorteio_da_casa(predio: Node3D, sal: int) -> float:
	var h := hash(str(predio.name) + ":" + str(sal))
	return float(absi(h) % 1000) / 1000.0

# Acesa quando há alguém em casa e já escureceu o bastante para essa casa; apaga quando a casa
# vai dormir, numa hora própria da noite. Algumas ficam acesas até tarde.
func casa_quer_luz(predio: Node3D, em_casa: int) -> bool:
	if em_casa <= 0 or escuro < 0.15:
		return false
	var acende := lerpf(0.25, 0.85, sorteio_da_casa(predio, 1))
	if escuro < acende:
		return false
	if ciclo.noite():
		var dorme := lerpf(0.4, 1.15, sorteio_da_casa(predio, 2))
		return ciclo.andamento_da_noite() < dorme
	# Amanhecendo: quem ainda está aceso apaga quando clareia.
	return ciclo.periodo() == "entardecer"

func atualizar_janelas(dt: float) -> void:
	var c = vila.construcao
	var r = vila.rotinas
	if c == null or r == null:
		return
	var em_casa := {}
	for m in r.moradores:
		if m.pouso and m.estado in ["em_casa", "entrar"]:
			var predio: Node3D = m.pouso.get_parent()
			em_casa[predio] = em_casa.get(predio, 0) + 1
	var por_malha := {}
	var vistas := {}
	for predio: Node3D in c.prontos:
		if not is_instance_valid(predio):
			continue
		# Recolhido pela prévia do cinzel: a luz dele não fica acesa no ar.
		if predio == c.cinzel.previa.predio:
			vistas[predio] = true
			continue
		# O armazém (o inicial, só no visual florestal), a creche e os lampiões da Pedreira nível 2 acendem e apagam como uma casa com gente.
		var armazem: bool = (predio in vila.armazens.locais and (predio.has_meta("nivel") or Construcoes.florestal)) or (predio.has_meta("nivel") and predio in vila.pedreiras.locais) or predio in vila.creches.locais
		# O templo e os lampiões do Recanto florestais têm vidros, e eles ficam acesos a noite toda.
		var templo: bool = (predio == vila.templo or predio == vila.recanto.predio) and Construcoes.florestal
		if c.ficha_de(predio).vagas <= 0 and not armazem and not templo:
			continue
		vistas[predio] = true
		# Casa sem lenha fica no escuro. No dia em que ela volta, a luz sobe devagar.
		var alvo := 1.0 if (templo and escuro > 0.3) or (not templo and casa_quer_luz(predio, 1 if armazem else em_casa.get(predio, 0)) and not vila.lareira.fria(predio)) else 0.0
		var atual: float = acesas.get(predio, 0.0)
		atual = move_toward(atual, alvo, dt / (ACENDER_DEVAGAR if vila.lareira.voltaram.has(predio) else ACENDER_EM))
		acesas[predio] = atual
		if atual <= 0.001:
			continue
		var parte := modelo_da_casa(predio)
		if parte == null:
			continue
		por_malha.get_or_add(parte.mesh, []).append([parte.global_transform, atual, sorteio_da_casa(predio, 3)])
	for predio in acesas.keys():
		if not vistas.has(predio):
			acesas.erase(predio)
	for malha in janelas:
		if not por_malha.has(malha):
			janelas[malha].no.multimesh.visible_instance_count = 0
	for malha in por_malha:
		var grupo = janelas_de(malha)
		if grupo == null:
			continue
		var lista: Array = por_malha[malha]
		var mm: MultiMesh = grupo.no.multimesh
		if lista.size() > mm.instance_count:
			mm.instance_count = nearest_po2(lista.size())
		mm.visible_instance_count = lista.size()
		var inversa: Transform3D = vila.global_transform.affine_inverse()
		for i in lista.size():
			mm.set_instance_transform(i, inversa * lista[i][0])
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(lista[i][1], lista[i][2], 0, 0))

func modelo_da_casa(predio: Node3D) -> MeshInstance3D:
	for parte: MeshInstance3D in predio.find_children("*", "MeshInstance3D", true, false):
		if parte.name != "BrilhoDaNoite" and not parte.has_meta("estoque") and parte.mesh is ArrayMesh:
			return parte
	return null

# Só o vidro da malha da casa, um pouco para fora (o brilho fica por cima sem piscar).
func janelas_de(malha: Mesh) -> Variant:
	if janelas.has(malha):
		return janelas[malha]
	# Os modelos do GPTÉCO dizem o que acende neles; nos outros, é a cor do vidro.
	var vidro: Mesh = Construcoes.vidros[malha] if Construcoes.vidros.has(malha) else vidro_de(malha)
	if vidro == null:
		janelas[malha] = null
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	# Sem cor por cópia, o modo Compatibilidade zera a cor do vértice de um lote com `custom`.
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = vidro
	mm.instance_count = 16
	mm.visible_instance_count = 0
	var no := MultiMeshInstance3D.new()
	no.name = "Janelas"
	no.multimesh = mm
	no.material_override = material_janela
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vila.add_child(no)
	janelas[malha] = {no=no, vidro=vidro}
	return janelas[malha]

static func vidro_de(malha: Mesh) -> Mesh:
	var vertices := PackedVector3Array()
	var normais := PackedVector3Array()
	for s in malha.get_surface_count():
		var dados := malha.surface_get_arrays(s)
		var v: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
		var cores = dados[Mesh.ARRAY_COLOR]
		var n = dados[Mesh.ARRAY_NORMAL]
		if cores == null or cores.size() != v.size():
			continue
		var indices = dados[Mesh.ARRAY_INDEX]
		var total: int = indices.size() if indices != null and indices.size() > 0 else v.size()
		for t in range(0, total - 2, 3):
			var a: int = indices[t] if indices != null and indices.size() > 0 else t
			var b: int = indices[t + 1] if indices != null and indices.size() > 0 else t + 1
			var c: int = indices[t + 2] if indices != null and indices.size() > 0 else t + 2
			if not (vidro_na_cor(cores[a]) and vidro_na_cor(cores[b]) and vidro_na_cor(cores[c])):
				continue
			for k in [a, b, c]:
				var normal: Vector3 = n[k] if n != null and n.size() == v.size() else Vector3.ZERO
				vertices.append(v[k] + normal * AFASTAR_VIDRO)
				normais.append(normal)
	if vertices.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normais
	var tons := PackedColorArray()
	tons.resize(vertices.size())
	tons.fill(COR_JANELA)
	arrays[Mesh.ARRAY_COLOR] = tons
	var todos := PackedVector2Array()
	todos.resize(vertices.size())
	todos.fill(Vector2.ONE)
	arrays[Mesh.ARRAY_TEX_UV] = todos
	arrays[Mesh.ARRAY_TEX_UV2] = todos
	var nova := ArrayMesh.new()
	nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return nova

static func vidro_na_cor(cor: Color) -> bool:
	return absf(cor.r - COR_DO_VIDRO.r) + absf(cor.g - COR_DO_VIDRO.g) + absf(cor.b - COR_DO_VIDRO.b) < 0.04

# Para os testes: quantas casas estão com a janela acesa agora.
func casas_acesas() -> int:
	var total := 0
	for predio in acesas:
		if acesas[predio] > 0.5:
			total += 1
	return total
