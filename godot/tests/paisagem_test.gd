extends SceneTree

# Paisagem (varredura, rodada 2): o chão desenhado é o mesmo da colisão, a grama respeita estradas e
# construções (também depois de carregar) e as copas trocadas não mudam o tronco.
# Rodar: godot --headless --path godot --script res://tests/paisagem_test.gd

const Pronta = preload("res://vila_pronta.gd")
const Arquivo = preload("res://arquivo.gd")
var sucesso := true

func conferir(ok: bool, caso: String) -> void:
	print(caso, " ", ok)
	sucesso = sucesso and ok

func _initialize() -> void:
	preload("res://avora.gd").pronta = preload("res://vila_pronta.gd") # sete casas, armazém, celeiro, poço e mural de pé
	testar.call_deferred()

func ilha():
	var v = preload("res://avora.tscn").instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.som.button_pressed = true
	await physics_frame
	await physics_frame
	v.rotinas.preparar_mapa()
	Pronta.estoque(v).madeira = 200
	return v

func testar() -> void:
	var v = await ilha()
	await testar_chao(v)
	testar_copas()
	testar_plantas(v)
	testar_predio(v)
	testar_chuva_no_pelado(v)
	await testar_estrada_salva(v)
	print("Paisagem ", sucesso)
	quit(0 if sucesso else 1)

# Maior distância entre a malha desenhada e a colisão, no meio dos triângulos de um bloco.
func pior_no_bloco(v, b: Vector2i) -> float:
	var dados: Array = v.paisagem.blocos[b].mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
	var pior := 0.0
	for t in range(0, idx.size(), 3 * 7):
		var m := (vs[idx[t]] + vs[idx[t + 1]] + vs[idx[t + 2]]) / 3.0
		var raio := PhysicsRayQueryParameters3D.create(m + Vector3.UP * 0.5, m + Vector3.DOWN * 0.5, 2)
		var toque: Dictionary = v.get_world_3d().direct_space_state.intersect_ray(raio)
		pior = maxf(pior, absf(toque.position.y - m.y) if toque else 1.0)
	return pior

func bloco_de(v, p: Vector3) -> Vector2i:
	var r = v.relevo
	return Vector2i(floori((p.x - r.inicio) / r.passo), floori((p.z - r.inicio) / r.passo)) / v.paisagem.BLOCO

func testar_chao(v) -> void:
	var pior := 0.0
	for p in [Vector3(-60, 0, 40), Vector3(70, 0, -50), Vector3(-90, 0, -80), Vector3(20, 0, 90)]:
		pior = maxf(pior, pior_no_bloco(v, bloco_de(v, p)))
	conferir(pior < 0.02, "O chão desenhado é o da colisão (pior %.3f m)" % pior)
	# Aplainar numa ladeira refaz os blocos dos dois lados.
	var lugar = null
	for x in range(-100, 100, 8):
		for z in range(-100, 100, 8):
			var a = v.solo_em(Vector3(x, 0, z))
			var b = v.solo_em(Vector3(x + 5, 0, z))
			if lugar == null and a != null and b != null and a.y > 4 and absf(a.y - b.y) > 1.0 and not v.construcao.na_praca(Vector2(x, z), 6.0):
				lugar = a
	v.relevo.aplainar({centro = Vector2(lugar.x, lugar.z), giro = 0.3, meio = 4.0, altura = lugar.y, medio = false})
	await physics_frame
	await physics_frame
	var plano: float = v.solo_em(lugar + Vector3(2, 0, 1)).y
	pior = pior_no_bloco(v, bloco_de(v, lugar))
	var r = v.relevo
	var c := Vector2i(roundi((lugar.x - r.inicio) / r.passo), roundi((lugar.z - r.inicio) / r.passo))
	conferir(absf(plano - lugar.y) < 0.02 and pior < 0.02 and absf(v.paisagem.alturas.get_pixelv(c).r - lugar.y) < 0.02, "Aplainar muda junto o desenho, a colisão e a altura da grama (pior %.3f m)" % pior)

func testar_copas() -> void:
	var ok := true
	var Copas := preload("res://copas.gd")
	for especie in Copas.ESPECIES:
		var cena: Node = load("res://modelos/%s.glb" % especie).instantiate()
		var partes := cena.find_children("*", "MeshInstance3D", true, false)
		var malha: ArrayMesh = partes[0].mesh
		var dados := malha.surface_get_arrays(0)
		var cores: PackedColorArray = dados[Mesh.ARRAY_COLOR]
		# Uma peça só (o lote do cenário depende disso). Alfa 0 é tronco, 1 é folha.
		ok = ok and partes.size() == 1 and malha.get_surface_count() == 1 and malha.surface_get_material(0) is ShaderMaterial \
			and Array(cores).any(func(cor): return cor.a < 0.5) and Array(cores).any(func(cor): return cor.a > 0.5) and absf(malha.get_aabb().position.y) < 0.4
		# A versão de longe: menos de um terço dos triângulos, com pontos dela, dentro da mesma caixa.
		var niveis: Array = RenderingServer.mesh_get_surface(malha.get_rid(), 0).get("lods", [])
		ok = ok and niveis.size() == 1 and malha.has_meta("longe") and Copas.tufos[especie].size() >= 6
		if ok:
			var longe: Mesh = malha.get_meta("longe")
			ok = longe.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() * 3 < dados[Mesh.ARRAY_INDEX].size() and malha.get_aabb().grow(0.05).encloses(longe.get_aabb())
		cena.free()
	conferir(ok and not Copas.falta(), "As quatro árvores são uma peça só, com tronco, copa e a versão de longe")

# As plantas do GPTÉCO: textura, a mesma máscara da grama e nada mais pesado que as flores e moitas de antes (3.300 e 1.050 por setor).
func testar_plantas(v) -> void:
	var P = v.paisagem
	var ok := true
	for k in 3:
		for caso in [["flor%d" % k, 3600, P.material_flor], ["moita%d" % k, 1050, P.material_moita]]:
			var mm: MultiMesh = P.canteiros[caso[0]]
			ok = ok and mm.instance_count * mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3 <= caso[1] and mm.mesh.surface_get_material(0) == caso[2]
	for m in [P.material_flor, P.material_moita]:
		ok = ok and m.get_shader_parameter("textura") is ImageTexture and m.get_shader_parameter("mascara") == P.textura_mascara
	conferir(ok, "Flores e moitas com a textura, a máscara da grama e o peso de antes")

func testar_predio(v) -> void:
	var c = v.construcao
	c.selecionar("Casa")
	for x in range(-60, 61, 6):
		for z in range(-60, 61, 6):
			c.atualizar(v.solo_em(Vector3(x, 0, z)))
			var centro := Vector2(c.molde.global_position.x, c.molde.global_position.z)
			if c.valido and v.paisagem.tem_grama(centro):
				c.confirmar()
				c.cancelar()
				conferir(not v.paisagem.tem_grama(centro) and v.paisagem.tem_grama(centro + Vector2(9, 9)), "A casa tira a grama do lote e só dali")
				return
	c.cancelar()
	conferir(false, "Achar lugar para a casa")

# Onde a obra saiu fica pelado até chover: a flor da chuva aparece e a grama volta em volta dela.
func testar_chuva_no_pelado(v) -> void:
	var q := Vector2(-40, 60)
	for k in 60:
		q = Vector2(-60 + k * 2, 60)
		if v.milagres.lugar_de_flor(Vector3(q.x, 0, q.y)):
			break
	v.paisagem.proibir_lote(Rect2(q - Vector2.ONE * 3, Vector2.ONE * 6))
	var pelado: bool = not v.paisagem.tem_grama(q)
	var canteiro: Node3D = v.milagres.canteiro_de(v.solo_em(Vector3(q.x, 0, q.y)))
	canteiro.get_meta("tufos").append({p = v.solo_em(Vector3(q.x, 0, q.y)), flor = true, cor = 0, altura = 1.0, giro = 0.0})
	v.milagres.desenhar_canteiro(canteiro)
	conferir(pelado and v.paisagem.tem_grama(q) and not v.paisagem.tem_grama(q + Vector2(2, 0)), "A chuva faz a grama voltar no terreno pelado, só em volta da flor")

func testar_estrada_salva(v) -> void:
	var c = v.construcao
	c.selecionar("Estrada")
	var obra = null
	for k in 40:
		var u: int = [30, -30, 45, -45][k % 4]
		c.inicio = c.cidade(u, k / 4 * 8 - 40)
		c.fim = c.cidade(u + signi(u) * 31, k / 4 * 8 - 40)
		c.trilha = PackedVector2Array([c.inicio, c.fim])
		if obra == null and c.desenhar_faixa() and c.superficies.size() >= 6 and not c.superficies.has(-1):
			c.instalar()
			obra = c.obras.back()
	c.cancelar()
	if obra == null:
		conferir(false, "Achar lugar para a estrada")
		return
	var a: Vector2 = obra.trilha[0]
	var b: Vector2 = obra.trilha[-1]
	var lado := (b - a).normalized().orthogonal() * 5.0
	# Longe das pontas, para não cair numa rua do mapa.
	var na_faixa: Array = range(3, 9).map(func(k): return a.lerp(b, k / 10.0))
	conferir(na_faixa.all(func(p): return not v.paisagem.tem_grama(p)) and na_faixa.any(func(p): return v.paisagem.tem_grama(p + lado)), "A estrada confirmada tira a grama da faixa, não a do lado")
	var caminho := "user://teste-paisagem.save"
	var gravou: bool = Arquivo.gravar(caminho, Arquivo.capturar(v))
	var lido := Arquivo.ler(caminho)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	v.queue_free()
	var w = await ilha()
	var antes: bool = na_faixa.all(func(p): return w.paisagem.tem_grama(p))
	Pronta.restaurar(w, lido)
	conferir(gravou and antes and na_faixa.all(func(p): return not w.paisagem.tem_grama(p)), "Carregar o save tira a grama da faixa de novo")
