extends Button

const STAR: Array[String] = [
	"......#......",
	"......#......",
	".....###.....",
	".....###.....",
	"#############",
	".###########.",
	"...#######...",
	"...#######...",
	"..#########..",
	"..####.####..",
	".###.....###.",
	".#.........#.",
]


func _ready() -> void:
	pressed.connect($"../CheatMenu".open)


func _draw() -> void:
	var pixel := 2.0
	var corner := ((size - Vector2(13, 12) * pixel) / 2.0).round()
	for y in STAR.size():
		for x in STAR[y].length():
			if STAR[y][x] == "#":
				draw_rect(Rect2(corner + Vector2(x, y) * pixel, Vector2(pixel, pixel)), Color(0.98, 0.91, 0.74))
