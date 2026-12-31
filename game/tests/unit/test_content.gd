extends TestCase


func test_the_language_does_not_depend_on_the_computer() -> void:
	equal(TranslationServer.get_locale(), "it", "set by run_tests.gd")


func test_shipped_content_is_valid() -> void:
	equal(Content.load_default().errors, PackedStringArray(), "errors")


## Each entry breaks one value; the message must name the place.
func test_bad_data_gives_a_clear_message() -> void:
	var cases: Dictionary = {
		"towers.spearman.cost": -5,
		"towers.spearman.attack.targets": ["space"],
		"enemies.skiff.hp": "many",
		"enemies.skiff.size": 1.5,
		"runes.kenaz.effect": "explode",
		"bindrunes.loyly.zone": "fog",
		"bindrunes.loyly.runes": ["kenaz", "sauna"],
		"reactions.shatter.status": [],
		"rules.max_generations": "three",
		"levels.test.waves.0.groups.0.enemy": "submarine",
		"levels.test.rafts": ["titanic"],
		"rules.raft_small_cells": 0,
		"rules.rubies.first_victory": {"easy": 3},
		"levels.fjord_01.towers": ["spearman", "sacred_oak"],
		"levels.fjord_01.waves.2.guardian.enemy": "submarine",
		"levels.fjord_01.waves.2.guardian.answers": "floating",
		"levels.fjord_01.waves.2.groups.0.enemy": "hel_raven",
		"levels.fjord_01.waves.6.groups.0.enemy": "eel",
		"enemies.smuggler.kin": "submarine",
		"levels.fjord_01.difficulties.easy.hp_factor": -3,
		"levels.fjord_01.difficulties.hard.final_waves.0.groups.0.enemy": "submarine",
	}
	for path: String in cases:
		var errors: PackedStringArray = content_with({path: cases[path]}).errors
		var place: String = path.get_slice(".", 0) + "." + path.get_slice(".", 1)
		check(not errors.is_empty(), "%s: accepted a bad value" % path)
		check(errors.is_empty() or errors[0].begins_with(place), "%s: unclear message %s" % [path, errors])


func test_missing_and_unknown_fields_are_reported() -> void:
	var errors: PackedStringArray = []
	var raw: Dictionary = Content.read_raw(Content.DATA_DIR, errors)
	raw["enemies"]["skiff"].erase("hp")
	raw["enemies"]["skiff"]["hpp"] = 3
	var text: String = "\n".join(Content.build(raw).errors)
	check(text.contains("missing field \"hp\"") and text.contains("unknown field \"hpp\""), text)
	raw.erase("towers")
	check(not Content.build(raw).is_valid(), "a missing file was accepted")


func test_bad_maps_are_refused() -> void:
	var map: Array = content_with().levels[TEST_LEVEL]["map"]
	for change: Array in [[0, "XXXXXXXXX"], [5, "XXXXXXXXX"], [3, "X.X"], [3, "X.XRR?R.X"]]:
		var broken: Array = map.duplicate()
		broken[change[0]] = change[1]
		check(not content_with({"levels.test.map": broken}).is_valid(), "accepted row %s" % change[1])


func test_missing_folder_is_reported() -> void:
	check(not Content.load_dir("res://no_such_folder").is_valid(), "accepted")


## G-01: a new level is only a new entry in the data.
func test_second_level_needs_no_code() -> void:
	var errors: PackedStringArray = []
	var raw: Dictionary = Content.read_raw(Content.DATA_DIR, errors)
	raw["levels"]["other"] = raw["levels"]["fjord_01"].duplicate(true)
	raw["levels"]["other"]["map"][3] = "X.........X"
	var content: Content = Content.build(raw)
	equal(content.errors, PackedStringArray(), "errors")
	var simulation := Simulation.new(content, "other", 1)
	simulation.apply({"type": "start_wave"})
	simulation.step(100)
	check(simulation.state.enemies.size() > 0, "no enemy in the new level")


func test_every_text_exists_in_both_languages() -> void:
	var content: Content = Content.load_default()
	var keys: PackedStringArray = []
	for group: Array in [["tower", content.towers], ["rune", content.runes], ["bindrune", content.bindrunes], ["enemy", content.enemies]]:
		for id: String in group[1]:
			keys.append_array(["%s.%s.name" % [group[0], id], "%s.%s.desc" % [group[0], id]])
	for id: String in content.voyage:
		keys.append("level.%s.name" % id)
	for id: String in Difficulty.ALL:
		keys.append("difficulty." + id)
	for id: String in content.vikings:
		keys.append("viking.%s.name" % id)
	for id: String in ["burning", "chilled", "frozen", "wet"]:
		keys.append("status.%s.name" % id)
	for error: String in SimCommands.ERRORS:
		keys.append("error." + error)
	for language: String in ["en", "it"]:
		var translation: Translation = load("res://locale/strings.%s.translation" % language)
		for key: String in keys:
			check(translation.get_message(key) != &"", "%s: missing %s" % [language, key])
		var tree: Translation = load("res://locale/yggdrasil.%s.translation" % language)
		for id: String in content.yggdrasil:
			for field: String in ["name", "effect", "line"]:
				check(tree.get_message("node.%s.%s" % [id, field]) != &"", "%s: missing %s of %s" % [language, field, id])


func test_difficulties_change_only_what_they_say() -> void:
	var level: Dictionary = content_with().levels[TEST_LEVEL].duplicate(true)
	level.erase("difficulties")
	equal(content_with().level(TEST_LEVEL, Difficulty.EASY), level, "without changes")
	var final_wave: Dictionary = {"bonus": 0, "groups": [{"enemy": "hel_drake", "count": 2, "interval": 1.0}]}
	var content: Content = content_with({"levels.test.difficulties": {
		"easy": {"gold": 20, "hp_factor": 0.5, "thin_groups_from": 3}, "hard": {"final_waves": [final_wave]},
	}})
	equal(content.errors, PackedStringArray(), "errors")
	var easy: Dictionary = content.level(TEST_LEVEL, Difficulty.EASY)
	equal(easy["gold"], 20, "gold")
	equal(easy["waves"][1]["hp_factor"], 0.65, "health")
	equal(easy["waves"][1]["groups"].map(func(group: Dictionary) -> int: return group["count"]), [5, 2], "thinner groups")
	equal(easy["waves"][2]["groups"][0]["count"], 1, "small groups stay")
	var hard: Dictionary = content.level(TEST_LEVEL, Difficulty.HARD)
	equal(hard["waves"].size(), 3, "waves")
	equal(hard["waves"][2]["groups"][0]["enemy"], "hel_drake", "last wave")
	equal(hard["gold"], 15, "gold of the level")
	var simulation := Simulation.new(content, TEST_LEVEL, 1, {"difficulty": Difficulty.HARD})
	simulation.state.rafts.assign(["duo", "single", "bend"])
	equal(simulation.raft_cost(0), 3, "a raft of two cells")
	equal(content.level(TEST_LEVEL, Difficulty.MEDIUM), level, "medium is the level itself")


## D-054: the waves of medium, written once for every level.
func test_a_shape_gives_its_health_to_the_waves() -> void:
	var shape: Dictionary = {"hp_factors": [0.5, 0.6, 0.7], "most": [{"enemy": "hel_raven", "count": 1, "waves": [2]}]}
	var changes: Dictionary = {"levels.test.difficulties": {"medium": {
		"hp_factor": 2.0, "shape": "duels", "guardians": [{"wave": 3, "enemy": "elder_drake", "boss": true, "hp_factor": 4.0}],
	}}, "shapes.duels": shape}
	# The levels of the game have more waves.
	for id: String in Content.load_default().levels:
		changes["levels.%s.difficulties" % id] = {}
	var content: Content = content_with(changes)
	equal(content.errors, PackedStringArray(), "errors")
	var waves: Array = content.level(TEST_LEVEL, Difficulty.MEDIUM)["waves"]
	equal(waves.map(func(wave: Dictionary) -> float: return wave["hp_factor"]), [1.0, 1.2, 1.4], "health")
	equal(waves[1]["groups"].map(func(group: Dictionary) -> int: return group["count"]), [6, 1], "only the ravens")
	equal(waves[2]["groups"][3]["count"], 5, "not in the other waves")
	equal([waves[2]["guardian"]["enemy"], waves[2]["guardian"]["hp_factor"], waves[2]["guardian"].has("wave")], ["elder_drake", 4.0, false], "guardian")
	equal(content.level(TEST_LEVEL, Difficulty.HARD)["waves"][1]["hp_factor"], 1.3, "the others keep theirs")
	shape["hp_factors"].append(1.0)
	check(not content_with(changes).is_valid(), "more waves than the level")


## D-069: the last waves are stronger, their bosses are not.
func test_late_waves_are_stronger_but_not_their_bosses() -> void:
	var changes: Dictionary = {"levels.test.difficulties": {"medium": {
		"hp_factor": 2.0, "late_hp": [2.0, 4.0], "guardians": [{"wave": 3, "enemy": "elder_drake", "boss": true, "hp_factor": 6.0}],
	}}}
	var content: Content = content_with(changes)
	var before: Array = content.levels[TEST_LEVEL]["waves"]
	var waves: Array = content.level(TEST_LEVEL, Difficulty.MEDIUM)["waves"]
	for i: int in 3:
		check(is_equal_approx(waves[i]["hp_factor"], before[i]["hp_factor"] * [2.0, 4.0, 8.0][i]), "wave %d" % (i + 1))
	check(is_equal_approx(waves[2]["hp_factor"] * waves[2]["guardian"]["hp_factor"], before[2]["hp_factor"] * 2.0 * 6.0), "the boss")
	changes["levels.test.difficulties"]["medium"]["late_hp"] = [1.0, 1.0, 1.0, 1.0]
	check(not content_with(changes).is_valid(), "more waves than the level")


## D-069: in every wave, whoever comes has more health at the next difficulty.
func test_every_wave_grows_with_the_difficulty() -> void:
	var content: Content = Content.load_default()
	for id: String in content.levels:
		var waves: Array = Difficulty.ALL.map(func(difficulty: String) -> Array: return content.level(id, difficulty)["waves"])
		for wave: int in waves[0].size():
			var health: Array = waves.map(func(of: Array) -> float: return of[wave]["hp_factor"])
			check(health[1] < health[2], "%s wave %d: medium %.2f, hard %.2f" % [id, wave + 1, health[1], health[2]])


## D-057: medium has its duels, and never in place of a guardian that brings a tower.
func test_medium_has_its_duels() -> void:
	var expected: Dictionary[String, Array] = {"fjord_01": [12, 14, 17, 20], "fjord_02": [12, 14, 17, 20], "fjord_03": [14, 17, 20]}
	var content: Content = Content.load_default()
	for id: String in content.levels:
		var waves: Array = content.level(id, Difficulty.MEDIUM)["waves"]
		equal(range(1, 21).filter(func(wave: int) -> bool: return waves[wave - 1]["guardian"].get("boss", false)), expected[id], id)
		equal(waves.filter(func(wave: Dictionary) -> bool: return not wave["guardian"].is_empty() and not wave["guardian"].get("boss", false)).size(), 4, "towers of " + id)


## D-055: small enemies take one viking, medium ones two, large ones three.
func test_enemies_are_of_three_classes() -> void:
	var content: Content = Content.load_default()
	var classes: Dictionary[int, Array] = {}
	for id: String in content.enemies:
		classes.get_or_add(content.enemies[id]["vikings"], []).append(id)
	equal(classes[1], ["skiff", "eel", "hel_raven", "wolf_cub"], "small")
	equal(classes[2], ["shaman_boat", "fire_ship", "smuggler", "flagship", "raven_chief", "elder_drake"], "medium, and guardians")
	equal(classes[3], ["shield_ship", "sea_serpent", "hel_drake", "werewolf", "whale"], "large")


## D-056: every level ends with a boss of its own at every difficulty. What counts is its whole
## health: its factor by the one of the wave, which the difficulty changes too.
func test_every_level_has_its_final_boss() -> void:
	var content: Content = Content.load_default()
	var expected: Dictionary[String, String] = {"fjord_01": "king_beaver", "fjord_02": "great_walrus", "fjord_03": "kraken"}
	for id: String in content.levels:
		var health: Array[float] = []
		for difficulty: String in Difficulty.ALL:
			var wave: Dictionary = content.level(id, difficulty)["waves"][-1]
			var guardian: Dictionary = wave["guardian"]
			check(guardian.get("boss", false) and guardian["enemy"] == expected[id], "%s %s: %s" % [id, difficulty, guardian])
			health.append(guardian["hp_factor"] * wave["hp_factor"])
		check(health[0] < health[1] and health[1] < health[2], "%s: never weaker at a harder difficulty, %s" % [id, health])


## D-056, D-061: when the new enemies come, at every difficulty.
func test_new_enemies_come_when_they_should() -> void:
	var content: Content = Content.load_default()
	var first: Dictionary[String, Array] = {"wolf_cub": [5, 5, 5], "werewolf": [11, 9, 13], "whale": [0, 20, 11]}
	for difficulty: String in Difficulty.ALL:
		for enemy: String in first:
			for i: int in content.voyage.size():
				if not content.levels.has(content.voyage[i]):
					continue
				var waves: Array = content.level(content.voyage[i], difficulty)["waves"]
				var met: Array = range(1, waves.size() + 1).filter(func(wave: int) -> bool:
					return waves[wave - 1]["groups"].any(func(group: Dictionary) -> bool: return group["enemy"] == enemy))
				equal(met[0] if not met.is_empty() else 0, first[enemy][i], "%s, %s, %s" % [enemy, content.voyage[i], difficulty])
	equal(content.enemies_in_play().size(), content.enemies.size(), "nobody is left out")


## G-26, G-27: small whole numbers of gold, few enemies per wave.
func test_shipped_numbers_stay_small() -> void:
	var content: Content = Content.load_default()
	for id: String in content.towers:
		check(content.towers[id]["cost"] in range(4, 19), "cost of " + id)
		for grade: Dictionary in content.towers[id]["grades"]:
			check(grade["cost"] < 100, "upgrade of " + id)
	for id: String in content.levels:
		for difficulty: String in Difficulty.ALL:
			var level: Dictionary = content.level(id, difficulty)
			equal(level["towers"], ["spearman"], "one tower to start with")
			var price: int = content.towers["spearman"]["cost"]
			check(level["gold"] >= price * 2 and level["gold"] < price * 3, "coins for two towers: %d" % level["gold"])
			var waves: Array = content.level(id, difficulty)["waves"]
			equal(waves.size(), 20, "waves")
			var counts: Array = waves.map(func(wave: Dictionary) -> int:
				return wave["groups"].reduce(func(sum: int, group: Dictionary) -> int: return sum + group["count"], int(not wave["guardian"].is_empty())))
			check(counts[0] <= 2 and counts.max() <= 17 and counts[-1] == counts.max(), "enemies per wave: %s" % [counts])
