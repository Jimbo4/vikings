class_name SimCommands
extends RefCounted
## Player moves. `check` never changes the state and returns an error code, or
## an empty string when the move is allowed. `execute` expects a checked move.

## Command -> fields and their kind; "?" marks those that can be left out.
## The "slot" of inscribe replaces the rune already there.
const FIELDS: Dictionary = {
	"build": {"tower": "text", "cell": "cell"},
	"upgrade": {"cell": "cell"},
	"sell": {"cell": "cell"},
	"place_raft": {"raft": "int", "cell": "cell", "rotation": "int"},
	"inscribe": {"rune": "text", "cell": "cell", "slot": "int?"},
	"take_rune": {"cell": "cell", "slot": "int"},
	"choose_rune": {"choice": "int"},
	"start_wave": {},
	"undo": {},
	"reroll": {},
	"remove_raft": {"cell": "cell"},
}

const ERRORS: Array[String] = [
	"unknown_command", "bad_arguments", "match_over", "outside_grid", "unknown_tower", "not_buildable",
	"occupied", "not_enough_gold", "no_tower", "max_grade", "unknown_raft", "raft_not_on_water",
	"raft_reserved_cell", "enemies_on_field", "raft_blocks_path", "rune_not_owned", "no_free_slot", "rune_at_max",
	"no_offer", "wave_not_ready", "nothing_to_undo", "tower_locked", "raft_on_deep",
	"no_reroll", "no_raft", "raft_fixed", "raft_in_use",
	"rune_stays", "raft_before_tower", "only_between_waves",
]


## Turns a command, maybe read from JSON, into its typed form. Empty if malformed.
static func normalize(command: Dictionary) -> Dictionary:
	var type: Variant = command.get("type")
	if not type is String or not FIELDS.has(type):
		return {}
	var result: Dictionary = {"type": type}
	for field: String in FIELDS[type]:
		var value: Variant = command.get(field)
		var kind: String = FIELDS[type][field]
		if value == null and kind.ends_with("?"):
			continue
		match kind.trim_suffix("?"):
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
	if command.has("cell") and command["type"] != "place_raft" and not s.grid.inside(command["cell"]):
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
			return SimRunes.check_inscribe(s, command)
		"take_rune":
			return SimRunes.check_take(s, command)
		"choose_rune":
			if s.offers.is_empty():
				return "no_offer"
			return "" if command["choice"] >= 0 and command["choice"] < s.offers[0].size() else "bad_arguments"
		"start_wave":
			return "" if SimWaves.can_start(s) else "wave_not_ready"
		"undo":
			return "nothing_to_undo" if s.last_placement.is_empty() else ""
		"reroll":
			return SimRunes.check_reroll(s)
		"remove_raft":
			return _check_remove_raft(s, command["cell"])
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
			remove_tower(s, tower)
			s.emit("tower_sold", {"tower": tower.id, "gold": refund})
		"place_raft":
			var cells: Array[Vector2i] = raft_cells(s, command["raft"], command["cell"], command["rotation"])
			var cost: int = raft_cost(s, command["raft"])
			s.gold -= cost
			s.stats.gold_spent += cost
			s.last_placement = {"raft": command["raft"], "hand": s.rafts.duplicate(), "rng": s.raft_rng.state, "gold": cost}
			s.grid.place_raft(s.rafts_bought, cells)
			if s.level["raft_waves"] > 0:
				s.slabs[s.rafts_bought] = s.level["raft_waves"]
			s.rafts_bought += 1
			s.raft_costs.append(cost)
			s.rafts.remove_at(command["raft"])
			fill_raft_hand(s, command["raft"])
			s.emit("raft_placed", {"raft": command["raft"], "cells": cells, "gold": cost, "melts": s.level["raft_waves"] > 0})
		"inscribe":
			SimRunes.inscribe(s, command)
		"take_rune":
			SimRunes.take(s, command)
		"choose_rune":
			var offer: Array = s.offers.pop_front()
			s.runes.append(offer[command["choice"]])
			s.emit("rune_chosen", {"rune": offer[command["choice"]]})
		"start_wave":
			SimWaves.start_next(s)
		"undo":
			_undo(s)
		"reroll":
			SimRunes.reroll(s)
		"remove_raft":
			var refund: int = raft_refund(s, command["cell"])
			var number: int = s.grid.raft_at(command["cell"])
			var cells: Array[Vector2i] = s.grid.raft_cells(number)
			s.slabs.erase(number)
			s.grid.remove_raft(number)
			s.gold += refund
			s.last_placement = {}
			s.emit("raft_removed", {"cells": cells, "gold": refund})


## Its runes go back to the bag.
static func remove_tower(s: SimState, tower: Tower) -> void:
	s.runes.append_array(tower.runes)
	s.towers.erase(tower)
	s.tower_at.erase(tower.cell)
	if s.content.towers[tower.type]["in_water"]:
		s.grid.set_taken(tower.cell, false)
	if s.last_placement.get("tower") == tower.id:
		s.last_placement = {}
	refresh_profiles(s)


## Everything goes back as it was before the last placement, for free.
static func _undo(s: SimState) -> void:
	var last: Dictionary = s.last_placement
	var gold: int = 0
	if last.has("tower"):
		var tower: Tower = s.towers.filter(func(other: Tower) -> bool: return other.id == last["tower"])[0]
		gold = tower.invested
		SimStats.add(s.stats.towers_built, tower.type, -1)
		remove_tower(s, tower)
	else:
		gold = last["gold"]
		s.rafts_bought -= 1
		s.grid.remove_raft(s.rafts_bought)
		s.slabs.erase(s.rafts_bought)
		s.raft_costs.pop_back()
		s.rafts.assign(last["hand"])
		s.raft_rng.state = last["rng"]
	s.gold += gold
	s.stats.gold_spent -= gold
	s.last_placement = {}
	s.emit("placement_undone", {"raft": last.has("raft"), "gold": gold})


## The same for every copy (D-048), less for the first tower with its node.
static func build_cost(s: SimState, type: String) -> int:
	var cost: int = s.content.towers[type]["cost"]
	var is_first: bool = s.stats.towers_built.values().all(func(count: int) -> bool: return count == 0)
	return maxi(cost - s.boons.first_tower, 1) if is_first else cost


static func upgrade_cost(s: SimState, tower: Tower) -> int:
	return maxi(s.content.towers[tower.type]["grades"][tower.grade]["cost"] - s.boons.upgrade_discount, 1)


static func sell_value(s: SimState, tower: Tower) -> int:
	if s.boons.full_refund and not s.has_enemies():
		return tower.invested
	return floori(tower.invested * s.content.rules["sell_refund"])


## Price of a raft in the hand: the same for every cell, always, plus what the
## difficulty adds to each raft.
static func raft_cost(s: SimState, raft: int) -> int:
	return s.content.rafts[s.rafts[raft]]["cells"].size() * s.content.rules["raft_cell_cost"] + s.level["raft_extra_cost"]


static func is_small_raft(content: Content, type: String) -> bool:
	return content.rafts.has(type) and content.rafts[type]["cells"].size() <= content.rules["raft_small_cells"]


## Draws the missing shapes; new ones go to `position`, or to the end. The last one is
## small when no other is.
static func fill_raft_hand(s: SimState, position: int = -1) -> void:
	var full: int = s.content.rules["raft_hand"] + s.boons.raft_hand
	while s.rafts.size() < full:
		var needs_small: bool = s.rafts.size() == full - 1 and not s.rafts.any(func(type: String) -> bool: return is_small_raft(s.content, type))
		var pool: Array = s.level["rafts"].filter(func(type: String) -> bool:
			return s.rafts.count(type) < s.content.rules["raft_same_max"] and (not needs_small or is_small_raft(s.content, type)))
		if pool.is_empty():
			return
		var type: String = pool[s.raft_rng.randi_range(0, pool.size() - 1)]
		s.rafts.insert(position if position >= 0 else s.rafts.size(), type)


## Cells covered by a raft whose first cell stays on `origin`; rotation counts
## clockwise quarter turns.
static func raft_cells(s: SimState, raft: int, origin: Vector2i, rotation: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for offset: Array in s.content.rafts[s.rafts[raft]]["cells"]:
		var turned := Vector2i(offset[0], offset[1])
		for turn: int in posmod(rotation, 4):
			turned = Vector2i(-turned.y, turned.x)
		cells.append(origin + turned)
	return cells


## Recomputes what each tower shoots.
static func refresh_profiles(s: SimState) -> void:
	for tower: Tower in s.towers:
		tower.profile = ShotProfile.build(s.content, tower.type, tower.grade, tower.runes, s.boons)
		SimRunes.discover(s, tower.runes, tower.type)


static func _check_build(s: SimState, type: String, cell: Vector2i) -> String:
	if not s.hand.has(type):
		return "unknown_tower"
	if not s.unlocked.has(type):
		return "tower_locked"
	if s.tower_at.has(cell):
		return "occupied"
	var error: String = water_error(s, cell) if s.content.towers[type]["in_water"] else ("" if s.grid.is_buildable(cell) else "not_buildable")
	if error != "":
		return error
	return "" if s.gold >= build_cost(s, type) else "not_enough_gold"


## Why a tower that stands in the water cannot take this cell: it follows the rules of a raft.
static func water_error(s: SimState, cell: Vector2i) -> String:
	if s.has_enemies():
		return "only_between_waves"
	var error: String = raft_cell_error(s, cell)
	return error if error != "" else _way_error(s, [cell])


## Boats must still get through once these cells are covered.
static func _way_error(s: SimState, cells: Array[Vector2i]) -> String:
	var layer: PackedInt32Array = s.grid.with_every_raft(cells)
	return "" if s.enemy_sizes.all(func(size: int) -> bool: return s.grid.has_route(size, layer)) else "raft_blocks_path"


## Why a raft cannot cover this cell; empty when it can.
static func raft_cell_error(s: SimState, cell: Vector2i) -> String:
	if not s.grid.inside(cell):
		return "outside_grid"
	if s.grid.entries.has(cell) or s.grid.shore.has(cell):
		return "raft_reserved_cell"
	if s.grid.is_deep(SimGrid.index(cell)):
		return "raft_on_deep"
	return "" if s.grid.is_open_water(SimGrid.index(cell)) and s.grid.raft_at(cell) < 0 else "raft_not_on_water"


static func _check_raft(s: SimState, raft: int, origin: Vector2i, rotation: int) -> String:
	if raft < 0 or raft >= s.rafts.size():
		return "unknown_raft"
	if s.has_enemies():
		return "enemies_on_field"
	if s.towers.is_empty():
		return "raft_before_tower"
	var cells: Array[Vector2i] = raft_cells(s, raft, origin, rotation)
	for cell: Vector2i in cells:
		var cell_error: String = raft_cell_error(s, cell)
		if cell_error != "":
			return cell_error
	var error: String = _way_error(s, cells)
	if error != "":
		return error
	return "" if s.gold >= raft_cost(s, raft) else "not_enough_gold"


static func raft_refund(s: SimState, cell: Vector2i) -> int:
	return floori(s.raft_costs[s.grid.raft_at(cell)] * s.boons.raft_refund)


static func _check_remove_raft(s: SimState, cell: Vector2i) -> String:
	if s.boons.raft_refund <= 0.0:
		return "raft_fixed"
	if s.grid.raft_at(cell) < 0:
		return "no_raft"
	if s.has_enemies():
		return "enemies_on_field"
	return "raft_in_use" if s.grid.raft_cells(s.grid.raft_at(cell)).any(func(covered: Vector2i) -> bool: return s.tower_at.has(covered)) else ""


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
	if s.content.towers[type]["in_water"]:
		s.grid.set_taken(cell, true)
	SimStats.add(s.stats.towers_built, type, 1)
	s.last_placement = {"tower": tower.id}
	refresh_profiles(s)
	s.emit("tower_built", {"tower": tower.id, "tower_type": type, "cell": cell, "gold": cost})


static func _pay(s: SimState, tower: Tower, cost: int) -> void:
	s.gold -= cost
	s.stats.gold_spent += cost
	tower.invested += cost


static func _is_whole(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and value == floorf(value))
