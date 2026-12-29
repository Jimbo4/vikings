class_name SimWaves
extends RefCounted
## Waves, spawning, rune offers, victory and defeat.


## Offers use their own random stream: they depend on the seed, not on the play.
## Whatever is taken first, the second offer always allows a named bindrune.
static func plan_offers(s: SimState) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.match_seed, "offers"])
	var ids: Array = s.content.runes.keys()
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


static func can_start(s: SimState) -> bool:
	return s.phase in [SimState.PHASE_READY, SimState.PHASE_CLEARING, SimState.PHASE_INTERMISSION] \
			and s.waves_started < s.level["waves"].size() and _active_waves(s) < s.content.rules["max_active_waves"]


## Gold for calling the next wave now: a share of its gold, in proportion to the
## wait that is skipped. The first wave has no timer and no reward.
static func early_bonus(s: SimState) -> int:
	if not can_start(s) or s.phase == SimState.PHASE_READY:
		return 0
	var skipped: float = 1.0
	if s.phase == SimState.PHASE_INTERMISSION:
		skipped = float(s.intermission_ticks) / SimState.ticks(s.content.rules["intermission"])
	return floori(wave_gold(s, s.waves_started) * s.content.rules["early_call_max_share"] * skipped)


static func wave_gold(s: SimState, wave_index: int) -> int:
	var wave: Dictionary = s.level["waves"][wave_index]
	var total: int = wave["bonus"]
	for group: Dictionary in wave["groups"]:
		total += group["count"] * s.content.enemies[group["enemy"]]["gold"]
	return total


static func start_next(s: SimState) -> void:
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
	s.spawn_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["tick"] < b["tick"] if a["tick"] != b["tick"] else a["order"] < b["order"])
	s.wave_enemies.append(total)
	s.waves_started += 1
	s.phase = SimState.PHASE_SPAWNING
	s.emit("wave_started", {"wave": s.waves_started})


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


static func reach_shore(s: SimState, enemy: Enemy) -> void:
	SimStats.add(s.stats.leaks_by_enemy, enemy.type, 1)
	var leaving: Array[String] = []
	for i: int in mini(enemy.vikings, s.vikings.size()):
		leaving.append(s.vikings.pop_at(s.rng.randi_range(0, s.vikings.size() - 1)))
	s.emit("enemy_leaked", {"enemy": enemy.id, "enemy_type": enemy.type, "pos": enemy.pos, "vikings": leaving, "left": s.vikings.size()})
	if s.vikings.is_empty() and s.phase != SimState.PHASE_LAB:
		_finish(s, SimState.PHASE_LOST)
	enemy_gone(s, enemy)


## End of tick: opens the intermission or ends the match when nobody is left.
static func check_progress(s: SimState) -> void:
	if s.phase != SimState.PHASE_CLEARING or not s.enemies.is_empty():
		return
	if s.waves_started == s.level["waves"].size():
		_finish(s, SimState.PHASE_WON)
	else:
		s.phase = SimState.PHASE_INTERMISSION
		s.intermission_ticks = SimState.ticks(s.content.rules["intermission"])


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
	enemy.wave = spawn["wave"]
	enemy.max_hp *= s.level["waves"][enemy.wave]["hp_factor"]
	enemy.hp = enemy.max_hp
	var flying: bool = enemy.layer == Enemy.LAYER_FLYING
	var entries: Array[Vector2i] = s.grid.entries if flying else s.grid.open_entries(enemy.size)
	enemy.cell = entries[spawn["entry"] % entries.size()]
	enemy.next = enemy.cell
	# Enemies come into view from one tile above their entry.
	enemy.pos = SimGrid.center(enemy.cell, enemy.size) + Vector2.UP
	SimMovement.update_remaining(s, enemy)
	s.enemies.append(enemy)
	s.emit("enemy_spawned", {"enemy": enemy.id, "enemy_type": enemy.type, "pos": enemy.pos})


## An enemy with the values of its type, not placed yet.
static func create_enemy(s: SimState, type: String) -> Enemy:
	var data: Dictionary = s.content.enemies[type]
	var enemy := Enemy.new()
	enemy.id = s.new_id()
	enemy.type = type
	enemy.max_hp = data["hp"]
	enemy.hp = enemy.max_hp
	enemy.armor = data["armor"]
	enemy.speed = data["speed"] / SimState.TICK_RATE
	enemy.layer = Enemy.LAYER_BITS[data["layer"]]
	enemy.size = data["size"]
	enemy.radius = 0.3 * enemy.size
	enemy.gold = data["gold"]
	enemy.vikings = data["vikings"]
	enemy.freeze_threshold = data["freeze_threshold"]
	return enemy
