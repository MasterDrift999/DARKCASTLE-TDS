extends PathFollow2D

signal reached_throne

@export var speed: float = 100.0

@onready var sprite: Sprite2D = $Sprite2D


func _process(delta: float) -> void:
	var old_x := position.x
	progress += speed * delta

	if position.x < old_x:
		sprite.flip_h = true
	elif position.x > old_x:
		sprite.flip_h = false

	if progress_ratio >= 1.0:
		reached_throne.emit()
		queue_free()
