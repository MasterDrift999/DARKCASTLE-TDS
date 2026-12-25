extends Button
## A level to pick in the main menu.

const Balance := preload("res://balance.gd")
const Levels := preload("res://maps/levels.gd")

@onready var picture: TextureRect = $Rows/Picture
@onready var name_label: Label = $Rows/NameLabel
@onready var waves_label: Label = $Rows/WavesLabel


func show_level(level: int) -> void:
	picture.texture = load(Levels.LEVELS[level]["picture"])
	name_label.text = Levels.LEVELS[level]["name"]
	waves_label.text = "%d waves" % Balance.data["levels"][str(level)]["wave_count"]
