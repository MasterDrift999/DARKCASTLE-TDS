extends Node2D
## Circles its nest or the middle of the map and drops eggs over paths.
## Only the Bird node moves; the nest stays put.

const EGG := preload("res://minions/egg.tscn")

const Balance := preload("res://balance.gd")

@export var balance_id: String:
	set(value):
		balance_id = value
		Balance.apply(self, "defences", value)

# Set from balance.json.
var damage: float
var damage_type: String
var cooldown: float
var flight_radius: float
var nest_flight_radius: float
var fly_speed: float
var splash_radius: float
var shot_speed: float

const HEIGHT := Vector2(0, -48)

var time_until_ready: float = 0.0
var flap_time: float = 0.0
var angle: float = 0.0
var around_nest: bool = true
var center: Vector2
var circle_radius: float
var ground_spot: Vector2

@onready var bird: Sprite2D = $Bird


func _ready() -> void:
	ground_spot = global_position
	fly_around_nest(true)


func fly_around_nest(is_around_nest: bool) -> void:
	around_nest = is_around_nest
	center = global_position if around_nest else get_parent().path_center()
	circle_radius = nest_flight_radius if around_nest else flight_radius
	# Join the circle at the closest point.
	angle = (ground_spot - center).angle()


func _process(delta: float) -> void:
	flap_time += delta
	bird.frame = int(flap_time * 6.0) % 2

	# Can fly faster than its circle speed to catch up after leaving the nest.
	angle += fly_speed / circle_radius * delta
	var circle_spot := center + Vector2.from_angle(angle) * circle_radius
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
	egg.is_magic = damage_type == "magic"
	egg.speed = shot_speed
	egg.splash_radius = splash_radius
	get_parent().add_child(egg)


## Used by the hero's route check.
func threatens(spot: Vector2) -> bool:
	return absf(spot.distance_to(center) - circle_radius) <= splash_radius
