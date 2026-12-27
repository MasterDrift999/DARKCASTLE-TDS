extends Node2D
## Arrows that run along every path to its door, until the first wave starts.

const SHAPE: Array[String] = [
	"####....",
	"#ooo#...",
	".#ooo#..",
	"..#ooo#.",
	"...#ooo#",
	"..#ooo#.",
	".#ooo#..",
	"#ooo#...",
	"####....",
]
const PURPLE := Color(0.67, 0.31, 0.95)
const PIXEL := 4.0

const SPEED := 400.0
const PER_GROUP := 3
const ARROW_GAP := 44.0
const GROUP_GAP := 1200.0
const DOOR_SIZE := 80.0

var distance: float = 0.0

@onready var game: Node2D = $".."


func _process(delta: float) -> void:
	visible = game.wave == 0
	if visible:
		distance += SPEED * delta
		queue_redraw()


func _draw() -> void:
	for route: Path2D in game.routes.get_children():
		var length := route.curve.get_baked_length() - DOOR_SIZE
		var front := distance
		while front > 0.0:
			for i in PER_GROUP:
				var spot := front - i * ARROW_GAP
				if spot > 0.0 and spot < length:
					draw_arrow(route, spot)
			front -= GROUP_GAP


func draw_arrow(route: Path2D, spot: float) -> void:
	var here := route.to_global(route.curve.sample_baked(spot))
	var next := route.to_global(route.curve.sample_baked(spot + 8.0))
	var angle := snappedf((next - here).angle(), PI / 2.0)
	draw_set_transform(to_local(here).round(), angle, Vector2.ONE * PIXEL)
	for y in SHAPE.size():
		for x in SHAPE[y].length():
			if SHAPE[y][x] != ".":
				draw_rect(Rect2(x - 4, y - 4.5, 1, 1), Color.BLACK if SHAPE[y][x] == "#" else PURPLE)
