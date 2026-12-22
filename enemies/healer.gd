extends "res://enemies/enemy.gd"
## Heals nearby enemies, itself included, but not other healers.

const SPLASH := preload("res://minions/splash.gd")

# Set from balance.json.
var heal_amount: float
var heal_time: float
var heal_radius: float

var time_until_heal: float = 0.0  # Heals as soon as it spawns.


func _ready() -> void:
	super()


func _physics_process(delta: float) -> void:
	time_until_heal -= delta
	if time_until_heal <= 0.0:
		time_until_heal += heal_time
		heal_everyone_nearby()


func heal_everyone_nearby() -> void:
	for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
		if enemy != self and "heal_amount" in enemy:
			continue  # Healers don't heal each other.
		if enemy.global_position.distance_to(global_position) <= heal_radius:
			enemy.heal(heal_amount)

	var ring := SPLASH.new()
	ring.radius = heal_radius
	ring.color = Color(0.4, 1.0, 0.45)
	add_child(ring)
