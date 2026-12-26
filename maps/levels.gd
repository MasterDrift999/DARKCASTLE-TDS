extends RefCounted
## The playable levels, and which one was picked last.

const SETTINGS_FILE := "user://settings.cfg"
const FIRST := 2
## With the ones that aren't made yet.
const COUNT := 10

## doors_below: the doors are at the bottom, so the boss bar and sell panel move.
## centered: the room stays in the middle of a wide screen, with sky around it.
const LEVELS: Dictionary[int, Dictionary] = {
	2: {
		"name": "Castle front",
		"map": "res://maps/level_2.tscn",
		"picture": "res://menu/level_2.png",
		"messages": preload("res://maps/wave_messages.gd").LEVEL_2,
		"doors_below": false,
		"centered": false,
	},
	3: {
		"name": "Great Hall",
		"map": "res://maps/level_3.tscn",
		"picture": "res://menu/level_3.png",
		"messages": preload("res://maps/wave_messages.gd").LEVEL_3,
		"doors_below": true,
		"centered": true,
	},
}

static var current: int = load_choice()


static func load_choice() -> int:
	var settings := ConfigFile.new()
	settings.load(SETTINGS_FILE)
	var level: int = settings.get_value("game", "level", FIRST)
	return level if level in LEVELS else FIRST


static func choose(level: int) -> void:
	current = level
	var settings := ConfigFile.new()
	settings.load(SETTINGS_FILE)
	settings.set_value("game", "level", level)
	settings.save(SETTINGS_FILE)


static func info() -> Dictionary:
	return LEVELS[current]
