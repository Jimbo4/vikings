extends TestCase
## Whole matches played by the QA bot. They check the match, not the balance.

const StyleBot := preload("res://tests/qa/style_bot.gd")
const TowerValue := preload("res://tests/qa/tower_value.gd")
const Together := preload("res://tests/qa/together.gd")
const LEVEL := "fjord_01"
const LIMIT := 20 * 60 * SimState.TICK_RATE
const STYLES: Array[Dictionary] = [{}, {"random": true}, {"rafts": "random"}, {"rafts": "maze"}]


## The same content serves every match: a simulation never changes it.
func _play(content: Content, style: Dictionary, match_seed: int, level: String = LEVEL, options: Dictionary = {}) -> Simulation:
	var simulation := Simulation.new(content, level, match_seed, options)
	var bot: Bot = StyleBot.new()
	bot.arguments = style
	bot.rng.seed = match_seed
	bot.start(simulation)
	while not simulation.is_over() and simulation.state.tick < LIMIT:
		bot.act(simulation)
		simulation.step(10)
	return simulation


## One match for each {"style", "seed"}, all together.
func _play_all(matches: Array[Dictionary]) -> Array[Simulation]:
	var content: Content = content_with()
	var played: Array[Simulation] = []
	played.resize(matches.size())
	var play: Callable = func(i: int) -> void: played[i] = _play(content, matches[i]["style"], matches[i]["seed"])
	Together.run(play, matches.size())
	return played


func _each_style(match_seed: int) -> Array[Simulation]:
	var matches: Array[Dictionary] = []
	for style: Dictionary in STYLES:
		matches.append({"style": style, "seed": match_seed})
	return _play_all(matches)


## T-01, G-10: every style reaches an end, and the history gives the same match.
func test_matches_end_and_can_be_repeated() -> void:
	var matches: Array[Simulation] = _each_style(7)
	for i: int in STYLES.size():
		var style: Dictionary = STYLES[i]
		var played: Simulation = matches[i]
		check(played.is_over(), "the match never ends with %s" % [style])
		equal(played.is_won(), not played.state.vikings.is_empty(), "outcome and vikings left with %s" % [style])
		var again: Simulation = Simulation.replay(content_with(), LEVEL, 7, played.history, played.state.tick)
		equal(again.state_hash(), played.state_hash(), "replay with %s" % [style])


## Another map, wider offers, a rune at the start and the towers of the tree.
func test_the_second_level_with_the_whole_tree() -> void:
	var content: Content = content_with()
	var loadout := Loadout.new()
	for id: String in content.yggdrasil:
		loadout.nodes[id] = content.yggdrasil[id]["costs"].size()
	var options: Dictionary = {"loadout": loadout}
	var match_seed: int = 1
	while Simulation.new(content, "fjord_02", match_seed, options).state.hand.find("war_horn") != 2:
		match_seed += 1
	var played: Simulation = _play(content, {"main": "war_horn"}, match_seed, "fjord_02", options)
	check(played.is_over() and played.state.stats.towers_built.get("war_horn", 0) > 0, "the match ends, with the towers of the tree")
	check(played.state.towers.any(func(tower: Tower) -> bool: return tower.type == "war_horn" and not tower.runes.is_empty()), "runes on the main tower")
	var again: Simulation = Simulation.replay(content, "fjord_02", match_seed, played.history, played.state.tick, options)
	equal(again.state_hash(), played.state_hash(), "replay")


## D-048: who plays without bindrunes never makes one, who only builds never upgrades.
func test_styles_keep_their_promise() -> void:
	var matches: Array[Dictionary] = [{"style": {"fusions": "avoid"}, "seed": 3}, {"style": {"upgrades": false}, "seed": 3}]
	# Some matches never offer two runes that go together: three of them are enough.
	for match_seed: int in [4, 5, 6]:
		matches.append({"style": {}, "seed": match_seed})
	var played: Array[Simulation] = _play_all(matches)
	var plain: Simulation = played[0]
	check(plain.state.towers.any(func(tower: Tower) -> bool: return not tower.runes.is_empty()), "runes without bindrunes")
	equal(plain.state.known_bindrunes, [] as Array[String], "bindrunes of who avoids them")
	check(played.slice(2).any(func(expert: Simulation) -> bool: return not expert.state.known_bindrunes.is_empty()), "who looks for bindrunes finds one")
	check(played[1].state.towers.all(func(tower: Tower) -> bool: return tower.grade == 1), "no upgrades")


## D-056: the bot prepares for the phoenix when the game announces it, not before, and more
## when a viking is missing.
func test_the_visitor_counts_only_once_announced() -> void:
	var wave: Dictionary = {"bonus": 0, "groups": [{"enemy": "skiff", "count": 1, "interval": 1.0}]}
	var visitor: Dictionary = {"enemy": "phoenix", "chance": 1.0, "first_wave": 2, "last_wave": 2}
	var content: Content = content_with({"levels.test": LEVEL_DATA.merged({"waves": [wave, wave, wave], "visitor": visitor}, true)})
	var simulation := Simulation.new(content, TEST_LEVEL, 1)
	var value := TowerValue.new(simulation, {})
	var weights: Callable = func() -> Array: return value._threats().filter(func(threat: Dictionary) -> bool:
		return threat["data"]["crosses"]).map(func(threat: Dictionary) -> float: return threat["weight"])
	simulation.state.waves_started = 0
	equal(weights.call(), [], "a wave before")
	simulation.state.waves_started = 1
	equal(weights.call(), [TowerValue.GOLD_GIFT], "nobody is missing")
	simulation.state.vikings.pop_back()
	equal(weights.call(), [1.0], "one could come back")
	simulation.state.unlocked.assign(["archer", "catapult"])
	simulation.state.hand.assign(["archer", "catapult"])
	var strength: Callable = func(type: String) -> float:
		var threats: Array[Dictionary] = value._threats()
		return value._score([value._new_tower(type, value._free_cells()[0])] as Array[Dictionary], threats)
	var with_it: float = strength.call("archer")
	simulation.state.visitor_wave = -1
	check(with_it > strength.call("archer"), "it makes a tower for fliers worth more")


## G-04: gold is never negative and is always accounted for.
func test_gold_adds_up() -> void:
	var matches: Array[Simulation] = _each_style(11)
	for i: int in STYLES.size():
		var style: Dictionary = STYLES[i]
		var played: Simulation = matches[i]
		var stats: SimStats = played.state.stats
		check(played.state.gold >= 0, "negative gold with %s" % [style])
		equal(played.state.gold, int(played.state.level["gold"]) + stats.gold_earned - stats.gold_spent, "gold with %s" % [style])
