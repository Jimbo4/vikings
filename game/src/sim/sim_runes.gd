class_name SimRunes
extends RefCounted
## Runes of a match: which waves bring one, the bag of the player and the
## slots of each single tower.

## Runes at the start that are all different, so that a bindrune is possible soon.
const DIFFERENT_AT_START := 3
## In the tutorial a fusion must be possible by this wave.
const TUTORIAL_FUSION := 8


## Draws at the start the waves with an elite and its rune (D-042), never the same rune
## twice in a row. They use their own random stream: they depend on the seed, not on
## the play. In the tutorial the waves are the same, but each rune of the first ones fuses
## with the one before.
static func plan(s: SimState) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.match_seed, "runes"])
	var rule: Dictionary = s.content.rules["elites"]
	var gap: int = 0
	var before: String = ""
	var friends := RandomNumberGenerator.new()
	friends.seed = hash([s.match_seed, "friends"])
	for wave: int in s.level["waves"].size():
		gap += 1
		var comes: bool = wave + 1 >= rule["first_wave"] and (gap > rule["longest_gap"] or rng.randf() < rule["chance"])
		s.planned_runes.append("")
		if comes:
			s.planned_runes[wave] = _draw(s, wave, "", rng)
			gap = 0
			if s.tutorial and wave + 1 < TUTORIAL_FUSION:
				s.planned_runes[wave] = _friend_of(s, before, s.planned_runes[wave], friends)
				before = s.planned_runes[wave]


## Another rune for the next wave.
static func reroll(s: SimState) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.match_seed, "reroll", s.rerolls])
	var before: String = s.planned_runes[s.waves_started]
	s.planned_runes[s.waves_started] = _draw(s, s.waves_started, before, rng)
	s.rerolls -= 1
	s.emit("rune_rerolled", {"rune": s.planned_runes[s.waves_started]})


## The rune of a wave falls at `pos` and flies into the bag. With the eye of Odin the
## player chooses between two.
static func fall(s: SimState, wave: int, pos: Vector2) -> void:
	var rune: String = s.planned_runes[wave]
	if s.boons.offer_extra == 0 or s.rune_pool.size() < 2:
		s.runes.append(rune)
		s.emit("rune_found", {"rune": rune, "pos": pos})
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.match_seed, "eye", wave])
	var offer: Array = [rune]
	while offer.size() < mini(1 + s.boons.offer_extra, s.rune_pool.size()):
		var others: Array = s.rune_pool.filter(func(id: String) -> bool: return not offer.has(id))
		offer.append(others[rng.randi_range(0, others.size() - 1)])
	s.offers.append(offer)
	s.emit("rune_offered", {"runes": offer.duplicate(), "pos": pos})


## The rune of the node "start_rune" comes from the shore.
static func wave_over(s: SimState) -> void:
	if s.boons.first_rune != "" and s.waves_started == s.boons.first_rune_wave:
		s.runes.append(s.boons.first_rune)
		s.emit("rune_found", {"rune": s.boons.first_rune, "pos": SimGrid.center(s.grid.shore[s.grid.shore.size() / 2])})


static func check_reroll(s: SimState) -> String:
	return "" if s.rerolls > 0 and s.waves_started < s.planned_runes.size() and s.planned_runes[s.waves_started] != "" and s.rune_pool.size() > 1 else "no_reroll"


## Without "slot" the rune goes in the first free one.
static func check_inscribe(s: SimState, command: Dictionary) -> String:
	var tower: Tower = s.tower_at.get(command["cell"])
	if tower == null:
		return "no_tower"
	var rune: String = command["rune"]
	if not s.runes.has(rune):
		return "rune_not_owned"
	var slot: int = command.get("slot", tower.runes.size())
	if slot < 0 or slot > tower.runes.size() or slot >= s.content.rules["rune_slots"]:
		return "no_free_slot"
	var after: Array[String] = tower.runes.duplicate()
	if slot < after.size():
		after.remove_at(slot)
	return "" if after.count(rune) < s.content.runes[rune]["levels"].size() else "rune_at_max"


static func inscribe(s: SimState, command: Dictionary) -> void:
	var tower: Tower = s.tower_at[command["cell"]]
	var rune: String = command["rune"]
	var slot: int = command.get("slot", tower.runes.size())
	var replaced: String = ""
	s.runes.erase(rune)
	if slot < tower.runes.size():
		replaced = tower.runes[slot]
		tower.runes[slot] = rune
	else:
		tower.runes.append(rune)
	s.emit("rune_inscribed", {"rune": rune, "tower": tower.id, "tower_type": tower.type, "pos": tower.pos, "slot": slot, "replaced": replaced})
	SimCommands.refresh_profiles(s)


## Wandering rune: between two waves one rune goes back into the bag.
static func check_take(s: SimState, command: Dictionary) -> String:
	var tower: Tower = s.tower_at.get(command["cell"])
	if tower == null:
		return "no_tower"
	if not s.boons.take_rune or not s.phase in [SimState.PHASE_READY, SimState.PHASE_INTERMISSION] or s.rune_taken_at == s.waves_started:
		return "rune_stays"
	return "" if command["slot"] >= 0 and command["slot"] < tower.runes.size() else "bad_arguments"


static func take(s: SimState, command: Dictionary) -> void:
	var tower: Tower = s.tower_at[command["cell"]]
	var rune: String = tower.runes.pop_at(command["slot"])
	s.runes.append(rune)
	s.rune_taken_at = s.waves_started
	s.emit("rune_taken", {"rune": rune, "tower": tower.id, "pos": tower.pos})
	SimCommands.refresh_profiles(s)


static func discover(s: SimState, rune_list: Array[String], type: String) -> void:
	for id: String in ShotProfile.bindrunes_of(s.content, rune_list):
		if not s.known_bindrunes.has(id):
			s.known_bindrunes.append(id)
			s.emit("bindrune_discovered", {"bindrune": id, "tower_type": type})


## `drawn`, or another rune when it does not fuse with the one before; the first must be able to
## fuse with some other. Who dives is left out: it comes only later.
static func _friend_of(s: SimState, before: String, drawn: String, rng: RandomNumberGenerator) -> String:
	var known: Array = s.rune_pool.filter(func(id: String) -> bool: return s.content.elites[id]["dive"].is_empty())
	var friends: Array = known.filter(func(id: String) -> bool:
		return known.any(func(other: String) -> bool:
			return (before == "" or other == before) and not ShotProfile.bindrunes_of(s.content, [id, other] as Array[String]).is_empty()))
	return drawn if friends.has(drawn) or friends.is_empty() else friends[rng.randi_range(0, friends.size() - 1)]


## A rune for a wave that suits those of the elites before and after, different from
## `refused`. Who dives waits for the towers that can answer.
static func _draw(s: SimState, wave: int, refused: String, rng: RandomNumberGenerator) -> String:
	var others: Array = range(s.planned_runes.size()).filter(func(other: int) -> bool: return other != wave and s.planned_runes[other] != "")
	var place: int = others.filter(func(other: int) -> bool: return other < wave).size()
	var avoided: Array[String] = [refused]
	for i: int in others.size():
		var other_place: int = i if i < place else i + 1
		if absi(other_place - place) == 1 or maxi(other_place, place) < DIFFERENT_AT_START:
			avoided.append(s.planned_runes[others[i]])
	var known: Array = s.rune_pool.filter(func(id: String) -> bool:
		return id != refused and (s.content.elites[id]["dive"].is_empty() or wave >= SimWaves.threat_from(s.level, "submerged")))
	var pool: Array = known.filter(func(id: String) -> bool: return not avoided.has(id))
	if pool.is_empty():
		pool = known
	return pool[rng.randi_range(0, pool.size() - 1)] if not pool.is_empty() else refused
