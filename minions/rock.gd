extends Sprite2D

@export var speed: float = 600.0

var target: Node2D
var damage: int = 0


func _process(delta: float) -> void:
	if not is_instance_valid(target):
		queue_free()
		return

	global_position = global_position.move_toward(target.global_position, speed * delta)
	if global_position == target.global_position:
		target.take_damage(damage)
		queue_free()
