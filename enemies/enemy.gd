extends PathFollow2D
## Base enemy: walks a route to the door.

signal reached_door

signal died

const Balance := preload("res://balance.gd")
const SPLASH := preload("res://minions/splash.gd")
const PUFF := preload("res://enemies/puff.gd")

## Cloaked enemies use their own collision layer, which most defences ignore.
const NORMAL_LAYER := 2
const CLOAKED_LAYER := 4

## Seconds between the small hits of bleeding and acid.
const BLEED_STEP := 0.5
const ACID_STEP := 0.5

## Pixels between two steps.
const WALK_STEP := 44.0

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

# Most defences can't target it.
var is_cloaked: bool = false
var is_boss: bool = false

var health: float
var slow_multiplier: float = 1.0
var slow_time_left: float = 0.0
var boost_multiplier: float = 1.0
var boost_time_left: float = 0.0
var stun_time_left: float = 0.0
var stun_rest_left: float = 0.0  # Only for bosses.
var bleed_steps_left: int = 0
var bleed_step_time: float
var bleed_rest_left: float = 0.0
var bleed_damage: float
var bleed_rest: float
var bleed_healing: float
var hex_time_left: float = 0.0
var hex_rest_left: float = 0.0
var hex_damage: float
var blast_share: float
var blast_radius: float
var revealed_time_left: float = 0.0
var scream_rest_left: float = 0.0
var evil_eye_left: float = 0.0  # One Evil Eye at a time.
var lasting_slow: float = 1.0
var acid_waiting: float = 0.0  # Damage for the next acid hit.
var acid_step_time: float
var acid_now: float = 0.0
var acid_frame: int = 0

@onready var sprite: Sprite2D = $Sprite2D
@onready var health_bar: Node2D = $HealthBar
@onready var health_fill: ColorRect = $HealthBar/Fill
@onready var full_bar_width: float = health_fill.size.x


func _ready() -> void:
	health = max_health
	health_bar.hide()
	if is_cloaked:
		hide_again()


func _process(delta: float) -> void:
	var was_alive := health > 0.0
	keep_bleeding(delta)
	keep_burning(delta)
	if was_alive and health <= 0.0:
		return

	var old_position := position

	var current_speed := speed
	if boost_time_left > 0.0:
		boost_time_left -= delta
		current_speed *= boost_multiplier
	if slow_time_left <= 0.0:
		current_speed *= lasting_slow
	if slow_time_left > 0.0:
		slow_time_left -= delta
		current_speed *= slow_multiplier
		sprite.self_modulate = Color(0.6, 1.0, 0.5)
	elif boost_time_left > 0.0:
		sprite.self_modulate = Color(1.0, 0.75, 0.4)
	else:
		sprite.self_modulate = Color.WHITE if lasting_slow == 1.0 else Color(0.85, 1.0, 0.75)
	if stun_time_left > 0.0:
		stun_time_left -= delta
		current_speed = 0.0
		sprite.self_modulate = Color(1.0, 1.0, 0.35)
	elif stun_rest_left > 0.0:
		stun_rest_left -= delta
	if hex_time_left > 0.0:
		hex_time_left -= delta
		sprite.self_modulate *= Color(0.8, 0.5, 1.0)
	elif hex_rest_left > 0.0:
		hex_rest_left -= delta
	if revealed_time_left > 0.0:
		revealed_time_left -= delta
		if revealed_time_left <= 0.0:
			hide_again()
	scream_rest_left -= delta
	evil_eye_left -= delta
	progress += current_speed * delta
	# Goes up and down one pixel while walking, everyone at their own moment.
	sprite.offset.y = -1.0 if fposmod(progress + get_index() * 17.0, WALK_STEP) < WALK_STEP / 2.0 else 0.0

	# Only flip when moving mostly sideways, so enemies don't flip at corners.
	var step := position - old_position
	if absf(step.x) > absf(step.y):
		sprite.flip_h = step.x < 0.0

	if progress_ratio >= 1.0:
		reached_door.emit()
		queue_free()


func take_damage(amount: float, is_magic: bool = false, is_blast: bool = false) -> void:
	if health <= 0.0:
		return
	if hex_time_left > 0.0:
		amount *= 1.0 + hex_damage

	var resistance := magic_resistance if is_magic else physical_resistance
	health = maxf(health - amount * (1.0 - resistance), 0.0)
	update_health_bar()

	sprite.modulate = Color.RED
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25)

	if health == 0.0:
		puff()
		died.emit()
		queue_free()
		if hex_time_left > 0.0 and blast_share > 0.0 and not is_blast:
			explode()


func puff() -> void:
	var cloud := PUFF.new()
	cloud.size = 2.0 if is_boss else 1.0
	cloud.z_index = z_index
	get_parent().add_child(cloud)
	cloud.global_position = global_position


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


## Slows don't stack: the strongest one counts.
func slow_down(multiplier: float, seconds: float) -> void:
	if slow_time_left > 0.0 and multiplier > slow_multiplier:
		return
	if multiplier == slow_multiplier:
		seconds = maxf(seconds, slow_time_left)
	slow_multiplier = multiplier
	slow_time_left = seconds


func slow_for_good(multiplier: float) -> void:
	lasting_slow = minf(lasting_slow, multiplier)


func speed_up(multiplier: float, seconds: float) -> void:
	boost_multiplier = multiplier
	boost_time_left = seconds


## Stops walking for a moment. Never adds up, every new hit starts it again.
## Bosses get a rest first.
func stun(seconds: float, boss_rest: float) -> void:
	if is_boss:
		if stun_time_left > 0.0 or stun_rest_left > 0.0:
			return
		stun_rest_left = boss_rest
	stun_time_left = maxf(stun_time_left, seconds)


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


## Never stacks or restarts, like bleeding. A hex that explodes can still
## be added to one that doesn't.
func hex(extra_damage: float, seconds: float, rest: float, share: float, radius: float) -> void:
	if hex_time_left <= 0.0:
		if hex_rest_left > 0.0:
			return
		hex_time_left = seconds
		hex_rest_left = rest
		hex_damage = extra_damage
		blast_share = 0.0
	if share > 0.0:
		blast_share = share
		blast_radius = radius


# Enemies killed by a blast don't explode themselves.
func explode() -> void:
	get_tree().call_group("sounds", "play", "Explosion")
	for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
		if enemy.global_position.distance_to(global_position) <= blast_radius:
			enemy.take_damage(max_health * blast_share, true, true)

	var ring := SPLASH.new()
	ring.radius = blast_radius
	ring.color = Color(0.9, 0.3, 1.0)
	ring.z_index = 2
	get_parent().add_child(ring)
	ring.global_position = global_position


func is_hidden() -> bool:
	return is_cloaked and revealed_time_left <= 0.0


## Lets every defence see it for a while.
func reveal(seconds: float) -> void:
	if not is_cloaked:
		return
	revealed_time_left = seconds
	$Hurtbox.collision_layer = NORMAL_LAYER
	modulate.a = 1.0


func hide_again() -> void:
	$Hurtbox.collision_layer = CLOAKED_LAYER
	modulate.a = 0.5


func scream_at(amount: float, is_magic: bool, rest: float) -> void:
	if scream_rest_left > 0.0:
		return
	scream_rest_left = rest
	take_damage(amount, is_magic)


## Standing in more than one pit counts as the strongest one.
func stand_in_acid(damage_per_second: float, delta: float) -> void:
	if acid_frame != Engine.get_physics_frames():
		acid_frame = Engine.get_physics_frames()
		acid_now = 0.0
	if damage_per_second > acid_now:
		if acid_waiting == 0.0:
			acid_step_time = ACID_STEP
		acid_waiting += (damage_per_second - acid_now) * delta
		acid_now = damage_per_second


func keep_burning(delta: float) -> void:
	if acid_waiting == 0.0:
		return
	acid_step_time -= delta
	if acid_step_time <= 0.0:
		var amount := acid_waiting
		acid_waiting = 0.0
		take_damage(amount, true)


## Counts as a kill, but pays the price of a snack.
func be_eaten(gold: int) -> void:
	health = 0.0
	gold_reward = gold
	shares_coin = false
	died.emit()
	queue_free()
