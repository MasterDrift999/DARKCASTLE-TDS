extends Control
## Bottom bar for the picked defence: sell it, or set the vulture's flight.

@onready var placer: Node2D = $"../../Traps"
@onready var row: BoxContainer = $Panel/Row
@onready var icon: TextureRect = $Panel/Row/Icon
@onready var name_label: Label = $Panel/Row/NameLabel
@onready var flight: BoxContainer = $Panel/Row/Flight
@onready var middle_button: Button = $Panel/Row/Flight/Middle
@onready var nest_button: Button = $Panel/Row/Flight/Nest
@onready var sell_button: Button = $Panel/Row/Sell


func _ready() -> void:
	placer.picked_changed.connect(show_defence)
	sell_button.pressed.connect(placer.sell_picked)
	middle_button.pressed.connect(choose_flight.bind(false))
	nest_button.pressed.connect(choose_flight.bind(true))


## Under the shop, for levels with doors at the bottom.
func move_to_side() -> void:
	set_anchors_preset(PRESET_TOP_RIGHT)
	offset_left = -228.0
	offset_right = 0.0
	offset_top = 368.0
	offset_bottom = 640.0
	row.vertical = true
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flight.vertical = true


func show_defence(defence: Node2D) -> void:
	visible = defence != null
	if defence == null:
		return
	var info: Dictionary = placer.info_of(defence)
	icon.texture = info["icon"]
	name_label.text = info["name"]
	sell_button.text = "Sell for %d" % placer.sell_price(defence)

	flight.visible = defence.has_method("fly_around_nest")
	if flight.visible:
		middle_button.set_pressed_no_signal(not defence.around_nest)
		nest_button.set_pressed_no_signal(defence.around_nest)


func choose_flight(around_nest: bool) -> void:
	placer.picked.fly_around_nest(around_nest)
	show_defence(placer.picked)
