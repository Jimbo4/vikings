class_name SimCommands
extends RefCounted
## Player moves. `check` never changes the state and returns an error code, or
## an empty string when the move is allowed. `execute` expects a checked move.

## Command -> fields and their kind; "?" marks those that can be left out.
## Inscribe takes "tower" (a type) or "cell", depending on the "rune_target" rule;
## "slot" replaces the rune already there.
const FIELDS: Dictionary = {
	"build": {"tower": "text", "cell": "cell"},
	"upgrade": {"cell": "cell"},
	"sell": {"cell": "cell"},
	"place_raft": {"raft": "int", "cell": "cell", "rotation": "int"},
	"inscribe": {"rune": "text", "tower": "text?", "cell": "cell?", "slot": "int?"},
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
	"no_offer", "wave_not_ready", "nothing_to_undo", "tower_locked", "tower_limit", "raft_on_floe",
	"no_reroll", "no_raft", "raft_fixed", "raft_in_use",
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
			return _check_inscribe(s, command)
		"choose_rune":
			if s.offers.is_empty():
				return "no_offer"
			return "" if command["choice"] >= 0 and command["choice"] < s.offers[0].size() else "bad_arguments"
		"start_wave":
			return "" if SimWaves.can_start(s) else "wave_not_ready"
		"undo":
			return "nothing_to_undo" if s.last_placement.is_empty() else ""
		"reroll":
			if s.offers.is_empty():
				return "no_offer"
			return "" if s.rerolls > 0 and s.offers[0].size() > 1 and s.offers[0].size() < s.rune_pool.size() else "no_reroll"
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
			if s.content.rules["rune_target"] == "tower":
				s.runes.append_array(tower.runes)
			_remove_tower(s, tower)
			s.emit("tower_sold", {"tower": tower.id, "gold": refund})
		"place_raft":
			var cells: Array[Vector2i] = raft_cells(s, command["raft"], command["cell"], command["rotation"])
			var cost: int = raft_cost(s, command["raft"])
			s.gold -= cost
			s.stats.gold_spent += cost
			s.last_placement = {"raft": command["raft"], "cells": cells, "hand": s.rafts.duplicate(), "rng": s.raft_rng.state, "gold": cost}
			s.grid.place_raft(s.rafts_bought, cells)
			s.rafts_bought += 1
			s.raft_costs.append(cost)
			s.rafts.remove_at(command["raft"])
			fill_raft_hand(s, command["raft"])
			s.emit("raft_placed", {"raft": command["raft"], "cells": cells, "gold": cost})
		"inscribe":
			_inscribe(s, command)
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
		"undo":
			_undo(s)
		"reroll":
			SimWaves.reroll(s)
		"remove_raft":
			var refund: int = raft_refund(s, command["cell"])
			var cells: Array[Vector2i] = s.grid.cells_of_raft(command["cell"])
			s.grid.remove_raft(cells)
			s.gold += refund
			s.last_placement = {}
			s.emit("raft_removed", {"cells": cells, "gold": refund})


static func _remove_tower(s: SimState, tower: Tower) -> void:
	s.towers.erase(tower)
	s.tower_at.erase(tower.cell)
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
		_remove_tower(s, tower)
	else:
		gold = last["gold"]
		s.grid.remove_raft(last["cells"])
		s.rafts_bought -= 1
		s.raft_costs.pop_back()
		s.rafts.assign(last["hand"])
		s.raft_rng.state = last["rng"]
	s.gold += gold
	s.stats.gold_spent -= gold
	s.last_placement = {}
	s.emit("placement_undone", {"raft": last.has("raft"), "gold": gold})


static func build_cost(s: SimState, type: String) -> int:
	var cost: int = roundi(s.content.towers[type]["cost"] * pow(1.0 + s.content.rules["copy_cost_growth"], tower_count(s, type)))
	var is_first: bool = s.stats.towers_built.values().all(func(count: int) -> bool: return count == 0)
	return maxi(cost - s.boons.first_tower, 1) if is_first else cost


static func tower_count(s: SimState, type: String) -> int:
	var count: int = 0
	for tower: Tower in s.towers:
		if tower.type == type:
			count += 1
	return count


## Most towers of a type that can stand together.
static func tower_limit(s: SimState, type: String) -> int:
	return s.content.rules["tower_type_max"] + (s.boons.clan_extra if type == s.boons.clan else 0)


static func upgrade_cost(s: SimState, tower: Tower) -> int:
	return s.content.towers[tower.type]["grades"][tower.grade]["cost"]


static func sell_value(s: SimState, tower: Tower) -> int:
	if s.boons.full_refund and not s.has_enemies():
		return tower.invested
	return floori(tower.invested * s.content.rules["sell_refund"])


## Runes that an inscribe command writes on: those of a type or of a tower.
## Null when the command does not suit the "rune_target" rule.
static func rune_holder(s: SimState, command: Dictionary) -> Variant:
	if s.content.rules["rune_target"] == "type":
		return s.inscriptions.get(command.get("tower"))
	var tower: Tower = s.tower_at.get(command["cell"]) if command.has("cell") else null
	return tower.runes if tower != null else null


## Price of a raft in the hand: the same for every cell, always, plus what the
## difficulty adds to each raft.
static func raft_cost(s: SimState, raft: int) -> int:
	return s.content.rafts[s.rafts[raft]]["cells"].size() * s.content.rules["raft_cell_cost"] + s.level["raft_extra_cost"]


## Draws the missing shapes; new ones go to `position`, or to the end.
static func fill_raft_hand(s: SimState, position: int = -1) -> void:
	while s.rafts.size() < s.content.rules["raft_hand"] + s.boons.raft_hand:
		var pool: Array = s.level["rafts"].filter(func(type: String) -> bool:
			return s.rafts.count(type) < s.content.rules["raft_same_max"])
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


## Recomputes what each tower shoots, with the runes sent by adjacent menhirs.
## Several menhirs do not add up: the one that sends more runes counts.
static func refresh_profiles(s: SimState) -> void:
	for tower: Tower in s.towers:
		tower.linked_from.clear()
		tower.received_runes.clear()
		tower.ignored_runes.clear()
		if s.content.towers[tower.type]["attack"].is_empty():
			continue
		var best_sender: Tower = null
		var best_sent: int = 0
		for other: Tower in s.towers:
			var sent: int = s.content.towers[other.type]["grades"][other.grade - 1]["runes_transmitted"]
			var gap: Vector2i = (other.cell - tower.cell).abs()
			if sent > 0 and maxi(gap.x, gap.y) == 1:
				tower.linked_from.append(other.id)
				if mini(sent, other.runes.size()) > best_sent:
					best_sender = other
					best_sent = mini(sent, other.runes.size())
		var rune_list: Array[String] = []
		rune_list.assign(tower.runes)
		if best_sender != null:
			tower.received_runes.assign(best_sender.runes.slice(0, best_sent))
		for rune: String in tower.received_runes:
			if rune_list.count(rune) < s.content.runes[rune]["levels"].size():
				rune_list.append(rune)
			else:
				tower.ignored_runes.append(rune)
		tower.profile = ShotProfile.build(s.content, tower.type, tower.grade, rune_list, s.boons.reach)
		_discover(s, rune_list, tower.type)
	SimIce.refresh(s)


static func _discover(s: SimState, rune_list: Array[String], type: String) -> void:
	for id: String in ShotProfile.bindrunes_of(s.content, rune_list):
		if not s.known_bindrunes.has(id):
			s.known_bindrunes.append(id)
			s.emit("bindrune_discovered", {"bindrune": id, "tower_type": type})


static func _check_build(s: SimState, type: String, cell: Vector2i) -> String:
	if not s.content.towers.has(type):
		return "unknown_tower"
	if not s.unlocked.has(type):
		return "tower_locked"
	if tower_count(s, type) >= tower_limit(s, type):
		return "tower_limit"
	if not s.grid.is_buildable(cell):
		return "not_buildable"
	if s.tower_at.has(cell):
		return "occupied"
	return "" if s.gold >= build_cost(s, type) else "not_enough_gold"


## Why a raft cannot cover this cell; empty when it can.
static func raft_cell_error(s: SimState, cell: Vector2i) -> String:
	if not s.grid.inside(cell):
		return "outside_grid"
	if s.grid.entries.has(cell) or s.grid.shore.has(cell):
		return "raft_reserved_cell"
	if s.grid.is_floe(cell):
		return "raft_on_floe"
	return "" if s.grid.is_open_water(SimGrid.index(cell)) else "raft_not_on_water"


static func _check_raft(s: SimState, raft: int, origin: Vector2i, rotation: int) -> String:
	if raft < 0 or raft >= s.rafts.size():
		return "unknown_raft"
	if s.has_enemies():
		return "enemies_on_field"
	var cells: Array[Vector2i] = raft_cells(s, raft, origin, rotation)
	for cell: Vector2i in cells:
		var error: String = raft_cell_error(s, cell)
		if error != "":
			return error
	var layer: PackedInt32Array = s.grid.with_raft(cells)
	for size: int in s.enemy_sizes:
		if not s.grid.has_route(size, layer):
			return "raft_blocks_path"
	return "" if s.gold >= raft_cost(s, raft) else "not_enough_gold"


static func raft_refund(s: SimState, cell: Vector2i) -> int:
	return floori(s.raft_costs[s.grid.raft[SimGrid.index(cell)]] * s.boons.raft_refund)


static func _check_remove_raft(s: SimState, cell: Vector2i) -> String:
	if s.boons.raft_refund <= 0.0:
		return "raft_fixed"
	if not s.grid.inside(cell) or s.grid.raft[SimGrid.index(cell)] < 0:
		return "no_raft"
	if s.has_enemies():
		return "enemies_on_field"
	return "raft_in_use" if s.grid.cells_of_raft(cell).any(func(covered: Vector2i) -> bool: return s.tower_at.has(covered)) else ""


static func _check_inscribe(s: SimState, command: Dictionary) -> String:
	var holder: Variant = rune_holder(s, command)
	if holder == null:
		return "unknown_tower" if s.content.rules["rune_target"] == "type" else "no_tower"
	var rune: String = command["rune"]
	if not s.runes.has(rune):
		return "rune_not_owned"
	var slot: int = command.get("slot", holder.size())
	if slot < 0 or slot > holder.size() or slot >= s.content.rules["rune_slots"]:
		return "no_free_slot"
	var after: Array = holder.duplicate()
	if slot < after.size():
		after.remove_at(slot)
	return "" if after.count(rune) < s.content.runes[rune]["levels"].size() else "rune_at_max"


static func _inscribe(s: SimState, command: Dictionary) -> void:
	var holder: Array = rune_holder(s, command)
	var slot: int = command.get("slot", holder.size())
	var replaced: String = ""
	s.runes.erase(command["rune"])
	if slot < holder.size():
		replaced = holder[slot]
		holder[slot] = command["rune"]
	else:
		holder.append(command["rune"])
	var type: String = command["tower"] if command.has("tower") else s.tower_at[command["cell"]].type
	s.emit("rune_inscribed", {"rune": command["rune"], "tower_type": type, "slot": slot, "replaced": replaced})
	_discover(s, Array(holder, TYPE_STRING, "", null), type)
	refresh_profiles(s)


static func _build(s: SimState, type: String, cell: Vector2i) -> void:
	var cost: int = build_cost(s, type)
	var tower := Tower.new()
	tower.id = s.new_id()
	tower.type = type
	tower.cell = cell
	tower.pos = SimGrid.center(cell)
	if s.content.rules["rune_target"] == "type":
		tower.runes = s.inscriptions[type]
	_pay(s, tower, cost)
	s.towers.append(tower)
	s.tower_at[cell] = tower
	SimStats.add(s.stats.towers_built, type, 1)
	# During a wave only what has not been used yet: see SimCombat.
	var is_idle: bool = s.has_enemies() and s.content.towers[type]["attack"].is_empty()
	s.last_placement = {} if is_idle else {"tower": tower.id}
	refresh_profiles(s)
	s.emit("tower_built", {"tower": tower.id, "tower_type": type, "cell": cell, "gold": cost})


static func _pay(s: SimState, tower: Tower, cost: int) -> void:
	s.gold -= cost
	s.stats.gold_spent += cost
	tower.invested += cost


static func _is_whole(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and value == floorf(value))
