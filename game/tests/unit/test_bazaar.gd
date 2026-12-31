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


const POUR: Dictionary = {"type": "pour", "cell": TOWER}


func _with_potion(id: String, rune: String = "", type: String = "spearman") -> Simulation:
	var simulation: Simulation = _match()
	_build(simulation, TOWER, type)
	simulation.state.rafts.assign(["single", "duo", ""])
	simulation.state.potion = {"id": id, "rune": rune}
	return simulation


## In half of the waves from the third, in the last place, with the rafts in the others.
func test_when_a_potion_comes() -> void:
	var kinds: Dictionary = {}
	var count: int = 0
	for match_seed: int in 200:
		var simulation: Simulation = _match(match_seed)
		var s: SimState = simulation.state
		check(s.potion.is_empty(), "none at the start")
		_end_wave(simulation)
		equal([s.waves_started, s.potion.is_empty()], [1, true], "none for the second wave")
		_end_wave(simulation)
		equal(s.rafts.size(), 3, "three places")
		equal(s.rafts.count(""), int(not s.potion.is_empty()), "%s" % [s.rafts])
		if s.potion.is_empty():
			continue
		count += 1
		SimStats.add(kinds, s.potion["id"], 1)
		check(s.rafts[2] == "" and s.rafts.any(func(type: String) -> bool: return type != "" and SimBazaar.is_small(s.content, type)), "a small raft beside it")
		equal(s.potion["rune"] != "", s.potion["id"] == "bottled_rune", "a rune only in its bottle")
	check(count > 75 and count < 125, "%d of 200" % count)
	equal(kinds.size(), 4, "every one of them")


func test_a_potion_is_paid_works_and_wears_off() -> void:
	var simulation: Simulation = _with_potion("raging_mead")
	var s: SimState = simulation.state
	var tower: Tower = s.towers[0]
	var before: float = tower.profile.cooldown_ticks
	var gold: int = s.gold
	equal(simulation.apply(POUR), "", "poured")
	check(is_equal_approx(tower.profile.cooldown_ticks, before / 1.5), "half as fast again")
	equal([s.gold, s.potion, tower.invested, s.stats.potions], [gold - 2, {}, 4, {"raging_mead": 1}], "paid, not part of the tower")
	equal(simulation.check(POUR), "no_potion", "no more")
	s.potion = {"id": "wax_earplugs", "rune": ""}
	equal(simulation.check(POUR), "potion_drunk", "one for each tower")
	s.potion = {}
	_end_wave(simulation)
	check(is_equal_approx(tower.profile.cooldown_ticks, before / 1.5), "still there for the next wave")
	equal(tower.potion["waves"], 1, "the last one")
	_end_wave(simulation)
	check(is_equal_approx(tower.profile.cooldown_ticks, before), "over with the second wave")
	check(tower.potion.is_empty(), "empty")


## The texts say "two waves", also poured during one.
func test_every_potion_lasts_two_waves() -> void:
	for id: String in Content.load_default().potions:
		var simulation: Simulation = _with_potion(id, "isa" if id == "bottled_rune" else "")
		var tower: Tower = simulation.state.towers[0]
		simulation.apply({"type": "start_wave"})
		equal(simulation.apply(POUR), "", id)
		for left: int in [1, 0]:
			SimPotions.wave_over(simulation.state)
			equal(tower.potion.get("waves", 0), left, "%s after %d waves" % [id, 2 - left])


func test_a_potion_can_be_taken_back_before_the_wave_only() -> void:
	var simulation: Simulation = _with_potion("heimdalls_eye")
	var s: SimState = simulation.state
	var tower: Tower = s.towers[0]
	var before: Array = [s.gold, s.potion.duplicate(), tower.profile.attack_range]
	simulation.apply(POUR)
	check(is_equal_approx(tower.profile.attack_range, before[2] + 1.0), "one tile more")
	equal(simulation.apply({"type": "undo"}), "", "undo")
	equal([s.gold, s.potion, tower.profile.attack_range], before, "as before")
	simulation.apply({"type": "start_wave"})
	equal(simulation.apply(POUR), "", "also during a wave")
	equal(simulation.check({"type": "undo"}), "nothing_to_undo", "it has already helped")
	_check_sold_after_drinking()


func _check_sold_after_drinking() -> void:
	var simulation: Simulation = _with_potion("heimdalls_eye")
	simulation.apply(POUR)
	simulation.apply({"type": "sell", "cell": TOWER})
	equal(simulation.check({"type": "undo"}), "nothing_to_undo", "gone with its tower")


func test_earplugs_against_howls_and_grips() -> void:
	var simulation: Simulation = _with_potion("wax_earplugs")
	var s: SimState = simulation.state
	var tower: Tower = s.towers[0]
	tower.disabled_ticks = 50
	equal(simulation.apply(POUR), "", "poured")
	check(not tower.is_off(), "awake at once")
	simulation.take_events()
	equal(SimAbilities.switch_off(s, tower.pos, 2.0, 3.0), [] as Array[int], "it hears nothing")
	check(not tower.is_off() and simulation.take_events().any(func(event: Dictionary) -> bool: return event["type"] == "tower_unmoved"), "seen to resist")
	equal(SimTentacles._choose(s, tower.pos, INF), null, "no tentacle wants it")


## Beyond its slots, and it merges with those.
func test_a_bottled_rune() -> void:
	var simulation: Simulation = _with_potion("bottled_rune", "kenaz")
	var s: SimState = simulation.state
	var tower: Tower = s.towers[0]
	tower.runes.assign(["isa", "isa", "thurisaz"])
	SimCommands.refresh_profiles(s)
	var pair: Array[String] = ShotProfile.bindrunes_of(s.content, ["isa", "isa", "thurisaz", "kenaz"] as Array[String])
	check(pair.size() > tower.profile.bindrunes.size(), "the test needs a fusion")
	equal(simulation.apply(POUR), "", "poured")
	equal([tower.profile.bindrunes, tower.runes.size()], [pair, 3], "merged, its slots untouched")
	s.potion = {"id": "bottled_rune", "rune": "isa"}
	tower.potion = {}
	equal(simulation.check(POUR), "rune_at_max" if s.content.runes["isa"]["levels"].size() == 2 else "", "no more than useful")


func test_a_potion_that_would_do_nothing_is_not_sold() -> void:
	var simulation: Simulation = _with_potion("heimdalls_eye")
	var tower: Tower = simulation.state.towers[0]
	tower.sunk = true
	equal(simulation.check(POUR), "potion_useless", "under water")
	tower.sunk = false
	tower.profile.nova = true
	equal(simulation.check(POUR), "potion_useless", "it already reaches everybody")


## Dragged from its place onto a tower, also during a wave; elsewhere it goes back.
func test_a_potion_on_screen() -> void:
	Content.has_next = true
	for size: Vector2i in [Vector2i(270, 480), Vector2i(270, 585)]:
		var view := SubViewport.new()
		view.size = size
		(Engine.get_main_loop() as SceneTree).root.add_child(view)
		var player := ScreenPlayer.new(view)
		var battle: Battle = player.battle
		battle.uncover()
		var s: SimState = battle.simulation.state
		s.gold = 50
		var cells: Array[Vector2i] = Placement.for_tower(battle.simulation, "spearman").free_cells()
		battle.play({"type": "build", "tower": "spearman", "cell": cells[0]})
		s.rafts.assign(["single", "duo", ""])
		s.potion = {"id": "bottled_rune", "rune": "isa"}
		player.play(0.3)
		check(player.tap_button("potions/bottled_rune") and player.has_text(tr("potion.bottled_rune.name")), "%s: explained" % size)
		battle.close_card()
		player.play(0.1)
		check(player.drag_card("potions/bottled_rune", cells[-1]), "%s: its card" % size)
		check(not s.potion.is_empty(), "%s: nothing happens on an empty cell" % size)
		player.play(0.5)
		battle.play({"type": "start_wave"})
		player.play(0.2)
		check(player.drag_card("potions/bottled_rune", cells[0]), "%s: its card again" % size)
		player.play(0.1)
		equal([s.towers[0].potion, s.potion], [{"id": "bottled_rune", "rune": "isa", "waves": 2}, {}], "%s: poured" % size)
		player.play(1.0)
		equal(battle._field.actors.potion_tint(s.towers[0]), Color.WHITE, "%s: whole" % size)
		s.towers[0].potion["waves"] = 1
		var seen: Array = []
		for i: int in 20:
			player.play(0.1)
			seen.append(battle._field.actors.potion_tint(s.towers[0]).a)
		check(seen.min() >= 0.5 and seen.min() < 0.8 and seen.count(1.0) >= 9, "%s: it fades and comes back in the last wave, %s" % [size, seen])
		view.free()
	Content.has_next = false
