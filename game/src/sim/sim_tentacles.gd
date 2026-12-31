class_name SimTentacles
extends RefCounted
## Enemies that do not sail ("grips"): each one comes up beside a tower, wraps it and
## keeps it off until it is cut. They come with a wave, or one after the other from an
## enemy with "limbs", which loses a share of its own health for each one that is cut.

## From the centre of the tower to where a tentacle can be hit, in tiles.
const ASIDE := 0.6


static func step(s: SimState) -> void:
	for enemy: Enemy in s.enemies.duplicate():
		if not enemy.alive:
			continue
		if enemy.holds != null:
			# Its tower has been sold.
			if not s.towers.has(enemy.holds):
				SimWaves.enemy_gone(s, enemy)
			continue
		var limbs: Dictionary = s.content.enemies[enemy.type]["limbs"]
		if limbs.is_empty() or s.grid.is_outside(enemy.pos) or _limbs_of(s, enemy).size() >= limbs["most"]:
			continue
		enemy.limb_ticks += 1
		if enemy.limb_ticks >= SimState.ticks(limbs["interval"]) and _put_out(s, enemy, limbs):
			enemy.limb_ticks = 0


## One that comes with a wave starts from its entry. When no tower suits, it stays away.
static func come(s: SimState, tentacle: Enemy, wave: int, entry: Vector2i) -> void:
	tentacle.wave = wave
	tentacle.strengthen(s.level["waves"][wave]["hp_factor"])
	tentacle.pos = SimGrid.center(entry)
	if not rise(s, tentacle, tentacle.pos, INF):
		SimWaves.enemy_gone(s, tentacle)


## Wraps the closest tower within `reach`, first of all those on a raft. False when
## there is none.
static func rise(s: SimState, tentacle: Enemy, from: Vector2, reach: float) -> bool:
	var tower: Tower = _choose(s, from, reach)
	if tower == null:
		return false
	tower.held_by = tentacle.id
	tentacle.holds = tower
	tentacle.heading = _side(s, tower, from)
	tentacle.pos = tower.pos + Vector2(tentacle.heading) * ASIDE
	tentacle.cell = tower.cell
	tentacle.next = tower.cell
	# The towers cut it before they think of the others.
	tentacle.remaining = 0.0
	s.enemies.append(tentacle)
	s.emit("enemy_spawned", {"enemy": tentacle.id, "enemy_type": tentacle.type, "pos": tentacle.pos, "elite": ""})
	s.emit("tower_wrapped", {"enemy": tentacle.id, "tower": tower.id, "pos": tentacle.pos})
	return true


## An enemy is no longer there: its tower is free, and its limbs go with it.
static func gone(s: SimState, enemy: Enemy) -> void:
	if enemy.holds != null:
		enemy.holds.held_by = 0
		SimAbilities.wake(s, enemy.holds)
		s.emit("tower_freed", {"enemy": enemy.id, "enemy_type": enemy.type, "tower": enemy.holds.id, "pos": enemy.holds.pos, "side": enemy.heading})
	for limb: Enemy in _limbs_of(s, enemy):
		SimWaves.enemy_gone(s, limb)


## A tentacle has been cut: who put it out pays for it, wherever it is.
static func cut(s: SimState, tentacle: Enemy, profile: ShotProfile) -> void:
	for enemy: Enemy in s.enemies:
		if enemy.alive and enemy.id == tentacle.parent:
			SimEffects.deal_damage(s, enemy, enemy.max_hp * s.content.enemies[enemy.type]["limbs"]["toll"], "cut", profile, null, 1)
			return


static func _put_out(s: SimState, enemy: Enemy, limbs: Dictionary) -> bool:
	var tentacle: Enemy = SimWaves.create_enemy(s, limbs["enemy"])
	tentacle.parent = enemy.id
	tentacle.wave = enemy.wave
	if enemy.wave >= 0:
		tentacle.strengthen(s.level["waves"][enemy.wave]["hp_factor"])
	if not rise(s, tentacle, enemy.pos, limbs["range"]):
		return false
	if enemy.wave >= 0:
		s.wave_enemies[enemy.wave] += 1
	return true


static func _limbs_of(s: SimState, enemy: Enemy) -> Array[Enemy]:
	return s.enemies.filter(func(other: Enemy) -> bool: return other.alive and other.parent == enemy.id)


static func _choose(s: SimState, from: Vector2, reach: float) -> Tower:
	var best: Tower = null
	var best_place: Vector2
	for tower: Tower in s.towers:
		# Rafts first, then the distance.
		var place := Vector2(int(not s.grid.has_raft(tower.cell)), tower.pos.distance_to(from))
		# They leave their little cousin alone.
		if tower.held_by == 0 and tower.awake_ticks == 0 and not tower.sunk and not s.content.towers[tower.type]["in_water"] and not SimPotions.is_steady(s, tower) and place.y <= reach and (best == null or place < best_place) and _can_be_cut(s, tower):
			best = tower
			best_place = place
	return best


## With this tower wrapped too, somebody free reaches every tentacle, without a long charge: the player is
## never left with nothing to do, and one tower at least always works.
static func _can_be_cut(s: SimState, taken: Tower) -> bool:
	return s.towers.all(func(wrapped: Tower) -> bool:
		return (wrapped.held_by == 0 and wrapped != taken) or s.towers.any(func(other: Tower) -> bool:
			return other.held_by == 0 and not other.sunk and not other.profile.nova and other != taken and other.profile.targets & Enemy.LAYER_FLOATING \
					and other.pos.distance_to(wrapped.pos) + ASIDE <= other.profile.attack_range))


## Towards the water beside the tower, the closest to `from`; zero when it is all land.
static func _side(s: SimState, tower: Tower, from: Vector2) -> Vector2i:
	var best := Vector2i.ZERO
	for side: Vector2i in SimGrid.DIRECTIONS:
		if s.grid.inside(tower.cell + side) and s.grid.is_open_water(SimGrid.index(tower.cell + side)) and (best == Vector2i.ZERO \
				or from.distance_to(tower.pos + Vector2(side)) < from.distance_to(tower.pos + Vector2(best))):
			best = side
	return best
