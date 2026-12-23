extends RefCounted
## Loads balance.json and copies its numbers into matching variables.
## Usage: Balance.apply(self, "enemies", "knight")

const FILE := "res://balance.json"

## Keys in balance.json that aren't variables.
const OTHER_KEYS := ["cost", "point_cost", "upgrades"]

static var data: Dictionary = read_file()


static func read_file() -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(FILE)) != OK:
		push_error("balance.json has a typo near line %d: %s" % [json.get_error_line() + 1, json.get_error_message()])
		return {}
	return json.data


static func apply(object: Object, section: String, id: String = "") -> void:
	var numbers: Dictionary = data[section]
	if id != "":
		numbers = numbers[id]
	set_numbers(object, numbers, (section + " " + id).strip_edges())


static func set_numbers(object: Object, numbers: Dictionary, place: String) -> void:
	for key: String in numbers:
		if key in object:
			object.set(key, numbers[key])
		elif not key in OTHER_KEYS:
			push_error("balance.json: nothing called \"%s\" exists for %s. Is it a typo?" % [key, place])
