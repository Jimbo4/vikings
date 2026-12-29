class_name SimWaves
extends RefCounted
## Waves, spawning, guardians, rune offers, victory and defeat.

## Seconds between the end of a wave and its guardian.
const GUARDIAN_DELAY := 1.5


## Offers use their own random stream: they depend on the seed, not on the play.
## Whatever is taken first, the second offer always allows a named bindrune.
static func plan_offers(s: SimState) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.match_seed, "offers"])
	var ids: Array[String] = s.rune_pool
	var pairs: Array[Array] = []
	for first: String in ids:
		for second: String in ids:
			if first != second:
				pairs.append([first, second])
	var previous: Array = []
	for wave: int in s.level["rune_offers_after_waves"]:
		var allowed: Array[Array] = pairs
		if s.planned_offers.size() == 1:
			allowed = pairs.filter(func(pair: Array) -> bool: return _completes_bindrune(s.content, previous, pair))
			if allowed.is_empty():
				allowed = pairs
		previous = allowed[rng.randi_range(0, allowed.size() - 1)]
		s.planned_offers[wave] = previous
	var extra := RandomNumberGenerator.new()
	extra.seed = hash([s.match_seed, "extra"])
	for wave: int in s.planned_offers:
		s.planned_offers[wave] = _widened(s, s.planned_offers[wave], extra, 2 + s.boons.offer_extra)


## Other runes for the oldest offer, never the same set.
static func reroll(s: SimState) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.match_seed, "reroll", s.rerolls])
	var before: Array = s.offers[0].duplicate()
	before.sort()
	var after: Array = before
	while after == before:
		s.offers[0] = _widened(s, [], rng, before.size())
		after = s.offers[0].duplicate()
		after.sort()
	s.rerolls -= 1
	s.emit("rune_rerolled", {"runes": s.offers[0].duplicate()})


## The offer with other runes, all different, up to the size that the player has earned.
static func _widened(s: SimState, offer: Array, rng: RandomNumberGenerator, size: int) -> Array:
	var result: Array = offer.duplicate()
	while result.size() < mini(size, s.rune_pool.size()):
		var others: Array = s.rune_pool.filter(func(id: String) -> bool: return not result.has(id))
		result.append(others[rng.randi_range(0, others.size() - 1)])
	return result


static func can_start(s: SimState) -> bool:
	return s.phase in [SimState.PHASE_READY, SimState.PHASE_CLEARING, SimState.PHASE_INTERMISSION] \
			and s.waves_started < s.level["waves"].size() and _active_waves(s) < s.content.rules["max_active_waves"]


## Gold for calling the next wave now, as long as at least half of the wait is
## skipped. The first wave has no timer and no reward.
static func early_bonus(s: SimState) -> int:
	if not can_start(s) or s.phase == SimState.PHASE_READY:
		return 0
	if s.phase == SimState.PHASE_INTERMISSION and s.intermission_ticks * 2 < SimState.ticks(s.content.rules["intermission"]):
		return 0
	return s.content.rules["early_call_gold"]


static func start_next(s: SimState) -> void:
	s.last_placement = {}
	var wave_index: int = s.waves_started
	var total: int = 0
	for group: Dictionary in s.level["waves"][wave_index]["groups"]:
		for i: int in group["count"]:
			s.spawn_queue.append({
				"tick": s.tick + 1 + roundi((group["delay"] + i * group["interval"]) * SimState.TICK_RATE),
				"enemy": group["enemy"],
				"wave": wave_index,
				"entry": group["entry"] if group["entry"] >= 0 else i,
				"order": total,
			})
			total += 1
	_sort_queue(s)
	# The guardian counts from the start: it is still to come when it is the only one left.
	s.wave_enemies.append(total + int(not s.level["waves"][wave_index]["guardian"].is_empty()))
	s.waves_started += 1
	s.phase = SimState.PHASE_SPAWNING
	s.emit("wave_started", {"wave": s.waves_started})
	if SimIce.is_cracking(s):
		s.emit("ice_cracking")


static func step(s: SimState) -> void:
	if s.phase == SimState.PHASE_INTERMISSION:
		s.intermission_ticks -= 1
		if s.intermission_ticks <= 0:
			start_next(s)
	while not s.spawn_queue.is_empty() and s.spawn_queue[0]["tick"] <= s.tick:
		_spawn(s, s.spawn_queue.pop_front())
	if s.phase == SimState.PHASE_SPAWNING and s.spawn_queue.is_empty():
		s.phase = SimState.PHASE_CLEARING


## Called when an enemy dies or reaches the shore.
static func enemy_gone(s: SimState, enemy: Enemy) -> void:
	enemy.alive = false
	if enemy.wave < 0:
		return
	s.wave_enemies[enemy.wave] -= 1
	var guardian: Dictionary = s.level["waves"][enemy.wave]["guardian"]
	if enemy.unlocks != "" and not s.is_over():
		_unlock(s, enemy)
	elif s.wave_enemies[enemy.wave] == 1 and not guardian.is_empty() and not s.is_over():
		_call_guardian(s, enemy.wave, guardian)
	if s.wave_enemies[enemy.wave] > 0 or s.is_over():
		return
	var number: int = enemy.wave + 1
	var bonus: int = s.level["waves"][enemy.wave]["bonus"]
	s.gold += bonus
	s.stats.gold_earned += bonus
	s.emit("wave_cleared", {"wave": number, "gold": bonus})
	if s.planned_offers.has(number):
		s.offers.append(s.planned_offers[number])
		s.emit("rune_offered", {"runes": s.planned_offers[number].duplicate()})


static func _sort_queue(s: SimState) -> void:
	s.spawn_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["tick"] < b["tick"] if a["tick"] != b["tick"] else a["order"] < b["order"])


static func _call_guardian(s: SimState, wave: int, guardian: Dictionary) -> void:
	s.spawn_queue.append({
		"tick": s.tick + SimState.ticks(GUARDIAN_DELAY), "enemy": guardian["enemy"], "wave": wave, "entry": 0, "order": 0,
		"unlocks": guardian["unlocks"],
	})
	_sort_queue(s)
	s.emit("guardian_coming", {"enemy_type": guardian["enemy"], "tower_type": guardian["unlocks"]})


## Beaten or not, the guardian leaves its tower.
static func _unlock(s: SimState, guardian: Enemy) -> void:
	s.unlocked.append(guardian.unlocks)
	s.emit("tower_unlocked", {"tower_type": guardian.unlocks, "pos": guardian.pos})


static func reach_shore(s: SimState, enemy: Enemy) -> void:
	SimStats.add(s.stats.leaks_by_enemy, enemy.type, 1)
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


## End of tick: opens the intermission or ends the match when nobody is left.
static func check_progress(s: SimState) -> void:
	if s.phase != SimState.PHASE_CLEARING or s.has_enemies():
		return
	if s.waves_started == s.level["waves"].size():
		_finish(s, SimState.PHASE_WON)
	else:
		s.phase = SimState.PHASE_INTERMISSION
		s.intermission_ticks = SimState.ticks(s.content.rules["intermission"])
		SimIce.turn(s)


static func _active_waves(s: SimState) -> int:
	return s.wave_enemies.filter(func(left: int) -> bool: return left > 0).size()


static func _completes_bindrune(content: Content, first: Array, second: Array) -> bool:
	return first.all(func(taken: String) -> bool:
		return second.any(func(offered: String) -> bool:
			return not ShotProfile.bindrunes_of(content, [taken, offered] as Array[String]).is_empty()))


static func _finish(s: SimState, phase: String) -> void:
	s.phase = phase
	s.emit("match_ended", {"won": phase == SimState.PHASE_WON, "vikings": s.vikings.size()})


static func _spawn(s: SimState, spawn: Dictionary) -> void:
	var enemy: Enemy = create_enemy(s, spawn["enemy"])
	enemy.unlocks = spawn.get("unlocks", "")
	var flying: bool = enemy.layer == Enemy.LAYER_FLYING
	var entries: Array[Vector2i] = s.grid.entries if flying else s.grid.open_entries(enemy.size)
	enemy.cell = entries[spawn["entry"] % entries.size()]
	enemy.next = enemy.cell
	# Enemies come into view from one tile above their entry.
	enemy.pos = SimGrid.center(enemy.cell, enemy.size) + Vector2.UP
	enter(s, enemy)
	for piece: Enemy in pieces_of(enemy):
		piece.wave = spawn["wave"]
		piece.max_hp *= s.level["waves"][piece.wave]["hp_factor"]
		piece.hp = piece.max_hp
	s.wave_enemies[enemy.wave] += pieces_of(enemy).size() - 1
	s.emit("enemy_spawned", {"enemy": enemy.id, "enemy_type": enemy.type, "pos": enemy.pos})


## The enemy itself, or every piece of a serpent.
static func pieces_of(enemy: Enemy) -> Array[Enemy]:
	return [enemy] if enemy.serpent == null else enemy.serpent.pieces


## Puts on the field an enemy whose position is already set.
static func enter(s: SimState, enemy: Enemy) -> void:
	SimMovement.update_remaining(s, enemy)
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
	enemy.armor = data["armor"]
	enemy.speed = data["speed"] / SimState.TICK_RATE
	enemy.layer = Enemy.LAYER_BITS[data["layer"]]
	enemy.size = data["size"]
	enemy.radius = data["radius"] if data["radius"] > 0.0 else 0.3 * enemy.size
	enemy.gold = data["gold"]
	enemy.vikings = data["vikings"]
	enemy.freeze_threshold = data["freeze_threshold"]
	return enemy
