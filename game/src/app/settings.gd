class_name Settings
extends RefCounted
## Choices of the player. SaveGame keeps them between sessions.

const DEFAULTS: Dictionary = {"music": LOUDEST, "sound": LOUDEST, "shake": true, "large": false}
const LOUDEST := 3
## Decibels of each loudness; 0 is silence.
const LOUDNESS: Array[float] = [-80.0, -18.0, -8.0, 0.0]

var values: Dictionary = DEFAULTS.duplicate()


## Whatever is missing or wrong goes back to its default.
static func from_data(data: Variant) -> Settings:
	var settings := Settings.new()
	for key: String in DEFAULTS:
		var value: Variant = data.get(key) if data is Dictionary else null
		if not is_volume(key):
			if value is bool:
				settings.values[key] = value
		elif value is bool:
			# Before the music, sounds were only on or off.
			settings.values[key] = LOUDEST if value else 0
		elif (value is int or value is float) and is_finite(value) and value == roundf(value) and value >= 0.0 and value <= LOUDEST:
			settings.values[key] = int(value)
	return settings


static func is_volume(key: String) -> bool:
	return DEFAULTS[key] is int


func is_on(key: String) -> bool:
	return bool(values[key])


## A volume goes down a step at each touch, and from silence back to the loudest.
func toggle(key: String) -> void:
	values[key] = (values[key] + LOUDEST) % (LOUDEST + 1) if is_volume(key) else not values[key]


## Everything that is heard, together: silence, or as loud as it can be.
func toggle_all_sound() -> void:
	var new_value: int = 0 if hears_anything() else LOUDEST
	for key: String in DEFAULTS:
		if is_volume(key):
			values[key] = new_value


func hears_anything() -> bool:
	return is_on("music") or is_on("sound")
