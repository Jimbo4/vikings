class_name Settings
extends RefCounted
## Choices of the player, kept between sessions. The file is not trusted: whatever
## is missing or wrong goes back to its default.

const FILE := "user://settings.json"
const DEFAULTS: Dictionary = {"sound": true, "shake": true}

var values: Dictionary = DEFAULTS.duplicate()

## Empty for tests and tools, which leave no trace.
var _path: String = ""


static func open(path: String = FILE) -> Settings:
	var settings := Settings.new()
	settings._path = path
	if not FileAccess.file_exists(path):
		return settings
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return settings
	for key: String in DEFAULTS:
		if json.data.get(key) is bool:
			settings.values[key] = json.data[key]
	return settings


func is_on(key: String) -> bool:
	return values[key]


func toggle(key: String) -> void:
	values[key] = not values[key]
	if _path == "":
		return
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		push_warning("%s: %s" % [_path, error_string(FileAccess.get_open_error())])
		return
	file.store_string(JSON.stringify(values))
