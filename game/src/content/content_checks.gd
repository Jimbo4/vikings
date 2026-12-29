class_name ContentChecks
extends RefCounted
## Cross reference checks that a per-file schema cannot express.


static func run(content: Content, errors: PackedStringArray) -> void:
	_check_towers(content, errors)
	_check_enemies(content, errors)
	_check_zones(content, errors)
	_check_reactions(content, errors)
	_check_bindrunes(content, errors)
	_check_elites(content, errors)
	_check_rafts(content, errors)
	_check_vikings(content, errors)
	_check_nodes(content, errors)
	if content.levels.is_empty():
		errors.append("levels: at least one level is needed")
	elif not content.levels.has(content.voyage[0]):
		errors.append("voyage[0]: unknown level \"%s\"" % content.voyage[0])
	for id: String in content.levels:
		_check_level(content, id, errors)
		for difficulty: String in Difficulty.ALL:
			_check_waves(content, content.level(id, difficulty), "levels.%s, %s" % [id, difficulty], errors)


static func _check_towers(content: Content, errors: PackedStringArray) -> void:
	for id: String in content.towers:
		var tower: Dictionary = content.towers[id]
		for i: int in tower["grades"].size():
			for field: String in ["damage", "range", "cooldown"]:
				if tower["grades"][i][field] <= 0.0:
					errors.append("towers.%s.grades[%d].%s: must be above 0 for a tower that attacks" % [id, i, field])


static func _check_enemies(content: Content, errors: PackedStringArray) -> void:
	for id: String in content.enemies:
		var enemy: Dictionary = content.enemies[id]
		if not enemy["segments"].is_empty() and (enemy["layer"] == "flying" or enemy["size"] > 1):
			errors.append("enemies.%s.segments: only for boats of size 1" % id)
		if enemy["kin"] != "":
			_reference(content.enemies, enemy["kin"], "enemies.%s.kin" % id, "enemy", errors)


static func _check_reactions(content: Content, errors: PackedStringArray) -> void:
	for id: String in content.reactions:
		var reaction: Dictionary = content.reactions[id]
		var path: String = "reactions.%s" % id
		var ground: String = reaction["ground"]
		if reaction["status"].is_empty() == ground.is_empty():
			errors.append("%s: needs exactly one of \"status\" and \"ground\"" % path)
		if not ground.is_empty():
			if ground != "water":
				_reference(content.zones, ground, path + ".ground", "zone", errors)
			if not reaction["effect"] in ["zone", "discharge"]:
				errors.append("%s.effect: a ground reaction can only be a zone or a discharge" % path)
		elif reaction["effect"] == "discharge":
			errors.append("%s.effect: a discharge needs \"ground\"" % path)
		if reaction.has("zone"):
			_reference(content.zones, reaction["zone"], path + ".zone", "zone", errors)


static func _check_zones(content: Content, errors: PackedStringArray) -> void:
	for id: String in content.zones:
		var next: String = content.zones[id]["becomes"]
		if next != "":
			_reference(content.zones, next, "zones.%s.becomes" % id, "zone", errors)


static func _check_bindrunes(content: Content, errors: PackedStringArray) -> void:
	var pairs: Dictionary = {}
	for id: String in content.bindrunes:
		var bindrune: Dictionary = content.bindrunes[id]
		var path: String = "bindrunes.%s" % id
		var pair: Array = bindrune["runes"].duplicate()
		pair.sort()
		for rune: String in pair:
			_reference(content.runes, rune, path + ".runes", "rune", errors)
		if pair[0] == pair[1]:
			errors.append("%s.runes: needs two different runes" % path)
		if pairs.has(pair):
			errors.append("%s.runes: same pair as \"%s\"" % [path, pairs[pair]])
		pairs[pair] = id
		for field: String in ["zone", "instead_of"]:
			if bindrune.has(field):
				_reference(content.zones, bindrune[field], "%s.%s" % [path, field], "zone", errors)


static func _check_elites(content: Content, errors: PackedStringArray) -> void:
	for id: String in content.runes:
		if not content.elites.has(id):
			errors.append("elites: nobody carries \"%s\"" % id)
	for id: String in content.elites:
		_reference(content.runes, id, "elites", "rune", errors)
		for layer: String in content.elites[id]["splits"]:
			if layer != "count":
				_reference(content.enemies, content.elites[id]["splits"][layer], "elites.%s.splits" % id, "enemy", errors)


static func _check_rafts(content: Content, errors: PackedStringArray) -> void:
	for id: String in content.rafts:
		var cells: Array = content.rafts[id]["cells"]
		var seen: Dictionary = {}
		for cell: Array in cells:
			seen[Vector2i(cell[0], cell[1])] = true
		if seen.size() != cells.size():
			errors.append("rafts.%s.cells: repeated cell" % id)


static func _check_vikings(content: Content, errors: PackedStringArray) -> void:
	var seen: Dictionary = {}
	for id: String in content.vikings:
		if seen.has(id):
			errors.append("vikings: \"%s\" is repeated" % id)
		seen[id] = true


static func _check_nodes(content: Content, errors: PackedStringArray) -> void:
	for id: String in content.yggdrasil:
		var node: Dictionary = content.yggdrasil[id]
		if node["effect"] == "tower":
			_reference(content.towers, node["tower"], "yggdrasil.%s" % id, "tower", errors)
		elif node["effect"] == "rune":
			_reference(content.runes, node["rune"], "yggdrasil.%s" % id, "rune", errors)


static func _check_level(content: Content, id: String, errors: PackedStringArray) -> void:
	var level: Dictionary = content.levels[id]
	var path: String = "levels.%s" % id
	for raft: String in level["rafts"]:
		_reference(content.rafts, raft, path + ".rafts", "raft", errors)
	var kinds: Dictionary = {}
	for raft: String in level["rafts"]:
		kinds[raft] = true
	if not kinds.is_empty() and kinds.size() * content.rules["raft_same_max"] < content.rules["raft_hand"]:
		errors.append("%s.rafts: too few shapes to fill a hand of %d" % [path, content.rules["raft_hand"]])
	errors.append_array(SimGrid.map_errors(level["map"], path + ".map"))


## What changes with the difficulty.
static func _check_waves(content: Content, level: Dictionary, path: String, errors: PackedStringArray) -> void:
	for wave: int in level["ice_turns_after_waves"]:
		if wave >= level["waves"].size():
			errors.append("%s.ice_turns_after_waves: nothing comes after wave %d" % [path, wave])
	for i: int in level["waves"].size():
		if level["waves"][i]["elite"] != "":
			_reference(content.enemies, level["waves"][i]["elite"], "%s.waves[%d].elite" % [path, i], "enemy", errors)
		for group: Dictionary in level["waves"][i]["groups"]:
			_reference(content.enemies, group["enemy"], "%s.waves[%d]" % [path, i], "enemy", errors)
	_check_unlocks(content, level, path, errors)
	if not errors.is_empty():
		return
	var grid := SimGrid.new(level["map"])
	for size: int in SimGrid.sizes_in_level(content, level):
		if not grid.has_route(size, grid.raft):
			errors.append("%s.map: enemies of size %d cannot reach the shore" % [path, size])


## A tower of the level is there from the start, comes with one guardian or can be
## entrusted; those of Yggdrasil only take the place of others.
static func _check_unlocks(content: Content, level: Dictionary, path: String, errors: PackedStringArray) -> void:
	var found: Array = level["towers"].duplicate()
	for i: int in level["waves"].size():
		var guardian: Dictionary = level["waves"][i]["guardian"]
		if not guardian.is_empty():
			_reference(content.enemies, guardian["enemy"], "%s.waves[%d].guardian" % [path, i], "enemy", errors)
			found.append(guardian["unlocks"])
	found.append_array(level["more_towers"])
	for type: String in found:
		_reference(content.towers, type, path + ".towers", "tower", errors)
	for type: String in content.towers:
		if found.count(type) > int(content.node_of("tower", type) == ""):
			errors.append("%s.towers: \"%s\" can come only once, and never when a node gives it" % [path, type])


static func _reference(table: Dictionary, id: String, path: String, kind: String, errors: PackedStringArray) -> void:
	if not table.has(id):
		errors.append("%s: unknown %s \"%s\"" % [path, kind, id])
