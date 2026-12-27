extends Button
## One upgrade path in the defence panel: its next upgrade, or why there is none.

const EMPTY_DOT := Color(0.1, 0.06, 0.05)
const GREY := Color(1, 1, 1, 0.45)

var cost: int = 0  # 0 when there is nothing to buy.
var level: int = 0
var dot_color: Color

@onready var path_label: Label = $PathLabel
@onready var name_label: Label = $NameLabel
@onready var effect_label: Label = $EffectLabel
@onready var cost_row: Control = $CostRow
@onready var cost_label: Label = $CostRow/CostLabel


func show_path(upgrades: Node2D, index: int) -> void:
	var next: Dictionary = upgrades.next_on(index)
	level = upgrades.level_of(index)
	dot_color = upgrades.DOT_COLORS[index]
	path_label.text = upgrades.paths[index]["path"]
	cost = int(next.get("cost", 0))
	cost_label.text = str(cost)
	cost_row.visible = cost > 0
	if not next.is_empty():
		name_label.text = next["name"]
		effect_label.text = next["text"]
	elif upgrades.is_locked(index):
		name_label.text = "Locked"
		effect_label.text = "The other path was picked"
	else:
		name_label.text = "Fully upgraded"
		effect_label.text = ""
	queue_redraw()


func show_affordable(gold: int) -> void:
	disabled = cost == 0 or gold < cost
	modulate = GREY if disabled and level < 3 else Color.WHITE


# Disabled buttons still get the mouse.
func _gui_input(event: InputEvent) -> void:
	if disabled and cost > 0 and event is InputEventMouseButton \
			and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_tree().call_group("sounds", "play", "Denied")


func _draw() -> void:
	for i in 3:
		var spot := Vector2(size.x - 46.0 + i * 15.0, 19.0)
		draw_circle(spot, 6.0, EMPTY_DOT)
		if i < level:
			draw_circle(spot, 4.0, dot_color)
