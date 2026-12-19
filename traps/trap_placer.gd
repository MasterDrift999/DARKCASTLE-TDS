extends Node2D

signal selection_changed(index: int)

signal inspected_changed(defence: Node2D)

const DEFENCES: Array[Dictionary] = [
	{
		"name": "Spike trap",
		"cost": 10,
		"on_path": true,
		"scene": preload("res://traps/spike_trap.tscn"),
		"icon": preload("res://traps/spike_trap_icon.tres"),
		"tip": "Goes on the path.\nStabs everyone standing on it.",
		"upgrades": [
			{"name": "Sharper spikes", "cost": 15, "text": "Damage 5 to 8", "property": "damage", "value": 8},
			{"name": "Quick springs", "cost": 30, "text": "Stabs every 1 second, not 1.5", "property": "cooldown", "value": 1.0},
		],
	},
	{
		"name": "Goblin",
		"cost": 20,
		"on_path": false,
		"scene": preload("res://minions/goblin.tscn"),
		"icon": preload("res://minions/goblin.png"),
		"tip": "Goes on the stone.\nThrows rocks at one enemy at a time.",
		"upgrades": [
			{"name": "Bigger rocks", "cost": 25, "text": "Damage 5 to 8", "property": "damage", "value": 8},
			{"name": "Second wind", "cost": 40, "text": "Throws every 0.6 seconds, not 1", "property": "cooldown", "value": 0.6},
		],
	},
	{
		"name": "Curse totem",
		"cost": 30,
		"on_path": false,
		"scene": preload("res://traps/curse_totem.tscn"),
		"icon": preload("res://traps/curse_totem.png"),
		"tip": "Goes on the stone.\nHurts every enemy in range.",
		"upgrades": [
			{"name": "Louder whispers", "cost": 30, "text": "Reaches a third further", "property": "reach", "value": 200.0},
			{"name": "Nastier curse", "cost": 45, "text": "Damage 5 to 9", "property": "damage", "value": 9},
		],
	},
	{
		"name": "Slime pit",
		"cost": 15,
		"on_path": true,
		"scene": preload("res://traps/slime_pit.tscn"),
		"icon": preload("res://traps/slime_pit.png"),
		"tip": "Goes on the path.\nDoes no damage, but slows enemies to half speed.",
		"upgrades": [
			{"name": "Stickier slime", "cost": 15, "text": "Slow lasts 2.5 seconds, not 1", "property": "slow_time", "value": 2.5},
			{"name": "Thicker slime", "cost": 30, "text": "Slows to a third of normal speed", "property": "slow_multiplier", "value": 0.33},
		],
	},
]

const PATH_TILES: Array[Vector2i] = [Vector2i(2, 0), Vector2i(3, 0)]
const STONE_TILES: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]

var selected: int = -1
var selected_reach: float = 0.0
var mouse_cell: Vector2i
var inspected: Node2D = null

@onready var game: Node2D = $".."
@onready var tiles: TileMapLayer = $"../Map1/Tiles"
@onready var preview: Sprite2D = $Preview


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		select(-1)
		inspect(null)
	if not event is InputEventMouse:
		return

	var mouse_position: Vector2 = to_global(make_input_local(event).position)
	mouse_cell = tiles.local_to_map(tiles.to_local(mouse_position))

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			select(-1)
			inspect(null)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			inspect(defence_at(mouse_cell))
			if can_place(mouse_cell) and game.spend_gold(DEFENCES[selected]["cost"]):
				place(mouse_cell)


func toggle_selected(index: int) -> void:
	inspect(null)
	select(-1 if index == selected else index)


func select(index: int) -> void:
	selected = index
	selected_reach = 0.0
	if selected != -1:
		preview.texture = DEFENCES[selected]["icon"]
		var sample: Node = DEFENCES[selected]["scene"].instantiate()
		if "reach" in sample:
			selected_reach = sample.reach
		sample.free()
	selection_changed.emit(selected)


func inspect(defence: Node2D) -> void:
	inspected = defence
	inspected_changed.emit(inspected)


func next_upgrade(defence: Node2D) -> Dictionary:
	var upgrades: Array = info_for(defence)["upgrades"]
	var bought: int = defence.get_meta("upgrades_bought")
	return upgrades[bought] if bought < upgrades.size() else {}


func info_for(defence: Node2D) -> Dictionary:
	return DEFENCES[defence.get_meta("index")]


func upgrade_inspected() -> void:
	if inspected == null:
		return
	var upgrade := next_upgrade(inspected)
	if upgrade.is_empty() or not game.spend_gold(upgrade["cost"]):
		return

	inspected.set(upgrade["property"], upgrade["value"])
	var bought: int = inspected.get_meta("upgrades_bought") + 1
	inspected.set_meta("upgrades_bought", bought)
	add_gold_mark(inspected, bought)
	inspected_changed.emit(inspected)


func add_gold_mark(defence: Node2D, number: int) -> void:
	var mark := ColorRect.new()
	mark.color = Color(1, 0.8, 0.2)
	mark.size = Vector2(12, 12)
	mark.position = Vector2(-30 + (number - 1) * 16, 18)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	defence.add_child(mark)


func _process(_delta: float) -> void:
	var over_a_button := get_viewport().gui_get_hovered_control() != null
	preview.visible = can_place(mouse_cell) and not over_a_button
	if preview.visible:
		preview.global_position = cell_center(mouse_cell)
		if game.gold >= DEFENCES[selected]["cost"]:
			preview.modulate = Color(1, 1, 1, 0.6)
		else:
			preview.modulate = Color(1, 0.2, 0.2, 0.6)
	queue_redraw()


func _draw() -> void:
	if preview.visible and selected_reach > 0.0:
		draw_range(preview.position, selected_reach)
	if inspected != null:
		draw_rect(Rect2(inspected.position - Vector2(32, 32), Vector2(64, 64)), Color(1, 0.8, 0.2), false, 4.0)
		if "reach" in inspected:
			draw_range(inspected.position, inspected.reach)


func draw_range(center: Vector2, reach: float) -> void:
	draw_circle(center, reach, Color(1, 1, 1, 0.12))
	draw_arc(center, reach, 0.0, TAU, 64, Color(1, 1, 1, 0.5), 3.0)


func can_place(cell: Vector2i) -> bool:
	if selected == -1:
		return false
	var allowed := PATH_TILES if DEFENCES[selected]["on_path"] else STONE_TILES
	if not tiles.get_cell_atlas_coords(cell) in allowed:
		return false
	return defence_at(cell) == null


func defence_at(cell: Vector2i) -> Node2D:
	for trap: Node2D in get_tree().get_nodes_in_group("traps"):
		if tiles.local_to_map(tiles.to_local(trap.global_position)) == cell:
			return trap
	return null


func place(cell: Vector2i) -> void:
	var defence: Node2D = DEFENCES[selected]["scene"].instantiate()
	defence.set_meta("index", selected)
	defence.set_meta("upgrades_bought", 0)
	add_child(defence)
	defence.global_position = cell_center(cell)


func cell_center(cell: Vector2i) -> Vector2:
	return tiles.to_global(tiles.map_to_local(cell))
