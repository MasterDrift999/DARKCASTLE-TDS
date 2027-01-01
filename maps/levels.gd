extends RefCounted
## The playable levels, and which one was picked last.

const SETTINGS_FILE := "user://settings.cfg"
const FIRST := 1
## With the ones that aren't made yet.
const COUNT := 10

## Only the gold differs, see balance.json.
const DIFFICULTIES: Array[String] = ["easy", "normal", "hard"]

## doors_below: the doors are at the bottom, so the boss bar and sell panel move.
## centered: the room stays in the middle of a wide screen, with sky around it.
## on_snow: defences go on the snow and ice instead of the stone.
## ambience: soft sound in the background, a player in Audio/sounds.tscn.
## wave_sounds: played when that wave starts.
## upgrade_lesson: bought and upgraded there before wave 1, not free.
const LEVELS: Dictionary[int, Dictionary] = {
	1: {
		"name": "Snow forest",
		"map": "res://maps/level_1.tscn",
		"picture": "res://menu/level_1.png",
		"messages": preload("res://maps/wave_messages.gd").LEVEL_1,
		"defeat_message": "HenryTheHero is on his way to the DARKCASTLE...\nSomeone should probably warn the DARKLORD.",
		"doors_below": false,
		"centered": false,
		"on_snow": true,
		"ambience": "Wind",
		"wave_sounds": {5: "Howl1"},
		"has_tutorial": true,
	},
	2: {
		"name": "Castle front",
		"map": "res://maps/level_2.tscn",
		"picture": "res://menu/level_2.png",
		"messages": preload("res://maps/wave_messages.gd").LEVEL_2,
		"doors_below": false,
		"centered": false,
		"on_snow": false,
		"ambience": "Wind",
		"wave_sounds": {10: "Howl2"},
		"has_tutorial": false,
		"starts_with": {Vector2i(5, 12): "slime_pit"},
		"free_defences": {
			Vector2i(6, 10): "warlock",
			Vector2i(6, 14): "warlock",
			Vector2i(6, 12): "curse_totem",
		},
	},
	3: {
		"name": "Great Hall",
		"map": "res://maps/level_3.tscn",
		"picture": "res://menu/level_3.png",
		"messages": preload("res://maps/wave_messages.gd").LEVEL_3,
		"doors_below": true,
		"centered": true,
		"on_snow": false,
		"ambience": "Fireplace",
		"wave_sounds": {15: "Howl2"},
		"has_tutorial": false,
		"upgrade_lesson": {Vector2i(16, 9): "goblin"},
	},
	4: {
		"name": "Kitchen",
		"map": "res://maps/level_4.tscn",
		"picture": "res://menu/level_4.png",
		"messages": preload("res://maps/wave_messages.gd").LEVEL_4,
		"defeat_message": "HenryTheHero has breached the DARKCASTLE.",
		"doors_below": false,
		"centered": true,
		"on_snow": false,
		"ambience": "Fireplace",
		"wave_sounds": {15: "Howl2"},
		"has_tutorial": false,
	},
}

## Listed as coming soon until they're in LEVELS.
const PLANNED: Dictionary[int, String] = {
	5: "Armoury",
	6: "Library",
	7: "Alchemy lab",
	8: "Clock tower",
	9: "The DARKLORD's bedroom",
	10: "Top of the tower",
}
const ALSO_PLANNED: Array[String] = [
	"Game modifiers",
	"More enemies",
	"Endless mode",
	"More defences",
	"More bosses",
	"DARKLORD",
	"More story",
	"Steam 1.0 release",
	"Shortcuts",
]

## In Audio/Music, also for the levels that aren't made yet.
const SONGS: Dictionary[int, String] = {
	1: "level_01_snow_forest",
	2: "level_02_castle_front",
	3: "level_03_great_hall",
	4: "level_04_kitchen",
	5: "level_05_armoury",
	6: "level_06_library",
	7: "level_07_alchemy_lab",
	8: "level_08_clock_tower",
	9: "level_09_bedroom",
	10: "level_10_tower_top",
}

static var current: int = load_choice()
static var difficulty: String = load_difficulty()


static func load_choice() -> int:
	var level: int = read("game", "level", FIRST)
	return level if level in LEVELS else FIRST


static func load_difficulty() -> String:
	var choice: String = read("game", "difficulty", "normal")
	return choice if choice in DIFFICULTIES else "normal"


## The highest level beaten so far, 0 for none.
static func load_beaten() -> int:
	var level: int = read("game", "beaten", 0)
	return level if level >= 0 and level <= COUNT else 0


## The first level, and every level after one that's beaten.
static func is_unlocked(level: int) -> bool:
	return level in LEVELS and (level <= load_beaten() + 1 or read("game", "all_unlocked", false))


static func mark_beaten(level: int) -> void:
	if level > load_beaten():
		save("beaten", level)


## The fallback if the file is missing or broken, or holds something odd.
static func read(section: String, key: String, fallback: Variant) -> Variant:
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_FILE) != OK:
		return fallback
	var value: Variant = settings.get_value(section, key, fallback)
	return value if typeof(value) == typeof(fallback) else fallback


static func song_file(song: String) -> String:
	return "res://Audio/Music/%s.ogg" % song


static func files_of(level: int) -> Array[String]:
	return ["res://main.tscn", LEVELS[level]["map"], song_file(SONGS[level])]


static func choose(level: int) -> void:
	current = level
	save("level", level)


static func choose_difficulty(choice: String) -> void:
	difficulty = choice
	save("difficulty", choice)


static func save(key: String, value: Variant) -> void:
	store("game", key, value)


# Renamed at the end, so a crash halfway can't break the file.
static func store(section: String, key: String, value: Variant) -> void:
	var settings := ConfigFile.new()
	settings.load(SETTINGS_FILE)
	settings.set_value(section, key, value)
	if settings.save(SETTINGS_FILE + ".new") == OK:
		DirAccess.rename_absolute(SETTINGS_FILE + ".new", SETTINGS_FILE)


static func info() -> Dictionary:
	return LEVELS[current]
