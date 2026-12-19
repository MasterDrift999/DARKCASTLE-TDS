extends "res://minions/goblin.gd"

const ORB := preload("res://minions/orb.tscn")

@export var splash_radius: float = 110.0

@export var sees_camo: bool = true


func _ready() -> void:
	super()
	if sees_camo:
		collision_mask = 2 + 4


func attack(target: Node2D) -> void:
	sprite.flip_h = target.global_position.x < global_position.x
	var orb := ORB.instantiate()
	orb.position = position
	orb.target = target
	orb.landing_spot = target.global_position
	orb.damage = damage
	orb.splash_radius = splash_radius
	orb.sees_camo = sees_camo
	get_parent().add_child(orb)
