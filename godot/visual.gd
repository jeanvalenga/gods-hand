extends Node3D

@export var modelo: PackedScene

func _ready() -> void:
	trocar(modelo)

func trocar(novo: PackedScene) -> bool:
	if not novo or not novo.can_instantiate():
		return false
	var arte := novo.instantiate()
	if not arte is Node3D or arte is CollisionObject3D or not arte.find_children("*", "CollisionObject3D", true, false).is_empty():
		arte.free()
		return false
	for anterior in get_children():
		anterior.free()
	modelo = novo
	var construcoes := preload("res://construcoes_modelo.gd")
	if construcoes.florestal and novo.resource_path == "res://modelos/casa.glb":
		arte.free()
		arte = construcoes.criar("casa")
	add_child(arte)
	return true
