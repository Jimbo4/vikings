class_name VikingLines
extends RefCounted
## What the vikings say, from locale/vikings.csv. Each one goes through all of his
## lines, in random order, before saying one again.

const TAP := "tap"
const FAREWELL := "farewell"
const CHEER := "cheer"
const BACK := "back"
const LAST_FAREWELL := "viking.last_farewell"

## "viking.<id>.<kind>" -> keys still to say, the next one at the end.
var _decks: Dictionary[String, Array] = {}
## The same -> key said last.
var _said: Dictionary[String, String] = {}


## Key of the next line of a viking.
func next(viking: String, kind: String) -> String:
	var prefix: String = "viking.%s.%s" % [viking, kind]
	if _decks.get(prefix, []).is_empty():
		_decks[prefix] = _keys(prefix)
		_decks[prefix].shuffle()
		if _decks[prefix][-1] == _said.get(prefix, ""):
			_decks[prefix].reverse()
	_said[prefix] = _decks[prefix].pop_back()
	return _said[prefix]


## As many as the file has: "viking.viking_01.tap.01", ".02"...
static func _keys(prefix: String) -> Array[String]:
	var keys: Array[String] = ["%s.01" % prefix]
	while true:
		var key: String = "%s.%02d" % [prefix, keys.size() + 1]
		if TranslationServer.translate(key) == key:
			break
		keys.append(key)
	return keys
