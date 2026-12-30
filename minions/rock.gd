extends Sprite2D
## Flies to its target and hits it.

signal hit(enemy: Node2D)

var target: Node2D
var speed: float
var damage: float
var is_magic: bool = false
var stun_time: float
var boss_stun_rest: float


func _process(delta: float) -> void:
	# The target may have died in flight.
	if not is_instance_valid(target):
		queue_free()
		return

	global_position = global_position.move_toward(target.global_position, speed * delta)
	if global_position == target.global_position:
		get_tree().call_group("sounds", "play", "Goblin")
		target.take_damage(damage, is_magic)
		if stun_time > 0.0:
			target.stun(stun_time, boss_stun_rest)
		hit.emit(target)
		queue_free()
