extends TestCase
## G-18: the enemies that carry a rune.

const CELL := Vector2i(4, 6)
const AHEAD := Vector2(4.5, 5.0)
const WAVES: Array = [
	{"bonus": 1, "groups": [{"enemy": "skiff", "count": 2, "interval": 1.0}]},
	{"bonus": 0, "groups": [{"enemy": "skiff", "count": 1, "interval": 1.0}]},
]


func _lab_elite(rune: String, tower: String, runes: Array = [], changes: Dictionary = {}) -> Array:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	if tower != "":
		Laboratory.add_tower(lab, tower, CELL, runes)
	var enemy: Enemy = Laboratory.add_enemy(lab, "skiff", AHEAD, {"speed": 0.0, "hp": 1000.0}.merged(changes, true))
	SimElites.crown(lab.state, enemy, rune)
	return [lab, enemy]


## A match whose first wave carries that rune. Nobody defends it.
func _match(rune: String) -> Simulation:
	var simulation := Simulation.new(content_with({"levels.test.waves": WAVES}), TEST_LEVEL, 1)
	simulation.state.planned_runes[0] = rune
	simulation.apply({"type": "start_wave"})
	return simulation


func _kill_all(simulation: Simulation) -> void:
	for enemy: Enemy in simulation.state.enemies.duplicate():
		if enemy.alive:
			SimEffects.deal_damage(simulation.state, enemy, 1.0e6, "shot", ShotProfile.new())
	simulation.step()


func test_every_wave_has_someone_for_a_rune() -> void:
	var content: Content = Content.load_default()
	for level: String in content.levels:
		for difficulty: String in Difficulty.ALL:
			for wave: Dictionary in content.level(level, difficulty)["waves"]:
				for rune: String in content.runes:
					check(SimElites.group_of(content, wave, rune) >= 0, "%s %s: nobody carries %s" % [level, difficulty, rune])


func test_rune_falls_from_the_elite_and_not_from_the_others() -> void:
	var simulation: Simulation = _match("uruz")
	simulation.step(10)
	equal([simulation.state.enemies.size(), simulation.state.enemies[0].elite], [1, ""], "first the others")
	_kill_all(simulation)
	check(simulation.state.runes.is_empty(), "nothing yet")
	simulation.step(20)
	equal(simulation.state.enemies[0].elite, "uruz", "the elite")
	_kill_all(simulation)
	equal(simulation.state.runes, ["uruz"] as Array[String], "the bag")
	equal(simulation.state.phase, SimState.PHASE_INTERMISSION, "the wave is over")


func test_rune_is_not_lost_when_the_elite_arrives() -> void:
	var simulation: Simulation = _match("isa")
	for i: int in 4000:
		if simulation.state.phase == SimState.PHASE_INTERMISSION:
			break
		simulation.step()
	equal(simulation.state.runes, ["isa"] as Array[String], "the bag")
	equal(simulation.state.vikings.size(), 8, "vikings")


func test_threefold_leaves_one_rune() -> void:
	var simulation: Simulation = _match("berkano")
	var seen: Dictionary = {}
	for i: int in 60:
		simulation.step()
		for enemy: Enemy in simulation.state.enemies:
			if enemy.elite != "":
				seen[enemy.id] = true
	equal(seen.size(), 3, "copies")
	_kill_all(simulation)
	equal(simulation.state.runes, ["berkano"] as Array[String], "one rune")
	equal(simulation.state.phase, SimState.PHASE_INTERMISSION, "the wave is over")


func test_brittle_breaks_in_two() -> void:
	var simulation: Simulation = _match("hagalaz")
	simulation.step(25)
	_kill_all(simulation)
	equal(simulation.state.enemies.map(func(enemy: Enemy) -> String: return enemy.type + enemy.elite), ["skiff", "skiff"], "two small ones")
	equal(simulation.state.runes.size(), 1, "the rune")
	simulation.step(20)
	check(simulation.state.enemies[0].pos.distance_to(simulation.state.enemies[1].pos) > 0.2, "one behind the other")
	check(simulation.state.phase != SimState.PHASE_INTERMISSION, "the wave goes on")
	_kill_all(simulation)
	equal(simulation.state.phase, SimState.PHASE_INTERMISSION, "the wave is over")


func test_ardent_does_not_burn_and_runs_when_hurt() -> void:
	var scene: Array = _lab_elite("kenaz", "brazier")
	scene[0].step(60)
	check(scene[1].hp < scene[1].max_hp and not scene[1].has_status("burning"), "hurt but not burning")
	equal(SimElites.pace(scene[0].state, scene[1]), 1.0, "before")
	scene[1].hp = scene[1].max_hp * 0.4
	check(SimElites.pace(scene[0].state, scene[1]) > 1.0, "after")


func test_crust_melts_sooner_with_fire() -> void:
	var left: Array = []
	for runes: Array in [[], ["kenaz"]]:
		var scene: Array = _lab_elite("isa", "spearman", runes)
		scene[0].step(20)
		# The sea on fire around it is not a hit.
		check(scene[1].hp > scene[1].max_hp - 5.0, "no hit goes through the ice")
		left.append(scene[1].crust)
		scene[0].step(200)
		check(scene[1].hp < scene[1].max_hp - 30.0, "then it is gone")
	check(left[1] < left[0], "hits left %s" % [left])


func test_thundering_puts_a_tower_out() -> void:
	var scene: Array = _lab_elite("thurisaz", "spearman")
	scene[0].step(79)
	equal(scene[0].state.towers[0].disabled_ticks, 0, "not yet")
	scene[0].step(2)
	check(scene[0].state.towers[0].disabled_ticks > 0, "out")
	equal(count_events(scene[0].take_events(), "tower_struck"), 1, "bolts")


func test_elusive_is_missed_unless_the_shot_chases() -> void:
	for case: Array in [["spearman", [], true], ["spearman", ["raidho"], false], ["stone_idol", [], false], ["catapult", [], true]]:
		var scene: Array = _lab_elite("raidho", case[0], case[1])
		scene[0].step(600)
		var missed: int = count_events(scene[0].take_events(), "dodged")
		equal(missed > 0, case[2], "%s with %s: missed %d times" % [case[0], case[1], missed])


func test_mighty_is_tough_and_slow() -> void:
	var scene: Array = _lab_elite("uruz", "", [], {"speed": 1.0})
	check(scene[1].max_hp > 2000.0 and scene[1].armor > 0.0 and scene[1].speed < 1.0 / SimState.TICK_RATE, "health, armor, speed")


## D-048: the spearman reaches 2.5 cells, and sees who is veiled at half of that.
func test_veiled_is_seen_only_from_close() -> void:
	for case: Array in [[1.0, [], true], [1.5, [], false], [1.5, ["ansuz"], true]]:
		var scene: Array = _lab_elite("ansuz", "spearman", case[1])
		scene[1].pos = Vector2(4.5, 6.5 - case[0])
		scene[0].step(60)
		equal(scene[1].hp < scene[1].max_hp, case[2], "at %s cells with %s" % [case[0], case[1]])


func test_raidho_finds_another_target() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	Laboratory.add_tower(lab, "catapult", CELL, ["raidho"])
	var first: Enemy = Laboratory.add_enemy(lab, "skiff", AHEAD, {"speed": 0.0})
	var second: Enemy = Laboratory.add_enemy(lab, "skiff", AHEAD - Vector2(0.0, 1.2), {"speed": 0.0, "hp": 1000.0})
	lab.step(5)
	first.alive = false
	lab.step(20)
	check(second.hp < 1000.0, "the shot goes on to the second")


func test_new_bindrunes() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	Laboratory.add_tower(lab, "catapult", CELL, ["raidho", "uruz"])
	Laboratory.add_enemy(lab, "skiff", AHEAD, {"speed": 0.0, "hp": 5.0})
	var next: Enemy = Laboratory.add_enemy(lab, "skiff", AHEAD - Vector2(0.0, 2.5), {"speed": 0.0, "hp": 1000.0})
	lab.step(25)
	equal(count_events(lab.take_events(), "carried"), 1, "wild hunt")
	check(next.hp < 980.0, "the damage left: %s" % next.hp)
	lab = Laboratory.create(content_with(), 1)
	Laboratory.add_tower(lab, "spearman", CELL, ["raidho", "berkano"])
	var boats: Array = range(3).map(func(i: int) -> Enemy: return Laboratory.add_enemy(lab, "skiff", AHEAD + Vector2(i - 1, 0), {"speed": 0.0, "hp": 1000.0}))
	lab.step(12)
	check(boats.all(func(enemy: Enemy) -> bool: return enemy.hp < 1000.0), "flock: one shot each")
	var behind: Array = [["laguz"], ["laguz", "uruz"]].map(func(runes: Array) -> bool:
		var sea: Simulation = Laboratory.create(content_with(), 1)
		Laboratory.add_tower(sea, "spearman", CELL, runes)
		Laboratory.add_enemy(sea, "skiff", AHEAD, {"speed": 0.1, "hp": 1000.0})
		var last: Enemy = Laboratory.add_enemy(sea, "skiff", AHEAD - Vector2(0.0, 0.9), {"speed": 0.1, "hp": 1000.0})
		sea.step(15)
		return last.has_status("wet"))
	equal(behind, [false, true], "long wave: who is behind")


## At least six in twenty waves, whatever the seed, and about nine as a rule.
func test_elites_come_by_surprise_but_come() -> void:
	var content: Content = Content.load_default()
	var laguz: Loadout = Loadout.from_data({"nodes": {"laguz": 1}})
	for level: String in content.levels:
		var total: int = 0
		var first_dives: int = 100
		for match_seed: int in 1000:
			var s: SimState = Simulation.new(content, level, match_seed, {"loadout": laguz, "record_events": false}).state
			var waves: Array = range(s.planned_runes.size()).filter(func(wave: int) -> bool: return s.planned_runes[wave] != "")
			var runes: Array = waves.map(func(wave: int) -> String: return s.planned_runes[wave])
			total += waves.size()
			check(waves.size() >= 6 and waves[0] in [1, 2], "seed %d: waves %s" % [match_seed, waves])
			for i: int in range(1, waves.size()):
				check(waves[i] - waves[i - 1] <= 3 and runes[i] != runes[i - 1], "seed %d: %s in %s" % [match_seed, runes, waves])
			check(runes[0] != runes[2], "seed %d: the first three: %s" % [match_seed, runes])
			if runes.has("laguz"):
				first_dives = mini(first_dives, waves[runes.find("laguz")])
		check(total > 8000 and total < 10000, "%s: %d in a thousand matches" % [level, total])
		equal(first_dives, 7, level + ": who dives waits for the eighth wave")
