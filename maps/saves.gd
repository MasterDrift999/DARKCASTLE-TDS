extends RefCounted
## One unfinished game per level, saved between waves.

const Balance := preload("res://balance.gd")
const Levels := preload("res://maps/levels.gd")

## Continued by the next level that opens, empty for a new game.
static var picked: Dictionary = {}


static func file_of(level: int) -> String:
	return "user://level_%d.json" % level


## Empty if there is none, or if the file is broken.
static func read(level: int) -> Dictionary:
	var json := JSON.new()
	var file := FileAccess.open(file_of(level), FileAccess.READ)
	if file == null or json.parse(file.get_as_text()) != OK:
		return {}
	# Medium's old name.
	if json.data is Dictionary and json.data.get("difficulty") == "normal":
		json.data["difficulty"] = "medium"
	return json.data if is_good(json.data, level) else {}


static func is_good(data: Variant, level: int) -> bool:
	if not data is Dictionary or not data.get("defences") is Array:
		return false
	for key: String in ["wave", "gold", "health", "shared_kills"]:
		if not data.get(key) is float:
			return false
	var info: Dictionary = Balance.data["levels"][str(level)]
	return (data["wave"] >= 1 and data["wave"] < info["wave_count"]
			and data["health"] >= 1 and data["health"] <= info["door_max_health"]
			and data.get("difficulty") in Levels.DIFFICULTIES
			and data["defences"].all(is_good_defence))


static func is_good_defence(saved: Variant) -> bool:
	return (saved is Dictionary and saved.get("id") in Balance.data["defences"]
			and saved.get("x") is float and saved.get("y") is float)


# Renamed at the end, so a crash halfway can't break the old save.
static func write(level: int, data: Dictionary) -> void:
	var new_file := file_of(level) + ".new"
	var file := FileAccess.open(new_file, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data))
	file.close()
	DirAccess.rename_absolute(new_file, file_of(level))


static func delete(level: int) -> void:
	if FileAccess.file_exists(file_of(level)):
		DirAccess.remove_absolute(file_of(level))


## Back to how a new player starts.
static func reset() -> void:
	for level: int in Levels.LEVELS:
		delete(level)
	Levels.save("beaten", 0)
	Levels.save("all_unlocked", false)


static func pick(level: int) -> void:
	picked = read(level)
	if not picked.is_empty():
		Levels.choose_difficulty(picked["difficulty"])


static func take_picked() -> Dictionary:
	var data := picked
	picked = {}
	return data
