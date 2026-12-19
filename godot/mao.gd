extends RefCounted

const X := [-0.6, -0.2, 0.2, 0.6]
const L := [0.95, 1.1, 1.05, 0.8]
const PONTA := Vector3(0, -0.35, -2.55)
# Resultados de fitGrip da web para tronco, pedra e fogo, no espaço da palma.
const CURVAS := [Vector4(1.62,1.74,1.72,1.48), Vector4(0.98,0.9,0.86,0.9), Vector4(1.24,1.08,1.04,1.14)]
const CENTROS := [Vector3(0,-0.616,-0.55), Vector3(0,-1.056,-0.8), Vector3(0,-0.928,-0.75)]
const POLEGARES := [Vector2(-1.1,0.7), Vector2(-0.34,-0.3), Vector2(-1.14,-0.3)]

var mao: Node3D
var ossos := Skeleton3D.new()
var polegar: Node3D
var curvas := Vector4.ONE * 0.12
var angulo := Vector2(-0.06,0.75)
var contato := PONTA
var fechamento := 0.0
var anterior: Node3D
var forma := 0
var largura := 1.0
var altura := 0.0
var tamanho := 1.0
var gesto := 0.0
var carinho := false
var ponto := Vector3.INF
var inclinacao := Vector2.ZERO
var relaxamento := 0.0
var peso := 0.0

# Volume da caixa local na escala do mundo. Girar a pedra não altera o peso.
const VOLUME_MAXIMO := 12.0

func peso_da_pedra(objeto: Node3D, caixa: AABB) -> float:
	if not objeto.scene_file_path.ends_with("/pedra.glb"):
		return 0.0
	return caixa.get_volume() * absf(objeto.global_basis.determinant()) / VOLUME_MAXIMO

func dedos_em_repouso(t: float) -> Vector4:
	# O indicador fica mais solto. Os outros dedos flexionam em tempos diferentes.
	return Vector4(0.16 + 0.05 * sin(t * 1.7), 0.32 + 0.065 * sin(t * 1.36 + 0.5),
		0.44 + 0.055 * sin(t * 1.13 + 1.1), 0.57 + 0.065 * sin(t * 1.52 + 2.0))

func _init(modelo: Node3D) -> void:
	mao = modelo
	var partes := mao.find_children("*", "MeshInstance3D", true, false)
	polegar = partes[5].get_parent()
	partes[0].get_parent().add_child(ossos)
	for i in 4:
		var raiz := ossos.add_bone("Dedo%d" % i)
		var ponta := ossos.add_bone("Ponta%d" % i)
		ossos.set_bone_parent(ponta, raiz)
		ossos.set_bone_rest(raiz, Transform3D(Basis.IDENTITY, Vector3(X[i],0,-0.82)))
		ossos.set_bone_rest(ponta, Transform3D(Basis.IDENTITY, Vector3.FORWARD * L[i]))
	ossos.reset_bone_poses()
	var pele := ossos.create_skin_from_rest_transforms()
	for i in 4:
		vincular(partes[i+1], i, pele)

func vincular(parte: MeshInstance3D, i: int, pele: Skin) -> void:
	# No GLB a posição de repouso já está incorporada nos vértices.
	var dados := parte.mesh.surface_get_arrays(0)
	var indices := PackedInt32Array()
	var pesos := PackedFloat32Array()
	for v: Vector3 in dados[Mesh.ARRAY_VERTEX]:
		var w := smoothstep(0.79, 1.23, (-v.z - 0.82) / L[i])
		indices.append_array([2*i, 2*i+1, 0, 0])
		pesos.append_array([1-w, w, 0.0, 0.0])
	dados[Mesh.ARRAY_BONES] = indices
	dados[Mesh.ARRAY_WEIGHTS] = pesos
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	malha.surface_set_material(0, parte.mesh.surface_get_material(0))
	parte.mesh = malha
	parte.skin = pele
	parte.skeleton = parte.get_path_to(ossos)

func pegar(objeto: Node3D, fogo: bool, caixa: AABB) -> void:
	peso = peso_da_pedra(objeto, caixa)
	gesto = 0
	fechamento = 0
	var tipo := objeto.scene_file_path.get_file().get_basename()
	forma = 2 if fogo else (1 if tipo == "pedra" else 0)
	largura = [0.65,0.95,1.0][forma]
	tamanho = objeto.scale.x
	altura = 0
	if fogo:
		tamanho = 1
	elif tipo == "pedra":
		altura = caixa.get_center().y * objeto.scale.y
	elif tipo == "aldeao":
		largura = 0.5
		tamanho = 1
		altura = 0.98
	else:
		altura = {"arvore_b":0.75,"pinheiro":0.85}.get(tipo,0.62) * objeto.scale.y

func ensinar(afago: bool) -> void:
	carinho = afago
	gesto = 0.85 if carinho else 0.44

func atualizar(vila: Node3D, solo: Variant, dt: float) -> void:
	var objeto: Node3D = vila.segurado
	if objeto and objeto != anterior:
		pegar(objeto, objeto == vila.milagres.bola, vila.caixas.get(objeto,AABB()))
	anterior = objeto
	fechamento = move_toward(fechamento, 1 if objeto else 0, dt / (0.3 + peso * 0.14 if objeto else 0.2))
	var f := smoothstep(0,1,fechamento)
	var apontar: bool = vila.construcao.tipo != ""
	var livre: bool = not objeto and not apontar and vila.ancora == null and vila.milagres.escolha == "" and gesto <= 0
	var preparar: bool = livre and is_instance_valid(vila.iluminado) and not vila.pesada_demais(vila.iluminado)
	var tempo: float = vila.tempo
	var repouso := 0.12
	var elevacao := minf(1.7,vila.distancia * 0.08)
	if vila.ancora != null:
		repouso = 0.95
		elevacao = 1.2
	elif preparar:
		repouso = 0.32
		elevacao = 1
	elif vila.milagres.escolha != "":
		repouso = -0.05
	var destino := Vector4(0,1.2,1.2,1.2) if apontar else Vector4.ONE * repouso
	if livre:
		destino = Vector4(0.07, 0.15, 0.22, 0.32) if preparar else dedos_em_repouso(tempo)
	var alvo := Vector3.ZERO
	var giro_gesto := 0.0
	mao.visible = solo != null or gesto > 0
	if not mao.visible:
		ponto = Vector3.INF
		return
	if gesto > 0:
		var t := 1 - gesto / (0.85 if carinho else 0.44)
		var onda := sin(t * TAU * 1.5) if carinho else sin(t * PI)
		alvo = vila.tutu.corpo.position + Vector3.UP * vila.limites_tutu.end.y * vila.tutu.corpo.scale.y
		alvo += Vector3(0.65*onda,0.25,0) if carinho else Vector3(1.5-3*t,1.6-1.55*onda,0)
		giro_gesto = 0.1*onda if carinho else 1.1*(1-2*t)
		destino = Vector4.ONE * (0.23 if carinho else 0.02)
		gesto = maxf(0,gesto-dt)
	else:
		var onda := 0.10 * sin(tempo * 1.85) + 0.055 * sin(tempo * 2.73)
		alvo = solo + Vector3.UP * (lerpf(elevacao, 1.2 + altura - 0.28 * peso, f) + onda * relaxamento)
	if ponto == Vector3.INF:
		ponto = alvo
		inclinacao = Vector2.ZERO
		relaxamento = 0.0
	# Só o pulso recebe inércia lateral, no referencial da câmera.
	# A ponta acompanha o cursor de perto mesmo numa mudança brusca.
	var velocidade := (alvo - ponto).rotated(Vector3.UP, -vila.giro) * 20.0
	# Ao parar, o punho assenta em torno do ponto de contato. O raio de seleção não muda.
	var solto := 1.0 - smoothstep(1.0, 10.0, Vector2(velocidade.x, velocidade.z).length())
	var repousar := (0.35 if preparar else 0.65 + 0.35 * solto) if livre else 0.0
	relaxamento = lerpf(relaxamento, repousar, 1.0 - exp(-dt * (5.0 if livre else 18.0)))
	var balanco := Vector2(minf(0.2, velocidade.length() * 0.003), clampf(-velocidade.x * 0.004, -0.3, 0.3))
	inclinacao = inclinacao.lerp(balanco, 1.0 - exp(-14.0 * dt))
	ponto = ponto.lerp(alvo, 1.0 - exp(-24.0 * dt))
	if not objeto and gesto <= 0:
		ponto = alvo + (ponto - alvo).limit_length(0.22)
	var escala := lerpf(minf(1,vila.distancia/20),tamanho,f)
	mao.scale = Vector3.ONE * escala
	var rolamento := -PI/2 if forma == 0 else 0.0
	var pulso := Vector3(0.15 + 0.055 * sin(tempo * 1.85 + 0.5),
		0.34 + 0.065 * sin(tempo * 1.14), 0.19 + 0.07 * sin(tempo * 1.53 + 0.9))
	pulso *= relaxamento * (1.0 - f)
	mao.rotation = Vector3((-0.12-repouso*0.1)*(1-f)+inclinacao.x,
		vila.giro, lerpf(inclinacao.y+giro_gesto,rolamento,f)) + pulso
	contato = PONTA.lerp(CENTROS[forma],f)
	mao.position = ponto - ossos.global_basis * contato
	if objeto:
		objeto.position = vila.origem.lerp(ponto - Vector3.UP * altura,f)
	var passo := 1-exp(-dt*(14 if objeto else 10))
	var apertar := f if objeto else 0.0
	curvas = curvas.lerp(destino.lerp(CURVAS[forma],apertar),passo)
	var polegar_livre := Vector2(-0.5 * repouso, 0.75)
	polegar_livre += Vector2(-0.15 + 0.045 * sin(tempo * 1.33), -0.19) * relaxamento
	angulo = angulo.lerp(polegar_livre.lerp(POLEGARES[forma],apertar),passo)
	polegar.basis = Basis(Vector3.RIGHT,angulo.x) * Basis(Vector3.UP,angulo.y)
	for i in 4:
		var c := curvas[i]
		var abrir := (i-1.5)*0.06*(1-minf(c,1))*(1-f)
		ossos.set_bone_pose_position(2*i, Vector3(X[i]*lerpf(1,largura,f),0,-0.82))
		ossos.set_bone_pose_rotation(2*i,Quaternion.from_euler(Vector3(-0.85*c,abrir,0)))
		ossos.set_bone_pose_rotation(2*i+1,Quaternion(Vector3.RIGHT,-1.05*c))
