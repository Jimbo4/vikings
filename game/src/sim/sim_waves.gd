class_name SimWaves
extends RefCounted
## Waves, spawning, guardians, victory and defeat.

## Seconds between the end of a wave and its guardian.
const GUARDIAN_DELAY := 1.5
## Columns at the sides of the map where no flier comes in or lands.
const FLIGHT_MARGIN := 2


## First wave, from 0, where an altitude can come: the one after the guardian that
## answers it, or the first of all when nobody does.
static func threat_from(level: Dictionary, layer: String) -> int:
	for i: int in level["waves"].size():
		if level["waves"][i]["guardian"].get("answers", "") == layer:
			return i + 1
	return 0


## One wave at a time: the next one waits until nobody is left, guardian included (D-045).
static func can_start(s: SimState) -> bool:
	return s.phase in [SimState.PHASE_READY, SimState.PHASE_INTERMISSION] and s.waves_started < s.level["waves"].size()


static func start_next(s: SimState) -> void:
	s.last_placement = {}
	var wave_index: int = s.waves_started
	var total: int = 0
	var luck: RandomNumberGenerator = luck_of(s, wave_index, "groups")
	var rune: String = s.planned_runes[wave_index]
	var elite_group: int = SimElites.group_of(s.content, s.level["waves"][wave_index], rune) if rune != "" else -1
	var entries: Array[int] = SimEntries.of_groups(s, wave_index)
	var last_tick: int = s.tick
	for number: int in s.level["waves"][wave_index]["groups"].size():
		var group: Dictionary = s.level["waves"][wave_index]["groups"][number]
		var spawns: Array[Dictionary] = []
		var start: int = last_tick if group["follows"] else s.tick
		for i: int in group["count"]:
			spawns.append({
				"tick": start + 1 + roundi((group["delay"] + i * group["interval"]) * SimState.TICK_RATE),
				"enemy": group["enemy"],
				"wave": wave_index,
				"entry": entries[number],
			})
		last_tick = spawns[-1]["tick"]
		if number == elite_group:
			SimElites.enlist(s, spawns, rune)
		for spawn: Dictionary in spawns:
			spawn["luck"] = [luck.randf(), luck.randf()]
			spawn["order"] = total
			total += 1
		s.spawn_queue.append_array(spawns)
	total += SimVisitor.enlist(s, wave_index)
	_sort_queue(s)
	# The guardian counts from the start: it is still to come when it is the only one left.
	s.wave_enemies.append(total + int(not s.level["waves"][wave_index]["guardian"].is_empty()))
	s.waves_started += 1
	s.stats.vikings_by_wave.append(s.vikings.size())
	s.phase = SimState.PHASE_SPAWNING
	s.emit("wave_started", {"wave": s.waves_started})
	if s.slabs.keys().any(func(raft: int) -> bool: return SimIce.is_cracking(s, raft)):
		s.emit("ice_cracking")


static func step(s: SimState) -> void:
	while not s.spawn_queue.is_empty() and s.spawn_queue[0]["tick"] <= s.tick:
		_spawn(s, s.spawn_queue.pop_front())
	if s.phase == SimState.PHASE_SPAWNING and s.spawn_queue.is_empty():
		s.phase = SimState.PHASE_CLEARING


## Called when an enemy dies or reaches the shore.
static func enemy_gone(s: SimState, enemy: Enemy) -> void:
	enemy.alive = false
	SimTentacles.gone(s, enemy)
	if enemy.wave < 0:
		return
	s.wave_enemies[enemy.wave] -= 1
	if enemy.elite != "" and not s.is_over():
		s.wave_enemies[enemy.wave] += SimElites.gone(s, enemy)
	var guardian: Dictionary = s.level["waves"][enemy.wave]["guardian"]
	if enemy.unlocks != "" and not s.is_over():
		_unlock(s, enemy)
	elif s.wave_enemies[enemy.wave] == 1 and s.guardian_wave != enemy.wave and not guardian.is_empty() and not s.is_over():
		_call_guardian(s, enemy.wave, guardian)
	if s.wave_enemies[enemy.wave] > 0 or s.is_over():
		return
	var number: int = enemy.wave + 1
	var bonus: int = s.level["waves"][enemy.wave]["bonus"]
	s.gold += bonus
	s.stats.gold_earned += bonus
	s.emit("wave_cleared", {"wave": number, "gold": bonus})
	var rune: String = s.planned_runes[enemy.wave]
	if rune != "" and SimElites.group_of(s.content, s.level["waves"][enemy.wave], rune) < 0:
		SimRunes.fall(s, enemy.wave, enemy.pos)


## Routes depend on the seed, not on the play: they have a random stream of their own.
static func luck_of(s: SimState, wave: int, who: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.match_seed, "routes", wave, who])
	return rng


static func _sort_queue(s: SimState) -> void:
	s.spawn_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["tick"] < b["tick"] if a["tick"] != b["tick"] else a["order"] < b["order"])


static func _call_guardian(s: SimState, wave: int, guardian: Dictionary) -> void:
	s.guardian_wave = wave
	var luck: RandomNumberGenerator = luck_of(s, wave, "guardian")
	s.spawn_queue.append({
		"tick": s.tick + SimState.ticks(GUARDIAN_DELAY), "enemy": guardian["enemy"], "wave": wave, "order": 0,
		"unlocks": guardian["unlocks"], "luck": [luck.randf(), luck.randf()],
		"boss": guardian["boss"], "hp_factor": guardian["hp_factor"], "speed_factor": guardian["speed_factor"], "entry": SimEntries.of_guardian(s, wave),
	})
	_sort_queue(s)
	s.emit("guardian_coming", {"enemy_type": guardian["enemy"], "tower_type": guardian["unlocks"]})


## Beaten or not, the guardian leaves its tower.
static func _unlock(s: SimState, guardian: Enemy) -> void:
	s.unlocked.append(guardian.unlocks)
	s.emit("tower_unlocked", {"tower_type": guardian.unlocks, "pos": guardian.pos})


static func reach_shore(s: SimState, enemy: Enemy) -> void:
	SimStats.add(s.stats.leaks_by_enemy, enemy.type, 1)
	if enemy.notches > 0:
		s.stats.bosses[-1]["ashore"] = true
	var leaving: Array[String] = []
	for i: int in mini(enemy.vikings if enemy.serpent == null else enemy.serpent.vikings_taken(), s.vikings.size()):
		leaving.append(s.vikings.pop_at(s.rng.randi_range(0, s.vikings.size() - 1)))
	s.emit("enemy_leaked", {"enemy": enemy.id, "enemy_type": enemy.type, "pos": enemy.pos, "vikings": leaving, "left": s.vikings.size()})
	if not s.boons.farewell.is_empty():
		s.farewells.append({"tick": s.tick + SimState.ticks(s.boons.farewell["delay"]), "pos": enemy.pos, "vikings": leaving.size()})
	if s.vikings.is_empty() and s.phase != SimState.PHASE_LAB:
		_finish(s, SimState.PHASE_LOST)
	if enemy.serpent == null:
		enemy_gone(s, enemy)
		return
	for piece: Enemy in enemy.serpent.pieces:
		enemy_gone(s, piece)
	enemy.serpent.pieces.clear()


## End of tick: opens the intermission, as long as the player wants, or ends the match
## when nobody is left.
static func check_progress(s: SimState) -> void:
	if s.phase != SimState.PHASE_CLEARING or s.has_enemies():
		return
	if s.waves_started == s.level["waves"].size():
		_finish(s, SimState.PHASE_WON)
	else:
		s.phase = SimState.PHASE_INTERMISSION
		SimIce.wave_over(s)
		SimBazaar.wave_over(s)
		SimRunes.wave_over(s)
		SimEntries.announce(s)


static func _finish(s: SimState, phase: String) -> void:
	s.phase = phase
	s.emit("match_ended", {"won": phase == SimState.PHASE_WON, "vikings": s.vikings.size()})


static func _spawn(s: SimState, spawn: Dictionary) -> void:
	var enemy: Enemy = create_enemy(s, spawn["enemy"])
	if s.content.enemies[enemy.type]["grips"]:
		SimTentacles.come(s, enemy, spawn["wave"], s.grid.entries[spawn["entry"]])
		return
	enemy.unlocks = spawn.get("unlocks", "")
	if s.content.enemies[enemy.type]["crosses"]:
		SimVisitor.place(s, enemy, spawn["luck"])
	else:
		_choose_way(s, enemy, spawn["luck"], spawn["entry"])
		enemy.next = enemy.cell
		# Enemies come into view from one tile beyond their entry.
		enemy.heading = s.grid.way_in(enemy.cell)
		enemy.pos = SimGrid.center(enemy.cell, enemy.size) - Vector2(enemy.heading)
	enter(s, enemy)
	for piece: Enemy in pieces_of(enemy):
		piece.wave = spawn["wave"]
		piece.strengthen(s.level["waves"][piece.wave]["hp_factor"] * spawn.get("hp_factor", 1.0))
		piece.speed *= spawn.get("speed_factor", 1.0)
	if spawn.get("boss", false):
		enemy.become_boss()
		s.stats.bosses.append({"enemy": enemy.type, "wave": enemy.wave + 1, "notches": enemy.notches, "broken": 0, "ashore": false})
	if spawn.get("elite", "") != "":
		SimElites.crown(s, enemy, spawn["elite"])
	s.wave_enemies[enemy.wave] += pieces_of(enemy).size() - 1
	s.emit("enemy_spawned", {"enemy": enemy.id, "enemy_type": enemy.type, "pos": enemy.pos, "elite": enemy.elite})


## Boats take one of the routes from their entry, fliers a straight line between any two columns.
## `luck` are two numbers from 0 to 1.
static func _choose_way(s: SimState, enemy: Enemy, luck: Array, entry: int = 0) -> void:
	if enemy.layer == Enemy.LAYER_FLYING:
		var columns: int = s.grid.width - 2 * FLIGHT_MARGIN
		enemy.cell = Vector2i(FLIGHT_MARGIN + int(luck[0] * columns), 0)
		enemy.landing = SimGrid.center(Vector2i(FLIGHT_MARGIN + int(luck[1] * columns), s.grid.height - 1))
		return
	if s.content.enemies[enemy.type]["gnaws"] > 0.0:
		enemy.way = SimActs.shortest_way(s, enemy)
		enemy.cell = s.grid.entries[entry]
		return
	var ways: Array = s.grid.wide_ways(enemy.size, entry) if s.content.enemies[enemy.type]["wide"] else []
	if ways.is_empty():
		ways = s.grid.ways(enemy.size, entry)
	enemy.way = ways[mini(int(luck[0] * ways.size()), ways.size() - 1)]
	enemy.cell = s.grid.entries[entry]


## The enemy itself, or every piece of a serpent.
static func pieces_of(enemy: Enemy) -> Array[Enemy]:
	return [enemy] if enemy.serpent == null else enemy.serpent.pieces


## Puts on the field an enemy whose position is already set. Without a route it takes
## the shortest one, or flies to the closest shore.
static func enter(s: SimState, enemy: Enemy) -> void:
	if s.content.enemies[enemy.type]["crosses"]:
		s.visitor = enemy
	if enemy.way.is_empty():
		enemy.way = SimActs.shortest_way(s, enemy)
	if enemy.landing == Vector2.INF:
		for cell: Vector2i in s.grid.shore:
			if enemy.pos.distance_to(SimGrid.center(cell)) < enemy.pos.distance_to(enemy.landing):
				enemy.landing = SimGrid.center(cell)
	SimMovement.update_remaining(enemy)
	enemy.trip = enemy.remaining if not s.content.enemies[enemy.type]["crosses"] else 0.0
	if enemy.serpent != null:
		enemy.serpent.start_wake()
	s.enemies.append_array(pieces_of(enemy))


## An enemy with the values of its type, not placed yet. For a serpent it is the
## head, already joined to the other pieces.
static func create_enemy(s: SimState, type: String) -> Enemy:
	var data: Dictionary = s.content.enemies[type]
	var head: Enemy = _create_piece(s, type, data)
	if data["segments"].is_empty():
		return head
	var segments: Dictionary = data["segments"]
	var serpent := Serpent.new()
	serpent.spacing = segments["spacing"]
	serpent.haste = segments["haste"]
	serpent.head_guard = segments["head_guard"]
	serpent.pieces.append(head)
	for i: int in segments["body_count"] + 1:
		serpent.pieces.append(_create_piece(s, type, data))
		serpent.pieces[-1].max_hp = segments["body_hp"]
	serpent.pieces[-1].max_hp = segments["tail_hp"]
	serpent.length = serpent.pieces.size()
	@warning_ignore("integer_division")
	var share: int = data["gold"] / serpent.length
	for piece: Enemy in serpent.pieces:
		piece.serpent = serpent
		piece.part = Serpent.BODY
		piece.hp = piece.max_hp
		piece.gold = share
	serpent.pieces[-1].part = Serpent.TAIL
	head.part = Serpent.HEAD
	head.gold = data["gold"] - share * (serpent.length - 1)
	return head


static func _create_piece(s: SimState, type: String, data: Dictionary) -> Enemy:
	var enemy := Enemy.new()
	enemy.id = s.new_id()
	enemy.type = type
	enemy.max_hp = data["hp"]
	enemy.hp = enemy.max_hp
	enemy.speed = data["speed"] / SimState.TICK_RATE
	enemy.layer = Enemy.LAYER_BITS[data["layer"]]
	enemy.size = data["size"]
	enemy.radius = data["radius"] if data["radius"] > 0.0 else 0.3 * enemy.size
	enemy.gold = data["gold"]
	enemy.vikings = data["vikings"]
	enemy.freeze_threshold = data["freeze_threshold"]
	enemy.frozen_pace = data["frozen_pace"]
	enemy.steady = data["steady"]
	SimDiving.teach(enemy, data["dive"])
	return enemy
