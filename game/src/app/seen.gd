class_name Seen
extends RefCounted
## What the player has met so far, for the Lost Edda: ids by kind.

const KINDS: Array[String] = ["tower", "enemy", "rune", "bindrune", "elite"]
const MAX_IDS := 200
## Ids that older versions of the game wrote with another name.
const RENAMED: Dictionary[String, String] = {"draugr": "eel"}

var _ids: Dictionary[String, Dictionary] = {}


func _init() -> void:
	for kind: String in KINDS:
		_ids[kind] = {}


## Unknown or wrong values are left out: the file is not trusted.
static func from_data(data: Variant) -> Seen:
	var seen := Seen.new()
	if not data is Dictionary:
		return seen
	for kind: String in KINDS:
		if data.get(kind) is Array:
			for id: Variant in data[kind].slice(0, MAX_IDS):
				if id is String and id.is_valid_ascii_identifier():
					seen.add(kind, RENAMED.get(id, id))
	return seen


func to_data() -> Dictionary:
	var data: Dictionary = {}
	for kind: String in KINDS:
		data[kind] = _ids[kind].keys()
	return data


func add(kind: String, id: String) -> void:
	_ids[kind][id] = true


func has(kind: String, id: String) -> bool:
	return _ids[kind].has(id)


func ids(kind: String) -> Array:
	return _ids[kind].keys()


## What is already there when a match begins.
func start(simulation: Simulation) -> void:
	for type: String in simulation.state.unlocked:
		add("tower", type)
	for rune: String in simulation.state.runes:
		add("rune", rune)


func learn(event: Dictionary) -> void:
	match event["type"]:
		"enemy_spawned":
			add("enemy", event["enemy_type"])
			if event["elite"] != "":
				add("elite", event["elite"])
		"tower_unlocked", "tower_built":
			add("tower", event["tower_type"])
		"rune_found":
			add("rune", event["rune"])
		"rune_offered":
			for rune: String in event["runes"]:
				add("rune", rune)
		"bindrune_discovered":
			add("bindrune", event["bindrune"])
