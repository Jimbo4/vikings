class_name SimAbilities
extends RefCounted
## What some enemies do besides sailing: the shaman heals who is around, the fire ship
## blows up when it sinks and puts the closest towers out of action for a while; the wolf
## cub howls when it is brought down, and does the same a moment later (D-062). And the
## last farewell of the vikings, for who has lit its node.


static func step(s: SimState) -> void:
	while not s.farewells.is_empty() and s.farewells[0]["tick"] <= s.tick:
		_say_farewell(s, s.farewells.pop_front())
	for tower: Tower in s.towers:
		if tower.disabled_ticks > 0:
			tower.disabled_ticks -= 1
			if tower.disabled_ticks == 0:
				wake(s, tower)
		elif tower.awake_ticks > 0:
			tower.awake_ticks -= 1
	while not s.howls.is_empty() and s.howls[0]["tick"] <= s.tick:
		_howl(s, s.howls.pop_front())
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


## Ice and dizziness take its breath away.
static func will_howl(s: SimState, enemy: Enemy, was_frozen: bool) -> bool:
	return not s.content.enemies[enemy.type]["howl"].is_empty() and not was_frozen and enemy.act != SimActs.STUN


## Its last pose, where it has been brought down: the player sees it coming.
static func start_howl(s: SimState, enemy: Enemy) -> void:
	var data: Dictionary = s.content.enemies[enemy.type]["howl"]
	s.howls.append({"tick": s.tick + SimState.ticks(data["pose"]), "enemy": enemy.id, "enemy_type": enemy.type, "pos": enemy.pos})


static func _howl(s: SimState, cub: Dictionary) -> void:
	var data: Dictionary = s.content.enemies[cub["enemy_type"]]["howl"]
	var hit: Array[int] = switch_off(s, cub["pos"], data["range"], data["duration"])
	s.emit("howl", {"enemy": cub["enemy"], "pos": cub["pos"], "range": data["range"], "towers": hit})


## Free again, and safe for a while.
static func wake(s: SimState, tower: Tower) -> void:
	tower.awake_ticks = SimState.ticks(s.content.rules["awake_seconds"])


## The towers around stop for a while, but for those already out or just back. Returns
## their ids.
static func switch_off(s: SimState, pos: Vector2, reach: float, seconds: float) -> Array[int]:
	var hit: Array[int] = []
	for tower: Tower in awake_near(s, pos, reach):
		if SimPotions.is_steady(s, tower):
			s.emit("tower_unmoved", {"tower": tower.id, "pos": tower.pos})
			continue
		tower.disabled_ticks = SimState.ticks(seconds)
		hit.append(tower.id)
	return hit


static func awake_near(s: SimState, pos: Vector2, reach: float) -> Array[Tower]:
	return s.towers.filter(func(tower: Tower) -> bool: return tower.can_go_out() and tower.pos.distance_to(pos) <= reach)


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
