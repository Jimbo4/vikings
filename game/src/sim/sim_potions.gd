class_name SimPotions
extends RefCounted
## Potions (D-063): one at a time in the last place of the bazaar, poured on a tower,
## also during a wave. It works for a number of waves, the first
## of which is the one going on or, before it, the next.


## Leaves the last place to a potion, sometimes.
static func offer(s: SimState) -> void:
	s.potion = {}
	var rule: Dictionary = s.content.rules["bazaar"]["potions"]
	if s.waves_started + 1 < rule["first_wave"] or s.raft_rng.randf() >= rule["chance"]:
		return
	var pool: Array = s.content.potions.keys().filter(func(id: String) -> bool:
		return s.content.potions[id]["effect"] != "rune" or not s.rune_pool.is_empty())
	if pool.is_empty():
		return
	var id: String = pool[s.raft_rng.randi_range(0, pool.size() - 1)]
	var rune: String = s.rune_pool[s.raft_rng.randi_range(0, s.rune_pool.size() - 1)] if s.content.potions[id]["effect"] == "rune" else ""
	s.potion = {"id": id, "rune": rune}


static func check(s: SimState, cell: Vector2i) -> String:
	if s.potion.is_empty():
		return "no_potion"
	var tower: Tower = s.tower_at.get(cell)
	if tower == null:
		return "no_tower"
	if not tower.potion.is_empty():
		return "potion_drunk"
	var data: Dictionary = s.content.potions[s.potion["id"]]
	# Nothing to see under water, and nothing farther than everywhere.
	if tower.sunk or (data["effect"] == "reach" and tower.profile.nova):
		return "potion_useless"
	if data["effect"] == "rune" and tower.runes.count(s.potion["rune"]) >= s.content.runes[s.potion["rune"]]["levels"].size():
		return "rune_at_max"
	return "" if s.gold >= data["cost"] else "not_enough_gold"


static func pour(s: SimState, cell: Vector2i) -> void:
	var tower: Tower = s.tower_at[cell]
	var cost: int = s.content.potions[s.potion["id"]]["cost"]
	var resold: int = s.resold
	s.spend(cost)
	SimStats.add(s.stats.potions, s.potion["id"], 1)
	tower.potion = s.potion.merged({"waves": s.content.potions[s.potion["id"]]["waves"]})
	s.potion = {}
	# During a wave it has already helped: nobody gives it back.
	s.last_placement = {} if s.has_enemies() else {"drinker": tower.id, "gold": cost, "resold": resold}
	if is_steady(s, tower):
		_free(s, tower)
	SimCommands.refresh_profiles(s)
	s.emit("potion_poured", {"potion": tower.potion["id"], "rune": tower.potion["rune"], "tower": tower.id, "pos": tower.pos, "gold": cost})


static func undo(s: SimState) -> void:
	var tower: Tower = s.towers.filter(func(other: Tower) -> bool: return other.id == s.last_placement["drinker"])[0]
	SimStats.add(s.stats.potions, tower.potion["id"], -1)
	s.potion = {"id": tower.potion["id"], "rune": tower.potion["rune"]}
	tower.potion = {}
	SimCommands.refresh_profiles(s)


static func wave_over(s: SimState) -> void:
	for tower: Tower in s.towers:
		if not tower.potion.is_empty():
			var left: int = tower.potion["waves"] - 1
			tower.potion = tower.potion.merged({"waves": left}, true) if left > 0 else {}
	SimCommands.refresh_profiles(s)


## Its runes, and the one of the bottle.
static func runes_of(tower: Tower) -> Array[String]:
	if tower.potion.get("rune", "") == "":
		return tower.runes
	return tower.runes + ([tower.potion["rune"]] as Array[String])


## What a tower does at a grade, with its runes and what it has drunk.
static func profile_of(s: SimState, tower: Tower, grade: int) -> ShotProfile:
	var profile: ShotProfile = ShotProfile.build(s.content, tower.type, grade, runes_of(tower), s.boons)
	if tower.potion.is_empty():
		return profile
	var data: Dictionary = s.content.potions[tower.potion["id"]]
	match data["effect"]:
		"haste":
			profile.cooldown_ticks /= 1.0 + data["amount"]
		"reach":
			profile.attack_range += data["amount"]
			if profile.wave:
				profile.area = profile.attack_range
	return profile


## Nobody can put it out.
static func is_steady(s: SimState, tower: Tower) -> bool:
	return not tower.potion.is_empty() and s.content.potions[tower.potion["id"]]["effect"] == "steady"


## Back in action at once, also from the grip of a tentacle.
static func _free(s: SimState, tower: Tower) -> void:
	tower.disabled_ticks = 0
	for enemy: Enemy in s.enemies:
		if enemy.holds == tower:
			SimWaves.enemy_gone(s, enemy)
			return
