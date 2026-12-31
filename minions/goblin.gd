extends Area2D
## Shoots rocks at enemies in range.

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
var shot_speed: float

# Set by upgrades. Zero means off.
var rock_size: float = 1.0
var stun_time: float
var boss_stun_rest: float  # Seconds between two stuns of a boss.
var lone_rock_damage: float  # Two rocks; this much stronger if there is one target.
var rage_per_hit: float  # Share of the normal speed.
var rage_max: float

const ROCK := preload("res://minions/rock.tscn")
const HOP_TIME := 0.12

var time_until_ready: float = 0.0
var aim: String = "far"  # Or "close" or "strongest".
var rage_hits: int = 0
var hopping: Tween

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	$CollisionShape2D.shape.radius = reach


func _physics_process(delta: float) -> void:
	time_until_ready -= delta
	if time_until_ready > 0.0:
		return

	var target := find_target()
	if target == null:
		time_until_ready = 0.0
		return
	time_until_ready += throw_gap()
	attack(target)


func find_target(skip: Node2D = null) -> Node2D:
	var best: Node2D = null
	for area in get_overlapping_areas():
		var enemy: Node2D = area.owner
		if enemy == skip:
			continue
		if best == null or is_better(enemy, best):
			best = enemy
	return best


# Equally strong enemies: the one furthest along the path.
func is_better(enemy: Node2D, best: Node2D) -> bool:
	if aim == "close":
		return global_position.distance_squared_to(enemy.global_position) < global_position.distance_squared_to(best.global_position)
	if aim == "strongest" and enemy.health != best.health:
		return enemy.health > best.health
	return enemy.progress_ratio > best.progress_ratio


func throw_gap() -> float:
	if rage_max == 0.0:
		return cooldown
	var normal: float = Balance.data["defences"][balance_id]["cooldown"]
	return normal / minf(normal / cooldown + rage_per_hit * rage_hits, rage_max)


func attack(target: Node2D) -> void:
	hop()
	sprite.flip_h = target.global_position.x < global_position.x
	if lone_rock_damage == 0.0:
		throw_rock(target, damage)
		return
	var second := find_target(target)
	if second == null:
		throw_rock(target, damage * lone_rock_damage)
	else:
		throw_rock(target, damage)
		throw_rock(second, damage)


# One pixel up for a moment.
func hop() -> void:
	if hopping:
		hopping.kill()
	sprite.offset.y = -1.0
	hopping = create_tween()
	hopping.tween_callback(sprite.set_offset.bind(Vector2.ZERO)).set_delay(HOP_TIME)


func throw_rock(target: Node2D, rock_damage: float) -> void:
	var rock := ROCK.instantiate()
	rock.target = target
	rock.damage = rock_damage
	rock.is_magic = damage_type == "magic"
	rock.speed = shot_speed
	rock.scale *= rock_size
	rock.stun_time = stun_time
	rock.boss_stun_rest = boss_stun_rest
	rock.hit.connect(_on_rock_hit)
	get_parent().add_child(rock)
	rock.global_position = global_position


# Never calms down, also not for the next enemy.
func _on_rock_hit(_enemy: Node2D) -> void:
	rage_hits += 1


## Used by the hero's route check.
func danger() -> float:
	var normal: float = Balance.data["defences"][balance_id]["cooldown"]
	var gap := normal / rage_max if rage_max > 0.0 else cooldown
	return damage * maxf(lone_rock_damage, 1.0) / gap
