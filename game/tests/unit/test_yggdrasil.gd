extends TestCase
## G-16: what every node does, and rubies that always come back.

const FILE := "user://test_tree.json"


func _simulation(data: Dictionary, level: String = TEST_LEVEL) -> Simulation:
	return Simulation.new(content_with(), level, 1, {"loadout": Loadout.from_data(data)})


func _with(node: String, grade: int = 1) -> Simulation:
	return _simulation({"nodes": {node: grade}})


func test_buying_and_taking_back() -> void:
	var content: Content = content_with()
	var progress := Progress.new()
	progress.rubies = 5
	var tree := WorldTree.new(progress)
	equal(tree.refusal(content, "harpoon"), WorldTree.COMING, "still to come")
	check(tree.buy(content, "nest_egg") and tree.buy(content, "nest_egg"), "two grades")
	equal([tree.available(content), tree.price(content, "nest_egg")], [2, -1], "one ruby, then two")
	equal(tree.refusal(content, "nest_egg"), WorldTree.COMPLETE, "no third grade")
	equal(tree.refusal(content, "big_clan"), WorldTree.POOR, "too expensive")
	check(not tree.buy(content, "big_clan") and tree.available(content) == 2, "a refusal costs nothing")
	tree.reset()
	equal([tree.available(content), progress.rubies], [5, 5], "everything back")


func test_whole_tree_costs_sixty() -> void:
	var content: Content = Content.load_default()
	var total: int = 0
	for id: String in content.yggdrasil:
		for price: int in content.yggdrasil[id]["costs"]:
			total += price
	equal(total, 60, "rubies")


func test_tree_is_saved_and_old_files_still_open() -> void:
	DirAccess.remove_absolute(FILE)
	var content: Content = content_with()
	var save: SaveGame = SaveGame.open(FILE)
	save.progress.rubies = 10
	save.tree.buy(content, "aim")
	save.tree.loadout.clan = "catapult"
	save.keep_match(_simulation({"nodes": {"aim": 1, "nest_egg": 2}}))
	var again: SaveGame = SaveGame.open(FILE)
	again.tree.repair(content)
	equal([again.tree.available(content), again.tree.loadout.clan], [8, "catapult"], "tree")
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
	check(not old.was_damaged and old.progress.rubies == 10 and old.open_match(content) != null, "a file from before the tree")
	DirAccess.remove_absolute(FILE)


func test_wrong_trees_are_repaired() -> void:
	var content: Content = content_with()
	var progress := Progress.new()
	progress.rubies = 6
	var tree := WorldTree.new(progress, Loadout.from_data({"nodes": {"aim": 7, "harpoon": 1, "ghost": 1, "nest_egg": "x", 3: 1}, "clan": 5, "hand": [1, "menhir"]}))
	tree.repair(content)
	equal(tree.loadout.nodes.keys(), ["aim"], "only what exists")
	equal([tree.available(content), tree.loadout.clan, tree.loadout.hand.size()], [2, "", 1], "grades and choices")
	progress.rubies = 3
	tree.repair(content)
	equal(tree.available(content), 3, "worth more than the rubies earned: it starts again")


func test_coins_first_tower_and_refund() -> void:
	equal(_with("nest_egg", 2).state.gold, 17, "nest egg")
	var simulation: Simulation = _with("foundations")
	equal(simulation.build_cost("lookout"), 3, "first tower")
	simulation.apply({"type": "build", "tower": "lookout", "cell": [3, 3]})
	equal(simulation.build_cost("lookout"), 6, "second tower")
	simulation.apply({"type": "undo"})
	equal([simulation.build_cost("lookout"), simulation.state.gold], [3, 15], "taken back")
	simulation = _with("master_axeman")
	simulation.apply({"type": "build", "tower": "lookout", "cell": [3, 3]})
	equal(simulation.sell_value(simulation.state.towers[0]), 5, "everything between waves")
	simulation.apply({"type": "start_wave"})
	equal(simulation.sell_value(simulation.state.towers[0]), 3, "the usual share during a wave")


func test_reach_and_clan() -> void:
	var simulation: Simulation = _simulation({"nodes": {"aim": 2, "big_clan": 1}, "clan": "catapult"})
	simulation.apply({"type": "build", "tower": "lookout", "cell": [3, 3]})
	check(is_equal_approx(simulation.state.towers[0].profile.attack_range, 2.75), "ten percent farther")
	equal([simulation.tower_limit("catapult"), simulation.tower_limit("lookout")], [4, 3], "only the chosen type")
	equal(_with("big_clan").tower_limit("lookout"), 4, "without a choice, the first")


func test_offers() -> void:
	var plain: Simulation = _simulation({})
	var wide: Simulation = _with("odins_eye")
	for wave: int in plain.state.planned_offers:
		var offer: Array = wide.state.planned_offers[wave]
		equal(offer.slice(0, 2), plain.state.planned_offers[wave], "the usual two")
		check(offer.size() == 3 and offer.count(offer[2]) == 1, "and another one")
	equal(plain.check({"type": "reroll"}), "no_offer", "nothing to change")
	var fickle: Simulation = _simulation({"nodes": {"second_thoughts": 1, "odins_eye": 1}})
	fickle.state.offers.append(["isa", "kenaz", "berkano"])
	equal(fickle.apply({"type": "reroll"}), "", "changed once")
	var after: Array = fickle.state.offers[0].duplicate()
	after.sort()
	check(after.size() == 3 and after != ["berkano", "isa", "kenaz"], "other runes: %s" % [after])
	equal(fickle.check({"type": "reroll"}), "no_reroll", "only once")
	var heir: Simulation = _simulation({"nodes": {"heritage": 1, "second_thoughts": 1}, "first_rune": "isa"})
	equal(heir.state.offers, [["isa"]] as Array[Array], "the chosen rune")
	equal(heir.check({"type": "reroll"}), "no_reroll", "it is not an offer to change")
	heir.apply({"type": "choose_rune", "choice": 0})
	equal(heir.apply({"type": "inscribe", "rune": "isa", "tower": "lookout"}), "", "inscribed before the first wave")


func test_rafts() -> void:
	equal(_with("carpenters_eye").state.rafts.size(), 4, "four shapes")
	equal(_simulation({}).check({"type": "remove_raft", "cell": [4, 4]}), "raft_fixed", "without the node")
	var simulation: Simulation = _with("njords_beard")
	simulation.state.rafts.assign(["trio", "single", "duo"])
	equal(simulation.check({"type": "remove_raft", "cell": [4, 4]}), "no_raft", "no raft")
	equal(simulation.apply({"type": "place_raft", "raft": 0, "cell": [3, 4], "rotation": 0}), "", "placed")
	simulation.apply({"type": "build", "tower": "lookout", "cell": [3, 4]})
	equal(simulation.check({"type": "remove_raft", "cell": [4, 4]}), "raft_in_use", "a tower on it")
	simulation.apply({"type": "sell", "cell": [3, 4]})
	var gold: int = simulation.state.gold
	equal([simulation.raft_refund(Vector2i(4, 4)), simulation.apply({"type": "remove_raft", "cell": [4, 4]})], [1, ""], "half of three")
	equal(simulation.state.gold, gold + 1, "gold")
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


func test_guardians_bring_the_chosen_hand() -> void:
	var hand: Array = ["menhir", "eagle_peak", "brazier", "catapult"]
	var simulation: Simulation = _simulation({"hand": hand}, "fjord_01")
	equal(simulation.guardian_of("menhir"), {"enemy": "smuggler", "wave": 2}, "the first one")
	equal(simulation.state.hand, ["lookout"] + hand, "towers of the match")
	equal(content_with().level("fjord_01", Difficulty.MEDIUM)["waves"][1]["guardian"]["unlocks"], "catapult", "the data stay as they are")
	for wrong: Array in [["menhir"], ["menhir", "menhir", "brazier", "catapult"], ["lookout", "eagle_peak", "brazier", "catapult"], ["ghost", "eagle_peak", "brazier", "catapult"]]:
		equal(_simulation({"hand": wrong}, "fjord_01").guardian_of("catapult")["wave"], 2, "wrong hand %s" % [wrong])
