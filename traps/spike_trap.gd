extends Area2D

const Balance := preload("res://balance.gd")

@export var balance_id: String:
	set(value):
		balance_id = value
		Balance.apply(self, "defences", value)

var damage: float
var damage_type: String
var cooldown: float
var area_size: float

@export var spikes_up_time: float = 0.2

var time_until_ready: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	$CollisionShape2D.shape.size = Vector2(area_size, area_size)


func _physics_process(delta: float) -> void:
	time_until_ready -= delta

	if time_until_ready <= cooldown - spikes_up_time:
		sprite.frame = 0

	if time_until_ready <= 0.0:
		if someone_sets_it_off():
			stab()
		else:
			time_until_ready = 0.0


func someone_sets_it_off() -> bool:
	return get_overlapping_areas().any(func(area): return not area.owner.is_camo)


func stab() -> void:
	time_until_ready += cooldown
	sprite.frame = 1
	for area in get_overlapping_areas():
		area.owner.take_damage(damage, damage_type == "magic")
