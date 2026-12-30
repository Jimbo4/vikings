class_name SimLightning
extends RefCounted
## Chain lightning (D-048): from the enemy struck by a shot to the closest one at the same
## altitude, one jump at a time, each one measured from the last enemy struck. It never
## strikes an area, nor the same enemy twice.

const JUMP_TICKS := 2


## Called before the hit of the shot, which may consume the statuses that count here.
static func start(s: SimState, first: Enemy, shot: Projectile) -> void:
	if shot.generation >= s.content.rules["max_generations"]:
		return
	var bolt := Bolt.new()
	bolt.profile = shot.profile
	bolt.chain = shot.chain
	bolt.generation = shot.generation + 1
	bolt.layer = first.current_layer()
	bolt.damage = shot.damage * shot.profile.chain_factor
	bolt.jumps_left = shot.profile.chain_jumps
	_reach(s, bolt, first)
	s.bolts.append(bolt)


static func step(s: SimState) -> void:
	for bolt: Bolt in s.bolts:
		bolt.wait -= 1
		if bolt.wait <= 0:
			_jump(s, bolt)
	s.bolts = s.bolts.filter(func(bolt: Bolt) -> bool: return bolt.jumps_left > 0)


## Whoever is wet carries the bolt one jump farther, once.
static func _reach(s: SimState, bolt: Bolt, enemy: Enemy) -> void:
	bolt.last = enemy
	bolt.struck.append(enemy)
	bolt.was_frozen = enemy.frozen_ticks > 0
	bolt.wait = JUMP_TICKS
	if enemy.wet_ticks > 0 and not bolt.is_wet:
		bolt.is_wet = true
		bolt.jumps_left += s.content.rules["wet_jumps"]


static func _jump(s: SimState, bolt: Bolt) -> void:
	var from: Vector2 = bolt.last.pos
	var next: Enemy = _next(s, bolt)
	if next == null:
		bolt.jumps_left = 0
		return
	bolt.jumps_left -= 1
	_reach(s, bolt, next)
	s.emit("lightning", {"from": from, "to": next.pos, "enemy": next.id, "generation": bolt.generation})
	SimEffects.hit(s, next, bolt.damage, "lightning", bolt.profile, bolt.chain, bolt.generation)
	bolt.damage *= bolt.profile.chain_factor


static func _next(s: SimState, bolt: Bolt) -> Enemy:
	var frozen_range: float = bolt.profile.chain_range
	if bolt.was_frozen and bolt.profile.specials.has("frozen_arc"):
		frozen_range *= bolt.profile.specials["frozen_arc"]["range_factor"]
	var best: Enemy = null
	var best_distance: float = INF
	for enemy: Enemy in s.enemies:
		if not enemy.alive or enemy.current_layer() != bolt.layer or bolt.struck.has(enemy) \
				or bolt.chain.has_struck(enemy, bolt.generation, "lightning"):
			continue
		var distance: float = enemy.pos.distance_to(bolt.last.pos)
		if distance < best_distance and distance <= (frozen_range if enemy.frozen_ticks > 0 else bolt.profile.chain_range):
			best = enemy
			best_distance = distance
	return best
