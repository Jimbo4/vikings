class_name SimAbilities
extends RefCounted
## What some enemies do besides sailing: the shaman heals who is around, the fire ship
## blows up when it sinks and puts the closest towers out of action for a while. And
## the last farewell of the vikings, for who has lit its node.


static func step(s: SimState) -> void:
	while not s.farewells.is_empty() and s.farewells[0]["tick"] <= s.tick:
		_say_farewell(s, s.farewells.pop_front())
	for tower: Tower in s.towers:
		if tower.disabled_ticks > 0:
			tower.disabled_ticks -= 1
	for enemy: Enemy in s.enemies:
		var data: Dictionary = s.content.enemies[enemy.type]["heal"]
		if data.is_empty() or not enemy.alive or enemy.frozen_ticks > 0:
			continue
		enemy.heal_ticks += 1
		if enemy.heal_ticks >= SimState.ticks(data["interval"]) and _heal(s, enemy, data):
			enemy.heal_ticks = 0


## An enemy has just been destroyed.
static func sunk(s: SimState, enemy: Enemy) -> void:
	var data: Dictionary = s.content.enemies[enemy.type]["blast"]
	if data.is_empty():
		return
	var hit: Array[int] = switch_off(s, enemy.pos, data["range"], data["duration"])
	s.emit("blast", {"enemy": enemy.id, "pos": enemy.pos, "range": data["range"], "towers": hit})


## The towers around stop for a while. Returns their ids.
static func switch_off(s: SimState, pos: Vector2, reach: float, seconds: float) -> Array[int]:
	var hit: Array[int] = []
	for tower: Tower in towers_near(s, pos, reach):
		tower.disabled_ticks = maxi(tower.disabled_ticks, SimState.ticks(seconds))
		hit.append(tower.id)
	return hit


static func towers_near(s: SimState, pos: Vector2, reach: float) -> Array[Tower]:
	return s.towers.filter(func(tower: Tower) -> bool: return not tower.sunk and tower.pos.distance_to(pos) <= reach)


## The blow of a leap also hurts who is close to the enemy that is gone.
static func _say_farewell(s: SimState, leap: Dictionary) -> void:
	var profile := ShotProfile.new()
	profile.tower = "vikings"
	for enemy: Enemy in s.enemies.duplicate():
		if enemy.alive and enemy.pos.distance_to(leap["pos"]) <= s.boons.farewell["radius"]:
			SimEffects.deal_damage(s, enemy, enemy.max_hp * s.boons.farewell["share"] * leap["vikings"], "farewell", profile)


## Everybody around but not itself. False when nobody needs it: the healer keeps it ready.
static func _heal(s: SimState, healer: Enemy, data: Dictionary) -> bool:
	var healed: Array[int] = []
	var places: Array[Vector2] = []
	for enemy: Enemy in s.enemies:
		if enemy == healer or not enemy.alive or enemy.hp >= enemy.most_hp() or enemy.pos.distance_to(healer.pos) > data["range"]:
			continue
		enemy.hp = minf(enemy.hp + enemy.max_hp * data["share"], enemy.most_hp())
		healed.append(enemy.id)
		places.append(enemy.pos)
	if healed.is_empty():
		return false
	s.emit("heal", {"enemy": healer.id, "healed": healed, "places": places})
	return true
