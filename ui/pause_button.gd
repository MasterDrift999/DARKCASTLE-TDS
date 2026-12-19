extends Button

@onready var pause_screen: Control = $"../PauseScreen"


func _ready() -> void:
	pressed.connect(_on_pressed)


func _on_pressed() -> void:
	get_tree().paused = not get_tree().paused
	pause_screen.visible = get_tree().paused
	queue_redraw()


func _draw() -> void:
	var cream := Color(0.98, 0.91, 0.74)
	var middle := size / 2.0
	if get_tree().paused:
		for i in 6:
			draw_rect(Rect2(middle + Vector2(-6 + i * 2, -12 + i * 2), Vector2(2, 24 - i * 4)), cream)
	else:
		draw_rect(Rect2(middle + Vector2(-8, -10), Vector2(6, 20)), cream)
		draw_rect(Rect2(middle + Vector2(2, -10), Vector2(6, 20)), cream)
