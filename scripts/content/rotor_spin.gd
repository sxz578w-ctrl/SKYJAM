extends Node3D

@export var angular_speed: float = 1.35

func _process(delta: float) -> void:
	rotation.z += angular_speed * delta
