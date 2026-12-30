extends TestCase
## The little kraken (D-058): a tower that stands in the water, and shuts its cell.

const MAP: Array[String] = ["XXXX.E.XXXX", "X.........X", "X....R....X", "X....P....X", "XXXX...XXXX", "XXXX.S.XXXX"]
const CELL := Vector2i(3, 2)


func _match() -> Simulation:
	var simulation := Simulation.new(content_with({"levels.test.map": MAP}), TEST_LEVEL, 1)
	simulation.state.gold = 1000
	simulation.state.hand.assign(["spearman", "little_kraken"])
	simulation.state.unlocked.assign(["spearman", "little_kraken"])
	return simulation


func _build(cell: Vector2i, type: String = "little_kraken") -> Dictionary:
	return {"type": "build", "tower": type, "cell": cell}


func test_it_stands_only_in_open_water() -> void:
	var simulation: Simulation = _match()
	for case: Array in [[Vector2i(5, 2), "raft_not_on_water"], [Vector2i(5, 3), "raft_on_deep"], [Vector2i(5, 0), "raft_reserved_cell"], [Vector2i(5, 5), "raft_reserved_cell"]]:
		equal(simulation.check(_build(case[0])), case[1], str(case[0]))
	equal(simulation.apply(_build(CELL)), "", "placed")
	var grid: SimGrid = simulation.state.grid
	check(not grid.is_open_water(SimGrid.index(CELL)) and not grid.has_raft(CELL) and grid.raft_at(CELL) == -1, "shut, but not a raft")
	check(simulation.routes().all(func(route: Array) -> bool: return not route.has(CELL)), "boats go around")
	equal([simulation.check(_build(CELL)), simulation.check(_build(CELL, "spearman"))], ["occupied", "occupied"], "taken")
	simulation.state.rafts.assign(["single"])
	equal(simulation.check({"type": "place_raft", "raft": 0, "cell": CELL, "rotation": 0}), "raft_not_on_water", "no raft over it")


func test_it_never_shuts_the_last_way() -> void:
	var simulation: Simulation = _match()
	equal(simulation.apply(_build(Vector2i(4, 4))), "", "two cells left")
	equal(simulation.apply(_build(Vector2i(5, 4))), "", "one left")
	equal(simulation.check(_build(Vector2i(6, 4))), "raft_blocks_path", "the last one")


func test_only_between_waves_and_the_cell_opens_again() -> void:
	var simulation: Simulation = _match()
	simulation.apply(_build(CELL))
	simulation.apply({"type": "undo"})
	check(simulation.state.grid.is_open_water(SimGrid.index(CELL)) and simulation.state.gold == 1000, "undone")
	simulation.apply(_build(CELL))
	simulation.apply({"type": "start_wave"})
	for i: int in 200:
		if simulation.state.has_enemies():
			break
		simulation.step()
	equal(simulation.check(_build(Vector2i(7, 2))), "only_between_waves", "not now")
	equal(Placement.for_tower(simulation, "little_kraken").refusal(), "only_between_waves", "nor picked up")
	equal(simulation.apply({"type": "sell", "cell": CELL}), "", "sold")
	check(simulation.state.grid.is_open_water(SimGrid.index(CELL)), "open")


func test_the_finger_finds_the_water() -> void:
	var simulation: Simulation = _match()
	var piece: Placement = Placement.for_tower(simulation, "little_kraken")
	equal(piece.free_cells(), [] as Array[Vector2i], "the whole sea is not lit")
	piece.aim(Vector2(3.4, 2.6))
	check(piece.cell == CELL and piece.can_confirm(), "there")
	piece.aim(Vector2(4.9, 2.4))
	check(piece.cell == Vector2i(4, 2) and piece.can_confirm(), "beside the rock")
	piece.aim(Vector2(0.4, 0.4))
	check(not piece.can_confirm(), "not on the cliff")


func test_it_slaps_many_boats_and_not_the_sky() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	Laboratory.add_tower(lab, "little_kraken", Vector2i(4, 6))
	var boats: Array[Enemy] = []
	for x: float in [4.2, 4.8]:
		boats.append(Laboratory.add_enemy(lab, "skiff", Vector2(x, 5.4), {"speed": 0.0, "hp": 1000.0}))
	var eel: Enemy = Laboratory.add_enemy(lab, "eel", Vector2(4.5, 5.2), {"speed": 0.0, "hp": 1000.0})
	eel.under = true
	eel.dive_down = 0
	var far: Enemy = Laboratory.add_enemy(lab, "skiff", Vector2(4.5, 2.5), {"speed": 0.0, "hp": 1000.0})
	var raven: Enemy = Laboratory.add_enemy(lab, "hel_raven", Vector2(4.5, 5.4), {"speed": 0.0, "hp": 1000.0})
	lab.step(10)
	equal([boats[0], boats[1], eel, far, raven].map(func(enemy: Enemy) -> bool: return enemy.hp < 1000.0), [true, true, true, false, false], "one slap")


func test_tentacles_and_beavers_leave_it_alone() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	Laboratory.add_tower(lab, "little_kraken", Vector2i(4, 6))
	Laboratory.add_tower(lab, "spearman", Vector2i(4, 7))
	var tentacle: Enemy = SimWaves.create_enemy(lab.state, "tentacle")
	check(not SimTentacles.rise(lab.state, SimWaves.create_enemy(lab.state, "tentacle"), Vector2(4.5, 4.5), 2.2), "its cousin")
	check(SimTentacles.rise(lab.state, tentacle, Vector2(4.5, 4.5), INF) and tentacle.holds.type == "spearman", "somebody else")
	var beaver: Enemy = Laboratory.add_enemy(lab, "king_beaver", Vector2(4.5, 2.5), {"hp": 1.0e6})
	equal(SimActs.shortest_way(lab.state, beaver)[SimGrid.index(Vector2i(4, 6))], SimGrid.UNREACHABLE, "not to be eaten")


## Until their turn comes: no draw, no page, no count.
func test_what_is_to_come_is_nowhere() -> void:
	var content: Content = content_with()
	for type: String in content.towers:
		if not content.towers[type]["coming"]:
			continue
		check(not content.towers_in_play().has(type) and not Loadout.new().owned(content, "tower").has(type), type)
		check(not EddaScreen.entries(content).has(["tower", type]), type + ": no page")
