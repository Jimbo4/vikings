extends TestCase

const POS := Vector2(4.5, 4.5)
const STILL: Dictionary = {"speed": 0.0, "hp": 100000.0, "armor": 0.0}


func _lab(changes: Dictionary = {}) -> Simulation:
	return Laboratory.create(content_with(changes), 1)


func _reactions(lab: Simulation) -> Dictionary:
	return lab.state.stats.reactions


## G-06: never an area, never two enemies far from each other, one altitude only.
func test_lightning_goes_from_one_enemy_to_the_next() -> void:
	for type: String in ["skiff", "hel_raven"]:
		var lab: Simulation = _lab({"towers.storm_totem.grades.0.jumps": 3})
		Laboratory.add_tower(lab, "storm_totem", Vector2i(4, 6))
		var line: Array[Enemy] = []
		for i: int in 4:
			line.append(Laboratory.add_enemy(lab, type, POS + Vector2(1.5 * i, 0.0), STILL))
			line[i].remaining = float(i)
		var other: Enemy = Laboratory.add_enemy(lab, "skiff" if type == "hel_raven" else "hel_raven", POS + Vector2(0.3, 0.0), STILL)
		other.remaining = 9.0
		var far: Enemy = Laboratory.add_enemy(lab, type, POS + Vector2(0.0, -2.1), STILL)
		far.remaining = 9.0
		var order: Array = []
		for tick: int in 20:
			lab.step()
			var now: Array = lab.take_events().filter(func(event: Dictionary) -> bool: return event["type"] == "lightning").map(func(event: Dictionary) -> int: return event["enemy"])
			check(now.size() <= 1, "one at a time")
			order.append_array(now)
		equal(order, line.map(func(enemy: Enemy) -> int: return enemy.id), "from one to the next: " + type)
		equal([other.hp, far.hp], [other.max_hp, far.max_hp], "another altitude, too far")


func test_wet_enemies_carry_lightning_farther() -> void:
	for case: Array in [[["thurisaz"], false, 2], [["thurisaz"], true, 3], [["thurisaz", "laguz"], false, 4]]:
		var lab: Simulation = _lab()
		Laboratory.add_tower(lab, "spearman", Vector2i(4, 6), case[0])
		for i: int in 5:
			var enemy: Enemy = Laboratory.add_enemy(lab, "skiff", POS + Vector2(0.9 * i, 0.0), STILL)
			enemy.remaining = float(i)
			enemy.wet_ticks = 100 if case[1] else 0
		while lab.state.bolts.is_empty():
			lab.step()
		lab.state.towers.clear()
		lab.step(20)
		var struck: int = lab.state.enemies.filter(func(enemy: Enemy) -> bool: return enemy.hp < enemy.max_hp).size()
		equal(struck, case[2], "struck with %s, wet: %s" % [case[0], case[1]])


func test_cold_freezes_wet_enemies_and_the_water() -> void:
	var lab: Simulation = _lab()
	Laboratory.add_tower(lab, "spearman", Vector2i(4, 6), ["isa"])
	var enemy: Enemy = Laboratory.add_enemy(lab, "shield_ship", POS, STILL)
	enemy.wet_ticks = 100
	lab.step(10)
	check(enemy.has_status("frozen"), "not frozen at once")
	check(lab.cell_states(Vector2i(4, 4)).has("frozen"), "the water did not freeze")
	lab.state.towers.clear()
	lab.step(65)
	check(lab.cell_states(Vector2i(4, 4)).has("wet"), "melted ice leaves no wet water")
	enemy.wet_ticks = 0
	lab.step(10)
	check(enemy.has_status("wet"), "wet water does not soak")


func test_ice_slows_those_who_follow() -> void:
	var distances: Array[float] = []
	for frozen: bool in [false, true]:
		var lab: Simulation = _lab()
		var enemy: Enemy = Laboratory.add_enemy(lab, "skiff", POS)
		if frozen:
			for y: int in range(4, 8):
				SimZones.add(lab.state, "frozen", SimGrid.index(Vector2i(4, y)), ShotProfile.new())
		lab.step(20)
		distances.append(enemy.pos.y - POS.y)
	check(distances[1] < distances[0] * 0.7, "distances %s" % [distances])


func test_heavy_hit_shatters_frozen_enemies() -> void:
	for tower: String in ["catapult", "spearman"]:
		var lab: Simulation = _lab()
		Laboratory.add_tower(lab, tower, Vector2i(4, 6))
		var enemy: Enemy = Laboratory.add_enemy(lab, "skiff", POS, STILL)
		var near: Enemy = Laboratory.add_enemy(lab, "skiff", POS + Vector2(1.4, 0.0), STILL)
		enemy.remaining = 0.0
		enemy.frozen_ticks = 1000
		lab.step(25)
		equal(_reactions(lab).has("shatter"), tower == "catapult", tower)
		equal(near.hp < near.max_hp, tower == "catapult", "neighbour with %s" % tower)


func test_fire_and_cold_make_steam_and_both_stay() -> void:
	for order: Array in [["fire", "cold"], ["cold", "fire"]]:
		var lab: Simulation = _lab()
		var enemy: Enemy = Laboratory.add_enemy(lab, "shield_ship", POS, STILL)
		var profile := ShotProfile.new()
		profile.burn_dps = 1.0
		profile.burn_ticks = 100
		profile.chill = 1
		for element: String in order:
			SimEffects.apply_element(lab.state, enemy, element, profile)
		check(enemy.has_status("burning") and enemy.has_status("chilled"), "%s: a status vanished" % [order])
		check(lab.cell_states(Vector2i(4, 4)).has("steam"), "%s: no steam" % [order])


func test_fire_burns_on_water_only() -> void:
	var map: Array = Laboratory.OPEN_SEA.duplicate()
	map[4] = "RRRRRRRRR"
	for rock: bool in [false, true]:
		var lab: Simulation = Laboratory.create(content_with(), 1, map if rock else Laboratory.OPEN_SEA)
		Laboratory.add_tower(lab, "brazier", Vector2i(4, 5))
		var enemy := Enemy.new()
		enemy.pos = POS
		SimZones.strike(lab.state, POS, "fire", lab.state.towers[0].profile)
		equal(lab.cell_states(Vector2i(4, 4)).has("burning"), not rock, "rock: %s" % rock)
		lab.step(60)
		equal(lab.state.zones.size(), 0, "flames never go out")


func test_steam_brings_submerged_enemies_up() -> void:
	var lab: Simulation = _lab({"enemies.hel_drake.layer": "submerged"})
	Laboratory.add_tower(lab, "spearman", Vector2i(4, 6))
	var enemy: Enemy = Laboratory.add_enemy(lab, "hel_drake", POS, STILL)
	lab.step(40)
	equal(enemy.hp, enemy.max_hp, "a spearman reached a submerged enemy")
	SimZones.add(lab.state, "steam", SimGrid.index(Vector2i(4, 4)), ShotProfile.new())
	lab.step(30)
	check(enemy.hp < enemy.max_hp, "steam did not bring it up")


## G-07: every reaction happens in ordinary matches.
func test_reactions_happen_in_ordinary_matches() -> void:
	var content: Content = content_with()
	var seen: Dictionary = {}
	for match_seed: int in 40:
		if seen.size() == content.reactions.size():
			break
		var simulation := Simulation.new(content, TEST_LEVEL, match_seed, {"record_events": false})
		# Rich, so that the match is long and full of runes whatever the balance.
		simulation.state.gold = 200
		simulation.state.runes.assign(["isa", "laguz", "kenaz", "isa", "thurisaz", "laguz", "isa", "kenaz"])
		var bot: Bot = load("res://tools/example_bot.gd").new()
		bot.arguments = {"towers": ["brazier", "catapult", "spearman", "archer"], "main": ["brazier", "catapult"][match_seed % 2]}
		bot.start(simulation)
		while not simulation.is_over():
			bot.act(simulation)
			simulation.step(10)
		seen.merge(simulation.state.stats.reactions)
	for id: String in content.reactions:
		check(seen.has(id), "%s never happened" % id)
