extends Control
## The folding shop panel.

signal item_clicked(index: int)

const Placer := preload("res://traps/trap_placer.gd")
const SHOP_ITEM := preload("res://shop/shop_item.tscn")

var costs: Array[int] = []
var free_items: Array[int] = []  # Shown as 0, set by the tutorial.
var is_open: bool = true

@onready var fold_button: Button = $FoldButton
@onready var panel: Control = $Panel
@onready var items: GridContainer = $Panel/Items


func _ready() -> void:
	fold_button.pressed.connect(_on_fold_button_pressed)


func setup(defences: Array[Dictionary], defence_costs: Array[int]) -> void:
	costs = defence_costs
	for index in defences.size():
		var defence := defences[index]
		var item := SHOP_ITEM.instantiate()
		item.get_node("Icon").texture = defence["icon"]
		item.get_node("NameLabel").text = defence["name"]
		item.get_node("CostRow/CostLabel").text = str(costs[index])
		item.tooltip_text = defence["tip"]
		item.pressed.connect(item_clicked.emit.bind(index))
		items.add_child(item)


## Hides the rest and shrinks the panel around what's left.
func sell_only(ids: Array) -> void:
	for index in items.get_child_count():
		items.get_child(index).visible = Placer.DEFENCES[index]["balance_id"] in ids
	panel.offset_bottom = 0.0


## Presses in the picked item; -1 for none.
func show_selected(index: int) -> void:
	for i in items.get_child_count():
		items.get_child(i).set_pressed_no_signal(i == index)


func show_free(indexes: Array[int], gold: int) -> void:
	if indexes == free_items:
		return
	free_items = indexes
	for i in items.get_child_count():
		items.get_child(i).get_node("CostRow/CostLabel").text = "0" if i in free_items else str(costs[i])
	show_affordable(gold)


func show_affordable(gold: int) -> void:
	for i in items.get_child_count():
		var can_afford := i in free_items or gold >= costs[i]
		items.get_child(i).modulate = Color.WHITE if can_afford else Color(1, 1, 1, 0.45)


func _on_fold_button_pressed() -> void:
	is_open = not is_open
	fold_button.text = "»" if is_open else "«"
	var hidden_width := 0.0 if is_open else panel.size.x
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "offset_left", hidden_width - size.x, 0.25)
	tween.tween_property(self, "offset_right", hidden_width, 0.25)
