extends "res://enemies/enemy.gd"
## Henry: takes the least defended route and speeds up nearby
## enemies with a war cry.

const Levels := preload("res://maps/levels.gd")

## The picture after the ten for the levels: his armour breaks in the last one.
const BROKEN := 10

## Seconds between route checks.
@export var think_time: float = 0.2

## Danger score for slime: no damage, but it keeps him near other traps.
@export var slime_danger: float = 1.0

## Reach of a floor trap, in pixels.
const FLOOR_TRAP_REACH := 40.0

## Distance between the points he checks along a route.
const STEP := 32.0

# Set from balance.json.
var cry_time: float
var cry_radius: float
var cry_boost: float
var cry_boost_time: float

var time_until_think: float = 0.0
var time_until_cry: float = 1.0


func _ready() -> void:
	super()
	sprite.frame = Levels.current - 1


func _physics_process(delta: float) -> void:
	time_until_think -= delta
	if time_until_think <= 0.0:
		time_until_think = think_time
		pick_safest_route()

	time_until_cry -= delta
	if time_until_cry <= 0.0:
		time_until_cry += cry_time
		war_cry()


func take_damage(amount: float, is_magic: bool = false, is_blast: bool = false) -> void:
	super(amount, is_magic, is_blast)
	if Levels.current == Levels.COUNT and health <= max_health / 2.0:
		sprite.frame = BROKEN


func war_cry() -> void:
	get_tree().call_group("sounds", "play", "WarCry")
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
		if not can_switch_to(route):
			continue
		var danger := danger_ahead(route)
		if danger < least_danger:
			least_danger = danger
			safest = route

	if safest != current_route:
		var distance_walked := progress
		reparent(safest, false)
		progress = distance_walked


# He can only switch before the routes split, or behind the wall when they start apart.
# Paths that just cross don't count, so he looks a step back too.
func can_switch_to(route: Path2D) -> bool:
	if progress <= STEP:
		return true
	var same_spot := route.curve.sample_baked(progress)
	if same_spot.distance_to(position) > 1.0:
		return false
	var here_before: Vector2 = get_parent().curve.sample_baked(progress - STEP)
	return route.curve.sample_baked(progress - STEP).distance_to(here_before) <= 1.0


# Total expected damage along the rest of a route.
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


# Damage per second, or a fixed score for defences without damage.
func danger_of(defence: Node2D) -> float:
	if defence.has_method("danger"):
		return defence.danger()
	if "damage" in defence:
		return defence.damage / defence.cooldown
	return slime_danger + defence.acid_damage
