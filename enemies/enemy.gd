extends PathFollow2D

signal reached_throne

signal died

@export var speed: float = 100.0

@export var max_health: int = 20

@export var throne_damage: int = 1

@export var gold_reward: int = 2

var health: int

@onready var sprite: Sprite2D = $Sprite2D
@onready var health_bar: Node2D = $HealthBar
@onready var health_fill: ColorRect = $HealthBar/Fill
@onready var full_bar_width: float = health_fill.size.x


func _ready() -> void:
	health = max_health
	health_bar.hide()


func _process(delta: float) -> void:
	var old_x := position.x
	progress += speed * delta

	if position.x < old_x:
		sprite.flip_h = true
	elif position.x > old_x:
		sprite.flip_h = false

	if progress_ratio >= 1.0:
		reached_throne.emit()
		queue_free()


func take_damage(amount: int) -> void:
	if health <= 0:
		return

	health = maxi(health - amount, 0)
	health_bar.show()
	health_fill.size.x = full_bar_width * health / max_health

	sprite.modulate = Color.RED
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25)

	if health == 0:
		died.emit()
		queue_free()
