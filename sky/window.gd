@tool
extends Node2D
## A window in the back wall. Shows a piece of the level's sky.

const PIXEL := 4.0
## The opening in window.png, in the game's pixels.
const GLASS := Rect2(-32, -44, 64, 88)
const TREES_TOP := 28.0
## Where the piece starts in the sky picture, low enough to see clouds.
const PICTURE_TOP := 96.0

## The Sky node of the level.
@export var sky: Node2D

@onready var glass: Control = $Glass


func _ready() -> void:
	glass.draw.connect(_draw_view)
	if sky != null:
		sky.draw.connect(glass.queue_redraw)


func _draw_view() -> void:
	if sky == null or not sky.is_node_ready():
		return
	var size := GLASS.size
	if not sky.picture_layers.is_empty():
		draw_picture()
		return
	if sky.show_bands:
		for i in sky.bands.size():
			var top: float = size.y * i / sky.bands.size()
			glass.draw_rect(Rect2(0, top, size.x, size.y - top), sky.bands[i])
	if sky.show_stars:
		draw_layer(sky.stars, 0.0, size.y * 0.7)
	if sky.show_treetops:
		var top: float = TREES_TOP + sky.height / 20.0
		draw_layer(sky.treetops, top)
		draw_layer(sky.forest, top + sky.treetops.texture.get_height() * PIXEL)


func draw_picture() -> void:
	for i in sky.picture_layers.size():
		if not sky.is_moon(i):
			var left := roundf((position.x - sky.drifted[i]) / PIXEL)
			glass.draw_texture_rect_region(sky.picture_layers[i].texture, Rect2(Vector2.ZERO, GLASS.size), Rect2(Vector2(left, PICTURE_TOP), GLASS.size / PIXEL))


## Every window shows another part of the picture.
func draw_layer(layer: Sprite2D, top: float, tall: float = 0.0) -> void:
	if tall == 0.0:
		tall = layer.texture.get_height() * PIXEL
	var part := Rect2(roundf(position.x / PIXEL), 0, GLASS.size.x / PIXEL, tall / PIXEL)
	glass.draw_texture_rect_region(layer.texture, Rect2(0, snappedf(top, PIXEL), GLASS.size.x, tall), part, layer.modulate)
