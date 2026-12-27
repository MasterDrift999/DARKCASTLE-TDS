extends Button
## 2x speed while pressed in.

@export var fast_speed: int = 2


func _ready() -> void:
	toggled.connect(set_fast)
	set_fast(false)


# The menu runs at normal speed.
func _exit_tree() -> void:
	set_fast(false)


func set_fast(is_fast: bool) -> void:
	var game_speed := fast_speed if is_fast else 1
	Engine.time_scale = game_speed
	# Raise the physics rate too, so traps behave the same at 2x.
	Engine.physics_ticks_per_second = 60 * game_speed
	get_tree().call_group("sounds", "set_speed", game_speed)
	get_tree().call_group("clicks", "set_pitch_scale", game_speed)
	queue_redraw()


func _draw() -> void:
	var color := Color(1, 0.6, 0.25) if button_pressed else Color(0.98, 0.91, 0.74)
	var middle := size / 2.0
	for left: float in [-18.0, 0.0]:
		for i in 6:
			draw_rect(Rect2(middle + Vector2(left + i * 3, -18 + i * 3), Vector2(3, 36 - i * 6)), color)
