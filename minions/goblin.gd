extends Area2D

const Balance := preload("res://balance.gd")

@export var balance_id: String:
	set(value):
		balance_id = value
		Balance.apply(self, "defences", value)

var damage: float
var damage_type: String
var cooldown: float
var reach: float
var shot_speed: float

const ROCK := preload("res://minions/rock.tscn")

var time_until_ready: float = 0.0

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
	time_until_ready += cooldown
	attack(target)


func find_target() -> Node2D:
	var best: Node2D = null
	for area in get_overlapping_areas():
		var enemy: Node2D = area.owner
		if best == null or enemy.progress_ratio > best.progress_ratio:
			best = enemy
	return best


func attack(target: Node2D) -> void:
	sprite.flip_h = target.global_position.x < global_position.x
	var rock := ROCK.instantiate()
	rock.target = target
	rock.damage = damage
	rock.is_magic = damage_type == "magic"
	rock.speed = shot_speed
	get_parent().add_child(rock)
	rock.global_position = global_position
