class_name Settings
extends RefCounted
## Choices of the player. SaveGame keeps them between sessions.

const DEFAULTS: Dictionary = {"sound": true, "shake": true}

var values: Dictionary = DEFAULTS.duplicate()


## Whatever is missing or wrong goes back to its default.
static func from_data(data: Variant) -> Settings:
	var settings := Settings.new()
	for key: String in DEFAULTS:
		if data is Dictionary and data.get(key) is bool:
			settings.values[key] = data[key]
	return settings


func is_on(key: String) -> bool:
	return values[key]


func toggle(key: String) -> void:
	values[key] = not values[key]
