extends RefCounted

# Os dois materiais da estrada de ladrilho (ideia 25, rodada 5): a faixa, com a pedra da praça, e a fileira de pedras
# inteiras da beira. As texturas saem de ferramentas/ladrilho.
const PASTA := "res://modelos/ladrilho/"
const LADO := 8.0

static func faixa() -> ShaderMaterial:
	return material(preload("res://ladrilho.gdshader"), "cor", "relevo")

static func beira() -> ShaderMaterial:
	return material(preload("res://ladrilho_beira.gdshader"), "beira", "beira_relevo")

static func material(sombreador: Shader, cor: String, relevo: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sombreador
	m.set_shader_parameter("pedras", load(PASTA + cor + ".res"))
	m.set_shader_parameter("relevo", load(PASTA + relevo + ".res"))
	m.set_shader_parameter("grao", load("res://modelos/arvore_desejos/tex_pedra.res"))
	return m
