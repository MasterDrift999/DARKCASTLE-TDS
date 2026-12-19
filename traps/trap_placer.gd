extends Node2D

const SPIKE_TRAP := preload("res://traps/spike_trap.tscn")

const PATH_TILES: Array[Vector2i] = [Vector2i(2, 0), Vector2i(3, 0)]

@onready var tiles: TileMapLayer = $"../Map1/Tiles"
@onready var preview: Sprite2D = $Preview


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return

	var mouse_position: Vector2 = to_global(make_input_local(event).position)
	var cell := tiles.local_to_map(tiles.to_local(mouse_position))

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if can_place(cell):
			place_trap(cell)

	preview.visible = can_place(cell)
	preview.global_position = cell_center(cell)


func can_place(cell: Vector2i) -> bool:
	if not tiles.get_cell_atlas_coords(cell) in PATH_TILES:
		return false

	for trap: Node2D in get_tree().get_nodes_in_group("traps"):
		if tiles.local_to_map(tiles.to_local(trap.global_position)) == cell:
			return false
	return true


func place_trap(cell: Vector2i) -> void:
	var trap := SPIKE_TRAP.instantiate()
	add_child(trap)
	trap.global_position = cell_center(cell)


func cell_center(cell: Vector2i) -> Vector2:
	return tiles.to_global(tiles.map_to_local(cell))
