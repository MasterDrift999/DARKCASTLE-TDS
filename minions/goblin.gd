extends Area2D

@export var damage: int = 5

@export var cooldown: float = 1.0

@export var reach: float = 170.0:
	set(value):
		reach = value
		if is_node_ready():
			$CollisionShape2D.shape.radius = reach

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
	throw_rock(target)


func find_target() -> Node2D:
	var best: Node2D = null
	for area in get_overlapping_areas():
		var enemy: Node2D = area.owner
		if best == null or enemy.progress_ratio > best.progress_ratio:
			best = enemy
	return best


func throw_rock(target: Node2D) -> void:
	sprite.flip_h = target.global_position.x < global_position.x
	var rock := ROCK.instantiate()
	rock.target = target
	rock.damage = damage
	get_parent().add_child(rock)
	rock.global_position = global_position
