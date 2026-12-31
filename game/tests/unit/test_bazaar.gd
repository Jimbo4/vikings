extends TestCase
## D-063, with the values still to come: prices, sizes and the places that change after each wave.

const TOWER := Vector2i(1, 1)


static func _next() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/next.json"))["rules.bazaar"]


func _match(match_seed: int = 1, changes: Dictionary = {}) -> Simulation:
	var content: Content = content_with({"rules.bazaar": _next()}.merged(changes))
	equal(Array(content.errors), [], "content")
	var simulation := Simulation.new(content, TEST_LEVEL, match_seed)
	simulation.state.gold = 100
	return simulation


func _build(simulation: Simulation, cell: Vector2i, type: String = "spearman") -> void:
	equal(simulation.apply({"type": "build", "tower": type, "cell": cell}), "", "build at %s" % cell)


func _end_wave(simulation: Simulation) -> void:
	equal(simulation.apply({"type": "start_wave"}), "", "wave")
	simulation.state.spawn_queue.clear()
	simulation.state.enemies.clear()
	simulation.state.phase = SimState.PHASE_CLEARING
	simulation.step()


func test_prices_by_size_at_every_difficulty() -> void:
	Content.has_next = true
	var content: Content = Content.load_default()
	Content.has_next = false
	for difficulty: String in Difficulty.ALL:
		var simulation := Simulation.new(content, "fjord_01", 1, {"difficulty": difficulty})
		simulation.state.rafts.assign(["single", "duo", "trio", "square"])
		equal(range(4).map(simulation.raft_cost), [2, 3, 4, 5], difficulty)


func test_a_place_stays_empty_until_the_wave_is_over() -> void:
	var simulation: Simulation = _match()
	var s: SimState = simulation.state
	_build(simulation, TOWER)
	s.rafts.assign(["duo", "single", "bend"])
	var raft: Dictionary = {"type": "place_raft", "raft": 1, "cell": [4, 4], "rotation": 0}
	equal(simulation.apply(raft), "", "bought")
	equal([s.rafts, s.gold, simulation.raft_cost(1)], [["duo", "", "bend"], 100 - 4 - 2, 0], "empty and paid")
	equal(simulation.check(raft), "unknown_raft", "nothing there")
	equal(simulation.preview_raft(1, Vector2i(2, 4))["cells"], [], "no preview")
	equal(simulation.apply({"type": "undo"}), "", "undo")
	equal([s.rafts, s.gold], [["duo", "single", "bend"], 96], "back in its place")
	equal(simulation.apply(raft), "", "bought again")
	simulation.take_events()
	_end_wave(simulation)
	equal(s.rafts.size(), 3, "three places")
	check(not s.rafts.has(""), "all full: %s" % [s.rafts])
	check(simulation.take_events().any(func(event: Dictionary) -> bool: return event["type"] == "bazaar_changed"), "told")
	equal(simulation.check({"type": "undo"}), "nothing_to_undo", "too late")


func test_places_change_also_when_nothing_is_bought() -> void:
	var different: int = 0
	for match_seed: int in 20:
		var simulation: Simulation = _match(match_seed)
		var before: Array[String] = simulation.state.rafts.duplicate()
		_end_wave(simulation)
		different += int(before != simulation.state.rafts)
	check(different >= 17, "%d of 20" % different)


## Small ones come most often; the smallest of a hand is never larger than two cells.
func test_how_often_each_size_comes() -> void:
	var content: Content = _match().state.content
	var sizes: Array[int] = [0, 0, 0, 0]
	for match_seed: int in 1500:
		var rafts: Array[String] = Simulation.new(content, TEST_LEVEL, match_seed).state.rafts
		check(rafts.any(func(type: String) -> bool: return SimBazaar.is_small(content, type)), "a small one")
		for type: String in rafts:
			sizes[SimBazaar.size_of(content, type) - 1] += 1
	print("sizes ", sizes.map(func(count: int) -> float: return snappedf(count / 45.0, 0.1)))
	check(sizes[0] > sizes[1] and sizes[1] > sizes[2] and sizes[2] > sizes[3], "%s" % [sizes])


func test_a_tower_costs_more_for_each_one_in_the_field() -> void:
	var simulation: Simulation = _match()
	var s: SimState = simulation.state
	var costs: Array[int] = []
	for cell: Vector2i in [Vector2i(1, 1), Vector2i(7, 1), Vector2i(3, 2)]:
		costs.append(simulation.build_cost("spearman"))
		_build(simulation, cell)
	equal(costs, [4, 5, 6] as Array[int], "one more each time")
	equal(simulation.build_cost("catapult"), 7, "another type")
	equal(simulation.upgrade_cost(s.towers[2]), simulation.upgrade_cost(s.towers[0]), "upgrades do not change")
	equal(simulation.apply({"type": "undo"}), "", "undo")
	equal([simulation.build_cost("spearman"), s.gold], [6, 100 - 9], "taken back for what it was paid")
	equal([simulation.sell_value(s.towers[0]), simulation.sell_value(s.towers[1])], [floori(4 * 0.7), floori(5 * 0.7)], "refunds")
	simulation.apply({"type": "sell", "cell": Vector2i(1, 1)})
	equal(simulation.build_cost("spearman"), 5, "one less in the field")


## Not even with the node that gives everything back.
func test_moving_towers_around_earns_nothing() -> void:
	var simulation: Simulation = _match()
	simulation.state.boons.full_refund = true
	for turn: int in 6:
		_build(simulation, Vector2i(1, 1))
		_build(simulation, Vector2i(7, 1))
		for cell: Vector2i in [Vector2i(1, 1), Vector2i(7, 1)] if turn % 2 == 0 else [Vector2i(7, 1), Vector2i(1, 1)]:
			simulation.apply({"type": "sell", "cell": cell})
		equal(simulation.state.gold, 100, "turn %d" % turn)
