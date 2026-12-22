extends Area2D
## Slows enemies walking through it.

const Balance := preload("res://balance.gd")

@export var balance_id: String:
	set(value):
		balance_id = value
		Balance.apply(self, "defences", value)

# Set from balance.json.
var slow_multiplier: float  # 0.5 = half speed
var slow_time: float  # Seconds the slow lasts after leaving.
var area_size: float


func _ready() -> void:
	$CollisionShape2D.shape.size = Vector2(area_size, area_size)


func _physics_process(_delta: float) -> void:
	for area in get_overlapping_areas():
		area.owner.slow_down(slow_multiplier, slow_time)
