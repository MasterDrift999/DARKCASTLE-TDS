extends "res://minions/goblin.gd"
## Targets like a goblin, but throws an orb that bursts on landing.

const ORB := preload("res://minions/orb.tscn")

# Set from balance.json, plus everything the goblin has.
var splash_radius: float
var sees_camo: bool


func _ready() -> void:
	super()
	if sees_camo:
		collision_mask = 2 + 4  # Normal and camo layers.


func attack(target: Node2D) -> void:
	sprite.flip_h = target.global_position.x < global_position.x
	var orb := ORB.instantiate()
	orb.position = position
	orb.target = target
	orb.landing_spot = target.global_position
	orb.damage = damage
	orb.is_magic = damage_type == "magic"
	orb.speed = shot_speed
	orb.splash_radius = splash_radius
	get_parent().add_child(orb)
