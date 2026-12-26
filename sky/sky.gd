@tool
extends Node2D
## Sky behind the tower levels. Each level sets its own look in the Inspector.

## Covers a 32:9 screen, with the room in the middle.
const AREA := Rect2(-1216, -320, 4736, 1984)
## The part a 16:9 screen shows. The bands are spread over this.
const ROOM_HEIGHT := 1296.0
const PIXEL := 4.0
const STARS_BOTTOM := 900.0
const CLOUDS_TOP := 160.0
const TREETOPS_TOP := 560.0

## Higher floors look further down on the trees. In pixels, 64 is one tile.
@export_range(0, 1600, 16) var height: float = 0.0:
	set(value):
		height = value
		refresh()

@export_group("Layers")
@export var show_bands: bool = true:
	set(value):
		show_bands = value
		refresh()
@export var show_stars: bool = true:
	set(value):
		show_stars = value
		refresh()
@export var show_clouds: bool = true:
	set(value):
		show_clouds = value
		refresh()
## Pixels per second to the right.
@export_range(0, 200, 1) var cloud_speed: float = 0.0
@export var show_treetops: bool = true:
	set(value):
		show_treetops = value
		refresh()

@export_group("Colours")
## From top to bottom, any number of them.
@export var bands: PackedColorArray = []:
	set(value):
		bands = value
		refresh()
@export var stars_tint: Color = Color.WHITE:
	set(value):
		stars_tint = value
		refresh()
@export var clouds_tint: Color = Color.WHITE:
	set(value):
		clouds_tint = value
		refresh()
@export var treetops_tint: Color = Color.WHITE:
	set(value):
		treetops_tint = value
		refresh()

var cloud_shift: float = 0.0

@onready var stars: Sprite2D = $Stars
@onready var clouds: Sprite2D = $Clouds
@onready var treetops: Sprite2D = $Treetops
@onready var forest: Sprite2D = $Forest


func _ready() -> void:
	refresh()
	set_process(cloud_speed > 0.0 and not Engine.is_editor_hint())


func _process(delta: float) -> void:
	# One picture extra on the left, so the row can start over unnoticed.
	var width := clouds.texture.get_width() * PIXEL
	cloud_shift = fposmod(cloud_shift + cloud_speed * delta, width)
	clouds.position.x = AREA.position.x - width + cloud_shift
	clouds.region_rect.size.x = (AREA.size.x + width) / PIXEL


func refresh() -> void:
	if not is_node_ready():
		return
	stars.visible = show_stars
	stars.modulate = stars_tint
	repeat(stars, AREA.position.y, STARS_BOTTOM - AREA.position.y)
	clouds.visible = show_clouds
	clouds.modulate = clouds_tint
	# Clouds are further away, so they move less.
	repeat(clouds, CLOUDS_TOP + height / 2.0)
	treetops.visible = show_treetops
	treetops.modulate = treetops_tint
	repeat(treetops, TREETOPS_TOP + height)
	# More trees, down to the bottom of the screen.
	forest.visible = show_treetops
	forest.modulate = treetops_tint
	var forest_top := treetops.position.y + treetops.texture.get_height() * PIXEL
	repeat(forest, forest_top, maxf(AREA.end.y - forest_top, PIXEL))
	queue_redraw()


## Repeats the picture over the whole width, and downwards when it's taller.
func repeat(layer: Sprite2D, top: float, tall: float = 0.0) -> void:
	if tall == 0.0:
		tall = layer.texture.get_height() * PIXEL
	layer.position = Vector2(AREA.position.x, top)
	layer.region_rect = Rect2(0, 0, AREA.size.x / PIXEL, tall / PIXEL)


func _draw() -> void:
	if not show_bands or bands.is_empty():
		return
	draw_rect(AREA, bands[0])
	for i in range(1, bands.size()):
		var top := ROOM_HEIGHT * i / bands.size()
		draw_rect(Rect2(AREA.position.x, top, AREA.size.x, AREA.end.y - top), bands[i])
