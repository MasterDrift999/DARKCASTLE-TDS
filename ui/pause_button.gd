extends Button

var after_yes: Callable

@onready var pause_screen: Control = $"../PauseScreen"
@onready var choices: Control = $"../PauseScreen/Holder/Rows"
@onready var sure: Control = $"../PauseScreen/Holder/Sure"
@onready var reason: Label = $"../PauseScreen/Holder/Sure/Reason"
@onready var yes_button: Button = $"../PauseScreen/Holder/Sure/YesButton"
@onready var no_button: Button = $"../PauseScreen/Holder/Sure/NoButton"
@onready var retry_button: Button = $"../PauseScreen/Holder/Rows/RetryButton"
@onready var quit_button: Button = $"../PauseScreen/Holder/Rows/QuitButton"


func _ready() -> void:
	pressed.connect(_on_pressed)
	retry_button.pressed.connect(ask.bind("You will start again from wave 1.", retry))
	quit_button.pressed.connect(ask.bind("The game will close.", get_tree().quit))
	yes_button.pressed.connect(func(): after_yes.call())
	no_button.pressed.connect(show_choices)
	quit_button.visible = not OS.has_feature("web")


func _on_pressed() -> void:
	get_tree().paused = not get_tree().paused
	pause_screen.visible = get_tree().paused
	show_choices()
	queue_redraw()


func show_choices() -> void:
	choices.show()
	sure.hide()


func ask(what_happens: String, action: Callable) -> void:
	reason.text = what_happens
	after_yes = action
	choices.hide()
	sure.show()


func retry() -> void:
	get_tree().paused = false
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
