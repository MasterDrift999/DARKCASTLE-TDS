extends Node2D
## Bobbing arrow over a door. Orange when Henry is heading there.

const SHAPE: Array[String] = [
	"...#####...",
	"...#ooo#...",
	"...#ooo#...",
	"...#ooo#...",
	"####ooo####",
	"#ooooooooo#",
	".#ooooooo#.",
	"..#ooooo#..",
	"...#ooo#...",
	"....#o#....",
	".....#.....",
]
const OUTLINE := Color(0.09, 0.08, 0.1)
const GOLD := Color(1, 0.86, 0.42)
const ORANGE := Color(1, 0.45, 0.15)

var color := GOLD
var time: float = 0.0

@onready var top: float = position.y


func point(is_next: bool, is_hero: bool) -> void:
	visible = is_next or is_hero
	var new_color := ORANGE if is_hero else GOLD
	if new_color != color:
		color = new_color
		queue_redraw()


func _process(delta: float) -> void:
	time += delta
	position.y = top + roundf(sin(time * 5.0) * 2.0)


func _draw() -> void:
	for y in SHAPE.size():
		for x in SHAPE[y].length():
			if SHAPE[y][x] != ".":
				draw_rect(Rect2(x - 5.5, y - 5.5, 1, 1), OUTLINE if SHAPE[y][x] == "#" else color)
