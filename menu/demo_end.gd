extends Control
## Shown after the last level of the demo.

const Levels := preload("res://maps/levels.gd")

@onready var scroll: ScrollContainer = $Holder/Panel/Rows/Board/Scroll
@onready var list: Control = $Holder/Panel/Rows/Board/Scroll/Margin/List
@onready var example: Control = $Holder/Panel/Rows/Board/Scroll/Margin/List/Level
@onready var back_button: Button = $Holder/Panel/Rows/Buttons/BackButton
@onready var menu_button: Button = $Holder/Panel/Rows/Buttons/MenuButton


func _ready() -> void:
	for number: int in Levels.PLANNED:
		if not Levels.LEVELS.has(number):
			add_row("Level %d: %s" % [number, Levels.PLANNED[number]])
	for text in Levels.ALSO_PLANNED:
		add_row(text)
	example.free()


func add_row(text: String) -> void:
	var row := example.duplicate()
	row.get_node("NameLabel").text = text
	list.add_child(row)
