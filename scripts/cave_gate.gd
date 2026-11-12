extends StaticBody2D
class_name CaveGate

@onready var _collision: CollisionShape2D = $Colision
@onready var _art: Node2D = $Piedras

var is_open := false

func open() -> void:
	if is_open:
		return
	is_open = true
	_collision.set_deferred("disabled", true)
	_art.visible = false

