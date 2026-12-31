extends TestCase
## G-16: what every node does, and how each one reveals the next.

const FILE := "user://test_tree.json"


func _simulation(data: Dictionary, level: String = TEST_LEVEL) -> Simulation:
	return Simulation.new(content_with(), level, 1, {"loadout": Loadout.from_data(data)})


func _with(node: String, grade: int = 1) -> Simulation:
	return _simulation({"nodes": {node: grade}})


func test_every_purchase_reveals_the_next_ones() -> void:
	var content: Content = content_with()
	var progress := Progress.new()
	progress.rubies = 10
	var tree := WorldTree.new(progress)
	equal(_known(tree, content), ["nest_egg"], "one point at the beginning")
	equal(tree.refusal(content, "foundations"), WorldTree.HIDDEN, "not revealed")
	check(not tree.buy(content, "foundations"), "so it cannot be bought")
	check(tree.buy(content, "nest_egg"), "the first grade")
	equal(_known(tree, content).size(), 7, "six more")
	check(tree.buy(content, "nest_egg"), "the second grade")
	equal([tree.available(content), tree.price(content, "nest_egg")], [4, -1], "two rubies, then four")
	equal(tree.refusal(content, "nest_egg"), WorldTree.COMPLETE, "no third grade")
	equal(tree.refusal(content, "war_horn"), WorldTree.POOR, "too expensive")
	check(not tree.buy(content, "war_horn") and tree.available(content) == 4, "a refusal costs nothing")


func test_every_node_can_be_reached() -> void:
	var content: Content = Content.load_default()
	var progress := Progress.new()
	progress.rubies = 200
	var tree := WorldTree.new(progress)
	for i: int in content.yggdrasil.size():
		for id: String in _known(tree, content):
			tree.buy(content, id)
	var missing: Array = content.yggdrasil.keys().filter(func(id: String) -> bool: return not tree.loadout.nodes.has(id))
	equal(missing, [], "nothing is left out")


func _known(tree: WorldTree, content: Content) -> Array:
	return content.yggdrasil.keys().filter(func(id: String) -> bool: return tree.is_known(content, id))


func test_tree_is_saved_and_old_files_still_open() -> void:
	DirAccess.remove_absolute(FILE)
	var content: Content = content_with()
	var save: SaveGame = SaveGame.open(FILE)
	save.progress.rubies = 20
	save.tree.buy(content, "nest_egg")
	save.tree.buy(content, "aim")
	save.tree.loadout.first_rune = "isa"
	save.keep_match(_simulation({"nodes": {"aim": 1, "nest_egg": 2}}))
	var again: SaveGame = SaveGame.open(FILE)
	again.tree.repair(content)
	equal([again.tree.available(content), again.tree.loadout.first_rune], [12, "isa"], "tree")
	equal(again.open_match(content).state.gold, 17, "the match keeps its own nodes")
	var outer: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var data: Dictionary = JSON.parse_string(outer["data"])
	data.erase("tree")
	data["match"] = SavedMatch.pack(_simulation({}))
	data["match"].erase("loadout")
	var text: String = JSON.stringify(data)
	var output := FileAccess.open(FILE, FileAccess.WRITE)
	output.store_string(JSON.stringify({"version": 1, "checksum": text.sha256_text(), "data": text}))
	output.close()
	var old: SaveGame = SaveGame.open(FILE)
	check(not old.was_damaged and old.progress.rubies == 20 and old.open_match(content) != null, "a file from before the tree")
	DirAccess.remove_absolute(FILE)


func test_wrong_trees_are_repaired() -> void:
	var content: Content = content_with()
	var progress := Progress.new()
	progress.rubies = 12
	var tree := WorldTree.new(progress, Loadout.from_data({"nodes": {"nest_egg": 1, "aim": 7, "ghost": 1, "laguz": "x", 3: 1}, "first_rune": 5}))
	tree.repair(content)
	equal(tree.loadout.nodes.keys(), ["nest_egg", "aim"], "only what exists")
	equal([tree.available(content), tree.loadout.first_rune], [4, ""], "grades and choices")
	progress.rubies = 3
	tree.repair(content)
	equal(tree.available(content), 3, "worth more than the rubies earned: it starts again")


func test_coins_first_tower_and_refund() -> void:
	equal(_with("nest_egg", 2).state.gold, 17, "nest egg")
	var simulation: Simulation = _with("foundations")
	equal(simulation.build_cost("spearman"), 3, "first tower")
	simulation.apply({"type": "build", "tower": "spearman", "cell": [3, 3]})
	equal(simulation.build_cost("spearman"), 5, "second tower")
	simulation.apply({"type": "undo"})
	equal([simulation.build_cost("spearman"), simulation.state.gold], [3, 15], "taken back")
	simulation = _with("master_axeman")
	simulation.apply({"type": "build", "tower": "spearman", "cell": [3, 3]})
	equal(simulation.sell_value(simulation.state.towers[0]), 4, "everything between waves")
	simulation.apply({"type": "start_wave"})
	equal(simulation.sell_value(simulation.state.towers[0]), 2, "the usual share during a wave")


func test_reach_and_clan() -> void:
	var simulation: Simulation = _simulation({"nodes": {"aim": 1, "big_clan": 1}})
	simulation.apply({"type": "build", "tower": "spearman", "cell": [3, 3]})
	check(is_equal_approx(simulation.state.towers[0].profile.attack_range, 2.5 * 1.05), "five percent farther")
	var grades: Array = simulation.state.content.towers["spearman"]["grades"]
	var tower: Tower = simulation.state.towers[0]
	for grade: int in range(1, grades.size()):
		tower.grade = grade
		equal(simulation.upgrade_cost(tower), int(grades[grade]["cost"]) - (3 if grade == grades.size() - 1 else 0), "from grade %d: only the last one costs less" % grade)


func test_runes_of_the_elites() -> void:
	equal(_simulation({}).check({"type": "reroll"}), "no_reroll", "without the node")
	var always: Content = content_with(ELITES_ALWAYS)
	for match_seed: int in 30:
		var fickle := Simulation.new(always, TEST_LEVEL, match_seed, {"loadout": Loadout.from_data({"nodes": {"second_thoughts": 1}})})
		var before: Array[String] = fickle.state.planned_runes.duplicate()
		equal(fickle.apply({"type": "reroll"}), "", "changed once")
		check(not before.slice(0, 3).has(fickle.next_rune()), "%s instead of %s" % [fickle.next_rune(), before])
		equal(fickle.state.planned_runes.slice(1), before.slice(1), "only the next one")
		equal(fickle.check({"type": "reroll"}), "no_reroll", "only once")
	equal(_with("second_thoughts").check({"type": "reroll"}), "no_reroll", "no elite in the next wave")
	var wise := Simulation.new(always, TEST_LEVEL, 1, {"loadout": Loadout.from_data({"nodes": {"odins_eye": 1}})})
	SimRunes.fall(wise.state, 0, Vector2.ZERO)
	var offer: Array = wise.state.offers[0]
	check(offer.size() == 2 and offer[0] == wise.next_rune() and offer[1] != offer[0], "one of two: %s" % [offer])
	check(wise.state.runes.is_empty(), "nothing before the choice")
	equal(wise.apply({"type": "choose_rune", "choice": 1}), "", "chosen")
	equal(wise.state.runes, [offer[1]] as Array[String], "the bag")
	var heir: Simulation = _simulation({"nodes": {"heritage": 1}, "first_rune": "isa"})
	check(heir.state.runes.is_empty(), "nothing at the start")
	for wave: int in [4, 5, 6]:
		heir.take_events()
		heir.state.waves_started = wave
		SimRunes.wave_over(heir.state)
		equal(heir.state.runes, (["isa"] if wave >= 5 else []) as Array[String], "after wave %d" % wave)
		equal(count_events(heir.take_events(), "rune_found", {"rune": "isa"}), int(wave == 5), "news of wave %d" % wave)


func test_rafts() -> void:
	equal(_with("carpenters_eye").state.rafts.size(), 4, "four shapes")
	equal(_simulation({}).check({"type": "remove_raft", "cell": [4, 4]}), "raft_fixed", "without the node")
	var simulation: Simulation = _with("njords_beard")
	simulation.state.rafts.assign(["trio", "single", "duo"])
	Laboratory.add_tower(simulation, "archer", Vector2i(1, 1))
	equal(simulation.check({"type": "remove_raft", "cell": [4, 4]}), "no_raft", "no raft")
	equal(simulation.apply({"type": "place_raft", "raft": 0, "cell": [3, 4], "rotation": 0}), "", "placed")
	simulation.apply({"type": "build", "tower": "spearman", "cell": [3, 4]})
	equal(simulation.check({"type": "remove_raft", "cell": [4, 4]}), "raft_in_use", "a tower on it")
	simulation.apply({"type": "sell", "cell": [3, 4]})
	var gold: int = simulation.state.gold
	equal([simulation.raft_refund(Vector2i(4, 4)), simulation.apply({"type": "remove_raft", "cell": [4, 4]})], [2, ""], "half of four")
	equal(simulation.state.gold, gold + 2, "gold")
	check(simulation.state.grid.is_open_water(SimGrid.index(Vector2i(3, 4))), "water again")


func test_farewell_and_restless_waters() -> void:
	var lab: Simulation = _with("last_farewell")
	lab.state.grid = SimGrid.new(Laboratory.OPEN_SEA)
	lab.state.phase = SimState.PHASE_LAB
	var near: Enemy = Laboratory.add_enemy(lab, "shield_ship", Vector2(4.5, 10.5), {"speed": 0.0, "hp": 100.0})
	var far: Enemy = Laboratory.add_enemy(lab, "shield_ship", Vector2(4.5, 6.5), {"speed": 0.0, "hp": 100.0})
	Laboratory.add_enemy(lab, "skiff", Vector2(4.5, 11.4))
	lab.step(10)
	equal([lab.state.vikings.size(), near.hp], [9, 100.0], "still in the air")
	lab.step(20)
	equal([near.hp, far.hp], [75.0, 100.0], "only who is close")
	for node: String in ["", "restless_waters"]:
		var sea: Simulation = _simulation({"nodes": {node: 1}})
		SimZones.add(sea.state, "burning", SimGrid.index(Vector2i(4, 4)), ShotProfile.build(sea.state.content, "brazier", 1, []))
		equal(sea.state.zones[0].ticks_left, 50 if node == "" else 75, "burning sea")


func test_rubies_come_back_when_the_nodes_change() -> void:
	DirAccess.remove_absolute(FILE)
	var content: Content = content_with()
	var save: SaveGame = _from_season(2, 10, {"nest_egg": 1, "aim": 1})
	equal([save.tree.available(content), save.tree.loadout.nodes.size()], [10, 0], "all of them")
	DirAccess.remove_absolute(FILE)


## The prices have doubled (D-067), and before that aim had two grades of 2 rubies: nobody
## loses a node or a ruby still to spend, however many times the file is opened.
func test_trees_of_the_seasons_before() -> void:
	var content: Content = Content.load_default()
	var whole: Dictionary = {}
	for id: String in content.yggdrasil:
		whole[id] = content.yggdrasil[id]["costs"].size()
	# Season, rubies earned, nodes, rubies left.
	var cases: Array[Array] = [
		[3, 5, {"nest_egg": 1, "aim": 2}, 0], [3, 3, {"nest_egg": 1, "aim": 1}, 0], [3, 9, {"nest_egg": 1, "aim": 1, "laguz": 1}, 2],
		[4, 3, {"nest_egg": 2}, 0], [4, 9, {"nest_egg": 1, "aim": 1, "laguz": 1}, 1], [4, 80, whole, 5], [4, 7, {}, 7],
	]
	for case: Array in cases:
		var save: SaveGame = _from_season(case[0], case[1], case[2])
		for opening: int in 3:
			save.tree.repair(content)
			check(save.tree.loadout.nodes.has_all(case[2].keys()) and save.tree.loadout.nodes.size() == case[2].size(), "%s: every node, opening %d" % [case, opening])
			equal(save.tree.available(content), case[3], "%s: rubies left, opening %d" % [case, opening])
			# The second time without having written the first.
			if opening > 0:
				save.write()
			save = SaveGame.open(FILE)
	DirAccess.remove_absolute(FILE)


## Nodes that were never paid give nothing back.
func test_a_wrong_tree_of_the_season_before_earns_nothing() -> void:
	var content: Content = Content.load_default()
	var save: SaveGame = _from_season(4, 3, {"ragnarok": 1, "laguz": 1})
	save.tree.repair(content)
	equal([save.tree.available(content), save.tree.loadout.nodes.size()], [3, 0], "it starts again")
	DirAccess.remove_absolute(FILE)


## A file written by a version of the game with another tree.
func _from_season(season: int, rubies: int, nodes: Dictionary) -> SaveGame:
	DirAccess.remove_absolute(FILE)
	var save: SaveGame = SaveGame.open(FILE)
	save.progress.rubies = rubies
	save.tree.loadout.nodes.assign(nodes)
	save.write()
	var before: String = JSON.parse_string(FileAccess.get_file_as_string(FILE))["data"]
	var text: String = before.replace('"tree_season":%d' % SaveGame.TREE_SEASON, '"tree_season":%d' % season)
	check(text != before, "the example changes the season")
	var output := FileAccess.open(FILE, FileAccess.WRITE)
	output.store_string(JSON.stringify({"version": 1, "checksum": text.sha256_text(), "data": text}))
	output.close()
	return SaveGame.open(FILE)


func test_idol_totem_and_rich_prey() -> void:
	var plain: Simulation = _simulation({})
	var lit: Simulation = _simulation({"nodes": {"heavy_gaze": 1, "extra_spark": 1, "rich_prey": 1}})
	var values: Array = [plain, lit].map(func(simulation: Simulation) -> Array:
		var idol: Tower = Laboratory.add_tower(simulation, "stone_idol", Vector2i(3, 3))
		var totem: Tower = Laboratory.add_tower(simulation, "storm_totem", Vector2i(4, 2))
		var gold: int = simulation.state.gold
		var enemy: Enemy = Laboratory.add_enemy(simulation, "skiff", Vector2(4.5, 4.5))
		enemy.wave = 0
		enemy.elite = "uruz"
		enemy.hp = 0.0
		SimElites.gone(simulation.state, enemy)
		return [idol.profile.slow, totem.profile.chain_jumps, simulation.state.gold - gold])
	check(values[1][0] > values[0][0], "slower: %s" % [values])
	equal([values[1][1] - values[0][1], values[1][2] - values[0][2]], [1, 1], "a jump and a coin")


func test_a_rune_goes_back_between_waves() -> void:
	var command: Dictionary = {"type": "take_rune", "cell": Vector2i(3, 3), "slot": 0}
	for data: Dictionary in [{}, {"nodes": {"wandering_rune": 1}}]:
		var simulation: Simulation = _simulation(data)
		simulation.apply({"type": "build", "tower": "spearman", "cell": [3, 3]})
		simulation.state.runes.assign(["isa"])
		simulation.apply({"type": "inscribe", "rune": "isa", "cell": [3, 3]})
		if data.is_empty():
			equal(simulation.apply(command), "rune_stays", "without the node")
			continue
		equal(simulation.apply(command), "", "taken")
		equal([simulation.state.runes, simulation.state.towers[0].runes], [["isa"], []], "in the bag")
		simulation.apply({"type": "inscribe", "rune": "isa", "cell": [3, 3]})
		equal(simulation.apply(command), "rune_stays", "once")
		simulation.apply({"type": "start_wave"})
		equal(simulation.apply(command), "rune_stays", "not during a wave")
