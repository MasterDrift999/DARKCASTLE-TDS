extends Control
## Sound button with a volume slider. The volume is saved.

const SETTINGS_FILE := "user://settings.cfg"

## First-launch volume, 0 to 100.
@export var first_volume: float = 30.0

@onready var button: Button = $Button
@onready var panel: Control = $Panel
@onready var slider: HSlider = $Panel/Slider


func _ready() -> void:
	var settings := ConfigFile.new()
	settings.load(SETTINGS_FILE)  # No file yet on first launch.
	slider.value = settings.get_value("sound", "volume", first_volume)
	set_game_volume(slider.value)
	slider.value_changed.connect(_on_slider_changed)
	button.pressed.connect(func(): panel.visible = not panel.visible)
	button.draw.connect(_draw_icon)


func _on_slider_changed(value: float) -> void:
	set_game_volume(value)
	button.queue_redraw()

	var settings := ConfigFile.new()
	settings.load(SETTINGS_FILE)
	settings.set_value("sound", "volume", value)
	settings.save(SETTINGS_FILE)


func set_game_volume(value: float) -> void:
	AudioServer.set_bus_volume_linear(0, value / 100.0)


# Speaker icon: waves show the volume, a cross means muted.
func _draw_icon() -> void:
	var cream := Color(0.98, 0.91, 0.74)
	_block(3, 6, 2, 4, cream)
	_block(5, 5, 1, 6, cream)
	_block(6, 4, 1, 8, cream)
	_block(7, 3, 1, 10, cream)
	if slider.value == 0.0:
		for i in 4:
			_block(9 + i, 6 + i, 1, 1, Color(1, 0.6, 0.4))
			_block(12 - i, 6 + i, 1, 1, Color(1, 0.6, 0.4))
		return
	_block(9, 6, 1, 4, cream)
	if slider.value > 50.0:
		_block(11, 4, 1, 1, cream)
		_block(12, 5, 1, 6, cream)
		_block(11, 11, 1, 1, cream)


func _block(x: int, y: int, width: int, height: int, color: Color) -> void:
	var pixel := 2.0
	var corner := (button.size - Vector2(16, 16) * pixel) / 2.0
	button.draw_rect(Rect2(corner + Vector2(x, y) * pixel, Vector2(width, height) * pixel), color)
