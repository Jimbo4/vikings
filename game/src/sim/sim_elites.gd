class_name SimElites
extends RefCounted
## The enemy of some waves that carries a rune: stronger, and with a behaviour that
## tells what the rune does (D-038). What each one does is in data/elites.json.

## Between two copies of the same elite.
const COPY_GAP := 0.6
## How far back the second half of a broken elite starts, in tiles.
const SPLIT_GAP := 0.5


## Index of the group whose last enemy is the elite; -1 when nobody suits. Serpents
## and tentacles never carry a rune.
static func group_of(content: Content, wave: Dictionary, rune: String) -> int:
	var found: int = -1
	for i: int in wave["groups"].size():
		var type: String = wave["groups"][i]["enemy"]
		var data: Dictionary = content.enemies[type]
		if not data["segments"].is_empty() or data["grips"]:
			continue
		if not content.elites[rune]["floats"] or data["layer"] == "floating":
			return i
		if found < 0:
			found = i
	return found


## Turns the last spawn of the group into the elite, with its copies.
static func enlist(s: SimState, spawns: Array[Dictionary], rune: String) -> void:
	var last: Dictionary = spawns[-1]
	last["elite"] = rune
	for i: int in range(1, s.content.elites[rune]["copies"]):
		var copy: Dictionary = last.duplicate()
		copy["tick"] += roundi(i * COPY_GAP * SimState.TICK_RATE)
		spawns.append(copy)


static func crown(s: SimState, enemy: Enemy, rune: String) -> void:
	var data: Dictionary = s.content.elites[rune]
	enemy.elite = rune
	enemy.max_hp *= data["hp_factor"]
	enemy.hp = enemy.max_hp
	enemy.speed *= data["speed_factor"]
	enemy.crust = data["crust"]
	enemy.fireproof = data["fireproof"]
	enemy.sight = data["veil"]
	SimDiving.teach(enemy, data["dive"])


static func step(s: SimState) -> void:
	for enemy: Enemy in s.enemies:
		if enemy.elite == "" or not enemy.alive or enemy.frozen_ticks > 0:
			continue
		var strike: Dictionary = s.content.elites[enemy.elite]["strike"]
		if not strike.is_empty():
			enemy.elite_ticks += 1
			if enemy.elite_ticks >= SimState.ticks(strike["interval"]) and _strike(s, enemy, strike):
				enemy.elite_ticks = 0


## Enemies born from others in the last step come in now.
static func hatch(s: SimState) -> void:
	for enemy: Enemy in s.hatching:
		SimWaves.enter(s, enemy)
		s.emit("enemy_spawned", {"enemy": enemy.id, "enemy_type": enemy.type, "pos": enemy.pos, "elite": ""})
	s.hatching.clear()


## Share of its speed: who is ardent runs when it is badly hurt.
static func pace(s: SimState, enemy: Enemy) -> float:
	return s.content.elites[enemy.elite]["rage"] if enemy.is_raging() else 1.0


## A shot that does not follow its target often misses who is elusive.
static func dodges(s: SimState, enemy: Enemy) -> bool:
	if enemy.elite == "" or enemy.frozen_ticks > 0 or s.rng.randf() >= s.content.elites[enemy.elite]["dodge"]:
		return false
	s.emit("dodged", {"enemy": enemy.id, "pos": enemy.pos})
	return true


## The crust takes the whole hit; fire melts more of it. False when there is none.
static func breaks_crust(s: SimState, enemy: Enemy, is_fire: bool) -> bool:
	if enemy.crust <= 0:
		return false
	enemy.crust = maxi(enemy.crust - (s.content.elites[enemy.elite]["crust_melt"] if is_fire else 1), 0)
	s.emit("crust_hit", {"enemy": enemy.id, "pos": enemy.pos, "left": enemy.crust})
	return true


## An elite is gone. Returns how many enemies come out of it.
static func gone(s: SimState, enemy: Enemy) -> int:
	var born: int = 0
	var splits: Dictionary = s.content.elites[enemy.elite]["splits"]
	if not splits.is_empty() and enemy.hp <= 0.0:
		born = splits["count"]
		for i: int in born:
			_hatch(s, enemy, splits["flying" if enemy.layer == Enemy.LAYER_FLYING else "floating"], i)
	# Of three copies only the last one leaves the rune.
	var is_last: bool = not s.enemies.any(func(other: Enemy) -> bool: return other.alive and other != enemy and _is_twin(other.wave, other.elite, enemy)) \
			and not s.spawn_queue.any(func(spawn: Dictionary) -> bool: return _is_twin(spawn["wave"], spawn.get("elite", ""), enemy))
	if is_last:
		if enemy.hp <= 0.0:
			var prize: int = s.content.rules["elite_gold"] + s.boons.elite_gold
			s.gold += prize
			s.stats.gold_earned += prize
		SimRunes.fall(s, enemy.wave, enemy.pos)
	return born


static func _is_twin(wave: int, elite: String, enemy: Enemy) -> bool:
	return elite != "" and wave == enemy.wave


static func _hatch(s: SimState, from: Enemy, type: String, index: int) -> void:
	var small: Enemy = SimWaves.create_enemy(s, type)
	small.wave = from.wave
	small.max_hp *= s.level["waves"][from.wave]["hp_factor"] if from.wave >= 0 else 1.0
	small.hp = small.max_hp
	small.pos = from.pos
	small.cell = from.cell
	small.next = from.next
	small.heading = from.heading
	small.way = from.way
	small.landing = from.landing
	small.trip = from.trip
	small.push_left = index * SPLIT_GAP
	s.hatching.append(small)


## The closest tower goes out for a moment. False when none is in range.
static func _strike(s: SimState, enemy: Enemy, data: Dictionary) -> bool:
	var best: Tower = null
	for tower: Tower in s.towers:
		var distance: float = tower.pos.distance_to(enemy.pos)
		if tower.can_go_out() and not SimPotions.is_steady(s, tower) and distance <= data["range"] and (best == null or distance < best.pos.distance_to(enemy.pos)):
			best = tower
	if best == null:
		return false
	best.disabled_ticks = SimState.ticks(data["duration"])
	s.emit("tower_struck", {"enemy": enemy.id, "tower": best.id, "from": enemy.pos, "to": best.pos})
	return true
