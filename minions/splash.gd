extends Node2D
## Burst ring effect for orbs and eggs.

var radius: float = 50.0
var color: Color = Color.WHITE
var growth: float = 0.0


func _process(delta: float) -> void:
	growth += delta * 4.0
	if growth >= 1.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var size := radius * minf(growth, 1.0)
	var fade := 1.0 - minf(growth, 1.0)
	draw_circle(Vector2.ZERO, size, Color(color, 0.4 * fade))
	draw_arc(Vector2.ZERO, size, 0.0, TAU, 48, Color(color, fade), 5.0)
