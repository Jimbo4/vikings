extends TestCase
## T-05, G-12, G-13: the file of the player, the match in progress and the rubies.

const FILE := "user://test_save.json"


func _clean() -> void:
	for path: String in [FILE, SaveGame.damaged_copy(FILE), FILE + ".tmp"]:
		DirAccess.remove_absolute(path)


func _write(bytes: PackedByteArray) -> void:
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


## A match at its end, without playing it.
func _finished(won: bool, vikings: int = 10, waves: int = 20, difficulty: String = Difficulty.EASY) -> Simulation:
	var simulation := Simulation.new(content_with(), "fjord_01", 1, {"difficulty": difficulty})
	simulation.state.phase = SimState.PHASE_WON if won else SimState.PHASE_LOST
	simulation.state.vikings.resize(vikings)
	simulation.state.waves_started = waves
	return simulation


## Plays with the example bot until some vikings are lost during a wave.
func _match_in_progress() -> Simulation:
	var simulation := Simulation.new(content_with(), TEST_LEVEL, 3, {"difficulty": Difficulty.HARD})
	var bot: Bot = load("res://tools/example_bot.gd").new()
	bot.start(simulation)
	while (simulation.state.vikings.size() == 10 or not simulation.state.has_enemies()) and not simulation.is_over():
		if simulation.state.waves_started < 2:
			bot.act(simulation)
		simulation.step()
	return simulation


func test_everything_survives() -> void:
	_clean()
	var save: SaveGame = SaveGame.open(FILE)
	check(not save.was_damaged and save.settings.is_on("sound") and save.progress.rubies == 0, "a new player")
	for i: int in Settings.LOUDEST:
		save.settings.toggle("sound")
	save.finish_match(_finished(true))
	save.keep_match(_match_in_progress())
	check(not FileAccess.file_exists(FILE + ".tmp"), "no draft is left")
	var again: SaveGame = SaveGame.open(FILE)
	check(not again.settings.is_on("sound") and again.settings.is_on("shake"), "settings")
	equal(again.progress.rubies, 10, "rubies")
	check(again.progress.has("fjord_01", Difficulty.EASY, Progress.WON), "marks")
	check(again.open_match(content_with()) != null, "match")
	_clean()


func test_damaged_files_never_block() -> void:
	_clean()
	var save: SaveGame = SaveGame.open(FILE)
	save.finish_match(_finished(true))
	var good: PackedByteArray = FileAccess.get_file_as_bytes(FILE)
	var changed: PackedByteArray = good.get_string_from_utf8().replace("rubies\\\":10", "rubies\\\":90").to_utf8_buffer()
	check(changed != good, "the example changes the rubies")
	var cases: Dictionary = {
		"empty": PackedByteArray(), "cut": good.slice(0, good.size() / 2), "changed by hand": changed,
		"another file": "[1, 2]".to_utf8_buffer(), "noise": PackedByteArray([0, 255, 128, 7, 0, 200]),
		"another version": good.get_string_from_utf8().replace("\"version\":1", "\"version\":99").to_utf8_buffer(),
	}
	for name: String in cases:
		_write(cases[name])
		save = SaveGame.open(FILE)
		check(save.was_damaged and save.progress.rubies == 0 and save.match_data.is_empty(), "starts from zero: " + name)
		equal(FileAccess.get_file_as_bytes(SaveGame.damaged_copy(FILE)), cases[name], "copy: " + name)
		save.finish_match(_finished(true))
		check(not SaveGame.open(FILE).was_damaged, "saves again: " + name)
	_clean()


func test_wrong_values_go_back_to_their_default() -> void:
	for data: Variant in [null, 3, [], {"rubies": -5}, {"rubies": "many", "levels": []}, {"rubies": NAN}, {"levels": {"a/b": {}, "fjord_01": 3}}]:
		equal(Progress.from_data(data).to_data(), {"rubies": 0, "levels": {}, "paid": {}}, "progress from %s" % [data])
	for huge: float in [1e300, 1e19, 9223372036854775808.0]:
		var rich: Progress = Progress.from_data({"rubies": huge, "levels": {"fjord_01": {"easy": ["won"]}}, "paid": {"fjord_01": {"easy": huge}}})
		equal(rich.to_data(), {"rubies": Progress.MAX_RUBIES, "levels": {"fjord_01": {"easy": ["won"]}}, "paid": {"fjord_01": {"easy": Progress.MAX_PRIZE}}}, "at most the limit from %s" % huge)
		equal(Progress.from_data({"rubies": -huge}).rubies, 0, "never below zero from %s" % -huge)
	for number: Variant in [1e300, -1e300, 4294967296.0, 4294967296, INF, NAN, 0.5, "0"]:
		equal(SimCommands.normalize({"type": "build", "tower": "spearman", "cell": [number, 0]}), {}, "no cell at %s" % number)
		equal(SimCommands.normalize({"type": "place_raft", "raft": 0, "cell": [0, 0], "rotation": number}), {}, "no turn of %s" % number)
	var progress: Progress = Progress.from_data({"rubies": 7.0, "levels": {"fjord_01": {"easy": ["won", "won", "god", 3], "epic": ["won"]}}})
	equal(progress.to_data(), {"rubies": 7, "levels": {"fjord_01": {"easy": ["won"]}}, "paid": {"fjord_01": {"easy": 4}}}, "only what is known")
	for data: Variant in [null, [], {"sound": 4, "music": 1.5, "shake": 1, "other": true}, {"sound": NAN, "music": -1}]:
		equal(Settings.from_data(data).values, Settings.DEFAULTS, "settings from %s" % [data])


## U-10: two volumes, a step down at each touch; the old switch still counts.
func test_volumes_are_separate() -> void:
	var settings := Settings.new()
	var steps: Array = range(5).map(func(_i: int) -> int:
		settings.toggle("music")
		return settings.values["music"])
	equal([steps, settings.values["sound"]], [[2, 1, 0, 3, 2], 3], "down, silent, loud again")
	settings.toggle_all_sound()
	check(not settings.hears_anything(), "silence for both")
	settings.toggle_all_sound()
	equal([settings.values["music"], settings.values["sound"]], [3, 3], "and back")
	equal(Settings.from_data({"sound": false}).values, {"music": 3, "sound": 0, "shake": true, "large": false}, "saved before the music")


## G-12: the losses stay, the runes on offer are the same.
func test_match_goes_on_as_it_was() -> void:
	var original: Simulation = _match_in_progress()
	check(original.state.has_enemies() and not original.is_over(), "in the middle of a wave")
	var data: Dictionary = JSON.parse_string(JSON.stringify(SavedMatch.pack(original)))
	var copy: Simulation = SavedMatch.restore(content_with(), data)
	equal(copy.state.vikings, original.state.vikings, "vikings")
	equal(copy.state.planned_runes, original.state.planned_runes, "runes to come")
	equal(copy.state.difficulty, Difficulty.HARD, "difficulty")
	check(copy.take_events().is_empty(), "nothing is shown twice")
	for simulation: Simulation in [original, copy]:
		simulation.step(400)
	equal(copy.state_hash(), original.state_hash(), "the rest of the match")
	equal(SavedMatch.pack(copy), SavedMatch.pack(original), "it can be saved again")


func test_wrong_matches_are_forgotten() -> void:
	var good: Dictionary = JSON.parse_string(JSON.stringify(SavedMatch.pack(_match_in_progress())))
	for change: Array in [
		["level", "atlantis"], ["difficulty", "epic"], ["difficulty", 3], ["seed", -1], ["seed", 1.5], ["tick", 1.0e12], ["moves", {}], ["moves", [3]],
		["moves", [{"tick": 5, "command": {}}, {"tick": 2, "command": {}}]], ["moves", [{"tick": 0, "command": {"type": "win"}}]], ["hash", "0"], ["hash", null],
	]:
		var bad: Dictionary = good.duplicate(true)
		bad[change[0]] = change[1]
		check(SavedMatch.restore(content_with(), bad) == null, "accepted %s" % [change])
	var save := SaveGame.new()
	save.match_data = good
	check(save.open_match(content_with({"enemies.skiff.hp": 51})) == null and save.match_data.is_empty(), "other rules, other match")


## D-067: every match pays for what is left, the first victory once more (G-13).
func test_every_match_is_paid() -> void:
	var progress := Progress.new()
	var lost: Simulation = _finished(false, 0, 13)
	lost.state.gold = 19
	equal(_paid(progress.finish(lost)), [["vikings", 0, 0], ["waves", 12, 2], ["coins", 19, 1]], "a defeat in the wave 13")
	var won: Simulation = _finished(true, 9)
	won.state.gold = 34
	equal(_paid(progress.finish(won)), [["vikings", 9, 1], ["waves", 20, 4], ["coins", 34, 3], ["won", -1, 4]], "the first victory")
	equal(progress.rubies, 3 + 12, "rubies")
	equal(_paid(progress.finish(won)).size(), 3, "then only the three shares")
	equal(progress.rubies, 15 + 8, "however many times")
	equal(_paid(progress.finish(_finished(true, 10, 20, Difficulty.HARD)))[-1], ["won", -1, 14], "every difficulty has its own")
	equal(Progress.from_data(progress.to_data()).to_data(), progress.to_data(), "all of it is saved")


func _paid(awards: Array[Dictionary]) -> Array:
	return awards.map(func(award: Dictionary) -> Array: return [award["reason"], award.get("count", -1), award["rubies"]])


## D-073: otherwise it would be better to stop building and keep the coins.
func test_saved_coins_are_worth_three_rubies_at_most() -> void:
	for case: Array in [[9, 0], [29, 2], [30, 3], [39, 3], [200, 3]]:
		var simulation: Simulation = _finished(true)
		simulation.state.gold = case[0]
		equal(_paid(Progress.new().finish(simulation))[2], ["coins", case[0], case[1]], "%d coins" % case[0])
	var free: Content = content_with({"rules.rubies.shares.coins": {"one_every": 10}})
	var rich := Simulation.new(free, "fjord_01", 1)
	rich.state.phase = SimState.PHASE_LOST
	rich.state.gold = 200
	equal(Progress.new().finish(rich)[2]["rubies"], 20, "the limit is in the rules")


## Who sells everything before the end has saved nothing.
func test_coins_from_sales_are_not_saved() -> void:
	var simulation := Simulation.new(content_with(), TEST_LEVEL, 1)
	var s: SimState = simulation.state
	s.gold = 100
	var free: Array[Vector2i] = []
	for y: int in s.grid.height:
		for x: int in s.grid.width:
			if s.grid.is_buildable(Vector2i(x, y)):
				free.append(Vector2i(x, y))
	var build: Callable = func(cell: Vector2i) -> void: equal(simulation.apply({"type": "build", "tower": s.hand[0], "cell": cell}), "", "built")
	build.call(free[0])
	var left: int = s.gold
	simulation.apply({"type": "undo"})
	equal([s.gold, s.resold], [100, 0], "taking it back is not a sale")
	build.call(free[0])
	simulation.apply({"type": "sell", "cell": free[0]})
	equal(s.gold - s.resold, left, "the coins of the sale do not count")
	var refund: int = s.resold
	build.call(free[1])
	equal(s.resold, 0, "they are the first to be spent")
	simulation.apply({"type": "undo"})
	equal([s.gold - s.resold, s.resold], [left, refund], "and come back as they were")


func test_difficulties_and_levels_open_in_order() -> void:
	var content: Content = content_with({"voyage": ["fjord_01", TEST_LEVEL, "atlantis"]})
	var progress := Progress.new()
	var open: Callable = func(level: String) -> Array:
		return Difficulty.ALL.filter(func(difficulty: String) -> bool: return progress.is_open(content, level, difficulty))
	equal(open.call("fjord_01"), ["easy"], "at first")
	equal(open.call(TEST_LEVEL), [], "the second level")
	equal(progress.suggested(content, "fjord_01"), "easy", "what to play first")
	progress.finish(_finished(true, 3))
	equal(open.call("fjord_01"), ["easy", "medium"], "after easy")
	equal(open.call(TEST_LEVEL), ["easy"], "the second level opens")
	equal(progress.suggested(content, "fjord_01"), "medium", "the next one")
	progress.finish(_finished(true, 10, 20, Difficulty.MEDIUM))
	progress.finish(_finished(true, 10, 20, Difficulty.HARD))
	equal(progress.suggested(content, "fjord_01"), "", "nothing left")
	check(not progress.is_open(content, "atlantis"), "a level still to come")


func test_the_screen_saves_what_happens() -> void:
	_clean()
	var screen := SubViewport.new()
	screen.size = Vector2i(270, 585)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var player := ScreenPlayer.new(screen, content_with(), 1, TEST_LEVEL)
	var battle: Battle = player.battle
	battle.save = SaveGame.open(FILE)
	battle.call_wave()
	while battle.simulation.state.vikings.size() == 10:
		player.play(0.1)
	var left: int = battle.simulation.state.vikings.size()
	battle.open_match(SaveGame.open(FILE).open_match(content_with()))
	equal(battle.simulation.state.vikings.size(), left, "closing the game undoes no loss")
	battle.simulation.state.vikings.resize(1)
	battle.simulation.state.waves_started = 11
	player.play(60.0)
	check(battle.simulation.is_over(), "defeat")
	equal(battle.awards.size(), 3, "awards")
	var after: SaveGame = SaveGame.open(FILE)
	check(after.match_data.is_empty() and after.progress.rubies == Progress.total(battle.awards) and after.progress.rubies >= 2, "the finished match is gone and paid")
	screen.free()
	_clean()
