extends Button
## Puts the next sky behind the menu, also on every launch.
## The button is a cheat; its window shows the next sky.

const Levels := preload("res://maps/levels.gd")
const Skies := preload("res://sky/sky.gd")

const PIXEL := 2.0
const FRAME := preload("res://sky/window.png")
## The glass in window.png, and the piece of sky behind it.
const GLASS := Rect2(4, 4, 16, 22)
const VIEW := Vector2(232, 96)

@export var sky: Node2D

static var has_launched: bool = false

var preview: Array[Texture2D] = []


func _ready() -> void:
	var saved: String = Levels.read("game", "menu_sky", "")
	if saved in Skies.PICTURES:
		sky.picture = saved
		if not has_launched:
			sky.picture = next_sky()
	has_launched = true
	Levels.save("menu_sky", sky.picture)
	pressed.connect(switch_sky)
	preview = Skies.layers_of(next_sky())


func is_wanted() -> bool:
	return Levels.read("game", "sky_button", false) and not sky.picture_layers.is_empty()


func switch_sky() -> void:
	sky.picture = next_sky()
	Levels.save("menu_sky", sky.picture)
	preview = Skies.layers_of(next_sky())
	queue_redraw()


func next_sky() -> String:
	var names := Skies.PICTURES.keys()
	return names[(names.find(sky.picture) + 1) % names.size()]


func _draw() -> void:
	var corner := ((size - FRAME.get_size() * PIXEL) / 2.0).floor()
	var glass := Rect2(corner + GLASS.position * PIXEL, GLASS.size * PIXEL)
	for texture in preview:
		draw_texture_rect_region(texture, glass, Rect2(VIEW, GLASS.size))
	draw_texture_rect(FRAME, Rect2(corner, FRAME.get_size() * PIXEL), false)
