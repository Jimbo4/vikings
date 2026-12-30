extends TestCase
## T-05 and G-12 against chance: whole matches closed and opened again many times,
## and files altered at random. The unit tests cover the known cases one by one.

const LEVEL := "fjord_01"
const FILE := "user://test_save_chaos.json"
const LIMIT := 15 * 60 * SimState.TICK_RATE
const CLOSINGS := 4
const ALTERED := 200
const JUNK: Array = [null, true, -1, 0, 3, 1.5, 1.0e300, "", "spearman", "build", [], {}, [1, 2], {"type": "sell"}, [[9, 99], -4]]


## Every closing restores the match from the file; the moves that follow lead to the
## same end as without closing.
func test_closing_never_changes_a_match() -> void:
	var content: Content = content_with()
	for difficulty: String in Difficulty.ALL:
		var whole: Simulation = _played(content, difficulty, 5)
		var moves: Array = JSON.parse_string(JSON.stringify(whole.history))
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		var closings: Array = range(CLOSINGS).map(func(_i: int) -> int: return rng.randi_range(1, whole.state.tick - 1))
		closings.sort()
		var game := Simulation.new(content, LEVEL, 5, {"difficulty": difficulty})
		var next: int = 0
		for goal: int in closings + [whole.state.tick]:
			while next < moves.size() and moves[next]["tick"] <= goal:
				game.step(int(moves[next]["tick"]) - game.state.tick)
				equal(game.apply(moves[next]["command"]), "", "%s: move %d after a closing" % [difficulty, next])
				next += 1
			game.step(goal - game.state.tick)
			if goal < whole.state.tick:
				SaveGame.open(FILE).keep_match(game)
				game = SaveGame.open(FILE).open_match(content)
				check(game != null, "%s: the match at tick %d opens" % [difficulty, goal])
				if game == null:
					return
		equal(game.state_hash(), whole.state_hash(), "%s: the end of the match" % difficulty)
	_clean()


## The checksum is right, so only the checks on each value protect the game.
func test_altered_values_never_block() -> void:
	var content: Content = content_with()
	var save: SaveGame = SaveGame.open(FILE)
	save.progress.rubies = 12
	save.keep_match(_played(content, Difficulty.HARD, 3, 60 * SimState.TICK_RATE))
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i: int in ALTERED:
		var data: Dictionary = JSON.parse_string(good["data"])
		_alter(data, rng)
		var text: String = JSON.stringify(data)
		_write(JSON.stringify({"version": 1, "checksum": text.sha256_text(), "data": text}).to_utf8_buffer())
		var opened: SaveGame = SaveGame.open(FILE)
		check(not opened.was_damaged and opened.progress.rubies in range(Progress.MAX_RUBIES + 1), "file %d: %s" % [i, text.left(200)])
		var game: Simulation = opened.open_match(content)
		check(game == null or not game.is_over(), "file %d: a match already over" % i)
	_clean()


func test_noise_never_passes_for_a_file() -> void:
	var content: Content = content_with()
	SaveGame.open(FILE).finish_match(_played(content, Difficulty.EASY, 5))
	var good: PackedByteArray = FileAccess.get_file_as_bytes(FILE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for i: int in ALTERED:
		var bytes: PackedByteArray = good.duplicate()
		if i % 2 == 0:
			bytes = bytes.slice(0, rng.randi_range(0, good.size() - 1))
		else:
			var place: int = rng.randi_range(0, good.size() - 1)
			# Still ASCII, otherwise the engine complains about the text.
			bytes[place] = (bytes[place] + rng.randi_range(1, 127)) % 128
		_write(bytes)
		var opened: SaveGame = SaveGame.open(FILE)
		check(opened.was_damaged and opened.progress.rubies == 0, "file %d was trusted" % i)
	_clean()


func _played(content: Content, difficulty: String, match_seed: int, limit: int = LIMIT) -> Simulation:
	var simulation := Simulation.new(content, LEVEL, match_seed, {"difficulty": difficulty})
	var bot: Bot = load("res://tools/example_bot.gd").new()
	bot.start(simulation)
	while not simulation.is_over() and simulation.state.tick < limit:
		bot.act(simulation)
		simulation.step(10)
	return simulation


## Puts junk in a random place, at any depth.
func _alter(data: Variant, rng: RandomNumberGenerator) -> void:
	var keys: Array = data.keys() if data is Dictionary else range(data.size())
	var key: Variant = keys[rng.randi_range(0, keys.size() - 1)]
	var inside: Variant = data[key]
	if (inside is Dictionary or inside is Array) and not inside.is_empty() and rng.randf() < 0.85:
		_alter(inside, rng)
	else:
		data[key] = JUNK[rng.randi_range(0, JUNK.size() - 1)]


func _write(bytes: PackedByteArray) -> void:
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _clean() -> void:
	for path: String in [FILE, SaveGame.damaged_copy(FILE), FILE + ".tmp"]:
		DirAccess.remove_absolute(path)
