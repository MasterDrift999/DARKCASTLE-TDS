extends Control
## Tips with an arrow. Only the thing it points at can be clicked until that step is done.

const Levels := preload("res://maps/levels.gd")

const PICK_TIPS := {
	"spike_trap": "Pick the spike trap in the shop",
	"goblin": "New: the goblin. The first one is free",
	"slime_pit": "New: the slime pit. The first one is free",
	"vulture": "New: the vulture. The first one is free",
	"warlock": "New: the warlock. This one is free",
	"curse_totem": "New: the totem. This one is free too",
}
const PLACE_TIPS := {
	"goblin": "He shoots rocks. Put him next to the path",
	"slime_pit": "It slows enemies down. Put it between the spikes",
	"vulture": "It drops eggs. Put its nest on the lake",
	"warlock": "His magic hits a whole group, cloaked archers too",
	"curse_totem": "It hurts every enemy that walks past",
}
## The first free one is used, in tiles.
const SPOTS := {
	"goblin": [Vector2i(17, 13), Vector2i(16, 13), Vector2i(18, 13), Vector2i(17, 12)],
	"slime_pit": [Vector2i(14, 14), Vector2i(16, 14), Vector2i(18, 14), Vector2i(15, 13)],
	"vulture": [Vector2i(17, 8), Vector2i(17, 7), Vector2i(18, 8), Vector2i(16, 8)],
}
const TRAP_SPOTS: Array[Vector2i] = [Vector2i(13, 14), Vector2i(15, 14), Vector2i(17, 14)]
const TRAP_TIPS: Array[String] = [
	"Put it here, on the path",
	"Another one here. Enemies pass this corner twice",
	"And one here",
]
const EXTRA_SPOT := Vector2i(19, 14)

const DICE_WAVE := 8
const DICE_ROLLS: Array[int] = [6, 6, 1]


const ARROW_GAP := 24.0
const GAP := 8.0
const GOLD := Color(1, 0.86, 0.42)

var tip: String = ""
var target: Rect2  # What the arrow points at, empty for no arrow.
var arrow_side: Vector2
var target_is_tile: bool
var wants_action: bool
var can_place_anywhere: bool
var free_items: Array[int]  # Places in the shop.
var is_holding_auto: bool = false
var has_extra: bool = false
var has_sold: bool = false
var has_rolls: bool = false
var has_all_free: bool = false
var has_upgraded: bool = false

@onready var game: Node2D = get_tree().current_scene
@onready var free_defences: Dictionary = Levels.info().get("free_defences", {})
@onready var upgrade_lesson: String = Levels.info().get("upgrade_lesson", "")
@onready var placer: Node2D = game.placer
@onready var pointer: Node2D = $Pointer
@onready var tip_holder: Control = $TipHolder
@onready var tip_box: Control = $TipHolder/Box
@onready var tip_label: Label = $TipHolder/Box/Label


func _process(_delta: float) -> void:
	update()


func update() -> void:
	tip = ""
	target = Rect2()
	target_is_tile = false
	wants_action = false
	can_place_anywhere = false
	placer.next_is_free = false
	free_items = []
	if game.button.visible and not game.game_over:
		before_wave(game.wave + 1)
	game.shop.show_free(free_items, game.gold)
	show_tip()
	var is_forced := wants_action and (target.has_area() or can_place_anywhere)
	mouse_filter = MOUSE_FILTER_STOP if is_forced else MOUSE_FILTER_IGNORE
	hold_auto_waves()
	move_arrow()
	queue_redraw()


func show_tip() -> void:
	tip_holder.visible = tip != ""
	tip_label.text = tip
	# Smaller if it would touch the pause button.
	var room: float = 2.0 * (game.pause_button.position.x - size.x / 2.0 - GAP)
	tip_holder.pivot_offset = Vector2(size.x / 2.0, tip_holder.size.y)
	tip_holder.scale = Vector2.ONE * minf(room / tip_box.get_combined_minimum_size().x, 1.0)


# Catches every click next to the target.
func _has_point(point: Vector2) -> bool:
	var spot := get_global_transform() * point
	if can_place_anywhere:
		return game.button.get_global_rect().has_point(spot)
	return not target.has_point(spot)


func before_wave(number: int) -> void:
	if not Levels.info()["has_tutorial"]:
		if number == 1 and not free_defences.is_empty():
			hand_out()
		elif number == 1:
			teach_upgrades()
		return
	if number != DICE_WAVE:
		has_rolls = false
		game.dice.next_rolls.clear()
	for id: String in game.defences:
		if game.defences[id] == number:
			teach(id)
			return
	if number == DICE_WAVE:
		teach_dice()


# Pick it, place it, start the wave.
func teach(id: String) -> void:
	if id == "spike_trap":
		teach_traps()
		return
	var placed := get_tree().get_nodes_in_group("traps").filter(func(trap): return trap.balance_id == id)
	if placed.is_empty():
		ask_for(id, SPOTS[id], PLACE_TIPS[id], true)
	elif id == "vulture" and placed.all(func(vulture): return vulture.around_nest):
		teach_flight(placed[0])
	else:
		ready_to_start()


# One after the other, and only once, so selling them doesn't pay.
func hand_out() -> void:
	if not has_all_free:
		for cell: Vector2i in free_defences:
			if placer.defence_at(cell) == null:
				var id: String = free_defences[cell]
				ask_for(id, [cell], PLACE_TIPS[id], true)
				show_all_free()
				return
		has_all_free = true
	if placer.picked == null:
		ready_to_start()


func show_all_free() -> void:
	for cell: Vector2i in free_defences:
		if placer.defence_at(cell) == null and not index_of(free_defences[cell]) in free_items:
			free_items.append(index_of(free_defences[cell]))


# Skipped without enough gold.
func teach_upgrades() -> void:
	if has_upgraded:
		tip = "Every defence can be upgraded like this. Start when you're ready"
		point_at(game.button, Vector2.UP)
		return
	var bought := get_tree().get_nodes_in_group("traps").filter(func(trap): return trap.balance_id == upgrade_lesson)
	if bought.is_empty():
		ask_for(upgrade_lesson, [], "Put it anywhere you like, close to the path", false,
				"All your defences have upgrades now. Buy a %s first" % name_of(upgrade_lesson))
		return
	var defence: Node2D = bought[0]
	var upgrades: Node2D = placer.upgrades_of(defence)
	if upgrades.level > 0:
		has_upgraded = true
		return
	if game.gold < mini(upgrades.next_on(0)["cost"], upgrades.next_on(1)["cost"]):
		return
	wants_action = true
	if placer.picked == defence:
		tip = "Buy one of these two. The other path gets locked"
		point_at(game.defence_panel.paths, Vector2.LEFT)
	else:
		tip = "Now click the %s" % name_of(defence.balance_id)
		point_at_tile(cell_of(defence))


func name_of(id: String) -> String:
	return placer.DEFENCES[index_of(id)]["name"].to_lower()


func cell_of(defence: Node2D) -> Vector2i:
	return placer.tiles.local_to_map(placer.tiles.to_local(defence.global_position))


func index_of(id: String) -> int:
	return placer.DEFENCES.find_custom(func(info): return info["balance_id"] == id)


# Three traps, and a free one to sell again.
func teach_traps() -> void:
	var extra: Node2D = placer.defence_at(EXTRA_SPOT)
	if has_extra and extra == null:
		has_sold = true
	if has_sold:
		ready_to_start()
		return
	if extra != null:
		has_extra = true
		teach_selling(extra)
		return
	for index in TRAP_SPOTS.size():
		if placer.defence_at(TRAP_SPOTS[index]) == null:
			ask_for("spike_trap", [TRAP_SPOTS[index]], TRAP_TIPS[index], false)
			return
	ask_for("spike_trap", [EXTRA_SPOT], "One more here. This one is free", true)


func teach_selling(extra: Node2D) -> void:
	wants_action = true
	if placer.picked == extra:
		tip = "Sell it. You always get %d%% back" % roundi(game.sell_value * 100)
		point_at(game.defence_panel.sell_button, Vector2.LEFT)
	else:
		tip = "You can sell defences too. Click the last trap"
		point_at_tile(EXTRA_SPOT)


# Two lucky rolls and an unlucky one.
func teach_dice() -> void:
	var dice: Button = game.dice
	if not has_rolls:
		has_rolls = true
		dice.next_rolls = DICE_ROLLS.duplicate()
	var rolled: int = DICE_ROLLS.size() - dice.next_rolls.size()
	if dice.rolling:
		rolled = maxi(rolled - 1, 0)
	if rolled == DICE_ROLLS.size():
		tip = "Tough luck, 1's lose you %d gold" % -dice.pays[0]
		point_at(game.button, Vector2.UP)
		return
	wants_action = true
	point_at(dice, Vector2.RIGHT)
	match rolled:
		0:
			tip = "Feeling lucky? Click the die"
		1:
			tip = "A 6 wins %d gold. Roll again" % dice.pays[5]
		2:
			tip = "Another 6! One more time"


func ready_to_start() -> void:
	tip = "Start the next wave when you're ready"
	point_at(game.button, Vector2.UP)


# Points at the shop first, then at the first free spot. No spots means anywhere.
func ask_for(id: String, spots: Array, place_tip: String, is_free: bool, pick_tip: String = "") -> void:
	var index := index_of(id)
	if not is_free and game.gold < placer.cost_of(index):
		return
	wants_action = true
	if is_free:
		free_items.append(index)
	if placer.selected == index:
		tip = place_tip
		can_place_anywhere = spots.is_empty()
		for spot: Vector2i in spots:
			if placer.can_place(spot):
				point_at_tile(spot)
				placer.next_is_free = is_free
				break
		return
	tip = pick_tip if pick_tip != "" else PICK_TIPS[id]
	placer.pick(null)  # Its panel hides the shop.
	if game.shop.is_open:
		point_at(game.shop.items.get_child(index), Vector2.DOWN)
	else:
		point_at(game.shop.fold_button, Vector2.LEFT)


# A nest on the lake is too far from the path.
func teach_flight(vulture: Node2D) -> void:
	wants_action = true
	if placer.picked == vulture:
		tip = "Choose Middle of the map, so it flies over the path"
		point_at(game.defence_panel.middle_button, Vector2.LEFT)
	else:
		tip = "Now click the nest"
		point_at_tile(cell_of(vulture))


func point_at(control: Control, side: Vector2) -> void:
	if control.is_visible_in_tree():
		target = control.get_global_rect()
		arrow_side = side


func point_at_tile(cell: Vector2i) -> void:
	var tile := Rect2(placer.cell_center(cell) - Vector2(32, 32), Vector2(64, 64))
	target = get_viewport().canvas_transform * tile
	arrow_side = Vector2.UP if target.position.y > ARROW_GAP * 2.0 else Vector2.DOWN
	target_is_tile = true


# Automatic waves wait until the new defence is placed.
func hold_auto_waves() -> void:
	if not game.button.visible:
		is_holding_auto = false
	elif wants_action and not game.auto_timer.is_stopped():
		game.auto_timer.stop()
		is_holding_auto = true
	elif is_holding_auto and not wants_action:
		is_holding_auto = false
		if game.auto_toggle.button_pressed:
			game.auto_timer.start()


func move_arrow() -> void:
	pointer.visible = target.has_area()
	pointer.position = target.get_center() + arrow_side * (target.size / 2.0 + Vector2.ONE * ARROW_GAP)
	pointer.rotation = (-arrow_side).angle() - PI / 2.0


func _draw() -> void:
	if target_is_tile:
		draw_rect(target, GOLD, false, 2.0)
