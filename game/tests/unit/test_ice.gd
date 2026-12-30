extends TestCase
## D-051: in the ice sea the rafts are slabs that melt after some waves.

const MAP: Array[String] = ["XXXX.E.XXXX", "X.........X", "X....R....X", "X.........X", "X.........X", "XXXX.S.XXXX"]
const PLACE: Dictionary = {"type": "place_raft", "raft": 0, "cell": [2, 3], "rotation": 0}
const SLAB := Vector2i(2, 3)


func _simulation(waves: int = 2, options: Dictionary = {}) -> Simulation:
	var waves_of_one: Array = range(5).map(func(_i: int) -> Dictionary: return {"bonus": 0, "groups": [{"enemy": "skiff", "count": 1, "interval": 1.0}]})
	var content: Content = content_with({"levels.test.map": MAP, "levels.test.waves": waves_of_one})
	content.level(TEST_LEVEL, Difficulty.MEDIUM)["raft_waves"] = waves
	var simulation := Simulation.new(content, TEST_LEVEL, 1, options)
	simulation.state.gold = 1000
	simulation.state.rafts.assign(["duo", "single", "trio"])
	simulation.apply({"type": "build", "tower": "spearman", "cell": [5, 2]})
	return simulation


func _play_wave(simulation: Simulation) -> Array[Dictionary]:
	simulation.take_events()
	simulation.apply({"type": "start_wave"})
	for i: int in 2000:
		if simulation.state.phase == SimState.PHASE_INTERMISSION:
			break
		simulation.step()
	equal(simulation.state.phase, SimState.PHASE_INTERMISSION, "the wave ends")
	return simulation.take_events()


func test_slab_cracks_and_melts() -> void:
	var simulation: Simulation = _simulation()
	equal(simulation.apply(PLACE), "", "placed like a raft")
	equal([simulation.raft_waves_left(SLAB), simulation.raft_waves_left(Vector2i(5, 2))], [2, 0], "waves left")
	check(simulation.state.grid.is_buildable(SLAB) and not SimIce.is_cracking(simulation.state, 0), "whole")
	equal(count_events(_play_wave(simulation), "ice_cracking"), 0, "no warning yet")
	check(simulation.raft_waves_left(SLAB) == 1 and SimIce.is_cracking(simulation.state, 0), "its last wave")
	var events: Array[Dictionary] = _play_wave(simulation)
	equal([count_events(events, "ice_cracking"), count_events(events, "ice_melted")], [1, 1], "warned, then water")
	check(simulation.state.grid.is_open_water(SimGrid.index(SLAB)) and simulation.state.slabs.is_empty(), "nothing is left")
	equal(simulation.check(PLACE), "", "another one can take its place")


func test_wooden_rafts_last_for_ever() -> void:
	var simulation: Simulation = _simulation(0)
	simulation.apply(PLACE)
	for i: int in 3:
		_play_wave(simulation)
	check(simulation.state.grid.has_raft(SLAB) and simulation.raft_waves_left(SLAB) == 0, "still there")


func test_tower_on_melted_ice_comes_back_whole() -> void:
	var simulation: Simulation = _simulation(1)
	simulation.apply(PLACE)
	simulation.apply({"type": "build", "tower": "spearman", "cell": [2, 3]})
	simulation.apply({"type": "upgrade", "cell": [2, 3]})
	simulation.state.runes.assign(["kenaz"])
	simulation.apply({"type": "inscribe", "rune": "kenaz", "cell": [2, 3]})
	var paid: int = simulation.state.tower_at[SLAB].invested
	simulation.apply({"type": "start_wave"})
	var events: Array[Dictionary] = []
	var gold: int = 0
	while simulation.state.phase != SimState.PHASE_INTERMISSION:
		gold = simulation.state.gold
		simulation.step()
		for event: Dictionary in simulation.take_events():
			gold += event["gold"] if event["type"] == "enemy_killed" else 0
			events.append(event)
	equal(count_events(events, "tower_recovered", {"gold": paid, "runes": ["kenaz"]}), 1, "told")
	check(paid > simulation.state.content.towers["spearman"]["cost"] and simulation.state.gold >= gold + paid, "every coin, upgrade included")
	check(simulation.state.runes.has("kenaz") and not simulation.state.tower_at.has(SLAB) and simulation.state.towers.size() == 1, "the rune, and only that tower")


func test_isa_keeps_the_ice() -> void:
	var simulation: Simulation = _simulation(1)
	simulation.apply(PLACE)
	simulation.apply({"type": "build", "tower": "spearman", "cell": [2, 3]})
	simulation.state.runes.assign(["isa"])
	simulation.apply({"type": "inscribe", "rune": "isa", "cell": [2, 3]})
	check(not SimIce.is_cracking(simulation.state, 0), "no crack")
	_play_wave(simulation)
	_play_wave(simulation)
	equal(simulation.raft_waves_left(SLAB), 1, "the count stops")
	simulation.apply({"type": "sell", "cell": [2, 3]})
	_play_wave(simulation)
	check(not simulation.state.grid.has_raft(SLAB), "then it goes on")


func test_undo_and_beard_work_on_slabs() -> void:
	var simulation: Simulation = _simulation(2, {"loadout": _with_beard()})
	simulation.apply(PLACE)
	simulation.apply({"type": "undo"})
	check(simulation.state.slabs.is_empty() and not simulation.state.grid.has_raft(SLAB), "taken back")
	simulation.apply(PLACE)
	equal(simulation.apply({"type": "remove_raft", "cell": [2, 3]}), "", "removed")
	check(simulation.state.slabs.is_empty(), "nothing left to melt")
	equal(count_events(_play_wave(simulation), "ice_melted"), 0, "nothing melts")


func _with_beard() -> Loadout:
	var loadout := Loadout.new()
	loadout.nodes["njords_beard"] = 1
	return loadout


## Boats never end up inside the ice, and the history gives the same match.
func test_boats_are_never_stuck() -> void:
	var simulation: Simulation = _simulation(1)
	for i: int in 4000:
		if simulation.is_over():
			break
		if i % 37 == 0:
			simulation.apply(PLACE.merged({"cell": [1 + i % 8, 1 + i % 3]}, true))
		if i % 90 == 0:
			simulation.apply({"type": "start_wave"})
		simulation.step()
		for enemy: Enemy in simulation.state.enemies:
			check(simulation.state.grid.is_open_water(SimGrid.index(enemy.next)), "tick %d: a boat in the ice" % i)
	check(simulation.is_over(), "the match ends")
	var copy: Simulation = _simulation(1)
	for move: Dictionary in simulation.history.slice(1):
		copy.step(move["tick"] - copy.state.tick)
		copy.apply(move["command"])
	copy.step(4000)
	equal(copy.state_hash(), simulation.state_hash(), "the same again")
