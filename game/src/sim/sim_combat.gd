class_name SimCombat
extends RefCounted
## Towers, shots in flight, and what happens when they land.

const HIT_DISTANCE := 0.15
const SHARD_SPEED := 7.0 / SimState.TICK_RATE
const SHARD_FLIGHT_TICKS := 6
## Shards, meteors and lightning reach every altitude.
const ALL_LAYERS := Enemy.LAYER_FLOATING | Enemy.LAYER_SUBMERGED | Enemy.LAYER_FLYING


static func step(s: SimState) -> void:
	for tower: Tower in s.towers:
		if tower.profile != null:
			_step_tower(s, tower)
	# Shots created while landing start moving on the next tick.
	for shot: Projectile in s.projectiles.duplicate():
		_step_projectile(s, shot)
	s.projectiles = s.projectiles.filter(func(shot: Projectile) -> bool: return shot.ticks_left > 0)


## The enemy closest to the village among those in range.
static func pick_target(s: SimState, pos: Vector2, reach: float, targets: int) -> Enemy:
	var best: Enemy = null
	for enemy: Enemy in s.enemies:
		if enemy.alive and enemy.current_layer() & targets and (best == null or enemy.remaining < best.remaining) \
				and enemy.pos.distance_to(pos) <= reach:
			best = enemy
	return best


static func frozen_burst(s: SimState, profile: ShotProfile, enemy: Enemy, depth: int) -> void:
	if depth >= s.content.rules["max_chain_depth"]:
		return
	var data: Dictionary = profile.specials["frozen_burst"]
	s.emit("special", {"bindrune": "frozen_burst", "pos": enemy.pos})
	_scatter(s, profile, enemy.pos, enemy, data["count"], profile.damage * data["damage_factor"], depth + 1)


static func _step_tower(s: SimState, tower: Tower) -> void:
	if tower.cooldown > 0:
		tower.cooldown -= 1
	if tower.cooldown > 0:
		return
	var profile: ShotProfile = tower.profile
	var target: Enemy = pick_target(s, tower.pos, profile.attack_range, profile.targets)
	if target == null:
		return
	tower.cooldown = profile.cooldown_ticks
	var shot: Projectile = _spawn(s, tower.type, profile, tower.pos, target.pos, profile.damage, 0)
	if shot == null:
		return
	shot.area = profile.area
	if profile.homing:
		_chase(shot, target, profile.speed)
	else:
		_set_flight(shot, profile.flight_ticks)
	s.emit("shot_fired", {"tower": tower.id, "projectile": shot.id, "target": target.id})


static func _spawn(s: SimState, kind: String, profile: ShotProfile, origin: Vector2, destination: Vector2, damage: float, depth: int) -> Projectile:
	if s.projectiles.size() >= s.content.rules["max_projectiles"]:
		s.stats.dropped_projectiles += 1
		if depth > 0 or not _drop_one_split(s):
			return null
	var shot := Projectile.new()
	shot.id = s.new_id()
	shot.kind = kind
	shot.profile = profile
	shot.damage = damage
	shot.depth = depth
	shot.pos = origin
	shot.origin = origin
	shot.destination = destination
	s.projectiles.append(shot)
	s.stats.peak_projectiles = maxi(s.stats.peak_projectiles, s.projectiles.size())
	return shot


## At the limit a tower shot takes the place of the most recent split.
static func _drop_one_split(s: SimState) -> bool:
	for i: int in range(s.projectiles.size() - 1, -1, -1):
		if s.projectiles[i].depth > 0:
			s.projectiles.remove_at(i)
			return true
	return false


static func _chase(shot: Projectile, target: Enemy, speed: float) -> void:
	shot.homing = true
	shot.target = target
	shot.speed = speed
	_set_flight(shot, SimState.TICK_RATE * 5)


static func _set_flight(shot: Projectile, flight_ticks: int) -> void:
	shot.ticks_left = flight_ticks
	shot.ticks_total = flight_ticks


static func _step_projectile(s: SimState, shot: Projectile) -> void:
	shot.ticks_left -= 1
	if not shot.homing:
		shot.pos = shot.origin.lerp(shot.destination, 1.0 - float(shot.ticks_left) / shot.ticks_total)
		if shot.ticks_left == 0 and not shot.harmless:
			_land(s, shot, null)
		return
	if shot.target != null and not shot.target.alive:
		shot.target = null
	if shot.target != null:
		shot.destination = shot.target.pos
	shot.pos = shot.pos.move_toward(shot.destination, shot.speed)
	if shot.pos.distance_to(shot.destination) <= HIT_DISTANCE:
		shot.ticks_left = 0
		if shot.target != null:
			_land(s, shot, shot.target)


## Impact: direct hits, then ground, bindrune zone, lightning and shards.
static func _land(s: SimState, shot: Projectile, target: Enemy) -> void:
	var profile: ShotProfile = shot.profile
	var struck: Array[Enemy] = []
	if target != null:
		struck.append(target)
	else:
		struck = _enemies_near(s, shot.pos, shot.area, profile.targets if shot.depth == 0 else ALL_LAYERS)
		if profile.burn_dps > 0.0:
			SimEffects.apply_to_ground(s, shot.pos, "fire", profile)
		if profile.chill > 0:
			SimEffects.apply_to_ground(s, shot.pos, "cold", profile)
	s.emit("impact", {"projectile": shot.id, "kind": shot.kind, "pos": shot.pos, "hits": struck.size()})
	var heavy: bool = profile.heavy and shot.depth == 0
	var source: String = "shot" if shot.depth == 0 else shot.kind
	# The jump starts from the first enemy struck, before the hit can consume its statuses.
	if profile.chain_jumps > 0 and not struck.is_empty():
		_lightning(s, struck[0], shot.damage, profile, shot.depth)
	for enemy: Enemy in struck:
		SimEffects.hit(s, enemy, shot.damage, source, profile, shot.depth, heavy)
	if profile.specials.has("impact_zone"):
		var data: Dictionary = profile.specials["impact_zone"]
		var cell_index: int = SimGrid.index_at(shot.pos)
		if cell_index >= 0:
			SimEffects.add_zone(s, data["zone"], cell_index, data["dps"] + shot.damage * data["damage_ratio"], profile.tower)
	if profile.shard_count > 0 and shot.depth == 0:
		_split(s, shot, struck)


static func _enemies_near(s: SimState, pos: Vector2, area: float, targets: int) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for enemy: Enemy in s.enemies:
		if enemy.alive and enemy.current_layer() & targets and enemy.pos.distance_to(pos) <= area + enemy.radius:
			found.append(enemy)
	found.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		var gap: float = a.pos.distance_squared_to(pos) - b.pos.distance_squared_to(pos)
		return gap < 0.0 if gap != 0.0 else a.id < b.id)
	return found


## Lightning reaches any altitude and never strikes the same enemy twice.
static func _lightning(s: SimState, first: Enemy, damage: float, profile: ShotProfile, depth: int) -> void:
	var visited: Dictionary[int, bool] = {first.id: true}
	var jumps: int = profile.chain_jumps + SimEffects.apply_element(s, first, "lightning", profile, damage, depth)
	var amount: float = damage
	var current: Enemy = first
	while jumps > 0:
		var next: Enemy = _next_jump(s, current, visited, profile)
		if next == null:
			return
		jumps -= 1
		visited[next.id] = true
		amount *= profile.chain_factor
		s.emit("lightning", {"from": current.pos, "to": next.pos, "enemy": next.id})
		jumps += SimEffects.apply_element(s, next, "lightning", profile, amount, depth)
		current = next
		SimEffects.hit(s, next, amount, "lightning", profile, depth + 1, false)


static func _next_jump(s: SimState, from: Enemy, visited: Dictionary[int, bool], profile: ShotProfile) -> Enemy:
	var arc: bool = profile.specials.has("frozen_arc") and from.frozen_ticks > 0
	var best: Enemy = null
	var best_distance: float = INF
	for enemy: Enemy in s.enemies:
		if not enemy.alive or visited.has(enemy.id):
			continue
		var distance: float = enemy.pos.distance_to(from.pos)
		if distance < best_distance and (distance <= profile.chain_range or (arc and enemy.frozen_ticks > 0)):
			best = enemy
			best_distance = distance
	return best


static func _split(s: SimState, shot: Projectile, struck: Array[Enemy]) -> void:
	var profile: ShotProfile = shot.profile
	var damage: float = shot.damage * profile.shard_factor
	if profile.specials.has("meteors"):
		_meteors(s, profile, shot.pos, damage)
	else:
		_scatter(s, profile, shot.pos, struck[0] if not struck.is_empty() else null, profile.shard_count, damage, 1)


## Shards chase the closest other enemies; those left over fly off harmlessly.
static func _scatter(s: SimState, profile: ShotProfile, pos: Vector2, excluded: Enemy, count: int, damage: float, depth: int) -> void:
	var reach: float = maxf(profile.shard_range, 1.0)
	var targets: Array[Enemy] = _enemies_near(s, pos, reach, ALL_LAYERS)
	targets.erase(excluded)
	for i: int in count:
		var direction: Vector2 = Vector2.from_angle(TAU * (i + s.rng.randf()) / count)
		var shard: Projectile = _spawn(s, "shard", profile, pos, pos + direction * reach, damage, depth)
		if shard == null:
			return
		if i < targets.size():
			_chase(shard, targets[i], SHARD_SPEED)
		else:
			shard.harmless = true
			_set_flight(shard, SHARD_FLIGHT_TICKS)


## Meteors also fall on the enemy that was hit, or at random when nobody is near.
static func _meteors(s: SimState, profile: ShotProfile, pos: Vector2, damage: float) -> void:
	var data: Dictionary = profile.specials["meteors"]
	var reach: float = profile.shard_range + data["range_bonus"]
	var targets: Array[Enemy] = _enemies_near(s, pos, reach, ALL_LAYERS)
	for i: int in profile.shard_count:
		var destination: Vector2 = pos + Vector2.from_angle(s.rng.randf() * TAU) * reach * s.rng.randf()
		if not targets.is_empty():
			destination = targets[i % targets.size()].pos
		var meteor: Projectile = _spawn(s, "meteor", profile, destination + Vector2(1.0, -4.0), destination, damage * data["damage_factor"], 1)
		if meteor == null:
			return
		meteor.area = data["area"]
		_set_flight(meteor, SimState.ticks(data["fall_time"]) + i * 2)
