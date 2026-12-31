extends SceneTree
## How much each rune and each elite moves the outcome (G-17, G-18). The QA bot plays
## the same seeds as they are, then with every rune found turned into the same one, then
## with every elite of the same kind but the usual runes.

const HELP := """Usage: godot --headless --path game --script res://tests/qa/rune_worth.gd -- [options]

  --level=ID  --difficulty=NAME  --seeds=N (default 40)
  --only=runes|elites
  --runes=ID,ID    Only these, also those that need a node (default those that need none).
  --set=PATH=JSON  Change one value of the data, repeatable, as in play.gd.

Choose a difficulty where the first row wins about half of the matches: near 0 or 100%
nothing can be compared."""
const StyleBot := preload("res://tests/qa/style_bot.gd")
const Together := preload("res://tests/qa/together.gd")
const LIMIT := 20 * 60 * SimState.TICK_RATE

var _content: Content
var _options: Dictionary = {"level": "fjord_01", "difficulty": "hard", "seeds": "40", "only": "", "runes": ""}
var _jobs: Array[Dictionary] = []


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
	var cases: Array[Array] = [["as it is", ""]]
	var runes: Array = Array(_options["runes"].split(",", false))
	if runes.is_empty():
		runes = Loadout.new().owned(_content, "rune")
	if not runes.all(func(rune: String) -> bool: return _content.runes.has(rune)):
		print(HELP)
		return 1
	for kind: String in ["runes", "elites"]:
		if _options["only"] in ["", kind]:
			for rune: String in runes:
				cases.append([kind, rune])
	for case: Array in cases:
		for match_seed: int in range(1, int(_options["seeds"]) + 1):
			_jobs.append({"kind": case[0], "rune": case[1], "seed": match_seed})
	Together.run(_play, _jobs.size())
	print("| Case | Wins | Vikings left, defeats included | Waves |\n|---|---|---|---|")
	for case: Array in cases:
		var played: Array = _jobs.filter(func(job: Dictionary) -> bool: return job["kind"] == case[0] and job["rune"] == case[1])
		print("| %s %s | %.0f%% | %.1f | %.1f |" % [case[0], case[1], 100.0 * _mean(played, "won"), _mean(played, "vikings"), _mean(played, "waves")])
	return 0


static func _mean(played: Array, key: String) -> float:
	return played.reduce(func(sum: float, job: Dictionary) -> float: return sum + job[key], 0.0) / played.size()


func _play(index: int) -> void:
	var job: Dictionary = _jobs[index]
	var game := Simulation.new(_content, _options["level"], job["seed"], {"difficulty": _options["difficulty"], "record_events": false})
	var usual: Array = game.state.planned_runes.duplicate()
	if job["kind"] == "elites":
		game.state.planned_runes.fill(job["rune"])
	var found: int = 0
	var bot: Bot = StyleBot.new()
	bot.rng.seed = job["seed"]
	bot.start(game)
	while not game.is_over() and game.state.tick < LIMIT:
		bot.act(game)
		var before: int = game.state.runes.size()
		game.step(10)
		for i: int in range(before, game.state.runes.size()):
			if job["kind"] == "runes":
				game.state.runes[i] = job["rune"]
			elif job["kind"] == "elites":
				game.state.runes[i] = usual[found]
			found += 1
	job["won"] = float(game.is_won())
	job["vikings"] = game.state.vikings.size()
	job["waves"] = game.state.waves_started
