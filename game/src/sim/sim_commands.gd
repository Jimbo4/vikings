class_name SimCommands
extends RefCounted
## Player moves. `check` never changes the state and returns an error code, or
## an empty string when the move is allowed. `execute` expects a checked move.

## Command -> required fields and their kind.
const FIELDS: Dictionary = {
	"build": {"tower": "text", "cell": "cell"},
	"upgrade": {"cell": "cell"},
	"sell": {"cell": "cell"},
	"place_raft": {"raft": "int", "cell": "cell", "rotation": "int"},
	"inscribe": {"rune": "text", "tower": "text"},
	"choose_rune": {"choice": "int"},
	"start_wave": {},
}

const ERRORS: Array[String] = [
	"unknown_command", "bad_arguments", "match_over", "outside_grid", "unknown_tower", "not_buildable",
	"occupied", "not_enough_gold", "no_tower", "max_grade", "unknown_raft", "raft_used", "raft_not_on_water",
	"raft_reserved_cell", "raft_during_wave", "raft_on_enemy", "raft_blocks_path", "raft_traps_enemy", "rune_not_owned",
	"no_free_slot", "no_offer", "wave_not_ready",
]


## Turns a command, maybe read from JSON, into its typed form. Empty if malformed.
static func normalize(command: Dictionary) -> Dictionary:
	var type: Variant = command.get("type")
	if not type is String or not FIELDS.has(type):
		return {}
	var result: Dictionary = {"type": type}
	for field: String in FIELDS[type]:
		var value: Variant = command.get(field)
		match FIELDS[type][field]:
			"text":
				if not value is String:
					return {}
				result[field] = value
			"int":
				if not _is_whole(value):
					return {}
				result[field] = int(value)
			"cell":
				if value is Array and value.size() == 2 and _is_whole(value[0]) and _is_whole(value[1]):
					value = Vector2i(int(value[0]), int(value[1]))
				if not value is Vector2i:
					return {}
				result[field] = value
	return result


static func check(s: SimState, command: Dictionary) -> String:
	if s.is_over():
		return "match_over"
	if command.has("cell") and command["type"] != "place_raft" and not SimGrid.inside(command["cell"]):
		return "outside_grid"
	match command["type"]:
		"build":
			return _check_build(s, command["tower"], command["cell"])
		"upgrade":
			var tower: Tower = s.tower_at.get(command["cell"])
			if tower == null:
				return "no_tower"
			if tower.grade == s.content.towers[tower.type]["grades"].size():
				return "max_grade"
			return "" if s.gold >= upgrade_cost(s, tower) else "not_enough_gold"
		"sell":
			return "" if s.tower_at.has(command["cell"]) else "no_tower"
		"place_raft":
			return _check_raft(s, command["raft"], command["cell"], command["rotation"])
		"inscribe":
			if not s.content.towers.has(command["tower"]):
				return "unknown_tower"
			if not s.runes.has(command["rune"]):
				return "rune_not_owned"
			return "" if s.inscriptions[command["tower"]].size() < s.content.rules["rune_slots"] else "no_free_slot"
		"choose_rune":
			if s.offers.is_empty():
				return "no_offer"
			return "" if command["choice"] >= 0 and command["choice"] < s.offers[0].size() else "bad_arguments"
		"start_wave":
			return "" if SimWaves.can_start(s) else "wave_not_ready"
	return "unknown_command"


static func execute(s: SimState, command: Dictionary) -> void:
	match command["type"]:
		"build":
			_build(s, command["tower"], command["cell"])
		"upgrade":
			var tower: Tower = s.tower_at[command["cell"]]
			_pay(s, tower, upgrade_cost(s, tower))
			tower.grade += 1
			refresh_profiles(s)
			s.emit("tower_upgraded", {"tower": tower.id, "grade": tower.grade})
		"sell":
			var tower: Tower = s.tower_at[command["cell"]]
			var refund: int = sell_value(s, tower)
			s.gold += refund
			s.towers.erase(tower)
			s.tower_at.erase(tower.cell)
			refresh_profiles(s)
			s.emit("tower_sold", {"tower": tower.id, "gold": refund})
		"place_raft":
			var cells: Array[Vector2i] = raft_cells(s, command["raft"], command["cell"], command["rotation"])
			s.grid.place_raft(command["raft"], cells)
			s.rafts[command["raft"]]["placed"] = true
			s.rafts[command["raft"]]["cells"] = cells
			s.emit("raft_placed", {"raft": command["raft"], "cells": cells})
		"inscribe":
			s.runes.erase(command["rune"])
			s.inscriptions[command["tower"]].append(command["rune"])
			s.emit("rune_inscribed", {"rune": command["rune"], "tower_type": command["tower"]})
			_discover(s, runes_on(s, command["tower"]), command["tower"])
			refresh_profiles(s)
		"choose_rune":
			var offer: Array = s.offers.pop_front()
			s.runes.append(offer[command["choice"]])
			s.emit("rune_chosen", {"rune": offer[command["choice"]]})
		"start_wave":
			var bonus: int = SimWaves.early_bonus(s)
			if bonus > 0:
				s.gold += bonus
				s.stats.gold_earned += bonus
				s.stats.early_calls += 1
				s.emit("early_call", {"gold": bonus})
			SimWaves.start_next(s)


static func build_cost(s: SimState, type: String) -> int:
	var copies: int = 0
	for tower: Tower in s.towers:
		if tower.type == type:
			copies += 1
	return roundi(s.content.towers[type]["cost"] * pow(1.0 + s.content.rules["copy_cost_growth"], copies))


static func upgrade_cost(s: SimState, tower: Tower) -> int:
	return s.content.towers[tower.type]["grades"][tower.grade]["cost"]


static func sell_value(s: SimState, tower: Tower) -> int:
	return floori(tower.invested * s.content.rules["sell_refund"])


static func runes_on(s: SimState, type: String) -> Array[String]:
	return Array(s.inscriptions[type], TYPE_STRING, "", null)


## Cells covered by a raft whose first cell stays on `origin`; rotation counts
## clockwise quarter turns.
static func raft_cells(s: SimState, raft: int, origin: Vector2i, rotation: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for offset: Array in s.content.rafts[s.rafts[raft]["type"]]["cells"]:
		var turned := Vector2i(offset[0], offset[1])
		for turn: int in posmod(rotation, 4):
			turned = Vector2i(-turned.y, turned.x)
		cells.append(origin + turned)
	return cells


## Recomputes what each tower shoots, with the runes sent by adjacent menhirs.
## Several menhirs of the same type do not add up: the highest grade counts.
static func refresh_profiles(s: SimState) -> void:
	for tower: Tower in s.towers:
		tower.linked_from.clear()
		if s.content.towers[tower.type]["attack"].is_empty():
			continue
		var received: Dictionary[String, int] = {}
		for other: Tower in s.towers:
			var sent: int = s.content.towers[other.type]["grades"][other.grade - 1]["runes_transmitted"]
			var gap: Vector2i = (other.cell - tower.cell).abs()
			if sent > 0 and maxi(gap.x, gap.y) == 1:
				tower.linked_from.append(other.id)
				received[other.type] = maxi(received.get(other.type, 0), sent)
		var rune_list: Array[String] = runes_on(s, tower.type)
		for type: String in received:
			rune_list.append_array(runes_on(s, type).slice(0, received[type]))
		tower.profile = ShotProfile.build(s.content, tower.type, tower.grade, rune_list)
		_discover(s, rune_list, tower.type)


static func _discover(s: SimState, rune_list: Array[String], type: String) -> void:
	for id: String in ShotProfile.bindrunes_of(s.content, rune_list):
		if not s.known_bindrunes.has(id):
			s.known_bindrunes.append(id)
			s.emit("bindrune_discovered", {"bindrune": id, "tower_type": type})


static func _check_build(s: SimState, type: String, cell: Vector2i) -> String:
	if not s.content.towers.has(type):
		return "unknown_tower"
	if not s.grid.is_buildable(cell):
		return "not_buildable"
	if s.tower_at.has(cell):
		return "occupied"
	return "" if s.gold >= build_cost(s, type) else "not_enough_gold"


static func _check_raft(s: SimState, raft: int, origin: Vector2i, rotation: int) -> String:
	if raft < 0 or raft >= s.rafts.size():
		return "unknown_raft"
	if s.rafts[raft]["placed"]:
		return "raft_used"
	if not s.content.rules["rafts_during_waves"] and s.phase in [SimState.PHASE_SPAWNING, SimState.PHASE_CLEARING]:
		return "raft_during_wave"
	var cells: Array[Vector2i] = raft_cells(s, raft, origin, rotation)
	for cell: Vector2i in cells:
		if not SimGrid.inside(cell):
			return "outside_grid"
		if s.grid.entries.has(cell) or s.grid.village.has(cell):
			return "raft_reserved_cell"
		if not s.grid.is_open_water(SimGrid.index(cell)):
			return "raft_not_on_water"
	for enemy: Enemy in s.enemies:
		if enemy.layer != Enemy.LAYER_FLYING and _touches(enemy, cells):
			return "raft_on_enemy"
	var layer: PackedInt32Array = s.grid.with_raft(cells)
	for size: int in s.enemy_sizes:
		if not s.grid.has_route(size, layer):
			return "raft_blocks_path"
		var distance: PackedInt32Array = s.grid.compute_field(size, layer)
		for enemy: Enemy in s.enemies:
			if enemy.size == size and enemy.layer != Enemy.LAYER_FLYING and distance[SimGrid.index(enemy.next)] < 0:
				return "raft_traps_enemy"
	return ""


static func _touches(enemy: Enemy, cells: Array[Vector2i]) -> bool:
	for corner: Vector2i in [enemy.cell, enemy.next]:
		var area := Rect2i(corner, Vector2i.ONE * enemy.size)
		for cell: Vector2i in cells:
			if area.has_point(cell):
				return true
	return false


static func _build(s: SimState, type: String, cell: Vector2i) -> void:
	var cost: int = build_cost(s, type)
	var tower := Tower.new()
	tower.id = s.new_id()
	tower.type = type
	tower.cell = cell
	tower.pos = SimGrid.center(cell)
	_pay(s, tower, cost)
	s.towers.append(tower)
	s.tower_at[cell] = tower
	SimStats.add(s.stats.towers_built, type, 1)
	refresh_profiles(s)
	s.emit("tower_built", {"tower": tower.id, "tower_type": type, "cell": cell, "gold": cost})


static func _pay(s: SimState, tower: Tower, cost: int) -> void:
	s.gold -= cost
	s.stats.gold_spent += cost
	tower.invested += cost


static func _is_whole(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and value == floorf(value))
