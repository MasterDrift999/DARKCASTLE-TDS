extends Node2D

const EGG := preload("res://minions/egg.tscn")

@export var damage: int = 6

@export var cooldown: float = 1.6

@export var reach: float = 280.0

@export var splash_radius: float = 60.0

@export var fly_speed: float = 320.0

const HEIGHT := Vector2(0, -48)

var time_until_ready: float = 0.0
var circle_angle: float = 0.0
var flap_time: float = 0.0

@onready var bird: Sprite2D = $Bird


func _process(delta: float) -> void:
	time_until_ready = maxf(time_until_ready - delta, 0.0)

	flap_time += delta
	bird.frame = int(flap_time * 6.0) % 2

	var target := find_target()
	if target == null:
		circle_angle += delta * 2.0
		fly_towards(global_position + Vector2.from_angle(circle_angle) * 70.0 + HEIGHT, delta)
		return

	var above_target := target.global_position + HEIGHT
	fly_towards(above_target, delta)
	if time_until_ready == 0.0 and bird.global_position.distance_to(above_target) < 10.0:
		time_until_ready = cooldown
		drop_egg(target.global_position)


func fly_towards(spot: Vector2, delta: float) -> void:
	var old_x := bird.global_position.x
	bird.global_position = bird.global_position.move_toward(spot, fly_speed * delta)
	if absf(bird.global_position.x - old_x) > 0.5:
		bird.flip_h = bird.global_position.x < old_x


func find_target() -> Node2D:
	var best: Node2D = null
	for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
		if enemy.global_position.distance_to(global_position) > reach:
			continue
		if best == null or enemy.progress_ratio > best.progress_ratio:
			best = enemy
	return best


func drop_egg(spot: Vector2) -> void:
	var egg := EGG.instantiate()
	egg.position = get_parent().to_local(bird.global_position)
	egg.landing_spot = spot
	egg.damage = damage
	egg.splash_radius = splash_radius
	get_parent().add_child(egg)
