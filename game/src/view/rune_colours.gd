class_name RuneColours
extends RefCounted
## The colour of each rune, from the only place where ART writes it.

const FILE := "res://assets/runes.json"

static var _colours: Dictionary[String, Color] = {}


## Around an elite: brighter for the runes that are too close to the sea.
static func aura(rune: String) -> Color:
	var own: Color = of(rune)
	return _colours.get(rune + "_aura", own)


static func of(rune: String) -> Color:
	if _colours.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		for id: String in data:
			_colours[id] = Color(data[id])
	return _colours.get(rune, Palette.SNOW)
