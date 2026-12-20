extends Area2D

const Balance := preload("res://balance.gd")

@export var balance_id: String:
	set(value):
		balance_id = value
		Balance.apply(self, "defences", value)

var slow_multiplier: float
var slow_time: float
var area_size: float


func _ready() -> void:
	$CollisionShape2D.shape.size = Vector2(area_size, area_size)


func _physics_process(_delta: float) -> void:
	for area in get_overlapping_areas():
		area.owner.slow_down(slow_multiplier, slow_time)
