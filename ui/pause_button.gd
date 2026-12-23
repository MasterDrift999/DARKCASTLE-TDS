extends Button
## Pause button, pause menu, Settings and the Escape key.
## Process Mode is Always, so it works while paused.

## Screen shapes for Settings. Fixed shapes are letterboxed.
const SHAPES: Array = [
	["Fit window", 0, 0],
	["16:9", 16, 9],
	["16:10", 16, 10],
	["4:3", 4, 3],
	["21:9", 21, 9],
	["32:9", 32, 9],
]

const Levels := preload("res://maps/levels.gd")

var after_yes: Callable

# static: kept when Retry reloads the scene.
static var shape_index: int = 0
static var normal_size: Vector2i

@onready var pause_screen: Control = $"../PauseScreen"
@onready var choices: Control = $"../PauseScreen/Holder/Rows"
@onready var sure: Control = $"../PauseScreen/Holder/Sure"
@onready var reason: Label = $"../PauseScreen/Holder/Sure/Reason"
@onready var yes_button: Button = $"../PauseScreen/Holder/Sure/YesButton"
@onready var no_button: Button = $"../PauseScreen/Holder/Sure/NoButton"
@onready var resume_button: Button = $"../PauseScreen/Holder/Rows/ResumeButton"
@onready var retry_button: Button = $"../PauseScreen/Holder/Rows/RetryButton"
@onready var quit_button: Button = $"../PauseScreen/Holder/Rows/QuitButton"
@onready var settings_button: Button = $"../PauseScreen/Holder/Rows/SettingsButton"
@onready var settings: Control = $"../PauseScreen/Holder/Settings"
@onready var cheats_button: Button = $"../PauseScreen/Holder/Settings/CheatsButton"
@onready var level_row: Control = $"../PauseScreen/Holder/Settings/LevelRow"
@onready var shape_label: Label = $"../PauseScreen/Holder/Settings/ShapeRow/Shape"
@onready var game: Node = $"../.."
@onready var cheat_menu: Control = $"../CheatMenu"


func _ready() -> void:
	pressed.connect(_on_pressed)
	resume_button.pressed.connect(_on_pressed)
	retry_button.pressed.connect(ask.bind("You will start again from wave 1.", retry))
	quit_button.pressed.connect(ask.bind("The game will close.", get_tree().quit))
	yes_button.pressed.connect(func(): after_yes.call())
	no_button.pressed.connect(show_choices)
	settings_button.pressed.connect(show_settings)
	$"../PauseScreen/Holder/Rows/LevelLabel".text = "Level %d: %s" % [Levels.current, Levels.info()["name"]]
	add_level_buttons()
	cheats_button.pressed.connect(open_cheats)
	cheat_menu.hidden.connect(queue_redraw)
	$"../PauseScreen/Holder/Settings/DoneButton".pressed.connect(show_choices)
	$"../PauseScreen/Holder/Settings/ShapeRow/Back".pressed.connect(change_shape.bind(-1))
	$"../PauseScreen/Holder/Settings/ShapeRow/Next".pressed.connect(change_shape.bind(1))
	if normal_size == Vector2i.ZERO:
		normal_size = get_tree().root.content_scale_size
	shape_label.text = SHAPES[shape_index][0]
	# Browsers can't close the page, so no Quit on web.
	quit_button.visible = not OS.has_feature("web")


func _on_pressed() -> void:
	get_tree().paused = not get_tree().paused
	pause_screen.visible = get_tree().paused
	show_choices()
	queue_redraw()


# Escape first lets go of a selected defence (see trap_placer.gd).
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or not visible:
		return
	if cheat_menu.visible:
		cheat_menu.close()
	elif get_tree().paused and not choices.visible:
		show_choices()
	elif get_tree().paused or (game.placer.selected == -1 and game.placer.picked == null):
		_on_pressed()
	else:
		return
	get_viewport().set_input_as_handled()


func show_choices() -> void:
	choices.show()
	sure.hide()
	settings.hide()


func show_settings() -> void:
	choices.hide()
	settings.show()


func add_level_buttons() -> void:
	for level in Levels.LEVELS:
		var level_button := Button.new()
		level_button.text = "%d: %s" % [level, Levels.LEVELS[level]["name"]]
		level_button.custom_minimum_size = Vector2(190, 46)
		level_button.focus_mode = Control.FOCUS_NONE
		level_button.disabled = level == Levels.current
		level_button.pressed.connect(ask.bind("You will start level %d from wave 1." % level, play_level.bind(level)))
		level_row.add_child(level_button)


func play_level(level: int) -> void:
	Levels.choose(level)
	retry()


func open_cheats() -> void:
	pause_screen.hide()
	show_choices()
	cheat_menu.open()


func change_shape(step: int) -> void:
	shape_index = posmod(shape_index + step, SHAPES.size())
	shape_label.text = SHAPES[shape_index][0]
	var root := get_tree().root
	var wide: int = SHAPES[shape_index][1]
	var high: int = SHAPES[shape_index][2]
	if wide == 0:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = normal_size
	else:
		# Wider shapes add width, taller ones add height.
		var size := Vector2(normal_size)
		if float(wide) / high > size.x / size.y:
			size.x = roundf(size.y * wide / high)
		else:
			size.y = roundf(size.x * high / wide)
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		root.content_scale_size = Vector2i(size)
	game.fit_camera()


func ask(what_happens: String, action: Callable) -> void:
	reason.text = what_happens
	after_yes = action
	choices.hide()
	settings.hide()
	sure.show()


func retry() -> void:
	get_tree().paused = false  # Otherwise the reloaded game starts paused.
	get_tree().reload_current_scene()


func _draw() -> void:
	var cream := Color(0.98, 0.91, 0.74)
	var middle := size / 2.0
	if get_tree().paused:
		for i in 6:
			draw_rect(Rect2(middle + Vector2(-6 + i * 2, -12 + i * 2), Vector2(2, 24 - i * 4)), cream)
	else:
		draw_rect(Rect2(middle + Vector2(-8, -10), Vector2(6, 20)), cream)
		draw_rect(Rect2(middle + Vector2(2, -10), Vector2(6, 20)), cream)
