extends CenterContainer
## Henry's health bar. main.gd calls track() when he spawns.

const GAP := 6.0

## Pushed up while the bar shows (the sell panel).
@export var push_up: Control

var boss: Node = null
var push_up_top: float
var push_up_bottom: float

@onready var bar: ProgressBar = $Bar


func _ready() -> void:
	push_up_top = push_up.offset_top
	push_up_bottom = push_up.offset_bottom
	visibility_changed.connect(_on_visibility_changed)


func track(enemy: Node) -> void:
	boss = enemy
	show()
	_process(0.0)


func _process(_delta: float) -> void:
	if not is_instance_valid(boss) or boss.is_queued_for_deletion():
		boss = null
		hide()
		return
	bar.max_value = boss.max_health
	bar.value = boss.health


func _on_visibility_changed() -> void:
	var lift := size.y + GAP if visible else 0.0
	push_up.offset_top = push_up_top - lift
	push_up.offset_bottom = push_up_bottom - lift
