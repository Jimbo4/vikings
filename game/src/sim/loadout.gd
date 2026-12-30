class_name Loadout
extends RefCounted
## What a player brings into a match: the nodes of Yggdrasil and the choices that some
## of them ask for. A match keeps its own copy, so changing the tree never touches a
## match in progress.

## Node id -> grade, from 1.
var nodes: Dictionary[String, int] = {}
## Rune of the "start_rune" node; when empty or not owned, the first one counts.
var first_rune: String = ""


## Only the shape is checked here: ids that do not exist have no effect.
static func from_data(data: Variant) -> Loadout:
	var loadout := Loadout.new()
	if not data is Dictionary:
		return loadout
	if data.get("nodes") is Dictionary:
		for id: Variant in data["nodes"]:
			var grade: Variant = data["nodes"][id]
			if id is String and (grade is int or grade is float) and is_finite(grade) and grade >= 1 and grade <= 9:
				loadout.nodes[id] = int(grade)
	loadout.first_rune = data["first_rune"] if data.get("first_rune") is String else ""
	return loadout


func to_data() -> Dictionary:
	return {"nodes": nodes, "first_rune": first_rune}


func copy() -> Loadout:
	return from_data(to_data().duplicate(true))


## Grade of a node that works in this version of the game, 0 when it is not lit.
func grade(content: Content, id: String) -> int:
	if not content.yggdrasil.has(id) or content.yggdrasil[id]["effect"] == "coming":
		return 0
	return mini(nodes.get(id, 0), content.yggdrasil[id]["costs"].size())


## Ids of the towers or of the runes that can be used, in content order.
func owned(content: Content, kind: String) -> Array[String]:
	var ids: Array[String] = []
	var table: Dictionary = content.towers if kind == "tower" else content.runes
	for id: String in table:
		var node: String = content.node_of(kind, id)
		if node == "" or grade(content, node) > 0:
			ids.append(id)
	return ids


## The rune chosen for the node that asks for one.
func rune_choice(content: Content) -> String:
	var available: Array[String] = owned(content, "rune")
	return first_rune if available.has(first_rune) else available[0]


func choose_next_rune(content: Content) -> void:
	var available: Array[String] = owned(content, "rune")
	first_rune = available[(available.find(rune_choice(content)) + 1) % available.size()]


## Towers that the guardians of a level can bring.
func arsenal(content: Content, level: Dictionary) -> Array[String]:
	return owned(content, "tower").filter(func(type: String) -> bool: return not level["towers"].has(type))


## The level with a tower on board of each guardian: a different one, drawn at random
## among those that answer the threat about to begin (D-042).
func entrust(content: Content, level: Dictionary, match_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([match_seed, "towers"])
	var left: Array[String] = arsenal(content, level)
	var result: Dictionary = level.duplicate(true)
	for wave: Dictionary in result["waves"]:
		var guardian: Dictionary = wave["guardian"]
		if guardian.is_empty():
			continue
		var suited: Array[String] = left.filter(func(type: String) -> bool:
			return guardian["answers"] == "" or content.towers[type]["answers"].has(guardian["answers"]))
		guardian["unlocks"] = suited[rng.randi_range(0, suited.size() - 1)]
		left.erase(guardian["unlocks"])
	return result
