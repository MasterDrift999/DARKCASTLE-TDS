extends Button
## Pause button, pause menu, Settings and the Escape key.
## Process Mode is Always, so it works while paused.

const Levels := preload("res://maps/levels.gd")
const Saves := preload("res://maps/saves.gd")

var after_yes: Callable

@onready var pause_screen: Control = $"../PauseScreen"
@onready var choices: Control = $"../PauseScreen/Holder/Rows"
@onready var sure: Control = $"../PauseScreen/Holder/Sure"
@onready var reason: Label = $"../PauseScreen/Holder/Sure/Reason"
@onready var yes_button: Button = $"../PauseScreen/Holder/Sure/YesButton"
@onready var no_button: Button = $"../PauseScreen/Holder/Sure/NoButton"
@onready var resume_button: Button = $"../PauseScreen/Holder/Rows/ResumeButton"
@onready var retry_button: Button = $"../PauseScreen/Holder/Rows/RetryButton"
@onready var quit_button: Button = $"../PauseScreen/Holder/Rows/QuitButton"
@onready var menu_button: Button = $"../PauseScreen/Holder/Rows/MenuButton"
@onready var settings_button: Button = $"../PauseScreen/Holder/Rows/SettingsButton"
@onready var settings: Control = $"../PauseScreen/Holder/Settings"
@onready var game: Node = $"../../.."
@onready var cheat_menu: Control = $"../CheatMenu"


func _ready() -> void:
	pressed.connect(_on_pressed)
	resume_button.pressed.connect(_on_pressed)
	retry_button.pressed.connect(ask.bind("You will start again from wave 1.", retry))
	menu_button.pressed.connect(func(): ask(what_is_kept(), game.to_menu))
	quit_button.pressed.connect(func(): ask(what_is_kept(), quit))
	yes_button.pressed.connect(func(): after_yes.call())
	no_button.pressed.connect(show_choices)
	settings_button.pressed.connect(show_settings)
	$"../PauseScreen/Holder/Rows/LevelLabel".text = "Level %d: %s (%s)" % [Levels.current, Levels.info()["name"], Levels.difficulty]
	settings.cheats_button.pressed.connect(open_cheats)
	settings.cheats_button.visible = OS.is_debug_build()  # Not in the web version.
	cheat_menu.hidden.connect(queue_redraw)
	settings.back_button.pressed.connect(show_choices)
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


func open_cheats() -> void:
	pause_screen.hide()
	show_choices()
	cheat_menu.open()


func ask(what_happens: String, action: Callable) -> void:
	reason.text = what_happens
	after_yes = action
	choices.hide()
	settings.hide()
	sure.show()


# Nothing is saved before wave 1 is beaten.
func what_is_kept() -> String:
	var next: int = game.wave + 1 if game.button.visible else game.wave
	return "You can continue from wave %d later." % next if next > 1 else "This game will be lost."


func quit() -> void:
	game.save_game()
	get_tree().quit()


func retry() -> void:
	Saves.delete(Levels.current)
	get_tree().paused = false  # Otherwise the reloaded game starts paused.
	get_tree().reload_current_scene()


func _draw() -> void:
	var cream := Color(0.98, 0.91, 0.74)
	var middle := size / 2.0
	if get_tree().paused:
		for i in 6:
			draw_rect(Rect2(middle + Vector2(-9 + i * 3, -18 + i * 3), Vector2(3, 36 - i * 6)), cream)
	else:
		draw_rect(Rect2(middle + Vector2(-12, -15), Vector2(9, 30)), cream)
		draw_rect(Rect2(middle + Vector2(3, -15), Vector2(9, 30)), cream)
