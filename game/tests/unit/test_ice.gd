extends TestCase
## D-033: ice floes take turns between two waves; D-036: braziers keep them melted.

const MAP: Array[String] = [
	"XXXX.E.XXXX", "X.........X", "XAAAAAAA..X", "X....R....X", "X..BBBBBBBX", "X.........X", "XXXX.S.XXXX",
]


func _simulation(waves: Array = [1]) -> Simulation:
	var changes: Dictionary = {"levels.test.map": MAP}
	for i: int in 3:
		changes["levels.test.waves.%d.groups" % i] = [{"enemy": "skiff", "count": 1, "interval": 1.0}]
	var content: Content = content_with(changes)
	content.level(TEST_LEVEL, Difficulty.MEDIUM)["ice_turns_after_waves"] = waves
	var simulation := Simulation.new(content, TEST_LEVEL, 1)
	simulation.state.gold = 1000
	return simulation


func _is_ice(simulation: Simulation, x: int, y: int) -> bool:
	return simulation.state.grid.ice[SimGrid.index(Vector2i(x, y))] == 1


func _clear_field(simulation: Simulation) -> void:
	for i: int in 2000:
		if simulation.state.phase == SimState.PHASE_INTERMISSION:
			return
		simulation.step()
	check(false, "the wave never ends")


func test_groups_take_turns_between_waves() -> void:
	var simulation: Simulation = _simulation()
	check(_is_ice(simulation, 1, 2) and not _is_ice(simulation, 3, 4), "group A first")
	check(simulation.routes()[0].has(Vector2i(8, 2)), "boats go around the ice")
	check(not SimIce.is_cracking(simulation.state), "nothing to announce yet")
	simulation.apply({"type": "start_wave"})
	check(SimIce.is_cracking(simulation.state), "cracks during the wave before")
	equal(count_events(simulation.take_events(), "ice_cracking"), 1, "warning")
	simulation.step(100)
	check(_is_ice(simulation, 1, 2), "no change with enemies around")
	_clear_field(simulation)
	check(not _is_ice(simulation, 1, 2) and _is_ice(simulation, 3, 4), "then group B")
	check(simulation.routes()[0].has(Vector2i(2, 4)), "the route changes")
	var events: Array[Dictionary] = simulation.take_events()
	equal([count_events(events, "ice_melted"), count_events(events, "ice_formed")], [1, 1], "events")
	simulation.apply({"type": "start_wave"})
	_clear_field(simulation)
	check(_is_ice(simulation, 3, 4), "it stays until the next turn")


func test_rafts_leave_a_way_in_both_states() -> void:
	var simulation: Simulation = _simulation()
	simulation.state.rafts.assign(["duo", "single", "trio"])
	simulation.apply({"type": "build", "tower": "spearman", "cell": [5, 3]})
	for cell: Array in [[2, 2], [4, 4]]:
		equal(simulation.check({"type": "place_raft", "raft": 1, "cell": cell, "rotation": 0}), "raft_on_floe", "solid or not")
	equal(simulation.check({"type": "place_raft", "raft": 0, "cell": [8, 2], "rotation": 0}), "raft_blocks_path", "closed now")
	equal(simulation.check({"type": "place_raft", "raft": 0, "cell": [1, 4], "rotation": 0}), "raft_blocks_path", "closed after the turn")
	equal(simulation.check({"type": "place_raft", "raft": 1, "cell": [1, 4], "rotation": 0}), "", "one cell is left")


func test_brazier_keeps_ice_melted() -> void:
	var simulation: Simulation = _simulation([])
	var brazier: Dictionary = {"type": "build", "tower": "brazier", "cell": [5, 3]}
	simulation.apply(brazier)
	check(not _is_ice(simulation, 5, 2) and not _is_ice(simulation, 4, 2) and _is_ice(simulation, 2, 2), "only in its range")
	simulation.apply({"type": "undo"})
	check(_is_ice(simulation, 5, 2), "taken back")
	simulation.apply(brazier)
	simulation.apply({"type": "start_wave"})
	simulation.step(20)
	simulation.apply({"type": "sell", "cell": [5, 3]})
	check(not _is_ice(simulation, 5, 2), "it does not close on the enemies")
	_clear_field(simulation)
	check(_is_ice(simulation, 5, 2), "it freezes with nobody around")


## Boats never end up inside the ice, whatever is built and sold.
func test_boats_are_never_stuck() -> void:
	var simulation: Simulation = _simulation([1, 2])
	for i: int in 4000:
		if simulation.is_over():
			break
		if i % 37 == 0:
			simulation.apply({"type": "build", "tower": "brazier", "cell": [5, 3]})
		elif i % 53 == 0:
			simulation.apply({"type": "sell", "cell": [5, 3]})
		if i % 90 == 0:
			simulation.apply({"type": "start_wave"})
		simulation.step()
		for enemy: Enemy in simulation.state.enemies:
			check(simulation.state.grid.is_open_water(SimGrid.index(enemy.next)), "tick %d: a boat in the ice" % i)
	check(simulation.is_over(), "the match ends")
	var copy: Simulation = Simulation.replay(simulation.state.content, TEST_LEVEL, 1, [], 0)
	copy.state.gold = 1000
	for move: Dictionary in simulation.history:
		copy.step(move["tick"] - copy.state.tick)
		copy.apply(move["command"])
	copy.step(4000)
	equal(copy.state_hash(), simulation.state_hash(), "the same again")
