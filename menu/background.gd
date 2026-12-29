extends Node2D
## Main menu scene: Henry's army on the left, the monsters on the right.

const Levels := preload("res://maps/levels.gd")
const BROKEN_HENRY := 10

const BOB_TIME := 0.9
const FLAP_TIME := 0.5
const FLY_HEIGHT := 14.0

var time: float = 0.0

@onready var fighters: Array[Node] = $Heroes.get_children() + $Monsters.get_children()
@onready var vultures: Array[Node] = $Vultures.get_children()


# Henry looks like he did in the highest level beaten.
func _ready() -> void:
	var beaten := Levels.load_beaten()
	$Heroes/Henry.frame = BROKEN_HENRY if beaten == Levels.COUNT else maxi(beaten, 1) - 1


func _process(delta: float) -> void:
	time += delta
	for i in fighters.size():
		# Everyone bobs one pixel, but not at the same moment.
		var step := fposmod(time / BOB_TIME + i * 0.37, 1.0)
		fighters[i].offset.y = -1.0 if step < 0.5 else 0.0
	for i in vultures.size():
		vultures[i].frame = int(time / FLAP_TIME + i * 0.5) % 2
		vultures[i].offset.y = sin(time * 1.5 + i * 2.0) * FLY_HEIGHT / vultures[i].scale.y
