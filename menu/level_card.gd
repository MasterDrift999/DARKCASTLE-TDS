extends Button
## A level to pick in the main menu. Levels that aren't made yet are locked.

const Balance := preload("res://balance.gd")
const Levels := preload("res://maps/levels.gd")

const LOCKED_COLOR := Color(0.6, 0.6, 0.65)

@onready var number_label: Label = $Rows/NumberLabel
@onready var picture: TextureRect = $Rows/Picture
@onready var name_label: Label = $Rows/NameLabel
@onready var waves_label: Label = $Rows/WavesLabel
@onready var chains: Control = $Chains


func show_level(level: int) -> void:
	number_label.text = str(level)
	if level not in Levels.LEVELS:
		lock()
		return
	picture.texture = load(Levels.LEVELS[level]["picture"])
	name_label.text = Levels.LEVELS[level]["name"]
	waves_label.text = "%d waves" % Balance.data["levels"][str(level)]["wave_count"]


func lock() -> void:
	disabled = true
	chains.show()
	self_modulate = LOCKED_COLOR
	number_label.modulate = LOCKED_COLOR
	for part: Control in [picture, name_label, waves_label]:
		part.hide()
