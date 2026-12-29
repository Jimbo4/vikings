class_name SimAbilities
extends RefCounted
## What some enemies do besides sailing: the shaman heals who is around, the fire ship
## blows up when it sinks and puts the closest towers out of action for a while.


static func step(s: SimState) -> void:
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
	var hit: Array[int] = []
	for tower: Tower in s.towers:
		if tower.pos.distance_to(enemy.pos) <= data["range"]:
			tower.disabled_ticks = maxi(tower.disabled_ticks, SimState.ticks(data["duration"]))
			hit.append(tower.id)
	s.emit("blast", {"enemy": enemy.id, "pos": enemy.pos, "range": data["range"], "towers": hit})


## Everybody around but not itself. False when nobody needs it: the healer keeps it ready.
static func _heal(s: SimState, healer: Enemy, data: Dictionary) -> bool:
	var healed: Array[int] = []
	var places: Array[Vector2] = []
	for enemy: Enemy in s.enemies:
		if enemy == healer or not enemy.alive or enemy.hp >= enemy.max_hp or enemy.pos.distance_to(healer.pos) > data["range"]:
			continue
		enemy.hp = minf(enemy.hp + enemy.max_hp * data["share"], enemy.max_hp)
		healed.append(enemy.id)
		places.append(enemy.pos)
	if healed.is_empty():
		return false
	s.emit("heal", {"enemy": healer.id, "healed": healed, "places": places})
	return true
