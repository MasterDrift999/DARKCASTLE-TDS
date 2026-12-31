extends Button
## A level to pick in the main menu. Locked until the level before it is beaten.

const Balance := preload("res://balance.gd")
const Levels := preload("res://maps/levels.gd")
const Saves := preload("res://maps/saves.gd")

const LOCKED_COLOR := Color(0.6, 0.6, 0.65)

@onready var number_label: Label = $Rows/NumberLabel
@onready var picture: TextureRect = $Rows/Picture
@onready var name_label: Label = $Rows/NameLabel
@onready var waves_label: Label = $Rows/WavesLabel
@onready var chains: Control = $Chains


func show_level(level: int) -> void:
	number_label.text = str(level)
	if not Levels.is_unlocked(level):
		lock()
		if level in Levels.LEVELS:
			tooltip_text = "Beat level %d first" % (level - 1)
		return
	picture.texture = load(Levels.LEVELS[level]["picture"])
	name_label.text = Levels.LEVELS[level]["name"]
	var waves: int = Balance.data["levels"][str(level)]["wave_count"]
	var saved := Saves.read(level)
	waves_label.text = "%d waves" % waves if saved.is_empty() else "Wave %d of %d" % [saved["wave"] + 1, waves]


func lock() -> void:
	disabled = true
	chains.show()
	self_modulate = LOCKED_COLOR
	number_label.modulate = LOCKED_COLOR
	for part: Control in [picture, name_label, waves_label]:
		part.hide()
