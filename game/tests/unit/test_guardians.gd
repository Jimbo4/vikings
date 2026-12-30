extends TestCase
## G-28: towers to conquer.

const CHANGES: Dictionary = {
	"levels.test.towers": ["spearman", "brazier", "eagle_peak", "archer", "storm_totem"],
	"levels.test.waves": [
		{"bonus": 2, "groups": [{"enemy": "skiff", "count": 2, "interval": 1.0}], "guardian": {"enemy": "smuggler", "answers": "submerged"}},
		{"bonus": 0, "groups": [{"enemy": "skiff", "count": 1, "interval": 1.0}]},
	],
}
const BUILD: Dictionary = {"type": "build", "tower": "catapult", "cell": [4, 2]}


func _simulation() -> Simulation:
	var simulation := Simulation.new(content_with(CHANGES), TEST_LEVEL, 1)
	simulation.state.gold = 100
	return simulation


func _step_until(simulation: Simulation, done: Callable) -> void:
	for i: int in 20 * 200:
		if done.call():
			return
		simulation.step()
	check(false, "it never happened")


func test_locked_tower_cannot_be_bought() -> void:
	var simulation: Simulation = _simulation()
	equal(simulation.apply(BUILD), "tower_locked", "build")
	equal(simulation.guardian_of("catapult"), {"enemy": "smuggler", "wave": 1, "answers": "submerged"}, "who brings it")
	equal(simulation.next_wave()[-1]["enemy"], "smuggler", "announced")
	check(simulation.legal_moves().all(func(move: Dictionary) -> bool: return move.get("tower") != "catapult" or move["type"] != "build"), "legal moves")


func test_guardian_comes_last_and_alone_and_unlocks_when_beaten() -> void:
	var simulation: Simulation = _simulation()
	var s: SimState = simulation.state
	simulation.apply({"type": "start_wave"})
	_step_until(simulation, func() -> bool: return s.enemies.size() == 2)
	for enemy: Enemy in s.enemies:
		equal(enemy.type, "skiff", "first the others")
		enemy.max_hp = 1.0
		enemy.hp = 1.0
	for cell: Array in [[4, 2], [3, 2]]:
		simulation.apply({"type": "build", "tower": "spearman", "cell": cell})
	_step_until(simulation, func() -> bool: return s.enemies.any(func(enemy: Enemy) -> bool: return enemy.type == "smuggler"))
	equal(s.enemies.size(), 1, "alone")
	equal(count_events(simulation.take_events(), "wave_cleared"), 0, "the wave is not over")
	s.enemies[0].hp = 1.0
	_step_until(simulation, func() -> bool: return s.unlocked.has("catapult"))
	equal(s.vikings.size(), 10, "nobody left")
	equal(simulation.check({"type": "build", "tower": "catapult", "cell": [6, 3]}), "", "the tower can be built")
	equal(count_events(simulation.take_events(), "tower_unlocked"), 1, "events")
	simulation.step()
	equal(s.phase, SimState.PHASE_INTERMISSION, "then the wave is over")


func test_guardian_on_the_shore_costs_two_vikings_and_unlocks() -> void:
	var simulation: Simulation = _simulation()
	var s: SimState = simulation.state
	simulation.apply({"type": "start_wave"})
	_step_until(simulation, func() -> bool: return s.unlocked.has("catapult"))
	equal(s.vikings.size(), 10 - 2 - 2, "vikings left")
	equal(simulation.apply(BUILD), "", "build")


## D-045: one wave at a time. Every tick until the last enemy, guardian included, is gone.
func test_the_next_wave_waits_for_the_last_enemy() -> void:
	var simulation: Simulation = _simulation()
	var s: SimState = simulation.state
	simulation.apply({"type": "start_wave"})
	var guardian_seen := false
	for i: int in 8000:
		if s.phase == SimState.PHASE_INTERMISSION:
			break
		guardian_seen = guardian_seen or s.enemies.any(func(enemy: Enemy) -> bool: return enemy.type == "smuggler")
		if simulation.apply({"type": "start_wave"}) != "wave_not_ready":
			check(false, "accepted at tick %d" % s.tick)
			return
		simulation.step()
	check(guardian_seen and not s.has_enemies(), "the guardian came and went")
	var gold: int = s.gold
	equal(simulation.apply({"type": "start_wave"}), "", "now it can")
	equal([s.waves_started, s.gold], [2, gold], "no prize")


## G-28: the first tower answers the fliers, the second who dives, and nothing is
## drawn twice. Every tower has its chance.
func test_towers_are_drawn_from_the_seed() -> void:
	var content: Content = Content.load_default()
	var grown: Loadout = Loadout.from_data({"nodes": {"sacred_oak": 1, "war_horn": 1, "harpoon": 1}})
	for level_id: String in content.levels:
		for loadout: Loadout in [Loadout.new(), grown]:
			var level: Dictionary = content.level(level_id, Difficulty.HARD)
			var counts: Dictionary[String, int] = {}
			for match_seed: int in 1000:
				var drawn: Array = _drawn(loadout.entrust(content, level, match_seed))
				check(drawn.size() == 4 and content.towers[drawn[0]]["answers"].has("flying") and content.towers[drawn[1]]["answers"].has("submerged"),
						"seed %d: %s" % [match_seed, drawn])
				for type: String in drawn:
					check(drawn.count(type) == 1 and type != "spearman", "seed %d: %s" % [match_seed, drawn])
					counts[type] = counts.get(type, 0) + 1
			equal(counts.size(), 6 if loadout != grown else 9, "all of them, sooner or later")
			check(counts.values().min() > 250, "a fair draw: %s" % [counts])
			equal(_drawn(loadout.entrust(content, level, 7)), _drawn(loadout.entrust(content, level, 7)), "same seed, same towers")


static func _drawn(level: Dictionary) -> Array:
	return level["waves"].filter(func(wave: Dictionary) -> bool: return wave["guardian"].get("unlocks", "") != "") \
			.map(func(wave: Dictionary) -> String: return wave["guardian"]["unlocks"])
