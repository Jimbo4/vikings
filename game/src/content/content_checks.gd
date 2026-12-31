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
	for id: String in content.shapes:
		for limit: Dictionary in content.shapes[id]["most"]:
			_reference(content.enemies, limit["enemy"], "shapes.%s.most" % id, "enemy", errors)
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
				# A wave that reaches everybody has no range.
				var is_everywhere: bool = field == "range" and tower["attack"]["delivery"] == "nova"
				if tower["grades"][i][field] <= 0.0 and not is_everywhere:
					errors.append("towers.%s.grades[%d].%s: must be above 0 for a tower that attacks" % [id, i, field])


static func _check_enemies(content: Content, errors: PackedStringArray) -> void:
	for id: String in content.enemies:
		var enemy: Dictionary = content.enemies[id]
		if not enemy["segments"].is_empty() and (enemy["layer"] == "flying" or enemy["size"] > 1):
			errors.append("enemies.%s.segments: only for boats of size 1" % id)
		if enemy["speed"] <= 0.0 and not enemy["grips"]:
			errors.append("enemies.%s.speed: only who grips stays still" % id)
		if not enemy["limbs"].is_empty():
			var limb: String = enemy["limbs"]["enemy"]
			_reference(content.enemies, limb, "enemies.%s.limbs" % id, "enemy", errors)
			if content.enemies.has(limb) and not content.enemies[limb]["grips"]:
				errors.append("enemies.%s.limbs: \"%s\" does not grip" % [id, limb])
		if not enemy["flex"].is_empty() and enemy["flex"]["pose"] >= enemy["flex"]["interval"]:
			errors.append("enemies.%s.flex: the pose is longer than what comes before" % id)
		if not enemy["dive"].is_empty() and enemy["dive"]["spout"] >= enemy["dive"]["down"]:
			errors.append("enemies.%s.dive: it would come up before its spout" % id)
		if enemy["layer"] == "flying" and (enemy["gnaws"] > 0.0 or not enemy["charge"].is_empty()):
			errors.append("enemies.%s: only boats gnaw and charge" % id)
		if enemy["crosses"] and (enemy["layer"] != "flying" or enemy["vikings"] > 0):
			errors.append("enemies.%s.crosses: only for who flies and takes nobody away" % id)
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
			if reaction["effect"] != "zone":
				errors.append("%s.effect: a ground reaction can only be a zone" % path)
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
		var steps: int = 0
		var before: String = node["after"]
		while content.yggdrasil.has(before) and steps <= content.yggdrasil.size():
			before = content.yggdrasil[before]["after"]
			steps += 1
		if before != "" or steps > content.yggdrasil.size():
			errors.append("yggdrasil.%s.after: no way from the first node" % id)
		if node["effect"] == "tower":
			_reference(content.towers, node["tower"], "yggdrasil.%s" % id, "tower", errors)
		elif node["effect"] == "rune":
			_reference(content.runes, node["rune"], "yggdrasil.%s" % id, "rune", errors)


static func _check_level(content: Content, id: String, errors: PackedStringArray) -> void:
	var level: Dictionary = content.levels[id]
	var path: String = "levels.%s" % id
	for raft: String in level["rafts"]:
		_reference(content.rafts, raft, path + ".rafts", "raft", errors)
	if not content.vikings.has(level["narrator"]):
		errors.append("%s.narrator: unknown viking \"%s\"" % [path, level["narrator"]])
	var kinds: Dictionary = {}
	for raft: String in level["rafts"]:
		kinds[raft] = true
	if not kinds.is_empty() and kinds.size() * content.rules["raft_same_max"] < content.rules["raft_hand"]:
		errors.append("%s.rafts: too few shapes to fill a hand of %d" % [path, content.rules["raft_hand"]])
	if not kinds.is_empty() and not level["rafts"].any(func(raft: String) -> bool: return SimBazaar.is_small(content, raft)):
		errors.append("%s.rafts: at least one of %d cells or less is needed" % [path, content.rules["raft_small_cells"]])
	for raft: String in kinds:
		var known: int = mini(content.rules["bazaar"]["raft_prices"].size(), content.rules["bazaar"]["raft_weights"].size())
		if content.rafts.has(raft) and SimBazaar.size_of(content, raft) > known:
			errors.append("%s.rafts: \"%s\" has no price or no weight for its size" % [path, raft])
	var visitor: Dictionary = level["visitor"]
	if not visitor.is_empty():
		_reference(content.enemies, visitor["enemy"], path + ".visitor", "enemy", errors)
		if content.enemies.has(visitor["enemy"]) and not content.enemies[visitor["enemy"]]["crosses"]:
			errors.append("%s.visitor: \"%s\" does not cross the fjord" % [path, visitor["enemy"]])
		if visitor["first_wave"] > visitor["last_wave"] or visitor["last_wave"] > level["waves"].size() or visitor["first_wave"] <= SimWaves.threat_from(level, "flying"):
			errors.append("%s.visitor: not in these waves" % path)
	for difficulty: String in Difficulty.ALL:
		var changes: Dictionary = level["difficulties"][difficulty]
		if changes["shape"] != "":
			_reference(content.shapes, changes["shape"], "%s.difficulties.%s.shape" % [path, difficulty], "shape", errors)
			if content.shapes.has(changes["shape"]) and content.shapes[changes["shape"]]["hp_factors"].size() != level["waves"].size():
				errors.append("%s.difficulties.%s.shape: not as many waves as the level" % [path, difficulty])
		if changes["late_hp"].size() > level["waves"].size():
			errors.append("%s.difficulties.%s.late_hp: more waves than the level" % [path, difficulty])
		for guardian: Dictionary in changes["guardians"]:
			if guardian["wave"] > level["waves"].size():
				errors.append("%s.difficulties.%s.guardians: there is no wave %d" % [path, difficulty, guardian["wave"]])
	errors.append_array(SimGrid.map_errors(level["map"], path + ".map"))


## What changes with the difficulty.
static func _check_waves(content: Content, level: Dictionary, path: String, errors: PackedStringArray) -> void:
	for i: int in level["waves"].size():
		for group: Dictionary in level["waves"][i]["groups"]:
			_reference(content.enemies, group["enemy"], "%s.waves[%d]" % [path, i], "enemy", errors)
		if level["waves"][i]["groups"][0]["follows"]:
			errors.append("%s.waves[%d].groups[0]: there is no group before it" % [path, i])
	_check_unlocks(content, level, path, errors)
	if not errors.is_empty():
		return
	_check_threats(content, level, path, errors)
	var grid := SimGrid.new(level["map"])
	if grid.entries_for(1).size() < grid.entries.size():
		errors.append("%s.map: every entry must reach the shore" % path)
	if level["entry_waves"].size() not in [0, grid.entries.size()]:
		errors.append("%s.entry_waves: %d entries in the map, %d here" % [path, grid.entries.size(), level["entry_waves"].size()])
	for i: int in level["waves"].size():
		for size: int in SimGrid.sizes_in(content, level["waves"][i]):
			if SimEntries.open_for(grid, level, i, size).is_empty():
				errors.append("%s.waves[%d]: no open entry for enemies of size %d" % [path, i, size])


## Without any node there is a tower for each guardian, and one that suits what it asks.
static func _check_unlocks(content: Content, level: Dictionary, path: String, errors: PackedStringArray) -> void:
	for type: String in level["towers"]:
		_reference(content.towers, type, path + ".towers", "tower", errors)
		if content.node_of("tower", type) != "":
			errors.append("%s.towers: \"%s\" comes from a node" % [path, type])
	var arsenal: Array[String] = Loadout.new().arsenal(content, level)
	var asked: Array[String] = []
	for i: int in level["waves"].size():
		var guardian: Dictionary = level["waves"][i]["guardian"]
		if guardian.is_empty():
			continue
		_reference(content.enemies, guardian["enemy"], "%s.waves[%d].guardian" % [path, i], "enemy", errors)
		if guardian["boss"]:
			var data: Dictionary = content.enemies.get(guardian["enemy"], {})
			if not data.is_empty() and (data["vikings"] == 0 or not data["segments"].is_empty()):
				errors.append("%s.waves[%d].guardian: \"%s\" cannot have notches" % [path, i, guardian["enemy"]])
			continue
		asked.append(guardian["answers"])
		# Whatever the guardians before have taken.
		var suited: Array[String] = arsenal.filter(func(type: String) -> bool:
			return guardian["answers"] == "" or content.towers[type]["answers"].has(guardian["answers"]))
		if suited.size() < (asked.size() if asked.has("") else asked.count(guardian["answers"])):
			errors.append("%s.waves[%d].guardian: not enough towers for it" % [path, i])


## Nobody flies or dives before the guardian that brings the answer.
static func _check_threats(content: Content, level: Dictionary, path: String, errors: PackedStringArray) -> void:
	for threat: String in ["flying", "submerged"]:
		for i: int in SimWaves.threat_from(level, threat):
			var guardian: Dictionary = level["waves"][i]["guardian"]
			for group: Dictionary in level["waves"][i]["groups"] + ([guardian] if not guardian.is_empty() else []):
				var enemy: Dictionary = content.enemies[group["enemy"]]
				if enemy["layer"] == threat or (threat == "submerged" and not enemy["dive"].is_empty()):
					errors.append("%s.waves[%d]: too early for \"%s\"" % [path, i, group["enemy"]])


static func _reference(table: Dictionary, id: String, path: String, kind: String, errors: PackedStringArray) -> void:
	if not table.has(id):
		errors.append("%s: unknown %s \"%s\"" % [path, kind, id])
