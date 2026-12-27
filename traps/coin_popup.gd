extends Node2D
## A coin and the gold gained, floats up and fades.

const RISE := 56.0


func show_gold(amount: int) -> void:
	$Label.text = "+%d" % amount
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - RISE, 1.2)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.5).set_delay(0.7)
	tween.tween_callback(queue_free)
