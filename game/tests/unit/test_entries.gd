extends TestCase
## D-061: mouths of the fjord that open during the match.

## Two at the top and one on the right side; the one in the corner is too narrow for size 2.
const MOUTHS: Array[String] = [
	"XEXXXXXEEXX", "X.XXXXX..XX", "X.XXXXX..XX", "X.XXXXX..XX", "X.XXXXX...E", "X.XXXXX...X",
	"X.........X", "R.........R", "R...RRR...R", "R...RRR...R", "R.........R", "R.........R",
	"RR.......RR", "XR...S...RX",
]
## Positions in the order of the map: the corner, the two cells at the top, the side.
const OPENINGS: Array[int] = [1, 3, 3, 2]


func test_boats_only_come_from_open_entries() -> void:
	for match_seed: int in 6:
		var simulation: Simulation = _match(match_seed)
		var s: SimState = simulation.state
		for wave: int in 3:
			var expected: Array[Vector2i] = SimEntries.next_in_use(s)
			check(not expected.is_empty(), "the player knows where they come from")
			for cell: Vector2i in expected:
				check(OPENINGS[s.grid.entries.find(cell)] <= wave + 1, "seed %d, wave %d: %s is open" % [match_seed, wave + 1, cell])
			simulation.apply({"type": "start_wave"})
			var seen: Dictionary[Vector2i, bool] = {}
			while not s.spawn_queue.is_empty():
				simulation.step()
				for event: Dictionary in simulation.take_events():
					if event["type"] == "enemy_spawned":
						seen[Vector2i((event["pos"] + Vector2(_inward(event["pos"]))).floor())] = true
			equal(_sorted(seen.keys()), _sorted(expected), "seed %d, wave %d" % [match_seed, wave + 1])
			_clear(simulation)


func test_the_same_seed_gives_the_same_entries() -> void:
	for wave: int in 3:
		equal(SimEntries.of_groups(_match(4).state, wave), SimEntries.of_groups(_match(4).state, wave), "wave %d" % wave)


func test_a_new_entry_is_announced_and_used_at_once() -> void:
	var simulation: Simulation = _match(1)
	simulation.apply({"type": "start_wave"})
	while not simulation.state.spawn_queue.is_empty():
		simulation.step()
	simulation.take_events()
	_clear(simulation)
	var opened: Array = simulation.take_events().filter(func(event: Dictionary) -> bool: return event["type"] == "entry_opened")
	equal(opened.map(func(event: Dictionary) -> int: return event["entry"]), [3], "the one of the second wave")
	check(SimEntries.is_open(simulation.state, 3) and not SimEntries.is_open(simulation.state, 1), "open and still shut")
	check(SimEntries.next_in_use(simulation.state).has(Vector2i(10, 4)), "the first group comes from there")


func test_large_enemies_only_come_where_they_fit() -> void:
	var s: SimState = _match(2).state
	equal(s.grid.entries_for(1), [0, 1, 2, 3], "small ones")
	equal(s.grid.entries_for(2), [1], "large ones")


func test_from_a_side_boats_sail_inward() -> void:
	var simulation: Simulation = _match(3)
	var s: SimState = simulation.state
	var enemy: Enemy = SimWaves.create_enemy(s, "skiff")
	SimWaves._choose_way(s, enemy, [0.0, 0.0], 3)
	equal(enemy.cell, Vector2i(10, 4), "its entry")
	equal(s.grid.way_in(enemy.cell), Vector2i.LEFT, "inward")
	check(s.grid.is_outside(Vector2(11.5, 4.5)) and not s.grid.is_outside(Vector2(10.5, 4.5)), "outside and inside")


func test_rafts_keep_a_way_for_every_entry() -> void:
	var grid := SimGrid.new(MOUTHS)
	check(grid.has_route(1, grid.raft), "as it is")
	check(not grid.has_route(1, grid.with_raft([Vector2i(1, 3)] as Array[Vector2i])), "the corner, also while it is shut")
	check(grid.has_route(1, grid.with_raft([Vector2i(8, 3)] as Array[Vector2i])), "around the raft")


func test_wrong_openings_are_errors() -> void:
	var errors: PackedStringArray = content_with({"levels.test.entry_waves": [1, 2]}).errors
	check(not errors.is_empty() and errors[0].contains("entry_waves"), "as many as the entries: %s" % [errors])
	errors = content_with({"levels.test.entry_waves": [2]}).errors
	check(not errors.is_empty() and errors[0].contains("no open entry"), "one from the start: %s" % [errors])


func _match(match_seed: int) -> Simulation:
	var skiffs: Dictionary = {"enemy": "skiff", "count": 2, "interval": 0.5}
	var wave: Dictionary = {"bonus": 1, "groups": [skiffs, skiffs, skiffs]}
	return Simulation.new(content_with({"levels.test.map": MOUTHS, "levels.test.entry_waves": OPENINGS, "levels.test.waves": [wave, wave, wave, wave]}), TEST_LEVEL, match_seed)


func _clear(simulation: Simulation) -> void:
	for enemy: Enemy in simulation.state.enemies.duplicate():
		if enemy.alive:
			SimWaves.enemy_gone(simulation.state, enemy)
	simulation.step()
	simulation.step()


func _inward(pos: Vector2) -> Vector2i:
	return Vector2i.LEFT if pos.x > MOUTHS[0].length() else Vector2i.DOWN


func _sorted(cells: Array) -> Array:
	var result: Array = cells.duplicate()
	result.sort()
	return result


func test_the_edda_has_no_gates() -> void:
	var s: SimState = _match(1).state
	equal(Gate.all_of(s).size(), 3, "in a match")
	s.phase = SimState.PHASE_LAB
	equal(Gate.all_of(s).size(), 0, "in a picture")


## D-062: the wolves come behind the boats of their wave, on the same way.
func test_wolves_follow_the_boats_before_them() -> void:
	for number: int in [1, 2, 3]:
		var s: SimState = Simulation.new(Content.load_default(), "fjord_0%d" % number, 7).state
		var wolves: int = 0
		for i: int in s.level["waves"].size():
			var groups: Array = s.level["waves"][i]["groups"]
			var entries: Array[int] = SimEntries.of_groups(s, i)
			for j: int in groups.size():
				if groups[j]["enemy"] == "werewolf":
					wolves += 1
					check(groups[j]["follows"], "level %d, wave %d: behind" % [number, i + 1])
					equal(entries[j], entries[j - 1], "level %d, wave %d: same way" % [number, i + 1])
		check(wolves > 0, "level %d has wolves" % number)


func test_kills_are_counted_by_third_of_the_way() -> void:
	var s: SimState = _match(1).state
	for part: float in [0.1, 0.5, 0.9]:
		var boat: Enemy = SimWaves.create_enemy(s, "skiff")
		boat.trip = 10.0
		boat.remaining = 10.0 * (1.0 - part)
		s.stats.count_kill(boat)
	equal(s.stats.kills_by_third["floating"], [1, 1, 1], "one for each")
