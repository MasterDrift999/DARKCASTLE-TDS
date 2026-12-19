extends "res://enemies/enemy.gd"

@export var think_time: float = 0.2

@export var slime_danger: float = 1.0

const FLOOR_TRAP_REACH := 40.0

const STEP := 32.0

var time_until_think: float = 0.0


func _physics_process(delta: float) -> void:
	time_until_think -= delta
	if time_until_think <= 0.0:
		time_until_think = think_time
		pick_safest_route()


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
