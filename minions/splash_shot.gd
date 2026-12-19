extends Sprite2D

const SPLASH := preload("res://minions/splash.gd")

@export var speed: float = 400.0

@export var is_magic: bool = false

@export var burst_color: Color = Color.WHITE

var target: Node2D = null
var landing_spot: Vector2
var damage: int = 0
var splash_radius: float = 0.0
var sees_camo: bool = false


func _process(delta: float) -> void:
	if is_instance_valid(target):
		landing_spot = target.global_position

	global_position = global_position.move_toward(landing_spot, speed * delta)
	if global_position == landing_spot:
		burst()


func burst() -> void:
	var splash := SPLASH.new()
	splash.position = position
	splash.radius = splash_radius
	splash.color = burst_color
	get_parent().add_child(splash)

	for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_camo and not sees_camo:
			continue
		if enemy.global_position.distance_to(global_position) <= splash_radius:
			enemy.take_damage(damage, is_magic)
	queue_free()
