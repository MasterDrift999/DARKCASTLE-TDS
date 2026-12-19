extends "res://enemies/enemy.gd"

const SPLASH := preload("res://minions/splash.gd")

@export var heal_amount: float = 4.0

@export var heal_time: float = 3.0

@export var heal_radius: float = 130.0

var time_until_heal: float = heal_time


func _physics_process(delta: float) -> void:
	time_until_heal -= delta
	if time_until_heal <= 0.0:
		time_until_heal += heal_time
		heal_everyone_nearby()


func heal_everyone_nearby() -> void:
	for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
		if enemy != self and enemy.global_position.distance_to(global_position) <= heal_radius:
			enemy.heal(heal_amount)

	var ring := SPLASH.new()
	ring.radius = heal_radius
	ring.color = Color(0.4, 1.0, 0.45)
	add_child(ring)
