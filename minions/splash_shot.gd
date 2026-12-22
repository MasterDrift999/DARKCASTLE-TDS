extends Sprite2D
## A shot that bursts on landing and hurts nearby enemies.
## Used by the warlock's orb and the vulture's egg.

const SPLASH := preload("res://minions/splash.gd")

@export var burst_color: Color = Color.WHITE

var target: Node2D = null
var landing_spot: Vector2
var speed: float
var damage: float
var is_magic: bool = false
var splash_radius: float


func _process(delta: float) -> void:
	# If the target dies, keep flying to where it was.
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
		if enemy.global_position.distance_to(global_position) <= splash_radius:
			enemy.take_damage(damage, is_magic)
	queue_free()
