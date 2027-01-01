extends Control
## Panel for the picked defence: upgrades, targets, flight and selling.

## In the order of the buttons.
const AIMS: Array[String] = ["far", "close", "strongest"]
const NOT_PICKED := Color(1, 1, 1, 0.55)
const WHITE := Color(1, 1, 1)
const GOLD := Color(1, 0.86, 0.42)
const CHOIR := 1  # The totem's second path.

var is_at_side: bool = false

@onready var placer: Node2D = $"../../../Traps"
@onready var shop: Control = $"../Shop"
@onready var row: BoxContainer = $Panel/Row
@onready var icon: TextureRect = $Panel/Row/Title/Icon
@onready var name_label: Label = $Panel/Row/Title/NameLabel
@onready var paths: Control = $Panel/Row/Paths
@onready var choir_label: Label = $Panel/Row/Paths/Path2/ChoirLabel
@onready var aim: Control = $Panel/Row/Aim
@onready var aim_buttons: Control = $Panel/Row/Aim/Buttons
@onready var flight: BoxContainer = $Panel/Row/Flight
@onready var middle_button: Button = $Panel/Row/Flight/Middle
@onready var nest_button: Button = $Panel/Row/Flight/Nest
@onready var sell_button: Button = $Panel/Row/Sell
@onready var back_button: Button = $Panel/Row/Back


func _ready() -> void:
	placer.picked_changed.connect(show_defence)
	sell_button.pressed.connect(placer.sell_picked)
	back_button.pressed.connect(placer.pick.bind(null))
	middle_button.pressed.connect(choose_flight.bind(false))
	nest_button.pressed.connect(choose_flight.bind(true))
	for index in AIMS.size():
		aim_buttons.get_child(index).pressed.connect(choose_aim.bind(AIMS[index]))
	for index in paths.get_child_count():
		paths.get_child(index).pressed.connect(placer.upgrade_picked.bind(index))


## In place of the shop, for levels with upgrades or doors at the bottom.
func move_to_side() -> void:
	is_at_side = true
	set_anchors_preset(PRESET_TOP_RIGHT)
	offset_left = -228.0
	offset_right = 0.0
	offset_top = 8.0
	offset_bottom = 8.0
	row.vertical = true
	back_button.reparent(row.get_node("Title"))
	back_button.size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_END
	visibility_changed.connect(func(): shop.visible = not visible)
	row.add_theme_constant_override("separation", 8)
	flight.vertical = true


func show_defence(defence: Node2D) -> void:
	visible = defence != null
	if defence == null:
		return
	var info: Dictionary = placer.info_of(defence)
	name_label.text = info["name"]
	sell_button.text = "Sell for %d" % placer.sell_price(defence)

	var upgrades: Node2D = placer.upgrades_of(defence)
	icon.texture = upgrades.icon if upgrades != null and upgrades.icon != null else info["icon"]
	paths.visible = upgrades != null
	if upgrades != null:
		for index in paths.get_child_count():
			paths.get_child(index).show_path(upgrades, index)
		show_affordable(placer.game.gold)
	show_choir(defence, upgrades)

	aim.visible = upgrades != null and "aim" in defence
	if aim.visible:
		for index in AIMS.size():
			var button: Button = aim_buttons.get_child(index)
			button.set_pressed_no_signal(defence.aim == AIMS[index])
			button.modulate = Color.WHITE if button.button_pressed else NOT_PICKED

	flight.visible = defence.has_method("fly_around_nest")
	if flight.visible:
		middle_button.set_pressed_no_signal(not defence.around_nest)
		nest_button.set_pressed_no_signal(defence.around_nest)


# The Choir's range, not the current one.
func show_choir(defence: Node2D, upgrades: Node2D) -> void:
	choir_label.visible = upgrades != null and defence.has_method("choir") and not upgrades.is_locked(CHOIR)
	paths.add_theme_constant_override("separation", 30 if choir_label.visible else 6)
	if choir_label.visible:
		var count: int = defence.totems_within(upgrades.at_full(CHOIR, "reach"))
		var needed := roundi(upgrades.at_full(CHOIR, "choir_max") / upgrades.at_full(CHOIR, "choir_bonus"))
		choir_label.text = "Totems in range: %d / %d" % [count, needed]
		choir_label.add_theme_color_override("font_color", GOLD if count >= needed else WHITE)


func choose_aim(target: String) -> void:
	placer.picked.aim = target
	show_defence(placer.picked)


func choose_flight(around_nest: bool) -> void:
	placer.picked.fly_around_nest(around_nest)
	show_defence(placer.picked)


func show_affordable(gold: int) -> void:
	for button in paths.get_children():
		button.show_affordable(gold)
