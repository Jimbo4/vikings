extends TestCase
## Whole matches played by the QA bot. They check the match, not the balance.

const StyleBot := preload("res://tests/qa/style_bot.gd")
const LEVEL := "fjord_01"
const LIMIT := 20 * 60 * SimState.TICK_RATE
const STYLES: Array[Dictionary] = [{}, {"random": true}, {"call": "rush", "rafts": "random"}, {"rafts": "maze"}]


func _play(style: Dictionary, match_seed: int, level: String = LEVEL, options: Dictionary = {}) -> Simulation:
	var simulation := Simulation.new(content_with(), level, match_seed, options)
	var bot: Bot = StyleBot.new()
	bot.arguments = style
	bot.rng.seed = match_seed
	bot.start(simulation)
	while not simulation.is_over() and simulation.state.tick < LIMIT:
		bot.act(simulation)
		simulation.step(10)
	return simulation


## T-01, G-10: every style reaches an end, and the history gives the same match.
func test_matches_end_and_can_be_repeated() -> void:
	for style: Dictionary in STYLES:
		var played: Simulation = _play(style, 7)
		check(played.is_over(), "the match never ends with %s" % [style])
		equal(played.is_won(), not played.state.vikings.is_empty(), "outcome and vikings left with %s" % [style])
		var again: Simulation = Simulation.replay(content_with(), LEVEL, 7, played.history, played.state.tick)
		equal(again.state_hash(), played.state_hash(), "replay with %s" % [style])


## Moving ice, wider offers, a rune at the start and the towers of the tree.
func test_the_second_level_with_the_whole_tree() -> void:
	var content: Content = content_with()
	var loadout := Loadout.new()
	for id: String in content.yggdrasil:
		loadout.nodes[id] = content.yggdrasil[id]["costs"].size()
	loadout.hand.assign(["war_horn", "sacred_oak", "brazier", "menhir"])
	var options: Dictionary = {"loadout": loadout}
	var played: Simulation = _play({"main": "war_horn"}, 7, "fjord_02", options)
	check(played.is_over() and played.state.stats.towers_built.get("war_horn", 0) > 0, "the match ends, with the towers of the tree")
	check(not played.state.inscriptions["war_horn"].is_empty(), "runes on the main tower")
	var again: Simulation = Simulation.replay(content, "fjord_02", 7, played.history, played.state.tick, options)
	equal(again.state_hash(), played.state_hash(), "replay")


## G-04: gold is never negative and is always accounted for.
func test_gold_adds_up() -> void:
	for style: Dictionary in STYLES:
		var played: Simulation = _play(style, 11)
		var stats: SimStats = played.state.stats
		check(played.state.gold >= 0, "negative gold with %s" % [style])
		equal(played.state.gold, int(played.state.level["gold"]) + stats.gold_earned - stats.gold_spent, "gold with %s" % [style])


## G-18: two different runes each time, and the second offer always allows a
## named bindrune with the first rune taken.
func test_rune_offers() -> void:
	var content: Content = content_with()
	for match_seed: int in 1000:
		var offers: Array = Simulation.new(content, LEVEL, match_seed).state.planned_offers.values()
		for offer: Array in offers:
			check(offer.size() == 2 and offer[0] != offer[1], "seed %d: offer %s" % [match_seed, offer])
		for first: String in offers[0]:
			var possible: bool = offers[1].any(func(second: String) -> bool:
				return not ShotProfile.bindrunes_of(content, [first, second] as Array[String]).is_empty())
			check(possible, "seed %d: %s has no bindrune in %s" % [match_seed, first, offers[1]])
