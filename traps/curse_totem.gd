extends Area2D
## Pulses magic damage at every enemy in range, camo included.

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

var time_until_ready: float = 0.0
var pulse: float = 1.0


func _ready() -> void:
	$CollisionShape2D.shape.radius = reach


func _physics_process(delta: float) -> void:
	time_until_ready -= delta
	if time_until_ready > 0.0:
		return

	var areas := get_overlapping_areas()
	if areas.is_empty():
		time_until_ready = 0.0
		return
	time_until_ready += cooldown
	pulse = 0.0
	for area in areas:
		area.owner.take_damage(damage, damage_type == "magic")


func _process(delta: float) -> void:
	if pulse < 1.0:
		pulse = minf(pulse + delta * 2.5, 1.0)
		queue_redraw()


func _draw() -> void:
	if pulse < 1.0:
		draw_circle(Vector2.ZERO, reach * pulse, Color(0.7, 0.3, 0.9, 0.3 * (1.0 - pulse)))
		draw_arc(Vector2.ZERO, reach * pulse, 0.0, TAU, 64, Color(0.85, 0.5, 1.0, 1.0 - pulse), 5.0)
