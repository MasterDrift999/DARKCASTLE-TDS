extends Node2D
## Places defences with the mouse. Placed defences become children of this node.

signal selection_changed(index: int)

signal picked_changed(defence: Node2D)

const Balance := preload("res://balance.gd")
const Levels := preload("res://maps/levels.gd")
const Upgrades := preload("res://traps/upgrades.gd")
const Vulture := preload("res://minions/vulture.gd")

## Shop entries. Numbers live in balance.json under balance_id.
## on_path: goes on the path (true) or the stone around it (false).
const DEFENCES: Array[Dictionary] = [
	{
		"name": "Spike trap",
		"balance_id": "spike_trap",
		"on_path": true,
		"scene": preload("res://traps/spike_trap.tscn"),
		"icon": preload("res://traps/spike_trap_icon.tres"),
		"tip": "Goes on the path.\nStabs everyone triggering it.\nPhysical damage.",
	},
	{
		"name": "Goblin",
		"balance_id": "goblin",
		"on_path": false,
		"scene": preload("res://minions/goblin.tscn"),
		"icon": preload("res://minions/goblin.png"),
		"tip": "Goes on the ground.\nShoots rocks at enemies.\nPhysical damage.",
	},
	{
		"name": "Slime pit",
		"balance_id": "slime_pit",
		"on_path": true,
		"scene": preload("res://traps/slime_pit.tscn"),
		"icon": preload("res://traps/slime_pit.png"),
		"tip": "Goes on the path.\nSlows enemies.\nMagic damage when upgraded.",
	},
	{
		"name": "Vulture",
		"balance_id": "vulture",
		"on_path": false,
		"scene": preload("res://minions/vulture.tscn"),
		"icon": preload("res://minions/vulture_icon.tres"),
		"tip": "Goes on the ground.\nDrops eggs on the path.\nCircles his nest or the middle of the map.\nPhysical damage.",
	},
	{
		"name": "Warlock",
		"balance_id": "warlock",
		"on_path": false,
		"scene": preload("res://minions/warlock.tscn"),
		"icon": preload("res://minions/warlock.png"),
		"tip": "Goes on the ground.\nCasts orbs at enemies.\nCan see cloaked enemies.\nMagic damage.",
	},
	{
		"name": "Totem",
		"balance_id": "curse_totem",
		"on_path": false,
		"scene": preload("res://traps/curse_totem.tscn"),
		"icon": preload("res://traps/curse_totem.png"),
		"tip": "Goes on the ground.\nHurts enemies in range.\nMagic damage.",
	},
]

## Tiles that count as path and as stone, in the top row of the tile pictures.
## Road, drawbridge and gateway count as path; the castle wall as stone.
const PATH_TILES: Array[Vector2i] = [
	Vector2i(2, 0), Vector2i(3, 0), Vector2i(12, 0), Vector2i(13, 0), Vector2i(14, 0),
]
const STONE_TILES: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(9, 0), Vector2i(10, 0),
]
## The rows below it: the level's own floor and the wall with the windows.
## Under those are walls where nothing can be built.
const FLOOR_ROWS := Vector2i(1, 10)
## Snow and ice, only for levels with on_snow.
const SNOW_TILES: Array[Vector2i] = [
	Vector2i(6, 0), Vector2i(7, 0), Vector2i(16, 0), Vector2i(17, 0),
]
## Tower and snow levels only take defences inside this area, in tiles.
const ROOM := Rect2i(0, 0, 36, 20)

## Kept in a saved game, for the defences that have them.
const SAVED: Array[String] = ["aim", "rage_hits", "around_nest"]

var selected: int = -1  # -1 for none
var selected_reach: float = 0.0
var selected_flight_radius: float = 0.0
var picked: Node2D = null
var next_is_free: bool = false  # Set by the tutorial.
var hovered: Node2D = null

const HOVER_GLOW := Color(1.35, 1.35, 1.35)
var mouse_cell: Vector2i

@onready var game: Node2D = $".."
@onready var tiles: TileMapLayer = $"../Map/Tiles"
@onready var decorations: Node2D = $"../Map/Decorations"
@onready var preview: Sprite2D = $Preview


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		select(-1)
		pick(null)
	if not event is InputEventMouse:
		return

	var mouse_position: Vector2 = to_global(make_input_local(event).position)
	mouse_cell = tiles.local_to_map(tiles.to_local(mouse_position))

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			select(-1)
			pick(null)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var clicked := defence_at(mouse_cell)
			if clicked != null:
				select(-1)
				pick(null if clicked == picked else clicked)
				get_tree().call_group("clicks", "play")
			else:
				pick(null)
				if not can_place(mouse_cell):
					return
				if next_is_free or game.spend_gold(cost_of(selected)):
					place(mouse_cell)
					get_tree().call_group("clicks", "play")
				else:
					get_tree().call_group("sounds", "play", "Denied")


func toggle_selected(index: int) -> void:
	select(-1 if index == selected else index)
	if selected == -1 or can_afford():
		get_tree().call_group("clicks", "play")
	else:
		get_tree().call_group("sounds", "play", "Denied")


func pick(defence: Node2D) -> void:
	picked = defence
	picked_changed.emit(picked)


func sell_picked() -> void:
	var sold := picked
	pick(null)
	game.gold += sell_price(sold)
	game.update_labels()
	sold.queue_free()


func sell_price(defence: Node2D) -> int:
	var spent: int = Balance.data["defences"][defence.balance_id]["cost"]
	if upgrades_of(defence) != null:
		spent += upgrades_of(defence).gold_spent
	return roundi(spent * game.sell_value)


## Null in levels without upgrades.
func upgrades_of(defence: Node2D) -> Node2D:
	return defence.get_node_or_null("Upgrades")


func upgrade_picked(path: int) -> void:
	var next: Dictionary = upgrades_of(picked).next_on(path)
	if not next.is_empty() and game.spend_gold(next["cost"]):
		upgrades_of(picked).add(path)
		picked_changed.emit(picked)


func info_of(defence: Node2D) -> Dictionary:
	for info in DEFENCES:
		if info["balance_id"] == defence.balance_id:
			return info
	return {}


func select(index: int) -> void:
	if index != -1:
		pick(null)
	selected = index
	selected_reach = 0.0
	selected_flight_radius = 0.0
	if selected != -1:
		preview.texture = DEFENCES[selected]["icon"]
		# Temporary instance, just to read its range.
		var sample := new_defence(selected)
		if "reach" in sample:
			selected_reach = sample.reach
		if "nest_flight_radius" in sample:
			selected_flight_radius = sample.nest_flight_radius
		sample.free()
	selection_changed.emit(selected)


# Preview under the mouse, red when you can't afford it.
func _process(_delta: float) -> void:
	var over_a_button := get_viewport().gui_get_hovered_control() != null
	glow(null if over_a_button else defence_at(mouse_cell))
	preview.visible = can_place(mouse_cell) and not over_a_button
	if preview.visible:
		preview.global_position = cell_center(mouse_cell)
		if can_afford():
			preview.modulate = Color(1, 1, 1, 0.6)
		else:
			preview.modulate = Color(1, 0.2, 0.2, 0.6)
	queue_redraw()


func glow(defence: Node2D) -> void:
	if defence == hovered:
		return
	if is_instance_valid(hovered):
		hovered.modulate = Color.WHITE
	hovered = defence
	if hovered != null:
		hovered.modulate = HOVER_GLOW


func _draw() -> void:
	if picked != null:
		var gold := Color(1, 0.86, 0.42)
		draw_rect(Rect2(picked.position - Vector2(32, 32), Vector2(64, 64)), gold, false, 4.0)
		if "reach" in picked:
			draw_circle(picked.position, picked.reach, Color(1, 1, 1, 0.12))
			draw_arc(picked.position, picked.reach, 0.0, TAU, 64, Color(1, 1, 1, 0.5), 3.0)
		if "circle_radius" in picked:
			draw_arc(to_local(picked.center) + Vulture.HEIGHT, picked.circle_radius, 0.0, TAU, 96, Color(1, 1, 1, 0.5), 4.0)
	if preview.visible and selected_reach > 0.0:
		draw_circle(preview.position, selected_reach, Color(1, 1, 1, 0.12))
		draw_arc(preview.position, selected_reach, 0.0, TAU, 64, Color(1, 1, 1, 0.5), 3.0)
	if preview.visible and selected_flight_radius > 0.0:
		draw_arc(preview.position + Vulture.HEIGHT, selected_flight_radius, 0.0, TAU, 96, Color(1, 1, 1, 0.5), 4.0)


func cost_of(index: int) -> int:
	return Balance.data["defences"][DEFENCES[index]["balance_id"]]["cost"]


func can_afford() -> bool:
	return next_is_free or game.gold >= cost_of(selected)


func can_place(cell: Vector2i) -> bool:
	if selected == -1:
		return false
	var tile := tiles.get_cell_atlas_coords(cell)
	if DEFENCES[selected]["on_path"]:
		if not tile in PATH_TILES:
			return false
	elif not (tile in SNOW_TILES if Levels.info()["on_snow"] else is_stone(tile)):
		return false
	if (Levels.info()["centered"] or Levels.info()["on_snow"]) and not ROOM.has_point(cell):
		return false
	if is_covered(cell):
		return false

	return defence_at(cell) == null


func is_stone(tile: Vector2i) -> bool:
	return tile in STONE_TILES or (tile.y >= FLOOR_ROWS.x and tile.y <= FLOOR_ROWS.y)


## True under the entrance door, the windows and the forest.
func is_covered(cell: Vector2i) -> bool:
	var tile := Rect2(cell_center(cell) - Vector2(32, 32), Vector2(64, 64))
	for cover: Sprite2D in get_tree().get_nodes_in_group("no_building"):
		# A bit smaller, so tiles it barely touches stay free.
		if (cover.global_transform * cover.get_rect()).grow(-16.0).intersects(tile):
			return true
	return false


## The defence on a tile, or null.
func defence_at(cell: Vector2i) -> Node2D:
	for trap: Node2D in get_tree().get_nodes_in_group("traps"):
		if tiles.local_to_map(tiles.to_local(trap.global_position)) == cell:
			return trap
	return null


## With the numbers of this level.
func new_defence(index: int) -> Node2D:
	var defence: Node2D = DEFENCES[index]["scene"].instantiate()
	Balance.set_numbers(defence, game.defence_changes.get(defence.balance_id, {}), "defence_changes")
	return defence


func place(cell: Vector2i) -> Node2D:
	var defence := new_defence(selected)
	defence.position = to_local(cell_center(cell))
	add_child(defence)
	if game.has_upgrades and not Balance.data["defences"][defence.balance_id]["upgrades"].is_empty():
		var upgrades := Upgrades.new()
		upgrades.name = "Upgrades"
		defence.add_child(upgrades)

	for decoration: Node2D in decorations.get_children():
		if tiles.local_to_map(tiles.to_local(decoration.global_position)) == cell:
			decoration.queue_free()
	return defence


## Already there when the level starts, for free.
func place_ready_made(id: String, cell: Vector2i) -> Node2D:
	selected = DEFENCES.find_custom(func(info): return info["balance_id"] == id)
	var defence := place(cell) if can_place(cell) else null
	selected = -1
	return defence


func saved_defences() -> Array:
	return get_tree().get_nodes_in_group("traps").map(save_defence)


func save_defence(defence: Node2D) -> Dictionary:
	var cell := tiles.local_to_map(tiles.to_local(defence.global_position))
	var saved := {"id": defence.balance_id, "x": cell.x, "y": cell.y}
	var upgrades := upgrades_of(defence)
	if upgrades != null and upgrades.level > 0:
		saved["path"] = upgrades.path
		saved["level"] = upgrades.level
	for key in SAVED:
		if key in defence:
			saved[key] = defence.get(key)
	return saved


func load_defence(saved: Dictionary) -> void:
	var defence := place_ready_made(saved["id"], Vector2i(saved["x"], saved["y"]))
	if defence == null:
		return
	var upgrades := upgrades_of(defence)
	var path := clampi(saved.get("path", 0), 0, 1)
	for i in int(saved.get("level", 0)):
		if upgrades != null and not upgrades.next_on(path).is_empty():
			upgrades.add(path)
	for key in SAVED:
		if key in defence and saved.has(key):
			defence.set(key, saved[key])
	if "around_nest" in defence:
		defence.fly_around_nest(defence.around_nest)


func cell_center(cell: Vector2i) -> Vector2:
	return tiles.to_global(tiles.map_to_local(cell))


func is_path_at(spot: Vector2) -> bool:
	return tiles.get_cell_atlas_coords(tiles.local_to_map(tiles.to_local(spot))) in PATH_TILES


## Where vultures circle: the map's Middle marker, or the middle of its paths.
func path_center() -> Vector2:
	if game.has_node("Map/Middle"):
		return game.get_node("Map/Middle").global_position
	var path_cells := tiles.get_used_cells().filter(func(cell): return tiles.get_cell_atlas_coords(cell) in PATH_TILES)
	var area := Rect2i(path_cells[0], Vector2i.ZERO)
	for cell: Vector2i in path_cells:
		area = area.expand(cell)
	return (cell_center(area.position) + cell_center(area.end)) / 2.0
