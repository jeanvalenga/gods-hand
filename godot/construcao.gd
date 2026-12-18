extends RefCounted

const HUD = preload("res://hud.gd")

const CUSTOS = {"Casa": Vector2i(6,0), "Santuário": Vector2i(8,4), "Totem": Vector2i(6,6), "Estrada": Vector2i(1,0)}
const TRABALHO = {"Casa": 9, "Santuário": 10, "Totem": 8}
const RAIO = {"Casa": 1.875, "Santuário": 1.8, "Totem": 1.1}
const PRACA = Rect2(-15,-18,30,30)
const CENTRO = Vector2(6,24)
const FOLGA_PRACA = 1.0
const LADRILHO = 0.25
const OBRA_ESTRADA = Color("8f7f6c")
var calcamento: StandardMaterial3D
var vila: Node3D
var vias: Array[Dictionary] = []
var prontos := {}
var historico: Array[Dictionary] = []
var obras: Array[Dictionary] = []
var tipo := ""
var inicio: Variant
var botao := 0
var pressao: Vector2
var pendente := false
var copiando := false
var comeco := 0.0
var limpar: Array[Node3D] = []
var angulo: Variant
var molde: Node3D
var tinta := StandardMaterial3D.new()
var aviso := Label.new()
var barra := HBoxContainer.new()
var custo: Vector2i
var lote: Rect2
var fim: Vector2
var ultimo_trecho: Variant
var relevo_ok := false
var motivo := ""
# Depois que o jogador gira na mão, o prédio para de virar sozinho para a rua até pegar outro molde.
var giro_manual := false
var valido := false

func cidade(u: float, v: float) -> Vector2:
	return CENTRO + Vector2(u,v).rotated(-0.55)

func _init(cena: Node3D) -> void:
	vila = cena
	for r in [[-46,0,46,0,5],[-30,-28,-30,31,3.6],[30,-28,30,31,3.6],[0,12,0,31,3.2],[46,0,74,-14,2.4],[-46,0,-76,10,2.4],[0,31,-4,62,2.4]]:
		vias.append({a=cidade(r[0],r[1]), b=cidade(r[2],r[3]), raio=r[4]*0.5, pronta=true})
	for casa in vila.get_children():
		if casa.has_node("Lote"):
			prontos[casa] = "Casa"
	tinta.cull_mode = BaseMaterial3D.CULL_DISABLED
	tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vila.add_child(barra)
	HUD.canto(barra, Control.PRESET_BOTTOM_LEFT, Vector2(18, -18))
	barra.add_theme_constant_override("separation", 10)
	barra.grow_vertical = Control.GROW_DIRECTION_BEGIN
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for nome in CUSTOS:
		var b := Button.new()
		b.name = nome
		HUD.botao(b)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(205, 66)
		b.text = nome + "\n" + ("1 madeira / 5 m" if nome == "Estrada" else "%d madeira • %d pedra" % [CUSTOS[nome].x,CUSTOS[nome].y])
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.focus_mode = Control.FOCUS_NONE
		barra.add_child(b)
	vila.add_child(aviso)
	HUD.legenda(aviso, "fff1c8", 20)
	HUD.canto(aviso, Control.PRESET_CENTER_BOTTOM, Vector2(0, -100))
	aviso.grow_vertical = Control.GROW_DIRECTION_BEGIN
	aviso.hide()

func cancelar() -> void:
	if molde:
		molde.queue_free()
		molde = null
	if tipo != "":
		barra.get_node(tipo).button_pressed = false
	tipo = ""
	inicio = null
	ultimo_trecho = null
	angulo = null
	giro_manual = false
	botao = 0
	pendente = false
	copiando = false
	valido = false
	aviso.text = ""

func selecionar(nome: String) -> void:
	vila.milagres.cancelar()
	cancelar()
	tipo = nome
	barra.get_node(nome).button_pressed = true
	molde = preload("res://casa.tscn").instantiate() if nome == "Casa" else Node3D.new()
	vila.add_child(molde)
	if nome == "Casa":
		molde.get_node("Lote").disabled = true
	if nome == "Estrada":
		var faixa := MeshInstance3D.new()
		molde.add_child(faixa)
	elif nome != "Casa":
		var santuario := nome == "Santuário"
		bloco(Vector3(2,0.4,2) * RAIO[nome], 0.2, "917765")
		if santuario:
			for x in [-1.2,1.2]:
				for z in [-1.2,1.2]:
					bloco(Vector3(0.38,2.5,0.38),1.55,"ffe2ab").position += Vector3(x,0,z)
			bloco(Vector3(3.6,0.45,3.6),2.95,"26858a")
			bloco(Vector3(2.5,0.45,2.5),3.4,"40aba0")
		else:
			bloco(Vector3(1,3.5,1),2,"834930")
			bloco(Vector3(2.2,0.45,0.6),2.8,"319c94")
		bloco(Vector3.ONE*0.85,4.15,"ffc34a").rotation.z = PI/4
	for parte in molde.find_children("*","MeshInstance3D",true,false):
		parte.material_override = tinta
		parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	molde.hide()

func bloco(tamanho: Vector3, y: float, cor: String) -> MeshInstance3D:
	var parte := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(cor)
	caixa.material = material
	parte.mesh = caixa
	parte.position.y = y
	molde.add_child(parte)
	return parte

func encaixe(p: Vector2) -> Vector2:
	for r in vias:
		var q := Geometry2D.get_closest_point_to_segment(p,r.a,r.b)
		if r.pronta and p.distance_to(q) <= r.raio + 0.3:
			return q
	return p

func ligado(p: Vector2) -> bool:
	if PRACA.has_point((p-CENTRO).rotated(0.55)):
		return true
	for r in vias:
		if r.pronta and p.distance_to(Geometry2D.get_closest_point_to_segment(p,r.a,r.b)) <= r.raio:
			return true
	return false

func copiar(p: Vector3) -> bool:
	var perto := INF
	var alvo: Node3D
	for n: Node3D in prontos:
		var h: float = RAIO[prontos[n]]
		var hit = AABB(Vector3(-h,0,-h),Vector3(2*h,4.6,2*h)).intersects_segment(n.to_local(vila.camera.position),n.to_local(p))
		if hit != null:
			var d := n.to_global(hit).distance_to(vila.camera.position)
			if d < perto:
				perto = d
				alvo = n
	var q := Vector2(p.x,p.z)
	if alvo:
		selecionar(prontos[alvo])
		angulo = alvo.rotation.y
	elif vias.any(func(r): return r.pronta and q.distance_to(Geometry2D.get_closest_point_to_segment(q,r.a,r.b)) <= r.raio):
		selecionar("Estrada")
		inicio = encaixe(q)
	else:
		return false
	pressao = vila.cursor
	botao = MOUSE_BUTTON_LEFT
	copiando = true
	pendente = true
	comeco = vila.tempo
	molde.hide()
	return true

func mouse(e: InputEventMouseButton, solo: Variant) -> bool:
	var i := e.button_index
	if i == MOUSE_BUTTON_MIDDLE:
		return true
	if i == MOUSE_BUTTON_LEFT and e.pressed:
		for b in barra.get_children():
			if b.get_global_rect().has_point(e.position):
				if tipo == str(b.name):
					cancelar()
				else:
					# O prédio fica na mão até o próximo clique no chão.
					selecionar(str(b.name))
				return true
	if tipo == "":
		return false
	if i in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and tipo != "Estrada":
		if e.pressed:
			girar(1 if i == MOUSE_BUTTON_WHEEL_UP else -1)
		return true
	if i == MOUSE_BUTTON_LEFT and e.pressed and botao == 0:
		botao = i
		if tipo == "Estrada" and solo != null:
			inicio = encaixe(Vector2(solo.x,solo.z))
	elif not e.pressed and i == botao:
		if pendente and pressao.distance_to(e.position) < 4:
			cancelar()
			return true
		var copia := copiando
		pendente = false
		copiando = false
		botao = 0
		atualizar(solo)
		# Ao copiar um prédio, soltar o botão deixa o molde na mão. Ele só é construído no próximo clique.
		if copia and tipo != "Estrada":
			return true
		if valido:
			confirmar()
		if copia and tipo == "Estrada":
			cancelar()
		inicio = null
	return i == MOUSE_BUTTON_LEFT

func girar(sentido: int) -> void:
	vila.som.tocar("girar")
	angulo = molde.rotation.y + sentido * PI/4
	giro_manual = true


func na_praca(p: Vector2, folga := 0.0) -> bool:
	return PRACA.grow(-folga).has_point((p-CENTRO).rotated(0.55))

# Árvores e pedras ficam na grama: fora da praça, longe das ruas e das construções.
func lugar_de_arvore(q: Vector2) -> bool:
	if na_praca(q, -1.5) or not livre(q, 1.2, false):
		return false
	for r in vias:
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q, r.a, r.b)) < r.raio + 1.5:
			return false
	return not vila.fixos.any(func(f: Rect2): return f.grow(2).has_point(q))

func livre(p: Vector2, margem: float, estrada: bool) -> bool:
	var uv := (p-CENTRO).rotated(0.55)
	# A estrada pode encostar na borda da praça para ligar nela, mas não entrar.
	if na_praca(p, FOLGA_PRACA if estrada else 0.0):
		return false
	for campo in [Vector2(-44,-17),Vector2(44,17),Vector2(-15,25)]:
		var d: Vector2 = (uv-campo).abs()
		if d.x < 4.8+margem and d.y < 4.5+margem:
			return false
	if estrada:
		for fixo: Rect2 in vila.fixos:
			if fixo.grow(margem).has_point(p):
				return false
	for r in vias:
		var distancia := p.distance_to(Geometry2D.get_closest_point_to_segment(p,r.a,r.b))
		if not estrada and distancia < r.raio + 0.15:
			return false
		if estrada and distancia < r.raio and absf((r.b-r.a).normalized().dot(inicio.direction_to(fim))) > 0.94:
			if p.distance_to(inicio)>1 and p.distance_to(fim)>1:
				return false
	return true

func validar_predio(p: Vector3) -> bool:
	var centro := Vector2(p.x,p.z)
	var rua := CENTRO
	var menor := INF
	for r in vias:
		var q := Geometry2D.get_closest_point_to_segment(centro,r.a,r.b)
		if centro.distance_to(q) < menor:
			rua = q
			menor = centro.distance_to(q)
	molde.position = p
	var h: float = RAIO[tipo]
	var frente = null if giro_manual else frente_para_rua(centro, h)
	if frente != null:
		molde.rotation.y = atan2(frente.x, frente.y)
	else:
		molde.rotation.y = atan2(rua.x-p.x,rua.y-p.z) if angulo == null else angulo
	lote = vila.projecao(molde.transform * AABB(Vector3(-h,0,-h),Vector3(2*h,4,2*h)))
	for fixo in vila.fixos:
		if lote.grow(0.5).intersects(fixo):
			return false
	for n in vila.caixas:
		if n != vila.tutu.carga and n not in vila.voos and lote.grow(0.8).has_point(Vector2(n.position.x,n.position.z)):
			if n.scene_file_path == vila.ALDEAO.resource_path or n.scene_file_path.ends_with("/pedra.glb"):
				return false
			limpar.append(n)
	for x in range(-3,4):
		for z in range(-3,4):
			var q := centro + (Vector2(x,z)*h/3).rotated(-molde.rotation.y)
			var s = vila.solo_em(Vector3(q.x,0,q.y))
			if s == null or s.y < 1.3 or s.y > 40 or absf(s.y-p.y)>0.65 or not livre(q,0,false):
				return false
	return true

# Perto de uma rua ou da praça, a porta fica virada para ela e o prédio alinhado com ela.
# Devolve a direção da porta, ou null se não há rua perto.
func frente_para_rua(centro: Vector2, h: float) -> Variant:
	var melhor = null
	var perto := INF
	for r in vias:
		var q := Geometry2D.get_closest_point_to_segment(centro,r.a,r.b)
		var d := centro.distance_to(q)
		if d > h + r.raio + 4.5 or d >= perto or d < 0.01:
			continue
		var eixo: Vector2 = (r.b - r.a).normalized()
		var lado: Vector2 = (q - centro) - eixo * eixo.dot(q - centro)
		# Na ponta da rua, alinhado com ela, vira para a ponta.
		melhor = (lado if lado.length() > 0.5 else q - centro).normalized()
		perto = d
	var uv := (centro - CENTRO).rotated(0.55)
	var borda := uv.clamp(PRACA.position, PRACA.end) - uv
	var ate_praca := borda.length()
	if ate_praca > 0.01 and ate_praca <= h + 4.5 and ate_praca < perto:
		borda = Vector2(signf(borda.x), 0) if absf(borda.x) >= absf(borda.y) else Vector2(0, signf(borda.y))
		melhor = borda.rotated(-0.55)
	return melhor

func validar_estrada(p: Vector3) -> bool:
	fim = encaixe(Vector2(p.x,p.z))
	var visual: MeshInstance3D = molde.get_child(0)
	if inicio == null:
		if not visual.mesh is TorusMesh:
			var anel := TorusMesh.new()
			anel.inner_radius = 0.65
			anel.outer_radius = 0.95
			visual.mesh = anel
		visual.position = Vector3(fim.x,p.y+0.2,fim.y)
		ultimo_trecho = null
		return false
	visual.position = Vector3.ZERO
	var a: Vector2 = inicio
	var comprimento := a.distance_to(fim)
	custo.x = maxi(1,ceili(comprimento/5))
	var ok := comprimento >= 3 and comprimento <= 45 and (ligado(a) or ligado(fim))
	if comprimento < 0.1:
		visual.mesh = null
		ultimo_trecho = null
		return false
	for n in vila.caixas:
		if n == vila.tutu.carga or n in vila.voos or n.scene_file_path == vila.ALDEAO.resource_path:
			continue
		var pos := Vector2(n.position.x,n.position.z)
		if pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,a,fim)) < 2.7:
			if n.scene_file_path.ends_with("/pedra.glb"):
				ok = false
			else:
				limpar.append(n)
	# O relevo é fixo. Reavaliar objetos e estoque mesmo com o mouse parado.
	var trecho := Rect2(a,fim-a)
	if ultimo_trecho != trecho:
		ultimo_trecho = trecho
		relevo_ok = desenhar_faixa(a,comprimento)
	return ok and relevo_ok

func desenhar_faixa(a: Vector2, comprimento: float) -> bool:
	motivo = ""
	var ok := comprimento >= 3 and comprimento <= 45
	var lado := a.direction_to(fim).orthogonal()
	# A malha acompanha a altura do chão nas duas bordas do trecho.
	var faixa := SurfaceTool.new()
	faixa.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passos := clampi(ceili(comprimento*1.5),1,90)
	var anterior := INF
	for i in passos+1:
		var centro := a.lerp(fim,float(i)/passos)
		if ok and not livre(centro,1.5,true):
			ok = false
			if na_praca(centro, FOLGA_PRACA):
				motivo = "Não dá para fazer estrada na praça"
		for k in [0,-1,1]:
			var q: Vector2 = centro + lado*1.5*k
			var s = vila.solo_em(Vector3(q.x,0,q.y))
			if s == null or s.y < 0.8:
				ok = false
				s = Vector3(q.x,0,q.y)
			if anterior != INF and absf(s.y-anterior)>0.8:
				ok = false
			if k == 0:
				anterior = s.y
			else:
				# Mesma escala de ladrilho da praça (4 m por repetição da textura), alinhada com a rua.
				faixa.set_normal(Vector3.UP)
				faixa.set_uv(Vector2(comprimento*i/passos, 1.5*k) * LADRILHO)
				faixa.add_vertex(s + Vector3.UP*0.13)
		if i:
			for j in [-2,-1,0,0,-1,1]:
				faixa.add_index(i*2+j)
	molde.get_child(0).mesh = faixa.commit()
	return ok

func atualizar(p: Variant) -> void:
	if tipo == "":
		return
	valido = false
	if pendente:
		if pressao.distance_to(vila.cursor) < 4 and vila.tempo-comeco < 0.3:
			return
		pendente = false
	molde.visible = p != null and not barra.get_global_rect().has_point(vila.cursor)
	if not molde.visible:
		aviso.text = tipo + "   •   Esc cancela"
		return
	limpar.clear()
	custo = CUSTOS[tipo]
	var ok := validar_estrada(p) if tipo == "Estrada" else validar_predio(p)
	var estoque: Dictionary = vila.rotinas.estoque
	var falta := (custo-Vector2i(estoque.madeira,estoque.pedra)).max(Vector2i.ZERO)
	valido = ok and falta == Vector2i.ZERO
	tinta.albedo_color = Color("69ff8180") if valido else Color("ff302780")
	if tipo == "Estrada" and inicio == null and ligado(fim) and not na_praca(fim, FOLGA_PRACA) and falta == Vector2i.ZERO:
		tinta.albedo_color = Color("69ff8180")
	var dica := "Arraste a partir de uma rua" if tipo == "Estrada" else "Roda ou R gira • clique para construir"
	if falta != Vector2i.ZERO:
		var itens := PackedStringArray()
		if falta.x > 0:
			itens.append("Madeira −%d" % falta.x)
		if falta.y > 0:
			itens.append("Pedra −%d" % falta.y)
		dica = "Em falta  •  " + "  •  ".join(itens)
	elif not ok and (tipo != "Estrada" or inicio != null):
		dica = motivo if tipo == "Estrada" and motivo != "" else "Local inválido"
	elif valido:
		dica = "%d madeira • %d pedra" % [custo.x,custo.y]
	aviso.text = tipo + "   •   " + dica + "   •   Esc cancela"

func confirmar() -> void:
	if not valido:
		return
	var r = vila.rotinas
	for arvore in limpar:
		vila.remover_arvore(arvore)
	limpar.clear()
	r.estoque.madeira -= custo.x
	r.estoque.pedra -= custo.y
	instalar()

func instalar() -> void:
	molde.show()
	var r = vila.rotinas
	var obra := {lote=lote, tipo=tipo, modelo=molde, alvo=molde.position, feito=0.0}
	for parte in molde.find_children("*","MeshInstance3D",true,false):
		parte.material_override = null
		parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if tipo == "Estrada":
		var meio: Vector2 = (inicio+fim)/2
		obra.alvo = Vector3(meio.x,0,meio.y)
		obra.total = maxf(3,inicio.distance_to(fim)*0.3)
		obra.via = {a=inicio,b=fim,raio=1.5,pronta=false}
		vias.append(obra.via)
		# A rua nova usa o mesmo ladrilho da praça. Escura enquanto está em obra, clareia até ficar pronta.
		var piso := ladrilho_da_praca().duplicate() as StandardMaterial3D
		piso.albedo_color = OBRA_ESTRADA
		molde.get_child(0).material_override = piso
	else:
		obra.total = TRABALHO[tipo]
		vila.fixos.append(lote)
		r.bloquear(lote)
		molde.scale.y = 0.08
	var progresso := Label3D.new()
	progresso.text = tipo + " • 0%"
	progresso.position = vila.solo_em(obra.alvo) + Vector3.UP * 2
	progresso.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	progresso.pixel_size = 0.018
	vila.add_child(progresso)
	obra.placa = progresso
	historico.append(obra)
	obras.append(obra)
	r.recrutar()
	molde = null
	var continuar := tipo == "Estrada"
	cancelar()
	if continuar:
		selecionar("Estrada")

func ladrilho_da_praca() -> StandardMaterial3D:
	if calcamento == null:
		var praca := vila.get_node("Vias").find_child("Mesh", true, false) as MeshInstance3D
		calcamento = praca.mesh.surface_get_material(0).duplicate()
		calcamento.cull_mode = BaseMaterial3D.CULL_DISABLED
	return calcamento

func trabalhar(obra: Dictionary, dt: float, restaurando := false) -> void:
	obra.feito += dt
	var progresso := clampf(obra.feito/obra.total,0,1)
	obra.placa.text = "%s • %d%%" % [obra.tipo, int(progresso*100)]
	var n: Node3D = obra.modelo
	if obra.tipo == "Estrada":
		n.get_child(0).material_override.albedo_color = OBRA_ESTRADA.lerp(Color.WHITE,progresso)
	else:
		n.scale.y = lerpf(0.08,1,progresso)
	if progresso >= 1:
		if not restaurando:
			vila.som.tocar("obra")
		if obra.tipo == "Estrada":
			obra.via.pronta = true
		else:
			if obra.tipo == "Casa":
				n.get_node("Lote").disabled = false
			prontos[n] = obra.tipo
			if not restaurando:
				if obra.tipo == "Casa":
					vila.rotinas.nascer(n)
				vila.tutu.alinhar({"Casa":3, "Santuário":14, "Totem":-14}[obra.tipo])
				vila.missao(obra.tipo)
		obra.placa.queue_free()
		obras.erase(obra)

func restaurar(d: Dictionary) -> void:
	selecionar(d.tipo)
	molde.transform = d.transform
	lote = d.lote
	if tipo == "Estrada":
		inicio = d.a
		fim = d.b
		desenhar_faixa(inicio, inicio.distance_to(fim))
	instalar()
	cancelar()
	trabalhar(historico.back(), d.feito, true)
