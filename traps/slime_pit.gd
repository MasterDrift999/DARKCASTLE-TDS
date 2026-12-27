extends Area2D
## Slows enemies walking through it.

const Balance := preload("res://balance.gd")
const COIN_POPUP := preload("res://traps/coin_popup.tscn")

@export var balance_id: String:
	set(value):
		balance_id = value
		Balance.apply(self, "defences", value)

# Set from balance.json.
var slow_multiplier: float  # 0.5 = half speed
var boss_slow_multiplier: float  # Bosses never get slower than this.
var slow_time: float  # Seconds the slow lasts after leaving.
var area_size: float

# Set by upgrades. Zero means off.
var eat_every: float
var slow_meals: Dictionary  # Enemies that take longer to digest.
var meal_gold: int
var acid_damage: float  # Per second
var lasting_slow: float
var boss_lasting_slow: float

var digest_time_left: float = 0.0
var wobble: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var normal_scale: Vector2 = sprite.scale


func _ready() -> void:
	$CollisionShape2D.shape.size = Vector2(area_size, area_size)
	area_entered.connect(_on_area_entered)


func _on_area_entered(_area: Area2D) -> void:
	get_tree().call_group("sounds", "play", "Slime")


func _physics_process(delta: float) -> void:
	for area in get_overlapping_areas():
		var enemy: Node2D = area.owner
		var is_boss: bool = enemy.is_boss
		enemy.slow_down(maxf(slow_multiplier, boss_slow_multiplier) if is_boss else slow_multiplier, slow_time)
		if acid_damage > 0.0:
			enemy.stand_in_acid(acid_damage, delta)
		if lasting_slow > 0.0:
			enemy.slow_for_good(boss_lasting_slow if is_boss else lasting_slow)

	if eat_every > 0.0:
		digest(delta)


func digest(delta: float) -> void:
	digest_time_left -= delta
	if digest_time_left > 0.0:
		wobble += delta * 5.0
		sprite.scale = normal_scale * Vector2(1.2 + 0.06 * sin(wobble), 1.2 - 0.06 * sin(wobble))
		return
	digest_time_left = 0.0
	sprite.scale = normal_scale

	var meal := find_meal()
	if meal != null:
		digest_time_left = slow_meals.get(meal.balance_id, eat_every)
		meal.be_eaten(meal_gold)
		show_gold()


func show_gold() -> void:
	get_tree().call_group("sounds", "play", "Coin")
	var popup := COIN_POPUP.instantiate()
	popup.position = position + Vector2(0, -56)
	get_parent().add_child(popup)
	popup.show_gold(meal_gold)


# The enemy closest to the door.
func find_meal() -> Node2D:
	var best: Node2D = null
	for area in get_overlapping_areas():
		var enemy: Node2D = area.owner
		if enemy.is_boss or enemy.health <= 0.0:
			continue
		if best == null or enemy.progress_ratio > best.progress_ratio:
			best = enemy
	return best
