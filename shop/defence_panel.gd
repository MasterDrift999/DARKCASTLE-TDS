extends Control
## Panel for the picked defence: upgrade it, sell it, or set the vulture's flight.

var is_at_side: bool = false

@onready var placer: Node2D = $"../../../Traps"
@onready var shop: Control = $"../Shop"
@onready var row: BoxContainer = $Panel/Row
@onready var icon: TextureRect = $Panel/Row/Title/Icon
@onready var name_label: Label = $Panel/Row/Title/NameLabel
@onready var paths: Control = $Panel/Row/Paths
@onready var flight: BoxContainer = $Panel/Row/Flight
@onready var middle_button: Button = $Panel/Row/Flight/Middle
@onready var nest_button: Button = $Panel/Row/Flight/Nest
@onready var sell_button: Button = $Panel/Row/Sell


func _ready() -> void:
	placer.picked_changed.connect(show_defence)
	sell_button.pressed.connect(placer.sell_picked)
	middle_button.pressed.connect(choose_flight.bind(false))
	nest_button.pressed.connect(choose_flight.bind(true))
	for index in paths.get_child_count():
		paths.get_child(index).pressed.connect(placer.upgrade_picked.bind(index))


## In place of the shop, for levels with upgrades or doors at the bottom.
func move_to_side() -> void:
	is_at_side = true
	set_anchors_preset(PRESET_TOP_RIGHT)
	offset_left = -228.0
	offset_right = 0.0
	offset_top = 62.0
	offset_bottom = 62.0
	row.vertical = true
	visibility_changed.connect(func(): shop.visible = not visible)
	row.add_theme_constant_override("separation", 8)
	flight.vertical = true


func show_defence(defence: Node2D) -> void:
	visible = defence != null
	if defence == null:
		return
	var info: Dictionary = placer.info_of(defence)
	icon.texture = info["icon"]
	name_label.text = info["name"]
	sell_button.text = "Sell for %d" % placer.sell_price(defence)

	var upgrades: Node2D = placer.upgrades_of(defence)
	paths.visible = upgrades != null
	if upgrades != null:
		for index in paths.get_child_count():
			paths.get_child(index).show_path(upgrades, index)
		show_affordable(placer.game.gold)

	flight.visible = defence.has_method("fly_around_nest")
	if flight.visible:
		middle_button.set_pressed_no_signal(not defence.around_nest)
		nest_button.set_pressed_no_signal(defence.around_nest)


func choose_flight(around_nest: bool) -> void:
	placer.picked.fly_around_nest(around_nest)
	show_defence(placer.picked)


func show_affordable(gold: int) -> void:
	for button in paths.get_children():
		button.show_affordable(gold)
