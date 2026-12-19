extends Area2D

@export var slow_multiplier: float = 0.5

@export var slow_time: float = 1.0


func _physics_process(_delta: float) -> void:
	for area in get_overlapping_areas():
		area.owner.slow_down(slow_multiplier, slow_time)
