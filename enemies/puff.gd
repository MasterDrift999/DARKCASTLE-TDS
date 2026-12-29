extends Node2D
## Little cloud when an enemy dies.

const TIME := 0.35
const BITS := 7

var size: float = 1.0
var age: float = 0.0


func _process(delta: float) -> void:
	age += delta
	if age >= TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var part := minf(age / TIME, 1.0)
	var bit := 4.0 * ceilf((1.0 - part) * 3.0) * size
	for i in BITS:
		var spot := Vector2.from_angle(i * TAU / BITS + 0.4) * (8.0 + 24.0 * part) * size
		spot.y -= 10.0 * part * size
		draw_rect(Rect2(spot - Vector2(bit, bit) / 2.0, Vector2(bit, bit)), Color(0.85, 0.82, 0.78, 1.0 - part * 0.6))
