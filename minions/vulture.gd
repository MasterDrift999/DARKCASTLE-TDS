extends Node2D
## Circles its nest or the middle of the map and drops eggs over paths.
## Only the Bird node moves; the nest stays put.

const EGG := preload("res://minions/egg.tscn")
const BIG_EGG := preload("res://minions/egg_big.png")
const BIG_NEST := preload("res://minions/nest_big.png")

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

# Set by upgrades. Zero means off.
var wounded_bonus: float
var baby_share: float  # Of his damage.

const BABY_SIZE := 0.6
const HEIGHT := Vector2(0, -48)

var time_until_ready: float = 0.0
var flap_time: float = 0.0
var angle: float = 0.0
var around_nest: bool = true
var has_big_eggs: bool = false
var center: Vector2
var circle_radius: float
var ground_spot: Vector2
var baby: Sprite2D = null
var baby_spot: Vector2
var baby_time_until_ready: float = 0.0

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

	var enemies_around := get_tree().get_first_node_in_group("enemies") != null
	if baby_share > 0.0:
		fly_baby(delta, enemies_around)

	time_until_ready = maxf(time_until_ready - delta, 0.0)
	if time_until_ready == 0.0 and enemies_around and get_parent().is_path_at(ground_spot):
		time_until_ready = cooldown
		drop_egg()


# Stays on the other side of the circle.
func fly_baby(delta: float, enemies_around: bool) -> void:
	if baby == null:
		baby = bird.duplicate()
		baby.scale *= BABY_SIZE
		baby_spot = global_position
		add_child(baby)
	var old_x := baby_spot.x
	var circle_spot := center - Vector2.from_angle(angle) * circle_radius
	baby_spot = baby_spot.move_toward(circle_spot, fly_speed * 2.0 * delta)
	baby.global_position = baby_spot + HEIGHT
	baby.flip_h = baby_spot.x < old_x
	baby.frame = int(flap_time * 9.0) % 2

	baby_time_until_ready = maxf(baby_time_until_ready - delta, 0.0)
	if baby_time_until_ready == 0.0 and enemies_around and get_parent().is_path_at(baby_spot):
		baby_time_until_ready = cooldown
		lay(baby, baby_spot, damage * baby_share)


func use_big_eggs() -> void:
	has_big_eggs = true
	$Nest.texture = BIG_NEST


func drop_egg() -> void:
	lay(bird, ground_spot, damage)


func lay(from: Sprite2D, spot: Vector2, egg_damage: float) -> void:
	var egg := EGG.instantiate()
	if has_big_eggs:
		egg.texture = BIG_EGG
	egg.position = get_parent().to_local(from.global_position)
	egg.scale *= from.scale / bird.scale
	egg.landing_spot = spot
	egg.damage = egg_damage
	egg.wounded_bonus = wounded_bonus
	egg.is_magic = damage_type == "magic"
	egg.speed = shot_speed
	egg.splash_radius = splash_radius
	get_parent().add_child(egg)


## Used by the hero's route check.
func threatens(spot: Vector2) -> bool:
	return absf(spot.distance_to(center) - circle_radius) <= splash_radius


func danger() -> float:
	return damage * (1.0 + baby_share) / cooldown
