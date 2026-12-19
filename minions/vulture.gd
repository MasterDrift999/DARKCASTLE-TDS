extends Node2D

const EGG := preload("res://minions/egg.tscn")

@export var damage: int = 10

@export var cooldown: float = 0.35

@export var flight_radius: float = 440.0

@export var splash_radius: float = 90.0

@export var fly_speed: float = 400.0

const HEIGHT := Vector2(0, -48)

var time_until_ready: float = 0.0
var flap_time: float = 0.0
var angle: float = 0.0
var center: Vector2
var ground_spot: Vector2

@onready var bird: Sprite2D = $Bird


func _ready() -> void:
	center = get_parent().path_center()
	angle = (global_position - center).angle()
	ground_spot = global_position


func _process(delta: float) -> void:
	flap_time += delta
	bird.frame = int(flap_time * 6.0) % 2

	angle += fly_speed / flight_radius * delta
	var circle_spot := center + Vector2.from_angle(angle) * flight_radius
	var old_x := ground_spot.x
	ground_spot = ground_spot.move_toward(circle_spot, fly_speed * 2.0 * delta)
	bird.global_position = ground_spot + HEIGHT
	bird.flip_h = ground_spot.x < old_x

	time_until_ready = maxf(time_until_ready - delta, 0.0)
	var enemies_around := get_tree().get_first_node_in_group("enemies") != null
	if time_until_ready == 0.0 and enemies_around and get_parent().is_path_at(ground_spot):
		time_until_ready = cooldown
		drop_egg()


func drop_egg() -> void:
	var egg := EGG.instantiate()
	egg.position = get_parent().to_local(bird.global_position)
	egg.landing_spot = ground_spot
	egg.damage = damage
	egg.splash_radius = splash_radius
	get_parent().add_child(egg)


func threatens(spot: Vector2) -> bool:
	return absf(spot.distance_to(center) - flight_radius) <= splash_radius
