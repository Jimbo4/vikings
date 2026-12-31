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
	"pour": {"cell": "cell"},
}

## Larger than any place, slot or turn in a command.
const MAX_NUMBER := 1000000

const ERRORS: Array[String] = [
	"unknown_command", "bad_arguments", "match_over", "outside_grid", "unknown_tower", "not_buildable",
	"occupied", "not_enough_gold", "no_tower", "max_grade", "unknown_raft", "raft_not_on_water",
	"raft_reserved_cell", "enemy_in_the_way", "raft_blocks_path", "rune_not_owned", "no_free_slot", "rune_at_max",
	"no_offer", "wave_not_ready", "nothing_to_undo", "tower_locked", "raft_on_deep",
	"no_reroll", "no_raft", "raft_fixed", "raft_in_use",
	"rune_stays",
	"no_potion", "potion_drunk", "potion_useless",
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
		"pour":
			return SimPotions.check(s, command["cell"])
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
			s.take_back(refund)
			remove_tower(s, tower)
			s.emit("tower_sold", {"tower": tower.id, "gold": refund})
		"place_raft":
			var cells: Array[Vector2i] = raft_cells(s, command["raft"], command["cell"], command["rotation"])
			var cost: int = SimBazaar.raft_cost(s, command["raft"])
			var resold: int = s.resold
			s.spend(cost)
			# Boats have already changed their way: during a wave it stays.
			s.last_placement = {"raft": command["raft"], "hand": s.rafts.duplicate(), "rng": s.raft_rng.state, "gold": cost, "resold": resold} if not s.has_enemies() else {}
			s.grid.place_raft(s.rafts_bought, cells)
			SimTraffic.turn_away(s, cells)
			if s.level["raft_waves"] > 0:
				# The wave that is going on does not count.
				s.slabs[s.rafts_bought] = s.level["raft_waves"] + int(s.has_enemies())
			s.rafts_bought += 1
			s.raft_costs.append(cost)
			SimBazaar.take_raft(s, command["raft"])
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
			s.take_back(refund)
			s.last_placement = {}
			s.emit("raft_removed", {"cells": cells, "gold": refund})
		"pour":
			SimPotions.pour(s, command["cell"])


## Its runes go back to the bag.
static func remove_tower(s: SimState, tower: Tower) -> void:
	s.runes.append_array(tower.runes)
	s.towers.erase(tower)
	s.tower_at.erase(tower.cell)
	if s.content.towers[tower.type]["in_water"]:
		s.grid.set_taken(tower.cell, false)
	if tower.id in [s.last_placement.get("tower"), s.last_placement.get("drinker")]:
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
	elif last.has("drinker"):
		gold = last["gold"]
		SimPotions.undo(s)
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
	s.resold = clampi(last["resold"], s.resold, s.gold)
	s.last_placement = {}
	s.emit("placement_undone", {"raft": last.has("raft"), "gold": gold})


static func upgrade_cost(s: SimState, tower: Tower) -> int:
	var grades: Array = s.content.towers[tower.type]["grades"]
	var is_last: bool = tower.grade == grades.size() - 1
	return maxi(grades[tower.grade]["cost"] - (s.boons.last_upgrade if is_last else 0), 1)


static func sell_value(s: SimState, tower: Tower) -> int:
	if s.boons.full_refund and not s.has_enemies():
		return tower.invested
	return floori(tower.invested * s.content.rules["sell_refund"])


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
		tower.profile = SimPotions.profile_of(s, tower, tower.grade)
		SimRunes.discover(s, SimPotions.runes_of(tower), tower.type)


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
	return "" if s.gold >= SimBazaar.build_cost(s, type) else "not_enough_gold"


## Why a tower that stands in the water cannot take this cell: it follows the rules of a raft.
static func water_error(s: SimState, cell: Vector2i) -> String:
	var error: String = raft_cell_error(s, cell)
	return error if error != "" else _way_error(s, [cell])


## Boats must still get through once these cells are covered: those to come and those here.
static func _way_error(s: SimState, cells: Array[Vector2i]) -> String:
	if SimTraffic.is_busy(s, cells):
		return "enemy_in_the_way"
	var layer: PackedInt32Array = s.grid.with_every_raft(cells)
	var is_open: bool = s.enemy_sizes.all(func(size: int) -> bool: return s.grid.has_route(size, layer))
	return "" if is_open and SimTraffic.keeps_ways(s, cells) else "raft_blocks_path"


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
	if raft < 0 or raft >= s.rafts.size() or s.rafts[raft] == SimBazaar.EMPTY:
		return "unknown_raft"
	var cells: Array[Vector2i] = raft_cells(s, raft, origin, rotation)
	for cell: Vector2i in cells:
		var cell_error: String = raft_cell_error(s, cell)
		if cell_error != "":
			return cell_error
	var error: String = _way_error(s, cells)
	if error != "":
		return error
	return "" if s.gold >= SimBazaar.raft_cost(s, raft) else "not_enough_gold"


static func raft_refund(s: SimState, cell: Vector2i) -> int:
	return floori(s.raft_costs[s.grid.raft_at(cell)] * s.boons.raft_refund)


static func _check_remove_raft(s: SimState, cell: Vector2i) -> String:
	if s.boons.raft_refund <= 0.0:
		return "raft_fixed"
	if s.grid.raft_at(cell) < 0:
		return "no_raft"
	return "raft_in_use" if s.grid.raft_cells(s.grid.raft_at(cell)).any(func(covered: Vector2i) -> bool: return s.tower_at.has(covered)) else ""


static func _build(s: SimState, type: String, cell: Vector2i) -> void:
	var cost: int = SimBazaar.build_cost(s, type)
	var tower := Tower.new()
	tower.id = s.new_id()
	tower.type = type
	tower.cell = cell
	tower.pos = SimGrid.center(cell)
	var resold: int = s.resold
	_pay(s, tower, cost)
	s.towers.append(tower)
	s.tower_at[cell] = tower
	if s.content.towers[type]["in_water"]:
		s.grid.set_taken(cell, true)
		SimTraffic.turn_away(s, [cell])
	SimStats.add(s.stats.towers_built, type, 1)
	s.last_placement = {"tower": tower.id, "resold": resold}
	refresh_profiles(s)
	s.emit("tower_built", {"tower": tower.id, "tower_type": type, "cell": cell, "gold": cost})


static func _pay(s: SimState, tower: Tower, cost: int) -> void:
	s.spend(cost)
	tower.invested += cost


## Within limits too: beyond them a number does not fit in a cell, and one too large for
## an int turns into a different one on each processor.
static func _is_whole(value: Variant) -> bool:
	return (value is int or value is float) and value >= -MAX_NUMBER and value <= MAX_NUMBER and value == floorf(value)
