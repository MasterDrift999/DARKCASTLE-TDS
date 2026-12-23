extends PathFollow2D
## Base enemy: walks a route to the door.

signal reached_door

signal died

const Balance := preload("res://balance.gd")

## Camo enemies use their own collision layer, which most defences ignore.
const CAMO_LAYER := 4

## Seconds between the small hits of bleeding.
const BLEED_STEP := 0.5

@export var balance_id: String:
	set(value):
		balance_id = value
		Balance.apply(self, "enemies", value)

# Set from balance.json.
var speed: float
var max_health: float
var physical_resistance: float  # 0 to 1
var magic_resistance: float
var door_damage: int
var instant_loss: bool = false
var gold_reward: int
var shares_coin: bool = false  # Late waves: only every few kills pay.

# Only defences with camo detection can target it.
var is_camo: bool = false
var is_boss: bool = false

var health: float
var slow_multiplier: float = 1.0
var slow_time_left: float = 0.0
var boost_multiplier: float = 1.0
var boost_time_left: float = 0.0
var stun_time_left: float = 0.0
var stun_rest_left: float = 0.0
var bleed_steps_left: int = 0
var bleed_step_time: float
var bleed_rest_left: float = 0.0
var bleed_damage: float
var bleed_rest: float
var bleed_healing: float

@onready var sprite: Sprite2D = $Sprite2D
@onready var health_bar: Node2D = $HealthBar
@onready var health_fill: ColorRect = $HealthBar/Fill
@onready var full_bar_width: float = health_fill.size.x


func _ready() -> void:
	health = max_health
	health_bar.hide()
	if is_camo:
		$Hurtbox.collision_layer = CAMO_LAYER
		modulate.a = 0.5


func _process(delta: float) -> void:
	keep_bleeding(delta)
	if health <= 0.0 and bleed_damage > 0.0:
		return

	var old_position := position

	var current_speed := speed
	if boost_time_left > 0.0:
		boost_time_left -= delta
		current_speed *= boost_multiplier
	if slow_time_left > 0.0:
		slow_time_left -= delta
		current_speed *= slow_multiplier
		sprite.self_modulate = Color(0.6, 1.0, 0.5)
	elif boost_time_left > 0.0:
		sprite.self_modulate = Color(1.0, 0.75, 0.4)
	else:
		sprite.self_modulate = Color.WHITE
	if stun_time_left > 0.0:
		stun_time_left -= delta
		current_speed = 0.0
		sprite.self_modulate = Color(1.0, 1.0, 0.35)
	elif stun_rest_left > 0.0:
		stun_rest_left -= delta
	progress += current_speed * delta

	# Only flip when moving mostly sideways, so enemies don't flip at corners.
	var step := position - old_position
	if absf(step.x) > absf(step.y):
		sprite.flip_h = step.x < 0.0

	if progress_ratio >= 1.0:
		reached_door.emit()
		queue_free()


func take_damage(amount: float, is_magic: bool = false) -> void:
	if health <= 0.0:
		return

	var resistance := magic_resistance if is_magic else physical_resistance
	health = maxf(health - amount * (1.0 - resistance), 0.0)
	update_health_bar()

	sprite.modulate = Color.RED
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25)

	if health == 0.0:
		died.emit()
		queue_free()


func heal(amount: float) -> void:
	if health <= 0.0:
		return
	if bleed_steps_left > 0:
		amount *= bleed_healing
	health = minf(health + amount, max_health)
	update_health_bar()


func update_health_bar() -> void:
	health_bar.visible = health < max_health
	health_fill.size.x = full_bar_width * health / max_health


## A new slow replaces the old one; they don't stack.
func slow_down(multiplier: float, seconds: float) -> void:
	slow_multiplier = multiplier
	slow_time_left = seconds


func speed_up(multiplier: float, seconds: float) -> void:
	boost_multiplier = multiplier
	boost_time_left = seconds


## Stops walking for a moment. Can't be stunned again until it has rested.
func stun(seconds: float, rest: float) -> void:
	if is_boss or stun_time_left > 0.0 or stun_rest_left > 0.0:
		return
	stun_time_left = seconds
	stun_rest_left = rest


## Never stacks or restarts, and needs a rest before it can start again.
func bleed(damage_per_second: float, seconds: float, rest: float, healing: float) -> void:
	if bleed_steps_left > 0 or bleed_rest_left > 0.0:
		return
	bleed_steps_left = roundi(seconds / BLEED_STEP)
	bleed_step_time = BLEED_STEP
	bleed_damage = damage_per_second
	bleed_rest = rest
	bleed_healing = healing


func keep_bleeding(delta: float) -> void:
	if bleed_steps_left == 0:
		bleed_rest_left = maxf(bleed_rest_left - delta, 0.0)
		return
	bleed_step_time -= delta
	if bleed_step_time > 0.0:
		return
	bleed_step_time += BLEED_STEP
	bleed_steps_left -= 1
	if bleed_steps_left == 0:
		bleed_rest_left = bleed_rest
	take_damage(bleed_damage * BLEED_STEP)
