class_name Simulation
extends RefCounted
## Public interface of a match, shared by the game screen, the bots and the tests.
## Send moves with `apply`, advance time with `step`, read `state` without
## changing it. Same content, level, seed and moves always give the same result.

var state: SimState
## Accepted moves as JSON-ready data: {"tick": int, "command": Dictionary}.
var history: Array[Dictionary] = []


## Options: "difficulty" (medium when missing), "loadout" (a Loadout, empty when missing),
## "tutorial" (the first match of a new player),
## "known_bindrunes" (Array of ids already in the player's codex) and "record_events" (false makes long batches of matches faster).
func _init(content: Content, level_id: String, match_seed: int, options: Dictionary = {}) -> void:
	assert(content.is_valid(), "Invalid content: " + "; ".join(content.errors))
	var difficulty: String = options.get("difficulty", Difficulty.MEDIUM)
	var s := SimState.new()
	if options.has("loadout"):
		s.loadout = options["loadout"].copy()
	s.boons = Boons.of(content, s.loadout)
	var level: Dictionary = s.loadout.entrust(content, content.level(level_id, difficulty), match_seed)
	s.content = content
	s.level_id = level_id
	s.difficulty = difficulty
	s.level = level
	s.match_seed = match_seed
	s.rng.seed = hash([match_seed, "combat"])
	s.grid = SimGrid.new(level["map"])
	s.enemy_sizes = SimGrid.sizes_in_level(content, level)
	s.gold = level["gold"] + s.boons.gold
	s.unlocked.assign(level["towers"])
	s.vikings.assign(content.vikings)
	s.stats = SimStats.new()
	s.record_events = options.get("record_events", true)
	s.known_bindrunes.assign(options.get("known_bindrunes", []))
	s.hand.assign(level["towers"])
	for wave: Dictionary in level["waves"]:
		if wave["guardian"].get("unlocks", "") != "":
			s.hand.append(wave["guardian"]["unlocks"])
	s.rune_pool = s.loadout.owned(content, "rune")
	s.rerolls = s.boons.rerolls
	s.tutorial = options.get("tutorial", false)
	s.raft_rng.seed = hash([match_seed, "rafts"])
	SimBazaar.fill(s)
	SimRunes.plan(s)
	SimVisitor.plan(s)
	state = s


## Tries a move. Returns "" when accepted, otherwise one of SimCommands.ERRORS.
func apply(command: Dictionary) -> String:
	var normalized: Dictionary = SimCommands.normalize(command)
	var error: String = _check(command, normalized)
	if error != "":
		return error
	history.append({"tick": state.tick, "command": _to_json(normalized)})
	SimCommands.execute(state, normalized)
	return ""


## Same answer as `apply`, without making the move.
func check(command: Dictionary) -> String:
	return _check(command, SimCommands.normalize(command))


## Advances by `count` fixed ticks of 1/20 s, stopping at the end of the match.
func step(count: int = 1) -> void:
	while count > 0 and not state.is_over():
		if count > 1 and _is_quiet():
			# Only the last tick counts, for who moves with the clock.
			state.tick += count - 1
			count = 1
		count -= 1
		state.tick += 1
		state.hits_this_tick = 0
		SimWaves.step(state)
		SimZones.step(state)
		SimEffects.step(state)
		SimAbilities.step(state)
		SimActs.step(state)
		SimTentacles.step(state)
		SimElites.step(state)
		SimDiving.step(state)
		SimMovement.step(state)
		SimLightning.step(state)
		SimCombat.step(state)
		state.enemies = state.enemies.filter(func(enemy: Enemy) -> bool: return enemy.alive)
		SimElites.hatch(state)
		if not state.is_over():
			SimWaves.check_progress(state)


## Every accepted move right now, as commands ready for `apply`.
func legal_moves() -> Array[Dictionary]:
	var candidates: Array[Dictionary] = [{"type": "start_wave"}, {"type": "undo"}, {"type": "reroll"}]
	for tower: Tower in state.towers:
		candidates.append({"type": "upgrade", "cell": tower.cell})
		candidates.append({"type": "sell", "cell": tower.cell})
	for tower: Tower in state.towers:
		candidates.append({"type": "pour", "cell": tower.cell})
	for y: int in state.grid.height:
		for x: int in state.grid.width:
			var cell := Vector2i(x, y)
			if state.grid.is_buildable(cell):
				for type: String in state.hand:
					candidates.append({"type": "build", "tower": type, "cell": cell})
				candidates.append({"type": "remove_raft", "cell": cell})
			elif is_melted(cell):
				candidates.append({"type": "remove_raft", "cell": cell})
			elif state.grid.is_open_water(SimGrid.index(cell)):
				for raft: int in state.rafts.size():
					for rotation: int in 4:
						candidates.append({"type": "place_raft", "raft": raft, "cell": cell, "rotation": rotation})
	for tower: Tower in state.towers:
		for rune: String in state.rune_pool:
			for slot: int in state.content.rules["rune_slots"]:
				candidates.append({"type": "inscribe", "rune": rune, "cell": tower.cell, "slot": slot})
		for slot: int in tower.runes.size():
			candidates.append({"type": "take_rune", "cell": tower.cell, "slot": slot})
	if not state.offers.is_empty():
		for choice: int in state.offers[0].size():
			candidates.append({"type": "choose_rune", "choice": choice})
	return candidates.filter(func(command: Dictionary) -> bool: return check(command) == "")


func is_over() -> bool:
	return state.is_over()


func is_won() -> bool:
	return state.phase == SimState.PHASE_WON


## Events since the last call, oldest first.
func take_events() -> Array[Dictionary]:
	var events: Array[Dictionary] = state.events
	state.events = []
	return events


## States of a cell: "burning", "frozen", "wet", "steam"...
func cell_states(cell: Vector2i) -> PackedStringArray:
	var kinds: PackedStringArray = []
	for zone: Zone in state.zones:
		if zone.cell() == cell:
			kinds.append(zone.kind)
	return kinds


## Routes that single cell boats can choose now, the shortest first, as lists of cells.
func routes() -> Array[Array]:
	return state.grid.compute_routes(1, state.grid.raft)


## Price of a raft in the hand.
func raft_cost(raft: int) -> int:
	return SimBazaar.raft_cost(state, raft)


## Waves before the slab of ice over this cell melts, or forms again; 0 where there is none.
func raft_waves_left(cell: Vector2i) -> int:
	return state.slabs.get(state.grid.raft_at(cell), 0)


## A slab that is water now, and will come back.
func is_melted(cell: Vector2i) -> bool:
	return state.grid.melted.has(state.grid.raft_at(cell))


## Preview for dragging a raft: {"error", "cells", "blocked", "routes"}. `blocked`
## are the cells that prevent it, all of them when it closes the passage. `routes` is the
## result after placing it, empty when the move is refused or for who does not want them:
## they take long to find.
func preview_raft(raft: int, cell: Vector2i, rotation: int = 0, wants_routes: bool = true) -> Dictionary:
	var error: String = check({"type": "place_raft", "raft": raft, "cell": cell, "rotation": rotation})
	var cells: Array[Vector2i] = []
	if raft >= 0 and raft < state.rafts.size() and state.rafts[raft] != SimBazaar.EMPTY:
		cells = SimCommands.raft_cells(state, raft, cell, rotation)
	var after: Array[Array] = []
	if error == "" and wants_routes:
		after = state.grid.compute_routes(1, state.grid.with_raft(cells))
	var blocked: Array[Vector2i] = cells.filter(func(covered: Vector2i) -> bool:
		return error == "raft_blocks_path" or SimCommands.raft_cell_error(state, covered) != "" or SimTraffic.is_busy(state, [covered]))
	return {"error": error, "cells": cells, "blocked": blocked, "routes": after}


## Gold that comes back by removing the raft on a cell.
func raft_refund(cell: Vector2i) -> int:
	return SimCommands.raft_refund(state, cell)


func build_cost(tower_type: String) -> int:
	return SimBazaar.build_cost(state, tower_type)


## Price of the next grade, or -1 at the top grade.
func upgrade_cost(tower: Tower) -> int:
	if tower.grade == state.content.towers[tower.type]["grades"].size():
		return -1
	return SimCommands.upgrade_cost(state, tower)


## Gold returned by selling the tower.
func sell_value(tower: Tower) -> int:
	return SimCommands.sell_value(state, tower)


## Groups of the next wave, empty after the last one. A guardian is the last group
## and has "unlocks", empty for one with "boss".
func next_wave() -> Array:
	if state.waves_started >= state.level["waves"].size():
		return []
	var wave: Dictionary = state.level["waves"][state.waves_started]
	var guardian: Dictionary = wave["guardian"]
	return wave["groups"] + ([guardian.merged({"count": 1})] if not guardian.is_empty() else [])


## Guardian that brings a locked tower: {"enemy", "wave", "answers"}, with waves from 1.
func guardian_of(tower_type: String) -> Dictionary:
	for i: int in state.level["waves"].size():
		var guardian: Dictionary = state.level["waves"][i]["guardian"]
		if guardian.get("unlocks") == tower_type:
			return {"enemy": guardian["enemy"], "wave": i + 1, "answers": guardian["answers"]}
	return {}


## Named fusions that one more rune would add to a tower.
func fusions(tower: Tower, rune: String) -> Array[String]:
	var runes: Array[String] = SimPotions.runes_of(tower)
	var before: Array[String] = ShotProfile.bindrunes_of(state.content, runes)
	var after: Array[String] = ShotProfile.bindrunes_of(state.content, runes + ([rune] as Array[String]))
	return after.filter(func(id: String) -> bool: return not before.has(id))


## Rune that comes with the next wave, empty when no elite does.
func next_rune() -> String:
	return state.planned_runes[state.waves_started] if state.waves_started < state.planned_runes.size() else ""


## JSON-ready outcome and statistics.
func summary() -> Dictionary:
	return {
		"level": state.level_id,
		"difficulty": state.difficulty,
		"seed": state.match_seed,
		"phase": state.phase,
		"won": is_won(),
		# Real time at normal speed, without the pauses.
		"seconds": float(state.tick) / SimState.TICK_RATE / state.content.rules["pace"],
		"waves_started": state.waves_started,
		"vikings_left": state.vikings.size(),
		# At the start of each wave, and now.
		"left": state.stats.vikings_by_wave + ([state.vikings.size()] as Array[int]),
		"bosses": state.stats.bosses.duplicate(true),
		"visitor_wave": state.visitor_wave + 1,
		"vikings_back": state.stats.vikings_back,
		"hand": state.hand.duplicate(),
		"towers": state.towers.map(func(tower: Tower) -> Dictionary:
			return {"type": tower.type, "grade": tower.grade, "runes": tower.runes.duplicate()}),
		"rafts_bought": state.rafts_bought,
		"bindrunes": state.known_bindrunes.duplicate(),
		"stats": state.stats.to_dictionary(),
	}


## Fingerprint of everything that influences the rest of the match.
func state_hash() -> int:
	var s: SimState = state
	var parts: Array = [s.tick, s.phase, s.gold, s.vikings, s.rng.state, s.waves_started, s.runes, s.unlocked, s.grid.raft, s.rafts, s.rafts_bought, s.raft_rng.state]
	for enemy: Enemy in s.enemies:
		parts.append([enemy.id, enemy.pos, enemy.hp, enemy.statuses(), enemy.chill_stacks, enemy.freeze_count, enemy.bleed_dps])
	if not s.potion.is_empty():
		parts.append(s.potion)
	for tower: Tower in s.towers:
		if not tower.potion.is_empty():
			parts.append([tower.id, tower.potion])
		parts.append([tower.id, tower.type, tower.cell, tower.grade, tower.cooldown, tower.runes])
		for eagle: Eagle in tower.eagles:
			parts.append([eagle.pos, eagle.returning])
	for shot: Projectile in s.projectiles:
		parts.append([shot.id, shot.pos, shot.ticks_left])
	for bolt: Bolt in s.bolts:
		parts.append([bolt.last.id, bolt.jumps_left, bolt.wait])
	for zone: Zone in s.zones:
		parts.append([zone.id, zone.kind, zone.cell_index, zone.ticks_left])
	for enemy: Enemy in s.enemies:
		if enemy.heal_ticks > 0:
			parts.append([enemy.id, enemy.heal_ticks])
		if enemy.push_count > 0:
			parts.append([enemy.id, enemy.push_left, enemy.push_rest, enemy.push_count])
		if enemy.push_next > 0.0:
			parts.append([enemy.id, enemy.push_next, enemy.push_next_by_water])
	for enemy: Enemy in s.enemies:
		if enemy.dive_down > 0:
			parts.append([enemy.id, enemy.under, enemy.dive_ticks])
		if enemy.elite != "":
			parts.append([enemy.id, enemy.elite, enemy.crust, enemy.elite_ticks])
		if enemy.act != "" or enemy.act_wait > 0:
			parts.append([enemy.id, enemy.act, enemy.act_ticks, enemy.act_wait])
	for tower: Tower in s.towers:
		if tower.disabled_ticks > 0 or tower.awake_ticks > 0:
			parts.append([tower.id, tower.disabled_ticks, tower.awake_ticks])
	for enemy: Enemy in s.enemies:
		if enemy.holds != null or enemy.limb_ticks > 0:
			parts.append([enemy.id, enemy.holds.id if enemy.holds != null else 0, enemy.limb_ticks])
	if s.rune_taken_at >= 0:
		parts.append(s.rune_taken_at)
	if not s.farewells.is_empty() or s.rerolls > 0:
		parts.append([s.farewells, s.rerolls])
	if not s.howls.is_empty():
		parts.append(s.howls)
	if not s.slabs.is_empty():
		parts.append([s.slabs, s.grid.melted])
	return hash(parts)


## Rebuilds a match from its history and advances it to `until_tick`. The options
## must be those of the original match.
static func replay(content: Content, level_id: String, match_seed: int, moves: Array, until_tick: int, options: Dictionary = {}) -> Simulation:
	var simulation := Simulation.new(content, level_id, match_seed, options)
	for move: Dictionary in moves:
		simulation.step(int(move["tick"]) - simulation.state.tick)
		simulation.apply(move["command"])
	simulation.step(until_tick - simulation.state.tick)
	return simulation


## Between two waves, with nothing left to happen: a long wait costs nothing to play
## again.
func _is_quiet() -> bool:
	return state.phase in [SimState.PHASE_READY, SimState.PHASE_INTERMISSION] and state.projectiles.is_empty() and state.bolts.is_empty() and state.zones.is_empty() \
			and state.farewells.is_empty() and state.howls.is_empty() and state.towers.all(func(tower: Tower) -> bool:
				return tower.cooldown <= 0.0 and tower.disabled_ticks == 0 and tower.awake_ticks == 0 and tower.eagles.all(func(eagle: Eagle) -> bool: return eagle.is_at_rest()))


func _check(command: Dictionary, normalized: Dictionary) -> String:
	if normalized.is_empty():
		return "bad_arguments" if SimCommands.FIELDS.has(command.get("type")) else "unknown_command"
	return SimCommands.check(state, normalized)


static func _to_json(command: Dictionary) -> Dictionary:
	var result: Dictionary = command.duplicate()
	if result.has("cell"):
		result["cell"] = [command["cell"].x, command["cell"].y]
	return result
