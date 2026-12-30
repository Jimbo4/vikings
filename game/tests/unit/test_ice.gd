extends TestCase
## D-052: in the ice sea the rafts are slabs that melt after some waves, then come back.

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
	check(simulation.state.grid.is_open_water(SimGrid.index(SLAB)) and simulation.is_melted(SLAB), "water, for now")
	equal([simulation.raft_waves_left(SLAB), simulation.check(PLACE)], [1, "raft_not_on_water"], "the place is taken")
	equal(simulation.check({"type": "build", "tower": "spearman", "cell": [2, 3]}), "not_buildable", "nor a tower")
	equal(count_events(_play_wave(simulation), "ice_formed"), 1, "it comes back")
	check(simulation.state.grid.has_raft(SLAB) and not simulation.is_melted(SLAB), "ice again")
	equal(simulation.raft_waves_left(SLAB), 2, "from the start")


func test_wooden_rafts_last_for_ever() -> void:
	var simulation: Simulation = _simulation(0)
	simulation.apply(PLACE)
	for i: int in 3:
		_play_wave(simulation)
	check(simulation.state.grid.has_raft(SLAB) and simulation.raft_waves_left(SLAB) == 0, "still there")


func test_tower_goes_under_and_comes_back_the_same() -> void:
	var simulation: Simulation = _simulation(1)
	simulation.apply(PLACE)
	simulation.apply({"type": "build", "tower": "spearman", "cell": [2, 3]})
	simulation.state.runes.assign(["kenaz"])
	simulation.apply({"type": "inscribe", "rune": "kenaz", "cell": [2, 3]})
	var tower: Tower = simulation.state.tower_at[SLAB]
	_play_wave(simulation)
	check(tower.sunk and tower.is_off() and simulation.state.tower_at[SLAB] == tower, "under water, off")
	equal(simulation.apply({"type": "upgrade", "cell": [2, 3]}), "", "it can still grow")
	equal(count_events(_play_wave(simulation), "shot_fired", {"tower": tower.id}), 0, "no shot from there")
	check(not tower.sunk and not tower.is_off(), "back")
	equal([tower.grade, tower.runes], [2, ["kenaz"] as Array[String]], "with all it had")
	check(count_events(_play_wave(simulation), "shot_fired", {"tower": tower.id}) > 0, "and it shoots")
	check(tower.sunk and simulation.check({"type": "sell", "cell": [2, 3]}) == "", "it can be sold from there")


## A tower under water is not worth a blast, and is off the list of the tentacles.
func test_enemies_leave_sunken_towers_alone() -> void:
	var simulation: Simulation = _simulation(1)
	var tower: Tower = simulation.state.towers[0]
	tower.sunk = true
	var ship: Enemy = Laboratory.add_enemy(simulation, "fire_ship", tower.pos)
	SimAbilities.sunk(simulation.state, ship)
	equal([tower.disabled_ticks, SimTentacles._choose(simulation.state, tower.pos, 5.0)], [0, null], "left alone")


## Two halves of a wall, one melted: the way that is open now would close later.
func test_melted_slabs_count_as_whole_for_the_way() -> void:
	var simulation: Simulation = _simulation(1)
	simulation.state.rafts.assign(["trio", "trio", "single"])
	for x: int in [1, 7]:
		equal(simulation.apply(PLACE.merged({"cell": [x + int(simulation.state.content.rafts["trio"]["cells"][0][0] != 0), 3]}, true)), "", "trio at %d" % x)
		simulation.state.rafts.assign(["trio", "trio", "single"])
	_play_wave(simulation)
	equal(simulation.state.grid.melted.size(), 2, "both are water")
	var error: String = ""
	for x: int in [4, 5, 6]:
		error = simulation.apply({"type": "place_raft", "raft": simulation.state.rafts.find("single"), "cell": [x, 3], "rotation": 0})
		simulation.state.rafts.assign(["trio", "trio", "single"])
	equal(error, "raft_blocks_path", "the last hole stays open")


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
	check(simulation.is_melted(SLAB), "then it goes on")


## A rune of cold drawn on a tower under water does not keep it there.
func test_isa_under_water_waits_for_the_ice() -> void:
	var simulation: Simulation = _simulation(1)
	simulation.apply(PLACE)
	simulation.apply({"type": "build", "tower": "spearman", "cell": [2, 3]})
	_play_wave(simulation)
	simulation.state.runes.assign(["isa"])
	equal(simulation.apply({"type": "inscribe", "rune": "isa", "cell": [2, 3]}), "", "drawn under water")
	_play_wave(simulation)
	_play_wave(simulation)
	check(not simulation.is_melted(SLAB), "back, and then it stays")


func test_undo_and_beard_work_on_slabs() -> void:
	var simulation: Simulation = _simulation(2, {"loadout": _with_beard()})
	simulation.apply(PLACE)
	simulation.apply({"type": "undo"})
	check(simulation.state.slabs.is_empty() and not simulation.state.grid.has_raft(SLAB), "taken back")
	simulation.apply(PLACE)
	equal(simulation.apply({"type": "remove_raft", "cell": [2, 3]}), "", "removed")
	check(simulation.state.slabs.is_empty(), "nothing left to melt")
	equal(count_events(_play_wave(simulation), "ice_melted"), 0, "nothing melts")
	simulation.apply(PLACE)
	_play_wave(simulation)
	_play_wave(simulation)
	equal(simulation.apply({"type": "remove_raft", "cell": [2, 3]}), "", "removed while it is water")
	equal([simulation.raft_waves_left(SLAB), simulation.check(PLACE)], [0, ""], "the place is free")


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
