extends Area2D
## Stabs everyone on it, then resets.
## Cloaked enemies don't trigger it, but still get hit.

const Balance := preload("res://balance.gd")

@export var balance_id: String:
	set(value):
		balance_id = value
		Balance.apply(self, "defences", value)

# Set from balance.json.
var damage: float
var damage_type: String
var cooldown: float
var area_size: float

# Set by upgrades. Zero means off.
var bleed_damage: float  # Per second
var bleed_time: float
var bleed_rest: float
var bleed_healing: float = 1.0
var second_stab_after: float
var always_up_gap: float  # Seconds between stabs once the spikes stay up.

## How long the spikes stay up after a stab.
@export var spikes_up_time: float = 0.2

var time_until_ready: float = 0.0
var second_stab_left: float = 0.0
var up_time_left: float = 0.0
var next_stabs: Dictionary = {}  # Seconds until each enemy on it is stabbed again.

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	$CollisionShape2D.shape.size = Vector2(area_size, area_size)


# Physics frames keep the timing in step with overlap checks.
func _physics_process(delta: float) -> void:
	if always_up_gap > 0.0:
		sprite.frame = 1
		stab_all_the_time(delta)
		return

	time_until_ready -= delta
	up_time_left -= delta

	# Frame 0: spikes down, 1: spikes up.
	if up_time_left <= 0.0:
		sprite.frame = 0

	if second_stab_left > 0.0:
		second_stab_left -= delta
		if second_stab_left <= 0.0:
			stab()

	if time_until_ready <= 0.0:
		if someone_sets_it_off():
			# Add instead of set, so a late stab doesn't drift the rhythm.
			time_until_ready += cooldown
			second_stab_left = second_stab_after
			stab()
		else:
			time_until_ready = 0.0


func someone_sets_it_off() -> bool:
	return get_overlapping_areas().any(func(area): return not area.owner.is_hidden())


func stab() -> void:
	get_tree().call_group("sounds", "play", "Spikes")
	up_time_left = spikes_up_time
	sprite.frame = 1
	for area in get_overlapping_areas():
		hit(area.owner)


# Each enemy has its own rhythm, starting when it steps on.
func stab_all_the_time(delta: float) -> void:
	var still_here := {}
	for area in get_overlapping_areas():
		var enemy: Node2D = area.owner
		var time_left: float = next_stabs.get(enemy, 0.0) - delta
		if time_left <= 0.0:
			time_left += always_up_gap
			get_tree().call_group("sounds", "play", "Spikes")
			hit(enemy)
		still_here[enemy] = time_left
	next_stabs = still_here


func hit(enemy: Node2D) -> void:
	enemy.take_damage(damage, damage_type == "magic")
	if bleed_time > 0.0:
		enemy.bleed(bleed_damage, bleed_time, bleed_rest, bleed_healing)


## Used by the hero's route check.
func danger() -> float:
	var total := damage / cooldown
	if always_up_gap > 0.0:
		total = damage / always_up_gap
	elif second_stab_after > 0.0:
		total *= 2.0
	return total + bleed_damage
