class_name SimEffects
extends RefCounted
## Damage, statuses and elemental reactions on enemies. Reactions come from data
## and work in the same way for every source.

## Burning and bleeding hurt every this many ticks.
const BURN_INTERVAL := 5


static func step(s: SimState) -> void:
	for enemy: Enemy in s.enemies:
		if enemy.alive:
			_step_statuses(s, enemy)


## Damage over time has no `chain`, so it cannot cause further effects.
static func deal_damage(s: SimState, enemy: Enemy, amount: float, source: String, profile: ShotProfile,
		chain: HitChain = null, generation: int = 0, was_frozen: bool = false, stopped: bool = false) -> void:
	if not enemy.alive or amount <= 0.0:
		return
	if enemy.serpent != null:
		amount *= enemy.serpent.damage_factor(enemy)
	var dealt: float = minf(amount, enemy.hp)
	enemy.hp -= amount
	s.stats.count_damage(dealt, source, profile, generation)
	if s.record_events:
		s.emit("damage", {
			"enemy": enemy.id, "amount": dealt, "source": source, "tower_type": profile.tower,
			"runes": profile.runes.keys(), "generation": generation, "pos": enemy.pos, "stopped": stopped,
		})
	if enemy.hp > 0.0:
		return
	SimStats.add(s.stats.kills_by_tower, profile.tower, 1)
	var frozen: bool = was_frozen or enemy.frozen_ticks > 0
	_kill(s, enemy, source, profile)
	if enemy.serpent != null:
		_lose_piece(s, enemy, source, profile)
	if chain != null and profile.specials.has("overkill"):
		SimCombat.carry_on(s, profile, enemy, chain, generation, -enemy.hp)
	if frozen and chain != null and profile.specials.has("frozen_burst"):
		SimCombat.frozen_burst(s, profile, enemy, chain, generation)


static func _kill(s: SimState, enemy: Enemy, source: String, profile: ShotProfile) -> void:
	s.gold += enemy.gold
	s.stats.gold_earned += enemy.gold
	s.emit("enemy_killed", {
		"enemy": enemy.id, "enemy_type": enemy.type, "part": enemy.part, "pos": enemy.pos, "gold": enemy.gold,
		"source": source, "tower_type": profile.tower,
	})
	SimAbilities.sunk(s, enemy)
	SimWaves.enemy_gone(s, enemy)
	SimTentacles.cut(s, enemy, profile)


## Without its head the whole serpent dies.
static func _lose_piece(s: SimState, piece: Enemy, source: String, profile: ShotProfile) -> void:
	piece.serpent.pieces.erase(piece)
	if piece.part != Serpent.HEAD:
		return
	for other: Enemy in piece.serpent.pieces:
		_kill(s, other, source, profile)
	piece.serpent.pieces.clear()


static func after_armor(s: SimState, enemy: Enemy, amount: float, chain: HitChain) -> float:
	return maxf(amount - enemy.armor * chain.armor_scale * chain.armor_share, s.content.rules["min_damage"] * chain.armor_scale)


## True when the armor of everybody struck takes at least half of the damage.
static func is_stopped(s: SimState, struck: Array[Enemy], amount: float, chain: HitChain) -> bool:
	return not struck.is_empty() and struck.all(func(enemy: Enemy) -> bool:
		return enemy.armor > 0.0 and after_armor(s, enemy, amount, chain) <= amount / 2.0)


## One hit of a chain: armor, direct damage, then the elements it carries.
static func hit(s: SimState, enemy: Enemy, amount: float, source: String, profile: ShotProfile, chain: HitChain, generation: int) -> void:
	if not enemy.alive or not chain.claim(enemy, generation, source):
		return
	s.hits_this_tick += 1
	if s.hits_this_tick > s.content.rules["max_hits_per_tick"]:
		s.stats.dropped_hits += 1
		return
	if SimElites.breaks_crust(s, enemy, profile.burn_dps > 0.0):
		return
	deal_damage(s, enemy, after_armor(s, enemy, amount, chain), source, profile, chain, generation, false,
			s.record_events and is_stopped(s, [enemy], amount, chain))
	if profile.bleed_ratio > 0.0 and generation == 1:
		wound(s, enemy, profile, amount)
	if profile.slow > 0.0 and generation == 1:
		slow_down(s, enemy, profile)
	if profile.heavy and generation == 1:
		apply_element(s, enemy, "heavy", profile, amount, chain, generation)
	if profile.burn_dps > 0.0:
		apply_element(s, enemy, "fire", profile, amount, chain, generation)
	if profile.chill > 0:
		apply_element(s, enemy, "cold", profile, amount, chain, generation)
	# Last, so that the water of a hit helps the next one and not itself.
	if profile.soaks and enemy.alive:
		soak(s, enemy)
	var tiles: float = profile.push
	if generation == 1:
		tiles += chain.drag
		chain.drag = 0.0
	SimMovement.push(s, enemy, tiles, profile.soaks)
	if profile.specials.has("sweep") and generation == 1:
		SimCombat.sweep(s, enemy, profile)


## Reactions that consume a status replace the normal effect of the element; the
## others are added to it.
static func apply_element(s: SimState, enemy: Enemy, element: String, profile: ShotProfile, amount: float = 0.0,
		chain: HitChain = null, generation: int = 0) -> void:
	if not enemy.alive:
		return
	for reaction: Dictionary in s.content.status_reactions[element]:
		if not _has_any(enemy, reaction["status"]) or (reaction["effect"] == "freeze" and enemy.freeze_immunity > 0):
			continue
		if element == "heavy" and enemy.frozen_since == s.tick:
			continue
		_react(s, enemy, reaction, profile, amount, chain, generation)
		if not reaction["consume"].is_empty():
			return
	match element:
		"fire":
			ignite(s, enemy, profile)
		"cold":
			chill(s, enemy, profile)


static func ignite(s: SimState, enemy: Enemy, profile: ShotProfile) -> void:
	if enemy.fireproof:
		return
	if enemy.burn_ticks == 0:
		s.emit("status_applied", {"enemy": enemy.id, "status": "burning"})
	enemy.burn_ticks = maxi(enemy.burn_ticks, profile.burn_ticks)
	if profile.burn_dps >= enemy.burn_dps:
		enemy.burn_dps = profile.burn_dps
		enemy.burn_profile = profile


static func chill(s: SimState, enemy: Enemy, profile: ShotProfile) -> void:
	if enemy.chill_ticks == 0:
		s.emit("status_applied", {"enemy": enemy.id, "status": "chilled"})
	enemy.chill_ticks = SimState.ticks(s.content.statuses["chilled"]["duration"])
	enemy.chill_slow = maxf(enemy.chill_slow, profile.chill_slow)
	if enemy.frozen_ticks > 0:
		return
	enemy.chill_stacks = mini(enemy.chill_stacks + profile.chill, enemy.freeze_threshold)
	if enemy.chill_stacks >= enemy.freeze_threshold and enemy.freeze_immunity == 0:
		freeze(s, enemy)


## Every freeze on the same enemy is shorter, down to a minimum. The slowdown stays,
## the count towards the next freeze restarts.
static func freeze(s: SimState, enemy: Enemy) -> void:
	var data: Dictionary = s.content.statuses["frozen"]
	var seconds: float = data["duration"] * pow(data["repeat_factor"], enemy.freeze_count)
	enemy.chill_stacks = 0
	enemy.frozen_ticks = SimState.ticks(maxf(seconds, data["min_duration"]))
	enemy.freeze_count += 1
	enemy.frozen_since = s.tick
	s.emit("status_applied", {"enemy": enemy.id, "status": "frozen"})


## Wounds ignore armor and add up, until they are worth a few full hits.
static func wound(s: SimState, enemy: Enemy, profile: ShotProfile, amount: float) -> void:
	if not enemy.alive:
		return
	if enemy.bleed_ticks == 0:
		s.emit("status_applied", {"enemy": enemy.id, "status": "bleeding"})
	var most: float = profile.damage * profile.bleed_ratio * s.content.statuses["bleeding"]["max_stacks"]
	enemy.bleed_ticks = maxi(enemy.bleed_ticks, profile.bleed_ticks)
	enemy.bleed_dps = maxf(enemy.bleed_dps, minf(enemy.bleed_dps + amount * profile.bleed_ratio, most))
	enemy.bleed_profile = profile


static func slow_down(s: SimState, enemy: Enemy, profile: ShotProfile) -> void:
	if not enemy.alive:
		return
	if enemy.slow_ticks == 0:
		s.emit("status_applied", {"enemy": enemy.id, "status": "slowed"})
	enemy.slow_ticks = maxi(enemy.slow_ticks, profile.slow_ticks)
	enemy.slow = maxf(enemy.slow, profile.slow)


static func soak(s: SimState, enemy: Enemy) -> void:
	if enemy.wet_ticks == 0:
		s.emit("status_applied", {"enemy": enemy.id, "status": "wet"})
	enemy.wet_ticks = SimState.ticks(s.content.statuses["wet"]["duration"])


static func _has_any(enemy: Enemy, statuses: Array) -> bool:
	for status: String in statuses:
		if enemy.has_status(status):
			return true
	return false


static func _react(s: SimState, enemy: Enemy, reaction: Dictionary, profile: ShotProfile, amount: float,
		chain: HitChain, generation: int) -> void:
	var was_frozen: bool = enemy.frozen_ticks > 0
	for status: String in reaction["consume"]:
		enemy.clear_status(status)
	s.count_reaction(reaction["id"], enemy.pos)
	var cell_index: int = SimGrid.index_at(enemy.pos)
	match reaction["effect"]:
		"freeze":
			freeze(s, enemy)
			if cell_index >= 0 and s.grid.is_open_water(cell_index):
				SimZones.add(s, reaction["zone"], cell_index, profile)
		"zone":
			if cell_index >= 0:
				SimZones.add(s, reaction["zone"], cell_index, profile)
		"burst":
			_burst(s, enemy, reaction, profile, amount, chain, generation, was_frozen)


## The splinters of a shattered enemy are the next generation of the chain.
static func _burst(s: SimState, enemy: Enemy, reaction: Dictionary, profile: ShotProfile, amount: float,
		chain: HitChain, generation: int, was_frozen: bool) -> void:
	var center: Vector2 = enemy.pos
	deal_damage(s, enemy, amount * reaction["damage_factor"], reaction["id"], profile, chain, generation, was_frozen)
	if generation >= s.content.rules["max_generations"]:
		return
	for other: Enemy in s.enemies:
		if other != enemy and other.alive and not SimDiving.escapes(other, profile) and other.pos.distance_to(center) <= reaction["radius"] + other.radius \
				and chain.claim(other, generation + 1, reaction["id"]):
			deal_damage(s, other, amount * reaction["splash_factor"], reaction["id"], profile, chain, generation + 1)


static func _step_statuses(s: SimState, enemy: Enemy) -> void:
	if enemy.surfaced_ticks > 0:
		enemy.surfaced_ticks -= 1
	if enemy.freeze_immunity > 0:
		enemy.freeze_immunity -= 1
	if enemy.wet_ticks > 0:
		enemy.wet_ticks -= 1
	if enemy.slow_ticks > 0:
		enemy.slow_ticks -= 1
		if enemy.slow_ticks == 0:
			enemy.clear_status("slowed")
	if enemy.chill_ticks > 0:
		enemy.chill_ticks -= 1
		if enemy.chill_ticks == 0:
			enemy.clear_status("chilled")
	if enemy.frozen_ticks > 0:
		enemy.frozen_ticks -= 1
		if enemy.frozen_ticks == 0:
			enemy.freeze_immunity = SimState.ticks(s.content.statuses["frozen"]["immunity"])
			# Melting ice leaves the enemy wet.
			soak(s, enemy)
	if enemy.burn_ticks > 0:
		enemy.burn_ticks -= 1
		if (s.tick + enemy.id) % BURN_INTERVAL == 0:
			deal_damage(s, enemy, enemy.burn_dps * BURN_INTERVAL / SimState.TICK_RATE, "burning", enemy.burn_profile)
		if enemy.burn_ticks == 0:
			enemy.burn_dps = 0.0
	if enemy.bleed_ticks > 0:
		enemy.bleed_ticks -= 1
		if (s.tick + enemy.id) % BURN_INTERVAL == 0:
			deal_damage(s, enemy, enemy.bleed_dps * BURN_INTERVAL / SimState.TICK_RATE, "bleeding", enemy.bleed_profile)
		if enemy.bleed_ticks == 0:
			enemy.bleed_dps = 0.0
