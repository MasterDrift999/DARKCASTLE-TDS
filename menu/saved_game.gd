extends VBoxContainer
## Continue or start again, for a level with a saved game.

signal continued(level: int)
signal restarted(level: int)
signal closed

const Balance := preload("res://balance.gd")
const Levels := preload("res://maps/levels.gd")

var level: int
var game: Dictionary

@onready var title: Label = $Title
@onready var info: Label = $Info
@onready var choices: Control = $Choices
@onready var sure: Control = $Sure
@onready var continue_button: Button = $Choices/ContinueButton
@onready var restart_button: Button = $Choices/RestartButton
@onready var back_button: Button = $Choices/BackButton
@onready var yes_button: Button = $Sure/YesButton
@onready var no_button: Button = $Sure/NoButton


func _ready() -> void:
	continue_button.pressed.connect(func(): continued.emit(level))
	restart_button.pressed.connect(ask)
	back_button.pressed.connect(closed.emit)
	yes_button.pressed.connect(func(): restarted.emit(level))
	no_button.pressed.connect(func(): show_game(level, game))


func show_game(number: int, saved: Dictionary) -> void:
	level = number
	game = saved
	title.text = Levels.LEVELS[level]["name"]
	var waves: int = Balance.data["levels"][str(level)]["wave_count"]
	info.text = "Saved before wave %d of %d (%s)" % [saved["wave"] + 1, waves, saved["difficulty"]]
	choices.show()
	sure.hide()


func ask() -> void:
	title.text = "Are you sure?"
	info.text = "You will start again from wave 1 (%s)." % Levels.difficulty
	choices.hide()
	sure.show()
