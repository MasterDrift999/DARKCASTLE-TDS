extends TextureButton
## The coin next to the gold, spins when you click it.

const FRONT := preload("res://ui/coin.png")
const SPIN := preload("res://ui/coin_spin.png")
const FRAMES: Array[int] = [1, 2, 1, 0, 1, 2, 1, 0]
const FRAME_TIME := 0.07

var step: int = FRAMES.size()
var time_left: float = 0.0
var picture := AtlasTexture.new()


func _ready() -> void:
	picture.atlas = SPIN
	picture.region = Rect2(0, 0, 10, 10)
	pressed.connect(spin)
	set_process(false)


func spin() -> void:
	step = 0
	time_left = FRAME_TIME
	show_frame()
	set_process(true)


func _process(delta: float) -> void:
	time_left -= delta
	if time_left > 0.0:
		return
	time_left = FRAME_TIME
	step += 1
	if step < FRAMES.size():
		show_frame()
	else:
		texture_normal = FRONT
		set_process(false)


func show_frame() -> void:
	picture.region.position.x = FRAMES[step] * 10
	texture_normal = picture
