extends Node2D
## The upgrades bought for the defence above it. Only in levels with upgrades.

const Balance := preload("res://balance.gd")

const DOT_COLORS: Array[Color] = [Color(1.0, 0.6, 0.25), Color(0.45, 0.85, 1.0)]

# One row per path, one picture per level.
const PICTURES: Dictionary[String, Texture2D] = {
	"spike_trap": preload("res://traps/spike_trap_upgrades.png"),
	"goblin": preload("res://minions/goblin_upgrades.png"),
	"warlock": preload("res://minions/warlock_upgrades.png"),
	"curse_totem": preload("res://traps/curse_totem_upgrades.png"),
	"slime_pit": preload("res://traps/slime_pit_upgrades.png"),
	"vulture": preload("res://minions/vulture_upgrades.png"),  # Only path 2, two levels.
}
const PICTURE_SIZE := 16

var path: int = -1  # -1 until the first upgrade
var level: int = 0
var gold_spent: int = 0
var paths: Array
var icon: AtlasTexture = null  # For the panel, once the look changes.

@onready var defence: Node2D = get_parent()


func _ready() -> void:
	paths = Balance.data["defences"][defence.balance_id]["upgrades"]
	if "reach" in defence:
		# The shape is shared by all defences of a kind.
		var shape: CollisionShape2D = defence.get_node("CollisionShape2D")
		shape.shape = shape.shape.duplicate()


func level_of(index: int) -> int:
	return level if index == path else 0


func is_locked(index: int) -> bool:
	return path != -1 and index != path


## The next upgrade on a path, or empty if there is none to buy.
func next_on(index: int) -> Dictionary:
	var steps: Array = paths[index]["steps"]
	if is_locked(index) or level_of(index) == steps.size():
		return {}
	return steps[level_of(index)]


## A number once the whole path is bought.
func at_full(index: int, key: String) -> float:
	var value: float = Balance.data["defences"][defence.balance_id].get(key, 0.0)
	var extra := 0.0
	for step: Dictionary in paths[index]["steps"]:
		value = step.get("set", {}).get(key, value)
		extra += step.get("percent", {}).get(key, 0.0)
	return value * (1.0 + extra / 100.0)


func add(index: int) -> void:
	gold_spent += int(next_on(index)["cost"])
	path = index
	level += 1
	apply_numbers()
	show_level()


# Percentages always count from the normal value, so they add up.
func apply_numbers() -> void:
	var normal: Dictionary = Balance.data["defences"][defence.balance_id]
	var extra := {}
	var faster := 0.0
	for step: Dictionary in paths[path]["steps"].slice(0, level):
		Balance.set_numbers(defence, step.get("set", {}), "the upgrade " + step["name"])
		faster += step.get("faster", 0.0)
		for key: String in step.get("percent", {}):
			extra[key] = extra.get(key, 0.0) + step["percent"][key]
	for key: String in extra:
		defence.set(key, normal[key] * (1.0 + extra[key] / 100.0))
	if faster > 0.0:
		defence.cooldown = normal["cooldown"] / (1.0 + faster / 100.0)
	if "reach" in defence:
		defence.get_node("CollisionShape2D").shape.radius = defence.reach


func show_level() -> void:
	queue_redraw()
	var is_vulture: bool = defence.balance_id == "vulture"
	if is_vulture and path == 0:
		defence.use_big_eggs()
		return
	var sprite: Sprite2D = defence.get_node("Bird" if is_vulture else "Sprite2D")
	var sheet: Texture2D = PICTURES[defence.balance_id]
	var size := Vector2(PICTURE_SIZE * sprite.hframes, PICTURE_SIZE)
	var last := Vector2(sheet.get_size()) - size
	var corner := (size * Vector2(level - 1, path)).min(last)
	sprite.texture = sheet
	sprite.region_enabled = true
	sprite.region_rect = Rect2(corner, size)
	icon = AtlasTexture.new()
	icon.atlas = sheet
	icon.region = Rect2(corner, Vector2(PICTURE_SIZE, PICTURE_SIZE))


func _draw() -> void:
	for i in level:
		var spot := Vector2((i - (level - 1) / 2.0) * 14.0, 28.0)
		draw_circle(spot, 6.0, Color(0.1, 0.06, 0.05))
		draw_circle(spot, 4.0, DOT_COLORS[path])
