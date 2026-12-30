extends TestCase


func _simulation(changes: Dictionary = {}) -> Simulation:
	return Simulation.new(content_with(changes), TEST_LEVEL, 5)


func _rich(changes: Dictionary = {}) -> Simulation:
	var simulation: Simulation = _simulation(changes)
	simulation.state.gold = 100000
	return simulation


func test_build_upgrade_sell() -> void:
	var simulation: Simulation = _simulation()
	var cell := Vector2i(2, 1) + Vector2i(1, 1)
	var gold: int = simulation.state.gold
	equal(simulation.apply({"type": "build", "tower": "spearman", "cell": cell}), "", "build")
	equal(simulation.state.gold, gold - 5, "gold after building")
	equal(simulation.apply({"type": "build", "tower": "spearman", "cell": cell}), "occupied", "same cell")
	equal(simulation.apply({"type": "build", "tower": "spearman", "cell": Vector2i(4, 1)}), "not_buildable", "on water")
	equal(simulation.apply({"type": "build", "tower": "spearman", "cell": Vector2i(0, 0)}), "not_buildable", "on a cliff")
	equal(simulation.apply({"type": "build", "tower": "spearman", "cell": Vector2i(9, 0)}), "outside_grid", "outside")
	equal(simulation.apply({"type": "upgrade", "cell": cell}), "", "first upgrade")
	equal(simulation.apply({"type": "upgrade", "cell": cell}), "not_enough_gold", "second upgrade")
	simulation.state.gold = 100
	equal(simulation.apply({"type": "upgrade", "cell": cell}), "", "second upgrade with gold")
	equal(simulation.apply({"type": "upgrade", "cell": cell}), "max_grade", "third upgrade")
	equal(simulation.apply({"type": "sell", "cell": cell}), "", "sell")
	equal(simulation.state.gold, 100 - 11 + floori((5 + 6 + 11) * 0.7), "refund")
	equal(simulation.apply({"type": "sell", "cell": cell}), "no_tower", "sell twice")


func test_each_copy_costs_a_quarter_more() -> void:
	var simulation: Simulation = _rich()
	var costs: Array[int] = []
	for cell: Vector2i in [Vector2i(1, 1), Vector2i(7, 1), Vector2i(3, 2)]:
		costs.append(simulation.build_cost("spearman"))
		simulation.apply({"type": "build", "tower": "spearman", "cell": cell})
	equal(costs, [5, 6, 8] as Array[int], "costs")
	equal(simulation.build_cost("catapult"), 8, "another type")


func test_trading_towers_never_earns_gold() -> void:
	var simulation: Simulation = _rich()
	var gold: int = simulation.state.gold
	for i: int in 20:
		for cell: Vector2i in [Vector2i(1, 1), Vector2i(7, 1)]:
			simulation.apply({"type": "build", "tower": "spearman", "cell": cell})
			simulation.apply({"type": "upgrade", "cell": cell})
		for cell: Vector2i in [Vector2i(1, 1), Vector2i(7, 1)]:
			simulation.apply({"type": "sell", "cell": cell})
		check(simulation.state.gold < gold, "gold duplicated")
		gold = simulation.state.gold


func test_malformed_commands_are_refused() -> void:
	var simulation: Simulation = _simulation()
	var before: int = simulation.state_hash()
	for command: Dictionary in [
		{}, {"type": 3}, {"type": "win"}, {"type": "build"}, {"type": "build", "tower": "spearman", "cell": "a1"},
		{"type": "build", "tower": "spearman", "cell": [1]}, {"type": "build", "tower": "spearman", "cell": [1.5, 2]},
		{"type": "build", "tower": "castle", "cell": [3, 2]}, {"type": "choose_rune", "choice": 0},
		{"type": "place_raft", "raft": 99, "cell": [4, 4], "rotation": 0}, {"type": "place_raft", "raft": -1, "cell": [4, 4], "rotation": 0},
		{"type": "place_raft", "raft": 0, "cell": [4, 0], "rotation": 0}, {"type": "inscribe", "rune": "kenaz", "cell": [3, 2]},
	]:
		check(SimCommands.ERRORS.has(simulation.apply(command)), "accepted %s" % command)
	equal(simulation.state_hash(), before, "state")
	equal(simulation.history.size(), 0, "history")


func test_legal_moves_are_all_accepted() -> void:
	const FIRST: Dictionary = {"type": "build", "tower": "spearman", "cell": [3, 2]}
	var simulation: Simulation = _simulation()
	simulation.apply(FIRST)
	var moves: Array[Dictionary] = simulation.legal_moves()
	for type: String in ["build", "place_raft", "start_wave"]:
		check(moves.any(func(move: Dictionary) -> bool: return move["type"] == type), "no %s" % type)
	for move: Dictionary in moves:
		simulation = _simulation()
		simulation.apply(FIRST)
		equal(simulation.apply(move), "", str(move))


func test_the_rune_of_a_wave_goes_in_the_bag() -> void:
	var simulation := Simulation.new(content_with(ELITES_ALWAYS), TEST_LEVEL, 1)
	var rune: String = simulation.next_rune()
	simulation.apply({"type": "start_wave"})
	for i: int in 4000:
		if simulation.state.phase == SimState.PHASE_INTERMISSION:
			break
		simulation.step()
	equal(simulation.state.runes, [rune] as Array[String], "the bag")
	equal(count_events(simulation.take_events(), "rune_found", {"rune": rune}), 1, "news")
	check(simulation.next_rune() != rune, "another one for the next wave")


func test_early_call_pays_and_two_waves_at_most() -> void:
	var simulation: Simulation = _simulation()
	equal(simulation.early_bonus(), 0, "first wave")
	simulation.apply({"type": "start_wave"})
	equal(simulation.apply({"type": "start_wave"}), "wave_not_ready", "while spawning")
	while simulation.state.phase == SimState.PHASE_SPAWNING:
		simulation.step()
	var bonus: int = simulation.early_bonus()
	equal(bonus, simulation.state.content.rules["early_call_gold"], "bonus")
	var gold: int = simulation.state.gold
	equal(simulation.apply({"type": "start_wave"}), "", "second wave")
	equal(simulation.state.gold, gold + bonus, "gold")
	while simulation.state.phase == SimState.PHASE_SPAWNING:
		simulation.step()
		if simulation.state.wave_enemies[0] == 0:
			return
	equal(simulation.apply({"type": "start_wave"}), "wave_not_ready", "third wave with two in play")


## G-09: waves start only when the player wants, and waiting changes nothing.
func test_nothing_happens_until_the_next_wave_is_called() -> void:
	var one_by_one: Simulation = _simulation()
	var at_once: Simulation = _simulation()
	for simulation: Simulation in [one_by_one, at_once]:
		simulation.state.gold = 100
		simulation.state.known_bindrunes.clear()
		for build: Array in [["eagle_peak", [3, 2]], ["brazier", [4, 2]]]:
			simulation.apply({"type": "build", "tower": build[0], "cell": build[1]})
		simulation.apply({"type": "start_wave"})
		while simulation.state.phase != SimState.PHASE_INTERMISSION:
			simulation.step()
	for i: int in 5000:
		one_by_one.step()
	at_once.step(5000)
	equal(at_once.state_hash(), one_by_one.state_hash(), "a long wait in one step")
	equal([at_once.state.phase, at_once.state.waves_started, at_once.early_bonus()], [SimState.PHASE_INTERMISSION, 1, 0], "still waiting, and no prize")


## G-10: every leak takes vikings; with nobody left the match is lost once.
func test_defeat_without_towers() -> void:
	var simulation: Simulation = _simulation()
	var events: Array[Dictionary] = []
	while not simulation.is_over():
		simulation.apply({"type": "start_wave"})
		simulation.step()
		events.append_array(simulation.take_events())
	check(not simulation.is_won(), "won without towers")
	equal(count_events(events, "match_ended"), 1, "endings")
	var gone: Array = []
	for event: Dictionary in events:
		if event["type"] == "enemy_leaked":
			gone.append_array(event["vikings"])
	gone.sort()
	equal(gone, simulation.state.content.vikings, "vikings gone")
	equal(simulation.apply({"type": "start_wave"}), "match_over", "after the end")


func test_shield_ship_takes_two_vikings() -> void:
	var simulation: Simulation = _simulation({
		"levels.test.waves": [{"bonus": 0, "groups": [{"enemy": "shield_ship", "count": 1, "interval": 1.0}]}],
	})
	simulation.apply({"type": "start_wave"})
	simulation.step(20 * 120)
	check(simulation.is_won(), "the last wave is over")
	equal(simulation.state.vikings.size(), 8, "vikings")


## T-01: same seed and moves, same match; pauses and speed do not matter.
func test_replay_gives_the_same_match() -> void:
	var content: Content = content_with()
	for match_seed: int in 4:
		var simulation := Simulation.new(content, TEST_LEVEL, match_seed)
		var bot: Bot = load("res://tools/example_bot.gd").new()
		bot.start(simulation)
		while not simulation.is_over():
			bot.act(simulation)
			simulation.step(10)
		var saved: Array = JSON.parse_string(JSON.stringify(simulation.history))
		var copy: Simulation = Simulation.replay(content, TEST_LEVEL, match_seed, saved, simulation.state.tick)
		equal(copy.state_hash(), simulation.state_hash(), "seed %d" % match_seed)
		equal(copy.summary(), simulation.summary(), "summary of seed %d" % match_seed)


func test_recording_events_does_not_change_the_match() -> void:
	var content: Content = content_with()
	var hashes: Array[int] = []
	for record: bool in [true, false]:
		var simulation := Simulation.new(content, TEST_LEVEL, 9, {"record_events": record})
		simulation.apply({"type": "build", "tower": "spearman", "cell": [3, 2]})
		simulation.apply({"type": "start_wave"})
		simulation.step(400)
		equal(simulation.take_events().is_empty(), not record, "events")
		hashes.append(simulation.state_hash())
	equal(hashes[0], hashes[1], "hash")
