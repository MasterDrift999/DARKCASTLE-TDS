extends "res://enemies/enemy.gd"

const SPLASH := preload("res://minions/splash.gd")

@export var think_time: float = 0.2

@export var slime_danger: float = 1.0

@export var cry_time: float = 8.0

@export var cry_radius: float = 400.0

@export var cry_boost: float = 1.5

@export var cry_boost_time: float = 4.0

const FLOOR_TRAP_REACH := 40.0

const STEP := 32.0

var time_until_think: float = 0.0
var time_until_cry: float = 1.0


func _physics_process(delta: float) -> void:
	time_until_think -= delta
	if time_until_think <= 0.0:
		time_until_think = think_time
		pick_safest_route()

	time_until_cry -= delta
	if time_until_cry <= 0.0:
		time_until_cry += cry_time
		war_cry()


func war_cry() -> void:
	for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
		if enemy != self and enemy.global_position.distance_to(global_position) <= cry_radius:
			enemy.speed_up(cry_boost, cry_boost_time)

	var ring := SPLASH.new()
	ring.radius = cry_radius
	ring.color = Color(1.0, 0.6, 0.2)
	add_child(ring)


func pick_safest_route() -> void:
	var current_route: Path2D = get_parent()
	var safest := current_route
	var least_danger := danger_ahead(current_route)

	for route: Path2D in current_route.get_parent().get_children():
		var same_spot := route.curve.sample_baked(progress)
		if same_spot.distance_to(position) > 1.0:
			continue
		var danger := danger_ahead(route)
		if danger < least_danger:
			least_danger = danger
			safest = route

	if safest != current_route:
		var distance_walked := progress
		reparent(safest, false)
		progress = distance_walked


func danger_ahead(route: Path2D) -> float:
	var defences := get_tree().get_nodes_in_group("traps")
	var total := 0.0
	var distance := progress
	while distance < route.curve.get_baked_length():
		var spot := route.to_global(route.curve.sample_baked(distance))
		for defence: Node2D in defences:
			if threatens(defence, spot):
				total += danger_of(defence)
		distance += STEP
	return total


func threatens(defence: Node2D, spot: Vector2) -> bool:
	if defence.has_method("threatens"):
		return defence.threatens(spot)
	var reach: float = defence.reach if "reach" in defence else FLOOR_TRAP_REACH
	return spot.distance_to(defence.global_position) <= reach


func danger_of(defence: Node2D) -> float:
	if "damage" in defence:
		return defence.damage / defence.cooldown
	return slime_danger
