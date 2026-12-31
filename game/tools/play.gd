extends SceneTree
## Plays matches with a bot, without graphics, and prints one JSON line each.

const HELP := """Usage: godot --headless --path game --script res://tools/play.gd -- [options]

  --bot=PATH         Bot script (default res://tools/example_bot.gd). Absolute
                     paths outside the project also work.
  --bot-args=JSON    Object given to the bot as `arguments`.
  --level=ID         Level (default fjord_01).
  --difficulty=ID    easy, medium or hard (default medium).
  --loadout=JSON     Nodes of Yggdrasil and choices, for example
                     {"nodes":{"aim":2,"heritage":1},"first_rune":"isa"}, or "all"
                     for the whole tree (default empty). See src/sim/loadout.gd.
  --seeds=A-B        Seeds to play (default 1-10).
  --data=DIR         Alternative data folder (default res://data).
  --set=PATH=JSON    Change one value of the data, repeatable. PATH is the file
                     and the keys, for example towers.spearman.grades.0.damage=9
  --next             With what is still to come out: see data/next.json.
  --out=FILE         Write the lines to a file instead of standard output.
  --history          Add the moves to each line, so the match can be replayed.
  --max-minutes=N    Give up on longer matches (default 20 minutes of play).

Matches run in parallel on all cores. Exit code: 0 done, 1 wrong usage or data."""

const ACT_EVERY_TICKS := 10

var _content: Content
var _bot_script: Script
var _bot_arguments: Dictionary = {}
var _loadout: Loadout
var _options: Dictionary = {
	"bot": "res://tools/example_bot.gd", "bot-args": "{}", "level": "fjord_01", "difficulty": Difficulty.MEDIUM, "loadout": "{}", "seeds": "1-10",
	"data": Content.DATA_DIR, "out": "", "max-minutes": "20",
}
var _overrides: PackedStringArray = []
var _first_seed: int
var _results: Array[String] = []


func _initialize() -> void:
	quit(_run())


func _run() -> int:
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--help":
			print(HELP)
			return 0
		var parts: PackedStringArray = argument.trim_prefix("--").split("=", true, 1)
		if argument == "--next":
			continue
		if argument == "--history":
			_options["history"] = "yes"
		elif parts[0] == "set" and parts.size() == 2:
			_overrides.append(parts[1])
		elif parts.size() == 2 and _options.has(parts[0]):
			_options[parts[0]] = parts[1]
		else:
			return _fail("Unknown option: %s\n\n%s" % [argument, HELP])
	_content = _load_content()
	if not _content.is_valid():
		return _fail("Invalid data:\n  " + "\n  ".join(_content.errors))
	if not _content.levels.has(_options["level"]):
		return _fail("Unknown level: %s" % _options["level"])
	if not Difficulty.ALL.has(_options["difficulty"]):
		return _fail("--difficulty must be one of: %s" % ", ".join(Difficulty.ALL))
	var nodes: Variant = {"nodes": _whole_tree()} if _options["loadout"] == "all" else JSON.parse_string(_options["loadout"])
	if not nodes is Dictionary:
		return _fail("--loadout must be a JSON object or \"all\"")
	_loadout = Loadout.from_data(nodes)
	var parsed: Variant = JSON.parse_string(_options["bot-args"])
	if not parsed is Dictionary:
		return _fail("--bot-args must be a JSON object")
	_bot_arguments = parsed
	_bot_script = load(_options["bot"])
	if _bot_script == null or not _bot_script.can_instantiate():
		return _fail("Cannot load the bot: %s" % _options["bot"])
	var seeds: PackedStringArray = _options["seeds"].split("-")
	if seeds.size() > 2 or not seeds[0].is_valid_int() or not seeds[-1].is_valid_int() or int(seeds[-1]) < int(seeds[0]):
		return _fail("--seeds must look like 1-100")
	_first_seed = int(seeds[0])
	_results.resize(int(seeds[-1]) - _first_seed + 1)
	# GDScript prepares some operations the first time that they run, and threads that get
	# there together crash Godot 4.8: the first match runs alone.
	_play(0)
	if _results.size() > 1:
		var group: int = WorkerThreadPool.add_group_task(func(i: int) -> void: _play(i + 1), _results.size() - 1)
		WorkerThreadPool.wait_for_group_task_completion(group)
	return _write()


func _whole_tree() -> Dictionary:
	var nodes: Dictionary = {}
	for id: String in _content.yggdrasil:
		nodes[id] = _content.yggdrasil[id]["costs"].size()
	return nodes


func _load_content() -> Content:
	var content := Content.new()
	var raw: Dictionary = Content.read_raw(_options["data"], content.errors)
	if not content.is_valid():
		return content
	for override: String in _overrides:
		var parts: PackedStringArray = override.split("=", true, 1)
		var json := JSON.new()
		if parts.size() != 2 or json.parse(parts[1]) != OK or not Content.set_raw(raw, parts[0], json.data):
			content.errors.append("--set: cannot apply \"%s\"" % override)
			return content
	return Content.build(raw)


func _play(index: int) -> void:
	var match_seed: int = _first_seed + index
	var simulation := Simulation.new(_content, _options["level"], match_seed, {"record_events": false, "difficulty": _options["difficulty"], "loadout": _loadout})
	var bot: Bot = _bot_script.new()
	bot.arguments = _bot_arguments.duplicate(true)
	bot.rng.seed = match_seed
	bot.start(simulation)
	var limit: int = int(float(_options["max-minutes"]) * 60.0 * SimState.TICK_RATE)
	while not simulation.is_over() and simulation.state.tick < limit:
		bot.act(simulation)
		simulation.step(ACT_EVERY_TICKS)
	var result: Dictionary = simulation.summary()
	result["state_hash"] = str(simulation.state_hash())
	if _options.has("history"):
		result["history"] = simulation.history
	_results[index] = JSON.stringify(result)


func _write() -> int:
	if _options["out"] == "":
		print("\n".join(_results))
		return 0
	var file := FileAccess.open(_options["out"], FileAccess.WRITE)
	if file == null:
		return _fail("Cannot write %s: %s" % [_options["out"], error_string(FileAccess.get_open_error())])
	file.store_string("\n".join(_results) + "\n")
	return 0


func _fail(message: String) -> int:
	printerr(message)
	return 1
