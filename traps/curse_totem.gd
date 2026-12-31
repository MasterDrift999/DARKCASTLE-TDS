extends Area2D
## Pulses magic damage at every enemy in range, cloaked included.

const Balance := preload("res://balance.gd")

@export var balance_id: String:
	set(value):
		balance_id = value
		Balance.apply(self, "defences", value)

# Set from balance.json.
var damage: float
var damage_type: String
var cooldown: float
var reach: float

# Set by upgrades. Zero means off.
var evil_eye: float  # Extra share for the healthiest enemy.
var scream_every: float:
	set(value):
		scream_every = value
		time_until_scream = value
var scream_damage: float  # Times the normal hit.
var scream_turn: float  # Seconds between screams of nearby totems.
var choir_bonus: float  # Per totem in range, itself too.
var choir_max: float

var time_until_ready: float = 0.0
var time_until_scream: float = 0.0
var pulse: float = 1.0
var scream_pulse: float = 1.0


func _ready() -> void:
	$CollisionShape2D.shape.radius = reach


func _physics_process(delta: float) -> void:
	if scream_every > 0.0:
		time_until_scream -= delta
		if wants_to_scream() and is_my_turn():
			scream()

	time_until_ready -= delta
	if time_until_ready > 0.0:
		return

	var areas := get_overlapping_areas()
	if areas.is_empty():
		time_until_ready = 0.0
		return
	time_until_ready += cooldown
	pulse = 0.0
	var healthiest := find_healthiest() if evil_eye > 0.0 else null
	if healthiest != null:
		healthiest.evil_eye_left = cooldown * 0.95
	var hit_damage := damage * choir()
	for area in areas:
		var bonus := 1.0 + evil_eye if area.owner == healthiest else 1.0
		area.owner.take_damage(hit_damage * bonus, damage_type == "magic")


# Skips enemies another Evil Eye is already on.
func find_healthiest() -> Node2D:
	var best: Node2D = null
	for area in get_overlapping_areas():
		var enemy: Node2D = area.owner
		if enemy.evil_eye_left <= 0.0 and (best == null or enemy.health > best.health):
			best = enemy
	return best


func other_totems() -> Array:
	return get_tree().get_nodes_in_group("traps").filter(
			func(other): return other != self and other.balance_id == balance_id)


# Counts itself.
func totems_within(distance: float) -> int:
	return 1 + other_totems().filter(
			func(other): return global_position.distance_to(other.global_position) <= distance).size()


func choir() -> float:
	if choir_bonus == 0.0:
		return 1.0
	return 1.0 + minf(totems_within(reach) * choir_bonus, choir_max)


func wants_to_scream() -> bool:
	return scream_every > 0.0 and time_until_scream <= 0.0 and has_overlapping_areas()


# Totems whose circles touch take turns, the longest waiting first.
func is_my_turn() -> bool:
	for other in other_totems():
		if other.scream_every == 0.0 or global_position.distance_to(other.global_position) > reach + other.reach:
			continue
		if other.scream_every - other.time_until_scream < scream_turn:
			return false
		if other.wants_to_scream() and other.time_until_scream < time_until_scream:
			return false
	return true


func scream() -> void:
	time_until_scream = scream_every
	scream_pulse = 0.0
	for area in get_overlapping_areas():
		# A bit less than a turn, or the next scream could miss by a frame.
		area.owner.scream_at(damage * scream_damage, damage_type == "magic", scream_turn * 0.95)


func _process(delta: float) -> void:
	if pulse < 1.0:
		pulse = minf(pulse + delta * 2.5, 1.0)
		$Sprite2D.offset.y = -1.0 if pulse < 0.3 else 0.0
		queue_redraw()
	if scream_pulse < 1.0:
		scream_pulse = minf(scream_pulse + delta * 2.0, 1.0)
		$Sprite2D.offset.x = sin(scream_pulse * 40.0) if scream_pulse < 1.0 else 0.0
		queue_redraw()


func _draw() -> void:
	if pulse < 1.0:
		draw_circle(Vector2.ZERO, reach * pulse, Color(0.7, 0.3, 0.9, 0.3 * (1.0 - pulse)))
		draw_arc(Vector2.ZERO, reach * pulse, 0.0, TAU, 64, Color(0.85, 0.5, 1.0, 1.0 - pulse), 5.0)
	if scream_pulse < 1.0:
		for i in 3:
			var size := reach * (scream_pulse - i * 0.15)
			if size > 0.0:
				draw_arc(Vector2.ZERO, size, 0.0, TAU, 64, Color(1.0, 0.3, 0.45, 1.0 - scream_pulse), 8.0)


## Used by the hero's route check.
func danger() -> float:
	var total := damage * choir() / cooldown
	if scream_every > 0.0:
		total += damage * scream_damage / scream_every
	return total
