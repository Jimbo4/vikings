class_name Loadout
extends RefCounted
## What a player brings into a match: the nodes of Yggdrasil, the choices that some of
## them ask for and the towers entrusted to the guardians. A match keeps its own copy,
## so changing the tree never touches a match in progress.

## Node id -> grade, from 1.
var nodes: Dictionary[String, int] = {}
## Rune of the "start_rune" node; when empty or not owned, the first one counts.
var first_rune: String = ""
## Towers of the guardians, in order. Used only when it suits the level.
var hand: Array[String] = []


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
	if data.get("hand") is Array:
		for type: Variant in data["hand"].slice(0, 9):
			if type is String:
				loadout.hand.append(type)
	return loadout


func to_data() -> Dictionary:
	return {"nodes": nodes, "first_rune": first_rune, "hand": hand}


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


## Towers of the guardians when the player does not choose.
static func usual_towers(level: Dictionary) -> Array[String]:
	var usual: Array[String] = []
	for wave: Dictionary in level["waves"]:
		if not wave["guardian"].is_empty():
			usual.append(wave["guardian"]["unlocks"])
	return usual


## Towers that can be entrusted to the guardians of a level.
func arsenal(content: Content, level: Dictionary) -> Array[String]:
	var usual: Array[String] = usual_towers(level)
	return owned(content, "tower").filter(func(type: String) -> bool:
		return not level["towers"].has(type) \
				and (content.node_of("tower", type) != "" or usual.has(type) or level["more_towers"].has(type)))


## Towers of the guardians of a level, in order.
func guardian_towers(content: Content, level: Dictionary) -> Array[String]:
	var usual: Array[String] = usual_towers(level)
	var available: Array[String] = arsenal(content, level)
	var suits: bool = hand.size() == usual.size() and hand.all(func(type: String) -> bool:
		return available.has(type) and hand.count(type) == 1)
	return hand.duplicate() if suits else usual


## The level with the towers of the hand on its guardians.
func entrust(content: Content, level: Dictionary) -> Dictionary:
	if hand.is_empty():
		return level
	var towers: Array[String] = guardian_towers(content, level)
	var result: Dictionary = level.duplicate(true)
	for wave: Dictionary in result["waves"]:
		if not wave["guardian"].is_empty():
			wave["guardian"]["unlocks"] = towers.pop_front()
	return result
