class_name SimCombat
extends RefCounted
## Towers, shots in flight, and what happens when they land.

const HIT_DISTANCE := 0.15
const SHARD_SPEED := 7.0 / SimState.TICK_RATE
## Towers do not aim at who is still out of sight. On a phone the sides of the map are
## those of the screen.
const TOP_EDGE := -0.6
const STRAY_SHARD_TICKS := 6
## Tiles between the shots of a piercing volley when they leave.
const ABREAST := 0.35
## Between two rings of the same volley.
const WAVE_GAP := 4
## Tiles that the ring of a nova crosses in its flight: the largest map, corner to corner.
const NOVA_REACH := 18.0
## Steps of a charge that can be seen and heard.
const CHARGE_STEPS := 5
## Secondary effects reach every altitude, except under water: see SimDiving.
const ALL_LAYERS := Enemy.LAYER_FLOATING | Enemy.LAYER_SUBMERGED | Enemy.LAYER_FLYING


static func step(s: SimState) -> void:
	for tower: Tower in s.towers:
		_step_tower(s, tower)
	# Shots created while landing start moving on the next tick.
	for shot: Projectile in s.projectiles.duplicate():
		if shot.ticks_left > 0:
			_step_projectile(s, shot)
	s.projectiles = s.projectiles.filter(func(shot: Projectile) -> bool: return shot.ticks_left > 0)
	for tower: Tower in s.towers:
		if tower.profile.swoop:
			SimEagles.step(s, tower)


## The enemy closest to the shore among those in range, first on the `prefers` layer. A
## visitor comes before everybody.
static func pick_target(s: SimState, pos: Vector2, reach: float, targets: int, prefers: int = 0,
		spared: Array[Enemy] = []) -> Enemy:
	var visitor: Enemy = s.visitor
	if visitor != null and visitor.alive and visitor.current_layer() & targets and SimVisitor.is_in_sight(s) and visitor.pos.distance_to(pos) <= reach * visitor.sight and not spared.has(visitor):
		return visitor
	if targets & prefers:
		var preferred: Enemy = pick_target(s, pos, reach, prefers, 0, spared)
		if preferred != null:
			return preferred
	var best: Enemy = null
	for enemy: Enemy in s.enemies:
		if enemy.alive and enemy != visitor and enemy.pos.y > TOP_EDGE and enemy.pos.x > 0.0 and enemy.pos.x < s.grid.width and enemy.current_layer() & targets and (best == null or enemy.remaining < best.remaining) \
				and enemy.pos.distance_to(pos) <= reach * enemy.sight and not spared.has(enemy):
			best = enemy
	return best


## Skadi: an enemy killed while frozen bursts into the next generation of shards.
static func frozen_burst(s: SimState, profile: ShotProfile, enemy: Enemy, chain: HitChain, generation: int) -> void:
	if generation >= s.content.rules["max_generations"]:
		return
	var data: Dictionary = profile.specials["frozen_burst"]
	s.emit("frozen_burst", {"pos": enemy.pos})
	_scatter(s, profile, enemy.pos, chain, data["count"], profile.damage * data["damage_factor"], generation + 1)


## Wild hunt: the damage beyond the health of who dies goes to the next enemy.
static func carry_on(s: SimState, profile: ShotProfile, fallen: Enemy, chain: HitChain, generation: int, excess: float) -> void:
	if excess <= 0.0 or generation >= s.content.rules["max_generations"]:
		return
	var next: Enemy = _closest(s, fallen.pos, profile.specials["overkill"]["range"], profile.targets, chain)
	if next != null:
		s.emit("carried", {"from": fallen.pos, "to": next.pos, "enemy": next.id})
		SimEffects.hit(s, next, excess, "overkill", profile, chain, generation + 1)


## Long wave: the push takes along who comes right behind.
static func sweep(s: SimState, first: Enemy, profile: ShotProfile) -> void:
	for enemy: Enemy in s.enemies:
		if enemy != first and enemy.alive and enemy.remaining > first.remaining and enemy.layer != Enemy.LAYER_FLYING \
				and enemy.pos.distance_to(first.pos) <= profile.specials["sweep"]["radius"]:
			SimEffects.soak(s, enemy)
			SimMovement.push(s, enemy, profile.push, true)


## The closest enemy that this chain has not struck yet.
static func _closest(s: SimState, pos: Vector2, reach: float, targets: int, chain: HitChain) -> Enemy:
	var best: Enemy = null
	for enemy: Enemy in s.enemies:
		var distance: float = enemy.pos.distance_to(pos)
		if enemy.alive and enemy.current_layer() & targets and distance <= reach and not chain.has_struck(enemy, 1) \
				and (best == null or distance < best.pos.distance_to(pos)):
			best = enemy
	return best


## Who each shot of a volley goes for: the same enemy, or one each with a flock.
static func _pick_targets(s: SimState, tower: Tower) -> Array[Enemy]:
	var profile: ShotProfile = tower.profile
	var chosen: Array[Enemy] = []
	if profile.spreads:
		var last: Array[Enemy] = s.enemies.filter(func(enemy: Enemy) -> bool: return enemy.id == tower.last_target)
		var other: Enemy = pick_target(s, tower.pos, profile.attack_range, profile.targets, profile.prefers, last)
		if other != null:
			chosen.append(other)
	if chosen.is_empty():
		var first: Enemy = pick_target(s, tower.pos, profile.attack_range, profile.targets, profile.prefers)
		if first == null:
			return chosen
		chosen.append(first)
	while profile.specials.has("many_targets") and chosen.size() < profile.volley:
		var next: Enemy = pick_target(s, tower.pos, profile.attack_range, profile.targets, profile.prefers, chosen)
		if next == null:
			break
		chosen.append(next)
	return chosen


static func _step_tower(s: SimState, tower: Tower) -> void:
	if tower.is_off():
		return
	if tower.profile.nova and not _charge(s, tower):
		return
	if tower.cooldown > 0:
		tower.cooldown -= 1
	if tower.cooldown > 0:
		return
	var profile: ShotProfile = tower.profile
	if profile.swoop and not SimEagles.are_ready(tower):
		return
	var chosen: Array[Enemy] = _pick_targets(s, tower)
	if chosen.is_empty():
		return
	tower.last_target = chosen[0].id
	if not profile.nova:
		tower.cooldown += profile.cooldown_ticks
	if s.last_placement.get("tower") == tower.id:
		s.last_placement = {}
	var ids: Array[int] = []
	for i: int in profile.volley:
		var target: Enemy = chosen[i % chosen.size()]
		var chain := HitChain.new()
		var origin: Vector2 = tower.eagles[i].pos if profile.swoop else tower.pos
		var damage: float = profile.damage * profile.volley_factor
		if profile.specials.has("far_strike") and not profile.nova:
			damage *= 1.0 + profile.specials["far_strike"]["per_cell"] * tower.pos.distance_to(target.pos)
		var shot: Projectile = _spawn(s, tower.type, profile, origin, target.pos, damage, chain, 1)
		if shot == null:
			break
		ids.append(shot.id)
		if profile.swoop:
			tower.eagles[i].dive = shot
		shot.area = profile.area
		@warning_ignore("integer_division")
		shot.fan = (i + 1) / 2 * (-1 if i % 2 == 1 else 1)
		if profile.guided:
			_chase(shot, target, profile.speed)
		elif profile.pierce:
			_throw(shot, target, profile)
		elif profile.wave:
			shot.destination = tower.pos
			_set_flight(shot, profile.flight_ticks + i * WAVE_GAP)
		else:
			if chosen.size() == 1:
				shot.aside = tower.pos.direction_to(target.pos).orthogonal() * shot.fan * profile.volley_spread
			shot.destination += shot.aside
			if profile.seek_range > 0.0:
				shot.target = target
			_set_flight(shot, profile.flight_ticks)
	s.emit("shot_fired", {"tower": tower.id, "projectiles": ids, "target": chosen[0].id})


## Goes on only with somebody in sight, and keeps what it has between two waves. True when
## it is full: it starts again from nothing.
static func _charge(s: SimState, tower: Tower) -> bool:
	var profile: ShotProfile = tower.profile
	if pick_target(s, tower.pos, profile.attack_range, profile.targets) == null:
		return false
	var before: int = floori(tower.charge * CHARGE_STEPS)
	tower.charge += 1.0 / profile.cooldown_ticks
	if tower.charge >= 1.0:
		tower.charge = 0.0
		return true
	var step: int = floori(tower.charge * CHARGE_STEPS)
	if step > before:
		s.emit("charge_step", {"tower": tower.id, "step": step})
	return false


## Radius of the ring of a nova, in tiles, now or some ticks ago.
static func ring_of(shot: Projectile, ago: float = 0.0) -> float:
	return NOVA_REACH * clampf(1.0 - (shot.ticks_left + ago) / shot.profile.flight_ticks, 0.0, 1.0)


static func _spawn(s: SimState, kind: String, profile: ShotProfile, origin: Vector2, destination: Vector2, damage: float,
		chain: HitChain, generation: int) -> Projectile:
	if s.projectiles.size() >= s.content.rules["max_projectiles"]:
		s.stats.dropped_projectiles += 1
		if not _drop_later_generation(s, generation):
			return null
	var shot := Projectile.new()
	shot.id = s.new_id()
	shot.kind = kind
	shot.profile = profile
	shot.chain = chain
	shot.generation = generation
	shot.damage = damage
	shot.pos = origin
	shot.origin = origin
	shot.destination = destination
	s.projectiles.append(shot)
	s.stats.peak_projectiles = maxi(s.stats.peak_projectiles, s.projectiles.size())
	return shot


## At the limit a shot takes the place of the newest one of the highest generation.
static func _drop_later_generation(s: SimState, generation: int) -> bool:
	var worst: int = -1
	for i: int in s.projectiles.size():
		var other: int = s.projectiles[i].generation
		if other > generation and (worst < 0 or other >= s.projectiles[worst].generation):
			worst = i
	if worst < 0:
		return false
	s.projectiles[worst].ticks_left = 0
	s.projectiles.remove_at(worst)
	return true


static func _chase(shot: Projectile, target: Enemy, speed: float) -> void:
	shot.guided = true
	shot.target = target
	shot.speed = speed
	_set_flight(shot, SimState.TICK_RATE * 5)


## Straight on beyond the target. The shots of a volley leave side by side and cross on it.
static func _throw(shot: Projectile, target: Enemy, profile: ShotProfile) -> void:
	shot.origin += shot.origin.direction_to(target.pos).orthogonal() * shot.fan * ABREAST
	shot.pos = shot.origin
	shot.way = shot.origin.direction_to(target.pos)
	shot.destination = shot.origin + shot.way * profile.attack_range
	shot.speed = profile.speed
	shot.chain.drag = profile.drag
	if profile.seek_range > 0.0:
		shot.target = target
	_set_flight(shot, ceili(profile.attack_range / profile.speed))


static func _set_flight(shot: Projectile, flight_ticks: int) -> void:
	shot.ticks_left = flight_ticks
	shot.ticks_total = flight_ticks


static func _step_projectile(s: SimState, shot: Projectile) -> void:
	shot.ticks_left -= 1
	if shot.target != null and not shot.target.alive:
		shot.target = _closest(s, shot.pos, shot.profile.seek_range, shot.profile.targets, shot.chain) if shot.generation == 1 and shot.profile.seek_range > 0.0 else null
	if shot.way != Vector2.ZERO:
		_pierce(s, shot)
		return
	if shot.profile.nova and shot.generation == 1:
		_spread(s, shot)
		return
	if not shot.guided:
		if shot.target != null:
			shot.destination = shot.target.pos + shot.aside
		shot.pos = shot.origin.lerp(shot.destination, 1.0 - float(shot.ticks_left) / shot.ticks_total)
		if shot.ticks_left == 0:
			_land(s, shot)
		return
	if shot.target != null:
		shot.destination = shot.target.pos
	shot.pos = shot.pos.move_toward(shot.destination, shot.speed)
	if shot.pos.distance_to(shot.destination) <= HIT_DISTANCE:
		shot.ticks_left = 0
		_land(s, shot)


## Everybody on the way, one after the other. A shot that seeks bends towards its target
## until it goes through it.
static func _pierce(s: SimState, shot: Projectile) -> void:
	if shot.target != null:
		if shot.chain.has_struck(shot.target, 1, "shot"):
			shot.target = null
		elif shot.pos != shot.target.pos:
			shot.way = shot.pos.direction_to(shot.target.pos)
	var from: Vector2 = shot.pos
	shot.pos += shot.way * shot.speed
	shot.destination = shot.pos + shot.way * shot.speed * shot.ticks_left
	var met: Array[Enemy] = s.enemies.filter(func(enemy: Enemy) -> bool:
		return enemy.alive and enemy.current_layer() & shot.profile.targets and not shot.passed.has(enemy.id) \
				and Geometry2D.get_closest_point_to_segment(enemy.pos, from, shot.pos).distance_to(enemy.pos) <= shot.area + enemy.radius)
	met.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		var gap: float = (a.pos - b.pos).dot(shot.way)
		return gap < 0.0 if gap != 0.0 else a.id < b.id)
	for enemy: Enemy in met:
		shot.passed.append(enemy.id)
		if enemy.alive and (shot.profile.seeks or not SimElites.dodges(s, enemy)):
			_strike(s, shot, [enemy], enemy.pos, shot.strikes == 0)
			shot.strikes += 1


## The ring of a nova strikes everybody in sight as it goes over them, whatever their
## altitude.
static func _spread(s: SimState, shot: Projectile) -> void:
	var damage: float = shot.damage
	for enemy: Enemy in _enemies_near(s, shot.pos, INF if shot.ticks_left == 0 else ring_of(shot), shot.profile.targets):
		if shot.passed.has(enemy.id) or not enemy.alive or enemy.pos.y <= TOP_EDGE or (s.grid.is_outside(enemy.pos) and enemy.pos.y >= 0.0) or (enemy == s.visitor and not SimVisitor.is_in_sight(s)):
			continue
		shot.passed.append(enemy.id)
		if shot.profile.specials.has("far_strike"):
			shot.damage = damage * (1.0 + shot.profile.specials["far_strike"]["per_cell"] * shot.pos.distance_to(enemy.pos))
		_strike(s, shot, [enemy], enemy.pos, shot.strikes == 0)
		shot.strikes += 1
	shot.damage = damage


static func _land(s: SimState, shot: Projectile) -> void:
	var struck: Array[Enemy] = _struck_by(s, shot)
	if shot.generation == 1 and not shot.profile.seeks and not shot.profile.wave:
		struck = struck.filter(func(enemy: Enemy) -> bool: return not SimElites.dodges(s, enemy))
	_strike(s, shot, struck, shot.pos, true)


## Impact: lightning, direct hits, ground, then shards. Lightning and shards come only
## from the first one of a shot.
static func _strike(s: SimState, shot: Projectile, struck: Array[Enemy], pos: Vector2, is_first: bool) -> void:
	var profile: ShotProfile = shot.profile
	s.emit("impact", {
		"projectile": shot.id, "kind": shot.kind, "generation": shot.generation, "pos": pos, "hits": struck.size(),
	})
	if profile.bolt and shot.generation == 1 and not struck.is_empty():
		s.emit("lightning", {"from": shot.origin, "to": struck[0].pos, "enemy": struck[0].id, "generation": 1})
	# Lightning goes first, so it can still use the statuses that the hit consumes.
	if is_first and profile.chain_jumps > 0 and not struck.is_empty():
		SimLightning.start(s, struck[0], shot)
	# A ring leaves its element under every boat, a shot where it lands.
	var places: Array[Vector2] = [pos]
	if profile.wave and shot.generation == 1:
		places.assign(struck.map(func(enemy: Enemy) -> Vector2: return enemy.pos))
	var on_water: bool = not shot.guided and not shot.stray
	for enemy: Enemy in struck:
		on_water = on_water or enemy.layer != Enemy.LAYER_FLYING
		SimEffects.hit(s, enemy, shot.damage, _source(shot), profile, shot.chain, shot.generation)
	if profile.burn_dps > 0.0 and (on_water or (shot.stray and profile.specials.has("shard_flames"))):
		for place: Vector2 in places:
			SimZones.strike(s, place, "fire", profile)
	if profile.chill > 0 and on_water:
		for place: Vector2 in places:
			SimZones.strike(s, place, "cold", profile)
	if is_first and profile.shard_count > 0 and shot.generation == 1 and s.content.rules["max_generations"] > 1:
		_scatter(s, profile, pos, shot.chain, profile.shard_count, shot.damage * profile.shard_factor, 2)


static func _source(shot: Projectile) -> String:
	return "shot" if shot.generation == 1 else "shard"


static func _struck_by(s: SimState, shot: Projectile) -> Array[Enemy]:
	var struck: Array[Enemy] = []
	if shot.stray:
		return struck
	if not shot.guided:
		return _enemies_near(s, shot.pos, shot.area, shot.profile.targets)
	if shot.target != null and not shot.chain.has_struck(shot.target, shot.generation, _source(shot)):
		struck.append(shot.target)
	return struck


static func _enemies_near(s: SimState, pos: Vector2, area: float, targets: int) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for enemy: Enemy in s.enemies:
		if enemy.alive and enemy.current_layer() & targets and enemy.pos.distance_to(pos) <= area + enemy.radius:
			found.append(enemy)
	if found.size() > 1:
		found.sort_custom(func(a: Enemy, b: Enemy) -> bool:
			var gap: float = a.pos.distance_squared_to(pos) - b.pos.distance_squared_to(pos)
			return gap < 0.0 if gap != 0.0 else a.id < b.id)
	return found


## Shards chase the closest enemies, first those that the previous generation did
## not strike; those left over fly off around.
static func _scatter(s: SimState, profile: ShotProfile, pos: Vector2, chain: HitChain, count: int, damage: float, generation: int) -> void:
	var targets: Array[Enemy] = []
	var already_struck: Array[Enemy] = []
	for enemy: Enemy in _enemies_near(s, pos, profile.shard_range, ALL_LAYERS):
		if SimDiving.escapes(enemy, profile):
			continue
		if chain.has_struck(enemy, generation - 1):
			already_struck.append(enemy)
		elif not chain.has_struck(enemy, generation, "shard"):
			targets.append(enemy)
	targets.append_array(already_struck)
	for i: int in count:
		var direction: Vector2 = Vector2.from_angle(TAU * (i + s.rng.randf()) / count)
		var shard: Projectile = _spawn(s, "shard", profile, pos, pos + direction, damage, chain, generation)
		if shard == null:
			return
		if i < targets.size():
			_chase(shard, targets[i], SHARD_SPEED)
		else:
			shard.stray = true
			_set_flight(shard, STRAY_SHARD_TICKS)
