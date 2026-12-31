extends Control
## Shown after the last level of the demo.

const Levels := preload("res://maps/levels.gd")

@onready var scroll: ScrollContainer = $Holder/Panel/Rows/Scroll
@onready var list: Control = $Holder/Panel/Rows/Scroll/List
@onready var example: Control = $Holder/Panel/Rows/Scroll/List/Level
@onready var back_button: Button = $Holder/Panel/Rows/Buttons/BackButton
@onready var menu_button: Button = $Holder/Panel/Rows/Buttons/MenuButton


func _ready() -> void:
	for number: int in Levels.PLANNED:
		if not Levels.LEVELS.has(number):
			var row := example.duplicate()
			row.get_node("Row/NameLabel").text = "Level %d: %s" % [number, Levels.PLANNED[number]]
			list.add_child(row)
	example.free()
