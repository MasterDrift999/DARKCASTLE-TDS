extends Sprite2D
## Flies to its target and hits it.

var target: Node2D
var speed: float
var damage: float
var is_magic: bool = false


func _process(delta: float) -> void:
	# The target may have died in flight.
	if not is_instance_valid(target):
		queue_free()
		return

	global_position = global_position.move_toward(target.global_position, speed * delta)
	if global_position == target.global_position:
		target.take_damage(damage, is_magic)
		queue_free()
