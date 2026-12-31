extends SceneTree
## Players who start from nothing: each one plays, is paid by the real rules, lights nodes
## of Yggdrasil and goes on until every level is won at every difficulty. It tells
## with how many rubies one gets to each difficulty, and which waves are lost there.

const HELP := """Usage: godot --headless --path game --script res://tests/qa/career.gd -- [options]

  --players=N      Careers to play (default 12).
  --route=NAME     "levels" wins every level at a difficulty before the next one,
                   "depth" every difficulty of a level before the next level.
  --buys=NAME      "strong" lights the nodes that help most, "random" any that can be paid.
  --bot=PATH       Script of the player (default the example bot, an inexperienced one).
  --bot-args=JSON  Its arguments.
  --tries=N        Matches lost in a row at the same stage before giving up (default 6).
  --first-seed=N   (default 1)
  --until=NAME     Last difficulty to play (default hard).
  --set=PATH=JSON  Change one value of the data, repeatable, as in play.gd."""
const Together := preload("res://tests/qa/together.gd")
const STRONG: Array[String] = ["nest_egg", "foundations", "aim", "hard_hitting", "nest_egg", "laguz", "second_thoughts", "heritage", "rich_prey", "war_horn", "harpoon", "sacred_oak"]
const LIMIT := 30 * 60 * SimState.TICK_RATE
const ACT_EVERY_TICKS := 10

var _content: Content
var _options: Dictionary = {"players": "12", "route": "levels", "buys": "strong", "bot": "res://tools/example_bot.gd", "bot-args": "{}", "tries": "6", "first-seed": "1", "until": "hard"}
var _bot_script: GDScript
## For each player its matches, in order.
var _careers: Array[Array] = []


func _initialize() -> void:
	quit(_run())


func _run() -> int:
	var errors: PackedStringArray = []
	var raw: Dictionary = Content.read_raw(Content.DATA_DIR, errors)
	for argument: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=", true, 1)
		if parts.size() == 2 and _options.has(parts[0]):
			_options[parts[0]] = parts[1]
			continue
		var change: PackedStringArray = parts[1].split("=", true, 1) if parts.size() == 2 and parts[0] == "set" else PackedStringArray()
		if change.size() != 2 or not Content.set_raw(raw, change[0], JSON.parse_string(change[1])):
			print(HELP)
			return 0 if argument == "--help" else 1
	_content = Content.build(raw)
	if not _content.is_valid():
		printerr("\n".join(_content.errors))
		return 1
	_bot_script = load(_options["bot"])
	_careers.resize(int(_options["players"]))
	# One match for each level is enough to reach the code that threads must not prepare together.
	for level: String in _content.voyage:
		_play([level, Difficulty.MEDIUM], 1, Loadout.new())
	Together.run(_live, _careers.size(), [])
	_print_table()
	return 0


func _stages() -> Array[Array]:
	var stages: Array[Array] = []
	var difficulties: Array = Difficulty.ALL.slice(0, Difficulty.ALL.find(_options["until"]) + 1)
	if _options["route"] == "depth":
		for level: String in _content.voyage:
			for difficulty: String in difficulties:
				stages.append([level, difficulty])
	else:
		for difficulty: String in difficulties:
			for level: String in _content.voyage:
				stages.append([level, difficulty])
	return stages


func _live(player: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_options["first-seed"]) * 1000 + player
	var progress := Progress.new()
	var tree := WorldTree.new(progress)
	var matches: Array = []
	for stage: Array in _stages():
		for attempt: int in int(_options["tries"]):
			_spend(tree, rng)
			var played: Dictionary = _play(stage, rng.randi_range(1, 1000000), tree.loadout)
			played["stage"] = "%s %s" % stage
			played["attempt"] = attempt
			played["had"] = progress.rubies
			played["awards"] = progress.finish(played["game"])
			played["earned"] = progress.rubies - played["had"]
			played.erase("game")
			matches.append(played)
			if played["won"]:
				break
		if not matches[-1]["won"]:
			break
	_careers[player] = matches


func _spend(tree: WorldTree, rng: RandomNumberGenerator) -> void:
	while true:
		var open: Array = _content.yggdrasil.keys().filter(func(id: String) -> bool: return tree.refusal(_content, id) == WorldTree.OK)
		if _options["buys"] == "strong":
			# Whoever has a plan saves for the next node of it.
			var wanted: Array[String] = STRONG.filter(func(id: String) -> bool: return tree.price(_content, id) >= 0 and tree.is_known(_content, id))
			if not wanted.is_empty():
				open = open.filter(func(id: String) -> bool: return id == wanted[0])
		if open.is_empty():
			return
		tree.buy(_content, open[rng.randi_range(0, open.size() - 1)])


func _play(stage: Array, match_seed: int, loadout: Loadout) -> Dictionary:
	var game := Simulation.new(_content, stage[0], match_seed, {"record_events": false, "difficulty": stage[1], "loadout": loadout})
	var bot: Bot = _bot_script.new()
	bot.arguments = JSON.parse_string(_options["bot-args"])
	bot.rng.seed = match_seed
	bot.start(game)
	while not game.is_over() and game.state.tick < LIMIT:
		bot.act(game)
		game.step(ACT_EVERY_TICKS)
	return {"game": game, "won": game.is_won(), "wave": game.state.waves_started, "minutes": game.state.tick / 60.0 / SimState.TICK_RATE,
		"coins": maxi(game.state.gold - game.state.resold, 0), "vikings": game.state.vikings.size()}


func _print_table() -> void:
	print("| Stage | Players | Rubies had at first | Won at first | Won in all | Matches | Rubies for a victory, a defeat | Coins left | Minutes | Waves lost |\n|---|---|---|---|---|---|---|---|---|---|")
	for stage: Array in _stages():
		var played: Array = []
		for matches: Array in _careers:
			played.append_array(matches.filter(func(one: Dictionary) -> bool: return one["stage"] == "%s %s" % stage))
		var first: Array = played.filter(func(one: Dictionary) -> bool: return one["attempt"] == 0)
		if first.is_empty():
			continue
		var had: Array = first.map(func(one: Dictionary) -> int: return one["had"])
		var won: Array = played.filter(func(one: Dictionary) -> bool: return one["won"])
		var lost: Array = played.filter(func(one: Dictionary) -> bool: return not one["won"])
		var waves: Array = lost.map(func(one: Dictionary) -> int: return one["wave"])
		waves.sort()
		print("| %s %s | %d | %.0f (%d-%d) | %.0f%% | %.0f%% | %d | %.1f, %.1f | %.0f | %.1f | %s |" % [stage[0], stage[1], first.size(), _mean(first, "had"), had.min(), had.max(),
			100.0 * _mean(first, "won"), 100.0 * _mean(played, "won"), played.size(), _mean(won, "earned"), _mean(lost, "earned"), _mean(won, "coins"), _mean(played, "minutes"), " ".join(waves.map(str))])
	var whole: Array = _careers.filter(func(matches: Array) -> bool: return matches[-1]["won"])
	print("\nCareers completed: %d of %d. Rubies at the end: %.0f. Matches: %.1f. The whole tree costs %d." % [whole.size(), _careers.size(),
		_careers.reduce(func(sum: float, matches: Array) -> float: return sum + matches[-1]["had"] + matches[-1]["earned"], 0.0) / _careers.size(),
		_careers.reduce(func(sum: float, matches: Array) -> float: return sum + matches.size(), 0.0) / _careers.size(),
		_content.yggdrasil.values().reduce(func(sum: int, node: Dictionary) -> int: return sum + int(node["costs"].reduce(func(a: int, b: int) -> int: return a + int(b), 0)), 0)])


static func _mean(played: Array, key: String) -> float:
	return played.reduce(func(sum: float, one: Dictionary) -> float: return sum + float(one[key]), 0.0) / maxi(played.size(), 1)
